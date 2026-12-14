extends Node3D
## Fait arriver l'argent en vagues visibles, du bureau jusqu'au hub.
##
## La simulation credite les recettes toutes les cinq secondes. Ce noeud suit
## `wave_serial` : a chaque vague, il lance une escouade d'agents depuis les
## bureaux. Ils marchent a la meme cadence, atteignent le hub ensemble, et le
## montant de la vague s'affiche au-dessus du quai. Sans vague, aucun agent :
## le monde ne ment pas sur ce qui se vend.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")

## Slops portes par un agent. Plus le lot est petit, plus la vague est dense.
const UNITS_PER_TRIP := 4.0
const MAX_AGENTS_PER_WAVE := 8
const MAX_AGENTS := 32
const MAX_PENDING_WAVES := 6
## Duree du trajet, identique pour toute la vague : ils arrivent ensemble.
const WALK_SECONDS := 2.2
const BOUNCE_HEIGHT := 0.07
const BOUNCE_COUNT := 3.0
const DOOR_OFFSET := 1.15
const TARGET_REFRESH_SECONDS := 0.5
const LABEL_LIFETIME := 1.1

const CLOUD := Color("#F4F1EA")
const BEIGE := Color("#D8CCB2")
const INK := Color("#0B1026")
const GOLD := Color("#FFC53D")
const LIME := Color("#C6FF00")
const BODY_COLORS := [GOLD, LIME, CLOUD, BEIGE]

var _grid := GridMath.new(PROFILE.map_size)
var _agents: Array[Dictionary] = []
var _waves: Array[Dictionary] = []
var _sources: Array[Vector3] = []
var _sinks: Array[Vector3] = []
var _snapshot: Dictionary = {}
var _last_wave_serial := -1
var _refresh_left := 0.0
var _agents_root: Node3D
var _body_mesh: CapsuleMesh
var _hat_mesh: CylinderMesh
var _cube_mesh: BoxMesh
var _body_materials: Array[StandardMaterial3D] = []
var _ink_material: StandardMaterial3D
var _lime_material: StandardMaterial3D


func _ready() -> void:
    _build_resources()
    _agents_root = Node3D.new()
    _agents_root.name = "Agents"
    add_child(_agents_root)
    EventBus.resources_changed.connect(_on_resources_changed)
    EventBus.run_started.connect(_on_run_started)
    EventBus.game_loaded.connect(_on_game_loaded)


## Nombre d'agents visibles, expose aux tests et au mode debug.
func get_agent_count() -> int:
    return _agents.size()


## Nombre de vagues encore en route.
func get_wave_count() -> int:
    return _waves.size()


func _on_resources_changed(snapshot: Dictionary) -> void:
    _snapshot = snapshot
    _refresh_left = 0.0
    _watch_waves(snapshot)


## Une vague est un versement : on la joue une seule fois.
func _watch_waves(snapshot: Dictionary) -> void:
    var serial := int(snapshot.get("wave_serial", 0))
    if _last_wave_serial < 0:
        _last_wave_serial = serial
        return
    if serial <= _last_wave_serial:
        return
    _last_wave_serial = serial
    _launch_wave(float(snapshot.get("wave_amount", 0.0)), snapshot)


func _launch_wave(revenue: float, snapshot: Dictionary) -> void:
    if _waves.size() >= MAX_PENDING_WAVES:
        return
    if _sources.is_empty() or _sinks.is_empty():
        return

    var price := maxf(0.01, float(snapshot.get("price_per_unit", 0.0)))
    var units := absf(revenue) / price
    var agents := clampi(int(round(units / UNITS_PER_TRIP)), 1, MAX_AGENTS_PER_WAVE)
    if revenue == 0.0:
        return

    _waves.append({"remaining": agents, "revenue": revenue})
    var index := _waves.size() - 1
    for order in agents:
        if _agents.size() >= MAX_AGENTS:
            _waves[index]["remaining"] = int(_waves[index]["remaining"]) - 1
            continue
        _spawn_one(index, order, agents)


func _on_run_started(_seed: int) -> void:
    _clear_agents()
    _last_wave_serial = -1


func _on_game_loaded(_slot: int, success: bool) -> void:
    if success:
        _clear_agents()
    _last_wave_serial = -1
    _refresh_left = 0.0


func _process(delta: float) -> void:
    var speed := float(_snapshot.get("speed", 1.0))
    if speed <= 0.0:
        return

    _refresh_left -= delta
    if _refresh_left <= 0.0:
        _refresh_targets()
        _refresh_left = TARGET_REFRESH_SECONDS

    _update_agents(delta)


func _refresh_targets() -> void:
    _sources.clear()
    _sinks.clear()
    for building in GameState.get_buildings():
        if not building.active or building.burnout:
            continue
        var data := LIBRARY.get_by_id(building.id)
        if data == null:
            continue
        var center := _grid.footprint_center(building.cell, building.footprint)
        if data.production_kind == "slop":
            _sources.append(center)
        elif data.production_kind == "hub":
            _sinks.append(center)


func _spawn_one(wave_index: int, order: int, total: int) -> void:
    if _sources.is_empty() or _sinks.is_empty():
        return
    var source := _sources[randi() % _sources.size()]
    var sink := _nearest(source, _sinks)
    var direction := (sink - source).normalized()
    if direction.length_squared() < 0.001:
        return

    var start := source + direction * DOOR_OFFSET
    var end := sink - direction * DOOR_OFFSET
    if start.distance_to(end) < 0.5:
        return

    var agent := _create_agent()
    _agents_root.add_child(agent)
    agent.position = start
    agent.rotation.y = atan2(direction.x, direction.z)

    # Un leger decalage d'ordre evite que tous les agents se superposent.
    var spread := 0.35 * (float(order) / float(maxi(1, total - 1)) - 0.5)
    var side := Vector3(-direction.z, 0.0, direction.x) * spread
    _agents.append(
        {
            "node": agent,
            "start": start + side,
            "end": end + side,
            "progress": 0.0,
            "duration": WALK_SECONDS,
            "wave": wave_index,
        }
    )


func _update_agents(delta: float) -> void:
    var arrived: Array[Dictionary] = []
    for entry in _agents:
        entry["progress"] = float(entry["progress"]) + delta / float(entry["duration"])
        var progress := float(entry["progress"])
        if progress >= 1.0:
            arrived.append(entry)
            continue
        _place_agent(entry, progress)
    if arrived.is_empty():
        return

    for entry in arrived:
        var node: Node3D = entry["node"]
        node.queue_free()
        _agents.erase(entry)
        _complete_arrival(int(entry["wave"]))


func _place_agent(entry: Dictionary, progress: float) -> void:
    var node: Node3D = entry["node"]
    var start: Vector3 = entry["start"]
    var end: Vector3 = entry["end"]
    node.position = start.lerp(end, progress)
    node.position.y = absf(sin(progress * PI * BOUNCE_COUNT)) * BOUNCE_HEIGHT


## Une vague est reglee quand tous ses agents sont arrives.
func _complete_arrival(wave_index: int) -> void:
    if wave_index < 0 or wave_index >= _waves.size():
        return
    var wave: Dictionary = _waves[wave_index]
    wave["remaining"] = int(wave["remaining"]) - 1
    if int(wave["remaining"]) > 0:
        return

    var revenue := int(round(float(wave["revenue"])))
    var at: Vector3 = _sinks[0]
    if not _sinks.is_empty():
        at = _sinks[0]
    _show_gain(at, revenue)
    EventBus.slop_sold.emit(revenue)


func _nearest(origin: Vector3, candidates: Array[Vector3]) -> Vector3:
    var best := candidates[0]
    var best_distance := origin.distance_squared_to(best)
    for candidate in candidates:
        var distance := origin.distance_squared_to(candidate)
        if distance < best_distance:
            best_distance = distance
            best = candidate
    return best


func _clear_agents() -> void:
    for entry in _agents:
        var node: Node3D = entry["node"]
        if is_instance_valid(node):
            node.queue_free()
    _agents.clear()
    _waves.clear()


# --- Construction des agents ----------------------------------------------

func _build_resources() -> void:
    _body_mesh = CapsuleMesh.new()
    _body_mesh.radius = 0.28
    _body_mesh.height = 0.86
    _body_mesh.radial_segments = 8
    _body_mesh.rings = 2

    _hat_mesh = CylinderMesh.new()
    _hat_mesh.top_radius = 0.16
    _hat_mesh.bottom_radius = 0.32
    _hat_mesh.height = 0.18
    _hat_mesh.radial_segments = 6

    _cube_mesh = BoxMesh.new()
    _cube_mesh.size = Vector3(0.26, 0.26, 0.26)

    for color in BODY_COLORS:
        _body_materials.append(_matte(color))
    _ink_material = _matte(INK)
    _lime_material = _matte(LIME)
    _lime_material.emission_enabled = true
    _lime_material.emission = LIME
    _lime_material.emission_energy_multiplier = 0.4


func _matte(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 1.0
    material.metallic = 0.0
    return material


func _create_agent() -> Node3D:
    var agent := Node3D.new()
    agent.name = "Agent"

    var body := MeshInstance3D.new()
    body.mesh = _body_mesh
    body.material_override = _body_materials[randi() % _body_materials.size()]
    body.position.y = 0.43
    agent.add_child(body)

    var hat := MeshInstance3D.new()
    hat.mesh = _hat_mesh
    hat.material_override = _ink_material
    hat.position.y = 0.95
    agent.add_child(hat)

    var slop := MeshInstance3D.new()
    slop.name = "Slop"
    slop.mesh = _cube_mesh
    slop.material_override = _lime_material
    slop.position = Vector3(0.0, 0.55, 0.42)
    agent.add_child(slop)

    return agent


## Montant de la vague au-dessus du hub : c'est le paiement qui tombe.
func _show_gain(at: Vector3, revenue: int) -> void:
    var label := Label3D.new()
    label.name = "Gain"
    label.text = ("+%d $" if revenue >= 0 else "%d $") % revenue
    label.font_size = 96
    label.pixel_size = 0.014
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.no_depth_test = true
    label.outline_size = 14
    label.outline_modulate = INK
    label.modulate = GOLD if revenue >= 0 else Color("#FF6B6B")
    label.position = at + Vector3(0.0, 2.2, 0.0)
    _agents_root.add_child(label)

    var tween := label.create_tween()
    tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tween.tween_property(label, "position:y", label.position.y + 1.6, LABEL_LIFETIME)
    tween.parallel().tween_property(label, "modulate:a", 0.0, LABEL_LIFETIME)
    tween.tween_callback(label.queue_free)

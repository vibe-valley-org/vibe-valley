extends Node3D
## Fait circuler des agents du bureau jusqu'au hub de distribution.
##
## Sans ce flux, la chaine de production n'existe que dans le HUD. Chaque
## aller porte des slops du bureau au hub et rend la recette lisible sur place
## avec un montant flottant. Le debit suit les ventes reelles, donc le flux
## s'accelere avec la production et se coupe quand rien ne se vend.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")

## Un agent represente un lot de slops. Plus le lot est petit, plus la chaine
## grouille tot, mais plus il faut d'agents a l'ecran.
const UNITS_PER_TRIP := 5.0
const MAX_AGENTS := 28
const MAX_SPAWN_RATE := 6.0
const WALK_SPEED := 2.6
const WALK_SPEED_MAX := 4.2
const BOUNCE_HEIGHT := 0.07
const BOUNCE_COUNT := 3.0
## Rayon du demi-tour a l'entree et a la sortie des batiments.
const DOOR_OFFSET := 1.15
const TARGET_REFRESH_SECONDS := 0.5
const LABEL_LIFETIME := 0.9

const CLOUD := Color("#F4F1EA")
const BEIGE := Color("#D8CCB2")
const INK := Color("#0B1026")
const GOLD := Color("#FFC53D")
const LIME := Color("#C6FF00")
const BODY_COLORS := [GOLD, LIME, CLOUD, BEIGE]

var _grid := GridMath.new(PROFILE.map_size)
var _agents: Array[Dictionary] = []
var _sources: Array[Vector3] = []
var _sinks: Array[Vector3] = []
var _snapshot: Dictionary = {}
var _spawn_budget := 0.0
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


func _on_resources_changed(snapshot: Dictionary) -> void:
    _snapshot = snapshot
    _refresh_left = 0.0


func _on_run_started(_seed: int) -> void:
    _clear_agents()


func _on_game_loaded(_slot: int, success: bool) -> void:
    if success:
        _clear_agents()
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
    _spawn_agents(delta, speed)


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


func _spawn_agents(delta: float, speed: float) -> void:
    if _sources.is_empty() or _sinks.is_empty():
        _spawn_budget = 0.0
        return
    if _agents.size() >= MAX_AGENTS:
        _spawn_budget = 0.0
        return

    var sold_per_min := float(_snapshot.get("sold_per_min", 0.0))
    if sold_per_min <= 0.0:
        _spawn_budget = 0.0
        return

    var per_second := sold_per_min / 60.0 / UNITS_PER_TRIP * speed
    var rate := clampf(per_second, 0.0, MAX_SPAWN_RATE)
    _spawn_budget += rate * delta
    while _spawn_budget >= 1.0 and _agents.size() < MAX_AGENTS:
        _spawn_budget -= 1.0
        _spawn_one(speed)


func _spawn_one(speed: float) -> void:
    var source := _sources[randi() % _sources.size()]
    var sink := _nearest(source, _sinks)
    var direction := (sink - source).normalized()
    if direction.length_squared() < 0.001:
        return

    var start := source + direction * DOOR_OFFSET
    var end := sink - direction * DOOR_OFFSET
    var distance := start.distance_to(end)
    if distance < 0.5:
        return

    var agent := _create_agent()
    _agents_root.add_child(agent)
    agent.position = start
    agent.rotation.y = atan2(direction.x, direction.z)

    var walk_speed := minf(WALK_SPEED * speed, WALK_SPEED_MAX)
    _agents.append(
        {
            "node": agent,
            "start": start,
            "end": end,
            "progress": 0.0,
            "duration": distance / walk_speed,
            "revenue": _trip_revenue(),
        }
    )


func _trip_revenue() -> int:
    var price := float(_snapshot.get("price_per_unit", 0.0))
    var amount := price * UNITS_PER_TRIP
    return maxi(1, int(round(amount)))


func _update_agents(delta: float) -> void:
    var finished: Array[Dictionary] = []
    for entry in _agents:
        entry["progress"] = float(entry["progress"]) + delta / float(entry["duration"])
        var progress := float(entry["progress"])
        if progress >= 1.0:
            finished.append(entry)
            continue
        _place_agent(entry, progress)
    if finished.is_empty():
        return

    for entry in finished:
        var node: Node3D = entry["node"]
        _show_gain(node.position, int(entry["revenue"]))
        node.queue_free()
        _agents.erase(entry)
        EventBus.slop_sold.emit(int(entry["revenue"]))


func _place_agent(entry: Dictionary, progress: float) -> void:
    var node: Node3D = entry["node"]
    var start: Vector3 = entry["start"]
    var end: Vector3 = entry["end"]
    node.position = start.lerp(end, progress)
    node.position.y = absf(sin(progress * PI * BOUNCE_COUNT)) * BOUNCE_HEIGHT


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
    _spawn_budget = 0.0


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


## Montant flottant au-dessus du hub, pour que la vente se voie.
func _show_gain(at: Vector3, revenue: int) -> void:
    var label := Label3D.new()
    label.name = "Gain"
    label.text = "+%d $" % revenue
    label.font_size = 64
    label.pixel_size = 0.011
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.no_depth_test = true
    label.outline_size = 10
    label.outline_modulate = INK
    label.modulate = GOLD
    label.position = at + Vector3(0.0, 1.8, 0.0)
    _agents_root.add_child(label)

    var tween := label.create_tween()
    tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tween.tween_property(label, "position:y", label.position.y + 1.4, LABEL_LIFETIME)
    tween.parallel().tween_property(label, "modulate:a", 0.0, LABEL_LIFETIME)
    tween.tween_callback(label.queue_free)

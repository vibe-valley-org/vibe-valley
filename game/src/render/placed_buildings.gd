extends Node3D
## Les vues suivent le placement et se reconstruisent après chargement.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")
const SCENES := {
    &"desk": preload("res://scenes/world/bureau_agent.tscn"),
    &"rack": preload("res://scenes/world/rack.tscn"),
    &"hub": preload("res://scenes/world/hub.tscn"),
    &"bean": preload("res://scenes/world/bean.tscn"),
    &"studio": preload("res://scenes/world/studio.tscn"),
    &"pr": preload("res://scenes/world/pr.tscn"),
    &"power": preload("res://scenes/world/power.tscn"),
    &"campus": preload("res://scenes/world/campus.tscn"),
}
## Couleur de secours si un view_id n'a pas encore de scene.
const FALLBACK_COLORS := {}
var _grid := GridMath.new(PROFILE.map_size)
var _views: Dictionary = {}


const DUST_COLOR := Color("#d8ccb2")
const CONFETTI_COLORS := [Color("#C6FF00"), Color("#FFC53D"), Color("#F4F1EA")]

var _fx_root: Node3D


func _ready() -> void:
    _fx_root = Node3D.new()
    _fx_root.name = "Fx"
    add_child(_fx_root)
    EventBus.resources_changed.connect(_refresh)
    EventBus.building_upgraded.connect(_on_upgraded)
    EventBus.building_placed.connect(_on_placed)
    EventBus.run_started.connect(_on_started)
    EventBus.game_loaded.connect(_on_loaded)
    _sync_views(false)


func _on_placed(_id: StringName, _cell: Vector2i, _level: int) -> void:
    _sync_views(true)


func _on_started(_seed: int) -> void:
    for cell in _views.keys():
        _remove_view(cell)
    _sync_views(false)


func _on_loaded(_slot: int, success: bool) -> void:
    if success:
        _sync_views(false)


func _remove_view(cell: Vector2i) -> void:
    var view: Node3D = _views[cell]
    remove_child(view)
    view.queue_free()
    _views.erase(cell)


func _refresh(snapshot: Dictionary) -> void:
    var overflow := _overflow_ratio(snapshot)
    var meter := int(snapshot.get("slop_meter", 50))
    for cell in _views:
        var building := GameState.get_building_at(cell)
        if building != null:
            _apply_state(_views[cell], building, overflow, meter)


func _sync_views(animate: bool) -> void:
    var snapshot := GameState.get_snapshot()
    var overflow := _overflow_ratio(snapshot)
    var meter := int(snapshot.get("slop_meter", 50))
    var live := {}
    for building in GameState.get_buildings():
        var data := LIBRARY.get_by_id(building.id)
        var view_id := data.view_id if data != null else building.id
        var view := _views.get(building.cell) as Node3D
        if view != null and view.get_meta("building_id") != building.id:
            _remove_view(building.cell)
            view = null
        var fresh := false
        if view == null:
            view = _create_view(view_id, building.footprint)
            view.set_meta("building_id", building.id)
            view.position = _grid.footprint_center(building.cell, building.footprint)
            add_child(view)
            fresh = true
        _apply_state(view, building, overflow, meter)
        if fresh and animate and _spawn_enabled:
            _pop(view)
        live[building.cell] = view
    for cell in _views.keys():
        if not live.has(cell):
            _remove_view(cell)
    _views = live


## Part du debit perdu parce que le hub ne suit pas. Zero si le marche est la
## vraie limite : le hub ne doit pas s'accuser a la place du marche.
func _overflow_ratio(snapshot: Dictionary) -> float:
    var waste := float(snapshot.get("waste_per_min", 0.0))
    var production := float(snapshot.get("slop_per_min", 0.0))
    var demand := float(snapshot.get("demand_per_min", 0.0))
    if waste <= 0.5 or production <= 0.5 or demand + 0.5 < production:
        return 0.0
    return clampf(waste / production, 0.05, 1.0)


## Une vue qui apparait nait petite puis prend sa taille, avec un nuage de poussiere.
func _pop(view: Node3D) -> void:
    view.scale = Vector3(0.7, 0.7, 0.7)
    var tween := view.create_tween()
    tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tween.tween_property(view, "scale", Vector3.ONE, 0.32)
    _burst(view.position, DUST_COLOR, 14, 0.6)


## Gerbe de petits cubes, jouee une seule fois.
func _burst(at: Vector3, color: Color, amount: int, lifetime: float) -> void:
    var particles := CPUParticles3D.new()
    particles.name = "Burst"
    particles.one_shot = true
    particles.emitting = false
    particles.amount = amount
    particles.lifetime = lifetime
    particles.explosiveness = 0.9
    particles.direction = Vector3.UP
    particles.spread = 70.0
    particles.gravity = Vector3(0.0, -7.0, 0.0)
    particles.initial_velocity_min = 1.4
    particles.initial_velocity_max = 3.2
    particles.scale_amount_min = 0.5
    particles.scale_amount_max = 1.1
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.12, 0.12, 0.12)
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 1.0
    mesh.material = material
    particles.mesh = mesh
    particles.position = at + Vector3(0.0, 0.3, 0.0)
    _fx_root.add_child(particles)
    particles.emitting = true
    var timer := get_tree().create_timer(lifetime + 0.6)
    timer.timeout.connect(particles.queue_free)


func _on_upgraded(_id: StringName, cell: Vector2i, _level: int) -> void:
    var view := _views.get(cell) as Node3D
    if view == null:
        return
    var color: Color = CONFETTI_COLORS[randi() % CONFETTI_COLORS.size()]
    _burst(view.position, color, 18, 0.8)
    var tween := view.create_tween()
    tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tween.tween_property(view, "scale", Vector3(1.06, 0.92, 1.06), 0.12)
    tween.tween_property(view, "scale", Vector3.ONE, 0.18)


## Les tests et les rechargements ne doivent pas jouer d'animation.
var _spawn_enabled := true


func _apply_state(view: Node3D, building: BuildingInstance, overflow: float, meter: int) -> void:
    var operating: bool = building.active and not building.burnout
    if _has_property(view, &"level") and int(view.get("level")) != building.level:
        view.set("level", building.level)
    if _has_property(view, &"active") and bool(view.get("active")) != operating:
        view.set("active", operating)
    if _has_property(view, &"overflow") and not is_equal_approx(float(view.get("overflow")), overflow):
        view.set("overflow", overflow)
    if _has_property(view, &"meter") and int(view.get("meter")) != meter:
        view.set("meter", meter)


## Vrai si la vue expose la propriete demandee. Les petites vues n'ont pas de niveau.
func _has_property(view: Node3D, property: StringName) -> bool:
    for entry: Dictionary in view.get_property_list():
        if entry.get("name") == property:
            return true
    return false


func _create_view(view_id: StringName, footprint: Vector2i) -> Node3D:
    if SCENES.has(view_id):
        return SCENES[view_id].instantiate() as Node3D
    # Volume provisoire dans l'emprise. Les modèles définitifs sont suivis dans #52.
    var holder := Node3D.new()
    var instance := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(footprint.x * 1.65, 0.75, footprint.y * 1.65)
    var material := StandardMaterial3D.new()
    material.albedo_color = FALLBACK_COLORS.get(view_id, Color("#F4F1EA"))
    material.roughness = 1.0
    box.material = material
    instance.mesh = box
    instance.position.y = box.size.y * 0.5
    holder.add_child(instance)
    return holder

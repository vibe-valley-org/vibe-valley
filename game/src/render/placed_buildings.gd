extends Node3D
## Les vues suivent le placement et se reconstruisent après chargement.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")
const SCENES := {
    &"desk": preload("res://scenes/world/bureau_agent.tscn"),
    &"rack": preload("res://scenes/world/rack.tscn"),
}
const FALLBACK_COLORS := {&"hub": BureauAgentView.GOLD, &"bean": BureauAgentView.LIME}
var _grid := GridMath.new(PROFILE.map_size)
var _views: Dictionary = {}


func _ready() -> void:
    EventBus.building_placed.connect(_on_building_placed)
    EventBus.building_upgraded.connect(_on_building_upgraded)
    EventBus.run_started.connect(_on_run_started)
    EventBus.game_loaded.connect(_on_game_loaded)
    EventBus.resources_changed.connect(_refresh_activity)
    _sync_views()


func _on_building_placed(building_id: StringName, cell: Vector2i, _level: int) -> void:
    for building in GameState.get_buildings():
        if building.cell == cell and building.id == building_id:
            _ensure_view(building)
            return


func _on_building_upgraded(_building_id: StringName, cell: Vector2i, level: int) -> void:
    if _views.has(cell) and _views[cell].animated:
        _views[cell].view.set("level", level)


func _on_run_started(_seed: int) -> void:
    for cell in _views.keys():
        _remove_view(cell)
    _sync_views()


func _on_game_loaded(_slot: int, success: bool) -> void:
    if success:
        _sync_views()


func _sync_views() -> void:
    var live := {}
    for building in GameState.get_buildings():
        live[building.cell] = true
        _ensure_view(building)
    for cell in _views.keys():
        if not live.has(cell):
            _remove_view(cell)


func _ensure_view(building: BuildingInstance) -> void:
    if _views.has(building.cell):
        if _views[building.cell].building == building:
            return
        _remove_view(building.cell)

    var data := LIBRARY.get_by_id(building.id)
    var view_id := data.view_id if data != null else building.id
    var view := _create_view(view_id, building.footprint)
    var animated := SCENES.has(view_id)
    if animated:
        view.set("level", building.level)
        view.set("active", building.active and not building.burnout)
    view.position = _grid.footprint_center(building.cell, building.footprint)
    add_child(view)
    _views[building.cell] = {"building": building, "view": view, "animated": animated}


func _remove_view(cell: Vector2i) -> void:
    var view: Node3D = _views[cell].view
    remove_child(view)
    view.queue_free()
    _views.erase(cell)


func _refresh_activity(_snapshot: Dictionary) -> void:
    for entry in _views.values():
        if not entry.animated:
            continue
        # L'inventaire expose les instances en lecture seule. La simulation
        # modifie leur état en place pendant la veille et le burnout.
        var building: BuildingInstance = entry.building
        var operating := building.active and not building.burnout
        if entry.view.get("active") != operating:
            entry.view.set("active", operating)


func _create_view(view_id: StringName, footprint: Vector2i) -> Node3D:
    if SCENES.has(view_id):
        return SCENES[view_id].instantiate() as Node3D
    # Volume provisoire dans l'emprise. Les modèles définitifs sont suivis dans #52.
    var holder := Node3D.new()
    var instance := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(
        footprint.x * GridMath.CELL_SIZE, 0.75, footprint.y * GridMath.CELL_SIZE
    )
    var material := StandardMaterial3D.new()
    material.albedo_color = FALLBACK_COLORS.get(view_id, BureauAgentView.CLOUD)
    material.roughness = 1.0
    box.material = material
    instance.mesh = box
    instance.position.y = box.size.y * 0.5
    holder.add_child(instance)
    return holder

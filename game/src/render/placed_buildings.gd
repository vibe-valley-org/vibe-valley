extends Node3D
## Les vues suivent le placement et se reconstruisent après chargement.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")
const SCENES := {
    &"desk": preload("res://scenes/world/bureau_agent.tscn"),
    &"rack": preload("res://scenes/world/rack.tscn"),
}
const FALLBACK_COLORS := {&"hub": Color("#FFC53D"), &"bean": Color("#C6FF00")}
var _grid := GridMath.new(PROFILE.map_size)
var _views: Dictionary = {}


func _ready() -> void:
    EventBus.resources_changed.connect(_refresh)
    _refresh({})


func _refresh(_snapshot: Dictionary) -> void:
    var live := {}
    for building in GameState.get_buildings():
        var data := LIBRARY.get_by_id(building.id)
        var view_id := data.view_id if data != null else building.id
        var view := _views.get(building.cell) as Node3D
        if view != null and view.get_meta("building_id") != building.id:
            view.queue_free()
            view = null
        if view == null:
            view = _create_view(view_id, building.footprint)
            view.set_meta("building_id", building.id)
            view.position = _grid.footprint_center(building.cell, building.footprint)
            add_child(view)
        if SCENES.has(view_id):
            if view.get("level") != building.level:
                view.set("level", building.level)
            var operating: bool = building.active and not building.burnout
            if view.get("active") != operating:
                view.set("active", operating)
        live[building.cell] = view
    for cell in _views:
        if not live.has(cell):
            _views[cell].queue_free()
    _views = live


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

extends Node3D
## Dessine le sol amenage : une bordure pavee autour de chaque batiment et un
## chemin entre chaque bureau et le hub. Les agents suivent deja ces lignes ;
## sans revetement, ils marchent sur l'herbe et la ville ne se lit pas.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")

const PAD_MARGIN := 0.7
const PATH_WIDTH := 0.9
const MAX_PATHS := 24
const PAVING := Color("#b8b0a0")
const PATH := Color("#a49a88")

var _grid := GridMath.new(PROFILE.map_size)
var _path_count := 0
var _mesh_instance: MeshInstance3D
var _queued := false


func _ready() -> void:
    _mesh_instance = MeshInstance3D.new()
    _mesh_instance.name = "Paths"
    add_child(_mesh_instance)
    EventBus.building_placed.connect(_on_layout_changed)
    EventBus.building_upgraded.connect(_on_layout_changed)
    EventBus.game_loaded.connect(_on_game_loaded)
    EventBus.run_started.connect(_on_run_started)
    _queue_rebuild()


func get_path_count() -> int:
    return _path_count


func _on_layout_changed(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
    _queue_rebuild()


func _on_game_loaded(_slot: int, success: bool) -> void:
    if success:
        _queue_rebuild()


func _on_run_started(_seed: int) -> void:
    _queue_rebuild()


func _queue_rebuild() -> void:
    if _queued:
        return
    _queued = true
    call_deferred("_rebuild")


func _rebuild() -> void:
    _queued = false
    var builder := FlatMeshBuilder.new()
    var desks: Array[Vector3] = []
    var hubs: Array[Vector3] = []

    for building in GameState.get_buildings():
        var data := LIBRARY.get_by_id(building.id)
        if data == null:
            continue
        var center := _grid.footprint_center(building.cell, building.footprint)
        builder.add_box(
            center + Vector3(0.0, 0.015, 0.0),
            Vector3(
                float(building.footprint.x) * GridMath.CELL_SIZE + PAD_MARGIN,
                0.03,
                float(building.footprint.y) * GridMath.CELL_SIZE + PAD_MARGIN
            ),
            &"pad"
        )
        if data.production_kind == "slop":
            desks.append(center)
        elif data.production_kind == "hub":
            hubs.append(center)

    _path_count = 0
    if not desks.is_empty() and not hubs.is_empty():
        for desk in desks:
            if _path_count >= MAX_PATHS:
                break
            var hub := _nearest(desk, hubs)
            _add_path(builder, desk, hub)
            _path_count += 1

    _mesh_instance.mesh = builder.commit(
        {&"pad": _matte(PAVING), &"path": _matte(PATH), &"ink": _matte(PATH)}
    )


## Chemin droit, decoupe en segments pour suivre la grille.
func _add_path(builder: FlatMeshBuilder, from: Vector3, to: Vector3) -> void:
    var delta := Vector3(to.x - from.x, 0.0, to.z - from.z)
    var length := delta.length()
    if length < 3.0:
        return
    var direction := delta / length
    var steps := maxi(2, int(ceil(length / 1.5)))
    for index in steps:
        var t := (float(index) + 0.5) / float(steps)
        var point := from + delta * t
        point.y = 0.02
        builder.add_box(
            point,
            Vector3(PATH_WIDTH, 0.03, length / float(steps) + 0.05),
            &"path",
            Basis(Vector3.UP, atan2(direction.x, direction.z))
        )


func _nearest(origin: Vector3, candidates: Array[Vector3]) -> Vector3:
    var best := candidates[0]
    var best_distance := origin.distance_squared_to(best)
    for candidate in candidates:
        var distance := origin.distance_squared_to(candidate)
        if distance < best_distance:
            best_distance = distance
            best = candidate
    return best


func _matte(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 1.0
    material.metallic = 0.0
    return material

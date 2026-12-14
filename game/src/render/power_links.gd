extends Node3D
## Trace les cables qui alimentent les bureaux depuis les racks GPU.
##
## Sans liaison visible, un rack n'est qu'un chiffre dans le HUD. Chaque rack
## relie les deux bureaux les plus proches avec une goulotte au sol, et des
## paquets lumineux parcourent la goulotte pour montrer le compute en circulation.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")

const MAX_LINKS := 16
const DESKS_PER_RACK := 2
const SEGMENT_LENGTH := 0.7
const CABLE_HEIGHT := 0.09
const CABLE_ARC := 0.05
const PACKETS_PER_LINK := 2
const LOW := Color("#0B1026")
const LIME := Color("#C6FF00")
const OFFLINE := Color("#3A3F52")

var _grid := GridMath.new(PROFILE.map_size)
var _links: Array[Dictionary] = []
var _packets: Array[Dictionary] = []
var _snapshot: Dictionary = {}
var _rebuild_queued := false
var _phase := 0.0
var _mesh_instance: MeshInstance3D
var _packet_mesh: BoxMesh
var _cable_material: StandardMaterial3D
var _packet_material: StandardMaterial3D


func _ready() -> void:
    _build_resources()
    _mesh_instance = MeshInstance3D.new()
    _mesh_instance.name = "Cables"
    add_child(_mesh_instance)

    EventBus.building_placed.connect(_on_layout_changed)
    EventBus.building_upgraded.connect(_on_layout_changed)
    EventBus.resources_changed.connect(_on_resources_changed)
    EventBus.game_loaded.connect(_on_game_loaded)
    EventBus.run_started.connect(_on_run_started)
    _queue_rebuild()


## Nombre de liaisons tracees, expose aux tests.
func get_link_count() -> int:
    return _links.size()


func get_link_points(index: int) -> PackedVector3Array:
    return _links[index]["points"]


func _on_layout_changed(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
    _queue_rebuild()


func _on_resources_changed(snapshot: Dictionary) -> void:
    _snapshot = snapshot
    if _links.is_empty():
        _queue_rebuild()


func _on_game_loaded(_slot: int, success: bool) -> void:
    if success:
        _queue_rebuild()


func _on_run_started(_seed: int) -> void:
    _queue_rebuild()


func _queue_rebuild() -> void:
    if _rebuild_queued:
        return
    _rebuild_queued = true
    call_deferred("_rebuild")


func _rebuild() -> void:
    _rebuild_queued = false
    _clear_packets()
    _links.clear()

    var racks: Array[Vector3] = []
    var desks: Array[Vector3] = []
    for building in GameState.get_buildings():
        var data := LIBRARY.get_by_id(building.id)
        if data == null:
            continue
        var center := _grid.footprint_center(building.cell, building.footprint)
        if data.production_kind == "compute":
            racks.append(center)
        elif data.production_kind == "slop":
            desks.append(center)

    if racks.is_empty() or desks.is_empty():
        _mesh_instance.mesh = null
        return

    for rack in racks:
        if _links.size() >= MAX_LINKS:
            break
        var targets := _nearest(rack, desks, DESKS_PER_RACK)
        for desk in targets:
            var points := _path_between(rack, desk)
            _links.append({"points": points, "length": _path_length(points)})
    _build_mesh()
    _build_packets()


func _nearest(origin: Vector3, candidates: Array[Vector3], count: int) -> Array[Vector3]:
    var sorted := candidates.duplicate()
    sorted.sort_custom(
        func(a: Vector3, b: Vector3) -> bool:
            return origin.distance_squared_to(a) < origin.distance_squared_to(b)
    )
    var result: Array[Vector3] = []
    for index in mini(count, sorted.size()):
        result.append(sorted[index])
    return result


func _path_between(from: Vector3, to: Vector3) -> PackedVector3Array:
    var direction := (to - from)
    var distance := direction.length()
    var steps := maxi(2, int(ceil(distance / SEGMENT_LENGTH)))
    var points := PackedVector3Array()
    for index in steps + 1:
        var t := float(index) / float(steps)
        var point := from.lerp(to, t)
        point.y = CABLE_HEIGHT + sin(t * PI) * CABLE_ARC
        points.append(point)
    return points


func _path_length(points: PackedVector3Array) -> float:
    var total := 0.0
    for index in range(1, points.size()):
        total += points[index - 1].distance_to(points[index])
    return maxf(total, 0.01)


func _build_mesh() -> void:
    var builder := FlatMeshBuilder.new()
    for link in _links:
        var points: PackedVector3Array = link["points"]
        for index in range(1, points.size()):
            var a := points[index - 1]
            var b := points[index]
            var segment := b - a
            var basis := Basis.looking_at(segment.normalized(), Vector3.UP)
            builder.add_box(
                (a + b) * 0.5,
                Vector3(0.11, 0.05, segment.length() + 0.02),
                &"cable",
                basis
            )
    var mesh := builder.commit({&"cable": _cable_material, &"ink": _cable_material})
    _mesh_instance.mesh = mesh


func _build_packets() -> void:
    for index in _links.size():
        for order in PACKETS_PER_LINK:
            var packet := MeshInstance3D.new()
            packet.name = "Packet"
            packet.mesh = _packet_mesh
            packet.material_override = _packet_material
            packet.visible = false
            add_child(packet)
            _packets.append(
                {
                    "node": packet,
                    "link": index,
                    "offset": float(order) / float(PACKETS_PER_LINK),
                }
            )


func _clear_packets() -> void:
    for entry in _packets:
        var node: MeshInstance3D = entry["node"]
        if is_instance_valid(node):
            node.queue_free()
    _packets.clear()


func _process(delta: float) -> void:
    if _packets.is_empty():
        return
    var speed := float(_snapshot.get("speed", 1.0))
    var computing := float(_snapshot.get("compute_per_min", 0.0)) > 0.0
    _packet_material.albedo_color = LIME if computing else OFFLINE
    _packet_material.emission_energy_multiplier = 0.9 if computing else 0.0
    if speed <= 0.0 or not computing:
        for entry in _packets:
            (entry["node"] as Node3D).visible = false
        return

    _phase = fmod(_phase + delta * (0.35 + 0.15 * speed), 1.0)
    for entry in _packets:
        var node: MeshInstance3D = entry["node"]
        var link: Dictionary = _links[int(entry["link"])]
        var t := fmod(_phase * speed + float(entry["offset"]), 1.0)
        node.position = _sample(link["points"], t)
        node.visible = true


func _sample(points: PackedVector3Array, t: float) -> Vector3:
    var count := points.size() - 1
    if count <= 0:
        return points[0]
    var scaled := clampf(t, 0.0, 1.0) * float(count)
    var index := mini(int(scaled), count - 1)
    var local := scaled - float(index)
    return points[index].lerp(points[index + 1], local)


func _build_resources() -> void:
    _packet_mesh = BoxMesh.new()
    _packet_mesh.size = Vector3(0.16, 0.1, 0.16)

    _cable_material = StandardMaterial3D.new()
    _cable_material.albedo_color = LOW
    _cable_material.roughness = 0.85
    _cable_material.metallic = 0.0

    _packet_material = StandardMaterial3D.new()
    _packet_material.albedo_color = LIME
    _packet_material.roughness = 0.6
    _packet_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    _packet_material.emission_enabled = true
    _packet_material.emission = LIME
    _packet_material.emission_energy_multiplier = 0.9

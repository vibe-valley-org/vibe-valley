class_name RackView
extends Node3D
## Vue 3D du rack GPU, emprise 2 x 2 cases.
##
## Le mesh est construit en GDScript, sans texture ni ressource binaire. La
## silhouette reste sous le budget de 1 500 triangles. Les niveaux 2 à 5
## activent des props déjà construits : un étage GPU, des câbles, un radiateur
## puis des néons. L'état en veille éteint les LED et allume un témoin ambre,
## sans dupliquer de mesh. L'ancre `CableAnchor` réserve le futur câble vers la
## sous-station, côté est.

const FOOTPRINT := Vector2i(2, 2)
const MIN_LEVEL := 1
const MAX_LEVEL := 5
const TRIANGLE_BUDGET := 1500

const CLOUD := Color("f4f1ea")
const BEIGE := Color("d8ccb2")
const INK := Color("0b1026")
const GOLD := Color("ffc53d")
const LIME := Color("c6ff00")
const STANDBY := Color("2a2e36")
const DECAY := Color("7a6a45")
const FADED := Color("8d8d88")
const CABLE_ANCHOR_POSITION := Vector3(1.95, 0.35, 0.0)

const LED_ENERGY := 0.8
const NEON_ENERGY := 0.9
const STATUS_ENERGY := 1.0

@export_range(1, 5) var level := MIN_LEVEL:
    set(value):
        level = clampi(value, MIN_LEVEL, MAX_LEVEL)
        if _built:
            _apply_level()

@export var active := true:
    set(value):
        active = value
        if _built:
            _apply_active()

var _built := false
var _levels: Array[MeshInstance3D] = []
var _triangles: Dictionary = {}
var _materials: Dictionary = {}
var _led_material: StandardMaterial3D
var _neon_material: StandardMaterial3D
var _status_material: StandardMaterial3D
var _gold_material: StandardMaterial3D
var _cloud_material: StandardMaterial3D
## Ventilateurs qui tournent : la preuve visible que le rack calcule.
var _fans: Array[Node3D] = []
var _pulse := 0.0


func _ready() -> void:
    if _built:
        return
    _build_materials()
    _build_base()
    for level_value in range(MIN_LEVEL + 1, MAX_LEVEL + 1):
        _build_level(level_value)
    _add_cable_anchor()
    _add_fans()
    _built = true
    _apply_level()
    _apply_active()


## Nombre de triangles réellement visibles pour le niveau courant.
func get_triangle_count() -> int:
    var total := 0
    for instance: MeshInstance3D in _triangles:
        if instance.visible:
            total += int(_triangles[instance])
    return total


## Ancre du futur câble de liaison vers une sous-station adjacente.
func get_cable_anchor() -> Marker3D:
    return get_node_or_null(^"CableAnchor") as Marker3D


func _build_materials() -> void:
    _materials[&"ink"] = _matte(INK, 0.85)
    _cloud_material = _matte(CLOUD, 0.9)
    _materials[&"cloud"] = _cloud_material
    _materials[&"beige"] = _matte(BEIGE, 0.92)
    _gold_material = _matte(GOLD, 0.6)
    _materials[&"gold"] = _gold_material
    _led_material = _emissive(LIME, LED_ENERGY)
    _materials[&"led"] = _led_material
    _neon_material = _emissive(LIME, NEON_ENERGY)
    _materials[&"neon"] = _neon_material
    _status_material = _emissive(LIME, STATUS_ENERGY)
    _materials[&"status"] = _status_material


func _build_base() -> void:
    var builder := FlatMeshBuilder.new()
    builder.add_box(Vector3(0, 0.06, 0), Vector3(2.7, 0.12, 1.9), &"beige")
    builder.add_box(Vector3(0, 1.42, 0), Vector3(2.4, 2.6, 1.7), &"ink")
    builder.add_box(Vector3(0, 2.78, 0), Vector3(2.55, 0.12, 1.85), &"cloud")
    builder.add_box(Vector3(0, 2.58, 0.86), Vector3(2.15, 0.18, 0.08), &"cloud")
    builder.add_box(Vector3(-0.8, 2.58, 0.91), Vector3(0.22, 0.1, 0.03), &"gold")
    builder.add_box(Vector3(0.2, 2.58, 0.91), Vector3(0.7, 0.07, 0.03), &"status")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 1.16, 1.42, 0.82), Vector3(0.08, 2.45, 0.1), &"cloud")
    for index in 3:
        _add_gpu_tray(builder, 0.5 + index * 0.43)
    for side in [-1.0, 1.0]:
        _add_fan(builder, side * 0.52, 2.22)
    _add_group("Base", builder)


func _build_level(level_value: int) -> void:
    var builder := FlatMeshBuilder.new()
    match level_value:
        2:
            _build_gpu_shelf(builder)
        3:
            _build_cables(builder)
        4:
            _build_radiator(builder)
        5:
            _build_neon(builder)
    var instance := _add_group("Level%d" % level_value, builder)
    _levels.append(instance)


func _build_gpu_shelf(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(-1.5, 0.75, 0), Vector3(0.6, 1.3, 1.5), &"ink")
    builder.add_box(Vector3(-1.5, 1.43, 0), Vector3(0.66, 0.08, 1.56), &"cloud")
    for index in 2:
        var y := 0.45 + index * 0.5
        builder.add_box(Vector3(-1.5, y, 0.76), Vector3(0.5, 0.26, 0.08), &"gold")
        builder.add_box(Vector3(-1.5, y, 0.81), Vector3(0.34, 0.06, 0.03), &"ink")
        builder.add_box(Vector3(-1.5, y + 0.06, 0.83), Vector3(0.07, 0.07, 0.03), &"led")


func _build_cables(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(1.06, 1.3, 0.93), Vector3(0.18, 2.3, 0.08), &"ink")
    for index in 3:
        builder.add_box(
            Vector3(0.99 + index * 0.07, 1.3, 0.99),
            Vector3(0.05, 2.15, 0.05),
            &"gold" if index != 1 else &"ink"
        )
    for y in [0.8, 1.8]:
        builder.add_box(Vector3(1.06, y, 1.0), Vector3(0.26, 0.06, 0.04), &"cloud")
    builder.add_box(Vector3(1.3, 0.16, 0.9), Vector3(0.3, 0.16, 0.2), &"ink")
    builder.add_box(Vector3(1.62, 0.06, 0.9), Vector3(0.7, 0.12, 0.14), &"gold")
    builder.add_box(Vector3(1.62, 0.06, 0.45), Vector3(0.14, 0.12, 1.0), &"gold")
    builder.add_box(Vector3(1.75, 0.06, 0), Vector3(0.3, 0.12, 0.14), &"gold")
    builder.add_box(Vector3(1.9, 0.2, 0), Vector3(0.16, 0.4, 0.34), &"beige")
    builder.add_box(Vector3(1.9, 0.2, 0.18), Vector3(0.06, 0.24, 0.03), &"led")


func _build_radiator(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 2.92, 0), Vector3(2.3, 0.16, 1.5), &"ink")
    builder.add_box(Vector3(0, 3.5, 0), Vector3(2.3, 0.1, 1.5), &"cloud")
    for index in 4:
        builder.add_box(
            Vector3(-0.69 + index * 0.46, 3.23, 0),
            Vector3(0.12, 0.5, 1.4),
            &"cloud"
        )
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 1.16, 3.23, 0), Vector3(0.1, 0.6, 1.5), &"beige")
        builder.add_box(Vector3(side * 0.5, 3.62, 0), Vector3(0.5, 0.12, 0.5), &"ink")
        builder.add_box(Vector3(side * 0.5, 3.69, 0), Vector3(0.34, 0.04, 0.34), &"cloud")
        builder.add_box(Vector3(side * 0.5, 3.72, 0), Vector3(0.1, 0.04, 0.1), &"gold")


func _build_neon(builder: FlatMeshBuilder) -> void:
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 1.25, 1.5, 0.95), Vector3(0.1, 2.4, 0.08), &"neon")
    builder.add_box(Vector3(0, 0.3, 0.95), Vector3(2.5, 0.08, 0.08), &"neon")
    builder.add_box(Vector3(0, 2.86, 0.95), Vector3(2.5, 0.1, 0.08), &"neon")
    builder.add_box(Vector3(0, 3.75, 0), Vector3(0.1, 0.5, 0.1), &"ink")
    builder.add_box(Vector3(0, 4.05, 0), Vector3(0.22, 0.22, 0.22), &"neon")


func _add_gpu_tray(builder: FlatMeshBuilder, y: float) -> void:
    builder.add_box(Vector3(0, y, 0.86), Vector3(1.85, 0.32, 0.12), &"gold")
    builder.add_box(Vector3(0, y, 0.93), Vector3(1.55, 0.08, 0.03), &"ink")
    builder.add_box(Vector3(0.7, y + 0.07, 0.94), Vector3(0.07, 0.07, 0.03), &"led")
    builder.add_box(Vector3(0.84, y + 0.07, 0.94), Vector3(0.07, 0.07, 0.03), &"led")


func _add_fan(builder: FlatMeshBuilder, x: float, y: float) -> void:
    builder.add_box(Vector3(x, y, 0.88), Vector3(0.42, 0.42, 0.08), &"ink")
    builder.add_box(Vector3(x, y, 0.93), Vector3(0.32, 0.32, 0.04), &"cloud")
    for offset in [-0.08, 0.0, 0.08]:
        builder.add_box(Vector3(x, y + offset, 0.955), Vector3(0.3, 0.04, 0.02), &"ink")
    builder.add_box(Vector3(x, y, 0.96), Vector3(0.08, 0.08, 0.02), &"gold")


func _add_group(node_name: String, builder: FlatMeshBuilder) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.name = node_name
    instance.mesh = builder.commit(_materials)
    add_child(instance)
    _triangles[instance] = builder.triangle_count()
    return instance


func _add_cable_anchor() -> void:
    var anchor := Marker3D.new()
    anchor.name = "CableAnchor"
    anchor.position = CABLE_ANCHOR_POSITION
    add_child(anchor)


## Deux ventilateurs animes, un par entree d'air de facade.
func _add_fans() -> void:
    for side in [-1.0, 1.0]:
        var hub := Node3D.new()
        hub.name = "Fan%d" % int(side)
        hub.position = Vector3(side * 0.52, 2.22, 0.93)
        add_child(hub)
        for blade in 3:
            var mesh_instance := MeshInstance3D.new()
            var box := BoxMesh.new()
            box.size = Vector3(0.26, 0.05, 0.02)
            mesh_instance.mesh = box
            mesh_instance.material_override = _gold_material
            mesh_instance.rotation.z = TAU * float(blade) / 3.0
            hub.add_child(mesh_instance)
        _fans.append(hub)


## Souffle du rack : LED qui battent, ventilateurs qui tournent.
func _process(delta: float) -> void:
    _pulse = fmod(_pulse + delta, TAU)
    _led_material.emission_energy_multiplier = LED_ENERGY * (0.55 + 0.45 * sin(_pulse * 4.0))
    for fan in _fans:
        fan.rotation.z += delta * 9.0


func _apply_level() -> void:
    for index in _levels.size():
        _levels[index].visible = index + MIN_LEVEL + 1 <= level


func _apply_active() -> void:
    set_process(active)
    _led_material.emission_energy_multiplier = LED_ENERGY if active else 0.0
    _led_material.albedo_color = LIME if active else STANDBY
    _neon_material.emission_energy_multiplier = NEON_ENERGY if active else 0.0
    _neon_material.albedo_color = LIME if active else STANDBY
    _gold_material.albedo_color = GOLD if active else DECAY
    _cloud_material.albedo_color = CLOUD if active else FADED
    _status_material.emission = LIME if active else GOLD
    _status_material.albedo_color = LIME if active else GOLD


func _matte(color: Color, roughness: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    material.metallic = 0.0
    return material


func _emissive(color: Color, energy: float) -> StandardMaterial3D:
    var material := _matte(color, 0.65)
    material.emission_enabled = true
    material.emission = color
    material.emission_energy_multiplier = energy
    return material

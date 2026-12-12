extends Node3D
## Scène de démonstration du bureau d'agent.
##
## Affiche les cinq niveaux sur deux rangées, puis une copie niveau 5 en veille.
## Chaque bâtiment est posé sur une dalle de 4 m qui matérialise l'emprise
## 2 x 2, et des pips sur la dalle indiquent le niveau : lime allumés, ardoise en veille.

const BUILDING: PackedScene = preload("res://scenes/world/bureau_agent.tscn")
const MAX_LEVEL := 5
const COLUMN_SPACING := 5.2
const ROW_SPACING := 5.6
const COLUMN_COUNT := 3
const PAD_SIZE := 4.0
const PIP_COLOR := Color(0.55, 1.0, 0.32)
const PIP_OFF_COLOR := Color(0.24, 0.26, 0.22)
const PAD_COLOR := Color(0.14, 0.16, 0.2)
const PIP_GROUP := &"demo_pips"

var _pad_material: StandardMaterial3D
var _pip_material: StandardMaterial3D
var _pip_off_material: StandardMaterial3D
var _pip_base_material: StandardMaterial3D


func _ready() -> void:
    _pad_material = _matte(PAD_COLOR)
    _pip_material = _matte(PIP_COLOR)
    _pip_off_material = _matte(PIP_OFF_COLOR)
    _pip_base_material = _matte(Color(0.14, 0.16, 0.2))

    _spawn(0, 0, 1, true)
    _spawn(1, 0, 2, true)
    _spawn(2, 0, 3, true)
    _spawn(0, 1, 4, true)
    _spawn(1, 1, 5, true)
    _spawn(2, 1, MAX_LEVEL, false)


func _spawn(column: int, row: int, level: int, powered: bool) -> void:
    var x := (float(column) - float(COLUMN_COUNT - 1) * 0.5) * COLUMN_SPACING
    var z := (float(row) - 0.5) * ROW_SPACING
    var origin := Vector3(x, 0.0, z)
    _add_box(origin + Vector3(0.0, 0.01, 0.0), Vector3(PAD_SIZE, 0.02, PAD_SIZE), _pad_material)
    _add_pips(origin, level, powered)

    var building := BUILDING.instantiate() as BureauAgentView
    building.level = level
    building.active = powered
    building.position = origin + Vector3(0.0, 0.02, 0.0)
    add_child(building)


func _add_pips(origin: Vector3, level: int, powered: bool) -> void:
    var material := _pip_material if powered else _pip_off_material
    _add_box(origin + Vector3(1.55, 0.145, 1.55), Vector3(0.3, 0.05, 0.3), _pip_base_material)
    for index in level:
        var offset := Vector3(1.55, 0.23 + float(index) * 0.16, 1.55)
        var pip := _add_box(origin + offset, Vector3(0.22, 0.1, 0.22), material)
        pip.set_meta(&"origin", origin)
        pip.add_to_group(PIP_GROUP)


func _add_box(center: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.material_override = material
    instance.position = center
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(instance)
    return instance


func _matte(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 1.0
    material.metallic = 0.0
    return material

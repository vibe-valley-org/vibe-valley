extends Node3D
## Scène de démonstration du bureau d'agent.
##
## Affiche les cinq niveaux sur deux rangées, puis une copie niveau 5 en veille.
## Chaque bâtiment est posé sur une dalle de 4 m qui matérialise l'emprise
## 2 x 2, et des pips au sol indiquent le niveau : verts allumés, ardoise en veille.

const BUILDING: PackedScene = preload("res://scenes/world/bureau_agent.tscn")
const MAX_LEVEL := 5
const COLUMN_SPACING := 5.2
const ROW_SPACING := 5.6
const COLUMN_COUNT := 3
const PAD_SIZE := 4.0
const PIP_COLOR := Color("c6ff00")
const PIP_OFF_COLOR := Color("475066")

var _pad_material: StandardMaterial3D
var _pip_material: StandardMaterial3D
var _pip_off_material: StandardMaterial3D


func _ready() -> void:
    _pad_material = _matte(Color("323a4a"))
    _pip_material = _matte(PIP_COLOR)
    _pip_off_material = _matte(PIP_OFF_COLOR)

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
    _add_box(origin + Vector3(2.16, 0.025, 1.5), Vector3(0.34, 0.05, 0.34), _pad_material)
    for index in level:
        var offset := Vector3(2.16, 0.1 + float(index) * 0.2, 1.5)
        _add_box(origin + offset, Vector3(0.26, 0.12, 0.26), material)


func _add_box(center: Vector3, size: Vector3, material: Material) -> void:
    var mesh := BoxMesh.new()
    mesh.size = size
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.material_override = material
    instance.position = center
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(instance)


func _matte(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 1.0
    material.metallic = 0.0
    return material

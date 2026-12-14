class_name BeanBagView
extends Node3D
## Vue 3D du bean bag, emprise 2 x 2 cases.
##
## C'est le batiment de confort : sa silhouette doit sentir la pause. Pouf
## ecrase, tapis rond, lampe de sol et mug pose. Le bonus d'adjacence se lit
## comme un coin detente, pas comme une machine.

const FOOTPRINT := Vector2i(2, 2)
const TRIANGLE_BUDGET := 900

const CLOUD := Color("f4f1ea")
const BEIGE := Color("d8ccb2")
const INK := Color("0b1026")
const GOLD := Color("ffc53d")
const LIME := Color("c6ff00")
const STANDBY := Color("3a3f52")

@export var active := true:
    set(value):
        active = value
        if _built:
            _apply_active()

var _built := false
var _triangles := 0
var _materials: Dictionary = {}
var _bulb_material: StandardMaterial3D
var _lime_material: StandardMaterial3D


func _ready() -> void:
    if _built:
        return
    _build_materials()
    _build()
    _built = true
    _apply_active()


func get_triangle_count() -> int:
    return _triangles


func _build_materials() -> void:
    _materials[&"ink"] = _matte(INK, 0.85)
    _materials[&"cloud"] = _matte(CLOUD, 0.9)
    _materials[&"beige"] = _matte(BEIGE, 0.95)
    _materials[&"gold"] = _matte(GOLD, 0.7)
    _lime_material = _matte(LIME, 0.8)
    _materials[&"lime"] = _lime_material
    _bulb_material = _emissive(LIME, 0.6)
    _materials[&"bulb"] = _bulb_material


func _build() -> void:
    var builder := FlatMeshBuilder.new()
    _add_rug(builder)
    _add_pouf(builder)
    _add_lamp(builder)
    _add_side_table(builder)
    _add_cushions(builder)
    var instance := MeshInstance3D.new()
    instance.name = "BeanBag"
    instance.mesh = builder.commit(_materials)
    add_child(instance)
    _triangles = builder.triangle_count()


## Tapis clair, bordure or, un seul trait lime pour rappeler la charte.
func _add_rug(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 0.02, 0), Vector3(3.4, 0.04, 3.4), &"ink")
    builder.add_box(Vector3(0, 0.045, 0), Vector3(3.0, 0.02, 3.0), &"beige")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 1.46, 0.05, 0), Vector3(0.1, 0.04, 2.94), &"gold")
        builder.add_box(Vector3(0, 0.05, side * 1.46), Vector3(2.94, 0.04, 0.1), &"gold")
    builder.add_box(Vector3(0, 0.05, 1.52), Vector3(2.9, 0.03, 0.04), &"lime")


## Pouf : trois couches qui s'affaissent, coussin clair et traversin lime.
func _add_pouf(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(-0.25, 0.19, 0.2), Vector3(1.55, 0.34, 1.5), &"gold")
    builder.add_box(
        Vector3(-0.25, 0.4, 0.15),
        Vector3(1.34, 0.24, 1.3),
        &"gold",
        Basis(Vector3.RIGHT, deg_to_rad(7.0))
    )
    builder.add_box(
        Vector3(-0.28, 0.55, 0.02),
        Vector3(1.06, 0.18, 1.04),
        &"gold",
        Basis(Vector3.LEFT, deg_to_rad(11.0))
    )
    builder.add_box(
        Vector3(-0.28, 0.64, -0.02),
        Vector3(0.86, 0.1, 0.86),
        &"cloud",
        Basis(Vector3.RIGHT, deg_to_rad(-13.0))
    )
    builder.add_box(
        Vector3(-0.28, 0.72, 0.42),
        Vector3(0.62, 0.14, 0.3),
        &"lime",
        Basis(Vector3.RIGHT, deg_to_rad(-24.0))
    )
    builder.add_box(Vector3(-0.25, 0.06, 0.2), Vector3(1.6, 0.06, 1.55), &"ink")


## Lampe de sol : pied, bras, abat-jour conique et bulbe allumee.
func _add_lamp(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(1.3, 0.05, -1.15), Vector3(0.46, 0.08, 0.46), &"ink")
    builder.add_box(Vector3(1.3, 0.85, -1.15), Vector3(0.08, 1.6, 0.08), &"ink")
    builder.add_box(Vector3(1.3, 1.62, -1.15), Vector3(0.5, 0.12, 0.5), &"gold")
    builder.add_box(Vector3(1.3, 1.78, -1.15), Vector3(0.34, 0.2, 0.34), &"gold")
    builder.add_box(Vector3(1.3, 1.66, -1.15), Vector3(0.3, 0.04, 0.3), &"bulb")
    builder.add_box(Vector3(1.3, 0.3, -1.15), Vector3(0.3, 0.05, 0.3), &"gold")


## Table basse beige, mug et petite plante grasse.
func _add_side_table(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(-1.2, 0.34, -0.85), Vector3(0.85, 0.06, 0.85), &"beige")
    builder.add_box(Vector3(-1.2, 0.18, -0.85), Vector3(0.09, 0.34, 0.09), &"ink")
    builder.add_box(Vector3(-1.2, 0.02, -0.85), Vector3(0.46, 0.05, 0.46), &"ink")
    builder.add_box(Vector3(-1.45, 0.45, -1.0), Vector3(0.18, 0.16, 0.18), &"cloud")
    builder.add_box(Vector3(-1.45, 0.54, -1.0), Vector3(0.05, 0.04, 0.05), &"lime")
    builder.add_box(Vector3(-0.95, 0.41, -0.72), Vector3(0.14, 0.08, 0.14), &"gold")


## Deux coussins jetes au sol.
func _add_cushions(builder: FlatMeshBuilder) -> void:
    builder.add_box(
        Vector3(0.8, 0.1, 1.25),
        Vector3(0.52, 0.14, 0.52),
        &"cloud",
        Basis(Vector3.UP, deg_to_rad(22.0))
    )
    builder.add_box(
        Vector3(-1.3, 0.09, 1.1),
        Vector3(0.46, 0.12, 0.46),
        &"lime",
        Basis(Vector3.UP, deg_to_rad(-14.0))
    )


func _apply_active() -> void:
    _bulb_material.emission_energy_multiplier = 0.6 if active else 0.0
    _bulb_material.albedo_color = LIME if active else STANDBY
    _lime_material.albedo_color = LIME if active else STANDBY


func _matte(color: Color, roughness: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    material.metallic = 0.0
    return material


func _emissive(color: Color, energy: float) -> StandardMaterial3D:
    var material := _matte(color, 0.65)
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.emission_enabled = true
    material.emission = color
    material.emission_energy_multiplier = energy
    return material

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


## Tapis rond et son liseré lumineux, base de lecture de l'emprise.
func _add_rug(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 0.02, 0), Vector3(3.4, 0.04, 3.4), &"ink")
    builder.add_box(Vector3(0, 0.045, 0), Vector3(3.0, 0.02, 3.0), &"beige")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 1.45, 0.05, 0), Vector3(0.12, 0.04, 3.0), &"lime")
        builder.add_box(Vector3(0, 0.05, side * 1.45), Vector3(3.0, 0.04, 0.12), &"lime")


## Pouf : quatre assises empilees et inclinees pour une forme de goutte.
func _add_pouf(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(-0.25, 0.16, 0.15), Vector3(1.5, 0.3, 1.5), &"gold")
    builder.add_box(
        Vector3(-0.25, 0.36, 0.15),
        Vector3(1.3, 0.24, 1.3),
        &"gold",
        Basis(Vector3.RIGHT, deg_to_rad(6.0))
    )
    builder.add_box(
        Vector3(-0.25, 0.52, 0.05),
        Vector3(1.05, 0.18, 1.05),
        &"gold",
        Basis(Vector3.LEFT, deg_to_rad(10.0))
    )
    builder.add_box(
        Vector3(-0.2, 0.62, -0.05),
        Vector3(0.8, 0.1, 0.8),
        &"beige",
        Basis(Vector3.RIGHT, deg_to_rad(-14.0))
    )
    builder.add_box(Vector3(-0.25, 0.08, 0.15), Vector3(1.56, 0.06, 1.56), &"ink")


## Lampe de sol : pied, bras, abat-jour et ampoule allumee.
func _add_lamp(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(1.25, 0.06, -1.15), Vector3(0.5, 0.1, 0.5), &"ink")
    builder.add_box(Vector3(1.25, 0.9, -1.15), Vector3(0.09, 1.7, 0.09), &"ink")
    builder.add_box(Vector3(1.25, 1.72, -1.15), Vector3(0.7, 0.16, 0.7), &"gold")
    builder.add_box(Vector3(1.25, 1.6, -1.15), Vector3(0.52, 0.14, 0.52), &"bulb")
    builder.add_box(Vector3(1.25, 0.32, -1.15), Vector3(0.34, 0.06, 0.34), &"gold")


## Table basse, mug et petite plante.
func _add_side_table(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(-1.25, 0.34, -0.95), Vector3(0.9, 0.06, 0.9), &"cloud")
    builder.add_box(Vector3(-1.25, 0.17, -0.95), Vector3(0.1, 0.34, 0.1), &"ink")
    builder.add_box(Vector3(-1.25, 0.03, -0.95), Vector3(0.5, 0.06, 0.5), &"ink")
    builder.add_box(Vector3(-1.5, 0.42, -1.1), Vector3(0.2, 0.12, 0.2), &"lime")
    builder.add_box(Vector3(-1.5, 0.49, -1.1), Vector3(0.16, 0.02, 0.16), &"ink")
    builder.add_box(Vector3(-1.05, 0.44, -0.8), Vector3(0.16, 0.16, 0.16), &"gold")


## Deux coussins jetes au sol.
func _add_cushions(builder: FlatMeshBuilder) -> void:
    builder.add_box(
        Vector3(0.75, 0.1, 1.3),
        Vector3(0.52, 0.14, 0.52),
        &"cloud",
        Basis(Vector3.UP, deg_to_rad(22.0))
    )
    builder.add_box(
        Vector3(-1.35, 0.09, 1.15),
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

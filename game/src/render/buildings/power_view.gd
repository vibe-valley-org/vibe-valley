class_name SubstationView
extends Node3D
## Vue 3D de la sous-station, emprise 2 x 2 cases.
##
## La sous-station booste les racks adjacents : sa silhouette doit se lire
## comme du jus. Transformateur a ailettes, isolateurs, bandes de danger et
## cables qui plongent vers le sol.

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
var _lamp_material: StandardMaterial3D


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
    _materials[&"beige"] = _matte(BEIGE, 0.92)
    _materials[&"gold"] = _matte(GOLD, 0.6)
    _lamp_material = _emissive(LIME, 0.85)
    _materials[&"lamp"] = _lamp_material


func _build() -> void:
    var builder := FlatMeshBuilder.new()
    _add_yard(builder)
    _add_transformer(builder)
    _add_insulators(builder)
    _add_cables(builder)
    _add_fence(builder)
    var instance := MeshInstance3D.new()
    instance.name = "Substation"
    instance.mesh = builder.commit(_materials)
    add_child(instance)
    _triangles = builder.triangle_count()


func _add_yard(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 0.05, 0), Vector3(4.0, 0.10, 4.0), &"beige")
    builder.add_box(Vector3(0, 0.11, 1.96), Vector3(4.0, 0.04, 0.08), &"ink")
    builder.add_box(Vector3(1.96, 0.11, 0), Vector3(0.08, 0.04, 4.0), &"ink")
    for index in 4:
        builder.add_box(
            Vector3(-1.5 + float(index), 0.12, 1.7),
            Vector3(0.7, 0.02, 0.22),
            &"gold",
            Basis(Vector3.UP, deg_to_rad(38.0))
        )


## Transformateur : cuve a ailettes, couvercle et plaque.
func _add_transformer(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 0.85, -0.45), Vector3(1.9, 1.5, 1.5), &"ink")
    builder.add_box(Vector3(0, 1.64, -0.45), Vector3(2.0, 0.14, 1.6), &"cloud")
    for index in 5:
        var z := -1.05 + float(index) * 0.3
        builder.add_box(Vector3(1.02, 0.85, z), Vector3(0.14, 1.3, 0.1), &"cloud")
        builder.add_box(Vector3(-1.02, 0.85, z), Vector3(0.14, 1.3, 0.1), &"cloud")
    builder.add_box(Vector3(0, 0.95, 0.32), Vector3(1.1, 0.7, 0.05), &"gold")
    builder.add_box(Vector3(0, 0.95, 0.35), Vector3(0.8, 0.2, 0.02), &"ink")
    builder.add_box(Vector3(0, 1.22, 0.35), Vector3(0.5, 0.1, 0.02), &"ink")


## Isolateurs sur le couvercle, avec leurs chapeaux clairs.
func _add_insulators(builder: FlatMeshBuilder) -> void:
    for index in 3:
        var x := -0.6 + float(index) * 0.6
        builder.add_box(Vector3(x, 1.85, -0.45), Vector3(0.16, 0.28, 0.16), &"beige")
        builder.add_box(Vector3(x, 2.0, -0.45), Vector3(0.3, 0.06, 0.3), &"cloud")
        builder.add_box(Vector3(x, 2.06, -0.45), Vector3(0.1, 0.1, 0.1), &"gold")
    builder.add_box(Vector3(0, 2.2, -0.45), Vector3(1.6, 0.06, 0.06), &"ink")


## Gros cables qui partent vers le sol et vers les racks.
func _add_cables(builder: FlatMeshBuilder) -> void:
    for index in 3:
        var x := -0.45 + float(index) * 0.45
        builder.add_box(Vector3(x, 0.5, 0.55), Vector3(0.12, 0.85, 0.12), &"ink")
        builder.add_box(Vector3(x, 0.12, 0.85), Vector3(0.12, 0.12, 0.6), &"ink")
        builder.add_box(Vector3(x, 0.1, 1.55), Vector3(0.12, 0.1, 0.9), &"gold")
    builder.add_box(Vector3(1.4, 0.35, 0.5), Vector3(0.3, 0.55, 0.3), &"gold")
    builder.add_box(Vector3(1.4, 0.68, 0.5), Vector3(0.36, 0.1, 0.36), &"lamp")


## Cloture basse sur l'avant droit.
func _add_fence(builder: FlatMeshBuilder) -> void:
    for index in 4:
        builder.add_box(Vector3(0.3 + float(index) * 0.5, 0.35, 1.8), Vector3(0.05, 0.6, 0.05), &"ink")
    builder.add_box(Vector3(1.05, 0.58, 1.8), Vector3(1.7, 0.05, 0.04), &"ink")
    builder.add_box(Vector3(1.05, 0.3, 1.8), Vector3(1.7, 0.04, 0.04), &"gold")


func _apply_active() -> void:
    _lamp_material.emission_energy_multiplier = 0.85 if active else 0.0
    _lamp_material.albedo_color = LIME if active else STANDBY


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

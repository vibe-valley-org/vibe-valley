class_name CampusView
extends Node3D
## Vue 3D du campus, emprise 4 x 4 cases (8 m x 8 m).
##
## Le campus est le passage a l'acte 3 : il doit dominer la ville. Volume
## central a deux niveaux, tour d'angle, couronne neon et parvis. Aucune
## texture, uniquement des couleurs de la charte.

const FOOTPRINT := Vector2i(4, 4)
const TRIANGLE_BUDGET := 3000

const CLOUD := Color("f4f1ea")
const BEIGE := Color("d8ccb2")
const INK := Color("0b1026")
const GOLD := Color("ffc53d")
const LIME := Color("c6ff00")
const STANDBY := Color("2a2e36")
const DECAY := Color("7a6a45")

@export var active := true:
    set(value):
        active = value
        if _built:
            _apply_active()

var _built := false
var _triangles := 0
var _materials: Dictionary = {}
var _neon_material: StandardMaterial3D
var _window_material: StandardMaterial3D
var _gold_material: StandardMaterial3D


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
    _gold_material = _matte(GOLD, 0.6)
    _materials[&"gold"] = _gold_material
    _neon_material = _emissive(LIME, 1.0)
    _materials[&"neon"] = _neon_material
    _window_material = _emissive(LIME, 0.35)
    _materials[&"window"] = _window_material


func _build() -> void:
    var builder := FlatMeshBuilder.new()
    _add_parvis(builder)
    _add_main_hall(builder)
    _add_tower(builder)
    _add_canopy(builder)
    _add_roof(builder)
    var instance := MeshInstance3D.new()
    instance.name = "Campus"
    instance.mesh = builder.commit(_materials)
    add_child(instance)
    _triangles = builder.triangle_count()


## Parvis, allee lime et bordure du terrain.
func _add_parvis(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 0.05, 0), Vector3(8.0, 0.10, 8.0), &"beige")
    builder.add_box(Vector3(0, 0.115, 3.9), Vector3(8.0, 0.05, 0.14), &"ink")
    builder.add_box(Vector3(3.9, 0.115, 0), Vector3(0.14, 0.05, 8.0), &"ink")
    builder.add_box(Vector3(0, 0.115, 2.4), Vector3(2.2, 0.03, 3.0), &"gold")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 1.15, 0.13, 2.4), Vector3(0.1, 0.03, 3.0), &"neon")


## Hall principal a deux niveaux, facade vitree vers la camera.
func _add_main_hall(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 1.4, -0.6), Vector3(6.0, 2.8, 5.0), &"cloud")
    builder.add_box(Vector3(0, 2.75, -0.6), Vector3(6.2, 0.2, 5.2), &"ink")
    builder.add_box(Vector3(0, 1.35, -0.6), Vector3(6.1, 0.14, 5.1), &"ink")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 3.0, 1.4, -0.6), Vector3(0.16, 2.8, 5.0), &"ink")
    for row in 2:
        for column in 5:
            var y := 2.05 - float(row) * 1.0
            builder.add_box(Vector3(-2.1 + float(column) * 1.05, y, 1.92), Vector3(0.78, 0.6, 0.04), &"window")
    builder.add_box(Vector3(0, 0.55, 1.94), Vector3(2.4, 0.9, 0.08), &"ink")
    builder.add_box(Vector3(0, 0.55, 1.98), Vector3(2.2, 0.7, 0.04), &"window")


## Tour d'angle qui depasse le hall, couronnee d'un anneau neon.
func _add_tower(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(-2.4, 3.4, -2.4), Vector3(2.0, 6.8, 2.0), &"ink")
    for index in 4:
        builder.add_box(
            Vector3(-2.4, 1.4 + float(index) * 1.5, -1.38),
            Vector3(1.6, 0.5, 0.05),
            &"window"
        )
    builder.add_box(Vector3(-2.4, 6.9, -2.4), Vector3(2.3, 0.16, 2.3), &"gold")
    builder.add_box(Vector3(-2.4, 7.3, -2.4), Vector3(2.6, 0.1, 0.1), &"neon")
    builder.add_box(Vector3(-2.4, 7.3, -2.4), Vector3(0.1, 0.1, 2.6), &"neon")
    builder.add_box(Vector3(-2.4, 7.9, -2.4), Vector3(0.14, 1.2, 0.14), &"gold")
    builder.add_box(Vector3(-2.4, 8.55, -2.4), Vector3(0.34, 0.34, 0.34), &"neon")


## Auvent d'entree sur poteaux.
func _add_canopy(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 2.2, 2.9), Vector3(3.6, 0.12, 1.9), &"cloud")
    builder.add_box(Vector3(0, 2.13, 3.8), Vector3(3.6, 0.16, 0.12), &"gold")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 1.6, 1.1, 3.6), Vector3(0.16, 2.1, 0.16), &"ink")
    builder.add_box(Vector3(0, 3.3, -3.1), Vector3(2.6, 0.5, 0.14), &"ink")
    builder.add_box(Vector3(0, 3.3, -3.02), Vector3(2.4, 0.34, 0.05), &"neon")


## Toiture : blocs techniques et panneau de toit.
func _add_roof(builder: FlatMeshBuilder) -> void:
    for index in 3:
        builder.add_box(
            Vector3(-0.9 + float(index) * 1.4, 3.15, -1.4),
            Vector3(0.9, 0.5, 0.9),
            &"beige"
        )
        builder.add_box(Vector3(-0.9 + float(index) * 1.4, 3.4, -1.4), Vector3(0.7, 0.06, 0.7), &"ink")
    builder.add_box(Vector3(1.8, 3.05, 0.1), Vector3(2.0, 0.3, 2.0), &"ink")
    for index in 3:
        builder.add_box(Vector3(1.1 + float(index) * 0.7, 3.22, 0.1), Vector3(0.4, 0.04, 1.8), &"cloud")


func _apply_active() -> void:
    _neon_material.emission_energy_multiplier = 1.0 if active else 0.0
    _neon_material.albedo_color = LIME if active else STANDBY
    _window_material.emission_energy_multiplier = 0.35 if active else 0.0
    _window_material.albedo_color = LIME if active else STANDBY
    _gold_material.albedo_color = GOLD if active else DECAY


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

class_name StudioView
extends Node3D
## Vue 3D du studio de contenu, emprise 2 x 2 cases.
##
## Le studio apporte de la qualite : il doit se lire comme un plateau de
## tournage en miniature. Fond peint, camera sur pied, ring light et clap.
## Aucune texture, cinq couleurs de la charte.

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
var _ring_material: StandardMaterial3D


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
    _materials[&"gold"] = _matte(GOLD, 0.65)
    _materials[&"lime"] = _matte(LIME, 0.8)
    _ring_material = _emissive(CLOUD, 0.7)
    _materials[&"ring"] = _ring_material


func _build() -> void:
    var builder := FlatMeshBuilder.new()
    _add_floor(builder)
    _add_backdrop(builder)
    _add_camera(builder)
    _add_ring_light(builder)
    _add_clap(builder)
    _add_desk(builder)
    var instance := MeshInstance3D.new()
    instance.name = "Studio"
    instance.mesh = builder.commit(_materials)
    add_child(instance)
    _triangles = builder.triangle_count()


func _add_floor(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 0.05, 0), Vector3(4.0, 0.10, 4.0), &"beige")
    builder.add_box(Vector3(0, 0.11, 1.96), Vector3(4.0, 0.04, 0.08), &"ink")
    builder.add_box(Vector3(1.96, 0.11, 0), Vector3(0.08, 0.04, 4.0), &"ink")


## Fond peint en trois pans, avec liseré gold au sol.
func _add_backdrop(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 1.1, -1.8), Vector3(3.6, 2.2, 0.12), &"cloud")
    for side in [-1.0, 1.0]:
        builder.add_box(
            Vector3(side * 1.35, 1.0, -1.0),
            Vector3(0.1, 2.0, 1.1),
            &"cloud",
            Basis(Vector3.UP, deg_to_rad(-38.0 * side))
        )
    builder.add_box(Vector3(0, 0.16, -1.7), Vector3(3.5, 0.08, 0.1), &"gold")
    builder.add_box(Vector3(0, 1.5, -1.73), Vector3(2.2, 0.08, 0.04), &"gold")


## Camera sur pied, orientee vers le fond.
func _add_camera(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0.85, 0.55, 0.55), Vector3(0.1, 1.1, 0.1), &"ink")
    for offset in [Vector3(0.3, 0, 0.3), Vector3(-0.3, 0, 0.3), Vector3(0, 0, -0.42)]:
        builder.add_box(
            Vector3(0.85, 0.06, 0.55) + offset,
            Vector3(0.06, 0.02, 0.06),
            &"ink",
            Basis(Vector3.RIGHT, deg_to_rad(-30.0))
        )
    builder.add_box(Vector3(0.85, 1.18, 0.55), Vector3(0.5, 0.32, 0.34), &"ink")
    builder.add_box(Vector3(0.85, 1.18, 0.32), Vector3(0.3, 0.24, 0.12), &"gold")
    builder.add_box(Vector3(0.85, 1.18, 0.24), Vector3(0.2, 0.16, 0.04), &"ring")
    builder.add_box(Vector3(0.85, 1.4, 0.55), Vector3(0.26, 0.1, 0.18), &"beige")


## Ring light : anneau de huit segments autour d'un coeur lumineux.
func _add_ring_light(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(-1.05, 0.4, 1.1), Vector3(0.1, 0.8, 0.1), &"ink")
    builder.add_box(Vector3(-1.05, 0.06, 1.1), Vector3(0.44, 0.06, 0.44), &"ink")
    builder.add_box(Vector3(-1.05, 1.15, 1.1), Vector3(0.5, 0.04, 0.5), &"ring")
    for index in 8:
        var angle := TAU * float(index) / 8.0
        var offset := Vector3(cos(angle), 0.0, sin(angle)) * 0.24
        builder.add_box(
            Vector3(-1.05, 1.15, 1.1) + offset,
            Vector3(0.1, 0.08, 0.1),
            &"ring",
            Basis(Vector3.UP, -angle)
        )


## Clap et tabouret de plateau.
func _add_clap(builder: FlatMeshBuilder) -> void:
    builder.add_box(
        Vector3(-1.35, 1.0, -0.2),
        Vector3(0.52, 0.36, 0.06),
        &"ink",
        Basis(Vector3.BACK, deg_to_rad(12.0))
    )
    for index in 3:
        builder.add_box(
            Vector3(-1.35, 0.9 + index * 0.12, -0.16),
            Vector3(0.5, 0.05, 0.03),
            &"gold" if index % 2 == 0 else &"cloud",
            Basis(Vector3.BACK, deg_to_rad(12.0))
        )
    builder.add_box(Vector3(1.35, 0.45, 1.3), Vector3(0.6, 0.1, 0.6), &"gold")
    for offset in [Vector3(0.22, 0, 0.22), Vector3(-0.22, 0, 0.22), Vector3(0.22, 0, -0.22), Vector3(-0.22, 0, -0.22)]:
        builder.add_box(Vector3(1.35, 0.22, 1.3) + offset, Vector3(0.06, 0.44, 0.06), &"ink")


## Petit poste de montage sur le cote.
func _add_desk(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(1.5, 0.52, -0.6), Vector3(1.0, 0.06, 0.7), &"cloud")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(1.5 + side * 0.42, 0.26, -0.6), Vector3(0.06, 0.52, 0.6), &"ink")
    builder.add_box(Vector3(1.5, 0.85, -0.75), Vector3(0.6, 0.4, 0.05), &"ink")
    builder.add_box(Vector3(1.5, 0.85, -0.71), Vector3(0.52, 0.32, 0.02), &"lime")
    builder.add_box(Vector3(1.5, 0.6, -0.72), Vector3(0.12, 0.14, 0.05), &"ink")
    builder.add_box(Vector3(1.5, 0.58, -0.5), Vector3(0.42, 0.03, 0.16), &"ink")


func _apply_active() -> void:
    _ring_material.emission_energy_multiplier = 0.7 if active else 0.0
    _ring_material.albedo_color = CLOUD if active else STANDBY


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

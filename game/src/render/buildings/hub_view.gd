class_name HubView
extends Node3D
## Vue 3D du hub de distribution, emprise 2 x 2 cases.
##
## Le hub est le point de vente de la chaine : sa silhouette doit dire "c'est
## ici que le slop part". D'ou le quai ouvert vers la camera, le tapis roulant
## charge de cubes lime et l'enseigne lumineuse. Les niveaux empilent des
## capacites supplementaires, l'etat en veille eteint l'enseigne sans toucher
## a la geometrie.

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

const SIGN_ENERGY := 1.0
const BELT_ENERGY := 0.35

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
var _sign_material: StandardMaterial3D
var _belt_material: StandardMaterial3D
var _gold_material: StandardMaterial3D
var _cloud_material: StandardMaterial3D


func _ready() -> void:
    if _built:
        return
    _build_materials()
    _build_base()
    for level_value in range(MIN_LEVEL + 1, MAX_LEVEL + 1):
        _build_level(level_value)
    _built = true
    _apply_level()
    _apply_active()


## Nombre de triangles visibles pour le niveau courant.
func get_triangle_count() -> int:
    var total := 0
    for instance: MeshInstance3D in _triangles:
        if instance.visible:
            total += int(_triangles[instance])
    return total


func _build_materials() -> void:
    _materials[&"ink"] = _matte(INK, 0.85)
    _cloud_material = _matte(CLOUD, 0.9)
    _materials[&"cloud"] = _cloud_material
    _materials[&"beige"] = _matte(BEIGE, 0.92)
    _gold_material = _matte(GOLD, 0.65)
    _materials[&"gold"] = _gold_material
    _sign_material = _emissive(LIME, SIGN_ENERGY)
    _materials[&"sign"] = _sign_material
    _belt_material = _emissive(LIME, BELT_ENERGY)
    _materials[&"belt"] = _belt_material


func _build_base() -> void:
    var builder := FlatMeshBuilder.new()
    _add_plinth(builder)
    _add_shop(builder)
    _add_counter(builder)
    _add_conveyor(builder)
    _add_crates(builder)
    _add_sign(builder)
    _add_group("Base", builder)


## Dalle et bord sureleve, communs a tous les batiments.
func _add_plinth(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 0.05, 0), Vector3(4.0, 0.10, 4.0), &"beige")
    builder.add_box(Vector3(0, 0.135, 1.96), Vector3(4.0, 0.05, 0.08), &"ink")
    builder.add_box(Vector3(1.96, 0.135, 0), Vector3(0.08, 0.05, 4.0), &"ink")


## Boutique fermee au fond, ouverte vers la camera sur les deux tiers.
func _add_shop(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 1.05, -1.35), Vector3(3.7, 1.9, 1.2), &"ink")
    builder.add_box(Vector3(0, 2.08, -1.35), Vector3(3.85, 0.16, 1.35), &"cloud")
    builder.add_box(Vector3(0, 2.2, -0.75), Vector3(3.85, 0.1, 0.12), &"gold")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 1.85, 1.05, -0.75), Vector3(0.16, 1.9, 0.12), &"cloud")
    # Rideau metallique a demi ouvert au fond du quai.
    builder.add_box(Vector3(0, 1.62, -0.74), Vector3(2.6, 0.7, 0.06), &"beige")
    for index in 5:
        builder.add_box(
            Vector3(-1.0 + index * 0.5, 1.62, -0.7),
            Vector3(0.06, 0.66, 0.03),
            &"ink"
        )
    builder.add_box(Vector3(0, 1.98, -0.74), Vector3(2.7, 0.08, 0.1), &"ink")


## Comptoir et caisse, visibles depuis le quai.
func _add_counter(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(-1.15, 0.55, 0.05), Vector3(1.0, 0.9, 0.7), &"gold")
    builder.add_box(Vector3(-1.15, 1.02, 0.05), Vector3(1.08, 0.07, 0.78), &"cloud")
    builder.add_box(Vector3(-1.15, 1.12, 0.05), Vector3(0.5, 0.18, 0.35), &"ink")
    builder.add_box(Vector3(-1.15, 1.19, 0.05), Vector3(0.34, 0.03, 0.24), &"sign")
    builder.add_box(Vector3(-1.55, 1.2, 0.05), Vector3(0.05, 0.3, 0.05), &"ink")
    builder.add_box(Vector3(-1.55, 1.36, 0.05), Vector3(0.22, 0.05, 0.05), &"ink")


## Tapis roulant ouvert vers la camera, avec des cubes de slop dessus.
func _add_conveyor(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0.45, 0.62, 0.85), Vector3(1.7, 0.5, 2.1), &"ink")
    builder.add_box(Vector3(0.45, 0.88, 0.85), Vector3(1.5, 0.06, 2.0), &"belt")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(0.45 + side * 0.79, 0.72, 0.85), Vector3(0.06, 0.12, 2.0), &"gold")
    for index in 3:
        var z := 0.2 + index * 0.55
        builder.add_box(Vector3(0.45, 0.99, z), Vector3(0.24, 0.18, 0.24), &"gold")
        builder.add_box(Vector3(0.45, 1.06, z), Vector3(0.14, 0.06, 0.14), &"sign")
    builder.add_box(Vector3(0.45, 0.34, 0.85), Vector3(0.5, 0.44, 0.5), &"beige")


## Piles de cartons sur le flanc, pour la lisibilite du stock.
func _add_crates(builder: FlatMeshBuilder) -> void:
    for row in 2:
        for column in 2:
            var tilt := Basis(Vector3.UP, deg_to_rad(-6.0 + 12.0 * float(column)))
            builder.add_box(
                Vector3(1.62 + column * 0.06, 0.28 + row * 0.34, -0.35 + row * 0.02),
                Vector3(0.34, 0.32, 0.34),
                &"cloud" if row == 0 else &"beige",
                tilt
            )
    builder.add_box(Vector3(1.55, 0.95, -0.3), Vector3(0.3, 0.02, 0.3), &"gold")


## Enseigne de quai et chevron lime au-dessus du tapis.
func _add_sign(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 2.42, -0.9), Vector3(2.4, 0.52, 0.14), &"ink")
    builder.add_box(Vector3(0, 2.42, -0.82), Vector3(2.2, 0.36, 0.05), &"sign")
    builder.add_box(Vector3(0, 2.42, -0.79), Vector3(1.6, 0.1, 0.03), &"ink")
    for index in 2:
        builder.add_box(
            Vector3(-0.35 + index * 0.7, 2.42, -0.78),
            Vector3(0.16, 0.08, 0.03),
            &"ink",
            Basis(Vector3.BACK, deg_to_rad(35.0))
        )
    builder.add_box(Vector3(0, 2.75, -0.9), Vector3(0.14, 0.4, 0.14), &"ink")


func _build_level(level_value: int) -> void:
    var builder := FlatMeshBuilder.new()
    match level_value:
        2:
            _build_second_belt(builder)
        3:
            _build_awning(builder)
        4:
            _build_neon(builder)
        5:
            _build_tower(builder)
    var instance := _add_group("Level%d" % level_value, builder)
    _levels.append(instance)


## Niveau 2 : second tapis et trois cartons de plus.
func _build_second_belt(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(-0.35, 0.5, 1.55), Vector3(1.2, 0.35, 0.7), &"ink")
    builder.add_box(Vector3(-0.35, 0.69, 1.55), Vector3(1.05, 0.05, 0.62), &"belt")
    for index in 2:
        builder.add_box(Vector3(-0.62 + index * 0.5, 0.8, 1.55), Vector3(0.2, 0.16, 0.2), &"gold")
    builder.add_box(Vector3(1.35, 0.94, -0.1), Vector3(0.36, 0.34, 0.36), &"beige")
    builder.add_box(Vector3(1.35, 1.28, -0.1), Vector3(0.3, 0.32, 0.3), &"cloud")


## Niveau 3 : auvent sur le quai.
func _build_awning(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0.15, 2.3, 1.05), Vector3(2.9, 0.1, 1.4), &"cloud")
    builder.add_box(Vector3(0.15, 2.24, 1.74), Vector3(2.9, 0.14, 0.1), &"gold")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(0.15 + side * 1.4, 1.55, 1.68), Vector3(0.08, 1.4, 0.08), &"ink")


## Niveau 4 : tubes neon sur les montants et le long du quai.
func _build_neon(builder: FlatMeshBuilder) -> void:
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 1.9, 1.1, 0.6), Vector3(0.07, 1.9, 0.07), &"sign")
    builder.add_box(Vector3(0, 2.18, 0.66), Vector3(3.5, 0.07, 0.07), &"sign")
    builder.add_box(Vector3(0, 0.1, 1.9), Vector3(3.5, 0.06, 0.06), &"sign")


## Niveau 5 : tour d'enseigne au-dessus du quai et antenne de suivi.
func _build_tower(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(-1.6, 2.55, 0.2), Vector3(0.16, 3.0, 0.16), &"ink")
    builder.add_box(Vector3(-1.6, 4.05, 0.2), Vector3(0.9, 0.9, 0.16), &"ink")
    builder.add_box(Vector3(-1.6, 4.05, 0.29), Vector3(0.74, 0.74, 0.05), &"sign")
    builder.add_box(Vector3(-1.6, 4.05, 0.32), Vector3(0.12, 0.42, 0.03), &"ink")
    builder.add_box(Vector3(1.1, 2.35, -1.3), Vector3(0.08, 0.55, 0.08), &"ink")
    builder.add_box(Vector3(1.1, 2.68, -1.3), Vector3(0.42, 0.06, 0.06), &"ink")
    builder.add_box(Vector3(1.1, 2.72, -1.3), Vector3(0.6, 0.03, 0.4), &"cloud")


func _add_group(node_name: String, builder: FlatMeshBuilder) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.name = node_name
    instance.mesh = builder.commit(_materials)
    add_child(instance)
    _triangles[instance] = builder.triangle_count()
    return instance


func _apply_level() -> void:
    for index in _levels.size():
        _levels[index].visible = index + MIN_LEVEL + 1 <= level


func _apply_active() -> void:
    _sign_material.emission_energy_multiplier = SIGN_ENERGY if active else 0.0
    _sign_material.albedo_color = LIME if active else STANDBY
    _belt_material.emission_energy_multiplier = BELT_ENERGY if active else 0.0
    _belt_material.albedo_color = LIME if active else STANDBY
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

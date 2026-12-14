class_name HubView
extends Node3D
## Vue 3D du hub de distribution, emprise 2 x 2 cases.
##
## Le hub est le point de vente de la chaine : sa silhouette doit dire "c'est
## ici que le slop part". Regle de lecture isometrique : tout ce qui monte est
## au fond, tout ce qui est devant reste bas, sinon le volume cache le quai.
## D'ou la boutique au nord, l'enseigne sur son toit, et le tapis roulant
## charge de cubes lime au premier plan.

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
var _glow_material: StandardMaterial3D
var _gold_material: StandardMaterial3D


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
    _materials[&"cloud"] = _matte(CLOUD, 0.9)
    _materials[&"beige"] = _matte(BEIGE, 0.92)
    _gold_material = _matte(GOLD, 0.65)
    _materials[&"gold"] = _gold_material
    _sign_material = _emissive(LIME, SIGN_ENERGY)
    _materials[&"sign"] = _sign_material
    _materials[&"belt"] = _emissive(LIME, 0.4)
    _glow_material = _emissive(GOLD, 0.25)
    _materials[&"glow"] = _glow_material


func _build_base() -> void:
    var builder := FlatMeshBuilder.new()
    _add_plinth(builder)
    _add_shop(builder)
    _add_conveyor(builder)
    _add_counter(builder)
    _add_crates(builder)
    _add_sign(builder)
    _add_group("Base", builder)


## Dalle et bord sureleve, communs a tous les batiments.
func _add_plinth(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 0.05, 0), Vector3(4.0, 0.10, 4.0), &"beige")
    builder.add_box(Vector3(0, 0.135, 1.96), Vector3(4.0, 0.05, 0.08), &"ink")
    builder.add_box(Vector3(1.96, 0.135, 0), Vector3(0.08, 0.05, 4.0), &"ink")


## Boutique au fond : baie vitree eclairee, encadrement clair et comptoir.
func _add_shop(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 1.05, -1.35), Vector3(3.7, 2.1, 1.2), &"ink")
    builder.add_box(Vector3(0, 2.16, -1.35), Vector3(3.9, 0.12, 1.35), &"beige")
    builder.add_box(Vector3(0, 2.24, -0.73), Vector3(3.9, 0.09, 0.12), &"gold")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 1.82, 1.05, -0.73), Vector3(0.16, 2.1, 0.1), &"cloud")
    # Baie : encadrement beige, interieur eclaire, etalages et comptoir.
    builder.add_box(Vector3(0, 1.2, -0.73), Vector3(2.9, 1.5, 0.07), &"beige")
    builder.add_box(Vector3(0, 1.2, -0.69), Vector3(2.6, 1.3, 0.03), &"glow")
    for index in 3:
        builder.add_box(
            Vector3(0, 0.95 + float(index) * 0.36, -0.66),
            Vector3(2.2, 0.05, 0.04),
            &"ink"
        )
    for index in 4:
        builder.add_box(
            Vector3(-0.8 + float(index) * 0.55, 1.05, -0.64),
            Vector3(0.22, 0.16, 0.04),
            &"gold" if index % 2 == 0 else &"sign"
        )
    builder.add_box(Vector3(0, 0.42, -0.66), Vector3(2.7, 0.16, 0.1), &"gold")
    builder.add_box(Vector3(0, 0.3, -0.72), Vector3(2.9, 0.1, 0.1), &"ink")


## Tapis roulant au premier plan, charge de cubes de slop.
func _add_conveyor(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0.55, 0.28, 1.0), Vector3(1.45, 0.48, 1.9), &"ink")
    builder.add_box(Vector3(0.55, 0.6, 1.0), Vector3(1.28, 0.06, 1.78), &"beige")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(0.55 + side * 0.69, 0.46, 1.0), Vector3(0.08, 0.09, 1.8), &"gold")
    for index in 3:
        var z := 0.4 + float(index) * 0.6
        builder.add_box(Vector3(0.55, 0.75, z), Vector3(0.26, 0.22, 0.26), &"gold")
        builder.add_box(Vector3(0.55, 0.86, z), Vector3(0.14, 0.03, 0.14), &"sign")
    builder.add_box(Vector3(0.55, 0.15, 1.0), Vector3(0.9, 0.16, 1.5), &"beige")
    builder.add_box(Vector3(0.55, 0.5, 0.12), Vector3(1.3, 0.04, 0.05), &"sign")


## Comptoir et caisse, a gauche du quai.
func _add_counter(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(-1.35, 0.46, 0.7), Vector3(0.95, 0.92, 0.75), &"gold")
    builder.add_box(Vector3(-1.35, 0.95, 0.7), Vector3(1.03, 0.07, 0.82), &"cloud")
    builder.add_box(Vector3(-1.35, 1.07, 0.7), Vector3(0.46, 0.2, 0.3), &"ink")
    builder.add_box(Vector3(-1.35, 1.12, 0.87), Vector3(0.3, 0.04, 0.02), &"sign")
    builder.add_box(Vector3(-1.75, 1.05, 0.7), Vector3(0.06, 0.3, 0.06), &"ink")
    builder.add_box(Vector3(-1.75, 1.22, 0.7), Vector3(0.24, 0.06, 0.06), &"ink")


## Piles de cartons au fond a droite, hors du passage de la camera.
func _add_crates(builder: FlatMeshBuilder) -> void:
    for row in 2:
        for column in 2:
            builder.add_box(
                Vector3(1.45 + float(column) * 0.06, 0.25 + float(row) * 0.34, -0.35 + float(row) * 0.02),
                Vector3(0.34, 0.32, 0.34),
                &"cloud" if row == 0 else &"beige"
            )
    builder.add_box(Vector3(1.48, 0.9, -0.33), Vector3(0.36, 0.03, 0.36), &"gold")


## Enseigne sur le toit de la boutique, face a la camera.
func _add_sign(builder: FlatMeshBuilder) -> void:
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 1.15, 2.38, -1.85), Vector3(0.09, 0.44, 0.09), &"ink")
    builder.add_box(Vector3(0, 2.72, -1.85), Vector3(2.66, 0.62, 0.12), &"ink")
    builder.add_box(Vector3(0, 2.72, -1.78), Vector3(2.46, 0.44, 0.04), &"sign")
    for index in 3:
        builder.add_box(
            Vector3(-0.62 + float(index) * 0.62, 2.72, -1.75),
            Vector3(0.3, 0.07, 0.03),
            &"ink"
        )


func _build_level(level_value: int) -> void:
    var builder := FlatMeshBuilder.new()
    match level_value:
        2:
            _build_extra_pallet(builder)
        3:
            _build_tall_sign(builder)
        4:
            _build_neon(builder)
        5:
            _build_beacon(builder)
    var instance := _add_group("Level%d" % level_value, builder)
    _levels.append(instance)


## Niveau 2 : palette et chariot devant a droite, tout en bas.
func _build_extra_pallet(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(1.55, 0.16, 1.35), Vector3(0.8, 0.12, 0.8), &"beige")
    builder.add_box(Vector3(1.55, 0.4, 1.35), Vector3(0.34, 0.36, 0.34), &"cloud")
    builder.add_box(Vector3(1.55, 0.58, 1.35), Vector3(0.28, 0.03, 0.28), &"gold")
    builder.add_box(Vector3(-0.55, 0.3, 1.75), Vector3(0.5, 0.5, 0.1), &"ink")
    builder.add_box(Vector3(-0.55, 0.58, 1.75), Vector3(0.5, 0.06, 0.16), &"gold")
    builder.add_box(Vector3(-0.82, 0.3, 1.75), Vector3(0.06, 0.6, 0.06), &"ink")


## Niveau 3 : enseigne plus haute et plus large, visible de loin.
func _build_tall_sign(builder: FlatMeshBuilder) -> void:
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 1.5, 3.0, -1.88), Vector3(0.12, 1.7, 0.12), &"ink")
    builder.add_box(Vector3(0, 3.66, -1.88), Vector3(3.24, 0.6, 0.13), &"ink")
    builder.add_box(Vector3(0, 3.66, -1.81), Vector3(3.04, 0.42, 0.04), &"gold")
    for index in 4:
        builder.add_box(
            Vector3(-1.05 + float(index) * 0.7, 3.66, -1.78),
            Vector3(0.24, 0.22, 0.03),
            &"ink"
        )


## Niveau 4 : neon sur l'arete du toit et le long du quai.
func _build_neon(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 2.26, -0.66), Vector3(3.7, 0.06, 0.06), &"sign")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 1.86, 1.2, -0.62), Vector3(0.06, 1.2, 0.06), &"sign")
    builder.add_box(Vector3(-1.86, 0.2, 1.6), Vector3(0.06, 0.06, 0.7), &"sign")


## Niveau 5 : mat et balise poses sur l'enseigne haute.
func _build_beacon(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 4.16, -1.88), Vector3(0.14, 0.4, 0.14), &"ink")
    builder.add_box(Vector3(0, 4.5, -1.88), Vector3(0.34, 0.34, 0.34), &"sign")
    builder.add_box(Vector3(0, 4.71, -1.88), Vector3(0.12, 0.12, 0.12), &"gold")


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
    _glow_material.emission_energy_multiplier = 0.25 if active else 0.0
    _glow_material.albedo_color = GOLD if active else DECAY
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

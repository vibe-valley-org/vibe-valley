class_name PublicRelationsView
extends Node3D
## Vue 3D du bureau PR, emprise 2 x 2 cases.
##
## Le bureau PR fabrique de la reputation : sa lecture doit etre "on parle de
## nous". Mur de coupures de presse, megaphone sur le toit, ecrans de mentions.
## Les niveaux ajoutent des postes puis un panneau d'affichage.

const FOOTPRINT := Vector2i(2, 2)
const MIN_LEVEL := 1
const MAX_LEVEL := 5
const TRIANGLE_BUDGET := 1200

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
    _gold_material = _matte(GOLD, 0.6)
    _materials[&"gold"] = _gold_material
    _sign_material = _emissive(LIME, SIGN_ENERGY)
    _materials[&"sign"] = _sign_material


func _build_base() -> void:
    var builder := FlatMeshBuilder.new()
    _add_shell(builder)
    _add_press_wall(builder)
    _add_desks(builder)
    _add_megaphone(builder)
    _add_group("Base", builder)


func _add_shell(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 0.05, 0), Vector3(4.0, 0.10, 4.0), &"beige")
    builder.add_box(Vector3(0, 0.135, 1.96), Vector3(4.0, 0.05, 0.08), &"ink")
    builder.add_box(Vector3(1.96, 0.135, 0), Vector3(0.08, 0.05, 4.0), &"ink")
    builder.add_box(Vector3(0, 0.95, -1.92), Vector3(3.9, 1.8, 0.12), &"cloud")
    builder.add_box(Vector3(-1.92, 0.7, 0), Vector3(0.12, 1.3, 3.9), &"cloud")
    builder.add_box(Vector3(0, 1.88, -1.92), Vector3(3.9, 0.08, 0.14), &"ink")
    builder.add_box(Vector3(-1.92, 1.38, 0), Vector3(0.14, 0.08, 3.9), &"ink")


## Mur de coupures de presse : cadres clairs sur le mur du fond.
func _add_press_wall(builder: FlatMeshBuilder) -> void:
    for row in 2:
        for column in 4:
            var x := -1.35 + float(column) * 0.9
            var y := 1.28 - float(row) * 0.5
            builder.add_box(Vector3(x, y, -1.84), Vector3(0.7, 0.38, 0.03), &"ink")
            builder.add_box(Vector3(x, y, -1.81), Vector3(0.62, 0.3, 0.02), &"cloud")
            builder.add_box(Vector3(x, y + 0.06, -1.79), Vector3(0.44, 0.04, 0.01), &"ink")
            builder.add_box(Vector3(x, y - 0.04, -1.79), Vector3(0.36, 0.03, 0.01), &"ink")


## Deux postes avec ecrans de mentions et telephones.
func _add_desks(builder: FlatMeshBuilder) -> void:
    for index in 2:
        var x := -0.95 + float(index) * 1.9
        builder.add_box(Vector3(x, 0.52, -0.75), Vector3(1.35, 0.07, 0.85), &"gold")
        for side in [-1.0, 1.0]:
            builder.add_box(Vector3(x + side * 0.6, 0.27, -0.75), Vector3(0.07, 0.5, 0.75), &"ink")
        builder.add_box(Vector3(x, 0.95, -1.05), Vector3(0.7, 0.44, 0.05), &"ink")
        builder.add_box(Vector3(x, 0.95, -1.01), Vector3(0.62, 0.36, 0.02), &"sign")
        builder.add_box(Vector3(x, 0.62, -1.0), Vector3(0.14, 0.16, 0.06), &"ink")
        builder.add_box(Vector3(x, 0.58, -0.55), Vector3(0.44, 0.03, 0.16), &"ink")
        builder.add_box(Vector3(x + 0.42, 0.6, -0.62), Vector3(0.12, 0.1, 0.16), &"cloud")
        builder.add_box(Vector3(x - 0.42, 0.6, -0.62), Vector3(0.1, 0.06, 0.14), &"ink")


## Megaphone sur le toit, tourne vers la camera.
func _add_megaphone(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0.1, 2.02, -1.5), Vector3(0.12, 0.2, 0.12), &"ink")
    builder.add_box(Vector3(0.1, 2.2, -1.45), Vector3(0.34, 0.26, 0.26), &"gold")
    builder.add_box(Vector3(0.1, 2.25, -1.3), Vector3(0.26, 0.34, 0.16), &"gold")
    builder.add_box(Vector3(0.1, 2.25, -1.21), Vector3(0.34, 0.4, 0.05), &"ink")
    builder.add_box(Vector3(0.1, 2.25, -1.18), Vector3(0.24, 0.3, 0.02), &"sign")
    builder.add_box(Vector3(0.1, 2.09, -1.55), Vector3(0.16, 0.1, 0.22), &"beige")


func _build_level(level_value: int) -> void:
    var builder := FlatMeshBuilder.new()
    match level_value:
        2:
            _build_extra_phones(builder)
        3:
            _build_neon(builder)
        4:
            _build_billboard(builder)
        5:
            _build_antenna(builder)
    var instance := _add_group("Level%d" % level_value, builder)
    _levels.append(instance)


## Niveau 2 : rangee de telephones et troisieme ecran.
func _build_extra_phones(builder: FlatMeshBuilder) -> void:
    for index in 3:
        builder.add_box(
            Vector3(-0.9 + float(index) * 0.9, 0.6, 0.35),
            Vector3(0.5, 0.07, 0.34),
            &"ink",
            Basis(Vector3.UP, deg_to_rad(-8.0 + 8.0 * float(index)))
        )
        builder.add_box(Vector3(-0.9 + float(index) * 0.9, 0.68, 0.35), Vector3(0.16, 0.1, 0.2), &"gold")
    builder.add_box(Vector3(1.62, 0.9, 0.3), Vector3(0.06, 1.0, 0.06), &"ink")
    builder.add_box(Vector3(1.62, 1.45, 0.3), Vector3(0.6, 0.4, 0.05), &"ink")
    builder.add_box(Vector3(1.62, 1.45, 0.34), Vector3(0.52, 0.32, 0.02), &"sign")


## Niveau 3 : enseigne neon au-dessus du mur du fond.
func _build_neon(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(0, 1.62, -1.85), Vector3(1.5, 0.34, 0.04), &"ink")
    builder.add_box(Vector3(0, 1.62, -1.82), Vector3(1.34, 0.22, 0.03), &"sign")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 0.62, 1.15, -1.84), Vector3(0.07, 0.9, 0.07), &"sign")


## Niveau 4 : panneau d'affichage incline sur le toit.
func _build_billboard(builder: FlatMeshBuilder) -> void:
    var basis := Basis(Vector3.RIGHT, deg_to_rad(-12.0))
    builder.add_box(Vector3(0.55, 2.35, -0.9), Vector3(0.12, 0.7, 0.12), &"ink")
    builder.add_box(Vector3(0.55, 2.95, -0.85), Vector3(1.9, 0.75, 0.08), &"ink", basis)
    builder.add_box(Vector3(0.55, 2.95, -0.8), Vector3(1.74, 0.6, 0.03), &"sign", basis)
    for index in 3:
        builder.add_box(
            Vector3(0.15 + float(index) * 0.4, 2.95, -0.77),
            Vector3(0.26, 0.3, 0.02),
            &"ink",
            basis
        )


## Niveau 5 : antenne parabolique et fauteuils de plateau.
func _build_antenna(builder: FlatMeshBuilder) -> void:
    builder.add_box(Vector3(-1.5, 2.4, -1.3), Vector3(0.1, 0.9, 0.1), &"ink")
    builder.add_box(Vector3(-1.5, 2.95, -1.3), Vector3(0.7, 0.2, 0.7), &"cloud")
    builder.add_box(Vector3(-1.5, 3.1, -1.3), Vector3(0.1, 0.1, 0.1), &"sign")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(side * 1.1, 0.3, 1.2), Vector3(0.6, 0.5, 0.6), &"beige")
        builder.add_box(Vector3(side * 1.1, 0.6, 1.45), Vector3(0.56, 0.5, 0.1), &"beige")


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

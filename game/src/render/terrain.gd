extends Node3D
## Habille les abords de la carte.
##
## La grille seule donnait l'impression de batir au milieu de rien. Ce noeud
## pose une vallee autour du terrain jouable : collines basses, arbres, cailloux
## et une route qui traverse la carte. Tout est instancie et deterministe : le
## meme decor revient a chaque run.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")

const HILL_COUNT := 26
## Damier de pelouse : deux verts tres proches, pour que la plaine ne soit pas nue.
const LAWN_TILE := 8.0
const LAWN_A := Color("#6f8160")
const LAWN_B := Color("#75876a")
const HEDGE := Color("#4f6b3f")
const TREE_COUNT := 54
const ROCK_COUNT := 22
const NEAR_RADIUS := 1.5
const FAR_RADIUS := 2.3

const HILL := Color("#788a68")
const HILL_TOP := Color("#8fa07a")
const TRUNK := Color("#4a3f33")
const LEAF := Color("#5f8f4a")
const ROCK := Color("#9a9a90")
const ROAD := Color("#5c5c58")
const ROAD_LINE := Color("#d8ccb2")

var _half_extent := 32.0


func _ready() -> void:
    _half_extent = maxf(PROFILE.map_size.x, PROFILE.map_size.y) * 1.0
    _add_lawn()
    _add_hedge()
    _add_road()
    _add_hills()
    _add_trees()
    _add_rocks()
    _soften_horizon()


## Damier de pelouse sur la zone jouable.
func _add_lawn() -> void:
    var quad := PlaneMesh.new()
    quad.size = Vector2(LAWN_TILE, LAWN_TILE)
    var tiles := int(ceil(_half_extent * 2.0 / LAWN_TILE))
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.mesh = quad
    multimesh.instance_count = tiles * tiles
    for row in tiles:
        for column in tiles:
            var x := -_half_extent + LAWN_TILE * (float(column) + 0.5)
            var z := -_half_extent + LAWN_TILE * (float(row) + 0.5)
            var index := row * tiles + column
            multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(x, 0.01, z)))
    var instance := MultiMeshInstance3D.new()
    instance.name = "Lawn"
    instance.multimesh = multimesh
    instance.material_override = _matte(LAWN_A)
    add_child(instance)
    # Second passage, decale d'une tuile, pour le damier.
    var offset_tiles := tiles - 1
    var second := MultiMesh.new()
    second.transform_format = MultiMesh.TRANSFORM_3D
    second.mesh = quad
    second.instance_count = offset_tiles * offset_tiles
    for row in offset_tiles:
        for column in offset_tiles:
            var x := -_half_extent + LAWN_TILE * (float(column) + 1.0)
            var z := -_half_extent + LAWN_TILE * (float(row) + 1.0)
            second.set_instance_transform(
                row * offset_tiles + column,
                Transform3D(Basis.IDENTITY, Vector3(x, 0.012, z))
            )
    var layer := MultiMeshInstance3D.new()
    layer.name = "LawnAlt"
    layer.multimesh = second
    layer.material_override = _matte(LAWN_B)
    add_child(layer)


## Haie basse qui ferme le terrain jouable.
func _add_hedge() -> void:
    var builder := FlatMeshBuilder.new()
    var extent := _half_extent + 0.6
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(0, 0.35, side * extent), Vector3(extent * 2.0, 0.7, 1.2), &"hedge")
        builder.add_box(Vector3(side * extent, 0.35, 0), Vector3(1.2, 0.7, extent * 2.0), &"hedge")
    var instance := MeshInstance3D.new()
    instance.name = "Hedge"
    instance.mesh = builder.commit({&"hedge": _matte(HEDGE), &"ink": _matte(HEDGE)})
    add_child(instance)


## Route perpendiculaire au quai, le long du bord nord de la carte.
func _add_road() -> void:
    var builder := FlatMeshBuilder.new()
    var length := _half_extent * 7.0
    var offset := _half_extent + 6.0
    builder.add_box(Vector3(0, 0.01, -offset), Vector3(length, 0.02, 5.0), &"road")
    for index in 26:
        var x := -length * 0.5 + 6.0 + float(index) * (length / 26.0)
        builder.add_box(Vector3(x, 0.03, -offset), Vector3(2.4, 0.02, 0.24), &"line")
    var instance := MeshInstance3D.new()
    instance.name = "Road"
    instance.mesh = builder.commit(
        {&"road": _matte(ROAD), &"line": _matte(ROAD_LINE), &"ink": _matte(ROAD)}
    )
    add_child(instance)


## Collines basses en cones : une ligne d'horizon qui donne du relief.
func _add_hills() -> void:
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.0
    mesh.bottom_radius = 1.0
    mesh.height = 1.0
    mesh.radial_segments = 7
    mesh.rings = 1
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.mesh = mesh
    multimesh.instance_count = HILL_COUNT
    var rng := RandomNumberGenerator.new()
    rng.seed = 20261214
    for index in HILL_COUNT:
        var angle := TAU * float(index) / float(HILL_COUNT) + rng.randf_range(-0.08, 0.08)
        var radius := rng.randf_range(NEAR_RADIUS, FAR_RADIUS) * _half_extent
        var height := rng.randf_range(5.0, 13.0)
        var width := rng.randf_range(8.0, 14.0)
        var basis := Basis.from_scale(Vector3(width, height, width))
        multimesh.set_instance_transform(
            index,
            Transform3D(basis, Vector3(cos(angle) * radius, 0.0, sin(angle) * radius))
        )
    var instance := MultiMeshInstance3D.new()
    instance.name = "Hills"
    instance.multimesh = multimesh
    instance.material_override = _matte(HILL)
    add_child(instance)


## Arbres : un tronc et une touffe, instancies.
func _add_trees() -> void:
    var foliage := CylinderMesh.new()
    foliage.top_radius = 0.0
    foliage.bottom_radius = 1.0
    foliage.height = 1.0
    foliage.radial_segments = 6
    foliage.rings = 1
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.mesh = foliage
    multimesh.instance_count = TREE_COUNT
    var trunks := MultiMesh.new()
    trunks.transform_format = MultiMesh.TRANSFORM_3D
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.16
    trunk_mesh.bottom_radius = 0.22
    trunk_mesh.height = 1.4
    trunk_mesh.radial_segments = 5
    trunk_mesh.rings = 1
    trunks.mesh = trunk_mesh
    trunks.instance_count = TREE_COUNT

    var rng := RandomNumberGenerator.new()
    rng.seed = 771
    for index in TREE_COUNT:
        var spot := _ring_point(rng, index, TREE_COUNT, 1.0, 1.9)
        var scale := rng.randf_range(1.6, 3.0)
        var basis := Basis.from_scale(Vector3(scale, scale * 1.5, scale))
        multimesh.set_instance_transform(index, Transform3D(basis, spot + Vector3(0, 1.5, 0)))
        trunks.set_instance_transform(index, Transform3D(Basis.IDENTITY, spot + Vector3(0, 0.7, 0)))

    var leaves := MultiMeshInstance3D.new()
    leaves.name = "Trees"
    leaves.multimesh = multimesh
    leaves.material_override = _matte(LEAF)
    add_child(leaves)
    var wood := MultiMeshInstance3D.new()
    wood.name = "Trunks"
    wood.multimesh = trunks
    wood.material_override = _matte(TRUNK)
    add_child(wood)


## Cailloux semes au bord de la grille.
func _add_rocks() -> void:
    var mesh := SphereMesh.new()
    mesh.radius = 0.5
    mesh.height = 0.7
    mesh.radial_segments = 6
    mesh.rings = 3
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.mesh = mesh
    multimesh.instance_count = ROCK_COUNT
    var rng := RandomNumberGenerator.new()
    rng.seed = 4242
    for index in ROCK_COUNT:
        var spot := _ring_point(rng, index, ROCK_COUNT, 1.0, 1.35)
        var scale := rng.randf_range(0.6, 1.8)
        var basis := Basis.from_scale(Vector3(scale, scale * 0.7, scale))
        multimesh.set_instance_transform(index, Transform3D(basis, spot + Vector3(0, 0.15, 0)))
    var instance := MultiMeshInstance3D.new()
    instance.name = "Rocks"
    instance.multimesh = multimesh
    instance.material_override = _matte(ROCK)
    add_child(instance)


## Brume legere : les bords de la carte disparaissent au lieu de finir net.
func _soften_horizon() -> void:
    var world := get_node_or_null(^"../WorldEnvironment") as WorldEnvironment
    if world == null or world.environment == null:
        return
    var environment := world.environment
    environment.fog_enabled = true
    environment.fog_light_color = Color("#c6d2e0")
    environment.fog_light_energy = 1.0
    environment.fog_density = 0.004
    environment.fog_sky_affect = 0.4
    environment.fog_aerial_perspective = 0.6


## Point sur un anneau autour de la carte, hors de la grille jouable.
func _ring_point(rng: RandomNumberGenerator, index: int, total: int, near: float, far: float) -> Vector3:
    var angle := TAU * float(index) / float(total) + rng.randf_range(-0.09, 0.09)
    var radius := rng.randf_range(near, far) * _half_extent
    return Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)


func _matte(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 1.0
    material.metallic = 0.0
    return material

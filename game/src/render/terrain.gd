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
const LAWN_A := Color("#7d9077")
const LAWN_B := Color("#839680")
const HEDGE := Color("#4f6b3f")
const DIRT := Color("#6f6349")
const HOUSE_WALL := Color("#d9d3c4")
const HOUSE_ROOF := Color("#8a5a45")
const VALLEY := Color("#77896f")
const WINDOW_LIT := Color("#ffd66b")
## Rayon interieur des details semes : le centre reste libre pour construire.
const DETAIL_INNER := 17.0
const DETAIL_OUTER := 29.0
const BEIGE_RAIL := Color("#c9bda2")
const INK_LOCAL := Color("#0b1026")
const CLOUD_LOCAL := Color("#f4f1ea")
const LIME_LOCAL := Color("#c6ff00")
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
    _add_valley_floor()
    _add_lawn()
    _add_hedge()
    _add_fence()
    _add_road()
    _add_neighbours()
    _add_hills()
    _add_trees()
    _add_rocks()
    _add_details()
    _add_billboard()
    _soften_horizon()


## Sol de vallee : une grande nappe qui prolonge la pelouse hors du terrain.
func _add_valley_floor() -> void:
    var mesh := PlaneMesh.new()
    mesh.size = Vector2(_half_extent * 9.0, _half_extent * 9.0)
    var instance := MeshInstance3D.new()
    instance.name = "ValleyFloor"
    instance.mesh = mesh
    instance.material_override = _matte(VALLEY)
    instance.position.y = 0.004
    add_child(instance)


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


## Cloture a poteaux le long des quatre bords, par-dessus la haie.
func _add_fence() -> void:
    var builder := FlatMeshBuilder.new()
    var extent := _half_extent + 0.2
    var span := extent * 2.0
    var posts := int(span / 4.0)
    for index in posts + 1:
        var offset := -extent + float(index) * 4.0
        for side in [-1.0, 1.0]:
            builder.add_box(Vector3(offset, 0.8, side * extent), Vector3(0.18, 1.6, 0.18), &"post")
            builder.add_box(Vector3(side * extent, 0.8, offset), Vector3(0.18, 1.6, 0.18), &"post")
    for side in [-1.0, 1.0]:
        builder.add_box(Vector3(0, 1.35, side * extent), Vector3(span, 0.12, 0.1), &"rail")
        builder.add_box(Vector3(side * extent, 1.35, 0), Vector3(0.1, 0.12, span), &"rail")
        builder.add_box(Vector3(0, 0.65, side * extent), Vector3(span, 0.1, 0.08), &"rail")
        builder.add_box(Vector3(side * extent, 0.65, 0), Vector3(0.08, 0.1, span), &"rail")
    var instance := MeshInstance3D.new()
    instance.name = "Fence"
    instance.mesh = builder.commit({&"post": _matte(TRUNK), &"rail": _matte(BEIGE_RAIL), &"ink": _matte(TRUNK)})
    add_child(instance)


## Petites maisons voisines hors du terrain : le quartier existe.
func _add_neighbours() -> void:
    var bodies := MultiMesh.new()
    bodies.transform_format = MultiMesh.TRANSFORM_3D
    var body_mesh := BoxMesh.new()
    body_mesh.size = Vector3.ONE
    bodies.mesh = body_mesh

    var roofs := MultiMesh.new()
    roofs.transform_format = MultiMesh.TRANSFORM_3D
    var roof_mesh := CylinderMesh.new()
    roof_mesh.top_radius = 0.0
    roof_mesh.bottom_radius = 0.78
    roof_mesh.height = 0.42
    roof_mesh.radial_segments = 4
    roof_mesh.rings = 1
    roofs.mesh = roof_mesh

    var windows := MultiMesh.new()
    windows.transform_format = MultiMesh.TRANSFORM_3D
    var window_mesh := BoxMesh.new()
    window_mesh.size = Vector3(1.0, 1.0, 1.0)
    windows.mesh = window_mesh

    var rng := RandomNumberGenerator.new()
    rng.seed = 5150
    var spots: Array[Transform3D] = []
    for index in 14:
        var angle := TAU * float(index) / 14.0 + rng.randf_range(-0.12, 0.12)
        var radius := rng.randf_range(_half_extent * 1.2, _half_extent * 1.55)
        var spot := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
        if absf(spot.z + _half_extent + 6.0) < 7.0:
            continue
        if spot.length() < _half_extent * 1.16:
            continue
        spots.append(Transform3D(Basis(Vector3.UP, angle + rng.randf_range(-0.25, 0.25)), spot))

    bodies.instance_count = spots.size()
    roofs.instance_count = spots.size()
    windows.instance_count = spots.size() * 2
    for index in spots.size():
        var transform := spots[index]
        var width := rng.randf_range(4.2, 6.4)
        var depth := rng.randf_range(4.0, 5.6)
        var height := rng.randf_range(2.6, 3.8)
        var body_basis := transform.basis * Basis.from_scale(Vector3(width, height, depth))
        bodies.set_instance_transform(
            index,
            Transform3D(body_basis, transform.origin + Vector3(0, height * 0.5, 0))
        )
        var roof_basis := transform.basis * Basis.from_scale(
            Vector3(width * 1.15, 1.0, depth * 1.15)
        )
        roofs.set_instance_transform(
            index,
            Transform3D(roof_basis, transform.origin + Vector3(0, height + 0.42, 0))
        )
        for side in 2:
            var offset := transform.basis * Vector3(
                (float(side) - 0.5) * width * 0.46,
                height * 0.62,
                depth * 0.505
            )
            windows.set_instance_transform(
                index * 2 + side,
                Transform3D(
                    transform.basis * Basis.from_scale(Vector3(0.5, 0.62, 0.06)),
                    transform.origin + offset
                )
            )

    var walls := MultiMeshInstance3D.new()
    walls.name = "NeighbourWalls"
    walls.multimesh = bodies
    walls.material_override = _matte(HOUSE_WALL)
    walls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(walls)
    var tops := MultiMeshInstance3D.new()
    tops.name = "NeighbourRoofs"
    tops.multimesh = roofs
    tops.material_override = _matte(HOUSE_ROOF)
    tops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(tops)
    var lit := MultiMeshInstance3D.new()
    lit.name = "NeighbourWindows"
    lit.multimesh = windows
    lit.material_override = _glow()
    lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(lit)


## Details semes dans la zone jouable : touffes, cailloux, taches de terre.
## Ils ne bloquent rien et disparaissent sous les batiments poses dessus.
func _add_details() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 31415

    var tuft := CylinderMesh.new()
    tuft.top_radius = 0.02
    tuft.bottom_radius = 0.22
    tuft.height = 0.34
    tuft.radial_segments = 4
    tuft.rings = 1
    var tufts := MultiMesh.new()
    tufts.transform_format = MultiMesh.TRANSFORM_3D
    tufts.mesh = tuft
    tufts.instance_count = 150
    for index in 150:
        var spot := _detail_point(rng)
        var scale := rng.randf_range(0.6, 1.6)
        var basis := Basis.from_scale(Vector3(scale, scale * rng.randf_range(0.8, 1.4), scale))
        tufts.set_instance_transform(index, Transform3D(basis, spot))
    var leaves := MultiMeshInstance3D.new()
    leaves.name = "Tufts"
    leaves.multimesh = tufts
    leaves.material_override = _matte(LEAF.darkened(0.15))
    add_child(leaves)

    var stone := SphereMesh.new()
    stone.radius = 0.3
    stone.height = 0.28
    stone.radial_segments = 5
    stone.rings = 2
    var stones := MultiMesh.new()
    stones.transform_format = MultiMesh.TRANSFORM_3D
    stones.mesh = stone
    stones.instance_count = 46
    for index in 46:
        var spot := _detail_point(rng)
        var scale := rng.randf_range(0.5, 1.4)
        stones.set_instance_transform(
            index,
            Transform3D(Basis.from_scale(Vector3(scale, scale * 0.6, scale)), spot)
        )
    var rocks := MultiMeshInstance3D.new()
    rocks.name = "Stones"
    rocks.multimesh = stones
    rocks.material_override = _matte(ROCK)
    add_child(rocks)

    var patch := PlaneMesh.new()
    patch.size = Vector2(1.0, 1.0)
    var dirt := MultiMesh.new()
    dirt.transform_format = MultiMesh.TRANSFORM_3D
    dirt.mesh = patch
    dirt.instance_count = 14
    for index in 14:
        var spot := _detail_point(rng)
        var size := rng.randf_range(1.0, 2.1)
        var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(size, 1.0, size))
        dirt.set_instance_transform(index, Transform3D(basis, spot + Vector3(0, 0.015, 0)))
    var ground := MultiMeshInstance3D.new()
    ground.name = "Dirt"
    ground.multimesh = dirt
    ground.material_override = _matte(DIRT)
    add_child(ground)


## Un point dans la couronne interieure, jamais au centre.
func _detail_point(rng: RandomNumberGenerator) -> Vector3:
    var angle := rng.randf_range(0.0, TAU)
    var radius := rng.randf_range(DETAIL_INNER, DETAIL_OUTER)
    return Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)


## Panneau de chantier au bord du terrain, face a la camera par defaut.
func _add_billboard() -> void:
    var builder := FlatMeshBuilder.new()
    var spot := Vector3(-_half_extent + 5.0, 0.0, _half_extent - 5.0)
    for side in [-1.0, 1.0]:
        builder.add_box(spot + Vector3(side * 1.8, 1.4, 0.0), Vector3(0.18, 2.8, 0.18), &"ink")
    builder.add_box(spot + Vector3(0, 2.5, 0.0), Vector3(4.2, 1.9, 0.14), &"ink")
    builder.add_box(spot + Vector3(0, 2.5, 0.11), Vector3(3.9, 1.6, 0.04), &"panel")
    builder.add_box(spot + Vector3(0, 3.0, 0.15), Vector3(2.6, 0.28, 0.03), &"stripe")
    builder.add_box(spot + Vector3(0, 2.45, 0.15), Vector3(1.8, 0.16, 0.03), &"stripe")
    var instance := MeshInstance3D.new()
    instance.name = "Billboard"
    instance.mesh = builder.commit(
        {
            &"ink": _matte(INK_LOCAL),
            &"panel": _matte(CLOUD_LOCAL),
            &"stripe": _matte(LIME_LOCAL),
        }
    )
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
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
    environment.fog_density = 0.0035
    environment.fog_sky_affect = 0.4
    environment.fog_aerial_perspective = 0.6


## Point sur un anneau autour de la carte, hors de la grille jouable.
func _ring_point(rng: RandomNumberGenerator, index: int, total: int, near: float, far: float) -> Vector3:
    var angle := TAU * float(index) / float(total) + rng.randf_range(-0.09, 0.09)
    var radius := rng.randf_range(near, far) * _half_extent
    return Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)


func _glow() -> StandardMaterial3D:
    var material := _matte(WINDOW_LIT)
    material.emission_enabled = true
    material.emission = WINDOW_LIT
    material.emission_energy_multiplier = 0.8
    return material


func _matte(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 1.0
    material.metallic = 0.0
    return material

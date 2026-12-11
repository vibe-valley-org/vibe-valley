class_name BureauAgentView
extends Node3D
## Vue 3D du bureau d'agent, construite procéduralement.
##
## Le mesh tient dans une emprise de 2 x 2 cases (4 m x 4 m), origine au centre
## de l'emprise, base à Y = 0. Les niveaux 2 à 5 activent des props séparés et
## l'état en veille coupe l'émission des écrans sans dupliquer le mesh.
## Aucune texture : cinq couleurs unies, matériaux mats, flat shading.

const FOOTPRINT := Vector2i(2, 2)
const MAX_LEVEL := 5
const PLINTH_HEIGHT := 0.10

## Palette unique du bâtiment : cinq couleurs, aucune texture.
const COLOR_CONCRETE := Color("3a4152")
const COLOR_WALL := Color("e4ddc9")
const COLOR_WOOD := Color("b97a4b")
const COLOR_CHARCOAL := Color("1b1e29")
const COLOR_GLOW := Color("c6ff00")
const COLOR_OFF := Color("232838")

## Ordre fixe des surfaces dans chaque mesh, pour retrouver les surfaces émises.
const SURFACE_ORDER := [&"concrete", &"wall", &"wood", &"charcoal", &"accent", &"glow"]

@export_range(1, 5) var level := 1:
    set(value):
        level = clampi(value, 1, MAX_LEVEL)
        _apply_level()


## État en veille : écrans et néon éteints, sans changer la géométrie.
@export var active := true:
    set(value):
        active = value
        _apply_power()

var _materials: Dictionary = {}
var _off_material: StandardMaterial3D
var _parts: Dictionary = {}
var _glow_surfaces: Array = []


func _ready() -> void:
    _build_materials()
    _build_parts()
    _apply_level()
    _apply_power()


## Nombre de triangles réellement rendus au niveau courant.
func get_triangle_count() -> int:
    var total := 0
    for part: MeshInstance3D in _parts.values():
        if part.visible:
            total += _mesh_triangles(part.mesh)
    return total


func _build_materials() -> void:
    for key in SURFACE_ORDER:
        _materials[key] = _matte_material(_color_for(key))
    _materials[&"glow"] = _glow_material()
    _off_material = _matte_material(COLOR_OFF)


func _color_for(key: StringName) -> Color:
    match key:
        &"concrete":
            return COLOR_CONCRETE
        &"wall":
            return COLOR_WALL
        &"wood":
            return COLOR_WOOD
        &"charcoal":
            return COLOR_CHARCOAL
        &"accent":
            return COLOR_GLOW
        _:
            return COLOR_GLOW


func _matte_material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 1.0
    material.metallic = 0.0
    material.metallic_specular = 0.1
    return material


func _glow_material() -> StandardMaterial3D:
    var material := _matte_material(COLOR_GLOW)
    material.emission_enabled = true
    material.emission = COLOR_GLOW
    material.emission_energy_multiplier = 1.4
    return material


func _build_parts() -> void:
    _parts[&"Static"] = _commit_part(_static_geometry(), &"Static")
    _parts[&"SecondScreen"] = _commit_part(_second_screen_geometry(), &"SecondScreen")
    _parts[&"Plant"] = _commit_part(_plant_geometry(), &"Plant")
    _parts[&"NeonSign"] = _commit_part(_neon_geometry(), &"NeonSign")
    _parts[&"Upgrade"] = _commit_part(_upgrade_geometry(), &"Upgrade")


func _apply_level() -> void:
    if _parts.is_empty():
        return
    _parts[&"SecondScreen"].visible = level >= 2
    _parts[&"Plant"].visible = level >= 3
    _parts[&"NeonSign"].visible = level >= 4
    _parts[&"Upgrade"].visible = level >= 5


func _apply_power() -> void:
    var override_material: StandardMaterial3D = null if active else _off_material
    for entry: Dictionary in _glow_surfaces:
        var part: MeshInstance3D = entry["part"]
        for surface: int in entry["surfaces"]:
            part.set_surface_override_material(surface, override_material)


# --- Assemblage des meshes -------------------------------------------------

func _new_part() -> Dictionary:
    return {"groups": {}}


func _add_box(
    part: Dictionary,
    material_key: StringName,
    center: Vector3,
    size: Vector3,
    basis := Basis.IDENTITY
) -> void:
    var box := BoxMesh.new()
    box.size = size
    _add_mesh(part, material_key, box, center, basis)


func _add_mesh(
    part: Dictionary,
    material_key: StringName,
    mesh: Mesh,
    center: Vector3,
    basis := Basis.IDENTITY
) -> void:
    var groups: Dictionary = part["groups"]
    if not groups.has(material_key):
        groups[material_key] = []
    groups[material_key].append([mesh, Transform3D(basis, center)])


func _commit_part(part: Dictionary, node_name: StringName) -> MeshInstance3D:
    var mesh := ArrayMesh.new()
    var groups: Dictionary = part["groups"]
    var glow: Array = []
    for key in SURFACE_ORDER:
        if not groups.has(key):
            continue
        var tool := SurfaceTool.new()
        tool.begin(Mesh.PRIMITIVE_TRIANGLES)
        for entry: Array in groups[key]:
            tool.append_from(entry[0], 0, entry[1])
        tool.commit(mesh)
        var surface := mesh.get_surface_count() - 1
        mesh.surface_set_material(surface, _materials[key])
        if key == &"glow":
            glow.append(surface)

    var instance := MeshInstance3D.new()
    instance.name = node_name
    instance.mesh = mesh
    add_child(instance)
    if not glow.is_empty():
        _glow_surfaces.append({"part": instance, "surfaces": glow})
    return instance


func _mesh_triangles(mesh: Mesh) -> int:
    var total := 0
    for surface in mesh.get_surface_count():
        var arrays := mesh.surface_get_arrays(surface)
        var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
        if indices.size() > 0:
            total += indices.size() / 3
            continue
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        total += vertices.size() / 3
    return total


# --- Géométrie -------------------------------------------------------------

## Niveau 1 : dalle, deux murs, bureau, écran, chaise et câbles.
func _static_geometry() -> Dictionary:
    var part := _new_part()
    var slab := Vector3(0.0, PLINTH_HEIGHT * 0.5, 0.0)
    _add_box(part, &"concrete", slab, Vector3(4.0, PLINTH_HEIGHT, 4.0))
    _add_box(part, &"wall", Vector3(0.0, 1.0, -1.95), Vector3(3.9, 1.8, 0.1))
    _add_box(part, &"wall", Vector3(-1.95, 0.65, 0.0), Vector3(0.1, 1.1, 3.9))
    _add_box(part, &"charcoal", Vector3(0.0, 0.2, -1.89), Vector3(3.86, 0.2, 0.04))
    _add_box(part, &"charcoal", Vector3(-1.89, 0.2, 0.0), Vector3(0.04, 0.2, 3.86))

    _add_box(part, &"wood", Vector3(0.0, 0.86, -1.25), Vector3(2.3, 0.08, 0.9))
    _add_box(part, &"charcoal", Vector3(-1.05, 0.48, -1.25), Vector3(0.08, 0.68, 0.84))
    _add_box(part, &"charcoal", Vector3(1.05, 0.48, -1.25), Vector3(0.08, 0.68, 0.84))
    _add_box(part, &"charcoal", Vector3(0.0, 0.925, -0.98), Vector3(0.7, 0.03, 0.24))
    _add_box(part, &"charcoal", Vector3(0.5, 0.925, -1.0), Vector3(0.08, 0.03, 0.12))

    _add_box(part, &"charcoal", Vector3(-0.35, 1.28, -1.48), Vector3(1.0, 0.58, 0.07))
    _add_box(part, &"glow", Vector3(-0.35, 1.28, -1.435), Vector3(0.88, 0.46, 0.02))
    _add_box(part, &"charcoal", Vector3(-0.35, 1.0, -1.52), Vector3(0.08, 0.16, 0.08))
    _add_box(part, &"charcoal", Vector3(-0.35, 0.925, -1.47), Vector3(0.4, 0.03, 0.18))

    _add_box(part, &"charcoal", Vector3(0.0, 0.14, -0.05), Vector3(0.5, 0.08, 0.5))
    _add_box(part, &"charcoal", Vector3(0.0, 0.30, -0.05), Vector3(0.1, 0.28, 0.1))
    _add_box(part, &"wood", Vector3(0.0, 0.47, -0.05), Vector3(0.62, 0.1, 0.6))
    _add_box(part, &"charcoal", Vector3(0.0, 0.82, -0.38), Vector3(0.58, 0.62, 0.1))

    _add_box(part, &"charcoal", Vector3(-0.62, 0.6, -1.62), Vector3(0.05, 0.56, 0.05))
    _add_box(part, &"charcoal", Vector3(-0.62, 0.13, -1.35), Vector3(0.05, 0.05, 0.55))
    _add_box(part, &"charcoal", Vector3(0.95, 0.55, -1.62), Vector3(0.05, 0.46, 0.05))
    _add_box(part, &"charcoal", Vector3(0.95, 0.13, -1.45), Vector3(0.35, 0.05, 0.05))
    return part


## Niveau 2 : second écran, légèrement de biais.
func _second_screen_geometry() -> Dictionary:
    var part := _new_part()
    var basis := Basis(Vector3.UP, deg_to_rad(-14.0))
    var bezel := Vector3(0.62, 1.22, -1.46)
    _add_box(part, &"charcoal", bezel, Vector3(0.78, 0.44, 0.06), basis)
    _add_box(part, &"glow", bezel + basis * Vector3(0.0, 0.0, 0.04), Vector3(0.68, 0.34, 0.02), basis)
    _add_box(part, &"charcoal", Vector3(0.62, 1.0, -1.5), Vector3(0.06, 0.18, 0.06))
    _add_box(part, &"charcoal", Vector3(0.62, 0.925, -1.47), Vector3(0.32, 0.03, 0.16))
    return part


## Niveau 3 : plante de bureau, trois feuilles coniques.
func _plant_geometry() -> Dictionary:
    var part := _new_part()
    _add_box(part, &"concrete", Vector3(-1.5, 0.28, 1.3), Vector3(0.36, 0.36, 0.36))
    _add_leaf(part, Vector3(-1.5, 0.76, 1.3), Basis.IDENTITY)
    _add_leaf(part, Vector3(-1.34, 0.7, 1.3), Basis(Vector3.BACK, deg_to_rad(-22.0)))
    _add_leaf(part, Vector3(-1.5, 0.66, 1.44), Basis(Vector3.RIGHT, deg_to_rad(22.0)))
    return part


func _add_leaf(part: Dictionary, center: Vector3, basis: Basis) -> void:
    var leaf := CylinderMesh.new()
    leaf.top_radius = 0.0
    leaf.bottom_radius = 0.16
    leaf.height = 0.6
    leaf.radial_segments = 5
    leaf.rings = 1
    _add_mesh(part, &"accent", leaf, center, basis)


## Niveau 4 : néon mural en équerre, deux fixations.
func _neon_geometry() -> Dictionary:
    var part := _new_part()
    _add_box(part, &"glow", Vector3(0.0, 1.76, -1.84), Vector3(1.3, 0.09, 0.05))
    _add_box(part, &"glow", Vector3(-0.65, 1.64, -1.84), Vector3(0.09, 0.33, 0.05))
    _add_box(part, &"glow", Vector3(0.65, 1.64, -1.84), Vector3(0.09, 0.33, 0.05))
    _add_box(part, &"charcoal", Vector3(-0.45, 1.76, -1.885), Vector3(0.05, 0.12, 0.05))
    _add_box(part, &"charcoal", Vector3(0.45, 1.76, -1.885), Vector3(0.05, 0.12, 0.05))
    return part


## Niveau 5 : tour GPU sous le bureau, mug, cartons empilés.
func _upgrade_geometry() -> Dictionary:
    var part := _new_part()
    _add_box(part, &"charcoal", Vector3(0.82, 0.42, -1.52), Vector3(0.34, 0.6, 0.34))
    for index in 3:
        var y := 0.32 + float(index) * 0.1
        _add_box(part, &"glow", Vector3(0.82, y, -1.34), Vector3(0.2, 0.03, 0.02))

    var mug := CylinderMesh.new()
    mug.top_radius = 0.075
    mug.bottom_radius = 0.065
    mug.height = 0.11
    mug.radial_segments = 8
    mug.rings = 1
    _add_mesh(part, &"wall", mug, Vector3(0.65, 0.955, -1.5))

    _add_box(part, &"wood", Vector3(1.15, 0.26, 0.9), Vector3(0.5, 0.32, 0.5))
    _add_box(
        part,
        &"wood",
        Vector3(1.17, 0.52, 0.88),
        Vector3(0.36, 0.22, 0.36),
        Basis(Vector3.UP, deg_to_rad(15.0))
    )
    return part

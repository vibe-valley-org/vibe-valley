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
const WALL_TOP := 1.90

## Palette de l'acte 1, gelée depuis vibe-valley-brand/04-colors.md : Cloud,
## Ink, Cash Gold et Slop Lime. Le beige est un neutre dérivé, sans rôle de marque.
const CLOUD := Color("#F4F1EA")
const BEIGE := Color("#D8CCB2")
const INK := Color("#0B1026")
const GOLD := Color("#FFC53D")
const LIME := Color("#C6FF00")
## Veille : Ink éclairci, pour rester lisible sur les fonds Ink.
const STANDBY := Color("#3A3F52")

## Ordre fixe des surfaces dans chaque mesh, pour retrouver les surfaces émises.
const SURFACE_ORDER := [&"cloud", &"beige", &"ink", &"gold", &"lime", &"lime_glow"]

@export_range(1, 5) var level := 1:
    set(value):
        level = clampi(value, 1, MAX_LEVEL)
        _apply_level()


## État en veille : écrans et néon éteints, sans changer la géométrie.
@export var active := true:
    set(value):
        active = value
        _apply_power()

## Réglage du Slop Meter : la lueur des écrans tire vers le lime du slop quand
## le joueur pousse le volume, et reste blanche à haute qualité.
@export_range(0, 100) var meter := 50:
    set(value):
        meter = clampi(value, 0, 100)
        if _built:
            _apply_meter()

var _materials: Dictionary = {}
var _off_material: StandardMaterial3D
var _parts: Dictionary = {}
var _glow_surfaces: Array = []
var _built := false
## Battement des ecrans : un bureau qui travaille clignote, un bureau en veille non.
var _pulse := 0.0


func _ready() -> void:
    _built = true
    _build_materials()
    _build_parts()
    _apply_level()
    _apply_power()
    _apply_meter()
    set_process(active)


## Les dalles eclairees respirent tant que le bureau tourne.
func _process(delta: float) -> void:
    _pulse = fmod(_pulse + delta, TAU)
    var energy := 0.3 + 0.14 * sin(_pulse * 3.2) + 0.05 * sin(_pulse * 11.0)
    (_materials[&"lime_glow"] as StandardMaterial3D).emission_energy_multiplier = energy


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
    _materials[&"lime_glow"] = _glow_material()
    _off_material = _matte_material(STANDBY)


func _color_for(key: StringName) -> Color:
    match key:
        &"cloud":
            return CLOUD
        &"beige":
            return BEIGE
        &"ink":
            return INK
        &"gold":
            return GOLD
        &"lime":
            return LIME
        _:
            return LIME


func _matte_material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 1.0
    material.metallic = 0.0
    material.metallic_specular = 0.1
    return material


func _glow_material() -> StandardMaterial3D:
    var material := _matte_material(LIME)
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.emission_enabled = true
    material.emission = LIME
    material.emission_energy_multiplier = 0.3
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


## Seules les surfaces `lime_glow` s'éteignent en veille. La plante et le tapis
## gardent leur lime mat : ce ne sont pas des éléments alimentés.
## Teinte de la lueur, du blanc qualite au lime volume.
func _apply_meter() -> void:
    if _materials.is_empty():
        return
    var tint := CLOUD.lerp(LIME, float(meter) / 100.0)
    var glow := _materials[&"lime_glow"] as StandardMaterial3D
    glow.albedo_color = tint
    glow.emission = tint


func _apply_power() -> void:
    set_process(active)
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


func _add_cylinder(
    part: Dictionary,
    material_key: StringName,
    center: Vector3,
    top_radius: float,
    bottom_radius: float,
    height: float,
    segments: int,
    basis := Basis.IDENTITY
) -> void:
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = top_radius
    cylinder.bottom_radius = bottom_radius
    cylinder.height = height
    cylinder.radial_segments = segments
    cylinder.rings = 1
    _add_mesh(part, material_key, cylinder, center, basis)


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
        if key == &"lime_glow":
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


# --- Niveau 1 --------------------------------------------------------------

func _static_geometry() -> Dictionary:
    var part := _new_part()
    _add_base(part)
    _add_walls(part)
    _add_wall_details(part)
    _add_desk(part)
    _add_main_screen(part)
    _add_peripherals(part)
    _add_chair(part)
    _add_cables(part)
    _add_clutter(part)
    return part


## Dalle, rebord des côtés ouverts et tapis de sol.
func _add_base(part: Dictionary) -> void:
    _add_box(part, &"beige", Vector3(0.0, 0.05, 0.0), Vector3(4.0, 0.10, 4.0))
    _add_box(part, &"ink", Vector3(0.0, 0.135, 1.96), Vector3(4.0, 0.05, 0.08))
    _add_box(part, &"ink", Vector3(1.96, 0.135, 0.0), Vector3(0.08, 0.05, 4.0))


## Deux murs ouverts vers la caméra, avec chapeau et plinthe.
func _add_walls(part: Dictionary) -> void:
    _add_box(part, &"cloud", Vector3(0.0, 1.0, -1.95), Vector3(3.9, 1.8, 0.1))
    _add_box(part, &"cloud", Vector3(-1.95, 0.65, 0.0), Vector3(0.1, 1.1, 3.9))
    _add_box(part, &"ink", Vector3(0.0, WALL_TOP + 0.025, -1.95), Vector3(3.9, 0.05, 0.1))
    _add_box(part, &"ink", Vector3(-1.95, 1.225, 0.0), Vector3(0.1, 0.05, 3.9))
    _add_box(part, &"ink", Vector3(0.0, 0.22, -1.88), Vector3(3.86, 0.22, 0.05))
    _add_box(part, &"ink", Vector3(-1.88, 0.22, 0.0), Vector3(0.05, 0.22, 3.86))


## Pegboard, outils, post-it et affiche : la personnalité du garage.
func _add_wall_details(part: Dictionary) -> void:
    _add_box(part, &"beige", Vector3(-1.25, 1.35, -1.885), Vector3(0.9, 0.7, 0.03))
    _add_box(part, &"ink", Vector3(-1.25, 1.72, -1.875), Vector3(0.98, 0.045, 0.04))
    _add_box(part, &"ink", Vector3(-1.25, 0.98, -1.875), Vector3(0.98, 0.045, 0.04))
    _add_box(part, &"ink", Vector3(-1.72, 1.35, -1.875), Vector3(0.045, 0.78, 0.04))
    _add_box(part, &"ink", Vector3(-0.78, 1.35, -1.875), Vector3(0.045, 0.78, 0.04))

    _add_box(part, &"ink", Vector3(-1.5, 1.38, -1.855), Vector3(0.04, 0.26, 0.04))
    _add_box(part, &"ink", Vector3(-1.5, 1.52, -1.855), Vector3(0.12, 0.06, 0.04))
    _add_box(part, &"lime", Vector3(-1.06, 1.46, -1.855), Vector3(0.06, 0.12, 0.04))
    _add_box(part, &"ink", Vector3(-1.06, 1.3, -1.855), Vector3(0.03, 0.18, 0.03))

    _add_box(part, &"cloud", Vector3(-1.6, 1.58, -1.855), Vector3(0.13, 0.13, 0.02))
    _add_box(part, &"cloud", Vector3(-1.4, 1.62, -1.855), Vector3(0.13, 0.13, 0.02))
    _add_box(part, &"gold", Vector3(-1.22, 1.57, -1.855), Vector3(0.13, 0.13, 0.02))

    _add_box(part, &"ink", Vector3(-1.885, 0.85, 0.9), Vector3(0.04, 0.52, 0.4))
    _add_box(part, &"gold", Vector3(-1.86, 0.85, 0.9), Vector3(0.02, 0.44, 0.32))

    _add_cylinder(part, &"ink", Vector3(1.55, 1.62, -1.88), 0.16, 0.16, 0.03, 6, Basis(Vector3.RIGHT, deg_to_rad(90.0)))
    _add_box(part, &"gold", Vector3(1.55, 1.65, -1.86), Vector3(0.018, 0.11, 0.015))
    _add_box(part, &"gold", Vector3(1.58, 1.62, -1.86), Vector3(0.09, 0.018, 0.015))


## Bureau : plateau, caisson à tiroirs, pied métal, passe-câble.
func _add_desk(part: Dictionary) -> void:
    _add_box(part, &"gold", Vector3(0.0, 0.88, -1.15), Vector3(2.3, 0.07, 0.9))
    _add_box(part, &"ink", Vector3(0.0, 0.825, -0.72), Vector3(2.3, 0.08, 0.05))
    _add_box(part, &"ink", Vector3(-1.08, 0.49, -1.15), Vector3(0.06, 0.71, 0.84))
    _add_box(part, &"beige", Vector3(1.0, 0.49, -1.15), Vector3(0.28, 0.71, 0.84))
    _add_box(part, &"ink", Vector3(1.0, 0.67, -0.715), Vector3(0.24, 0.22, 0.025))
    _add_box(part, &"ink", Vector3(1.0, 0.40, -0.715), Vector3(0.24, 0.22, 0.025))
    _add_box(part, &"gold", Vector3(1.0, 0.67, -0.735), Vector3(0.14, 0.03, 0.03))
    _add_box(part, &"gold", Vector3(1.0, 0.40, -0.735), Vector3(0.14, 0.03, 0.03))
    _add_box(part, &"ink", Vector3(0.0, 0.80, -1.42), Vector3(1.7, 0.05, 0.12))


## Écran principal : dalle éteignable, lignes de terminal, pied et webcam.
func _add_main_screen(part: Dictionary) -> void:
    _add_box(part, &"ink", Vector3(-0.4, 1.29, -1.46), Vector3(1.0, 0.6, 0.07))
    _add_box(part, &"lime_glow", Vector3(-0.4, 1.29, -1.415), Vector3(0.9, 0.5, 0.02))
    _add_box(part, &"ink", Vector3(-0.62, 1.40, -1.402), Vector3(0.34, 0.035, 0.012))
    _add_box(part, &"ink", Vector3(-0.56, 1.315, -1.402), Vector3(0.44, 0.03, 0.012))
    _add_box(part, &"ink", Vector3(-0.66, 1.23, -1.402), Vector3(0.24, 0.03, 0.012))
    _add_box(part, &"ink", Vector3(-0.4, 1.02, -1.5), Vector3(0.1, 0.18, 0.06))
    _add_box(part, &"ink", Vector3(-0.4, 0.93, -1.46), Vector3(0.42, 0.025, 0.22))
    _add_box(part, &"ink", Vector3(-0.4, 1.61, -1.46), Vector3(0.12, 0.07, 0.07))
    _add_box(part, &"lime_glow", Vector3(-0.4, 1.61, -1.415), Vector3(0.03, 0.03, 0.015))


## Clavier à touches, souris : les détails qui font lire le poste de travail.
func _add_peripherals(part: Dictionary) -> void:
    _add_box(part, &"ink", Vector3(0.0, 0.925, -0.98), Vector3(0.72, 0.025, 0.26))
    for column in [-0.18, 0.18]:
        for row in [-1.03, -0.92]:
            _add_box(part, &"cloud", Vector3(column, 0.945, row), Vector3(0.12, 0.018, 0.07))
    _add_box(part, &"ink", Vector3(0.5, 0.94, -1.0), Vector3(0.09, 0.04, 0.13))
    _add_box(part, &"cloud", Vector3(0.5, 0.962, -1.02), Vector3(0.02, 0.01, 0.05))


## Chaise de bureau : assise, dossier incliné, logo, accoudoirs, étoile.
func _add_chair(part: Dictionary) -> void:
    _add_box(part, &"beige", Vector3(0.0, 0.55, -0.05), Vector3(0.62, 0.08, 0.6))
    _add_box(part, &"ink", Vector3(0.0, 0.605, -0.03), Vector3(0.54, 0.04, 0.52))
    var tilt := Basis(Vector3.RIGHT, deg_to_rad(-8.0))
    _add_box(part, &"ink", Vector3(0.0, 0.89, -0.37), Vector3(0.54, 0.52, 0.09), tilt)
    _add_box(part, &"gold", Vector3(0.0, 0.92, -0.37) + tilt * Vector3(0.0, 0.0, 0.055), Vector3(0.14, 0.14, 0.02), tilt)
    _add_box(part, &"ink", Vector3(0.0, 0.33, -0.05), Vector3(0.1, 0.26, 0.1))
    _add_box(part, &"ink", Vector3(0.0, 0.17, -0.05), Vector3(0.72, 0.05, 0.08))
    _add_box(part, &"ink", Vector3(0.0, 0.17, -0.05), Vector3(0.08, 0.05, 0.62))
    _add_box(part, &"ink", Vector3(0.33, 0.65, -0.05), Vector3(0.05, 0.16, 0.05))
    _add_box(part, &"ink", Vector3(-0.33, 0.65, -0.05), Vector3(0.05, 0.16, 0.05))
    _add_box(part, &"ink", Vector3(0.33, 0.74, -0.05), Vector3(0.08, 0.04, 0.32))
    _add_box(part, &"ink", Vector3(-0.33, 0.74, -0.05), Vector3(0.08, 0.04, 0.32))


## Câbles au sol et multiprise sous le bureau.
func _add_cables(part: Dictionary) -> void:
    _add_box(part, &"ink", Vector3(-0.45, 0.72, -1.55), Vector3(0.04, 0.56, 0.04))
    _add_box(part, &"ink", Vector3(0.05, 0.14, -1.55), Vector3(1.0, 0.04, 0.04))
    _add_box(part, &"ink", Vector3(0.55, 0.14, -1.35), Vector3(0.04, 0.04, 0.44))
    _add_box(part, &"ink", Vector3(0.9, 0.14, -1.13), Vector3(0.75, 0.04, 0.04))
    _add_box(part, &"ink", Vector3(1.3, 0.14, -1.0), Vector3(0.4, 0.06, 0.12))
    _add_box(part, &"lime_glow", Vector3(1.2, 0.175, -1.0), Vector3(0.03, 0.015, 0.03))
    _add_box(part, &"lime_glow", Vector3(1.3, 0.175, -1.0), Vector3(0.03, 0.015, 0.03))


## Poubelle et paperasse : le désordre d'un garage qui produit du slop.
func _add_clutter(part: Dictionary) -> void:
    _add_cylinder(part, &"cloud", Vector3(1.6, 0.25, 0.35), 0.18, 0.15, 0.3, 8)
    _add_box(part, &"cloud", Vector3(1.58, 0.43, 0.35), Vector3(0.14, 0.18, 0.14), Basis(Vector3.UP, deg_to_rad(20.0)))


# --- Props de niveau -------------------------------------------------------

## Niveau 2 : second écran sur bras, nettement plus haut que le principal.
func _second_screen_geometry() -> Dictionary:
    var part := _new_part()
    _add_box(part, &"ink", Vector3(0.95, 1.15, -1.55), Vector3(0.06, 0.5, 0.06))
    _add_box(part, &"ink", Vector3(0.72, 1.37, -1.55), Vector3(0.52, 0.06, 0.06))
    var basis := Basis(Vector3.UP, deg_to_rad(-10.0))
    var bezel := Vector3(0.55, 1.38, -1.5)
    _add_box(part, &"ink", bezel, Vector3(0.82, 0.48, 0.06), basis)
    _add_box(part, &"lime_glow", bezel + basis * Vector3(0.0, 0.0, 0.04), Vector3(0.72, 0.38, 0.02), basis)
    _add_box(part, &"ink", bezel + basis * Vector3(-0.1, 0.05, 0.054), Vector3(0.34, 0.03, 0.012), basis)
    _add_box(part, &"ink", Vector3(0.88, 1.38, -1.52), Vector3(0.08, 0.08, 0.1))
    return part


## Niveau 3 : grande plante, tapis clair bordé de lime.
func _plant_geometry() -> Dictionary:
    var part := _new_part()
    _add_cylinder(part, &"ink", Vector3(-1.45, 0.32, 1.35), 0.26, 0.2, 0.44, 6)
    _add_cylinder(part, &"ink", Vector3(-1.45, 0.55, 1.35), 0.28, 0.28, 0.05, 6)
    _add_cylinder(part, &"ink", Vector3(-1.45, 0.565, 1.35), 0.23, 0.23, 0.03, 6)
    _add_leaf(part, Vector3(-1.45, 1.0, 1.35), 0.85, Basis.IDENTITY)
    _add_leaf(part, Vector3(-1.28, 0.95, 1.35), 0.75, Basis(Vector3.BACK, deg_to_rad(-24.0)))
    _add_leaf(part, Vector3(-1.62, 0.92, 1.35), 0.65, Basis(Vector3.BACK, deg_to_rad(24.0)))
    _add_leaf(part, Vector3(-1.45, 0.9, 1.52), 0.55, Basis(Vector3.RIGHT, deg_to_rad(24.0)))

    _add_box(part, &"ink", Vector3(0.0, 0.11, 0.6), Vector3(1.8, 0.02, 1.1))
    _add_box(part, &"lime", Vector3(0.0, 0.125, 1.15), Vector3(1.8, 0.012, 0.06))
    _add_box(part, &"lime", Vector3(0.0, 0.125, 0.05), Vector3(1.8, 0.012, 0.06))
    _add_box(part, &"lime", Vector3(-0.9, 0.125, 0.6), Vector3(0.06, 0.012, 1.1))
    _add_box(part, &"lime", Vector3(0.9, 0.125, 0.6), Vector3(0.06, 0.012, 1.1))
    return part


func _add_leaf(part: Dictionary, center: Vector3, height: float, basis: Basis) -> void:
    _add_cylinder(part, &"lime", center, 0.0, 0.14, height, 4, basis)


## Niveau 4 : néon en chevron et lampe de bureau allumée.
func _neon_geometry() -> Dictionary:
    var part := _new_part()
    _add_box(part, &"ink", Vector3(0.75, 1.70, -1.88), Vector3(1.0, 0.3, 0.04))
    _add_box(part, &"lime_glow", Vector3(0.7, 1.745, -1.85), Vector3(0.2, 0.06, 0.05), Basis(Vector3.BACK, deg_to_rad(-30.0)))
    _add_box(part, &"lime_glow", Vector3(0.7, 1.655, -1.85), Vector3(0.2, 0.06, 0.05), Basis(Vector3.BACK, deg_to_rad(30.0)))
    _add_box(part, &"ink", Vector3(0.45, 1.7, -1.875), Vector3(0.05, 0.06, 0.05))
    return part


## Niveau 5 : baie serveur haute, cartons, mug.
func _upgrade_geometry() -> Dictionary:
    var part := _new_part()
    _add_box(part, &"ink", Vector3(1.5, 0.8, -1.1), Vector3(0.56, 1.4, 0.46))
    _add_box(part, &"ink", Vector3(1.5, 1.525, -1.1), Vector3(0.62, 0.05, 0.52))
    for index in 3:
        _add_box(part, &"lime_glow", Vector3(1.5, 0.3 + float(index) * 0.22, -0.86), Vector3(0.36, 0.04, 0.02))
    _add_box(part, &"cloud", Vector3(1.5, 1.15, -0.86), Vector3(0.4, 0.1, 0.02))
    _add_box(part, &"cloud", Vector3(1.5, 1.3, -0.86), Vector3(0.4, 0.1, 0.02))

    _add_cylinder(part, &"cloud", Vector3(-0.78, 0.98, -1.05), 0.075, 0.065, 0.13, 8)
    _add_box(part, &"cloud", Vector3(-0.7, 0.98, -1.05), Vector3(0.06, 0.07, 0.03))

    _add_box(part, &"beige", Vector3(1.15, 0.27, 0.9), Vector3(0.55, 0.34, 0.5))
    var tilt := Basis(Vector3.UP, deg_to_rad(15.0))
    _add_box(part, &"beige", Vector3(1.17, 0.53, 0.88), Vector3(0.4, 0.24, 0.4), tilt)
    _add_box(part, &"cloud", Vector3(1.17, 0.66, 0.88), Vector3(0.08, 0.012, 0.42), tilt)
    return part

extends SceneTree
## Teste les décors et props de l'acte 1 importés en GLB (D-048, D-049).
##
## Vérifie les budgets de l'acte : triangles, matériaux et surfaces par asset,
## l'ancrage au sol, l'emprise du garage et la présence du clip de porte.
##
## Le nombre de surfaces est une estimation des draw calls, pas une mesure de
## scène : seul un rendu avec le garage et les props visibles ensemble donne le
## compte réel.

const GARAGE_SCENE: PackedScene = preload("res://assets/3d/buildings/bld_garage_a.glb")
const CARTON_SCENE: PackedScene = preload("res://assets/3d/props/prop_carton_a.glb")
const AGENT_SCENE: PackedScene = preload("res://assets/3d/characters/chr_agent_capsule_a.glb")

const GARAGE_MAX_TRIANGLES := 6000
const GARAGE_MAX_DRAW_CALLS := 8
const GARAGE_MAX_MATERIALS := 2
const GARAGE_FOOTPRINT := 3.78
const PROP_MAX_TRIANGLES := 1000
const AGENT_MAX_TRIANGLES := 800
const GROUND_TOLERANCE := 0.02
const FOOTPRINT_TOLERANCE := 0.1

var _failures := 0


func _initialize() -> void:
    _run.call_deferred()


func _check(condition: bool, message: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("Décor acte 1: " + message)


func _run() -> void:
    _check_budgets("garage", GARAGE_SCENE, GARAGE_MAX_TRIANGLES)
    _check_budgets("carton", CARTON_SCENE, PROP_MAX_TRIANGLES)
    _check_budgets("agent", AGENT_SCENE, AGENT_MAX_TRIANGLES)
    _check_vertex_colors("garage", GARAGE_SCENE)
    _check_vertex_colors("carton", CARTON_SCENE)
    _check_vertex_colors("agent", AGENT_SCENE)
    _check_grounded("carton", CARTON_SCENE)
    _check_grounded("agent", AGENT_SCENE)
    _check_garage_footprint()
    _check_garage_animation()

    print("Décor acte 1: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
    quit(_failures)


func _load(scene: PackedScene) -> Node3D:
    var root := scene.instantiate() as Node3D
    get_root().add_child(root)
    return root


func _meshes(node: Node) -> Array[MeshInstance3D]:
    var found: Array[MeshInstance3D] = []
    _collect(node, found)
    return found


func _collect(node: Node, found: Array[MeshInstance3D]) -> void:
    if node is MeshInstance3D:
        found.append(node)
    for child in node.get_children():
        _collect(child, found)


func _check_budgets(label: String, scene: PackedScene, max_triangles: int) -> void:
    var root := _load(scene)
    var triangles := 0
    var draw_calls := 0
    var materials := {}
    for mesh_instance in _meshes(root):
        if mesh_instance.mesh == null:
            continue
        triangles += mesh_instance.mesh.get_faces().size() / 3
        draw_calls += mesh_instance.mesh.get_surface_count()
        _collect_materials(mesh_instance.mesh, materials)
    print("%s: %d triangles, %d surfaces (estimation), %d matériaux" % [label, triangles, draw_calls, materials.size()])
    _check(triangles > 0, "%s non vide" % label)
    _check(triangles <= max_triangles, "%s sous %d triangles (%d)" % [label, max_triangles, triangles])
    _check(draw_calls <= GARAGE_MAX_DRAW_CALLS, "%s sous %d surfaces (%d)" % [label, GARAGE_MAX_DRAW_CALLS, draw_calls])
    _check(materials.size() <= GARAGE_MAX_MATERIALS, "%s sous %d matériaux (%d)" % [label, GARAGE_MAX_MATERIALS, materials.size()])
    root.queue_free()


func _collect_materials(mesh: Mesh, materials: Dictionary) -> void:
    for surface in range(mesh.get_surface_count()):
        materials[mesh.surface_get_material(surface)] = true


func _bounds(root: Node3D) -> AABB:
    ## Les GLB ont des noeuds intermédiaires : on repasse chaque mesh dans le
    ## repère de la racine pour ne pas ignorer la transformation des parents.
    var to_root := root.global_transform.affine_inverse()
    var bounds := AABB()
    var first := true
    for mesh_instance in _meshes(root):
        var aabb: AABB = to_root * mesh_instance.global_transform * mesh_instance.get_aabb()
        bounds = aabb if first else bounds.merge(aabb)
        first = false
    return bounds


func _check_vertex_colors(label: String, scene: PackedScene) -> void:
    var root := _load(scene)
    var missing := 0
    for mesh_instance in _meshes(root):
        if mesh_instance.mesh == null:
            continue
        for surface in range(mesh_instance.mesh.get_surface_count()):
            var material := mesh_instance.mesh.surface_get_material(surface) as BaseMaterial3D
            if material == null or not material.vertex_color_use_as_albedo:
                missing += 1
    _check(missing == 0, "%s utilise les couleurs de sommets (%d surfaces sans)" % [label, missing])
    root.queue_free()


func _check_grounded(label: String, scene: PackedScene) -> void:
    var root := _load(scene)
    var bottom := _bounds(root).position.y
    print("%s: bas à %.3f m" % [label, bottom])
    _check(absf(bottom) <= GROUND_TOLERANCE, "%s posé au sol (bas à %.3f m)" % [label, bottom])
    root.queue_free()


func _check_garage_footprint() -> void:
    var root := _load(GARAGE_SCENE)
    var bounds := _bounds(root)
    print("garage: emprise %.2f x %.2f m, haut %.2f m" % [bounds.size.x, bounds.size.z, bounds.size.y])
    _check(absf(bounds.size.x - GARAGE_FOOTPRINT) <= FOOTPRINT_TOLERANCE, "garage large de %.2f m" % bounds.size.x)
    _check(absf(bounds.size.z - GARAGE_FOOTPRINT) <= FOOTPRINT_TOLERANCE, "garage profond de %.2f m" % bounds.size.z)
    _check(absf(bounds.position.y) <= GROUND_TOLERANCE, "garage posé au sol")
    root.queue_free()


func _check_garage_animation() -> void:
    var root := _load(GARAGE_SCENE)
    var player := _find_animation_player(root)
    _check(player != null, "animation importée")
    if player != null:
        _check(player.has_animation("garage_door"), "clip garage_door présent")
    root.queue_free()


func _find_animation_player(node: Node) -> AnimationPlayer:
    if node is AnimationPlayer:
        return node
    for child in node.get_children():
        var found := _find_animation_player(child)
        if found != null:
            return found
    return null

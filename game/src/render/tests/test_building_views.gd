extends SceneTree
## Test headless des vues de batiments restantes : hub, bean bag, studio,
## bureau PR, sous-station et campus. Verifie l'emprise, le budget de
## triangles, les props de niveau et l'extinction en veille.

const CASES := [
    {"scene": "res://scenes/world/hub.tscn", "name": "hub", "footprint": Vector2i(2, 2), "max": 5},
    {"scene": "res://scenes/world/bean.tscn", "name": "bean bag", "footprint": Vector2i(2, 2), "max": 1},
    {"scene": "res://scenes/world/studio.tscn", "name": "studio", "footprint": Vector2i(2, 2), "max": 1},
    {"scene": "res://scenes/world/pr.tscn", "name": "bureau PR", "footprint": Vector2i(2, 2), "max": 5},
    {"scene": "res://scenes/world/power.tscn", "name": "sous-station", "footprint": Vector2i(2, 2), "max": 1},
    {"scene": "res://scenes/world/campus.tscn", "name": "campus", "footprint": Vector2i(4, 4), "max": 1},
]
const HEIGHT_LIMIT := 9.0

var _failures := 0


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    for entry: Dictionary in CASES:
        _check_case(entry)

    _check_hub_overflow()

    print("Vues de batiments: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
    quit(_failures)


## Le hub doit rendre la saturation visible : piles et enseigne d'alerte.
func _check_hub_overflow() -> void:
    var hub: Node3D = (load("res://scenes/world/hub.tscn") as PackedScene).instantiate()
    root.add_child(hub)
    _check(not (hub.get_node("Pile0") as Node3D).visible, "aucune pile sans saturation")
    _check(not (hub.get_node("OverflowWarning") as Node3D).visible, "aucune alerte sans saturation")

    hub.set("overflow", 1.0)
    for step in 3:
        _check((hub.get_node("Pile%d" % step) as Node3D).visible, "pile %d visible a saturation pleine" % step)
    _check((hub.get_node("OverflowWarning") as Node3D).visible, "alerte visible a saturation pleine")

    hub.set("overflow", 0.2)
    _check((hub.get_node("Pile0") as Node3D).visible, "petite pile a faible saturation")
    _check(not (hub.get_node("Pile2") as Node3D).visible, "pas de grande pile a faible saturation")

    hub.set("active", false)
    _check(not (hub.get_node("OverflowWarning") as Node3D).visible, "pas d'alerte quand le hub est en veille")
    hub.queue_free()


func _check_case(entry: Dictionary) -> void:
    var label: String = entry["name"]
    var scene: PackedScene = load(entry["scene"])
    _check(scene != null, "%s: scene introuvable" % label)
    if scene == null:
        return

    var max_level: int = entry["max"]
    for level_value in range(1, max_level + 1):
        var view: Node3D = scene.instantiate()
        settable_level(view, level_value)
        root.add_child(view)
        _check_geometry(view, label, entry["footprint"], level_value)
        _check_state(view, label, level_value, max_level)
        view.queue_free()


func settable_level(view: Node3D, level_value: int) -> void:
    if _has_property(view, &"level"):
        view.set("level", level_value)


## Geometry: mesh non vide, dans l'emprise, pose sur le sol.
func _check_geometry(view: Node3D, label: String, footprint: Vector2i, level_value: int) -> void:
    var mesh_node := _first_mesh(view)
    _check(mesh_node != null, "%s: aucun mesh au niveau %d" % [label, level_value])
    if mesh_node == null:
        return
    var triangles: int = view.call("get_triangle_count")
    _check(triangles > 0, "%s: mesh vide au niveau %d" % [label, level_value])
    var budget: int = view.get_script().get_script_constant_map()["TRIANGLE_BUDGET"]
    _check(triangles <= budget, "%s: %d triangles, budget %d" % [label, triangles, budget])

    var aabb := _union_aabb(view, level_value)
    var limit := float(footprint.x) * 2.0 + 0.2
    _check(aabb.size.x <= limit, "%s: largeur %.2f hors emprise" % [label, aabb.size.x])
    _check(aabb.size.z <= limit, "%s: profondeur %.2f hors emprise" % [label, aabb.size.z])
    _check(aabb.position.y >= -0.01, "%s: mesh sous le sol" % label)
    _check(aabb.size.y <= HEIGHT_LIMIT, "%s: hauteur %.2f excessive" % [label, aabb.size.y])


## AABB de tous les meshes visibles au niveau courant.
func _union_aabb(view: Node3D, level_value: int) -> AABB:
    var result := AABB()
    var first := true
    for child in view.get_children():
        var mesh_node := child as MeshInstance3D
        if mesh_node == null or mesh_node.mesh == null or not mesh_node.visible:
            continue
        var parts := mesh_node.name.begins_with("Level")
        if parts and int(mesh_node.name.trim_prefix("Level")) > level_value:
            continue
        var world_aabb: AABB = mesh_node.transform * mesh_node.get_aabb()
        result = world_aabb if first else result.merge(world_aabb)
        first = false
    return result


## Etat: props de niveau visibles puis extinction sans perte de triangles.
func _check_state(view: Node3D, label: String, level_value: int, max_level: int) -> void:
    if max_level > 1:
        for node_level in range(2, max_level + 1):
            var node := view.get_node_or_null("Level%d" % node_level)
            _check(node != null, "%s: props du niveau %d absents" % [label, node_level])
            if node != null:
                _check(
                    node.visible == (node_level <= level_value),
                    "%s: visibilite du niveau %d" % [label, node_level]
                )

    var before: int = view.call("get_triangle_count")
    view.set("active", false)
    _check(
        int(view.call("get_triangle_count")) == before,
        "%s: la veille change le nombre de triangles" % label
    )
    view.set("active", true)


func _first_mesh(view: Node3D) -> MeshInstance3D:
    for child in view.get_children():
        if child is MeshInstance3D and (child as MeshInstance3D).mesh != null:
            return child as MeshInstance3D
    return null


func _has_property(object: Object, property: StringName) -> bool:
    for entry: Dictionary in object.get_property_list():
        if entry.get("name") == property:
            return true
    return false


func _check(condition: bool, message: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("Vues de batiments: " + message)

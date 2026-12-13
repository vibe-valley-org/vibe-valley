extends SceneTree

const RACK_SCENE: PackedScene = preload("res://scenes/world/rack.tscn")
const DEMO_SCENE: PackedScene = preload("res://scenes/world/rack_demo.tscn")

var _failures := 0


func _initialize() -> void:
    _run.call_deferred()


func _check(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error("Rack GPU: " + message)


func _run() -> void:
    _check(RackView.FOOTPRINT == Vector2i(2, 2), "emprise de 2 x 2 cases")
    var previous_triangles := 0
    for level_value in range(RackView.MIN_LEVEL, RackView.MAX_LEVEL + 1):
        var rack := RACK_SCENE.instantiate() as RackView
        rack.level = level_value
        root.add_child(rack)
        previous_triangles = _check_level(rack, level_value, previous_triangles)
        rack.queue_free()

    var demo := DEMO_SCENE.instantiate()
    root.add_child(demo)
    _check_demo(demo)
    demo.queue_free()

    print("Rack GPU: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
    quit(_failures)


func _check_level(rack: RackView, level_value: int, previous: int) -> int:
    var triangles := rack.get_triangle_count()
    print("Rack GPU niveau %d: %d triangles" % [level_value, triangles])
    _check(triangles > 0, "mesh non vide au niveau %d" % level_value)
    _check(triangles <= RackView.TRIANGLE_BUDGET, "budget tenu au niveau %d" % level_value)
    _check(triangles > previous, "props ajoutés au niveau %d" % level_value)

    var base := rack.get_node_or_null(^"Base") as MeshInstance3D
    _check(base != null, "mesh de base présent")
    if base != null:
        var aabb := base.get_aabb()
        _check(absf(aabb.position.y) <= 0.002, "base à Y = 0")
        _check(aabb.size.x <= 4.05 and aabb.size.z <= 4.05, "mesh dans l'emprise")

    for level_node in range(2, RackView.MAX_LEVEL + 1):
        var node := rack.get_node_or_null("Level%d" % level_node) as MeshInstance3D
        _check(node != null, "props du niveau %d construits" % level_node)
        if node != null:
            _check(node.visible == (level_node <= level_value), "visibilité du niveau %d" % level_node)

    var anchor := rack.get_cable_anchor()
    _check(anchor != null, "ancre de câble présente")
    if anchor != null:
        _check(anchor.position.x > 1.8 and anchor.position.x <= 2.0, "ancre sur le bord est")

    _check(_emissive_count(base, RackView.LIME) > 0, "LED allumées quand le rack est actif")
    var before_idle := rack.get_triangle_count()
    rack.active = false
    _check(_emissive_count(base, RackView.LIME) == 0, "LED éteintes en veille")
    _check(_emissive_count(base, RackView.GOLD) > 0, "témoin de veille allumé")
    _check(rack.get_triangle_count() == before_idle, "veille sans dupliquer le mesh")
    rack.active = true
    return triangles


func _check_demo(demo: Node) -> void:
    _check(_rack_count(demo) == 6, "six racks dans la démo")
    _check(demo.get_node_or_null(^"CameraRig/Camera3D") != null, "caméra isométrique présente")
    _check_demo_camera(demo)

    var labels: Array[Label3D] = []
    for child in demo.get_children():
        if child is Label3D:
            labels.append(child as Label3D)
    _check(labels.size() == 6, "six labels de démo")
    var level_text := TranslationServer.translate(&"demo.rack.level")
    var idle_text := TranslationServer.translate(&"demo.rack.idle")
    _check(level_text != "demo.rack.level", "clé i18n du niveau traduite")
    _check(idle_text != "demo.rack.idle", "clé i18n de la veille traduite")
    for index in labels.size():
        if index < 5:
            _check(labels[index].text == level_text % (index + 1), "label du niveau %d" % (index + 1))
        else:
            _check(labels[index].text == idle_text, "label de veille")

    var pads := demo.get_node_or_null(^"Pads") as MeshInstance3D
    _check(pads != null, "pads de la démo présents")
    if pads == null or pads.mesh == null:
        return
    _check(pads.mesh.get_surface_count() == 2, "deux matériaux de pad")
    _check(_mesh_triangles(pads.mesh) == 6 * 5 * FlatMeshBuilder.BOX_TRIANGLES, "six pads complets")
    var aabb := pads.get_aabb()
    _check(aabb.size.x >= 11.9 and aabb.size.z >= 13.9, "pads alignés sur la grille 2 x 2")


## La taille de la caméra vient du rig, pas d'une écriture externe.
func _check_demo_camera(demo: Node) -> void:
    var rig := demo.get_node_or_null(^"CameraRig") as CameraRig
    var camera := demo.get_node_or_null(^"CameraRig/Camera3D") as Camera3D
    if rig == null or camera == null:
        _check(false, "rig de caméra de démo")
        return
    _check(is_equal_approx(camera.size, 15.0), "taille de la caméra de démo")
    _check(
        is_equal_approx(float(rig._zoom_levels[rig._zoom_index]), camera.size),
        "l'index de zoom du rig correspond à la taille affichée"
    )


func _mesh_triangles(mesh: Mesh) -> int:
    return mesh.get_faces().size() / 3


func _emissive_count(base: MeshInstance3D, color: Color) -> int:
    if base == null or base.mesh == null:
        return 0
    var total := 0
    for index in base.mesh.get_surface_count():
        var material := base.mesh.surface_get_material(index) as StandardMaterial3D
        if material == null or not material.emission_enabled:
            continue
        if material.emission_energy_multiplier <= 0.0:
            continue
        if material.emission.is_equal_approx(color):
            total += 1
    return total


func _rack_count(node: Node) -> int:
    var total := 0
    for child in node.get_children():
        if child is RackView:
            total += 1
    return total

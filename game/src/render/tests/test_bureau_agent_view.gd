extends SceneTree
## Test headless du bureau d'agent : emprise, budget triangles, props et veille.

const SCENE: PackedScene = preload("res://scenes/world/bureau_agent.tscn")
const MAX_TRIANGLES := 1500
const HALF_FOOTPRINT := 2.0
const TOLERANCE := 0.001

var _failures := 0


func _initialize() -> void:
    _run.call_deferred()


func _check(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error("Bureau d'agent: " + message)


func _run() -> void:
    for level in range(1, 6):
        await _test_level(level)
    await _test_clamp()
    await _test_sleep()
    _test_palette()
    await _test_demo()
    print("Bureau d'agent: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
    quit(_failures)


func _test_level(level: int) -> void:
    var view := await _spawn(level)
    var triangles := view.get_triangle_count()
    print("  niveau %d : %d triangles" % [level, triangles])
    _check(triangles > 0, "niveau %d non vide" % level)
    _check(triangles <= MAX_TRIANGLES, "niveau %d sous %d triangles" % [level, MAX_TRIANGLES])

    var bounds := _bounds(view)
    _check(absf(bounds.position.y) <= TOLERANCE, "niveau %d : base à Y = 0" % level)
    _check(bounds.position.x >= -HALF_FOOTPRINT - TOLERANCE, "niveau %d : bord ouest dans l'emprise" % level)
    _check(bounds.position.z >= -HALF_FOOTPRINT - TOLERANCE, "niveau %d : bord nord dans l'emprise" % level)
    _check(bounds.end.x <= HALF_FOOTPRINT + TOLERANCE, "niveau %d : bord est dans l'emprise" % level)
    _check(bounds.end.z <= HALF_FOOTPRINT + TOLERANCE, "niveau %d : bord sud dans l'emprise" % level)

    _check(view.get_node("SecondScreen").visible == (level >= 2), "niveau %d : second écran" % level)
    _check(view.get_node("Plant").visible == (level >= 3), "niveau %d : plante" % level)
    _check(view.get_node("NeonSign").visible == (level >= 4), "niveau %d : néon" % level)
    _check(view.get_node("Upgrade").visible == (level >= 5), "niveau %d : upgrade" % level)

    await _despawn(view)


func _test_clamp() -> void:
    var view := await _spawn(9)
    _check(view.level == 5, "niveau plafonné à 5")
    view.level = 0
    _check(view.level == 1, "niveau plancher à 1")
    await _despawn(view)


func _test_sleep() -> void:
    var view := await _spawn(5)
    var shell: MeshInstance3D = view.get_node("Static")
    var glow_surfaces: Array[int] = []
    for surface in shell.mesh.get_surface_count():
        var material := shell.mesh.surface_get_material(surface) as StandardMaterial3D
        if material != null and material.emission_enabled:
            glow_surfaces.append(surface)
    _check(not glow_surfaces.is_empty(), "surfaces émises présentes")

    view.active = false
    for surface in glow_surfaces:
        _check(shell.get_surface_override_material(surface) != null, "écran éteint en veille")

    view.active = true
    for surface in glow_surfaces:
        _check(shell.get_surface_override_material(surface) == null, "écran rallumé hors veille")
    await _despawn(view)


## Palette acte 1 gelée depuis vibe-valley-brand/04-colors.md, plus le beige
## dérivé proposé en review : toute dérive casse le test.
func _test_palette() -> void:
    _check(BureauAgentView.CLOUD == Color("#F4F1EA"), "palette : Cloud de la charte")
    _check(BureauAgentView.BEIGE == Color("#D8CCB2"), "palette : beige dérivé")
    _check(BureauAgentView.INK == Color("#0B1026"), "palette : Ink de la charte")
    _check(BureauAgentView.GOLD == Color("#FFC53D"), "palette : Cash Gold de la charte")
    _check(BureauAgentView.LIME == Color("#C6FF00"), "palette : Slop Lime de la charte")


func _test_demo() -> void:
    var demo := load("res://scenes/world/bureau_agent_demo.tscn").instantiate() as Node3D
    root.add_child(demo)
    await process_frame
    await process_frame

    var showcase := demo.get_node("Showcase")
    var views: Array[BureauAgentView] = []
    for child in showcase.get_children():
        var view := child as BureauAgentView
        if view != null:
            views.append(view)

    _check(views.size() == 6, "démo : six bureaux")
    var levels: Array[int] = []
    for view in views:
        levels.append(view.level)
    _check(levels == [1, 2, 3, 4, 5, 5], "démo : niveaux 1 à 5 puis veille")
    _check(not views.is_empty() and not views[views.size() - 1].active, "démo : dernier bureau en veille")
    for index in range(views.size() - 1):
        _check(views[index].active, "démo : bureau %d allumé" % (index + 1))

    var pips := get_nodes_in_group(&"demo_pips")
    _check(pips.size() == 20, "démo : 20 pips")
    for pip in pips:
        var origin: Vector3 = pip.get_meta(&"origin")
        var point: Vector3 = pip.global_position - origin
        _check(
            point.x >= -HALF_FOOTPRINT and point.x <= HALF_FOOTPRINT,
            "démo : pip dans l'emprise X"
        )
        _check(
            point.z >= -HALF_FOOTPRINT and point.z <= HALF_FOOTPRINT,
            "démo : pip dans l'emprise Z"
        )
        _check(point.y >= 0.17, "démo : pip posé sur la dalle")

    var camera := demo.get_node("Camera3D") as Camera3D
    _check(camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "démo : caméra orthogonale")
    _check(camera.current, "démo : caméra active")
    _check(is_equal_approx(camera.rotation_degrees.x, -35.0), "démo : caméra isométrique à 35°")
    _check(camera.size > 0.0, "démo : cadrage défini")

    root.remove_child(demo)
    demo.free()
    await process_frame


func _spawn(level: int) -> BureauAgentView:
    var view := SCENE.instantiate() as BureauAgentView
    view.level = level
    root.add_child(view)
    await process_frame
    return view


func _despawn(view: Node) -> void:
    root.remove_child(view)
    view.free()
    await process_frame


func _bounds(view: Node3D) -> AABB:
    var bounds := AABB()
    var first := true
    for child in view.get_children():
        var part := child as MeshInstance3D
        if part == null or part.mesh == null:
            continue
        var part_bounds := part.mesh.get_aabb()
        bounds = part_bounds if first else bounds.merge(part_bounds)
        first = false
    return bounds

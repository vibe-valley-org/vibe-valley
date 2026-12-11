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

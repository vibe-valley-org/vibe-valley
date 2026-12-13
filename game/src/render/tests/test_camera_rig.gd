extends SceneTree
## Test headless du rig de caméra : bornes de déplacement, rotation et signaux.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")

var _failures := 0
var _main: Node
var _rig: Node3D


func _initialize() -> void:
    _run.call_deferred()


func _check(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error("Caméra: " + message)


func _run() -> void:
    _main = load("res://scenes/main.tscn").instantiate() as Node
    root.add_child(_main)
    await process_frame
    _rig = _main.get_node_or_null("CameraRig") as Node3D
    _check(_rig != null, "noeud CameraRig présent")
    if _rig != null:
        _test_clamp()
        await _test_turn()
        _test_orientation_signal()
        _test_drag_recovery()
    _main.queue_free()
    await process_frame
    print("Caméra: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
    quit(_failures)


func _test_clamp() -> void:
    var half := GridMath.new(PROFILE.map_size).half_extent()
    _rig.pan(Vector2(100000.0, 0.0))
    _check(is_equal_approx(_rig.position.x, half.x), "déplacement borné à l'est de la carte")
    _rig.pan(Vector2(-200000.0, 0.0))
    _check(is_equal_approx(_rig.position.x, -half.x), "déplacement borné à l'ouest de la carte")
    _rig.pan(Vector2(0.0, 100000.0))
    _check(is_equal_approx(absf(_rig.position.z), half.y), "déplacement borné au nord ou au sud")
    _check(
        is_equal_approx(_rig.position.x, -half.x),
        "l'axe est ne bouge pas sur un déplacement nord-sud"
    )


func _test_turn() -> void:
    _rig._turn(1.0)
    _check(is_equal_approx(_rig._target_degrees, 90.0), "un tour à droite vaut 90°")
    await _wait_turn()
    _check(is_equal_approx(_rig.rotation_degrees.y, 90.0), "angle affiché après un tour")

    for _index in 3:
        _rig._turn(1.0)
    await _wait_turn()
    _check(is_equal_approx(_rig._target_degrees, 0.0), "quatre tours ramènent l'angle cible à zéro")
    _check(
        is_equal_approx(_rig.rotation_degrees.y, 0.0),
        "angle affiché normalisé après quatre tours"
    )

    _rig._turn(-1.0)
    await _wait_turn()
    _check(is_equal_approx(_rig._target_degrees, 270.0), "un tour à gauche depuis zéro")
    _check(is_equal_approx(_rig.rotation_degrees.y, 270.0), "angle affiché après un tour à gauche")


func _wait_turn() -> void:
    await create_timer(_rig.TURN_SECONDS + 0.1).timeout


func _test_orientation_signal() -> void:
    var bus := root.get_node_or_null("/root/EventBus")
    _check(bus != null, "EventBus disponible pour l'orientation")
    if bus == null:
        return
    var received: Array[int] = []
    bus.connect(&"camera_orientation_changed", func(turns: int) -> void: received.append(turns))

    _reset_turn()
    _rig._turn(1.0)
    _rig._turn(1.0)
    _check(received == [1, 2], "deux tours à droite émettent 1 puis 2")

    _rig._turn(-1.0)
    _check(received == [1, 2, 1], "un tour à gauche depuis deux revient à 1")

    _reset_turn()
    received.clear()
    for _index in 4:
        _rig._turn(1.0)
    _check(received == [1, 2, 3, 0], "quatre tours à droite finissent sur zéro")


func _test_drag_recovery() -> void:
    _rig._dragging = true
    _rig._poll_drag()
    _check(not _rig._dragging, "le glissé tombe quand le clic droit n'est plus enfoncé")

    _rig._dragging = true
    _rig.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
    _check(not _rig._dragging, "le glissé tombe quand la fenêtre perd le focus")


func _reset_turn() -> void:
    if _rig._turn_tween != null:
        _rig._turn_tween.kill()
    _rig.rotation_degrees.y = 0.0
    _rig._target_degrees = 0.0

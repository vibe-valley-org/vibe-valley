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
    _check(is_equal_approx(_rig.position.x, -half.x), "l'axe est ne bouge pas sur un déplacement nord-sud")

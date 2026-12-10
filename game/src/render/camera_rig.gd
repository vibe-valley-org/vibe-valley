extends Node3D
## Rig de la caméra isométrique.
##
## Tourne autour du monde par paliers de 90° avec Q et E.
## L'inclinaison de 35° et la projection orthogonale vivent dans la scène.

const STEP_DEGREES := 90.0
const TURN_SECONDS := 0.25

var _target_degrees := 0.0
var _tween: Tween


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed(&"camera_rotate_left"):
        _turn(-1.0)
    elif event.is_action_pressed(&"camera_rotate_right"):
        _turn(1.0)
    else:
        return
    get_viewport().set_input_as_handled()


func _turn(direction: float) -> void:
    _target_degrees += direction * STEP_DEGREES
    if _tween != null:
        _tween.kill()
    _tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    _tween.tween_property(self, ^"rotation_degrees:y", _target_degrees, TURN_SECONDS)

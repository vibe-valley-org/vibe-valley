extends Node3D
## Rig de la caméra isométrique.
##
## Tourne par paliers de 90° avec A et E, zoome sur trois niveaux à la molette,
## et se déplace avec ZQSD ou les flèches, ou au clic droit glissé, sans sortir de la carte.
## L'inclinaison de 35° et la projection orthogonale vivent dans la scène.

const STEP_DEGREES := 90.0
const TURN_SECONDS := 0.25

const ZOOM_LEVELS := [20.0, 24.0, 30.0]
const DEFAULT_ZOOM_INDEX := 1
const ZOOM_SECONDS := 0.15

const PAN_SPEED := 24.0
const MAP_HALF_SIZE := 32.0

@onready var _camera: Camera3D = $Camera3D

var _target_degrees := 0.0
var _turn_tween: Tween
var _zoom_tween: Tween
var _zoom_index := DEFAULT_ZOOM_INDEX
var _dragging := false


func _ready() -> void:
    _camera.size = ZOOM_LEVELS[_zoom_index]


func _process(delta: float) -> void:
    var direction := Input.get_vector(
        &"camera_pan_left", &"camera_pan_right", &"camera_pan_up", &"camera_pan_down"
    )
    if direction == Vector2.ZERO:
        return
    pan(Vector2(direction.x, -direction.y) * PAN_SPEED * delta)


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed(&"camera_rotate_left"):
        _turn(-1.0)
    elif event.is_action_pressed(&"camera_rotate_right"):
        _turn(1.0)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
        _dragging = event.pressed
    elif event is InputEventMouseMotion and _dragging:
        _drag(event.relative)
    elif event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP:
            _set_zoom(_zoom_index - 1)
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            _set_zoom(_zoom_index + 1)
        else:
            return
    else:
        return
    get_viewport().set_input_as_handled()


## Déplace le point visé sur le plan du sol, en unités du repère écran.
func pan(offset: Vector2) -> void:
    var right := transform.basis.x
    var up := -transform.basis.z
    position += right * offset.x + up * offset.y
    _clamp_to_map()


func _drag(relative: Vector2) -> void:
    var viewport_height := get_viewport().get_visible_rect().size.y
    if viewport_height <= 0.0:
        return
    var meters_per_pixel := _camera.size / viewport_height
    pan(Vector2(-relative.x, relative.y) * meters_per_pixel)


func _clamp_to_map() -> void:
    position.x = clampf(position.x, -MAP_HALF_SIZE, MAP_HALF_SIZE)
    position.z = clampf(position.z, -MAP_HALF_SIZE, MAP_HALF_SIZE)


func _set_zoom(index: int) -> void:
    var target_index := clampi(index, 0, ZOOM_LEVELS.size() - 1)
    if target_index == _zoom_index:
        return
    _zoom_index = target_index
    if _zoom_tween != null:
        _zoom_tween.kill()
    _zoom_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    _zoom_tween.tween_property(_camera, ^"size", ZOOM_LEVELS[_zoom_index], ZOOM_SECONDS)


func _turn(direction: float) -> void:
    _target_degrees += direction * STEP_DEGREES
    if _turn_tween != null:
        _turn_tween.kill()
    _turn_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    _turn_tween.tween_property(self, ^"rotation_degrees:y", _target_degrees, TURN_SECONDS)

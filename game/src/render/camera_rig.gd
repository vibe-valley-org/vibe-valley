class_name CameraRig
extends Node3D
## Rig de la caméra isométrique.
##
## Tourne par paliers de 90° avec A et E (E fait partir la vue à droite, A à gauche),
## zoome sur trois niveaux à la molette, et se déplace avec ZQSD ou les flèches,
## ou au clic droit glissé, sans sortir de la carte.
## L'inclinaison de 35° et la projection orthogonale vivent dans la scène.
## Émet `camera_moved` dès que la vue change, pour que le survol du placement suive.

signal camera_moved

const STEP_DEGREES := 90.0
const TURN_SECONDS := 0.25

const ZOOM_SECONDS := 0.15

## Paliers de zoom et index de départ, réglables dans la scène. Le rig reste la
## seule source de `camera.size` : aucune scène n'écrit la taille à sa place.
@export var zoom_levels: Array[float] = [20.0, 24.0, 30.0]
@export var default_zoom_index := 1

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")

const PAN_SPEED := 24.0

@onready var _camera: Camera3D = $Camera3D

var _map_half := Vector2.ZERO
var _target_degrees := 0.0
var _turn_tween: Tween
var _zoom_tween: Tween
var _zoom_index := 0
var _dragging := false
var _build_mode := false
var _last_transform := Transform3D.IDENTITY
var _last_size := 0.0


func _ready() -> void:
    _map_half = GridMath.new(PROFILE.map_size).half_extent()
    _apply_zoom_index(default_zoom_index)
    _last_transform = transform
    var bus := get_node_or_null("/root/EventBus")
    if bus == null:
        return
    if bus.has_signal(&"build_mode_requested"):
        bus.connect(&"build_mode_requested", _on_build_mode_requested)
    if bus.has_signal(&"build_mode_cancelled"):
        bus.connect(&"build_mode_cancelled", _on_build_mode_cancelled)


func _on_build_mode_requested(_building_id: StringName) -> void:
    _build_mode = true
    _dragging = false


func _on_build_mode_cancelled() -> void:
    _build_mode = false
    _dragging = false


func _process(delta: float) -> void:
    _poll_drag()
    var direction := Input.get_vector(
        &"camera_pan_left", &"camera_pan_right", &"camera_pan_up", &"camera_pan_down"
    )
    if direction != Vector2.ZERO:
        pan(Vector2(direction.x, -direction.y) * PAN_SPEED * delta)
    _notify_camera_moved()


## Signale la vue courante dès qu'elle change : translation, rotation ou zoom.
func _notify_camera_moved() -> void:
    var unchanged := transform.is_equal_approx(_last_transform)
    if unchanged and is_equal_approx(_camera.size, _last_size):
        return
    _last_transform = transform
    _last_size = _camera.size
    camera_moved.emit()


## Coupe le glissé quand le relâchement du clic droit s'est perdu.
func _poll_drag() -> void:
    if _dragging and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
        _dragging = false


func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        _dragging = false


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed(&"camera_rotate_left"):
        _turn(-1.0)
    elif event.is_action_pressed(&"camera_rotate_right"):
        _turn(1.0)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
        if _build_mode:
            return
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
    position.x = clampf(position.x, -_map_half.x, _map_half.x)
    position.z = clampf(position.z, -_map_half.y, _map_half.y)


func _set_zoom(index: int) -> void:
    var target_index := clampi(index, 0, zoom_levels.size() - 1)
    if target_index == _zoom_index:
        return
    _zoom_index = target_index
    if _zoom_tween != null:
        _zoom_tween.kill()
    _zoom_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    _zoom_tween.tween_property(_camera, ^"size", zoom_levels[_zoom_index], ZOOM_SECONDS)


## Remplace les paliers de zoom et applique l'index demandé.
##
## La taille de la caméra reste ainsi pilotée par le rig, sans écriture externe
## sur `camera.size` qui désynchroniserait l'index.
func configure_zoom(levels: Array, index := 0) -> void:
    if levels.is_empty():
        return
    var converted: Array[float] = []
    for value in levels:
        converted.append(float(value))
    zoom_levels = converted
    if _zoom_tween != null:
        _zoom_tween.kill()
    _apply_zoom_index(index)


## Applique un palier sans animation, pour le départ et les changements de jeu.
func _apply_zoom_index(index: int) -> void:
    if zoom_levels.is_empty():
        return
    _zoom_index = clampi(index, 0, zoom_levels.size() - 1)
    _camera.size = zoom_levels[_zoom_index]
    _last_size = _camera.size


## Applique un quart de tour : 1 vers la droite (E), -1 vers la gauche (A).
##
## `_target_degrees` compte les quarts tournés vers la droite, de 0 à 270, et reste
## la source de `quarter_turns`. La scène prend l'angle opposé pour que la vue parte
## effectivement du côté de la touche, comme dans un jeu de gestion classique.
func _turn(direction: float) -> void:
    _target_degrees = fposmod(_target_degrees + direction * STEP_DEGREES, 360.0)
    _emit_orientation()
    if _turn_tween != null:
        _turn_tween.kill()
    var current := fposmod(rotation_degrees.y, 360.0)
    rotation_degrees.y = current
    var desired := fposmod(-_target_degrees, 360.0)
    var delta := wrapf(desired - current, -STEP_DEGREES * 2.0, STEP_DEGREES * 2.0)
    _turn_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    _turn_tween.tween_property(self, ^"rotation_degrees:y", current + delta, TURN_SECONDS)
    _turn_tween.tween_callback(_normalize_rotation)


## Ramène l'angle affiché sur le tour cible, dans [0, 360).
func _normalize_rotation() -> void:
    rotation_degrees.y = fposmod(-_target_degrees, 360.0)


## Préviens l'UI du quart de tour courant, normalisé de 0 à 3.
## Les quarts se comptent vers la droite : E donne 1, A depuis zéro donne 3.
func _emit_orientation() -> void:
    var bus := get_node_or_null("/root/EventBus")
    if bus == null or not bus.has_signal(&"camera_orientation_changed"):
        return
    var quarter_turns := int(round(_target_degrees / STEP_DEGREES)) % 4
    bus.emit_signal(&"camera_orientation_changed", quarter_turns)

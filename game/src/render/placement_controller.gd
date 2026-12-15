extends Node3D
## Mode placement : surbrillance, ghost, coût et validation locale.
##
## Le rendu ne débite rien et ne décide d'aucun coût : il lit le prix via
## `GameState.get_purchase_cost` et envoie `placement_confirmed`. La simulation
## reste l'autorité et peut répondre `placement_rejected`.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")

const GHOST_HEIGHT := 1.4
const VALID_COLOR := Color(0.32, 0.95, 0.44, 0.6)
const INVALID_COLOR := Color(1.0, 0.24, 0.24, 0.6)
const REJECT_COLOR := Color(1.0, 0.1, 0.1, 0.9)
const HOVER_COLOR := Color(1.0, 1.0, 1.0, 0.16)
const COST_LABEL_HEIGHT := 0.6
const REASON_LABEL_HEIGHT := 0.55

var _grid := GridMath.new()
var _event_bus: Node
var _game_state: Node

var _snapshot: Dictionary = {}
var _building: BuildingData
var _cell := Vector2i.ZERO
var _valid := false
var _has_cell := false
var _cost := 0
var _mouse_position := Vector2.ZERO
var _reason: StringName = PlacementRules.REASON_OK
var _reject_reason: StringName = PlacementRules.REASON_OK

var _hover: MeshInstance3D
var _ghost: MeshInstance3D
var _ghost_mesh: BoxMesh
var _ghost_material: StandardMaterial3D
var _cost_label: Label3D
var _reason_label: Label3D


func _ready() -> void:
    _grid = GridMath.new(PROFILE.map_size)
    _event_bus = get_node_or_null("/root/EventBus")
    _game_state = get_node_or_null("/root/GameState")
    _build_hover()
    _build_ghost()
    _build_cost_label()
    _build_reason_label()
    _bind_bus()
    _bind_camera()
    _read_snapshot()


func _bind_bus() -> void:
    if _event_bus == null:
        return
    for signal_name in [
        &"build_mode_requested", &"build_mode_cancelled", &"resources_changed",
        &"building_placed", &"placement_rejected", &"run_started",
    ]:
        if not _event_bus.is_connected(signal_name, _handler_for(signal_name)):
            _event_bus.connect(signal_name, _handler_for(signal_name))


## Écoute le rig de caméra : la vue peut bouger sans la souris.
func _bind_camera() -> void:
    var rig := get_node_or_null(^"../CameraRig")
    if rig == null or not rig.has_signal(&"camera_moved"):
        return
    rig.connect(&"camera_moved", _on_camera_moved)


## Recalcule le survol avec la position souris courante quand la vue change.
func _on_camera_moved() -> void:
    _update_hover(get_viewport().get_mouse_position())


func _handler_for(signal_name: StringName) -> Callable:
    return {
        &"build_mode_requested": _on_build_mode_requested,
        &"build_mode_cancelled": _on_build_mode_cancelled,
        &"resources_changed": _on_resources_changed,
        &"building_placed": _on_building_placed,
        &"placement_rejected": _on_placement_rejected,
        &"run_started": _on_run_started,
    }[signal_name]


func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion:
        _update_hover(event.position)
        return
    if _building != null:
        if event.is_action_pressed(&"ui_cancel"):
            cancel()
        elif event is InputEventMouseButton and event.pressed:
            if event.button_index == MOUSE_BUTTON_RIGHT:
                cancel()
            elif event.button_index == MOUSE_BUTTON_LEFT:
                _confirm()
            else:
                return
        else:
            return
        get_viewport().set_input_as_handled()
        return
    if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo:
        _try_debug_select(event.keycode)
        return
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        _select_at(event.position)


## Hors placement, un clic selectionne le batiment sous le curseur ou vide la selection.
func _select_at(screen_position: Vector2) -> void:
    var point: Variant = _ground_point(screen_position)
    if point == null:
        return
    var cell := _grid.cell_at(point)
    var building: BuildingInstance = GameState.get_building_at(cell) if GameState.has_method("get_building_at") else null
    if building == null:
        EventBus.building_deselected.emit()
        return
    EventBus.building_selected.emit(building.id, building.cell)


## Entre en mode placement pour un bâtiment de la bibliothèque.
func begin(building_id: StringName) -> void:
    var data := LIBRARY.get_by_id(building_id)
    if data == null:
        push_warning("Placement: bâtiment inconnu %s" % building_id)
        return
    _building = data
    _reject_reason = PlacementRules.REASON_OK
    _clear_preview()
    _update_hover(_mouse_position)


## Quitte le mode placement et masque le ghost.
func cancel() -> void:
    _building = null
    _clear_preview()
    if _event_bus != null:
        _event_bus.emit_signal(&"build_mode_cancelled")
    else:
        _on_build_mode_cancelled()


func is_building() -> bool:
    return _building != null


func is_valid() -> bool:
    return _valid


func has_cell() -> bool:
    return _has_cell


func get_preview_cell() -> Vector2i:
    return _cell


func get_cost() -> int:
    return _cost


func _update_hover(screen_position: Vector2) -> void:
    _mouse_position = screen_position
    var point: Variant = _ground_point(screen_position)
    if point == null:
        _clear_preview()
        return
    _set_hover_point(point)


## Place la prévisualisation sur une case, valide ou non.
func _set_hover_point(point: Vector3) -> void:
    var cell := _grid.cell_at(point)
    if cell != _cell:
        _reject_reason = PlacementRules.REASON_OK
    _cell = cell
    _has_cell = true
    var in_bounds := _grid.is_in_bounds(_cell)
    _hover.visible = in_bounds
    if in_bounds:
        _hover.position = _grid.cell_center(_cell) + Vector3(0.0, 0.03, 0.0)
    if _building != null:
        _refresh_ghost()


func _ground_point(screen_position: Vector2) -> Variant:
    var camera := get_viewport().get_camera_3d()
    if camera == null:
        return null
    var from := camera.project_ray_origin(screen_position)
    var direction := camera.project_ray_normal(screen_position)
    return Plane(Vector3.UP, 0.0).intersects_ray(from, direction)


## Masque tout et oublie la case courante : plus aucun placement n'est possible.
func _clear_preview() -> void:
    _has_cell = false
    _valid = false
    _reason = PlacementRules.REASON_OK
    _hover.visible = false
    _ghost.visible = false
    _cost_label.visible = false
    _reason_label.visible = false


func _confirm() -> void:
    if _building == null or not _valid or not _has_cell:
        return
    if get_viewport().gui_get_hovered_control() != null:
        return
    if _event_bus != null:
        _event_bus.emit_signal(&"placement_confirmed", _building.id, _cell)
    else:
        push_warning("Placement: EventBus absent, placement ignoré.")


func _refresh_ghost() -> void:
    if _building == null:
        return
    if not _has_cell:
        _valid = false
        _reason = PlacementRules.REASON_OK
        _ghost.visible = false
        _cost_label.visible = false
        _reason_label.visible = false
        return
    _cost = _purchase_cost(_building.id)
    _reason = PlacementRules.validate(
        _building,
        _cell,
        _grid,
        _buildings(),
        float(_snapshot.get("cash", 0.0)),
        int(_snapshot.get("act", 1)),
        _cost
    )
    _valid = _reason == PlacementRules.REASON_OK and _reject_reason == PlacementRules.REASON_OK

    _ghost_mesh.size = Vector3(
        float(_building.footprint.x) * GridMath.CELL_SIZE,
        GHOST_HEIGHT,
        float(_building.footprint.y) * GridMath.CELL_SIZE
    )
    _ghost.position = _grid.footprint_center(_cell, _building.footprint) + Vector3(
        0.0, GHOST_HEIGHT * 0.5 + 0.02, 0.0
    )
    _ghost.visible = true
    _ghost_material.albedo_color = _ghost_color()

    _cost_label.text = _format_cost(_cost)
    _cost_label.position = _ghost.position + Vector3(0.0, GHOST_HEIGHT * 0.5 + COST_LABEL_HEIGHT, 0.0)
    _cost_label.visible = true
    _refresh_reason_label()


## Affiche la raison du refus, tant qu'elle persiste sur la case courante.
func _refresh_reason_label() -> void:
    var reason := _active_reason()
    _reason_label.visible = reason != PlacementRules.REASON_OK
    if _reason_label.visible:
        _reason_label.text = tr("ui.reason." + str(reason))
    _reason_label.position = _ghost.position + Vector3(
        0.0, GHOST_HEIGHT * 0.5 + COST_LABEL_HEIGHT + REASON_LABEL_HEIGHT, 0.0
    )


## Raison affichée : le refus de la simulation prime sur la validation locale.
func _active_reason() -> StringName:
    if _reject_reason != PlacementRules.REASON_OK:
        return _reject_reason
    return _reason


func _ghost_color() -> Color:
    if _reject_reason != PlacementRules.REASON_OK:
        return REJECT_COLOR
    return VALID_COLOR if _valid else INVALID_COLOR


func _purchase_cost(building_id: StringName) -> int:
    if _game_state != null and _game_state.has_method(&"get_purchase_cost"):
        return int(_game_state.get_purchase_cost(building_id))
    var data := LIBRARY.get_by_id(building_id)
    return data.cost if data != null else 0


func _buildings() -> Array:
    if _game_state == null or not _game_state.has_method(&"get_buildings"):
        return []
    return _game_state.get_buildings()


func _read_snapshot() -> void:
    if _game_state != null and _game_state.has_method(&"get_snapshot"):
        _snapshot = _game_state.get_snapshot()


func _format_cost(value: int) -> String:
    var french := TranslationServer.get_locale().begins_with("fr")
    var digits := str(value)
    var grouped := ""
    for index in digits.length():
        if index > 0 and (digits.length() - index) % 3 == 0:
            grouped += "\u202f" if french else ","
        grouped += digits[index]
    return tr("ui.hud.cash_value") % grouped


func _on_build_mode_requested(building_id: StringName) -> void:
    begin(building_id)


func _on_build_mode_cancelled() -> void:
    _building = null
    _clear_preview()


func _on_resources_changed(snapshot: Dictionary) -> void:
    _snapshot = snapshot
    if _building != null:
        _refresh_ghost()


func _on_building_placed(_building_id: StringName, _cell: Vector2i, _level: int) -> void:
    _read_snapshot()
    if _building != null:
        _refresh_ghost()


## Le refus de la simulation tient tant que la case de survol ne change pas.
func _on_placement_rejected(reason: StringName) -> void:
    if _building == null:
        return
    _reject_reason = reason
    _refresh_ghost()


func _on_run_started(_seed_value: int) -> void:
    cancel()


func _try_debug_select(keycode: int) -> void:
    ## Raccourci temporaire en attendant le panneau bâtiments de #17.
    var index := keycode - KEY_1
    if index < 0 or index >= LIBRARY.buildings.size():
        return
    var building_id := LIBRARY.buildings[index].id
    if _event_bus != null:
        _event_bus.emit_signal(&"build_mode_requested", building_id)
    else:
        begin(building_id)


func _build_hover() -> void:
    var plane := PlaneMesh.new()
    plane.size = Vector2(GridMath.CELL_SIZE, GridMath.CELL_SIZE)
    var material := _preview_material(HOVER_COLOR)
    _hover = MeshInstance3D.new()
    _hover.name = "HoverCell"
    _hover.mesh = plane
    _hover.material_override = material
    _hover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _hover.visible = false
    add_child(_hover)


func _build_ghost() -> void:
    _ghost_mesh = BoxMesh.new()
    _ghost_mesh.size = Vector3(GridMath.CELL_SIZE, GHOST_HEIGHT, GridMath.CELL_SIZE)
    _ghost_material = _preview_material(VALID_COLOR)
    _ghost = MeshInstance3D.new()
    _ghost.name = "Ghost"
    _ghost.mesh = _ghost_mesh
    _ghost.material_override = _ghost_material
    _ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _ghost.visible = false
    add_child(_ghost)


func _build_cost_label() -> void:
    _cost_label = Label3D.new()
    _cost_label.name = "Cost"
    _cost_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    _cost_label.no_depth_test = true
    _cost_label.render_priority = 2
    _cost_label.font_size = 64
    _cost_label.pixel_size = 0.012
    _cost_label.outline_size = 20
    _cost_label.modulate = Color(1.0, 1.0, 1.0)
    _cost_label.outline_modulate = Color(0.03, 0.05, 0.09)
    _cost_label.visible = false
    add_child(_cost_label)


func _build_reason_label() -> void:
    _reason_label = Label3D.new()
    _reason_label.name = "Reason"
    _reason_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    _reason_label.no_depth_test = true
    _reason_label.render_priority = 2
    _reason_label.font_size = 56
    _reason_label.pixel_size = 0.012
    _reason_label.outline_size = 20
    _reason_label.modulate = Color(1.0, 0.55, 0.55)
    _reason_label.outline_modulate = Color(0.03, 0.05, 0.09)
    _reason_label.visible = false
    add_child(_reason_label)


func _preview_material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    material.no_depth_test = true
    material.albedo_color = color
    return material


func _notification(what: int) -> void:
    if what == NOTIFICATION_TRANSLATION_CHANGED and _building != null and is_node_ready():
        _refresh_ghost()

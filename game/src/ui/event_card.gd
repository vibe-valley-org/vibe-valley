extends CanvasLayer
## La simulation suspend elle-même les ticks tant qu'un choix est attendu.

var _card := PanelContainer.new()
var _title := Label.new()
var _detail := Label.new()
var _actions := HBoxContainer.new()
var _timeout := Timer.new()
var _event_id: StringName


func _ready() -> void:
    layer = 5
    add_child(_card)
    _card.theme = preload("res://scenes/ui/demo_theme.tres")
    _card.set_anchors_preset(Control.PRESET_CENTER_TOP)
    _card.offset_left = -232
    _card.offset_right = 232
    _card.offset_top = 104
    _card.offset_bottom = 104
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#151B33")
    style.border_color = Color("#FFC53D")
    style.border_width_left = 5
    style.set_content_margin_all(18)
    style.set_corner_radius_all(12)
    _card.add_theme_stylebox_override("panel", style)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 12)
    _card.add_child(column)
    var header := HBoxContainer.new()
    column.add_child(header)
    var icon := TextureRect.new()
    icon.texture = preload("res://assets/ui/icons/hud_hype.svg")
    icon.custom_minimum_size = Vector2(32, 32)
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    header.add_child(icon)
    _title.add_theme_font_size_override("font_size", 22)
    _title.add_theme_color_override("font_color", Color("#FFC53D"))
    header.add_child(_title)
    _detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(_detail)
    column.add_child(_actions)
    _timeout.one_shot = true
    _timeout.timeout.connect(_close)
    add_child(_timeout)
    EventBus.event_triggered.connect(_show_event)
    EventBus.event_resolved.connect(_resolved)
    EventBus.run_started.connect(_restore)
    _restore(0)


func _restore(_seed: int) -> void:
    _close()
    var active := GameState.get_active_event()
    if not active.is_empty():
        _show_event(active.event_id)


func _close() -> void:
    _timeout.stop()
    _card.hide()
    _event_id = &""
    for child in _actions.get_children():
        _actions.remove_child(child)
        child.queue_free()


func _show_event(id: StringName) -> void:
    _close()
    var data := GameState.get_event_data(id)
    if data == null:
        return
    _event_id = id
    _title.text = data.i18n_key
    _detail.text = str(data.i18n_key) + ".detail"
    _actions.visible = data.has_choices()
    for choice in data.choices:
        var button := Button.new()
        button.text = choice.i18n_key
        button.custom_minimum_size.y = 48
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.pressed.connect(EventBus.event_choice_made.emit.bind(id, choice.id))
        _actions.add_child(button)
    _card.show()
    _card.size = Vector2(464, 0)
    if data.has_choices():
        _actions.get_child(0).grab_focus()


func _resolved(id: StringName, choice: StringName, applied: bool) -> void:
    if id != _event_id:
        return
    if choice != &"auto":
        _close()
        return
    # Une résolution automatique arrive dans le même tick que la carte.
    if not applied:
        _detail.text = "event.protected"
    _timeout.start(5.0)

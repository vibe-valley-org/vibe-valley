extends CanvasLayer

var _box := VBoxContainer.new()
var _photo := TextureRect.new()
var _headline := Label.new()
var _title := Label.new()
var _stats := Label.new()
var _money := Label.new()
var _status := Label.new()
var _free := Button.new()
var _replay := Button.new()
var _export := Button.new()
var _actions := HBoxContainer.new()
var _seed := 0
var _speed := 1.0
var _generation := 0

func _ready() -> void:
    layer = 15
    hide()
    var veil := ColorRect.new()
    veil.color = Color("#0B1026ED")
    veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    veil.theme = preload("res://scenes/ui/demo_theme.tres")
    add_child(veil)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    veil.add_child(center)
    center.add_child(_box)
    _box.alignment = BoxContainer.ALIGNMENT_CENTER
    _box.add_theme_constant_override("separation", 14)
    var brand := Label.new()
    brand.text = "menu.title"
    brand.add_theme_font_size_override("font_size", 36)
    brand.add_theme_color_override("font_color", Color("#C6FF00"))
    _photo.custom_minimum_size = Vector2(640, 360)
    _photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    for item in [brand, _headline, _photo, _title, _stats, _money, _actions, _status]:
        _box.add_child(item)
        if item is Label:
            item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _actions.alignment = BoxContainer.ALIGNMENT_CENTER
    _action(_export, "ui.end.export", _save)
    var copy := Button.new()
    _action(copy, "ui.rank.copy", _copy_code)
    _action(_replay, "ui.end.replay", _restart)
    _action(Button.new(), "menu.title_return", _menu)
    _action(_free, "ui.end.free", _continue_free)
    EventBus.run_finished.connect(_finish)
    EventBus.run_started.connect(_reset)
    if EventBus.has_signal("free_mode_started"):
        EventBus.connect("free_mode_started", _resume)

func _action(button: Button, key: String, action: Callable) -> void:
    button.text = key
    button.pressed.connect(action)
    _actions.add_child(button)

func _reset(_new_seed: int) -> void:
    _generation += 1
    hide()
    _photo.texture = null

func _finish(won: bool, data: Dictionary) -> void:
    _generation += 1
    var token := _generation
    _speed = float(GameState.get_snapshot().speed)
    EventBus.speed_changed.emit(0.0)
    _seed = data.seed
    _status.text = ""
    _headline.text = "ui.end.ipo" if won else "ui.end." + data.loss_reason
    _title.text = "ui.end.team" if data.agents > 1 else "ui.end.solo"
    _stats.text = tr("ui.end.stats") % [_seed, data.slopshare, data.agents]
    _money.text = tr("ui.end.money") % [data.cash, data.commercial_revenue]
    _free.visible = won and EventBus.has_signal("free_mode_requested")
    _export.disabled = DisplayServer.get_name() == "headless"
    if not _export.disabled:
        await RenderingServer.frame_post_draw
        if token != _generation:
            return
        _photo.texture = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
    show()
    _replay.grab_focus()

func _input(event: InputEvent) -> void:
    if visible and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()

func _restart() -> void:
    EventBus.new_run_requested.emit(_seed)

func _menu() -> void:
    hide()
    get_node("../GameMenu")._return_title()

func _continue_free() -> void:
    EventBus.emit_signal("free_mode_requested")

func _resume() -> void:
    hide()
    EventBus.speed_changed.emit(_speed if _speed > 0 else 1.0)

func _save() -> void:
    _actions.modulate.a = 0.0
    _status.text = ""
    var token := _generation
    await RenderingServer.frame_post_draw
    _actions.modulate.a = 1.0
    if token != _generation or not visible:
        return
    var frame := get_viewport().get_texture().get_image()
    var path := "user://VibeValley-%d-%d.png" % [_seed, Time.get_unix_time_from_system()]
    _status.text = ProjectSettings.globalize_path(path) if _write(frame, path) else tr("ui.end.error")

func _write(frame: Image, path: String) -> bool:
    return frame.save_png(path) == OK

func _copy_code() -> void:
    var board := get_node("../GameMenu").find_child("Leaderboard", true, false)
    var code: String = board._latest
    if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
        DisplayServer.clipboard_set(code)
    _status.text = code

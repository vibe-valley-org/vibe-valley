extends CanvasLayer
## Menus et contrôle Slop : la simulation reçoit les actions via EventBus.

const BODY_FONT: Font = preload("res://assets/fonts/inter.ttf")
const MONO_FONT: Font = preload("res://assets/fonts/jetbrainsmono.ttf")
var _title_panel: PanelContainer
var _pause_panel: PanelContainer
var _options_panel: PanelContainer
var _preferences := preload("res://src/ui/preferences.gd").new()
var _ranking_panel: PanelContainer
var _hud: PanelContainer
var _slider: HSlider
var _quality_value: Label
var _volume_value: Label
var _price: Label
var _reputation: Label
var _previous_speed := 1.0
var _started := false
var _origin := "title"

func _ready() -> void:
    _build_ui()
    EventBus.resources_changed.connect(_snapshot_changed)
    EventBus.speed_changed.emit(0.0)
    _snapshot_changed(GameState.get_snapshot())

func _build_ui() -> void:
    layer = 6
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.theme = preload("res://scenes/ui/demo_theme.tres")
    add_child(root)
    var veil := ColorRect.new()
    veil.color = Color("#0B1026B3")
    veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    veil.mouse_filter = Control.MOUSE_FILTER_STOP
    root.add_child(veil)
    _title_panel = _panel(root)
    var title := _content(_title_panel)
    var wordmark := Label.new()
    wordmark.text = "menu.title"
    wordmark.add_theme_font_override("font", preload("res://assets/fonts/bricolage_grotesque.ttf"))
    wordmark.add_theme_font_size_override("font_size", 40)
    wordmark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_child(wordmark)
    _button(title, "menu.new", _new_run).theme_type_variation = &"PrimaryButton"
    _button(title, "menu.continue", _continue_run)
    _button(title, "menu.ranking", _show_ranking)
    _button(title, "menu.options", _show_options)
    _pause_panel = _panel(root)
    var pause := _content(_pause_panel)
    _label(pause, "menu.pause")
    _button(pause, "menu.resume", _resume)
    if has_node("../SavePanel"):
        _button(pause, "save_panel.title", _open_saves)
    _button(pause, "menu.options", _show_options)
    _button(pause, "menu.title_return", _return_title)
    _pause_panel.visible = false
    _options_panel = _panel(root)
    var options := _content(_options_panel)
    _label(options, "menu.options")
    _button(options, "menu.language_fr", _set_language.bind("fr"))
    _button(options, "menu.language_en", _set_language.bind("en"))
    _options_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
    _options_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
    options.add_child(_preferences)
    if EventBus.has_signal("onboarding_replay_requested"):
        _button(options, "menu.replay_tutorial", _replay_tutorial)
    _button(options, "menu.back", _back)
    _options_panel.visible = false
    _ranking_panel = _panel(root)
    var ranking := _content(_ranking_panel)
    _label(ranking, "menu.ranking")
    var board := preload("res://src/ui/leaderboard.gd").new()
    board.name = "Leaderboard"
    ranking.add_child(board)
    _ranking_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
    _ranking_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
    _button(ranking, "menu.back", _back)
    _ranking_panel.visible = false
    _build_slop_meter(root)
    _hud.visible = false
    for panel in [_title_panel, _pause_panel, _options_panel, _ranking_panel]:
        panel.visibility_changed.connect(func():
            veil.visible = _title_panel.visible or _pause_panel.visible or _options_panel.visible or _ranking_panel.visible
        )
    var first := title.get_child(1) as Button
    first.grab_focus()

## Slop Meter : un vrai panneau de reglage, lisible d'un coup d'oeil.
##
## A gauche la qualite, a droite le volume. Le curseur se deplace entre les
## deux, et les deux valeurs bougent en direct avec le prix et la derive de
## reputation. Rien n'est calcule ici : tout vient de GameState.
func _build_slop_meter(root: Control) -> void:
    var card := PanelContainer.new()
    card.name = "SlopMeter"
    card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    card.offset_left = -370
    card.offset_right = 370
    card.offset_top = -136
    card.offset_bottom = -20
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#0B1026E6")
    style.border_color = Color("#2A3352")
    style.set_border_width_all(1)
    style.set_corner_radius_all(12)
    style.set_content_margin_all(12)
    card.add_theme_stylebox_override("panel", style)
    root.add_child(card)
    _hud = card

    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 6)
    card.add_child(column)

    var header := HBoxContainer.new()
    header.add_theme_constant_override("separation", 8)
    column.add_child(header)
    var title := _label(header, "menu.slop")
    title.add_theme_font_override("font", MONO_FONT)
    title.add_theme_font_size_override("font_size", 11)
    title.add_theme_color_override("font_color", Color("#9AA4C0"))
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.tooltip_text = tr("menu.slop_hint")
    _reputation = Label.new()
    _reputation.name = "Reputation"
    _reputation.add_theme_font_override("font", MONO_FONT)
    _reputation.add_theme_font_size_override("font_size", 11)
    header.add_child(_reputation)

    var body := HBoxContainer.new()
    body.add_theme_constant_override("separation", 14)
    column.add_child(body)
    _quality_value = _stat_block(body, "menu.slop_quality_short", Color("#F4F1EA"))
    _slider = HSlider.new()
    _slider.min_value = 0
    _slider.max_value = 100
    _slider.step = 1
    _slider.custom_minimum_size = Vector2(300, 30)
    _slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    _slider.tooltip_text = tr("menu.slop_hint")
    var track := StyleBoxFlat.new()
    track.bg_color = Color("#2A3352")
    track.set_corner_radius_all(4)
    track.content_margin_top = 5
    track.content_margin_bottom = 5
    _slider.add_theme_stylebox_override("slider", track)
    var gradient := Gradient.new()
    gradient.colors = PackedColorArray([Color("#F4F1EA"), Color("#FFC53D"), Color("#C6FF00")])
    var gradient_texture := GradientTexture1D.new()
    gradient_texture.gradient = gradient
    var fill := StyleBoxTexture.new()
    fill.texture = gradient_texture
    _slider.add_theme_stylebox_override("grabber_area", fill)
    _slider.add_theme_stylebox_override("grabber_area_highlight", fill)
    var handle := preload("res://assets/ui/icons/slop_handle.svg")
    _slider.add_theme_icon_override("grabber", handle)
    _slider.add_theme_icon_override("grabber_highlight", handle)
    _slider.value_changed.connect(_set_slop)
    body.add_child(_slider)
    _volume_value = _stat_block(body, "menu.slop_volume_short", Color("#C6FF00"), true)

    var footer := HBoxContainer.new()
    footer.add_theme_constant_override("separation", 8)
    column.add_child(footer)
    _price = Label.new()
    _price.name = "Price"
    _price.add_theme_font_override("font", MONO_FONT)
    _price.add_theme_font_size_override("font_size", 11)
    _price.add_theme_color_override("font_color", Color("#9AA4C0"))
    footer.add_child(_price)


## Un bloc etiquette + grande valeur, pour les deux bouts du curseur.
func _stat_block(parent: Node, key: String, color: Color, right_aligned := false) -> Label:
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 0)
    box.custom_minimum_size.x = 108
    parent.add_child(box)
    var caption := _label(box, key)
    if right_aligned:
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    caption.add_theme_font_override("font", MONO_FONT)
    caption.add_theme_font_size_override("font_size", 10)
    caption.add_theme_color_override("font_color", Color("#9AA4C0"))
    var value := Label.new()
    if right_aligned:
        value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    value.add_theme_font_override("font", MONO_FONT)
    value.add_theme_font_size_override("font_size", 22)
    value.add_theme_color_override("font_color", color)
    box.add_child(value)
    return value


## Effets chiffres du reglage courant, lus sur la simulation, pas recalcules ici.
func _update_readout() -> void:
    if _slider == null or _quality_value == null:
        return
    var preview := GameState.get_meter_preview(int(_slider.value))
    _quality_value.text = _decimal(preview["quality"], 0)
    _volume_value.text = "×" + _decimal(preview["volume"], 2)
    _price.text = tr("menu.slop_price") % _decimal(preview["price"], 1)

    var drift := float(preview["reputation"])
    _reputation.text = tr("menu.slop_drift") % _signed(drift)
    _reputation.add_theme_color_override(
        "font_color", Color("#C6FF00") if drift >= 0.0 else Color("#FF6B6B")
    )


func _decimal(value: float, digits: int) -> String:
    var text := ("%." + str(digits) + "f") % float(value)
    if TranslationServer.get_locale().begins_with("fr"):
        text = text.replace(".", ",")
    return text


func _signed(value: float) -> String:
    return ("+" if value >= 0.0 else "-") + _decimal(absf(value), 1)


func _panel(root: Control) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    panel.offset_left = -240
    panel.offset_right = 240
    panel.offset_top = -220
    panel.offset_bottom = 220
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#151B33")
    style.border_color = Color("#2A3352")
    style.set_border_width_all(1)
    style.set_corner_radius_all(12)
    style.set_content_margin_all(24)
    panel.add_theme_stylebox_override("panel", style)
    root.add_child(panel)
    return panel

func _content(panel: PanelContainer) -> VBoxContainer:
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 8)
    panel.add_child(box)
    return box

func _label(parent: Node, key: String) -> Label:
    var label := Label.new()
    label.add_theme_font_override("font", BODY_FONT)
    label.text = key
    parent.add_child(label)
    return label

func _button(parent: Node, key: String, action: Callable) -> Button:
    var button := Button.new()
    button.add_theme_font_override("font", BODY_FONT)
    button.custom_minimum_size.y = 48
    button.text = key
    button.pressed.connect(action)
    parent.add_child(button)
    return button

func _new_run() -> void:
    EventBus.new_run_requested.emit(randi())
    _started = true
    _title_panel.visible = false
    _hud.visible = true

func _continue_run() -> void:
    var result: Dictionary = SaveManager.load_slot(1)
    if result.ok:
        if is_zero_approx(float(GameState.get_snapshot().get("speed", 0.0))):
            EventBus.speed_changed.emit(1.0)
        _started = true
        _title_panel.visible = false
        _hud.visible = true

func _unhandled_input(event: InputEvent) -> void:
    if not event.is_action_pressed("ui_cancel"):
        return
    if _options_panel.visible or _ranking_panel.visible:
        _back()
    elif _pause_panel.visible:
        _resume()
    elif _started:
        var placement := get_node_or_null("../Placement")
        if placement != null and placement.is_building():
            return
        for path in ["../BuildingPanel", "../ContractPanel"]:
            var component := get_node_or_null(path)
            if component != null and component.get("_panel") != null and component.get("_panel").visible:
                return
        _pause()
    else:
        return
    get_viewport().set_input_as_handled()

func _pause() -> void:
    _previous_speed = float(GameState.get_snapshot().get("speed", 1.0))
    EventBus.speed_changed.emit(0.0)
    _pause_panel.visible = true

func _resume() -> void:
    _pause_panel.visible = false
    EventBus.speed_changed.emit(_previous_speed)

func _show_options() -> void:
    _origin = "pause" if _pause_panel.visible else "title"
    _pause_panel.visible = false
    _title_panel.visible = false
    _options_panel.visible = true

func _show_ranking() -> void:
    _origin = "title"
    _title_panel.visible = false
    _ranking_panel.visible = true

func _back() -> void:
    _options_panel.visible = false
    _ranking_panel.visible = false
    if _origin == "pause":
        _pause_panel.visible = true
    else:
        _title_panel.visible = true

func _return_title() -> void:
    _pause_panel.visible = false
    _title_panel.visible = true
    _hud.visible = false
    _started = false

func _set_language(locale: String) -> void:
    _preferences.change_setting(locale, "language")

func _set_slop(value: float) -> void:
    EventBus.slop_meter_changed.emit(int(value))
    _update_readout()


func _snapshot_changed(snapshot: Dictionary) -> void:
    _slider.set_value_no_signal(float(snapshot.get("slop_meter", 50)))
    _update_readout()

func _open_saves() -> void:
    var saves := get_node_or_null("../SavePanel")
    if saves != null:
        saves.open_from_menu()

func _replay_tutorial() -> void:
    if _origin == "title":
        _new_run()
    else:
        _resume()
    _options_panel.hide()
    EventBus.emit_signal("onboarding_replay_requested")

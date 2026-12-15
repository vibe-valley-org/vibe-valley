extends CanvasLayer
## Carte d'événement.
##
## Le GDD promet douze événements avec une carte, une phrase drôle et des
## choix. La simulation bloque quand un événement attend une réponse : cette
## carte est donc la seule sortie possible, et elle affiche aussi les
## conséquences en clair pour que le joueur sache ce qu'il signe.

const BODY_FONT: Font = preload("res://assets/fonts/inter.ttf")
const MONO_FONT: Font = preload("res://assets/fonts/jetbrainsmono.ttf")
const GOOD := Color("#C6FF00")
const BAD := Color("#FF6B6B")
const NEUTRAL := Color("#FFC53D")

var _veil: ColorRect
var _card: PanelContainer
var _stripe: ColorRect
var _badge: Label
var _title: Label
var _body: Label
var _effects: VBoxContainer
var _choice_row: HBoxContainer
var _timeout := Timer.new()
var _event_id: StringName = &""


func _ready() -> void:
    layer = 5
    _timeout.one_shot = true
    add_child(_timeout)
    _timeout.timeout.connect(_hide)
    _build()
    EventBus.event_triggered.connect(_on_event_triggered)
    EventBus.run_started.connect(_on_run_changed)
    EventBus.game_loaded.connect(_on_loaded)
    _hide()


func is_open() -> bool:
    return _veil != null and _veil.visible


func _build() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.theme = preload("res://scenes/ui/demo_theme.tres")
    add_child(root)

    _veil = ColorRect.new()
    _veil.color = Color("#0B1026CC")
    _veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _veil.mouse_filter = Control.MOUSE_FILTER_STOP
    root.add_child(_veil)

    _card = PanelContainer.new()
    _card.name = "Card"
    _card.custom_minimum_size.x = 720
    _card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    _card.offset_top = 0
    _card.offset_bottom = 0
    _card.grow_vertical = Control.GROW_DIRECTION_BOTH
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#151B33")
    style.border_color = Color("#2A3352")
    style.set_border_width_all(1)
    style.set_corner_radius_all(16)
    style.set_content_margin_all(0)
    _card.add_theme_stylebox_override("panel", style)
    root.add_child(_card)

    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 0)
    _card.add_child(column)

    _stripe = ColorRect.new()
    _stripe.custom_minimum_size.y = 6
    _stripe.color = NEUTRAL
    column.add_child(_stripe)

    var body := MarginContainer.new()
    body.add_theme_constant_override("margin_left", 24)
    body.add_theme_constant_override("margin_right", 24)
    body.add_theme_constant_override("margin_top", 18)
    body.add_theme_constant_override("margin_bottom", 20)
    column.add_child(body)

    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 10)
    body.add_child(stack)

    _badge = Label.new()
    _badge.add_theme_font_override("font", MONO_FONT)
    _badge.add_theme_font_size_override("font_size", 11)
    stack.add_child(_badge)

    _title = Label.new()
    _title.add_theme_font_override("font", BODY_FONT)
    _title.add_theme_font_size_override("font_size", 26)
    _title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _title.custom_minimum_size.x = 660
    stack.add_child(_title)

    _body = Label.new()
    _body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _body.custom_minimum_size.x = 660
    _body.add_theme_font_override("font", BODY_FONT)
    _body.add_theme_font_size_override("font_size", 15)
    _body.add_theme_color_override("font_color", Color("#D6DCF0"))
    stack.add_child(_body)

    _effects = VBoxContainer.new()
    _effects.add_theme_constant_override("separation", 2)
    stack.add_child(_effects)

    _choice_row = HBoxContainer.new()
    _choice_row.add_theme_constant_override("separation", 10)
    stack.add_child(_choice_row)


func _on_event_triggered(event_id: StringName) -> void:
    var data := GameState.get_event_data(event_id)
    if data == null:
        return
    _timeout.stop()
    _event_id = event_id
    _fill(data)
    _veil.visible = true
    _card.visible = true


func _fill(data: EventData) -> void:
    var effects: Array[EventEffect] = data.effects.duplicate()
    for choice in data.choices:
        effects.append_array(choice.effects)
    var sentiment := _sentiment(effects)
    _stripe.color = sentiment["color"]
    _badge.text = tr(sentiment["key"])
    _badge.add_theme_color_override("font_color", sentiment["color"])

    _title.text = tr(String(data.i18n_key))
    _body.text = tr(String(data.i18n_key) + ".body")

    _clear(_effects)
    var lines := _effect_lines(data.effects)
    if data.has_choices():
        lines.clear()
    for line: String in lines:
        var label := Label.new()
        label.text = line
        label.add_theme_font_override("font", MONO_FONT)
        label.add_theme_font_size_override("font_size", 12)
        label.add_theme_color_override("font_color", _line_color(line))
        _effects.add_child(label)

    _clear(_choice_row)
    if data.has_choices():
        for choice in data.choices:
            var button := Button.new()
            button.custom_minimum_size = Vector2(0, 52)
            button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            button.add_theme_font_override("font", BODY_FONT)
            button.add_theme_font_size_override("font_size", 14)
            button.text = _choice_text(choice)
            button.pressed.connect(_on_choice.bind(choice.id))
            _choice_row.add_child(button)
        (_choice_row.get_child(0) as Button).grab_focus()
        return

    var close := Button.new()
    close.custom_minimum_size = Vector2(0, 48)
    close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    close.add_theme_font_override("font", BODY_FONT)
    close.text = tr("event.close")
    close.pressed.connect(_hide)
    _choice_row.add_child(close)
    close.grab_focus()
    _timeout.start(5.0)


## Vide un conteneur tout de suite : queue_free laisserait les anciens boutons
## compter dans les tests et dans les raccourcis clavier pendant une frame.
func _clear(container: Node) -> void:
    for child in container.get_children():
        container.remove_child(child)
        child.queue_free()


func _on_choice(choice_id: StringName) -> void:
    var event_id := _event_id
    _hide()
    EventBus.event_choice_made.emit(event_id, choice_id)


func _on_run_changed(_seed: int) -> void:
    _hide()


func _on_loaded(_slot: int, success: bool) -> void:
    if not success:
        return
    var pending := GameState.get_active_event()
    if pending.is_empty():
        _hide()
        return
    _on_event_triggered(pending.event_id)


func _hide() -> void:
    _timeout.stop()
    if _veil != null:
        _veil.visible = false
        _card.visible = false
    _event_id = &""


## Bonne ou mauvaise nouvelle, d'apres le sens des effets.
func _sentiment(effects: Array[EventEffect]) -> Dictionary:
    var good := false
    var bad := false
    for effect in effects:
        match effect.kind:
            "subsidy", "hype", "quality_bonus", "demand_multiplier":
                good = true
            "fine", "reputation", "burnout", "production_multiplier", "compute_multiplier":
                bad = true
    if good and not bad:
        return {"key": "event.badge.good", "color": GOOD}
    if bad and not good:
        return {"key": "event.badge.bad", "color": BAD}
    return {"key": "event.badge.mixed", "color": NEUTRAL}


## Les consequences en une ligne chacune, sans formule.
func _effect_lines(effects: Array[EventEffect]) -> Array[String]:
    var lines: Array[String] = []
    for effect in effects:
        var text := _effect_text(effect)
        if not text.is_empty():
            lines.append(text)
    if lines.is_empty():
        lines.append(tr("event.fx.none"))
    return lines


func _effect_text(effect: EventEffect) -> String:
    var duration := int(round(effect.duration_s))
    match effect.kind:
        "production_multiplier":
            return tr("event.fx.production") % [_ratio(effect.value), duration]
        "compute_multiplier":
            return tr("event.fx.compute") % [_ratio(effect.value), duration]
        "demand_multiplier":
            return tr("event.fx.demand") % [_ratio(effect.value), duration]
        "quality_bonus":
            return tr("event.fx.quality") % [int(round(effect.value)), duration]
        "hype":
            return tr("event.fx.hype") % _signed(effect.value)
        "reputation":
            return tr("event.fx.reputation") % _signed(effect.value)
        "subsidy":
            return tr("event.fx.subsidy") % _money(effect.value)
        "fine":
            return tr("event.fx.fine_calculated") if effect.value <= 0.0 else tr("event.fx.fine") % _money(effect.value)
        "burnout":
            return tr("event.fx.burnout") % duration
    return ""


func _choice_text(choice: EventChoice) -> String:
    var label := tr(String(choice.i18n_key))
    var lines := _effect_lines(choice.effects)
    if lines.size() == 1 and lines[0] != tr("event.fx.none"):
        return label + "\n" + lines[0]
    return label


func _line_color(line: String) -> Color:
    if line.begins_with("-"):
        return BAD
    if line.begins_with("+"):
        return GOOD
    return Color("#D6DCF0")


func _ratio(value: float) -> String:
    var text := "%.2f" % value
    return text.replace(".", ",") if TranslationServer.get_locale().begins_with("fr") else text


func _signed(value: float) -> String:
    var text := ("%d" % roundi(absf(value)))
    return ("+" if value >= 0.0 else "-") + text


func _money(value: float) -> String:
    var text := "%d" % roundi(absf(value))
    var grouped := ""
    for index in text.length():
        if index > 0 and (text.length() - index) % 3 == 0:
            grouped += " "
        grouped += text[index]
    return grouped + " $"

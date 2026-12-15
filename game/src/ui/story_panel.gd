extends CanvasLayer
## Popups d'histoire plein ecran.
##
## Trois temps : l'ouverture d'une run, la premiere vague de cash, et le
## passage aux actes 2 et 3. Chaque carte raconte un moment et propose une
## action, pour que le joueur sache ou cliquer sans lire un manuel. La carte
## ne met pas la simulation en pause : entre deux beats, rien ne se passe mal.

const BODY_FONT: Font = preload("res://assets/fonts/inter.ttf")
const MONO_FONT: Font = preload("res://assets/fonts/jetbrainsmono.ttf")
const BEATS := [
    {"kicker": "story.kicker.1", "title": "story.title.1", "body": "story.body.1", "action": "", "modal": true},
    {"kicker": "story.kicker.2", "title": "story.title.2", "body": "story.body.2", "action": "", "modal": true},
    {"kicker": "story.kicker.3", "title": "story.title.3", "body": "story.body.3", "action": "build_desk", "modal": true},
]
const FIRST_SALE := {
    "kicker": "story.kicker.sale",
    "title": "story.title.sale",
    "body": "story.body.sale",
    "action": "",
    "modal": false,
}
const ACT_BEATS := {
    2: {"kicker": "story.kicker.act2", "title": "story.title.act2", "body": "story.body.act2", "action": "", "modal": false},
    3: {"kicker": "story.kicker.act3", "title": "story.title.act3", "body": "story.body.act3", "action": "", "modal": false},
}
## Duree d'un bandeau non bloquant avant fermeture automatique.
const TOAST_SECONDS := 7.0

var _veil: ColorRect
var _card: PanelContainer
var _kicker: Label
var _title: Label
var _body: Label
var _action: Button
var _next: Button
var _skip: Button
var _queue: Array[Dictionary] = []
var _current: Dictionary = {}
var _seen_sale := false
var _seen_acts: Array[int] = []
var _last_act := 1
var _open := false


func _ready() -> void:
    layer = 9
    _build()
    EventBus.new_run_started.connect(_on_run_started)
    EventBus.game_loaded.connect(_on_loaded)
    EventBus.resources_changed.connect(_on_resources_changed)
    _hide()


func is_open() -> bool:
    return _open


func _build() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.theme = preload("res://scenes/ui/demo_theme.tres")
    add_child(root)

    _veil = ColorRect.new()
    _veil.color = Color("#0B1026D9")
    _veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _veil.mouse_filter = Control.MOUSE_FILTER_STOP
    root.add_child(_veil)

    _card = PanelContainer.new()
    _card.custom_minimum_size.x = 680
    _card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    _card.offset_top = 0
    _card.offset_bottom = 0
    _card.grow_vertical = Control.GROW_DIRECTION_BOTH
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#151B33")
    style.border_color = Color("#C6FF00")
    style.set_border_width_all(2)
    style.set_corner_radius_all(16)
    style.set_content_margin_all(24)
    _card.add_theme_stylebox_override("panel", style)
    root.add_child(_card)

    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 12)
    _card.add_child(column)

    _kicker = Label.new()
    _kicker.add_theme_font_override("font", MONO_FONT)
    _kicker.add_theme_font_size_override("font_size", 12)
    _kicker.add_theme_color_override("font_color", Color("#C6FF00"))
    column.add_child(_kicker)

    _title = Label.new()
    _title.add_theme_font_override("font", BODY_FONT)
    _title.add_theme_font_size_override("font_size", 26)
    _title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(_title)

    _body = Label.new()
    _body.custom_minimum_size.x = 600
    _body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _body.add_theme_font_override("font", BODY_FONT)
    _body.add_theme_font_size_override("font_size", 15)
    _body.add_theme_color_override("font_color", Color("#D6DCF0"))
    column.add_child(_body)

    var buttons := HBoxContainer.new()
    buttons.add_theme_constant_override("separation", 12)
    column.add_child(buttons)
    _next = Button.new()
    _next.custom_minimum_size = Vector2(0, 44)
    _next.add_theme_font_override("font", BODY_FONT)
    _next.pressed.connect(_advance)
    buttons.add_child(_next)
    _action = Button.new()
    _action.custom_minimum_size = Vector2(0, 44)
    _action.add_theme_font_override("font", BODY_FONT)
    _action.pressed.connect(_on_action)
    buttons.add_child(_action)
    _skip = Button.new()
    _skip.custom_minimum_size = Vector2(0, 44)
    _skip.add_theme_font_override("font", BODY_FONT)
    _skip.pressed.connect(_skip_all)
    buttons.add_child(_skip)


func _on_run_started(_seed: int) -> void:
    _seen_sale = false
    _seen_acts.clear()
    _queue.clear()
    for beat in BEATS:
        _queue.append(beat)
    _show_next()


func _on_loaded(_slot: int, success: bool) -> void:
    if success:
        _skip_all()
        _last_act = int(GameState.get_snapshot().act)


func _on_resources_changed(snapshot: Dictionary) -> void:
    var act := int(snapshot.get("act", 1))
    if act > _last_act and ACT_BEATS.has(act) and act not in _seen_acts:
        _seen_acts.append(act)
        _enqueue(ACT_BEATS[act])
    _last_act = act

    if not _seen_sale and float(snapshot.get("sold_per_min", 0.0)) > 0.0:
        _seen_sale = true
        _enqueue(FIRST_SALE)


func _enqueue(beat: Dictionary) -> void:
    if _open:
        _queue.append(beat)
        return
    _queue.append(beat)
    _show_next()


func _show_next() -> void:
    if _queue.is_empty():
        _hide()
        return
    _current = _queue.pop_front()
    _open = true
    var modal: bool = bool(_current.get("modal", false))
    _veil.visible = modal
    _card.visible = true
    _card.mouse_filter = Control.MOUSE_FILTER_STOP if modal else Control.MOUSE_FILTER_IGNORE
    _place_card(modal)
    _kicker.text = tr(_current["kicker"])
    _title.text = tr(_current["title"])
    _body.text = tr(_current["body"])
    var action: String = _current.get("action", "")
    _action.visible = not action.is_empty()
    _action.text = tr("story.action." + action)
    _next.text = tr("story.next")
    _skip.text = tr("story.skip")
    # Un bandeau ne capte aucun clic : il ne doit jamais voler un bouton de menu.
    _next.visible = modal
    _skip.visible = modal
    _card.mouse_behavior_recursive = (
        Control.MOUSE_BEHAVIOR_INHERITED if modal else Control.MOUSE_BEHAVIOR_DISABLED
    )
    if modal:
        _next.grab_focus()
    if not modal:
        _schedule_close()
    EventBus.story_shown.emit(true)


## Une carte plein ecran au centre, un bandeau discret en haut sinon.
func _place_card(modal: bool) -> void:
    _card.custom_minimum_size.x = 680 if modal else 760
    if modal:
        _card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
        _card.offset_top = 0
        _card.offset_bottom = 0
        _card.grow_vertical = Control.GROW_DIRECTION_BOTH
        return
    _card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    _card.offset_top = 96
    _card.offset_bottom = 96
    _card.grow_vertical = Control.GROW_DIRECTION_END


## Un bandeau ne bloque rien : il se ferme seul si le joueur l'ignore.
func _schedule_close() -> void:
    var timer := get_tree().create_timer(TOAST_SECONDS)
    var shown := _current
    timer.timeout.connect(func():
        if _current == shown:
            _advance()
    )


func _on_action() -> void:
    var action: String = _current.get("action", "")
    _advance()
    if action == "build_desk":
        EventBus.build_mode_requested.emit(&"desk")


func _advance() -> void:
    if _queue.is_empty():
        _hide()
        return
    _show_next()


func _skip_all() -> void:
    _queue.clear()
    _seen_sale = true
    _hide()


func _hide() -> void:
    _open = false
    if _veil != null:
        _veil.visible = false
        _card.visible = false
    if is_inside_tree():
        EventBus.story_shown.emit(false)


func _unhandled_input(event: InputEvent) -> void:
    if not _open:
        return
    if event.is_action_pressed("ui_accept"):
        _advance()
        get_viewport().set_input_as_handled()
    elif event.is_action_pressed("ui_cancel"):
        _skip_all()
        get_viewport().set_input_as_handled()

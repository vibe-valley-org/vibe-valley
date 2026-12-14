extends CanvasLayer
## Offres issues du modèle R2 ; aucune règle économique calculée par la vue.

const BODY_FONT: Font = preload("res://assets/fonts/inter.ttf")
var _panel: PanelContainer
var _list: VBoxContainer
var _toggle: Button
var _toast_card: PanelContainer
var _toast: Label
var _toast_timer: Timer
var _signature := ""
var _snapshot: Dictionary = {}

func _ready() -> void:
    _build_interface()
    EventBus.resources_changed.connect(_on_resources_changed)
    EventBus.contract_offered.connect(_on_offer)
    EventBus.contract_completed.connect(_on_contract_completed)
    _snapshot = GameState.get_snapshot()
    _refresh()

func _notification(what: int) -> void:
    if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
        _signature = ""
        _refresh()

func _build_interface() -> void:
    layer = 3
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.theme = preload("res://scenes/ui/demo_theme.tres")
    add_child(root)
    var column := VBoxContainer.new()
    column.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    column.offset_left = -344
    column.offset_top = 88
    column.offset_right = -24
    column.add_theme_constant_override("separation", 8)
    root.add_child(column)
    _toggle = Button.new()
    _toggle.custom_minimum_size.y = 48
    _toggle.add_theme_font_override("font", BODY_FONT)
    _toggle.pressed.connect(func(): _panel.visible = not _panel.visible)
    column.add_child(_toggle)
    _panel = PanelContainer.new()
    _panel.visible = false
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#151B33")
    style.border_color = Color("#2A3352")
    style.set_border_width_all(1)
    style.set_corner_radius_all(12)
    style.set_content_margin_all(12)
    _panel.add_theme_stylebox_override("panel", style)
    column.add_child(_panel)
    _list = VBoxContainer.new()
    _list.add_theme_constant_override("separation", 8)
    _panel.add_child(_list)
    _toast_card = PanelContainer.new()
    _toast_card.hide()
    column.add_child(_toast_card)
    _toast = Label.new()
    _toast.add_theme_font_override("font", BODY_FONT)
    _toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _toast_card.add_child(_toast)
    _toast_timer = Timer.new()
    _toast_timer.one_shot = true
    _toast_timer.wait_time = 4.0
    _toast_timer.timeout.connect(func(): _toast_card.hide())
    add_child(_toast_timer)

func _unhandled_input(event: InputEvent) -> void:
    if _panel.visible and event.is_action_pressed("ui_cancel"):
        _panel.visible = false
        _toggle.grab_focus()
        get_viewport().set_input_as_handled()

func _on_resources_changed(snapshot: Dictionary) -> void:
    _snapshot = snapshot
    _refresh()

func _on_offer(_id: StringName) -> void:
    _refresh()

func _refresh() -> void:
    var offers: Array[Dictionary] = GameState.get_contract_offers()
    var active := GameState.get_active_contract()
    var signature := str(offers) + str(active.get("contract_id", "")) + TranslationServer.get_locale()
    for offer in offers:
        signature += str(_reason_for(offer.data, active))
    if signature == _signature:
        return
    _signature = signature
    _toggle.text = tr("contracts_panel.title")
    for child in _list.get_children():
        _list.remove_child(child)
        child.queue_free()
    if not active.is_empty():
        var active_label := Label.new()
        active_label.text = tr("contracts_panel.active") % tr("contracts_panel." + str(active.contract_id))
        _list.add_child(active_label)
    for offer in offers:
        _add_offer(offer, active)

func _reason_for(data: ContractData, active: Dictionary) -> StringName:
    if not active.is_empty():
        return &"already_active"
    return data.locked_reason(int(_snapshot.get("act", 1)), float(_snapshot.get("reputation", 0)), float(_snapshot.get("hype", 0)))

func _add_offer(offer: Dictionary, active: Dictionary) -> void:
    var card := VBoxContainer.new()
    _list.add_child(card)
    var data: ContractData = offer.data
    var name_label := Label.new()
    name_label.add_theme_font_override("font", BODY_FONT)
    name_label.text = tr("contracts_panel." + str(data.id))
    card.add_child(name_label)
    var details := Label.new()
    details.text = tr("contracts_panel.details") % [int(offer.quota), int(offer.prime), int(data.duration_s)]
    card.add_child(details)
    var actions := HBoxContainer.new()
    card.add_child(actions)
    var accept := Button.new()
    accept.theme_type_variation = &"PrimaryButton"
    accept.text = tr("contracts_panel.accept")
    var reason := _reason_for(data, active)
    accept.disabled = reason != &""
    if accept.disabled:
        var reason_label := Label.new()
        reason_label.text = tr("contracts_panel.reason." + str(reason))
        card.add_child(reason_label)
        accept.tooltip_text = reason_label.text
    accept.pressed.connect(_accept.bind(data.id))
    actions.add_child(accept)
    var decline := Button.new()
    decline.text = tr("contracts_panel.decline")
    decline.pressed.connect(_decline.bind(data.id))
    actions.add_child(decline)

func _accept(id: StringName) -> void:
    EventBus.contract_accepted.emit(id)
    _refresh()

func _decline(id: StringName) -> void:
    EventBus.contract_declined.emit(id)
    _refresh()

func _on_contract_completed(_id: StringName, success: bool) -> void:
    _toast.text = tr("contracts_panel.success" if success else "contracts_panel.failure")
    var style := _panel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
    style.border_width_left = 4
    style.border_color = Color("#C6FF00" if success else "#FF6B6B")
    _toast_card.add_theme_stylebox_override("panel", style)
    _toast_card.show()
    _toast_timer.start()
    call_deferred("_refresh")

extends CanvasLayer
## Panneau de construction : les coûts et le placement restent gérés par R2 et R1.

const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")
const BODY_FONT: Font = preload("res://assets/fonts/inter.ttf")
var _snapshot: Dictionary = {}
var _cards: Dictionary = {}
var _toggle: Button
var _panel: PanelContainer

func _ready() -> void:
    _create_interface()
    EventBus.resources_changed.connect(_refresh)
    _refresh(GameState.get_snapshot())

func _notification(what: int) -> void:
    if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
        _refresh(_snapshot)

func _create_interface() -> void:
    layer = 2
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.theme = preload("res://scenes/ui/demo_theme.tres")
    add_child(root)
    var column := VBoxContainer.new()
    column.position = Vector2(24, 88)
    column.custom_minimum_size.x = 280
    column.add_theme_constant_override("separation", 8)
    root.add_child(column)
    _toggle = Button.new()
    _toggle.custom_minimum_size.y = 48
    _toggle.add_theme_font_override("font", BODY_FONT)
    _toggle.pressed.connect(_toggle_panel)
    column.add_child(_toggle)
    _panel = PanelContainer.new()
    _panel.visible = false
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#151B33")
    panel_style.border_color = Color("#2A3352")
    panel_style.set_border_width_all(1)
    panel_style.set_corner_radius_all(12)
    panel_style.set_content_margin_all(12)
    _panel.add_theme_stylebox_override("panel", panel_style)
    column.add_child(_panel)
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.follow_focus = true
    scroll.custom_minimum_size.y = 380
    _panel.add_child(scroll)
    var cards := VBoxContainer.new()
    cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cards.add_theme_constant_override("separation", 8)
    scroll.add_child(cards)
    for building in LIBRARY.buildings:
        var id := building.id
        var button := Button.new()
        button.custom_minimum_size = Vector2(256, 64)
        button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        button.autowrap_mode = TextServer.AUTOWRAP_OFF
        button.add_theme_font_override("font", BODY_FONT)
        button.add_theme_font_size_override("font_size", 14)
        button.pressed.connect(_select_building.bind(id))
        cards.add_child(button)
        _cards[id] = button

func _toggle_panel() -> void:
    _panel.visible = not _panel.visible
    if _panel.visible:
        _refresh(_snapshot)
        for button in _cards.values():
            if button.visible and not button.disabled:
                button.grab_focus()
                break

func _select_building(id: StringName) -> void:
    EventBus.build_mode_requested.emit(id)
    _panel.visible = false

func _unhandled_input(event: InputEvent) -> void:
    if _panel.visible and event.is_action_pressed("ui_cancel"):
        _panel.visible = false
        _toggle.grab_focus()
        get_viewport().set_input_as_handled()

func _refresh(snapshot: Dictionary) -> void:
    _snapshot = snapshot.duplicate()
    _toggle.text = tr("build_panel.open")
    if not _panel.visible:
        return
    for data in LIBRARY.buildings:
        var id := data.id
        var cost: int = GameState.get_purchase_cost(id)
        var act_locked := int(snapshot.get("act", 1)) < data.unlock_act
        var locked := act_locked or (
            float(snapshot.get("reputation", 0.0)) < data.unlock_reputation
            or float(snapshot.get("commercial_revenue", 0.0)) < data.unlock_revenue
        )
        var poor := float(snapshot.get("cash", 0.0)) < cost
        var status := tr("build_panel.locked") if locked else (tr("build_panel.not_enough_cash") if poor else "")
        var button: Button = _cards[id]
        button.visible = not act_locked
        button.disabled = locked or poor
        button.text = tr("build_panel." + str(id)) + "  " + (tr("build_panel.cost") % str(cost)) + "\n" + _effect(data)
        button.tooltip_text = (tr("build_panel.footprint") % [data.footprint.x, data.footprint.y]) + "\n" + (_effect(data) if status.is_empty() else status)

func _effect(data: BuildingData) -> String:
    if data.id == &"bean":
        return tr("build_panel.effect.bean") % int(data.synergy_bonus * 100.0)
    var key := "build_panel.effect." + str(data.id)
    if data.id in [&"desk", &"rack", &"hub"]:
        return tr(key) % int(data.base_production)
    return tr(key)


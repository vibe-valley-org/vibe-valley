extends CanvasLayer
## Fiche du batiment selectionne.
##
## Repond a la seule question posee quand le joueur clique sur une chose
## posee : qu'est-ce que c'est, qu'est-ce que ca produit, qu'est-ce que ca
## coute, et qu'est-ce que je peux faire dessus. Aucun chiffre n'est calcule
## ici : tout vient de GameState.get_building_detail.

const BODY_FONT: Font = preload("res://assets/fonts/inter.ttf")
const MONO_FONT: Font = preload("res://assets/fonts/jetbrainsmono.ttf")
const ROWS := ["output", "compute", "upkeep", "bonus"]

var _cell := Vector2i(-1, -1)
var _open := false
var _card: PanelContainer
var _title: Label
var _subtitle: Label
var _rows: Dictionary = {}
var _setup: Label
var _upgrade: Button
var _sleep: Button


func _ready() -> void:
    layer = 3
    _build()
    EventBus.building_selected.connect(_on_selected)
    EventBus.building_deselected.connect(_close)
    EventBus.resources_changed.connect(_on_resources_changed)
    EventBus.run_started.connect(_on_run_changed)
    EventBus.game_loaded.connect(_on_loaded)
    _card.visible = false


func is_open() -> bool:
    return _open


func _build() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.theme = preload("res://scenes/ui/demo_theme.tres")
    add_child(root)

    _card = PanelContainer.new()
    _card.name = "Card"
    _card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    _card.custom_minimum_size.x = 336
    _card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    _card.grow_vertical = Control.GROW_DIRECTION_BEGIN
    _card.offset_left = -360
    _card.offset_top = -24
    _card.offset_right = -24
    _card.offset_bottom = -24
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#151B33F2")
    style.border_color = Color("#C6FF00")
    style.set_border_width_all(1)
    style.set_corner_radius_all(12)
    style.set_content_margin_all(14)
    _card.add_theme_stylebox_override("panel", style)
    root.add_child(_card)

    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 6)
    _card.add_child(column)

    var header := HBoxContainer.new()
    header.add_theme_constant_override("separation", 8)
    column.add_child(header)
    var titles := VBoxContainer.new()
    titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    titles.add_theme_constant_override("separation", 0)
    header.add_child(titles)
    _title = Label.new()
    _title.add_theme_font_override("font", BODY_FONT)
    _title.add_theme_font_size_override("font_size", 18)
    titles.add_child(_title)
    _subtitle = Label.new()
    _subtitle.add_theme_font_override("font", MONO_FONT)
    _subtitle.add_theme_font_size_override("font_size", 11)
    _subtitle.add_theme_color_override("font_color", Color("#9AA4C0"))
    titles.add_child(_subtitle)
    var close := Button.new()
    close.text = "X"
    close.custom_minimum_size = Vector2(32, 32)
    close.pressed.connect(_close)
    header.add_child(close)

    _setup = Label.new()
    _setup.custom_minimum_size.x = 308
    _setup.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _setup.add_theme_font_override("font", BODY_FONT)
    _setup.add_theme_font_size_override("font_size", 13)
    _setup.add_theme_color_override("font_color", Color("#D6DCF0"))
    column.add_child(_setup)

    var grid := VBoxContainer.new()
    grid.add_theme_constant_override("separation", 2)
    column.add_child(grid)
    for key in ROWS:
        var row := Label.new()
        row.name = key
        row.add_theme_font_override("font", MONO_FONT)
        row.add_theme_font_size_override("font_size", 12)
        grid.add_child(row)
        _rows[key] = row

    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 8)
    column.add_child(actions)
    _upgrade = Button.new()
    _upgrade.custom_minimum_size = Vector2(0, 40)
    _upgrade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _upgrade.add_theme_font_override("font", BODY_FONT)
    _upgrade.add_theme_font_size_override("font_size", 13)
    _upgrade.pressed.connect(_on_upgrade)
    actions.add_child(_upgrade)
    _sleep = Button.new()
    _sleep.custom_minimum_size = Vector2(0, 40)
    _sleep.add_theme_font_override("font", BODY_FONT)
    _sleep.add_theme_font_size_override("font_size", 13)
    _sleep.pressed.connect(_on_sleep)
    actions.add_child(_sleep)


func _on_selected(_building_id: StringName, cell: Vector2i) -> void:
    _cell = cell
    _open = true
    _card.visible = true
    _refresh()


func _on_resources_changed(_snapshot: Dictionary) -> void:
    if _open:
        _refresh()


func _on_run_changed(_seed: int) -> void:
    _close()


func _on_loaded(_slot: int, success: bool) -> void:
    if not success:
        return
    _close()


func _close() -> void:
    _open = false
    _cell = Vector2i(-1, -1)
    if _card != null:
        _card.visible = false


func _refresh() -> void:
    var detail := GameState.get_building_detail(_cell)
    if detail.is_empty():
        _close()
        return

    var id: StringName = detail["building_id"]
    _title.text = tr("build_panel." + str(id))
    _subtitle.text = tr("inspect.level") % [detail["level"], detail["max_level"]]
    _setup.text = tr("build_panel.role." + str(id))

    _rows["output"].text = _output_line(detail)
    _rows["compute"].text = _compute_line(detail)
    _rows["upkeep"].text = tr("inspect.upkeep") % _money(float(detail["upkeep"]))
    var adjacency := float(detail["adjacency"])
    _rows["bonus"].text = (
        tr("inspect.bonus") % int(round(adjacency * 100.0))
        if adjacency > 0.0
        else tr("inspect.no_bonus")
    )
    _rows["bonus"].add_theme_color_override(
        "font_color", Color("#C6FF00") if adjacency > 0.0 else Color("#9AA4C0")
    )

    _title.add_theme_color_override(
        "font_color", Color("#9AA4C0") if bool(detail["sleeping"]) else Color("#F4F1EA")
    )
    if bool(detail["unlocked_level"]):
        _upgrade.text = tr("inspect.upgrade") % _money(float(detail["upgrade_cost"]))
    else:
        _upgrade.text = tr("inspect.max_level")
    _upgrade.disabled = not bool(detail["upgrade_allowed"])
    _sleep.text = tr("inspect.wake") if bool(detail["sleeping"]) else tr("inspect.sleep")


func _output_line(detail: Dictionary) -> String:
    var id: StringName = detail["building_id"]
    var amount := float(detail["output"])
    if bool(detail["burnout"]):
        return tr("inspect.burnout")
    if bool(detail["sleeping"]):
        return tr("inspect.asleep")
    var key := "inspect.output." + str(id)
    var text := tr(key)
    if text == key:
        return tr("inspect.output.none")
    if not text.contains("%"):
        return text
    var line := text % _number(amount)
    var ratio := float(detail.get("compute_ratio", 1.0))
    if id == &"desk" and ratio < 0.99:
        line += " " + (tr("inspect.limited") % int(round(ratio * 100.0)))
    return line


func _compute_line(detail: Dictionary) -> String:
    var used := float(detail["compute_use"])
    if used <= 0.0:
        return tr("inspect.compute_none")
    return tr("inspect.compute") % _number(used)


func _on_upgrade() -> void:
    var detail := GameState.get_building_detail(_cell)
    if detail.is_empty():
        return
    EventBus.building_upgrade_requested.emit(detail["building_id"], _cell)


func _on_sleep() -> void:
    var detail := GameState.get_building_detail(_cell)
    if detail.is_empty():
        return
    EventBus.building_sleep_requested.emit(detail["building_id"], _cell, not bool(detail["sleeping"]))


func _money(value: float) -> String:
    return tr("build_panel.cost") % _number(value)


## Nombre court, avec le separateur de la langue.
func _number(value: float) -> String:
    var text := "%.0f" % absf(value) if absf(value) >= 10.0 else "%.1f" % absf(value)
    if TranslationServer.get_locale().begins_with("fr"):
        text = text.replace(".", ",")
    return text

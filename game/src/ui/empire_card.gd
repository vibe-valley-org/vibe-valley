extends CanvasLayer
## Carte d'empire de fin de run.
##
## Le GDD veut un ecran qui resume la run et donne un code partageable. Pas de
## PNG genere ici : la carte s'affiche, et le code se copie pour comparer.

const BODY_FONT: Font = preload("res://assets/fonts/inter.ttf")
const MONO_FONT: Font = preload("res://assets/fonts/jetbrainsmono.ttf")
const ROWS := ["slopshare", "revenue", "agents", "act", "duration", "seed"]

var _veil: ColorRect
var _card: PanelContainer
var _title: Label
var _subtitle: Label
var _rows: Dictionary = {}
var _code: LineEdit
var _copy: Button
var _toast: Label


func _ready() -> void:
    layer = 8
    _build()
    EventBus.run_finished.connect(_on_run_finished)
    EventBus.new_run_started.connect(_on_new_run)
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
    _veil.color = Color("#0B1026E6")
    _veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _veil.mouse_filter = Control.MOUSE_FILTER_STOP
    root.add_child(_veil)

    _card = PanelContainer.new()
    _card.custom_minimum_size.x = 620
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
    column.add_theme_constant_override("separation", 10)
    _card.add_child(column)

    _title = Label.new()
    _title.add_theme_font_override("font", BODY_FONT)
    _title.add_theme_font_size_override("font_size", 30)
    column.add_child(_title)

    _subtitle = Label.new()
    _subtitle.add_theme_font_override("font", BODY_FONT)
    _subtitle.add_theme_font_size_override("font_size", 14)
    _subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _subtitle.custom_minimum_size.x = 560
    _subtitle.add_theme_color_override("font_color", Color("#9AA4C0"))
    column.add_child(_subtitle)

    for key in ROWS:
        var row := Label.new()
        row.name = key
        row.add_theme_font_override("font", MONO_FONT)
        row.add_theme_font_size_override("font_size", 14)
        column.add_child(row)
        _rows[key] = row

    var code_row := HBoxContainer.new()
    code_row.add_theme_constant_override("separation", 8)
    column.add_child(code_row)
    _code = LineEdit.new()
    _code.editable = false
    _code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _code.add_theme_font_override("font", MONO_FONT)
    _code.add_theme_font_size_override("font_size", 12)
    code_row.add_child(_code)
    _copy = Button.new()
    _copy.text = tr("empire.copy")
    _copy.pressed.connect(_copy_code)
    code_row.add_child(_copy)

    _toast = Label.new()
    _toast.add_theme_font_override("font", MONO_FONT)
    _toast.add_theme_font_size_override("font_size", 11)
    _toast.add_theme_color_override("font_color", Color("#C6FF00"))
    column.add_child(_toast)


func _on_run_finished(victory: bool, stats: Dictionary) -> void:
    _title.text = tr("empire.title.win") if victory else tr("empire.title.lose")
    _subtitle.text = tr("empire.subtitle.win") if victory else tr("empire.subtitle.lose")
    _rows["slopshare"].text = tr("empire.slopshare") % _number(float(stats.get("slopshare", 0.0)), 1)
    _rows["revenue"].text = tr("empire.revenue") % _money(float(stats.get("commercial_revenue", 0.0)))
    _rows["agents"].text = tr("empire.agents") % int(stats.get("agents", 0))
    _rows["act"].text = tr("empire.act") % int(stats.get("act", 1))
    _rows["duration"].text = tr("empire.duration") % _duration(float(stats.get("run_time_s", 0.0)))
    _rows["seed"].text = tr("empire.seed") % int(stats.get("seed", 0))
    _code.text = "VV-%d-%d-%d-%d" % [
        int(stats.get("seed", 0)),
        int(round(float(stats.get("slopshare", 0.0)))),
        int(round(float(stats.get("commercial_revenue", 0.0)))),
        int(stats.get("act", 1)),
    ]
    _toast.text = ""
    _veil.visible = true
    _card.visible = true


func _copy_code() -> void:
    DisplayServer.clipboard_set(_code.text)
    _toast.text = tr("empire.copied")


func _on_new_run(_seed: int) -> void:
    _hide()


func _hide() -> void:
    if _veil != null:
        _veil.visible = false
        _card.visible = false


func _number(value: float, digits: int) -> String:
    var text := ("%." + str(digits) + "f") % absf(value)
    return text.replace(".", ",") if TranslationServer.get_locale().begins_with("fr") else text


func _money(value: float) -> String:
    var text := "%d" % roundi(absf(value))
    var grouped := ""
    for index in text.length():
        if index > 0 and (text.length() - index) % 3 == 0:
            grouped += " "
        grouped += text[index]
    return grouped + " $"


func _duration(seconds: float) -> String:
    var total := int(round(seconds))
    return "%d:%02d" % [total / 60, total % 60]

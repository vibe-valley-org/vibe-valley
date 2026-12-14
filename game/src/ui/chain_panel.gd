extends CanvasLayer
## Traduit les chiffres du HUD en consequences lisibles.
##
## Le HUD donne des valeurs ; ce panneau dit ce qu'elles font. Il repond a la
## seule question qui compte apres dix secondes de jeu : qu'est-ce qui bloque
## ma chaine ? Aucun calcul d'economie ici, seulement la lecture du snapshot.

const BODY_FONT: Font = preload("res://assets/fonts/inter.ttf")
const MONO_FONT: Font = preload("res://assets/fonts/jetbrainsmono.ttf")
const OK_COLOR := Color("#C6FF00")
const WARNING_COLOR := Color("#FFC53D")
const BLOCKED_COLOR := Color("#FF6B6B")
const MUTED_COLOR := Color("#9AA4C0")
const ROWS := ["desk", "hub", "compute", "market"]

var _snapshot: Dictionary = {}
var _labels: Dictionary = {}
var _heading: Label
var _diagnosis: Label


func _ready() -> void:
    layer = 1
    _build()
    EventBus.resources_changed.connect(_on_resources_changed)
    _on_resources_changed(GameState.get_snapshot())


func _notification(what: int) -> void:
    if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
        _refresh()


func _build() -> void:
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.theme = preload("res://scenes/ui/demo_theme.tres")
    add_child(root)

    var card := PanelContainer.new()
    card.position = Vector2(24, 152)
    card.custom_minimum_size.x = 300
    card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#0B1026E6")
    style.border_color = Color("#2A3352")
    style.set_border_width_all(1)
    style.set_corner_radius_all(12)
    style.set_content_margin_all(12)
    card.add_theme_stylebox_override("panel", style)
    root.add_child(card)

    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 4)
    card.add_child(column)

    var heading := Label.new()
    heading.name = "Heading"
    heading.text = "chain.title"
    heading.add_theme_font_override("font", BODY_FONT)
    heading.add_theme_font_size_override("font_size", 12)
    heading.add_theme_color_override("font_color", MUTED_COLOR)
    column.add_child(heading)
    _heading = heading

    for key in ROWS:
        var row := Label.new()
        row.name = key
        row.add_theme_font_override("font", MONO_FONT)
        row.add_theme_font_size_override("font_size", 12)
        row.add_theme_color_override("font_color", Color("#D6DCF0"))
        column.add_child(row)
        _labels[key] = row

    _diagnosis = Label.new()
    _diagnosis.name = "Diagnosis"
    _diagnosis.custom_minimum_size.x = 276
    _diagnosis.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _diagnosis.add_theme_font_override("font", BODY_FONT)
    _diagnosis.add_theme_font_size_override("font_size", 13)
    column.add_child(_diagnosis)



func _on_resources_changed(snapshot: Dictionary) -> void:
    _snapshot = snapshot
    if is_node_ready():
        _refresh()


func _refresh() -> void:
    _heading.text = tr("chain.title")
    _labels["desk"].text = tr("chain.row.desk") % _rate(_value("slop_per_min"))
    _labels["hub"].text = tr("chain.row.hub") % _rate(_value("sold_per_min"))
    _labels["compute"].text = tr("chain.row.compute") % [
        _rate(_value("compute_per_min")),
        _rate(_value("compute_consumed_per_min")),
    ]
    _labels["market"].text = tr("chain.row.market") % _rate(_value("demand_per_min"))
    _labels["compute"].add_theme_color_override("font_color", _compute_color())

    var diagnosis := _diagnose()
    _diagnosis.text = diagnosis["text"]
    _diagnosis.add_theme_color_override("font_color", diagnosis["color"])


## Le goulot dominant, du plus bloquant au plus sain.
func _diagnose() -> Dictionary:
    var production := _value("slop_per_min")
    var sold := _value("sold_per_min")
    var waste := _value("waste_per_min")
    var demand := _value("demand_per_min")
    var supply := _value("compute_per_min")
    var need := _value("compute_consumed_per_min")
    var net := _value("revenue_per_min") - _value("upkeep_per_min")
    var buildings := GameState.get_buildings()

    if not _has_kind(buildings, &"desk"):
        return _blocked("chain.diag.no_desk")
    if not _has_kind(buildings, &"rack") and need > 0.0:
        return _blocked("chain.diag.no_rack")
    if not _has_kind(buildings, &"hub"):
        return _blocked("chain.diag.no_hub")
    if supply + 0.01 < need:
        var ratio := int(round(supply / need * 100.0))
        return {
            "text": tr("chain.diag.compute") % ratio,
            "color": WARNING_COLOR,
        }
    if production > 0.5 and waste > 0.5 and demand + 0.5 >= production:
        return {
            "text": tr("chain.diag.hub_cap") % _rate(waste),
            "color": WARNING_COLOR,
        }
    if production > 0.5 and sold + 0.5 < production:
        return {
            "text": tr("chain.diag.demand"),
            "color": WARNING_COLOR,
        }
    return {
        "text": tr("chain.diag.ok") % _signed(net),
        "color": OK_COLOR,
    }


func _blocked(key: String) -> Dictionary:
    return {"text": tr(key), "color": BLOCKED_COLOR}


func _has_kind(buildings: Array[BuildingInstance], kind: StringName) -> bool:
    for building in buildings:
        if building.id == kind:
            return true
    return false


func _compute_color() -> Color:
    var supply := _value("compute_per_min")
    var need := _value("compute_consumed_per_min")
    if need <= 0.0:
        return Color("#D6DCF0")
    return MUTED_COLOR if supply + 0.01 < need else Color("#D6DCF0")


func _value(key: String) -> float:
    return float(_snapshot.get(key, 0.0))


## Debit par minute, arrondi et groupe, sans dependre du HUD des ressources.
func _rate(amount: float) -> String:
    if absf(amount) >= 1e6:
        return "%.1fM" % (amount / 1e6)
    if absf(amount) >= 1e4:
        return "%.0fk" % (amount / 1e3)
    return _grouped(roundi(amount))


func _signed(amount: float) -> String:
    var prefix := "+" if amount >= 0.0 else "-"
    return prefix + _grouped(roundi(absf(amount))) + " $"


func _grouped(value: int) -> String:
    var text := str(abs(value))
    var grouped := ""
    for index in text.length():
        if index > 0 and (text.length() - index) % 3 == 0:
            grouped += " "
        grouped += text[index]
    return ("-" if value < 0 else "") + grouped

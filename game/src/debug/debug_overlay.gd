extends CanvasLayer
## Overlay de debug R2 : taux, multiplicateurs et ressources.
##
## Échantillon fixe pour vérifier les formules avant le placement libre.
## F3 affiche ou masque le panneau.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")

var _economy := Economy.new(PROFILE, LIBRARY)
var _labels: Dictionary = {}


func _ready() -> void:
    _build_ui()
    EventBus.resources_changed.connect(_on_resources_changed)
    _refresh(GameState.get_snapshot())


func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
        visible = not visible
        get_viewport().set_input_as_handled()


func _build_ui() -> void:
    var panel := PanelContainer.new()
    panel.name = "Panel"
    panel.anchor_left = 0.0
    panel.anchor_top = 1.0
    panel.anchor_right = 0.0
    panel.anchor_bottom = 1.0
    panel.offset_left = 16.0
    panel.offset_top = -460.0
    panel.offset_right = 476.0
    panel.offset_bottom = -72.0
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

    var style := StyleBoxFlat.new()
    style.bg_color = Color("#0B1026E8")
    style.border_color = Color("#7C4DFF")
    style.set_border_width_all(1)
    style.set_corner_radius_all(12)
    panel.add_theme_stylebox_override("panel", style)
    add_child(panel)

    var margin := MarginContainer.new()
    margin.add_theme_constant_override("margin_left", 16)
    margin.add_theme_constant_override("margin_right", 16)
    margin.add_theme_constant_override("margin_top", 12)
    margin.add_theme_constant_override("margin_bottom", 12)
    margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_child(margin)

    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 2)
    box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    margin.add_child(box)

    var title := Label.new()
    title.text = "DEBUG · TAUX ET MULTIPLICATEURS"
    title.add_theme_font_size_override("font_size", 16)
    title.add_theme_color_override("font_color", Color("#C6FF00"))
    title.mouse_filter = Control.MOUSE_FILTER_IGNORE
    box.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "Taux réels de la run. F3 pour masquer."
    subtitle.add_theme_font_size_override("font_size", 11)
    subtitle.add_theme_color_override("font_color", Color("#9CA3AF"))
    subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
    box.add_child(subtitle)

    for key in [
        "tick", "act", "cash", "compute_supply", "compute_demand", "compute_ratio",
        "production", "demand", "sold", "waste", "quality", "price", "revenue",
        "upkeep", "net", "hype", "reputation", "slopshare", "volume", "synergy",
    ]:
        box.add_child(_make_row(key))


func _make_row(key: String) -> HBoxContainer:
    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE

    var name_label := Label.new()
    name_label.text = _label_for(key)
    name_label.custom_minimum_size = Vector2(190, 0)
    name_label.add_theme_font_size_override("font_size", 12)
    name_label.add_theme_color_override("font_color", Color("#9CA3AF"))
    name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(name_label)

    var value_label := Label.new()
    value_label.text = "..."
    value_label.add_theme_font_size_override("font_size", 13)
    value_label.add_theme_color_override("font_color", Color("#F4F1EA"))
    value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(value_label)
    _labels[key] = value_label
    return row


func _label_for(key: String) -> String:
    return {
        "tick": "Tick",
        "act": "Acte",
        "cash": "Argent",
        "compute_supply": "Compute fourni /min",
        "compute_demand": "Compute besoin /min",
        "compute_ratio": "Ratio compute",
        "production": "Production slop /min",
        "demand": "Demande /min",
        "sold": "Ventes /min",
        "waste": "Perte /min",
        "quality": "Qualité",
        "price": "Prix unitaire",
        "revenue": "Recettes /min",
        "upkeep": "Charges /min",
        "net": "Net /min",
        "hype": "Hype",
        "reputation": "Réputation",
        "slopshare": "Slopshare",
        "volume": "Multiplicateur volume",
        "synergy": "Synergie bureau (2 voisins)",
    }.get(key, key)


func _refresh(snapshot: Dictionary) -> void:
    var meter := int(snapshot.get("slop_meter", 50))
    var hype := float(snapshot.get("hype", 0.0))
    var reputation := float(snapshot.get("reputation", 60.0))
    var supply := float(snapshot.get("compute_per_min", 0.0))
    var compute_demand := float(snapshot.get("compute_consumed_per_min", 0.0))
    var ratio := 1.0 if compute_demand <= 0.0 else minf(1.0, supply / compute_demand)
    var production := float(snapshot.get("slop_per_min", 0.0))
    var demand := float(snapshot.get("demand_per_min", 0.0))
    var sold := float(snapshot.get("sold_per_min", 0.0))
    var waste := float(snapshot.get("waste_per_min", 0.0))
    var price := float(snapshot.get("price_per_unit", 0.0))
    var revenue := float(snapshot.get("revenue_per_min", 0.0))
    var upkeep := float(snapshot.get("upkeep_per_min", 0.0))
    var net := float(snapshot.get("cash_per_min", 0.0))
    var quality_value := _quality_from_price(price)
    var synergy := _economy.capped_synergy_bonus(2, LIBRARY.get_by_id(&"desk").synergy_bonus)

    _set_label("tick", str(snapshot.get("tick", 0)))
    _set_label("act", str(snapshot.get("act", 1)))
    _set_label("cash", _money(float(snapshot.get("cash", 0.0))))
    _set_label("compute_supply", _rate(supply, "UC/min"))
    _set_label("compute_demand", _rate(compute_demand, "UC/min"))
    _set_label("compute_ratio", "%.2f" % ratio)
    _set_label("production", _rate(production, "slop/min"))
    _set_label("demand", _rate(demand, "slop/min"))
    _set_label("sold", _rate(sold, "slop/min"))
    _set_label("waste", _rate(waste, "slop/min"))
    _set_label("quality", "%.1f" % quality_value)
    _set_label("price", _money(price))
    _set_label("revenue", _rate(revenue, "$/min"))
    _set_label("upkeep", _rate(upkeep, "$/min"))
    _set_label("net", _rate(net, "$/min"))
    _set_label("hype", "%.1f" % hype)
    _set_label("reputation", "%.1f" % reputation)
    _set_label("slopshare", "%.1f %%" % float(snapshot.get("slopshare", 0.0)))
    _set_label("volume", "×%.2f" % _economy.volume_multiplier(meter))
    _set_label("synergy", "+%.0f %%" % (synergy * 100.0))


func _quality_from_price(price: float) -> float:
    if price <= 0.0 or PROFILE.price_base <= 0.0:
        return 0.0
    return (price / PROFILE.price_base - PROFILE.price_quality_intercept) * PROFILE.price_quality_divisor


func _set_label(key: String, value: String) -> void:
    if _labels.has(key):
        _labels[key].text = value


func _rate(value: float, unit: String) -> String:
    return "%.1f %s" % [value, unit]


func _money(value: float) -> String:
    return "%.2f $" % value


func _on_resources_changed(snapshot: Dictionary) -> void:
    _refresh(snapshot)

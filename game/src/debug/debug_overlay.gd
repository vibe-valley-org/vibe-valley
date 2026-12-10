extends CanvasLayer
## Overlay de debug R2 : taux, multiplicateurs et ressources.
##
## Échantillon fixe pour vérifier les formules avant le placement libre.
## F3 affiche ou masque le panneau.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")

const SAMPLE_DESKS := 3
const SAMPLE_RACKS := 1
const SAMPLE_HUBS := 1
const SAMPLE_STUDIOS := 1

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
    subtitle.text = "Échantillon : 3 bureaux, 1 rack, 1 hub, 1 studio. F3 pour masquer."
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
        "synergy": "Synergie bureau (2 max)",
    }.get(key, key)


func _refresh(snapshot: Dictionary) -> void:
    var meter := int(snapshot.get("slop_meter", 50))
    var act := int(snapshot.get("act", 1))
    var hype := float(snapshot.get("hype", 0.0))
    var reputation := float(snapshot.get("reputation", 60.0))

    var desks := _make_buildings(&"desk", SAMPLE_DESKS)
    var racks := _make_buildings(&"rack", SAMPLE_RACKS)
    var studios := _make_buildings(&"studio", SAMPLE_STUDIOS)
    var supply := _economy.compute_supply_per_min(racks)
    var compute_demand := _economy.compute_demand_per_min(desks, studios)
    var ratio := _economy.compute_ratio(supply, compute_demand)
    var production := _economy.production_per_min(desks, ratio, meter)
    var demand := _economy.demand_per_min(act, hype, reputation)
    var hub_capacity := LIBRARY.get_by_id(&"hub").base_production * SAMPLE_HUBS
    var sold := _economy.sales_per_min(production, hub_capacity, demand)
    var waste := _economy.waste_per_min(production, sold)
    var quality_value := _economy.quality(meter, SAMPLE_STUDIOS, ratio)
    var price := _economy.price_per_unit(quality_value)
    var revenue := _economy.revenue_per_min(sold, price)
    var upkeep := _economy.upkeep_per_min(_sample_buildings())
    var net := _economy.net_per_min(revenue, upkeep)
    var synergy := _economy.capped_synergy_bonus(SAMPLE_DESKS - 1, LIBRARY.get_by_id(&"desk").synergy_bonus)

    _set_label("tick", str(snapshot.get("tick", 0)))
    _set_label("act", str(act))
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


func _sample_buildings() -> Array[Dictionary]:
    return [
        { "id": &"desk", "level": 1 },
        { "id": &"desk", "level": 1 },
        { "id": &"desk", "level": 1 },
        { "id": &"rack", "level": 1 },
        { "id": &"hub", "level": 1 },
        { "id": &"studio", "level": 1 },
    ]


func _make_buildings(id: StringName, count: int) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for i in range(count):
        result.append({ "id": id, "level": 1 })
    return result


func _set_label(key: String, value: String) -> void:
    if _labels.has(key):
        _labels[key].text = value


func _rate(value: float, unit: String) -> String:
    return "%.1f %s" % [value, unit]


func _money(value: float) -> String:
    return "%.2f $" % value


func _on_resources_changed(snapshot: Dictionary) -> void:
    _refresh(snapshot)

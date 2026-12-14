extends CanvasLayer
## Vue des ressources : consomme un snapshot sans calculer l'économie.

const KEYS := ["cash", "compute", "hype", "reputation", "slopshare"]
const NODES := ["Cash", "Compute", "Hype", "Reputation", "Slopshare"]
var _snapshot: Dictionary = {}
var _source: Object
@onready var _row: HBoxContainer = $TopBar/Margin/Resources


func _ready() -> void:
    bind_resources(get_node_or_null("/root/EventBus"))
    _refresh()


func bind_resources(source: Object) -> bool:
    if source == null or not source.has_signal(&"resources_changed"):
        return false
    if source == _source:
        return true
    _disconnect_source()
    _snapshot.clear()
    _source = source
    _source.connect(&"resources_changed", update_resources)
    if is_node_ready():
        _refresh()
    return true


func update_resources(snapshot: Dictionary) -> void:
    for key in KEYS + ["compute_consumed_per_min"]:
        var value: Variant = snapshot.get(key)
        if (value is float or value is int) and is_finite(float(value)):
            _snapshot[key] = float(value)
    if is_node_ready():
        _refresh()


func _notification(what: int) -> void:
    if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
        _refresh()


func _exit_tree() -> void:
    _disconnect_source()


func _disconnect_source() -> void:
    if is_instance_valid(_source) and _source.is_connected(&"resources_changed", update_resources):
        _source.disconnect(&"resources_changed", update_resources)
    _source = null


func _refresh() -> void:
    for index in KEYS.size():
        var key: String = KEYS[index]
        var card := _row.get_node_or_null(NODES[index])
        if card == null:
            push_error("resource_hud: carte %s introuvable" % NODES[index])
            continue
        card.set_content(tr("ui.hud." + key), _value(key), tr("ui.hud." + key + "_hint"), _alert(key))


## Une alerte ne se calcule que sur une valeur réellement reçue.
func _alert(key: String) -> bool:
    if not _snapshot.has(key):
        return false
    if key == "cash":
        return _snapshot[key] < 0.0
    if key == "compute" and _snapshot.has("compute_consumed_per_min"):
        return _snapshot[key] < _snapshot["compute_consumed_per_min"]
    return false


func _value(key: String) -> String:
    if not _snapshot.has(key):
        return tr("ui.hud.pending")
    var amount := _number(_snapshot[key], 2 if key == "cash" else 1)
    match key:
        "cash":
            if _snapshot[key] < 0 and not TranslationServer.get_locale().begins_with("fr"):
                return "-" + (tr("ui.hud.cash_value") % _number(absf(_snapshot[key]), 2))
            return tr("ui.hud.cash_value") % amount
        "compute":
            if _snapshot.has("compute_consumed_per_min"):
                return tr("ui.hud.compute_pair") % [amount, _number(_snapshot["compute_consumed_per_min"], 1)]
            return tr("ui.hud.compute_value") % amount
        "slopshare":
            return tr("ui.hud.percent_value") % amount
        _:
            return tr("ui.hud.points_value") % amount


## Une seule échelle, la plus grande applicable : jamais de suffixe empilé.
## Au-delà du milliard il n'existe pas de suffixe court dans le CSV, donc les
## très grandes valeurs gardent tous leurs chiffres, groupés selon la locale.
func _number(value: float, decimals: int) -> String:
    var magnitude := absf(value)
    if magnitude >= 1e15:
        return _grouped(value, decimals)
    if magnitude >= 1e9:
        return _grouped(value / 1e9, decimals) + tr("ui.hud.billion")
    if magnitude >= 1e6:
        return _grouped(value / 1e6, decimals) + tr("ui.hud.million")
    if magnitude >= 1e4: # quatre chiffres restent lisibles sans suffixe
        return _grouped(value / 1e3, decimals) + tr("ui.hud.thousand")
    return _grouped(value, decimals)


func _grouped(value: float, decimals: int) -> String:
    var french := TranslationServer.get_locale().begins_with("fr")
    var parts := (("%." + str(decimals) + "f") % absf(value)).split(".")
    var integer: String = parts[0]
    var grouped := ""
    for index in integer.length():
        if index > 0 and (integer.length() - index) % 3 == 0:
            grouped += " " if french else ","
        grouped += integer[index]
    if decimals > 0 and parts.size() > 1:
        grouped += ("," if french else ".") + parts[1]
    return ("-" if value < 0.0 else "") + grouped

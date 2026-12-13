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
        var card := _row.get_node(NODES[index])
        var alert: bool = key == "cash" and _snapshot.get(key, 0.0) < 0.0
        if key == "compute" and _snapshot.has("compute_consumed_per_min"):
            alert = _snapshot.get(key, 0.0) < _snapshot["compute_consumed_per_min"]
        card.set_content(tr("ui.hud." + key), _value(key), tr("ui.hud." + key + "_hint"), alert)


func _value(key: String) -> String:
    if not _snapshot.has(key):
        return tr("ui.hud.pending")
    var formatted := NumberFormat.amount(_snapshot[key], 2 if key == "cash" else 1)
    match key:
        "cash":
            return NumberFormat.money(_snapshot[key])
        "compute":
            if _snapshot.has("compute_consumed_per_min"):
                var consumed := NumberFormat.amount(_snapshot["compute_consumed_per_min"], 1)
                return tr("ui.hud.compute_pair") % [formatted, consumed]
            return tr("ui.hud.compute_value") % formatted
        "slopshare":
            return tr("ui.hud.percent_value") % formatted
        _:
            return tr("ui.hud.points_value") % formatted

extends Node
## Test headless des vagues d'agents : une vague par versement, une arrivee groupee.
##
## Lance par tests/run_all.sh via tests/run_node_test.gd, pour disposer des
## autoloads (EventBus, GameState) au chargement du script.

const PRICE := 8.0

var _failures := 0
var _gains: Array[int] = []


func _ready() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    add_child(main)
    var flow: Node3D = main.get_node_or_null(^"SlopFlow")
    _check(flow != null, "noeud SlopFlow absent de main.tscn")
    if flow != null:
        _test_without_hub(flow)
        _test_wave(flow)

    if _failures > 0:
        push_error("test_slop_flow: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return
    print("test_slop_flow: vagues OK")
    get_tree().quit(0)


func _snapshot(serial: int, amount: float) -> Dictionary:
    return {
        "speed": 1.0,
        "sold_per_min": 600.0,
        "price_per_unit": PRICE,
        "wave_serial": serial,
        "wave_amount": amount,
    }


func _test_without_hub(flow: Node3D) -> void:
    EventBus.placement_confirmed.emit(&"desk", Vector2i(2, 2))
    flow._on_resources_changed(_snapshot(0, 0.0))
    flow._on_resources_changed(_snapshot(1, 120.0))
    for index in 10:
        flow._process(0.2)
    _check(flow.get_agent_count() == 0, "des agents circulent sans hub")
    _check(flow.get_wave_count() == 0, "une vague part sans hub")


func _test_wave(flow: Node3D) -> void:
    EventBus.placement_confirmed.emit(&"hub", Vector2i(8, 2))
    EventBus.slop_sold.connect(_on_slop_sold)
    flow._on_resources_changed(_snapshot(1, 0.0))
    flow._refresh_targets()

    flow._on_resources_changed(_snapshot(2, 96.0))
    for index in 10:
        flow._process(0.1)
    _check(flow.get_agent_count() > 1, "une vague lance plusieurs agents")
    _check(flow.get_wave_count() == 1, "la vague est suivie")

    var guard := 0
    while flow.get_agent_count() > 0 and guard < 400:
        flow._process(0.1)
        guard += 1
    _check(flow.get_agent_count() == 0, "les agents terminent leur trajet")
    _check(_gains.size() == 1, "un seul paiement par vague")
    if _gains.size() == 1:
        _check(_gains[0] == 96, "le paiement vaut le montant de la vague")
    _check(_has_gain_label(flow), "aucun montant flottant a l'arrivee")

    flow._on_resources_changed(_snapshot(2, 96.0))
    for index in 10:
        flow._process(0.1)
    _check(flow.get_agent_count() == 0, "un versement deja joue ne rejoue pas")


func _has_gain_label(flow: Node3D) -> bool:
    for child in flow._agents_root.get_children():
        if child is Label3D and (child as Label3D).text.begins_with("+"):
            return true
    return false


func _on_slop_sold(revenue: int) -> void:
    _gains.append(revenue)


func _check(condition: bool, message: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("test_slop_flow: %s" % message)

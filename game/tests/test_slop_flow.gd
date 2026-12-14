extends Node
## Test headless du flux d'agents : apparition, trajet et recette a l'arrivee.
##
## Lance par tests/run_all.sh via tests/run_node_test.gd, pour disposer des
## autoloads (EventBus, GameState) au chargement du script.

const SNAPSHOT := {
    "speed": 1.0,
    "sold_per_min": 600.0,
    "price_per_unit": 8.0,
}

var _failures := 0
var _gains: Array[int] = []


func _ready() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    add_child(main)
    var flow: Node3D = main.get_node_or_null(^"SlopFlow")
    _check(flow != null, "noeud SlopFlow absent de main.tscn")
    if flow != null:
        _test_without_hub(flow)
        _test_with_buildings(flow)

    if _failures > 0:
        push_error("test_slop_flow: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return
    print("test_slop_flow: flux OK")
    get_tree().quit(0)


func _test_without_hub(flow: Node3D) -> void:
    EventBus.placement_confirmed.emit(&"desk", Vector2i(2, 2))
    flow._on_resources_changed(SNAPSHOT)
    flow._refresh_targets()
    for index in 10:
        flow._process(0.2)
    _check(flow.get_agent_count() == 0, "des agents circulent sans hub")


func _test_with_buildings(flow: Node3D) -> void:
    EventBus.placement_confirmed.emit(&"hub", Vector2i(8, 2))
    EventBus.slop_sold.connect(_on_slop_sold)
    flow._on_resources_changed(SNAPSHOT)
    flow._refresh_targets()
    for index in 10:
        flow._process(0.2)
    _check(flow.get_agent_count() > 0, "aucun agent entre le bureau et le hub")

    flow._on_resources_changed({"speed": 1.0, "sold_per_min": 0.0, "price_per_unit": 8.0})
    var guard := 0
    while flow.get_agent_count() > 0 and guard < 400:
        flow._process(0.1)
        guard += 1
    _check(flow.get_agent_count() == 0, "les agents ne disparaissent jamais")
    _check(not _gains.is_empty(), "aucune vente emise a l'arrivee")
    if not _gains.is_empty():
        _check(_gains[0] > 0, "montant de vente nul")
    _check(_has_gain_label(flow), "aucun montant flottant a l'arrivee")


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

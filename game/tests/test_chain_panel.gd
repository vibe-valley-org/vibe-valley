extends Node
## Test headless du panneau de chaine : chaque goulot doit etre nomme.

var _failures := 0
var _panel: Node


func _ready() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    add_child(main)
    _panel = main.get_node_or_null(^"ChainPanel")
    _check(_panel != null, "noeud ChainPanel absent de main.tscn")
    if _panel != null:
        _test_scenarios()

    if _failures > 0:
        push_error("test_chain_panel: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return
    print("test_chain_panel: diagnostic OK")
    get_tree().quit(0)


func _test_scenarios() -> void:
    _expect(
        _diagnose({}),
        "chain.diag.no_desk",
        "sans bureau, le panneau nomme le bureau manquant"
    )

    EventBus.placement_confirmed.emit(&"desk", Vector2i(2, 2))
    EventBus.placement_confirmed.emit(&"rack", Vector2i(5, 2))
    _expect(
        _diagnose({"compute_per_min": 20.0, "compute_consumed_per_min": 4.0}),
        "chain.diag.no_hub",
        "sans hub, le panneau nomme le hub manquant"
    )

    EventBus.placement_confirmed.emit(&"hub", Vector2i(8, 2))
    _expect(
        _diagnose({"compute_per_min": 2.0, "compute_consumed_per_min": 8.0}),
        "chain.diag.compute",
        "une penurie de compute est signalee"
    )
    _expect(
        _diagnose(
            {
                "compute_per_min": 20.0,
                "compute_consumed_per_min": 8.0,
                "slop_per_min": 180.0,
                "sold_per_min": 100.0,
                "waste_per_min": 80.0,
                "demand_per_min": 400.0,
            }
        ),
        "chain.diag.hub_cap",
        "un hub sature est signale"
    )
    _expect(
        _diagnose(
            {
                "compute_per_min": 20.0,
                "compute_consumed_per_min": 8.0,
                "slop_per_min": 180.0,
                "sold_per_min": 60.0,
                "waste_per_min": 120.0,
                "demand_per_min": 60.0,
            }
        ),
        "chain.diag.demand",
        "un marche trop faible est signale"
    )
    _expect(
        _diagnose(
            {
                "compute_per_min": 20.0,
                "compute_consumed_per_min": 8.0,
                "slop_per_min": 100.0,
                "sold_per_min": 100.0,
                "waste_per_min": 0.0,
                "demand_per_min": 400.0,
                "revenue_per_min": 1000.0,
                "upkeep_per_min": 60.0,
            }
        ),
        "chain.diag.ok",
        "une chaine saine est annoncee"
    )


## Textes attendus : la cle traduite, prefixe commun des messages de diagnostic.
func _diagnose(values: Dictionary) -> String:
    var snapshot := {}
    for key in values:
        snapshot[key] = values[key]
    _panel._on_resources_changed(snapshot)
    return String(_panel._diagnosis.text)


func _expect(actual: String, key: String, message: String) -> void:
    var expected := TranslationServer.translate(key)
    if key == "chain.diag.compute" or key == "chain.diag.hub_cap":
        var prefix := expected.split("%")[0]
        _check(actual.begins_with(prefix), message + " (obtenu : " + actual + ")")
        return
    if key == "chain.diag.ok":
        var prefix_ok := expected.split("%")[0]
        _check(actual.begins_with(prefix_ok), message + " (obtenu : " + actual + ")")
        return
    _check(actual == expected, message + " (obtenu : " + actual + ")")


func _check(condition: bool, message: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("test_chain_panel: " + message)

extends Node
## Test headless de l'acte 3, de l'IPO et des défaites douces.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")

var _failures := 0
var _last_reason: StringName = &""
var _finished_count := 0
var _last_victory := false
var _last_stats: Dictionary = {}


func _ready() -> void:
    var timer := GameState.get_node_or_null("TickTimer") as Timer
    if timer != null:
        timer.stop()

    EventBus.placement_rejected.connect(_on_rejected)
    EventBus.run_finished.connect(_on_run_finished)

    _test_act3_and_caps()
    _test_ipo_victory()
    _test_bankruptcy()
    _test_shutdown()

    if _failures > 0:
        push_error("test_progression_act3: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return
    print("test_progression_act3: progression OK")
    get_tree().quit(0)


func _test_act3_and_caps() -> void:
    _load_state(2, 100000.0, 40.0, PROFILE.act3_revenue, 0.0)
    _last_reason = &""
    EventBus.placement_confirmed.emit(&"campus", Vector2i(0, 0))
    _expect(_last_reason == &"", "campus accepté")
    _expect(GameState.get_buildings().size() == 1, "campus construit")

    GameState._on_tick()
    _expect(GameState.get_snapshot().act == 3, "acte 3 avec campus")


func _test_ipo_victory() -> void:
    _finished_count = 0
    _last_victory = false
    _last_stats.clear()
    _load_state(3, 1000.0, 10.0, PROFILE.act3_revenue, 50.0)

    GameState._on_tick()
    _expect(_finished_count == 1, "run_finished victoire")
    _expect(_last_victory, "victoire true")
    _expect(int(_last_stats.get("act", 0)) == 3, "stats acte 3")
    _expect(is_equal_approx(float(_last_stats.get("slopshare", 0.0)), 50.0), "stats slopshare")

    var tick_after: int = int(GameState.get_snapshot().tick)
    var cash_after := float(GameState.get_snapshot().cash)
    var reputation_after := float(GameState.get_snapshot().reputation)

    GameState.set_speed(4.0)
    GameState._on_tick()
    _expect(GameState.get_snapshot().tick == tick_after, "tick figé après l'IPO")
    _expect(is_equal_approx(float(GameState.get_snapshot().cash), cash_after), "cash figé après l'IPO")
    _expect(
        is_equal_approx(float(GameState.get_snapshot().reputation), reputation_after),
        "réputation figée après l'IPO"
    )
    _expect(_finished_count == 1, "pas de deuxième run_finished")
    _expect(not GameState.get_snapshot().finished, "victoire sans défaite")

    _last_reason = &""
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))
    _expect(_last_reason == &"locked", "placement refusé après l'IPO")
    _expect(GameState.get_buildings().is_empty(), "aucun bâtiment après l'IPO")


func _test_bankruptcy() -> void:
    _finished_count = 0
    _last_victory = true
    _load_state(1, -1.0, 60.0, 0.0, 0.0)

    for i in range(599):
        GameState._on_tick()

    _expect(not GameState.get_snapshot().finished, "faillite pas avant 600 ticks")
    _expect(_finished_count == 0, "pas de run_finished à 599 ticks")
    GameState._on_tick()

    _expect(_finished_count == 1, "run_finished faillite")
    _expect(not _last_victory, "faillite false")
    _expect(GameState.get_snapshot().finished, "faillite terminée")

    var tick_after: int = int(GameState.get_snapshot().tick)
    GameState._on_tick()
    _expect(GameState.get_snapshot().tick == tick_after, "tick arrêté après faillite")

    var meter_before: int = int(GameState.get_snapshot().slop_meter)
    var meter_new := 90 if meter_before != 90 else 10
    GameState.set_slop_meter(meter_new)
    _expect(GameState.get_snapshot().slop_meter == meter_before, "slop meter bloqué après faillite")


func _test_shutdown() -> void:
    _finished_count = 0
    _last_victory = true
    _load_state(1, 1000.0, 0.0, 0.0, 0.0)

    for i in range(1199):
        GameState._on_tick()

    _expect(not GameState.get_snapshot().finished, "shutdown pas avant 1200 ticks")
    _expect(_finished_count == 0, "pas de run_finished à 1199 ticks")
    GameState._on_tick()

    _expect(_finished_count == 1, "run_finished shutdown")
    _expect(not _last_victory, "shutdown false")
    _expect(GameState.get_snapshot().finished, "shutdown terminé")


func _load_state(act: int, cash: float, reputation: float, revenue: float, share: float) -> void:
    var data := GameState.get_save_data()
    data["act"] = act
    data["cash"] = cash
    data["reputation"] = reputation
    data["commercial_revenue"] = revenue
    data["slopshare"] = share
    data["speed"] = 1.0
    data["victory"] = false
    data["finished"] = false
    data["cash_negative_ticks"] = 0
    data["zero_reputation_ticks"] = 0
    _expect(GameState.load_save_data(data), "chargement état")


func _on_rejected(reason: StringName) -> void:
    _last_reason = reason


func _on_run_finished(victory: bool, stats: Dictionary) -> void:
    _finished_count += 1
    _last_victory = victory
    _last_stats = stats.duplicate(true)


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_progression_act3: %s" % label)

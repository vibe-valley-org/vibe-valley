extends SceneTree
## Test headless du tick de simulation et de l'absence de dérive.

const TICKS := 600
const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")

var _failures := 0


func _initialize() -> void:
    var config := SimConfig.new()
    config.start_cash = 1800.0
    config.start_reputation = 60.0
    config.start_hype = 0.0
    config.start_slop_meter = 50
    config.run_seed = 42

    var sim := SimState.new()
    sim.apply_config(config)
    var economy := Economy.new(PROFILE, LIBRARY)

    _expect(sim.tick == 0, "tick initial")
    _expect(is_equal_approx(sim.cash, 1800.0), "cash initial")
    _expect(is_equal_approx(sim.reputation, 60.0), "réputation initiale")
    _expect(sim.slop_meter == 50, "slop meter initial")
    _expect(sim.run_seed == 42, "seed initial")

    for i in range(TICKS):
        sim.advance_tick(economy)

    _expect(sim.tick == TICKS, "600 ticks")
    _expect(is_equal_approx(sim.run_time_s, 60.0), "60 secondes simulées")
    _expect(is_equal_approx(sim.cash, 1800.0), "cash stable")
    _expect(is_equal_approx(sim.compute, 0.0), "compute stable")
    _expect(is_equal_approx(sim.hype, 0.0), "hype stable")
    _expect(is_equal_approx(sim.reputation, 60.0), "réputation stable")
    _expect(is_equal_approx(sim.slopshare, 0.0), "slopshare stable")

    var snapshot := sim.get_snapshot()
    _expect(snapshot.seed == 42, "snapshot.seed")
    for key in [
        "tick", "act", "cash", "commercial_revenue", "compute", "hype", "reputation", "slopshare",
        "cash_per_min", "compute_per_min", "compute_consumed_per_min",
        "slop_per_min", "demand_per_min", "sold_per_min", "waste_per_min",
        "price_per_unit", "revenue_per_min", "upkeep_per_min", "quality", "slop_meter",
        "speed", "seed", "run_time_s", "victory", "finished",
        "compute_ratio", "synergy_bonus",
    ]:
        _expect(snapshot.has(key), "snapshot.%s" % key)

    _test_commercial_revenue_fallback()
    _test_zero_fail_limits()
    _test_event_modifiers()
    _test_revenue_window()
    _test_pr_reputation()
    _test_pr_level_gain()
    _test_snapshot_debug_keys()

    if _failures > 0:
        push_error("test_sim_state: %d erreur(s)" % _failures)
        quit(1)
        return

    print("test_sim_state: 600 ticks OK")
    quit(0)


func _test_commercial_revenue_fallback() -> void:
    var source := SimState.new()
    source.apply_config(SimConfig.new())
    var data := source.to_save_data()
    data.erase("commercial_revenue")

    var loaded := SimState.new()
    _expect(loaded.from_save_data(data), "sauvegarde sans commercial_revenue acceptée")
    _expect(is_equal_approx(loaded.commercial_revenue, 0.0), "repli commercial_revenue à zéro")

    data["commercial_revenue"] = -1.0
    _expect(not loaded.from_save_data(data), "commercial_revenue négatif refusé")


func _test_zero_fail_limits() -> void:
    # Une limite arrondie à zéro ne doit jamais terminer la run, même quand les
    # deux compteurs de défaite s'incrémentent à chaque tick.
    var zero_profile: EconomyProfile = PROFILE.duplicate()
    zero_profile.fail_negative_cash_seconds = 0.05
    zero_profile.fail_zero_reputation_seconds = 0.05
    var zero_config := SimConfig.new()
    zero_config.start_cash = -10.0
    zero_config.start_reputation = 0.0
    var zero_sim := SimState.new()
    zero_sim.apply_config(zero_config)
    var zero_economy := Economy.new(zero_profile, LIBRARY)
    for i in range(10):
        zero_sim.advance_tick(zero_economy)
    _expect(not zero_sim.finished, "limite de défaite nulle ignorée")
    _expect(zero_sim.cash_negative_ticks == 10, "dix ticks de cash négatif comptés")
    _expect(zero_sim.zero_reputation_ticks == 10, "dix ticks de réputation nulle comptés")
    _expect(is_equal_approx(zero_sim.cash, -10.0), "cash négatif conservé")

    # Une limite de 1,0 s vaut dix ticks : la défaite tombe au dixième.
    var active_profile: EconomyProfile = PROFILE.duplicate()
    active_profile.fail_negative_cash_seconds = 1.0
    active_profile.fail_zero_reputation_seconds = 1.0
    var active_config := SimConfig.new()
    active_config.start_cash = -10.0
    active_config.start_reputation = 100.0
    var active_sim := SimState.new()
    active_sim.apply_config(active_config)
    var active_economy := Economy.new(active_profile, LIBRARY)
    for i in range(9):
        active_sim.advance_tick(active_economy)
    _expect(not active_sim.finished, "défaite pas encore déclenchée au neuvième tick")
    active_sim.advance_tick(active_economy)
    _expect(active_sim.finished, "défaite déclenchée au dixième tick")


func _test_event_modifiers() -> void:
    var economy := Economy.new(PROFILE, LIBRARY)
    var base := _sim_with_buildings()
    base.advance_tick(economy)

    var production := _sim_with_buildings()
    production.advance_tick(economy, {"production": 0.5})
    _expect(is_equal_approx(production.slop_per_min, base.slop_per_min * 0.5), "modificateur production appliqué")

    var compute := _sim_with_buildings()
    compute.advance_tick(economy, {"compute": 0.5})
    _expect(is_equal_approx(compute.compute_per_min, base.compute_per_min * 0.5), "modificateur compute appliqué")

    var demand := _sim_with_buildings()
    demand.advance_tick(economy, {"demand": 0.5})
    _expect(is_equal_approx(demand.demand_per_min, base.demand_per_min * 0.5), "modificateur demande appliqué")

    var quality := _sim_with_buildings()
    quality.advance_tick(economy, {"quality": 10.0})
    _expect(is_equal_approx(quality.quality, minf(100.0, base.quality + 10.0)), "bonus qualité appliqué")


func _test_revenue_window() -> void:
    var sim := _sim_with_buildings()
    var economy := Economy.new(PROFILE, LIBRARY)
    sim.advance_tick(economy)
    var first_tick := sim.commercial_revenue
    _expect(first_tick > 0.0, "recettes commerciales présentes")
    for i in range(599):
        sim.advance_tick(economy)

    _expect(absf(sim.commercial_revenue_60s - sim.commercial_revenue) < 0.01, "fenêtre de 60 s complète")
    sim.advance_tick(economy)
    var expected := sim.commercial_revenue - first_tick
    _expect(absf(sim.commercial_revenue_60s - expected) < 0.01, "première recette sortie après 60 s")

    var window_before := sim.commercial_revenue_60s
    sim.cash += 1000.0
    _expect(is_equal_approx(sim.commercial_revenue_60s, window_before), "subvention hors recettes commerciales")


func _test_pr_reputation() -> void:
    var economy := Economy.new(PROFILE, LIBRARY)
    var sim := SimState.new()
    var config := SimConfig.new()
    config.start_reputation = 60.0
    sim.apply_config(config)
    sim.add_building(&"pr", Vector2i(0, 0), Vector2i.ONE)
    for i in range(TICKS):
        sim.advance_tick(economy)
    _expect(sim.sold_per_min == 0.0, "PR seul sans vente")
    _expect(is_equal_approx(sim.reputation, 61.5), "PR gagne 1,5 R/min sans vente")


func _test_pr_level_gain() -> void:
    var economy := Economy.new(PROFILE, LIBRARY)
    var sim := SimState.new()
    var config := SimConfig.new()
    config.start_reputation = 60.0
    sim.apply_config(config)
    sim.add_building(&"pr", Vector2i(0, 0), Vector2i.ONE, 2)
    for i in range(TICKS):
        sim.advance_tick(economy)
    _expect(is_equal_approx(sim.reputation, 62.4), "PR niveau 2 gagne 2,4 R/min")


## Le snapshot expose le ratio réel et la synergie réelle, sans que l'overlay de
## debug ait à recalculer les formules.
func _test_snapshot_debug_keys() -> void:
    var economy := Economy.new(PROFILE, LIBRARY)
    var sim := SimState.new()
    sim.apply_config(SimConfig.new())
    _expect(is_equal_approx(sim.get_snapshot().compute_ratio, 1.0), "ratio neutre avant le premier tick")
    _expect(is_equal_approx(sim.get_snapshot().synergy_bonus, 0.0), "synergie nulle sans bâtiment")

    # Deux bureaux qui partagent une arête : chacun reçoit 0,05 de l'autre.
    sim.add_building(&"desk", Vector2i(0, 0), Vector2i.ONE)
    sim.add_building(&"desk", Vector2i(1, 0), Vector2i.ONE)
    sim.advance_tick(economy)

    var snapshot := sim.get_snapshot()
    _expect(is_equal_approx(float(snapshot.compute_ratio), 0.0), "ratio compute nul sans rack")
    _expect(is_equal_approx(float(snapshot.synergy_bonus), 0.10), "synergie réelle de deux bureaux voisins")


func _sim_with_buildings() -> SimState:
    var sim := SimState.new()
    sim.apply_config(SimConfig.new())
    sim.add_building(&"desk", Vector2i(0, 0), Vector2i.ONE)
    sim.add_building(&"rack", Vector2i(1, 0), Vector2i.ONE)
    sim.add_building(&"hub", Vector2i(2, 0), Vector2i.ONE)
    return sim


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_sim_state: %s" % label)

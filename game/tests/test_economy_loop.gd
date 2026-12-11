extends SceneTree
## Test headless de la boucle économique : production, ventes et ressources.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")

var _economy: Economy
var _failures := 0


func _initialize() -> void:
    _economy = Economy.new(PROFILE, LIBRARY)

    _test_opening()
    _test_compute_shortage()
    _test_no_hub()
    _test_sleep()
    _test_adjacency()
    _test_reputation_drift()
    _test_hype_decay()

    if _failures > 0:
        push_error("test_economy_loop: %d erreur(s)" % _failures)
        quit(1)
        return

    print("test_economy_loop: boucle economique OK")
    quit(0)


func _test_opening() -> void:
    var sim := _new_sim()
    _place(sim, &"desk", Vector2i(0, 0))
    _place(sim, &"rack", Vector2i(2, 0))
    _place(sim, &"hub", Vector2i(4, 0))
    var cash_before := sim.cash
    _run(sim, 600)

    _expect(is_equal_approx(sim.compute_per_min, 20.0), "ouverture compute fourni")
    _expect(is_equal_approx(sim.compute_consumed_per_min, 4.0), "ouverture compute besoin")
    _expect(is_equal_approx(sim.slop_per_min, 60.0), "ouverture production")
    _expect(is_equal_approx(sim.sold_per_min, 60.0), "ouverture ventes")
    _expect(is_equal_approx(sim.cash_per_min, 540.0), "ouverture net")
    _expect(is_equal_approx(sim.waste_per_min, 0.0), "ouverture déchets nuls")
    _expect(is_equal_approx(sim.price_per_unit, 10.0), "ouverture prix")
    _expect(is_equal_approx(sim.revenue_per_min, 600.0), "ouverture recettes")
    _expect(is_equal_approx(sim.upkeep_per_min, 60.0), "ouverture charges")
    _expect(is_equal_approx(sim.quality, 60.0), "ouverture qualité")
    _expect(is_equal_approx(sim.cash - cash_before, 540.0), "ouverture cash sur 60 s")
    _expect(is_equal_approx(sim.commercial_revenue, 600.0), "ouverture recettes cumulées")
    _expect(is_equal_approx(sim.compute, 20.0), "ouverture compute")
    _expect(sim.hype > 0.0, "ouverture hype")
    _expect(is_equal_approx(sim.reputation, 60.0), "ouverture reputation stable")
    _expect(is_equal_approx(sim.slopshare, 100.0 * 60.0 / PROFILE.market_size), "ouverture slopshare")
    _expect(
        is_equal_approx(sim.demand_per_min, 1200.0 * (1.0 + 0.005 * sim.hype)),
        "ouverture demande"
    )


func _test_compute_shortage() -> void:
    var sim := _new_sim()
    _place(sim, &"rack", Vector2i(0, 0))
    _place(sim, &"hub", Vector2i(4, 0))
    for i in range(6):
        _place(sim, &"desk", Vector2i((i % 3) * 4, 4 + int(i / 3.0) * 4))
    _run(sim, 1)

    _expect(is_equal_approx(sim.compute_per_min, 20.0), "pénurie compute fourni")
    _expect(is_equal_approx(sim.compute_consumed_per_min, 24.0), "pénurie compute besoin")
    _expect(is_equal_approx(sim.slop_per_min, 300.0), "pénurie production")
    _expect(is_equal_approx(sim.sold_per_min, 100.0), "pénurie ventes limitées au hub")
    _expect(is_equal_approx(sim.cash_per_min, 840.0), "pénurie net")
    _expect(is_equal_approx(sim.waste_per_min, 200.0), "pénurie déchets")
    _expect(is_equal_approx(sim.revenue_per_min, 1000.0), "pénurie recettes")
    _expect(is_equal_approx(sim.upkeep_per_min, 160.0), "pénurie charges")


func _test_no_hub() -> void:
    var sim := _new_sim()
    _place(sim, &"desk", Vector2i(0, 0))
    _place(sim, &"rack", Vector2i(2, 0))
    _run(sim, 1)

    _expect(is_equal_approx(sim.slop_per_min, 60.0), "sans hub production")
    _expect(is_equal_approx(sim.sold_per_min, 0.0), "sans hub ventes nulles")
    _expect(is_equal_approx(sim.cash_per_min, -50.0), "sans hub net négatif")
    _expect(is_equal_approx(sim.waste_per_min, 60.0), "sans hub déchets")
    _expect(is_equal_approx(sim.revenue_per_min, 0.0), "sans hub recettes nulles")
    _expect(is_equal_approx(sim.upkeep_per_min, 50.0), "sans hub charges")


func _test_sleep() -> void:
    var sim := _new_sim()
    _place(sim, &"desk", Vector2i(0, 0))
    _place(sim, &"rack", Vector2i(2, 0))
    _place(sim, &"hub", Vector2i(4, 0))
    sim.set_building_active(Vector2i(0, 0), false)
    _run(sim, 1)

    _expect(is_equal_approx(sim.compute_consumed_per_min, 0.0), "veille compute besoin nul")
    _expect(is_equal_approx(sim.slop_per_min, 0.0), "veille production nulle")
    _expect(is_equal_approx(sim.sold_per_min, 0.0), "veille ventes nulles")
    _expect(is_equal_approx(sim.cash_per_min, -45.0), "veille charges à 25 %")
    _expect(is_equal_approx(sim.waste_per_min, 0.0), "veille déchets nuls")
    _expect(is_equal_approx(sim.revenue_per_min, 0.0), "veille recettes nulles")
    _expect(is_equal_approx(sim.upkeep_per_min, 45.0), "veille charges")


func _test_adjacency() -> void:
    var sim := _new_sim()
    _place(sim, &"desk", Vector2i(0, 0))
    _place(sim, &"desk", Vector2i(2, 0))
    _place(sim, &"bean", Vector2i(0, 2))
    _place(sim, &"rack", Vector2i(4, 0))
    _place(sim, &"hub", Vector2i(6, 0))
    _run(sim, 1)

    _expect(is_equal_approx(sim.slop_per_min, 132.0), "adjacence production")
    _expect(is_equal_approx(sim.sold_per_min, 100.0), "adjacence ventes limitées au hub")
    _expect(is_equal_approx(sim.cash_per_min, 920.0), "adjacence net")
    _expect(is_equal_approx(sim.waste_per_min, 32.0), "adjacence déchets")
    _expect(is_equal_approx(sim.revenue_per_min, 1000.0), "adjacence recettes")
    _expect(is_equal_approx(sim.upkeep_per_min, 80.0), "adjacence charges")


func _test_reputation_drift() -> void:
    var positive := _new_sim()
    positive.slop_meter = 0
    _place(positive, &"desk", Vector2i(0, 0))
    _place(positive, &"rack", Vector2i(2, 0))
    _place(positive, &"hub", Vector2i(4, 0))
    _run(positive, 600)
    _expect(is_equal_approx(positive.reputation, 62.0), "réputation positive")
    _expect(is_equal_approx(positive.quality, 90.0), "qualité positive")

    var negative := _new_sim()
    negative.slop_meter = 100
    _place(negative, &"desk", Vector2i(0, 0))
    _place(negative, &"rack", Vector2i(2, 0))
    _place(negative, &"hub", Vector2i(4, 0))
    _run(negative, 600)
    _expect(is_equal_approx(negative.reputation, 58.0), "réputation négative")
    _expect(is_equal_approx(negative.quality, 30.0), "qualité négative")


func _test_hype_decay() -> void:
    var sim := _new_sim()
    sim.hype = 100.0
    _run(sim, 900)
    _expect(is_equal_approx(sim.hype, 50.0), "hype demi-vie 90 s")


func _new_sim() -> SimState:
    var sim := SimState.new()
    sim.apply_config(CONFIG)
    return sim


func _place(sim: SimState, id: StringName, cell: Vector2i, level: int = 1) -> void:
    var data := LIBRARY.get_by_id(id)
    sim.add_building(id, cell, data.footprint, level)


func _run(sim: SimState, ticks: int) -> void:
    for i in range(ticks):
        sim.advance_tick(_economy)


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_economy_loop: %s" % label)

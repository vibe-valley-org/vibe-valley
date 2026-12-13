extends SceneTree
## Tests headless des formules du profil A.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")

var _economy: Economy
var _failures := 0


func _initialize() -> void:
    _economy = Economy.new(PROFILE, LIBRARY)

    _test_compute_shortage()
    _test_hype_decay()
    _test_demand_cap()
    _test_slopshare()
    _test_sales_and_waste()
    _test_hub_capacity()
    _test_quality_and_price()
    _test_synergy_cap()
    _test_costs()
    _test_upkeep()
    _test_reputation()
    _test_reputation_gain_pr()
    _test_missing_building_data()

    if _failures > 0:
        push_error("test_economy: %d erreur(s)" % _failures)
        quit(1)
        return

    print("test_economy: formules OK")
    quit(0)


func _test_compute_shortage() -> void:
    var desks := _desks(6)
    var racks: Array[Dictionary] = [{ "level": 1 }]
    var no_studios: Array[Dictionary] = []

    var supply := _economy.compute_supply_per_min(racks)
    var demand := _economy.compute_demand_per_min(desks, no_studios)
    var ratio := _economy.compute_ratio(supply, demand)

    _expect(is_equal_approx(supply, 20.0), "compute fourni")
    _expect(is_equal_approx(demand, 24.0), "compute besoin")
    _expect(is_equal_approx(ratio, 20.0 / 24.0), "ratio de pénurie")
    _expect(is_equal_approx(_economy.production_per_min(desks, ratio, 50), 300.0), "production réduite par le compute")
    _expect(is_equal_approx(_economy.compute_ratio(0.0, 0.0), 1.0), "ratio neutre sans besoin")


func _test_hype_decay() -> void:
    _expect(is_equal_approx(_economy.hype_after_seconds(100.0, 0.0), 100.0), "hype à t=0")
    _expect(is_equal_approx(_economy.hype_after_seconds(100.0, 90.0), 50.0), "hype demi-vie 90 s")
    _expect(is_equal_approx(_economy.hype_after_seconds(100.0, 180.0), 25.0), "hype demi-vie 180 s")
    _expect(is_equal_approx(_economy.hype_after_tick(0.0, 1000.0), 10.0), "hype gagnée par les ventes")


func _test_demand_cap() -> void:
    _expect(is_equal_approx(_economy.demand_per_min(1, 0.0, 60.0), 1200.0), "demande de base acte 1")
    _expect(is_equal_approx(_economy.demand_per_min(1, 100.0, 100.0), 2400.0), "demande maximale acte 1")
    _expect(is_equal_approx(_economy.demand_cap(1), 2400.0), "plafond de demande")
    _expect(is_equal_approx(_economy.demand_per_min(1, 200.0, 200.0), 2400.0), "hype et réputation bornées")


func _test_slopshare() -> void:
    _expect(is_equal_approx(_economy.slopshare(0.0), 0.0), "slopshare à zéro")
    _expect(is_equal_approx(_economy.slopshare(67100.0), 50.0), "slopshare IPO")
    _expect(is_equal_approx(_economy.slopshare(134200.0), 100.0), "slopshare marché complet")
    _expect(is_equal_approx(_economy.slopshare(200000.0), 100.0), "slopshare plafonné")
    _expect(not _economy.ipo_reached(2, 60.0, 60.0), "IPO impossible avant l'acte 3")
    _expect(_economy.ipo_reached(3, 50.0, 10.0), "IPO atteinte")
    _expect(not _economy.ipo_reached(3, 49.9, 10.0), "IPO sous le seuil")


func _test_sales_and_waste() -> void:
    _expect(is_equal_approx(_economy.sales_per_min(60.0, 100.0, 1200.0), 60.0), "vente limitée par la production")
    _expect(is_equal_approx(_economy.sales_per_min(200.0, 100.0, 1200.0), 100.0), "vente limitée par le hub")
    _expect(is_equal_approx(_economy.sales_per_min(200.0, 200.0, 50.0), 50.0), "vente limitée par la demande")
    _expect(is_equal_approx(_economy.waste_per_min(200.0, 50.0), 150.0), "production non distribuée")


func _test_hub_capacity() -> void:
    var hubs: Array[Dictionary] = [{ "level": 1 }, { "level": 2 }]
    _expect(is_equal_approx(_economy.hub_capacity_per_min(hubs), 260.0), "debit des hubs")


func _test_quality_and_price() -> void:
    _expect(is_equal_approx(_economy.quality(0, 0, 1.0), 90.0), "qualité à 0")
    _expect(is_equal_approx(_economy.quality(50, 0, 1.0), 60.0), "qualité à 50")
    _expect(is_equal_approx(_economy.quality(100, 0, 1.0), 30.0), "qualité à 100")
    _expect(is_equal_approx(_economy.quality(50, 3, 1.0), 80.0), "qualité plafonnée par les studios")
    _expect(is_equal_approx(_economy.price_per_unit(60.0), 10.0), "prix à qualité 60")
    _expect(is_equal_approx(_economy.price_per_unit(90.0), 12.0), "prix à qualité 90")
    _expect(is_equal_approx(_economy.price_per_unit(30.0), 8.0), "prix à qualité 30")
    _expect(is_equal_approx(_economy.volume_multiplier(0), 0.75), "volume à 0")
    _expect(is_equal_approx(_economy.volume_multiplier(50), 1.0), "volume à 50")
    _expect(is_equal_approx(_economy.volume_multiplier(100), 1.25), "volume à 100")


func _test_synergy_cap() -> void:
    _expect(is_equal_approx(_economy.capped_synergy_bonus(0, 0.10), 0.0), "synergie sans voisin")
    _expect(is_equal_approx(_economy.capped_synergy_bonus(1, 0.10), 0.10), "synergie un voisin")
    _expect(is_equal_approx(_economy.capped_synergy_bonus(3, 0.05), 0.10), "synergie plafonnée par receveur")
    _expect(is_equal_approx(_economy.capped_synergy_bonus(3, 0.15, 2), 0.30), "synergie plafonnée à deux sources")


func _test_costs() -> void:
    var desk := LIBRARY.get_by_id(&"desk")
    _expect(_economy.purchase_cost(desk, 0) == 300, "prix de la première copie")
    _expect(_economy.purchase_cost(desk, 1) == 350, "inflation de la deuxième copie")
    _expect(_economy.purchase_cost(desk, 2) == 400, "inflation de la troisième copie")
    _expect(_economy.upgrade_cost(desk, 1) == 780, "amélioration niveau 2")
    _expect(_economy.upgrade_cost(desk, 2) == 2030, "amélioration niveau 3")


func _test_upkeep() -> void:
    var buildings: Array[Dictionary] = [
        { "id": &"desk", "level": 1 },
        { "id": &"rack", "level": 1 },
        { "id": &"hub", "level": 1 },
    ]
    _expect(is_equal_approx(_economy.upkeep_per_min(buildings), 60.0), "charges de l'ouverture")

    var sleeping: Array[Dictionary] = [{ "id": &"desk", "level": 1, "sleeping": true }]
    _expect(is_equal_approx(_economy.upkeep_per_min(sleeping), 5.0), "charges en veille à 25 %")


func _test_reputation() -> void:
    _expect(is_equal_approx(_economy.reputation_drift_per_min(60.0), 0.0), "réputation neutre à qualité 60")
    _expect(is_equal_approx(_economy.reputation_drift_per_min(90.0), 2.0), "réputation gagnée par la qualité")
    _expect(is_equal_approx(_economy.reputation_drift_per_min(30.0), -2.0), "réputation perdue par le volume")


func _test_reputation_gain_pr() -> void:
    var no_prs: Array[Dictionary] = []
    _expect(is_equal_approx(_economy.reputation_gain_per_min(no_prs), 0.0), "aucun gain sans bureau PR")
    var level_one: Array[Dictionary] = [{ "level": 1 }]
    _expect(is_equal_approx(_economy.reputation_gain_per_min(level_one), 1.5), "PR niveau 1 à 1,5 R/min")
    var level_two: Array[Dictionary] = [{ "level": 2 }]
    _expect(is_equal_approx(_economy.reputation_gain_per_min(level_two), 2.4), "PR niveau 2 multiplié par 1,6")
    var two_prs: Array[Dictionary] = [{ "level": 1 }, { "level": 2 }]
    _expect(is_equal_approx(_economy.reputation_gain_per_min(two_prs), 3.9), "gain cumulé de deux PR")


func _test_missing_building_data() -> void:
    var racks: Array[Dictionary] = [{ "level": 1 }]
    var empty := Economy.new(PROFILE, BuildingLibrary.new())
    _expect(is_equal_approx(empty.compute_supply_per_min(racks), 0.0), "bibliothèque sans rack neutralisée")
    var without_library := Economy.new(PROFILE, null)
    _expect(is_equal_approx(without_library.reputation_gain_per_min(racks), 0.0), "bibliothèque absente neutralisée")


func _desks(count: int, level: int = 1) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for i in range(count):
        result.append({ "level": level })
    return result


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_economy: %s" % label)

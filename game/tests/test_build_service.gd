extends SceneTree
## Test headless pur de `BuildService` : aucun autoload, aucun noeud.
##
## Couvre le placement accepté et son débit exact, chaque raison de refus,
## l'amélioration acceptée ou refusée, et les plafonds par acte.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")

var _failures := 0


func _initialize() -> void:
    _test_place_accepted()
    _test_place_out_of_bounds()
    _test_place_occupied()
    _test_place_act_locked()
    _test_place_building_cap()
    _test_place_unique()
    _test_place_reputation()
    _test_place_revenue()
    _test_place_cash()
    _test_upgrade_accepted()
    _test_upgrade_cash()
    _test_upgrade_max_level()
    _test_upgrade_locked()
    _test_act_limits()

    if _failures > 0:
        push_error("test_build_service: %d erreur(s)" % _failures)
        quit(1)
        return
    print("BuildService: PASS")
    quit(0)


func _check(condition: bool, message: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("BuildService: " + message)


## SimState neuf avec les valeurs demandées, plus le service qui l'exploite.
func _fixture(cash: float, act := 1, reputation := 0.0, revenue := 0.0) -> Dictionary:
    var sim := SimState.new()
    sim.apply_config(SimConfig.new())
    sim.cash = cash
    sim.act = act
    sim.reputation = reputation
    sim.commercial_revenue = revenue
    var economy := Economy.new(PROFILE, LIBRARY)
    return {
        "sim": sim,
        "service": BuildService.new(sim, economy, PROFILE, LIBRARY),
    }


func _test_place_accepted() -> void:
    var fixture := _fixture(1000.0)
    var sim: SimState = fixture.sim
    var service: BuildService = fixture.service

    var result := service.try_place(&"desk", Vector2i(0, 0))
    _check(result.ok, "placement libre accepté")
    _check(result.reason == BuildService.REASON_OK, "raison vide quand le placement passe")
    _check(result.cost == 300, "coût initial du bureau")
    _check(is_equal_approx(sim.cash, 700.0), "débit exact du coût initial")
    _check(sim.get_buildings().size() == 1, "un bâtiment ajouté")
    _check(result.building != null, "bâtiment renvoyé")
    if result.building != null:
        _check(result.building.id == &"desk", "identifiant du bâtiment posé")
        _check(result.building.cell == Vector2i(0, 0), "case du bâtiment posé")
        _check(result.building.level == 1, "niveau initial")
    _check(sim.get_purchase_count(&"desk") == 1, "compteur d'achat incrémenté")

    var second := service.try_place(&"desk", Vector2i(4, 0))
    _check(second.ok, "second placement accepté")
    _check(second.cost == 350, "coût après une copie, inflation comprise")
    _check(is_equal_approx(sim.cash, 350.0), "débit exact du second coût")
    _check(sim.get_purchase_count(&"desk") == 2, "compteur d'achat après deux copies")


func _test_place_out_of_bounds() -> void:
    var fixture := _fixture(1000.0)
    var sim: SimState = fixture.sim
    var service: BuildService = fixture.service

    for cell in [
        Vector2i(31, 31), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(PROFILE.map_size.x, 0),
    ]:
        var result := service.try_place(&"desk", cell)
        _check(not result.ok, "placement hors carte refusé en %s" % cell)
        _check(result.reason == BuildService.REASON_OUT_OF_BOUNDS, "raison hors carte en %s" % cell)
    _check(is_equal_approx(sim.cash, 1000.0), "aucun débit sur un refus hors carte")
    _check(sim.get_buildings().is_empty(), "aucun bâtiment ajouté hors carte")


func _test_place_occupied() -> void:
    var fixture := _fixture(2000.0)
    var sim: SimState = fixture.sim
    var service: BuildService = fixture.service

    _check(service.try_place(&"desk", Vector2i(4, 4)).ok, "premier placement posé")
    var cash_before := sim.cash
    var same_cell := service.try_place(&"desk", Vector2i(4, 4))
    _check(not same_cell.ok, "case identique refusée")
    _check(same_cell.reason == BuildService.REASON_OCCUPIED, "raison case occupée")
    var overlap := service.try_place(&"desk", Vector2i(5, 5))
    _check(overlap.reason == BuildService.REASON_OCCUPIED, "chevauchement partiel refusé")
    _check(is_equal_approx(sim.cash, cash_before), "aucun débit sur une case occupée")
    _check(sim.get_buildings().size() == 1, "aucun bâtiment ajouté sur une case occupée")
    _check(service.try_place(&"desk", Vector2i(6, 4)).ok, "emprise voisine acceptée")


func _test_place_act_locked() -> void:
    var fixture := _fixture(10000.0, 1)
    var sim: SimState = fixture.sim
    var service: BuildService = fixture.service

    var result := service.try_place(&"power", Vector2i(0, 0))
    _check(not result.ok, "bâtiment d'acte 2 refusé en acte 1")
    _check(result.reason == BuildService.REASON_ACT_LOCKED, "raison acte verrouillé")
    _check(is_equal_approx(sim.cash, 10000.0), "aucun débit sur un acte verrouillé")


func _test_place_building_cap() -> void:
    var fixture := _fixture(10000.0, 1)
    var sim: SimState = fixture.sim
    var service: BuildService = fixture.service

    _check(service.building_cap() == 12, "plafond de l'acte 1")
    for row in range(service.building_cap()):
        sim.add_building(&"bean", Vector2i(0, row * 2), Vector2i(2, 2))
    _check(sim.get_buildings().size() == 12, "douze bâtiments présents")

    var result := service.try_place(&"desk", Vector2i(4, 0))
    _check(not result.ok, "placement refusé au plafond de l'acte")
    _check(result.reason == BuildService.REASON_LOCKED, "raison plafond, donc locked")
    _check(sim.get_buildings().size() == 12, "aucun bâtiment ajouté au plafond")
    _check(is_equal_approx(sim.cash, 10000.0), "aucun débit au plafond")


func _test_place_unique() -> void:
    var fixture := _fixture(100000.0, 2, 50.0, 100000.0)
    var sim: SimState = fixture.sim
    var service: BuildService = fixture.service

    _check(service.try_place(&"campus", Vector2i(0, 0)).ok, "campus unique posé une fois")
    var cash_before := sim.cash
    var result := service.try_place(&"campus", Vector2i(8, 8))
    _check(not result.ok, "seconde copie du bâtiment unique refusée")
    _check(result.reason == BuildService.REASON_LOCKED, "raison unicité, donc locked")
    _check(is_equal_approx(sim.cash, cash_before), "aucun débit sur l'unicité")


func _test_place_reputation() -> void:
    var fixture := _fixture(100000.0, 2, 20.0, 100000.0)
    var sim: SimState = fixture.sim
    var service: BuildService = fixture.service

    var result := service.try_place(&"campus", Vector2i(0, 0))
    _check(not result.ok, "réputation insuffisante refusée")
    _check(result.reason == BuildService.REASON_LOCKED, "raison réputation, donc locked")
    _check(is_equal_approx(sim.cash, 100000.0), "aucun débit sur la réputation")

    sim.reputation = 40.0
    _check(service.try_place(&"campus", Vector2i(0, 0)).ok, "réputation suffisante acceptée")


func _test_place_revenue() -> void:
    var fixture := _fixture(100000.0, 2, 50.0, 79999.0)
    var sim: SimState = fixture.sim
    var service: BuildService = fixture.service

    var result := service.try_place(&"campus", Vector2i(0, 0))
    _check(not result.ok, "revenu commercial insuffisant refusé")
    _check(result.reason == BuildService.REASON_LOCKED, "raison revenu, donc locked")

    sim.commercial_revenue = 80000.0
    _check(service.try_place(&"campus", Vector2i(0, 0)).ok, "revenu suffisant accepté")


func _test_place_cash() -> void:
    var fixture := _fixture(100.0)
    var sim: SimState = fixture.sim
    var service: BuildService = fixture.service

    var result := service.try_place(&"desk", Vector2i(0, 0))
    _check(not result.ok, "trésorerie insuffisante refusée")
    _check(result.reason == BuildService.REASON_NOT_ENOUGH_CASH, "raison trésorerie")
    _check(result.cost == 300, "coût annoncé malgré le refus")
    _check(is_equal_approx(sim.cash, 100.0), "aucun débit sur un refus de trésorerie")
    _check(sim.get_buildings().is_empty(), "aucun bâtiment ajouté sans trésorerie")

    sim.cash = 300.0
    _check(service.try_place(&"desk", Vector2i(0, 0)).ok, "trésorerie juste suffisante acceptée")
    _check(is_zero_approx(sim.cash), "trésorerie vidée au coût exact")


func _test_upgrade_accepted() -> void:
    var fixture := _fixture(2000.0)
    var sim: SimState = fixture.sim
    var service: BuildService = fixture.service

    _check(service.try_place(&"desk", Vector2i(0, 0)).ok, "bureau posé avant amélioration")
    var result := service.try_upgrade(&"desk", Vector2i(0, 0))
    _check(result.ok, "amélioration acceptée")
    _check(result.reason == BuildService.REASON_OK, "raison vide sur une amélioration réussie")
    _check(result.cost == 780, "coût d'amélioration du bureau niveau 1")
    _check(result.level == 2, "niveau atteint renvoyé")
    _check(is_equal_approx(sim.cash, 920.0), "débit exact de l'amélioration")
    var building := sim.get_building_at(Vector2i(0, 0))
    _check(building != null and building.level == 2, "niveau du bâtiment mis à jour")


func _test_upgrade_cash() -> void:
    var fixture := _fixture(300.0)
    var sim: SimState = fixture.sim
    var service: BuildService = fixture.service

    _check(service.try_place(&"desk", Vector2i(0, 0)).ok, "bureau posé avec juste de quoi")
    _check(is_zero_approx(sim.cash), "trésorerie à zéro après le placement")
    var result := service.try_upgrade(&"desk", Vector2i(0, 0))
    _check(not result.ok, "amélioration refusée faute de trésorerie")
    _check(result.reason == BuildService.REASON_NOT_ENOUGH_CASH, "raison trésorerie à l'amélioration")
    _check(result.cost == 780, "coût annoncé malgré le refus")
    _check(result.level == 1, "niveau inchangé")
    var building := sim.get_building_at(Vector2i(0, 0))
    _check(building != null and building.level == 1, "bâtiment non amélioré")


func _test_upgrade_max_level() -> void:
    var fixture := _fixture(10000.0, 1)
    var sim: SimState = fixture.sim
    var service: BuildService = fixture.service

    _check(service.try_place(&"desk", Vector2i(0, 0)).ok, "bureau posé")
    _check(service.try_upgrade(&"desk", Vector2i(0, 0)).ok, "bureau au niveau 2")
    var cash_before := sim.cash
    var capped := service.try_upgrade(&"desk", Vector2i(0, 0))
    _check(not capped.ok, "plafond d'acte atteint, amélioration refusée")
    _check(capped.reason == BuildService.REASON_MAX_LEVEL, "raison plafond de niveau")
    _check(is_equal_approx(sim.cash, cash_before), "aucun débit au plafond de niveau")

    var bean_fixture := _fixture(10000.0, 1)
    var bean_sim: SimState = bean_fixture.sim
    var bean_service: BuildService = bean_fixture.service
    _check(bean_service.try_place(&"bean", Vector2i(8, 0)).ok, "bean posé")
    var bean_result := bean_service.try_upgrade(&"bean", Vector2i(8, 0))
    _check(not bean_result.ok, "plafond absolu atteint, amélioration refusée")
    _check(bean_result.reason == BuildService.REASON_MAX_LEVEL, "raison plafond absolu")
    _check(bean_sim.get_building_at(Vector2i(8, 0)).level == 1, "bean resté niveau 1")


func _test_upgrade_locked() -> void:
    var fixture := _fixture(10000.0)
    var sim: SimState = fixture.sim
    var service: BuildService = fixture.service

    var empty := service.try_upgrade(&"desk", Vector2i(6, 6))
    _check(not empty.ok, "amélioration sans bâtiment refusée")
    _check(empty.reason == BuildService.REASON_LOCKED, "raison verrou sans bâtiment")

    _check(service.try_place(&"desk", Vector2i(0, 0)).ok, "bureau posé")
    var wrong_id := service.try_upgrade(&"bean", Vector2i(0, 0))
    _check(not wrong_id.ok, "amélioration d'un autre identifiant refusée")
    _check(wrong_id.reason == BuildService.REASON_LOCKED, "raison verrou sur identifiant")
    _check(sim.get_building_at(Vector2i(0, 0)).level == 1, "bureau non amélioré")


func _test_act_limits() -> void:
    var expected_caps := [12, 24, 40]
    var expected_levels := [2, 4, 5]
    for index in range(expected_caps.size()):
        var fixture := _fixture(0.0, index + 1)
        var service: BuildService = fixture.service
        _check(
            service.building_cap() == expected_caps[index],
            "plafond de bâtiments de l'acte %d" % (index + 1)
        )
        _check(
            service.max_level_for_act() == expected_levels[index],
            "plafond de niveau de l'acte %d" % (index + 1)
        )
        _check(service.act_index() == index, "index du profil pour l'acte %d" % (index + 1))

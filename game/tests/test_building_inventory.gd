extends Node
## Test headless de l'inventaire de bâtiments et du placement.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")

var _failures := 0
var _last_reason: StringName = &""
var _placed_level := 0
var _upgraded_level := 0
var _economy := Economy.new(PROFILE, LIBRARY)


func _ready() -> void:
    var timer := GameState.get_node_or_null("TickTimer") as Timer
    if timer != null:
        timer.stop()

    EventBus.placement_rejected.connect(_on_rejected)
    EventBus.upgrade_rejected.connect(_on_rejected)
    EventBus.building_placed.connect(_on_placed)
    EventBus.building_upgraded.connect(_on_upgraded)

    _test_initial_state()
    _test_valid_placement()
    _test_get_buildings_is_a_copy()
    _test_occupied_and_bounds()
    _test_new_run_clears_inventory()
    _test_act_locked()
    _test_unknown_id()
    _test_not_enough_cash()
    _test_cap()
    _test_upgrade()
    _test_upgrade_rejections()
    _test_unique_and_reputation()
    _test_sleep()
    _test_sim_state_upgrade()

    if _failures > 0:
        push_error("test_building_inventory: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return
    print("test_building_inventory: inventaire et placement OK")
    get_tree().quit(0)


func _test_initial_state() -> void:
    GameState.request_new_run(1)
    _expect(GameState.get_buildings().is_empty(), "inventaire vide")
    _expect(is_equal_approx(GameState.get_snapshot().cash, CONFIG.start_cash), "cash initial")


func _test_valid_placement() -> void:
    _last_reason = &""
    _placed_level = 0
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))
    _expect(_last_reason == &"", "placement valide accepté")
    _expect(_placed_level == 1, "signal building_placed")

    var buildings: Array[BuildingInstance] = GameState.get_buildings()
    _expect(buildings.size() == 1, "un bâtiment")
    if buildings.is_empty():
        return

    var desk := buildings[0]
    _expect(desk.id == &"desk", "id desk")
    _expect(desk.cell == Vector2i(0, 0), "cell desk")
    _expect(desk.level == 1, "niveau 1")
    _expect(desk.active, "actif")
    var desk_cost := _economy.purchase_cost(LIBRARY.get_by_id(&"desk"), 0)
    _expect(is_equal_approx(GameState.get_snapshot().cash, CONFIG.start_cash - desk_cost), "cash après desk")


func _test_get_buildings_is_a_copy() -> void:
    var buildings := GameState.get_buildings()
    buildings.clear()
    _expect(GameState.get_buildings().size() == 1, "get_buildings renvoie une copie")


func _test_occupied_and_bounds() -> void:
    _last_reason = &""
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))
    _expect(_last_reason == &"occupied", "case occupée refusée")
    _expect(GameState.get_buildings().size() == 1, "pas de doublon")
    var desk_cost := _economy.purchase_cost(LIBRARY.get_by_id(&"desk"), 0)
    _expect(is_equal_approx(GameState.get_snapshot().cash, CONFIG.start_cash - desk_cost), "cash inchangé après refus")

    _last_reason = &""
    EventBus.placement_confirmed.emit(&"desk", Vector2i(31, 31))
    _expect(_last_reason == &"out_of_bounds", "hors carte refusé")


func _test_new_run_clears_inventory() -> void:
    _expect(GameState.get_buildings().size() == 1, "bâtiment avant reset")
    GameState.request_new_run(2)
    _expect(GameState.get_buildings().is_empty(), "reset vide l'inventaire")
    _expect(GameState.get_snapshot().seed == 2, "reset change la seed")

    _reset_cash(100000.0)
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))
    _expect(GameState.get_buildings().size() == 1, "bâtiment replacé")
    GameState.request_new_run(3)
    _expect(GameState.get_buildings().is_empty(), "reset après placement vide l'inventaire")


func _test_act_locked() -> void:
    _last_reason = &""
    EventBus.placement_confirmed.emit(&"studio", Vector2i(4, 0))
    _expect(_last_reason == &"act_locked", "studio verrouillé à l'acte 1")


func _test_unknown_id() -> void:
    # L'erreur est volontaire : un id inconnu est une erreur de programmation.
    _last_reason = &""
    EventBus.placement_confirmed.emit(&"unknown", Vector2i(0, 0))
    _expect(_last_reason == &"locked", "identifiant inconnu refusé")
    _expect(GameState.get_buildings().is_empty(), "aucun bâtiment pour un id inconnu")


func _test_not_enough_cash() -> void:
    _reset_cash(0.0)
    _last_reason = &""
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))
    _expect(_last_reason == &"not_enough_cash", "cash insuffisant")
    _expect(GameState.get_buildings().is_empty(), "aucun bâtiment sans cash")


func _test_cap() -> void:
    _reset_cash(100000.0)
    var cap := PROFILE.building_caps[0]
    for i in range(cap):
        var cell := Vector2i((i % 8) * 4, (i >> 3) * 4)
        EventBus.placement_confirmed.emit(&"desk", cell)
    _expect(GameState.get_buildings().size() == cap, "%d bâtiments à l'acte 1" % cap)

    _last_reason = &""
    EventBus.placement_confirmed.emit(&"desk", Vector2i(30, 30))
    _expect(_last_reason == &"locked", "plafond de l'acte 1")
    _expect(GameState.get_buildings().size() == cap, "plafond respecté")


func _test_upgrade() -> void:
    _reset_cash(100000.0)
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))
    var desk_data := LIBRARY.get_by_id(&"desk")
    var desk_cost := _economy.purchase_cost(desk_data, 0)
    var upgrade_cost := _economy.upgrade_cost(desk_data, 1)

    _last_reason = &""
    _upgraded_level = 0
    EventBus.building_upgrade_requested.emit(&"desk", Vector2i(0, 0))
    _expect(_last_reason == &"", "upgrade accepté")
    _expect(_upgraded_level == 2, "signal upgrade niveau 2")

    var buildings: Array[BuildingInstance] = GameState.get_buildings()
    _expect(buildings.size() == 1, "un bâtiment après upgrade")
    if not buildings.is_empty():
        _expect(buildings[0].level == 2, "niveau stocké 2")
    _expect(is_equal_approx(GameState.get_snapshot().cash, 100000.0 - desk_cost - upgrade_cost), "cash upgrade")

    _last_reason = &""
    EventBus.building_upgrade_requested.emit(&"desk", Vector2i(0, 0))
    _expect(_last_reason == &"max_level", "niveau max à l'acte 1")


func _test_upgrade_rejections() -> void:
    var desk_data := LIBRARY.get_by_id(&"desk")
    var desk_cost := _economy.purchase_cost(desk_data, 0)
    _reset_cash(float(desk_cost))
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))
    _expect(is_equal_approx(GameState.get_snapshot().cash, 0.0), "cash vidé par le bureau")

    _last_reason = &""
    EventBus.building_upgrade_requested.emit(&"rack", Vector2i(0, 0))
    _expect(_last_reason == &"locked", "upgrade mauvais id refusé")

    _last_reason = &""
    EventBus.building_upgrade_requested.emit(&"desk", Vector2i(8, 8))
    _expect(_last_reason == &"locked", "upgrade case vide refusé")

    _last_reason = &""
    EventBus.building_upgrade_requested.emit(&"desk", Vector2i(0, 0))
    _expect(_last_reason == &"not_enough_cash", "upgrade sans cash refusé")

    var buildings := GameState.get_buildings()
    _expect(buildings.size() == 1 and buildings[0].level == 1, "niveau inchangé après refus")


func _test_unique_and_reputation() -> void:
    var campus_data := LIBRARY.get_by_id(&"campus")
    var campus_cost := _economy.purchase_cost(campus_data, 0)
    _load_act_two(100000.0, 60.0)

    _last_reason = &""
    EventBus.placement_confirmed.emit(&"campus", Vector2i(0, 0))
    _expect(_last_reason == &"", "campus accepté à l'acte 2")
    _expect(GameState.get_buildings().size() == 1, "un campus")
    _expect(is_equal_approx(GameState.get_snapshot().cash, 100000.0 - campus_cost), "cash après campus")

    _last_reason = &""
    EventBus.placement_confirmed.emit(&"campus", Vector2i(8, 8))
    _expect(_last_reason == &"locked", "deuxième campus refusé")
    _expect(is_equal_approx(GameState.get_snapshot().cash, 100000.0 - campus_cost), "cash inchangé après refus")

    _load_act_two(100000.0, 0.0)
    _last_reason = &""
    EventBus.placement_confirmed.emit(&"campus", Vector2i(0, 0))
    _expect(_last_reason == &"locked", "campus refusé sans réputation")
    _expect(GameState.get_buildings().is_empty(), "aucun campus sans réputation")

    GameState.request_new_run(1)


func _test_sleep() -> void:
    GameState.request_new_run(1)
    _reset_cash(100000.0)
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))

    var buildings := GameState.get_buildings()
    _expect(buildings.size() == 1, "bâtiment pour la veille")
    if buildings.is_empty():
        return

    var building := buildings[0]
    _expect(GameState.set_building_active(Vector2i(0, 0), false), "veille acceptée")
    _expect(not building.active, "inactif après veille")
    _expect(GameState.set_building_active(Vector2i(0, 0), true), "réveil accepté")
    _expect(building.active, "actif après réveil")


func _test_sim_state_upgrade() -> void:
    var sim := SimState.new()
    sim.apply_config(CONFIG)
    sim.add_building(&"desk", Vector2i(2, 2), Vector2i(2, 2))
    _expect(sim.upgrade_building(Vector2i(2, 2), 2), "upgrade SimState accepté")

    var buildings := sim.get_buildings()
    _expect(buildings.size() == 1 and buildings[0].level == 2, "niveau 2 dans SimState")
    _expect(not sim.upgrade_building(Vector2i(2, 2), 2), "upgrade SimState au plafond refusé")
    _expect(not sim.upgrade_building(Vector2i(9, 9), 2), "upgrade SimState case vide refusé")


func _reset_cash(value: float) -> void:
    var data := GameState.get_save_data()
    data["cash"] = value
    _expect(GameState.load_save_data(data), "reset du cash")


func _load_act_two(cash: float, reputation: float) -> void:
    var data := GameState.get_save_data()
    data["act"] = 2
    data["cash"] = cash
    data["reputation"] = reputation
    data["commercial_revenue"] = LIBRARY.get_by_id(&"campus").unlock_revenue
    _expect(GameState.load_save_data(data), "chargement acte 2")


func _on_rejected(reason: StringName) -> void:
    _last_reason = reason


func _on_placed(_id: StringName, _cell: Vector2i, level: int) -> void:
    _placed_level = level


func _on_upgraded(_id: StringName, _cell: Vector2i, level: int) -> void:
    _upgraded_level = level


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_building_inventory: %s" % label)

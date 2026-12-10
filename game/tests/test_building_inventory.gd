extends Node
## Test headless de l'inventaire de bâtiments et du placement.

var _failures := 0
var _last_reason: StringName = &""
var _placed_level := 0
var _upgraded_level := 0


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
    _test_occupied_and_bounds()
    _test_act_locked()
    _test_not_enough_cash()
    _test_cap()
    _test_upgrade()
    _test_sleep()

    if _failures > 0:
        push_error("test_building_inventory: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return
    print("test_building_inventory: inventaire et placement OK")
    get_tree().quit(0)


func _test_initial_state() -> void:
    GameState.request_new_run(1)
    _expect(GameState.get_buildings().is_empty(), "inventaire vide")
    _expect(is_equal_approx(GameState.get_snapshot().cash, 1800.0), "cash initial")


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
    _expect(is_equal_approx(GameState.get_snapshot().cash, 1500.0), "cash après desk")


func _test_occupied_and_bounds() -> void:
    _last_reason = &""
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))
    _expect(_last_reason == &"occupied", "case occupée refusée")
    _expect(GameState.get_buildings().size() == 1, "pas de doublon")
    _expect(is_equal_approx(GameState.get_snapshot().cash, 1500.0), "cash inchangé après refus")

    _last_reason = &""
    EventBus.placement_confirmed.emit(&"desk", Vector2i(31, 31))
    _expect(_last_reason == &"out_of_bounds", "hors carte refusé")


func _test_act_locked() -> void:
    _last_reason = &""
    EventBus.placement_confirmed.emit(&"studio", Vector2i(4, 0))
    _expect(_last_reason == &"act_locked", "studio verrouillé à l'acte 1")


func _test_not_enough_cash() -> void:
    _reset_cash(0.0)
    _last_reason = &""
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))
    _expect(_last_reason == &"not_enough_cash", "cash insuffisant")
    _expect(GameState.get_buildings().is_empty(), "aucun bâtiment sans cash")


func _test_cap() -> void:
    _reset_cash(100000.0)
    for i in range(12):
        EventBus.placement_confirmed.emit(&"desk", Vector2i(i * 2, 0))
    _expect(GameState.get_buildings().size() == 12, "12 bâtiments à l'acte 1")

    _last_reason = &""
    EventBus.placement_confirmed.emit(&"desk", Vector2i(24, 0))
    _expect(_last_reason == &"locked", "plafond de l'acte 1")
    _expect(GameState.get_buildings().size() == 12, "plafond respecté")


func _test_upgrade() -> void:
    _reset_cash(100000.0)
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))

    _last_reason = &""
    _upgraded_level = 0
    EventBus.building_upgrade_requested.emit(&"desk", Vector2i(0, 0))
    _expect(_last_reason == &"", "upgrade accepté")
    _expect(_upgraded_level == 2, "signal upgrade niveau 2")

    var buildings: Array[BuildingInstance] = GameState.get_buildings()
    _expect(buildings.size() == 1, "un bâtiment après upgrade")
    if not buildings.is_empty():
        _expect(buildings[0].level == 2, "niveau stocké 2")
    _expect(is_equal_approx(GameState.get_snapshot().cash, 100000.0 - 300.0 - 780.0), "cash upgrade")

    _last_reason = &""
    EventBus.building_upgrade_requested.emit(&"desk", Vector2i(0, 0))
    _expect(_last_reason == &"max_level", "niveau max à l'acte 1")


func _test_sleep() -> void:
    var buildings: Array[BuildingInstance] = GameState.get_buildings()
    _expect(buildings.size() == 1, "bâtiment pour la veille")
    if buildings.is_empty():
        return

    var building := buildings[0]
    _expect(GameState.set_building_active(Vector2i(0, 0), false), "veille acceptée")
    _expect(not building.active, "inactif après veille")
    _expect(GameState.set_building_active(Vector2i(0, 0), true), "réveil accepté")
    _expect(building.active, "actif après réveil")


func _reset_cash(value: float) -> void:
    var data := GameState.get_save_data()
    data["cash"] = value
    _expect(GameState.load_save_data(data), "reset du cash")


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

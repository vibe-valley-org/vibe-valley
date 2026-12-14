extends Node
## Test headless de la progression acte 2, du campus et des plafonds.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")

var _failures := 0
var _last_reason: StringName = &""
var _last_snapshot: Dictionary = {}


func _ready() -> void:
    var timer := GameState.get_node_or_null("TickTimer") as Timer
    if timer != null:
        timer.stop()

    EventBus.placement_rejected.connect(_on_rejected)
    EventBus.upgrade_rejected.connect(_on_rejected)
    EventBus.resources_changed.connect(_on_resources)

    _test_act2_threshold()
    _test_campus()
    _test_act3()
    _test_act2_cap()
    _test_act2_max_level()
    _test_act3_cap_and_level()

    if _failures > 0:
        push_error("test_progression_act2: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return
    print("test_progression_act2: progression OK")
    get_tree().quit(0)


func _test_act2_threshold() -> void:
    _load_state(1, 100000.0, 60.0, 0.0)
    _place_act2_setup()
    GameState._on_tick()
    var revenue_per_tick := float(GameState.get_snapshot().revenue_per_min) * SimState.DT_SECONDS / 60.0
    _expect(revenue_per_tick > 0.0, "revenu de test positif")

    _load_state(1, 100000.0, 60.0, PROFILE.act2_revenue - revenue_per_tick * 1.5)
    _place_act2_setup()
    GameState._on_tick()
    _expect(GameState.get_snapshot().act == 1, "acte 2 sous le seuil")
    _expect(int(_last_snapshot.get("act", 0)) == 1, "snapshot acte 1 sous le seuil")

    GameState._on_tick()
    _expect(GameState.get_snapshot().act == 2, "acte 2 par accumulation")
    _expect(int(_last_snapshot.get("act", 0)) == 2, "resources_changed acte 2")


func _place_act2_setup() -> void:
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))
    EventBus.placement_confirmed.emit(&"rack", Vector2i(2, 0))
    EventBus.placement_confirmed.emit(&"hub", Vector2i(4, 0))


func _test_campus() -> void:
    var campus_data := LIBRARY.get_by_id(&"campus")
    _load_state(2, 100000.0, 60.0, campus_data.unlock_revenue - 1.0)
    _last_reason = &""
    EventBus.placement_confirmed.emit(&"campus", Vector2i(0, 0))
    _expect(_last_reason == &"locked", "campus sous le seuil de revenu")
    _expect(GameState.get_buildings().is_empty(), "aucun campus sous le seuil")

    _load_state(2, 100000.0, campus_data.unlock_reputation - 1.0, campus_data.unlock_revenue)
    _last_reason = &""
    EventBus.placement_confirmed.emit(&"campus", Vector2i(0, 0))
    _expect(_last_reason == &"locked", "campus sous la réputation")
    _expect(GameState.get_buildings().is_empty(), "aucun campus sous la réputation")

    _load_state(2, 100000.0, campus_data.unlock_reputation, campus_data.unlock_revenue)
    _last_reason = &""
    EventBus.placement_confirmed.emit(&"campus", Vector2i(0, 0))
    _expect(_last_reason == &"", "campus accepté")
    _expect(GameState.get_buildings().size() == 1, "un campus")
    _expect(is_equal_approx(GameState.get_snapshot().cash, 80000.0), "cash après campus")
    var campus := GameState.get_buildings()[0]
    _expect(campus.footprint == Vector2i(4, 4), "campus 4x4")
    _expect(campus_data.cost == 20000, "coût du campus")
    _expect(is_equal_approx(campus_data.upkeep_per_min, 100.0), "charges du campus")
    _expect(campus_data.is_unique, "campus unique")

    _last_reason = &""
    EventBus.placement_confirmed.emit(&"campus", Vector2i(8, 8))
    _expect(_last_reason == &"locked", "deuxième campus refusé")
    _expect(is_equal_approx(GameState.get_snapshot().cash, 80000.0), "cash inchangé après refus")


func _test_act3() -> void:
    _load_state(2, 100000.0, PROFILE.act3_min_reputation, PROFILE.act3_revenue)
    GameState._on_tick()
    _expect(GameState.get_snapshot().act == 2, "acte 3 sans campus refusé")

    _load_state(2, 100000.0, PROFILE.act3_min_reputation, PROFILE.act3_revenue)
    EventBus.placement_confirmed.emit(&"campus", Vector2i(0, 0))
    _expect(GameState.get_buildings().size() == 1, "campus pour acte 3")
    GameState._on_tick()
    var snapshot := GameState.get_snapshot()
    _expect(snapshot.act == 3, "acte 3 avec campus")
    _expect(int(_last_snapshot.get("act", 0)) == 3, "resources_changed acte 3")
    _expect(is_equal_approx(float(snapshot.upkeep_per_min), 100.0), "charges du campus par minute")
    _expect(is_equal_approx(float(snapshot.cash_per_min), -100.0), "net du campus seul")


func _test_act2_cap() -> void:
    _load_state(2, 1000000.0, 60.0, PROFILE.act3_revenue)
    var cap := PROFILE.building_caps[1]
    for i in range(cap):
        var cell := Vector2i((i % 8) * 4, (i >> 3) * 4)
        EventBus.placement_confirmed.emit(&"desk", cell)
    _expect(GameState.get_buildings().size() == cap, "plafond acte 2 atteint")

    _last_reason = &""
    EventBus.placement_confirmed.emit(&"desk", Vector2i(30, 30))
    _expect(_last_reason == &"locked", "plafond acte 2 respecté")
    _expect(GameState.get_buildings().size() == cap, "pas de bâtiment au-delà du plafond")


func _test_act2_max_level() -> void:
    _load_state(2, 1000000.0, 60.0, PROFILE.act3_revenue)
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))
    for i in range(3):
        EventBus.building_upgrade_requested.emit(&"desk", Vector2i(0, 0))
    var buildings := GameState.get_buildings()
    _expect(buildings.size() == 1 and buildings[0].level == 4, "niveau 4 à l'acte 2")

    _last_reason = &""
    EventBus.building_upgrade_requested.emit(&"desk", Vector2i(0, 0))
    _expect(_last_reason == &"max_level", "niveau 4 maximum à l'acte 2")


func _test_act3_cap_and_level() -> void:
    _load_state(3, 1000000.0, 60.0, PROFILE.act3_revenue)
    var cap := PROFILE.building_caps[2]
    for i in range(cap):
        var cell := Vector2i((i % 8) * 4, (i >> 3) * 4)
        EventBus.placement_confirmed.emit(&"desk", cell)
    _expect(GameState.get_buildings().size() == cap, "plafond acte 3 atteint")

    _last_reason = &""
    EventBus.placement_confirmed.emit(&"desk", Vector2i(30, 30))
    _expect(_last_reason == &"locked", "plafond acte 3 respecté")

    _load_state(3, 1000000.0, 60.0, PROFILE.act3_revenue)
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))
    for i in range(4):
        EventBus.building_upgrade_requested.emit(&"desk", Vector2i(0, 0))
    var buildings := GameState.get_buildings()
    _expect(buildings.size() == 1 and buildings[0].level == 5, "niveau 5 à l'acte 3")

    _last_reason = &""
    EventBus.building_upgrade_requested.emit(&"desk", Vector2i(0, 0))
    _expect(_last_reason == &"max_level", "niveau 5 maximum à l'acte 3")


func _load_state(act: int, cash: float, reputation: float, revenue: float) -> void:
    var data := GameState.get_save_data()
    data["act"] = act
    data["cash"] = cash
    data["reputation"] = reputation
    data["commercial_revenue"] = revenue
    data["victory"] = false
    data["finished"] = false
    data["cash_negative_ticks"] = 0
    data["zero_reputation_ticks"] = 0
    _expect(GameState.load_save_data(data), "chargement acte %d" % act)


func _on_rejected(reason: StringName) -> void:
    _last_reason = reason


func _on_resources(snapshot: Dictionary) -> void:
    _last_snapshot = snapshot


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_progression_act2: %s" % label)

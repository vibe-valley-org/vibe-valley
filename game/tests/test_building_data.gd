extends SceneTree
## Test headless des Resources de bâtiment du profil A.

const BUILDINGS := {
    &"desk": {
        "cost": 300, "production": 60.0, "kind": &"slop", "compute": 4.0,
        "upkeep": 20.0, "act": 1, "max_level": 5, "footprint": Vector2i(2, 2),
    },
    &"rack": {
        "cost": 500, "production": 20.0, "kind": &"compute", "compute": 0.0,
        "upkeep": 30.0, "act": 1, "max_level": 5, "footprint": Vector2i(2, 2),
    },
    &"hub": {
        "cost": 400, "production": 100.0, "kind": &"hub", "compute": 0.0,
        "upkeep": 10.0, "act": 1, "max_level": 5, "footprint": Vector2i(2, 2),
    },
    &"bean": {
        "cost": 250, "production": 0.1, "kind": &"synergy", "compute": 0.0,
        "upkeep": 0.0, "act": 1, "max_level": 1, "footprint": Vector2i(2, 2),
    },
    &"studio": {
        "cost": 1800, "production": 10.0, "kind": &"quality", "compute": 3.0,
        "upkeep": 40.0, "act": 2, "max_level": 1, "footprint": Vector2i(2, 2),
    },
    &"pr": {
        "cost": 1600, "production": 1.5, "kind": &"reputation", "compute": 0.0,
        "upkeep": 30.0, "act": 2, "max_level": 5, "footprint": Vector2i(2, 2),
    },
    &"power": {
        "cost": 1200, "production": 0.15, "kind": &"synergy", "compute": 0.0,
        "upkeep": 15.0, "act": 2, "max_level": 1, "footprint": Vector2i(2, 2),
    },
    &"campus": {
        "cost": 20000, "production": 0.0, "kind": &"none", "compute": 0.0,
        "upkeep": 100.0, "act": 2, "max_level": 1, "footprint": Vector2i(4, 4),
    },
}

var _failures := 0


func _initialize() -> void:
    for id: StringName in BUILDINGS:
        _check_building(id, BUILDINGS[id])

    if _failures > 0:
        push_error("test_building_data: %d erreur(s)" % _failures)
        quit(1)
        return

    print("test_building_data: 8 ressources OK")
    quit(0)


func _check_building(id: StringName, expected: Dictionary) -> void:
    var path := "res://data/buildings/%s.tres" % id
    var building := load(path) as BuildingData
    if building == null:
        _fail("Ressource absente ou invalide : %s" % path)
        return

    _expect(building.id == id, "%s.id" % id)
    _expect(not building.i18n_key.is_empty(), "%s.i18n_key" % id)
    _expect(not building.view_id.is_empty(), "%s.view_id" % id)
    _expect(building.cost == int(expected.cost), "%s.cost" % id)
    _expect(is_equal_approx(building.base_production, expected.production), "%s.base_production" % id)
    _expect(building.production_kind == expected.kind, "%s.production_kind" % id)
    _expect(is_equal_approx(building.compute_consumption, expected.compute), "%s.compute_consumption" % id)
    _expect(is_equal_approx(building.upkeep_per_min, expected.upkeep), "%s.upkeep_per_min" % id)
    _expect(building.unlock_act == int(expected.act), "%s.unlock_act" % id)
    _expect(building.max_level == int(expected.max_level), "%s.max_level" % id)
    _expect(building.footprint == expected.footprint, "%s.footprint" % id)


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _fail(label)


func _fail(label: String) -> void:
    _failures += 1
    push_error("test_building_data: %s" % label)

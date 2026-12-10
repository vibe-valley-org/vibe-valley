extends SceneTree
## Test headless des Resources de bâtiment du profil A.

const BUILDINGS := {
    &"desk": {
        "cost": 300, "production": 60.0, "kind": "slop", "compute": 4.0,
        "upkeep": 20.0, "act": 1, "max_level": 5, "footprint": Vector2i(2, 2),
        "target": &"desk", "bonus": 0.05, "max_count": 2,
    },
    &"rack": {
        "cost": 500, "production": 20.0, "kind": "compute", "compute": 0.0,
        "upkeep": 30.0, "act": 1, "max_level": 5, "footprint": Vector2i(2, 2),
    },
    &"hub": {
        "cost": 400, "production": 100.0, "kind": "hub", "compute": 0.0,
        "upkeep": 10.0, "act": 1, "max_level": 5, "footprint": Vector2i(2, 2),
    },
    &"bean": {
        "cost": 250, "production": 0.0, "kind": "synergy", "compute": 0.0,
        "upkeep": 0.0, "act": 1, "max_level": 1, "footprint": Vector2i(2, 2),
        "target": &"desk", "bonus": 0.1, "max_count": 2,
    },
    &"studio": {
        "cost": 1800, "production": 10.0, "kind": "quality", "compute": 3.0,
        "upkeep": 40.0, "act": 2, "max_level": 1, "footprint": Vector2i(2, 2),
    },
    &"pr": {
        "cost": 1600, "production": 1.5, "kind": "reputation", "compute": 0.0,
        "upkeep": 30.0, "act": 2, "max_level": 5, "footprint": Vector2i(2, 2),
    },
    &"power": {
        "cost": 1200, "production": 0.0, "kind": "synergy", "compute": 0.0,
        "upkeep": 15.0, "act": 2, "max_level": 1, "footprint": Vector2i(2, 2),
        "target": &"rack", "bonus": 0.15, "max_count": 2,
    },
    &"campus": {
        "cost": 20000, "production": 0.0, "kind": "none", "compute": 0.0,
        "upkeep": 100.0, "act": 2, "max_level": 1, "footprint": Vector2i(4, 4),
        "unique": true, "unlock_revenue": 80000.0, "unlock_reputation": 40.0,
    },
}

var _failures := 0
var _seen_ids := {}


func _initialize() -> void:
    for id: StringName in BUILDINGS:
        _check_building(id, BUILDINGS[id])

    _check_library()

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
    _expect(not _seen_ids.has(building.id), "%s.id unique" % id)
    _seen_ids[building.id] = true

    _expect(String(building.i18n_key).begins_with("building."), "%s.i18n_key" % id)
    _expect(not building.view_id.is_empty(), "%s.view_id" % id)
    _expect(building.cost == int(expected.cost), "%s.cost" % id)
    _expect(is_equal_approx(building.base_production, expected.production), "%s.base_production" % id)
    _expect(BuildingData.PRODUCTION_KINDS.has(building.production_kind), "%s.production_kind" % id)
    _expect(building.production_kind == expected.kind, "%s.production_kind valeur" % id)
    _expect(is_equal_approx(building.compute_consumption, expected.compute), "%s.compute_consumption" % id)
    _expect(is_equal_approx(building.upkeep_per_min, expected.upkeep), "%s.upkeep_per_min" % id)
    _expect(building.unlock_act == int(expected.act), "%s.unlock_act" % id)
    _expect(building.max_level == int(expected.max_level), "%s.max_level" % id)
    _expect(building.footprint == expected.footprint, "%s.footprint" % id)
    _expect(building.cost > 0, "%s.cost > 0" % id)
    _expect(building.footprint.x > 0 and building.footprint.y > 0, "%s.footprint positif" % id)
    _expect(building.base_production >= 0.0, "%s.base_production >= 0" % id)
    _expect(building.compute_consumption >= 0.0, "%s.compute_consumption >= 0" % id)
    _expect(building.upkeep_per_min >= 0.0, "%s.upkeep_per_min >= 0" % id)
    _expect(building.unlock_act >= 1, "%s.unlock_act >= 1" % id)
    _expect(building.max_level >= 1, "%s.max_level >= 1" % id)
    _expect(not building.synergy_tags.is_empty(), "%s.synergy_tags" % id)

    _expect(building.synergy_target == expected.get("target", &""), "%s.synergy_target" % id)
    _expect(is_equal_approx(building.synergy_bonus, expected.get("bonus", 0.0)), "%s.synergy_bonus" % id)
    _expect(building.synergy_max_count == int(expected.get("max_count", 0)), "%s.synergy_max_count" % id)
    _expect(building.is_unique == bool(expected.get("unique", false)), "%s.is_unique" % id)
    _expect(is_equal_approx(building.unlock_revenue, expected.get("unlock_revenue", 0.0)), "%s.unlock_revenue" % id)
    _expect(is_equal_approx(building.unlock_reputation, expected.get("unlock_reputation", 0.0)), "%s.unlock_reputation" % id)


func _check_library() -> void:
    var library := load("res://data/buildings/building_library.tres") as BuildingLibrary
    if library == null:
        _fail("building_library.tres absente ou invalide")
        return

    _expect(library.buildings.size() == BUILDINGS.size(), "library: 8 bâtiments")

    var library_ids := {}
    for building in library.buildings:
        if building == null:
            _fail("library: entrée nulle")
            continue
        _expect(not library_ids.has(building.id), "library: id unique %s" % building.id)
        library_ids[building.id] = true
        _expect(library.get_by_id(building.id) == building, "library: get_by_id %s" % building.id)

    for id: StringName in BUILDINGS:
        _expect(library.get_by_id(id) != null, "library: id attendu %s" % id)


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _fail(label)


func _fail(label: String) -> void:
    _failures += 1
    push_error("test_building_data: %s" % label)

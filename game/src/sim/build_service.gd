class_name BuildService
extends RefCounted
## Règles de placement et d'amélioration d'un bâtiment, hors de tout noeud.
##
## Le rendu pré-vérifie une partie des raisons dans `PlacementRules`, ce service
## reste l'autorité : il revérifie tout, débite le cash et pose le bâtiment.
## `GameState` ne fait plus que l'appeler, lire la raison et émettre le signal.

const REASON_OK := &""
const REASON_LOCKED := &"locked"
const REASON_OUT_OF_BOUNDS := &"out_of_bounds"
const REASON_OCCUPIED := &"occupied"
const REASON_ACT_LOCKED := &"act_locked"
const REASON_NOT_ENOUGH_CASH := &"not_enough_cash"
const REASON_MAX_LEVEL := &"max_level"

var sim: SimState
var economy: Economy
var profile: EconomyProfile
var library: BuildingLibrary


func _init(
    p_sim: SimState,
    p_economy: Economy,
    p_profile: EconomyProfile,
    p_library: BuildingLibrary
) -> void:
    sim = p_sim
    economy = p_economy
    profile = p_profile
    library = p_library


## Pose un bâtiment si toutes les règles passent, et débite son coût réel.
##
## Renvoie `{ok, reason, cost, building}`. `cost` est le coût calculé même quand
## le placement échoue, `building` reste null dans ce cas. L'ordre des
## vérifications est celui de `docs/INTERFACES.md` et ne doit pas changer : la
## raison renvoyée est celle du premier refus rencontré.
func try_place(building_id: StringName, cell: Vector2i) -> Dictionary:
    var data := library.get_by_id(building_id)
    if data == null:
        push_error("BuildService: bâtiment inconnu %s" % building_id)
        return _placement_failure(REASON_LOCKED)

    var footprint := data.footprint
    if not SimState.is_placement_in_bounds(cell, footprint, profile.map_size):
        return _placement_failure(REASON_OUT_OF_BOUNDS)
    if not sim.is_area_free(cell, footprint):
        return _placement_failure(REASON_OCCUPIED)
    if sim.act < data.unlock_act:
        return _placement_failure(REASON_ACT_LOCKED)
    if sim.get_buildings().size() >= building_cap():
        return _placement_failure(REASON_LOCKED)
    if data.is_unique and sim.has_building(data.id):
        return _placement_failure(REASON_LOCKED)
    if data.unlock_reputation > 0.0 and sim.reputation < data.unlock_reputation:
        return _placement_failure(REASON_LOCKED)
    if data.unlock_revenue > 0.0 and sim.commercial_revenue < data.unlock_revenue:
        return _placement_failure(REASON_LOCKED)

    var cost := economy.purchase_cost(data, sim.get_purchase_count(data.id))
    if sim.cash < float(cost):
        return _placement_failure(REASON_NOT_ENOUGH_CASH, cost)

    sim.cash -= float(cost)
    var building := sim.add_building(data.id, cell, footprint)
    sim.increment_purchase_count(data.id)
    return {"ok": true, "reason": REASON_OK, "cost": cost, "building": building}


## Monte un bâtiment d'un niveau si toutes les règles passent, et débite le coût.
##
## Renvoie `{ok, reason, cost, level}`. `level` est le niveau atteint quand
## l'amélioration réussit, le niveau courant sinon.
func try_upgrade(building_id: StringName, cell: Vector2i) -> Dictionary:
    var building := sim.get_building_at(cell)
    if building == null or building.id != building_id:
        return _upgrade_failure(REASON_LOCKED, 0)

    var data := library.get_by_id(building_id)
    if data == null:
        return _upgrade_failure(REASON_LOCKED, building.level)

    var max_level := max_level_for(data)
    if building.level >= max_level:
        return _upgrade_failure(REASON_MAX_LEVEL, building.level)

    var cost := economy.upgrade_cost(data, building.level)
    if sim.cash < float(cost):
        return _upgrade_failure(REASON_NOT_ENOUGH_CASH, building.level, cost)

    if not sim.upgrade_building(cell, max_level):
        return _upgrade_failure(REASON_LOCKED, building.level, cost)

    sim.cash -= float(cost)
    return {"ok": true, "reason": REASON_OK, "cost": cost, "level": building.level}


## Index du profil pour l'acte courant, borné aux tableaux du profil.
## Un acte hors profil ne doit pas planter.
func act_index() -> int:
    var last := mini(profile.building_caps.size(), profile.max_levels.size()) - 1
    return clampi(sim.act - 1, 0, last)


## Nombre maximum de bâtiments autorisés pour l'acte courant.
func building_cap() -> int:
    return profile.building_caps[act_index()]


## Plafond de niveau autorisé pour l'acte courant.
func max_level_for_act() -> int:
    return profile.max_levels[act_index()]


## Plafond réel d'un bâtiment : plafond absolu croisé avec celui de l'acte.
func max_level_for(data: BuildingData) -> int:
    return mini(data.max_level, max_level_for_act())


func _placement_failure(reason: StringName, cost: int = 0) -> Dictionary:
    return {"ok": false, "reason": reason, "cost": cost, "building": null}


func _upgrade_failure(reason: StringName, level: int, cost: int = 0) -> Dictionary:
    return {"ok": false, "reason": reason, "cost": cost, "level": level}

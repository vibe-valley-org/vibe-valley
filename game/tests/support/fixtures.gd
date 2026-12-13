class_name TestFixtures
extends RefCounted
## Fabriques partagées par les tests headless de simulation.
##
## Les tests existants ne s'en servent pas encore : la PR de migration les
## branchera dessus. Les helpers reprennent les recettes déjà recopiées dans
## `test_economy_loop.gd` (configuration par défaut, placement dans la
## bibliothèque, avance de N ticks).

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")


## SimState configurée, par défaut avec `res://data/sim_config.tres`.
static func new_sim(config: SimConfig = null) -> SimState:
    var sim := SimState.new()
    sim.apply_config(config if config != null else CONFIG)
    return sim


## Economie adossée au profil de production et à la bibliothèque de bâtiments.
static func new_economy() -> Economy:
    return Economy.new(PROFILE, LIBRARY)


## Pose un bâtiment de la bibliothèque à la cellule et au niveau demandés.
static func place(
    sim: SimState, building_id: StringName, cell: Vector2i, level: int = 1
) -> void:
    var data := LIBRARY.get_by_id(building_id)
    sim.add_building(building_id, cell, data.footprint, level)


## Avance la simulation de `ticks` pas de temps.
static func advance(sim: SimState, economy: Economy, ticks: int) -> void:
    for i in range(ticks):
        sim.advance_tick(economy)

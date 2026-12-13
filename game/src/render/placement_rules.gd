class_name PlacementRules
extends RefCounted
## Validation locale d'un placement, avant l'arbitrage de la simulation.
##
## Le rendu pré-vérifie les quatre raisons listées dans `docs/INTERFACES.md` :
## hors carte, case occupée, acte verrouillé et cash insuffisant. Les bornes et
## l'occupation viennent des primitives de `SimState` : le rendu dépend de la
## simulation, jamais l'inverse. La simulation reste l'autorité et peut refuser
## avec `placement_rejected`.

const REASON_OK := &""


static func validate(
    data: BuildingData,
    cell: Vector2i,
    grid: GridMath,
    buildings: Array,
    cash: float,
    act: int,
    cost: int
) -> StringName:
    if not SimState.is_placement_in_bounds(cell, data.footprint, grid.map_size):
        return &"out_of_bounds"
    if not is_area_free(cell, data.footprint, buildings):
        return &"occupied"
    if act < data.unlock_act:
        return &"act_locked"
    if cash < float(cost):
        return &"not_enough_cash"
    return REASON_OK


## Délègue à `SimState.is_area_free_in`, pour ne pas dupliquer l'occupation.
static func is_area_free(cell: Vector2i, footprint: Vector2i, buildings: Array) -> bool:
    return SimState.is_area_free_in(cell, footprint, buildings)

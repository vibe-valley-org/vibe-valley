class_name SimClock
extends RefCounted
## Horloge fixe de la simulation.
##
## Le tick est fixe : 10 ticks par seconde simulée, soit 0,1 seconde par tick.
## Sans état : uniquement des conversions entre secondes, minutes et ticks.

const TICKS_PER_SECOND := 10
const DT_SECONDS := 0.1


## Nombre entier de ticks couvert par `seconds`, arrondi vers le bas comme
## `int()` : une durée de 12,7 s vaut 127 ticks.
static func ticks_for_seconds(seconds: float) -> int:
    return int(seconds * TICKS_PER_SECOND)


## Durée en minutes simulées de `ticks` ticks.
static func minutes_for_ticks(ticks: int) -> float:
    return float(ticks) * DT_SECONDS / 60.0

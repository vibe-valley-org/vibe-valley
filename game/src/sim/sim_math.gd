class_name SimMath
extends RefCounted
## Règles numériques partagées par la simulation.
##
## Sans état et sans noeud Godot : uniquement des fonctions statiques pures.

## Arrondi monétaire du GDD : round10(x) = 10 * ceil(x / 10).
##
## L'epsilon absorbe le bruit flottant : un coût à 2000,0000001 doit rester
## 2000 et non glisser à 2010 après la division par 10.
static func round10(value: float) -> float:
    return ceil((value - 0.00000001) / 10.0) * 10.0

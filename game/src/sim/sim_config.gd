class_name SimConfig
extends Resource
## Paramètres de démarrage d'une run. Aucune valeur de gameplay dans le code.

@export var start_cash: float = 1800.0
@export var start_reputation: float = 60.0
@export var start_hype: float = 0.0
@export var start_slop_meter: int = 50
@export var seed: int = 0


func to_dictionary() -> Dictionary:
    return {
        "start_cash": start_cash,
        "start_reputation": start_reputation,
        "start_hype": start_hype,
        "start_slop_meter": start_slop_meter,
        "seed": seed,
    }

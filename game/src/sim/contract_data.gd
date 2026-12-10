class_name ContractData
extends Resource
## Données statiques d'un modèle de contrat du profil A.

@export var id: StringName = &""
@export var i18n_key: StringName = &""
@export var slot: int = 0

@export var act_min: int = 1
@export var duration_s: float = 120.0
@export var fraction: float = 0.6

@export var min_quality: float = 0.0
@export var min_reputation: float = 0.0
## Borne haute exclusive, utilisée par l'audit (`R < 50`).
@export var max_reputation: float = 101.0
@export var min_hype: float = 0.0

@export var bonus_rate: float = 0.15
@export var hype_reward: float = 5.0
@export var reputation_success: float = 1.0
@export var reputation_failure: float = 3.0


func is_available(act: int, reputation: float, hype: float) -> bool:
    if act < act_min:
        return false
    if reputation < min_reputation:
        return false
    if reputation >= max_reputation:
        return false
    if hype < min_hype:
        return false
    return true


func locked_reason(act: int, reputation: float, hype: float) -> StringName:
    if act < act_min:
        return &"act_locked"
    if reputation < min_reputation:
        return &"not_enough_reputation"
    if reputation >= max_reputation:
        return &"reputation_too_high"
    if hype < min_hype:
        return &"not_enough_hype"
    return &""

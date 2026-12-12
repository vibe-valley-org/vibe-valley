class_name EconomyProfile
extends Resource
## Constantes du profil A. Aucune valeur de formule n'est écrite dans le code.

@export var id: StringName = &"A"
@export var economy_version: String = "A-1"
@export var map_size: Vector2i = Vector2i(32, 32)

@export var price_base: float = 10.0
@export var market_size: float = 134200.0
@export var ipo_share: float = 50.0
@export var ipo_min_reputation: float = 10.0

@export var demand_by_act: Array[float] = [1200.0, 3500.0, 10000.0]

@export var quality_base: float = 90.0
@export var quality_slope: float = 0.6
@export var studio_quality_bonus: float = 10.0
@export var studio_quality_cap: float = 20.0

@export var volume_intercept: float = 0.75
@export var volume_slope: float = 0.005

@export var price_quality_intercept: float = 0.6
@export var price_quality_divisor: float = 150.0

@export var demand_hype_slope: float = 0.005
@export var demand_reputation_intercept: float = 0.5
@export var demand_reputation_divisor: float = 120.0

@export var hype_half_life_seconds: float = 90.0
@export var hype_per_unit: float = 0.01

@export var reputation_quality_center: float = 60.0
@export var reputation_quality_divisor: float = 15.0

@export var production_growth: float = 1.6
@export var upkeep_growth: float = 1.35
@export var upgrade_cost_growth: float = 2.6

@export var building_caps: Array[int] = [12, 24, 40]
@export var max_levels: Array[int] = [2, 4, 5]

@export var act2_revenue: float = 15000.0
@export var act3_revenue: float = 80000.0
@export var act3_min_reputation: float = 40.0

@export var inflation: float = 1.15
@export var fail_negative_cash_seconds: float = 60.0
@export var fail_zero_reputation_seconds: float = 120.0
@export var event_gravity: float = 0.5

## Les events à choix suspendent la partie jusqu'à `event_choice_made`.
## Désactivé tant que l'interface de choix (#55) n'est pas livrée.
@export var choice_events_enabled: bool = false

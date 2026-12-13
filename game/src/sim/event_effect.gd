class_name EventEffect
extends Resource
## Effet d'un event. Les multiplicateurs inférieurs à 1 subissent la gravité.

@export_enum(
    "none",
    "production_multiplier",
    "compute_multiplier",
    "demand_multiplier",
    "quality_bonus",
    "hype",
    "reputation",
    "fine",
    "subsidy",
    "burnout"
)
var kind: String = "none"
@export var value: float = 0.0
@export var duration_s: float = 0.0
@export_enum("none", "reputation_below", "reputation_below_without_pr2")
var condition_kind: String = "none"
@export var condition_value: float = 0.0

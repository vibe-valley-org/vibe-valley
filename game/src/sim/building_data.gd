class_name BuildingData
extends Resource
## Données statiques d'un bâtiment.
##
## Aucune valeur de gameplay n'est écrite dans le code : tout vient des
## Resources `.tres` de `game/data/buildings/`.

const PRODUCTION_KINDS := [
    "none", "slop", "compute", "hub", "quality", "reputation", "synergy",
]

@export var id: StringName = &""
@export var i18n_key: StringName = &""
@export var view_id: StringName = &""

@export var cost: int = 0
## Valeur principale selon `production_kind` : slops/min, UC/min, débit de hub,
## points de qualité, réputation/min ou bonus de synergie.
@export var base_production: float = 0.0
@export_enum("none", "slop", "compute", "hub", "quality", "reputation", "synergy")
var production_kind: String = "none"

@export var compute_consumption: float = 0.0
@export var upkeep_per_min: float = 0.0

@export var unlock_act: int = 1
@export var unlock_revenue: float = 0.0
@export var unlock_reputation: float = 0.0
## Plafond absolu. Le plafond par acte (2, 4, 5) est appliqué par la progression.
@export var max_level: int = 1

@export var footprint: Vector2i = Vector2i(2, 2)
## Tags de synergie portés par ce bâtiment.
@export var synergy_tags: Array[StringName] = []
## Type de bâtiment qui reçoit le bonus de synergie.
@export var synergy_target: StringName = &""
## Bonus par voisin actif, par exemple 0.10 pour +10 %.
@export var synergy_bonus: float = 0.0
## Nombre maximum de voisins comptés.
@export var synergy_max_count: int = 0

@export var is_unique: bool = false

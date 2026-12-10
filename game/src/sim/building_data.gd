class_name BuildingData
extends Resource
## Données statiques d'un bâtiment.
##
## Aucune valeur de gameplay n'est écrite dans le code : tout vient des
## Resources `.tres` de `game/data/buildings/`.

@export var id: StringName = &""
@export var i18n_key: StringName = &""
@export var view_id: StringName = &""

@export var cost: int = 0
## Valeur principale selon `production_kind` : slops/min, UC/min, débit de hub,
## points de qualité, réputation/min ou bonus de synergie.
@export var base_production: float = 0.0
## `slop`, `compute`, `hub`, `quality`, `reputation`, `synergy` ou `none`.
@export var production_kind: StringName = &"none"

@export var compute_consumption: float = 0.0
@export var upkeep_per_min: float = 0.0

@export var unlock_act: int = 1
@export var unlock_revenue: float = 0.0
@export var unlock_reputation: float = 0.0
@export var max_level: int = 1

@export var footprint: Vector2i = Vector2i(2, 2)
## Tags de synergie portés par ce bâtiment, par exemple `desk`, `bean` ou `power`.
@export var synergy_tags: Array[StringName] = []

@export var is_unique: bool = false

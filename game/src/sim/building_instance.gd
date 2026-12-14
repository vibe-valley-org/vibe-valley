class_name BuildingInstance
extends RefCounted
## Instance d'un bâtiment dans une run.
##
## Les données statiques restent dans `BuildingData`. Cette classe ne garde que
## l'état de la copie placée.

var id: StringName = &""
var cell: Vector2i = Vector2i.ZERO
var footprint: Vector2i = Vector2i(2, 2)
var level: int = 1
var active: bool = true
var burnout: bool = false
var sleep_after_burnout: bool = false


func _init(
    p_id: StringName = &"",
    p_cell: Vector2i = Vector2i.ZERO,
    p_footprint: Vector2i = Vector2i(2, 2),
    p_level: int = 1,
    p_active: bool = true
) -> void:
    id = p_id
    cell = p_cell
    footprint = p_footprint
    level = p_level
    active = p_active


func covers(p_cell: Vector2i) -> bool:
    return (
        p_cell.x >= cell.x
        and p_cell.x < cell.x + footprint.x
        and p_cell.y >= cell.y
        and p_cell.y < cell.y + footprint.y
    )


func overlaps(p_cell: Vector2i, p_footprint: Vector2i) -> bool:
    return (
        cell.x < p_cell.x + p_footprint.x
        and cell.x + footprint.x > p_cell.x
        and cell.y < p_cell.y + p_footprint.y
        and cell.y + footprint.y > p_cell.y
    )

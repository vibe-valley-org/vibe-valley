class_name GridMath
extends RefCounted
## Conversions entre les cases de la grille et le repère monde.
##
## Une case fait 2 m et la carte compte `map_size` cases, centrée sur l'origine.
## La case (0, 0) est au nord-ouest : x vers l'est, y vers le sud. Aucun noeud
## Godot ici, la classe reste testable en headless.

const CELL_SIZE := 2.0

var map_size := Vector2i(32, 32)


func _init(p_map_size := Vector2i(32, 32)) -> void:
    map_size = p_map_size


## Centre d'une case sur le plan du sol.
func cell_center(cell: Vector2i) -> Vector3:
    var origin := _origin()
    return Vector3(
        origin.x + (float(cell.x) + 0.5) * CELL_SIZE,
        0.0,
        origin.z + (float(cell.y) + 0.5) * CELL_SIZE
    )


## Centre de l'emprise entière d'un bâtiment posé sur `cell`.
func footprint_center(cell: Vector2i, footprint: Vector2i) -> Vector3:
    var center := cell_center(cell)
    return Vector3(
        center.x + (float(footprint.x) - 1.0) * CELL_SIZE * 0.5,
        0.0,
        center.z + (float(footprint.y) - 1.0) * CELL_SIZE * 0.5
    )


## Case sous un point du plan du sol, sans contrôle de bornes.
func cell_at(point: Vector3) -> Vector2i:
    var origin := _origin()
    return Vector2i(
        floori((point.x - origin.x) / CELL_SIZE),
        floori((point.z - origin.z) / CELL_SIZE)
    )


## Vraie si l'emprise tient entièrement dans la carte.
func is_in_bounds(cell: Vector2i, footprint := Vector2i.ONE) -> bool:
    return (
        cell.x >= 0
        and cell.y >= 0
        and cell.x + footprint.x <= map_size.x
        and cell.y + footprint.y <= map_size.y
    )


## Demi-étendue de la carte en mètres.
func half_extent() -> Vector2:
    return Vector2(map_size) * CELL_SIZE * 0.5


func _origin() -> Vector3:
    var half := half_extent()
    return Vector3(-half.x, 0.0, -half.y)

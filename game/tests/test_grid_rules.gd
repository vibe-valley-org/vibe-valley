extends SceneTree
## Test headless des primitives de bornes et d'occupation de `SimState`.
##
## Vérifie que le rendu et la simulation partagent la même règle : `GridMath`
## et `PlacementRules` doivent répondre exactement comme les primitives de
## `SimState`, sur les quatre coins et plusieurs tailles de carte. Aucun noeud,
## aucun autoload.

const MAP_SIZES: Array[Vector2i] = [Vector2i(32, 32), Vector2i(12, 8)]
const FOOTPRINTS: Array[Vector2i] = [Vector2i.ONE, Vector2i(2, 2), Vector2i(4, 4)]

var _failures := 0


func _initialize() -> void:
    _test_bounds_against_grid_math()
    _test_bound_edges()
    _test_area_free()

    if _failures > 0:
        push_error("test_grid_rules: %d erreur(s)" % _failures)
        quit(1)
        return
    print("Règles de grille: PASS")
    quit(0)


func _check(condition: bool, message: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("Règles de grille: " + message)


## Les quatre coins et leurs voisins immédiats, pour chaque couple carte/emprise.
func _test_bounds_against_grid_math() -> void:
    for map_size in MAP_SIZES:
        var grid := GridMath.new(map_size)
        for footprint in FOOTPRINTS:
            var max_cell := map_size - footprint
            var corners: Array[Vector2i] = [
                Vector2i.ZERO,
                Vector2i(max_cell.x, 0),
                Vector2i(0, max_cell.y),
                max_cell,
            ]
            for corner in corners:
                _check(
                    SimState.is_placement_in_bounds(corner, footprint, map_size),
                    "coin %s accepté en %s sur %s" % [corner, footprint, map_size]
                )
                _check(
                    SimState.is_placement_in_bounds(corner, footprint, map_size)
                    == grid.is_in_bounds(corner, footprint),
                    "coin %s identique à grid_math en %s sur %s" % [corner, footprint, map_size]
                )
                var beyond_x := corner + Vector2i(1, 0)
                var beyond_y := corner + Vector2i(0, 1)
                if beyond_x.x + footprint.x > map_size.x:
                    _check(
                        SimState.is_placement_in_bounds(beyond_x, footprint, map_size)
                        == grid.is_in_bounds(beyond_x, footprint),
                        "débordement est de %s identique à grid_math" % beyond_x
                    )
                    _check(
                        not SimState.is_placement_in_bounds(beyond_x, footprint, map_size),
                        "débordement est de %s refusé" % beyond_x
                    )
                if beyond_y.y + footprint.y > map_size.y:
                    _check(
                        SimState.is_placement_in_bounds(beyond_y, footprint, map_size)
                        == grid.is_in_bounds(beyond_y, footprint),
                        "débordement sud de %s identique à grid_math" % beyond_y
                    )
                    _check(
                        not SimState.is_placement_in_bounds(beyond_y, footprint, map_size),
                        "débordement sud de %s refusé" % beyond_y
                    )


## Cas limites nommés : négatifs, emprise plus grande que la carte, emprise 1 x 1.
func _test_bound_edges() -> void:
    var map_size := Vector2i(12, 8)
    var grid := GridMath.new(map_size)

    var negative_cells: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]
    for cell in negative_cells:
        _check(
            not SimState.is_placement_in_bounds(cell, Vector2i.ONE, map_size),
            "case négative %s refusée" % cell
        )
        _check(
            SimState.is_placement_in_bounds(cell, Vector2i.ONE, map_size)
            == grid.is_in_bounds(cell),
            "case négative %s identique à grid_math" % cell
        )
    _check(
        not SimState.is_placement_in_bounds(Vector2i.ZERO, Vector2i(13, 8), map_size),
        "emprise plus large que la carte refusée"
    )
    _check(
        not SimState.is_placement_in_bounds(Vector2i.ZERO, Vector2i(12, 9), map_size),
        "emprise plus haute que la carte refusée"
    )
    _check(
        SimState.is_placement_in_bounds(Vector2i(11, 7), Vector2i.ONE, map_size)
        == grid.is_in_bounds(Vector2i(11, 7)),
        "dernière case de la carte identique à grid_math"
    )


func _test_area_free() -> void:
    var buildings: Array = [BuildingInstance.new(&"desk", Vector2i(4, 4), Vector2i(2, 2))]

    var overlapping: Array[Vector2i] = [Vector2i(4, 4), Vector2i(5, 4), Vector2i(5, 5), Vector2i(4, 5)]
    for cell in overlapping:
        _check(
            not SimState.is_area_free_in(cell, Vector2i(2, 2), buildings),
            "chevauchement refusé en %s" % cell
        )
    var neighbours: Array[Vector2i] = [Vector2i(2, 4), Vector2i(6, 4), Vector2i(4, 2), Vector2i(4, 6)]
    for cell in neighbours:
        _check(
            SimState.is_area_free_in(cell, Vector2i(2, 2), buildings),
            "emprise voisine acceptée en %s" % cell
        )
    _check(
        SimState.is_area_free_in(Vector2i(6, 4), Vector2i(2, 2), buildings)
        == PlacementRules.is_area_free(Vector2i(6, 4), Vector2i(2, 2), buildings),
        "PlacementRules identique à SimState sur une case libre"
    )
    _check(
        SimState.is_area_free_in(Vector2i(5, 5), Vector2i(2, 2), buildings)
        == PlacementRules.is_area_free(Vector2i(5, 5), Vector2i(2, 2), buildings),
        "PlacementRules identique à SimState sur une case occupée"
    )

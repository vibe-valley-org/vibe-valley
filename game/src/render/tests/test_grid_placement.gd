extends SceneTree
## Test headless de la grille, des règles de placement et de la scène principale.

const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")

var _failures := 0


func _initialize() -> void:
    _run.call_deferred()


func _check(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error("Grille et placement: " + message)


func _run() -> void:
    _test_conversions()
    _test_bounds()
    _test_rules()
    await _test_scene()
    print("Grille et placement: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
    quit(_failures)


func _test_conversions() -> void:
    var grid := GridMath.new(Vector2i(32, 32))

    _check(
        grid.cell_center(Vector2i(0, 0)).is_equal_approx(Vector3(-31.0, 0.0, -31.0)),
        "centre de la case (0, 0)"
    )
    _check(
        grid.cell_center(Vector2i(31, 31)).is_equal_approx(Vector3(31.0, 0.0, 31.0)),
        "centre de la case (31, 31)"
    )
    _check(grid.cell_at(Vector3(-31.0, 0.0, -31.0)) == Vector2i(0, 0), "aller-retour sur (0, 0)")
    _check(grid.cell_at(Vector3(31.0, 0.0, 31.0)) == Vector2i(31, 31), "aller-retour sur (31, 31)")
    _check(grid.cell_at(Vector3(-32.0, 0.0, -32.0)) == Vector2i(0, 0), "coin de la première case")
    _check(grid.cell_at(Vector3(-32.5, 0.0, -32.0)) == Vector2i(-1, 0), "hors carte au nord")
    _check(
        grid.footprint_center(Vector2i(4, 6), Vector2i(2, 2)).is_equal_approx(
            Vector3(-22.0, 0.0, -18.0)
        ),
        "centre d'une emprise 2 x 2"
    )
    _check(
        grid.footprint_center(Vector2i(4, 6), Vector2i.ONE).is_equal_approx(
            grid.cell_center(Vector2i(4, 6))
        ),
        "emprise 1 x 1 au centre de la case"
    )


func _test_bounds() -> void:
    var grid := GridMath.new(Vector2i(32, 32))

    _check(grid.is_in_bounds(Vector2i(0, 0), Vector2i(2, 2)), "première emprise dans la carte")
    _check(grid.is_in_bounds(Vector2i(30, 30), Vector2i(2, 2)), "dernière emprise 2 x 2")
    _check(not grid.is_in_bounds(Vector2i(31, 31), Vector2i(2, 2)), "emprise 2 x 2 hors carte")
    _check(grid.is_in_bounds(Vector2i(31, 31)), "dernière case 1 x 1")
    _check(not grid.is_in_bounds(Vector2i(-1, 0)), "case négative refusée")


func _test_rules() -> void:
    var grid := GridMath.new(Vector2i(32, 32))
    var desk := LIBRARY.get_by_id(&"desk")
    if desk == null:
        _check(false, "bâtiment desk introuvable")
        return

    var buildings: Array = []
    _check(
        PlacementRules.validate(desk, Vector2i(0, 0), grid, buildings, 1000.0, 1, 300)
        == PlacementRules.REASON_OK,
        "placement libre accepté"
    )
    _check(
        PlacementRules.validate(desk, Vector2i(31, 31), grid, buildings, 1000.0, 1, 300)
        == &"out_of_bounds",
        "hors carte refusé"
    )
    _check(
        PlacementRules.validate(desk, Vector2i(0, 0), grid, buildings, 1000.0, 0, 300)
        == &"act_locked",
        "acte verrouillé refusé"
    )
    _check(
        PlacementRules.validate(desk, Vector2i(0, 0), grid, buildings, 10.0, 1, 300)
        == &"not_enough_cash",
        "cash insuffisant refusé"
    )

    buildings.append(BuildingInstance.new(&"desk", Vector2i(4, 4), Vector2i(2, 2)))
    _check(
        PlacementRules.validate(desk, Vector2i(4, 4), grid, buildings, 1000.0, 1, 300)
        == &"occupied",
        "case occupée refusée"
    )
    _check(
        PlacementRules.validate(desk, Vector2i(5, 5), grid, buildings, 1000.0, 1, 300)
        == &"occupied",
        "chevauchement partiel refusé"
    )
    _check(
        PlacementRules.validate(desk, Vector2i(6, 4), grid, buildings, 1000.0, 1, 300)
        == PlacementRules.REASON_OK,
        "emprise voisine acceptée"
    )


func _test_scene() -> void:
    var main := load("res://scenes/main.tscn").instantiate() as Node
    root.add_child(main)
    await process_frame

    var grid_view := main.get_node_or_null("GridView")
    var placement := main.get_node_or_null("Placement")
    _check(grid_view != null, "noeud GridView présent")
    _check(grid_view != null and grid_view.get_node_or_null("Lines") != null, "maillage de grille généré")
    _check(placement != null, "noeud Placement présent")
    _check(placement != null and placement.get_node_or_null("Ghost") != null, "ghost présent")

    var bus := root.get_node_or_null("/root/EventBus")
    _check(bus != null, "EventBus disponible")
    if bus != null and placement != null:
        bus.emit_signal(&"build_mode_requested", &"desk")
        _check(placement.is_building(), "entrée en mode placement sur build_mode_requested")
        bus.emit_signal(&"build_mode_cancelled")
        _check(not placement.is_building(), "sortie du mode sur build_mode_cancelled")
        _check(not placement.get_node("Ghost").visible, "ghost masqué après annulation")

    main.queue_free()
    await process_frame

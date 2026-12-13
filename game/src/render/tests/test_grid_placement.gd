extends SceneTree
## Test headless de la grille, des règles de placement et de la scène principale.

const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")
const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")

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

    var grid_view := main.get_node_or_null("GridView") as GridView
    var placement := main.get_node_or_null("Placement") as PlacementController
    _check(grid_view != null, "noeud GridView présent")
    _check(grid_view != null and grid_view.get_node_or_null("Lines") != null, "maillage de grille généré")
    _check(placement != null, "noeud Placement présent")
    _check(placement != null and placement.get_node_or_null("Ghost") != null, "ghost présent")
    _test_hud_blocks_mouse(main)

    var bus := root.get_node_or_null("/root/EventBus")
    var state := root.get_node_or_null("/root/GameState")
    _check(bus != null, "EventBus disponible")
    _check(state != null, "GameState disponible")
    if bus != null and state != null and placement != null:
        bus.emit_signal(&"build_mode_requested", &"desk")
        _check(placement.is_building(), "entrée en mode placement sur build_mode_requested")
        bus.emit_signal(&"build_mode_cancelled")
        _check(not placement.is_building(), "sortie du mode sur build_mode_cancelled")
        _check(not placement.get_node("Ghost").visible, "ghost masqué après annulation")
        _check(not placement.has_cell(), "case oubliée après annulation")
        await _test_preview(bus, state, placement)
        await _test_camera_move(main, placement)

    main.queue_free()
    await process_frame


func _test_preview(bus: Node, state: Node, placement: PlacementController) -> void:
    state.request_new_run(1)
    _check(state.get_purchase_cost(&"desk") == 300, "coût initial du bureau")
    placement.begin(&"desk")

    placement._set_hover_point(Vector3(1.0, 0.0, 1.0))
    _check(placement.get_preview_cell() == Vector2i(16, 16), "case calculée sur une case libre")
    _check(placement.is_valid(), "ghost valide sur une case libre")
    _check(placement.get_cost() == 300, "coût affiché avant achat")

    placement._set_hover_point(Vector3(100.0, 0.0, 100.0))
    _check(placement.has_cell(), "case connue hors carte")
    _check(not placement.is_valid(), "ghost rouge hors carte")
    _check(placement.get_node("Ghost").visible, "ghost affiché hors carte")
    _check(not placement.get_node("HoverCell").visible, "surbrillance masquée hors carte")
    var placed_before: int = state.get_buildings().size()
    placement._confirm()
    _check(state.get_buildings().size() == placed_before, "aucun placement hors carte")

    placement._clear_preview()
    _check(not placement.has_cell(), "case oubliée sans point au sol")
    _check(not placement.get_node("Ghost").visible, "ghost masqué sans point au sol")
    placement._confirm()
    _check(state.get_buildings().size() == placed_before, "aucun placement sans case courante")
    bus.emit_signal(&"resources_changed", state.get_snapshot())
    _check(not placement.get_node("Ghost").visible, "pas de résurrection du ghost après resources_changed")

    placement._set_hover_point(Vector3(1.0, 0.0, 1.0))
    placement._confirm()
    _check(state.get_buildings().size() == placed_before + 1, "placement confirmé sur une case libre")
    _check(not placement.is_valid(), "case devenue occupée refusée")
    _check(placement.get_cost() == 350, "coût après une copie")

    placement._set_hover_point(Vector3(5.0, 0.0, 5.0))
    _check(placement.is_valid(), "case voisine libre acceptée")
    placement._confirm()
    _check(state.get_buildings().size() == placed_before + 2, "second placement confirmé")
    _check(placement.get_cost() == 400, "coût après deux copies")
    _test_reject_reason(bus, placement)

    placement.cancel()


## Un refus doit rester affiché tant que sa cause persiste, avec sa raison traduite.
func _test_reject_reason(bus: Node, placement: PlacementController) -> void:
    var reason_label := placement.get_node_or_null("Reason") as Label3D
    _check(reason_label != null, "label de raison présent")
    if reason_label == null:
        return
    var ghost := placement.get_node_or_null("Ghost") as MeshInstance3D

    placement._set_hover_point(Vector3(1.0, 0.0, 1.0))
    _check(reason_label.visible, "raison affichée sur une case occupée")
    _check(reason_label.text != "ui.reason.occupied", "raison locale traduite")

    bus.emit_signal(&"placement_rejected", &"locked")
    _check(not placement.is_valid(), "refus de la simulation maintenu après le signal")
    _check(reason_label.visible, "raison de la simulation affichée")
    _check(reason_label.text == TranslationServer.translate(&"ui.reason.locked"), "raison traduite")
    if ghost != null and ghost.material_override is StandardMaterial3D:
        var material := ghost.material_override as StandardMaterial3D
        _check(material.albedo_color == placement.REJECT_COLOR, "ghost maintenu en couleur de refus")

    placement._set_hover_point(Vector3(9.0, 0.0, 9.0))
    _check(
        placement._reject_reason == PlacementRules.REASON_OK,
        "changement de case lève le refus de la simulation"
    )
    _check(placement._ghost_color() != placement.REJECT_COLOR, "le ghost quitte la couleur de refus")
    _check(
        reason_label.visible == (placement._active_reason() != PlacementRules.REASON_OK),
        "la raison reste affichée tant qu'elle persiste"
    )


func _test_camera_move(main: Node, placement: PlacementController) -> void:
    var rig := main.get_node_or_null("CameraRig") as Node3D
    _check(rig != null, "rig de caméra présent")
    if rig == null:
        return
    placement.begin(&"desk")
    placement._update_hover(Vector2(640.0, 360.0))
    _check(placement.has_cell(), "survol connu avant le déplacement de caméra")
    var before: Vector2i = placement.get_preview_cell()

    rig.pan(Vector2(18.0, 0.0))
    await process_frame
    await process_frame

    var screen := placement.get_viewport().get_mouse_position()
    var camera := main.get_node_or_null("CameraRig/Camera3D") as Camera3D
    var grid := GridMath.new(PROFILE.map_size)
    var expected: Variant = GridProjection.cell_at_screen(camera, screen, grid)
    var point: Variant = GridProjection.point_at_screen(camera, screen)
    _check(expected != null, "la projection touche le sol sous la souris")
    _check(
        point != null and grid.cell_at(point) == expected,
        "point et case de la projection concordent"
    )
    _check(placement.has_cell(), "survol conservé après le déplacement de caméra")
    _check(
        placement.get_preview_cell() == expected,
        "case de survol recalculée sous la souris après un déplacement de caméra"
    )
    _check(placement.get_preview_cell() != before, "la case de survol a bien changé de position")
    placement.cancel()


## Les panneaux du HUD doivent intercepter la souris pour que
## `gui_get_hovered_control` bloque un placement sous le HUD.
func _test_hud_blocks_mouse(main: Node) -> void:
    var hud := main.get_node_or_null("HUD")
    _check(hud != null, "HUD présent")
    if hud == null:
        return
    for panel_name in ["TopBar", "HintPill"]:
        var panel := hud.get_node_or_null(panel_name) as Control
        _check(panel != null, "panneau %s présent" % panel_name)
        if panel != null:
            _check(
                panel.mouse_filter != Control.MOUSE_FILTER_IGNORE,
                "panneau %s intercepte la souris" % panel_name
            )

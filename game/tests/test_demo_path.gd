extends SceneTree

var _failures := 0

func _initialize() -> void:
    _run.call_deferred()

func _check(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error(label)

func _click(position: Vector2) -> void:
    var motion := InputEventMouseMotion.new()
    motion.position = position
    root.push_input(motion, true)
    for pressed in [true, false]:
        var event := InputEventMouseButton.new()
        event.position = position
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = pressed
        root.push_input(event, true)

func _building_views(main: Node) -> int:
    var total := 0
    for child in main.get_node("PlacedBuildings").get_children():
        if child.has_meta(&"building_id"):
            total += 1
    return total


func _escape() -> void:
    for pressed in [true, false]:
        var event := InputEventKey.new()
        event.keycode = KEY_ESCAPE
        event.pressed = pressed
        root.push_input(event, true)

func _capture(name: String) -> void:
    if DisplayServer.get_name() == "headless":
        return
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(OS.get_environment("VV_CAPTURES").path_join(name + ".png"))

func _run() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    var state := root.get_node("GameState")
    var save := root.get_node("SaveManager")
    save.base_dir = "user://test_demo_" + str(OS.get_process_id())
    root.add_child(main)
    await process_frame
    var menu := main.get_node("GameMenu")
    var buildings := main.get_node("BuildingPanel")
    var placement := main.get_node("Placement")
    var saves := main.get_node("SavePanel")
    await process_frame
    await _capture("titre")
    var start := menu._title_panel.get_child(0).get_child(1) as Button
    _click(start.get_global_rect().get_center())
    _check(menu._started, "Nouvelle partie par clic")
    await process_frame
    # La run s'ouvre sur une carte d'histoire : le joueur la passe avant de construire.
    var story := main.get_node("StoryPanel")
    story._skip_all()
    await process_frame
    _check(not story.is_open(), "Histoire passee")
    _click(buildings._toggle.get_global_rect().get_center())
    await process_frame
    _check(buildings._panel.visible, "Panneau ouvert par clic")
    await _capture("construction")
    _escape()
    _check(not buildings._panel.visible and not menu._pause_panel.visible, "Échap ferme la construction avant la pause")
    var camera: Camera3D = main.get_node("CameraRig/Camera3D")
    for entry in [[&"desk", -6.0], [&"rack", -2.0], [&"hub", 2.0]]:
        _click(buildings._toggle.get_global_rect().get_center())
        await process_frame
        var card: Button = buildings._cards[entry[0]]
        _click(card.get_global_rect().get_center())
        _check(placement.is_building(), "Mode placement : " + str(entry[0]))
        _click(camera.unproject_position(Vector3(entry[1], 0, 0)))
        await process_frame
    _check(state.get_buildings().size() == 3, "Trois bâtiments placés")
    _check(_building_views(main) == 3, "Trois vues 3D visibles")
    _escape()
    _check(not placement.is_building(), "Échap quitte le placement")
    var contracts := main.get_node("ContractPanel")
    _click(contracts._toggle.get_global_rect().get_center())
    await process_frame
    _check(contracts._panel.visible, "Contrats ouverts par clic")
    await _capture("contrats")
    _escape()
    _check(not contracts._panel.visible and not menu._pause_panel.visible, "Échap ferme les contrats avant la pause")
    for i in range(600):
        state._on_tick()
    var before: Dictionary = state.get_snapshot()
    print("Acte 1, ventes/min : ", before.sold_per_min, ", recettes/min : ", before.revenue_per_min, ", charges/min : ", before.upkeep_per_min)
    await _capture("boucle-acte-1")
    _check(before.slop_per_min > 0 and before.sold_per_min > 0, "Production et ventes actives")
    _check(before.commercial_revenue > 0, "Recettes commerciales positives")
    var onboarding := main.get_node("Onboarding")
    _check(onboarding._step == 4, "Cinquième étape du tutoriel")
    _click(contracts._toggle.get_global_rect().get_center())
    await process_frame
    var accept: Button
    for card in contracts._list.get_children():
        for row in card.get_children():
            if row is HBoxContainer:
                var button := row.get_child(0) as Button
                if button != null and not button.disabled:
                    accept = button
                    break
        if accept != null:
            break
    _check(accept != null, "Premier contrat accessible")
    if accept != null:
        _click(accept.get_global_rect().get_center())
        await process_frame
        _check(not state.get_active_contract().is_empty(), "Contrat accepté par clic")
        _check(onboarding._step == -1, "Tutoriel terminé")
    _escape()
    _escape()
    _check(menu._pause_panel.visible, "Échap ouvre le menu pause")
    before = state.get_snapshot()
    await process_frame
    var save_entry := menu._pause_panel.get_child(0).get_child(2) as Button
    _click(save_entry.get_global_rect().get_center())
    await process_frame
    _check(saves._panel.visible, "Sauvegardes ouvertes par le menu pause")
    await _capture("sauvegardes")
    var first_slot: HBoxContainer = saves._rows.get_child(0).get_child(1)
    var save_button := first_slot.get_child(0) as Button
    _click(save_button.get_global_rect().get_center())
    _check(save.has_save(1), "Sauvegarde depuis le panneau")
    state.request_new_run(77)
    _check(state.get_buildings().is_empty(), "Nouvelle partie vierge")
    await process_frame
    # Une run neuve rouvre l'histoire : on la passe avant de recharger.
    story._skip_all()
    await process_frame
    first_slot = saves._rows.get_child(0).get_child(1)
    var load_button := first_slot.get_child(1) as Button
    _click(load_button.get_global_rect().get_center())
    await process_frame
    _check(_building_views(main) == 3, "Trois vues 3D restaurées")
    _check(state.get_buildings().size() == 3, "Trois bâtiments restaurés")
    var after: Dictionary = state.get_snapshot()
    _check(is_equal_approx(before.cash, after.cash), "Trésorerie restaurée")
    _check(is_equal_approx(before.commercial_revenue, after.commercial_revenue), "Recettes restaurées")
    menu._resume()
    state._on_tick()
    _check(state.get_snapshot().sold_per_min > 0, "Ventes reprises après chargement")
    saves._close()
    menu._return_title()
    await process_frame
    var continue_button := menu._title_panel.get_child(0).get_child(2) as Button
    _click(continue_button.get_global_rect().get_center())
    _check(menu._started and state.get_buildings().size() == 3, "Continuer restaure la partie depuis le titre")
    _check(float(state.get_snapshot().speed) > 0.0, "Continuer reprend la simulation")
    save.delete_slot(1)
    DirAccess.remove_absolute(save.base_dir)
    print("Parcours démo : ", "PASS" if _failures == 0 else "FAIL")
    quit(1 if _failures else 0)

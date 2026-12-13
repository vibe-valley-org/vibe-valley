extends SceneTree

var _failures := 0

func _initialize() -> void:
    _run.call_deferred()

func _check(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error(label)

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
    menu._new_run()
    for entry in [[&"desk", -6.0], [&"rack", -2.0], [&"hub", 2.0]]:
        buildings._toggle.pressed.emit()
        buildings._cards[entry[0]].pressed.emit()
        placement._set_hover_point(Vector3(entry[1], 0, 0))
        _check(placement.is_valid(), "Aperçu valide pour " + str(entry[0]))
        placement._confirm()
    _check(state.get_buildings().size() == 3, "Trois bâtiments placés")
    for i in range(600):
        state._on_tick()
    var before: Dictionary = state.get_snapshot()
    _check(before.slop_per_min > 0 and before.sold_per_min > 0, "Production et ventes actives")
    _check(before.commercial_revenue > 0, "Recettes commerciales positives")
    saves._request_save(1)
    _check(save.has_save(1), "Sauvegarde depuis le panneau")
    state.request_new_run(77)
    _check(state.get_buildings().is_empty(), "Nouvelle partie vierge")
    saves._load(1)
    _check(state.get_buildings().size() == 3, "Trois bâtiments restaurés")
    var after: Dictionary = state.get_snapshot()
    _check(is_equal_approx(before.cash, after.cash), "Trésorerie restaurée")
    _check(is_equal_approx(before.commercial_revenue, after.commercial_revenue), "Recettes restaurées")
    state._on_tick()
    _check(state.get_snapshot().sold_per_min > 0, "Ventes reprises après chargement")
    save.delete_slot(1)
    DirAccess.remove_absolute(save.base_dir)
    print("Parcours démo : ", "PASS" if _failures == 0 else "FAIL")
    quit(1 if _failures else 0)

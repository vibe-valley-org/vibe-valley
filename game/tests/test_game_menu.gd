extends SceneTree

var _failures := 0

func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("_test_menu")

func _test_menu() -> void:
    var previous_locale := TranslationServer.get_locale()
    var main: Node = load("res://scenes/main.tscn").instantiate()
    var menu: CanvasLayer = main.get_node("GameMenu")
    var prefs_path := "user://test_menu_%d.cfg" % OS.get_process_id()
    menu._preferences.path = prefs_path
    root.add_child(main)
    var state := root.get_node("GameState")
    _expect(menu._title_panel.visible, "Titre visible")
    _expect(state.get_snapshot().speed == 0.0, "Titre en pause")
    menu._new_run()
    _expect(not menu._title_panel.visible, "Titre fermé après nouvelle partie")
    _expect(state.get_snapshot().speed == 1.0, "Partie démarrée")
    menu._slider.value = 83
    _expect(state.get_snapshot().slop_meter == 83, "Curseur synchronisé")
    menu._pause()
    _expect(state.get_snapshot().speed == 0.0, "Pause effective")
    menu._resume()
    _expect(state.get_snapshot().speed == 1.0, "Reprise effective")
    menu._show_options()
    menu._set_language("en")
    _expect(TranslationServer.get_locale() == "en", "Anglais sélectionné")
    DirAccess.remove_absolute(prefs_path)
    menu._back()
    _expect(menu._title_panel.visible, "Retour au titre")
    var saves := root.get_node("SaveManager")
    var previous_base: String = saves.base_dir
    saves.base_dir = "user://test_menu_continue_%d" % OS.get_process_id()
    menu._new_run()
    menu._slider.value = 100
    _expect(state.get_snapshot().slop_meter == 100, "Curseur au maximum")
    menu._pause()
    var saved: Dictionary = saves.save(1)
    _expect(saved.ok, "Sauvegarde réussie")
    menu._return_title()
    menu._continue_run()
    _expect(not menu._title_panel.visible and state.get_snapshot().speed == 1.0, "Continuer reprend la partie")
    menu._slider.value = 0
    _expect(state.get_snapshot().slop_meter == 0, "Curseur au minimum")
    for file in DirAccess.get_files_at(saves.base_dir):
        DirAccess.remove_absolute(saves.base_dir.path_join(file))
    DirAccess.remove_absolute(saves.base_dir)
    saves.base_dir = previous_base
    TranslationServer.set_locale(previous_locale)
    main.queue_free()
    if _failures == 0:
        print("Game menu: PASS")
    quit(1 if _failures > 0 else 0)

extends SceneTree

func _initialize() -> void:
    call_deferred("_test_menu")

func _test_menu() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    var menu: CanvasLayer = main.get_node("GameMenu")
    var prefs_path := "user://test_menu_%d.cfg" % OS.get_process_id()
    menu._preferences.path = prefs_path
    root.add_child(main)
    var state := root.get_node("GameState")
    assert(menu._title_panel.visible)
    assert(state.get_snapshot().speed == 0.0)
    menu._new_run()
    assert(not menu._title_panel.visible)
    assert(state.get_snapshot().speed == 1.0)
    menu._slider.value = 83
    assert(state.get_snapshot().slop_meter == 83)
    menu._pause()
    assert(state.get_snapshot().speed == 0.0)
    menu._resume()
    assert(state.get_snapshot().speed == 1.0)
    menu._show_options()
    menu._set_language("en")
    DirAccess.remove_absolute(prefs_path)
    assert(TranslationServer.get_locale() == "en")
    menu._back()
    assert(menu._title_panel.visible)
    var saves := root.get_node("SaveManager")
    saves.base_dir = "user://test_menu_continue"
    menu._new_run()
    menu._slider.value = 100
    assert(state.get_snapshot().slop_meter == 100)
    menu._pause()
    var saved: Dictionary = saves.save(1)
    assert(saved.ok)
    menu._return_title()
    menu._continue_run()
    assert(not menu._title_panel.visible and state.get_snapshot().speed == 1.0)
    menu._slider.value = 0
    assert(state.get_snapshot().slop_meter == 0)
    main.queue_free()
    print("Game menu: PASS")
    quit()

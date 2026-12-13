extends SceneTree

func _initialize() -> void:
    call_deferred("_test_menu")

func _test_menu() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    root.add_child(main)
    var menu: CanvasLayer = main.get_node("GameMenu")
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
    assert(TranslationServer.get_locale() == "en")
    menu._back()
    assert(menu._title_panel.visible)
    main.queue_free()
    print("Game menu: PASS")
    quit()

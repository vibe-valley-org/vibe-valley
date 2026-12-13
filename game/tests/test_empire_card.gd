extends Node

func _ready() -> void:
    var main := preload("res://scenes/main.tscn").instantiate()
    add_child(main)
    var card: CanvasLayer = main.get_node("EmpireCard")
    main.get_node("GameMenu")._new_run()
    for reason in ["bankruptcy", "shutdown", "ipo"]:
        var stats := GameState._run_stats()
        stats.loss_reason = reason
        EventBus.run_finished.emit(reason == "ipo", stats)
        assert(card.visible and card._headline.text == "ui.end." + reason)
        assert(GameState.get_snapshot().speed == 0.0)
        card._restart()
        assert(not card.visible and GameState.get_snapshot().seed == stats.seed)
    var path := "user://test-empire.png"
    assert(card._write(Image.create(32, 24, false, Image.FORMAT_RGBA8), path))
    assert(Image.load_from_file(path).get_size() == Vector2i(32, 24))
    DirAccess.remove_absolute(path)
    EventBus.run_finished.emit(true, GameState._run_stats())
    card._menu()
    assert(main.get_node("GameMenu")._title_panel.visible and not card.visible)
    print("Empire: PASS")
    get_tree().quit()

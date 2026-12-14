extends Node

var _failures := 0


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error(message)


func _ready() -> void:
    var main := preload("res://scenes/main.tscn").instantiate()
    add_child(main)
    var card: CanvasLayer = main.get_node("EmpireCard")
    main.get_node("GameMenu")._new_run()
    for reason in ["bankruptcy", "shutdown", "ipo"]:
        var stats := GameState._run_stats()
        stats.loss_reason = reason
        EventBus.run_finished.emit(reason == "ipo", stats)
        _expect(card.visible and card._headline.text == "ui.end." + reason, "Titre de fin")
        _expect(GameState.get_snapshot().speed == 0.0, "Pause en fin de partie")
        card._restart()
        _expect(not card.visible and GameState.get_snapshot().seed == stats.seed, "Rejouer avec la même seed")
    var path := "user://test-empire.png"
    _expect(card._write(Image.create(32, 24, false, Image.FORMAT_RGBA8), path), "Écriture du PNG")
    var image := Image.load_from_file(path)
    _expect(image != null and image.get_size() == Vector2i(32, 24), "Dimensions du PNG")
    DirAccess.remove_absolute(path)
    EventBus.run_finished.emit(true, GameState._run_stats())
    card._menu()
    _expect(main.get_node("GameMenu")._title_panel.visible and not card.visible, "Retour au titre")
    if _failures == 0:
        print("Empire: PASS")
    get_tree().quit(1 if _failures > 0 else 0)

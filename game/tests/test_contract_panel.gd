extends SceneTree

func _initialize() -> void:
    call_deferred("_test_panel")

func _test_panel() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    root.add_child(main)
    var panel: CanvasLayer = main.get_node("ContractPanel")
    assert(panel._list.get_child_count() == 3)
    var meme_button: Button = panel._list.get_child(2).get_child(2).get_child(0)
    assert(meme_button.disabled)
    var snapshot: Dictionary = root.get_node("GameState").get_snapshot()
    snapshot["hype"] = 40.0
    panel._on_resources_changed(snapshot)
    meme_button = panel._list.get_child(2).get_child(2).get_child(0)
    assert(not meme_button.disabled)
    panel._toggle.pressed.emit()
    assert(panel._panel.visible)
    var game_state := root.get_node("GameState")
    var id: StringName = game_state.get_contract_offers()[0].contract_id
    panel._accept(id)
    assert(game_state.get_active_contract().contract_id == id)
    assert(panel._list.get_child_count() == 3)
    root.get_node("EventBus").contract_completed.emit(id, true)
    assert(panel._toast.visible)
    assert(panel._toast.text == TranslationServer.translate("contracts_panel.success"))
    main.queue_free()
    print("Contract panel: PASS")
    quit()

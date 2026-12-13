extends SceneTree

func _initialize() -> void:
    call_deferred("_test_panel")

func _test_panel() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    root.add_child(main)
    var panel: CanvasLayer = main.get_node("BuildingPanel")
    assert(panel._cards.size() == 8)
    assert(not panel._cards[&"campus"].visible)
    panel._refresh({"act": 2, "cash": 22000, "commercial_revenue": 80000, "reputation": 45})
    assert(panel._cards[&"campus"].visible and not panel._cards[&"campus"].disabled)
    panel._refresh(root.get_node("GameState").get_snapshot())
    assert(not panel._panel.visible)
    panel._toggle.pressed.emit()
    assert(panel._panel.visible)
    var desk: Button = panel._cards[&"desk"]
    assert(not desk.disabled)
    assert(desk.text.contains(str(root.get_node("GameState").get_purchase_cost(&"desk"))))
    assert(desk.tooltip_text.split("\n").size() == 2)
    var cancel := InputEventAction.new()
    cancel.action = &"ui_cancel"
    cancel.pressed = true
    panel._unhandled_input(cancel)
    assert(not panel._panel.visible)
    panel._toggle.pressed.emit()
    desk.pressed.emit()
    assert(not panel._panel.visible)
    assert(main.get_node("Placement")._building.id == &"desk")
    panel._refresh({"act": 1, "cash": 0})
    assert(desk.disabled)
    assert(desk.tooltip_text.contains(TranslationServer.translate("build_panel.not_enough_cash")))
    main.queue_free()
    print("Building panel: PASS")
    quit()

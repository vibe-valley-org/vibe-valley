extends SceneTree

func _initialize() -> void:
    call_deferred("_test_panel")

func _test_panel() -> void:
    var manager := root.get_node("SaveManager")
    manager.base_dir = "user://test_save_panel"
    for i in range(1, 4):
        manager.delete_slot(i)
    var main: Node = load("res://scenes/main.tscn").instantiate()
    root.add_child(main)
    var panel: CanvasLayer = main.get_node("SavePanel")
    assert(panel._rows.get_child_count() == 3)
    panel._request_save(1)
    assert(manager.slot_info(1).exists)
    panel._request_save(1)
    assert(panel._confirm.visible)
    panel._cancel_pending()
    panel._confirm.hide()
    assert(manager.slot_info(1).exists)
    panel._request_save(1)
    panel._confirmed()
    panel._confirm.hide()
    assert(manager.slot_info(1).backup_available)
    var file := FileAccess.open(manager.base_dir.path_join("slot_1.json"), FileAccess.WRITE)
    file.store_string("corrupt")
    file.close()
    assert(manager.slot_info(1).corrupted)
    assert(manager.load_backup(1).ok)
    panel._request_delete(1)
    assert(panel._confirm.visible)
    panel._confirmed()
    assert(not manager.slot_info(1).exists)
    assert(not manager.slot_info(1).backup_available)
    main.queue_free()
    print("Save panel: PASS")
    quit()

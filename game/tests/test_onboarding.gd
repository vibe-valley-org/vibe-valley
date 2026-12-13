extends SceneTree

func _initialize() -> void:
    call_deferred("_test_tutorial")

func _test_tutorial() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    root.add_child(main)
    var tutorial: CanvasLayer = main.get_node("Onboarding")
    var old_scale := Engine.time_scale
    main.get_node("GameMenu")._new_run()
    assert(tutorial._step == 0)
    assert(is_equal_approx(Engine.time_scale, old_scale * 0.5))
    tutorial._on_building_placed(&"desk", Vector2i.ZERO, 1)
    tutorial._on_building_placed(&"rack", Vector2i.ZERO, 1)
    tutorial._on_building_placed(&"hub", Vector2i.ZERO, 1)
    assert(tutorial._step == 3)
    tutorial._on_resources_changed({"sold_per_min": 1})
    assert(tutorial._step == 4)
    var offers: Array[Dictionary] = root.get_node("GameState").get_contract_offers()
    root.get_node("EventBus").contract_accepted.emit(offers[0].contract_id)
    tutorial._check_accepted(offers[0].contract_id)
    assert(tutorial._step == -1)
    assert(is_equal_approx(Engine.time_scale, old_scale))
    var menu := main.get_node("GameMenu")
    menu._pause()
    menu._show_options()
    menu._replay_tutorial()
    assert(tutorial._step == 0)
    for locale in ["fr", "en"]:
        TranslationServer.set_locale(locale)
        assert(tutorial._text.text == TranslationServer.translate("onboarding.step.1"))
    tutorial._skip.pressed.emit()
    assert(tutorial._step == -1)
    assert(is_equal_approx(Engine.time_scale, old_scale))
    main.queue_free()
    print("Onboarding: PASS")
    quit()

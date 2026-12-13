extends Node

func _ready() -> void:
    var main := preload("res://scenes/main.tscn").instantiate()
    add_child(main)
    var tutorial: CanvasLayer = main.get_node("Onboarding")
    var menu: CanvasLayer = main.get_node("GameMenu")
    menu._new_run()
    for step in 5:
        var key := "onboarding.step.%d" % (step + 1)
        var french := ""
        for locale in ["fr", "en"]:
            menu._set_language(locale)
            assert(tutorial._text.text == tr(key) and tr(key) != key)
            if locale == "fr":
                french = tr(key)
            else:
                assert(tr(key) != french)
        if step < 3:
            tutorial._on_building_placed(tutorial.BUILDINGS[step], Vector2i.ZERO, 1)
        elif step == 3:
            tutorial._on_resources_changed({"sold_per_min": 1})
    tutorial.stop()
    menu._set_language("fr")
    print("Act 1 FR/EN: PASS")
    get_tree().quit()

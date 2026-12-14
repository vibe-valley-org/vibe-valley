extends Node

var _failures := 0


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error(message)


func _ready() -> void:
    var previous_locale := TranslationServer.get_locale()
    var main := preload("res://scenes/main.tscn").instantiate()
    var prefs_path := "user://test_act_one_%d.cfg" % OS.get_process_id()
    main.get_node("GameMenu")._preferences.path = prefs_path
    add_child(main)
    var tutorial: CanvasLayer = main.get_node("Onboarding")
    var menu: CanvasLayer = main.get_node("GameMenu")
    menu._new_run()
    for step in 5:
        var key := "onboarding.step.%d" % (step + 1)
        var french := ""
        for locale in ["fr", "en"]:
            menu._set_language(locale)
            _expect(TranslationServer.get_locale() == locale, "Langue active " + locale)
            _expect(tutorial._text.text == tr(key) and tr(key) != key, "Étape traduite")
            if locale == "fr":
                french = tr(key)
            else:
                _expect(tr(key) != french, "Traductions distinctes")
        if step < 3:
            tutorial._on_building_placed(tutorial.BUILDINGS[step], Vector2i.ZERO, 1)
        elif step == 3:
            tutorial._on_resources_changed({"sold_per_min": 1})
    tutorial.stop()
    DirAccess.remove_absolute(prefs_path)
    TranslationServer.set_locale(previous_locale)
    if _failures == 0:
        print("Act 1 FR/EN: PASS")
    get_tree().quit(1 if _failures > 0 else 0)

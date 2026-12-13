extends Node

func _ready() -> void:
    var banner := preload("res://src/ui/act_banner.gd").new()
    add_child(banner)
    for act in [1, 2, 3]:
        EventBus.resources_changed.emit({"act": act})
        assert(banner._badge.text == "ui.act.%d" % act)
        assert(banner._banner.visible)
        var tween := banner._fade
        EventBus.resources_changed.emit({"act": act})
        assert(tween == banner._fade)
        for locale in ["fr", "en"]:
            TranslationServer.set_locale(locale)
            assert(tr(banner._banner.text) != banner._banner.text)
    GameState.request_new_run(7)
    assert(banner._act == 1)
    print("Act banner: PASS")
    get_tree().quit()

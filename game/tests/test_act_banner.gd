extends Node

var _failures := 0


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error(message)


func _ready() -> void:
    var previous_locale := TranslationServer.get_locale()
    var banner := preload("res://src/ui/act_banner.gd").new()
    add_child(banner)
    for act in [1, 2, 3]:
        EventBus.resources_changed.emit({"act": act})
        _expect(banner._badge.text == tr("ui.act.%d" % act), "Libellé de l’acte")
        _expect(banner._banner.visible, "Bandeau visible")
        var tween := banner._fade
        EventBus.resources_changed.emit({"act": act})
        _expect(tween == banner._fade, "Animation unique par acte")
        for locale in ["fr", "en"]:
            TranslationServer.set_locale(locale)
            var key := "ui.act.%d.detail" % act
            _expect(banner._banner.text == tr(key) and tr(key) != key, "Objectif traduit")
    GameState.request_new_run(7)
    _expect(banner._act == 1, "Retour à l’acte 1")
    TranslationServer.set_locale(previous_locale)
    if _failures == 0:
        print("Act banner: PASS")
    get_tree().quit(1 if _failures > 0 else 0)

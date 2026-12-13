extends Node

const PREFS := preload("res://src/ui/preferences.gd")
const PATH := "user://test_preferences.cfg"

func _ready() -> void:
    if FileAccess.file_exists(PATH):
        DirAccess.remove_absolute(PATH)
    var first := PREFS.new()
    first.path = PATH
    add_child(first)
    assert(TranslationServer.get_locale() == "fr")
    first.change_setting("en", "language")
    first.change_setting(22.0, "size")
    for bus in PREFS.BUSES:
        first.change_setting(35.0, bus)
    for key in ["contrast", "palette", "fullscreen"]:
        first.change_setting(true, key)
    first.free()
    var second := PREFS.new()
    second.path = PATH
    add_child(second)
    assert(TranslationServer.get_locale() == "en")
    assert(PREFS.THEME.get_default_font_size() == 22)
    assert(PREFS.THEME.get_constant("outline_size", "Label") == 4)
    for bus in PREFS.BUSES:
        assert(is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus)), 0.35))
    for key in ["contrast", "palette", "fullscreen"]:
        assert(second.config.get_value("ui", key))
    DirAccess.remove_absolute(PATH)
    print("Preferences: PASS")
    get_tree().quit()

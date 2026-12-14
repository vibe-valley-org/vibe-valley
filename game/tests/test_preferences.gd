extends Node

const PREFS := preload("res://src/ui/preferences.gd")
var _path := "user://test_preferences_%d.cfg" % OS.get_process_id()

var _failures := 0


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error(message)


func _ready() -> void:
    var previous_locale := TranslationServer.get_locale()
    if FileAccess.file_exists(_path):
        DirAccess.remove_absolute(_path)
    var first := PREFS.new()
    first.path = _path
    add_child(first)
    _expect(TranslationServer.get_locale() == "fr", "Langue par défaut")
    first.change_setting("en", "language")
    first.change_setting(22.0, "size")
    for bus in PREFS.BUSES:
        first.change_setting(35.0, bus)
    for key in ["contrast", "palette", "fullscreen"]:
        first.change_setting(true, key)
    first.free()
    var second := PREFS.new()
    second.path = _path
    add_child(second)
    _expect(TranslationServer.get_locale() == "en", "Langue restaurée")
    _expect(PREFS.THEME.get_default_font_size() == 22, "Taille restaurée")
    _expect(PREFS.THEME.get_constant("outline_size", "Label") == 4, "Contraste restauré")
    for bus in PREFS.BUSES:
        _expect(is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus)), 0.35), "Volume restauré")
    for key in ["contrast", "palette", "fullscreen"]:
        _expect(second.config.get_value("ui", key), "Option restaurée")
    DirAccess.remove_absolute(_path)
    TranslationServer.set_locale(previous_locale)
    if _failures == 0:
        print("Preferences: PASS")
    get_tree().quit(1 if _failures > 0 else 0)

extends VBoxContainer

## Thème partagé pour appliquer taille et contraste à tous les menus de la partie.
const THEME := preload("res://scenes/ui/demo_theme.tres")
const BUSES := ["Master", "Music", "SFX", "Voice"]
var path := "user://preferences.cfg"
var config := ConfigFile.new()
var _error := Label.new()

func _ready() -> void:
    if config.load(path) != OK:
        config.clear()
    var language = config.get_value("ui", "language", "fr")
    TranslationServer.set_locale("en" if language == "en" else "fr")
    for bus in BUSES:
        var index := AudioServer.get_bus_index(bus)
        if index < 0:
            AudioServer.add_bus()
            index = AudioServer.bus_count - 1
            AudioServer.set_bus_name(index, bus)
        _slider(bus, 0, 100, 100)
    _slider("size", 16, 24, 16)
    for key in ["contrast", "palette", "fullscreen"]:
        var box := CheckButton.new()
        box.text = "ui.pref." + key
        var value = config.get_value("ui", key, false)
        box.button_pressed = value is bool and value
        box.toggled.connect(change_setting.bind(key))
        add_child(box)
        _apply(box.button_pressed, key)
    var credits := Button.new()
    credits.text = "ui.pref.credits"
    add_child(credits)
    var lines := VBoxContainer.new()
    add_child(lines)
    for key in ["team", "fonts", "art"]:
        var label := Label.new()
        label.text = "ui.pref." + key
        lines.add_child(label)
    lines.hide()
    credits.pressed.connect(func(): lines.visible = not lines.visible)
    add_child(_error)

func _slider(key: String, low: int, high: int, fallback: int) -> void:
    var row := HBoxContainer.new()
    add_child(row)
    var label := Label.new()
    label.text = "ui.pref." + key
    label.custom_minimum_size.x = 170
    row.add_child(label)
    var slider := HSlider.new()
    slider.min_value = low
    slider.max_value = high
    slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var value = config.get_value("ui", key, fallback)
    slider.value = value if (value is float or value is int) and is_finite(value) else fallback
    row.add_child(slider)
    var current := Label.new()
    current.custom_minimum_size.x = 44
    current.text = str(int(slider.value))
    row.add_child(current)
    slider.value_changed.connect(func(v: float):
        current.text = str(int(v))
        change_setting(v, key)
    )
    _apply(slider.value, key)

func change_setting(value: Variant, key: String) -> void:
    config.set_value("ui", key, value)
    _apply(value, key)
    _error.text = "" if config.save(path) == OK else "ui.pref.error"

func _apply(value: Variant, key: String) -> void:
    match key:
        "language":
            TranslationServer.set_locale(value)
        "size":
            THEME.set_default_font_size(int(value))
        "contrast":
            var outline := 4 if value else 0
            for type in ["Button", "Label", "CheckButton", "LineEdit"]:
                THEME.set_constant("outline_size", type, outline)
                THEME.set_color("font_outline_color", type, Color.BLACK)
        "palette":
            _palette(get_tree().root, value)
        "fullscreen":
            if DisplayServer.get_name() != "headless":
                var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if value else DisplayServer.WINDOW_MODE_WINDOWED
                DisplayServer.window_set_mode(mode)
        _:
            var bus := AudioServer.get_bus_index(key)
            AudioServer.set_bus_volume_linear(bus, float(value) / 100.0)
            AudioServer.set_bus_mute(bus, value == 0)

func _palette(node: Node, enabled: bool) -> void:
    if node.has_method("set_accessible_palette"):
        node.call("set_accessible_palette", enabled)
    for child in node.get_children():
        _palette(child, enabled)

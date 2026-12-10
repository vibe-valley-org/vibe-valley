extends PanelContainer
## Carte claire : deux lignes, un pictogramme et un état d'alerte.

@export var accent := Color("e9b23c")
@export var tint := Color("fff0a3")
@export var icon: Texture2D
@export var value_font_size := 26
var _style: StyleBoxFlat
@onready var value_label: Label = $Padding/Stack/Value

func _ready() -> void:
    _style = StyleBoxFlat.new()
    _style.bg_color = tint
    _style.set_corner_radius_all(20)
    _style.set_border_width_all(2)
    _style.border_width_bottom = 5
    _style.shadow_color = Color(0.18, 0.22, 0.32, 0.12)
    _style.shadow_size = 3
    _style.shadow_offset = Vector2(0, 4)
    add_theme_stylebox_override("panel", _style)
    $Padding/Stack/Heading/Icon.texture = icon
    value_label.add_theme_font_size_override("font_size", value_font_size)
    value_label.resized.connect(_fit_value)
    set_warning(false)

func set_content(title: String, value: String, hint: String, warning: bool) -> void:
    $Padding/Stack/Heading/Title.text = title
    value_label.text = (tr("ui.hud.warning_value") % value) if warning else value
    tooltip_text = hint
    set_warning(warning)
    _fit_value.call_deferred()

func _fit_value() -> void:
    if value_label.size.x <= 0:
        return
    var font := value_label.get_theme_font("font")
    var font_size := value_font_size
    while font_size > 16 and font.get_string_size(value_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > value_label.size.x:
        font_size -= 1
    value_label.add_theme_font_size_override("font_size", font_size)

func set_warning(warning: bool) -> void:
    _style.border_color = Color("a92d3b") if warning else accent
    value_label.add_theme_color_override("font_color", Color("a92d3b") if warning else Color("25334d"))

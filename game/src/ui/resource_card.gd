extends PanelContainer
## Carte claire : deux lignes, un pictogramme et un état d'alerte.

@export var accent := Color("f4f1ea")
@export var tint := Color("151b33")
@export var icon: Texture2D
@export var value_font_size := 24
var _warning := false
var _accessible := false
var _style: StyleBoxFlat
@onready var value_label: Label = $Padding/Stack/Value

func _ready() -> void:
    _style = StyleBoxFlat.new()
    _style.bg_color = tint
    _style.set_corner_radius_all(12)
    _style.set_border_width_all(1)
    add_theme_stylebox_override("panel", _style)
    $Padding/Stack/Heading/Icon.texture = icon
    $Padding/Stack/Heading/Icon.modulate = accent
    value_label.add_theme_font_size_override("font_size", value_font_size)
    value_label.resized.connect(_fit_value)
    set_warning(false)

func set_content(title: String, value: String, hint: String, warning: bool) -> void:
    $Padding/Stack/Heading/Title.text = title.to_upper()
    value_label.text = (tr("ui.hud.warning_value") % value) if warning else value
    tooltip_text = hint
    set_warning(warning)
    _fit_value.call_deferred()

func _fit_value() -> void:
    if value_label.size.x <= 0:
        return
    var font := value_label.get_theme_font("font")
    var font_size := value_font_size
    while font_size > 12 and font.get_string_size(value_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > value_label.size.x:
        font_size -= 1
    value_label.add_theme_font_size_override("font_size", font_size)

func set_warning(warning: bool) -> void:
    _warning = warning
    var alert := Color("ffbf47") if _accessible else Color("ff5c5c")
    _style.border_color = alert if warning and _accessible else Color("2a3352")
    value_label.add_theme_color_override("font_color", alert if warning else Color("f4f1ea"))

func set_accessible_palette(enabled: bool) -> void:
    _accessible = enabled
    $Padding/Stack/Heading/Icon.modulate = Color("73ceff") if enabled else accent
    set_warning(_warning)

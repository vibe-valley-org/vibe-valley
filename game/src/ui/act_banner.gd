extends CanvasLayer
## Un seul bandeau par changement d'acte, y compris au chargement.

var _act := 0
var _badge := Label.new()
var _banner := Label.new()
var _fade: Tween


func _ready() -> void:
    layer = 3
    for label in [_badge, _banner]:
        add_child(label)
        label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        label.theme = preload("res://scenes/ui/demo_theme.tres")
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        var style := StyleBoxFlat.new()
        style.bg_color = Color("#151B33")
        style.set_corner_radius_all(10)
        style.set_content_margin_all(12)
        label.add_theme_stylebox_override("normal", style)
    _badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    _badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    _badge.offset_right = -24
    _badge.offset_bottom = -18
    _badge.offset_top = -66
    _badge.offset_left = -258
    _badge.add_theme_color_override("font_color", Color("#C6FF00"))
    _banner.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    _banner.offset_left = -310
    _banner.offset_right = 310
    _banner.offset_top = -172
    _banner.offset_bottom = -88
    _banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _banner.hide()
    EventBus.run_started.connect(_reset)
    EventBus.resources_changed.connect(_refresh)


func _notification(what: int) -> void:
    if what == NOTIFICATION_TRANSLATION_CHANGED and _act > 0:
        _update_labels()


func _update_labels() -> void:
    _badge.text = tr("ui.act.%d" % _act)
    _banner.text = tr("ui.act.%d.detail" % _act)


func _reset(_seed: int) -> void:
    _act = 0
    _refresh(GameState.get_snapshot())


func _refresh(snapshot: Dictionary) -> void:
    var act := int(snapshot.get("act", 0))
    if act == _act or act < 1 or act > 3:
        return
    _act = act
    _update_labels()
    if _fade != null:
        _fade.kill()
    _banner.show()
    _banner.modulate.a = 1.0
    _fade = create_tween()
    _fade.tween_interval(4.0)
    _fade.tween_property(_banner, "modulate:a", 0.0, 0.35)
    _fade.tween_callback(_banner.hide)

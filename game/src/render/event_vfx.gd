extends CanvasLayer
## Effet d'ecran quand un evenement tombe.
##
## La carte dit ce qui se passe, ce noeud le fait sentir : coupure de courant
## qui eteint la scene, bad buzz en rouge, meme viral en or. Un flash court,
## jamais bloquant.

const COLORS := {
    &"power_outage": Color("#05070f"),
    &"bad_buzz": Color("#ff2e4d"),
    &"data_leak": Color("#ff2e4d"),
    &"regulator": Color("#ff2e4d"),
    &"surprise_audit": Color("#ffc53d"),
    &"viral_meme": Color("#ffc53d"),
    &"influencer": Color("#ffc53d"),
    &"ai_grant": Color("#c6ff00"),
    &"new_model": Color("#c6ff00"),
}
const FLASH_SECONDS := 0.7
const OUTAGE_SECONDS := 3.0

var _flash: ColorRect
var _sun: DirectionalLight3D
var _sun_energy := 1.2


func _ready() -> void:
    layer = 4
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)
    _flash = ColorRect.new()
    _flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _flash.color = Color(0, 0, 0, 0)
    root.add_child(_flash)
    _sun = get_node_or_null(^"../Sun") as DirectionalLight3D
    if _sun != null:
        _sun_energy = _sun.light_energy
    EventBus.event_triggered.connect(_on_event)


func _on_event(event_id: StringName) -> void:
    var color: Color = COLORS.get(event_id, Color("#f4f1ea"))
    var tween := create_tween()
    tween.tween_property(_flash, "color", Color(color.r, color.g, color.b, 0.22), 0.08)
    tween.tween_property(_flash, "color", Color(color.r, color.g, color.b, 0.0), FLASH_SECONDS)
    if event_id == &"power_outage":
        _blackout()


## Coupure : la scene s'eteint le temps de l'evenement, puis revient.
func _blackout() -> void:
    if _sun == null:
        return
    var tween := create_tween()
    tween.tween_property(_sun, "light_energy", _sun_energy * 0.25, 0.2)
    tween.tween_interval(OUTAGE_SECONDS)
    tween.tween_property(_sun, "light_energy", _sun_energy, 0.6)

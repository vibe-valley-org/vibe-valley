extends Node3D
## Change l'ambiance de la carte a chaque acte.
##
## Le GDD veut un acte, une ambiance : garage ensoleille, open space sature,
## datacenter nocturne. Sans ca, la progression ne se voit que dans les
## chiffres. Ce noeud fait glisser le ciel, la brume et la lumiere quand l'acte
## change, sans toucher a la simulation.

const ACT_MOODS := {
    1: {
        "sky_top": Color("#4a78b8"),
        "sky_horizon": Color("#c2ccd8"),
        "sun": Color("#fff3d6"),
        "sun_energy": 1.2,
        "fog": Color("#c6d2e0"),
        "fog_density": 0.0035,
        "ambient": 0.3,
    },
    2: {
        "sky_top": Color("#6a4fa3"),
        "sky_horizon": Color("#f2b8c6"),
        "sun": Color("#fff0dc"),
        "sun_energy": 1.15,
        "fog": Color("#d9d2e2"),
        "fog_density": 0.004,
        "ambient": 0.3,
    },
    3: {
        "sky_top": Color("#07102a"),
        "sky_horizon": Color("#12325a"),
        "sun": Color("#7fa8ff"),
        "sun_energy": 0.5,
        "fog": Color("#1a2a48"),
        "fog_density": 0.006,
        "ambient": 0.24,
    },
}
const TRANSITION_SECONDS := 1.6

var _act := 0
var _environment: Environment
var _sky: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _tween: Tween


func _ready() -> void:
    var world := get_node_or_null(^"../WorldEnvironment") as WorldEnvironment
    _sun = get_node_or_null(^"../Sun") as DirectionalLight3D
    if world != null and world.environment != null:
        _environment = world.environment
        if _environment.sky != null:
            _sky = _environment.sky.sky_material as ProceduralSkyMaterial
    EventBus.resources_changed.connect(_on_resources_changed)


func get_current_act() -> int:
    return _act


func _on_resources_changed(snapshot: Dictionary) -> void:
    var act := int(snapshot.get("act", 1))
    if act == _act:
        return
    _act = act
    _apply(act)


## Applique l'ambiance de l'acte, en douceur sauf au premier reglage.
func _apply(act: int) -> void:
    var mood: Dictionary = ACT_MOODS.get(clampi(act, 1, 3), ACT_MOODS[1])
    if _environment == null:
        return
    if _tween != null:
        _tween.kill()
    if _last_act == 0:
        _set_mood(mood)
        _last_act = act
        return
    _last_act = act
    _tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    _tween.tween_method(_lerp_to.bind(mood), 0.0, 1.0, TRANSITION_SECONDS)


var _last_act := 0


## Interpole depuis l'ambiance courante vers celle de l'acte.
func _lerp_to(weight: float, mood: Dictionary) -> void:
    var w := clampf(weight, 0.0, 1.0)
    if _sky != null:
        _sky.sky_top_color = _sky.sky_top_color.lerp(mood["sky_top"], w)
        _sky.sky_horizon_color = _sky.sky_horizon_color.lerp(mood["sky_horizon"], w)
    if _sun != null:
        _sun.light_color = _sun.light_color.lerp(mood["sun"], w)
        _sun.light_energy = lerpf(_sun.light_energy, float(mood["sun_energy"]), w)
    _environment.fog_light_color = _environment.fog_light_color.lerp(mood["fog"], w)
    _environment.fog_density = lerpf(_environment.fog_density, float(mood["fog_density"]), w)
    _environment.ambient_light_energy = lerpf(
        _environment.ambient_light_energy, float(mood["ambient"]), w
    )


func _set_mood(mood: Dictionary) -> void:
    if _sky != null:
        _sky.sky_top_color = mood["sky_top"]
        _sky.sky_horizon_color = mood["sky_horizon"]
    if _sun != null:
        _sun.light_color = mood["sun"]
        _sun.light_energy = float(mood["sun_energy"])
    _environment.fog_light_color = mood["fog"]
    _environment.fog_density = float(mood["fog_density"])
    _environment.ambient_light_energy = float(mood["ambient"])

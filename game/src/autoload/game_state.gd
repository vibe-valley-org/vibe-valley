extends Node
## Wrapper mince autour de SimState.
##
## Écrit par R2, lu par R1 et R3 via EventBus. Le tick tourne à 10 Hz et
## avance 1, 2 ou 4 ticks par période selon la vitesse choisie.

const DEFAULT_CONFIG: SimConfig = preload("res://data/sim_config.tres")
const ALLOWED_SPEEDS := [0.0, 1.0, 2.0, 4.0]

var _sim := SimState.new()
var _timer: Timer
var _was_paused := false


func _ready() -> void:
    _sim.apply_config(DEFAULT_CONFIG)

    _timer = Timer.new()
    _timer.name = "TickTimer"
    _timer.wait_time = 1.0 / float(SimState.TICKS_PER_SECOND)
    _timer.autostart = true
    _timer.timeout.connect(_on_tick)
    add_child(_timer)

    EventBus.speed_changed.connect(set_speed)
    EventBus.slop_meter_changed.connect(set_slop_meter)
    EventBus.new_run_requested.connect(request_new_run)


func get_snapshot() -> Dictionary:
    return _sim.get_snapshot()


func get_save_data() -> Dictionary:
    return _sim.to_save_data()


func load_save_data(data: Dictionary) -> bool:
    if not _sim.from_save_data(data):
        return false

    _was_paused = is_zero_approx(_sim.speed)
    EventBus.run_started.emit(_sim.run_seed)
    EventBus.speed_changed.emit(_sim.speed)
    EventBus.slop_meter_changed.emit(_sim.slop_meter)
    EventBus.resources_changed.emit(_sim.get_snapshot())
    return true


func set_speed(value: float) -> void:
    if not _is_allowed_speed(value):
        push_warning("GameState: vitesse invalide %s, ignorée." % value)
        return

    _sim.speed = value
    _was_paused = is_zero_approx(value)
    EventBus.resources_changed.emit(_sim.get_snapshot())


func set_slop_meter(value: int) -> void:
    _sim.slop_meter = clampi(value, 0, 100)
    EventBus.resources_changed.emit(_sim.get_snapshot())


func request_new_run(seed_value: int) -> void:
    _sim.apply_config(DEFAULT_CONFIG)
    _sim.run_seed = seed_value
    _was_paused = false

    EventBus.speed_changed.emit(_sim.speed)
    EventBus.slop_meter_changed.emit(_sim.slop_meter)
    EventBus.run_started.emit(seed_value)
    EventBus.resources_changed.emit(_sim.get_snapshot())


func _on_tick() -> void:
    var ticks := int(_sim.speed)
    if ticks <= 0:
        if not _was_paused:
            _was_paused = true
            EventBus.resources_changed.emit(_sim.get_snapshot())
        return

    _was_paused = false
    for i in range(ticks):
        _sim.advance_tick()

    EventBus.tick_advanced.emit(_sim.tick)
    EventBus.resources_changed.emit(_sim.get_snapshot())


func _is_allowed_speed(value: float) -> bool:
    for allowed in ALLOWED_SPEEDS:
        if is_equal_approx(value, allowed):
            return true
    return false

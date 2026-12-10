extends Node
## Wrapper mince autour de SimState.
##
## Écrit par R2, lu par R1 et R3 via EventBus. Le tick tourne à 10 Hz et
## avance 1, 2 ou 4 ticks par période selon la vitesse choisie.

const DEFAULT_CONFIG: SimConfig = preload("res://data/sim_config.tres")

var _sim := SimState.new()
var _timer: Timer


func _ready() -> void:
    _sim.reset(DEFAULT_CONFIG.to_dictionary())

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


func set_speed(value: float) -> void:
    _sim.speed = clampf(value, 0.0, 4.0)


func set_slop_meter(value: int) -> void:
    _sim.slop_meter = clampi(value, 0, 100)


func request_new_run(seed: int) -> void:
    var config := DEFAULT_CONFIG.to_dictionary()
    config["seed"] = seed
    _sim.reset(config)
    EventBus.run_started.emit(seed)
    EventBus.resources_changed.emit(_sim.get_snapshot())


func _on_tick() -> void:
    var ticks := int(_sim.speed)
    if ticks <= 0:
        return

    for i in range(ticks):
        _sim.advance_tick()

    EventBus.tick_advanced.emit(_sim.tick)
    EventBus.resources_changed.emit(_sim.get_snapshot())

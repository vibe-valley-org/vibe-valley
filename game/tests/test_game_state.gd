extends Node
## Test headless de GameState : vitesses, pause, reset et signaux.
##
## Lancé via run_node_test.gd pour que les autoloads EventBus et GameState
## existent :
## godot4 --headless --path game --script res://tests/run_node_test.gd -- res://tests/test_game_state.gd

var _failures := 0
var _tick_events := 0
var _resource_events := 0
var _speed_events := 0
var _meter_events := 0
var _run_events := 0


func _ready() -> void:
    EventBus.tick_advanced.connect(_on_tick)
    EventBus.resources_changed.connect(_on_resources)
    EventBus.speed_changed.connect(_on_speed)
    EventBus.slop_meter_changed.connect(_on_meter)
    EventBus.run_started.connect(_on_run)

    var timer := GameState.get_node_or_null("TickTimer") as Timer
    if timer == null:
        _fail("TickTimer absent")
        _finish()
        return
    timer.stop()

    GameState.request_new_run(7)
    _expect(GameState.get_snapshot().seed == 7, "run seed")
    _expect(_run_events == 1, "run_started")
    _expect(_speed_events >= 1, "speed_changed au reset")
    _expect(_meter_events >= 1, "slop_meter_changed au reset")
    _expect(is_equal_approx(GameState.get_snapshot().speed, 1.0), "vitesse 1 au reset")
    _expect(GameState.get_snapshot().slop_meter == 50, "slop meter 50 au reset")

    GameState.set_speed(1.0)
    _reset_counts()
    GameState._on_tick()
    _expect(GameState.get_snapshot().tick == 1, "1x avance 1 tick")
    _expect(_tick_events == 1, "tick_advanced 1x")
    _expect(_resource_events == 1, "resources_changed 1x")
    _expect(GameState.get_snapshot().demand_per_min > 0.0, "demande publiée au tick")

    GameState.set_speed(2.0)
    _reset_counts()
    GameState._on_tick()
    _expect(GameState.get_snapshot().tick == 3, "2x avance 2 ticks")
    _expect(_tick_events == 1, "tick_advanced 2x")

    GameState.set_speed(4.0)
    _reset_counts()
    GameState._on_tick()
    _expect(GameState.get_snapshot().tick == 7, "4x avance 4 ticks")
    _expect(_tick_events == 1, "tick_advanced 4x")

    GameState.set_speed(0.0)
    _expect(_resource_events >= 1, "resources_changed au passage en pause")
    _reset_counts()
    GameState._on_tick()
    _expect(GameState.get_snapshot().tick == 7, "pause ne tick pas")
    _expect(_tick_events == 0, "pas de tick_advanced en pause")
    _expect(_resource_events == 0, "pas de spam en pause")
    GameState._on_tick()
    _expect(_resource_events == 0, "toujours pas de spam en pause")

    GameState.set_speed(1.5)
    _expect(is_equal_approx(GameState.get_snapshot().speed, 0.0), "vitesse 1.5 refusee")
    GameState.set_speed(3.0)
    _expect(is_equal_approx(GameState.get_snapshot().speed, 0.0), "vitesse 3 refusee")

    GameState.set_speed(1.0)
    _reset_counts()
    GameState.set_slop_meter(75)
    _expect(GameState.get_snapshot().slop_meter == 75, "slop meter 75")
    _expect(_resource_events >= 1, "resources_changed sur slop meter")

    _finish()


func _reset_counts() -> void:
    _tick_events = 0
    _resource_events = 0


func _finish() -> void:
    if _failures > 0:
        push_error("test_game_state: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return

    print("test_game_state: vitesses et signaux OK")
    get_tree().quit(0)


func _on_tick(_tick: int) -> void:
    _tick_events += 1


func _on_resources(_snapshot: Dictionary) -> void:
    _resource_events += 1


func _on_speed(_speed: float) -> void:
    _speed_events += 1


func _on_meter(_value: int) -> void:
    _meter_events += 1


func _on_run(_seed: int) -> void:
    _run_events += 1


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_game_state: %s" % label)


func _fail(label: String) -> void:
    _failures += 1
    push_error("test_game_state: %s" % label)

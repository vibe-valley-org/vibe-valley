extends Node
## Test headless du mode libre après victoire.
##
## Lancé comme scène pour que les autoloads EventBus et GameState existent :
## godot4 --headless --path game --script res://tests/run_node_test.gd -- res://tests/test_free_mode.gd

var _failures := 0
var _free_mode_events := 0
var _rejected_events := 0


func _ready() -> void:
    var timer := GameState.get_node_or_null("TickTimer") as Timer
    if timer == null:
        _fail("TickTimer absent")
        _finish()
        return
    timer.stop()

    EventBus.free_mode_started.connect(_on_free_mode_started)
    EventBus.placement_rejected.connect(_on_placement_rejected)

    _test_without_victory()
    _test_defeat_refuses_free_mode()
    _test_free_mode_after_victory()
    _test_request_signal()

    _finish()


## Prépare une run neuve déjà gagnée, avec un bâtiment qui consomme de l'upkeep.
func _new_victory_run(seed_value: int) -> void:
    GameState.request_new_run(seed_value)
    GameState.set_speed(1.0)
    GameState._sim.cash = 5000.0
    GameState._on_placement_confirmed(&"desk", Vector2i(5, 5))
    _expect(GameState.get_buildings().size() == 1, "desk placé pour le test")
    GameState._sim.victory = true
    # En jeu réel, `_on_tick` a déjà posé le drapeau avant le gel.
    GameState._finish_signal_sent = true


func _test_without_victory() -> void:
    GameState.request_new_run(101)
    GameState.set_speed(1.0)
    var tick_before: int = GameState.get_snapshot().tick
    _expect(not GameState.enter_free_mode(), "mode libre refusé sans victoire")
    _expect(not GameState.is_run_over(), "run non terminée sans victoire")
    _expect(GameState.get_snapshot().tick == tick_before, "tick intact après refus")


func _test_defeat_refuses_free_mode() -> void:
    GameState.request_new_run(102)
    GameState._sim.finished = true
    _expect(not GameState.enter_free_mode(), "mode libre refusé après défaite")
    _expect(GameState.is_run_over(), "run terminée après défaite")
    _expect(GameState._sim.finished, "finished reste vrai")
    _expect(not GameState._sim.victory, "victory reste faux")


func _test_free_mode_after_victory() -> void:
    _new_victory_run(103)
    var tick_before: int = GameState.get_snapshot().tick
    var cash_before: float = GameState.get_snapshot().cash
    var buildings_before: int = GameState.get_buildings().size()

    # Gel de fin de run : le tick et les entrées restent bloqués.
    GameState._on_tick()
    _expect(GameState.get_snapshot().tick == tick_before, "tick gelé à la victoire")
    _rejected_events = 0
    GameState._on_placement_confirmed(&"desk", Vector2i(10, 10))
    _expect(_rejected_events == 1, "placement refusé avant mode libre")

    _expect(GameState.enter_free_mode(), "mode libre accepté après victoire")
    _expect(GameState.is_run_over(), "is_run_over reste vrai en mode libre")
    _expect(GameState._sim.victory, "victory reste vrai en mode libre")
    _expect(_free_mode_events == 1, "free_mode_started émis une fois")

    for _i in range(SimState.WAVE_TICKS - 1):
        GameState._on_tick()
    _expect(is_equal_approx(GameState.get_snapshot().cash, cash_before), "pas de versement anticipé")
    _expect(GameState._sim.pending_cash < 0.0, "charges en attente en mode libre")
    GameState._on_tick()
    _expect(GameState.get_snapshot().tick > tick_before, "tick repart en mode libre")
    _expect(not is_equal_approx(GameState.get_snapshot().cash, cash_before), "cash évolue en mode libre")

    _rejected_events = 0
    GameState._on_placement_confirmed(&"desk", Vector2i(10, 10))
    _expect(_rejected_events == 0, "placement accepté en mode libre")
    _expect(GameState.get_buildings().size() == buildings_before + 1, "bâtiment ajouté en mode libre")

    # Un second appel ne fait rien et n'émet pas une seconde fois.
    _expect(not GameState.enter_free_mode(), "second appel refusé")
    _expect(_free_mode_events == 1, "pas de double free_mode_started")


func _test_request_signal() -> void:
    _new_victory_run(104)
    _free_mode_events = 0
    EventBus.free_mode_requested.emit()
    _expect(_free_mode_events == 1, "free_mode_requested déclenche free_mode_started")
    _expect(GameState._free_mode, "mode libre actif via le bus")


func _finish() -> void:
    if _failures > 0:
        push_error("test_free_mode: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return

    print("test_free_mode: mode libre OK")
    get_tree().quit(0)


func _on_free_mode_started() -> void:
    _free_mode_events += 1


func _on_placement_rejected(_reason: StringName) -> void:
    _rejected_events += 1


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_free_mode: %s" % label)


func _fail(label: String) -> void:
    _failures += 1
    push_error("test_free_mode: %s" % label)

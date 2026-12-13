extends Node
## Base des tests headless qui ont besoin des autoloads (EventBus, GameState).
##
## Un test hérite de ce script, surcharge `run()` et appelle `expect()` pour
## chaque vérification, puis `finish()` pour conclure. Exemple :
##
##     extends "res://tests/support/node_case.gd"
##
##     func run() -> void:
##         expect(GameState.sim.cash > 0.0, "cash initial")
##         finish()
##
## `_ready()` coupe le TickTimer de GameState pour que la simulation n'avance
## pas pendant les assertions, puis lance `run()` en différé.

var _failures := 0


func _ready() -> void:
    _stop_tick_timer()
    run.call_deferred()


func run() -> void:
    push_error("%s: run() doit être surchargé" % test_name())
    finish()


func expect(condition: bool, label: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("%s: %s" % [test_name(), label])


func finish() -> void:
    if _failures > 0:
        print("%s: %d échec(s)" % [test_name(), _failures])
    else:
        print("%s: OK" % test_name())
    get_tree().quit(result_code())


## Code de sortie attendu pour le nombre d'échecs courant.
func result_code() -> int:
    return 0 if _failures == 0 else 1


## Nom affiché dans le résumé, déduit du fichier qui porte le test.
func test_name() -> String:
    return get_script().resource_path.get_file().get_basename()


func _stop_tick_timer() -> void:
    var game_state := get_node_or_null("/root/GameState")
    if game_state == null:
        return
    var tick_timer := game_state.get_node_or_null("TickTimer") as Timer
    if tick_timer == null:
        return
    tick_timer.stop()

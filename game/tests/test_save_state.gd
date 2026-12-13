extends Node
## Test headless de l'état de fin de run et des horloges restaurées au chargement.
##
## Lancé comme scène pour que les autoloads EventBus et GameState existent :
## godot --headless --path game --script res://tests/run_node_test.gd -- res://tests/test_save_state.gd

var _failures := 0


func _ready() -> void:
    var timer := GameState.get_node_or_null("TickTimer") as Timer
    if timer != null:
        timer.stop()

    _test_end_state_persisted()
    _test_legacy_defaults()

    _finish()


func _test_end_state_persisted() -> void:
    GameState.request_new_run(21)
    var data := GameState.get_save_data()
    data["victory"] = true
    data["finished"] = false
    data["cash_negative_ticks"] = 123
    data["zero_reputation_ticks"] = 4
    _expect(GameState.load_save_data(data), "état de victoire chargé")

    var saved := GameState.get_save_data()
    _expect(bool(saved.victory), "victoire sauvegardée")
    _expect(not bool(saved.finished), "défaite non sauvegardée")
    _expect(int(saved.cash_negative_ticks) == 123, "compteur cash sauvegardé")
    _expect(int(saved.zero_reputation_ticks) == 4, "compteur réputation sauvegardé")

    data = GameState.get_save_data()
    data["victory"] = false
    data["finished"] = true
    _expect(GameState.load_save_data(data), "état de défaite chargé")
    _expect(bool(GameState.get_save_data().finished), "défaite sauvegardée")

    data = GameState.get_save_data()
    data["victory"] = "oui"
    _expect(not GameState.load_save_data(data), "victoire non booléenne refusée")

    data = GameState.get_save_data()
    data["finished"] = 1
    _expect(not GameState.load_save_data(data), "défaite non booléenne refusée")

    data = GameState.get_save_data()
    data["cash_negative_ticks"] = -1
    _expect(not GameState.load_save_data(data), "compteur cash négatif refusé")

    data = GameState.get_save_data()
    data["zero_reputation_ticks"] = 1.5
    _expect(not GameState.load_save_data(data), "compteur réputation non entier refusé")

    data = GameState.get_save_data()
    data["victory"] = true
    data["finished"] = true
    _expect(not GameState.load_save_data(data), "victoire et défaite simultanées refusées")


func _test_legacy_defaults() -> void:
    GameState.request_new_run(22)
    var data := GameState.get_save_data()
    for key in ["victory", "finished", "cash_negative_ticks", "zero_reputation_ticks"]:
        data.erase(key)
    _expect(GameState.load_save_data(data), "sauvegarde sans état de fin acceptée")

    var loaded := GameState.get_save_data()
    _expect(not bool(loaded.victory), "victoire par défaut fausse")
    _expect(not bool(loaded.finished), "défaite par défaut fausse")
    _expect(int(loaded.cash_negative_ticks) == 0, "compteur cash par défaut à zéro")
    _expect(int(loaded.zero_reputation_ticks) == 0, "compteur réputation par défaut à zéro")


func _finish() -> void:
    if _failures > 0:
        push_error("test_save_state: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return

    print("test_save_state: état de fin et horloges OK")
    get_tree().quit(0)


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_save_state: %s" % label)

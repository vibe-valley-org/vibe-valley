extends Node
## Test headless de l'état de fin de run et des horloges restaurées au chargement.
##
## Lancé comme scène pour que les autoloads EventBus et GameState existent :
## godot --headless --path game --script res://tests/run_node_test.gd -- res://tests/test_save_state.gd

const SAVE_MANAGER_SCRIPT := preload("res://src/autoload/save_manager.gd")
const TEST_DIR := "user://test_save_state"

var _manager: Node
var _resources_events := 0
var _loaded_events := 0
var _saved_events := 0
var _failed_events := 0
var _failed_reason := &""
var _failed_backup := false
var _failures := 0


func _ready() -> void:
    var timer := GameState.get_node_or_null("TickTimer") as Timer
    if timer != null:
        timer.stop()

    EventBus.resources_changed.connect(_on_resources_changed)
    EventBus.game_loaded.connect(_on_game_loaded)
    EventBus.game_saved.connect(_on_game_saved)
    EventBus.load_failed.connect(_on_load_failed)

    _manager = SAVE_MANAGER_SCRIPT.new()
    _manager.base_dir = TEST_DIR
    add_child(_manager)
    _cleanup()

    _test_end_state_persisted()
    _test_legacy_defaults()
    _test_optional_fields()
    _test_seed_precision()
    _test_run_time_derived()
    _test_run_finished_save()
    _test_clocks_restored()
    _test_single_resources_changed()
    _test_invalid_slot_signals()
    _test_load_failed_signal()

    _cleanup()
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


func _test_optional_fields() -> void:
    GameState.request_new_run(25)
    var data := GameState.get_save_data()
    for key in ["compute", "run_time_s", "hype", "reputation", "slopshare", "commercial_revenue", "slop_meter"]:
        data.erase(key)
    _expect(GameState.load_save_data(data), "sauvegarde sans champs non structurants acceptée")

    var loaded := GameState.get_save_data()
    _expect(int(loaded.slop_meter) == SimState.DEFAULT_SLOP_METER, "slop meter par défaut")
    _expect(is_equal_approx(float(loaded.hype), 0.0), "hype par défaut")
    _expect(is_equal_approx(float(loaded.compute), 0.0), "compute par défaut")

    data = GameState.get_save_data()
    data["tick"] = -1
    _expect(not GameState.load_save_data(data), "tick négatif refusé")

    data = GameState.get_save_data()
    data["compute"] = -2.0
    _expect(not GameState.load_save_data(data), "compute négatif refusé")

    for key in ["cash", "run_seed", "act", "speed"]:
        data = GameState.get_save_data()
        data.erase(key)
        _expect(not GameState.load_save_data(data), "champ structurant %s absent refusé" % key)


func _test_seed_precision() -> void:
    GameState.request_new_run(SimState.MAX_SAFE_INTEGER - 1)
    var data := GameState.get_save_data()
    _expect(typeof(data.run_seed) == TYPE_STRING, "seed sérialisée en chaîne")
    _expect(GameState.load_save_data(data), "gros seed rechargé")
    _expect(GameState.get_snapshot().seed == SimState.MAX_SAFE_INTEGER - 1, "gros seed exact")

    data["run_seed"] = str(SimState.MAX_SAFE_INTEGER)
    _expect(not GameState.load_save_data(data), "seed hors borne refusée")

    data["run_seed"] = 1.5
    _expect(not GameState.load_save_data(data), "seed non entière refusée")

    data["run_seed"] = 42.0
    _expect(GameState.load_save_data(data), "seed numérique rétrocompatible")
    _expect(GameState.get_snapshot().seed == 42, "seed numérique relue")

    data["run_seed"] = "abc"
    _expect(not GameState.load_save_data(data), "seed textuelle invalide refusée")


func _test_run_time_derived() -> void:
    GameState.request_new_run(26)
    var data := GameState.get_save_data()
    _expect(not data.has("run_time_s"), "run_time_s plus écrit")
    _expect(GameState.load_save_data(data), "sauvegarde sans run_time_s acceptée")

    data["tick"] = 500
    data["run_time_s"] = 999.0
    _expect(GameState.load_save_data(data), "run_time_s incohérent toléré")
    _expect(is_equal_approx(float(GameState.get_snapshot().run_time_s), 50.0), "run_time_s dérivé du tick")

    data["run_time_s"] = -5.0
    _expect(GameState.load_save_data(data), "run_time_s négatif ignoré")
    _expect(is_equal_approx(float(GameState.get_snapshot().run_time_s), 50.0), "run_time_s toujours dérivé")


func _test_run_finished_save() -> void:
    GameState.request_new_run(23)
    var data := GameState.get_save_data()
    data["victory"] = true
    _expect(GameState.load_save_data(data), "état de victoire chargé")
    var saved: Dictionary = _manager.save(2)
    _expect(not saved.ok, "sauvegarde d'une run gagnée refusée")
    _expect(saved.reason == &"run_finished", "raison run_finished")
    _expect(not _manager.has_save(2), "aucun fichier écrit après une run gagnée")

    data = GameState.get_save_data()
    data["victory"] = false
    data["finished"] = true
    _expect(GameState.load_save_data(data), "état de défaite chargé")
    saved = _manager.save(2)
    _expect(not saved.ok, "sauvegarde d'une run perdue refusée")
    _expect(saved.reason == &"run_finished", "raison run_finished en défaite")

    GameState.request_new_run(24)
    _expect(_manager.save(2).ok, "sauvegarde acceptée sur une run en cours")


func _test_clocks_restored() -> void:
    GameState.request_new_run(33)
    var data := GameState.get_save_data()
    data["tick"] = 5000
    data["run_time_s"] = 500.0
    _expect(GameState.load_save_data(data), "état à 5000 ticks chargé")
    _expect(GameState._contracts.tick == 5000, "horloge des contrats restaurée")
    _expect(GameState._events.tick == 5000, "horloge des events restaurée")
    _expect(
        GameState._events.next_event_tick == 5000 + EventManager.FIRST_EVENT_TICK,
        "prochain event planifié après 5000"
    )


func _test_single_resources_changed() -> void:
    GameState.request_new_run(34)
    _expect(_manager.save(1).ok, "sauvegarde avant comptage")
    _resources_events = 0
    var loaded: Dictionary = _manager.load_slot(1)
    _expect(loaded.ok, "chargement compté")
    _expect(_resources_events == 1, "un seul resources_changed au chargement")


func _test_invalid_slot_signals() -> void:
    _loaded_events = 0
    _expect(not _manager.load_slot(0).ok, "slot 0 refusé")
    _expect(_loaded_events == 0, "pas de game_loaded pour un slot invalide")

    _saved_events = 0
    _expect(_manager.save(9).reason == &"invalid_slot", "slot 9 refusé")
    _expect(_saved_events == 0, "pas de game_saved pour un slot invalide")

    _loaded_events = 0
    _expect(_manager.load_slot(1).ok, "chargement réel")
    _expect(_loaded_events == 1, "game_loaded pour un chargement réel")

    GameState.request_new_run(35)
    _saved_events = 0
    _expect(_manager.save(1).ok, "sauvegarde réelle")
    _expect(_saved_events == 1, "game_saved pour une sauvegarde réelle")


func _test_load_failed_signal() -> void:
    GameState.request_new_run(36)
    _expect(_manager.save(1).ok, "sauvegarde avant test load_failed")
    _write_text(TEST_DIR.path_join("slot_1.json"), "corrupt")

    # Seul le gestionnaire de test doit répondre : l'autoload SaveManager
    # écouterait le même signal sur `user://saves`.
    EventBus.load_requested.disconnect(SaveManager._on_load_requested)

    _failed_events = 0
    _failed_reason = &""
    _failed_backup = false
    EventBus.load_requested.emit(1)
    _expect(_failed_events == 1, "load_failed émis sur un échec")
    _expect(_failed_reason == &"corrupted", "raison corrupted transmise")
    _expect(_failed_backup, "backup annoncé disponible")

    _failed_events = 0
    _expect(not _manager.load_slot(1).ok, "slot corrompu toujours refusé")
    _expect(_failed_events == 0, "load_slot direct n'émet pas load_failed")


func _write_text(path: String, text: String) -> void:
    var file := FileAccess.open(path, FileAccess.WRITE)
    if file == null:
        _expect(false, "écriture de test")
        return
    file.store_string(text)
    file.close()


func _cleanup() -> void:
    var dir := DirAccess.open(TEST_DIR)
    if dir == null:
        return

    dir.list_dir_begin()
    var entry := dir.get_next()
    while entry != "":
        if not dir.current_is_dir():
            DirAccess.remove_absolute(TEST_DIR.path_join(entry))
        entry = dir.get_next()
    dir.list_dir_end()
    DirAccess.remove_absolute(TEST_DIR)


func _finish() -> void:
    if _failures > 0:
        push_error("test_save_state: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return

    print("test_save_state: état de fin et horloges OK")
    get_tree().quit(0)


func _on_resources_changed(_snapshot: Dictionary) -> void:
    _resources_events += 1


func _on_game_loaded(_slot: int, _ok: bool) -> void:
    _loaded_events += 1


func _on_game_saved(_slot: int, _ok: bool) -> void:
    _saved_events += 1


func _on_load_failed(_slot: int, reason: StringName, backup_available: bool) -> void:
    _failed_events += 1
    _failed_reason = reason
    _failed_backup = backup_available


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_save_state: %s" % label)

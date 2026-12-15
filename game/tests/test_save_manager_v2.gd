extends Node
## Test headless de la sauvegarde v2 : bâtiments, contrats, events et migration v1.

const SAVE_MANAGER_SCRIPT := preload("res://src/autoload/save_manager.gd")
const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const TEST_DIR := "user://test_saves_v2"

var _manager: Node
var _failures := 0
var _finished_signals := 0


func _ready() -> void:
    var timer := GameState.get_node_or_null("TickTimer") as Timer
    if timer != null:
        timer.stop()

    EventBus.run_finished.connect(_on_run_finished)
    _manager = SAVE_MANAGER_SCRIPT.new()
    _manager.base_dir = TEST_DIR
    add_child(_manager)
    _cleanup()

    _test_full_roundtrip()
    _test_burnout_sleep_roundtrip()
    _test_v1_migration()
    _test_waves()
    _test_corruption_and_backup()
    _test_semantic_invalid_backup_guard()
    _test_invalid_sections()

    _cleanup()
    _finish()


func _test_burnout_sleep_roundtrip() -> void:
    for requested_sleep in [false, true]:
        GameState.request_new_run(123)
        var cell := Vector2i.ZERO
        GameState._sim.add_building(&"desk", cell, Vector2i(2, 2))
        _apply_event_results(GameState._events.trigger(&"agent_burnout", GameState._event_context()))
        _expect(GameState._sim.get_building_at(cell).burnout, "burnout avant sauvegarde")
        if requested_sleep:
            _expect(GameState._sim.set_building_active(cell, false), "veille demandée pendant le burnout")
        _expect(_manager.save(1).ok, "sauvegarde pendant le burnout")
        GameState.request_new_run(999)
        _expect(_manager.load_slot(1).ok, "chargement pendant le burnout")
        var restored := GameState._sim.get_building_at(cell)
        _expect(restored != null and restored.burnout and not restored.active, "bureau restauré en burnout")
        if restored == null or GameState._events.burnouts.is_empty():
            _expect(false, "bureau et échéance restaurés")
            continue
        var remaining := int(GameState._events.burnouts[0].until_tick) - GameState._events.tick
        _apply_event_results(GameState._events.advance(remaining, GameState._event_context()))
        _expect(not restored.burnout, "burnout terminé après expiration")
        _expect(restored.active == not requested_sleep, "activité après expiration conforme à la demande")


func _test_full_roundtrip() -> void:
    GameState.request_new_run(123)
    GameState._sim.add_building(&"desk", Vector2i(0, 0), Vector2i(2, 2))
    GameState._sim.add_building(&"desk", Vector2i(2, 0), Vector2i(2, 2))
    GameState._sim.add_building(&"rack", Vector2i(4, 0), Vector2i(2, 2))
    GameState._sim.add_building(&"hub", Vector2i(6, 0), Vector2i(2, 2))
    GameState._sim.increment_purchase_count(&"desk")
    GameState._sim.increment_purchase_count(&"desk")
    GameState._sim.cash = 5000.0
    GameState._sim.commercial_revenue = 12000.0
    GameState._sim.slopshare = 12.0

    var first_building := GameState.get_buildings()[0]
    first_building.burnout = true
    first_building.active = false

    var contract_id: StringName = &""
    for offer in GameState.get_contract_offers():
        if not offer.locked:
            contract_id = offer.contract_id
            break
    _expect(contract_id != &"", "offre acceptée disponible")
    if contract_id != &"":
        EventBus.contract_accepted.emit(contract_id)
    GameState._on_tick()

    GameState._events.tick = 100
    _apply_event_results(GameState._events.trigger(&"hallucination", GameState._event_context()))
    _apply_event_results(GameState._events.trigger(&"agent_burnout", GameState._event_context()))
    GameState._events.choice_events_enabled = true
    _apply_event_results(GameState._events.trigger(&"data_leak", GameState._event_context()))
    _expect(GameState._events.is_waiting(), "event à choix actif avant sauvegarde")
    GameState._sim.cash_negative_ticks = 4

    var expected_snapshot := GameState.get_snapshot()
    var expected_window := GameState._sim.commercial_revenue_60s
    var expected_buildings := GameState.get_buildings()
    var expected_contract := GameState.get_active_contract()
    var expected_event := GameState.get_active_event()
    var expected_offers := GameState.get_contract_offers()
    var expected_event_tick: int = GameState._events.tick
    var expected_next_tick: int = GameState._events.next_event_tick
    var expected_last_event: StringName = GameState._events.last_event_id
    var expected_modifiers := GameState._events.modifiers.duplicate(true)
    var expected_burnouts := GameState._events.burnouts.duplicate(true)

    GameState._sim.victory = true
    _expect(_manager.save(1).reason == &"run_finished", "victoire figée : sauvegarde refusée")
    GameState._sim.victory = false
    var saved: Dictionary = _manager.save(1)
    _expect(saved.ok, "sauvegarde v2 complète")

    GameState.request_new_run(999)
    _expect(GameState.get_buildings().is_empty(), "run neuve vide les bâtiments")

    var loaded: Dictionary = _manager.load_slot(1)
    _expect(loaded.ok, "chargement v2 complet")
    _expect(_finished_signals == 0, "pas de run_finished au chargement")

    var snapshot := GameState.get_snapshot()
    _expect(snapshot.seed == 123, "seed v2 restauré")
    _expect(is_equal_approx(float(snapshot.cash), float(expected_snapshot.cash)), "cash v2 restauré")
    _expect(is_equal_approx(float(snapshot.slopshare), float(expected_snapshot.slopshare)), "slopshare v2 restauré")
    _expect(
        is_equal_approx(GameState._sim.commercial_revenue_60s, expected_window),
        "fenêtre 60 s restaurée"
    )
    _expect(not bool(snapshot.victory) and not bool(snapshot.finished), "partie en cours restaurée")
    _expect(GameState._sim.cash_negative_ticks == 4, "compteur de faillite restauré")
    _expect(not GameState.get_full_save_data().state.has("compute"), "compute absent de la v2")

    var buildings := GameState.get_buildings()
    _expect(buildings.size() == expected_buildings.size(), "bâtiments restaurés")
    _expect(GameState._sim.get_purchase_count(&"desk") == 2, "compteur d'achat restauré")
    if buildings.size() == expected_buildings.size():
        for i in range(buildings.size()):
            _expect(buildings[i].id == expected_buildings[i].id, "identifiant du bâtiment %d restauré" % i)
            _expect(buildings[i].cell == expected_buildings[i].cell, "cellule du bâtiment %d restaurée" % i)
            _expect(buildings[i].footprint == expected_buildings[i].footprint, "empreinte du bâtiment %d restaurée" % i)
            _expect(buildings[i].level == expected_buildings[i].level, "niveau du bâtiment %d restauré" % i)
            _expect(buildings[i].active == expected_buildings[i].active, "activité du bâtiment %d restaurée" % i)
            _expect(buildings[i].burnout == expected_buildings[i].burnout, "burnout du bâtiment %d restauré" % i)

    var active := GameState.get_active_contract()
    _expect(not active.is_empty(), "contrat actif restauré")
    if not active.is_empty():
        _expect(StringName(active.contract_id) == StringName(expected_contract.contract_id), "identifiant du contrat restauré")
        _expect(is_equal_approx(float(active.progress), float(expected_contract.progress)), "progression du contrat restaurée")
        _expect(int(active.deadline_tick) == int(expected_contract.deadline_tick), "échéance du contrat restaurée")
        _expect(is_equal_approx(float(active.quota), float(expected_contract.quota)), "quota du contrat restauré")
        _expect(is_equal_approx(float(active.prime), float(expected_contract.prime)), "prime du contrat restaurée")
    var offers := GameState.get_contract_offers()
    _expect(offers.size() == expected_offers.size(), "offres restaurées")
    if offers.size() == expected_offers.size():
        for i in range(offers.size()):
            _expect(StringName(offers[i].contract_id) == StringName(expected_offers[i].contract_id), "identifiant de l'offre %d restauré" % i)
            _expect(is_equal_approx(float(offers[i].quota), float(expected_offers[i].quota)), "quota de l'offre %d restauré" % i)
            _expect(is_equal_approx(float(offers[i].prime), float(expected_offers[i].prime)), "prime de l'offre %d restaurée" % i)
            _expect(bool(offers[i].locked) == bool(expected_offers[i].locked), "verrou de l'offre %d restauré" % i)

    _expect(GameState._events.is_waiting(), "event à choix restauré")
    var event := GameState.get_active_event()
    _expect(not event.is_empty(), "event actif restauré")
    if not event.is_empty():
        _expect(StringName(event.event_id) == &"data_leak", "identifiant de l'event restauré")
        _expect(int(event.started_tick) == int(expected_event.started_tick), "tick de départ de l'event restauré")
    _expect(GameState._events.tick == expected_event_tick, "tick des events restauré")
    _expect(GameState._events.next_event_tick == expected_next_tick, "prochain event restauré")
    _expect(GameState._events.last_event_id == expected_last_event, "dernier event restauré")
    _expect(GameState._events.modifiers.size() == expected_modifiers.size(), "modificateurs restaurés")
    if GameState._events.modifiers.size() == expected_modifiers.size():
        for i in range(expected_modifiers.size()):
            _expect(String(GameState._events.modifiers[i].kind) == String(expected_modifiers[i].kind), "type du modificateur %d restauré" % i)
            _expect(is_equal_approx(float(GameState._events.modifiers[i].value), float(expected_modifiers[i].value)), "valeur du modificateur %d restaurée" % i)
            _expect(int(GameState._events.modifiers[i].until_tick) == int(expected_modifiers[i].until_tick), "fin du modificateur %d restaurée" % i)
    _expect(GameState._events.burnouts.size() == expected_burnouts.size(), "burnouts restaurés")
    if GameState._events.burnouts.size() == expected_burnouts.size():
        for i in range(expected_burnouts.size()):
            _expect(GameState._events.burnouts[i].cell == expected_burnouts[i].cell, "cellule du burnout %d restaurée" % i)
            _expect(int(GameState._events.burnouts[i].until_tick) == int(expected_burnouts[i].until_tick), "fin du burnout %d restaurée" % i)
    _expect(GameState._events.choice_events_enabled, "drapeau des choix restauré")


func _test_waves() -> void:
    GameState.request_new_run(456)
    GameState._sim.pending_cash = -1.5
    GameState._sim.wave_progress = 49
    GameState._sim.wave_serial = 4
    GameState._sim.wave_amount = 7.5
    _expect(_manager.save(2).ok, "sauvegarde en cours de vague")
    var data := _read_json(_slot_path(2))
    _expect(data.version == 3, "format v3")
    for version in [3, 2]:
        data.version = version
        _write_text(_slot_path(2), JSON.stringify(data))
        GameState.request_new_run(789)
        _expect(_manager.load_slot(2).ok, "vague restaurée")
        var sim := GameState._sim
        _expect(sim.wave_progress == 49 and sim.pending_cash == -1.5, "solde en attente")
        _expect(sim.wave_serial == 4 and sim.wave_amount == 7.5, "dernier paiement")
        GameState._on_tick()
        _expect(sim.wave_serial == 5 and sim.wave_progress == 0, "versement au tick suivant")
    data.state.wave_progress = 50
    _write_text(_slot_path(2), JSON.stringify(data))
    _expect(not _manager.load_slot(2).ok, "position hors vague refusée")
    for key in ["pending_cash", "wave_progress", "wave_serial", "wave_amount"]:
        data.state.erase(key)
    _write_text(_slot_path(2), JSON.stringify(data))
    _expect(_manager.load_slot(2).ok, "ancienne v2 sans vagues")
    _expect(GameState._sim.wave_serial == 0 and GameState._sim.pending_cash == 0.0, "vague vide")
    _remove_slot(2)


func _test_v1_migration() -> void:
    GameState.request_new_run(77)
    var state := GameState.get_save_data()
    state["cash"] = 777.0
    var legacy := {
        "version": 1,
        "profile": str(PROFILE.id),
        "economy_version": PROFILE.economy_version,
        "saved_at": "2026-12-10T00:00:00",
        "state": state,
    }
    _write_text(_slot_path(2), JSON.stringify(legacy))

    var loaded: Dictionary = _manager.load_slot(2)
    _expect(loaded.ok, "migration v1 acceptée")
    var snapshot := GameState.get_snapshot()
    _expect(snapshot.seed == 77, "seed migré")
    _expect(is_equal_approx(float(snapshot.cash), 777.0), "cash migré")
    _expect(GameState.get_buildings().is_empty(), "bâtiments vides après migration")
    _expect(GameState.get_active_contract().is_empty(), "contrat vide après migration")
    _expect(GameState.get_contract_offers().size() == 3, "offres recréées après migration")
    _expect(GameState.get_active_event().is_empty(), "event vide après migration")
    _expect(GameState._events.tick == 0, "tick des events remis à zéro")
    _expect(GameState._events.modifiers.is_empty(), "modificateurs vides après migration")


func _test_corruption_and_backup() -> void:
    GameState.request_new_run(5)
    GameState._sim.cash = 1000.0
    _expect(_manager.save(3).ok, "sauvegarde v2 backup A")
    GameState._sim.cash = 2000.0
    _expect(_manager.save(3).ok, "sauvegarde v2 backup B")

    _write_text(_slot_path(3), "broken")
    var loaded: Dictionary = _manager.load_slot(3)
    _expect(not loaded.ok, "principal v2 corrompu refusé")
    _expect(loaded.reason == &"corrupted", "raison corrupted v2")
    _expect(loaded.backup_available, "backup v2 disponible")

    var backup: Dictionary = _manager.load_backup(3)
    _expect(backup.ok, "backup v2 chargé")
    _expect(is_equal_approx(float(GameState.get_snapshot().cash), 1000.0), "backup v2 contient l'état A")


func _test_semantic_invalid_backup_guard() -> void:
    _remove_slot(3)
    GameState.request_new_run(8)
    GameState._sim.cash = 1000.0
    _expect(_manager.save(3).ok, "sauvegarde sémantique A")
    GameState._sim.cash = 2000.0
    _expect(_manager.save(3).ok, "sauvegarde sémantique B")

    var invalid := _read_json(_slot_path(3))
    invalid["contracts"] = {
        "tick": 0,
        "offers": [{
            "contract_id": "inconnu",
            "quota": 1.0,
            "prime": 10.0,
            "locked": false,
            "reason": "",
        }],
        "active": {},
        "recent_sales": [],
    }
    _write_text(_slot_path(3), JSON.stringify(invalid))

    GameState._sim.cash = 3000.0
    _expect(_manager.save(3).ok, "sauvegarde sémantique C")
    var backup: Dictionary = _manager.load_backup(3)
    _expect(backup.ok, "backup sémantique chargé")
    _expect(is_equal_approx(float(GameState.get_snapshot().cash), 1000.0), "backup sémantique intact")


func _test_invalid_sections() -> void:
    GameState.request_new_run(6)
    _expect(_manager.save(1).ok, "sauvegarde v2 de référence")
    var reference := _read_json(_slot_path(1))

    var broken_buildings := reference.duplicate(true)
    broken_buildings["buildings"] = []
    _write_text(_slot_path(2), JSON.stringify(broken_buildings))
    _expect(not _manager.load_slot(2).ok, "bâtiments de type invalide refusés")

    var broken_contracts := reference.duplicate(true)
    broken_contracts["contracts"] = {
        "tick": 0,
        "offers": [{
            "contract_id": "inconnu",
            "quota": 1.0,
            "prime": 10.0,
            "locked": false,
            "reason": "",
        }],
        "active": {},
        "recent_sales": [],
    }
    _write_text(_slot_path(2), JSON.stringify(broken_contracts))
    _expect(not _manager.load_slot(2).ok, "contrat inconnu refusé")

    var broken_events := reference.duplicate(true)
    broken_events["events"] = { "tick": -1 }
    _write_text(_slot_path(2), JSON.stringify(broken_events))
    _expect(not _manager.load_slot(2).ok, "event invalide refusé")

    var broken_sales := reference.duplicate(true)
    broken_sales["contracts"] = {
        "tick": 0,
        "offers": [],
        "active": {},
        "recent_sales": [-1.0],
    }
    _write_text(_slot_path(2), JSON.stringify(broken_sales))
    _expect(not _manager.load_slot(2).ok, "ventes récentes négatives refusées")


func _apply_event_results(results: Array[Dictionary]) -> void:
    for result in results:
        GameState._apply_event_result(result)


func _on_run_finished(_victory: bool, _stats: Dictionary) -> void:
    _finished_signals += 1


func _slot_path(slot: int) -> String:
    return TEST_DIR.path_join("slot_%d.json" % slot)


func _remove_slot(slot: int) -> void:
    for suffix in ["", ".bak", ".tmp"]:
        var path := TEST_DIR.path_join("slot_%d.json%s" % [slot, suffix])
        if FileAccess.file_exists(path):
            DirAccess.remove_absolute(path)


func _write_text(path: String, text: String) -> void:
    DirAccess.make_dir_recursive_absolute(TEST_DIR)
    var file := FileAccess.open(path, FileAccess.WRITE)
    _expect(file != null, "écriture de test")
    if file != null:
        file.store_string(text)
        file.close()


func _read_json(path: String) -> Dictionary:
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return {}
    var text := file.get_as_text()
    file.close()
    var json := JSON.new()
    if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
        return {}
    return json.data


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
        push_error("test_save_manager_v2: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return

    print("test_save_manager_v2: sauvegarde complète OK")
    get_tree().quit(0)


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_save_manager_v2: %s" % label)

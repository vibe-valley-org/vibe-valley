extends Node
## Test headless de SaveManager : slots, rechargement, corruption, backup et migration.
##
## LancÃ© comme scÃ¨ne pour que les autoloads EventBus et GameState existent :
## godot --headless --path game res://tests/test_save_manager.tscn

const SAVE_MANAGER_SCRIPT := preload("res://src/autoload/save_manager.gd")
const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const TEST_DIR := "user://test_saves"

var _manager: Node
var _failures := 0


func _ready() -> void:
    _manager = SAVE_MANAGER_SCRIPT.new()
    _manager.base_dir = TEST_DIR
    add_child(_manager)
    _cleanup()

    _test_save_load()
    _test_corruption()
    _test_backup()
    _test_corrupt_main_preserves_backup()
    _test_unreadable_old_main_preserves_backup()
    _test_missing_section_preserves_backup()
    _test_missing_main_recovery()
    _test_slots_and_info()
    _test_migration()
    _test_version_too_recent()
    _test_broken_migration()
    _test_backup_migration()
    _test_backup_of_older_version()
    _test_temp_cleanup()
    _test_slot_info_validation()
    _test_invalid_types()
    _test_genuine_seed_round_trip()
    _test_economy_mismatch()

    _cleanup()
    _finish()


func _test_save_load() -> void:
    GameState.request_new_run(123)
    var data := GameState.get_save_data()
    data["cash"] = 4321.0
    data["hype"] = 50.0
    data["reputation"] = 70.0
    data["slop_meter"] = 33
    _expect(GameState.load_save_data(data), "Ã©tat de test chargÃ©")

    var saved: Dictionary = _manager.save(1)
    _expect(saved.ok, "sauvegarde slot 1")
    _expect(_manager.has_save(1), "slot 1 prÃ©sent")

    GameState.request_new_run(999)
    var loaded: Dictionary = _manager.load_slot(1)
    _expect(loaded.ok, "chargement slot 1")

    var snapshot := GameState.get_snapshot()
    _expect(snapshot.seed == 123, "seed restaurÃ©")
    _expect(is_equal_approx(snapshot.cash, 4321.0), "argent restaurÃ©")
    _expect(is_equal_approx(snapshot.hype, 50.0), "hype restaurÃ©e")
    _expect(is_equal_approx(snapshot.reputation, 70.0), "rÃ©putation restaurÃ©e")
    _expect(snapshot.slop_meter == 33, "slop meter restaurÃ©")


func _test_corruption() -> void:
    var path := TEST_DIR.path_join("slot_2.json")
    _write_text(path, "{ceci n'est pas du json")

    var loaded: Dictionary = _manager.load_slot(2)
    _expect(not loaded.ok, "sauvegarde corrompue refusÃ©e")
    _expect(loaded.reason == &"corrupted", "raison corrupted")
    _expect(not loaded.backup_available, "aucun backup")
    _expect(_read_text(path) == "{ceci n'est pas du json", "fichier corrompu non Ã©crasÃ©")


func _test_backup() -> void:
    var data := GameState.get_save_data()
    data["cash"] = 9999.0
    _expect(GameState.load_save_data(data), "Ã©tat backup chargÃ©")
    _expect(_manager.save(1).ok, "seconde sauvegarde slot 1")

    var path := TEST_DIR.path_join("slot_1.json")
    _write_text(path, "broken")
    var loaded: Dictionary = _manager.load_slot(1)
    _expect(not loaded.ok, "slot 1 corrompu refusÃ©")
    _expect(loaded.reason == &"corrupted", "raison corrupted slot 1")
    _expect(loaded.backup_available, "backup disponible")

    var backup: Dictionary = _manager.load_backup(1)
    _expect(backup.ok, "backup chargÃ©")
    _expect(is_equal_approx(GameState.get_snapshot().cash, 4321.0), "backup contient l'Ã©tat prÃ©cÃ©dent")
    _expect(_read_text(path) == "broken", "backup ne rÃ©Ã©crit pas le fichier corrompu")


func _test_slots_and_info() -> void:
    _expect(_manager.save(0).reason == &"invalid_slot", "slot 0 invalide")
    _expect(_manager.save(4).reason == &"invalid_slot", "slot 4 invalide")
    _expect(_manager.save(3).ok, "sauvegarde slot 3")

    var info: Dictionary = _manager.slot_info(3)
    _expect(info.exists, "info slot 3 existe")
    _expect(not info.corrupted, "info slot 3 saine")
    _expect(info.version == SAVE_MANAGER_SCRIPT.SAVE_VERSION, "version slot 3")

    var corrupt_info: Dictionary = _manager.slot_info(2)
    _expect(corrupt_info.exists, "info slot 2 existe")
    _expect(corrupt_info.corrupted, "info slot 2 corrompue")


func _test_migration() -> void:
    GameState.request_new_run(77)
    var state := GameState.get_save_data()
    state["cash"] = 6543.0
    state["hype"] = 42.0
    state["act"] = 2
    var version_zero := {
        "saved_at": "2026-12-10T00:00:00",
        "state": state,
    }
    _write_text(TEST_DIR.path_join("slot_3.json"), JSON.stringify(version_zero))

    GameState.request_new_run(1)
    var loaded: Dictionary = _manager.load_slot(3)
    _expect(loaded.ok, "sauvegarde sans numéro de version migrée")
    var snapshot := GameState.get_snapshot()
    _expect(is_equal_approx(snapshot.cash, 6543.0), "cash v0 conservé")
    _expect(is_equal_approx(snapshot.hype, 42.0), "hype v0 conservée")
    _expect(snapshot.act == 2, "acte v0 conservé")
    _expect(snapshot.seed == 77, "seed v0 conservée")

    var info: Dictionary = _manager.slot_info(3)
    _expect(info.exists, "slot migré visible")
    _expect(info.version == SAVE_MANAGER_SCRIPT.SAVE_VERSION, "slot migré vu à la version courante")

    state = GameState.get_save_data()
    state["cash"] = 111.0
    _expect(GameState.load_save_data(state), "état v0 explicite préparé")
    state["run_seed"] = 42
    var explicit_zero := {
        "version": 0,
        "state": state,
    }
    _write_text(TEST_DIR.path_join("slot_3.json"), JSON.stringify(explicit_zero))
    loaded = _manager.load_slot(3)
    _expect(loaded.ok, "version 0 explicite migrée")
    _expect(is_equal_approx(GameState.get_snapshot().cash, 111.0), "état v0 explicite rechargé")
    _expect(GameState.get_snapshot().seed == 42, "seed numérique v0 relue")


func _test_version_too_recent() -> void:
    var state := GameState.get_save_data()
    var data := {
        "version": SAVE_MANAGER_SCRIPT.SAVE_VERSION + 1,
        "profile": str(PROFILE.id),
        "economy_version": PROFILE.economy_version,
        "saved_at": "2026-12-10T00:00:00",
        "state": state,
    }
    _write_text(TEST_DIR.path_join("slot_3.json"), JSON.stringify(data))
    var loaded: Dictionary = _manager.load_slot(3)
    _expect(not loaded.ok, "version future refusée")
    _expect(loaded.reason == &"version_too_recent", "raison version_too_recent")

    data["version"] = "abc"
    _write_text(TEST_DIR.path_join("slot_3.json"), JSON.stringify(data))
    loaded = _manager.load_slot(3)
    _expect(not loaded.ok, "version illisible refusée")
    _expect(loaded.reason == &"migration_failed", "raison migration_failed")


func _test_broken_migration() -> void:
    GameState.request_new_run(93)
    var version_zero := { "state": GameState.get_save_data() }
    _write_text(TEST_DIR.path_join("slot_3.json"), JSON.stringify(version_zero))

    _manager._migrations[0] = func(data):
        var broken: Dictionary = data.duplicate(true)
        broken["version"] = SAVE_MANAGER_SCRIPT.SAVE_VERSION + 1
        return broken

    var loaded: Dictionary = _manager.load_slot(3)
    _expect(not loaded.ok, "migration incohérente refusée")
    _expect(loaded.reason == &"migration_failed", "raison migration_failed sur migration incohérente")

    _manager._migrations[0] = Callable(_manager, "_migrate_v0_to_v1")
    _expect(_manager.load_slot(3).ok, "migration réparée acceptée")


func _test_backup_migration() -> void:
    _remove_slot(2)
    GameState.request_new_run(88)
    var state := GameState.get_save_data()
    state["cash"] = 777.0
    var version_zero := { "state": state }
    _write_text(TEST_DIR.path_join("slot_2.json" + SAVE_MANAGER_SCRIPT.BACKUP_SUFFIX), JSON.stringify(version_zero))

    GameState.request_new_run(1)
    var backup: Dictionary = _manager.load_backup(2)
    _expect(backup.ok, "backup v0 migré au chargement")
    _expect(is_equal_approx(GameState.get_snapshot().cash, 777.0), "état du backup v0 conservé")


func _test_corrupt_main_preserves_backup() -> void:
    _remove_slot(1)
    GameState.request_new_run(11)
    var state_a := GameState.get_save_data()
    state_a["cash"] = 1111.0
    _expect(GameState.load_save_data(state_a), "état A backup")
    _expect(_manager.save(1).ok, "save A backup")

    var state_b := GameState.get_save_data()
    state_b["cash"] = 2222.0
    _expect(GameState.load_save_data(state_b), "état B backup")
    _expect(_manager.save(1).ok, "save B backup")

    _write_text(TEST_DIR.path_join("slot_1.json"), "corrupt")

    var state_c := GameState.get_save_data()
    state_c["cash"] = 3333.0
    _expect(GameState.load_save_data(state_c), "état C backup")
    _expect(_manager.save(1).ok, "save C sur principal corrompu")

    var backup: Dictionary = _manager.load_backup(1)
    _expect(backup.ok, "backup sain conservé")
    _expect(is_equal_approx(GameState.get_snapshot().cash, 1111.0), "backup contient A")


func _test_unreadable_old_main_preserves_backup() -> void:
    _remove_slot(1)
    GameState.request_new_run(31)
    var state_a := GameState.get_save_data()
    state_a["cash"] = 1212.0
    _expect(GameState.load_save_data(state_a), "état A ancien principal")
    _expect(_manager.save(1).ok, "save A ancien principal")

    var state_b := GameState.get_save_data()
    state_b["cash"] = 3434.0
    _expect(GameState.load_save_data(state_b), "état B ancien principal")
    _expect(_manager.save(1).ok, "save B ancien principal")

    # Principal lisible en v1 mais incohérent : il ne doit pas écraser le backup.
    var broken_state := GameState.get_save_data()
    broken_state["cash"] = "beaucoup"
    var broken := {
        "version": 1,
        "profile": str(PROFILE.id),
        "economy_version": PROFILE.economy_version,
        "saved_at": "2026-12-10T00:00:00",
        "state": broken_state,
    }
    _write_text(TEST_DIR.path_join("slot_1.json"), JSON.stringify(broken))

    var state_c := GameState.get_save_data()
    state_c["cash"] = 5656.0
    _expect(GameState.load_save_data(state_c), "état C ancien principal")
    _expect(_manager.save(1).ok, "save C sur principal illisible")

    var backup: Dictionary = _manager.load_backup(1)
    _expect(backup.ok, "backup valide conservé face à un ancien principal illisible")
    _expect(is_equal_approx(GameState.get_snapshot().cash, 1212.0), "backup contient A")


func _test_missing_section_preserves_backup() -> void:
    _remove_slot(1)
    GameState.request_new_run(41)
    var payload := GameState.get_full_save_data()
    payload["buildings"] = {
        "instances": [
            {
                "id": "desk",
                "cell": { "x": 0, "y": 0 },
                "footprint": { "x": 1, "y": 1 },
                "level": 1,
                "active": true,
                "burnout": false,
                "sleep_after_burnout": false,
            }
        ],
        "purchase_counts": { "desk": 1 },
    }
    _expect(GameState.load_full_save_data(payload), "état avec bureau")
    _expect(_manager.save(1).ok, "save avec bureau")

    var state_b := GameState.get_save_data()
    state_b["cash"] = 7878.0
    _expect(GameState.load_save_data(state_b), "état B section absente")
    _expect(_manager.save(1).ok, "save B section absente")

    var path := TEST_DIR.path_join("slot_1.json")
    var data: Dictionary = JSON.parse_string(_read_text(path))
    data.erase("buildings")
    _write_text(path, JSON.stringify(data))

    var info: Dictionary = _manager.slot_info(1)
    _expect(info.exists, "slot section absente existe")
    _expect(info.corrupted, "slot à la section absente marqué corrompu")
    var loaded: Dictionary = _manager.load_slot(1)
    _expect(not loaded.ok, "chargement refusé pour section absente")
    _expect(loaded.reason == &"corrupted", "raison corrupted pour section absente")

    var state_c := GameState.get_save_data()
    state_c["cash"] = 9090.0
    _expect(GameState.load_save_data(state_c), "état C section absente")
    _expect(_manager.save(1).ok, "save C sur section absente")

    var backup: Dictionary = _manager.load_backup(1)
    _expect(backup.ok, "backup valide conservé face à une section absente")
    _expect(GameState.get_buildings().size() == 1, "backup garde le bureau")
    _expect(GameState.get_buildings()[0].id == &"desk", "backup garde l'identifiant du bureau")


func _test_missing_main_recovery() -> void:
    _remove_slot(1)
    GameState.request_new_run(12)
    var state_a := GameState.get_save_data()
    state_a["cash"] = 4444.0
    _expect(GameState.load_save_data(state_a), "état A recovery")
    _expect(_manager.save(1).ok, "save A recovery")

    var state_b := GameState.get_save_data()
    state_b["cash"] = 5555.0
    _expect(GameState.load_save_data(state_b), "état B recovery")
    _expect(_manager.save(1).ok, "save B recovery")

    var path := TEST_DIR.path_join("slot_1.json")
    DirAccess.remove_absolute(path)

    var loaded: Dictionary = _manager.load_slot(1)
    _expect(not loaded.ok, "principal absent refusé")
    _expect(loaded.reason == &"no_save", "raison no_save")
    _expect(loaded.backup_available, "backup proposé")

    var info: Dictionary = _manager.slot_info(1)
    _expect(info.backup_available, "slot_info backup disponible")

    var backup: Dictionary = _manager.load_backup(1)
    _expect(backup.ok, "backup chargé après interruption")
    _expect(is_equal_approx(GameState.get_snapshot().cash, 4444.0), "backup recovery contient A")


func _remove_slot(slot: int) -> void:
    for suffix in ["", ".bak", ".tmp"]:
        var path := TEST_DIR.path_join("slot_%d.json%s" % [slot, suffix])
        if FileAccess.file_exists(path):
            DirAccess.remove_absolute(path)


func _test_backup_of_older_version() -> void:
    _remove_slot(2)
    GameState.request_new_run(91)
    var old_state := GameState.get_save_data()
    old_state["cash"] = 6060.0
    var version_zero := { "state": old_state }
    _write_text(TEST_DIR.path_join("slot_2.json"), JSON.stringify(version_zero))

    GameState.request_new_run(92)
    _expect(_manager.save(2).ok, "sauvegarde sur une v0")
    _expect(
        FileAccess.file_exists(TEST_DIR.path_join("slot_2.json" + SAVE_MANAGER_SCRIPT.BACKUP_SUFFIX)),
        "backup créé pour une v0"
    )

    GameState.request_new_run(1)
    var backup: Dictionary = _manager.load_backup(2)
    _expect(backup.ok, "backup v0 relu")
    _expect(is_equal_approx(GameState.get_snapshot().cash, 6060.0), "backup v0 contient l'ancien état")
    _expect(GameState.get_snapshot().seed == 91, "backup v0 garde son seed")


func _test_temp_cleanup() -> void:
    _remove_slot(2)
    var blocked := TEST_DIR.path_join("slot_2.json")
    _expect(DirAccess.make_dir_recursive_absolute(blocked) == OK, "dossier bloquant créé")

    var saved: Dictionary = _manager.save(2)
    _expect(not saved.ok, "renommage vers un dossier refusé")
    _expect(saved.reason == &"io_error", "raison io_error au renommage")
    _expect(not FileAccess.file_exists(blocked + SAVE_MANAGER_SCRIPT.TEMP_SUFFIX), "temporaire nettoyé")

    DirAccess.remove_absolute(blocked)
    _expect(_manager.save(2).ok, "sauvegarde suivante acceptée")
    _expect(not FileAccess.file_exists(blocked + SAVE_MANAGER_SCRIPT.TEMP_SUFFIX), "aucun temporaire après succès")


func _test_slot_info_validation() -> void:
    var state := GameState.get_save_data()
    state["cash"] = "beaucoup"
    _write_save(2, state)
    var info: Dictionary = _manager.slot_info(2)
    _expect(info.exists, "slot incohérent existe")
    _expect(info.corrupted, "slot au JSON valide mais incohérent marqué corrompu")
    _expect(not info.has("cash"), "aucune valeur inventée dans l'aperçu")

    _write_save(2, GameState.get_save_data())
    info = _manager.slot_info(2)
    _expect(not info.corrupted, "slot sain non corrompu")
    _expect(is_equal_approx(float(info.cash), float(GameState.get_snapshot().cash)), "cash validé dans l'aperçu")

    var version_zero := { "state": GameState.get_save_data() }
    _write_text(TEST_DIR.path_join("slot_2.json"), JSON.stringify(version_zero))
    info = _manager.slot_info(2)
    _expect(not info.corrupted, "slot v0 lisible")
    _expect(info.version == SAVE_MANAGER_SCRIPT.SAVE_VERSION, "slot v0 vu à la version courante")

    # Une section v2 invalide doit aussi invalider l'aperçu, pas seulement `state`.
    _expect(_manager.save(2).ok, "sauvegarde v2 pour sections")
    var section_path := TEST_DIR.path_join("slot_2.json")
    var section_data = JSON.parse_string(_read_text(section_path))
    section_data["events"] = "pas un dictionnaire"
    _write_text(section_path, JSON.stringify(section_data))
    info = _manager.slot_info(2)
    _expect(info.exists, "slot events invalides existe")
    _expect(info.corrupted, "slot aux events invalides marqué corrompu")
    _expect(not info.has("cash"), "aucune valeur inventée pour events invalides")
    var loaded: Dictionary = _manager.load_slot(2)
    _expect(not loaded.ok, "chargement refusé pour events invalides")
    _expect(loaded.reason == &"corrupted", "raison corrupted pour events invalides")


func _test_invalid_types() -> void:
    var state := GameState.get_save_data()
    state["cash"] = "nan"
    _write_save(2, state)
    var loaded: Dictionary = _manager.load_slot(2)
    _expect(not loaded.ok, "cash en chaîne refusé")

    state = GameState.get_save_data()
    state["run_seed"] = "abc"
    _write_save(2, state)
    loaded = _manager.load_slot(2)
    _expect(not loaded.ok, "seed en chaîne refusé")

    state = GameState.get_save_data()
    state["cash"] = null
    _write_save(2, state)
    loaded = _manager.load_slot(2)
    _expect(not loaded.ok, "cash null refusé")

    state = GameState.get_save_data()
    state["hype"] = 200.0
    _write_save(2, state)
    loaded = _manager.load_slot(2)
    _expect(not loaded.ok, "hype hors bornes refusée")

    state = GameState.get_save_data()
    state["speed"] = 1.5
    _write_save(2, state)
    loaded = _manager.load_slot(2)
    _expect(not loaded.ok, "vitesse invalide refusée")


func _test_genuine_seed_round_trip() -> void:
    GameState.request_new_run(SimState.MAX_SAFE_INTEGER - 1)
    _expect(_manager.save(1).ok, "sauvegarde du seed maximal")
    var text := _read_text(TEST_DIR.path_join("slot_1.json"))
    _expect(text.contains("\"9007199254740991\""), "seed écrite en chaîne dans le JSON")

    GameState.request_new_run(1)
    _expect(_manager.load_slot(1).ok, "rechargement du seed maximal")
    _expect(GameState.get_snapshot().seed == SimState.MAX_SAFE_INTEGER - 1, "seed maximale exacte")


func _test_economy_mismatch() -> void:
    var data := {
        "version": 1,
        "profile": "B",
        "economy_version": "B-1",
        "saved_at": "2026-12-10T00:00:00",
        "state": GameState.get_save_data(),
    }
    _write_text(TEST_DIR.path_join("slot_3.json"), JSON.stringify(data))
    var loaded: Dictionary = _manager.load_slot(3)
    _expect(not loaded.ok, "profil économique différent refusé")
    _expect(loaded.reason == &"economy_mismatch", "raison economy_mismatch")


func _write_save(slot: int, state: Dictionary) -> void:
    var data := {
        "version": 1,
        "profile": str(PROFILE.id),
        "economy_version": PROFILE.economy_version,
        "saved_at": "2026-12-10T00:00:00",
        "state": state,
    }
    _write_text(TEST_DIR.path_join("slot_%d.json" % slot), JSON.stringify(data))


func _write_text(path: String, text: String) -> void:
    var file := FileAccess.open(path, FileAccess.WRITE)
    _expect(file != null, "Ã©criture de test")
    if file != null:
        file.store_string(text)
        file.close()


func _read_text(path: String) -> String:
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return ""
    var text := file.get_as_text()
    file.close()
    return text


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
        push_error("test_save_manager: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return

    print("test_save_manager: slots, backup et migration OK")
    get_tree().quit(0)


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_save_manager: %s" % label)

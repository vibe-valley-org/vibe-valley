extends Node
## Sauvegarde versionnée, trois slots et backup.
##
## R2 seul écrit et lit les fichiers. Une sauvegarde corrompue n'est jamais
## écrasée silencieusement : le backup reste disponible.

const SAVE_VERSION := 2
const SLOT_COUNT := 3
const SAVE_DIR := "user://saves"
const BACKUP_SUFFIX := ".bak"
const TEMP_SUFFIX := ".tmp"
const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const BUILDINGS: BuildingLibrary = preload("res://data/buildings/building_library.tres")
const CONTRACTS: ContractLibrary = preload("res://data/contracts/contract_library.tres")
const EVENTS: EventLibrary = preload("res://data/events/event_library.tres")

var base_dir: String = SAVE_DIR


func _ready() -> void:
    EventBus.save_requested.connect(_on_save_requested)
    EventBus.load_requested.connect(_on_load_requested)


func has_save(slot: int) -> bool:
    return _valid_slot(slot) and FileAccess.file_exists(_slot_path(slot))


func save(slot: int) -> Dictionary:
    if not _valid_slot(slot):
        return _save_result(slot, false, &"invalid_slot", {}, false)
    if GameState.is_run_over():
        return _save_result(slot, false, &"run_finished")
    if not _ensure_dir():
        return _save_result(slot, false, &"io_error")

    var payload := GameState.get_full_save_data()
    var data := {
        "version": SAVE_VERSION,
        "profile": str(PROFILE.id),
        "economy_version": PROFILE.economy_version,
        "saved_at": Time.get_datetime_string_from_system(true),
        "state": payload.state,
        "buildings": payload.buildings,
        "contracts": payload.contracts,
        "events": payload.events,
    }
    var path := _slot_path(slot)
    var temp := path + TEMP_SUFFIX

    if FileAccess.file_exists(temp):
        DirAccess.remove_absolute(temp)

    var file := FileAccess.open(temp, FileAccess.WRITE)
    if file == null:
        return _save_result(slot, false, &"io_error")
    file.store_string(JSON.stringify(data))
    file.close()

    if FileAccess.file_exists(path) and _is_valid_save_file(path):
        if DirAccess.copy_absolute(path, path + BACKUP_SUFFIX) != OK:
            return _save_result(slot, false, &"io_error")

    if DirAccess.rename_absolute(temp, path) != OK:
        return _save_result(slot, false, &"io_error")

    return _save_result(slot, true)


func load_slot(slot: int) -> Dictionary:
    if not _valid_slot(slot):
        return _load_result(slot, false, &"invalid_slot", {}, false)

    var path := _slot_path(slot)
    if not FileAccess.file_exists(path):
        return _load_result(slot, false, &"no_save", _backup_info(path))

    var data := _read_save(path)
    if data.is_empty():
        return _load_result(slot, false, &"corrupted", _backup_info(path))

    var version := int(data.get("version", 0))
    if version > SAVE_VERSION:
        return _load_result(slot, false, &"version_too_recent")
    if version < SAVE_VERSION:
        data = _migrate(data)
        if data.is_empty():
            return _load_result(slot, false, &"migration_failed", _backup_info(path))

    if str(data.get("profile", "")) != str(PROFILE.id) or str(data.get("economy_version", "")) != PROFILE.economy_version:
        return _load_result(slot, false, &"economy_mismatch", _backup_info(path))

    if not _load_full_save(data):
        return _load_result(slot, false, &"corrupted", _backup_info(path))

    return _load_result(slot, true)


func load_backup(slot: int) -> Dictionary:
    if not _valid_slot(slot):
        return _load_result(slot, false, &"invalid_slot", {}, false)

    var backup := _slot_path(slot) + BACKUP_SUFFIX
    if not FileAccess.file_exists(backup):
        return _load_result(slot, false, &"no_backup")

    var data := _read_save(backup)
    if data.is_empty():
        return _load_result(slot, false, &"corrupted")
    var version := int(data.get("version", 0))
    if version > SAVE_VERSION:
        return _load_result(slot, false, &"version_too_recent")
    if version < SAVE_VERSION:
        data = _migrate(data)
        if data.is_empty():
            return _load_result(slot, false, &"migration_failed")
    if str(data.get("profile", "")) != str(PROFILE.id) or str(data.get("economy_version", "")) != PROFILE.economy_version:
        return _load_result(slot, false, &"economy_mismatch")
    if not _load_full_save(data):
        return _load_result(slot, false, &"corrupted")

    return _load_result(slot, true, &"", { "backup": true })


func slot_info(slot: int) -> Dictionary:
    if not _valid_slot(slot):
        return { "exists": false, "error": &"invalid_slot" }

    var path := _slot_path(slot)
    if not FileAccess.file_exists(path):
        return { "exists": false, "backup_available": FileAccess.file_exists(path + BACKUP_SUFFIX) }

    var data := _read_save(path)
    if data.is_empty():
        return { "exists": true, "corrupted": true, "backup_available": FileAccess.file_exists(path + BACKUP_SUFFIX) }

    var state_value = data.get("state", {})
    var state: Dictionary = state_value if typeof(state_value) == TYPE_DICTIONARY else {}
    return {
        "exists": true,
        "corrupted": false,
        "backup_available": FileAccess.file_exists(path + BACKUP_SUFFIX),
        "version": int(data.get("version", 0)),
        "profile": str(data.get("profile", "")),
        "economy_version": str(data.get("economy_version", "")),
        "saved_at": str(data.get("saved_at", "")),
        "seed": int(state.get("run_seed", 0)),
        "act": int(state.get("act", 1)),
        "cash": float(state.get("cash", 0.0)),
        "slopshare": float(state.get("slopshare", 0.0)),
    }


func _on_save_requested(slot: int) -> void:
    save(slot)


func _on_load_requested(slot: int) -> void:
    load_slot(slot)


func _save_result(
    slot: int, ok: bool, reason: StringName = &"", extra: Dictionary = {}, notify := true
) -> Dictionary:
    var result := { "ok": ok, "slot": slot }
    if reason != &"":
        result["reason"] = reason
    result.merge(extra, true)
    if notify:
        EventBus.game_saved.emit(slot, ok)
    return result


func _load_result(
    slot: int, ok: bool, reason: StringName = &"", extra: Dictionary = {}, notify := true
) -> Dictionary:
    var result := { "ok": ok, "slot": slot }
    if reason != &"":
        result["reason"] = reason
    result.merge(extra, true)
    if notify:
        EventBus.game_loaded.emit(slot, ok)
    return result


func _load_full_save(data: Dictionary) -> bool:
    if typeof(data.get("state")) != TYPE_DICTIONARY:
        return false
    return GameState.load_full_save_data({
        "state": data.state,
        "buildings": data.get("buildings", {}),
        "contracts": data.get("contracts", {}),
        "events": data.get("events", {}),
    })


func _is_valid_save_file(path: String) -> bool:
    var data := _read_save(path)
    if data.is_empty():
        return false
    var version := int(data.get("version", 0))
    if version < 1 or version > SAVE_VERSION:
        return false
    if str(data.get("profile", "")) != str(PROFILE.id) or str(data.get("economy_version", "")) != PROFILE.economy_version:
        return false
    if not data.has("state") or typeof(data.state) != TYPE_DICTIONARY:
        return false
    for section in ["buildings", "contracts", "events"]:
        if data.has(section) and typeof(data[section]) != TYPE_DICTIONARY:
            return false

    var probe := SimState.new()
    if not probe.from_save_data(data.state):
        return false
    if not probe.load_buildings_from_save_data(data.get("buildings", {})):
        return false
    for building in probe.get_buildings():
        if BUILDINGS.get_by_id(building.id) == null:
            return false
        if (
            building.cell.x < 0
            or building.cell.y < 0
            or building.cell.x + building.footprint.x > PROFILE.map_size.x
            or building.cell.y + building.footprint.y > PROFILE.map_size.y
        ):
            return false

    var contracts_probe := ContractManager.new(PROFILE, CONTRACTS)
    if not contracts_probe.from_save_data(data.get("contracts", {})):
        return false
    var events_probe := EventManager.new(PROFILE, EVENTS)
    if not events_probe.from_save_data(data.get("events", {})):
        return false
    return true


func _read_save(path: String) -> Dictionary:
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return {}
    var text := file.get_as_text()
    file.close()

    var json := JSON.new()
    if json.parse(text) != OK:
        return {}
    if typeof(json.data) != TYPE_DICTIONARY:
        return {}
    return json.data


func _migrate(data: Dictionary) -> Dictionary:
    var version := int(data.get("version", 0))
    if version == 1:
        var migrated := data.duplicate(true)
        migrated["version"] = 2
        migrated["buildings"] = { "instances": [], "purchase_counts": {} }
        migrated["contracts"] = {}
        migrated["events"] = {}
        return migrated
    return {}


func _backup_info(path: String) -> Dictionary:
    return { "backup_available": FileAccess.file_exists(path + BACKUP_SUFFIX) }


func _ensure_dir() -> bool:
    if DirAccess.dir_exists_absolute(base_dir):
        return true
    return DirAccess.make_dir_recursive_absolute(base_dir) == OK


func _valid_slot(slot: int) -> bool:
    return slot >= 1 and slot <= SLOT_COUNT


func _slot_path(slot: int) -> String:
    return base_dir.path_join("slot_%d.json" % slot)


func delete_slot(slot: int) -> Dictionary:
    ## Suppression explicite du slot et de son backup après confirmation UI.
    if not _valid_slot(slot):
        return { "ok": false, "reason": &"invalid_slot" }
    var path := _slot_path(slot)
    var found := false
    for candidate in [path, path + BACKUP_SUFFIX]:
        if FileAccess.file_exists(candidate):
            found = true
            if DirAccess.remove_absolute(candidate) != OK:
                return { "ok": false, "reason": &"io_error" }
    if not found:
        return { "ok": false, "reason": &"no_save" }
    return { "ok": true }

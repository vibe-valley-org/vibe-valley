extends Node
## Sauvegarde versionnée, trois slots et backup.
##
## R2 seul écrit et lit les fichiers. Une sauvegarde corrompue n'est jamais
## écrasée silencieusement : le backup reste disponible.

## Tout changement de schéma de `SimState` doit bumper `SAVE_VERSION` et ajouter
## une entrée dans `_migrations`, sinon les sauvegardes existantes deviennent
## illisibles. Une migration ne touche qu'à l'en-tête ou aux champs renommés.
const SAVE_VERSION := 1
const SLOT_COUNT := 3
const SAVE_DIR := "user://saves"
const BACKUP_SUFFIX := ".bak"
const TEMP_SUFFIX := ".tmp"
const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")

var base_dir: String = SAVE_DIR
## Source de l'état de jeu : l'autoload `GameState` en production, ou un double
## injecté avant `_ready` pour tester les slots sans état global.
var state_source: Object = null
## Migrations par version source : `{ version: Callable(data) -> Dictionary }`.
var _migrations: Dictionary = {}


func _init() -> void:
    _migrations = { 0: _migrate_v0_to_v1 }


func _ready() -> void:
    if state_source == null:
        state_source = get_node("/root/GameState")
    EventBus.save_requested.connect(_on_save_requested)
    EventBus.load_requested.connect(_on_load_requested)


func has_save(slot: int) -> bool:
    return _valid_slot(slot) and FileAccess.file_exists(_slot_path(slot))


func save(slot: int) -> Dictionary:
    if not _valid_slot(slot):
        return _save_result(slot, false, &"invalid_slot", {}, false)
    if state_source.is_run_over():
        return _save_result(slot, false, &"run_finished")
    if not _ensure_dir():
        return _save_result(slot, false, &"io_error")

    var data := {
        "version": SAVE_VERSION,
        "profile": str(PROFILE.id),
        "economy_version": PROFILE.economy_version,
        "saved_at": Time.get_datetime_string_from_system(true),
        "state": state_source.get_save_data(),
    }
    var path := _slot_path(slot)
    var temp := path + TEMP_SUFFIX
    _discard(temp)

    if not _write_verified(temp, JSON.stringify(data)):
        _discard(temp)
        return _save_result(slot, false, &"io_error")

    if FileAccess.file_exists(path) and _is_backup_candidate(path):
        if DirAccess.copy_absolute(path, path + BACKUP_SUFFIX) != OK:
            _discard(temp)
            return _save_result(slot, false, &"io_error")

    if DirAccess.rename_absolute(temp, path) != OK:
        _discard(temp)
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

    var prepared := _validate_envelope(data)
    if not prepared.ok:
        return _load_result(slot, false, StringName(prepared.reason), _backup_info(path))

    if not state_source.load_save_data(prepared.data.state):
        return _load_result(slot, false, &"corrupted", _backup_info(path))

    return _load_result(slot, true)


func load_backup(slot: int) -> Dictionary:
    if not _valid_slot(slot):
        return _load_result(slot, false, &"invalid_slot", {}, false)

    var backup := _slot_path(slot) + BACKUP_SUFFIX
    if not FileAccess.file_exists(backup):
        return _load_result(slot, false, &"no_backup")

    var prepared := _validate_envelope(_read_save(backup))
    if not prepared.ok:
        return _load_result(slot, false, StringName(prepared.reason))
    if not state_source.load_save_data(prepared.data.state):
        return _load_result(slot, false, &"corrupted")

    return _load_result(slot, true, &"", { "backup": true })


func slot_info(slot: int) -> Dictionary:
    if not _valid_slot(slot):
        return { "exists": false, "error": &"invalid_slot" }

    var path := _slot_path(slot)
    var backup_available := FileAccess.file_exists(path + BACKUP_SUFFIX)
    if not FileAccess.file_exists(path):
        return { "exists": false, "backup_available": backup_available }

    var data := _read_save(path)
    if data.is_empty():
        return { "exists": true, "corrupted": true, "backup_available": backup_available }

    # Une version illisible, une migration ratée ou un JSON valide mais
    # incohérent ne doivent jamais produire de valeurs inventées.
    var prepared := _validate_envelope(data)
    if not prepared.has("data"):
        return {
            "exists": true,
            "corrupted": true,
            "backup_available": backup_available,
            "version": int(prepared.raw_version),
            "reason": prepared.reason,
        }

    var values := SimState.new().validate_save_data(prepared.data.state)
    if values.is_empty():
        return {
            "exists": true,
            "corrupted": true,
            "backup_available": backup_available,
            "version": int(prepared.version),
        }

    return {
        "exists": true,
        "corrupted": false,
        "compatible": prepared.ok,
        "backup_available": backup_available,
        "version": int(prepared.version),
        "profile": str(prepared.data.get("profile", "")),
        "economy_version": str(prepared.data.get("economy_version", "")),
        "saved_at": str(prepared.data.get("saved_at", "")),
        "seed": int(values.run_seed),
        "act": int(values.act),
        "cash": float(values.cash),
        "slopshare": float(values.slopshare),
    }


func _on_save_requested(slot: int) -> void:
    save(slot)


## Le diagnostic de `load_slot` ne doit pas être jeté : l'UI en a besoin pour
## afficher la bonne raison et proposer le backup.
func _on_load_requested(slot: int) -> void:
    var result := load_slot(slot)
    if result.ok:
        return
    var reason := StringName(result.get("reason", &"corrupted"))
    EventBus.load_failed.emit(slot, reason, bool(result.get("backup_available", false)))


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


## Toute sauvegarde lisible dont le numéro de version est connu mérite un `.bak`,
## même ancienne : sinon un bump de version écraserait sans copie une v0 encore
## migrable. Une version trop récente reste connue, donc copiée aussi.
func _is_backup_candidate(path: String) -> bool:
    return int(_validate_envelope(_read_save(path)).version) >= 0


## Écrit le fichier, vérifie l'erreur après écriture et après fermeture.
## Le fichier n'est valide que si les deux passes sont propres.
func _write_verified(path: String, text: String) -> bool:
    var file := FileAccess.open(path, FileAccess.WRITE)
    if file == null:
        return false
    file.store_string(text)
    file.flush()
    var write_error := file.get_error()
    file.close()
    if write_error != OK:
        return false
    return file.get_error() == OK


func _discard(path: String) -> void:
    if FileAccess.file_exists(path):
        DirAccess.remove_absolute(path)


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


## Valide l'enveloppe d'une sauvegarde lue : version, migration, état et profil.
## Seul endroit qui lit ces quatre champs. `load_slot`, `load_backup`, `slot_info`
## et le choix du backup passent tous par ici, donc une version ancienne est
## traitée de la même façon partout.
## Renvoie `{ ok, reason, version, raw_version, data }` :
## - `raw_version` est la version lue dans le fichier, `-1` si le fichier est
##   illisible ou le champ mal typé ;
## - `version` est cette version ramenée à `SAVE_VERSION` après migration ;
## - `data` n'est présent que si l'état est un dictionnaire exploitable, migré
##   quand c'était possible. `ok` peut rester faux pour un profil économique
##   différent tout en gardant `data` lisible pour l'aperçu.
func _validate_envelope(data: Dictionary) -> Dictionary:
    if data.is_empty():
        return { "ok": false, "reason": &"corrupted", "version": -1, "raw_version": -1 }

    var raw_version := _read_version(data)
    if raw_version < 0:
        return { "ok": false, "reason": &"migration_failed", "version": raw_version, "raw_version": raw_version }
    if raw_version > SAVE_VERSION:
        return { "ok": false, "reason": &"version_too_recent", "version": raw_version, "raw_version": raw_version }

    var version := raw_version
    if version < SAVE_VERSION:
        data = _migrate(data)
        if data.is_empty():
            return { "ok": false, "reason": &"migration_failed", "version": version, "raw_version": raw_version }
        version = _read_version(data)

    if not data.has("state") or typeof(data.state) != TYPE_DICTIONARY:
        return { "ok": false, "reason": &"corrupted", "version": version, "raw_version": raw_version }
    if str(data.get("profile", "")) != str(PROFILE.id) or str(data.get("economy_version", "")) != PROFILE.economy_version:
        return { "ok": false, "reason": &"economy_mismatch", "version": version, "raw_version": raw_version, "data": data }
    return { "ok": true, "reason": &"", "version": version, "raw_version": raw_version, "data": data }


## Applique les migrations dans l'ordre jusqu'à `SAVE_VERSION`.
## `{}` si la version source est inconnue, si le numéro n'avance pas ou si une
## migration casse le format.
func _migrate(data: Dictionary) -> Dictionary:
    var version := _read_version(data)
    while version < SAVE_VERSION:
        if not _migrations.has(version):
            return {}
        var migrate: Callable = _migrations[version]
        var migrated = migrate.call(data)
        if typeof(migrated) != TYPE_DICTIONARY or migrated.is_empty():
            return {}
        data = migrated
        var next_version := _read_version(data)
        if next_version <= version or next_version > SAVE_VERSION:
            return {}
        version = next_version
    return data


## Version d'une sauvegarde : 0 quand le champ manque (format v0), -1 si le
## numéro est présent mais n'est pas un entier.
func _read_version(data: Dictionary) -> int:
    if not data.has("version"):
        return 0
    var value = data["version"]
    if not _is_integer_number(value):
        return -1
    return int(value)


## v0 : ni `version`, ni `profile`, ni `economy_version` dans l'en-tête.
## La v1 les ajoute, le contenu de `state` est déjà compatible.
func _migrate_v0_to_v1(data: Dictionary) -> Dictionary:
    var migrated := data.duplicate(true)
    migrated["version"] = 1
    if not migrated.has("profile"):
        migrated["profile"] = str(PROFILE.id)
    if not migrated.has("economy_version"):
        migrated["economy_version"] = PROFILE.economy_version
    if not migrated.has("saved_at"):
        migrated["saved_at"] = ""
    return migrated


func _is_integer_number(value) -> bool:
    if typeof(value) == TYPE_INT:
        return true
    if typeof(value) != TYPE_FLOAT:
        return false
    var number := float(value)
    return not is_nan(number) and not is_inf(number) and number == floor(number)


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

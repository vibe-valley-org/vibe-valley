extends SceneTree
## Vérifie que le CSV de traduction couvre les données et les clés du HUD.

const CSV_PATH := "res://data/translations.csv"
const HEADER: Array[String] = ["key", "fr", "en"]
const DATA_DIRS: Array[String] = ["res://data/buildings", "res://data/contracts", "res://data/events"]
const KEY_SOURCES: Array[String] = ["res://scenes/ui/hud.tscn", "res://src/ui/resource_hud.gd"]
const HUD_PREFIX := "ui.hud."
const HUD_RESOURCES: Array[String] = ["cash", "compute", "hype", "reputation", "slopshare"]
const I18N_PATTERN := 'i18n_key = &"([^"]+)"'
const HUD_PATTERN := '"(ui\\.[a-z_.]+)"'

var _failures := 0


func _initialize() -> void:
    var messages := _read_csv()
    if not messages.is_empty():
        _check_data_keys(messages)
        _check_hud_keys(messages)
    print("Traductions: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
    quit(_failures)


func _check(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error(message)


## Lit le CSV et rend l'ensemble des clés présentes.
func _read_csv() -> Dictionary:
    var file := FileAccess.open(CSV_PATH, FileAccess.READ)
    if file == null:
        _check(false, "CSV introuvable : %s" % CSV_PATH)
        return {}
    var messages := {}
    _check(file.get_csv_line() == PackedStringArray(HEADER), "En-tête CSV attendu : key,fr,en")
    while not file.eof_reached():
        var row := file.get_csv_line()
        if row.size() == 1 and row[0].is_empty():
            continue
        if row.size() != HEADER.size():
            _check(false, "Ligne CSV invalide : %s" % [row])
            continue
        var key := row[0].strip_edges()
        _check(not messages.has(key), "Clé dupliquée : %s" % key)
        _check(not row[1].strip_edges().is_empty(), "Traduction FR vide : %s" % key)
        _check(not row[2].strip_edges().is_empty(), "Traduction EN vide : %s" % key)
        messages[key] = true
    if messages.is_empty():
        _check(false, "Aucune clé lue dans le CSV")
    return messages


## Chaque Resource de données pointe vers une clé du CSV.
func _check_data_keys(messages: Dictionary) -> void:
    var missing: Array[String] = []
    for directory in DATA_DIRS:
        for file_name in DirAccess.get_files_at(directory):
            if not file_name.ends_with(".tres"):
                continue
            for key in _matches(directory.path_join(file_name), I18N_PATTERN):
                if not messages.has(key):
                    missing.append(key)
    _check(missing.is_empty(), "Clés i18n des données absentes du CSV : %s" % [missing])


## Les clés du HUD sont soit littérales, soit assemblées depuis les ressources.
func _check_hud_keys(messages: Dictionary) -> void:
    var missing: Array[String] = []
    var literals := 0
    for path in KEY_SOURCES:
        for key in _matches(path, HUD_PATTERN):
            if key.ends_with("."):
                continue # préfixe assemblé avec une ressource à l'exécution
            literals += 1
            if not messages.has(key):
                missing.append(key)
    _check(literals > 0, "Aucune clé ui.* trouvée dans les sources du HUD")
    for key in _generated_keys():
        if not messages.has(key):
            missing.append(key)
    _check(missing.is_empty(), "Clés du HUD absentes du CSV : %s" % [missing])


## Clés construites par concaténation dans resource_hud.gd.
func _generated_keys() -> Array[String]:
    var keys: Array[String] = []
    for resource in HUD_RESOURCES:
        keys.append(HUD_PREFIX + resource)
        keys.append(HUD_PREFIX + resource + "_hint")
    return keys


func _matches(path: String, pattern: String) -> Array[String]:
    var regex := RegEx.new()
    regex.compile(pattern)
    var found: Array[String] = []
    for result in regex.search_all(FileAccess.get_file_as_string(path)):
        found.append(result.get_string(1))
    return found

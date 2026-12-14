extends SceneTree
## Complète le contrôle du HUD de #104 avec les menus et les clés dynamiques.

var _keys := {}
var _errors := 0

func _initialize() -> void:
    var fields := RegEx.new()
    fields.compile("%(?:[0-9.]*[dfs]|%)")
    var csv := FileAccess.open("res://data/translations.csv", FileAccess.READ)
    _check(csv.get_csv_line() == PackedStringArray(["key", "fr", "en"]), "CSV")
    while not csv.eof_reached():
        var row := csv.get_csv_line()
        if row.size() == 1 and row[0].is_empty():
            continue
        if row.size() != 3:
            _check(false, str(row))
            continue
        _check(not _keys.has(row[0]), row[0])
        _keys[row[0]] = true
        _check(not row[1].strip_edges().is_empty() and not row[2].strip_edges().is_empty(), row[0])
        _check(_tokens(fields, row[1]) == _tokens(fields, row[2]), row[0])
    var literal := RegEx.new()
    literal.compile('"((?:ui|menu|event|onboarding|save_panel|contracts_panel|build_panel|demo)[.][a-zA-Z0-9_.]+)"')
    for folder in ["res://src/ui", "res://scenes/ui"]:
        for file in DirAccess.get_files_at(folder):
            if file.get_extension() not in ["gd", "tscn"]:
                continue
            var source := FileAccess.get_file_as_string(folder.path_join(file))
            for found in literal.search_all(source):
                var key := found.get_string(1)
                if not key.ends_with(".") and not key.ends_with(".gd"):
                    _require(key)
    for folder in ["buildings", "contracts", "events"]:
        var path: String = "res://data/" + folder
        for file in DirAccess.get_files_at(path):
            if not file.ends_with(".tres") or file.ends_with("_library.tres"):
                continue
            var data := load(path.path_join(file))
            _require(data.i18n_key)
            if folder == "events":
                _require(str(data.i18n_key) + ".detail")
                for choice in data.choices:
                    _require(choice.i18n_key)
    for i in range(1, 6):
        _require("onboarding.step.%d" % i)
    for i in range(1, 4):
        _require("ui.act.%d" % i)
        _require("ui.act.%d.detail" % i)
    for reason in ["bankruptcy", "shutdown", "ipo"]:
        _require("ui.end." + reason)
    for option in ["Master", "Music", "SFX", "Voice", "size", "contrast", "palette",
            "fullscreen", "team", "fonts", "art"]:
        _require("ui.pref." + option)
    print("UI FR/EN: ", _keys.size(), " keys, ", _errors, " errors")
    quit(int(_errors > 0))

func _tokens(fields: RegEx, value: String) -> Array:
    var tokens := []
    for token in fields.search_all(value):
        tokens.append(token.get_string())
    return tokens

func _require(key: String) -> void:
    _check(_keys.has(key), key)

func _check(valid: bool, key: String) -> void:
    if not valid:
        _errors += 1
        push_error(key)

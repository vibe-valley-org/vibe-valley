extends VBoxContainer

const LIMIT := 10
var path := "user://ranking.json"
var _rows := Label.new()
var _input := LineEdit.new()
var _result := Label.new()
var _entries: Array = []
var _latest := ""

func _ready() -> void:
    add_child(_rows)
    _input.placeholder_text = "ui.rank.paste"
    add_child(_input)
    var compare := Button.new()
    compare.text = "ui.rank.compare"
    add_child(compare)
    add_child(_result)
    compare.pressed.connect(func(): _compare(_input.text))
    _input.text_submitted.connect(_compare)
    EventBus.run_finished.connect(_record)
    _load_entries()

func _load_entries() -> void:
    _entries.clear()
    if FileAccess.file_exists(path):
        var json := JSON.new()
        if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Array:
            for code in json.data:
                if code is String and not _decode(code).is_empty():
                    _entries.append(code)
    _sort()
    _refresh()

func _sort() -> void:
    _entries.sort_custom(func(a, b): return _decode(a).score > _decode(b).score)
    if _entries.size() > LIMIT:
        _entries.resize(LIMIT)

func _refresh() -> void:
    var lines := PackedStringArray()
    for i in _entries.size():
        var row := _decode(_entries[i])
        lines.append("%02d   %s   ·   %.2f %%   ·   %02d:%02d   ·   #%s" % [
            i + 1, row.date, row.score, int(row.duration / 60.0), row.duration % 60, row.seed])
    _rows.text = "ui.rank.empty" if lines.is_empty() else "\n".join(lines)

func _record(_won: bool, data: Dictionary) -> void:
    _latest = "VV1:%d:%d:%d:%d:%s:%d" % [data.seed, roundi(data.slopshare * 100),
        roundi(data.cash), data.act, Time.get_date_string_from_system(), int(data.run_time_s)]
    _entries.append(_latest)
    _sort()
    _refresh()
    var file := FileAccess.open(path, FileAccess.WRITE)
    if file == null:
        _result.text = "ui.rank.error"
        return
    file.store_string(JSON.stringify(_entries))
    file.close()

func _decode(code: String) -> Dictionary:
    if code.length() > 96:
        return {}
    var parts := code.strip_edges().split(":")
    if parts.size() != 7 or parts[0] != "VV1":
        return {}
    for i in [1, 2, 3, 4, 6]:
        if not parts[i].is_valid_int() or str(int(parts[i])) != parts[i]:
            return {}
    var score := int(parts[2])
    var act := int(parts[4])
    var duration := int(parts[6])
    if score < 0 or score > 10000 or act < 1 or act > 3 or duration < 0:
        return {}
    var date := parts[5].split("-")
    if date.size() != 3 or date[0].length() != 4 or date[1].length() != 2 or date[2].length() != 2:
        return {}
    for field in date:
        if not field.is_valid_int() or field.begins_with("+"):
            return {}
    var year := int(date[0])
    var month := int(date[1])
    var day := int(date[2])
    if year < 1 or month < 1 or month > 12:
        return {}
    var leap := year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)
    var days := [31, 29 if leap else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
    if day < 1 or day > days[month - 1]:
        return {}
    return {"seed": parts[1], "score": score / 100.0, "cash": int(parts[3]),
        "act": act, "date": parts[5], "duration": duration}

func _compare(code: String) -> void:
    var row := _decode(code)
    if row.is_empty():
        _result.text = "ui.rank.invalid"
        return
    _result.text = tr("ui.rank.stats") % [row.seed, row.score, row.cash, row.act, row.date, row.duration]

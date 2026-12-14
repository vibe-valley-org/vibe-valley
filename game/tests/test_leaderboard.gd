extends Node

var _failures := 0


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error(message)


func _ready() -> void:
    var board := preload("res://src/ui/leaderboard.gd").new()
    board.path = "user://test_ranking.json"
    if FileAccess.file_exists(board.path):
        DirAccess.remove_absolute(board.path)
    add_child(board)
    var row := GameState._run_stats()
    row.cash = -40
    row.run_time_s = 120
    for i in 12:
        row.seed = i
        row.slopshare = i + 0.25
        EventBus.run_finished.emit(false, row)
    board._load_entries()
    _expect(board._entries.size() == 10, "Dix scores conservés")
    _expect(board._entries.size() >= 1 and board._decode(board._entries[0]).get("score") == 11.25, "Meilleur score")
    _expect(board._entries.size() >= 10 and board._decode(board._entries[9]).get("seed") == "2", "Dernière seed retenue")
    board._input.text = board._latest
    board._input.text_submitted.emit(board._input.text)
    _expect("11.25" in board._result.text and "-40" in board._result.text, "Comparaison du score et du solde")
    for code in ["", "VV1:abc", "VV1:1:10001:0:1:2026-01-01:99", "VV1:1:1:1:1:2026-13-01:1"]:
        _expect(board._decode(code).is_empty(), "Code invalide accepté")
    for date in ["2026-02-29", "1900-02-29", "2026-04-31", "2026-1-001", "2026-+1-01"]:
        _expect(board._decode("VV1:1:1:1:1:%s:1" % date).is_empty(), "Date invalide acceptée " + date)
    _expect(not board._decode("VV1:1:1:1:1:2000-02-29:1").is_empty(), "Année bissextile")
    DirAccess.remove_absolute(board.path)
    if _failures == 0:
        print("Ranking: PASS")
    get_tree().quit(1 if _failures > 0 else 0)

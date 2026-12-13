extends Node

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
    assert(board._entries.size() == 10)
    assert(board._decode(board._entries[0]).score == 11.25)
    assert(board._decode(board._entries[9]).seed == "2")
    board._input.text = board._latest
    board._input.text_submitted.emit(board._input.text)
    assert("11.25" in board._result.text and "-40" in board._result.text)
    for code in ["", "VV1:abc", "VV1:1:10001:0:1:2026-01-01:99", "VV1:1:1:1:1:2026-13-01:1"]:
        assert(board._decode(code).is_empty())
    DirAccess.remove_absolute(board.path)
    print("Ranking: PASS")
    get_tree().quit()

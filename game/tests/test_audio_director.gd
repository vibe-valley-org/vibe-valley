extends SceneTree
## Test headless de la direction audio : lecteurs, bus et effets nommes.

const EFFECTS := [&"place", &"sell", &"error", &"level_up", &"contract_win", &"alert"]

var _failures := 0


func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    root.add_child(main)
    var director := main.get_node_or_null(^"AudioDirector")
    _check(director != null, "noeud AudioDirector absent de main.tscn")
    if director != null:
        _test_music(director)
        _test_effects(director)
        _test_buses()

    if _failures > 0:
        push_error("test_audio_director: %d erreur(s)" % _failures)
        quit(1)
        return
    print("test_audio_director: audio OK")
    quit(0)


func _test_music(director: Node) -> void:
    for act in [1, 2, 3, 1]:
        director._play_act(act, true)
        _check(director._music.stream == director.MUSIC_BY_ACT[act], "piste de l'acte %d" % act)
        if AudioServer.get_driver_name() == "Dummy":
            _check(not director._music.playing, "lecture Ogg inutile avec le pilote muet")


func _test_effects(director: Node) -> void:
    _check(director._players.size() == director.VOICES, "pool de lecteurs incomplet")
    for name: StringName in EFFECTS:
        _check(director.SFX.has(name), "effet absent : %s" % name)
        director.play(name)
    var played := 0
    for player: AudioStreamPlayer in director._players:
        if player.stream != null:
            played += 1
            if AudioServer.get_driver_name() == "Dummy":
                _check(not player.playing, "effet lancé sur une sortie muette")
    _check(played > 0, "aucun lecteur n'a recu de son")

    var count_before := played
    director.play(&"inexistant")
    var count_after := 0
    for player: AudioStreamPlayer in director._players:
        if player.stream != null:
            count_after += 1
    _check(count_after == count_before, "un effet inconnu a change un lecteur")


func _test_buses() -> void:
    for bus_name in [&"Music", &"SFX"]:
        _check(AudioServer.get_bus_index(bus_name) >= 0, "bus absent : %s" % bus_name)


func _check(condition: bool, message: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("test_audio_director: %s" % message)

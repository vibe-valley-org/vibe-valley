extends Node
## Direction audio du jeu : un pool de lecteurs pour les effets et une boucle.
##
## Le noeud ne connait ni la simulation ni l'UI : il ecoute EventBus et choisit
## le son. Les volumes se reglent sur les bus `Music` et `SFX`, eux-memes sous
## le bus `Master` pilote par le menu.

const SFX := {
    &"place": preload("res://assets/audio/sfx/place.wav"),
    &"sell": preload("res://assets/audio/sfx/sell.wav"),
    &"error": preload("res://assets/audio/sfx/error.wav"),
    &"level_up": preload("res://assets/audio/sfx/level_up.wav"),
    &"contract_win": preload("res://assets/audio/sfx/contract_win.wav"),
    &"alert": preload("res://assets/audio/sfx/alert.wav"),
}
## Une boucle par acte : le garage, l'open space, le datacenter.
const MUSIC_BY_ACT := {
    1: preload("res://assets/audio/music/music_loop.ogg"),
    2: preload("res://assets/audio/music/music_openspace.ogg"),
    3: preload("res://assets/audio/music/music_datacenter.ogg"),
}
const MUSIC_VOLUME_DB := -9.0
const FADE_SECONDS := 2.0

const VOICES := 8
const SELL_MIN_INTERVAL_MS := 110
const GENERIC_MIN_INTERVAL_MS := 40

var _players: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _music_alt: AudioStreamPlayer
var _music_act := 0
var _next_voice := 0
var _last_played_ms: Dictionary = {}


func _ready() -> void:
    for index in VOICES:
        var player := AudioStreamPlayer.new()
        player.name = "Voice%d" % index
        player.bus = &"SFX"
        add_child(player)
        _players.append(player)

    _music = _make_music_player("Music")
    _music_alt = _make_music_player("MusicAlt")
    _play_act(1, false)

    EventBus.building_placed.connect(_on_building_placed)
    EventBus.building_upgraded.connect(_on_building_upgraded)
    EventBus.placement_rejected.connect(_on_rejected)
    EventBus.upgrade_rejected.connect(_on_rejected)
    EventBus.contract_completed.connect(_on_contract_completed)
    EventBus.event_triggered.connect(_on_event_triggered)
    EventBus.slop_sold.connect(_on_slop_sold)
    EventBus.resources_changed.connect(_on_resources_changed)


## Deux lecteurs : on fond de l'un a l'autre au changement d'acte.
func _make_music_player(node_name: String) -> AudioStreamPlayer:
    var player := AudioStreamPlayer.new()
    player.name = node_name
    player.bus = &"Music"
    player.volume_db = MUSIC_VOLUME_DB
    add_child(player)
    player.finished.connect(player.play)
    return player


func _on_resources_changed(snapshot: Dictionary) -> void:
    _play_act(int(snapshot.get("act", 1)), true)


func _play_act(act: int, fade: bool) -> void:
    var track: AudioStream = MUSIC_BY_ACT.get(clampi(act, 1, 3), MUSIC_BY_ACT[1])
    # Le pilote muet ne consomme pas la lecture Ogg à la fermeture.
    # Garder le choix de piste testable sans lancer le décodeur sans sortie.
    if AudioServer.get_driver_name() == "Dummy":
        _music_act = act
        _music.stream = track
        return
    if act == _music_act and _music.playing:
        return
    _music_act = act
    if _music.stream == track:
        return
    if not fade:
        _music.stream = track
        _music.volume_db = MUSIC_VOLUME_DB
        _music.play()
        return
    _music_alt.stream = _music.stream
    _music_alt.volume_db = _music.volume_db
    if _music_alt.stream != null:
        _music_alt.play()
    _music.stream = track
    _music.volume_db = -40.0
    _music.play()
    var tween := create_tween().set_parallel(true)
    tween.tween_property(_music, "volume_db", MUSIC_VOLUME_DB, FADE_SECONDS)
    tween.tween_property(_music_alt, "volume_db", -40.0, FADE_SECONDS)
    tween.chain().tween_callback(_music_alt.stop)


func _exit_tree() -> void:
    for player in _players:
        player.stop()
        player.stream = null
    for player in [_music, _music_alt]:
        if player != null:
            player.stop()
            player.stream = null


## Joue un effet nomme, en ignorant les rejeux trop rapproches.
func play(name: StringName) -> void:
    if not SFX.has(name):
        push_warning("audio_director: effet inconnu %s" % name)
        return
    var now := Time.get_ticks_msec()
    var wait := SELL_MIN_INTERVAL_MS if name == &"sell" else GENERIC_MIN_INTERVAL_MS
    if now - int(_last_played_ms.get(name, -100000)) < wait:
        return
    _last_played_ms[name] = now

    var player := _players[_next_voice]
    _next_voice = (_next_voice + 1) % _players.size()
    player.stream = SFX[name]
    if AudioServer.get_driver_name() != "Dummy":
        player.play()


func _on_building_placed(_building_id: StringName, _cell: Vector2i, _level: int) -> void:
    play(&"place")


func _on_building_upgraded(_building_id: StringName, _cell: Vector2i, _level: int) -> void:
    play(&"level_up")


func _on_rejected(_reason: StringName) -> void:
    play(&"error")


func _on_contract_completed(_contract_id: StringName, success: bool) -> void:
    play(&"contract_win" if success else &"error")


func _on_event_triggered(_event_id: StringName) -> void:
    play(&"alert")


func _on_slop_sold(_revenue: int) -> void:
    play(&"sell")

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
const MUSIC: AudioStream = preload("res://assets/audio/music/music_loop.ogg")

const VOICES := 8
const SELL_MIN_INTERVAL_MS := 110
const GENERIC_MIN_INTERVAL_MS := 40

var _players: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _next_voice := 0
var _last_played_ms: Dictionary = {}


func _ready() -> void:
    for index in VOICES:
        var player := AudioStreamPlayer.new()
        player.name = "Voice%d" % index
        player.bus = &"SFX"
        add_child(player)
        _players.append(player)

    _music = AudioStreamPlayer.new()
    _music.name = "Music"
    _music.bus = &"Music"
    _music.stream = MUSIC
    add_child(_music)
    _music.finished.connect(_music.play)
    _music.play()

    EventBus.building_placed.connect(_on_building_placed)
    EventBus.building_upgraded.connect(_on_building_upgraded)
    EventBus.placement_rejected.connect(_on_rejected)
    EventBus.upgrade_rejected.connect(_on_rejected)
    EventBus.contract_completed.connect(_on_contract_completed)
    EventBus.event_triggered.connect(_on_event_triggered)
    EventBus.slop_sold.connect(_on_slop_sold)


func _exit_tree() -> void:
    for player in _players:
        player.stop()
        player.stream = null
    if _music != null:
        _music.stop()
        _music.stream = null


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

extends Node

const CATALOG: EventLibrary = preload("res://data/events/event_library.tres")


var _failures := 0


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error(message)


func _ready() -> void:
    _run.call_deferred()


func _run() -> void:
    var previous_locale := TranslationServer.get_locale()
    GameState.get_node("TickTimer").stop()
    var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
    add_child(main)
    var card := main.get_node("EventCard")
    main.get_node("GameMenu")._new_run()
    _expect(GameState._events.choice_events_enabled, "Choix activés")
    for locale in ["fr", "en"]:
        TranslationServer.set_locale(locale)
        for data in CATALOG.events:
            for index in maxi(1, data.choices.size()):
                GameState.request_new_run(7)
                for result in GameState._events.trigger(data.id, GameState._event_context()):
                    GameState._apply_event_result(result)
                _expect(card._card.visible, "Carte visible")
                _expect(tr(data.i18n_key) != data.i18n_key, "Titre traduit")
                _expect(tr(card._detail.text) != card._detail.text, "Description traduite")
                _expect(card._actions.get_child_count() == data.choices.size(), "Nombre de choix")
                if data.has_choices():
                    var tick: int = GameState.get_snapshot().tick
                    GameState._on_tick()
                    _expect(GameState.get_snapshot().tick == tick, "Simulation suspendue")
                    if index >= card._actions.get_child_count():
                        continue
                    var button: Button = card._actions.get_child(index)
                    _expect(tr(button.text) != button.text, "Choix traduit")
                    button.pressed.emit()
                    _expect(not card._card.visible, "Carte fermée après le choix")
                    GameState._on_tick()
                    _expect(GameState.get_snapshot().tick > tick, "Simulation relancée")
                else:
                    _expect(not card._timeout.is_stopped(), "Fermeture automatique programmée")
    GameState.request_new_run(8)
    _expect(not card._card.visible, "Carte effacée au redémarrage")
    TranslationServer.set_locale(previous_locale)
    if _failures == 0:
        print("Event card: PASS")
    get_tree().quit(1 if _failures > 0 else 0)

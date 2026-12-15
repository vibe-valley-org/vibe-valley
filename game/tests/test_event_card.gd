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
    main.get_node("AudioDirector").free()
    add_child(main)
    var card := main.get_node("EventPanel")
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
                _expect(card._body.text == tr(String(data.i18n_key) + ".body") and card._body.text != String(data.i18n_key) + ".body", "Description traduite")
                _expect(card._choice_row.get_child_count() == maxi(1, data.choices.size()), "Nombre de choix")
                if data.has_choices():
                    var tick: int = GameState.get_snapshot().tick
                    GameState._on_tick()
                    _expect(GameState.get_snapshot().tick == tick, "Simulation suspendue")
                    if index >= card._choice_row.get_child_count():
                        continue
                    var button: Button = card._choice_row.get_child(index)
                    _expect(button.text.begins_with(tr(data.choices[index].i18n_key)) and tr(data.choices[index].i18n_key) != data.choices[index].i18n_key, "Choix traduit")
                    button.pressed.emit()
                    _expect(not card._card.visible, "Carte fermée après le choix")
                    GameState._on_tick()
                    _expect(GameState.get_snapshot().tick > tick, "Simulation relancée")
                else:
                    _expect(not card._timeout.is_stopped(), "Fermeture automatique programmée")
    GameState.request_new_run(8)
    _expect(not card._card.visible, "Carte effacée au redémarrage")
    TranslationServer.set_locale(previous_locale)
    main.queue_free()
    await get_tree().process_frame
    if _failures == 0:
        print("Event card: PASS")
    get_tree().quit(1 if _failures > 0 else 0)

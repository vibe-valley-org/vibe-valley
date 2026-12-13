extends Node

const CATALOG: EventLibrary = preload("res://data/events/event_library.tres")


func _ready() -> void:
    _run.call_deferred()


func _run() -> void:
    GameState.get_node("TickTimer").stop()
    var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
    add_child(main)
    var card := main.get_node("EventCard")
    main.get_node("GameMenu")._new_run()
    assert(GameState._events.choice_events_enabled)
    for locale in ["fr", "en"]:
        TranslationServer.set_locale(locale)
        for data in CATALOG.events:
            for index in maxi(1, data.choices.size()):
                GameState.request_new_run(7)
                for result in GameState._events.trigger(data.id, GameState._event_context()):
                    GameState._apply_event_result(result)
                assert(card._card.visible)
                assert(tr(data.i18n_key) != data.i18n_key)
                assert(tr(card._detail.text) != card._detail.text)
                assert(card._actions.get_child_count() == data.choices.size())
                if data.has_choices():
                    var tick: int = GameState.get_snapshot().tick
                    GameState._on_tick()
                    assert(GameState.get_snapshot().tick == tick)
                    var button: Button = card._actions.get_child(index)
                    assert(tr(button.text) != button.text)
                    button.pressed.emit()
                    assert(not card._card.visible)
                    GameState._on_tick()
                    assert(GameState.get_snapshot().tick > tick)
                else:
                    assert(not card._timeout.is_stopped())
    GameState.request_new_run(8)
    assert(not card._card.visible)
    print("Event card: PASS")
    get_tree().quit()

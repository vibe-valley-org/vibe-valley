extends Node
## Test headless de la carte d'événement : ouverture, choix, fermeture.

var _failures := 0
var _choices: Array = []


func _ready() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    var audio := main.get_node_or_null("AudioDirector")
    if audio != null:
        audio.free()
    add_child(main)
    var panel: CanvasLayer = main.get_node_or_null(^"EventPanel")
    _check(panel != null, "noeud EventPanel absent de main.tscn")
    if panel != null:
        _test_flow(panel)
        _test_restore_pending_choice(panel, main.get_node("GameMenu"))

    main.queue_free()
    await get_tree().process_frame
    if _failures > 0:
        push_error("test_event_panel: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return
    print("test_event_panel: carte OK")
    get_tree().quit(0)


func _test_flow(panel: CanvasLayer) -> void:
    EventBus.event_choice_made.connect(func(event_id: StringName, choice_id: StringName):
        _choices.append([event_id, choice_id])
    )
    _check(not panel.is_open(), "la carte est fermee au demarrage")

    # Evenement sans choix : une seule sortie.
    EventBus.event_triggered.emit(&"influencer")
    _check(panel.is_open(), "un evenement ouvre la carte")
    _check(panel._title.text == tr("event.influencer"), "titre de l'evenement")
    _check(panel._body.text == tr("event.influencer.body"), "corps de l'evenement")
    _check(panel._badge.text == tr("event.badge.good"), "badge de bonne nouvelle")
    _check(panel._choice_row.get_child_count() == 1, "une seule sortie sans choix")
    (panel._choice_row.get_child(0) as Button).pressed.emit()
    _check(not panel.is_open(), "Continuer ferme la carte")

    # Evenement a choix : deux boutons, chacun emet son identifiant.
    EventBus.event_triggered.emit(&"data_leak")
    _check(panel.is_open(), "un evenement a choix ouvre la carte")
    _check(panel._badge.text == tr("event.badge.bad"), "badge de mauvaise nouvelle")
    _check(panel._choice_row.get_child_count() == 2, "deux choix proposes")
    var first := panel._choice_row.get_child(0) as Button
    _check(first.text.begins_with(tr("event.data_leak.pay_fine")), "libelle du premier choix")
    first.pressed.emit()
    _check(not panel.is_open(), "choisir ferme la carte")
    _check(_choices.size() == 1, "un choix emis")
    if _choices.size() == 1:
        _check(_choices[0][0] == &"data_leak", "identifiant de l'evenement")
        _check(_choices[0][1] == &"pay_fine", "identifiant du choix")

    # Une nouvelle run referme la carte si elle trainait.
    EventBus.event_triggered.emit(&"influencer")
    EventBus.run_started.emit(3)
    _check(not panel.is_open(), "une run ferme la carte")


func _test_restore_pending_choice(panel: CanvasLayer, menu: CanvasLayer) -> void:
    var previous_dir: String = SaveManager.base_dir
    SaveManager.base_dir = "user://test_event_panel_%d" % OS.get_process_id()
    GameState.request_new_run(7)
    var results := GameState._events.trigger(&"data_leak", GameState._event_context())
    for result in results:
        GameState._apply_event_result(result)
    _check(panel.is_open() and GameState._events.is_waiting(), "choix actif avant sauvegarde")
    _check(SaveManager.save(1).ok, "sauvegarde avec un choix en attente")

    GameState.request_new_run(8)
    _check(not panel.is_open(), "la nouvelle partie ferme la carte")
    menu._return_title()
    menu._continue_run()
    _check(not menu.get_node("../StoryPanel").is_open(), "aucune intro devant le choix restauré")
    _check(GameState.get_snapshot().seed == 7 and menu._started, "Continuer reprend la sauvegarde")
    _check(panel.is_open() and panel._choice_row.get_child_count() == 2, "les deux choix réapparaissent")
    var tick := int(GameState.get_snapshot().tick)
    GameState._on_tick()
    _check(int(GameState.get_snapshot().tick) == tick, "la simulation attend le choix")
    if panel.is_open() and panel._choice_row.get_child_count() == 2:
        (panel._choice_row.get_child(0) as Button).pressed.emit()
        _check(not panel.is_open() and not GameState._events.is_waiting(), "le choix restauré se résout")
        GameState._on_tick()
        _check(int(GameState.get_snapshot().tick) > tick, "la simulation reprend après le choix")

    SaveManager.delete_slot(1)
    DirAccess.remove_absolute(SaveManager.base_dir)
    SaveManager.base_dir = previous_dir


func _check(condition: bool, message: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("test_event_panel: " + message)

extends Node
## Test headless des cartes d'histoire : ouverture, avancee, action et passage.

var _failures := 0


func _ready() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    var audio := main.get_node_or_null("AudioDirector")
    if audio != null:
        audio.free()
    add_child(main)
    var story: CanvasLayer = main.get_node_or_null(^"StoryPanel")
    _check(story != null, "noeud StoryPanel absent de main.tscn")
    if story != null:
        await _test_sequence(story, main)

    main.queue_free()
    await get_tree().process_frame
    if _failures > 0:
        push_error("test_story_panel: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return
    print("test_story_panel: histoire OK")
    get_tree().quit(0)


func _test_sequence(story: CanvasLayer, main: Node) -> void:
    _check(not story.is_open(), "l'histoire est fermee au demarrage")

    EventBus.new_run_started.emit(12)
    _check(story.is_open(), "une run neuve ouvre l'histoire")
    _check(story._kicker.text == tr("story.kicker.1"), "premier chapitre")
    _check(story._veil.visible, "le premier chapitre bloque l'ecran")

    story._advance()
    _check(story._kicker.text == tr("story.kicker.2"), "deuxieme chapitre")
    story._advance()
    _check(story._kicker.text == tr("story.kicker.3"), "troisieme chapitre")
    _check(story._action.visible, "une action est proposee")
    _check(story._action.text == tr("story.action.build_desk"), "l'action pose un bureau")

    story._on_action()
    _check(not story.is_open(), "l'action referme la carte")
    _check(main.get_node("Placement").is_building(), "l'action lance le placement")
    _check(main.get_node("Placement")._building.id == &"desk", "c'est bien un bureau")

    EventBus.build_mode_cancelled.emit()
    story._on_resources_changed({"act": 1, "wave_serial": 1, "sold_per_min": 10.0})
    _check(story.is_open(), "la premiere vague annonce le paiement")
    _check(not story._veil.visible, "un bandeau ne bloque pas l'ecran")
    _check(not story._next.visible, "un bandeau n'a pas de bouton Continuer")
    _check(story._kicker.text == tr("story.kicker.sale"), "le bandeau parle du paiement")
    story._advance()
    _check(not story.is_open(), "le bandeau se ferme")

    EventBus.new_run_started.emit(13)
    _check(story.is_open(), "une nouvelle run rouvre l'histoire")
    _check(story._kicker.text == tr("story.kicker.1"), "l'histoire repart du debut")
    await get_tree().process_frame
    await get_tree().process_frame
    _click(story._next)
    _check(story._kicker.text == tr("story.kicker.2"), "Suivant reçoit le clic après le bandeau")
    _click(story._skip)
    _check(not story.is_open(), "Passer ferme tout")


func _check(condition: bool, message: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("test_story_panel: " + message)


func _click(button: Button) -> void:
    for down in [true, false]:
        var event := InputEventMouseButton.new()
        event.position = button.get_global_rect().get_center()
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = down
        get_viewport().push_input(event, true)

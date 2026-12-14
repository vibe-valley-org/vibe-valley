extends Node
## Test headless de la carte d'événement : ouverture, choix, fermeture.

var _failures := 0
var _choices: Array = []


func _ready() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    add_child(main)
    var panel: CanvasLayer = main.get_node_or_null(^"EventPanel")
    _check(panel != null, "noeud EventPanel absent de main.tscn")
    if panel != null:
        _test_flow(panel)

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


func _check(condition: bool, message: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("test_event_panel: " + message)

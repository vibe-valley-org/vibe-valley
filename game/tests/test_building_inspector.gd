extends Node
## Test headless de la fiche batiment : selection, chiffres, actions, fermeture.

var _failures := 0
var _inspector: Node


func _ready() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    add_child(main)
    _inspector = main.get_node_or_null(^"BuildingInspector")
    _check(_inspector != null, "noeud BuildingInspector absent de main.tscn")
    if _inspector != null:
        _test_flow(main)

    if _failures > 0:
        push_error("test_building_inspector: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return
    print("test_building_inspector: fiche OK")
    get_tree().quit(0)


func _test_flow(main: Node) -> void:
    _check(not _inspector.is_open(), "la fiche est fermee au demarrage")

    EventBus.placement_confirmed.emit(&"desk", Vector2i(2, 2))
    _check(not _inspector.is_open(), "poser un batiment n'ouvre pas la fiche")

    EventBus.building_selected.emit(&"desk", Vector2i(2, 2))
    _check(_inspector.is_open(), "selectionner ouvre la fiche")
    _check(_inspector._title.text == tr("build_panel.desk"), "titre du bureau")
    _check(_inspector._subtitle.text == tr("inspect.level") % [1, 2], "niveau 1 sur 2 a l'acte 1")
    _check(_inspector._setup.text == tr("build_panel.role.desk"), "role du bureau")
    _check(_inspector._rows["output"].text.contains("60"), "production affichee")
    _check(_inspector._rows["compute"].text.contains("4"), "besoin de compute affiche")
    _check(not _inspector._upgrade.disabled, "amelioration possible avec la tresorerie de depart")

    var detail := GameState.get_building_detail(Vector2i(2, 2))
    _check(not detail.is_empty(), "la fiche de donnees existe")
    _check(float(detail["output"]) > 0.0, "la production est positive")
    _check(float(detail["upkeep"]) > 0.0, "les charges sont positives")

    # Veille : la fiche doit le dire et le batiment doit etre a l'arret.
    EventBus.building_sleep_requested.emit(&"desk", Vector2i(2, 2), true)
    _check(not GameState.get_building_at(Vector2i(2, 2)).active, "le bureau passe en veille")
    _check(_inspector._sleep.text == tr("inspect.wake"), "le bouton propose de reveiller")
    _check(_inspector._rows["output"].text == tr("inspect.asleep"), "la fiche annonce la veille")
    EventBus.building_sleep_requested.emit(&"desk", Vector2i(2, 2), false)
    _check(GameState.get_building_at(Vector2i(2, 2)).active, "le bureau se reveille")

    # Amelioration depuis la fiche.
    var level_before := GameState.get_building_at(Vector2i(2, 2)).level
    _inspector._on_upgrade()
    _check(GameState.get_building_at(Vector2i(2, 2)).level == level_before + 1, "l'amelioration monte le niveau")
    _check(_inspector._subtitle.text == tr("inspect.level") % [2, 2], "le niveau affiche suit")

    EventBus.building_deselected.emit()
    _check(not _inspector.is_open(), "deselectionner ferme la fiche")

    # Le clic reel passe par le controleur de placement.
    var placement: Node3D = main.get_node("Placement")
    var camera: Camera3D = main.get_node("CameraRig/Camera3D")
    var center := GridMath.new().footprint_center(Vector2i(2, 2), Vector2i(2, 2))
    placement._select_at(camera.unproject_position(center))
    _check(_inspector.is_open(), "un clic sur le batiment ouvre la fiche")
    placement._select_at(camera.unproject_position(Vector3(0, 0, 0)))
    _check(not _inspector.is_open(), "un clic sur le sol ferme la fiche")

    EventBus.building_selected.emit(&"desk", Vector2i(2, 2))
    EventBus.building_selected.emit(&"hub", Vector2i(9, 9))
    _check(not _inspector.is_open(), "une case vide referme la fiche")


func _check(condition: bool, message: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("test_building_inspector: " + message)

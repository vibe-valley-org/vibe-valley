extends Node
## Test headless du branchement des vues : chaque batiment a sa scene, aucun
## volume de secours ne reste pour les huit types de la demo.

const EXPECTED := {
    &"desk": "BureauAgentView",
    &"rack": "RackView",
    &"hub": "HubView",
    &"bean": "BeanBagView",
    &"studio": "StudioView",
    &"pr": "PublicRelationsView",
    &"power": "SubstationView",
    &"campus": "CampusView",
}
## Seuls ces batiments montent de niveau dans la demo.
const LEVELED := [&"desk", &"rack", &"hub", &"pr"]

var _failures := 0


func _ready() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    add_child(main)
    var placed: Node3D = main.get_node_or_null(^"PlacedBuildings")
    _check(placed != null, "noeud PlacedBuildings absent de main.tscn")
    if placed != null:
        _test_views(placed)

    if _failures > 0:
        push_error("test_placed_buildings: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return
    print("test_placed_buildings: vues OK")
    get_tree().quit(0)


func _test_views(placed: Node3D) -> void:
    for id: StringName in EXPECTED:
        var view: Node3D = placed._create_view(id, Vector2i(2, 2))
        _check(view != null, "%s: vue nulle" % id)
        if view == null:
            continue
        var class_name_value: String = view.get_script().get_global_name()
        _check(
            class_name_value == EXPECTED[id],
            "%s: vue %s au lieu de %s" % [id, class_name_value, EXPECTED[id]]
        )
        _check(placed._has_property(view, &"active"), "%s: pas d'etat actif" % id)
        var leveled := id in LEVELED
        _check(
            placed._has_property(view, &"level") == leveled,
            "%s: niveau inattendu" % id
        )
        view.queue_free()


func _check(condition: bool, message: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("test_placed_buildings: %s" % message)

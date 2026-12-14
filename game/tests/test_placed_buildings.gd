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
        _test_overflow(placed)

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
        if id == &"desk":
            var instance := BuildingInstance.new(&"desk", Vector2i(2, 2), Vector2i(2, 2), 1, true)
            placed._apply_state(view, instance, 0.0, 73)
            _check(int(view.get("meter")) == 73, "le reglage du slop meter atteint le bureau")
        view.queue_free()


## La saturation du hub ne s'affiche que si le hub est vraiment le goulot.
func _test_overflow(placed: Node3D) -> void:
    _check(is_zero_approx(placed._overflow_ratio({})), "aucun dechet, aucune alerte")
    _check(
        is_zero_approx(placed._overflow_ratio({"waste_per_min": 20.0, "slop_per_min": 120.0, "demand_per_min": 60.0})),
        "un marche sature n'accuse pas le hub"
    )
    var ratio: float = placed._overflow_ratio(
        {"waste_per_min": 60.0, "slop_per_min": 120.0, "demand_per_min": 900.0}
    )
    _check(ratio > 0.4 and ratio < 0.6, "la moitie du debit perdu donne une alerte moyenne")
    _check(
        is_equal_approx(placed._overflow_ratio({"waste_per_min": 200.0, "slop_per_min": 100.0, "demand_per_min": 900.0}), 1.0),
        "l'alerte plafonne a 1"
    )


func _check(condition: bool, message: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("test_placed_buildings: %s" % message)

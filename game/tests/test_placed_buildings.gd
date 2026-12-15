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

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const DESK_CELL := Vector2i(1, 2)
const RACK_CELL := Vector2i(5, 6)
const HUB_CELL := Vector2i(9, 10)
const FOOTPRINT := Vector2i(2, 2)

var _failures := 0


func _ready() -> void:
    var main: Node = load("res://scenes/main.tscn").instantiate()
    main.get_node("AudioDirector").free()
    add_child(main)
    var placed: Node3D = main.get_node_or_null(^"PlacedBuildings")
    _check(placed != null, "noeud PlacedBuildings absent de main.tscn")
    if placed != null:
        GameState.get_node("TickTimer").stop()
        GameState.request_new_run(7)
        var state := GameState.get_save_data()
        state.cash = 3000.0
        _check(GameState.load_save_data(state), "trésorerie suffisante")
        _test_placement(placed)
        _test_reload(placed)
        _test_views(placed)
        _test_overflow(placed)

    main.queue_free()
    await get_tree().process_frame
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


func _test_placement(views: Node) -> void:
    var grid := GridMath.new(PROFILE.map_size)
    EventBus.placement_confirmed.emit(&"desk", DESK_CELL)
    EventBus.placement_confirmed.emit(&"rack", RACK_CELL)
    EventBus.placement_confirmed.emit(&"hub", HUB_CELL)
    var desk := _view_at(views, grid.footprint_center(DESK_CELL, FOOTPRINT)) as BureauAgentView
    var rack := _view_at(views, grid.footprint_center(RACK_CELL, FOOTPRINT)) as RackView
    var hub := _view_at(views, grid.footprint_center(HUB_CELL, FOOTPRINT))
    _check(desk != null, "bureau visible au centre de son emprise")
    _check(rack != null, "rack visible au centre de son emprise")
    _check(hub is HubView, "hub visible au centre de son emprise")
    if desk == null:
        return

    EventBus.building_upgrade_requested.emit(&"desk", DESK_CELL)
    _check(desk.level == 2, "le signal de niveau met à jour la vue en place")
    _check(GameState.set_building_active(DESK_CELL, false), "veille acceptée")
    _check(not desk.active, "bureau visuellement en veille")
    _check(GameState.set_building_active(DESK_CELL, true), "réactivation acceptée")
    _check(desk.active, "bureau visuellement actif")

    GameState._apply_event_result({"type": "burnout_start", "cell": DESK_CELL})
    EventBus.resources_changed.emit(GameState.get_snapshot())
    _check(not desk.active, "bureau visuellement inactif pendant le burnout")
    GameState._apply_event_result({"type": "burnout_end", "cell": DESK_CELL})
    EventBus.resources_changed.emit(GameState.get_snapshot())
    _check(desk.active, "rendu réactivé à la fin du burnout")


func _test_reload(views: Node) -> void:
    GameState.request_new_run(8)
    _check(views._views.size() == 0, "une nouvelle partie retire toutes les anciennes vues")

    # La V1 ne sérialise pas l'inventaire. On injecte celui d'un chargement
    # avant de vérifier ce que reçoit le rendu via le bus.
    var restored: BuildingInstance = GameState._sim.add_building(&"rack", RACK_CELL, FOOTPRINT, 2)
    restored.active = false
    EventBus.resources_changed.emit(GameState.get_snapshot())
    _check(views._views.size() == 0, "un tick ne crée pas de vues")
    EventBus.game_loaded.emit(1, false)
    _check(views._views.size() == 0, "un chargement échoué ne crée pas de vues")

    EventBus.game_loaded.emit(1, true)
    var grid := GridMath.new(PROFILE.map_size)
    var center := grid.footprint_center(RACK_CELL, FOOTPRINT)
    var rack := _view_at(views, center) as RackView
    _check(rack != null, "un chargement réussi reconstruit le rack")
    if rack != null:
        _check(rack.level == 2 and not rack.active, "niveau et veille restaurés")
    EventBus.game_loaded.emit(1, true)
    _check(views._views.size() == 1, "les vues du chargement ne sont pas dupliquées")


func _view_at(views: Node, center: Vector3) -> Node3D:
    for child in views.get_children():
        var view := child as Node3D
        if view.position.is_equal_approx(center):
            return view
    return null

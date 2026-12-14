extends Node
## Vérifie les vues de la scène principale aux frontières du bus de jeu.

const MAIN := preload("res://scenes/main.tscn")
const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const DESK_CELL := Vector2i(1, 2)
const RACK_CELL := Vector2i(5, 6)
const HUB_CELL := Vector2i(9, 10)
const FOOTPRINT := Vector2i(2, 2)

var _failures := 0


func _ready() -> void:
    _run.call_deferred()


func _run() -> void:
    GameState.get_node("TickTimer").stop()
    GameState.request_new_run(7)
    var state := GameState.get_save_data()
    state.cash = 3000.0
    _expect(GameState.load_save_data(state), "trésorerie suffisante pour construire et améliorer")
    var main := MAIN.instantiate()
    add_child(main)
    var views := main.get_node("PlacedBuildings")
    _test_placement(views)
    _test_reload(views)
    if _failures == 0:
        print("test_placed_buildings: vues et signaux OK")
    get_tree().quit(1 if _failures > 0 else 0)


func _test_placement(views: Node) -> void:
    var grid := GridMath.new(PROFILE.map_size)
    EventBus.placement_confirmed.emit(&"desk", DESK_CELL)
    EventBus.placement_confirmed.emit(&"rack", RACK_CELL)
    EventBus.placement_confirmed.emit(&"hub", HUB_CELL)
    var desk := _view_at(views, grid.footprint_center(DESK_CELL, FOOTPRINT)) as BureauAgentView
    var rack := _view_at(views, grid.footprint_center(RACK_CELL, FOOTPRINT)) as RackView
    var hub := _view_at(views, grid.footprint_center(HUB_CELL, FOOTPRINT))
    _expect(desk != null, "bureau visible au centre de son emprise")
    _expect(rack != null, "rack visible au centre de son emprise")
    _expect(hub != null, "volume provisoire du hub visible")
    if hub != null:
        var mesh := hub.get_child(0) as MeshInstance3D
        var width := FOOTPRINT.x * GridMath.CELL_SIZE
        _expect(mesh.mesh.size.x == width and mesh.mesh.size.z == width, "volume à la taille de l'emprise")
    if desk == null:
        return

    EventBus.building_upgrade_requested.emit(&"desk", DESK_CELL)
    _expect(desk.level == 2, "le signal de niveau met à jour la vue en place")
    _expect(GameState.set_building_active(DESK_CELL, false), "veille acceptée")
    _expect(not desk.active, "bureau visuellement en veille")
    _expect(GameState.set_building_active(DESK_CELL, true), "réactivation acceptée")
    _expect(desk.active, "bureau visuellement actif")

    GameState._apply_event_result({"type": "burnout_start", "cell": DESK_CELL})
    EventBus.resources_changed.emit(GameState.get_snapshot())
    _expect(not desk.active, "bureau visuellement inactif pendant le burnout")
    GameState._apply_event_result({"type": "burnout_end", "cell": DESK_CELL})
    EventBus.resources_changed.emit(GameState.get_snapshot())
    _expect(desk.active, "rendu réactivé à la fin du burnout")


func _test_reload(views: Node) -> void:
    GameState.request_new_run(8)
    _expect(views.get_child_count() == 0, "une nouvelle partie retire toutes les anciennes vues")

    # La V1 ne sérialise pas l'inventaire. On injecte celui d'un chargement
    # avant de vérifier ce que reçoit le rendu via le bus.
    var restored: BuildingInstance = GameState._sim.add_building(&"rack", RACK_CELL, FOOTPRINT, 2)
    restored.active = false
    EventBus.resources_changed.emit(GameState.get_snapshot())
    _expect(views.get_child_count() == 0, "un tick ne crée pas de vues")
    EventBus.game_loaded.emit(1, false)
    _expect(views.get_child_count() == 0, "un chargement échoué ne crée pas de vues")

    EventBus.game_loaded.emit(1, true)
    var grid := GridMath.new(PROFILE.map_size)
    var center := grid.footprint_center(RACK_CELL, FOOTPRINT)
    var rack := _view_at(views, center) as RackView
    _expect(rack != null, "un chargement réussi reconstruit le rack")
    if rack != null:
        _expect(rack.level == 2 and not rack.active, "niveau et veille restaurés")
    EventBus.game_loaded.emit(1, true)
    _expect(views.get_child_count() == 1, "les vues du chargement ne sont pas dupliquées")


func _view_at(views: Node, center: Vector3) -> Node3D:
    for child in views.get_children():
        var view := child as Node3D
        if view.position.is_equal_approx(center):
            return view
    return null


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_placed_buildings: " + message)

extends Node
## Test headless du branchement des contrats dans GameState.

var _failures := 0
var _offered := 0
var _completed_id: StringName = &""
var _completed_success := false


func _ready() -> void:
    var timer := GameState.get_node_or_null("TickTimer") as Timer
    if timer != null:
        timer.stop()

    EventBus.contract_offered.connect(_on_offered)
    EventBus.contract_completed.connect(_on_completed)

    _test_initial_offers()
    _test_accept_and_one_active()
    _test_success()
    _test_failure()
    _test_abandon()
    _test_decline()

    if _failures > 0:
        push_error("test_contract_runtime: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return
    print("test_contract_runtime: contrats branches OK")
    get_tree().quit(0)


func _test_initial_offers() -> void:
    _offered = 0
    GameState.request_new_run(1)
    _expect(_offered == 3, "trois offres émises")
    _expect(GameState.get_contract_offers().size() == 3, "trois offres lisibles")
    _expect(GameState.get_active_contract().is_empty(), "aucun contrat actif")


func _test_accept_and_one_active() -> void:
    GameState.request_new_run(2)
    var offers := GameState.get_contract_offers()
    _expect(offers.size() == 3, "trois offres pour accepter")
    var first_id: StringName = offers[0].contract_id
    EventBus.contract_accepted.emit(first_id)
    var active := GameState.get_active_contract()
    _expect(not active.is_empty(), "contrat actif")
    _expect(StringName(active.contract_id) == first_id, "bon contrat actif")
    _expect(GameState.get_contract_offers().size() == 2, "offre acceptée retirée")

    # Le second accept est refusé volontairement : un seul contrat actif.
    var second_id: StringName = GameState.get_contract_offers()[0].contract_id
    EventBus.contract_accepted.emit(second_id)
    _expect(GameState.get_contract_offers().size() == 2, "pas de deuxième contrat")
    _expect(StringName(GameState.get_active_contract().contract_id) == first_id, "un seul actif")


func _test_success() -> void:
    GameState.request_new_run(3)
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))
    EventBus.placement_confirmed.emit(&"rack", Vector2i(2, 0))
    EventBus.placement_confirmed.emit(&"hub", Vector2i(4, 0))

    var offers := GameState.get_contract_offers()
    var app_id: StringName = offers[0].contract_id
    EventBus.contract_accepted.emit(app_id)
    var active := GameState.get_active_contract()
    _expect(not active.is_empty(), "app active")
    var deadline := int(active.deadline_tick)
    _expect(int(active.remaining_ticks) == deadline, "temps restant initial")
    var prime := float(active.prime)
    var hype_reward := float(active.data.hype_reward)
    var reputation_reward := float(active.data.reputation_success)

    _completed_id = &""
    _completed_success = false
    var cash_before := float(GameState.get_snapshot().cash)
    var hype_before := float(GameState.get_snapshot().hype)
    var reputation_before := float(GameState.get_snapshot().reputation)
    for i in range(deadline + 10):
        GameState._on_tick()
        if _completed_id != &"":
            break

    _expect(_completed_id == app_id, "app terminée")
    _expect(_completed_success, "app réussie")
    _expect(GameState.get_active_contract().is_empty(), "contrat actif vidé")
    var snapshot := GameState.get_snapshot()
    _expect(is_equal_approx(float(snapshot.reputation), reputation_before + reputation_reward), "réputation de réussite")
    _expect(float(snapshot.hype) >= hype_before + hype_reward, "hype de réussite")
    _expect(float(snapshot.cash) >= cash_before + prime, "prime versée")


func _test_failure() -> void:
    GameState.request_new_run(4)
    var offers := GameState.get_contract_offers()
    var app_id: StringName = offers[0].contract_id
    EventBus.contract_accepted.emit(app_id)
    var active := GameState.get_active_contract()
    _expect(not active.is_empty(), "app active pour échec")
    var deadline := int(active.deadline_tick)
    var failure_penalty := float(active.data.reputation_failure)

    _completed_id = &""
    _completed_success = true
    var reputation_before := float(GameState.get_snapshot().reputation)
    for i in range(deadline + 10):
        GameState._on_tick()
        if _completed_id != &"":
            break

    _expect(_completed_id == app_id, "app échouée")
    _expect(not _completed_success, "échec signalé")
    _expect(GameState.get_active_contract().is_empty(), "contrat échoué vidé")
    _expect(is_equal_approx(float(GameState.get_snapshot().reputation), reputation_before - failure_penalty), "réputation d'échec")
    _expect(GameState.get_contract_offers().size() == 3, "offres rafraîchies à 120 s")


func _test_abandon() -> void:
    GameState.request_new_run(5)
    var offers := GameState.get_contract_offers()
    var app_id: StringName = offers[0].contract_id
    EventBus.contract_accepted.emit(app_id)
    var active := GameState.get_active_contract()
    var failure_penalty := float(active.data.reputation_failure)
    var reputation_before := float(GameState.get_snapshot().reputation)

    _completed_id = &""
    _completed_success = true
    EventBus.contract_abandon_requested.emit(app_id)
    _expect(_completed_id == app_id, "abandon signalé")
    _expect(not _completed_success, "abandon en échec")
    _expect(GameState.get_active_contract().is_empty(), "abandon vide le contrat")
    _expect(is_equal_approx(float(GameState.get_snapshot().reputation), reputation_before - failure_penalty), "réputation d'abandon")


func _test_decline() -> void:
    GameState.request_new_run(6)
    var offers := GameState.get_contract_offers()
    var app_id: StringName = offers[0].contract_id
    EventBus.contract_declined.emit(app_id)
    _expect(GameState.get_contract_offers().size() == 2, "offre refusée retirée")
    _expect(GameState.get_active_contract().is_empty(), "refus sans contrat actif")


func _on_offered(_contract_id: StringName) -> void:
    _offered += 1


func _on_completed(contract_id: StringName, success: bool) -> void:
    _completed_id = contract_id
    _completed_success = success


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_contract_runtime: %s" % label)

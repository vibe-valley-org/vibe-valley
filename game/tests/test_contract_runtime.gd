extends Node
## Test headless du branchement des contrats dans GameState.

const APP_ID := &"app"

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
    _test_prime_not_commercial()
    _test_failure()
    _test_abandon()
    _test_decline()
    _test_refresh_signal()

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

    var copy := GameState.get_contract_offers()
    copy[0]["locked"] = true
    copy[0]["reason"] = &"test"
    var fresh := GameState.get_contract_offers()
    _expect(not fresh[0].locked and fresh[0].reason != &"test", "get_contract_offers copie les dictionnaires")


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
    for offer in GameState.get_contract_offers():
        _expect(offer.locked and offer.reason == &"already_active", "offres verrouillées pendant le contrat")
    var active_copy := GameState.get_active_contract()
    active_copy["progress"] = 999.0
    _expect(float(GameState.get_active_contract().progress) == 0.0, "get_active_contract copie le dictionnaire")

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

    var app_id: StringName = APP_ID
    _expect(not _offer_by_id(app_id).is_empty(), "offre app présente")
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
    _offered = 0
    var reputation_before := float(GameState.get_snapshot().reputation)
    # Mesure isolée du tick de complétion : on retire la recette de production de
    # ce tick (cash_per_min publié par la simulation) pour ne garder que la prime.
    var prime_paid := 0.0
    var hype_gained := 0.0
    for i in range(deadline + 10):
        var cash_before := float(GameState.get_snapshot().cash)
        var hype_before := float(GameState.get_snapshot().hype)
        GameState._on_tick()
        if _completed_id != &"":
            var after := GameState.get_snapshot()
            # Depuis les versements par vagues, le cash ne bouge plus a chaque
            # tick : la prime est la seule variation immediate.
            prime_paid = float(after.cash) - cash_before
            hype_gained = float(after.hype) - hype_before
            break

    _expect(_completed_id == app_id, "app terminée")
    _expect(_completed_success, "app réussie")
    _expect(GameState.get_active_contract().is_empty(), "contrat actif vidé")
    var snapshot := GameState.get_snapshot()
    _expect(is_equal_approx(float(snapshot.reputation), reputation_before + reputation_reward), "réputation de réussite")
    _expect(absf(hype_gained - hype_reward) < 0.1, "hype versée au tick de complétion")
    _expect(absf(prime_paid - prime) < 0.01, "prime versée au tick de complétion")
    _expect(_offered == 3, "offres réémises après succès")
    _expect(GameState.get_contract_offers().size() == 3, "trois offres après succès")


func _test_prime_not_commercial() -> void:
    GameState.request_new_run(7)
    var before := GameState.get_snapshot()
    # Appel direct : isole la prime des recettes commerciales produites par le tick.
    GameState._apply_contract_result({
        "contract_id": &"test_prime",
        "success": true,
        "cash_prime": 500.0,
        "hype_delta": 0.0,
        "reputation_delta": 0.0,
    })
    var after := GameState.get_snapshot()
    _expect(is_equal_approx(float(after.cash), float(before.cash) + 500.0), "prime versée au cash")
    _expect(is_equal_approx(float(after.commercial_revenue), float(before.commercial_revenue)), "prime hors recettes commerciales")
    _expect(int(after.act) == int(before.act), "prime sans changement d'acte")


func _test_failure() -> void:
    GameState.request_new_run(4)
    var app_id: StringName = APP_ID
    _expect(not _offer_by_id(app_id).is_empty(), "offre app présente pour échec")
    EventBus.contract_accepted.emit(app_id)
    var active := GameState.get_active_contract()
    _expect(not active.is_empty(), "app active pour échec")
    var deadline := int(active.deadline_tick)
    var failure_penalty := float(active.data.reputation_failure)

    _completed_id = &""
    _completed_success = true
    _offered = 0
    var reputation_before := float(GameState.get_snapshot().reputation)
    for i in range(deadline + 10):
        GameState._on_tick()
        if _completed_id != &"":
            break

    _expect(_completed_id == app_id, "app échouée")
    _expect(not _completed_success, "échec signalé")
    _expect(GameState.get_active_contract().is_empty(), "contrat échoué vidé")
    _expect(is_equal_approx(float(GameState.get_snapshot().reputation), reputation_before - failure_penalty), "réputation d'échec")
    _expect(_offered == 3, "offres réémises au refresh")
    _expect(GameState.get_contract_offers().size() == 3, "offres rafraîchies à 120 s")


func _test_abandon() -> void:
    GameState.request_new_run(5)
    var app_id: StringName = APP_ID
    _expect(not _offer_by_id(app_id).is_empty(), "offre app présente pour abandon")
    EventBus.contract_accepted.emit(app_id)
    var active := GameState.get_active_contract()
    var failure_penalty := float(active.data.reputation_failure)
    var reputation_before := float(GameState.get_snapshot().reputation)

    _completed_id = &""
    _completed_success = true
    _offered = 0
    EventBus.contract_abandon_requested.emit(app_id)
    _expect(_completed_id == app_id, "abandon signalé")
    _expect(not _completed_success, "abandon en échec")
    _expect(GameState.get_active_contract().is_empty(), "abandon vide le contrat")
    _expect(is_equal_approx(float(GameState.get_snapshot().reputation), reputation_before - failure_penalty), "réputation d'abandon")
    _expect(_offered == 3, "offres réémises après abandon")
    _expect(GameState.get_contract_offers().size() == 3, "trois offres après abandon")


func _test_decline() -> void:
    GameState.request_new_run(6)
    var app_id: StringName = APP_ID
    _expect(not _offer_by_id(app_id).is_empty(), "offre app présente pour refus")
    EventBus.contract_declined.emit(app_id)
    _expect(GameState.get_contract_offers().size() == 2, "offre refusée retirée")
    _expect(GameState.get_active_contract().is_empty(), "refus sans contrat actif")


func _test_refresh_signal() -> void:
    GameState.request_new_run(7)
    _offered = 0
    for i in range(1200):
        GameState._on_tick()
    _expect(_offered == 3, "offres réémises au refresh sans actif")
    _expect(GameState.get_contract_offers().size() == 3, "trois offres au refresh sans actif")


func _offer_by_id(contract_id: StringName) -> Dictionary:
    for offer in GameState.get_contract_offers():
        if offer.contract_id == contract_id:
            return offer
    return {}


func _on_offered(_contract_id: StringName) -> void:
    _offered += 1


func _on_completed(contract_id: StringName, success: bool) -> void:
    _completed_id = contract_id
    _completed_success = success


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_contract_runtime: %s" % label)

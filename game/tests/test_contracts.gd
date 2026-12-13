extends SceneTree
## Tests headless du cycle de vie des contrats du profil A.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: ContractLibrary = preload("res://data/contracts/contract_library.tres")

var _manager: ContractManager
var _failures := 0


func _initialize() -> void:
    _manager = ContractManager.new(PROFILE, LIBRARY)

    _test_initial_offers()
    _test_accept_and_success()
    _test_failure()
    _test_quality_gate()
    _test_deadline_success()
    _test_stale_offer()
    _test_locked_becomes_available()
    _test_locked_stays_locked()
    _test_abandon()
    _test_refresh_keeps_active()
    _test_reference_rate()
    _test_offer_selection()
    _test_decline()
    _test_offer_index()
    _test_locked_offer()
    _test_availability()
    _test_missing_slot_ignored()
    _test_reset_start_tick()

    if _failures > 0:
        push_error("test_contracts: %d erreur(s)" % _failures)
        quit(1)
        return

    print("test_contracts: cycle de vie OK")
    quit(0)


func _test_initial_offers() -> void:
    _manager.reset()
    _expect(_manager.offers.size() == 3, "trois offres au départ")

    var app := _manager.offers[0]
    _expect(app.contract_id == &"app", "slot 0 app")
    _expect(app.quota == 72, "quota app à r_ref 60")
    _expect(app.prime == 110, "prime app")
    _expect(not app.locked, "app disponible")

    var audit := _manager.offers[1]
    _expect(audit.contract_id == &"audit", "slot 1 audit à l'acte 1")
    _expect(audit.locked, "audit verrouillé à l'acte 1")
    _expect(audit.reason == &"act_locked", "raison audit")

    var meme := _manager.offers[2]
    _expect(meme.contract_id == &"meme", "slot 2 meme")
    _expect(meme.locked, "meme verrouillé sans hype")
    _expect(meme.reason == &"not_enough_hype", "raison meme")


func _test_accept_and_success() -> void:
    _manager.reset()
    var accepted := _manager.accept(0, 1, 60.0, 0.0)
    _expect(accepted.ok, "accepter app")
    _expect(_manager.offers.size() == 2, "carte app retirée")
    for offer in _manager.offers:
        _expect(offer.locked and offer.reason == &"already_active", "offres verrouillées pendant le contrat")

    var second := _manager.accept(0, 1, 60.0, 0.0)
    _expect(not second.ok, "un seul contrat actif")
    _expect(second.reason == &"active_contract", "raison contrat actif")

    var partial := _manager.advance(1, 1, 60.0, 0.0, 71.0, 0.0)
    _expect(partial.is_empty(), "71 unités ne suffisent pas")
    _expect(_manager.active.progress == 71.0, "progression 71")

    var results := _manager.advance(1, 1, 60.0, 0.0, 1.0, 0.0)
    _expect(results.size() == 1, "un résultat de contrat")
    _expect(results[0].success, "contrat réussi")
    _expect(results[0].cash_prime == 110, "prime versée")
    _expect(is_equal_approx(results[0].hype_delta, 5.0), "hype de réussite")
    _expect(is_equal_approx(results[0].reputation_delta, 1.0), "réputation de réussite")
    _expect(_manager.active.is_empty(), "contrat terminé")


func _test_failure() -> void:
    _manager.reset()
    _manager.refresh_offers(1, 60.0, 40.0)
    var index := _find_offer(&"meme")
    _expect(index >= 0, "offre meme présente")
    var accepted := _manager.accept(index, 1, 60.0, 40.0)
    _expect(accepted.ok, "accepter meme")

    var results := _manager.advance(900, 1, 60.0, 40.0, 0.0, 0.0)
    _expect(results.size() == 1, "un résultat d'échec")
    _expect(not results[0].success, "contrat échoué")
    _expect(is_equal_approx(results[0].reputation_delta, -4.0), "réputation d'échec")
    _expect(_manager.active.is_empty(), "contrat échoué terminé")


func _test_quality_gate() -> void:
    _manager.reset()
    _manager.refresh_offers(2, 60.0, 0.0)
    var index := _find_offer(&"marque")
    _expect(index >= 0, "offre marque présente")
    var accepted := _manager.accept(index, 2, 60.0, 0.0)
    _expect(accepted.ok, "accepter marque")
    _expect(_manager.active.quota == 108, "quota marque")

    _manager.advance(1, 2, 60.0, 0.0, 107.0, 69.0)
    _expect(_manager.active.progress == 0.0, "qualité 69 ne compte pas")

    _manager.advance(1, 2, 60.0, 0.0, 1.0, 70.0)
    _expect(_manager.active.progress == 1.0, "qualité 70 compte")

    var results := _manager.advance(1, 2, 60.0, 0.0, 107.0, 70.0)
    _expect(results.size() == 1, "marque réussie")
    _expect(results[0].success, "succès après quota")


func _test_deadline_success() -> void:
    _manager.reset()
    var accepted := _manager.accept(0, 1, 60.0, 0.0)
    _expect(accepted.ok, "app acceptée pour l'échéance")

    _manager.advance(1, 1, 60.0, 0.0, 71.0, 0.0)
    _expect(is_equal_approx(_manager.active.progress, 71.0), "71 unités avant l'échéance")

    var results := _manager.advance(1199, 1, 60.0, 0.0, 1.0, 0.0)
    _expect(results.size() == 1, "un résultat à l'échéance")
    if results.size() == 1:
        _expect(results[0].success, "réussite exactement à l'échéance")


func _test_stale_offer() -> void:
    _manager.reset()
    _manager.refresh_offers(2, 60.0, 0.0)
    var index := _find_offer(&"marque")
    _expect(index >= 0, "offre marque présente")

    var result := _manager.accept(index, 2, 40.0, 0.0)
    _expect(not result.ok, "marque refusée si la réputation a chuté")
    _expect(result.reason == &"not_enough_reputation", "raison réputation insuffisante")


func _test_locked_becomes_available() -> void:
    _manager.reset()
    var index := _find_offer(&"meme")
    _expect(index >= 0, "offre meme présente")
    _expect(_manager.offers[index].locked, "meme verrouillé au refresh")

    var result := _manager.accept(index, 1, 60.0, 40.0)
    _expect(result.ok, "meme accepté si la hype atteint 40")
    _expect(result.contract_id == &"meme", "contrat meme actif")


func _test_locked_stays_locked() -> void:
    _manager.reset()
    var index := _find_offer(&"meme")
    _expect(index >= 0, "offre meme présente pour refus")

    var result := _manager.accept(index, 1, 60.0, 39.0)
    _expect(not result.ok, "meme refusé sous H 40")
    _expect(result.reason == &"not_enough_hype", "raison hype insuffisante")


func _test_abandon() -> void:
    _manager.reset()
    var accepted := _manager.accept(0, 1, 60.0, 0.0)
    _expect(accepted.ok, "app acceptée pour abandon")

    var result := _manager.abandon()
    _expect(result.ok, "abandon accepté")
    var abandoned: Dictionary = result.result
    _expect(not abandoned.success, "abandon compté comme échec")
    _expect(is_equal_approx(abandoned.reputation_delta, -3.0), "réputation d'abandon")
    _expect(abandoned.abandoned, "marqueur abandon")
    _expect(_manager.active.is_empty(), "contrat actif vidé")
    _expect(not _manager.abandon().ok, "abandon sans contrat refusé")


func _test_refresh_keeps_active() -> void:
    _manager.reset()
    _manager.refresh_offers(2, 60.0, 0.0)
    var index := _find_offer(&"marque")
    _manager.accept(index, 2, 60.0, 0.0)

    _manager.advance(1200, 2, 60.0, 0.0, 0.0, 0.0)
    _expect(_manager.tick == 1200, "120 secondes simulées")
    _expect(not _manager.active.is_empty(), "contrat actif conservé au refresh")
    _expect(_manager.offers.size() == 3, "trois offres après refresh")
    for offer in _manager.offers:
        _expect(offer.locked and offer.reason == &"already_active", "offres verrouillées au refresh avec actif")


func _test_reference_rate() -> void:
    _manager.reset()
    _manager.advance(600, 1, 60.0, 0.0, 60.0, 0.0)
    _expect(is_equal_approx(_manager.reference_rate(), 60.0), "r_ref minimal")

    _manager.advance(600, 1, 60.0, 0.0, 120.0, 0.0)
    _expect(is_equal_approx(_manager.reference_rate(), 120.0), "r_ref glissant")


func _test_offer_selection() -> void:
    _manager.reset()
    _manager.refresh_offers(2, 60.0, 0.0)
    _expect(_manager.offers[1].contract_id == &"marque", "marque si R >= 50")

    _manager.refresh_offers(2, 40.0, 0.0)
    _expect(_manager.offers[1].contract_id == &"audit", "audit si R < 50")

    _manager.refresh_offers(3, 75.0, 0.0)
    _expect(_manager.offers[2].contract_id == &"licorne", "licorne si R >= 75")

    _manager.refresh_offers(1, 60.0, 40.0)
    _expect(_manager.offers[2].contract_id == &"meme", "meme sinon")


func _test_missing_slot_ignored() -> void:
    var library := ContractLibrary.new()
    library.contracts.append(LIBRARY.get_by_id(&"app"))
    var manager := ContractManager.new(PROFILE, library)
    manager.reset()
    _expect(manager.offers.size() == 1, "slot sans contrat ignoré")
    if manager.offers.size() == 1:
        _expect(manager.offers[0].contract_id == &"app", "slot rempli conservé")


func _test_decline() -> void:
    _manager.reset()
    var declined := _manager.decline(1)
    _expect(declined.ok, "refuser une offre")
    _expect(_manager.offers.size() == 2, "carte refusée retirée")

    _manager.refresh_offers(1, 60.0, 0.0)
    _expect(_manager.offers.size() == 3, "trois offres après refresh")


func _test_offer_index() -> void:
    _manager.reset()
    _expect(_manager.offer_index(&"app") == 0, "index de l'offre app")
    _expect(_manager.offer_index(&"inconnu") == -1, "index d'une offre inconnue")


func _test_locked_offer() -> void:
    _manager.reset()
    var result := _manager.accept(1, 1, 60.0, 0.0)
    _expect(not result.ok, "audit verrouillé refusé")
    _expect(result.reason == &"act_locked", "raison du refus")


func _test_availability() -> void:
    var marque := LIBRARY.get_by_id(&"marque")
    _expect(marque.is_available(2, 50.0, 0.0), "marque disponible à R 50")
    _expect(not marque.is_available(2, 49.9, 0.0), "marque verrouillée sous R 50")

    var audit := LIBRARY.get_by_id(&"audit")
    _expect(audit.is_available(2, 49.9, 0.0), "audit disponible sous R 50")
    _expect(not audit.is_available(2, 50.0, 0.0), "audit verrouillé à R 50")

    var meme := LIBRARY.get_by_id(&"meme")
    _expect(not meme.is_available(1, 60.0, 39.9), "meme verrouillé sous H 40")
    _expect(meme.is_available(1, 60.0, 40.0), "meme disponible à H 40")

    var licorne := LIBRARY.get_by_id(&"licorne")
    _expect(not licorne.is_available(2, 99.0, 0.0), "licorne verrouillée avant l'acte 3")
    _expect(not licorne.is_available(3, 74.9, 0.0), "licorne verrouillée sous R 75")
    _expect(licorne.is_available(3, 75.0, 0.0), "licorne disponible à R 75")


func _find_offer(id: StringName) -> int:
    for i in range(_manager.offers.size()):
        if _manager.offers[i].contract_id == id:
            return i
    return -1


func _test_reset_start_tick() -> void:
    _manager.reset(1, 60.0, 0.0, 5000)
    _expect(_manager.tick == 5000, "horloge des contrats restaurée à 5000")
    _manager.advance(1000, 1, 60.0, 0.0, 0.0, 100.0)
    _expect(_manager.tick == 6000, "contrats alignés sur l'horloge de la run")

    _manager.reset()
    _expect(_manager.tick == 0, "nouvelle partie repart de zéro")


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_contracts: %s" % label)

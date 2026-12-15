extends Node
## Test headless des events : cadence, effets, choix, gravité et signaux.

const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const EVENTS: EventLibrary = preload("res://data/events/event_library.tres")

var _failures := 0
var _triggered := 0
var _resolved := 0
var _triggered_ids: Array[StringName] = []
var _context := {
    "act": 1,
    "reputation": 60.0,
    "hype": 0.0,
    "commercial_revenue_60s": 1000.0,
    "has_pr2": false,
    "active_desks": [Vector2i(0, 0), Vector2i(2, 0)],
}


func _ready() -> void:
    var timer := GameState.get_node_or_null("TickTimer") as Timer
    if timer != null:
        timer.stop()

    EventBus.event_triggered.connect(_on_triggered)
    EventBus.event_resolved.connect(_on_resolved)

    _test_cadence()
    _test_effects()
    _test_choice()
    _test_choice_gating()
    _test_no_duplicate()
    _test_game_state_signals()
    _test_game_state_continuity()
    _test_game_state_suspension()
    _test_burnout_sleep()
    _test_event_data_copy()
    _test_gravity_floor()
    _test_zero_duration_not_applied()
    _test_empty_library_reschedules()
    _test_reset_start_tick()

    if _failures > 0:
        push_error("test_events: %d erreur(s)" % _failures)
        get_tree().quit(1)
        return
    print("test_events: events OK")
    get_tree().quit(0)


func _test_cadence() -> void:
    var manager := _new_manager(42)
    _expect(manager.next_event_tick == 1800, "premier event à 1800 ticks")

    var results := manager.advance(1800, _context)
    var triggered := _filter(results, "event_triggered")
    _expect(triggered.size() == 1, "premier event déclenché")
    if triggered.is_empty():
        return
    _expect(manager.tick == 1800, "premier event à 180 s")
    var first_id: StringName = triggered[0].event_id
    var interval := manager.next_event_tick - 1800
    _expect(interval >= 1200 and interval <= 1800, "intervalle de 120 à 180 s")
    if manager.is_waiting():
        manager.choose(first_id, _first_choice(first_id), _context)

    var next_results := manager.advance(manager.next_event_tick - manager.tick, _context)
    var next_triggered := _filter(next_results, "event_triggered")
    _expect(next_triggered.size() == 1, "deuxième event déclenché")
    if not next_triggered.is_empty():
        _expect(next_triggered[0].event_id != first_id, "pas deux fois le même event")


func _test_effects() -> void:
    var manager := _new_manager(1)
    var results := manager.trigger(&"influencer", _context)
    _expect(is_equal_approx(_sum(results, "hype"), 20.0), "influenceur hype")
    _expect(is_equal_approx(float(manager.get_modifiers().demand), 1.3), "influenceur demande")

    manager = _new_manager(1)
    manager.trigger(&"hallucination", _context)
    _expect(is_equal_approx(float(manager.get_modifiers().production), 0.95), "hallucination gravité")
    manager.advance(449, _context)
    _expect(is_equal_approx(float(manager.get_modifiers().production), 0.95), "hallucination encore active à 44,9 s")
    manager.advance(1, _context)
    _expect(is_equal_approx(float(manager.get_modifiers().production), 1.0), "hallucination expirée à 45 s")
    _expect(manager.modifiers.is_empty(), "modificateurs 45 s nettoyés")

    manager = _new_manager(1)
    manager.trigger(&"power_outage", _context)
    _expect(is_equal_approx(float(manager.get_modifiers().compute), 0.925), "panne gravité")

    manager = _new_manager(1)
    results = manager.trigger(&"bad_buzz", _context)
    _expect(is_equal_approx(_sum(results, "hype"), 15.0), "bad buzz hype")
    _expect(is_equal_approx(_sum(results, "reputation"), -3.0), "bad buzz réputation")

    manager = _new_manager(1)
    var low_rep := _context.duplicate()
    low_rep["reputation"] = 20.0
    results = manager.trigger(&"regulator", low_rep)
    _expect(is_equal_approx(_sum(results, "cash"), -130.0), "amende régulateur")
    _expect(_applied(results), "régulateur appliqué")
    manager = _new_manager(1)
    results = manager.trigger(&"regulator", _context)
    _expect(is_zero_approx(_sum(results, "cash")), "régulateur protégé")
    _expect(not _applied(results), "régulateur protégé non appliqué")
    manager = _new_manager(1)
    var window_only := low_rep.duplicate()
    window_only["commercial_revenue"] = 999999.0
    results = manager.trigger(&"regulator", window_only)
    _expect(is_equal_approx(_sum(results, "cash"), -130.0), "amende limitée à la fenêtre 60 s")
    manager = _new_manager(1)
    var ceil_fine := low_rep.duplicate()
    ceil_fine["commercial_revenue_60s"] = 968.0
    results = manager.trigger(&"regulator", ceil_fine)
    _expect(is_equal_approx(_sum(results, "cash"), -130.0), "amende arrondie au supérieur (GDD)")
    manager = _new_manager(1)
    var floor_fine := low_rep.duplicate()
    floor_fine["commercial_revenue_60s"] = 0.0
    results = manager.trigger(&"regulator", floor_fine)
    _expect(
        is_equal_approx(_sum(results, "cash"), -EventManager.FINE_MIN * PROFILE.event_gravity),
        "amende plancher"
    )
    manager = _new_manager(1)
    var cap_fine := low_rep.duplicate()
    cap_fine["commercial_revenue_60s"] = 1000000000.0
    results = manager.trigger(&"regulator", cap_fine)
    _expect(
        is_equal_approx(_sum(results, "cash"), -EventManager.FINE_MAX * PROFILE.event_gravity),
        "amende plafond"
    )

    manager = _new_manager(1)
    manager.trigger(&"rival_unicorn", _context)
    _expect(is_equal_approx(float(manager.get_modifiers().demand), 0.95), "licorne gravité")

    manager = _new_manager(1)
    results = manager.trigger(&"viral_meme", _context)
    _expect(is_equal_approx(_sum(results, "hype"), 25.0), "mème viral")

    manager = _new_manager(1)
    manager.trigger(&"new_model", _context)
    _expect(is_equal_approx(float(manager.get_modifiers().production), 0.975), "nouveau modèle gravité")
    _expect(is_equal_approx(float(manager.get_modifiers().quality), 10.0), "nouveau modèle qualité")
    manager.advance(599, _context)
    _expect(is_equal_approx(float(manager.get_modifiers().production), 0.975), "nouveau modèle encore actif à 59,9 s")
    _expect(is_equal_approx(float(manager.get_modifiers().quality), 10.0), "qualité encore active à 59,9 s")
    manager.advance(1, _context)
    _expect(is_equal_approx(float(manager.get_modifiers().production), 1.0), "nouveau modèle expiré à 60 s")
    _expect(is_equal_approx(float(manager.get_modifiers().quality), 0.0), "qualité expirée à 60 s")
    _expect(manager.modifiers.is_empty(), "modificateurs 60 s nettoyés")

    manager = _new_manager(1)
    var act_two := _context.duplicate()
    act_two["act"] = 2
    results = manager.trigger(&"ai_grant", act_two)
    _expect(is_equal_approx(_sum(results, "cash"), 2000.0), "subvention acte 2")

    manager = _new_manager(1)
    results = manager.trigger(&"surprise_audit", _context)
    _expect(is_equal_approx(_sum(results, "cash"), -130.0), "audit sans PR2")
    manager = _new_manager(1)
    var protected := _context.duplicate()
    protected["has_pr2"] = true
    results = manager.trigger(&"surprise_audit", protected)
    _expect(is_zero_approx(_sum(results, "cash")), "audit protégé par PR2")

    manager = _new_manager(1)
    results = manager.trigger(&"agent_burnout", _context)
    var burnout := _filter(results, "burnout_start")
    _expect(burnout.size() == 1, "burnout déclenché")
    if not burnout.is_empty():
        var cell: Vector2i = burnout[0].cell
        _expect(_context.active_desks.has(cell), "burnout sur un bureau actif")
        var end_results := manager.advance(300, _context)
        _expect(_filter(end_results, "burnout_end").size() == 1, "burnout terminé après 30 s")

    manager = _new_manager(1)
    var first_desk := _context.duplicate()
    first_desk["active_desks"] = [Vector2i(0, 0)]
    var second_desk := _context.duplicate()
    second_desk["active_desks"] = [Vector2i(2, 0)]
    manager.trigger(&"agent_burnout", first_desk)
    manager.trigger(&"agent_burnout", second_desk)
    var ends := _filter(manager.advance(300, _context), "burnout_end")
    _expect(ends.size() == 2, "deux burnouts terminés")


func _test_choice() -> void:
    var manager := _new_manager(1)
    var results := manager.trigger(&"data_leak", _context)
    _expect(manager.is_waiting(), "fuite suspend la simulation")
    _expect(_filter(results, "event_triggered").size() == 1, "fuite déclenchée")
    _expect(not manager.get_active_event().is_empty(), "fuite active")

    var active_copy := manager.get_active_event()
    var active_data: EventData = active_copy.data
    active_data.i18n_key = &"mutated"
    _expect(StringName(manager.get_active_event().data.i18n_key) != &"mutated", "event actif renvoyé en copie")

    var choice_results := manager.choose(&"data_leak", &"pay_fine", _context)
    _expect(not manager.is_waiting(), "fuite reprise après choix")
    _expect(_filter(choice_results, "event_resolved").size() == 1, "fuite résolue")
    _expect(_applied(choice_results), "fuite appliquée")
    _expect(is_equal_approx(_sum(choice_results, "cash"), -130.0), "fuite amende")

    manager = _new_manager(1)
    manager.trigger(&"data_leak", _context)
    choice_results = manager.choose(&"data_leak", &"accept_reputation", _context)
    _expect(is_equal_approx(_sum(choice_results, "reputation"), -4.0), "fuite réputation")


func _test_choice_gating() -> void:
    var gated: EconomyProfile = PROFILE.duplicate()
    gated.choice_events_enabled = false
    var manager := EventManager.new(gated, EVENTS)
    manager.reset(7)

    var picked: Array[StringName] = []
    for i in range(20):
        var results := manager.advance(manager.next_event_tick - manager.tick, _context)
        _expect(not manager.is_waiting(), "event à choix filtré sans UI")
        for result in _filter(results, "event_triggered"):
            picked.append(result.event_id)
        if manager.is_waiting():
            break
    _expect(picked.size() == 20, "20 events auto-résolus sans UI")
    _expect(not picked.has(&"data_leak"), "data_leak jamais tiré sans UI")

    var enabled: EconomyProfile = PROFILE.duplicate()
    enabled.choice_events_enabled = true
    var seed_value := -1
    for candidate in range(1, 200):
        var probe := EventManager.new(enabled, EVENTS)
        probe.reset(candidate)
        probe.advance(1800, _context)
        var active := probe.get_active_event()
        if not active.is_empty() and StringName(active.event_id) == &"data_leak":
            seed_value = candidate
            break
    _expect(seed_value > 0, "data_leak tirable quand le drapeau est actif")


func _test_no_duplicate() -> void:
    var manager := _new_manager(7)
    var previous: StringName = &""
    for i in range(6):
        var results := manager.advance(manager.next_event_tick - manager.tick, _context)
        var triggered := _filter(results, "event_triggered")
        _expect(triggered.size() == 1, "event attendu")
        if triggered.is_empty():
            return
        var event_id: StringName = triggered[0].event_id
        _expect(event_id != previous, "pas de doublon consécutif")
        previous = event_id
        if manager.is_waiting():
            manager.choose(event_id, _first_choice(event_id), _context)


func _test_game_state_signals() -> void:
    _triggered = 0
    _resolved = 0
    _triggered_ids.clear()
    GameState.request_new_run(7)
    GameState._events.choice_events_enabled = false
    for i in range(1800):
        GameState._on_tick()
        _answer_pending_choice()

    _expect(_triggered >= 1, "event_triggered émis par GameState")
    _expect(_resolved >= 1, "event_resolved émis par GameState")


func _test_game_state_continuity() -> void:
    _triggered = 0
    _resolved = 0
    _triggered_ids.clear()
    GameState.request_new_run(11)
    GameState._events.choice_events_enabled = false
    for i in range(9000):
        GameState._on_tick()
        _answer_pending_choice()

    _expect(GameState.get_snapshot().tick == 9000, "tick continu sur 15 min")
    _expect(GameState.get_active_event().is_empty(), "aucun event en attente")
    _expect(_triggered >= 5, "events résolus pendant la run")
    _expect(_resolved == _triggered, "tous les events résolus")


## Reproduit ce que fait la carte d'événement : répondre à un choix en attente.
func _answer_pending_choice() -> void:
    var active := GameState.get_active_event()
    if active.is_empty():
        return
    var event_id: StringName = active["event_id"]
    var data: EventData = GameState.get_event_data(event_id)
    if data == null or not data.has_choices():
        return
    EventBus.event_choice_made.emit(event_id, data.choices[0].id)


func _test_game_state_suspension() -> void:
    var enabled: EconomyProfile = PROFILE.duplicate()
    enabled.choice_events_enabled = true
    var seed_value := -1
    for candidate in range(1, 200):
        var manager := EventManager.new(enabled, EVENTS)
        manager.reset(candidate)
        manager.advance(1800, _context)
        if manager.is_waiting():
            seed_value = candidate
            break
    _expect(seed_value > 0, "seed avec choix au premier event")

    if seed_value > 0:
        _triggered = 0
        _resolved = 0
        _triggered_ids.clear()
        GameState.request_new_run(seed_value)
        GameState._events.choice_events_enabled = true
        # Backstop : le drapeau de production est rendu même si une assertion
        # interrompt le test avant la restauration explicite en fin de bloc.
        _restore_choice_events.call_deferred()
        for i in range(1800):
            GameState._on_tick()

        _expect(_triggered == 1, "event choisi déclenché")
        var active := GameState.get_active_event()
        _expect(not active.is_empty(), "event actif")
        if not active.is_empty():
            var tick_before: int = int(GameState.get_snapshot().tick)
            GameState._on_tick()
            _expect(GameState.get_snapshot().tick == tick_before, "choix suspend le tick")

            var data: EventData = active.data
            EventBus.event_choice_made.emit(active.event_id, data.choices[0].id)
            _expect(_resolved == 1, "event résolu après choix")
            var tick_after: int = int(GameState.get_snapshot().tick)
            GameState._on_tick()
            _expect(GameState.get_snapshot().tick == tick_after + 1, "tick reprend après choix")
        _restore_choice_events()


func _restore_choice_events() -> void:
    GameState._events.choice_events_enabled = false


func _test_burnout_sleep() -> void:
    GameState.request_new_run(21)
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))
    var buildings := GameState.get_buildings()
    _expect(buildings.size() == 1, "bureau placé pour le burnout")
    if buildings.is_empty():
        return
    var cell: Vector2i = buildings[0].cell
    GameState._apply_event_result({ "type": "burnout_start", "cell": cell })
    _expect(not buildings[0].active, "bureau inopérant pendant le burnout")
    _expect(not GameState.set_building_active(cell, true), "réactivation refusée pendant le burnout")
    _expect(not buildings[0].active and buildings[0].burnout, "burnout toujours actif après refus")
    GameState._on_tick()
    _expect(is_equal_approx(float(GameState.get_snapshot().upkeep_per_min), 20.0), "burnout garde les charges")
    _expect(GameState.set_building_active(cell, false), "veille mémorisée pendant burnout")
    _expect(not GameState.set_building_active(cell, true), "veille ne contourne pas le burnout")
    GameState._on_tick()
    _expect(is_equal_approx(float(GameState.get_snapshot().upkeep_per_min), 20.0), "charges maintenues après demande de veille")
    GameState._apply_event_result({ "type": "burnout_end", "cell": cell })
    _expect(not buildings[0].active, "burnout ne réveille pas un bureau mis en veille")
    GameState._on_tick()
    _expect(is_equal_approx(float(GameState.get_snapshot().upkeep_per_min), 5.0), "charges réduites après expiration")
    _expect(GameState.set_building_active(cell, true), "réactivation possible après expiration")

    GameState.request_new_run(22)
    EventBus.placement_confirmed.emit(&"desk", Vector2i(0, 0))
    buildings = GameState.get_buildings()
    _expect(buildings.size() == 1, "bureau placé pour la fin normale")
    if buildings.is_empty():
        return
    cell = buildings[0].cell
    GameState._apply_event_result({ "type": "burnout_start", "cell": cell })
    GameState._apply_event_result({ "type": "burnout_end", "cell": cell })
    _expect(buildings[0].active, "burnout réveille le bureau intact")


func _test_event_data_copy() -> void:
    var data := GameState.get_event_data(&"data_leak")
    _expect(data != null, "event data présent")
    if data == null:
        return
    data.i18n_key = &"mutated"
    var fresh := GameState.get_event_data(&"data_leak")
    _expect(fresh != null and fresh.i18n_key != &"mutated", "event data renvoyé en copie")


func _test_gravity_floor() -> void:
    var harsh: EconomyProfile = PROFILE.duplicate()
    harsh.event_gravity = 4.0
    var manager := EventManager.new(harsh, EVENTS)
    manager.reset(1)
    _expect(is_equal_approx(manager._gravity_multiplier(0.5), 0.0), "gravité bornée à zéro")
    _expect(manager._gravity_multiplier(0.5) >= 0.0, "multiplicateur jamais négatif")
    _expect(is_equal_approx(manager._gravity_multiplier(2.0), 2.0), "bonus supérieur à 1 non réduit")


func _test_zero_duration_not_applied() -> void:
    var event := EventData.new()
    event.id = &"test_zero_duration"
    var effect := EventEffect.new()
    effect.kind = "production_multiplier"
    effect.value = 0.5
    effect.duration_s = 0.0
    event.effects.append(effect)
    var library := EventLibrary.new()
    library.events.append(event)

    var manager := EventManager.new(PROFILE, library)
    manager.reset(1)
    var results := manager.trigger(&"test_zero_duration", _context)
    _expect(not _applied(results), "effet de durée nulle signalé non appliqué")
    _expect(manager.modifiers.is_empty(), "aucun modificateur de durée nulle")


func _test_empty_library_reschedules() -> void:
    var manager := EventManager.new(PROFILE, EventLibrary.new())
    manager.reset(1)
    var results := manager.advance(1800, _context)
    _expect(results.is_empty(), "aucun event sans bibliothèque")
    _expect(manager.next_event_tick > manager.tick, "prochain event replanifié sans bibliothèque")
func _test_reset_start_tick() -> void:
    var manager := EventManager.new(PROFILE, EVENTS)
    manager.reset(7, 5000)
    _expect(manager.tick == 5000, "horloge des events restaurée à 5000")
    _expect(
        manager.next_event_tick == 5000 + EventManager.FIRST_EVENT_TICK,
        "prochain event planifié après 5000"
    )

    manager.reset(7)
    _expect(manager.tick == 0, "nouvelle partie repart de zéro")
    _expect(manager.next_event_tick == EventManager.FIRST_EVENT_TICK, "premier event à 1800")


func _new_manager(seed_value: int = 42) -> EventManager:
    var manager := EventManager.new(PROFILE, EVENTS)
    manager.reset(seed_value)
    return manager


func _first_choice(event_id: StringName) -> StringName:
    var data := EVENTS.get_by_id(event_id)
    if data == null or data.choices.is_empty():
        return &""
    return data.choices[0].id


func _filter(results: Array[Dictionary], type: String) -> Array[Dictionary]:
    var filtered: Array[Dictionary] = []
    for result in results:
        if String(result.get("type", "")) == type:
            filtered.append(result)
    return filtered


func _sum(results: Array[Dictionary], type: String) -> float:
    var total := 0.0
    for result in results:
        if String(result.get("type", "")) == type:
            total += float(result.get("value", 0.0))
    return total


func _on_triggered(event_id: StringName) -> void:
    _triggered += 1
    _triggered_ids.append(event_id)


func _on_resolved(_event_id: StringName, _choice_id: StringName, applied: bool) -> void:
    _resolved += 1


func _applied(results: Array[Dictionary]) -> bool:
    var resolved := _filter(results, "event_resolved")
    return not resolved.is_empty() and bool(resolved[0].get("applied", false))


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_events: %s" % label)

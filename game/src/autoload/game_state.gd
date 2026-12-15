extends Node
## Wrapper mince autour de SimState, ContractManager et EventManager.
##
## Écrit par R2, lu par R1 et R3 via EventBus. Le tick tourne à 10 Hz et
## avance 1, 2 ou 4 ticks par période selon la vitesse choisie.

const DEFAULT_CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BUILDINGS: BuildingLibrary = preload("res://data/buildings/building_library.tres")
const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const CONTRACTS: ContractLibrary = preload("res://data/contracts/contract_library.tres")
const EVENTS: EventLibrary = preload("res://data/events/event_library.tres")

## Politique de refus d'un handler gelé : `NONE` se tait, `PLACEMENT` et
## `UPGRADE` émettent la raison `locked`. Chaque site garde la politique qu'il
## avait avant la factorisation de `_guard_input`.
enum RejectSignal { NONE, PLACEMENT, UPGRADE }

var _sim := SimState.new()
var _timer: Timer
var _was_paused := false
var _loading := false
var _finish_signal_sent := false
var _free_mode := false
var _economy := Economy.new(PROFILE, BUILDINGS)
var _contracts := ContractManager.new(PROFILE, CONTRACTS)
var _events := EventManager.new(PROFILE, EVENTS)


func _ready() -> void:
    _sim.apply_config(DEFAULT_CONFIG)
    _reset_run_state(0)

    _timer = Timer.new()
    _timer.name = "TickTimer"
    _timer.wait_time = 1.0 / float(SimClock.TICKS_PER_SECOND)
    _timer.autostart = true
    _timer.timeout.connect(_on_tick)
    add_child(_timer)

    EventBus.speed_changed.connect(set_speed)
    EventBus.slop_meter_changed.connect(set_slop_meter)
    EventBus.new_run_requested.connect(request_new_run)
    EventBus.free_mode_requested.connect(enter_free_mode)
    EventBus.placement_confirmed.connect(_on_placement_confirmed)
    EventBus.building_upgrade_requested.connect(_on_building_upgrade_requested)
    EventBus.building_sleep_requested.connect(_on_building_sleep_requested)
    EventBus.contract_accepted.connect(_on_contract_accepted)
    EventBus.contract_declined.connect(_on_contract_declined)
    EventBus.contract_abandon_requested.connect(_on_contract_abandon_requested)
    EventBus.event_choice_made.connect(_on_event_choice_made)
    call_deferred("_emit_contract_offers")


func get_snapshot() -> Dictionary:
    return _sim.get_snapshot()


## Effets chiffres d'un reglage du Slop Meter, pour l'UI.
##
## Reprend les formules d'Economy avec les studios actifs et la penurie de
## compute du moment. Le prix relatif vaut 1,0 au reglage 50, la reference du
## GDD. Aucune formule n'est recopiee dans l'interface.
func get_meter_preview(meter: int) -> Dictionary:
    var snapshot := _sim.get_snapshot()
    var supply := float(snapshot.get("compute_per_min", 0.0))
    var need := float(snapshot.get("compute_consumed_per_min", 0.0))
    var ratio := _economy.compute_ratio(supply, need)
    var studios := 0
    for building in _sim.get_buildings():
        if building.id == &"studio" and building.active and not building.burnout:
            studios += 1

    var quality := _economy.quality(meter, studios, ratio)
    var reference := _economy.quality(50, studios, ratio)
    var price := _economy.price_per_unit(quality)
    var reference_price := maxf(0.001, _economy.price_per_unit(reference))
    return {
        "volume": _economy.volume_multiplier(meter),
        "quality": quality,
        "price": price,
        "price_ratio": price / reference_price,
        "reputation": _economy.reputation_drift_per_min(quality),
    }


func get_buildings() -> Array[BuildingInstance]:
    return _sim.get_buildings()


## Batiment posé sur une case, ou null. Lecture seule pour le rendu et l'UI.
func get_building_at(cell: Vector2i) -> BuildingInstance:
    return _sim.get_building_at(cell)


## Fiche chiffrée d'un batiment posé, pour l'inspecteur.
## Les nombres viennent de SimState et d'Economy, jamais de l'interface.
func get_building_detail(cell: Vector2i) -> Dictionary:
    var building := _sim.get_building_at(cell)
    if building == null:
        return {}
    var detail := _sim.describe_building(building, _economy)
    if detail.is_empty():
        return {}
    var data := BUILDINGS.get_by_id(building.id)
    detail["building_id"] = building.id
    detail["cell"] = building.cell
    detail["level"] = building.level
    detail["active"] = building.active
    detail["burnout"] = building.burnout
    detail["max_level"] = mini(data.max_level, _max_level_for_act())
    detail["unlocked_level"] = detail["level"] < int(detail["max_level"])
    detail["upgrade_allowed"] = detail["unlocked_level"] and _sim.cash >= float(detail["upgrade_cost"])
    return detail


## Coût réel de la prochaine copie, inflation comprise. Lecture seule pour R1 et R3.
func get_purchase_cost(building_id: StringName) -> int:
    var data := BUILDINGS.get_by_id(building_id)
    if data == null:
        return 0
    return _economy.purchase_cost(data, _sim.get_purchase_count(data.id))


func get_contract_offers() -> Array[Dictionary]:
    var copy: Array[Dictionary] = []
    for offer in _contracts.offers:
        copy.append(offer.duplicate(true))
    return copy


func get_active_contract() -> Dictionary:
    var copy := _contracts.active.duplicate(true)
    if not copy.is_empty():
        copy["remaining_ticks"] = maxi(0, int(copy.deadline_tick) - _contracts.tick)
    return copy


func get_active_event() -> Dictionary:
    return _events.get_active_event()


func get_event_data(event_id: StringName) -> EventData:
    var data := EVENTS.get_by_id(event_id)
    if data == null:
        return null
    return data.duplicate(true)


## Vrai si la run est terminée, par victoire ou par défaite.
func is_run_over() -> bool:
    return _sim.finished or _sim.victory


## Passe en mode libre après une victoire, sur action explicite du joueur.
##
## Refuse si la run n'est pas gagnée, si elle est perdue ou si le mode libre
## est déjà actif. Le gel de fin de run reste visible pour l'UI via `is_run_over`.
func enter_free_mode() -> bool:
    if _free_mode or _sim.finished or not _sim.victory:
        return false
    _free_mode = true
    _was_paused = is_zero_approx(_sim.speed)
    EventBus.free_mode_started.emit()
    return true


func get_full_save_data() -> Dictionary:
    return {
        "state": _sim.to_save_data(),
        "buildings": _sim.buildings_to_save_data(),
        "contracts": _contracts.to_save_data(),
        "events": _events.to_save_data(),
    }


func load_full_save_data(data: Dictionary) -> bool:
    if typeof(data.get("state")) != TYPE_DICTIONARY:
        return false
    var buildings_value = data.get("buildings", {})
    var contracts_value = data.get("contracts", {})
    var events_value = data.get("events", {})
    if (
        typeof(buildings_value) != TYPE_DICTIONARY
        or typeof(contracts_value) != TYPE_DICTIONARY
        or typeof(events_value) != TYPE_DICTIONARY
    ):
        return false

    var sim_probe := SimState.new()
    sim_probe.apply_config(DEFAULT_CONFIG)
    if not sim_probe.from_save_data(data.state):
        return false
    if not sim_probe.load_buildings_from_save_data(buildings_value):
        return false
    for building in sim_probe.get_buildings():
        if BUILDINGS.get_by_id(building.id) == null:
            return false
        if (
            building.cell.x < 0
            or building.cell.y < 0
            or building.cell.x + building.footprint.x > PROFILE.map_size.x
            or building.cell.y + building.footprint.y > PROFILE.map_size.y
        ):
            return false

    var contracts_probe := ContractManager.new(PROFILE, CONTRACTS)
    if not contracts_probe.from_save_data(contracts_value):
        return false
    var events_probe := EventManager.new(PROFILE, EVENTS)
    if not events_probe.from_save_data(events_value):
        return false

    if not _sim.from_save_data(data.state):
        return false
    if not _sim.load_buildings_from_save_data(buildings_value):
        return false
    if contracts_value.is_empty():
        _contracts.reset(_sim.act, _sim.reputation, _sim.hype, _sim.tick)
    elif not _contracts.from_save_data(contracts_value):
        return false
    if events_value.is_empty():
        _events.reset(_sim.run_seed, _sim.tick)
    elif not _events.from_save_data(events_value):
        return false

    _finish_signal_sent = _sim.finished or _sim.victory
    _was_paused = is_zero_approx(_sim.speed)
    EventBus.run_started.emit(_sim.run_seed)
    _loading = true
    EventBus.speed_changed.emit(_sim.speed)
    EventBus.slop_meter_changed.emit(_sim.slop_meter)
    _loading = false
    EventBus.resources_changed.emit(_sim.get_snapshot())
    _emit_contract_offers()
    return true


func get_save_data() -> Dictionary:
    return _sim.to_save_data()


func load_save_data(data: Dictionary) -> bool:
    if not _sim.from_save_data(data):
        return false

    if _events.is_waiting():
        push_warning("GameState: event actif perdu au chargement, la sauvegarde v1 ne le contient pas.")
    _reset_run_state(_sim.tick)
    EventBus.run_started.emit(_sim.run_seed)
    # Les setters sont muets pendant le chargement : une seule émission finale.
    _loading = true
    EventBus.speed_changed.emit(_sim.speed)
    EventBus.slop_meter_changed.emit(_sim.slop_meter)
    _loading = false
    EventBus.resources_changed.emit(_sim.get_snapshot())
    _emit_contract_offers()
    return true


func set_speed(value: float) -> void:
    if not _is_allowed_speed(value):
        push_warning("GameState: vitesse invalide %s, ignorée." % value)
        return

    _sim.speed = value
    _was_paused = is_zero_approx(value)
    _emit_resources_changed()


func set_slop_meter(value: int) -> void:
    if _guard_input():
        return
    _sim.slop_meter = clampi(value, 0, 100)
    _emit_resources_changed()


func _on_building_sleep_requested(_building_id: StringName, cell: Vector2i, sleep: bool) -> void:
    if is_run_over():
        return
    set_building_active(cell, not sleep)


func set_building_active(cell: Vector2i, active: bool) -> bool:
    if _guard_input():
        return false
    if not _sim.set_building_active(cell, active):
        return false
    EventBus.resources_changed.emit(_sim.get_snapshot())
    return true


func request_new_run(seed_value: int) -> void:
    _sim.apply_config(DEFAULT_CONFIG)
    _sim.run_seed = seed_value
    _reset_run_state(0)

    EventBus.speed_changed.emit(_sim.speed)
    EventBus.slop_meter_changed.emit(_sim.slop_meter)
    EventBus.new_run_started.emit(seed_value)
    EventBus.run_started.emit(seed_value)
    EventBus.resources_changed.emit(_sim.get_snapshot())
    _emit_contract_offers()


func _on_placement_confirmed(building_id: StringName, cell: Vector2i) -> void:
    if _guard_input(RejectSignal.PLACEMENT):
        return

    var data := BUILDINGS.get_by_id(building_id)
    if data == null:
        push_error("GameState: bâtiment inconnu %s" % building_id)
        EventBus.placement_rejected.emit(&"locked")
        return

    var footprint := data.footprint
    if (
        cell.x < 0
        or cell.y < 0
        or cell.x + footprint.x > PROFILE.map_size.x
        or cell.y + footprint.y > PROFILE.map_size.y
    ):
        EventBus.placement_rejected.emit(&"out_of_bounds")
        return
    if not _sim.is_area_free(cell, footprint):
        EventBus.placement_rejected.emit(&"occupied")
        return
    if _sim.act < data.unlock_act:
        EventBus.placement_rejected.emit(&"act_locked")
        return
    if _sim.get_buildings().size() >= _building_cap():
        EventBus.placement_rejected.emit(&"locked")
        return
    if data.is_unique and _sim.has_building(data.id):
        EventBus.placement_rejected.emit(&"locked")
        return
    if data.unlock_reputation > 0.0 and _sim.reputation < data.unlock_reputation:
        EventBus.placement_rejected.emit(&"locked")
        return
    if data.unlock_revenue > 0.0 and _sim.commercial_revenue < data.unlock_revenue:
        EventBus.placement_rejected.emit(&"locked")
        return

    var cost := _economy.purchase_cost(data, _sim.get_purchase_count(data.id))
    if _sim.cash < float(cost):
        EventBus.placement_rejected.emit(&"not_enough_cash")
        return

    _sim.cash -= float(cost)
    _sim.add_building(data.id, cell, footprint)
    _sim.increment_purchase_count(data.id)
    EventBus.building_placed.emit(data.id, cell, 1)
    EventBus.resources_changed.emit(_sim.get_snapshot())


func _on_building_upgrade_requested(building_id: StringName, cell: Vector2i) -> void:
    if _guard_input(RejectSignal.UPGRADE):
        return

    var building := _sim.get_building_at(cell)
    if building == null or building.id != building_id:
        EventBus.upgrade_rejected.emit(&"locked")
        return

    var data := BUILDINGS.get_by_id(building_id)
    if data == null:
        EventBus.upgrade_rejected.emit(&"locked")
        return

    var max_level := mini(data.max_level, _max_level_for_act())
    if building.level >= max_level:
        EventBus.upgrade_rejected.emit(&"max_level")
        return

    var cost := _economy.upgrade_cost(data, building.level)
    if _sim.cash < float(cost):
        EventBus.upgrade_rejected.emit(&"not_enough_cash")
        return

    if not _sim.upgrade_building(cell, max_level):
        EventBus.upgrade_rejected.emit(&"locked")
        return

    _sim.cash -= float(cost)
    EventBus.building_upgraded.emit(building.id, building.cell, building.level)
    EventBus.resources_changed.emit(_sim.get_snapshot())


func _on_tick() -> void:
    if _guard_input() or _events.is_waiting():
        return

    var ticks := int(_sim.speed)
    if ticks <= 0:
        if not _was_paused:
            _was_paused = true
            EventBus.resources_changed.emit(_sim.get_snapshot())
        return

    _was_paused = false
    for i in range(ticks):
        _sim.advance_tick(_economy, _events.get_modifiers())
        var results := _contracts.advance(
            1,
            _sim.act,
            _sim.reputation,
            _sim.hype,
            _sim.sold_per_min * SimClock.minutes_for_ticks(1),
            _sim.quality
        )
        var active_ended := not results.is_empty()
        for result in results:
            _apply_contract_result(result)
        if active_ended:
            _contracts.refresh_offers(_sim.act, _sim.reputation, _sim.hype)
            _emit_contract_offers()
        elif _contracts.tick % ContractManager.REFRESH_TICKS == 0:
            _emit_contract_offers()

        var event_results := _events.advance(1, _event_context())
        for event_result in event_results:
            _apply_event_result(event_result)
        if _events.is_waiting():
            break
        if _sim.finished or (_sim.victory and not _finish_signal_sent):
            break

    if not _finish_signal_sent:
        if _sim.victory:
            _finish_signal_sent = true
            EventBus.run_finished.emit(true, _run_stats())
        elif _sim.finished:
            _finish_signal_sent = true
            EventBus.run_finished.emit(false, _run_stats())

    EventBus.tick_advanced.emit(_sim.tick)
    EventBus.resources_changed.emit(_sim.get_snapshot())


func _on_event_choice_made(event_id: StringName, choice_id: StringName) -> void:
    if _guard_input():
        return
    var results := _events.choose(event_id, choice_id, _event_context())
    for result in results:
        _apply_event_result(result)
    EventBus.resources_changed.emit(_sim.get_snapshot())


func _apply_event_result(result: Dictionary) -> void:
    match String(result.get("type", "")):
        "event_triggered":
            EventBus.event_triggered.emit(result.event_id)
        "event_resolved":
            EventBus.event_resolved.emit(result.event_id, result.choice_id, bool(result.get("applied", false)))
        "hype":
            _sim.hype = clampf(_sim.hype + float(result.value), 0.0, 100.0)
        "reputation":
            _sim.reputation = clampf(_sim.reputation + float(result.value), 0.0, 100.0)
        "cash":
            _sim.cash += float(result.value)
        "burnout_start":
            _sim.start_burnout(result.cell)
        "burnout_end":
            _sim.end_burnout(result.cell)


func _event_context() -> Dictionary:
    var desks: Array[Vector2i] = []
    for building in _sim.get_buildings():
        if building.active and building.id == &"desk":
            desks.append(building.cell)
    return {
        "act": _sim.act,
        "reputation": _sim.reputation,
        "hype": _sim.hype,
        "commercial_revenue_60s": _sim.commercial_revenue_60s,
        "has_pr2": _sim.has_building_at_level(&"pr", 2),
        "active_desks": desks,
    }


func _on_contract_accepted(contract_id: StringName) -> void:
    if _guard_input():
        return
    var index := _contracts.offer_index(contract_id)
    if index < 0:
        push_warning("GameState: contrat inconnu %s" % contract_id)
        return
    var result := _contracts.accept(index, _sim.act, _sim.reputation, _sim.hype)
    if not result.ok:
        push_warning("GameState: contrat refusé %s (%s)" % [contract_id, result.reason])
    EventBus.resources_changed.emit(_sim.get_snapshot())


func _on_contract_declined(contract_id: StringName) -> void:
    if _guard_input():
        return
    var index := _contracts.offer_index(contract_id)
    if index < 0:
        push_warning("GameState: contrat inconnu %s" % contract_id)
        return
    _contracts.decline(index)
    EventBus.resources_changed.emit(_sim.get_snapshot())


func _on_contract_abandon_requested(contract_id: StringName) -> void:
    if _guard_input():
        return
    if _contracts.active.is_empty() or _contracts.active.contract_id != contract_id:
        push_warning("GameState: abandon sans contrat actif correspondant.")
        return
    var response := _contracts.abandon()
    if not response.ok:
        return
    _apply_contract_result(response.result)
    _contracts.refresh_offers(_sim.act, _sim.reputation, _sim.hype)
    _emit_contract_offers()
    EventBus.resources_changed.emit(_sim.get_snapshot())


func _apply_contract_result(result: Dictionary) -> void:
    _sim.cash += float(result.get("cash_prime", 0.0))
    _sim.hype = clampf(_sim.hype + float(result.get("hype_delta", 0.0)), 0.0, 100.0)
    _sim.reputation = clampf(_sim.reputation + float(result.get("reputation_delta", 0.0)), 0.0, 100.0)
    EventBus.contract_completed.emit(result.contract_id, bool(result.success))


func _emit_contract_offers() -> void:
    for offer in _contracts.offers:
        EventBus.contract_offered.emit(offer.contract_id)


## Séquence unique de départ d'une run : démarrage, chargement et nouvelle run
## passent par ici. `start_tick` vaut le tick sauvegardé au chargement et 0 quand
## la run repart de zéro.
func _reset_run_state(start_tick: int) -> void:
    _finish_signal_sent = false
    _free_mode = false
    _contracts.reset(_sim.act, _sim.reputation, _sim.hype, start_tick)
    _events.reset(_sim.run_seed, start_tick)
    _was_paused = is_zero_approx(_sim.speed)


func _run_stats() -> Dictionary:
    return {
        "seed": _sim.run_seed,
        "act": _sim.act,
        "cash": _sim.cash,
        "commercial_revenue": _sim.commercial_revenue,
        "reputation": _sim.reputation,
        "slopshare": _sim.slopshare,
        "run_time_s": _sim.run_time_s,
        "buildings": _sim.get_buildings().size(),
        "agents": _sim.count_buildings(&"desk"),
        "victory": _sim.victory,
        "loss_reason": _sim.loss_reason,
    }


func _act_index() -> int:
    ## Borne l'index d'acte au profil. Un acte hors profil ne doit pas planter.
    var last := mini(PROFILE.building_caps.size(), PROFILE.max_levels.size()) - 1
    return clampi(_sim.act - 1, 0, last)


func _building_cap() -> int:
    return PROFILE.building_caps[_act_index()]


func _max_level_for_act() -> int:
    return PROFILE.max_levels[_act_index()]


## Vrai quand les entrées joueur et le tick sont gelés. Le mode libre lève ce gel
## sans lever `is_run_over`, qui reste le signal de fin de run pour l'UI.
func _is_input_blocked() -> bool:
    return is_run_over() and not _free_mode


## Garde unique des entrées gelées : renvoie vrai quand le handler doit
## s'arrêter, et émet le signal de refus demandé le cas échéant.
func _guard_input(rejection: int = RejectSignal.NONE) -> bool:
    if not _is_input_blocked():
        return false
    match rejection:
        RejectSignal.PLACEMENT:
            EventBus.placement_rejected.emit(&"locked")
        RejectSignal.UPGRADE:
            EventBus.upgrade_rejected.emit(&"locked")
    return true


func _is_allowed_speed(value: float) -> bool:
    return SimState.is_allowed_speed(value)


## N'émet pas pendant un chargement : `load_save_data` garde une émission finale.
func _emit_resources_changed() -> void:
    if _loading:
        return
    EventBus.resources_changed.emit(_sim.get_snapshot())

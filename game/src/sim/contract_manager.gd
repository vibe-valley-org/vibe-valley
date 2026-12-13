class_name ContractManager
extends RefCounted
## Cycle de vie des contrats du profil A.
##
## Aucun noeud Godot et aucun signal. `advance()` renvoie les résultats à
## appliquer par la simulation. Appeler `reset()` avant la première utilisation.

const TICKS_PER_MINUTE := SimState.TICKS_PER_SECOND * 60
const WINDOW_TICKS := TICKS_PER_MINUTE
const REFRESH_TICKS := 1200
const MIN_REFERENCE_RATE := 60.0
const MAX_REFERENCE_RATE := 10000.0
const QUOTA_EPSILON := 1e-8

var profile: EconomyProfile
var library: ContractLibrary
var tick: int = 0
var offers: Array[Dictionary] = []
var active: Dictionary = {}
var recent_sales: Array[float] = []


func _init(economy_profile: EconomyProfile, contract_library: ContractLibrary) -> void:
    profile = economy_profile
    library = contract_library


func reset(act: int = 1, reputation: float = 60.0, hype: float = 0.0, start_tick: int = 0) -> void:
    tick = maxi(0, start_tick)
    offers.clear()
    active.clear()
    recent_sales.clear()
    refresh_offers(act, reputation, hype)


func to_save_data() -> Dictionary:
    var offer_list: Array[Dictionary] = []
    for offer in offers:
        offer_list.append({
            "contract_id": String(offer.contract_id),
            "quota": float(offer.quota),
            "prime": float(offer.prime),
            "locked": bool(offer.locked),
            "reason": String(offer.reason),
        })

    var active_data := {}
    if not active.is_empty():
        active_data = {
            "contract_id": String(active.contract_id),
            "quota": float(active.quota),
            "prime": float(active.prime),
            "progress": float(active.progress),
            "deadline_tick": int(active.deadline_tick),
            "quality_min": float(active.quality_min),
        }

    return {
        "tick": tick,
        "offers": offer_list,
        "active": active_data,
        "recent_sales": recent_sales.duplicate(),
    }


func from_save_data(data: Dictionary) -> bool:
    if data.is_empty():
        tick = 0
        offers.clear()
        active.clear()
        recent_sales.clear()
        return true
    if not _is_int_value(data.get("tick")) or int(data.tick) < 0:
        return false
    if typeof(data.get("offers")) != TYPE_ARRAY or typeof(data.get("recent_sales")) != TYPE_ARRAY:
        return false

    var loaded_offers: Array[Dictionary] = []
    for entry in data.offers:
        if typeof(entry) != TYPE_DICTIONARY:
            return false
        var contract_id := StringName(str(entry.get("contract_id", "")))
        var contract_data := library.get_by_id(contract_id)
        if contract_data == null:
            return false
        if not _is_finite_number(entry.get("quota")) or not _is_finite_number(entry.get("prime")):
            return false
        var quota := float(entry.quota)
        var prime := float(entry.prime)
        var locked = entry.get("locked", false)
        if quota < 0.0 or prime < 0.0 or typeof(locked) != TYPE_BOOL:
            return false
        loaded_offers.append({
            "contract_id": contract_data.id,
            "data": contract_data,
            "quota": quota,
            "prime": prime,
            "locked": locked,
            "reason": StringName(str(entry.get("reason", ""))),
        })

    var loaded_active := {}
    var active_value = data.get("active", {})
    if typeof(active_value) != TYPE_DICTIONARY:
        return false
    if not active_value.is_empty():
        var contract_id := StringName(str(active_value.get("contract_id", "")))
        var contract_data := library.get_by_id(contract_id)
        if contract_data == null:
            return false
        for key in ["quota", "prime", "progress", "quality_min"]:
            if not _is_finite_number(active_value.get(key)):
                return false
        if not _is_int_value(active_value.get("deadline_tick")):
            return false
        var quota := float(active_value.quota)
        var prime := float(active_value.prime)
        var progress := float(active_value.progress)
        var deadline_tick := int(active_value.deadline_tick)
        var quality_min := float(active_value.quality_min)
        if (
            quota < 0.0
            or prime < 0.0
            or progress < 0.0
            or deadline_tick < 0
            or quality_min < 0.0
            or quality_min > 100.0
        ):
            return false
        loaded_active = {
            "contract_id": contract_data.id,
            "data": contract_data,
            "quota": quota,
            "prime": prime,
            "progress": progress,
            "deadline_tick": deadline_tick,
            "quality_min": quality_min,
        }

    if loaded_offers.size() > 3:
        return false

    var loaded_sales: Array[float] = []
    for value in data.recent_sales:
        if not _is_finite_number(value) or float(value) < 0.0:
            return false
        loaded_sales.append(float(value))
    if loaded_sales.size() > WINDOW_TICKS:
        return false

    tick = int(data.tick)
    offers = loaded_offers
    active = loaded_active
    recent_sales = loaded_sales
    return true


func reference_rate() -> float:
    if recent_sales.is_empty():
        return MIN_REFERENCE_RATE
    var units := 0.0
    for value in recent_sales:
        units += value
    var minutes := float(recent_sales.size()) / float(TICKS_PER_MINUTE)
    if minutes <= 0.0:
        return MIN_REFERENCE_RATE
    return clampf(units / minutes, MIN_REFERENCE_RATE, MAX_REFERENCE_RATE)


func refresh_offers(act: int, reputation: float, hype: float) -> void:
    var rate := reference_rate()
    offers.clear()
    for slot in [0, 1, 2]:
        var offer := _select_offer(slot, rate, act, reputation, hype)
        if offer.is_empty():
            continue
        offers.append(offer)


func _select_offer(slot: int, rate: float, act: int, reputation: float, hype: float) -> Dictionary:
    ## `assert` est inopérant en release : un slot sans candidat est ignoré.
    var candidates := library.get_by_slot(slot)
    if candidates.is_empty():
        push_error("Aucun contrat pour le slot %d" % slot)
        return {}

    var data: ContractData = candidates[candidates.size() - 1]
    for candidate in candidates:
        if candidate.is_available(act, reputation, hype):
            data = candidate
            break
    return _make_offer(data, rate, act, reputation, hype)


func accept(index: int, act: int, reputation: float, hype: float) -> Dictionary:
    if not active.is_empty():
        return { "ok": false, "reason": &"active_contract" }
    if index < 0 or index >= offers.size():
        return { "ok": false, "reason": &"invalid_offer" }

    var offer := offers[index]
    var data: ContractData = offer.data
    # Le locked du dernier refresh peut être périmé : on recalcule les conditions.
    if not data.is_available(act, reputation, hype):
        return { "ok": false, "reason": data.locked_reason(act, reputation, hype) }

    active = {
        "contract_id": data.id,
        "data": data,
        "quota": offer.quota,
        "prime": offer.prime,
        "progress": 0.0,
        "deadline_tick": tick + int(data.duration_s * SimState.TICKS_PER_SECOND),
        "quality_min": data.min_quality,
    }
    offers.remove_at(index)
    _lock_offers(&"already_active")
    return { "ok": true, "contract_id": data.id }


func decline(index: int) -> Dictionary:
    if index < 0 or index >= offers.size():
        return { "ok": false, "reason": &"invalid_offer" }

    var contract_id: StringName = offers[index].contract_id
    offers.remove_at(index)
    return { "ok": true, "contract_id": contract_id }


func offer_index(contract_id: StringName) -> int:
    for i in range(offers.size()):
        if offers[i].contract_id == contract_id:
            return i
    return -1


func abandon() -> Dictionary:
    if active.is_empty():
        return { "ok": false, "reason": &"no_active_contract" }

    var data: ContractData = active.data
    var result := {
        "type": &"contract_completed",
        "contract_id": active.contract_id,
        "success": false,
        "cash_prime": 0.0,
        "hype_delta": 0.0,
        "reputation_delta": -data.reputation_failure,
        "abandoned": true,
    }
    active.clear()
    return { "ok": true, "result": result }


func advance(delta_tick: int, act: int, reputation: float, hype: float, sold_units: float, quality: float) -> Array[Dictionary]:
    var results: Array[Dictionary] = []
    if delta_tick <= 0:
        return results

    var units_per_tick := sold_units / float(delta_tick)
    for i in range(delta_tick):
        tick += 1
        _record_sale(units_per_tick)

        if not active.is_empty():
            _advance_active(quality, units_per_tick, results)

        if tick % REFRESH_TICKS == 0:
            refresh_offers(act, reputation, hype)

    return results


func _record_sale(units: float) -> void:
    recent_sales.append(units)
    while recent_sales.size() > WINDOW_TICKS:
        recent_sales.pop_front()


func _advance_active(quality: float, units: float, results: Array[Dictionary]) -> void:
    if quality >= float(active.quality_min):
        active.progress = float(active.progress) + units

    if float(active.progress) + QUOTA_EPSILON >= float(active.quota):
        var data: ContractData = active.data
        results.append({
            "type": &"contract_completed",
            "contract_id": active.contract_id,
            "success": true,
            "cash_prime": active.prime,
            "hype_delta": data.hype_reward,
            "reputation_delta": data.reputation_success,
        })
        active.clear()
    elif tick >= int(active.deadline_tick):
        var data: ContractData = active.data
        results.append({
            "type": &"contract_completed",
            "contract_id": active.contract_id,
            "success": false,
            "cash_prime": 0.0,
            "hype_delta": 0.0,
            "reputation_delta": -data.reputation_failure,
        })
        active.clear()


func _is_int_value(value) -> bool:
    if typeof(value) == TYPE_INT:
        return true
    if typeof(value) != TYPE_FLOAT:
        return false
    var number := float(value)
    return not is_nan(number) and not is_inf(number) and is_equal_approx(number, round(number))


func _is_finite_number(value) -> bool:
    if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
        return false
    var number := float(value)
    return not is_nan(number) and not is_inf(number)


func _make_offer(data: ContractData, rate: float, act: int, reputation: float, hype: float) -> Dictionary:
    assert(data != null, "ContractData introuvable dans la bibliothèque.")
    var quota := int(ceil(rate * (data.duration_s / 60.0) * data.fraction))
    var prime := _round10(quota * profile.price_base * data.bonus_rate)
    var locked := not data.is_available(act, reputation, hype)
    var reason := data.locked_reason(act, reputation, hype)

    if not active.is_empty():
        locked = true
        reason = &"already_active"

    return {
        "contract_id": data.id,
        "data": data,
        "quota": quota,
        "prime": prime,
        "locked": locked,
        "reason": reason,
    }


func _lock_offers(reason: StringName) -> void:
    for offer in offers:
        offer["locked"] = true
        offer["reason"] = reason


func _round10(value: float) -> int:
    return int(ceil((value - 0.00000001) / 10.0) * 10.0)

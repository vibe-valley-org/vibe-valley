class_name EventManager
extends RefCounted
## Cadence et effets des events du profil A.
##
## Aucun noeud Godot. `advance()` et `choose()` renvoient les résultats à
## appliquer par la simulation. Appeler `reset()` avant la première utilisation.
## Les events à choix ne sont tirés que si `profile.choice_events_enabled` est vrai.

const FIRST_EVENT_TICK := 1800
const MIN_INTERVAL_TICKS := 1200
const MAX_INTERVAL_TICKS := 1800
const FINE_BASE := 0.25
const FINE_MIN := 100.0
const FINE_MAX := 5000.0

var profile: EconomyProfile
var library: EventLibrary
var tick: int = 0
var next_event_tick: int = FIRST_EVENT_TICK
var active_event: Dictionary = {}
var last_event_id: StringName = &""
var waiting_for_choice: bool = false
var choice_events_enabled: bool = false
var modifiers: Array[Dictionary] = []
var burnouts: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _init(economy_profile: EconomyProfile, event_library: EventLibrary) -> void:
    profile = economy_profile
    library = event_library
    choice_events_enabled = profile.choice_events_enabled


func reset(seed_value: int, start_tick: int = 0) -> void:
    tick = maxi(0, start_tick)
    next_event_tick = tick + FIRST_EVENT_TICK
    active_event.clear()
    last_event_id = &""
    waiting_for_choice = false
    choice_events_enabled = profile.choice_events_enabled
    modifiers.clear()
    burnouts.clear()
    _rng.seed = seed_value


func is_waiting() -> bool:
    return waiting_for_choice


func get_modifiers() -> Dictionary:
    var result := {
        "production": 1.0,
        "compute": 1.0,
        "demand": 1.0,
        "quality": 0.0,
    }
    for modifier in modifiers:
        if tick >= int(modifier.until_tick):
            continue
        match String(modifier.kind):
            "production":
                result.production *= float(modifier.value)
            "compute":
                result.compute *= float(modifier.value)
            "demand":
                result.demand *= float(modifier.value)
            "quality":
                result.quality += float(modifier.value)
    return result


func get_active_event() -> Dictionary:
    var copy := active_event.duplicate(true)
    if not copy.is_empty():
        var data: EventData = copy.data
        if data != null:
            copy["data"] = data.duplicate(true)
    return copy


func to_save_data() -> Dictionary:
    var active_data := {}
    if not active_event.is_empty():
        active_data = {
            "event_id": String(active_event.event_id),
            "started_tick": int(active_event.started_tick),
        }

    var modifier_data: Array[Dictionary] = []
    for modifier in modifiers:
        modifier_data.append({
            "kind": String(modifier.kind),
            "value": float(modifier.value),
            "until_tick": int(modifier.until_tick),
        })

    var burnout_data: Array[Dictionary] = []
    for entry in burnouts:
        burnout_data.append({
            "cell": { "x": entry.cell.x, "y": entry.cell.y },
            "until_tick": int(entry.until_tick),
        })

    return {
        "tick": tick,
        "next_event_tick": next_event_tick,
        "last_event_id": String(last_event_id),
        "active_event": active_data,
        "waiting_for_choice": waiting_for_choice,
        "choice_events_enabled": choice_events_enabled,
        "modifiers": modifier_data,
        "burnouts": burnout_data,
        "rng_state": _rng.state,
    }


func from_save_data(data: Dictionary) -> bool:
    if data.is_empty():
        tick = 0
        next_event_tick = FIRST_EVENT_TICK
        active_event.clear()
        last_event_id = &""
        waiting_for_choice = false
        modifiers.clear()
        burnouts.clear()
        return true
    if not _is_int_value(data.get("tick")) or int(data.tick) < 0:
        return false
    if not _is_int_value(data.get("next_event_tick")) or int(data.next_event_tick) < 0:
        return false
    var waiting = data.get("waiting_for_choice", false)
    if typeof(waiting) != TYPE_BOOL:
        return false

    var active_value = data.get("active_event", {})
    if typeof(active_value) != TYPE_DICTIONARY:
        return false
    var loaded_active := {}
    if not active_value.is_empty():
        var event_id := StringName(str(active_value.get("event_id", "")))
        var event_data := library.get_by_id(event_id)
        if event_data == null or not _is_int_value(active_value.get("started_tick")):
            return false
        if waiting and not event_data.has_choices():
            return false
        var started_tick := int(active_value.started_tick)
        if started_tick < 0 or started_tick > int(data.tick):
            return false
        loaded_active = {
            "event_id": event_data.id,
            "data": event_data,
            "started_tick": started_tick,
        }
    var has_active := not loaded_active.is_empty()
    if waiting != has_active:
        return false

    if typeof(data.get("modifiers", [])) != TYPE_ARRAY:
        return false
    var loaded_modifiers: Array[Dictionary] = []
    for entry in data.get("modifiers", []):
        if typeof(entry) != TYPE_DICTIONARY:
            return false
        var kind := String(entry.get("kind", ""))
        if kind not in ["production", "compute", "demand", "quality"]:
            return false
        if not _is_finite_number(entry.get("value")) or not _is_int_value(entry.get("until_tick")):
            return false
        if int(entry.until_tick) < 0:
            return false
        loaded_modifiers.append({
            "kind": kind,
            "value": float(entry.value),
            "until_tick": int(entry.until_tick),
        })

    if typeof(data.get("burnouts", [])) != TYPE_ARRAY:
        return false
    var loaded_burnouts: Array[Dictionary] = []
    for entry in data.get("burnouts", []):
        if typeof(entry) != TYPE_DICTIONARY or not _is_int_value(entry.get("until_tick")):
            return false
        var cell := _vector_from_dict(entry.get("cell"))
        if cell.x < 0 or cell.y < 0 or int(entry.until_tick) < 0:
            return false
        loaded_burnouts.append({ "cell": cell, "until_tick": int(entry.until_tick) })

    var enabled = data.get("choice_events_enabled", false)
    if typeof(enabled) != TYPE_BOOL:
        return false
    var rng_state = data.get("rng_state", null)
    if rng_state != null and not _is_int_value(rng_state):
        return false

    tick = int(data.tick)
    next_event_tick = int(data.next_event_tick)
    last_event_id = StringName(str(data.get("last_event_id", "")))
    active_event = loaded_active
    waiting_for_choice = waiting
    choice_events_enabled = enabled
    modifiers = loaded_modifiers
    burnouts = loaded_burnouts
    if rng_state != null:
        _rng.state = int(rng_state)
    return true


## `context` est un instantané pris avant la boucle. Pour des effets instantanés
## exacts (amendes, bureaux actifs), avancer d'un tick à la fois.
func advance(delta_tick: int, context: Dictionary) -> Array[Dictionary]:
    var results: Array[Dictionary] = []
    if delta_tick <= 0:
        return results
    for i in range(delta_tick):
        if waiting_for_choice:
            break
        tick += 1
        _expire_modifiers()
        _expire_burnout(results)
        if tick >= next_event_tick:
            results.append_array(_trigger_tick(context))
    return results


func trigger(event_id: StringName, context: Dictionary) -> Array[Dictionary]:
    var data := library.get_by_id(event_id)
    if data == null:
        return []

    last_event_id = data.id
    next_event_tick = tick + _rng.randi_range(MIN_INTERVAL_TICKS, MAX_INTERVAL_TICKS)
    active_event = {
        "event_id": data.id,
        "data": data,
        "started_tick": tick,
    }

    var results: Array[Dictionary] = [{ "type": "event_triggered", "event_id": data.id }]
    if data.has_choices():
        waiting_for_choice = true
        return results

    var applied_effects := _apply_effects(data.effects, context)
    results.append_array(applied_effects.results)
    results.append({
        "type": "event_resolved",
        "event_id": data.id,
        "choice_id": &"auto",
        "applied": applied_effects.applied,
    })
    active_event.clear()
    return results


func choose(event_id: StringName, choice_id: StringName, context: Dictionary) -> Array[Dictionary]:
    var results: Array[Dictionary] = []
    if active_event.is_empty() or StringName(active_event.event_id) != event_id:
        return results
    var data: EventData = active_event.data
    var choice := _find_choice(data, choice_id)
    if choice == null:
        return results

    var applied_effects := _apply_effects(choice.effects, context)
    results.append_array(applied_effects.results)
    results.append({
        "type": "event_resolved",
        "event_id": event_id,
        "choice_id": choice_id,
        "applied": applied_effects.applied,
    })
    active_event.clear()
    waiting_for_choice = false
    return results


func _trigger_tick(context: Dictionary) -> Array[Dictionary]:
    var data := _pick_event()
    if data == null:
        # Bibliothèque vide ou entièrement filtrée : replanifier pour ne pas
        # rescanner la bibliothèque à chaque tick.
        next_event_tick = tick + _rng.randi_range(MIN_INTERVAL_TICKS, MAX_INTERVAL_TICKS)
        return []
    return trigger(data.id, context)


func _pick_event() -> EventData:
    var candidates: Array[EventData] = []
    for event in library.events:
        if event.id == last_event_id:
            continue
        if event.has_choices() and not choice_events_enabled:
            continue
        candidates.append(event)
    if candidates.is_empty():
        return null
    return candidates[_rng.randi_range(0, candidates.size() - 1)]


func _find_choice(data: EventData, choice_id: StringName) -> EventChoice:
    for choice in data.choices:
        if choice.id == choice_id:
            return choice
    return null


func _apply_effects(effects: Array[EventEffect], context: Dictionary) -> Dictionary:
    var results: Array[Dictionary] = []
    var applied := false
    for effect in effects:
        if not _condition_met(effect, context):
            continue
        var effect_applied := true
        match effect.kind:
            "production_multiplier":
                effect_applied = _add_modifier("production", _gravity_multiplier(effect.value), effect.duration_s)
            "compute_multiplier":
                effect_applied = _add_modifier("compute", _gravity_multiplier(effect.value), effect.duration_s)
            "demand_multiplier":
                effect_applied = _add_modifier("demand", _gravity_multiplier(effect.value), effect.duration_s)
            "quality_bonus":
                effect_applied = _add_modifier("quality", effect.value, effect.duration_s)
            "hype":
                results.append({ "type": "hype", "value": effect.value })
            "reputation":
                results.append({ "type": "reputation", "value": effect.value })
            "fine":
                results.append({ "type": "cash", "value": -float(_fine_amount(context)) })
            "subsidy":
                results.append({ "type": "cash", "value": effect.value * float(context.get("act", 1)) })
            "burnout":
                var cell := _pick_active_desk(context)
                if cell.x < 0:
                    effect_applied = false
                else:
                    burnouts.append({
                        "cell": cell,
                        "until_tick": tick + int(effect.duration_s * SimState.TICKS_PER_SECOND),
                    })
                    results.append({ "type": "burnout_start", "cell": cell })
            _:
                effect_applied = false
        if effect_applied:
            applied = true
    return { "results": results, "applied": applied }


func _condition_met(effect: EventEffect, context: Dictionary) -> bool:
    match effect.condition_kind:
        "reputation_below":
            return float(context.get("reputation", 0.0)) < effect.condition_value
        "reputation_below_without_pr2":
            return (
                float(context.get("reputation", 0.0)) < effect.condition_value
                and not bool(context.get("has_pr2", false))
            )
        _:
            return true


func _gravity_multiplier(value: float) -> float:
    if value >= 1.0:
        return value
    # GDD : réduction = max(0, 1 - p * gravité), jamais de multiplicateur négatif.
    return maxf(0.0, 1.0 - (1.0 - value) * profile.event_gravity)


func _fine_amount(context: Dictionary) -> int:
    var g60 := float(context.get("commercial_revenue_60s", 0.0))
    var raw := clampf(FINE_BASE * g60, FINE_MIN, FINE_MAX) * profile.event_gravity
    return _round10(raw)


func _round10(value: float) -> int:
    # GDD : arrondi10(x) = 10 * ceil(x / 10).
    return int(ceil((value - 0.00000001) / 10.0) * 10.0)


## Renvoie faux quand le modificateur est abandonné : l'effet n'est pas appliqué.
func _add_modifier(kind: String, value: float, duration_s: float) -> bool:
    if duration_s <= 0.0:
        return false
    modifiers.append({
        "kind": kind,
        "value": value,
        "until_tick": tick + int(duration_s * SimState.TICKS_PER_SECOND),
    })
    return true


func _expire_modifiers() -> void:
    var kept: Array[Dictionary] = []
    for modifier in modifiers:
        if tick < int(modifier.until_tick):
            kept.append(modifier)
    modifiers = kept


func _expire_burnout(results: Array[Dictionary]) -> void:
    if burnouts.is_empty():
        return
    var kept: Array[Dictionary] = []
    for entry in burnouts:
        if tick < int(entry.until_tick):
            kept.append(entry)
            continue
        var still_burned := false
        for other in burnouts:
            if other != entry and other.cell == entry.cell and tick < int(other.until_tick):
                still_burned = true
                break
        if not still_burned:
            results.append({ "type": "burnout_end", "cell": entry.cell })
    burnouts = kept


func _pick_active_desk(context: Dictionary) -> Vector2i:
    var desks: Array = context.get("active_desks", [])
    if desks.is_empty():
        return Vector2i(-1, -1)
    return desks[_rng.randi_range(0, desks.size() - 1)]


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


func _vector_from_dict(value) -> Vector2i:
    if typeof(value) != TYPE_DICTIONARY:
        return Vector2i(-1, -1)
    if not _is_int_value(value.get("x")) or not _is_int_value(value.get("y")):
        return Vector2i(-1, -1)
    return Vector2i(int(value.x), int(value.y))

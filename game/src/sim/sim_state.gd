class_name SimState
extends RefCounted
## État pur de la simulation, sans aucun noeud Godot.
##
## Le tick est fixe, voir `SimClock`.

## Déprécié, utiliser SimClock.
const TICKS_PER_SECOND := SimClock.TICKS_PER_SECOND
## Déprécié, utiliser SimClock.
const DT_SECONDS := SimClock.DT_SECONDS
const WAVE_TICKS := 5 * TICKS_PER_SECOND
## Source unique des vitesses acceptées, partagée avec `GameState`.
const ALLOWED_SPEEDS := [0.0, 1.0, 2.0, 4.0]
## Bornes des champs flottants non structurants : nom -> [min, max].
const OPTIONAL_FLOAT_BOUNDS := {
    "commercial_revenue": [0.0, INF],
    "compute": [0.0, INF],
    "hype": [0.0, 100.0],
    "reputation": [0.0, 100.0],
    "slopshare": [0.0, 100.0],
}
const DEFAULT_SLOP_METER := 50
## Les seeds et compteurs doivent rester sous 2^53 pour survivre à un JSON
## qui ne connaît que des flottants.
const MAX_SAFE_INTEGER := 9007199254740992

var tick: int = 0
var run_time_s: float = 0.0

var cash: float = 0.0
var commercial_revenue: float = 0.0
var commercial_revenue_60s: float = 0.0
var compute: float = 0.0
var hype: float = 0.0
var reputation: float = 0.0
var slopshare: float = 0.0

var cash_per_min: float = 0.0
var compute_per_min: float = 0.0
var compute_consumed_per_min: float = 0.0
var slop_per_min: float = 0.0
var demand_per_min: float = 0.0
var sold_per_min: float = 0.0
var waste_per_min: float = 0.0
var price_per_unit: float = 0.0
var revenue_per_min: float = 0.0
var upkeep_per_min: float = 0.0
var quality: float = 0.0
## Ratio compute fourni sur besoin, plafonné à 1. Vaut 1 quand rien ne consomme.
var compute_ratio: float = 1.0
## Somme des bonus d'adjacence des bâtiments actifs. Lecture seule, pour le debug.
var synergy_bonus: float = 0.0

var slop_meter: int = 50
var speed: float = 1.0
var run_seed: int = 0
var act: int = 1

var victory: bool = false
var finished: bool = false
var loss_reason := ""
var cash_negative_ticks: int = 0
var zero_reputation_ticks: int = 0

## Argent gagne mais pas encore credite, et compte a rebours de la vague.
var pending_cash: float = 0.0
var wave_progress: int = 0
var wave_serial: int = 0
var wave_amount: float = 0.0

var buildings: Array[BuildingInstance] = []
var purchase_counts: Dictionary = {}
var recent_revenue: Array[float] = []


func apply_config(config: SimConfig) -> void:
    tick = 0
    run_time_s = 0.0
    cash = config.start_cash
    commercial_revenue = 0.0
    commercial_revenue_60s = 0.0
    recent_revenue.clear()
    compute = 0.0
    hype = config.start_hype
    reputation = config.start_reputation
    slopshare = 0.0
    pending_cash = 0.0
    wave_progress = 0
    wave_serial = 0
    wave_amount = 0.0
    _reset_rates()
    slop_meter = config.start_slop_meter
    speed = 1.0
    run_seed = config.run_seed
    act = 1
    victory = false
    finished = false
    loss_reason = ""
    cash_negative_ticks = 0
    zero_reputation_ticks = 0
    clear_buildings()


func advance_tick(economy: Economy, modifiers: Dictionary = {}) -> void:
    assert(economy != null, "Economy manquante pour le tick.")
    tick += 1
    run_time_s = tick * SimClock.DT_SECONDS
    _step_economy(economy, modifiers)


func clear_buildings() -> void:
    buildings.clear()
    purchase_counts.clear()


func add_building(id: StringName, cell: Vector2i, footprint: Vector2i, level: int = 1) -> BuildingInstance:
    var building := BuildingInstance.new(id, cell, footprint, level)
    buildings.append(building)
    return building


func get_buildings() -> Array[BuildingInstance]:
    var copy: Array[BuildingInstance] = []
    copy.assign(buildings)
    return copy


func get_building_at(cell: Vector2i) -> BuildingInstance:
    for building in buildings:
        if building.covers(cell):
            return building
    return null


func is_area_free(cell: Vector2i, footprint: Vector2i) -> bool:
    for building in buildings:
        if building.overlaps(cell, footprint):
            return false
    return true


func has_building(id: StringName) -> bool:
    for building in buildings:
        if building.id == id:
            return true
    return false


func has_building_at_level(id: StringName, level: int) -> bool:
    for building in buildings:
        if building.id == id and building.level >= level:
            return true
    return false


func count_buildings(id: StringName) -> int:
    var count := 0
    for building in buildings:
        if building.id == id:
            count += 1
    return count


func set_building_active(cell: Vector2i, active: bool) -> bool:
    var building := get_building_at(cell)
    if building == null:
        return false
    if building.burnout:
        if active:
            return false
        building.sleep_after_burnout = true
        return true
    building.active = active
    return true


func start_burnout(cell: Vector2i) -> bool:
    var building := get_building_at(cell)
    if building == null:
        return false
    if not building.burnout:
        building.sleep_after_burnout = not building.active
    building.burnout = true
    building.active = false
    return true


func end_burnout(cell: Vector2i) -> bool:
    var building := get_building_at(cell)
    if building == null or not building.burnout:
        return false
    building.burnout = false
    building.active = not building.sleep_after_burnout
    building.sleep_after_burnout = false
    return true


## `max_level` vient de l'appelant : plafond absolu de `BuildingData` croisé
## avec le plafond d'acte du profil, comme dans GameState.
func upgrade_building(cell: Vector2i, max_level: int) -> bool:
    var building := get_building_at(cell)
    if building == null:
        return false
    if building.level >= max_level:
        return false
    building.level += 1
    return true


func get_purchase_count(id: StringName) -> int:
    return int(purchase_counts.get(id, 0))


func increment_purchase_count(id: StringName) -> void:
    purchase_counts[id] = get_purchase_count(id) + 1


func buildings_to_save_data() -> Dictionary:
    var instances: Array[Dictionary] = []
    for building in buildings:
        instances.append({
            "id": String(building.id),
            "cell": { "x": building.cell.x, "y": building.cell.y },
            "footprint": { "x": building.footprint.x, "y": building.footprint.y },
            "level": building.level,
            "active": building.active,
            "burnout": building.burnout,
            "sleep_after_burnout": building.sleep_after_burnout,
        })

    var counts := {}
    for id in purchase_counts:
        counts[String(id)] = int(purchase_counts[id])
    return { "instances": instances, "purchase_counts": counts }


func load_buildings_from_save_data(data: Dictionary) -> bool:
    if data.is_empty():
        clear_buildings()
        return true
    if typeof(data.get("instances")) != TYPE_ARRAY:
        return false
    var counts_value = data.get("purchase_counts", {})
    if typeof(counts_value) != TYPE_DICTIONARY:
        return false

    var loaded: Array[BuildingInstance] = []
    for entry in data.instances:
        if typeof(entry) != TYPE_DICTIONARY:
            return false
        var id := StringName(str(entry.get("id", "")))
        if id == &"":
            return false
        var cell := _vector_from_dict(entry.get("cell"))
        var footprint := _vector_from_dict(entry.get("footprint"))
        if cell.x < 0 or cell.y < 0 or footprint.x <= 0 or footprint.y <= 0:
            return false
        if not _is_int_value(entry.get("level")):
            return false
        var level := int(entry.level)
        if level < 1:
            return false
        var active = entry.get("active", true)
        var burnout = entry.get("burnout", false)
        var sleep_after_burnout = entry.get("sleep_after_burnout", false)
        if (
            typeof(active) != TYPE_BOOL
            or typeof(burnout) != TYPE_BOOL
            or typeof(sleep_after_burnout) != TYPE_BOOL
        ):
            return false
        if bool(sleep_after_burnout) and not bool(burnout):
            return false
        var building := BuildingInstance.new(id, cell, footprint, level, active)
        building.burnout = burnout
        building.sleep_after_burnout = sleep_after_burnout
        loaded.append(building)

    var loaded_counts := {}
    for key in counts_value:
        if not _is_int_value(counts_value[key]):
            return false
        var count := int(counts_value[key])
        if count < 0:
            return false
        loaded_counts[StringName(str(key))] = count

    buildings = loaded
    purchase_counts = loaded_counts
    return true


func to_save_data() -> Dictionary:
    # `compute` est un flux, recalculé au tick suivant : il n'est pas sauvegardé en v2.
    # `run_time_s` n'est plus écrit : il se dérive du tick, une seconde source
    # de vérité ne peut que diverger. La lecture reste tolérante.
    # Le seed est écrit en chaîne : le JSON ne connaît que des flottants et
    # deux seeds distincts au-delà de 2^53 convergeraient.
    return {
        "tick": tick,
        "cash": cash,
        "commercial_revenue": commercial_revenue,
        "commercial_revenue_60s": commercial_revenue_60s,
        "recent_revenue": recent_revenue.duplicate(),
        "hype": hype,
        "reputation": reputation,
        "slopshare": slopshare,
        "slop_meter": slop_meter,
        "speed": speed,
        "run_seed": str(run_seed),
        "act": act,
        "victory": victory,
        "finished": finished,
        "cash_negative_ticks": cash_negative_ticks,
        "zero_reputation_ticks": zero_reputation_ticks,
        "pending_cash": pending_cash,
        "wave_progress": wave_progress,
        "wave_serial": wave_serial,
        "wave_amount": wave_amount,
    }


func from_save_data(data: Dictionary) -> bool:
    var values := validate_save_data(data)
    if values.is_empty():
        return false
    _apply_save_values(values)
    return true


## Valide un état sauvegardé et renvoie ses valeurs normalisées, ou `{}` si
## l'état est invalide. `SaveManager.slot_info` passe par ici : le chargement
## et l'aperçu d'un slot partagent exactement la même validation.
##
## Deux niveaux, volontairement différents :
## - champs structurants (tick, cash, run_seed, act, speed) : obligatoires et
##   stricts, leur absence rend la sauvegarde inutilisable ;
## - champs non structurants : une clé absente prend sa valeur par défaut, une
##   clé présente doit rester valide. C'est ce qui permet de retirer `compute`
##   en v2 (#45) sans invalider les sauvegardes v1.
func validate_save_data(data: Dictionary) -> Dictionary:
    var required := _read_required(data)
    if required.is_empty():
        return {}
    var optional := _read_optional(data)
    if optional.is_empty():
        return {}
    required.merge(optional)
    return required if _is_coherent(required) else {}


## Champs structurants : absents, mal typés ou hors bornes, on refuse l'état.
func _read_required(data: Dictionary) -> Dictionary:
    if not data.has("tick") or not _is_int_value(data["tick"]) or int(data["tick"]) < 0:
        return {}
    if not data.has("cash") or not _is_finite_number(data["cash"]):
        return {}
    if not data.has("act") or not _is_int_value(data["act"]):
        return {}
    if int(data["act"]) < 1 or int(data["act"]) > 3:
        return {}
    if not data.has("speed") or not _is_finite_number(data["speed"]):
        return {}
    if not is_allowed_speed(float(data["speed"])):
        return {}
    if not data.has("run_seed"):
        return {}
    var seed := _read_seed(data["run_seed"])
    if seed.is_empty():
        return {}
    return {
        "tick": int(data["tick"]),
        "cash": float(data["cash"]),
        "act": int(data["act"]),
        "speed": float(data["speed"]),
        "run_seed": int(seed.value),
    }


## Lit le seed. Format v1 : chaîne d'entier exacte. Un nombre reste accepté
## pour les sauvegardes v0, à condition qu'il soit entier et sous 2^53.
func _read_seed(value) -> Dictionary:
    var number := 0
    match typeof(value):
        TYPE_STRING:
            if not String(value).is_valid_int():
                return {}
            number = String(value).to_int()
        TYPE_INT:
            number = int(value)
        TYPE_FLOAT:
            var float_value := float(value)
            if is_nan(float_value) or is_inf(float_value) or float_value != floor(float_value):
                return {}
            if absf(float_value) >= float(MAX_SAFE_INTEGER):
                return {}
            number = int(float_value)
        _:
            return {}
    if absi(number) >= MAX_SAFE_INTEGER:
        return {}
    return { "value": number }


## Champs non structurants : valeur par défaut si absents, validation du type et
## des bornes seulement s'ils sont présents.
func _read_optional(data: Dictionary) -> Dictionary:
    var values := {}
    for key in OPTIONAL_FLOAT_BOUNDS:
        var read := _read_optional_float(data, key, OPTIONAL_FLOAT_BOUNDS[key])
        if read.is_empty():
            return {}
        values[key] = float(read.value)

    var meter := _read_optional_int(data, "slop_meter", DEFAULT_SLOP_METER, 0, 100)
    if meter.is_empty():
        return {}
    values["slop_meter"] = int(meter.value)

    var revenue_60 := _read_optional_float(data, "commercial_revenue_60s", [0.0, INF])
    if revenue_60.is_empty():
        return {}
    values["commercial_revenue_60s"] = float(revenue_60.value)

    var recent := _read_recent_revenue(data)
    if recent.is_empty():
        return {}
    values["recent_revenue"] = recent.values

    var end_state := _read_end_state(data)
    if end_state.is_empty():
        return {}
    return values.merged(end_state)


func _read_optional_float(data: Dictionary, key: String, bounds: Array) -> Dictionary:
    if not data.has(key):
        return { "value": 0.0 }
    if not _is_finite_number(data[key]):
        return {}
    var number := float(data[key])
    if number < float(bounds[0]) or number > float(bounds[1]):
        return {}
    return { "value": number }


func _read_recent_revenue(data: Dictionary) -> Dictionary:
    if not data.has("recent_revenue"):
        var empty: Array[float] = []
        return { "values": empty }
    if typeof(data.recent_revenue) != TYPE_ARRAY:
        return {}
    var values: Array[float] = []
    for value in data.recent_revenue:
        if not _is_finite_number(value) or float(value) < 0.0:
            return {}
        values.append(float(value))
    if values.size() > TICKS_PER_SECOND * 60:
        return {}
    return { "values": values }


func _read_optional_int(data: Dictionary, key: String, fallback: int, low: int, high: int) -> Dictionary:
    if not data.has(key):
        return { "value": fallback }
    if not _is_int_value(data[key]):
        return {}
    var number := int(data[key])
    if number < low or number > high:
        return {}
    return { "value": number }


## Bornes et invariants des valeurs lues.
func _is_coherent(values: Dictionary) -> bool:
    if int(values.tick) < 0:
        return false
    if float(values.compute) < 0.0:
        return false
    if float(values.commercial_revenue_60s) < 0.0:
        return false
    if float(values.hype) < 0.0 or float(values.hype) > 100.0:
        return false
    if float(values.reputation) < 0.0 or float(values.reputation) > 100.0:
        return false
    if float(values.slopshare) < 0.0 or float(values.slopshare) > 100.0:
        return false
    if int(values.slop_meter) < 0 or int(values.slop_meter) > 100:
        return false
    if int(values.act) < 1 or int(values.act) > 3:
        return false
    return is_allowed_speed(float(values.speed))


func _apply_save_values(values: Dictionary) -> void:
    # La sauvegarde v1 ne contient pas les bâtiments. La v2 les ajoute (#45).
    # Un acte 3 chargé sans campus reste acte 3 : l'invariant sera revérifié en v2.
    clear_buildings()

    tick = int(values.tick)
    run_time_s = tick * SimClock.DT_SECONDS
    cash = float(values.cash)
    commercial_revenue = float(values.commercial_revenue)
    commercial_revenue_60s = float(values.commercial_revenue_60s)
    recent_revenue = values.recent_revenue
    compute = float(values.compute)
    hype = float(values.hype)
    reputation = float(values.reputation)
    slopshare = float(values.slopshare)
    slop_meter = int(values.slop_meter)
    speed = float(values.speed)
    run_seed = int(values.run_seed)
    act = int(values.act)
    victory = bool(values.victory)
    finished = bool(values.finished)
    cash_negative_ticks = int(values.cash_negative_ticks)
    zero_reputation_ticks = int(values.zero_reputation_ticks)
    pending_cash = float(values.pending_cash)
    wave_progress = int(values.wave_progress)
    wave_serial = int(values.wave_serial)
    wave_amount = float(values.wave_amount)
    _reset_rates()


## Lit l'état de fin de run. Une clé absente garde la valeur par défaut de la v1,
## une valeur invalide renvoie `{}` et fait échouer le chargement.
func _read_end_state(data: Dictionary) -> Dictionary:
    var state := {
        "victory": false,
        "finished": false,
        "cash_negative_ticks": 0,
        "zero_reputation_ticks": 0,
        "pending_cash": 0.0,
        "wave_progress": 0,
        "wave_serial": 0,
        "wave_amount": 0.0,
    }
    for key in ["victory", "finished"]:
        if not data.has(key):
            continue
        if typeof(data[key]) != TYPE_BOOL:
            return {}
        state[key] = bool(data[key])
    for key in ["cash_negative_ticks", "zero_reputation_ticks"]:
        if not data.has(key):
            continue
        if not _is_int_value(data[key]) or int(data[key]) < 0:
            return {}
        state[key] = int(data[key])
    # Une vague peut etre negative : quand les charges depassent les ventes.
    for key in ["pending_cash", "wave_amount"]:
        if not data.has(key):
            continue
        if not _is_finite_number(data[key]):
            return {}
        state[key] = float(data[key])
    for key in ["wave_progress", "wave_serial"]:
        if not data.has(key):
            continue
        if not _is_int_value(data[key]) or int(data[key]) < 0:
            return {}
        state[key] = int(data[key])
    if state.wave_progress >= WAVE_TICKS:
        return {}
    if state.victory and state.finished:
        return {}
    return state


func _is_int_value(value) -> bool:
    if typeof(value) == TYPE_INT:
        return true
    if typeof(value) != TYPE_FLOAT:
        return false
    var number := float(value)
    return not is_nan(number) and not is_inf(number) and number == floor(number)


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


func _is_allowed_speed(value: float) -> bool:
    return is_allowed_speed(value)


## Règle unique des vitesses : `GameState` et le chargement passent par ici.
static func is_allowed_speed(value: float) -> bool:
    for allowed in ALLOWED_SPEEDS:
        if is_equal_approx(value, allowed):
            return true
    return false


func get_snapshot() -> Dictionary:
    return {
        "tick": tick,
        "act": act,
        "pending_cash": pending_cash,
        "wave_serial": wave_serial,
        "wave_amount": wave_amount,
        "cash": cash,
        "commercial_revenue": commercial_revenue,
        "compute": compute,
        "hype": hype,
        "reputation": reputation,
        "slopshare": slopshare,
        "cash_per_min": cash_per_min,
        "compute_per_min": compute_per_min,
        "compute_consumed_per_min": compute_consumed_per_min,
        "slop_per_min": slop_per_min,
        "demand_per_min": demand_per_min,
        "sold_per_min": sold_per_min,
        "waste_per_min": waste_per_min,
        "price_per_unit": price_per_unit,
        "revenue_per_min": revenue_per_min,
        "upkeep_per_min": upkeep_per_min,
        "quality": quality,
        "slop_meter": slop_meter,
        "speed": speed,
        "seed": run_seed,
        "run_time_s": run_time_s,
        "victory": victory,
        "finished": finished,
        "compute_ratio": compute_ratio,
        "synergy_bonus": synergy_bonus,
    }


func _step_economy(economy: Economy, modifiers: Dictionary) -> void:
    var production_multiplier := float(modifiers.get("production", 1.0))
    var compute_multiplier := float(modifiers.get("compute", 1.0))
    var demand_multiplier := float(modifiers.get("demand", 1.0))
    var quality_bonus := float(modifiers.get("quality", 0.0))

    var desks := _active_of(economy, &"desk")
    var racks := _active_of(economy, &"rack")
    var hubs := _active_of(economy, &"hub")
    var studios := _active_of(economy, &"studio")
    var prs := _active_of(economy, &"pr")
    synergy_bonus = _total_synergy_bonus(economy)

    var supply := economy.compute_supply_per_min(racks) * compute_multiplier
    var compute_need := economy.compute_demand_per_min(desks, studios)
    var ratio := economy.compute_ratio(supply, compute_need)
    compute_ratio = ratio
    quality = economy.quality(slop_meter, studios.size(), ratio, quality_bonus)
    var production := economy.production_per_min(desks, ratio, slop_meter, production_multiplier)
    var hub_capacity := economy.hub_capacity_per_min(hubs)
    var demand := economy.demand_per_min(act, hype, reputation, demand_multiplier)
    var sold := economy.sales_per_min(production, hub_capacity, demand)
    var price := economy.price_per_unit(quality)
    var revenue := economy.revenue_per_min(sold, price)
    var upkeep := economy.upkeep_per_min(_upkeep_buildings())
    var net := revenue - upkeep
    var waste := economy.waste_per_min(production, sold)

    var dt_min := SimClock.minutes_for_ticks(1)
    var sold_tick := sold * dt_min
    var revenue_tick := revenue * dt_min
    commercial_revenue += revenue_tick
    commercial_revenue_60s += revenue_tick
    recent_revenue.append(revenue_tick)
    if recent_revenue.size() > SimClock.TICKS_PER_SECOND * 60:
        commercial_revenue_60s -= recent_revenue.pop_front()
    commercial_revenue_60s = maxf(0.0, commercial_revenue_60s)
    pending_cash += net * dt_min
    wave_progress += 1
    if wave_progress >= WAVE_TICKS:
        cash += pending_cash
        wave_amount = pending_cash
        pending_cash = 0.0
        wave_progress = 0
        wave_serial += 1
    compute = supply
    hype = economy.hype_after_tick(hype, sold_tick, 0.0, SimClock.DT_SECONDS)
    # La dérive de qualité ne s'applique que si des ventes ont eu lieu ; le gain
    # des bureaux PR s'applique à chaque tick, indépendamment des ventes (GDD).
    var reputation_delta := economy.reputation_gain_per_min(prs) * dt_min
    if sold_tick > 0.0:
        reputation_delta += economy.reputation_drift_per_min(quality) * dt_min
    reputation = clampf(reputation + reputation_delta, 0.0, 100.0)
    var delivered := slopshare * economy.profile.market_size / 100.0
    slopshare = economy.slopshare(delivered + sold_tick)

    cash_per_min = net
    compute_per_min = supply
    compute_consumed_per_min = compute_need
    slop_per_min = production
    demand_per_min = demand
    sold_per_min = sold
    waste_per_min = waste
    price_per_unit = price
    revenue_per_min = revenue
    upkeep_per_min = upkeep
    _update_act(economy.profile)

    if cash < 0.0:
        cash_negative_ticks += 1
    else:
        cash_negative_ticks = 0
    if reputation <= 0.0:
        zero_reputation_ticks += 1
    else:
        zero_reputation_ticks = 0

    if not victory and economy.ipo_reached(act, slopshare, reputation):
        victory = true
    if not victory and not finished:
        var cash_limit := SimClock.ticks_for_seconds(economy.profile.fail_negative_cash_seconds)
        var reputation_limit := SimClock.ticks_for_seconds(economy.profile.fail_zero_reputation_seconds)
        if cash_limit > 0 and cash_negative_ticks >= cash_limit:
            finished = true
            loss_reason = "bankruptcy"
        elif reputation_limit > 0 and zero_reputation_ticks >= reputation_limit:
            finished = true
            loss_reason = "shutdown"


func _update_act(profile: EconomyProfile) -> void:
    if act == 1 and commercial_revenue >= profile.act2_revenue:
        act = 2
    if act == 2 and commercial_revenue >= profile.act3_revenue and reputation >= profile.act3_min_reputation and has_building(&"campus"):
        act = 3


func _reset_rates() -> void:
    cash_per_min = 0.0
    compute_per_min = 0.0
    compute_consumed_per_min = 0.0
    slop_per_min = 0.0
    demand_per_min = 0.0
    sold_per_min = 0.0
    waste_per_min = 0.0
    price_per_unit = 0.0
    revenue_per_min = 0.0
    upkeep_per_min = 0.0
    quality = 0.0
    compute_ratio = 1.0
    synergy_bonus = 0.0


func _active_of(economy: Economy, id: StringName) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for building in buildings:
        if not building.active or building.id != id:
            continue
        result.append({
            "level": building.level,
            "adjacency_bonus": _adjacency_bonus(building, economy),
        })
    return result


## Fiche d'un batiment pose pour l'inspecteur : les chiffres sortent d'Economy,
## avec le niveau, l'adjacence et la penurie de compute du moment.
func describe_building(building: BuildingInstance, economy: Economy) -> Dictionary:
    var data := economy.library.get_by_id(building.id)
    if data == null:
        return {}
    var adjacency := _adjacency_bonus(building, economy)
    var entry: Array[Dictionary] = [{"level": building.level, "adjacency_bonus": adjacency}]
    var ratio := economy.compute_ratio(compute_per_min, compute_consumed_per_min)
    var output := 0.0
    match data.production_kind:
        "slop":
            output = economy.production_per_min(entry, ratio, slop_meter)
        "compute":
            output = economy.compute_supply_per_min(entry)
        "hub":
            output = economy.hub_capacity_per_min(entry)
        "reputation":
            output = economy.reputation_gain_per_min(entry)
        "quality":
            output = minf(
                economy.profile.studio_quality_cap,
                economy.profile.studio_quality_bonus * ratio
            )
        "synergy":
            output = adjacency
    var sleeping := not building.active and not building.burnout
    return {
        "output": output,
        "compute_ratio": ratio,
        "adjacency": adjacency,
        "upkeep": economy.upkeep_per_min(
            [{"id": building.id, "level": building.level, "sleeping": sleeping}]
        ),
        "compute_use": data.compute_consumption * pow(economy.profile.production_growth, building.level - 1),
        "upgrade_cost": economy.upgrade_cost(data, building.level),
        "sleeping": sleeping,
    }


func _upkeep_buildings() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for building in buildings:
        result.append({
            "id": building.id,
            "level": building.level,
            "sleeping": not building.active and not building.burnout,
        })
    return result


## Somme des bonus d'adjacence des bâtiments actifs. C'est la valeur réelle que
## le debug affiche, calculée là où l'adjacence est connue.
func _total_synergy_bonus(economy: Economy) -> float:
    var total := 0.0
    for building in buildings:
        if not building.active:
            continue
        total += _adjacency_bonus(building, economy)
    return total


func _adjacency_bonus(target: BuildingInstance, economy: Economy) -> float:
    var counts := {}
    for source in buildings:
        if source == target or not source.active:
            continue
        var data := economy.library.get_by_id(source.id)
        if data == null or data.synergy_target != target.id:
            continue
        if data.synergy_bonus <= 0.0 or data.synergy_max_count <= 0:
            continue
        if not _shares_edge(target, source):
            continue
        counts[source.id] = int(counts.get(source.id, 0)) + 1

    var bonus := 0.0
    for source_id in counts:
        var data := economy.library.get_by_id(source_id)
        if data == null:
            continue
        bonus += economy.capped_synergy_bonus(
            int(counts[source_id]), data.synergy_bonus, data.synergy_max_count
        )
    return bonus


func _shares_edge(a: BuildingInstance, b: BuildingInstance) -> bool:
    var a_right := a.cell.x + a.footprint.x
    var b_right := b.cell.x + b.footprint.x
    var a_bottom := a.cell.y + a.footprint.y
    var b_bottom := b.cell.y + b.footprint.y
    var overlap_x := mini(a_right, b_right) - maxi(a.cell.x, b.cell.x)
    var overlap_y := mini(a_bottom, b_bottom) - maxi(a.cell.y, b.cell.y)
    var touch_x := a_right == b.cell.x or b_right == a.cell.x
    var touch_y := a_bottom == b.cell.y or b_bottom == a.cell.y
    return (touch_x and overlap_y > 0) or (touch_y and overlap_x > 0)

class_name SimState
extends RefCounted
## État pur de la simulation, sans aucun noeud Godot.
##
## Le tick est fixe : 10 ticks par seconde simulée, soit 0,1 seconde par tick.

const TICKS_PER_SECOND := 10
const DT_SECONDS := 0.1

var tick: int = 0
var run_time_s: float = 0.0

var cash: float = 0.0
var compute: float = 0.0
var hype: float = 0.0
var reputation: float = 0.0
var slopshare: float = 0.0

var slop_meter: int = 50
var speed: float = 1.0
var run_seed: int = 0
var act: int = 1

var buildings: Array[BuildingInstance] = []
var purchase_counts: Dictionary = {}


func apply_config(config: SimConfig) -> void:
    tick = 0
    run_time_s = 0.0
    cash = config.start_cash
    compute = 0.0
    hype = config.start_hype
    reputation = config.start_reputation
    slopshare = 0.0
    slop_meter = config.start_slop_meter
    speed = 1.0
    run_seed = config.run_seed
    act = 1
    clear_buildings()


func advance_tick() -> void:
    tick += 1
    run_time_s = tick * DT_SECONDS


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


func set_building_active(cell: Vector2i, active: bool) -> bool:
    var building := get_building_at(cell)
    if building == null:
        return false
    building.active = active
    return true


func upgrade_building(cell: Vector2i) -> bool:
    var building := get_building_at(cell)
    if building == null:
        return false
    building.level += 1
    return true


func get_purchase_count(id: StringName) -> int:
    return int(purchase_counts.get(id, 0))


func increment_purchase_count(id: StringName) -> void:
    purchase_counts[id] = get_purchase_count(id) + 1


func to_save_data() -> Dictionary:
    return {
        "tick": tick,
        "run_time_s": run_time_s,
        "cash": cash,
        "compute": compute,
        "hype": hype,
        "reputation": reputation,
        "slopshare": slopshare,
        "slop_meter": slop_meter,
        "speed": speed,
        "run_seed": run_seed,
        "act": act,
    }


func from_save_data(data: Dictionary) -> bool:
    for key in ["tick", "slop_meter", "run_seed", "act"]:
        if not data.has(key) or not _is_int_value(data[key]):
            return false
    for key in ["run_time_s", "cash", "compute", "hype", "reputation", "slopshare", "speed"]:
        if not data.has(key) or not _is_finite_number(data[key]):
            return false

    var saved_tick := int(data.tick)
    var saved_time := float(data.run_time_s)
    var saved_cash := float(data.cash)
    var saved_compute := float(data.compute)
    var saved_hype := float(data.hype)
    var saved_reputation := float(data.reputation)
    var saved_slopshare := float(data.slopshare)
    var saved_meter := int(data.slop_meter)
    var saved_speed := float(data.speed)
    var saved_seed := int(data.run_seed)
    var saved_act := int(data.act)

    if saved_tick < 0 or saved_time < 0.0:
        return false
    if saved_compute < 0.0:
        return false
    if saved_hype < 0.0 or saved_hype > 100.0:
        return false
    if saved_reputation < 0.0 or saved_reputation > 100.0:
        return false
    if saved_slopshare < 0.0 or saved_slopshare > 100.0:
        return false
    if saved_meter < 0 or saved_meter > 100:
        return false
    if saved_act < 1 or saved_act > 3:
        return false
    if not _is_allowed_speed(saved_speed):
        return false

    # La sauvegarde v1 ne contient pas les bâtiments. La v2 les ajoute (#45).
    clear_buildings()

    tick = saved_tick
    run_time_s = tick * DT_SECONDS
    cash = saved_cash
    compute = saved_compute
    hype = saved_hype
    reputation = saved_reputation
    slopshare = saved_slopshare
    slop_meter = saved_meter
    speed = saved_speed
    run_seed = saved_seed
    act = saved_act
    return true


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


func _is_allowed_speed(value: float) -> bool:
    for allowed in [0.0, 1.0, 2.0, 4.0]:
        if is_equal_approx(value, allowed):
            return true
    return false


func get_snapshot() -> Dictionary:
    return {
        "tick": tick,
        "act": act,
        "cash": cash,
        "compute": compute,
        "hype": hype,
        "reputation": reputation,
        "slopshare": slopshare,
        "cash_per_min": 0.0,
        "compute_per_min": 0.0,
        "compute_consumed_per_min": 0.0,
        "slop_per_min": 0.0,
        "demand_per_min": 0.0,
        "sold_per_min": 0.0,
        "slop_meter": slop_meter,
        "speed": speed,
        "seed": run_seed,
        "run_time_s": run_time_s,
    }

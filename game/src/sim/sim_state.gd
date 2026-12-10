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
var seed: int = 0
var act: int = 1


func reset(config: Dictionary = {}) -> void:
    tick = 0
    run_time_s = 0.0
    cash = float(config.get("start_cash", 0.0))
    compute = 0.0
    hype = float(config.get("start_hype", 0.0))
    reputation = float(config.get("start_reputation", 0.0))
    slopshare = 0.0
    slop_meter = int(config.get("start_slop_meter", 50))
    speed = 1.0
    seed = int(config.get("seed", 0))
    act = 1


func advance_tick() -> void:
    tick += 1
    run_time_s += DT_SECONDS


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
        "seed": seed,
        "run_time_s": run_time_s,
    }

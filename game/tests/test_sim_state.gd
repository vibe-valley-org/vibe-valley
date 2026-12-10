extends SceneTree
## Test headless du tick de simulation et de l'absence de dérive.

const TICKS := 600

var _failures := 0


func _initialize() -> void:
    var sim := SimState.new()
    sim.reset({
        "start_cash": 1800.0,
        "start_reputation": 60.0,
        "start_hype": 0.0,
        "start_slop_meter": 50,
        "seed": 42,
    })

    _expect(sim.tick == 0, "tick initial")
    _expect(is_equal_approx(sim.cash, 1800.0), "cash initial")
    _expect(is_equal_approx(sim.reputation, 60.0), "réputation initiale")
    _expect(sim.slop_meter == 50, "slop meter initial")
    _expect(sim.seed == 42, "seed initial")

    for i in range(TICKS):
        sim.advance_tick()

    _expect(sim.tick == TICKS, "600 ticks")
    _expect(is_equal_approx(sim.run_time_s, 60.0), "60 secondes simulées")
    _expect(is_equal_approx(sim.cash, 1800.0), "cash stable")
    _expect(is_equal_approx(sim.compute, 0.0), "compute stable")
    _expect(is_equal_approx(sim.hype, 0.0), "hype stable")
    _expect(is_equal_approx(sim.reputation, 60.0), "réputation stable")
    _expect(is_equal_approx(sim.slopshare, 0.0), "slopshare stable")

    var snapshot := sim.get_snapshot()
    for key in [
        "tick", "act", "cash", "compute", "hype", "reputation", "slopshare",
        "cash_per_min", "compute_per_min", "compute_consumed_per_min",
        "slop_per_min", "demand_per_min", "sold_per_min", "slop_meter",
        "speed", "seed", "run_time_s",
    ]:
        _expect(snapshot.has(key), "snapshot.%s" % key)

    if _failures > 0:
        push_error("test_sim_state: %d erreur(s)" % _failures)
        quit(1)
        return

    print("test_sim_state: 600 ticks OK")
    quit(0)


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        push_error("test_sim_state: %s" % label)

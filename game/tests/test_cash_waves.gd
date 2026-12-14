extends SceneTree
## Test headless des versements par vagues : le cash avance par paliers.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PROFILE: EconomyProfile = preload("res://data/economy_profile.tres")
const LIBRARY: BuildingLibrary = preload("res://data/buildings/building_library.tres")

var _economy: Economy
var _failures := 0


func _initialize() -> void:
    _economy = Economy.new(PROFILE, LIBRARY)
    _test_wave_cadence()
    _test_negative_wave()
    _test_save_roundtrip()
    _test_old_save_without_waves()

    print("test_cash_waves: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
    quit(_failures)


func _test_wave_cadence() -> void:
    var sim := _open_sim()
    var start := sim.cash
    _run(sim, SimState.WAVE_TICKS - 1)

    _expect(is_equal_approx(sim.cash, start), "rien n'est credite avant la fin de la vague")
    _expect(sim.wave_serial == 0, "aucune vague emise avant l'echeance")
    _expect(sim.pending_cash > 0.0, "le gain en attente s'accumule")

    _run(sim, 1)
    _expect(sim.wave_serial == 1, "une vague emise a l'echeance")
    _expect(is_equal_approx(sim.cash, start + sim.wave_amount), "le versement credite le cash")
    _expect(is_equal_approx(sim.cash - start, 540.0 * 5.0 / 60.0), "une vague vaut cinq secondes de net")
    _expect(is_equal_approx(sim.pending_cash, 0.0), "le compteur repart a zero")

    _run(sim, SimState.WAVE_TICKS)
    _expect(sim.wave_serial == 2, "la vague suivante arrive apres cinq secondes")


func _test_negative_wave() -> void:
    var sim := _open_sim()
    sim.set_building_active(Vector2i(0, 0), false)
    _run(sim, SimState.WAVE_TICKS)
    _expect(sim.wave_amount < 0.0, "une vague peut etre negative")
    _expect(sim.cash < CONFIG.start_cash, "le cash baisse quand les charges depassent les ventes")


func _test_save_roundtrip() -> void:
    var sim := _open_sim()
    _run(sim, 20)
    var data := sim.to_save_data()
    _expect(float(data.get("pending_cash", -1.0)) > 0.0, "l'attente est sauvegardee")

    var probe := SimState.new()
    probe.apply_config(CONFIG)
    _expect(probe.from_save_data(data), "la sauvegarde se relit")
    _expect(is_equal_approx(probe.pending_cash, sim.pending_cash), "l'attente est restauree")
    _expect(is_equal_approx(probe.wave_amount, sim.wave_amount), "la derniere vague est restauree")
    _expect(probe.wave_progress == sim.wave_progress, "la position dans la vague est restauree")


func _test_old_save_without_waves() -> void:
    var sim := _open_sim()
    var data := sim.to_save_data()
    for key in ["pending_cash", "wave_progress", "wave_serial", "wave_amount"]:
        data.erase(key)
    var probe := SimState.new()
    probe.apply_config(CONFIG)
    _expect(probe.from_save_data(data), "une sauvegarde sans vagues se charge")
    _expect(is_equal_approx(probe.pending_cash, 0.0), "l'attente absente repart a zero")


func _open_sim() -> SimState:
    var sim := SimState.new()
    sim.apply_config(CONFIG)
    _place(sim, &"desk", Vector2i(0, 0))
    _place(sim, &"rack", Vector2i(2, 0))
    _place(sim, &"hub", Vector2i(4, 0))
    return sim


func _place(sim: SimState, id: StringName, cell: Vector2i) -> void:
    var data := LIBRARY.get_by_id(id)
    sim.add_building(id, cell, data.footprint, 1)


func _run(sim: SimState, ticks: int) -> void:
    for index in ticks:
        sim.advance_tick(_economy)


func _expect(condition: bool, label: String) -> void:
    if condition:
        return
    _failures += 1
    push_error("test_cash_waves: %s" % label)

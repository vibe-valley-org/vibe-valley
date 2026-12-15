class_name Economy
extends RefCounted
## Formules pures du profil A.
##
## Aucun noeud Godot. Les valeurs viennent de `EconomyProfile` et des
## `BuildingData` de la `BuildingLibrary`.

var profile: EconomyProfile
var library: BuildingLibrary


func _init(economy_profile: EconomyProfile = null, building_library: BuildingLibrary = null) -> void:
    profile = economy_profile
    library = building_library


func volume_multiplier(meter: int) -> float:
    return profile.volume_intercept + profile.volume_slope * clampi(meter, 0, 100)


func quality(meter: int, studio_count: int, compute_ratio: float, event_bonus: float = 0.0) -> float:
    var studio_bonus := minf(profile.studio_quality_cap, profile.studio_quality_bonus * studio_count * compute_ratio)
    return clampf(profile.quality_base - profile.quality_slope * meter + studio_bonus + event_bonus, 0.0, 100.0)


func price_per_unit(quality_value: float) -> float:
    return profile.price_base * (profile.price_quality_intercept + quality_value / profile.price_quality_divisor)


func demand_per_min(act: int, hype: float, reputation: float, event_multiplier: float = 1.0) -> float:
    var index := clampi(act, 1, profile.demand_by_act.size()) - 1
    var base: float = profile.demand_by_act[index]
    return base * (1.0 + profile.demand_hype_slope * clampf(hype, 0.0, 100.0)) * (profile.demand_reputation_intercept + clampf(reputation, 0.0, 100.0) / profile.demand_reputation_divisor) * event_multiplier


func demand_cap(act: int) -> float:
    # Utilisé par les tests et prévu pour #46, l'équilibrage du profil A.
    return demand_per_min(act, 100.0, 100.0)


func compute_supply_per_min(racks: Array[Dictionary]) -> float:
    var total := 0.0
    var data := _data(&"rack")
    if data == null:
        return total
    for rack in racks:
        var level := int(rack.get("level", 1))
        var adjacency := float(rack.get("adjacency_bonus", 0.0))
        total += data.base_production * pow(profile.production_growth, level - 1) * (1.0 + adjacency)
    return total


func compute_demand_per_min(desks: Array[Dictionary], studios: Array[Dictionary]) -> float:
    var total := 0.0
    var desk_data := _data(&"desk")
    var studio_data := _data(&"studio")
    if desk_data == null or studio_data == null:
        return total
    for desk in desks:
        var level := int(desk.get("level", 1))
        total += desk_data.compute_consumption * pow(profile.production_growth, level - 1)
    for studio in studios:
        var level := int(studio.get("level", 1))
        total += studio_data.compute_consumption * pow(profile.production_growth, level - 1)
    return total


func hub_capacity_per_min(hubs: Array[Dictionary]) -> float:
    var total := 0.0
    var data := _data(&"hub")
    if data == null:
        return total
    for hub in hubs:
        var level := int(hub.get("level", 1))
        total += data.base_production * pow(profile.production_growth, level - 1)
    return total


func compute_ratio(supply: float, demand: float) -> float:
    if demand <= 0.0:
        return 1.0
    return minf(1.0, supply / demand)


func production_per_min(desks: Array[Dictionary], ratio: float, meter: int, event_multiplier: float = 1.0) -> float:
    var total := 0.0
    var data := _data(&"desk")
    if data == null:
        return total
    for desk in desks:
        var level := int(desk.get("level", 1))
        var adjacency := float(desk.get("adjacency_bonus", 0.0))
        total += data.base_production * pow(profile.production_growth, level - 1) * (1.0 + adjacency)
    return total * ratio * volume_multiplier(meter) * event_multiplier


func sales_per_min(production: float, hub_capacity: float, demand: float) -> float:
    return minf(minf(production, hub_capacity), demand)


func waste_per_min(production: float, sold: float) -> float:
    return maxf(0.0, production - sold)


func revenue_per_min(sold: float, price: float) -> float:
    return sold * price


func upkeep_per_min(buildings: Array[Dictionary]) -> float:
    var total := 0.0
    for building in buildings:
        var data := _data(building.get("id", &""))
        if data == null:
            continue
        var level := int(building.get("level", 1))
        var sleeping := bool(building.get("sleeping", false))
        var multiplier := 0.25 if sleeping else 1.0
        total += data.upkeep_per_min * pow(profile.upkeep_growth, level - 1) * multiplier
    return total


func hype_after_seconds(hype: float, seconds: float) -> float:
    # Utilisé par les tests et prévu pour #46, l'équilibrage du profil A.
    return clampf(hype * pow(0.5, seconds / profile.hype_half_life_seconds), 0.0, 100.0)


func hype_after_tick(hype: float, units_delivered: float, event_bonus: float = 0.0, dt_seconds: float = 0.1) -> float:
    var decayed := hype * exp(-log(2.0) * dt_seconds / profile.hype_half_life_seconds)
    return clampf(decayed + profile.hype_per_unit * units_delivered + event_bonus, 0.0, 100.0)


func reputation_drift_per_min(quality_delivered: float) -> float:
    return (quality_delivered - profile.reputation_quality_center) / profile.reputation_quality_divisor


## Gain de réputation apporté par les bureaux PR actifs, indépendant des ventes.
func reputation_gain_per_min(prs: Array[Dictionary]) -> float:
    var total := 0.0
    var data := _data(&"pr")
    if data == null:
        return total
    for pr in prs:
        var level := int(pr.get("level", 1))
        total += data.base_production * pow(profile.production_growth, level - 1)
    return total


func slopshare(units_delivered: float) -> float:
    if profile.market_size <= 0.0:
        return 0.0
    return minf(100.0, 100.0 * maxf(0.0, units_delivered) / profile.market_size)


func ipo_reached(act: int, current_slopshare: float, reputation: float) -> bool:
    return act >= 3 and current_slopshare >= profile.ipo_share and reputation >= profile.ipo_min_reputation


func capped_synergy_bonus(source_count: int, bonus_per_source: float, max_per_type: int = 2) -> float:
    # Utilisé par les tests et prévu pour l'adjacence de SimState (#62).
    return float(mini(source_count, max_per_type)) * bonus_per_source


func purchase_cost(data: BuildingData, bought_count: int) -> int:
    return int(SimMath.round10(data.cost * pow(profile.inflation, bought_count)))


func upgrade_cost(data: BuildingData, current_level: int) -> int:
    return int(SimMath.round10(data.cost * pow(profile.upgrade_cost_growth, current_level)))


func _data(id: StringName) -> BuildingData:
    ## `assert` est inopérant en release : on signale et on renvoie null.
    ## Les appelants doivent tester le retour avant tout accès.
    if library == null:
        push_error("BuildingLibrary manquante.")
        return null
    var data := library.get_by_id(id)
    if data == null:
        push_error("Bâtiment introuvable : %s" % id)
    return data

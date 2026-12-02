class_name FactionWorld
extends RefCounted
## The four powers, living without the player.
##
## SectWorld taught the twelve houses to breathe; the factions
## were still meters. This is their simulation, on the same
## pattern: territory claimed by rule over the real continent,
## resources settled day by day, contested ground pressed until
## it changes hands, and rival pressure that can ignite into
## open conflict and bleed both sides until a truce roll ends
## it. Every draw is a pure function of (world seed, day,
## faction), so a reload can never reroll the world's politics.

const ORDER := ["faction.azure_cloud", "faction.market_league", "faction.watch", "faction.hollow_moon"]
const PRESS_DAYS := 3
const CONFLICT_IGNITE := 0.02
const CONFLICT_TRUCE := 0.06


## Who claims a region, by each power's own rule. Overlaps are
## the world's contested ground.
static func claims_for(region: Dictionary, continent: Dictionary) -> Array:
	var out: Array = []
	var index := int(region.get("index", -1))
	var terrain := String(region.get("terrain", ""))
	var tier := int(region.get("tier", 1))
	var capital_index := -1
	for value in (continent.get("regions", []) as Array):
		if bool((value as Dictionary).get("capital", false)):
			capital_index = int((value as Dictionary).get("index", -1))
	var neighbours: Array = region.get("neighbours", [])
	if bool(region.get("capital", false)) or neighbours.has(capital_index):
		out.append("faction.azure_cloud")
	if bool(region.get("capital", false)) or terrain == "coast":
		out.append("faction.market_league")
	if tier <= 2:
		out.append("faction.watch")
	if tier >= 4 or terrain == "marsh":
		out.append("faction.hollow_moon")
	# The seated house claims its own ground (W10): the twelve
	# enter the claim war at their seats, pressing with the
	# standing law — but initial control stays with the four,
	# so a sect must win its seat, not inherit it.
	var assignments := SectSeats.assignments(continent)
	for sect_id in assignments.keys():
		if int((assignments[sect_id] as Dictionary).get("index", -1)) == index:
			out.append(String(sect_id))
	return out


## A claimant's weight in the press: the four carry ledgers;
## a seated house presses with the strength of its seat.
static func _power_of(powers: Dictionary, id: String) -> int:
	if powers.has(id):
		return int((powers[id] as Dictionary).get("power", 0))
	if id.begins_with("sect."):
		return 55
	return 0


static func initial(day: int, continent: Dictionary) -> Dictionary:
	var control: Dictionary = {}
	var claims: Dictionary = {}
	for value in (continent.get("regions", []) as Array):
		var region: Dictionary = value
		var index := int(region.get("index", -1))
		var claimed := claims_for(region, continent)
		claims[index] = claimed
		for faction_id in ORDER:
			if claimed.has(faction_id):
				control[index] = faction_id
				break
	var powers: Dictionary = {}
	for faction_id in ORDER:
		powers[faction_id] = {"power": 50, "wealth": 120, "influence": 30}
	return {"day": day, "control": control, "claims": claims, "powers": powers,
		"press": {}, "conflicts": []}


static func sanitize(raw: Variant, day: int, continent: Dictionary) -> Dictionary:
	var out := initial(day, continent)
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var source: Dictionary = raw
	out["day"] = int(source.get("day", day))
	var raw_control: Dictionary = source.get("control", {})
	for key in (out["control"] as Dictionary).keys():
		var raw_key: Variant = key if raw_control.has(key) else str(key)
		var raw_value: Variant = raw_control.get(raw_key, "")
		if typeof(raw_value) == TYPE_STRING and (ORDER.has(raw_value) \
				or (String(raw_value).begins_with("sect.") and not Sects.sect(String(raw_value)).is_empty())):
			(out["control"] as Dictionary)[key] = raw_value
	var raw_powers: Dictionary = source.get("powers", {})
	for faction_id in ORDER:
		if raw_powers.has(faction_id):
			var entry: Dictionary = raw_powers[faction_id]
			(out["powers"] as Dictionary)[faction_id] = {
				"power": clampi(int(entry.get("power", 50)), 0, 130),
				"wealth": clampi(int(entry.get("wealth", 120)), -100, 2000),
				"influence": clampi(int(entry.get("influence", 30)), 0, 130),
			}
	var conflicts: Array = []
	for pair in source.get("conflicts", []):
		if typeof(pair) == TYPE_ARRAY and (pair as Array).size() == 2:
			var a := String(pair[0])
			var b := String(pair[1])
			if ORDER.has(a) and ORDER.has(b) and a != b:
				conflicts.append([a, b] if a < b else [b, a])
	out["conflicts"] = conflicts
	var press: Dictionary = source.get("press", {})
	for key in press.keys():
		(out["press"] as Dictionary)[key] = clampi(int(press[key]), 0, PRESS_DAYS)
	return out


static func controller_of(state: Dictionary, region_index: int) -> String:
	return String((state.get("control", {}) as Dictionary).get(region_index, ""))


static func regions_held(state: Dictionary, faction_id: String) -> int:
	var count := 0
	for key in (state.get("control", {}) as Dictionary).keys():
		if String((state["control"] as Dictionary)[key]) == faction_id:
			count += 1
	return count


static func price_factor(state: Dictionary, region_index: int) -> float:
	match controller_of(state, region_index):
		"faction.market_league":
			return 0.95
		"faction.hollow_moon":
			return 1.05
	return 1.0


static func settle_days(state: Dictionary, to_day: int, world_seed: int, continent: Dictionary) -> Dictionary:
	var next := state.duplicate(true)
	var events: Array = []
	var from_day := int(next.get("day", to_day))
	if to_day <= from_day:
		return {"state": next, "events": events}
	for day in range(from_day + 1, to_day + 1):
		_settle_day(next, day, world_seed, continent, events)
	next["day"] = to_day
	while events.size() > 6:
		events.pop_front()
	return {"state": next, "events": events}


static func _settle_day(state: Dictionary, day: int, world_seed: int, continent: Dictionary, events: Array) -> void:
	var control: Dictionary = state["control"]
	var claims: Dictionary = state["claims"]
	var powers: Dictionary = state["powers"]
	var tiers: Dictionary = {}
	for value in (continent.get("regions", []) as Array):
		tiers[int((value as Dictionary).get("index", -1))] = int((value as Dictionary).get("tier", 1))
	# Resources: held land pays, armies cost, and standing in the
	# world drifts toward what a power actually holds.
	for faction_id in ORDER:
		var entry: Dictionary = powers[faction_id]
		var held := regions_held(state, faction_id)
		var income := 0
		for key in control.keys():
			if String(control[key]) == faction_id:
				income += 2 + int(tiers.get(int(key), 1))
		entry["wealth"] = clampi(int(entry["wealth"]) + income - 6, -100, 2000)
		var power_target := clampf(18.0 + float(held) * 6.0 + float(entry["wealth"]) / 25.0, 5.0, 120.0)
		entry["power"] = int(round(float(entry["power"]) + clampf(power_target - float(entry["power"]), -1.0, 1.0)))
		var influence_target := clampf(22.0 + float(held) * 5.0, 0.0, 120.0)
		entry["influence"] = int(round(float(entry["influence"]) + clampf(influence_target - float(entry["influence"]), -1.0, 1.0)))
		powers[faction_id] = entry
	# Contested ground: the strongest challenger presses the
	# holder; three pressed days change the hand on the map.
	var press: Dictionary = state["press"]
	for key in claims.keys():
		var claimed: Array = claims[key]
		if claimed.size() < 2:
			continue
		var holder := String(control.get(key, ""))
		var challenger := ""
		var best_power := -1
		for faction_id in claimed:
			if String(faction_id) == holder:
				continue
			var p := _power_of(powers, String(faction_id))
			if p > best_power:
				best_power = p
				challenger = String(faction_id)
		if challenger == "":
			continue
		var r := Rng.stream_from(world_seed, "faction_press", day * 13 + int(key))
		var attack := best_power + r.randi_range(0, 20)
		var defense := _power_of(powers, holder) + 10 + r.randi_range(0, 20)
		var press_key := "%d|%s" % [int(key), challenger]
		if attack > defense:
			press[press_key] = int(press.get(press_key, 0)) + 1
			if int(press[press_key]) >= PRESS_DAYS:
				control[key] = challenger
				press.erase(press_key)
				events.append("%s takes the %s from %s." % [
					_faction_name(challenger), _region_name(continent, int(key)), _faction_name(holder)])
		else:
			press.erase(press_key)
	state["press"] = press
	# Rival pressure ignites; open conflict bleeds; truces end it.
	var conflicts: Array = state["conflicts"]
	for a in ORDER:
		for b in (Factions.faction(a).get("rivals", []) as Array):
			var rival := String(b)
			if a >= rival or not ORDER.has(rival):
				continue
			var pair: Array = [a, rival]
			var r := Rng.stream_from(world_seed, "faction_conflict", day * 17 + (a + rival).hash())
			if conflicts.has(pair):
				if r.randf() < CONFLICT_TRUCE:
					conflicts.erase(pair)
					events.append("%s and %s swear a truce." % [_faction_name(a), _faction_name(rival)])
				else:
					for faction_id in pair:
						var entry: Dictionary = powers[faction_id]
						entry["wealth"] = maxi(-100, int(entry["wealth"]) - 3)
						entry["power"] = maxi(0, int(entry["power"]) - 1)
						powers[faction_id] = entry
			elif _share_contested(state, a, rival) and r.randf() < CONFLICT_IGNITE:
				conflicts.append(pair)
				events.append("%s and %s are openly at war." % [_faction_name(a), _faction_name(rival)])
	state["conflicts"] = conflicts
	state["control"] = control
	state["powers"] = powers


static func _share_contested(state: Dictionary, a: String, b: String) -> bool:
	for key in (state.get("claims", {}) as Dictionary).keys():
		var claimed: Array = (state["claims"] as Dictionary)[key]
		if claimed.has(a) and claimed.has(b):
			return true
	return false


static func _faction_name(faction_id: String) -> String:
	if faction_id.begins_with("sect."):
		return String(Sects.sect(faction_id).get("name", faction_id))
	return String(Factions.faction(faction_id).get("name", faction_id))


static func _region_name(continent: Dictionary, index: int) -> String:
	var region := Continent.region_by_index(continent, index)
	return String(region.get("name", "a borderland"))

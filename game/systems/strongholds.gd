class_name Strongholds
extends RefCounted
## Bandit strongholds (Open-World W7).
##
## Bandits used to be a word in a crisis table. Now the Bandit
## Confederation holds ground: a stockade in every deep region,
## with a strength that grows while it stands, raids against
## the towns in reach, and a memory of being cleared — the
## clearing persists, the roads stay safer for it, and after
## thirty days the confederation creeps back.
##
## Sites are derived from the continent like dens and veins;
## the ledger (who holds, how strongly, when cleared) is the
## small saved part, in Game.stronghold_states.

const REOCCUPY_DAYS := 30
const RAID_MIN_STRENGTH := 50
const RAID_CHANCE := 0.12
const SETTLE_CAP := 60
const NAME_TAILS := ["Stockade", "Palisade", "Redoubt", "Warren"]


## One stronghold per region of tier 3 or deeper, never the
## capital's own ground. {id, region_index, name, position}.
static func sites(continent: Dictionary, seed_value: int) -> Array:
	var out: Array = []
	for region_value in (continent.get("regions", []) as Array):
		var region: Dictionary = region_value
		if bool(region.get("capital", false)) or int(region.get("tier", 1)) < 3:
			continue
		var index := int(region.get("index", -1))
		if index < 0:
			continue
		var r := Rng.stream_from(seed_value, "stronghold", index)
		out.append({
			"id": "stronghold.%d" % index,
			"region_index": index,
			"region_name": String(region.get("name", "The Wilds")),
			"name": "%s %s" % [String(region.get("name", "The Wilds")), NAME_TAILS[r.randi_range(0, NAME_TAILS.size() - 1)]],
			"position": _position_for(region, seed_value),
		})
	return out


static func _position_for(region: Dictionary, seed_value: int) -> Vector2:
	var index := int(region.get("index", -1))
	var r := Rng.stream_from(seed_value, "stronghold_pos", index)
	var origin := Continent.chunk_origin(region["coord"])
	var local := Vector2i(3 + r.randi_range(0, 5), 3 + r.randi_range(0, 5))
	var tries: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1),
		Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]
	for step in tries:
		var candidate := origin + local + step
		var centre_tile := Vector2i(
			int((float(candidate.x) * Continent.CHUNK_PX + 512.0) / 32.0),
			int((float(candidate.y) * Continent.CHUNK_PX + 512.0) / 32.0))
		if not ChunkGen.ground_water_at_tile(centre_tile, seed_value):
			local += step
			break
	return Vector2(origin + local) * Continent.CHUNK_PX + Vector2(512, 512)


static func site_for_region(sites_list: Array, region_index: int) -> Dictionary:
	for site_value in sites_list:
		var site: Dictionary = site_value
		if int(site.get("region_index", -1)) == region_index:
			return site
	return {}


static func initial(day: int, sites_list: Array, continent: Dictionary) -> Dictionary:
	var holds: Dictionary = {}
	for site_value in sites_list:
		var site: Dictionary = site_value
		var region := Continent.region_by_index(continent, int(site["region_index"]))
		holds[String(site["id"])] = {
			"cleared_day": -1,
			"strength": mini(100, 20 + 10 * int(region.get("tier", 3))),
		}
	return {"day": day, "holds": holds}


static func sanitize(raw: Variant, day: int, sites_list: Array, continent: Dictionary) -> Dictionary:
	var out := initial(day, sites_list, continent)
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	out["day"] = clampi(int((raw as Dictionary).get("day", day)), 0, day)
	var saved: Dictionary = (raw as Dictionary).get("holds", {})
	if typeof(saved) != TYPE_DICTIONARY:
		return out
	var holds: Dictionary = out["holds"]
	for id_value in holds.keys():
		var record: Variant = (saved as Dictionary).get(id_value, {})
		if typeof(record) != TYPE_DICTIONARY:
			continue
		(holds[id_value] as Dictionary)["cleared_day"] = clampi(int((record as Dictionary).get("cleared_day", -1)), -1, day)
		(holds[id_value] as Dictionary)["strength"] = clampi(int((record as Dictionary).get("strength", 0)), 0, 100)
	return out


static func record_for(state: Dictionary, id: String) -> Dictionary:
	return (state.get("holds", {}) as Dictionary).get(id, {})


## A hold stands unless it was cleared within the last
## REOCCUPY_DAYS days. A hold with no record stands (the
## derived default: the confederation was always there).
static func is_active(state: Dictionary, id: String, day: int) -> bool:
	var record := record_for(state, id)
	if record.is_empty():
		return true
	var cleared := int(record.get("cleared_day", -1))
	if cleared < 0:
		return true
	return day - cleared >= REOCCUPY_DAYS


## The daily ledger: strength grows while a hold stands, a
## cleared hold is reoccupied when its thirty days run out,
## and strong holds raid. Returns {state, events, raids} —
## raids carry region indices for Main to land on the towns.
static func settle_days(state: Dictionary, day: int, seed_value: int, sites_list: Array) -> Dictionary:
	var out: Dictionary = state.duplicate(true)
	var events: Array = []
	var raids: Array = []
	var from := int(out.get("day", day))
	var steps := mini(maxi(day - from, 0), SETTLE_CAP)
	for step in steps:
		_settle_one(out, from + step + 1, seed_value, sites_list, events, raids)
	out["day"] = from + steps
	return {"state": out, "events": events, "raids": raids}


static func _settle_one(state: Dictionary, day: int, seed_value: int,
		sites_list: Array, events: Array, raids: Array) -> void:
	var holds: Dictionary = state.get("holds", {})
	for site_value in sites_list:
		var site: Dictionary = site_value
		var id := String(site["id"])
		var record: Dictionary = holds.get(id, {"cleared_day": -1, "strength": 30})
		var cleared := int(record.get("cleared_day", -1))
		if cleared >= 0 and day - cleared == REOCCUPY_DAYS:
			record["cleared_day"] = -1
			record["strength"] = 15
			holds[id] = record
			events.append("Bandits reoccupy the %s." % String(site["name"]))
			continue
		if cleared >= 0:
			continue
		record["strength"] = mini(100, int(record.get("strength", 0)) + 2)
		holds[id] = record
		if int(record["strength"]) >= RAID_MIN_STRENGTH:
			var rng := Rng.stream_from(seed_value, "stronghold_raid", day, id.hash())
			if rng.randf() < RAID_CHANCE:
				raids.append(int(site["region_index"]))
				events.append("Bandits out of the %s raid the %s country." % [
					String(site["name"]), String(site.get("region_name", "nearby"))])

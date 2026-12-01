class_name Ecology
extends RefCounted
## Beast territories and ecology (Open-World W5).
##
## Kills used to be a tally that changed nothing: a species could
## be hunted forever and turn up forever. Now every wild kill
## presses the population of its species in its region, and the
## pressure grades into bands — thriving, pressed, scarce, gone —
## that thin the spawns, enrich the cores of the scarce, and,
## given time and a thriving neighbour, let a gone species drift
## back. Pressure decays on its own: leave a place alone and its
## wilds recover.
##
## State is a small record per (region, species): how much
## pressure, and when it was last touched. Bands are derived
## from that on read, decay included, so nothing goes stale.

const BANDS := ["thriving", "pressed", "scarce", "gone"]
const SETTLE_CAP := 60


static func initial(day: int) -> Dictionary:
	return {"day": day, "pressures": {}}


static func sanitize(raw: Variant, day: int) -> Dictionary:
	var out := initial(day)
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	out["day"] = clampi(int((raw as Dictionary).get("day", day)), 0, day)
	var saved: Dictionary = (raw as Dictionary).get("pressures", {})
	if typeof(saved) != TYPE_DICTIONARY:
		return out
	var pressures: Dictionary = out["pressures"]
	for key_value in (saved as Dictionary).keys():
		var record: Variant = (saved as Dictionary)[key_value]
		if typeof(record) != TYPE_DICTIONARY:
			continue
		pressures[String(key_value)] = {
			"k": clampi(int((record as Dictionary).get("k", 0)), 0, 999),
			"day": clampi(int((record as Dictionary).get("day", day)), 0, day),
		}
	return out


## The region a world position stands in, or -1 off the map.
static func region_at(world_pos: Vector2, seed_value: int) -> int:
	var chunk := Vector2i(floori(world_pos.x / Continent.CHUNK_PX), floori(world_pos.y / Continent.CHUNK_PX))
	var cell := Continent.cell_for_chunk(chunk)
	var continent := Biome.continent_for(seed_value)
	for region_value in (continent.get("regions", []) as Array):
		var region: Dictionary = region_value
		if (region.get("coord", Vector2i(-99, -99)) as Vector2i) == cell:
			return int(region.get("index", -1))
	return -1


static func _key(region_index: int, species_key: String) -> String:
	return "%d|%s" % [region_index, species_key]


## Pressure as it stands today: every two idle days forgive one.
static func pressure_at(state: Dictionary, region_index: int, species_key: String, day: int) -> int:
	var pressures: Dictionary = state.get("pressures", {})
	var record: Variant = pressures.get(_key(region_index, species_key), {})
	if typeof(record) != TYPE_DICTIONARY:
		return 0
	var stored := int((record as Dictionary).get("k", 0))
	var idle := maxi(0, day - int((record as Dictionary).get("day", day)))
	return maxi(0, stored - idle / 2)


static func band_for_pressure(pressure: int) -> String:
	if pressure >= 17:
		return "gone"
	if pressure >= 10:
		return "scarce"
	if pressure >= 5:
		return "pressed"
	return "thriving"


static func band(state: Dictionary, region_index: int, species_key: String, day: int) -> String:
	return band_for_pressure(pressure_at(state, region_index, species_key, day))


## One wild kill, recorded against its region's population.
static func record_kill(state: Dictionary, region_index: int, species_key: String, day: int) -> void:
	if region_index < 0 or species_key == "":
		return
	var pressures: Dictionary = state.get("pressures", {})
	if pressures.is_empty() and not state.has("pressures"):
		state["pressures"] = pressures
	pressures[_key(region_index, species_key)] = {
		"k": pressure_at(state, region_index, species_key, day) + 1,
		"day": day,
	}


## Dens: one per region whose centre biome has a resident beast —
## the species with the highest base weight on that ground —
## anchored dry like the towns and veins. {id, region_index,
## species_id, position}.
static func dens(continent: Dictionary, seed_value: int, biomes: Array, beasts: Array) -> Array:
	var out: Array = []
	for region_value in (continent.get("regions", []) as Array):
		var region: Dictionary = region_value
		var index := int(region.get("index", -1))
		if index < 0:
			continue
		var centre_chunk: Vector2i = Continent.chunk_origin(region["coord"]) + Vector2i(6, 6)
		var biome_id := Biome.for_chunk(centre_chunk, seed_value)
		var species_id := ""
		var best := 0
		for beast_value in beasts:
			var beast: Dictionary = beast_value
			var weights: Dictionary = beast.get("biomes", {})
			var weight := int(weights.get(biome_id, 0))
			if weight > best:
				best = weight
				species_id = String(beast.get("id", ""))
		if species_id == "":
			continue
		out.append({
			"id": "den.%d" % index,
			"region_index": index,
			"species_id": species_id,
			"position": _den_position(region, seed_value),
		})
	return out


static func _den_position(region: Dictionary, seed_value: int) -> Vector2:
	var index := int(region.get("index", -1))
	var r := Rng.stream_from(seed_value, "den", index)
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


## The daily word: a gone beast species drifts back from a
## thriving neighbour, sometimes. Returns {state, events};
## beast_names maps species id to its display name.
static func settle_days(state: Dictionary, day: int, seed_value: int,
		continent: Dictionary, beast_names: Dictionary) -> Dictionary:
	var out: Dictionary = state.duplicate(true)
	var events: Array = []
	var from := int(out.get("day", day))
	var steps := mini(maxi(day - from, 0), SETTLE_CAP)
	for step in steps:
		_settle_one(out, from + step + 1, seed_value, continent, beast_names, events)
	out["day"] = from + steps
	return {"state": out, "events": events}


static func _settle_one(state: Dictionary, day: int, seed_value: int,
		continent: Dictionary, beast_names: Dictionary, events: Array) -> void:
	var pressures: Dictionary = state.get("pressures", {})
	for key_value in pressures.keys():
		var key := String(key_value)
		var parts := key.split("|")
		if parts.size() != 2 or not parts[1].begins_with("beast."):
			continue
		var region_index := int(parts[0])
		var species_key := parts[1]
		if band(state, region_index, species_key, day) != "gone":
			continue
		var region := Continent.region_by_index(continent, region_index)
		var rng := Rng.stream_from(seed_value, "ecology", day, key.hash())
		if rng.randf() >= 0.25:
			continue
		for neighbour_value in (region.get("neighbours", []) as Array):
			var neighbour := int(neighbour_value)
			var neighbour_band := band(state, neighbour, species_key, day)
			if neighbour_band == "thriving" or neighbour_band == "pressed":
				pressures[key] = {"k": 10, "day": day}
				events.append("%s drift back into %s." % [
					String(beast_names.get(species_key, species_key)), String(region.get("name", "the wilds"))])
				break

class_name SpiritVeins
extends RefCounted
## Spirit veins (Open-World W4): placed sites of power.
##
## Before this pass "spirit vein" survived only as the mine POI's
## label and qi_density as a biome scalar. Now a vein is a place:
## derived per region where the ground runs rich, graded 1-3 by
## that richness, held by the sect seated in its region, and
## settled day by day in the same pattern as the other world
## systems. A flowing vein feeds its holder's treasury and
## deepens meditation on its ground; a contested vein drains;
## a drained vein pays nothing and deepens nothing until it
## recovers. When a holder falls, the vein changes hands — that
## is what contest means at the simulation's level; the player's
## own claim comes with the diplomacy bridge (W10).

const MIN_DENSITY := 1.15
const SETTLE_CAP := 60
const FLOWS := ["flowing", "contested", "drained"]


## Every vein the world holds, as a pure function of
## (continent, seed): id, region, world position, grade.
static func sites(continent: Dictionary, seed_value: int, biomes: Array) -> Array:
	var out: Array = []
	for region_value in (continent.get("regions", []) as Array):
		var region: Dictionary = region_value
		var index := int(region.get("index", -1))
		if index < 0:
			continue
		var centre_chunk: Vector2i = Continent.chunk_origin(region["coord"]) + Vector2i(6, 6)
		var density := Biome.qi_density(_biome_by_id(biomes, Biome.for_chunk(centre_chunk, seed_value)))
		if density < MIN_DENSITY:
			continue
		var grade := 1
		if density >= 1.45:
			grade = 3
		elif density >= 1.25:
			grade = 2
		out.append({
			"id": "vein.%d" % index,
			"region_index": index,
			"region_name": String(region.get("name", "")),
			"position": _position_for(region, seed_value),
			"grade": grade,
		})
	return out


static func _biome_by_id(biomes: Array, id: String) -> Dictionary:
	for value in biomes:
		var biome: Dictionary = value
		if String(biome.get("id", "")) == id:
			return biome
	return {}


static func _position_for(region: Dictionary, seed_value: int) -> Vector2:
	var index := int(region.get("index", -1))
	var r := Rng.stream_from(seed_value, "vein", index)
	var origin := Continent.chunk_origin(region["coord"])
	var local := Vector2i(4 + r.randi_range(0, 3), 4 + r.randi_range(0, 3))
	# A vein never rises in a river or lake: step to the nearest
	# dry anchor chunk, the town anchor's discipline.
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


static func initial(day: int, continent: Dictionary, seed_value: int, biomes: Array) -> Dictionary:
	var assignments := SectSeats.assignments(continent)
	var seated: Dictionary = {}
	for sect_value in assignments.keys():
		var region: Dictionary = assignments[sect_value]
		seated[int(region.get("index", -1))] = String(sect_value)
	var veins: Dictionary = {}
	for site_value in sites(continent, seed_value, biomes):
		var site: Dictionary = site_value
		veins[String(site["id"])] = {
			"holder": String(seated.get(int(site["region_index"]), "")),
			"flow": "flowing",
			"richness": 50 + 15 * int(site["grade"]),
		}
	return {"day": day, "veins": veins}


static func sanitize(raw: Variant, day: int, continent: Dictionary, seed_value: int, biomes: Array) -> Dictionary:
	var fresh := initial(day, continent, seed_value, biomes)
	if typeof(raw) != TYPE_DICTIONARY:
		return fresh
	var saved: Dictionary = (raw as Dictionary).get("veins", {})
	if typeof(saved) != TYPE_DICTIONARY:
		return fresh
	var veins: Dictionary = fresh["veins"]
	for id_value in veins.keys():
		var id := String(id_value)
		var record: Dictionary = veins[id]
		var kept: Variant = (saved as Dictionary).get(id, {})
		if typeof(kept) != TYPE_DICTIONARY:
			continue
		var holder := String((kept as Dictionary).get("holder", record["holder"]))
		record["holder"] = holder if holder == "" or not Sects.sect(holder).is_empty() else ""
		var flow := String((kept as Dictionary).get("flow", record["flow"]))
		record["flow"] = flow if FLOWS.has(flow) else "flowing"
		record["richness"] = clampi(int((kept as Dictionary).get("richness", record["richness"])), 0, 100)
	fresh["day"] = clampi(int((raw as Dictionary).get("day", day)), 0, day)
	return fresh


## One day at a time, catch-up capped like the other sims.
## Returns {state, events, income} — income maps sect id to the
## stones its veins paid today, for Main to lay on the treasury.
static func settle_days(state: Dictionary, day: int, seed_value: int,
		continent: Dictionary, biomes: Array, sect_world: Dictionary) -> Dictionary:
	var out: Dictionary = state.duplicate(true)
	var events: Array = []
	var income: Dictionary = {}
	var site_grades: Dictionary = {}
	for site_value in sites(continent, seed_value, biomes):
		var site: Dictionary = site_value
		site_grades[String(site["id"])] = int(site["grade"])
	var from := int(out.get("day", day))
	var steps := mini(maxi(day - from, 0), SETTLE_CAP)
	for step in steps:
		_settle_one(out, site_grades, sect_world, events, income)
	out["day"] = from + steps
	return {"state": out, "events": events, "income": income}


static func _settle_one(state: Dictionary, site_grades: Dictionary,
		sect_world: Dictionary, events: Array, income: Dictionary) -> void:
	var veins: Dictionary = state.get("veins", {})
	for id_value in veins.keys():
		var id := String(id_value)
		var record: Dictionary = veins[id]
		var grade := int(site_grades.get(id, 1))
		var holder := String(record.get("holder", ""))
		# A fallen house holds nothing: its vein passes to the
		# strongest sect at war with it, or goes wild.
		if holder != "" and SectWorld.is_fallen(sect_world, holder):
			var heir := ""
			var best := -1
			for rival_value in SectWorld.warring_with(sect_world, holder):
				var rival := String(rival_value)
				var strength := int(((sect_world.get("sects", {}) as Dictionary).get(rival, {}) as Dictionary).get("strength", 0))
				if strength > best:
					best = strength
					heir = rival
			events.append("A fallen house's vein changes hands — %s is fallen." % String(Sects.sect(holder).get("name", holder)))
			holder = heir
			record["holder"] = holder
		var at_war := holder != "" and not SectWorld.warring_with(sect_world, holder).is_empty()
		var richness := int(record.get("richness", 0))
		var flow := "flowing"
		if richness <= 0:
			flow = "drained"
		elif at_war:
			flow = "contested"
		match flow:
			"flowing":
				richness = mini(100, richness + 2)
			"contested":
				richness = maxi(0, richness - 3)
			"drained":
				richness = mini(100, richness + 1)
		var was := String(record.get("flow", "flowing"))
		if flow != was:
			if flow == "drained":
				events.append("A spirit vein runs dry under %s." % (
					String(Sects.sect(holder).get("name", "no banner")) if holder != "" else "an open sky"))
			elif was == "drained":
				events.append("A spirit vein flows again.")
		record["flow"] = flow
		record["richness"] = richness
		if holder != "" and flow != "drained":
			var paid := grade * 3 if flow == "flowing" else grade
			income[holder] = int(income.get(holder, 0)) + paid


static func record_for(state: Dictionary, id: String) -> Dictionary:
	var veins: Variant = state.get("veins", {})
	if typeof(veins) != TYPE_DICTIONARY:
		return {}
	var record: Variant = (veins as Dictionary).get(id, {})
	return (record as Dictionary) if typeof(record) == TYPE_DICTIONARY else {}


## How much deeper meditation runs on a vein's ground: a
## flowing vein deepens the sitting by a quarter per grade, a
## contested vein by less than half that, a drained vein not
## at all.
static func meditation_factor(record: Dictionary, grade: int) -> float:
	if record.is_empty():
		return 1.0
	match String(record.get("flow", "flowing")):
		"flowing":
			return 1.0 + 0.25 * float(grade)
		"contested":
			return 1.0 + 0.10 * float(grade)
		"drained":
			return 1.0
	return 1.0

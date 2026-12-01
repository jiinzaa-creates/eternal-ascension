class_name Occurrences
extends RefCounted
## Occurrences: things that happen in the world, with actors.
##
## The tidings (WorldEvents) are weather - calendar modifiers
## that wash over everyone. An occurrence is an event: a named
## species floods a named region, a named sect sends a party
## into a named realm, a caravan crowds a named town. One runs
## at a time; each is a pure function of (world seed, day), so
## the world the player returns to is the world that would
## have been.

const START_CHANCE := 0.25
const INCURSION_GOAL := 4
const INCURSION_REWARD := 100


static func sanitize(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	var source: Dictionary = raw
	var kind := String(source.get("kind", ""))
	if kind != "incursion" and kind != "expedition" and kind != "caravan" \
			and kind != "master" and kind != "crisis" and kind != "tribulation":
		return {}
	return {
		"kind": kind,
		"region_index": int(source.get("region_index", -1)),
		"species_id": String(source.get("species_id", "")),
		"sect_id": String(source.get("sect_id", "")),
		"rival_id": String(source.get("rival_id", "")),
		"family": String(source.get("family", "")),
		"started_day": int(source.get("started_day", 0)),
		"ends_day": int(source.get("ends_day", 0)),
		"progress": clampi(int(source.get("progress", 0)), 0, 99),
	}


## Today's decision: most days nothing begins. When something
## does, its actors are drawn from the living world - a region
## of the real continent, a species from the roster, a sect
## that still stands.
static func roll_start(day: int, world_seed: int, continent: Dictionary, sect_world: Dictionary) -> Dictionary:
	var gate := Rng.stream_from(world_seed, "occurrence", day * 7)
	if gate.randf() >= START_CHANCE:
		return {}
	var regions: Array = continent.get("regions", [])
	if regions.is_empty():
		return {}
	var pick := Rng.stream_from(world_seed, "occurrence_kind", day * 7)
	var kind_roll := pick.randf()
	if kind_roll < 0.32:
		var region: Dictionary = regions[pick.randi_range(0, regions.size() - 1)]
		var beasts: Array = DB.spirit_beasts
		if beasts.is_empty():
			return {}
		var species: Dictionary = beasts[pick.randi_range(0, beasts.size() - 1)]
		return {"kind": "incursion", "region_index": int(region.get("index", -1)),
			"species_id": String(species.get("id", "")), "sect_id": "", "rival_id": "", "family": "",
			"started_day": day, "ends_day": day + 3, "progress": 0}
	if kind_roll < 0.40:
		# A stranger attempts a breakthrough in the wilds (W8).
		var wild_region: Dictionary = regions[pick.randi_range(0, regions.size() - 1)]
		return {"kind": "tribulation", "region_index": int(wild_region.get("index", -1)),
			"species_id": "", "sect_id": "", "rival_id": "", "family": "",
			"started_day": day, "ends_day": day + 2, "progress": 0}
	var standing: Array = []
	for value in Sects.sects():
		var sect_entry: Dictionary = value
		var sect_key := String(sect_entry.get("id", ""))
		if not SectWorld.is_fallen(sect_world, sect_key):
			standing.append(sect_key)
	if kind_roll < 0.65:
		if standing.is_empty():
			return {}
		var families := HiddenRealms.families()
		return {"kind": "expedition", "region_index": -1, "species_id": "",
			"sect_id": String(standing[pick.randi_range(0, standing.size() - 1)]), "rival_id": "",
			"family": String(families[pick.randi_range(0, families.size() - 1)].get("id", "")) if not families.is_empty() else "",
			"started_day": day, "ends_day": day + 3, "progress": 0}
	var region: Dictionary = regions[pick.randi_range(0, regions.size() - 1)]
	if kind_roll < 0.80:
		return {"kind": "caravan", "region_index": int(region.get("index", -1)),
			"species_id": "", "sect_id": "", "rival_id": "", "family": "",
			"started_day": day, "ends_day": day + 2, "progress": 0}
	if kind_roll < 0.90:
		if standing.is_empty():
			return {}
		return {"kind": "master", "region_index": int(region.get("index", -1)),
			"species_id": "", "sect_id": String(standing[pick.randi_range(0, standing.size() - 1)]),
			"rival_id": "", "family": "",
			"started_day": day, "ends_day": day + 3, "progress": 0}
	if standing.size() < 2:
		return {}
	var first := pick.randi_range(0, standing.size() - 1)
	var second := pick.randi_range(0, standing.size() - 1)
	if second == first:
		second = (first + 1) % standing.size()
	return {"kind": "crisis", "region_index": int(region.get("index", -1)),
		"species_id": "", "sect_id": String(standing[first]), "rival_id": String(standing[second]),
		"family": "", "started_day": day, "ends_day": day + 3, "progress": 0}


## Where a tribulation occurrence breaks open (W8): a dry
## place in its region, derived from the seed and the day it
## began — the same ground for everyone who comes looking.
static func tribulation_site(continent: Dictionary, world_seed: int, state: Dictionary) -> Vector2:
	var region := Continent.region_by_index(continent, int(state.get("region_index", -1)))
	if region.is_empty():
		return Vector2.ZERO
	var r := Rng.stream_from(world_seed, "tribulation", int(state.get("started_day", 0)))
	var origin := Continent.chunk_origin(region["coord"])
	var local := Vector2i(2 + r.randi_range(0, 7), 2 + r.randi_range(0, 7))
	var tries: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1),
		Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1)]
	for step in tries:
		var candidate := origin + local + step
		var centre_tile := Vector2i(
			int((float(candidate.x) * Continent.CHUNK_PX + 512.0) / 32.0),
			int((float(candidate.y) * Continent.CHUNK_PX + 512.0) / 32.0))
		if not ChunkGen.ground_water_at_tile(centre_tile, world_seed):
			local += step
			break
	return Vector2(origin + local) * Continent.CHUNK_PX + Vector2(512, 512)


## What the end of an occurrence does. Expeditions move real
## sect numbers; the rest simply pass, and say so.
static func resolve(state: Dictionary, world_seed: int) -> Dictionary:
	var kind := String(state.get("kind", ""))
	if kind == "expedition":
		var r := Rng.stream_from(world_seed, "expedition_fate", int(state.get("started_day", 0)) * 11)
		if r.randf() < 0.6:
			return {"sect_id": String(state.get("sect_id", "")), "strength": 3, "treasury": 40,
				"line": "returns laden with the realm's yield"}
		return {"sect_id": String(state.get("sect_id", "")), "strength": -4, "treasury": 0,
			"line": "returns diminished, its party half the size it left"}
	if kind == "incursion":
		# Unbroken at its end, an incursion overruns (W8): the
		# region's town pays. Main lands the consequence.
		return {"sect_id": "", "strength": 0, "treasury": 0, "line": "breaks up and scatters",
			"overrun": int(state.get("progress", 0)) < INCURSION_GOAL}
	if kind == "master":
		return {"sect_id": String(state.get("sect_id", "")), "strength": 4, "treasury": 0,
			"line": "departs, his teaching left behind"}
	if kind == "crisis":
		return {"sect_id": String(state.get("sect_id", "")), "strength": -3, "treasury": -30,
			"rival_id": String(state.get("rival_id", "")), "rival_strength": -2, "rival_treasury": -30,
			"line": "burns itself out"}
	return {"sect_id": "", "strength": 0, "treasury": 0, "line": "moves on"}


static func price_factor(state: Dictionary, region_index: int) -> float:
	if int(state.get("region_index", -2)) != region_index:
		return 1.0
	if String(state.get("kind", "")) == "caravan":
		return 0.85
	if String(state.get("kind", "")) == "crisis":
		return 1.15
	return 1.0


static func spawn_bonus(state: Dictionary, region_index: int) -> int:
	if int(state.get("region_index", -2)) != region_index:
		return 0
	if String(state.get("kind", "")) == "incursion":
		return 6
	if String(state.get("kind", "")) == "master":
		return -3
	return 0


static func incursion_species(state: Dictionary, region_index: int) -> String:
	if String(state.get("kind", "")) == "incursion" and int(state.get("region_index", -2)) == region_index:
		return String(state.get("species_id", ""))
	return ""

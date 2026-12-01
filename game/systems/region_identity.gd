class_name RegionIdentity
extends RefCounted
## What a region *is*, beyond its generated record.
##
## The continent generator gives every region a terrain, a tier and a
## name drawn from one flat pool. This layer gives the same region an
## authored identity — a terrain-true name, an epithet, a landmark, a
## signature resource, a danger character, and (from the living faction
## state) a dominant power — all as pure functions of the region record
## and data, so nothing about identity needs saving: the same world
## always grows the same identities.
##
## The tables live in `data/region_identity.json`. Consumers: Continent
## (naming), Main (discovery toast, journal, map extras), WorldMap.

const DATA_PATH := "res://data/region_identity.json"

static var _cache: Dictionary = {}
static var _loaded := false


static func _data() -> Dictionary:
	if _loaded:
		return _cache
	_loaded = true
	_cache = {}
	if FileAccess.file_exists(DATA_PATH):
		var text := FileAccess.get_file_as_string(DATA_PATH)
		var parsed: Variant = JSON.parse_string(text)
		if typeof(parsed) == TYPE_DICTIONARY:
			_cache = parsed
	return _cache


## A terrain-true name for a region, honouring the used set the same
## way the continent's own namer does (60 tries, then a numbered
## fallback). Returns "" only when the identity data is missing, so
## the caller can fall back to its own pools.
static func name_for(r: RandomNumberGenerator, terrain: String, used: Dictionary) -> String:
	var pools: Dictionary = (_data().get("name_pools", {}) as Dictionary).get(terrain, {})
	if pools.is_empty():
		pools = (_data().get("name_pools", {}) as Dictionary).get("plains", {})
	var a: Array = pools.get("a", [])
	var b: Array = pools.get("b", [])
	if a.is_empty() or b.is_empty():
		return ""
	for attempt in 60:
		var candidate := "%s %s" % [
			String(a[r.randi_range(0, a.size() - 1)]),
			String(b[r.randi_range(0, b.size() - 1)]),
		]
		if not used.has(candidate):
			used[candidate] = true
			return candidate
	return "Nameless Reach %d" % used.size()


## A stable pick from a list, keyed by the region itself — no seed is
## stored anywhere, so identity derives from what the record holds.
static func _pick(region: Dictionary, options: Array, stride: int) -> String:
	if options.is_empty():
		return ""
	var index := int(region.get("index", 0))
	var tier := int(region.get("tier", 1))
	return String(options[absi(index * 31 + tier * 7 + stride) % options.size()])


static func epithet_for(region: Dictionary) -> String:
	var table: Dictionary = _data().get("epithets", {})
	var options: Array = table.get(String(region.get("terrain", "plains")), table.get("plains", []))
	return _pick(region, options, 0)


## The region's landmark as {kind, label}; placement in the world is
## the terrain-dressing milestone's work — W1 names what is there.
static func landmark_for(region: Dictionary) -> Dictionary:
	var table: Dictionary = _data().get("landmarks", {})
	var options: Array = table.get(String(region.get("terrain", "plains")), table.get("plains", []))
	if options.is_empty():
		return {}
	var index := int(region.get("index", 0))
	var tier := int(region.get("tier", 1))
	return (options[absi(index * 17 + tier * 3 + 5) % options.size()] as Dictionary).duplicate()


## How dangerous the region reads, by tier alone.
static func danger_for(region: Dictionary) -> String:
	var bands: Array = _data().get("danger_bands", [])
	if bands.is_empty():
		return ""
	var tier := clampi(int(region.get("tier", 1)), 1, bands.size())
	return String(bands[tier - 1])


## The signature resource of a biome: its heaviest gatherable.
## `biome_id` is the biome the caller already resolved for the region
## (the world map's centre biome), `biomes` the DB's biome records.
static func signature_resource(biome_id: String, biomes: Array) -> Dictionary:
	for value in biomes:
		var biome: Dictionary = value
		if String(biome.get("id", "")) != biome_id:
			continue
		var best: Dictionary = {}
		var best_weight := -1
		for resource_value in (biome.get("resources", []) as Array):
			var resource: Dictionary = resource_value
			if int(resource.get("weight", 0)) > best_weight:
				best_weight = int(resource.get("weight", 0))
				best = resource
		if best.is_empty():
			return {}
		return {"id": String(best.get("id", "")), "name": String(best.get("name", ""))}
	return {}


## The faction holding a region, by display name; "" when unclaimed.
static func dominant_power(state: Dictionary, region_index: int, factions: Array) -> String:
	var faction_id := FactionWorld.controller_of(state, region_index)
	if faction_id == "":
		return ""
	for value in factions:
		var faction: Dictionary = value
		if String(faction.get("id", "")) == faction_id:
			return String(faction.get("name", faction_id))
	return faction_id


## More than one power claims the ground.
static func contested(state: Dictionary, region_index: int) -> bool:
	var claims: Dictionary = state.get("claims", {})
	return (claims.get(region_index, []) as Array).size() > 1


## The whole identity in one call, for surfaces that show several
## facets at once (journal rows).
static func identity_for(region: Dictionary, biome_id: String, biomes: Array) -> Dictionary:
	return {
		"epithet": epithet_for(region),
		"landmark": landmark_for(region),
		"danger": danger_for(region),
		"resource": signature_resource(biome_id, biomes),
	}

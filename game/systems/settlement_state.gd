class_name SettlementState
extends RefCounted
## Living state for the world's settlements (Open-World W3).
##
## Towns were pure functions of (continent, seed): the same world
## always grew the same towns and nothing about them could change.
## Now each settlement — the Azure Cloud Market and every region's
## town — carries prosperity and safety in -100..100 and one crisis
## slot, settled day by day in the SectWorld/FactionWorld pattern:
## pure statics, catch-up settle, sanitize-on-load, events out.
##
## A settlement drifts toward a home set by its region's tier and
## size; the region's FactionWorld controller shifts that home, so
## politics reaches the townspeople with no new wiring. A crisis
## drains its axis while it runs and lands a consequence when it
## expires unrelieved — relief is the player's road, and it comes
## with the quest ecosystem (W11); until then a crisis runs its
## course and the town is measurably worse for it.

const AXIS_MIN := -100
const AXIS_MAX := 100
const SETTLE_CAP := 60

const KIND_NAMES := {
	"blight": "A blight",
	"bandit_pressure": "Bandit pressure",
	"unrest": "Unrest",
	"beast_pressure": "Beast pressure",
	"flood": "Flooding",
}
const KIND_SHORT := {
	"blight": "blight",
	"bandit_pressure": "bandit pressure",
	"unrest": "unrest",
	"beast_pressure": "beast pressure",
	"flood": "flooding",
}
## Which axes each crisis drains: [prosperity, safety].
const KIND_AXES := {
	"blight": [true, false],
	"bandit_pressure": [false, true],
	"unrest": [true, true],
	"beast_pressure": [false, true],
	"flood": [true, true],
}


static func initial(day: int, continent: Dictionary, seed_value: int) -> Dictionary:
	var settlements: Dictionary = {}
	for region_value in (continent.get("regions", []) as Array):
		var region: Dictionary = region_value
		var index := int(region.get("index", -1))
		if index < 0:
			continue
		if bool(region.get("capital", false)):
			settlements["capital"] = _record("Azure Cloud Market", region, "city", true)
		else:
			var spec := Towns.spec_for(region, seed_value)
			settlements["town.%d" % index] = _record(
				String(spec.get("name", "Nameless")), region,
				String(spec.get("size", "village")), false)
	return {"day": day, "settlements": settlements}


static func sanitize(raw: Variant, day: int, continent: Dictionary, seed_value: int) -> Dictionary:
	var fresh := initial(day, continent, seed_value)
	if typeof(raw) != TYPE_DICTIONARY:
		return fresh
	var saved: Dictionary = (raw as Dictionary).get("settlements", {})
	if typeof(saved) != TYPE_DICTIONARY:
		return fresh
	var settlements: Dictionary = fresh["settlements"]
	for id_value in settlements.keys():
		var id := String(id_value)
		var record: Dictionary = settlements[id]
		var kept: Variant = (saved as Dictionary).get(id, {})
		if typeof(kept) != TYPE_DICTIONARY:
			continue
		record["prosperity"] = clampi(int((kept as Dictionary).get("prosperity", record["prosperity"])), AXIS_MIN, AXIS_MAX)
		record["safety"] = clampi(int((kept as Dictionary).get("safety", record["safety"])), AXIS_MIN, AXIS_MAX)
		var crisis: Variant = (kept as Dictionary).get("crisis", {})
		if typeof(crisis) == TYPE_DICTIONARY and KIND_AXES.has(String((crisis as Dictionary).get("kind", ""))):
			record["crisis"] = {
				"kind": String((crisis as Dictionary)["kind"]),
				"days_left": clampi(int((crisis as Dictionary).get("days_left", 3)), 1, 30),
			}
	fresh["day"] = clampi(int((raw as Dictionary).get("day", day)), 0, day)
	return fresh


static func settle_days(state: Dictionary, day: int, seed_value: int,
		continent: Dictionary, faction_state: Dictionary) -> Dictionary:
	var out: Dictionary = state.duplicate(true)
	var events: Array = []
	var from := int(out.get("day", day))
	var steps := mini(maxi(day - from, 0), SETTLE_CAP)
	for step in steps:
		_settle_one(out, from + step + 1, seed_value, continent, faction_state, events)
	out["day"] = from + steps
	return {"state": out, "events": events}


static func _settle_one(state: Dictionary, day: int, seed_value: int,
		continent: Dictionary, faction_state: Dictionary, events: Array) -> void:
	var settlements: Dictionary = state.get("settlements", {})
	for id_value in settlements.keys():
		var id := String(id_value)
		var record: Dictionary = settlements[id]
		var region := Continent.region_by_index(continent, _region_index_for(id, continent))
		if region.is_empty():
			continue
		var home := _effective_home(record, region, id, continent, faction_state)
		var rng := Rng.stream_from(seed_value, "settlement", day, id.hash())
		var crisis: Dictionary = record.get("crisis", {})
		if crisis.is_empty():
			record["prosperity"] = _toward(int(record["prosperity"]), home.x)
			record["safety"] = _toward(int(record["safety"]), home.y)
			var chance := 0.006
			if int(record["safety"]) < 0:
				chance *= 2.0
			if int(record["prosperity"]) < -20:
				chance *= 1.5
			if rng.randf() < chance:
				var kind := _crisis_kind(rng, region, record)
				record["crisis"] = {"kind": kind, "days_left": rng.randi_range(5, 9)}
				events.append("%s takes hold in %s." % [String(KIND_NAMES[kind]), String(record.get("name", "a town"))])
		else:
			var kind := String(crisis.get("kind", "blight"))
			var axes: Array = KIND_AXES.get(kind, [true, false])
			if bool(axes[0]):
				record["prosperity"] = clampi(int(record["prosperity"]) - 2, AXIS_MIN, AXIS_MAX)
			else:
				record["prosperity"] = _toward(int(record["prosperity"]), home.x)
			if bool(axes[1]):
				record["safety"] = clampi(int(record["safety"]) - 2, AXIS_MIN, AXIS_MAX)
			else:
				record["safety"] = _toward(int(record["safety"]), home.y)
			var left := int(crisis.get("days_left", 1)) - 1
			if left <= 0:
				# Unrelieved, the crisis lands its consequence.
				if bool(axes[0]):
					record["prosperity"] = clampi(int(record["prosperity"]) - 10, AXIS_MIN, AXIS_MAX)
				if bool(axes[1]):
					record["safety"] = clampi(int(record["safety"]) - 10, AXIS_MIN, AXIS_MAX)
				record["crisis"] = {}
				events.append("The %s ends in %s — and the town is diminished." % [
					String(KIND_SHORT.get(kind, "trouble")), String(record.get("name", "a town"))])
			else:
				crisis["days_left"] = left
				record["crisis"] = crisis


static func _crisis_kind(rng: RandomNumberGenerator, region: Dictionary, record: Dictionary) -> String:
	var pool: Array = ["blight", "bandit_pressure"]
	var terrain := String(region.get("terrain", ""))
	if terrain == "marsh" or terrain == "coast":
		pool.append("flood")
	if terrain == "forest" or terrain == "mountains" or terrain == "plains":
		pool.append("beast_pressure")
	if int(record.get("prosperity", 0)) < 10:
		pool.append("unrest")
	return String(pool[rng.randi_range(0, pool.size() - 1)])


static func _record(name: String, region: Dictionary, size: String, is_capital: bool) -> Dictionary:
	var home := _homes(region, size, is_capital)
	return {"name": name, "size": size, "prosperity": home.x, "safety": home.y, "crisis": {}}


static func _homes(region: Dictionary, size: String, is_capital: bool) -> Vector2i:
	if is_capital:
		return Vector2i(40, 45)
	var tier := int(region.get("tier", 1))
	var size_bonus := 0
	if size == "town":
		size_bonus = 6
	elif size == "city":
		size_bonus = 12
	return Vector2i(
		clampi(34 - tier * 6 + size_bonus, -20, 60),
		clampi(38 - tier * 7 + size_bonus, -20, 60))


static func _effective_home(record: Dictionary, region: Dictionary, id: String,
		continent: Dictionary, faction_state: Dictionary) -> Vector2i:
	var home := _homes(region, String(record.get("size", "village")), id == "capital")
	var region_index := int(region.get("index", -1))
	match FactionWorld.controller_of(faction_state, region_index):
		"faction.market_league":
			home.x += 10
		"faction.watch":
			home.y += 10
		"faction.hollow_moon":
			home.y -= 12
		"faction.azure_cloud":
			home.x += 4
			home.y += 4
	if RegionIdentity.contested(faction_state, region_index):
		home.x -= 6
		home.y -= 10
	return Vector2i(clampi(home.x, AXIS_MIN, AXIS_MAX), clampi(home.y, AXIS_MIN, AXIS_MAX))


static func _region_index_for(id: String, continent: Dictionary) -> int:
	if id == "capital":
		for region_value in (continent.get("regions", []) as Array):
			var region: Dictionary = region_value
			if bool(region.get("capital", false)):
				return int(region.get("index", -1))
		return -1
	return int(id.trim_prefix("town."))


static func _toward(value: int, home: int) -> int:
	if value < home:
		return mini(value + 1, home)
	if value > home:
		return maxi(value - 1, home)
	return value


## The settlement a region's stalls belong to.
static func id_for_region(region: Dictionary) -> String:
	if region.is_empty():
		return ""
	if bool(region.get("capital", false)):
		return "capital"
	return "town.%d" % int(region.get("index", -1))


static func record_for(state: Dictionary, id: String) -> Dictionary:
	var settlements: Variant = state.get("settlements", {})
	if typeof(settlements) != TYPE_DICTIONARY:
		return {}
	var record: Variant = (settlements as Dictionary).get(id, {})
	return (record as Dictionary) if typeof(record) == TYPE_DICTIONARY else {}


## Prosperity moves prices on the one curve: a thriving town's
## stalls ask less, a destitute one's ask more.
static func price_factor(state: Dictionary, id: String) -> float:
	var record := record_for(state, id)
	if record.is_empty():
		return 1.0
	return clampf(1.0 - float(int(record.get("prosperity", 0))) * 0.001, 0.90, 1.10)


## Plain words for the journal: how the town stands, and what
## trouble it is in, if any.
static func state_line(record: Dictionary) -> String:
	if record.is_empty():
		return ""
	var p := int(record.get("prosperity", 0))
	var s := int(record.get("safety", 0))
	var pword := "thriving" if p >= 40 else ("steady" if p >= 10 else ("struggling" if p >= -20 else "destitute"))
	var sword := "safe" if s >= 40 else ("orderly" if s >= 10 else ("uneasy" if s >= -20 else "dangerous"))
	var line := "%s · %s" % [pword, sword]
	var crisis: Dictionary = record.get("crisis", {})
	if not crisis.is_empty():
		line += " · " + String(KIND_SHORT.get(String(crisis.get("kind", "")), "trouble"))
	return line

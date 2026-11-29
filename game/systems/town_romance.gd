class_name TownRomance
extends RefCounted
## Town romance: the people's own hearts (M50).
##
## The player's romance is a story they choose; the town's
## is a story that happens. A pair is kindred when its seed
## says so, and fate keeps a day for them in the first year.
## If they are standing in the same settlement when the day
## has come - and neither holds the other in dislike - a
## courtship begins where everyone can see it. The Dao bond
## follows a month or two later, on the first day they are
## together again. Nothing is tracked for pairs that never
## kindle: only a love that started leaves a record.

const KINDRED_CHANCE := 0.06
const SPARK_MIN := 20
const SPARK_SPAN := 300
const BOND_MIN := 30
const BOND_SPAN := 30


static func pair_key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


static func kindred(a: String, b: String, world_seed: int) -> bool:
	if a == "" or b == "" or a == b:
		return false
	return Rng.stream_from(world_seed, "town_romance.kindred", pair_key(a, b).hash()).randf() < KINDRED_CHANCE


static func spark_day(a: String, b: String, world_seed: int) -> int:
	return SPARK_MIN + Rng.stream_from(world_seed, "town_romance.spark", pair_key(a, b).hash()).randi_range(0, SPARK_SPAN)


## The day a courtship that began on `since_day` may take
## the bond - the pair's own interval, derivable from the
## record alone.
static func bond_due_day(a: String, b: String, since_day: int, world_seed: int) -> int:
	return since_day + BOND_MIN + Rng.stream_from(world_seed, "town_romance.interval", pair_key(a, b).hash()).randi_range(0, BOND_SPAN)


static func sanitize(raw: Variant) -> Dictionary:
	var out := {"pairs": {}}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var saved: Variant = (raw as Dictionary).get("pairs", {})
	if typeof(saved) != TYPE_DICTIONARY:
		return out
	for key in (saved as Dictionary).keys():
		var record: Variant = (saved as Dictionary)[key]
		if typeof(record) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = record
		var a := String(entry.get("a", ""))
		var b := String(entry.get("b", ""))
		var stage := String(entry.get("stage", ""))
		if a == "" or b == "" or a == b or pair_key(a, b) != String(key):
			continue
		if stage != "courting" and stage != "bonded":
			continue
		(out["pairs"] as Dictionary)[String(key)] = {
			"a": a, "b": b,
			"a_name": String(entry.get("a_name", a)), "b_name": String(entry.get("b_name", b)),
			"stage": stage, "since_day": maxi(0, int(entry.get("since_day", 0))),
		}
	return out


## Who this person is bound to, and how far it has gone.
static func partner_of(state: Dictionary, npc_id: String) -> Dictionary:
	for key in ((state.get("pairs", {}) as Dictionary)).keys():
		var entry: Dictionary = (state["pairs"] as Dictionary)[key]
		if String(entry.get("a", "")) == npc_id:
			return {"partner_id": String(entry.get("b", "")), "partner_name": String(entry.get("b_name", "")),
				"stage": String(entry.get("stage", ""))}
		if String(entry.get("b", "")) == npc_id:
			return {"partner_id": String(entry.get("a", "")), "partner_name": String(entry.get("a_name", "")),
				"stage": String(entry.get("stage", ""))}
	return {}


## One day for the town's hearts. `present` is the day's
## co-located pairs as [a_id, b_id, a_name, b_name] arrays.
## Mutates state; returns the day's events in order.
static func advance(state: Dictionary, present: Array, day: int, world_seed: int) -> Array:
	var events: Array = []
	if not state.has("pairs"):
		state["pairs"] = {}
	var pairs: Dictionary = state["pairs"]
	var sorted := present.duplicate()
	sorted.sort_custom(func(x: Array, y: Array) -> bool:
		return pair_key(String(x[0]), String(x[1])) < pair_key(String(y[0]), String(y[1])))
	var started := false
	for value in sorted:
		var row: Array = value
		var a := String(row[0])
		var b := String(row[1])
		var key := pair_key(a, b)
		var record: Dictionary = pairs.get(key, {})
		if record.is_empty():
			if started:
				continue
			if not kindred(a, b, world_seed) or day < spark_day(a, b, world_seed):
				continue
			if Relationships.score_between(a, b) < 0 or Relationships.score_between(b, a) < 0:
				continue
			pairs[key] = {"a": a, "b": b, "a_name": String(row[2]), "b_name": String(row[3]),
				"stage": "courting", "since_day": day}
			events.append({"kind": "courtship", "a": a, "b": b,
				"a_name": String(row[2]), "b_name": String(row[3])})
			started = true
		elif String(record.get("stage", "")) == "courting" \
				and day >= bond_due_day(a, b, int(record.get("since_day", 0)), world_seed):
			record["stage"] = "bonded"
			pairs[key] = record
			events.append({"kind": "bonded", "a": a, "b": b,
				"a_name": String(record.get("a_name", a)), "b_name": String(record.get("b_name", b))})
	return events

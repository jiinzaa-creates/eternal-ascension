class_name DeedMemory
extends RefCounted
## What a settlement remembers of the walker (W13).
##
## A bounded list per settlement — the last five deeds,
## each a day, a kind, and a detail. Relief, a broken
## stronghold, a settled bounty: the deeds a town would
## actually talk about. Residents greet you with the
## latest one; the memory is small, sanitized, and saved
## with the run.

const MAX_DEEDS := 5
const KINDS := ["relief", "stronghold", "bounty"]


static func sanitize(raw: Variant) -> Dictionary:
	var out: Dictionary = {"settlements": {}}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var settlements: Dictionary = (raw as Dictionary).get("settlements", {})
	if typeof(settlements) != TYPE_DICTIONARY:
		return out
	for id_value in settlements.keys():
		var deeds: Array = []
		var list: Variant = settlements[id_value]
		if typeof(list) != TYPE_ARRAY:
			continue
		for entry_value in (list as Array):
			if typeof(entry_value) != TYPE_DICTIONARY:
				continue
			var entry: Dictionary = entry_value
			if not KINDS.has(String(entry.get("kind", ""))):
				continue
			deeds.append({"day": maxi(1, int(entry.get("day", 1))),
				"kind": String(entry.get("kind", "")),
				"detail": String(entry.get("detail", "")).substr(0, 60)})
		if not deeds.is_empty():
			(out["settlements"] as Dictionary)[String(id_value)] = deeds.slice(maxi(0, deeds.size() - MAX_DEEDS))
	return out


static func record(state: Dictionary, settlement_id: String, day: int, kind: String, detail: String) -> Dictionary:
	if settlement_id == "" or not KINDS.has(kind):
		return state
	var next := sanitize(state)
	var settlements: Dictionary = next["settlements"]
	var deeds: Array = settlements.get(settlement_id, [])
	deeds.append({"day": day, "kind": kind, "detail": detail})
	settlements[settlement_id] = deeds.slice(maxi(0, deeds.size() - MAX_DEEDS))
	next["settlements"] = settlements
	return next


static func latest(state: Dictionary, settlement_id: String) -> Dictionary:
	var clean := sanitize(state)
	var deeds: Array = (clean["settlements"] as Dictionary).get(settlement_id, [])
	if deeds.is_empty():
		return {}
	return deeds[deeds.size() - 1]


## The deed as the town tells it.
static func line_for(entry: Dictionary) -> String:
	match String(entry.get("kind", "")):
		"relief":
			return "They still speak of the day you lifted the %s here." % String(entry.get("detail", "trouble"))
		"stronghold":
			return "They still speak of how you broke %s." % String(entry.get("detail", "the hold"))
		"bounty":
			return "They still speak of the bounty you settled in these parts."
	return ""

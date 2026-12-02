class_name Kinship
extends RefCounted
## Where a town resident lives, and who they are tied to —
## both derived, neither stored (W13).
##
## A resident's home is their town: the id carries it
## (npc.town.<i>.*) and the town spec carries the roster.
## Kinship is picked from that same roster by the id's own
## hash — about a third of a town's people have a named
## tie, always the same tie, to someone who actually lives
## there. No dwellings, no interiors: a home is a fact the
## dossier states, not a place the game builds.

const KIN_WORDS := ["cousin", "sibling", "aunt", "uncle", "niece", "nephew"]


static func town_index_of(npc_id: String) -> int:
	var parts := npc_id.split(".")
	if parts.size() >= 3 and parts[0] == "npc" and parts[1] == "town":
		return int(parts[2])
	return -1


static func roster(town_index: int, town_specs: Array) -> Array:
	var out: Array = []
	if town_index < 0 or town_index >= town_specs.size():
		return out
	var spec: Dictionary = town_specs[town_index]
	for entry_value in (spec.get("residents", []) as Array):
		var entry: Array = entry_value
		if entry.size() < 2:
			continue
		for slot in int(entry[1]):
			out.append("npc.town.%d.%s.%d" % [town_index, String(entry[0]), slot])
	out.sort()
	return out


static func home_line(npc_id: String, town_specs: Array) -> String:
	var town_index := town_index_of(npc_id)
	if town_index < 0 or town_index >= town_specs.size():
		return ""
	return "Keeps a house in %s." % String((town_specs[town_index] as Dictionary).get("name", "their town"))


## One derived tie, or {} — deterministic in the id, the
## partner always a fellow resident of the same town.
static func kin_pick(npc_id: String, town_specs: Array) -> Dictionary:
	var town_index := town_index_of(npc_id)
	if town_index < 0:
		return {}
	var people := roster(town_index, town_specs)
	if people.size() < 3:
		return {}
	var h: int = abs(npc_id.hash())
	if h % 3 != 0:
		return {}
	var idx := people.find(npc_id)
	if idx < 0:
		return {}
	var step := 1 + (h / 7) % (people.size() - 1)
	return {"to": String(people[(idx + step) % people.size()]),
		"relation": KIN_WORDS[(h / 13) % KIN_WORDS.size()]}

class_name Dialogue
extends RefCounted

## Contextual conversation: five voices, greetings keyed to the relationship
## band, rotating answers about the road, and one kind word a day that a
## charisma check turns into regard - or against it. The lines are data
## (data/dialogues.json); this class only chooses and checks.


static func voices() -> Dictionary:
	var value: Variant = DB.dialogues_data.get("voices", {})
	return value if typeof(value) == TYPE_DICTIONARY else {}


static func voice_for(role: String, sect_id: String, archetype_id: String) -> String:
	if role == "Guard":
		return "guard"
	if role == "Merchant":
		return "merchant"
	if sect_id != "":
		return "disciple"
	if archetype_id.begins_with("rogue") or archetype_id.begins_with("bandit") \
			or archetype_id.begins_with("wander"):
		return "wanderer"
	return "townsfolk"


static func band_for(score: int) -> String:
	if score >= 20:
		return "warm"
	if score <= -10:
		return "cold"
	return "neutral"


static func _pick(list: Array, pick: int) -> String:
	if list.is_empty():
		return ""
	return String(list[abs(pick) % list.size()])


static func greeting(voice: String, band: String, pick: int) -> String:
	var entry: Dictionary = voices().get(voice, voices().get("townsfolk", {}))
	var list: Variant = entry.get("greet_" + band, entry.get("greet_neutral", []))
	return _pick(list if typeof(list) == TYPE_ARRAY else [], pick)


static func road_line(voice: String, pick: int) -> String:
	var entry: Dictionary = voices().get(voice, voices().get("townsfolk", {}))
	var list: Variant = entry.get("road", [])
	return _pick(list if typeof(list) == TYPE_ARRAY else [], pick)


static func kind_line(voice: String, success: bool) -> String:
	var entry: Dictionary = voices().get(voice, voices().get("townsfolk", {}))
	return String(entry.get("kind_success" if success else "kind_fail", ""))


## What a lifted purse looks like from the victim's side of the counter:
## oblivion on a success, outrage on a catch.
static func steal_line(voice: String, success: bool) -> String:
	var entry: Dictionary = voices().get(voice, voices().get("townsfolk", {}))
	return String(entry.get("steal_success" if success else "steal_caught", ""))


## A social check on charisma: an average speaker lands a kind word a little
## under half the time; a silver tongue almost always does.
static func kind_chance(char_value: int) -> float:
	return clampf(0.45 + float(char_value - 10) * 0.02, 0.15, 0.9)


static func validate() -> Array:
	var problems: Array = []
	var all: Dictionary = voices()
	for voice in ["guard", "merchant", "disciple", "townsfolk", "wanderer"]:
		if not all.has(voice):
			problems.append("missing voice " + voice)
			continue
		var entry: Dictionary = all[voice]
		for key in ["greet_cold", "greet_neutral", "greet_warm", "road"]:
			if typeof(entry.get(key)) != TYPE_ARRAY or (entry[key] as Array).is_empty():
				problems.append(voice + " has no " + key + " lines")
		for key in ["kind_success", "kind_fail", "steal_success", "steal_caught"]:
			if String(entry.get(key, "")) == "":
				problems.append(voice + " has no " + key + " line")
	return problems

class_name Achievements
extends RefCounted
## Achievements and titles (Directive 2, item 9; Directive 3 names both
## as passive sources). Authored deeds keyed to counters the game
## already keeps: meeting a deed earns its title and teaches the
## title's passive into the collection, and the gift applies only
## while the title is borne — one name at a time is the decision.
## Nothing here mutates state: the host records unlocks and bearing.

const METRICS: Array[String] = ["kills", "realm", "discoveries", "regions", "stones",
	"crafts", "contribution", "deaths", "appraisals", "notoriety", "days", "tamed", "trials"]


static func all() -> Array:
	return DB.achievements


static func find(id: String) -> Dictionary:
	return DB.achievement(id)


static func for_title(title: String) -> Dictionary:
	for entry in DB.achievements:
		if String((entry as Dictionary).get("title", "")) == title:
			return entry
	return {}


static func passive_of(title: String) -> String:
	return String(for_title(title).get("passive", ""))


static func met(entry: Dictionary, facts: Dictionary) -> bool:
	var metric := String(entry.get("metric", ""))
	if not METRICS.has(metric):
		return false
	return int(facts.get(metric, 0)) >= int(entry.get("threshold", 1))


## Deeds newly met, in authored order, skipping what is already earned.
static func newly_met(facts: Dictionary, unlocked: Array) -> Array:
	var out: Array = []
	for entry in DB.achievements:
		var deed: Dictionary = entry
		if unlocked.has(String(deed.get("id", ""))):
			continue
		if met(deed, facts):
			out.append(deed)
	return out


## "kills 37 / 100" — the road left, in the deed's own terms.
static func progress_line(entry: Dictionary, facts: Dictionary) -> String:
	var metric := String(entry.get("metric", ""))
	var threshold := int(entry.get("threshold", 1))
	return "%s %d / %d" % [metric, mini(int(facts.get(metric, 0)), threshold), threshold]


## Save hygiene: known ids only, each once, authored order preserved by
## the walk over the data rather than the save.
static func sanitize(value: Variant) -> Array:
	var out: Array = []
	if typeof(value) != TYPE_ARRAY:
		return out
	for entry in DB.achievements:
		var id := String((entry as Dictionary).get("id", ""))
		if id != "" and (value as Array).has(id):
			out.append(id)
	return out

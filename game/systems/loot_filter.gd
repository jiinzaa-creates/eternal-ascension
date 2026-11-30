class_name LootFilter
extends RefCounted

## The loot filter (Itemization Phase I, directive §19): presentation
## only, always. A verdict decides how a drop is DRAWN — never whether
## it exists, never how it was generated. A hidden drop still lies on
## the ground and can still be picked up; the filter only keeps its
## marker and label off the screen.
##
## Settings live in Game.loot_filter and persist with the save:
##   {"preset": <id>, "custom": [<rule>, ...]}
## Custom rules are evaluated in order before the preset; the first
## matching rule wins. A rule is {"match": {...}, "verdict": name}
## where every present match field must hold (AND):
##   min_rarity / max_rarity  the piece's grade bounds
##   slot                     its exact slot ("weapon", "ring", ...)
##   kind                     equipment / material / consumable / other
##   unique                   true matches only authored relics
##   min_ilvl                 its item level floor
##   stat                     it carries a mod or implicit with this stat

const HIDE := 0
const SHOW := 1
const HIGHLIGHT := 2

const VERDICTS := {"hide": HIDE, "show": SHOW, "highlight": HIGHLIGHT}
const MAX_RULES := 32

const PRESETS: Array = [
	{
		"id": "filter.show_all", "name": "Show All",
		"desc": "Every drop is drawn, nothing emphasised. The field as it lies.",
	},
	{
		"id": "filter.cultivator", "name": "Cultivator",
		"desc": "Mortal gear is hidden. Spirit grade and above — and every relic — are highlighted.",
	},
	{
		"id": "filter.strict", "name": "Strict",
		"desc": "Only what matters: Mortal gear and mundane consumables hidden, Treasure and relics highlighted.",
	},
]


static func default_settings() -> Dictionary:
	return {"preset": "filter.cultivator", "custom": []}


static func preset_ids() -> Array:
	var out: Array = []
	for preset in PRESETS:
		out.append(String((preset as Dictionary).get("id", "")))
	return out


static func preset_name(id: String) -> String:
	for preset in PRESETS:
		if String((preset as Dictionary).get("id", "")) == id:
			return String((preset as Dictionary).get("name", id))
	return "Cultivator"


static func preset_desc(id: String) -> String:
	for preset in PRESETS:
		if String((preset as Dictionary).get("id", "")) == id:
			return String((preset as Dictionary).get("desc", ""))
	return ""


## The next preset in the cycle, wrapping at the end.
static func cycled_preset(id: String, delta: int) -> String:
	var ids := preset_ids()
	var at := ids.find(id)
	if at < 0:
		at = 1
	return String(ids[posmod(at + delta, ids.size())])


## The coarse class a rule's `kind` field names.
static func kind_of(item: Dictionary) -> String:
	if Items.is_equipment(String(item.get("slot", ""))):
		return "equipment"
	if Items.material_key(item) != "":
		return "material"
	if String(item.get("slot", "")) == "consumable":
		return "consumable"
	return "other"


static func _matches(item: Dictionary, match: Dictionary) -> bool:
	if match.has("min_rarity") and int(item.get("rarity", 0)) < int(match["min_rarity"]):
		return false
	if match.has("max_rarity") and int(item.get("rarity", 0)) > int(match["max_rarity"]):
		return false
	if match.has("slot") and String(item.get("slot", "")) != String(match["slot"]):
		return false
	if match.has("kind") and kind_of(item) != String(match["kind"]):
		return false
	if match.has("unique") and bool(item.get("unique", false)) != bool(match["unique"]):
		return false
	if match.has("min_ilvl") and int(item.get("ilvl", 1)) < int(match["min_ilvl"]):
		return false
	if match.has("stat"):
		var wanted := String(match["stat"])
		var carried := false
		for mod_value in (item.get("mods", []) as Array):
			if String((mod_value as Dictionary).get("stat", "")) == wanted:
				carried = true
		for implicit_value in (item.get("implicits", []) as Array):
			if String((implicit_value as Dictionary).get("stat", "")) == wanted:
				carried = true
		if not carried:
			return false
	return true


static func verdict(item: Dictionary, settings: Dictionary) -> int:
	for rule_value in (settings.get("custom", []) as Array):
		var rule: Dictionary = rule_value
		if _matches(item, rule.get("match", {}) as Dictionary):
			return int(VERDICTS.get(String(rule.get("verdict", "show")), SHOW))
	var rarity := int(item.get("rarity", 0))
	var unique := bool(item.get("unique", false))
	match String(settings.get("preset", "filter.cultivator")):
		"filter.show_all":
			return SHOW
		"filter.strict":
			if unique or rarity >= 3:
				return HIGHLIGHT
			if rarity == 0 and kind_of(item) in ["equipment", "consumable"]:
				return HIDE
			return SHOW
		_:  # filter.cultivator, and the fallback for any unknown id
			if unique or rarity >= 2:
				return HIGHLIGHT
			if rarity == 0 and kind_of(item) == "equipment":
				return HIDE
			return SHOW


## The beam tier: highlighted, and either a relic or Treasure —
## the drops a cultivator should see from across the field.
static func is_beam(item: Dictionary, settings: Dictionary) -> bool:
	return verdict(item, settings) == HIGHLIGHT \
		and (bool(item.get("unique", false)) or int(item.get("rarity", 0)) >= 3)


## A rule that matches pieces like this one: same slot, this grade
## or better. Made from a carried piece on the satchel screen.
static func rule_from_item(item: Dictionary, verdict_name: String) -> Dictionary:
	return {
		"match": {
			"slot": String(item.get("slot", "")),
			"min_rarity": int(item.get("rarity", 0)),
		},
		"verdict": verdict_name if VERDICTS.has(verdict_name) else "show",
	}


static func describe_rule(rule: Dictionary) -> String:
	var match: Dictionary = rule.get("match", {})
	var parts: Array[String] = []
	if match.has("slot"):
		parts.append(String(match["slot"]))
	if match.has("kind"):
		parts.append(String(match["kind"]))
	if match.has("min_rarity"):
		parts.append("grade %d+" % int(match["min_rarity"]))
	if match.has("max_rarity"):
		parts.append("grade ≤%d" % int(match["max_rarity"]))
	if match.has("min_ilvl"):
		parts.append("ilvl %d+" % int(match["min_ilvl"]))
	if match.has("stat"):
		parts.append("carrying %s" % String(match["stat"]))
	if bool(match.get("unique", false)):
		parts.append("relics")
	return "%s: %s" % [String(rule.get("verdict", "show")), ", ".join(parts) if not parts.is_empty() else "everything"]


## What a save may carry: a known preset, at most MAX_RULES rules,
## each with a known verdict and typed match fields. Anything else
## is dropped on the floor of the load, never trusted.
static func sanitize(raw: Variant) -> Dictionary:
	var out := default_settings()
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var data: Dictionary = raw
	if preset_ids().has(String(data.get("preset", ""))):
		out["preset"] = String(data["preset"])
	var rules: Array = []
	for rule_value in (data.get("custom", []) as Array):
		if rules.size() >= MAX_RULES:
			break
		if typeof(rule_value) != TYPE_DICTIONARY:
			continue
		var rule: Dictionary = rule_value
		var verdict_name := String(rule.get("verdict", ""))
		if not VERDICTS.has(verdict_name):
			continue
		var match_in: Dictionary = rule.get("match", {})
		var match_out: Dictionary = {}
		for field in ["min_rarity", "max_rarity", "min_ilvl"]:
			if match_in.has(field):
				match_out[field] = clampi(int(match_in[field]), 0, 99)
		for field in ["slot", "kind", "stat"]:
			if match_in.has(field) and String(match_in[field]) != "":
				match_out[field] = String(match_in[field])
		if match_in.has("unique"):
			match_out["unique"] = bool(match_in["unique"])
		rules.append({"match": match_out, "verdict": verdict_name})
	out["custom"] = rules
	return out


## The ground cap's victim (pure, so the rule is testable): the
## oldest entry that is neither a relic nor filter-highlighted;
## when every entry is precious, the oldest overall — the cap is a
## hard bound. -1 when there is nothing to fade.
## True when a settings dict is the untouched default (the stock preset,
## no custom rules) — the test that decides whether a stored copy has
## anything to say.
static func is_default(settings: Dictionary) -> bool:
	var clean := sanitize(settings)
	var base := default_settings()
	return String(clean.get("preset", "")) == String(base.get("preset", "")) \
		and (clean.get("custom", []) as Array).is_empty()


## The filter is a preference, not progression (UI Directive Part 21): it
## lives with the player's options, and a run save's stored copy is only
## a legacy carrier. Resolution: a non-default options value wins; else
## a non-default save value is adopted (the caller writes it back to the
## options); else the default. Pure, so the precedence is testable.
static func resolve_filter(options_value: Variant, save_value: Variant) -> Dictionary:
	var from_options := sanitize(options_value)
	if not is_default(from_options):
		return {"settings": from_options, "source": "options"}
	var from_save := sanitize(save_value)
	if not is_default(from_save):
		return {"settings": from_save, "source": "save"}
	return {"settings": from_save, "source": "default"}


static func pick_fade(entries: Array, settings: Dictionary) -> int:
	var oldest := -1
	for i in entries.size():
		var entry: Dictionary = entries[i]
		var item: Dictionary = entry.get("item", {})
		if item.is_empty():
			return i
		if oldest < 0:
			oldest = i
		if bool(item.get("unique", false)):
			continue
		if verdict(item, settings) == HIGHLIGHT:
			continue
		return i
	return oldest

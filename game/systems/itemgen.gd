class_name ItemGen
extends RefCounted
## Deterministic procedural item generation.
##
## An item is a pure function of (world_seed, key, counter): the same seed always
## produces the same item, which is what lets a save store only the seed and the
## item's ID instead of a full copy. Affix rolls use their own derived streams so
## adding a new affix to the pool cannot reshuffle existing items.

const RARITY_NAMES: Array[String] = ["Mortal", "Refined", "Spirit", "Treasure"]
const RARITY_MULT: Array[float] = [1.0, 1.6, 2.6, 4.5]
const RARITY_COLORS: Array[String] = ["#9aa0a6", "#7fc7a3", "#7aa7f0", "#e0b24d"]
## The colourblind-safe ramp (Milestone 22): sky blue, orange and
## reddish purple over the same grey — distinct under common
## deficiencies, and ordered by luminance like the authored ramp.
const RARITY_COLORS_SAFE: Array[String] = ["#9aa0a6", "#56b4e9", "#e69f00", "#cc79a7"]
## Generation version stamped on every item this generator makes. Items
## from before versioning carry 0. Bump when a generation change means
## old and new items must be told apart; the stamp consumes no rolls,
## so raising it never reshuffles an existing item.
const GEN_VERSION := 1

var db: Node
var rng: Node


func _init(database: Node, rng_node: Node) -> void:
	db = database
	rng = rng_node


## Non-equipment items never roll affixes: a pill is a payload, not a build.
static func is_equipment_slot(slot: String) -> bool:
	return Items.EQUIP_SLOTS.has(slot)


## The item's category: a weapon is its kind (sword, saber, spear), and
## everything else is its slot. Derived, never authored per item, so a
## record and its base can never disagree about what a thing is.
static func category_for(slot: String, weapon_type: String) -> String:
	if slot == "weapon" and weapon_type != "":
		return weapon_type
	return slot


## `force_base` pins the authored base a recipe names; loot leaves it empty and
## lets the weighted pool decide.
func generate(ilvl: int = 1, key: int = 0, counter: int = 0, force_rarity: int = -1, force_slot: String = "", force_base: String = "") -> Dictionary:
	var r: RandomNumberGenerator = rng.stream("itemgen", key, counter)
	var base := _pick_base(r, ilvl, force_slot, force_base)
	if base.is_empty():
		return {}
	## A forced rarity is a promise about gear — rarity is zeroed for
	## anything that is not equipment below — so a caller who forces
	## one without pinning a slot or a base is asking for equipment.
	## Re-pick among equipment bases rather than hand back a common
	## consumable the promise cannot cover.
	if force_rarity >= 0 and force_slot == "" and force_base == "" \
			and not is_equipment_slot(String(base.get("slot", ""))):
		var guard := 0
		while guard < 8 and not is_equipment_slot(String(base.get("slot", ""))):
			base = _pick_base(r, ilvl, force_slot, force_base)
			guard += 1
			if base.is_empty():
				return {}
		if not is_equipment_slot(String(base.get("slot", ""))):
			return {}

	var rarity := force_rarity
	if rarity < 0:
		rarity = _roll_rarity(r, ilvl)
	rarity = clampi(rarity, 0, RARITY_NAMES.size() - 1)

	var slot := String(base.get("slot", "weapon"))
	if not is_equipment_slot(slot):
		rarity = 0
	var counts := _roll_counts(r, rarity)
	var taken: Dictionary = {}
	var blocked: Dictionary = {}
	var mods: Array = []
	mods.append_array(_pick_affixes(r, slot, "prefix", counts.x, ilvl, taken, blocked))
	mods.append_array(_pick_affixes(r, slot, "suffix", counts.y, ilvl, taken, blocked))

	var implicits: Array = []
	for entry in (base.get("implicits", []) as Array):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		implicits.append({
			"stat": String((entry as Dictionary).get("stat", "")),
			"value": float((entry as Dictionary).get("value", 0.0)),
		})

	var rune_mod: Dictionary = {}
	if typeof(base.get("rune_mod", {})) == TYPE_DICTIONARY:
		rune_mod = (base.get("rune_mod", {}) as Dictionary).duplicate(true)
	# Sockets are rolled with the piece (Sockets, ruling U5): none
	# on anything that is not gear, the full cap on a Treasure.
	var socket_roll := Sockets.roll_count(r, {"slot": slot, "ilvl": ilvl, "rarity": rarity})

	return {
		"id": "item.%d.%d" % [key, counter],
		"seed": key,
		"source": "",
		"gen_version": GEN_VERSION,
		"base": String(base.get("id", "")),
		"base_name": String(base.get("name", "Unknown")),
		"slot": slot,
		"weapon_type": String(base.get("weapon_type", "")),
		"category": category_for(slot, String(base.get("weapon_type", ""))),
		"ilvl": ilvl,
		"rarity": rarity,
		"rarity_name": RARITY_NAMES[rarity],
		"name": _name_for(base, mods, rarity),
		"quality": 0,
		"implicit": String(base.get("implicit", "")),
		"implicits": implicits,
		"base_damage": float(base.get("damage", 0.0)),
		"armor": float(base.get("armor", 0.0)),
		"mods": mods,
		"sockets": socket_roll,
		"runes": [],
		"rune_mod": rune_mod,
		"value": int(ceil(float(base.get("value", 5)) * RARITY_MULT[rarity] * (1.0 + float(ilvl) * 0.15))),
	}


func _pick_base(r: RandomNumberGenerator, ilvl: int, force_slot: String = "", force_base: String = "") -> Dictionary:
	var eligible: Array = []
	var weights: Array = []
	for base in db.bases:
		if int(base.get("ilvl", 1)) > ilvl + 1:
			continue
		if force_slot != "" and String(base.get("slot", "")) != force_slot:
			continue
		if force_base != "" and String(base.get("id", "")) != force_base:
			continue
		eligible.append(base)
		weights.append(int(base.get("weight", 10)))
	if eligible.is_empty():
		return {}
	var index: int = int(rng.pick_weighted(weights, r))
	if index < 0:
		return {}
	return eligible[index]


func _roll_rarity(r: RandomNumberGenerator, ilvl: int) -> int:
	var weights := [maxi(8, 55 - ilvl), 27, 13, 5 + int(ilvl / 4.0)]
	var index: int = int(rng.pick_weighted(weights, r))
	return maxi(0, index)


## How many tiers an affix defines. Data without tiers has exactly one, which is
## how affixes written before tiers existed keep working.
static func tier_count(affix: Dictionary) -> int:
	var tiers: Array = affix.get("tiers", [])
	return maxi(1, tiers.size())


static func tiers_of(affix: Dictionary) -> Array:
	var tiers: Array = affix.get("tiers", [])
	if not tiers.is_empty():
		return tiers
	return [{
		"ilvl": int(affix.get("ilvl", 1)),
		"min": float(affix.get("min", 1.0)),
		"max": float(affix.get("max", 1.0)),
	}]


## The highest tier the item's level has unlocked, 0-based. A level below the
## first tier still reads the first: the affix itself is already level-gated.
static func tier_for(affix: Dictionary, ilvl: int) -> int:
	var tiers := tiers_of(affix)
	var out := 0
	for i in tiers.size():
		if ilvl >= int((tiers[i] as Dictionary).get("ilvl", 1)):
			out = i
	return out


static func tier_data(affix: Dictionary, index: int) -> Dictionary:
	var tiers := tiers_of(affix)
	return tiers[clampi(index, 0, tiers.size() - 1)]


## Base selection weight, or the slot's override when the data names one. A
## weight of zero removes the affix from that pool entirely.
static func affix_weight(affix: Dictionary, slot: String) -> int:
	var slot_weights: Dictionary = affix.get("slot_weights", {})
	if slot_weights.has(slot):
		return maxi(0, int(slot_weights[slot]))
	return maxi(0, int(affix.get("weight", 10)))


## Affix counts per rarity, as [prefixes, suffixes, weight] options rolled
## on the item's own stream: a Refined piece carries one or two lines, a
## Treasure piece four to six, and no piece ever carries more than three
## of a kind. Mortal gear carries none.
const COUNT_OPTIONS := {
	0: [[0, 0, 1]],
	1: [[1, 0, 3], [0, 1, 3], [1, 1, 2]],
	2: [[1, 2, 2], [2, 1, 2], [2, 2, 3]],
	3: [[2, 2, 2], [2, 3, 2], [3, 2, 2], [3, 3, 3]],
}


func _roll_counts(r: RandomNumberGenerator, rarity: int) -> Vector2i:
	var options: Array = COUNT_OPTIONS.get(rarity, [[0, 0, 1]])
	if options.size() == 1:
		return Vector2i(int(options[0][0]), int(options[0][1]))
	var weights: Array = []
	for option in options:
		weights.append(int(option[2]))
	var index: int = Rng.pick_weighted(weights, r)
	if index < 0:
		index = 0
	return Vector2i(int(options[index][0]), int(options[index][1]))


## The exclusion group an affix belongs to. Data names it; an affix
## written before groups existed belongs to its own stat line.
static func group_of(affix: Dictionary) -> String:
	var group := String(affix.get("group", ""))
	return group if group != "" else String(affix.get("stat", ""))


## Rolls a value inside a tier, the one way every path rolls: generation,
## the smith's upgrade and his reforge all call this, so an affix means
## the same numbers wherever it was rolled. Fraction-scale lines (life
## steal and its kin, whose whole range lives below one) snap fine;
## everything else keeps the historic coarse snap.
static func value_roll(affix: Dictionary, tier: Dictionary, r: RandomNumberGenerator) -> float:
	var lo := float(tier.get("min", affix.get("min", 1.0)))
	var hi := float(tier.get("max", lo))
	var value := lo + (hi - lo) * r.randf()
	if hi <= 1.0:
		return snappedf(value, 0.01)
	if value >= 10.0:
		return round(value)
	return snappedf(value, 0.1)


## The tier a generated mod lands in: a weighted draw among the tiers
## the item's level has unlocked, favouring the higher rungs without
## promising them — weights (index+1)^2, so three unlocked tiers land
## roughly 7 / 29 / 64. `tier_for` remains the ceiling, and the forge
## keeps it: variance lives in drops, the smith's path is deliberate.
func _roll_tier(r: RandomNumberGenerator, affix: Dictionary, ilvl: int) -> int:
	var tiers := tiers_of(affix)
	var top := 0
	for i in tiers.size():
		if ilvl >= int((tiers[i] as Dictionary).get("ilvl", 1)):
			top = i
	var weights: Array = []
	for i in top + 1:
		weights.append((i + 1) * (i + 1))
	var index: int = Rng.pick_weighted(weights, r)
	return clampi(index, 0, top)


## Weighted and without replacement, drawn only from the item's own stream.
## `Array.shuffle()` would have consumed the engine-global RNG here, which is
## exactly the order-dependence the generator exists to avoid.
##
## Exclusions are item-wide: `taken` and `blocked` arrive from the caller
## and are shared between the prefix and suffix picks, so a group taken
## by a prefix is closed to suffixes, and an affix whose own `excludes`
## names a taken group is refused — stolen life and mended life never
## share a piece.
## The one rarity-to-colour conversion: clamped, so no caller can
## index the table out of range with an unclamped grade.
static func rarity_color(rarity: int) -> Color:
	var ramp := RARITY_COLORS_SAFE if Options.get_bool("colorblind_safe") else RARITY_COLORS
	return Color(ramp[clampi(rarity, 0, ramp.size() - 1)])


func _pick_affixes(r: RandomNumberGenerator, slot: String, kind: String, count: int, ilvl: int,
		taken: Dictionary, blocked: Dictionary) -> Array:
	if count <= 0:
		return []
	var pool: Array = []
	for affix in db.affixes_for(slot, kind):
		if int(affix.get("ilvl", 1)) > ilvl + 2:
			continue
		if affix_weight(affix, slot) <= 0:
			continue
		pool.append(affix)
	var out: Array = []
	while out.size() < count:
		var candidates: Array = []
		var weights: Array = []
		for affix in pool:
			if blocked.has(group_of(affix)):
				continue
			var refused := false
			for group_value in (affix.get("excludes", []) as Array):
				if taken.has(String(group_value)):
					refused = true
					break
			if refused:
				continue
			candidates.append(affix)
			weights.append(affix_weight(affix, slot))
		if candidates.is_empty():
			break
		var index: int = Rng.pick_weighted(weights, r)
		if index < 0 or index >= candidates.size():
			break
		var affix: Dictionary = candidates[index]
		pool.erase(affix)
		var tier_index := _roll_tier(r, affix, ilvl)
		var tier := tier_data(affix, tier_index)
		var value := value_roll(affix, tier, r)
		out.append({
			"id": String(affix.get("id", "")),
			"stat": String(affix.get("stat", "")),
			"value": value,
			"tier": tier_index + 1,
			"text": _affix_text(affix, value),
		})
		var group := group_of(affix)
		taken[group] = true
		blocked[group] = true
		for group_value in (affix.get("excludes", []) as Array):
			blocked[String(group_value)] = true
	return out


func _affix_text(affix: Dictionary, value: float) -> String:
	return affix_text(affix, value)


## The one affix line format, shared with the forge's re-rolls. An affix
## may carry `text_scale` when its stored value is a fraction of what a
## reader should see — life steal is stored as 0.03 and reads as 3%.
static func affix_text(affix: Dictionary, value: float) -> String:
	var unit := String(affix.get("unit", ""))
	var label := String(affix.get("stat_label", String(affix.get("stat", ""))))
	var shown := value * float(affix.get("text_scale", 1.0))
	if shown < 10.0:
		return "+%.1f%s %s" % [shown, unit, label]
	return "+%d%s %s" % [int(shown), unit, label]


func _name_for(base: Dictionary, mods: Array, rarity: int) -> String:
	var base_name := String(base.get("name", "Item"))
	if rarity >= 3:
		# Treasure-grade items get a unique epithet rather than a prefix stack.
		return _epithet(mods) + " " + base_name
	var prefix := ""
	var suffix := ""
	for mod in mods:
		var affix: Dictionary = db.by_id("prefix", String(mod.get("id", "")))
		if not affix.is_empty() and prefix == "":
			prefix = String(affix.get("name", ""))
		var s: Dictionary = db.by_id("suffix", String(mod.get("id", "")))
		if not s.is_empty() and suffix == "":
			suffix = String(s.get("name", ""))
	var out := base_name
	if prefix != "":
		out = prefix + " " + out
	if suffix != "":
		out = out + " " + suffix
	return out


func _epithet(mods: Array) -> String:
	if mods.is_empty():
		return "Ancient"
	return String(mods[0].get("stat", "Ancient")).capitalize()


## The one tooltip text every screen reads (Milestone 10). The
## base lines are the piece's own contribution — base scaled by
## condition and quality, read through stat_map on a copy with
## mods, runes and implicits stripped, so nothing is counted
## twice: implicits and mods speak on their own lines, and the
## comparison deltas remain the totals law. An unidentified
## piece shows its silhouette only; its gifts sleep here as
## they do in the pipeline.
func describe_lines(item: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	if item.is_empty():
		return lines
	lines.append("%s  [%s]" % [item.get("name", "?"), item.get("rarity_name", "?")])
	lines.append("%s  ilvl %d" % [Inventory.slot_label(item), int(item.get("ilvl", 1))])
	if Items.is_unidentified(item):
		lines.append("Unidentified — its gifts sleep.")
		lines.append("Value: %d spirit stones" % int(item.get("value", 0)))
		return lines
	var quality := int(item.get("quality", 0))
	if quality > 0:
		lines.append("Quality +%d" % quality)
	var bare := item.duplicate()
	bare["mods"] = []
	bare["runes"] = []
	bare["implicits"] = []
	var base_stats := Equipment.new(db).stat_map(bare)
	if float(base_stats.get("weapon_damage", 0.0)) > 0.0:
		lines.append("%s weapon damage" % _stat_number(float(base_stats["weapon_damage"])))
	if float(base_stats.get("armor", 0.0)) > 0.0:
		lines.append("%s armour" % _stat_number(float(base_stats["armor"])))
	for entry in (item.get("implicits", []) as Array):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var istat := String((entry as Dictionary).get("stat", ""))
		if istat != "":
			lines.append(_stat_line(istat, float((entry as Dictionary).get("value", 0.0))))
	for mod in (item.get("mods", []) as Array):
		if typeof(mod) != TYPE_DICTIONARY:
			continue
		var line := String((mod as Dictionary).get("text", ""))
		if line == "":
			line = _stat_line(String((mod as Dictionary).get("stat", "")), float((mod as Dictionary).get("value", 0.0)))
		var tier := int((mod as Dictionary).get("tier", 1))
		if tier > 1:
			line += "  (T%d)" % tier
		if bool((mod as Dictionary).get("enchant", false)):
			line += "  · enchanted"
		lines.append(line)
	if Items.is_equipment(String(item.get("slot", ""))):
		var total := Sockets.socket_count(item)
		if total > 0:
			var runes: Array = item.get("runes", [])
			lines.append("Sockets: %d of %d filled" % [runes.size(), total])
			for rune in runes:
				if typeof(rune) == TYPE_DICTIONARY:
					lines.append("◆ %s" % String((rune as Dictionary).get("text", "a seated rune")))
	if String(item.get("slot", "")) == "rune":
		var rm: Variant = item.get("rune_mod", {})
		if typeof(rm) == TYPE_DICTIONARY and not (rm as Dictionary).is_empty():
			lines.append("Seats in a socket: %s" % String((rm as Dictionary).get("text", "")))
	if Items.is_equipment(String(item.get("slot", ""))):
		var durability := int(item.get("durability", 100))
		if durability < 100:
			lines.append("Condition: %d%%" % durability)
	var carried := int(item.get("count", 1))
	if carried > 1:
		lines.append("×%d carried" % carried)
	lines.append("Value: %d spirit stones" % int(item.get("value", 0)))
	return lines


static func _stat_number(value: float) -> String:
	if value == floorf(value):
		return str(int(value))
	return "%.1f" % value


static func _stat_line(stat: String, value: float) -> String:
	return "%s%s%s %s" % ["+" if value > 0.0 else "", _stat_number(value),
		Equipment.unit_for(stat), Equipment.label_for(stat)]


func describe(item: Dictionary) -> String:
	return "\n".join(describe_lines(item))

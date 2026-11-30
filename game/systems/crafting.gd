class_name Crafting
extends RefCounted
## Forge rules.
##
## Recipes, costs and failure chances are data (`data/crafting.json`); this class
## only answers "may it be made", "what does it cost" and "what comes out". The
## output is a normal canonical item from `ItemGen`, so a forged piece stacks,
## wears, saves and sells exactly like loot.
##
## Three verbs are implemented here, not eleven: **forge** makes an authored base,
## **refine** rerolls a piece's affixes while keeping its base, level and rarity,
## and **disassemble** breaks a piece back into spirit ore. Failure is real: a
## failed forge loses its materials, a failed refine keeps the item but loses the
## ore and stones. Quality is the smith's INT: a high `crafting_quality_mult()`
## gives a chance to lift the result one rarity step.

const MATERIALS: Array[String] = ["ore", "herb", "core", "marrow", "essence"]
const MATERIAL_LABELS := {
	"ore": "Spirit Ore",
	"herb": "Spirit Herb",
	"core": "Spirit Core",
	"marrow": "Spirit Root Marrow",
	"essence": "Spirit Essence",
}
## Chance to lift a result by one rarity per point of quality above 1.0.
const QUALITY_CHANCE_SCALE := 0.5
const MAX_QUALITY_CHANCE := 0.45
const ORE_BASE := 1
const ORE_PER_RARITY := 2

var db: Node


func _init(database: Node) -> void:
	db = database


func recipe(id: String) -> Dictionary:
	return db.recipe(id) if db != null else {}


func action(id: String) -> Dictionary:
	return db.crafting_action(id) if db != null else {}


func recipes_for(station_id: String) -> Array:
	var out: Array = []
	if db == null:
		return out
	for entry in db.recipes:
		if String((entry as Dictionary).get("station", "")) == station_id:
			out.append(entry)
	return out


static func is_material_key(key: String) -> bool:
	return MATERIALS.has(key)


static func material_label(key: String) -> String:
	return String(MATERIAL_LABELS.get(key, key.capitalize()))


## Total units of every material kind in a satchel. Stacks count by unit, not by
## entry, so three ore split over two stacks read as three.
static func material_counts(inventory: Array) -> Dictionary:
	var out: Dictionary = {}
	for entry in Items.normalize_inventory(inventory):
		var item: Dictionary = entry
		var key := Items.material_key(item)
		if key == "":
			continue
		out[key] = int(out.get(key, 0)) + maxi(0, int(item.get("count", 1)))
	return out


## "3 Spirit Ore, 60 spirit stones" — the cost line every panel shows.
static func requirement_text(recipe: Dictionary) -> String:
	var parts: Array[String] = []
	for entry in (recipe.get("materials", []) as Array):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		parts.append("%d %s" % [int((entry as Dictionary).get("count", 0)),
			material_label(String((entry as Dictionary).get("material", "")))])
	var stones := int(recipe.get("stones", 0))
	if stones > 0:
		parts.append("%d spirit stones" % stones)
	return ", ".join(parts)


## Whether a recipe can be paid for right now. The reason names everything that
## is missing, not just the first thing checked.
static func check(recipe: Dictionary, inventory: Array, stones: int, realm: int) -> Dictionary:
	if recipe.is_empty():
		return {"ok": false, "reason": "unknown recipe", "missing": []}
	var missing: Array[String] = []
	var counts := material_counts(inventory)
	for entry in (recipe.get("materials", []) as Array):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var key := String((entry as Dictionary).get("material", ""))
		var need := maxi(0, int((entry as Dictionary).get("count", 0)))
		var held := int(counts.get(key, 0))
		if held < need:
			missing.append("%d %s" % [need - held, material_label(key)])
	var cost := maxi(0, int(recipe.get("stones", 0)))
	if stones < cost:
		missing.append("%d spirit stones" % (cost - stones))
	var needed_realm := maxi(1, int(recipe.get("realm", 1)))
	if realm < needed_realm:
		missing.append("realm %d" % needed_realm)
	var ok := missing.is_empty()
	return {
		"ok": ok,
		"reason": "" if ok else "needs " + ", ".join(missing),
		"missing": missing,
	}


## Removes a recipe's materials from the satchel and returns the new satchel. An
## unaffordable cost changes nothing, so a caller can check first and consume
## after without ever half-paying.
static func consume(inventory: Array, materials: Array) -> Dictionary:
	var bag := Items.normalize_inventory(inventory)
	var wanted: Dictionary = {}
	for entry in materials:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var key := String((entry as Dictionary).get("material", ""))
		if not is_material_key(key):
			continue
		wanted[key] = int(wanted.get(key, 0)) + maxi(0, int((entry as Dictionary).get("count", 0)))
	var counts := material_counts(bag)
	for key in wanted.keys():
		if int(counts.get(key, 0)) < int(wanted[key]):
			return {"ok": false, "reason": "not enough " + material_label(String(key)), "inventory": bag}
	for key in wanted.keys():
		var left := int(wanted[key])
		var kept: Array = []
		for item in bag:
			var data: Dictionary = item
			if left > 0 and Items.material_key(data) == String(key):
				var take := mini(left, int(data.get("count", 1)))
				data["count"] = int(data.get("count", 1)) - take
				left -= take
			if int(data.get("count", 1)) > 0:
				kept.append(data)
		bag = kept
	return {"ok": true, "reason": "", "inventory": Items.normalize_inventory(bag)}


static func quality_chance(quality_mult: float) -> float:
	return clampf((maxf(1.0, quality_mult) - 1.0) * QUALITY_CHANCE_SCALE, 0.0, MAX_QUALITY_CHANCE)


## Forges one recipe. `key`/`counter` are the item's stream coordinates, so the
## same attempt always produces the same piece; every attempt should advance the
## caller's attempt counter, failures included, or a failed roll would repeat.
func craft(recipe: Dictionary, ilvl: int, key: int, counter: int, quality_mult: float = 1.0,
		failure_mult: float = 1.0) -> Dictionary:
	var out := {"ok": false, "failed": false, "quality": false, "item": {}, "reason": ""}
	if recipe.is_empty():
		out["reason"] = "unknown recipe"
		return out
	var r: RandomNumberGenerator = Rng.stream("craft." + String(recipe.get("id", "")), key, counter)
	if roll_fails(r, float(recipe.get("failure_chance", 0.0)), failure_mult):
		out["failed"] = true
		out["reason"] = "the work fails"
		return out
	var quality := r.randf() < quality_chance(quality_mult)
	var output: Dictionary = recipe.get("output", {})
	var rarity := int(output.get("rarity", 1))
	if quality:
		rarity = mini(ItemGen.RARITY_NAMES.size() - 1, rarity + 1)
	var generator := ItemGen.new(db, Rng)
	var item := generator.generate(maxi(1, ilvl), key, counter, rarity, "", String(output.get("base", "")))
	if item.is_empty():
		out["reason"] = "that base cannot be forged"
		return out
	out["ok"] = true
	out["quality"] = quality
	out["item"] = item
	return out


## Rerolls a piece's affixes. The base, level, rarity and wear are kept — a
## refiner improves a sword, it does not smith a different one.
func refine(item: Dictionary, key: int, counter: int, quality_mult: float = 1.0,
		failure_mult: float = 1.0, divine: bool = false) -> Dictionary:
	var out := {"ok": false, "failed": false, "quality": false, "item": item, "reason": ""}
	if not Items.is_equipment(String(item.get("slot", ""))):
		out["reason"] = "only gear can be refined"
		return out
	if bool(item.get("unique", false)):
		out["reason"] = "an authored relic refuses a smith"
		return out
	var rules := action("refine")
	if rules.is_empty():
		out["reason"] = "refining is not offered"
		return out
	var r: RandomNumberGenerator = Rng.stream("craft.refine", key, counter)
	if not divine and roll_fails(r, float(rules.get("failure_chance", 0.0)), failure_mult):
		out["failed"] = true
		out["reason"] = "the work fails; the piece survives unchanged"
		return out
	# A divine refine is worked in a fire that does not go out:
	# it cannot fail, and the quality outcome is not a hope.
	var quality := divine or r.randf() < quality_chance(quality_mult)
	var rarity := int(item.get("rarity", 0))
	if quality:
		rarity = mini(ItemGen.RARITY_NAMES.size() - 1, rarity + 1)
	var generator := ItemGen.new(db, Rng)
	var refined := generator.generate(
		int(item.get("ilvl", 1)), key, counter, rarity,
		String(item.get("slot", "")), String(item.get("base", "")))
	if refined.is_empty():
		out["reason"] = "the piece cannot be reforged"
		return out
	refined["durability"] = Items.durability_of(item)
	# Provenance survives the reroll: where the piece was found is a
	# fact about the piece, not about its affixes.
	refined["source"] = String(item.get("source", ""))
	# A name the player gave the piece is theirs, not the roll's.
	if bool(item.get("named", false)):
		refined["named"] = true
		refined["name"] = String(item.get("name", ""))
	# An enchantment is not a rolled affix: it survives the reroll whole.
	var kept_enchant: Dictionary = item.get("enchant", {})
	if not kept_enchant.is_empty():
		refined["enchant"] = kept_enchant.duplicate()
		for mod_value in (item.get("mods", []) as Array):
			var kept_mod: Dictionary = mod_value
			if bool(kept_mod.get("enchant", false)):
				(refined["mods"] as Array).append(kept_mod.duplicate())
	out["ok"] = true
	out["quality"] = quality
	out["item"] = refined
	return out


## What raising a piece one item level costs, and how likely the work is
## to fail. There is no level cap: the price and the risk are the ceiling,
## and both climb with every level already gained.
static func upgrade_cost(item: Dictionary) -> Dictionary:
	var ilvl := int(item.get("ilvl", 1))
	var rarity := int(item.get("rarity", 0))
	return {
		"stones": 25 * (ilvl + 1) + 10 * rarity,
		"materials": [{"material": "ore", "count": 2 + ilvl / 3}],
		"failure_chance": clampf(0.05 + 0.03 * float(ilvl + 1), 0.0, 0.60),
		"realm": 1,
	}


## Raises a piece one item level. The affixes it already carries stay —
## each value is re-rolled inside its affix's tier at the new level, so
## an upgrade can roll low as well as high. Failure keeps the piece but
## strains it: a quarter of its durability is spent in the attempt.
func upgrade(item: Dictionary, key: int, counter: int, failure_mult: float = 1.0) -> Dictionary:
	var out := {"ok": false, "failed": false, "item": item, "reason": ""}
	if not Items.is_equipment(String(item.get("slot", ""))):
		out["reason"] = "only gear can be upgraded"
		return out
	if bool(item.get("unique", false)):
		out["reason"] = "an authored relic refuses a smith"
		return out
	var cost := upgrade_cost(item)
	var r: RandomNumberGenerator = Rng.stream("craft.upgrade", key, counter)
	if roll_fails(r, float(cost["failure_chance"]), failure_mult):
		var strained: Dictionary = item.duplicate(true)
		var maximum := Items.max_durability(String(item.get("slot", "")))
		strained["durability"] = maxf(0.0, Items.durability_of(item) - maximum * 0.25)
		out["failed"] = true
		out["item"] = strained
		out["reason"] = "the work fails; the piece is strained"
		return out
	var upgraded: Dictionary = item.duplicate(true)
	var new_ilvl := int(item.get("ilvl", 1)) + 1
	upgraded["ilvl"] = new_ilvl
	var mods: Array = []
	for mod_value in item.get("mods", []):
		var mod: Dictionary = (mod_value as Dictionary).duplicate()
		if not bool(mod.get("enchant", false)):
			var affix: Dictionary = db.by_id("prefix", String(mod.get("id", "")))
			if affix.is_empty():
				affix = db.by_id("suffix", String(mod.get("id", "")))
			if not affix.is_empty():
				var tier_index := ItemGen.tier_for(affix, new_ilvl)
				var tier := ItemGen.tier_data(affix, tier_index)
				var value := ItemGen.value_roll(affix, tier, r)
				mod["value"] = value
				mod["tier"] = tier_index + 1
				mod["text"] = ItemGen.affix_text(affix, value)
		mods.append(mod)
	upgraded["mods"] = mods
	var base: Dictionary = db.base_item(String(item.get("base", "")))
	upgraded["value"] = int(ceil(float(base.get("value", 5))
		* ItemGen.RARITY_MULT[int(item.get("rarity", 0))] * (1.0 + float(new_ilvl) * 0.15)))
	out["ok"] = true
	out["item"] = upgraded
	return out


## Ore returned for breaking a piece down. Rarer and higher pieces give more; a
## relic or a non-gear item gives none.
static func disassemble_ore(item: Dictionary) -> int:
	if not Items.is_equipment(String(item.get("slot", ""))):
		return 0
	if bool(item.get("unique", false)):
		return 0
	return maxi(1, ORE_BASE + int(item.get("rarity", 0)) * ORE_PER_RARITY + int(item.get("ilvl", 1)) / 2)


## Lays one lasting enchantment on a piece of gear (Directive 12.2: Enchant).
## The enchantment rides in the piece's mods like an affix, flagged, with its
## own record on the item; there is one per piece, and a new one replaces the
## old. Failure is gentle by design: the materials are spent at the forge, but
## the piece — and any enchantment it already carries — is untouched.
func enchant(item: Dictionary, enchant_id: String, key: int, counter: int, failure_mult: float = 1.0) -> Dictionary:
	var out := {"ok": false, "failed": false, "item": item, "reason": ""}
	if not Items.is_equipment(String(item.get("slot", ""))):
		out["reason"] = "only gear can be enchanted"
		return out
	if bool(item.get("unique", false)):
		out["reason"] = "an authored relic refuses a smith"
		return out
	var data: Dictionary = db.by_id("enchant", enchant_id)
	if data.is_empty():
		out["reason"] = "unknown enchantment"
		return out
	var slots: Array = data.get("slots", [])
	if not slots.is_empty() and not slots.has(String(item.get("slot", ""))):
		out["reason"] = "that enchantment will not take on this piece"
		return out
	var rules := action("enchant")
	if rules.is_empty():
		out["reason"] = "enchanting is not offered here"
		return out
	var r := Rng.stream("craft.enchant", key, counter)
	if roll_fails(r, float(rules.get("failure_chance", 0.0)), failure_mult):
		out["failed"] = true
		out["reason"] = "the working fails; the piece keeps what it had"
		return out
	var worked: Dictionary = item.duplicate(true)
	var tier_index := ItemGen.tier_for(data, int(item.get("ilvl", 1)))
	var tier := ItemGen.tier_data(data, tier_index)
	var lo := float(tier.get("min", data.get("min", 0.0)))
	var hi := float(tier.get("max", data.get("max", lo)))
	var value := lo + r.randf() * maxf(0.0, hi - lo)
	if String(data.get("unit", "")) == "%" or hi >= 10.0:
		value = snappedf(value, 0.1)
	else:
		value = maxf(1.0, roundf(value))
	var record := {
		"id": enchant_id,
		"name": String(data.get("name", "")),
		"stat": String(data.get("stat", "")),
		"value": value,
		"text": ItemGen.affix_text(data, value),
	}
	var mods: Array = []
	for mod_value in (worked.get("mods", []) as Array):
		var mod: Dictionary = mod_value
		if not bool(mod.get("enchant", false)):
			mods.append(mod)
	mods.append({
		"id": enchant_id,
		"stat": String(data.get("stat", "")),
		"value": value,
		"tier": tier_index + 1,
		"text": String(record["text"]),
		"enchant": true,
	})
	worked["mods"] = mods
	worked["enchant"] = record
	out["ok"] = true
	out["item"] = worked
	return out


## How many rolled affixes a fused piece may hold: its rarity's natural count
## (ItemGen rolls up to [0, 1, 2, 3] per side) plus two bought by the fusion.
static func fuse_ceiling(rarity: int) -> int:
	return [0, 2, 4, 6][clampi(rarity, 0, 3)] + 2


## Feeds a donor piece into a chassis of the same slot (Directive 12.2: Fuse).
## The donor is consumed by the attempt itself — main removes it on success
## and failure alike; this function only judges the work. On success the
## chassis takes in the donor's rolled affixes whose ids it lacks, up to the
## fusion ceiling, and rises to the greater of the two levels and rarities.
## Enchantments never transfer; the chassis's own enchantment survives.
func fuse(chassis: Dictionary, donor: Dictionary, key: int, counter: int, failure_mult: float = 1.0) -> Dictionary:
	var out := {"ok": false, "failed": false, "item": chassis, "reason": "", "transferred": 0}
	if not Items.is_equipment(String(chassis.get("slot", ""))) or not Items.is_equipment(String(donor.get("slot", ""))):
		out["reason"] = "only gear can be fused"
		return out
	if String(chassis.get("id", "")) == String(donor.get("id", "")):
		out["reason"] = "a piece cannot be fused into itself"
		return out
	if bool(chassis.get("unique", false)) or bool(donor.get("unique", false)):
		out["reason"] = "an authored relic refuses a smith"
		return out
	if String(chassis.get("slot", "")) != String(donor.get("slot", "")):
		out["reason"] = "the two pieces must share a slot"
		return out
	var rules := action("fuse")
	if rules.is_empty():
		out["reason"] = "fusion is not offered here"
		return out
	var r := Rng.stream("craft.fuse", key, counter)
	if roll_fails(r, float(rules.get("failure_chance", 0.0)), failure_mult):
		out["failed"] = true
		out["reason"] = "the fusion collapses; the donor is lost"
		return out
	var worked: Dictionary = chassis.duplicate(true)
	var new_rarity := maxi(int(chassis.get("rarity", 0)), int(donor.get("rarity", 0)))
	var ceiling := fuse_ceiling(new_rarity)
	var held: Dictionary = {}
	var rolled := 0
	for mod_value in (worked.get("mods", []) as Array):
		var mod: Dictionary = mod_value
		held[String(mod.get("id", ""))] = true
		if not bool(mod.get("enchant", false)):
			rolled += 1
	var mods: Array = (worked.get("mods", []) as Array).duplicate()
	var transferred := 0
	for mod_value in (donor.get("mods", []) as Array):
		var mod: Dictionary = mod_value
		if bool(mod.get("enchant", false)):
			continue
		if held.has(String(mod.get("id", ""))):
			continue
		if rolled >= ceiling:
			break
		mods.append(mod.duplicate())
		held[String(mod.get("id", ""))] = true
		rolled += 1
		transferred += 1
	worked["mods"] = mods
	worked["ilvl"] = maxi(int(chassis.get("ilvl", 1)), int(donor.get("ilvl", 1)))
	if new_rarity != int(chassis.get("rarity", 0)):
		worked["rarity"] = new_rarity
		worked["rarity_name"] = ItemGen.RARITY_NAMES[new_rarity]
		if not bool(worked.get("named", false)):
			worked["name"] = "%s %s" % [ItemGen.RARITY_NAMES[new_rarity], String(worked.get("base_name", "piece"))]
	var base: Dictionary = db.base_item(String(worked.get("base", "")))
	if not base.is_empty():
		worked["value"] = int(ceil(float(base.get("value", 0)) * ItemGen.RARITY_MULT[new_rarity]
			* (1.0 + float(worked["ilvl"]) * 0.15)))
	out["ok"] = true
	out["item"] = worked
	out["transferred"] = transferred
	return out


## The one failure roll every working in the game makes — the
## forge's verbs and the cauldron alike: the row's declared chance,
## scaled by the maker's failure multiplier, both clamped, drawn
## once from the caller's stream.
static func roll_fails(r: RandomNumberGenerator, failure_chance: float, failure_mult: float) -> bool:
	return r.randf() < clampf(failure_chance * clampf(failure_mult, 0.0, 1.0), 0.0, 1.0)


## The pool law every affix roll in the game obeys — generation's own
## (ItemGen._pick_affixes): an affix gated more than two levels above
## the piece never takes, and the slot's own weight rules decide the
## odds, a slot weight of zero removing the affix for that slot
## entirely. Returns the affix's weight for the piece, or 0 when the
## law refuses it.
static func _pool_law(affix: Dictionary, slot: String, ilvl: int) -> int:
	if int(affix.get("ilvl", 1)) > ilvl + 2:
		return 0
	return ItemGen.affix_weight(affix, slot)


## One weighted draw from a pool the law already filtered, on the
## caller's stream: the forge's own pick, kept beside its pool law so
## the two forge paths can never drift apart again.
static func _pick_from_pool(pool: Array, weights: Array, r: RandomNumberGenerator) -> Dictionary:
	var total := 0
	for w in weights:
		total += int(w)
	var roll := r.randf() * float(total)
	var picked: Dictionary = pool[0]
	var acc := 0.0
	for i in pool.size():
		acc += float(int(weights[i]))
		if roll <= acc:
			picked = pool[i]
			break
	return picked


## Reforges ONE rolled affix on a piece (Directive 12.2's item manipulation,
## the surgical sibling of Refine): the named affix is struck out and a new
## one of the same kind — prefix for prefix, suffix for suffix — is rolled in
## its place at the piece's level, never duplicating an affix the piece
## already carries. The enchantment is not a rolled affix and refuses.
## Failure spends the materials and changes nothing.
func reforge_affix(item: Dictionary, affix_id: String, key: int, counter: int, failure_mult: float = 1.0) -> Dictionary:
	var out := {"ok": false, "failed": false, "item": item, "reason": "", "mod_text": ""}
	if not Items.is_equipment(String(item.get("slot", ""))):
		out["reason"] = "only gear can be reforged"
		return out
	if bool(item.get("unique", false)):
		out["reason"] = "an authored relic refuses a smith"
		return out
	var mods: Array = item.get("mods", [])
	var target := -1
	for i in mods.size():
		var mod: Dictionary = mods[i]
		if String(mod.get("id", "")) == affix_id:
			if bool(mod.get("enchant", false)):
				out["reason"] = "an enchantment is not a rolled affix"
				return out
			target = i
	if target < 0:
		out["reason"] = "the piece does not carry that affix"
		return out
	var kind := ""
	if not db.by_id("prefix", affix_id).is_empty():
		kind = "prefix"
	elif not db.by_id("suffix", affix_id).is_empty():
		kind = "suffix"
	if kind == "":
		out["reason"] = "that affix is not in the smith's books"
		return out
	var held: Dictionary = {}
	for mod_value in mods:
		held[String((mod_value as Dictionary).get("id", ""))] = true
	# Generation's exclusion law binds the smith too: a group the piece
	# already carries — or one its carried affixes exclude — is closed
	# to the reforge, so no verb assembles what a drop may not roll.
	var held_groups: Dictionary = {}
	var held_blocked: Dictionary = {}
	for mod_value in mods:
		var held_affix: Dictionary = db.by_id("prefix", String((mod_value as Dictionary).get("id", "")))
		if held_affix.is_empty():
			held_affix = db.by_id("suffix", String((mod_value as Dictionary).get("id", "")))
		if held_affix.is_empty():
			continue
		var held_group := ItemGen.group_of(held_affix)
		held_groups[held_group] = true
		held_blocked[held_group] = true
		for group_value in (held_affix.get("excludes", []) as Array):
			held_blocked[String(group_value)] = true
	var pool: Array = []
	var pool_weights: Array = []
	for affix_value in db.affixes_for(String(item.get("slot", "")), kind):
		var affix: Dictionary = affix_value
		if held.has(String(affix.get("id", ""))):
			continue
		if held_blocked.has(ItemGen.group_of(affix)):
			continue
		var refused := false
		for group_value in (affix.get("excludes", []) as Array):
			if held_groups.has(String(group_value)):
				refused = true
				break
		if refused:
			continue
		var law_weight := _pool_law(affix, String(item.get("slot", "")), int(item.get("ilvl", 1)))
		if law_weight <= 0:
			continue
		pool.append(affix)
		pool_weights.append(law_weight)
	if pool.is_empty():
		out["reason"] = "no other affix of its kind will take"
		return out
	var rules := action("reforge")
	if rules.is_empty():
		out["reason"] = "reforging is not offered here"
		return out
	var r := Rng.stream("craft.reforge", key, counter)
	if roll_fails(r, float(rules.get("failure_chance", 0.0)), failure_mult):
		out["failed"] = true
		out["reason"] = "the reforging fails; the affix stands"
		return out
	var picked: Dictionary = _pick_from_pool(pool, pool_weights, r)
	var tier_index := ItemGen.tier_for(picked, int(item.get("ilvl", 1)))
	var tier := ItemGen.tier_data(picked, tier_index)
	var value := ItemGen.value_roll(picked, tier, r)
	var worked: Dictionary = item.duplicate(true)
	var new_mods: Array = (worked.get("mods", []) as Array).duplicate()
	new_mods[target] = {
		"id": String(picked.get("id", "")),
		"stat": String(picked.get("stat", "")),
		"value": value,
		"tier": tier_index + 1,
		"text": ItemGen.affix_text(picked, value),
	}
	worked["mods"] = new_mods
	out["ok"] = true
	out["item"] = worked
	out["mod_text"] = String(new_mods[target].get("text", ""))
	return out


## How many rolled affixes a grade can hold (Itemization Phase H):
## the counts generation itself rolls (Phase B), at most three of
## either kind. A mundane piece holds none.
static func affix_capacity(rarity: int) -> int:
	return [0, 2, 4, 6][clampi(rarity, 0, 3)]


## The rolled affixes a piece carries (enchantments are not rolled
## affixes and never count, here or anywhere at the forge).
static func rolled_mods(item: Dictionary) -> Array:
	var out: Array = []
	for mod_value in (item.get("mods", []) as Array):
		var mod: Dictionary = mod_value
		if not bool(mod.get("enchant", false)):
			out.append(mod)
	return out


## Rolls one new affix onto a piece under the same law generation
## and the reforge obey: no held id, no held group, no excluded
## group either way, weighted by the pool. The kind is the side
## with room and fewer mods; a tie is the stream's choice. Returns
## the mod, or {} when no affix will take.
func _roll_new_affix(item: Dictionary, capacity: int, r: RandomNumberGenerator) -> Dictionary:
	var mods := rolled_mods(item)
	if mods.size() >= capacity:
		return {}
	var held: Dictionary = {}
	var held_groups: Dictionary = {}
	var held_blocked: Dictionary = {}
	var kind_counts := {"prefix": 0, "suffix": 0}
	for mod_value in mods:
		var mod: Dictionary = mod_value
		var mod_id := String(mod.get("id", ""))
		held[mod_id] = true
		var affix: Dictionary = db.by_id("prefix", mod_id)
		var kind := "prefix"
		if affix.is_empty():
			affix = db.by_id("suffix", mod_id)
			kind = "suffix"
		if affix.is_empty():
			continue
		kind_counts[kind] = int(kind_counts[kind]) + 1
		var group := ItemGen.group_of(affix)
		held_groups[group] = true
		held_blocked[group] = true
		for group_value in (affix.get("excludes", []) as Array):
			held_blocked[String(group_value)] = true
	var kinds: Array[String] = []
	if int(kind_counts["prefix"]) < 3:
		kinds.append("prefix")
	if int(kind_counts["suffix"]) < 3:
		kinds.append("suffix")
	if kinds.is_empty():
		return {}
	kinds.sort_custom(func(a: String, b: String) -> bool: return int(kind_counts[a]) < int(kind_counts[b]))
	if kinds.size() == 2 and int(kind_counts[kinds[0]]) == int(kind_counts[kinds[1]]):
		if r.randf() < 0.5:
			kinds.reverse()
	for kind_value in kinds:
		var kind: String = kind_value
		var pool: Array = []
		var pool_weights: Array = []
		for affix_value in db.affixes_for(String(item.get("slot", "")), kind):
			var affix: Dictionary = affix_value
			if held.has(String(affix.get("id", ""))):
				continue
			if held_blocked.has(ItemGen.group_of(affix)):
				continue
			var refused := false
			for group_value in (affix.get("excludes", []) as Array):
				if held_groups.has(String(group_value)):
					refused = true
					break
			if refused:
				continue
			var law_weight := _pool_law(affix, String(item.get("slot", "")), int(item.get("ilvl", 1)))
			if law_weight <= 0:
				continue
			pool.append(affix)
			pool_weights.append(law_weight)
		if pool.is_empty():
			continue
		var picked: Dictionary = _pick_from_pool(pool, pool_weights, r)
		var tier_index := ItemGen.tier_for(picked, int(item.get("ilvl", 1)))
		var tier := ItemGen.tier_data(picked, tier_index)
		var value := ItemGen.value_roll(picked, tier, r)
		return {
			"id": String(picked.get("id", "")),
			"stat": String(picked.get("stat", "")),
			"value": value,
			"tier": tier_index + 1,
			"text": ItemGen.affix_text(picked, value),
		}
	return {}


## Raises a piece one grade (directive §16: upgrade normal into
## magic, magic into rare). The piece stays itself — base, level,
## affixes, enchantment, name — and gains one new affix as the
## higher grade opens. Treasure is the ceiling.
func promote(item: Dictionary, key: int, counter: int, failure_mult: float = 1.0) -> Dictionary:
	var out := {"ok": false, "failed": false, "item": item, "reason": ""}
	if not Items.is_equipment(String(item.get("slot", ""))):
		out["reason"] = "only gear can be promoted"
		return out
	if bool(item.get("unique", false)):
		out["reason"] = "an authored relic refuses a smith"
		return out
	var rarity := int(item.get("rarity", 0))
	if rarity >= ItemGen.RARITY_NAMES.size() - 1:
		out["reason"] = "the piece is already Treasure; there is no higher grade"
		return out
	var rules := action("promote")
	if rules.is_empty():
		out["reason"] = "promotion is not offered here"
		return out
	var r: RandomNumberGenerator = Rng.stream("craft.promote", key, counter)
	if roll_fails(r, float(rules.get("failure_chance", 0.0)), failure_mult):
		out["failed"] = true
		out["reason"] = "the promotion fails; the piece survives unchanged"
		return out
	var worked: Dictionary = item.duplicate(true)
	var gained := _roll_new_affix(worked, affix_capacity(rarity + 1), r)
	if gained.is_empty():
		out["reason"] = "no affix will take to the higher grade"
		return out
	var new_mods: Array = (worked.get("mods", []) as Array).duplicate()
	new_mods.append(gained)
	worked["mods"] = new_mods
	worked["rarity"] = rarity + 1
	worked["rarity_name"] = String(ItemGen.RARITY_NAMES[rarity + 1])
	out["ok"] = true
	out["item"] = worked
	out["mod_text"] = String(gained.get("text", ""))
	return out


## Works one more affix into a piece that still has room for its
## grade (directive §16: add eligible modifiers). A mundane piece
## has no room at all — promotion is its road up.
func imbue(item: Dictionary, key: int, counter: int, failure_mult: float = 1.0) -> Dictionary:
	var out := {"ok": false, "failed": false, "item": item, "reason": ""}
	if not Items.is_equipment(String(item.get("slot", ""))):
		out["reason"] = "only gear can be imbued"
		return out
	if bool(item.get("unique", false)):
		out["reason"] = "an authored relic refuses a smith"
		return out
	var rarity := int(item.get("rarity", 0))
	if rolled_mods(item).size() >= affix_capacity(rarity):
		out["reason"] = "a mundane piece has no room for affixes — promote it first" if rarity == 0 \
			else "the piece already holds all its grade allows"
		return out
	var rules := action("imbue")
	if rules.is_empty():
		out["reason"] = "imbuing is not offered here"
		return out
	var r: RandomNumberGenerator = Rng.stream("craft.imbue", key, counter)
	if roll_fails(r, float(rules.get("failure_chance", 0.0)), failure_mult):
		out["failed"] = true
		out["reason"] = "the imbuing fails; the piece survives unchanged"
		return out
	var worked: Dictionary = item.duplicate(true)
	var gained := _roll_new_affix(worked, affix_capacity(rarity), r)
	if gained.is_empty():
		out["reason"] = "no affix will take to this piece"
		return out
	var new_mods: Array = (worked.get("mods", []) as Array).duplicate()
	new_mods.append(gained)
	worked["mods"] = new_mods
	out["ok"] = true
	out["item"] = worked
	out["mod_text"] = String(gained.get("text", ""))
	return out


## Rerolls the numbers and nothing else (directive §16: reroll
## numerical values). Every rolled affix keeps its id and its tier;
## only its value is drawn anew inside that tier.
func attune(item: Dictionary, key: int, counter: int, failure_mult: float = 1.0) -> Dictionary:
	var out := {"ok": false, "failed": false, "item": item, "reason": ""}
	if not Items.is_equipment(String(item.get("slot", ""))):
		out["reason"] = "only gear can be attuned"
		return out
	if bool(item.get("unique", false)):
		out["reason"] = "an authored relic refuses a smith"
		return out
	if rolled_mods(item).is_empty():
		out["reason"] = "the piece carries no rolled affix to attune"
		return out
	var rules := action("attune")
	if rules.is_empty():
		out["reason"] = "attuning is not offered here"
		return out
	var r: RandomNumberGenerator = Rng.stream("craft.attune", key, counter)
	if roll_fails(r, float(rules.get("failure_chance", 0.0)), failure_mult):
		out["failed"] = true
		out["reason"] = "the attuning fails; the piece survives unchanged"
		return out
	var worked: Dictionary = item.duplicate(true)
	var new_mods: Array = []
	for mod_value in (worked.get("mods", []) as Array):
		var mod: Dictionary = (mod_value as Dictionary).duplicate()
		if not bool(mod.get("enchant", false)):
			var affix: Dictionary = db.by_id("prefix", String(mod.get("id", "")))
			if affix.is_empty():
				affix = db.by_id("suffix", String(mod.get("id", "")))
			if not affix.is_empty():
				var tiers: Array = affix.get("tiers", [])
				if not tiers.is_empty():
					var tier_index := clampi(int(mod.get("tier", 1)) - 1, 0, tiers.size() - 1)
					var value := ItemGen.value_roll(affix, ItemGen.tier_data(affix, tier_index), r)
					mod["value"] = value
					mod["text"] = ItemGen.affix_text(affix, value)
		new_mods.append(mod)
	worked["mods"] = new_mods
	out["ok"] = true
	out["item"] = worked
	return out


## Refines one affix a single tier higher (directive §16: refine
## modifier tiers where explicitly permitted — this verb is the
## permission). The value is drawn anew in the new tier.
func elevate(item: Dictionary, affix_id: String, key: int, counter: int, failure_mult: float = 1.0) -> Dictionary:
	var out := {"ok": false, "failed": false, "item": item, "reason": "", "mod_text": ""}
	if not Items.is_equipment(String(item.get("slot", ""))):
		out["reason"] = "only gear can be elevated"
		return out
	if bool(item.get("unique", false)):
		out["reason"] = "an authored relic refuses a smith"
		return out
	var mods: Array = item.get("mods", [])
	var target := -1
	for i in mods.size():
		var mod: Dictionary = mods[i]
		if String(mod.get("id", "")) == affix_id:
			if bool(mod.get("enchant", false)):
				out["reason"] = "an enchantment is not a rolled affix"
				return out
			target = i
	if target < 0:
		out["reason"] = "the piece does not carry that affix"
		return out
	var affix: Dictionary = db.by_id("prefix", affix_id)
	if affix.is_empty():
		affix = db.by_id("suffix", affix_id)
	if affix.is_empty():
		out["reason"] = "that affix is not in the smith's books"
		return out
	var tiers: Array = affix.get("tiers", [])
	var tier_index := int((mods[target] as Dictionary).get("tier", 1)) - 1
	if tier_index >= tiers.size() - 1:
		out["reason"] = "the affix already stands at its highest tier"
		return out
	var rules := action("elevate")
	if rules.is_empty():
		out["reason"] = "elevating is not offered here"
		return out
	var r: RandomNumberGenerator = Rng.stream("craft.elevate", key, counter)
	if roll_fails(r, float(rules.get("failure_chance", 0.0)), failure_mult):
		out["failed"] = true
		out["reason"] = "the elevation fails; the affix stands"
		return out
	var value := ItemGen.value_roll(affix, ItemGen.tier_data(affix, tier_index + 1), r)
	var worked: Dictionary = item.duplicate(true)
	var new_mods: Array = (worked.get("mods", []) as Array).duplicate()
	var raised: Dictionary = (new_mods[target] as Dictionary).duplicate()
	raised["tier"] = tier_index + 2
	raised["value"] = value
	raised["text"] = ItemGen.affix_text(affix, value)
	new_mods[target] = raised
	worked["mods"] = new_mods
	out["ok"] = true
	out["item"] = worked
	out["mod_text"] = String(raised.get("text", ""))
	return out


## Strikes one rolled affix from a piece (directive §16: remove
## modifiers). The work cannot fail — the stones are the price —
## and an enchantment is not a rolled affix.
func strip(item: Dictionary, affix_id: String) -> Dictionary:
	var out := {"ok": false, "failed": false, "item": item, "reason": ""}
	if not Items.is_equipment(String(item.get("slot", ""))):
		out["reason"] = "only gear can be stripped"
		return out
	if bool(item.get("unique", false)):
		out["reason"] = "an authored relic refuses a smith"
		return out
	var worked: Dictionary = item.duplicate(true)
	var new_mods: Array = []
	var removed := false
	for mod_value in (worked.get("mods", []) as Array):
		var mod: Dictionary = mod_value
		if not removed and String(mod.get("id", "")) == affix_id:
			if bool(mod.get("enchant", false)):
				out["reason"] = "an enchantment is not a rolled affix"
				return out
			removed = true
			continue
		new_mods.append(mod)
	if not removed:
		out["reason"] = "the piece does not carry that affix"
		return out
	worked["mods"] = new_mods
	out["ok"] = true
	out["item"] = worked
	return out


## What honing a piece one quality step costs. The price climbs
## with every step already taken — that climb, and the hard cap
## at twenty, are the whole ceiling (directive §17: no unlimited
## enhancement loops).
static func hone_cost(item: Dictionary) -> Dictionary:
	var quality := clampi(int(item.get("quality", 0)), 0, 20)
	return {
		"stones": 25 * (quality + 1),
		"materials": [{"material": "ore", "count": 1 + quality / 5}],
		"failure_chance": 0.0,
		"realm": 1,
	}


## Improves a piece's quality by one step (directive §17). Quality
## is the steel itself — it scales the base damage and armor in
## Equipment.stat_map and never touches an affix. Deterministic:
## the rising price is the gate, not a dice roll.
func hone(item: Dictionary) -> Dictionary:
	var out := {"ok": false, "failed": false, "item": item, "reason": ""}
	if not Items.is_equipment(String(item.get("slot", ""))):
		out["reason"] = "only gear can be honed"
		return out
	if bool(item.get("unique", false)):
		out["reason"] = "an authored relic refuses a smith"
		return out
	var quality := clampi(int(item.get("quality", 0)), 0, 20)
	if quality >= 20:
		out["reason"] = "the piece is already at perfect quality"
		return out
	var worked: Dictionary = item.duplicate(true)
	worked["quality"] = quality + 1
	out["ok"] = true
	out["item"] = worked
	return out


## Everything breaking a piece down returns (directive §16:
## salvage equipment, recover crafting materials). Ore follows the
## standing formula; the grade's bound spirit comes back as
## essence; a dense, high, rich piece yields one marrow. A relic
## or a non-gear item gives nothing — the ore gates decide.
static func salvage_return(item: Dictionary) -> Dictionary:
	var out := {"ore": disassemble_ore(item), "essence": 0, "marrow": 0}
	if int(out["ore"]) <= 0:
		return out
	var rarity := int(item.get("rarity", 0))
	out["essence"] = rarity
	if rarity >= 2 and int(item.get("ilvl", 1)) >= 8:
		out["marrow"] = 1
	return out

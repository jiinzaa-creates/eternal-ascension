class_name Alchemy
extends RefCounted
## Brewing and drinking.
##
## Potions are data (`data/alchemy.json`): a recipe names a consumable base, its
## herbs and cores, a stone cost, a realm gate, a failure chance and one effect.
## `Alchemy` turns a recipe into a normal canonical consumable and answers what
## that consumable does when used.
##
## A potion's strength is its `potency`, stored on the item so a brew keeps its
## quality through a save. Skill does not lift a pill's rarity (a consumable has
## none); it raises potency, which is why two pills of the same base can differ.

const STATION := "station.alchemy"
const EFFECTS: Array[String] = ["qi", "heal", "cleanse", "lifespan", "resurrect", "vessel", "poison"]
const EFFECT_LABELS := {"qi": "Qi", "heal": "health", "cleanse": "contamination",
	"lifespan": "years of life", "resurrect": "a cheated death", "vessel": "a waiting body",
	"poison": "venom"}
## Potency gained per point of INT quality above an ordinary smith.
const POTENCY_PER_QUALITY := 0.35
## Extra potency for an exceptional brew (the quality roll).
const EXCEPTIONAL_BONUS := 0.25
const MIN_POTENCY := 0.1
const MAX_POTENCY := 5.0
## The unlisted trial (Directive 12.2, Experiment): two herbs and ten
## stones staked on a question no recipe names. A deliberate trial
## surfaces a lost recipe two times in five — far better than the one
## in seven an idle brew manages — because the asking is the work.
## The rest of the time the pot answers with fumes or insight.
const EXPERIMENT_HERBS := 2
const EXPERIMENT_STONES := 10
const EXPERIMENT_DISCOVERY_CHANCE := 0.40
const EXPERIMENT_FUMES_CHANCE := 0.30


static func experiment_discovers(roll: float) -> bool:
	return roll < EXPERIMENT_DISCOVERY_CHANCE


static func experiment_fumes(roll: float) -> bool:
	return roll < EXPERIMENT_FUMES_CHANCE

var db: Node


func _init(database: Node) -> void:
	db = database


func recipes() -> Array:
	return db.potions if db != null else []


## The cauldron of a tier, or the earthen pot for any tier the
## ladder does not name.
func cauldron(tier: int) -> Dictionary:
	if db == null:
		return {}
	for entry in db.cauldrons:
		if int((entry as Dictionary).get("tier", 0)) == tier:
			return entry
	return db.by_id("cauldron", "cauldron.earthen")


## The next cauldron above a tier, or {} at the top of the ladder.
func next_cauldron(tier: int) -> Dictionary:
	if db == null:
		return {}
	for entry in db.cauldrons:
		if int((entry as Dictionary).get("tier", 0)) == tier + 1:
			return entry
	return {}


func recipe(id: String) -> Dictionary:
	return db.potion(id) if db != null else {}


## The potion a consumable was brewed from, by base. World-dropped pills share
## their base, so a found Qi pill is drinkable exactly like a brewed one.
func recipe_for_item(item: Dictionary) -> Dictionary:
	if db == null or String(item.get("slot", "")) != "consumable":
		return {}
	var base_id := String(item.get("base", ""))
	for entry in db.potions:
		if String((entry as Dictionary).get("base", "")) == base_id:
			return entry
	return {}


func effect_for(item: Dictionary) -> Dictionary:
	var entry := recipe_for_item(item)
	if entry.is_empty():
		return {}
	var effect: Variant = entry.get("effect", {})
	return effect if typeof(effect) == TYPE_DICTIONARY else {}


static func is_effect(id: String) -> bool:
	return EFFECTS.has(id)


static func potency_of(item: Dictionary) -> float:
	return clampf(float(item.get("potency", 1.0)), MIN_POTENCY, MAX_POTENCY)


## What one pill of this item actually restores. Potency is the brew's quality.
static func effect_amount(effect: Dictionary, item: Dictionary) -> float:
	return maxf(0.0, float(effect.get("amount", 0.0))) * potency_of(item)


static func effect_text(recipe: Dictionary) -> String:
	var effect: Dictionary = recipe.get("effect", {})
	return effect_line(effect, float(effect.get("amount", 0.0)))


## The one wording for what an effect does, at a stated amount —
## the recipe book, the satchel's detail and any future surface
## read the same sentence. (The use-toast in main is outcome
## narration — "purged", "gained … years in all" — a different
## job, and stays its own.)
static func effect_line(effect: Dictionary, amount: float) -> String:
	var id := String(effect.get("id", ""))
	var label := String(EFFECT_LABELS.get(id, id))
	if id == "cleanse":
		return "Purges %.0f contamination" % amount
	if id == "poison":
		return "Coats a weapon: %d strikes of venom, %.0f a second for %.0f seconds" % [
			int(effect.get("strikes", 6)), amount, float(effect.get("duration", 4.0))]
	return "Restores %.0f %s" % [amount, label]


## The potency a brew ends with. Quality is continuous (INT) plus a discrete
## exceptional roll, so a skilled alchemist always gets something stronger and
## sometimes gets something much stronger.
static func potency_for(quality_mult: float, exceptional: bool) -> float:
	var base := 1.0 + maxf(0.0, quality_mult - 1.0) * POTENCY_PER_QUALITY
	if exceptional:
		base += EXCEPTIONAL_BONUS
	return clampf(base, MIN_POTENCY, MAX_POTENCY)


## Brews one recipe. Pure in `(recipe, ilvl, key, counter, quality_mult)`; the
## caller advances its attempt counter on every try, failures included.
func brew(recipe: Dictionary, ilvl: int, key: int, counter: int, quality_mult: float = 1.0,
		failure_mult: float = 1.0, potency_bonus: float = 0.0) -> Dictionary:
	var out := {"ok": false, "failed": false, "quality": false, "item": {}, "reason": "", "event": ""}
	if recipe.is_empty():
		out["reason"] = "unknown potion"
		return out
	var r: RandomNumberGenerator = Rng.stream("brew." + String(recipe.get("id", "")), key, counter)
	if Crafting.roll_fails(r, float(recipe.get("failure_chance", 0.0)), failure_mult):
		out["failed"] = true
		out["reason"] = "the brew spoils"
		# A spoiled brew sometimes bites back: the furnace event.
		if r.randf() < 0.20:
			out["event"] = "backfire"
		return out
	var exceptional := r.randf() < Crafting.quality_chance(quality_mult)
	var generator := ItemGen.new(db, Rng)
	var item := generator.generate(
		maxi(1, ilvl), key, counter, 0, "consumable", String(recipe.get("base", "")))
	if item.is_empty():
		out["reason"] = "that base cannot be brewed"
		return out
	var potency := potency_for(quality_mult, exceptional) + potency_bonus
	# The furnace has moods of its own, rolled on the same stream.
	var event_roll := r.randf()
	if event_roll < 0.10:
		out["event"] = "resonance"
	elif event_roll < 0.20:
		out["event"] = "flare"
		potency += 0.4
	item["potency"] = clampf(potency, MIN_POTENCY, MAX_POTENCY)
	out["ok"] = true
	out["quality"] = exceptional
	out["item"] = item
	return out

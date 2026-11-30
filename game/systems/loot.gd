class_name Loot
extends RefCounted
## Data-driven loot tables.
##
## A table names one source (`kill.wild`, `kill.elite`, `kill.boss`, the chest
## kinds, the inheritance altar) and owns every decision the call sites used to
## hard-code: how many rolls, whether the roll is empty, the rarity weights, the
## slot weights, an item-level bonus and a purse.
##
## `ItemGen` still decides what the item *is*; `Loot` only decides which roll to
## ask for. One stream per `(source, key, counter)` drives the table, and
## `ItemGen` keeps its own stream per item, so editing a weight cannot reshuffle
## items that were already generated and the same kill always drops the same
## thing.

const DEFAULT_TABLE := "kill.wild"

## The materials a loot table or a realm family may pay. One
## vocabulary, owned here: DB validation and the hidden-realm
## validator both check against this list, so a fourth material
## joins the game by editing one line.
const DROP_MATERIALS: Array[String] = ["herb", "ore", "marrow"]
## A table may ask for at most this many pieces, which bounds one kill's drops.
const MAX_ROLLS := 4
## Sources the game actually calls. A data file missing one would fall back to
## the wild table silently, so validation requires every one of them.
const REQUIRED_SOURCES: Array[String] = [
	"kill.wild", "kill.magic", "kill.elite", "kill.rare", "kill.champion", "kill.boss", "kill.world_boss",
	"kill.wild.forest", "kill.wild.demonic", "kill.first",
	"chest.common", "chest.sealed", "chest.ruin",
	"inheritance.altar",
]
## Biome flavours a kill source can take (Itemization Phase E): a kill in
## the Ancient Forest rolls `kill.wild.forest` when that table exists, a
## kill in the Withered Blight `kill.wild.demonic`. Data decides the rest:
## a source with no variant table keeps its base table in any biome.
const BIOME_VARIANTS := {"biome.forest": "forest", "biome.corrupted": "demonic"}
## Unknown sources that have already been reported, so a typo logs once.
static var _warned: Dictionary = {}

var db: Node
var rng: Node


func _init(database: Node, rng_node: Node) -> void:
	db = database
	rng = rng_node


## The table for a source, or the wild table for an unknown one. Returning the
## fallback rather than {} keeps a typo from silently deleting a whole source.
## A context can name the biome the source happened in; a kill source with
## a biome variant table in data resolves to the variant (Phase E).
func table(source: String, context: Dictionary = {}) -> Dictionary:
	if db == null:
		return {}
	var biome := String(context.get("biome", ""))
	if biome != "" and source.begins_with("kill.") and BIOME_VARIANTS.has(biome):
		var variant: Dictionary = db.loot_table(source + "." + String(BIOME_VARIANTS[biome]))
		if not variant.is_empty():
			return variant
	var entry: Dictionary = db.loot_table(source)
	if not entry.is_empty():
		return entry
	if source == DEFAULT_TABLE:
		return {}
	if not _warned.has(source):
		_warned[source] = true
		push_error("Loot: unknown table '%s'; paying the wild table instead." % source)
	return db.loot_table(DEFAULT_TABLE)


## The reward profile's diminishing returns (directive §12, Phase G):
## a nominal bonus in percent points is worth
##     effective = bonus / (1 + bonus / 100)
## — +100 nominal pays +50, +300 pays +75, and no stack of gear can
## ever pass +100 on either axis. Quantity and rarity are independent
## systems: quantity scales only how many rolls happen, rarity only
## the weights each roll draws from, and neither touches the other.
static func effective_bonus(bonus: float) -> float:
	if bonus <= 0.0:
		return 0.0
	return bonus / (1.0 + bonus / 100.0)


## Rolls a named source. `key` and `counter` are the same coordinates ItemGen
## takes: the same kill yields the same drops.
func roll(source: String, ilvl: int, key: int = 0, counter: int = 0, context: Dictionary = {}, profile: Dictionary = {}) -> Dictionary:
	var entry := table(source, context)
	if entry.is_empty():
		return {"table": source, "resolved_table": source, "items": [], "stones": 0, "materials": []}
	var rolled := roll_with(entry, ilvl, key, counter, profile)
	rolled["table"] = source
	rolled["resolved_table"] = String(entry.get("id", source))
	return rolled


## Rolls an explicit table, for tests and for content outside the registry.
## `profile` carries the roller-owner's fortune stats in nominal percent
## points ({"item_quantity": x, "item_rarity": y}); an empty profile is
## the legacy roll, stream for stream.
func roll_with(entry: Dictionary, ilvl: int, key: int = 0, counter: int = 0, profile: Dictionary = {}) -> Dictionary:
	var out := {"table": String(entry.get("id", DEFAULT_TABLE)), "items": [], "stones": 0, "materials": []}
	if entry.is_empty():
		return out
	var r: RandomNumberGenerator = rng.stream("loot." + String(out["table"]), key, counter)
	if r.randf() < float(entry.get("empty_chance", 0.0)):
		return out
	var generator := ItemGen.new(db, rng)
	var bounds := rolls_of(entry)
	var count := r.randi_range(bounds.x, bounds.y)
	# Quantity: more rolls, never better ones. The fractional part of
	# the scaled count is one extra draw for one extra roll. Drawn only
	# when a bonus exists, so a zero profile keeps the legacy stream.
	var eff_quantity := effective_bonus(float(profile.get("item_quantity", 0.0)))
	if eff_quantity > 0.0:
		var scaled := float(count) * (1.0 + eff_quantity / 100.0)
		var whole := int(scaled)
		if r.randf() < scaled - float(whole):
			whole += 1
		# MAX_ROLLS bounds one kill's drops whoever asks — a fortune
		# stat fills a table toward its cap, never past it.
		count = mini(whole, MAX_ROLLS)
	# Rarity: heavier weights the higher the grade, on a working copy —
	# the authored table is never mutated, and the count above is never
	# revisited. min_rarity still clamps after the draw.
	var rarity_entry: Dictionary = entry
	var eff_rarity := effective_bonus(float(profile.get("item_rarity", 0.0)))
	if eff_rarity > 0.0:
		rarity_entry = entry.duplicate(true)
		var weights: Array = (entry.get("rarity_weights", []) as Array).duplicate()
		for wi in weights.size():
			weights[wi] = float(weights[wi]) * (1.0 + (eff_rarity / 100.0) * float(wi))
		rarity_entry["rarity_weights"] = weights
	var minimum := int(entry.get("min_rarity", 0))
	var bonus := int(entry.get("ilvl_bonus", 0))
	for i in count:
		var slot := pick_slot(entry, r)
		if slot == "":
			continue
		var rarity := maxi(minimum, pick_rarity(rarity_entry, r))
		var item := generator.generate(maxi(1, ilvl + bonus), key, counter + i, rarity, slot)
		if item.is_empty():
			continue
		out["items"].append(item)
	out["stones"] = roll_stones(entry, r)
	# A table can name a material the ground itself gives up (Phase E):
	# drawn last, so it can never reshuffle the items above. The kinds
	# are the standing material vocabulary; the scene builds the items.
	var material_drop: Dictionary = entry.get("material_drop", {})
	if not material_drop.is_empty() and r.randf() < float(material_drop.get("chance", 0.0)):
		out["materials"] = [String(material_drop.get("kind", ""))]
	return out


# --- table fields -------------------------------------------------------------

static func rolls_of(entry: Dictionary) -> Vector2i:
	var value: Variant = entry.get("rolls", [1, 1])
	if typeof(value) != TYPE_ARRAY or (value as Array).size() < 2:
		return Vector2i.ONE
	var low := maxi(1, int((value as Array)[0]))
	var high := clampi(int((value as Array)[1]), low, MAX_ROLLS)
	return Vector2i(low, high)


static func pick_rarity(entry: Dictionary, r: RandomNumberGenerator) -> int:
	var weights: Array = entry.get("rarity_weights", [])
	return maxi(0, Rng.pick_weighted(weights, r))


## "" means the table has no usable slot weights, which the caller treats as
## "this table rolls nothing" rather than guessing a slot.
static func pick_slot(entry: Dictionary, r: RandomNumberGenerator) -> String:
	var value: Variant = entry.get("slot_weights", {})
	if typeof(value) != TYPE_DICTIONARY:
		return ""
	var weights: Dictionary = value
	var slots: Array = []
	var counts: Array = []
	for slot in weights.keys():
		slots.append(String(slot))
		counts.append(int(weights[slot]))
	var index := Rng.pick_weighted(counts, r)
	if index < 0 or index >= slots.size():
		return ""
	return String(slots[index])


static func roll_stones(entry: Dictionary, r: RandomNumberGenerator) -> int:
	var value: Variant = entry.get("stones", [0, 0])
	if typeof(value) != TYPE_ARRAY or (value as Array).size() < 2:
		return 0
	var low := maxi(0, int((value as Array)[0]))
	var high := maxi(low, int((value as Array)[1]))
	if high <= 0:
		return 0
	return r.randi_range(low, high)


static func label(source: String) -> String:
	return String(source).replace("kill.", "").replace("chest.", "").capitalize()

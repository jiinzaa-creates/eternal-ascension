class_name DivineMaterials
extends RefCounted
## Divine materials: the Directive's handcrafted special items
## that are not worn or read but SPENT. Each has a fixed
## identity, one source - an endgame boss - and one true use:
## a refine worked in the divine fire cannot fail and always
## raises the piece. Nothing here touches a node.


## Every divine material a source grants.
static func for_source(table: Array, source: String) -> Array:
	var out: Array = []
	for entry in table:
		if typeof(entry) == TYPE_DICTIONARY and String((entry as Dictionary).get("source", "")) == source:
			out.append(entry)
	return out


## The satchel item for an authored material, in the same
## shape a beast core takes: a material, not equipment, and
## it rolls no affixes because it is not gear at all.
static func item_for(entry: Dictionary, counter: int) -> Dictionary:
	var top := ItemGen.RARITY_NAMES.size() - 1
	return {
		"id": "%s.%d" % [String(entry.get("id", "item.divine.unknown")), counter],
		"name": String(entry.get("name", "Divine Material")),
		"base_name": String(entry.get("name", "Divine Material")),
		"slot": "material",
		"material": "divine",
		"ilvl": 9,
		"rarity": top,
		"rarity_name": ItemGen.RARITY_NAMES[top],
		"implicit": "A material the forge dreams of",
		"base_damage": 0.0,
		"armor": 0.0,
		"mods": [],
		"value": maxi(1, int(entry.get("value", 1))),
		"lore": String(entry.get("lore", "")),
	}


## True when the item is an instance of the authored material
## (instance ids carry a counter after the authored id).
static func is_instance(item: Dictionary, authored_id: String) -> bool:
	if authored_id == "":
		return false
	var id := String(item.get("id", ""))
	return id == authored_id or id.begins_with(authored_id + ".")


## True when any instance of the authored material is held.
static func holds(inventory: Array, authored_id: String) -> bool:
	for entry in inventory:
		if typeof(entry) == TYPE_DICTIONARY and is_instance(entry, authored_id):
			return true
	return false


## The first divine material in the satchel, or {} - the one
## the forge will reach for.
static func held(inventory: Array) -> Dictionary:
	for entry in inventory:
		if typeof(entry) == TYPE_DICTIONARY \
				and String((entry as Dictionary).get("material", "")) == "divine" \
				and String((entry as Dictionary).get("slot", "")) == "material":
			return entry
	return {}

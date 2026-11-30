class_name Sockets
extends RefCounted
## Sockets and runes (ruling U5): gear is born with a number of
## sockets — more on higher-level pieces, capped by the slot — and
## a rune seated in one speaks through Equipment.stat_map with the
## piece's own mods. A rune is an ordinary satchel item (slot
## "rune") whose base carries one authored mod; socketing copies
## that mod onto the host's record, unsocketing rebuilds the rune
## item from it. Nothing new is currency here: the rune is the
## price of socketing, and drawing one back out is free.
##
## The count is rolled at generation (ItemGen). Gear from before
## sockets existed carries -1, and its count is derived from its
## own seed instead — the same on every load, so an old piece is
## neither socketless by age nor different after a reload. The
## first socket or unsocket on such a piece writes the derived
## count onto the record, where it stays.

static func max_sockets(item: Dictionary) -> int:
	var ilvl := int(item.get("ilvl", 1))
	match String(item.get("slot", "")):
		"weapon", "armor":
			return 3 if ilvl >= 9 else (2 if ilvl >= 5 else 1)
		"helmet", "gloves", "boots", "belt":
			return 2 if ilvl >= 9 else 1
		"ring", "necklace", "bracelet", "talisman", "artifact":
			return 1
	return 0


static func socket_count(item: Dictionary) -> int:
	var rolled := int(item.get("sockets", -1))
	if rolled >= 0:
		return mini(rolled, max_sockets(item))
	var h := absi(hash(String(item.get("id", "")) + ":" + str(int(item.get("seed", 0)))))
	return h % (max_sockets(item) + 1)


static func roll_count(r: RandomNumberGenerator, item: Dictionary) -> int:
	var cap := max_sockets(item)
	if cap <= 0:
		return 0
	var count := r.randi_range(0, cap)
	if int(item.get("rarity", 0)) >= 3:
		count = cap
	return count


static func runes_of(item: Dictionary) -> Array:
	var runes: Variant = item.get("runes", [])
	return runes if typeof(runes) == TYPE_ARRAY else []


static func free_sockets(item: Dictionary) -> int:
	return maxi(0, socket_count(item) - runes_of(item).size())


## Seats a rune in a host. Returns the worked host, or a refusal.
static func socket_into(host: Dictionary, rune: Dictionary) -> Dictionary:
	if String(rune.get("slot", "")) != "rune":
		return {"ok": false, "reason": "that is not a rune"}
	if free_sockets(host) <= 0:
		return {"ok": false, "reason": "no free socket"}
	var mod: Variant = rune.get("rune_mod", {})
	if typeof(mod) != TYPE_DICTIONARY or String((mod as Dictionary).get("stat", "")) == "":
		return {"ok": false, "reason": "the rune carries no power"}
	var out := Items.normalize_item(host)
	var runes: Array = (out.get("runes", []) as Array).duplicate(true)
	runes.append({
		"id": String(rune.get("base", "")), "stat": String((mod as Dictionary)["stat"]),
		"value": float((mod as Dictionary).get("value", 0.0)), "tier": 1,
		"text": String((mod as Dictionary).get("text", "")), "enchant": false,
	})
	out["runes"] = runes
	if int(out.get("sockets", -1)) < 0:
		out["sockets"] = socket_count(host)
	return {"ok": true, "item": out}


## Draws the most recently seated rune back out of a host, rebuilt
## as the satchel item it was.
static func unsocket_last(host: Dictionary) -> Dictionary:
	if runes_of(host).is_empty():
		return {"ok": false, "reason": "no rune is socketed"}
	var out := Items.normalize_item(host)
	var kept: Array = (out.get("runes", []) as Array).duplicate(true)
	var entry: Dictionary = kept[kept.size() - 1]
	kept.remove_at(kept.size() - 1)
	out["runes"] = kept
	if int(out.get("sockets", -1)) < 0:
		out["sockets"] = socket_count(host)
	var base_id := String(entry.get("id", ""))
	var base: Dictionary = DB.by_id("base", base_id)
	var rune_item := Items.normalize_item({
		"id": "item." + base_id, "base": base_id, "slot": "rune",
		"name": String(base.get("name", "Rune")), "value": int(base.get("value", 10)),
		"rune_mod": {"stat": String(entry.get("stat", "")),
			"value": float(entry.get("value", 0.0)), "text": String(entry.get("text", ""))},
	})
	return {"ok": true, "item": out, "rune": rune_item}

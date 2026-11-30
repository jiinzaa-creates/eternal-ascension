class_name Storage
extends RefCounted
## The stash (ruling U2): an 8x4 grid of the player's own, persisted
## independently of any run — it survives new runs and deaths,
## because what a cultivator has put aside is not the run's to take.
##
## The container is state, not a rule: `Items` still decides what an
## item may be, and every entry is re-normalised on load so a
## hand-edited file cannot smuggle a malformed item into the stash.
## Placement is GridBag's law on a single capped page: a deposit
## that cannot fit is refused, never squeezed. A move always
## transfers a whole stack: partial deposits would leave two
## half-stacks and a worse grid.

const COLS := 8
const ROWS := 4

var items: Array = []


## Re-normalises the shelves in place. Returns the number of entries dropped.
func sanitize() -> int:
	var before := items.size()
	items = Items.normalize_inventory(items)
	return before - items.size()


func slots_used() -> int:
	return items.size()


## Cells the laid-out stash occupies, of COLS x ROWS.
func cells_used() -> int:
	GridBag.layout(items, ROWS, 1)
	var used := 0
	for entry in items:
		if typeof(entry) == TYPE_DICTIONARY and GridBag.placed(entry):
			var size := GridBag.footprint(entry)
			used += size.x * size.y
	return used


func cells_total() -> int:
	return COLS * ROWS


## Removes and returns the entries the grid could not place — the
## overflow a legacy storehouse (a flat list of up to sixty) can
## produce on adoption. The caller rehomes them; they are never
## dropped here.
func take_overflow() -> Array:
	GridBag.layout(items, ROWS, 1)
	var out: Array = []
	var kept: Array = []
	for entry in items:
		if typeof(entry) == TYPE_DICTIONARY and not GridBag.placed(entry):
			out.append(entry)
		else:
			kept.append(entry)
	items = kept
	return out


func has(item_id: String) -> bool:
	return index_of(item_id) >= 0


func index_of(item_id: String) -> int:
	for i in items.size():
		if String((items[i] as Dictionary).get("id", "")) == item_id:
			return i
	return -1


func item_at(index: int) -> Dictionary:
	if index < 0 or index >= items.size():
		return {}
	return items[index] as Dictionary


## Moves a whole satchel stack into the stash. Returns the satchel that
## results, so the caller never has to mutate the player's array by hand.
## Refused when the grid has no room for the stack's footprint.
func deposit(inventory: Array, item_id: String) -> Dictionary:
	var bag := Items.normalize_inventory(inventory)
	var index := -1
	for i in bag.size():
		if String((bag[i] as Dictionary).get("id", "")) == item_id:
			index = i
			break
	if index < 0:
		return {"ok": false, "reason": "nothing of that kind in the satchel", "inventory": bag}
	var item: Dictionary = bag[index]
	# The item's satchel placement means nothing on the stash's grid.
	var carried: Dictionary = item.duplicate(true)
	carried["gx"] = -1
	carried["gy"] = -1
	carried["gp"] = -1
	var merged := Items.add_to_inventory(items, carried)
	GridBag.layout(merged, ROWS, 1)
	for entry in merged:
		if typeof(entry) == TYPE_DICTIONARY and not GridBag.placed(entry):
			return {"ok": false, "reason": "the stash has no room for it", "inventory": bag}
	items = merged
	bag.remove_at(index)
	return {"ok": true, "reason": "", "inventory": bag, "item": item}


## Moves a whole stored stack back into the satchel. The satchel's
## pages grow without limit, so a withdrawal can only fail when the
## shelf is empty. The item leaves its stash placement behind.
func withdraw(inventory: Array, item_id: String) -> Dictionary:
	var bag := Items.normalize_inventory(inventory)
	var index := index_of(item_id)
	if index < 0:
		return {"ok": false, "reason": "nothing of that kind is stored", "inventory": bag}
	var item: Dictionary = items[index]
	items.remove_at(index)
	var carried: Dictionary = item.duplicate(true)
	carried["gx"] = -1
	carried["gy"] = -1
	carried["gp"] = -1
	bag = Items.add_to_inventory(bag, carried)
	return {"ok": true, "reason": "", "inventory": bag, "item": item}


func to_dict() -> Dictionary:
	return {"items": Items.inventory_to_save(items)}


func from_dict(data: Dictionary) -> void:
	items = Items.normalize_inventory(data.get("items", []))
	GridBag.layout(items, ROWS, 1)

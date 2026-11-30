class_name GridBag
extends RefCounted
## The satchel as a true spatial grid (ruling U1): every carried item
## occupies a footprint of cells on a page of 8x5, and pages grow as
## the bag fills. The flat array stays the canonical store — every
## verb in the game already speaks it — and placement rides on the
## item record itself (gx / gy / gp, -1 page = unplaced), so a save
## carries the layout and a legacy save, whose items are all
## unplaced, lays itself out in its own order on first read. Nothing
## is ever lost to the grid: a page that cannot fit an item is
## followed by a fresh one.
##
## Sorting no longer rewrites the satchel: tidy() repacks the grid in
## a sort order, which is what the arrange key has always promised.

const COLS := 8
const ROWS := 5

## How much room a carried thing takes, by the slot it belongs to.
## A sword is tall, a robe is broad, a pill is a pill.
const FOOTPRINTS := {
	"weapon": Vector2i(1, 3), "armor": Vector2i(2, 2), "helmet": Vector2i(1, 1),
	"gloves": Vector2i(1, 1), "boots": Vector2i(1, 1), "belt": Vector2i(2, 1),
	"ring": Vector2i(1, 1), "necklace": Vector2i(1, 1), "bracelet": Vector2i(1, 1),
	"talisman": Vector2i(1, 1), "artifact": Vector2i(1, 2),
	"consumable": Vector2i(1, 1), "material": Vector2i(1, 1),
}


static func footprint(item: Dictionary) -> Vector2i:
	var size: Variant = FOOTPRINTS.get(String(item.get("slot", "")), Vector2i.ONE)
	return size


static func placed(item: Dictionary) -> bool:
	return int(item.get("gp", -1)) >= 0


static func page_count(entries: Array) -> int:
	var pages := 1
	for entry in entries:
		if typeof(entry) == TYPE_DICTIONARY and placed(entry):
			pages = maxi(pages, int(entry["gp"]) + 1)
	return pages


static func _cells_free(entries: Array, page: int, at: Vector2i, size: Vector2i, ignore: int, rows_v: int = ROWS) -> bool:
	if at.x < 0 or at.y < 0 or at.x + size.x > COLS or at.y + size.y > rows_v:
		return false
	for i in entries.size():
		if i == ignore or typeof(entries[i]) != TYPE_DICTIONARY:
			continue
		var other: Dictionary = entries[i]
		if not placed(other) or int(other["gp"]) != page:
			continue
		var o_at := Vector2i(int(other["gx"]), int(other["gy"]))
		var o_size := footprint(other)
		if at.x < o_at.x + o_size.x and o_at.x < at.x + size.x \
				and at.y < o_at.y + o_size.y and o_at.y < at.y + size.y:
			return false
	return true


## The first fit for a footprint, scanning pages in order, rows
## before columns — and one fresh page beyond the last, which always
## fits, so placement can never fail. A capped bag (max_pages > 0 —
## the stash's single page) answers (-1, -1, -1) when nothing fits.
static func find_fit(entries: Array, size: Vector2i, rows_v: int = ROWS, max_pages: int = -1) -> Vector3i:
	var pages := page_count(entries)
	var last := pages + 1
	if max_pages > 0:
		last = mini(last, max_pages)
	for page in last:
		for y in rows_v:
			for x in COLS:
				if _cells_free(entries, page, Vector2i(x, y), size, -1, rows_v):
					return Vector3i(x, y, page)
	return Vector3i(-1, -1, -1) if max_pages > 0 else Vector3i(0, 0, pages)


## Places everything unplaced, in array order, and first unplaces
## anything whose recorded cells collide — a hand-edited save or a
## changed footprint repairs itself instead of stacking two items
## on one cell. Idempotent: a laid-out bag is left exactly as it was.
## In a capped bag, what cannot fit stays unplaced — the caller
## decides where overflow goes; it is never silently dropped.
static func layout(entries: Array, rows_v: int = ROWS, max_pages: int = -1) -> void:
	for i in entries.size():
		if typeof(entries[i]) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = entries[i]
		if placed(item) and not _cells_free(entries, int(item["gp"]),
				Vector2i(int(item["gx"]), int(item["gy"])), footprint(item), i, rows_v):
			item["gp"] = -1
	for i in entries.size():
		if typeof(entries[i]) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = entries[i]
		if placed(item):
			continue
		var at := find_fit(entries, footprint(item), rows_v, max_pages)
		if at.z < 0:
			continue
		item["gx"] = at.x
		item["gy"] = at.y
		item["gp"] = at.z


## The entry covering a cell of a page, or -1.
static func index_at(entries: Array, page: int, cell: Vector2i) -> int:
	for i in entries.size():
		if typeof(entries[i]) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = entries[i]
		if not placed(item) or int(item["gp"]) != page:
			continue
		var at := Vector2i(int(item["gx"]), int(item["gy"]))
		var size := footprint(item)
		if cell.x >= at.x and cell.x < at.x + size.x and cell.y >= at.y and cell.y < at.y + size.y:
			return i
	return -1


## A page's entries in reading order: rows first, then columns.
static func reading_order(entries: Array, page: int) -> Array:
	var idx: Array = []
	for i in entries.size():
		if typeof(entries[i]) == TYPE_DICTIONARY and placed(entries[i]) \
				and int(entries[i]["gp"]) == page:
			idx.append(i)
	idx.sort_custom(func(a: int, b: int) -> bool:
		var ea: Dictionary = entries[a]
		var eb: Dictionary = entries[b]
		if int(ea["gy"]) != int(eb["gy"]):
			return int(ea["gy"]) < int(eb["gy"])
		return int(ea["gx"]) < int(eb["gx"]))
	return idx


## The selection's neighbour. Sideways (±1) walks the reading order
## across pages; up and down (±COLS) take the nearest entry in that
## direction on the same page, and stay put when there is none.
static func neighbour(entries: Array, index: int, delta: int) -> int:
	if entries.is_empty() or index < 0 or index >= entries.size():
		return index
	layout(entries)
	var item: Dictionary = entries[index]
	if not placed(item):
		return index
	if delta == 1 or delta == -1:
		var all: Array = []
		for p in page_count(entries):
			all.append_array(reading_order(entries, p))
		var at := all.find(index)
		if at < 0:
			return index
		return int(all[clampi(at + delta, 0, all.size() - 1)])
	var dir := 1 if delta > 0 else -1
	var size := footprint(item)
	var centre := Vector2(float(item["gx"]) + size.x * 0.5, float(item["gy"]) + size.y * 0.5)
	var best := index
	var best_score := 1.0e9
	for cand in reading_order(entries, int(item["gp"])):
		if cand == index:
			continue
		var e: Dictionary = entries[cand]
		var e_size := footprint(e)
		var c := Vector2(float(e["gx"]) + e_size.x * 0.5, float(e["gy"]) + e_size.y * 0.5)
		var dy := (c.y - centre.y) * float(dir)
		if dy <= 0.0:
			continue
		var score := dy * 100.0 + absf(c.x - centre.x)
		if score < best_score:
			best_score = score
			best = cand
	return best


## Repacks the bag in a sort order and returns the array to keep:
## the entries in that order, each placed first-fit. This is the
## arrange key's whole job now — the grid is the layout, and the
## order lives in the placement, not in a rewrite of what index
## means mid-visit.
static func tidy(entries: Array, mode: String) -> Array:
	var ordered := Inventory.sort_entries(entries, mode)
	for entry in ordered:
		if typeof(entry) == TYPE_DICTIONARY:
			entry["gp"] = -1
	for item in ordered:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var at := find_fit(ordered, footprint(item))
		item["gx"] = at.x
		item["gy"] = at.y
		item["gp"] = at.z
	return ordered

class_name Settlement
extends Node2D
## Azure Cloud Market — the first handcrafted settlement.
##
## Buildings and paths are drawn in code; the important part is the named
## location graph, because NPC schedules resolve against it. A NPC that
## "trains" walks to `training`; one that "meditates" walks to `shrine`.

const SETTLEMENT_NAME := "Azure Cloud Market"

## The capital's own street plan (W16b): a main street running
## west-east — gate, dorms and tavern to the west, the plaza at
## its heart, market and forge fronting east, the hall at the
## street's end — a shrine lane climbing north, the training
## yard south, and the fields on the north-west outskirts. The
## market was a ring once; the ring is gone here too.
const LOCATIONS := {
	"plaza": Vector2(0, 0),
	"market": Vector2(190, -105),
	"forge": Vector2(330, 95),
	"tavern": Vector2(-210, -100),
	"training": Vector2(120, 260),
	"shrine": Vector2(-40, -310),
	"sect_hall": Vector2(520, -110),
	"fields": Vector2(-520, -200),
	"gate": Vector2(-640, 20),
	"herb_garden": Vector2(260, -290),
	"dorms": Vector2(-430, 90),
}

const BUILDINGS := [
	{"location": "sect_hall", "size": Vector2(190, 130), "wall": "#3a4a3e", "roof": "#4f6a55"},
	{"location": "tavern", "size": Vector2(130, 100), "wall": "#463a30", "roof": "#5a4636"},
	{"location": "market", "size": Vector2(120, 90), "wall": "#3d3a32", "roof": "#665a3f"},
	{"location": "dorms", "size": Vector2(150, 90), "wall": "#3c3f48", "roof": "#4d5560"},
	{"location": "fields", "size": Vector2(170, 110), "wall": "#2f3a28", "roof": "#3f4f33"},
	{"location": "forge", "size": Vector2(120, 90), "wall": "#3a2e28", "roof": "#5a3a2a"},
]

## The street web of a settlement whose spec does not carry its
## own: pairs of location keys joined by a walked street. Towns
## generate their own (a main street and a lane); the capital,
## the sect seats and founded sects walk this web. Routing is a
## search over these edges, never a beeline and never a hub —
## a body crosses town the way the streets run (W16).
const DEFAULT_STREETS: Array = [
	["gate", "dorms"], ["dorms", "tavern"], ["tavern", "plaza"],
	["plaza", "market"], ["market", "forge"], ["forge", "sect_hall"],
	["plaza", "shrine"], ["shrine", "herb_garden"], ["market", "herb_garden"],
	["plaza", "training"], ["forge", "training"],
	["tavern", "fields"], ["dorms", "fields"],
]

## How wide a body may stand from a location's centre and still
## be *at* it. Every resident owns a personal anchor inside this
## radius, hashed from their id, so a crowd at the market is a
## scatter of people and not a stack on one pixel (W16).
const ANCHOR_RADII := {
	"plaza": 76.0, "market": 68.0, "tavern": 52.0, "dorms": 56.0,
	"sect_hall": 64.0, "shrine": 56.0, "training": 104.0,
	"fields": 120.0, "gate": 36.0, "herb_garden": 72.0, "forge": 48.0,
}

## Two bodies need this much clear ground between their anchors
## or physics packs them into a clump (W16c, probe-proven).
const MIN_STAND := 26.0

## Clear ground between a standing body and a building's walls
## (W21). The anchor disc at a building location is smaller than
## the building itself — every sect_hall anchor (radius 64)
## landed inside the hall (half-extents 95×65), and a body standing
## in a footprint's southern half Y-sorts over the building's
## sprite: a person on the roof. 18px covers the 14px
## goal-arrival tolerance in npc.gd and its bounded idle wander,
## which the walk-back branch reins to about that distance.
const STAND_CLEAR := 18.0

## The training yard's ground (W17): half-extents of the fenced
## perimeter. Anchor claims at training reach 1.2 × 104 ≈ 125px,
## so the fence stands beyond them and the heavy furniture —
## dummies, weapon racks — stands on the yard's edge, outside
## the scatter of bodies. Mats lie inside: a disciple standing
## on a mat is training, not colliding.
const YARD_HALF := Vector2(156.0, 118.0)
const YARD_EDGE_MIN := 130.0

## The dummy a player can name (W17b): human scale — the full
## drawn figure spans DUMMY_HEIGHT from straw head to cross
## base, arms DUMMY_ARM_SPAN across, and the padded torso wears
## a muted-red cloth wrap the yard uses for nothing else, so
## the figure reads as a training dummy and not another fence
## post. The rack likewise: a RACK_WIDTH frame holding
## RACK_WEAPONS weapons — see the W17c note below.
const DUMMY_HEIGHT := 56.0
const DUMMY_ARM_SPAN := 34.0
const DUMMY_HEAD_R := 7.0
const DUMMY_WRAP_COLOR := Color("#9c4a3c")
## The rack a player can read (W17c): W17b's 32px frame crowded
## its four weapons into one pale A-frame blob — the screenshot
## showed geometry, not weapons. The frame is wider now, and
## the weapons are silhouettes: spears rise RACK_SPEAR_RISE
## above the frame top with filled steel spearheads
## RACK_SPEARHEAD_LEN long, and the swords stand between them
## with light blades RACK_BLADE_LEN long over dark crossguards
## RACK_GUARD_W wide — wider than the blade, so the hilt break
## reads at 1x zoom. Dark shafts and hilts, light steel: the
## contrast is the readability.
const RACK_WIDTH := 44.0
const RACK_HEIGHT := 48.0
const RACK_WEAPONS := 4
const RACK_SPEAR_RISE := 34.0
const RACK_SPEARHEAD_LEN := 16.0
const RACK_BLADE_LEN := 26.0
const RACK_GUARD_W := 13.0
const RACK_SHAFT_COLOR := Color("#3a2c1c")
const RACK_STEEL_COLOR := Color("#d7dee2")


## The yard's furniture, answered pure so a test can walk it:
## dictionaries of {kind, at}, `at` in settlement-local coords.
## Fence posts ring the perimeter with a gate gap on the north
## side, where the street arrives; mats run in a row across the
## middle; dummies and racks hold the east and west edges.
static func training_yard_props(centre: Vector2) -> Array:
	var props: Array = []
	var step := 39.0
	var x := -YARD_HALF.x
	while x <= YARD_HALF.x + 0.5:
		if absf(x) > 30.0:
			props.append({"kind": "fence_post", "at": centre + Vector2(x, -YARD_HALF.y)})
		props.append({"kind": "fence_post", "at": centre + Vector2(x, YARD_HALF.y)})
		x += step
	var y := -YARD_HALF.y + step
	while y < YARD_HALF.y - step + 1.0:
		props.append({"kind": "fence_post", "at": centre + Vector2(-YARD_HALF.x, y)})
		props.append({"kind": "fence_post", "at": centre + Vector2(YARD_HALF.x, y)})
		y += step
	for mat_x in [-66.0, -22.0, 22.0, 66.0]:
		props.append({"kind": "mat", "at": centre + Vector2(mat_x, -40.0)})
	for dummy_at in [Vector2(132, -52), Vector2(138, 8), Vector2(132, 68)]:
		props.append({"kind": "dummy", "at": centre + dummy_at})
	for rack_at in [Vector2(-134, -48), Vector2(-134, 48)]:
		props.append({"kind": "rack", "at": centre + rack_at})
	return props


var buildings: Array = []
## Instance data: the market uses the constants above; towns are
## configured from generated specs (see Towns). Configure before the
## node enters the tree and before build_buildings().
var display_name := SETTLEMENT_NAME
var locations: Dictionary = LOCATIONS
var buildings_spec: Array = BUILDINGS
var streets: Array = DEFAULT_STREETS
## Scales personal anchors to the settlement's size, so a
## village's tight lots do not push neighbours into each other.
var anchor_scale := 1.0


func configure(spec: Dictionary) -> void:
	display_name = String(spec.get("name", SETTLEMENT_NAME))
	locations = spec.get("locations", LOCATIONS)
	buildings_spec = spec.get("buildings", BUILDINGS)
	streets = spec.get("streets", DEFAULT_STREETS)
	anchor_scale = float(spec.get("anchor_scale", 1.0))


func position_for(location: String) -> Vector2:
	var offset: Vector2 = locations.get(location, Vector2.ZERO)
	return global_position + offset


func has_location(location: String) -> bool:
	return locations.has(location)


## A body walking from one named place to another follows the
## streets: a breadth-first walk over the street web, so the
## route is the town's own shape — down the main street, up the
## shrine lane — never a beeline through a wall and never a
## forced march through the plaza. Pure: it reads the street
## graph and returns location ids, never positions.
func route_from(from_location: String, to_location: String) -> Array:
	if to_location == "" or not locations.has(to_location):
		return []
	if from_location == "" or from_location == to_location or not locations.has(from_location):
		return [to_location]
	var prev: Dictionary = {from_location: ""}
	var frontier: Array = [from_location]
	while not frontier.is_empty():
		var cur := String(frontier.pop_front())
		if cur == to_location:
			break
		for edge in streets:
			var a := String((edge as Array)[0])
			var b := String((edge as Array)[1])
			var next := ""
			if a == cur:
				next = b
			elif b == cur:
				next = a
			if next != "" and not prev.has(next) and locations.has(next):
				prev[next] = cur
				frontier.append(next)
	if not prev.has(to_location):
		return [to_location]
	var route: Array = []
	var at := to_location
	while at != from_location and at != "":
		route.push_front(at)
		at = String(prev.get(at, ""))
	return route


## Where one named person stands at a location: a personal
## anchor, hashed from their id and the place, inside the
## place's standing radius. The same person stands in the same
## spot every day; two people at the market stand apart (W16).
static func anchor_offset(location: String, npc_id: String, scale: float = 1.0) -> Vector2:
	var radius := float(ANCHOR_RADII.get(location, 36.0)) * scale
	var h1 := Rng.mix_values(hash(npc_id), hash(location))
	var h2 := Rng.mix_values(h1, 0x51ab27)
	var angle := float(absi(h1) % 6283) / 1000.0
	var frac := float(absi(h2) % 1000) / 1000.0
	return Vector2(cos(angle), sin(angle)) * radius * (0.25 + 0.75 * frac)


## Claimed standing spots, per location: npc id -> offset. A
## hash alone can drop two people within a few pixels of each
## other, and physics then packs them into a clump — so the
## first claim a person makes at a place is rotated around the
## location until it clears every earlier claim by MIN_STAND,
## and kept for the settlement's life (W16c). Spawn order is
## deterministic, so the claims — and the town — are the same
## on every visit.
var _anchor_claims: Dictionary = {}


## Building footprints in settlement-local coords, each grown by
## STAND_CLEAR: the ground a body may not be given to stand on.
func _footprint_rects() -> Array:
	var rects: Array = []
	for spec_value in buildings_spec:
		var spec := spec_value as Dictionary
		var centre: Vector2 = locations.get(String(spec.get("location", "")), Vector2.ZERO)
		var size := spec.get("size", Vector2.ZERO) as Vector2
		if size == Vector2.ZERO:
			continue
		rects.append(Rect2(centre - size * 0.5, size).grow(STAND_CLEAR))
	return rects


## Strictly inside a rect — a point resting exactly on the grown
## edge stands clear by the full STAND_CLEAR and does not count.
static func _strictly_inside(point: Vector2, rect: Rect2) -> bool:
	return point.x > rect.position.x and point.x < rect.end.x \
		and point.y > rect.position.y and point.y < rect.end.y


## Whether a settlement-local point stands inside any footprint.
static func inside_footprints(point: Vector2, rects: Array) -> bool:
	for rect_value in rects:
		if _strictly_inside(point, rect_value as Rect2):
			return true
	return false


## The same point pushed out of every footprint it stands in,
## through the nearest edge each time; a point already on open
## ground is returned unchanged. Pure, so a test can walk it.
static func push_out_of_footprints(point: Vector2, rects: Array) -> Vector2:
	var out := point
	for rect_value in rects:
		var rect := rect_value as Rect2
		if not _strictly_inside(out, rect):
			continue
		var left := out.x - rect.position.x
		var right := rect.end.x - out.x
		var top := out.y - rect.position.y
		var bottom := rect.end.y - out.y
		var nearest := minf(minf(left, right), minf(top, bottom))
		if nearest == left:
			out.x = rect.position.x
		elif nearest == right:
			out.x = rect.end.x
		elif nearest == top:
			out.y = rect.position.y
		else:
			out.y = rect.end.y
	return out


## A person's standing point at a location, anchor included.
func anchor_for(location: String, npc_id: String) -> Vector2:
	var claims: Dictionary = _anchor_claims.get(location, {})
	if claims.has(npc_id):
		return position_for(location) + (claims[npc_id] as Vector2)
	var centre: Vector2 = locations.get(location, Vector2.ZERO)
	var rects := _footprint_rects()
	var offset := anchor_offset(location, npc_id, anchor_scale)
	var limit := float(ANCHOR_RADII.get(location, 36.0)) * anchor_scale * 1.2
	var tries := 0
	while tries < 48:
		# A building's ground is not a standing place (W21): the
		# hashed spot is pushed out of any footprint first, and
		# every turn of the spacing search is pushed out again.
		if inside_footprints(centre + offset, rects):
			offset = push_out_of_footprints(centre + offset, rects) - centre
			tries += 1
			continue
		if not _claim_blocked(claims, offset):
			break
		offset = offset.rotated(0.6)
		tries += 1
		if tries % 7 == 0:
			# A crowded circle stays crowded: hop to another
			# radius band and search there instead.
			var len := offset.length()
			offset = offset.normalized() * (len * 0.55 if len > limit * 0.5 else len * 1.6 + 6.0)
		if offset.length() > limit:
			offset = offset.normalized() * limit
	# The footprint is the hard rule: even a search that ran out
	# of turns leaves its point on open ground.
	offset = push_out_of_footprints(centre + offset, rects) - centre
	claims[npc_id] = offset
	_anchor_claims[location] = claims
	return position_for(location) + offset


func _claim_blocked(claims: Dictionary, offset: Vector2) -> bool:
	for other in claims.values():
		if offset.distance_to(other as Vector2) < MIN_STAND:
			return true
	return false


## Buildings become their own nodes in the Y-sorted world layer, so they can
## sort against the player and fade when he walks behind a roof. Call after the
## settlement is in the tree (it needs its world position).
func build_buildings(parent: Node) -> void:
	for spec in buildings_spec:
		var building := Building.new()
		building.setup(
			global_position + (locations.get(String(spec["location"]), Vector2.ZERO) as Vector2),
			spec["size"] as Vector2,
			Color(String(spec["wall"])),
			Color(String(spec["roof"])),
			String(spec["location"])
		)
		parent.add_child(building)
		buildings.append(building)


func set_buildings_visible(value: bool) -> void:
	for building in buildings:
		if is_instance_valid(building):
			building.visible = value
			building.set_process(value)


func building_for(location_id: String) -> Building:
	for building in buildings:
		if is_instance_valid(building) and building.location == location_id:
			return building
	return null


func _draw() -> void:
	# The ground a town stands on (W16): no apron disc, no ring.
	# Dirt lives where feet go — along the streets, in a worn
	# ellipse at the plaza, and in a swept apron at every door.
	for edge in streets:
		var a: Vector2 = locations.get(String((edge as Array)[0]), Vector2.ZERO)
		var b: Vector2 = locations.get(String((edge as Array)[1]), Vector2.ZERO)
		draw_line(a, b, Color("#333f30", 0.85), 30.0)
		draw_line(a, b, Color("#414f3a", 0.9), 19.0)
	for key in locations.keys():
		var at: Vector2 = locations[key]
		draw_circle(at, 38.0, Color("#2c382a", 0.5))
	var plaza: Vector2 = locations.get("plaza", Vector2.ZERO)
	draw_set_transform(plaza, 0.0, Vector2(1.15, 1.0))
	draw_circle(Vector2.ZERO, 64.0, Color("#2e3d2c", 0.85))
	draw_circle(Vector2.ZERO, 12.0, Color("#4a5c46"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Buildings are drawn by Building nodes in the Y-sorted layer, not here.

	# Market stalls
	for i in 4:
		var pos: Vector2 = locations["market"] + Vector2(-90 + i * 55, 62)
		draw_rect(Rect2(pos, Vector2(42, 12)), Color("#6a5436"))
		draw_line(pos + Vector2(0, 0), pos + Vector2(0, -26), Color("#4a3a26"), 3.0)
		draw_line(pos + Vector2(42, 0), pos + Vector2(42, -26), Color("#4a3a26"), 3.0)
		draw_rect(Rect2(pos + Vector2(-4, -34), Vector2(50, 10)), Color("#7a5f3d"))

	# Herb garden beds
	for i in 3:
		if not locations.has("herb_garden"):
			break
		var pos: Vector2 = locations["herb_garden"] + Vector2(-60 + i * 60, 30)
		draw_rect(Rect2(pos, Vector2(46, 30)), Color("#26331f"))
		for j in 4:
			draw_circle(pos + Vector2(8 + j * 10, 10 + (j % 2) * 8), 4.0, Color("#4f8a52"))

	# The training yard, dressed (W17): worn ground, a fence with
	# a gap where the street arrives, mats, dummies and racks —
	# so the yard reads as a training ground, not an empty field.
	if locations.has("training"):
		var yard: Vector2 = locations["training"]
		draw_set_transform(yard, 0.0, Vector2(1.35, 1.0))
		draw_circle(Vector2.ZERO, 112.0, Color("#35422e", 0.5))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var timber := Color("#4a3a26")
		# Rails: the north run splits around the gate gap.
		draw_line(yard + Vector2(-YARD_HALF.x, -YARD_HALF.y + 4.0), yard + Vector2(-32, -YARD_HALF.y + 4.0), timber, 3.0)
		draw_line(yard + Vector2(32, -YARD_HALF.y + 4.0), yard + Vector2(YARD_HALF.x, -YARD_HALF.y + 4.0), timber, 3.0)
		draw_line(yard + Vector2(-YARD_HALF.x, YARD_HALF.y + 4.0), yard + Vector2(YARD_HALF.x, YARD_HALF.y + 4.0), timber, 3.0)
		draw_line(yard + Vector2(-YARD_HALF.x, -YARD_HALF.y + 4.0), yard + Vector2(-YARD_HALF.x, YARD_HALF.y + 4.0), timber, 3.0)
		draw_line(yard + Vector2(YARD_HALF.x, -YARD_HALF.y + 4.0), yard + Vector2(YARD_HALF.x, YARD_HALF.y + 4.0), timber, 3.0)
		for prop_value in training_yard_props(yard):
			var prop: Dictionary = prop_value
			var at: Vector2 = prop["at"]
			match String(prop["kind"]):
				"fence_post":
					draw_rect(Rect2(at + Vector2(-3, -10), Vector2(6, 14)), timber)
				"mat":
					draw_rect(Rect2(at + Vector2(-17, -11), Vector2(34, 22)), Color("#6a5a3a"))
					draw_rect(Rect2(at + Vector2(-17, -11), Vector2(34, 22)), Color("#8a7648"), false, 2.0)
				"dummy":
					# W17b: human scale — cross base, post, arm
					# bar, a padded torso in the red wrap, and a
					# straw head. A figure, not a post.
					draw_line(at + Vector2(-12, 4), at + Vector2(12, 4), timber, 4.0)
					draw_line(at + Vector2(0, 4), at + Vector2(0, -30), timber, 5.0)
					draw_line(at + Vector2(-DUMMY_ARM_SPAN * 0.5, -32), at + Vector2(DUMMY_ARM_SPAN * 0.5, -32), timber, 5.0)
					draw_circle(at + Vector2(-DUMMY_ARM_SPAN * 0.5, -32), 2.5, timber)
					draw_circle(at + Vector2(DUMMY_ARM_SPAN * 0.5, -32), 2.5, timber)
					draw_rect(Rect2(at + Vector2(-10, -36), Vector2(20, 24)), DUMMY_WRAP_COLOR)
					draw_rect(Rect2(at + Vector2(-10, -36), Vector2(20, 24)), Color("#2a2019"), false, 2.0)
					draw_line(at + Vector2(-10, -28), at + Vector2(10, -28), Color("#c47a5e"), 2.0)
					draw_line(at + Vector2(-10, -20), at + Vector2(10, -20), Color("#c47a5e"), 2.0)
					draw_circle(at + Vector2(0, -43), DUMMY_HEAD_R, Color("#c9a86a"))
					draw_arc(at + Vector2(0, -43), DUMMY_HEAD_R, 0.0, TAU, 16, Color("#2a2019"), 1.5)
				"rack":
					# W17c: weapons as silhouettes, not geometry.
					# Spears at the edges rise well above the
					# frame — dark shafts, filled steel spearhead
					# diamonds. Swords stand between them, light
					# blades over dark crossguards and grips.
					var frame_top := -24.0
					draw_line(at + Vector2(-RACK_WIDTH * 0.5, 12), at + Vector2(-RACK_WIDTH * 0.5, frame_top), timber, 4.0)
					draw_line(at + Vector2(RACK_WIDTH * 0.5, 12), at + Vector2(RACK_WIDTH * 0.5, frame_top), timber, 4.0)
					draw_line(at + Vector2(-RACK_WIDTH * 0.5, -20), at + Vector2(RACK_WIDTH * 0.5, -20), timber, 3.0)
					draw_line(at + Vector2(-RACK_WIDTH * 0.5, 2), at + Vector2(RACK_WIDTH * 0.5, 2), timber, 3.0)
					for spear_x in [-15.0, 15.0]:
						var tip_y: float = frame_top - RACK_SPEAR_RISE
						draw_line(at + Vector2(spear_x, 10), at + Vector2(spear_x, tip_y + RACK_SPEARHEAD_LEN * 0.4), RACK_SHAFT_COLOR, 3.5)
						draw_colored_polygon(PackedVector2Array([
							at + Vector2(spear_x, tip_y),
							at + Vector2(spear_x + 4.5, tip_y + RACK_SPEARHEAD_LEN * 0.6),
							at + Vector2(spear_x, tip_y + RACK_SPEARHEAD_LEN),
							at + Vector2(spear_x - 4.5, tip_y + RACK_SPEARHEAD_LEN * 0.6),
						]), RACK_STEEL_COLOR)
					for sword_x in [-5.5, 5.5]:
						var lean := 3.0 if sword_x < 0.0 else -3.0
						var guard_y := 4.0
						var blade_top: float = guard_y - RACK_BLADE_LEN
						draw_line(at + Vector2(sword_x, 12), at + Vector2(sword_x, guard_y), RACK_SHAFT_COLOR, 3.5)
						draw_line(at + Vector2(sword_x - RACK_GUARD_W * 0.5, guard_y), at + Vector2(sword_x + RACK_GUARD_W * 0.5, guard_y), RACK_SHAFT_COLOR, 3.0)
						draw_line(at + Vector2(sword_x, guard_y), at + Vector2(sword_x + lean, blade_top + 5.0), RACK_STEEL_COLOR, 4.5)
						draw_colored_polygon(PackedVector2Array([
							at + Vector2(sword_x + lean, blade_top - 5.0),
							at + Vector2(sword_x + lean + 2.25, blade_top + 5.0),
							at + Vector2(sword_x + lean - 2.25, blade_top + 5.0),
						]), RACK_STEEL_COLOR)

	# Market clutter (W17): crates and barrels beside the stalls,
	# so the market's edge reads as goods waiting to move.
	if locations.has("market"):
		var market_at: Vector2 = locations["market"]
		draw_rect(Rect2(market_at + Vector2(-112, 44), Vector2(17, 17)), Color("#5a4636"))
		draw_rect(Rect2(market_at + Vector2(-93, 50), Vector2(13, 13)), Color("#66503a"))
		draw_circle(market_at + Vector2(148, 52), 7.0, Color("#5a4636"))
		draw_arc(market_at + Vector2(148, 52), 7.0, 0.0, TAU, 14, Color("#3d2f22"), 1.5)
		draw_circle(market_at + Vector2(161, 60), 7.0, Color("#66503a"))
		draw_arc(market_at + Vector2(161, 60), 7.0, 0.0, TAU, 14, Color("#3d2f22"), 1.5)

	# Gate posts
	if not locations.has("gate"):
		return
	var gate: Vector2 = locations["gate"]
	draw_rect(Rect2(gate + Vector2(-70, -14), Vector2(18, 46)), Color("#39412f"))
	draw_rect(Rect2(gate + Vector2(52, -14), Vector2(18, 46)), Color("#39412f"))
	draw_line(gate + Vector2(-70, -14), gate + Vector2(70, -14), Color("#39412f"), 8.0)

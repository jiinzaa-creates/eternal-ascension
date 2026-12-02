class_name Settlement
extends Node2D
## Azure Cloud Market — the first handcrafted settlement.
##
## Buildings and paths are drawn in code; the important part is the named
## location graph, because NPC schedules resolve against it. A NPC that
## "trains" walks to `training`; one that "meditates" walks to `shrine`.

const SETTLEMENT_NAME := "Azure Cloud Market"

const LOCATIONS := {
	"plaza": Vector2(0, 0),
	"market": Vector2(200, -70),
	"forge": Vector2(180, 210),
	"tavern": Vector2(-200, 70),
	"training": Vector2(-80, 240),
	"shrine": Vector2(0, -300),
	"sect_hall": Vector2(330, 150),
	"fields": Vector2(-340, -200),
	"gate": Vector2(0, 480),
	"herb_garden": Vector2(440, -270),
	"dorms": Vector2(-400, 160),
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
	["gate", "training"], ["training", "forge"], ["forge", "sect_hall"],
	["plaza", "tavern"], ["plaza", "market"], ["plaza", "shrine"],
	["plaza", "forge"], ["market", "herb_garden"], ["market", "sect_hall"],
	["tavern", "dorms"], ["tavern", "fields"], ["shrine", "herb_garden"],
	["dorms", "fields"],
]

## How wide a body may stand from a location's centre and still
## be *at* it. Every resident owns a personal anchor inside this
## radius, hashed from their id, so a crowd at the market is a
## scatter of people and not a stack on one pixel (W16).
const ANCHOR_RADII := {
	"plaza": 64.0, "market": 58.0, "tavern": 44.0, "dorms": 40.0,
	"sect_hall": 52.0, "shrine": 46.0, "training": 78.0,
	"fields": 110.0, "gate": 30.0, "herb_garden": 60.0, "forge": 40.0,
}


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


## A person's standing point at a location, anchor included.
func anchor_for(location: String, npc_id: String) -> Vector2:
	return position_for(location) + anchor_offset(location, npc_id, anchor_scale)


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
		draw_line(a, b, Color("#333f30", 0.85), 34.0)
		draw_line(a, b, Color("#414f3a", 0.9), 22.0)
	for key in locations.keys():
		var at: Vector2 = locations[key]
		draw_circle(at, 44.0, Color("#2c382a", 0.5))
	var plaza: Vector2 = locations.get("plaza", Vector2.ZERO)
	draw_set_transform(plaza, 0.0, Vector2(1.35, 1.0))
	draw_circle(Vector2.ZERO, 105.0, Color("#2e3d2c"))
	draw_circle(Vector2.ZERO, 16.0, Color("#4a5c46"))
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

	# Gate posts
	if not locations.has("gate"):
		return
	var gate: Vector2 = locations["gate"]
	draw_rect(Rect2(gate + Vector2(-70, -14), Vector2(18, 46)), Color("#39412f"))
	draw_rect(Rect2(gate + Vector2(52, -14), Vector2(18, 46)), Color("#39412f"))
	draw_line(gate + Vector2(-70, -14), gate + Vector2(70, -14), Color("#39412f"), 8.0)

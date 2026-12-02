class_name Interactable
extends Node2D
## Anything the player can walk up to and press E on.
##
## Herbs, shrines, chests, realm portals and inheritance altars came first;
## doors, containers, manuals and examinable scenery extend the same node.
##
## `can_interact()` is the single rule shared by the prompt and the handler, so a
## spent node can never show a prompt that does nothing.

enum Kind { HERB, SHRINE, PORTAL, CHEST, ALTAR, DOOR, CONTAINER, MANUAL, EXAMINE, SHOP, INN, RUIN, MINE, DEPOSIT, ROOT, DEMONSTRATION, METHOD, MERIDIAN, TRIBULATION, STORAGE, FORGE, ALCHEMY, HERALD, CAVE, BATTLEFIELD, CACHE, TRIAL }

var kind: int = Kind.HERB
var id: String = ""
var label: String = ""
var _sprite: Sprite2D = null
var used: bool = false
var item_seed: int = 0
## Doors only: whether the door is currently open, and the building it belongs to.
var open := false
var building: Building = null
## Doors only (W16): the service this building actually offers —
## "shop", "inn", "rest", "forge", "gather" or "hall" — and the
## site id the service acts on. A serviced door *works*; an
## unserviced one keeps the open/close toggle.
var door_service := ""
var door_site := ""
## Manuals only: the technique the manual teaches, or the passive it awakens.
var manual_technique := ""
var manual_passive := ""
## Demonstrations only: the technique being practised for onlookers.
var demo_technique := ""
## Examination only: what the player reads.
var examine_text := ""
## Streamed resources: which chunk owns this node. Chunk-owned nodes are freed
## with their chunk and persist their spent state through a WorldDelta.
var chunk_owned := false
var chunk_coord := Vector2i.ZERO
## Days until a spent chunk resource returns; ruins use `WorldDelta.PERMANENT`.
var regrow_days: int = WorldDelta.HERB_REGROW_DAYS
var _pulse := 0.0


func setup(kind_value: int, id_value: String, label_value: String) -> void:
	kind = kind_value
	id = id_value
	label = label_value
	add_to_group("interactable")


func setup_door(id_value: String, label_value: String, door_building: Building,
		service: String = "", site: String = "") -> void:
	setup(Kind.DOOR, id_value, label_value)
	building = door_building
	door_service = service
	door_site = site


func setup_container(id_value: String, label_value: String, seed_value: int) -> void:
	setup(Kind.CONTAINER, id_value, label_value)
	item_seed = seed_value


func setup_manual(id_value: String, label_value: String, technique_id: String) -> void:
	setup(Kind.MANUAL, id_value, label_value)
	manual_technique = technique_id


func setup_passive_manual(id_value: String, label_value: String, passive_id: String) -> void:
	setup(Kind.MANUAL, id_value, label_value)
	manual_passive = passive_id


func setup_method(id_value: String, label_value: String) -> void:
	setup(Kind.METHOD, id_value, label_value)


func setup_meridian_hall(id_value: String, label_value: String) -> void:
	setup(Kind.MERIDIAN, id_value, label_value)


func setup_trial(id_value: String, label_value: String) -> void:
	setup(Kind.TRIAL, id_value, label_value)


func setup_tribulation(id_value: String, label_value: String) -> void:
	setup(Kind.TRIBULATION, id_value, label_value)


func setup_demonstration(id_value: String, label_value: String, technique_id: String) -> void:
	setup(Kind.DEMONSTRATION, id_value, label_value)
	demo_technique = technique_id


func setup_examine(id_value: String, label_value: String, text: String) -> void:
	setup(Kind.EXAMINE, id_value, label_value)
	examine_text = text


func setup_chunk_herb(id_value: String, label_value: String, coord: Vector2i) -> void:
	setup(Kind.HERB, id_value, label_value)
	chunk_owned = true
	chunk_coord = coord
	regrow_days = WorldDelta.HERB_REGROW_DAYS
	_attach_herb_sprite(label_value)


## Puts the Art Studio resource-node sprite on a chunk herb when one
## exists for its plant; the drawn sprout stays as the fallback.
func _attach_herb_sprite(label_value: String) -> void:
	if not ActorSprite.sprites_enabled():
		return
	var path := "res://assets/art-studio/assets/environments/vegetation/resource_" \
		+ label_value.to_snake_case() + ".png"
	if not ResourceLoader.exists(path):
		return
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.texture = load(path) as Texture2D
	_sprite.offset = Vector2(0.0, -32.0)
	add_child(_sprite)


## Overworld sites: data kind name -> node kind, label and regrow window.
static func poi_kind(kind_name: String) -> int:
	match kind_name:
		"ruin":
			return Kind.RUIN
		"mine":
			return Kind.MINE
		"deposit":
			return Kind.DEPOSIT
		"cave":
			return Kind.CAVE
		"battlefield":
			return Kind.BATTLEFIELD
		"cache":
			return Kind.CACHE
	return Kind.EXAMINE


static func poi_label(kind_name: String) -> String:
	match kind_name:
		"ruin":
			return "Collapsed ruin — search"
		"mine":
			return "Spirit ore vein — mine"
		"deposit":
			return "Spirit stone deposit — gather"
		"cave":
			return "Beast cave — delve"
		"battlefield":
			return "Ancient battlefield — scavenge"
		"cache":
			return "Buried cache — dig"
	return "Strange site — examine"


static func poi_regrow(kind_name: String) -> int:
	match kind_name:
		"ruin":
			return WorldDelta.PERMANENT
		"mine":
			return 10
		"deposit":
			return 7
		"cave":
			return 12
		"battlefield":
			return WorldDelta.PERMANENT
		"cache":
			return WorldDelta.PERMANENT
	return WorldDelta.HERB_REGROW_DAYS


func setup_poi(id_value: String, kind_name: String, coord: Vector2i) -> void:
	setup(poi_kind(kind_name), id_value, poi_label(kind_name))
	chunk_owned = true
	chunk_coord = coord
	regrow_days = poi_regrow(kind_name)


## Whether the prompt should offer this node right now.
func can_interact() -> bool:
	match kind:
		Kind.HERB, Kind.CONTAINER, Kind.MANUAL, Kind.CHEST, Kind.RUIN, Kind.MINE, Kind.DEPOSIT, Kind.CAVE, Kind.BATTLEFIELD, Kind.CACHE:
			return not used
		_:
			return true


func display_label() -> String:
	if kind == Kind.HERB and used:
		return "Picked clean"
	if kind == Kind.DOOR:
		if door_service != "":
			return label
		return "%s — close" % label if open else "%s — open" % label
	if kind == Kind.CONTAINER and used:
		return "Searched %s" % label
	if kind == Kind.INN:
		return "%s — %d stones" % [label, Economy.rest_cost()]
	if kind == Kind.METHOD:
		return "%s — %d stones" % [label, Methods.SWITCH_COST]
	if kind == Kind.TRIBULATION:
		return "%s — prepare (%d stones)" % [label, Cultivation.PREP_COST]
	return label


func _process(delta: float) -> void:
	_pulse = fmod(_pulse + delta, TAU)
	queue_redraw()


func _draw() -> void:
	if _sprite != null:
		_sprite.visible = kind == Kind.HERB and not used
	if kind == Kind.HERB and used:
		draw_circle(Vector2.ZERO, 4.0, Color("#3a423c"))
		return

	var pulse := 0.5 + 0.5 * sin(_pulse * 2.0)
	match kind:
		Kind.HERB:
			if _sprite == null:
				draw_line(Vector2(0, 4), Vector2(0, -10), Color("#4f8a52"), 2.0)
				draw_circle(Vector2(-5, -10), 4.5, Color("#7fc78a"))
				draw_circle(Vector2(5, -12), 4.0, Color("#9fe0a0"))
				draw_circle(Vector2(0, -16), 3.5, Color("#c0f0b0"))
		Kind.SHRINE:
			draw_rect(Rect2(-16, -10, 32, 22), Color("#4a4540"))
			draw_rect(Rect2(-12, -34, 24, 26), Color("#5c564e"))
			draw_circle(Vector2(0, -38), 7.0, Color("#9fe0c0", 0.65 + pulse * 0.25))
			draw_arc(Vector2(0, -38), 16.0 + pulse * 4.0, 0.0, TAU, 28, Color("#9fe0c0", 0.25), 1.5)
		Kind.PORTAL:
			draw_circle(Vector2.ZERO, 26.0, Color("#1a1230"))
			draw_arc(Vector2.ZERO, 26.0 + pulse * 6.0, 0.0, TAU, 36, Color("#a98fff", 0.75), 2.5)
			draw_arc(Vector2.ZERO, 15.0, _pulse, _pulse + TAU * 0.7, 28, Color("#d0c0ff", 0.8), 2.0)
		Kind.CHEST:
			draw_rect(Rect2(-14, -10, 28, 18), Color("#5a4a32"))
			draw_rect(Rect2(-14, -16, 28, 8), Color("#6a5638"))
			draw_rect(Rect2(-3, -12, 6, 10), Color("#c8a860"))
		Kind.ALTAR:
			draw_rect(Rect2(-22, 6, 44, 10), Color("#3a3548"))
			draw_colored_polygon(PackedVector2Array([
				Vector2(0, -34), Vector2(16, -6), Vector2(0, 10), Vector2(-16, -6),
			]), Color("#b0a0ff", 0.55 + pulse * 0.35))
			draw_arc(Vector2(0, -12), 34.0, 0.0, TAU, 32, Color("#c8b8ff", 0.25), 1.5)
		Kind.ROOT:
			# A reading pavilion: stone base, open arch, a hanging light.
			draw_rect(Rect2(-22, -6, 44, 16), Color("#4a4038"))
			draw_rect(Rect2(-16, -30, 8, 26), Color("#5c5248"))
			draw_rect(Rect2(8, -30, 8, 26), Color("#5c5248"))
			draw_rect(Rect2(-18, -34, 36, 5), Color("#6a5f52"))
			draw_circle(Vector2(0, -20), 4.5, Color("#c9b6ff", 0.7 + pulse * 0.25))
			draw_arc(Vector2(0, -20), 11.0 + pulse * 3.0, 0.0, TAU, 24, Color("#c9b6ff", 0.3), 1.5)
		Kind.DOOR:
			# The doorway the building leaves at its base.
			draw_rect(Rect2(-10, -22, 20, 22), Color("#120e0a") if open else Color("#6a5638"))
			draw_rect(Rect2(-10, -22, 20, 22), Color("#8a7350"), false, 1.5)
			if open:
				draw_line(Vector2(-9, -22), Vector2(-13, 0), Color("#8a7350"), 2.0)
		Kind.CONTAINER:
			draw_rect(Rect2(-12, -12, 24, 16), Color("#5a4a32"))
			draw_rect(Rect2(-12, -16, 24, 6), Color("#6a5638"))
			draw_line(Vector2(-12, -6), Vector2(12, -6), Color("#3a3024"), 1.5)
			if used:
				# Lid thrown back and the inside visible.
				draw_rect(Rect2(-12, -20, 24, 5), Color("#3a3024"))
				draw_rect(Rect2(-9, -12, 18, 7), Color("#241d16"))
			else:
				draw_arc(Vector2(0, -2), 3.0, PI, TAU, 8, Color("#c8a860"), 1.5)
		Kind.MANUAL:
			draw_rect(Rect2(-8, -12, 16, 12), Color("#3a2a4a"))
			draw_rect(Rect2(-5, -15, 10, 15), Color("#d8d0c0"))
			draw_line(Vector2(0, -15), Vector2(0, 0), Color("#8a7a5a"), 1.0)
			if not used:
				draw_circle(Vector2(0, -8), 2.0, Color("#c0505a", 0.5 + pulse * 0.5))
		Kind.DEMONSTRATION:
			# A training post and a disciple mid-cut, the arc sweeping with the pulse.
			draw_rect(Rect2(-5, -4, 10, 16), Color("#4a3a28"))
			draw_rect(Rect2(-9, -6, 18, 4), Color("#5c4a32"))
			draw_circle(Vector2(0, -22), 5.0, Color("#8a7a5a"))
			draw_line(Vector2(0, -17), Vector2(0, -6), Color("#8a7a5a"), 3.0)
			draw_arc(Vector2(0, -14), 20.0, -1.1 + pulse * 0.5, 0.9 + pulse * 0.5, 16,
				Color("#d8a0c0", 0.65), 2.0)
		Kind.MERIDIAN:
			# A meridian hall: a low stone table with twelve lit channels.
			draw_rect(Rect2(-24, 2, 48, 10), Color("#3a4048"))
			draw_rect(Rect2(-28, -4, 56, 8), Color("#4a525a"))
			for i in 6:
				var flow := 0.35 + 0.35 * sin(_pulse * 2.0 + float(i))
				draw_line(Vector2(-22.0 + float(i) * 8.0, -4.0), Vector2(-22.0 + float(i) * 8.0, -18.0 - float(i % 3) * 3.0),
					Color("#8fd8e8", flow), 1.5)
		Kind.TRIBULATION:
			# A scorched stone circle: ground where heaven is invited on purpose.
			draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 32, Color("#3a3f46"), 3.0)
			draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 28, Color("#c8b070", 0.25 + pulse * 0.25), 1.5)
			draw_line(Vector2(-9, 11), Vector2(2, -2), Color("#e0d090", 0.4 + pulse * 0.3), 2.0)
			draw_line(Vector2(2, -2), Vector2(-1, -13), Color("#e0d090", 0.4 + pulse * 0.3), 2.0)
		Kind.TRIAL:
			# A weathered effigy stone: a figure worn smooth, waiting to be named.
			draw_rect(Rect2(-7, -26, 14, 30), Color("#4a4640"))
			draw_circle(Vector2(0, -32), 6.0, Color("#55504a"))
			draw_line(Vector2(-4, -30), Vector2(4, -30), Color("#c8b070", 0.3 + pulse * 0.3), 1.5)
			draw_rect(Rect2(-11, 4, 22, 4), Color("#3a3f46"))
		Kind.METHOD:
			# A method stele: dark stone, carved channels, a slow inner light.
			draw_rect(Rect2(-9, -30, 18, 38), Color("#2e2a34"))
			draw_rect(Rect2(-13, 4, 26, 6), Color("#3a3442"))
			draw_line(Vector2(0, -26), Vector2(0, 2), Color("#8f7fbf", 0.5 + pulse * 0.4), 1.5)
			draw_arc(Vector2(0, -14), 6.0 + pulse * 2.0, 0.0, TAU, 18, Color("#b0a0ff", 0.35), 1.0)
		Kind.EXAMINE:
			draw_rect(Rect2(-7, -6, 14, 10), Color("#4a4a44"))
			draw_rect(Rect2(-4, -26, 8, 20), Color("#5c5c54"))
			draw_circle(Vector2(0, -30), 4.0, Color("#c0b090", 0.5 + pulse * 0.4))
		Kind.HERALD:
			# A proclamation pole: a crossbar, a hanging notice and a small bell.
			draw_rect(Rect2(-3, -38, 6, 40), Color("#4a3a28"))
			draw_rect(Rect2(-18, -38, 36, 5), Color("#6a5638"))
			draw_rect(Rect2(-13, -33, 26, 16), Color("#d8d0b8"))
			draw_rect(Rect2(-13, -33, 26, 16), Color("#8a7a5a"), false, 1.0)
			draw_line(Vector2(-9, -28), Vector2(8, -28), Color("#5a5044"), 1.5)
			draw_line(Vector2(-9, -24), Vector2(4, -24), Color("#5a5044"), 1.5)
			draw_circle(Vector2(17, -34), 4.0, Color("#e0c070", 0.55 + pulse * 0.35))
		Kind.SHOP:
			# A market stall: counter, striped awning, a lantern over the goods.
			draw_rect(Rect2(-20, -8, 40, 12), Color("#4a3a28"))
			draw_rect(Rect2(-22, -28, 44, 8), Color("#8a4a4a"))
			draw_rect(Rect2(-22, -28, 14, 8), Color("#c8b090"))
			draw_rect(Rect2(6, -28, 14, 8), Color("#c8b090"))
			draw_circle(Vector2(0, -36), 3.0, Color("#d8c070", 0.55 + pulse * 0.35))
		Kind.INN:
			# A lit counter under the tavern's eaves.
			draw_rect(Rect2(-18, -10, 36, 16), Color("#4a3a2a"))
			draw_rect(Rect2(-22, -14, 44, 6), Color("#6a5638"))
			draw_circle(Vector2(0, -26), 5.0, Color("#ffd9a0", 0.5 + pulse * 0.4))
			draw_line(Vector2(0, -21), Vector2(0, -14), Color("#6a5638"), 2.0)
		Kind.FORGE:
			# A smithy: a stone anvil, a low furnace and a coal glow.
			draw_rect(Rect2(-18, -6, 36, 12), Color("#3a3430"))
			draw_rect(Rect2(-14, -14, 28, 8), Color("#4a423a"))
			draw_rect(Rect2(-10, -22, 20, 9), Color("#5a5048"))
			draw_rect(Rect2(16, -18, 16, 22), Color("#40342c"))
			draw_circle(Vector2(24, -8), 4.0, Color("#e08040", 0.4 + pulse * 0.5))
			draw_line(Vector2(-8, -28), Vector2(10, -28), Color("#6a6258"), 2.5)
			draw_line(Vector2(1, -28), Vector2(-1, -20), Color("#8a8078"), 2.0)
		Kind.ALCHEMY:
			# A cauldron over a low fire, with drying herbs on a rack.
			draw_arc(Vector2(0, -2), 16.0, PI, TAU, 20, Color("#4a4238"), 6.0)
			draw_rect(Rect2(-16, -3, 32, 4), Color("#5a5044"))
			draw_circle(Vector2(0, -4), 9.0, Color("#2a2420"))
			draw_circle(Vector2(0, -5), 6.0, Color("#8fd8a0", 0.18 + pulse * 0.18))
			draw_circle(Vector2(-14, 2), 3.0, Color("#e08040", 0.35 + pulse * 0.4))
			for i in 3:
				draw_line(Vector2(18.0, -26.0 + float(i) * 6.0), Vector2(26.0, -22.0 + float(i) * 6.0), Color("#6a8a5a"), 2.0)
		Kind.STORAGE:
			# A storehouse: crates stacked under a leaning tile roof.
			draw_rect(Rect2(-24, -10, 48, 16), Color("#40382e"))
			draw_rect(Rect2(-26, -16, 52, 7), Color("#6a5a44"))
			draw_rect(Rect2(-19, -30, 16, 14), Color("#5a4a32"))
			draw_rect(Rect2(3, -28, 14, 12), Color("#5a4a32"))
			draw_line(Vector2(-26, -16), Vector2(20, -34), Color("#8a7350"), 2.0)
			draw_line(Vector2(-9, -23), Vector2(7, -23), Color("#3a3024"), 1.5)
		Kind.RUIN:
			# Broken wall: two standing stones and fallen rubble between them.
			draw_rect(Rect2(-22, -18, 10, 22), Color("#3f4440"))
			draw_rect(Rect2(10, -14, 10, 18), Color("#3f4440"))
			draw_rect(Rect2(-14, -4, 10, 6), Color("#4a504a"))
			draw_rect(Rect2(4, 0, 8, 5), Color("#4a504a"))
			if used:
				draw_line(Vector2(-16, 2), Vector2(16, 2), Color("#2a2e2a"), 1.5)
		Kind.MINE:
			# Cave mouth in a rock face with a heap of ore at the entrance.
			draw_rect(Rect2(-20, -22, 40, 26), Color("#33383a"))
			draw_circle(Vector2(0, -4), 11.0, Color("#0d1112"))
			draw_circle(Vector2(-8, 0), 3.0, Color("#5a5a48"))
			draw_circle(Vector2(7, 1), 3.5, Color("#6a6a50"))
		Kind.DEPOSIT:
			# A cluster of pale spirit crystals.
			draw_colored_polygon(PackedVector2Array([
				Vector2(-10, 4), Vector2(-4, -14), Vector2(2, 4),
			]), Color("#9fe0c0", 0.75))
			draw_colored_polygon(PackedVector2Array([
				Vector2(0, 4), Vector2(7, -20), Vector2(13, 4),
			]), Color("#c8f0e0", 0.8))
			draw_circle(Vector2(4, -6), 9.0, Color("#bff0d8", 0.18 + pulse * 0.12))


class_name GroundLoot
extends Node2D

## Draws what lies on the ground. Kills, chests and altars have always
## rolled loot into the host's ground_items - but nothing ever drew it,
## so drops were invisible and pickup was blind luck within reach.
## This view is the missing half: a rarity-coloured marker per item,
## its name when the player is close, redrawn every frame for the pulse.

var host: Node = null
var _pulse := 0.0


func _process(delta: float) -> void:
	_pulse += delta
	queue_redraw()


func _draw() -> void:
	if host == null:
		return
	var items: Array = host.get("ground_items")
	if items == null or items.is_empty():
		return
	var player: Node2D = host.get("player")
	var font := ThemeDB.fallback_font
	var settings: Dictionary = Game.loot_filter
	for entry_value in items:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		var item: Dictionary = entry.get("item", {})
		if item.is_empty():
			continue
		# The loot filter governs drawing only (§19): a hidden drop
		# still lies here and can still be taken — it simply keeps
		# its marker and name off the screen.
		var verdict := LootFilter.verdict(item, settings)
		if verdict == LootFilter.HIDE:
			continue
		var highlighted := verdict == LootFilter.HIGHLIGHT
		var pos := Vector2(float(entry.get("x", 0.0)), float(entry.get("y", 0.0)))
		var rarity := clampi(int(item.get("rarity", 0)), 0, ItemGen.RARITY_COLORS.size() - 1)
		var color := Color(ItemGen.RARITY_COLORS[rarity])
		var bob := sin(_pulse * 3.0 + pos.x * 0.05) * 2.0
		# The beam tier — relics and Treasure under a highlight —
		# throws a pillar of its own rarity light (§20).
		if LootFilter.is_beam(item, settings):
			var beam_alpha := 0.13 + 0.05 * sin(_pulse * 2.4)
			draw_rect(Rect2(pos + Vector2(-3.0, -120.0), Vector2(6.0, 108.0)), Color(color, beam_alpha))
			draw_rect(Rect2(pos + Vector2(-0.75, -120.0), Vector2(1.5, 108.0)), Color(color, beam_alpha + 0.22))
		# Ground shadow, then the marker diamond and its breathing ring.
		draw_circle(pos + Vector2(0, 5), 9.0, Color(0, 0, 0, 0.30))
		var ring := (17.0 if highlighted else 13.0) + sin(_pulse * 2.4) * 2.0
		draw_arc(pos, ring, 0.0, TAU, 24, Color(color, 0.45), 1.5)
		var c := pos + Vector2(0, bob - 4.0)
		var reach := 1.35 if highlighted else 1.0
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(0, -8) * reach, c + Vector2(6, 0) * reach,
			c + Vector2(0, 8) * reach, c + Vector2(-6, 0) * reach,
		]), color)
		draw_circle(c, 2.0, Color(1, 1, 1, 0.85))
		var label_range := 260.0 if highlighted else 170.0
		if player != null and pos.distance_to(player.global_position) <= label_range:
			var label := String(item.get("name", "item"))
			var count := int(item.get("count", 1))
			if count > 1:
				label += " x%d" % count
			var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			draw_string(font, pos + Vector2(-width * 0.5, -18.0 + bob), label,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color if highlighted else Color("#e8e2d0"))

class_name LandmarkSite
extends Node2D
## A region's landmark, standing in the world (W14).
##
## RegionIdentity has named these since W1 — a pagoda with
## no temple, a tree older than any sect — and this node
## gives the name a silhouette: ink-dark shapes drawn in
## code, one family per kind. A sight, not a dungeon: you
## find it, the journal keeps it, and the road goes on.

const INK := Color("#1E1B18")


## Where a region's landmark stands: the region's centre
## walked by a hashed offset, nudged off open water.
static func position_for(region: Dictionary, continent_data: Dictionary, world_seed: int) -> Vector2:
	var cell_value: Variant = region.get("coord", Vector2i.ZERO)
	var cell := cell_value as Vector2i if typeof(cell_value) == TYPE_VECTOR2I else Continent.coord_of(int(region.get("index", 0)))
	var origin := Vector2(Continent.chunk_origin(cell)) * float(Continent.CHUNK_PX)
	var size_px := float(Continent.REGION_CHUNKS * Continent.CHUNK_PX)
	var centre := origin + Vector2(size_px, size_px) * 0.5
	var h: int = absi(int(region.get("index", 0)) * 73856093 ^ world_seed)
	for attempt in 8:
		var offset := Vector2(
			float((h >> (attempt * 3)) % 61 - 30) / 30.0,
			float((h >> (attempt * 5 + 1)) % 61 - 30) / 30.0) * size_px * 0.33
		var candidate := centre + offset
		var tile := Vector2i(int(floor(candidate.x / 32.0)), int(floor(candidate.y / 32.0)))
		if not ChunkGen.ground_water_at_tile(tile, world_seed):
			return candidate
	return centre


static func family_of(kind: String) -> String:
	match kind:
		"lone_pagoda", "drowned_temple", "drowned_lighthouse", "sunken_bell", "buried_palace":
			return "tower"
		"giant_tree":
			return "tree"
		"chained_peak", "sky_lake":
			return "peak"
		"stone_gate", "broken_stair":
			return "gate"
		"sword_field":
			return "field"
	return "stones"


var kind := ""

func setup(kind_value: String) -> void:
	kind = kind_value
	queue_redraw()


func _draw() -> void:
	var ink := Color(INK, 0.88)
	match family_of(kind):
		"tower":
			for i in 4:
				var w := 44.0 - float(i) * 8.0
				var y := -float(i) * 22.0
				draw_rect(Rect2(-w * 0.5, y - 20.0, w, 20.0), ink)
				draw_rect(Rect2(-w * 0.5 - 5.0, y - 24.0, w + 10.0, 4.0), ink)
			draw_rect(Rect2(-2.0, -112.0, 4.0, 10.0), ink)
		"tree":
			draw_rect(Rect2(-5.0, -46.0, 10.0, 46.0), ink)
			draw_circle(Vector2(0, -64), 30.0, ink)
			draw_circle(Vector2(-24, -48), 20.0, ink)
			draw_circle(Vector2(24, -48), 20.0, ink)
		"peak":
			draw_polygon(PackedVector2Array([Vector2(-52, 0), Vector2(0, -96), Vector2(52, 0)]),
				PackedColorArray([ink]))
			draw_line(Vector2(-30, -34), Vector2(30, -58), Color(INK, 0.6), 2.0)
			draw_line(Vector2(-30, -58), Vector2(30, -34), Color(INK, 0.6), 2.0)
		"gate":
			draw_rect(Rect2(-40, -56, 10, 56), ink)
			draw_rect(Rect2(30, -56, 10, 56), ink)
			draw_rect(Rect2(-46, -64, 92, 9), ink)
		"field":
			for i in 5:
				var x := -36.0 + float(i) * 18.0
				draw_line(Vector2(x, 0), Vector2(x + 3.0, -26.0 - float(i % 3) * 5.0), ink, 2.5)
				draw_line(Vector2(x - 4.0, -14.0), Vector2(x + 7.0, -14.0), ink, 2.0)
		_:
			for i in 3:
				var x := -30.0 + float(i) * 26.0
				draw_rect(Rect2(x, -34.0 - float(i % 2) * 8.0, 13.0, 34.0 + float(i % 2) * 8.0), ink)

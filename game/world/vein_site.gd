class_name VeinSite
extends Node2D
## The ground marker for a spirit vein (Open-World W4): a cluster
## of pale spirit crystals in the deposit POI's drawn language,
## scaled by the vein's grade, breathing on a slow pulse. Main
## spawns one for the vein nearest the player and frees it when
## the player walks away; the vein's state lives in SpiritVeins.

var grade := 1
var _pulse := 0.0
var _redraw_acc := 0.0


func _process(delta: float) -> void:
	_pulse += delta
	_redraw_acc += delta
	if _redraw_acc > 0.16:
		_redraw_acc = 0.0
		queue_redraw()


func _draw() -> void:
	var glow := 0.16 + 0.10 * (0.5 + 0.5 * sin(_pulse * 1.7))
	var s := 0.8 + 0.35 * float(grade)
	# Three crystal shards, taller with the grade.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-12, 6) * s, Vector2(-5, -16) * s, Vector2(3, 6) * s,
	]), Color("#9fe0c0", 0.75))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, 6) * s, Vector2(8, -24) * s, Vector2(16, 6) * s,
	]), Color("#c8f0e0", 0.85))
	draw_colored_polygon(PackedVector2Array([
		Vector2(10, 6) * s, Vector2(15, -10) * s, Vector2(20, 6) * s,
	]), Color("#9fe0c0", 0.6))
	draw_circle(Vector2(5, -4) * s, 13.0 * s, Color("#bff0d8", glow))

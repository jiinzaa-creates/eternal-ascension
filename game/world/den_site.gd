class_name DenSite
extends Node2D
## The ground marker for a beast den (Open-World W5): a low
## burrow mound with a dark mouth and pale bone scraps, in the
## prop painter's drawn language. Main spawns one for the den
## nearest the player; the population's state lives in Ecology.

func _draw() -> void:
	# The mound: two overlapping earth arcs and a dark mouth.
	draw_circle(Vector2(0, 2), 20.0, Color("#4a4238"))
	draw_circle(Vector2(-7, -3), 13.0, Color("#554a3e"))
	draw_circle(Vector2(2, -2), 7.0, Color("#14100c"))
	# Bone scraps at the mouth: what the den's owner leaves.
	draw_line(Vector2(-14, 8), Vector2(-9, 4), Color("#d8d2c2"), 2.0)
	draw_line(Vector2(11, 9), Vector2(15, 5), Color("#d8d2c2"), 2.0)
	draw_line(Vector2(6, 11), Vector2(10, 8), Color("#c9c2b0"), 1.5)

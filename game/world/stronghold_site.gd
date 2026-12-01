class_name StrongholdSite
extends Node2D
## The ground marker for a bandit stronghold (Open-World W7):
## a ring of palisade stakes and a gate, drawn broken and
## leaning once the hold has been cleared. Main spawns one for
## the stronghold nearest the player; the ledger lives in
## Strongholds.

var cleared := false


func _draw() -> void:
	var wood := Color("#5a4632")
	var wood_dark := Color("#42331f")
	# The palisade ring: stakes around a yard, a gap at the gate.
	for i in 9:
		var angle := TAU * float(i) / 9.0
		if i == 4:
			continue  # the gate
		var at := Vector2(cos(angle), sin(angle)) * Vector2(30.0, 20.0)
		if cleared and i % 3 == 0:
			draw_line(at + Vector2(0, 2), at + Vector2(3, -6), wood_dark, 3.0)
		else:
			draw_line(at + Vector2(0, 5), at + Vector2(0, -9), wood, 3.0)
	# The yard: trampled earth, and a fire pit at its heart.
	draw_circle(Vector2(0, 2), 12.0, Color("#3d3428", 0.8))
	draw_circle(Vector2(0, 0), 3.0, Color("#191410"))
	if not cleared:
		draw_circle(Vector2(0, 0), 1.6, Color("#e08a3c", 0.9))

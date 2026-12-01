class_name TribulationSite
extends Node2D
## The storm over a stranger's breakthrough (Open-World W8):
## a dark turning disc and a ring of gathered lightning, drawn
## in code like the other site markers. Main spawns one while
## a tribulation occurrence runs near the player.

var _pulse := 0.0


func _process(delta: float) -> void:
	_pulse += delta
	if _pulse > 0.2:
		_pulse = 0.0
		queue_redraw()


func _draw() -> void:
	# The turning cloud: two dark arcs and a bruised heart.
	draw_circle(Vector2(0, -26), 17.0, Color("#2c2c38", 0.85))
	draw_circle(Vector2(-8, -22), 11.0, Color("#3a3a4c", 0.8))
	draw_circle(Vector2(9, -23), 10.0, Color("#23232e", 0.8))
	# The ring where the lightning will fall.
	draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 40, Color("#c8b060", 0.55), 1.5)
	draw_arc(Vector2.ZERO, 22.0, 0.6, TAU - 0.6, 32, Color("#8a7ab0", 0.4), 1.0)

class_name DeathBurst
extends Node2D
## A body's last beat (W19): an expanding ring and a handful of motes where
## an enemy fell, gone in under half a second.
##
## Death used to be a `queue_free()` — the body simply vanished between one
## frame and the next. This is the smallest honest answer: a drawn one-shot
## in the same idiom as `Projectile` (a Node2D that owns its lifetime and its
## draw call), spawned by `Dummy._die()` into the world at the fall position.
## No corpse, no loot logic, no assets — the loot and the kill count still
## travel their ordinary channels; this only makes the fall *visible*.

const LIFE := 0.38
const RING_START := 6.0
const RING_GROWTH := 74.0
const MOTES := 6

var tint := Color("#e8dcc8")
var radius_scale := 1.0

var _age := 0.0


func setup(at: Vector2, color: Color, scale_factor := 1.0) -> void:
	global_position = at
	tint = color
	radius_scale = maxf(0.5, scale_factor)
	z_index = 3
	queue_redraw()


## The ring's radius at a point in the burst's life.
static func ring_radius(age: float, scale_factor := 1.0) -> float:
	var t := clampf(age / LIFE, 0.0, 1.0)
	return (RING_START + RING_GROWTH * t) * scale_factor


## The burst's overall opacity: full at birth, gone at the end of its life.
static func fade(age: float) -> float:
	return clampf(1.0 - age / LIFE, 0.0, 1.0)


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var a := fade(_age)
	if a <= 0.0:
		return
	var r := ring_radius(_age, radius_scale)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(tint, 0.65 * a), 2.5)
	draw_arc(Vector2.ZERO, r * 0.62, 0.0, TAU, 24, Color(tint, 0.4 * a), 1.5)
	for i in MOTES:
		var dir := Vector2.RIGHT.rotated(TAU * float(i) / float(MOTES) + 0.4)
		var dist := r * (0.55 + 0.3 * float(i % 3) / 2.0)
		draw_circle(dir * dist, 2.2 * a + 0.6, Color(tint, 0.8 * a))

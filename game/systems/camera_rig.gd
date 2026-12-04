class_name CameraRig
extends Camera2D
## Follow camera with world bounds and discrete zoom levels.
##
## Bounds are enforced twice on purpose. The camera's own limits stop the view at
## the province or realm edge, and `clamp_center()` is the pure form of the same
## rule so the framing can be tested without a GPU.
##
## Zoom is a fixed ladder rather than a free float: every level is a deliberate
## framing (overview, default, close), and clamping the index means the wheel and
## the keyboard can never reach an unplayable scale.

## Levels are camera zoom factors; 1.0 is the authored field of view.
const ZOOM_LEVELS := [0.75, 1.0, 1.25, 1.5, 2.0]
const MIN_ZOOM := 0.75
const MAX_ZOOM := 2.0
const DEFAULT_ZOOM_INDEX := 1
const SMOOTHING_SPEED := 8.0

## Screen shake (W19) rides `offset`, which neither the follow smoothing
## nor the limits read — the world framing is untouched, only the eye
## flinches. Trauma is the whole state: hits add it, time spends it, and
## the offset is a pure function of it, so the shake can be tested without
## a GPU and can never accumulate into a drift.
const SHAKE_MAX_PX := 3.5
const SHAKE_DECAY := 2.4
const SHAKE_FREQ := 31.0

var zoom_index := DEFAULT_ZOOM_INDEX
var bounds := Rect2()
## Shake trauma, 0 (still) to 1 (full flinch).
var trauma := 0.0


func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = SMOOTHING_SPEED
	limit_smoothed = true
	set_zoom_index(DEFAULT_ZOOM_INDEX)


## Restricts the camera to a world-space rectangle (province or realm).
func set_bounds(area: Rect2) -> void:
	bounds = area
	limit_left = int(round(area.position.x))
	limit_top = int(round(area.position.y))
	limit_right = int(round(area.end.x))
	limit_bottom = int(round(area.end.y))


func set_zoom_index(index: int) -> void:
	zoom_index = clampi(index, 0, ZOOM_LEVELS.size() - 1)
	var factor: float = float(ZOOM_LEVELS[zoom_index])
	zoom = Vector2(factor, factor)


## Adds shake trauma, clamped: two heavy beats in a moment rattle no
## harder than the cap allows.
func add_shake(amount: float) -> void:
	trauma = clampf(trauma + maxf(0.0, amount), 0.0, 1.0)


## Trauma after `delta` seconds of calm. Linear spend, floored at still.
static func trauma_after(value: float, delta: float) -> float:
	return clampf(value - SHAKE_DECAY * maxf(0.0, delta), 0.0, 1.0)


## The eye's offset at a shake phase: two detuned sines, scaled by the
## square of the trauma so a small flinch is a tremor and only a full one
## reaches SHAKE_MAX_PX.
static func shake_offset(value: float, phase: float) -> Vector2:
	var t := clampf(value, 0.0, 1.0)
	if t <= 0.0:
		return Vector2.ZERO
	var amp := SHAKE_MAX_PX * t * t
	return Vector2(sin(phase * 1.0) + 0.6 * sin(phase * 2.33),
		cos(phase * 1.31) + 0.6 * sin(phase * 1.97)) * (amp / 1.6)


func _process(delta: float) -> void:
	if trauma <= 0.0:
		if offset != Vector2.ZERO:
			offset = Vector2.ZERO
		return
	trauma = trauma_after(trauma, delta)
	offset = shake_offset(trauma, Time.get_ticks_msec() * 0.001 * SHAKE_FREQ)


func zoom_in() -> void:
	set_zoom_index(zoom_index + 1)


func zoom_out() -> void:
	set_zoom_index(zoom_index - 1)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				zoom_in()
				return
			MOUSE_BUTTON_WHEEL_DOWN:
				zoom_out()
				return
	if event.is_action_pressed("zoom_in"):
		zoom_in()
	elif event.is_action_pressed("zoom_out"):
		zoom_out()


## Half of the visible world rectangle at a zoom factor.
static func half_view(viewport_size: Vector2, zoom_factor: float) -> Vector2:
	return viewport_size * 0.5 / maxf(0.01, zoom_factor)


## Clamps a camera centre so the view never shows past `area`.
##
## When the area is smaller than the view on an axis the camera is centred on
## that axis instead of jittering between two impossible clamps.
static func clamp_center(center: Vector2, viewport_size: Vector2, zoom_factor: float, area: Rect2) -> Vector2:
	var half := half_view(viewport_size, zoom_factor)
	var result := center
	if area.size.x <= half.x * 2.0:
		result.x = area.position.x + area.size.x * 0.5
	else:
		result.x = clampf(center.x, area.position.x + half.x, area.end.x - half.x)
	if area.size.y <= half.y * 2.0:
		result.y = area.position.y + area.size.y * 0.5
	else:
		result.y = clampf(center.y, area.position.y + half.y, area.end.y - half.y)
	return result

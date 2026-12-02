class_name Precipitation
extends Control
## The weather, drawn (W14).
##
## Climate decides and the Weather autoload remembers;
## this layer paints it — rain as slanted streaks, snow as
## drifting flakes, fog as slow bands. The field is a
## deterministic hash scrolled by time: no state, no save,
## and it sits under the HUD in the scene's canvas layer.

var _time := 0.0
var _redraw_acc := 0.0


static func mode_for(kind: String) -> String:
	match kind:
		"rain", "storm":
			return "rain"
		"snow":
			return "snow"
		"fog":
			return "fog"
	return ""


static func drop_count(kind: String, intensity: float) -> int:
	match mode_for(kind):
		"rain":
			return int(60.0 + 140.0 * clampf(intensity, 0.0, 1.0)) + (60 if kind == "storm" else 0)
		"snow":
			return int(40.0 + 90.0 * clampf(intensity, 0.0, 1.0))
	return 0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_time += delta
	if mode_for(Weather.kind()) == "":
		return
	# Fifteen redraws a second is weather enough; a redraw
	# every frame starves the very frames it falls through
	# (Phase F found the cascade the hard way).
	_redraw_acc += delta
	if _redraw_acc >= 1.0 / 15.0:
		_redraw_acc = 0.0
		queue_redraw()


func _hash01(i: int, salt: int) -> float:
	return float(absi((i * 83492791) ^ (salt * 297121507) ^ 12345) % 10000) / 10000.0


func _draw() -> void:
	var mode := mode_for(Weather.kind())
	if mode == "" or size.x <= 0.0:
		return
	var intensity := float(Weather.current.get("intensity", 0.5))
	if mode == "fog":
		for band in 3:
			var y := fposmod(_hash01(band, 7) * size.y + _time * (6.0 + float(band) * 3.0), size.y + 120.0) - 60.0
			draw_rect(Rect2(-20.0, y, size.x + 40.0, 54.0 + float(band) * 22.0),
				Color(0.85, 0.88, 0.9, 0.05 + 0.04 * intensity))
		return
	var count := drop_count(Weather.kind(), intensity)
	for i in count:
		var fx := _hash01(i, 1)
		var fy := _hash01(i, 2)
		if mode == "rain":
			var fall := 620.0 * (0.7 + fy * 0.6)
			var x := fposmod(fx * size.x + _time * 60.0, size.x + 40.0) - 20.0
			var y := fposmod(fy * size.y + _time * fall, size.y + 30.0) - 15.0
			draw_line(Vector2(x, y), Vector2(x - 3.0, y + 11.0), Color(0.75, 0.85, 0.95, 0.35), 1.0)
		else:
			var drift := sin(_time * 0.7 + fx * 20.0) * 14.0
			var x := fposmod(fx * size.x + drift, size.x + 20.0) - 10.0
			var y := fposmod(fy * size.y + _time * (26.0 + fy * 30.0), size.y + 20.0) - 10.0
			draw_circle(Vector2(x, y), 1.6, Color(0.95, 0.97, 1.0, 0.7))

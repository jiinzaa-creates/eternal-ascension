class_name ActorSprite
extends Sprite2D
## Texture renderer for one actor, fed by the Art Studio sets under
## res://assets/art-studio/assets/.
##
## The pose Animator still owns the motion: this node only swaps frames and
## mirrors the pose transform (bob, lean, squash) the code-drawn body used,
## so a textured actor moves exactly like the primitive it replaces. Frames
## are never flipped — asymmetric designs ship all eight directions.
##
## Two ways in. `configure` is the legacy single-set path (a body set plus
## optional hair/skin overlays that follow the body's exact frame and hide
## when they lack it). `configure_layers` is the W23 composed path: an
## ordered stack of layers (back, body, skin, outfit, face, hair, head,
## weapon — see Wardrobe) where every layer resolves its own frame from
## the same pose state, degrading to its own idle frame rather than
## hiding, and takes its draw order from the facing direction (a cape
## hangs behind the body facing south and over it facing north).
##
## Fallback chain, per the studio brief: a missing frame falls back to the
## set's idle frame for that direction, then to idle south; if a set has no
## idle south at all the component goes inactive and the entity keeps its
## code-drawn body. `art_studio/use_sprites` (default true) turns the whole
## layer off without touching entity code.

const DIRS := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const RATES := {"walk": 7.0, "run": 10.0, "sprint": 13.0}
## Draw order per slot, body = 0. Facing away, the cape rides over the
## outfit and the headgear crowns above it; otherwise the cape hangs
## behind everything.
const Z_FRONT := {"back": -2, "skin": 1, "outfit": 2, "face": 3, "hair": 4, "head": 5, "weapon": 6}
const Z_BACK := {"back": 5, "skin": 1, "outfit": 2, "face": 3, "hair": 4, "head": 7, "weapon": 6}
const BACK_DIRS := ["n", "ne", "nw"]

var _base := ""
var _key := ""
var _cache := {}
var _stride: Array = ["left", "right"]
var _centre_anchored := false
var _scale_base := 1.0
var _active := false
var _warned := false
var _facing := Vector2.DOWN
var _hair_base := ""
var _skin_base := ""
var _hair_sprite: Sprite2D
var _skin_sprite: Sprite2D
## The composed stack (W23): dicts of slot, base, tint, sprite,
## hide_missing. The body entry's sprite is null — it is this node.
var _layers: Array = []
var _slot_sprites := {}
## The tint `configure` authored, kept so a feedback flash can hand it back.
var _tint := Color.WHITE
## The last flash colour pushed, so a repeated push of the same colour is
## free. Empty string means no flash is showing.
var _flash_key := ""


static func sprites_enabled() -> bool:
	return bool(ProjectSettings.get_setting("art_studio/use_sprites", true))


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	centered = true
	_skin_sprite = Sprite2D.new()
	_skin_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_skin_sprite.visible = false
	add_child(_skin_sprite)
	_hair_sprite = Sprite2D.new()
	_hair_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hair_sprite.visible = false
	add_child(_hair_sprite)
	_slot_sprites = {"skin": _skin_sprite, "hair": _hair_sprite}


## Points the component at a frame set. `base_path` is the shared stem, e.g.
## ".../player_founder" for player_founder_idle_s.png. Reconfiguring with
## the same effective key is a no-op, so callers may refresh freely.
func configure(base_path: String, frame_size: float = 64.0, stride: Array = ["left", "right"],
		scale_factor: float = 1.0, tint: Color = Color.WHITE, centre_anchored: bool = false,
		hair_base: String = "", skin_base: String = "") -> void:
	_hair_base = hair_base
	_skin_base = skin_base
	var layers: Array = []
	if skin_base != "":
		layers.append({"slot": "skin", "base": skin_base, "tint": tint, "hide_missing": true})
	layers.append({"slot": "body", "base": base_path, "tint": tint, "hide_missing": false})
	if hair_base != "":
		layers.append({"slot": "hair", "base": hair_base, "tint": tint, "hide_missing": true})
	_setup_layers(layers, frame_size, stride, scale_factor, centre_anchored)


## The composed path: `layers` is Wardrobe's stack of
## {"slot", "base", "tint"} dicts. Wardrobe layers never hide_missing —
## each degrades to its own idle frame so a swing never strips a
## character's clothes off mid-pose.
func configure_layers(layers_in: Array, frame_size: float = 64.0,
		scale_factor: float = 1.0, centre_anchored: bool = false) -> void:
	var layers: Array = []
	for entry in layers_in:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		layers.append({"slot": String(entry.get("slot", "")),
			"base": String(entry.get("base", "")),
			"tint": entry.get("tint", Color.WHITE), "hide_missing": false})
	_setup_layers(layers, frame_size, ["left", "right"], scale_factor, centre_anchored)


func _setup_layers(layers: Array, frame_size: float, stride: Array,
		scale_factor: float, centre_anchored: bool) -> void:
	var body_base := ""
	var key_parts: Array = []
	for entry in layers:
		key_parts.append("%s=%s@%s" % [entry["slot"], entry["base"],
			(entry["tint"] as Color).to_html()])
		if entry["slot"] == "body":
			body_base = String(entry["base"])
	var key := "|".join(key_parts) + "|%f|%f|%s" % [frame_size, scale_factor, str(centre_anchored)]
	if key == _key:
		return
	_key = key
	_base = body_base
	_cache.clear()
	_stride = stride
	_centre_anchored = centre_anchored
	_scale_base = scale_factor
	_flash_key = ""
	_layers = layers
	offset = Vector2(0.0, 0.0) if centre_anchored else Vector2(0.0, -frame_size * 0.5)
	var seen := {}
	for entry in layers:
		var slot := String(entry["slot"])
		seen[slot] = true
		if slot == "body":
			_tint = entry["tint"]
			self_modulate = _tint
			continue
		var spr := _sprite_for(slot)
		entry["sprite"] = spr
		spr.offset = offset
		spr.self_modulate = entry["tint"]
	for slot in _slot_sprites.keys():
		if not seen.has(slot):
			(_slot_sprites[slot] as Sprite2D).visible = false
	_active = sprites_enabled() and body_base != "" \
		and ResourceLoader.exists(body_base + "_idle_s.png")
	if body_base != "" and sprites_enabled() and not _active and not _warned:
		_warned = true
		push_warning("ActorSprite: no idle_s frame under %s - actor keeps its code-drawn body." % body_base)
	visible = _active
	if _active:
		_apply("idle", _dir_of(_facing), "")


func _sprite_for(slot: String) -> Sprite2D:
	if _slot_sprites.has(slot):
		return _slot_sprites[slot]
	var spr := Sprite2D.new()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.visible = false
	add_child(spr)
	_slot_sprites[slot] = spr
	return spr


func is_active() -> bool:
	return _active


## Drives every layer's modulate toward `color` by `weight` (W19): the
## feedback flash. Each layer blends from its OWN authored tint, so a
## tinted hair layer flashes as coherently as the body under it.
func apply_flash(color: Color, weight: float) -> void:
	var w := clampf(weight, 0.0, 1.0)
	var key := "%s|%.3f" % [color.to_html(), w]
	if key == _flash_key:
		return
	_flash_key = key
	self_modulate = _tint.lerp(color, w)
	for entry in _layers:
		if entry["slot"] == "body":
			continue
		var spr: Variant = entry.get("sprite", null)
		if spr != null:
			(spr as Sprite2D).self_modulate = (entry["tint"] as Color).lerp(color, w)


## Hands the authored tint back. Cheap to call every frame: after the
## first call the key matches and nothing is written.
func clear_flash() -> void:
	apply_flash(_tint, 0.0)


## Called by the owning entity on its presentation tick, right after
## its Animator update. A zero facing keeps the last real one.
## `attack_phase` is the caller's real combat phase (startup /
## active / recovery): an attack with anticipation and follow-through
## frames shows them, sequenced by the same frame data that decides
## when the blow lands; a set without them keeps the strike frame.
## `attack_ratio` (W22 fluid animation) is the caller's progress
## through the whole swing, 0..1, or -1 when the caller cannot say:
## with it, a five-frame set plays anticipation -> windup -> strike
## -> follow-through -> recovery across the swing. Presentation only:
## the ratio never feeds back into when a blow lands.
func present(facing: Vector2, anim: Animator, speed_ratio: float, attack_phase: String = "",
		attack_ratio: float = -1.0) -> void:
	if not _active:
		return
	if facing.length() > 0.01:
		_facing = facing
	var dir := _dir_of(_facing)
	var pose := Animator.pose(anim.state, anim.time, speed_ratio)
	position = pose["bob"]
	rotation = float(pose["lean"]) * (1.0 if _facing.x >= 0.0 else -1.0)
	scale = (pose["squash"] as Vector2) * _scale_base
	var ztable: Dictionary = Z_BACK if BACK_DIRS.has(dir) else Z_FRONT
	for entry in _layers:
		if entry["slot"] == "body":
			continue
		var spr: Variant = entry.get("sprite", null)
		if spr != null:
			(spr as Sprite2D).z_index = int(ztable.get(entry["slot"], 1))
	match anim.state:
		"attack":
			var suffix := _attack_suffix(dir, attack_phase, attack_ratio)
			_apply("attack", dir, suffix)
			_apply_layers("attack", dir, suffix, attack_phase, attack_ratio, anim)
		"walk", "run", "sprint":
			var numbered := _numbered_count(_base, "walk", dir)
			if numbered > 0:
				var step := int(anim.time * float(RATES[anim.state])) % numbered
				_apply("walk", dir, str(step + 1))
			else:
				var swing := sin(anim.time * float(RATES[anim.state]))
				if _stride[0] == "a":
					_apply("walk", dir, _stride[0] if swing >= 0.0 else _stride[1])
				elif swing > 0.5:
					_apply("walk", dir, "left")
				elif swing < -0.5:
					_apply("walk", dir, "right")
				else:
					_apply("walk", dir, "pass")
			_apply_layers("walk", dir, "", "", -1.0, anim)
		"hurt", "stagger":
			_apply("hurt", dir, "")
			_apply_layers("hurt", dir, "", "", -1.0, anim)
		"cast":
			_apply("cast", dir, "")
			_apply_layers("cast", dir, "", "", -1.0, anim)
		"block":
			_apply("block", dir, "")
			_apply_layers("block", dir, "", "", -1.0, anim)
		"dodge":
			_apply("dodge", dir, "")
			_apply_layers("dodge", dir, "", "", -1.0, anim)
		_:
			var idle_frames := _numbered_count(_base, "idle", dir)
			if idle_frames > 1:
				var breath := int(anim.time * 2.5) % idle_frames
				_apply("idle", dir, "" if breath == 0 else str(breath + 1))
			else:
				_apply("idle", dir, "")
			_apply_layers("idle", dir, "", "", -1.0, anim)


## Resolves and shows every non-body layer for this pose state. Legacy
## (hide_missing) layers follow the body's resolved stem exactly, as
## they always have; wardrobe layers resolve their own frame: their
## own numbered cycle for walk/idle, their own first banded frame for
## an attack, and their own idle frame whenever a pose is missing.
func _apply_layers(kind: String, dir: String, body_suffix: String,
		attack_phase: String, attack_ratio: float, anim: Animator) -> void:
	var body_stem := String(_cache.get("cur_body", ""))
	for entry in _layers:
		if entry["slot"] == "body":
			continue
		var spr: Variant = entry.get("sprite", null)
		if spr == null:
			continue
		var base := String(entry["base"])
		var stem := ""
		if bool(entry.get("hide_missing", false)):
			stem = body_stem if _exists(base, body_stem) else ""
		elif kind == "attack":
			var suffix := body_suffix
			for b in _attack_bands(attack_phase, attack_ratio):
				if b == "" or _exists(base, "attack_" + dir + "_" + b):
					suffix = b
					break
			stem = _layer_stem(base, "attack", dir, suffix)
		elif kind == "walk":
			var count := _numbered_count(base, "walk", dir)
			if count > 0:
				var step := int(anim.time * float(RATES.get(anim.state, 7.0))) % count
				stem = _layer_stem(base, "walk", dir, str(step + 1))
			else:
				stem = _layer_stem(base, "walk", dir, "")
		elif kind == "idle":
			var count := _numbered_count(base, "idle", dir)
			var suffix := ""
			if count > 1:
				var breath := int(anim.time * 2.5) % count
				suffix = "" if breath == 0 else str(breath + 1)
			stem = _layer_stem(base, "idle", dir, suffix)
		else:
			stem = _layer_stem(base, kind, dir, "")
		if stem == "":
			(spr as Sprite2D).visible = false
		else:
			(spr as Sprite2D).texture = _frame(base, stem)
			(spr as Sprite2D).visible = (spr as Sprite2D).texture != null


## A wardrobe layer's frame: the exact pose frame if the layer carries
## it, else the layer's idle frame for the direction, else idle south.
func _layer_stem(base: String, kind: String, dir: String, suffix: String) -> String:
	var stem := kind + "_" + dir + ("_" + suffix if suffix != "" else "")
	if _exists(base, stem):
		return stem
	if kind != "idle" and _exists(base, "idle_" + dir):
		return "idle_" + dir
	if _exists(base, "idle_s"):
		return "idle_s"
	return ""


## The swing bands in preference order for a phase/ratio, before any
## set's existence is consulted.
func _attack_bands(phase: String, ratio: float) -> Array:
	if ratio >= 0.0:
		if ratio < 0.18:
			return ["anticipation", "windup", ""]
		elif ratio < 0.42:
			return ["windup", ""]
		elif ratio < 0.58:
			return [""]
		elif ratio < 0.80:
			return ["follow", "recover", ""]
		return ["recover", ""]
	if phase == "startup":
		return ["windup", ""]
	if phase == "recovery":
		return ["recover", ""]
	return [""]


## The attack frame suffix for this swing beat. With a ratio, the
## five fluid frames map onto the swing in bands; each band degrades
## toward the strike frame when a set lacks the richer frames, so a
## two-frame founder set and a five-frame fluid set both read right.
## Without a ratio the caller's phase names the frame, as before.
func _attack_suffix(dir: String, phase: String, ratio: float) -> String:
	for b in _attack_bands(phase, ratio):
		if b == "" or _exists(_base, "attack_" + dir + "_" + b):
			return b
	return ""


## How many numbered fluid frames a set carries for (kind, dir).
## Walk frames are numbered from 1 (`_walk_e_1`); idle frame 1 is the
## plain frame and its cycle continues at `_idle_e_2`. The count stops
## at the first gap, so a partial set cycles only what truly exists.
func _numbered_count(base: String, kind: String, dir: String) -> int:
	var key := "n:" + base + "|" + kind + ":" + dir
	if _cache.has(key):
		return int(_cache[key])
	var count := 0
	if kind == "walk":
		while count < 8 and _exists(base, "walk_" + dir + "_" + str(count + 1)):
			count += 1
	else:
		count = 1
		while count < 8 and _exists(base, "idle_" + dir + "_" + str(count + 1)):
			count += 1
	_cache[key] = count
	return count


static func _dir_of(f: Vector2) -> String:
	var idx := int(floor(f.angle() / (PI * 0.25) + 0.5))
	return DIRS[posmod(idx, 8)]


func _apply(kind: String, dir: String, suffix: String) -> void:
	var key := kind + "_" + dir + ("_" + suffix if suffix != "" else "")
	if _cache.has(key):
		_show(String(_cache[key]))
		return
	var stem := key
	if not _exists(_base, stem) and kind != "idle":
		stem = "idle_" + dir
	if not _exists(_base, stem):
		stem = "idle_s"
	_cache[key] = stem
	_show(stem)


## Frame resolution reads existence, never load success: a texture
## that fails to load (a broken import, a headless CI runner whose
## imported cache never landed) is not a missing frame, and must
## not degrade the actor to idle. Loading is _frame's job alone.
func _exists(base: String, stem: String) -> bool:
	return base != "" and ResourceLoader.exists(base + "_" + stem + ".png")


## Shows one resolved frame stem on the body; the composed layers are
## resolved separately in _apply_layers (legacy overlays ride along
## there as hide_missing layers following this same stem).
func _show(stem: String) -> void:
	_cache["cur_body"] = stem
	texture = _frame(_base, stem)


func _frame(base: String, stem: String) -> Texture2D:
	var key := "f:" + base + "|" + stem
	if _cache.has(key):
		return _cache[key]
	var tex: Texture2D = null
	var path := base + "_" + stem + ".png"
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_cache[key] = tex
	return tex

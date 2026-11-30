class_name SkillBarPanel
extends Control
## Drag-and-drop arrangement of the three skill bars.
##
## The panel is the only place a layout is edited: the HUD bar stays a combat
## readout, so a stray click in a fight can never rearrange an art. Opening it
## pauses the run, exactly like the map and the travel overlay.
##
## Drag a slot onto another slot to move or swap it, drag a slot off the panel
## to clear it, drag an unplaced known art from the roster into a slot, and
## right-click a slot to empty it. All the rules live in `SkillBar`; this file
## only turns mouse positions into slot indices.

const PANEL := Color(UiTheme.PANEL_DEEP, 0.94)
const SLOT_BG := Color(UiTheme.RAISED, 0.94)
const SLOT_ACTIVE := Color(UiTheme.RAISED_ACTIVE, 0.96)
const SLOT_EMPTY := Color(UiTheme.GROUND_LOW, 0.9)
const INK := UiTheme.INK
const MUTED := UiTheme.MUTED
const ACCENT := UiTheme.ACCENT
const COOL := Color(UiTheme.VEIL, 0.66)
const COOL_INK := UiTheme.FOCUS

const SLOT_GAP := 8.0
const SLOT_HEIGHT := 54.0
const PANEL_MARGIN := 112.0

var player: Player
var _font: Font
## The art being dragged: {tech: String, from: int}. `from` is -1 for a roster art.
var _drag: Dictionary = {}
## A click, not a drag, picked the art up: it stays in hand until the next
## click places it. `_press_pos` tells a click from a drag on release.
var _held_click := false
var _press_pos := Vector2.ZERO
## The evolve arm: a target key ("slot:<index>" or "roster:<id>") waiting
## for its confirming second right-click, or "" when nothing is armed.
## Evolution replaces the art and restarts its mastery at Adept — it is
## the one irreversible act in this panel, so it alone asks twice.
var _evolve_arm := ""
## The keyboard cursor: a cell index (0–17 the slots, 18+ the roster),
## or -1 while the mouse is driving. `_carry` is the art the cursor has
## picked up, `_carry_from` its slot (-1 for a roster art, -2 for none).
var _cursor := -1
var _carry := ""
var _carry_from := -2
## The cell under the mouse, for the tooltip plaque.
var _hover := -1


## The arm's one step, pure: a second step on the same target fires and
## clears the arm; a step anywhere else (re)arms that target.
static func arm_step(arm: String, target: String) -> Dictionary:
	if arm == target:
		return {"arm": "", "fire": true}
	return {"arm": target, "fire": false}


## Step the arm toward `target`; evolve only when the step fires.
func _arm_or_evolve(target: String, tech_id: String) -> void:
	var step := arm_step(_evolve_arm, target)
	_evolve_arm = String(step["arm"])
	if bool(step["fire"]):
		player.evolve_technique(tech_id)
	queue_redraw()


func _disarm() -> void:
	_evolve_arm = ""


## Cells are the panel's one address space: slots 0–17, then the roster.
func _cell_count() -> int:
	if player == null:
		return SkillBar.BAR_COUNT * SkillBar.SLOTS_PER_BAR
	return SkillBar.BAR_COUNT * SkillBar.SLOTS_PER_BAR + player.known_off_bar().size()


func _cell_rect(cell: int) -> Rect2:
	if cell < SkillBar.BAR_COUNT * SkillBar.SLOTS_PER_BAR:
		return _slot_rect(SkillBar.bar_of(cell), SkillBar.slot_of(cell))
	return _roster_rect(cell - SkillBar.BAR_COUNT * SkillBar.SLOTS_PER_BAR)


func _cell_tech(cell: int) -> String:
	if player == null or cell < 0:
		return ""
	if cell < SkillBar.BAR_COUNT * SkillBar.SLOTS_PER_BAR:
		return player.bar_slot(cell)
	var off_bar: Array = player.known_off_bar()
	var index := cell - SkillBar.BAR_COUNT * SkillBar.SLOTS_PER_BAR
	return String(off_bar[index]) if index < off_bar.size() else ""


func _cell_at(pos: Vector2) -> int:
	var slot := _slot_at(pos)
	if slot >= 0:
		return slot
	var roster := _roster_at(pos)
	if roster != "" and player != null:
		return SkillBar.BAR_COUNT * SkillBar.SLOTS_PER_BAR + player.known_off_bar().find(roster)
	return -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_sync_view_size()
	# A panel created in code after the scene exists inherits no
	# resize: anchors alone left it at size zero, and a zero-size
	# control is never hit-tested - every drag silently missed.
	# The HUD learned this first; the panel now sizes itself too.
	get_viewport().size_changed.connect(_sync_view_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	visible = false


func _sync_view_size() -> void:
	var view := get_viewport_rect().size
	if size != view:
		size = view
		position = Vector2.ZERO
		queue_redraw()


func open(target: Player) -> void:
	_sync_view_size()
	player = target
	_drag = {}
	_evolve_arm = ""
	_cursor = -1
	_carry = ""
	_carry_from = -2
	_hover = -1
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()


func close() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag = {}
	_evolve_arm = ""
	_carry = ""
	_carry_from = -2
	queue_redraw()


func _text(pos: Vector2, text: String, font_size: int = 13, color: Color = INK) -> void:
	UiFrame.text(self, _font, pos, text, font_size, color)


func _text_width(text: String, font_size: int) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _fit(text: String, font_size: int, max_width: float) -> String:
	if _text_width(text, font_size) <= max_width:
		return text
	var cut := text
	while cut.length() > 1 and _text_width(cut + "..", font_size) > max_width:
		cut = cut.substr(0, cut.length() - 1)
	return cut + ".."


func _panel_rect() -> Rect2:
	var view := get_viewport_rect().size
	var w := clampf(view.x - 80.0, 760.0, 1180.0)
	var h := minf(486.0, maxf(320.0, view.y - 40.0))
	return Rect2(Vector2((view.x - w) * 0.5, (view.y - h) * 0.5), Vector2(w, h))


func _slot_size() -> Vector2:
	var panel := _panel_rect()
	var gaps := SLOT_GAP * float(SkillBar.SLOTS_PER_BAR - 1)
	var width := (panel.size.x - PANEL_MARGIN - gaps) / float(SkillBar.SLOTS_PER_BAR)
	return Vector2(maxf(84.0, width), SLOT_HEIGHT)


func _slot_rect(bar: int, slot: int) -> Rect2:
	var panel := _panel_rect()
	var cell := _slot_size()
	return Rect2(
		Vector2(panel.position.x + 84.0 + float(slot) * (cell.x + SLOT_GAP),
			panel.position.y + 102.0 + float(bar) * (SLOT_HEIGHT + SLOT_GAP)),
		cell
	)


func _roster_rect(index: int) -> Rect2:
	var panel := _panel_rect()
	var cell := _slot_size()
	var column := index % SkillBar.SLOTS_PER_BAR
	var row := index / SkillBar.SLOTS_PER_BAR
	return Rect2(
		Vector2(panel.position.x + 84.0 + float(column) * (cell.x + SLOT_GAP),
			panel.position.y + 356.0 + float(row) * 26.0),
		Vector2(cell.x, 22.0)
	)


func _roster_top() -> float:
	return _panel_rect().position.y + 356.0


## Global slot index under `pos`, or -1.
func _slot_at(pos: Vector2) -> int:
	for bar in SkillBar.BAR_COUNT:
		for slot in SkillBar.SLOTS_PER_BAR:
			if _slot_rect(bar, slot).has_point(pos):
				return SkillBar.index_of(bar, slot)
	return -1


## Technique id of the unplaced roster row under `pos`, or "".
func _roster_at(pos: Vector2) -> String:
	if player == null:
		return ""
	var off_bar: Array = player.known_off_bar()
	for i in off_bar.size():
		if _roster_rect(i).has_point(pos):
			return String(off_bar[i])
	return ""


func _gui_input(event: InputEvent) -> void:
	if not visible or player == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_disarm()
			if _held_click:
				_place_held(event.position)
			else:
				_press_pos = event.position
				_begin_drag(event.position)
		else:
			if _held_click:
				pass  # placement happens on the next press, not this release
			elif not _drag.is_empty() and int(_drag.get("from", -1)) == -1 \
					and event.position.distance_to(_press_pos) < 6.0 \
					and _roster_at(event.position) == String(_drag.get("tech", "")):
				# A click on a roster art picks it up instead of dragging.
				_held_click = true
				queue_redraw()
			else:
				_finish_drag(event.position)
		accept_event()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if _held_click:
			_drag = {}
			_held_click = false
			_disarm()
			queue_redraw()
			accept_event()
			return
		var slot := _slot_at(event.position)
		if slot >= 0:
			var slotted := player.bar_slot(slot)
			if slotted != "" and player.can_evolve(slotted):
				_arm_or_evolve("slot:%d" % slot, slotted)
				accept_event()
				return
			_disarm()
			if player.clear_slot(slot):
				queue_redraw()
			accept_event()
			return
		var roster := _roster_at(event.position)
		if roster != "" and player.can_evolve(roster):
			_arm_or_evolve("roster:" + roster, roster)
			accept_event()
			return
		_disarm()
	if event is InputEventMouseButton and event.pressed \
			and (event.button_index == MOUSE_BUTTON_WHEEL_DOWN or event.button_index == MOUSE_BUTTON_WHEEL_UP):
		# Scrolling a slot walks the unplaced arts into it, one per notch.
		var slot := _slot_at(event.position)
		if slot >= 0:
			var off_bar: Array = player.known_off_bar()
			if not off_bar.is_empty():
				var pick := String(off_bar[0]) if event.button_index == MOUSE_BUTTON_WHEEL_DOWN \
					else String(off_bar[off_bar.size() - 1])
				_disarm()
				player.assign_slot(slot, pick)
				queue_redraw()
		accept_event()
		return
	if event is InputEventMouseMotion:
		if not _drag.is_empty():
			queue_redraw()
		else:
			var cell := _cell_at(event.position)
			if cell != _hover:
				_hover = cell
				queue_redraw()


## The keyboard cursor (Directive Part 17: no menu interaction may
## require a mouse). Arrows walk the one cell space — slots, then the
## roster; ENTER picks an art up and puts it down again, exactly the
## mouse's click-to-carry; DELETE clears the cursor's slot; R steps the
## evolve arm on the cursor's art. Close stays with the host (B / E).
func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or player == null or not event.is_pressed() or event.is_echo():
		return
	var key_event := event as InputEventKey
	if key_event == null:
		return
	var count := _cell_count()
	if count <= 0:
		return
	var handled := true
	match key_event.keycode:
		KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
			_disarm()
			if _cursor < 0:
				_cursor = 0
			var delta := 0
			match key_event.keycode:
				KEY_LEFT:
					delta = -1
				KEY_RIGHT:
					delta = 1
				KEY_UP:
					delta = -SkillBar.SLOTS_PER_BAR
				KEY_DOWN:
					delta = SkillBar.SLOTS_PER_BAR
			_cursor = clampi(_cursor + delta, 0, count - 1)
		KEY_ENTER, KEY_KP_ENTER:
			_cursor_accept()
		KEY_DELETE, KEY_BACKSPACE:
			_disarm()
			if _cursor >= 0 and _cursor < SkillBar.BAR_COUNT * SkillBar.SLOTS_PER_BAR \
					and _carry == "":
				player.clear_slot(_cursor)
		KEY_R:
			if _cursor >= 0:
				var tech_id := _cell_tech(_cursor)
				if tech_id != "" and player.can_evolve(tech_id):
					var target := "slot:%d" % _cursor if _cursor < SkillBar.BAR_COUNT * SkillBar.SLOTS_PER_BAR \
						else "roster:" + tech_id
					_arm_or_evolve(target, tech_id)
		_:
			handled = false
	if handled:
		accept_event()
		get_viewport().set_input_as_handled()
		queue_redraw()


## ENTER on the cursor: with an art carried, put it down (a slot takes
## it, the roster takes it off the bar); with empty hands, pick the
## cell's art up — or select an empty slot, as a click does.
func _cursor_accept() -> void:
	_disarm()
	if _cursor < 0:
		return
	var slots := SkillBar.BAR_COUNT * SkillBar.SLOTS_PER_BAR
	if _carry != "":
		if _cursor < slots:
			if _carry_from >= 0 and _carry_from != _cursor:
				player.move_slot(_carry_from, _cursor)
			elif _carry_from < 0:
				player.assign_slot(_cursor, _carry)
			elif player.select_slot(_cursor):
				player.set_active_bar(SkillBar.bar_of(_cursor))
		elif _carry_from >= 0:
			player.clear_slot(_carry_from)
		_carry = ""
		_carry_from = -2
		return
	var tech_id := _cell_tech(_cursor)
	if tech_id != "":
		_carry = tech_id
		_carry_from = _cursor if _cursor < slots else -1
	elif _cursor < slots and player.select_slot(_cursor):
		player.set_active_bar(SkillBar.bar_of(_cursor))


## Put down an art that a click picked up: onto a slot, or nowhere (the
## click missed every slot and the hand simply empties).
func _place_held(pos: Vector2) -> void:
	var target := _slot_at(pos)
	var from := int(_drag.get("from", -1))
	var tech_id := String(_drag.get("tech", ""))
	if target >= 0:
		if from >= 0 and from != target:
			player.move_slot(from, target)
		elif from >= 0:
			if player.select_slot(target):
				player.set_active_bar(SkillBar.bar_of(target))
		else:
			player.assign_slot(target, tech_id)
	_drag = {}
	_held_click = false
	queue_redraw()


func _begin_drag(pos: Vector2) -> void:
	var slot := _slot_at(pos)
	if slot >= 0 and player.bar_slot(slot) != "":
		_drag = {"tech": player.bar_slot(slot), "from": slot}
		return
	var roster := _roster_at(pos)
	if roster != "":
		_drag = {"tech": roster, "from": -1}
		return
	_drag = {}


func _finish_drag(pos: Vector2) -> void:
	if _drag.is_empty():
		var clicked := _slot_at(pos)
		if clicked >= 0 and player.select_slot(clicked):
			player.set_active_bar(SkillBar.bar_of(clicked))
			queue_redraw()
		return
	var target := _slot_at(pos)
	var from := int(_drag.get("from", -1))
	var tech_id := String(_drag.get("tech", ""))
	if target >= 0:
		if from >= 0 and from != target:
			player.move_slot(from, target)
		elif from >= 0:
			if player.select_slot(target):
				player.set_active_bar(SkillBar.bar_of(target))
		else:
			player.assign_slot(target, tech_id)
	elif from >= 0:
		# Dropped outside the grid: taken off the bar, still known.
		player.clear_slot(from)
	_drag = {}
	queue_redraw()


## The tooltip plaque for one art (Milestone 4): name, kind, school and
## rank, then the numbers a cast would actually use — the cost and
## cooldown from the player's own helpers, damage from the effective
## art — then its affixes and where it evolves. Nothing here recomputes
## a number the cast computes differently.
func _draw_tooltip(cell: int, tech_id: String) -> void:
	var tech: Dictionary = DB.technique(tech_id)
	var lines: Array = []
	lines.append("%s — %s · %s · rank %d" % [
		String(tech.get("name", "?")),
		TechniqueCombat.kind_label(TechniqueCombat.kind_of(tech)),
		String(tech.get("school", "?")).capitalize(),
		int(tech.get("rank", 1))])
	lines.append("%s · Qi %d · cooldown %.1fs · damage %d" % [
		player.mastery_label(tech_id),
		int(round(player.cast_cost(tech_id))),
		player.technique_cooldown(tech_id),
		int(round(float(player.effective_technique(tech_id).get("base_damage", 0))))])
	var affix_names: Array = player.technique_affix_names(tech_id)
	if not affix_names.is_empty():
		lines.append(" · ".join(affix_names))
	var next_id := String(tech.get("evolves_to", ""))
	if next_id != "":
		lines.append("Evolves to %s%s" % [
			String(DB.technique(next_id).get("name", next_id)),
			" — ready" if player.can_evolve(tech_id) else ""])
	var w := 0.0
	for line in lines:
		w = maxf(w, _text_width(String(line), 11))
	w += 18.0
	var h := float(lines.size()) * 15.0 + 10.0
	var cell_rect := _cell_rect(cell)
	var panel := _panel_rect()
	var pos := Vector2(
		clampf(cell_rect.position.x, panel.position.x + 6.0, panel.end.x - w - 6.0),
		cell_rect.end.y + 6.0)
	if pos.y + h > panel.end.y - 6.0:
		pos.y = cell_rect.position.y - h - 6.0
	UiFrame.plaque(self, Rect2(pos, Vector2(w, h)), Color("#0d1b21", 0.96), UiFrame.BRONZE_DIM)
	for i in lines.size():
		_text(pos + Vector2(9.0, 16.0 + float(i) * 15.0), String(lines[i]),
			11, INK if i == 0 else MUTED)


func _draw() -> void:
	if player == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#05080a", 0.72))
	var panel := _panel_rect()
	UiFrame.panel(self, panel, PANEL)

	var x := panel.position.x + 24.0
	var y := panel.position.y + 30.0
	_text(Vector2(x, y), "SKILL BARS", 20, INK)
	_text(Vector2(x + 150.0, y), "drag, or click an art then a slot · scroll a slot to swap its art · right-click clears · arrows + ENTER arrange", 12, MUTED)
	if _evolve_arm != "":
		_text(Vector2(x, y + 22.0),
			"EVOLUTION IS PERMANENT — the art is replaced and opens at Adept. Right-click it again to confirm; anything else cancels.",
			11, UiTheme.WARNING)

	for bar in SkillBar.BAR_COUNT:
		var row := _slot_rect(bar, 0)
		var label_color := ACCENT if bar == player.active_bar else MUTED
		_text(Vector2(x, row.position.y + 18.0), SkillBar.bar_label(bar), 16, label_color)
		_text(Vector2(x, row.position.y + 34.0), "%d/%d" % [SkillBar.bar_filled(player.bars, bar), SkillBar.SLOTS_PER_BAR], 10, MUTED)
		if bar == player.active_bar:
			var first := row.position
			var last := _slot_rect(bar, SkillBar.SLOTS_PER_BAR - 1)
			draw_rect(Rect2(first + Vector2(-6.0, -4.0),
				Vector2(last.end.x - first.x + 12.0, SLOT_HEIGHT + 8.0)), Color(ACCENT, 0.07))

		for slot in SkillBar.SLOTS_PER_BAR:
			var rect := _slot_rect(bar, slot)
			var index := SkillBar.index_of(bar, slot)
			var tech_id := player.bar_slot(index)
			var selected := tech_id != "" and tech_id == String(player.current_technique().get("id", ""))
			var armed := _evolve_arm == "slot:%d" % index
			draw_rect(rect, SLOT_ACTIVE if selected else (SLOT_BG if tech_id != "" else SLOT_EMPTY))
			if armed:
				draw_rect(rect, UiTheme.WARNING, false, 2.0)
			else:
				draw_rect(rect, Color("#7fd3e0") if selected else UiFrame.BRONZE_DIM, false, 2.0 if selected else 1.0)
			_text(rect.position + Vector2(8.0, 15.0), "%d" % (slot + 1), 10, MUTED)
			if tech_id == "":
				_text(rect.position + Vector2(26.0, 16.0), "empty", 11, Color("#42515a"))
				continue
			var tech: Dictionary = DB.technique(tech_id)
			_text(rect.position + Vector2(26.0, 16.0), _fit(String(tech.get("name", "?")), 11, rect.size.x - 34.0), 11, INK)
			if armed:
				_text(rect.position + Vector2(8.0, 32.0), "RIGHT-CLICK AGAIN TO EVOLVE", 9, UiTheme.WARNING)
			elif player.can_evolve(tech_id):
				_text(rect.position + Vector2(8.0, 32.0), "PERFECTED — RIGHT-CLICK EVOLVES", 9, ACCENT)
			else:
				_text(rect.position + Vector2(8.0, 32.0), player.mastery_label(tech_id), 9, MUTED)
			var kind := TechniqueCombat.kind_label(TechniqueCombat.kind_of(tech))
			var affix_names: Array = player.technique_affix_names(tech_id)
			if not affix_names.is_empty():
				kind = "%s · %s" % [kind, " · ".join(affix_names)]
			_text(rect.position + Vector2(8.0, 46.0), kind, 9, Color("#7fa8b8"))
			var left := player.slot_cooldown_left(index)
			if left > 0.0:
				var ratio := player.slot_cooldown_ratio(index)
				draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * ratio)), COOL)
				_text(rect.position + Vector2(rect.size.x - 36.0, 46.0), SkillBar.cooldown_text(left), 10, COOL_INK)

	var off_bar: Array = player.known_off_bar()
	_text(Vector2(x, _roster_top() - 14.0), "KNOWN, NOT ON A BAR — drag into a slot", 12, MUTED)
	if off_bar.is_empty():
		_text(Vector2(x, _roster_top() + 12.0), "Every known art has a slot.", 11, Color("#5d6d76"))
	for i in off_bar.size():
		var rect := _roster_rect(i)
		UiFrame.card(self, rect, Color("#101a1f", 0.9), Color("#243038"))
		if _evolve_arm == "roster:" + String(off_bar[i]):
			draw_rect(rect, UiTheme.WARNING, false, 1.5)
		var tech: Dictionary = DB.technique(String(off_bar[i]))
		_text(rect.position + Vector2(8.0, 15.0), _fit(String(tech.get("name", "?")), 10, rect.size.x - 14.0), 10, Color("#cfdae0"))

	_text(Vector2(x, panel.end.y - 18.0),
		"B / E close · arrows move · ENTER picks up / puts down · DELETE clears · R arms evolution · right-click clears a slot; a Perfected art asks twice",
		11, Color("#6b7b84"))

	# The keyboard cursor, and the art it carries.
	if _cursor >= 0 and _cursor < _cell_count():
		var crect := _cell_rect(_cursor)
		draw_rect(crect.grow(2.0), ACCENT, false, 2.0)
		if _carry != "":
			_text(crect.position + Vector2(0.0, -6.0),
				"carrying %s" % String(DB.technique(_carry).get("name", "?")), 10, ACCENT)

	# The tooltip plaque: the full line for the art under the keyboard
	# cursor or the mouse, priced by the cast's own helpers.
	var tip_cell := _cursor if _cursor >= 0 else _hover
	if _drag.is_empty() and tip_cell >= 0:
		var tip_tech := _cell_tech(tip_cell)
		if tip_tech != "":
			_draw_tooltip(tip_cell, tip_tech)

	if not _drag.is_empty():
		var ghost := String(DB.technique(String(_drag.get("tech", ""))).get("name", "?"))
		var at := get_local_mouse_position() + Vector2(14.0, -8.0)
		var width := _text_width(ghost, 12) + 18.0
		UiFrame.plaque(self, Rect2(at - Vector2(6.0, 14.0), Vector2(width, 22.0)), Color("#0d1b21", 0.95), ACCENT)
		_text(at, ghost, 12, INK)

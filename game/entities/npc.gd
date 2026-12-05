class_name Npc
extends CharacterBody2D
## A simulated cultivator with a daily schedule.
##
## Schedules are data (res://data/npcs.json). Each entry maps an in-game hour
## range to a settlement location and an activity. The NPC actually walks there,
## so a town at 06:00 looks different from the same town at 20:00.

const RADIUS := 11.0
const ROLE_COLORS := {
	"Sect Master": "#d8c070",
	"Elder": "#c09ad8",
	"Inner Disciple": "#8fc0e0",
	"Outer Disciple": "#8fa0a8",
	"Merchant": "#d0a070",
	"Guard": "#b07070",
	"Sword Instructor": "#b8a0d8",
	"Farmer": "#9fb070",
}

var npc_id := ""
var display_name := ""
var role := ""
var sect_id := ""
var realm := 1
var root_tier := 3
## The weekday routine and, when the calendar says Restday, the routine that
## replaces it. Both come straight from `data/npcs.json`.
var schedule: Array = []
var rest_schedule: Array = []
var settlement: Settlement
var speed := 54.0
## Route through the plaza, so a body walks the paths instead of through walls.
var route: Array = []
var _route_index := 0
## The rest of the record. Generation lives in NpcDb; this node only carries the
## answer, so a sheet can be rebuilt from a seed and compared without the body.
var archetype_id := ""
var attrs := Attributes.new()
var root_id := ""
var physique_id := Physiques.DEFAULT_ID
var technique_ids: Array = []
var method_id := ""
var last_promotion_rank := ""
var last_promotion_day := -1
var physique_stage := 0
var dao_id := ""
var dao_points := 0.0
var gear: Dictionary = {}
var goals: Array = []
var base_disposition := 0

var current_activity := "idle"
## A routine the schedule cannot say (W13): a traveller's
## road, set by the hand that moves them. activity_line
## speaks it before the schedule's own entry.
var routine_note := ""
var current_location := ""
var target := Vector2.ZERO
var animator := Animator.new()
var _sprite: ActorSprite = null

## The archetype's brain, from `NpcAi.profile`. A reaction is live state and is
## never saved: a threat does not survive a load, so neither does the alarm.
var ai: Dictionary = {}
## The cultivation record `NpcProgress` derives for this person on the current
## day. Derived, never saved: a day and a seed already decide it.
var progress: Dictionary = {}
## `routine`, `confront`, `flee` or `shelter`.
var reaction := "routine"
## Seconds of alarm left. The reaction lasts exactly as long as this does.
var alarm_left := 0.0
var threat_position := Vector2.ZERO
var threat_distance := 0.0

## A held post (W18b): a hand outside the schedule — the onboarding
## path — asks this body to stand somewhere and wait. Live state
## only, like a reaction: a hold is never saved, and a body rebuilt
## on load is held again only if the hand asks again. While held,
## the post outranks the routine and any alarm in goal_position(),
## the hour tick is consumed without re-destinationing, and the
## body stands at the post instead of idle-wandering around it.
var held := false
var hold_post := Vector2.ZERO

## Party state. A companion is live only: the roster is saved as ids, and the
## body rebuilds its own fight from its generated sheet when it joins.
var in_party := false
var hp := 0.0
var hp_max := 0.0
var party_stats: StatBlock = null
var _party_cooldown := 0.0
var _party_swing := 0.0
var _party_flash := 0.0
## Afflictions a companion carries, in the same shape the player and
## every foe carry them — a blow's payload lands here too.
var statuses: Array = []
var _wander_counter := 0
var _party_facing := Vector2.DOWN
var _party_target: Node2D = null
## Every blow gets its own evade roll, so a body cannot be permanently unhittable
## because one seeded roll happened to fall under its evasion.
var _party_evade_counter := 0

## Off-screen simulation. A sleeping NPC costs nothing per frame and snaps to its
## schedule when the player returns: absence is free, but not amnesia.
var simulated := true

var _idle_timer := 0.0
var _wander := Vector2.ZERO
var _last_hour := -1
var _last_weekday := -1

## Name-label de-overlap (W17, strengthened W17b, completed
## W17c): labels stack upward from the lowest body in a
## cluster, one line per neighbour below. The W17 window (110
## across, 30 drop, 13px lines) separated the edges of a crowd
## but not its centre, so the window and the line grew; and
## every label now sits on a semi-transparent dark backing
## with a dark outline (LABEL_BACKING / LABEL_OUTLINE), so
## pale text stays legible over sprites, fence rails and
## ground even where labels sit close.
##
## W17c closed the two causes the W17b screenshot still
## showed. (1) Sprites painted over labels drawn in `Npc._draw`
## — the label now lives in an `NpcLabel` overlay child at
## z_index 100, above every body. (2) Lift is vertical-only,
## so side-by-side labels at one height ran together with no
## gap; `label_offset` adds a horizontal stagger, ranked
## across the cluster, for neighbours closer than the label's
## own estimated width (LABEL_CHAR_PX per character — the
## real label text runs wider than the old 130px window).
const LABEL_LINE := 16.0
const LABEL_CLUSTER_X := 130.0
const LABEL_CLUSTER_DROP := 44.0
const LABEL_BACKING := Color(0.04, 0.06, 0.07, 0.5)
const LABEL_OUTLINE := 4
const LABEL_STAGGER_X := 26.0
const LABEL_CHAR_PX := 5.2
## W17d: the heuristic above still lost one name per dense
## cluster to label-on-label occlusion — a 26px stagger and a
## per-neighbour lift cannot promise that two ~110px boxes
## never share ground. `label_layout` replaces it at runtime
## with true collision resolution over real measured widths:
## LABEL_GAP is the clearance every solved pair keeps on at
## least one axis, and LABEL_MARGIN is the per-side inflation
## placement respects, so the clearance survives a ±6px
## shuffle inside the 0.25s recompute lag. LABEL_WIDTH_SAFETY
## widens the per-character estimate on the one path where no
## font can be measured.
const LABEL_GAP := 2.0
const LABEL_MARGIN := 6.0
const LABEL_WIDTH_SAFETY := 1.3

var _label_offset := Vector2.ZERO
var _label_timer := 0.0
var _label: NpcLabel = null


## Where this body's name label shifts so it does not sit on a
## neighbour's: up one line for every other body whose label
## would collide vertically — within a label's width across,
## within a short drop below, and below-or-level in (y, x)
## order, so exactly one of two level neighbours keeps the
## base line — and sideways by rank among the neighbours close
## enough across for the texts themselves to touch, so a
## side-by-side pair fans apart instead of running together.
## Pure: positions and the label's estimated width in, an
## offset out. Nothing is ever hidden — the nearest label, and
## every other, stays drawn, just on its own line and column.
static func label_offset(self_pos: Vector2, others: Array, self_width: float = 92.0) -> Vector2:
	var below := 0
	var peers := 0
	var rank := 0
	for other_value in others:
		var other: Vector2 = other_value
		var dx: float = other.x - self_pos.x
		var drop: float = other.y - self_pos.y
		if absf(dx) < LABEL_CLUSTER_X and drop >= -2.0 and drop <= LABEL_CLUSTER_DROP:
			if drop > 2.0 or dx > 0.0:
				below += 1
		if absf(dx) < self_width and drop >= -LABEL_LINE and drop <= LABEL_CLUSTER_DROP:
			peers += 1
			if dx < 0.0 or (dx == 0.0 and other.y < self_pos.y):
				rank += 1
	var stagger := 0.0
	if peers > 0:
		stagger = (float(rank) - float(peers) * 0.5) * LABEL_STAGGER_X
	return Vector2(stagger, -float(below) * LABEL_LINE)


## The vertical half of `label_offset`, kept for the W17/W17b
## checks: how far the label lifts, as a positive distance.
static func label_lift(self_pos: Vector2, others: Array) -> float:
	return -label_offset(self_pos, others).y


## The width of the box a label actually paints: the text
## measured with the very font `NpcLabel` draws it in, plus
## the backing plate's 4px of padding. The solver below works
## in these widths, not estimates — the estimate (widened by
## LABEL_WIDTH_SAFETY) is only the fallback for a context
## where no font can be measured.
static func label_width_for(text: String) -> float:
	var font := ThemeDB.fallback_font
	if font != null:
		var measured := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, NpcLabel.FONT_SIZE).x
		if measured > 0.0:
			return measured + 4.0
	return float(text.length()) * LABEL_CHAR_PX * LABEL_WIDTH_SAFETY


## Two label boxes collide unless they clear each other by at
## least LABEL_GAP on at least one axis. The boxes handed in
## here are already inflated by LABEL_MARGIN per side (see
## `label_layout`), so a "clear" verdict on inflated boxes is
## a LABEL_GAP clearance on the real boxes even after both
## bodies have shuffled LABEL_MARGIN toward each other.
static func _label_boxes_collide(a: Rect2, b: Rect2) -> bool:
	var apart_x := a.position.x >= b.position.x + b.size.x + LABEL_GAP \
		or b.position.x >= a.position.x + a.size.x + LABEL_GAP
	var apart_y := a.position.y >= b.position.y + b.size.y + LABEL_GAP \
		or b.position.y >= a.position.y + a.size.y + LABEL_GAP
	return not (apart_x or apart_y)


## True collision resolution for a cluster of labels (W17d).
## `entries` is an Array of {key, pos, width} dictionaries —
## one per body, key a stable identity (the npc id) — and the
## return is an offset per entry, parallel to the input. A
## label's box is centred on `pos + offset`, sized
## `width x LABEL_LINE`.
##
## Entries are placed greedily in a deterministic order —
## lowest body first (it keeps the base line), then by x,
## then by key — so the assignment does not depend on the
## order entries arrive in, and every member of a cluster
## that runs the solver over the same neighbour set computes
## the same placement and picks out its own. Each label takes
## the first candidate that collides with nothing already
## placed: the lowest line first, then the smallest sideways
## shift on that line, lines stepping up by
## LABEL_LINE + LABEL_GAP + 2 * LABEL_MARGIN so stacked
## labels clear each other with the shuffle margin intact.
## Nothing is hidden: however dense the cluster, a clear
## line exists above it, and the search always ends there.
static func label_layout(entries: Array) -> Array:
	var offsets: Array = []
	offsets.resize(entries.size())
	for i in entries.size():
		offsets[i] = Vector2.ZERO
	if entries.size() < 2:
		return offsets
	var order: Array = []
	for i in entries.size():
		order.append(i)
	order.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ea: Dictionary = entries[int(a)]
		var eb: Dictionary = entries[int(b)]
		var pa: Vector2 = ea["pos"]
		var pb: Vector2 = eb["pos"]
		if pa.y != pb.y:
			return pa.y > pb.y
		if pa.x != pb.x:
			return pa.x < pb.x
		return String(ea.get("key", "")) < String(eb.get("key", "")))
	var step := LABEL_LINE + LABEL_GAP + LABEL_MARGIN * 2.0
	var placed: Array = []
	for idx_value in order:
		var idx: int = idx_value
		var entry: Dictionary = entries[idx]
		var pos: Vector2 = entry["pos"]
		var width := float(entry["width"])
		var grow := Vector2(width * 0.5 + LABEL_MARGIN, LABEL_LINE * 0.5 + LABEL_MARGIN)
		var box_size := Vector2(width + LABEL_MARGIN * 2.0, LABEL_LINE + LABEL_MARGIN * 2.0)
		var chosen := Vector2(0.0, -step * float(placed.size() + 16))
		var found := false
		var level := 0
		while not found and level <= 64:
			var shifts: Array = [0.0]
			var s := 1
			while s <= 6:
				shifts.append(float(s) * LABEL_STAGGER_X)
				shifts.append(-float(s) * LABEL_STAGGER_X)
				s += 1
			for shift_value in shifts:
				var cand := Vector2(float(shift_value), -float(level) * step)
				var box := Rect2(pos + cand - grow, box_size)
				var hit := false
				for placed_value in placed:
					if _label_boxes_collide(box, placed_value):
						hit = true
						break
				if not hit:
					chosen = cand
					placed.append(box)
					found = true
					break
			level += 1
		if not found:
			placed.append(Rect2(pos + chosen - grow, box_size))
		offsets[idx] = chosen
	return offsets


func setup(id_value: String, name_value: String, role_value: String, sect_value: String,
		realm_value: int, schedule_entries: Array, home: Settlement,
		sheet: Dictionary = {}) -> void:
	npc_id = id_value
	display_name = name_value
	role = role_value
	sect_id = sect_value
	realm = realm_value
	schedule = schedule_entries
	settlement = home
	speed = 48.0 + float(realm) * 4.0
	apply_sheet(sheet)
	add_to_group("npc")


## Copies a generated record onto the body. No rule lives here: NpcDb decided
## the person, and the node only reads what it was handed.
func apply_sheet(sheet: Dictionary) -> void:
	if sheet.is_empty():
		return
	archetype_id = String(sheet.get("archetype_id", archetype_id))
	realm = int(sheet.get("realm", realm))
	attrs.from_dict(sheet.get("attrs", {}))
	root_id = String(sheet.get("root_id", ""))
	root_tier = int(sheet.get("root_tier", root_tier))
	physique_id = String(sheet.get("physique_id", Physiques.DEFAULT_ID))
	var learned: Variant = sheet.get("techniques", [])
	technique_ids = (learned as Array).duplicate() if typeof(learned) == TYPE_ARRAY else []
	method_id = String(sheet.get("method_id", method_id))
	var worn: Variant = sheet.get("gear", {})
	gear = (worn as Dictionary).duplicate(true) if typeof(worn) == TYPE_DICTIONARY else {}
	var pursued: Variant = sheet.get("goals", [])
	goals = (pursued as Array).duplicate() if typeof(pursued) == TYPE_ARRAY else []
	base_disposition = int(sheet.get("disposition", 0))
	# What the player has given and taught outlives the generated
	# sheet: gifts overlay the rolled gear, taught arts join the
	# learned ones. A realm change regenerates the sheet, and the
	# overlay is reapplied with it.
	var gifts: Variant = Game.companion_gear.get(npc_id, {})
	if typeof(gifts) == TYPE_DICTIONARY:
		for slot in (gifts as Dictionary).keys():
			gear[String(slot)] = ((gifts as Dictionary)[slot] as Dictionary).duplicate(true)
	var taught: Variant = Game.companion_arts.get(npc_id, [])
	if typeof(taught) == TYPE_ARRAY:
		for art in (taught as Array):
			if not technique_ids.has(art):
				technique_ids.append(art)


## How the player has shifted this person's opinion, capped by the memory rule.
func regard() -> int:
	return int(NpcDb.memory_entry(Game.npc_memory, npc_id).get("regard", 0))


## The faction this body's archetype belongs to, or "" for an unaligned trade.
func faction_id() -> String:
	return Factions.for_archetype(archetype_id)


## What the faction thinks of the player right now, notoriety included.
func faction_standing() -> int:
	return Factions.effective_standing(faction_id(), Game.faction_standing, Game.notoriety)


## "Azure Cloud Sect — Trusted (+27)" — the dossier's faction line.
func faction_line() -> String:
	return Factions.describe(faction_id(), Game.faction_standing, Game.notoriety)


## The seat this body holds in its sect, or "" for an unaligned trade.
func rank_id() -> String:
	return Hierarchy.earned_rank(npc_id, archetype_id, progress)


## "Station: Elder · authority 65" — what the dossier says about their place
## in the hall, which is not the same question as their cultivation.
func rank_line() -> String:
	return Hierarchy.station_line_earned(npc_id, archetype_id, progress)


## Base temperament, what the player earned in person, and what the body's
## faction thinks of the player: one reading, so a guard cannot be warm to a
## wanted name without the faction line saying so.
func standing() -> int:
	return base_disposition + regard() + Factions.disposition_bonus(
		faction_id(), Game.faction_standing, Game.notoriety)


func standing_label() -> String:
	return NpcDb.standing_label(standing())


## What this body feels about the player, read through the relationship bands.
## Directional on purpose: it says nothing about how the player feels back.
func bond_to_player() -> Dictionary:
	return Relationships.toward_player(base_disposition, regard())


func bond_label() -> String:
	return String(bond_to_player().get("label", "Stranger"))


## "Friend (+28)" — the dossier's one-line bond.
func bond_line() -> String:
	return Relationships.describe(int(bond_to_player().get("score", 0)))


## Re-derives this person's cultivation for the current day. A realm gained is
## not a label: the sheet is regenerated at the new realm, so attributes, arts
## and worn gear all rise with it, and a companion's build follows immediately.
func refresh_progress() -> Dictionary:
	if npc_id == "" or archetype_id == "":
		return progress
	var state := NpcProgress.state_for(archetype_id, npc_id, Clock.day, Game.world_seed)
	if state.is_empty():
		return progress
	var rank_before := Hierarchy.earned_rank(npc_id, archetype_id, progress)
	progress = state
	var rank_after := Hierarchy.earned_rank(npc_id, archetype_id, progress)
	if rank_after != "" and rank_after != rank_before and Hierarchy.level(rank_after) > Hierarchy.level(rank_before):
		last_promotion_rank = rank_after
		last_promotion_day = Clock.day
	physique_stage = clampi(int(state.get("physique_stage", 0)), 0,
		maxi(0, Physiques.stage_count(physique_id) - 1))
	dao_id = NpcProgress.dao_id(state)
	dao_points = float(state.get("dao_points", 0.0))
	var earned := clampi(int(state.get("realm", realm)), 1, maxi(1, Realms.count()))
	if earned != realm:
		realm = earned
		speed = 48.0 + float(realm) * 4.0
		var entry := NpcProgress.archetype(archetype_id)
		if not entry.is_empty():
			apply_sheet(NpcDb.sheet(entry, npc_id, realm, state))
			realm = earned
		if in_party:
			var ratio := hp / maxf(1.0, hp_max)
			build_party_stats()
			hp = clampf(hp_max * ratio, 1.0, hp_max)
	queue_redraw()
	return state


## "Cultivation: Foundation Establishment 3 · 62% to the next step" — the
## dossier's one line on where this person stands and how close the next rung is.
func progress_line() -> String:
	if progress.is_empty():
		return ""
	var stage := NpcProgress.stage_label(progress)
	if NpcProgress.at_peak(archetype_id, progress):
		return "Cultivation: %s · the peak of their path." % stage
	var line := "Cultivation: %s · %d%% to the next step" % [
		stage, NpcProgress.insight_percent(progress)]
	var road_stage := NpcProgress.dao_stage(progress)
	if road_stage > 0:
		line += " · %s — %s" % [Daos.name_of(NpcProgress.dao_id(progress)), Daos.stage_name(road_stage)]
	if int(progress.get("injured_until", 0)) >= Clock.day:
		line += " · recovering from a failed breakthrough"
	return line


## The dossier's line on the heart: who this person courts
## or is Dao-bonded to, from the town's own records.
func town_bond_line() -> String:
	var bond := TownRomance.partner_of(Game.town_bonds, npc_id)
	if bond.is_empty():
		return ""
	if String(bond.get("stage", "")) == "bonded":
		return "Dao-bonded to %s" % String(bond.get("partner_name", ""))
	return "Courting %s" % String(bond.get("partner_name", ""))


func root_name() -> String:
	return String(DB.by_id("root", root_id).get("name", "Unknown Root"))


func physique_name() -> String:
	return Physiques.name_of(physique_id)


func technique_names() -> Array[String]:
	var out: Array[String] = []
	for id in technique_ids:
		out.append(String(DB.technique(String(id)).get("name", String(id))))
	return out


## What this person has decided lately, in their own terms: the
## decision engine reads their goals, their archetype's fears,
## their simulated state and what the world knows of the player.
func decision_line() -> String:
	var entry := NpcProgress.archetype(archetype_id)
	if entry.is_empty():
		return ""
	var state := NpcProgress.state_for(archetype_id, npc_id, Clock.day, Game.world_seed)
	var decision := NpcDecisions.decision_for(goals, entry.get("fears", []), entry, state,
		npc_id, Clock.day, Game.world_seed, {"notoriety": Game.notoriety})
	return String(decision.get("note", ""))


func goal_labels() -> Array[String]:
	var out: Array[String] = []
	for id in goals:
		out.append(NpcDb.goal_label(String(id)))
	return out


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	if ai.is_empty():
		ai = NpcAi.profile({})
	if settlement != null:
		_set_destination("plaza")
	refresh_progress()


func _physics_process(delta: float) -> void:
	# A companion's physics is its own: follow, fight, and nothing about whether
	# the market is alarmed.
	if in_party:
		_party_process(delta)
		return
	_tick_reaction(delta)
	_update_activity()
	_advance_route()
	var goal := goal_position()
	var gap := NpcAi.hold_at(reaction, ai) if reacting() else 0.0
	var to_goal := goal - global_position
	if to_goal.length() > maxf(14.0, gap):
		velocity = to_goal.normalized() * speed
		_wander = Vector2.ZERO
	elif reacting():
		# A body holding a line stands still; it does not pace about a threat.
		velocity = Vector2.ZERO
	elif held:
		# A body at its held post stands still; it does not wander
		# off the spot it was asked to keep (W18b).
		velocity = Vector2.ZERO
	else:
		_idle_timer -= delta
		if _idle_timer <= 0.0:
			# Keyed like every other roll in the game, never the
			# engine-global dice: the same id wanders the same way.
			_wander_counter += 1
			var wander_rng := Rng.stream("npc_wander", hash(npc_id), _wander_counter)
			_idle_timer = wander_rng.randf_range(1.5, 4.0)
			_wander = Vector2(wander_rng.randf_range(-18.0, 18.0), wander_rng.randf_range(-18.0, 18.0))
		velocity = _wander
	move_and_slide()


## Presentation runs at render rate, not physics rate: the pose and
## stride follow the eye while the body's logic keeps the physics
## clock (the player has always presented this way). A companion's
## swing is the party path's own flag, read here as it was there.
func _process(delta: float) -> void:
	animator.update(delta, velocity.length() / maxf(1.0, speed), false,
		in_party and _party_swing > 0.0, false, false, false, false)
	_present_sprite()
	# The label offset is recomputed on a timer, not per frame:
	# crowds rearrange at walking pace, not render pace.
	_label_timer -= delta
	if _label_timer <= 0.0:
		_label_timer = 0.25
		var text := _label_text()
		_label_offset = _solved_label_offset(text)
		_update_label(text)
	queue_redraw()


## This body's offset out of the cluster solver (W17d): the
## cluster is every NPC within 150px, each entered with its
## id, its position and the real width of the label it is
## showing. The solver's order is deterministic, so cluster
## members who see the same neighbours agree on the whole
## assignment; this body takes the first entry, its own.
func _solved_label_offset(text: String) -> Vector2:
	var entries: Array = [{"key": npc_id, "pos": global_position,
		"width": label_width_for(text)}]
	for node in get_tree().get_nodes_in_group("npc"):
		if node == self or not (node is Npc):
			continue
		var other := node as Npc
		if global_position.distance_squared_to(other.global_position) < 22500.0:
			entries.append({"key": other.npc_id, "pos": other.global_position,
				"width": label_width_for(other._label_text())})
	var offsets := label_layout(entries)
	return offsets[0]


## The words the name label carries: name, activity, and the
## live qualifiers — gait, alarm, companionship.
func _label_text() -> String:
	var gait := "  ·  walking" if travelling() else ""
	var alarm := ""
	if reacting():
		alarm = "  ·  " + NpcAi.short_label(reaction)
	var ally := "  ·  with you" if in_party else ""
	var activity := "following" if in_party else current_activity
	return "%s  ·  %s%s%s%s" % [display_name, activity, gait, alarm, ally]


## Keeps the label overlay in step: shown only while the
## player is near, positioned at the de-overlap offset. The
## overlay draws above every body (see NpcLabel), so no
## neighbour's sprite can paint over the words.
func _update_label(text: String) -> void:
	var player: Node2D = Game.player as Node2D
	if player == null or global_position.distance_to(player.global_position) >= 300.0:
		if _label != null:
			_label.visible = false
		return
	if _label == null:
		_label = NpcLabel.new()
		add_child(_label)
	_label.visible = true
	# Centred on the body (W17d): the solver places a box
	# centred on the body plus the offset, so the drawn label
	# is centred the same way — its backing's midpoint lands
	# exactly where the solver put the box's midpoint.
	_label.position = Vector2(-(label_width_for(text) - 4.0) * 0.5, -RADIUS - 9.0) + _label_offset
	_label.set_text(text)


func _update_activity() -> void:
	if settlement == null:
		return
	var hour := int(Clock.hour)
	var weekday := Clock.weekday()
	if hour == _last_hour and weekday == _last_weekday:
		return
	_last_hour = hour
	_last_weekday = weekday
	if held:
		# The hour is noted, so the day does not pile up behind the
		# hold — but a held body is not re-destinationed (W18b). The
		# release walks it back into whatever hour it wakes to.
		return
	var entry := resolve_schedule(hour)
	if entry.is_empty():
		return
	current_activity = String(entry.get("activity", "idle"))
	_set_destination(String(entry.get("location", "plaza")))


## The archetype's temperament and standing orders, clamped by NpcAi.
func apply_ai(entry: Dictionary) -> void:
	ai = NpcAi.profile(entry)


## Whether an alarm is in force. A reaction whose clock has run out is over, even
## if the fields have not been cleared yet.
func reacting() -> bool:
	return reaction != "routine" and alarm_left > 0.0


## Raises or refreshes a reaction. The clock is always pushed forward while the
## danger lasts, so a sighting keeps the town alarmed instead of lapsing under
## it, but only a *new* order reports true: that is what lets the scene shout
## once instead of every frame.
func react(kind: String, at: Vector2, seconds: float, distance: float) -> bool:
	if kind == "" or kind == "routine":
		return false
	threat_position = at
	threat_distance = maxf(0.0, distance)
	var fresh := kind != reaction or alarm_left <= 0.0
	reaction = kind
	alarm_left = maxf(alarm_left, maxf(0.0, seconds))
	return fresh


## Ends a reaction and walks back into the routine from where the body stands. No
## teleport: a person who ran to the hall walks back out of it.
func stand_down() -> void:
	if reaction == "routine" and alarm_left <= 0.0:
		return
	reaction = "routine"
	alarm_left = 0.0
	threat_position = Vector2.ZERO
	threat_distance = 0.0
	_return_to_routine()


## Walk back into the routine from where the body stands: the
## schedule's current entry, reached on foot. Shared by the end of
## an alarm (stand_down) and the end of a hold (release_hold) — in
## both cases the body was somewhere its day did not plan, and in
## both cases it walks back. No teleport.
func _return_to_routine() -> void:
	var entry := resolve_schedule(int(Clock.hour))
	if entry.is_empty():
		return
	current_activity = String(entry.get("activity", "idle"))
	_set_destination(String(entry.get("location", "plaza")))


## Hold this body at a post (W18b): it walks there at its own speed
## and then stands, until release_hold. Idempotent per post.
func set_hold(post: Vector2) -> void:
	held = true
	hold_post = post


## Let the body go (W18b): the routine resumes from where it
## stands, the way stand_down resumes it after an alarm.
func release_hold() -> void:
	if not held:
		return
	held = false
	hold_post = Vector2.ZERO
	_return_to_routine()


func _tick_reaction(delta: float) -> void:
	if reaction == "routine":
		return
	alarm_left = maxf(0.0, alarm_left - delta)
	if alarm_left <= 0.0:
		stand_down()


## Where the body is actually walking: a held post while a hand
## holds it there, the reaction's target while alarmed, the
## routine's target otherwise.
func goal_position() -> Vector2:
	if held:
		return hold_post
	if not reacting() or settlement == null:
		return target
	var refuge := settlement.position_for(String(ai.get("refuge", "sect_hall")))
	return NpcAi.target_for(reaction, global_position, threat_position, refuge, ai)


## One line for the dossier while alarmed; empty in an ordinary hour.
func reaction_line() -> String:
	if not reacting():
		return ""
	return NpcAi.describe(reaction, threat_distance)


## What the body says instead of small talk while alarmed.
func warning_line() -> String:
	if not reacting():
		return ""
	return NpcAi.warning_line(reaction)


func nerve_label() -> String:
	return NpcAi.nerve_label(float(ai.get("nerve", 0.5)))


# ----------------------------------------------------------------- party ----


## Joins the player's roster. The build is the person's own: attributes, gear
## and realm go through the one stat pipeline, so a companion's blow is their
## real one rather than a scripted escort number.
func join_party() -> void:
	if in_party:
		return
	in_party = true
	add_to_group("party_member")
	build_party_stats()
	hp = hp_max
	reaction = "routine"
	alarm_left = 0.0
	threat_position = Vector2.ZERO
	threat_distance = 0.0
	_party_facing = Vector2.DOWN
	simulated = true
	set_physics_process(true)
	queue_redraw()


## Leaves the roster and walks back into whatever the schedule says now. No
## teleport: a dismissed companion walks home from where they stand.
func leave_party() -> void:
	if not in_party:
		return
	in_party = false
	remove_from_group("party_member")
	velocity = Vector2.ZERO
	_party_target = null
	_party_cooldown = 0.0
	_party_swing = 0.0
	var entry := resolve_schedule(int(Clock.hour))
	if not entry.is_empty():
		current_activity = String(entry.get("activity", "idle"))
		_set_destination(String(entry.get("location", "plaza")))
	queue_redraw()


## The body's own fight: the generated attributes and worn gear through the one
## stat pipeline. Rebuilt on joining, never saved.
func build_party_stats() -> void:
	party_stats = StatBlock.new(attrs)
	# A walked road seasons the body, as it does the player's:
	# the dao's stage mods join the one pipeline, through the
	# same flat-mods channel the player's rebuild uses.
	var dao_mods: Array = Daos.mods({dao_id: dao_points}, maxi(1, realm)) if dao_id != "" else []
	party_stats.rebuild(gear, [], maxi(1, realm), Realms.attr_mult(maxi(1, realm)),
		"", [], [], [], 0.0, dao_mods)
	var armor := party_stats.armor()
	hp_max = maxf(20.0, 40.0 + float(maxi(1, realm)) * 30.0 + float(party_stats.get_attr("str")) * 2.0 + armor * 0.5)


func party_damage() -> float:
	if party_stats == null:
		build_party_stats()
	var weapon := party_stats.weapon_damage()
	# The best art a companion knows seasons the blow - which is
	# what makes teaching one worth the afternoon.
	var art_bonus := 0.0
	for id in technique_ids:
		art_bonus = maxf(art_bonus, float(DB.technique(String(id)).get("base_damage", 0.0)))
	var raw := (weapon + 6.0 + float(maxi(1, realm)) * 2.0 + art_bonus * 0.25) * party_stats.physical_mult() * 0.55
	return maxf(3.0, raw)


func party_poise() -> float:
	return 8.0 + float(maxi(1, realm)) * 2.0


func party_penetration() -> float:
	return 0.0 if party_stats == null else party_stats.penetration_fraction()


func party_interval() -> float:
	if party_stats == null:
		return 1.0
	return clampf(1.15 / maxf(0.2, party_stats.attack_speed()), 0.5, 1.6)


## A companion follows the player in formation and fights what is close enough
## to matter. It does not run the town's routine and it does not sleep.
func _party_process(delta: float) -> void:
	if party_stats == null:
		build_party_stats()
	_party_cooldown = maxf(0.0, _party_cooldown - delta)
	_party_swing = maxf(0.0, _party_swing - delta)
	_party_flash = maxf(0.0, _party_flash - delta)
	_tick_statuses(delta)
	_party_target = _nearest_foe()
	var speed := maxf(24.0, party_stats.move_speed() * 0.92)
	var rooted := Game.party_stance == "hold"
	if _party_target != null:
		var to_target := _party_target.global_position - global_position
		if rooted and to_target.length() > Party.STRIKE_REACH:
			velocity = Vector2.ZERO
		elif to_target.length() > Party.STRIKE_REACH:
			velocity = to_target.normalized() * speed
			_party_facing = velocity.normalized()
		else:
			velocity = Vector2.ZERO
			if to_target.length_squared() > 0.0001:
				_party_facing = to_target.normalized()
			if _party_cooldown <= 0.0:
				_party_strike(_party_target)
	else:
		var player_node: Node2D = Game.player as Node2D
		if player_node == null or rooted:
			velocity = Vector2.ZERO
		else:
			var facing: Vector2 = player_node.global_position.direction_to(global_position)
			if player_node.has_method("facing_direction"):
				facing = player_node.facing_direction()
			var index := maxi(0, Party.index_of(Game.party_ids, npc_id))
			var goal := player_node.global_position + Party.follow_offset(index, facing)
			var to_goal := goal - global_position
			if to_goal.length() > 20.0:
				velocity = to_goal.normalized() * speed
				_party_facing = velocity.normalized()
			else:
				velocity = Vector2.ZERO
	move_and_slide()


func _nearest_foe() -> Node2D:
	if not is_inside_tree():
		return null
	var best: Node2D = null
	var best_dist := Party.ENGAGE_RANGE * (2.2 if Game.party_stance == "engage" else 1.0)
	for value in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(value):
			continue
		var body := value as Dummy
		if body == null or body.state == "dead":
			continue
		var dist := global_position.distance_to(body.global_position)
		if dist < best_dist:
			best_dist = dist
			best = body
	return best


func _party_strike(target: Node2D) -> void:
	if target == null or not is_instance_valid(target):
		return
	_party_cooldown = party_interval()
	_party_swing = 0.2
	var dir := global_position.direction_to(target.global_position)
	var final := Damage.resolve(party_damage(), 0.0, float(maxi(1, realm)))
	var dealt := float(target.take_hit(final, dir * Party.STRIKE_KNOCK, party_poise(),
		party_penetration(), {}))
	if dealt <= 0.0:
		return
	Bus.hit_landed.emit(target, dealt, false, "")
	var killed: bool = target.has_method("is_dead") and bool(target.is_dead())
	Game.hitstop.punch(dealt, false, dealt >= 20.0, killed)


## Companions take blows through the same rules as everyone else. Only a party
## member can be hit: a resident going about their day is not a target.
func take_hit(amount: float, _from: Vector2 = Vector2.ZERO, can_evade: bool = true,
		_poise_damage: float = 0.0, _knock_force: float = 0.0, _attacker: Node = null,
		status_payload: Dictionary = {}) -> float:
	if not in_party or hp <= 0.0:
		return 0.0
	if party_stats == null:
		build_party_stats()
	if can_evade:
		_party_evade_counter += 1
		var roll := float(Rng.roll_float("party_evade", hash(npc_id), _party_evade_counter))
		if party_stats.evades(roll):
			return 0.0
	var final := Damage.mitigate_armor(maxf(0.0, amount), party_stats.armor())
	hp = maxf(0.0, hp - final)
	_party_flash = 0.14
	if not status_payload.is_empty():
		statuses = Status.apply(statuses, status_payload)
	queue_redraw()
	if hp <= 0.0:
		_fall_out()
	return final


## The same door the player's heal walks through, so a party heal
## no longer pokes a companion's hp from outside.
func heal(amount: float) -> void:
	hp = minf(hp_max, hp + amount)


func _tick_statuses(delta: float) -> void:
	if statuses.is_empty():
		return
	var result := Status.advance(statuses, delta)
	statuses = result["active"]
	for hit in result["hits"]:
		if hp <= 0.0:
			break
		var amount := float(hit["amount"])
		if amount <= 0.0:
			continue
		hp = maxf(0.0, hp - amount)
		Bus.status_ticked.emit(self, String(hit["id"]), amount)
	if hp <= 0.0:
		_fall_out()


## Going down is a consequence, not a death: the companion leaves the roster,
## comes to at a fraction of health and walks back to the routine.
func _fall_out() -> void:
	Game.party_ids.erase(npc_id)
	leave_party()
	hp = maxf(1.0, hp_max * 0.4)
	Bus.toast.emit("%s is down and falls back to the %s." % [
		display_name, current_location.replace("_", " ")])


## A weekday routine, replaced whole on a Restday when data names one.
func active_schedule() -> Array:
	if Clock.is_rest_day() and not rest_schedule.is_empty():
		return rest_schedule
	return schedule


## Points the body at a location, routing through the plaza when the path graph
## says the two places are on different spokes.
func _set_destination(location: String) -> void:
	if settlement == null:
		current_location = location
		route = []
		target = Vector2.ZERO
		return
	var origin := current_location
	current_location = location
	route = settlement.route_from(origin, location)
	_route_index = 0
	if route.is_empty():
		route = [location]
	target = _point_for(0, location)


## A route point: street nodes are walked through at their
## centre, but the final point is the person's own anchor at
## the destination — nobody's day ends standing on the exact
## same pixel as everyone else with their job (W16).
func _point_for(route_index: int, final_location: String) -> Vector2:
	if route_index >= route.size() - 1:
		return settlement.anchor_for(final_location, npc_id)
	return settlement.position_for(String(route[route_index]))


func _advance_route() -> void:
	if settlement == null or _route_index >= route.size() - 1:
		return
	if global_position.distance_to(target) > 14.0:
		return
	_route_index += 1
	target = _point_for(_route_index, current_location)


func sleep() -> void:
	if not simulated:
		return
	simulated = false
	# Distance ends a reaction: a body that leaves the simulation is not still
	# staring at a threat nobody is rendering.
	reaction = "routine"
	alarm_left = 0.0
	threat_position = Vector2.ZERO
	threat_distance = 0.0
	velocity = Vector2.ZERO
	set_physics_process(false)


func wake() -> void:
	if simulated:
		return
	simulated = true
	set_physics_process(true)
	snap_to_schedule()


## Places an NPC where its schedule says it should be right now, the way it would
## have walked there had anyone been watching.
func snap_to_schedule() -> void:
	if settlement == null:
		return
	var entry := resolve_schedule(int(Clock.hour))
	if entry.is_empty():
		return
	current_location = String(entry.get("location", "plaza"))
	current_activity = String(entry.get("activity", "idle"))
	route = []
	# A held body snaps to its post, not to the schedule's anchor:
	# waking into the simulation must not break a hold (W18b).
	target = hold_post if held else settlement.anchor_for(current_location, npc_id)
	global_position = target
	_last_hour = int(Clock.hour)
	_last_weekday = Clock.weekday()


## Returns the schedule entry active now, handling ranges that wrap past
## midnight (21:00 -> 05:00 sleep) and day-filtered entries. The current day's
## routine decides whether the weekday or Restday table is read.
func resolve_schedule(hour: int) -> Dictionary:
	return Schedules.resolve(active_schedule(), hour, Clock.weekday())


func activity_entry() -> Dictionary:
	return resolve_schedule(int(Clock.hour))


## "Meditating at the shrine until 09:00" — the dossier's one-line routine.
func activity_line() -> String:
	if routine_note != "":
		return routine_note
	var entry := activity_entry()
	if entry.is_empty():
		return "No routine this hour."
	return Schedules.describe(current_activity, current_location, int(entry.get("to", 24)))


func is_awake() -> bool:
	return Schedules.awake(current_activity)


func teaches_here() -> bool:
	return Schedules.can_teach(current_location, current_activity)


## Whether the body still has ground to cover. Sleeping bodies are at their
## destination, so a sleeping NPC never reads as walking.
func travelling() -> bool:
	if in_party:
		return velocity.length() > 8.0
	return simulated and settlement != null and global_position.distance_to(goal_position()) > 24.0


## The Art Studio set for this person: role first (a merchant reads as
## a merchant whatever his archetype), then the archetype fallback.
func _npc_base() -> String:
	var root := "res://assets/art-studio/assets/"
	match role:
		"Sect Master", "Elder":
			return root + "characters/npcs/npc_elder"
		"Inner Disciple", "Sword Instructor":
			return root + "characters/npcs/npc_sword_cultivator"
		"Merchant":
			return root + "characters/npcs/npc_merchant"
		"Farmer":
			return root + "characters/npcs/npc_farmer"
		"Guard":
			return root + "enemies/humans/enemy_sentinel"
		"Outer Disciple":
			return root + "characters/player/player_founder"
	match archetype_id:
		"sect_master", "elder":
			return root + "characters/npcs/npc_elder"
		"inner_disciple":
			return root + "characters/npcs/npc_sword_cultivator"
		"guard":
			return root + "enemies/humans/enemy_sentinel"
		"outer_disciple":
			return root + "characters/player/player_founder"
	return ""


## Outer Disciples compose from the wardrobe (W23 pilot proof): a
## seeded appearance per person — same seed, same face, every visit —
## dressed in the Azure Cloud kit like the sect-raised player. Every
## other role keeps its authored set until the Stage 2 rollout.
func _is_outer_disciple() -> bool:
	return role == "Outer Disciple" or archetype_id == "outer_disciple"


func _present_sprite() -> void:
	if _sprite == null:
		_sprite = ActorSprite.new()
		add_child(_sprite)
		if _is_outer_disciple():
			var seed_text := npc_id if npc_id != "" else display_name
			_sprite.configure_layers(Wardrobe.layers_for(
				Wardrobe.seeded_appearance(seed_text.hash()), {},
				"origin.sect_orphan", DB))
		else:
			_sprite.configure(_npc_base())
	var hint := _party_facing
	if velocity.length() > 4.0:
		hint = velocity.normalized()
	_sprite.present(hint, animator, velocity.length() / maxf(1.0, speed))


func _draw() -> void:
	var color := Color(ROLE_COLORS.get(role, "#9aa0a6"))
	draw_circle(Vector2(0, 6), RADIUS * 0.9, Color(0, 0, 0, 0.3))
	var pose := Animator.pose(animator.state, animator.time, 0.0)
	draw_set_transform(pose["bob"], float(pose["lean"]), pose["squash"])
	if _sprite == null or not _sprite.is_active():
		draw_circle(Vector2.ZERO, RADIUS, color)
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 20, Color("#22282c"), 1.5)

	# Activity marker: a small ring whose colour reads at a glance.
	var activity_color := Color("#6a7a72")
	match current_activity:
		"meditate":
			activity_color = Color("#8fd3c7")
		"train":
			activity_color = Color("#e0a070")
		"shop", "sell":
			activity_color = Color("#d8c070")
		"patrol":
			activity_color = Color("#c07070")
		"sleep":
			activity_color = Color("#5b6d8c")
		"socialize":
			activity_color = Color("#c09ad8")
	draw_arc(Vector2.ZERO, RADIUS + 4.0, -PI * 0.5, -PI * 0.5 + TAU * 0.99, 18, activity_color, 1.5)
	# A companion wears a green ring, so a fight reads as "these two are mine".
	if in_party:
		draw_arc(Vector2.ZERO, RADIUS + 5.5, 0.0, TAU, 22, Color("#79d0a0"), 2.0)
		var ratio := clampf(hp / maxf(1.0, hp_max), 0.0, 1.0)
		draw_rect(Rect2(-20.0, -RADIUS - 17.0, 40.0, 3.0), Color("#12201a"))
		draw_rect(Rect2(-20.0, -RADIUS - 17.0, 40.0 * ratio, 3.0), Color("#79d0a0"))
	# A second, wider ring is the alarm: warm for a body holding ground, cold for
	# one leaving. It is drawn outside the routine ring so both stay readable.
	if reacting():
		var reaction_color := Color("#ff9a70") if reaction == "confront" else Color("#a8c8ff")
		draw_arc(Vector2.ZERO, RADIUS + 7.5, -PI * 0.5, -PI * 0.5 + TAU * 0.75, 18, reaction_color, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# The name label is not drawn here any more (W17c): it
	# lives in the NpcLabel overlay, above every sprite, so a
	# neighbour drawn later cannot paint over it. See
	# _update_label.

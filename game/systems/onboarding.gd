class_name Onboarding
extends RefCounted
## Onboarding: the first ten minutes (W18).
##
## A guided path for fresh characters only, taught on the game's own
## systems: walk to Elder Bai, speak with him, use a building's door,
## gather at the fields, land a first blow on a wild foe, and open
## the Cultivation screen. Each beat completes off the real action
## (the scene reports it); nothing here invents an objective, and
## nothing here touches balance.
##
## The state is a small Dictionary — {"step": int, "done": bool} —
## carried on Game and sanitised on load. A save that predates the
## field loads as DONE: an existing life is never tutored. Only
## Game.new_run() hands out a fresh state.
##
## This class is pure: the step table, the transitions, and the
## compass arithmetic the tracker prints. The scene owns the world
## (positions, hooks, toasts); the HUD owns the drawing.

## The beats, in teaching order. `target` names what the scene
## resolves into a world position for the tracker's hint:
## "elder" (the living body), a settlement location key, "enemy"
## (the nearest wild body), or "" (no target — the hint stands alone).
const STEPS: Array = [
	{"id": "move", "title": "Find Elder Bai",
		"objective": "Walk to Elder Bai of the Azure Cloud",
		"hint": "Follow the road into the market town. WASD or the arrow keys move; Shift runs.",
		"target": "elder"},
	{"id": "talk", "title": "Speak with Elder Bai",
		"objective": "Speak with Elder Bai",
		"hint": "Stand beside him and press E. He holds the Azure Cloud Invitation.",
		"target": "elder"},
	{"id": "shop", "title": "The market door",
		"objective": "Open the market building's door",
		"hint": "Buildings serve you at their doors. Press E at the market door to trade.",
		"target": "market"},
	{"id": "gather", "title": "The fields provide",
		"objective": "Gather spirit herbs at the fields",
		"hint": "Press E at the fields door. The fields give two herbs, once a day.",
		"target": "fields"},
	{"id": "train", "title": "A first blow",
		"objective": "Land one blow on a wild foe beyond the town",
		"hint": "Wild foes roam past the plaza. Left click strikes, the number keys loose techniques. Land one blow — then fall back if you must.",
		"target": "enemy"},
	{"id": "cultivate", "title": "Know yourself",
		"objective": "Open your Cultivation screen",
		"hint": "Press C for Cultivation, F5 for the Cultivator's Record. Your path is written there.",
		"target": ""},
]

## How close the body must come for the MOVE beat to land. Proximity
## is the nature of that one beat; every other beat completes off
## its real action.
const MOVE_RADIUS := 110.0

## The world in metres, for the tracker's distance clause (W18b).
## One tile is 32px, and a tile is a metre: a 64px sprite stands a
## ~2m cultivator, a 1024px chunk runs 32m across, and the capital's
## gate-to-hall street is a ~20m walk. W18 printed raw pixels as
## metres, so two bodies standing face to face (centres ~25–55px
## apart under their 64px frames) read "49m" — the number was a true
## pixel distance wearing a metre's clothes.
const PX_PER_METRE := 32.0


static func step_count() -> int:
	return STEPS.size()


static func steps() -> Array:
	return STEPS.duplicate(true)


static func step_at(index: int) -> Dictionary:
	if index < 0 or index >= STEPS.size():
		return {}
	var entry: Variant = STEPS[index]
	return (entry as Dictionary).duplicate(true)


## A brand-new life's state: beat one, nothing done.
static func fresh_state() -> Dictionary:
	return {"step": 0, "done": false}


## The state a save with no onboarding field earns: finished. An
## existing life predates the guided path and is never tutored.
static func legacy_state() -> Dictionary:
	return {"step": STEPS.size(), "done": true}


## Sanitise a stored value. `present` is whether the save carried
## the field at all: absent means a pre-W18 life, which loads done.
## A present but corrupt value is clamped into the table's range;
## a present non-dictionary is treated as absent (a corrupt carrier
## should not restart a veteran's tutoring either way it leans, and
## "done" is the leaning that never nags).
static func sanitize(value: Variant, present: bool) -> Dictionary:
	if not present or typeof(value) != TYPE_DICTIONARY:
		return legacy_state()
	var data := value as Dictionary
	var step := clampi(int(data.get("step", STEPS.size())), 0, STEPS.size())
	var done := bool(data.get("done", step >= STEPS.size()))
	if step >= STEPS.size():
		done = true
	return {"step": step, "done": done}


static func is_active(state: Dictionary) -> bool:
	return not bool(state.get("done", true)) and int(state.get("step", STEPS.size())) < STEPS.size()


## The beat a state is standing on, or {} when the path is finished.
static func current_step(state: Dictionary) -> Dictionary:
	if not is_active(state):
		return {}
	return step_at(int(state.get("step", 0)))


## Report a beat's real action. Advances exactly one step, and only
## when `beat_id` is the beat the state is standing on — an action
## taken out of order is the game's ordinary business, never a
## skipped lesson. Finishing the last beat completes the path, and
## reporting into a completed path changes nothing.
static func complete_beat(state: Dictionary, beat_id: String) -> Dictionary:
	var out := sanitize(state, true)
	if not is_active(out):
		return out
	var current := current_step(out)
	if String(current.get("id", "")) != beat_id:
		return out
	out["step"] = int(out["step"]) + 1
	if int(out["step"]) >= STEPS.size():
		out["step"] = STEPS.size()
		out["done"] = true
	return out


## Set the guided path aside, from any step. Idempotent.
static func skip(state: Dictionary) -> Dictionary:
	var out := sanitize(state, true)
	out["step"] = STEPS.size()
	out["done"] = true
	return out


## The eight winds, as the tracker prints them. Screen north is up:
## a target above the body reads N.
static func compass(from_pos: Vector2, to_pos: Vector2) -> String:
	var d := to_pos - from_pos
	if d.length() < 1.0:
		return "here"
	var angle := atan2(-d.y, d.x)
	var winds: Array[String] = ["E", "NE", "N", "NW", "W", "SW", "S", "SE"]
	var index := int(round(angle / (PI / 4.0))) % 8
	if index < 0:
		index += 8
	return winds[index]


## Whether Elder Bai holds his post at the hall (W18b). The
## Invitation sends the new life to him — "Seek Elder Bai at the
## Azure Cloud hall" — but his schedule walks him shrine to hall to
## market, and a target that wanders off mid-read is a lesson in
## frustration, not in walking. While the path stands on the two
## beats that point at the man himself, the scene holds him at his
## hall post; the moment the talk lands (or the path is set aside),
## his day resumes. Pure: the scene owns the body, this owns the
## decision.
static func elder_held(state: Dictionary) -> bool:
	if not is_active(state):
		return false
	var id := String(current_step(state).get("id", ""))
	return id == "move" or id == "talk"


## Whether the guided path stands between a new life and the
## wild (W18c). The W18b replay died twice on the walk to Bai:
## beasts several times a fresh body's strength aggroed at ten
## metres into the route, and a respawn changed nothing — the
## attacker camped the body through five deaths. While the path
## is active a wild beast may not start a fight with the player.
## The decision is only this: active protects, finished does not.
## It is read from the live state every physics frame, so a
## respawn mid-path is protected by the same token — death does
## not clear the state, so it cannot clear the shield either.
static func protects(state: Dictionary) -> bool:
	return is_active(state)


## Whether one beast may start a fight (W18c). Retaliation is
## the exception, and it is the TRAIN beat's whole lesson: a
## beast the player has struck may always fight back, shield or
## no shield. An unstruck beast may initiate exactly when the
## path no longer protects — the world returns to its own tuning
## the moment the path completes or is set aside.
static func beast_may_initiate(state: Dictionary, struck: bool) -> bool:
	return struck or not protects(state)


## The displayed distance between two bodies, in the world's own
## metres (PX_PER_METRE to the pixel). The tracker and the proximity
## check read the same positions; this is the only conversion either
## of them ever prints.
static func display_metres(from_pos: Vector2, to_pos: Vector2) -> int:
	return roundi(from_pos.distance_to(to_pos) / PX_PER_METRE)


## The tracker's target clause: " · 123m NE", or "" when there is
## nothing to point at.
static func hint_text(from_pos: Vector2, to_pos: Vector2) -> String:
	var distance := from_pos.distance_to(to_pos)
	if distance < 1.0:
		return " · here"
	return " · %dm %s" % [display_metres(from_pos, to_pos), compass(from_pos, to_pos)]

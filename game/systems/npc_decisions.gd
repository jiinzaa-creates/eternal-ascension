class_name NpcDecisions
extends RefCounted
## Why an NPC does what they do today.
##
## The threat brain (NpcAi) decides in seconds; this decides in days.
## Needs are pressures derived from the person's own goals, fears and
## simulated state; the strongest pressure picks the day's headline
## decision, and the person's risk posture - bold or careful, and how
## their drives bend it - feeds back into their cultivation record
## (NpcProgress), so ambition and fear change life outcomes, not just
## flavour text. Everything here is a pure function of its inputs.

const GAMBLE_INSIGHT := 1.25
const CAUTIOUS_INSIGHT := 0.85
const GAMBLE_CHANCE := 0.05
const CAUTIOUS_CHANCE := -0.03
const GAMBLE_INJURY_MULT := 1.5


## A stable per-person roll: temperament does not change with the day.
static func temperament(npc_id: String, world_seed: int) -> float:
	return Rng.stream_from(world_seed, "npc_temperament", hash(npc_id), 0).randf()


static func _has(list: Array, id: String) -> bool:
	for entry in list:
		if String(entry) == id:
			return true
	return false


## The day's pressures, each 0..1. `state` is the NpcProgress record;
## `context` carries what the wider world knows (today: the player's
## notoriety, which frightens mortal archetypes).
static func needs_for(goals: Array, fears: Array, archetype: Dictionary, state: Dictionary,
		day: int, context: Dictionary = {}) -> Dictionary:
	var realm := float(state.get("realm", 1))
	var cap := float((archetype.get("progression", {}) as Dictionary).get("cap", realm))
	var climb_left := clampf(1.0 - (realm - 1.0) / maxf(1.0, cap - 1.0), 0.0, 1.0) if cap > 1.0 else 0.0
	var injured := day <= int(state.get("injured_until", 0))
	var cultivation := 0.15
	if _has(goals, "goal.pursue_dao"):
		cultivation += 0.55 * climb_left + 0.2
	if _has(fears, "fear.stagnation"):
		cultivation += 0.2 * climb_left
	var safety := 0.1
	if injured:
		safety += 0.55
	if _has(fears, "fear.death"):
		safety += 0.2
	var notoriety := int(context.get("notoriety", 0))
	if notoriety > 0 and String(archetype.get("id", "")) in ["farmer", "merchant"]:
		safety += clampf(float(notoriety) / 40.0, 0.0, 0.35)
	var wealth := 0.1
	if _has(goals, "goal.wealth"):
		wealth += 0.45
	if _has(fears, "fear.poverty"):
		wealth += 0.3
	var standing := 0.1
	if _has(goals, "goal.status"):
		standing += 0.5 * climb_left + 0.15
	if _has(fears, "fear.dishonor"):
		standing += 0.15
	var loyalty := 0.05
	if _has(goals, "goal.protect_sect"):
		loyalty += 0.4
	if _has(fears, "fear.sect_fall"):
		loyalty += 0.3
	if injured and _has(goals, "goal.protect_sect"):
		loyalty += 0.1
	return {
		"cultivation": clampf(cultivation, 0.0, 1.0),
		"safety": clampf(safety, 0.0, 1.0),
		"wealth": clampf(wealth, 0.0, 1.0),
		"standing": clampf(standing, 0.0, 1.0),
		"loyalty": clampf(loyalty, 0.0, 1.0),
	}


## How this person takes risks today: a gambler is made by a bold
## temperament, a hunger to climb and a horror of standing still -
## and unmade, for a while, by a wound or a fear of death.
static func posture_for(goals: Array, fears: Array, archetype: Dictionary, state: Dictionary,
		npc_id: String, day: int, world_seed: int) -> String:
	if day <= int(state.get("injured_until", 0)):
		return "cautious"
	var needs := needs_for(goals, fears, archetype, state, day)
	if float(needs["safety"]) >= 0.6:
		return "cautious"
	var bold := temperament(npc_id, world_seed) < 0.4
	if bold and _has(goals, "goal.pursue_dao") and float(needs["cultivation"]) >= 0.55:
		return "gamble"
	if _has(fears, "fear.stagnation") and float(needs["cultivation"]) >= 0.75:
		return "gamble"
	return "steady"


static func insight_mult(posture: String) -> float:
	match posture:
		"gamble":
			return GAMBLE_INSIGHT
		"cautious":
			return CAUTIOUS_INSIGHT
	return 1.0


static func chance_delta(posture: String) -> float:
	match posture:
		"gamble":
			return GAMBLE_CHANCE
		"cautious":
			return CAUTIOUS_CHANCE
	return 0.0


static func injury_mult(posture: String) -> float:
	return GAMBLE_INJURY_MULT if posture == "gamble" else 1.0


## The day's headline decision: {drive, action, posture, note}.
static func decision_for(goals: Array, fears: Array, archetype: Dictionary, state: Dictionary,
		npc_id: String, day: int, world_seed: int, context: Dictionary = {}) -> Dictionary:
	var posture := posture_for(goals, fears, archetype, state, npc_id, day, world_seed)
	var needs := needs_for(goals, fears, archetype, state, day, context)
	if day <= int(state.get("injured_until", 0)):
		return {"drive": "safety", "action": "recover", "posture": posture,
			"note": "Nursing a deviation's wound, they keep to their rooms and their broth."}
	var drive := "cultivation"
	var best := -1.0
	for key in ["cultivation", "safety", "wealth", "standing", "loyalty"]:
		if float(needs[key]) > best:
			best = float(needs[key])
			drive = key
	var action := "live"
	var note := "A quiet day, lived the way they live their years."
	match drive:
		"cultivation":
			if posture == "gamble":
				action = "gamble"
				note = "They mean to force the next realm, ready or not."
			elif posture == "cautious":
				action = "consolidate"
				note = "They drill the foundations instead of reaching - this season is for roots."
			else:
				action = "train"
				note = "They train at the same hour, the same forms, as if the Dao kept appointments."
		"safety":
			action = "bar_the_door"
			note = "Doors are barred early, and the road can keep its news."
		"wealth":
			action = "hustle"
			note = "Counting stones and working the long days; a full purse is its own argument."
		"standing":
			action = "be_seen"
			note = "They are seen at every gathering that matters, and remembered kindly."
		"loyalty":
			if _has(goals, "goal.protect_sect"):
				action = "stand_watch"
				note = "They have taken an extra watch on the sect's gate without being asked."
			else:
				action = "weigh_the_wind"
				note = "They are weighing the wind; a falling house keeps few climbers."
	return {"drive": drive, "action": action, "posture": posture, "note": note}

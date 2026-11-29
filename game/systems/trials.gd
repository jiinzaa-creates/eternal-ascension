class_name Trials
extends RefCounted
## The Heaven-Piercing Trial (M70): the nine bosses, again,
## on purpose.
##
## Every boss in the world is fought once, in its own
## realm, for its own relic. The trial is the endgame's
## proving ground: at the tribulation grounds, a cultivator
## of realm nine or beyond may call up effigies of all
## nine in ascending order of threat - the same profiles,
## scaled harder with every step - and be measured against
## them. An effigy is a memory of a boss, not the boss: it
## pays stones and standing in the trial, never relics,
## never faction face. Steps persist; the ladder waits.

const GATE_REALM := 9
const STEP_SCALE := 0.15
const ORDER := [
	"boss.heavenly_garden",
	"boss.beast_realm",
	"boss.abandoned_sect",
	"boss.immortal_ruin",
	"boss.trial_realm",
	"boss.spatial_fracture",
	"boss.battlefield",
	"boss.tomb_warden",
	"boss.forbidden_domain",
]


static func step_count() -> int:
	return ORDER.size()


static func boss_for_step(step: int) -> String:
	if step < 0 or step >= ORDER.size():
		return ""
	return ORDER[step]


static func effigy_id(step: int) -> String:
	return "boss.effigy.%d" % step


static func is_effigy(id: String) -> bool:
	return id.begins_with("boss.effigy.")


static func step_of(id: String) -> int:
	if not is_effigy(id):
		return -1
	var tail := id.trim_prefix("boss.effigy.")
	return int(tail) if tail.is_valid_int() else -1


## The boss's own profile, hardened for its step and
## renamed for what it is. Step zero is the boss as met.
static func entry_for(step: int) -> Dictionary:
	var boss_id := boss_for_step(step)
	if boss_id == "":
		return {}
	var entry: Dictionary = DB.boss(boss_id).duplicate(true)
	if entry.is_empty():
		return {}
	var scale := 1.0 + STEP_SCALE * float(step)
	entry["id"] = effigy_id(step)
	entry["name"] = "Effigy of %s" % String(entry.get("name", boss_id))
	entry["hp_mult"] = float(entry.get("hp_mult", 1.0)) * scale
	entry["damage_mult"] = float(entry.get("damage_mult", 1.0)) * scale
	return entry


static func reward_stones(step: int) -> int:
	return 150 + 75 * step

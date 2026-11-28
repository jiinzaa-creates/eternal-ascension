class_name Romance
extends RefCounted
## The heart's road: courtship, the Dao bond, children, and the
## ways it breaks.
##
## Relationships already measure how warmly a person regards the
## player; this system is what two people DO about it. A record
## per person lives in Game.romance: {stage, since, refused_until,
## children}. Stages run "" (nothing) -> "courting" ->
## "companion" (the sworn bond), with "estranged" as the broken
## road's end. Every chance here is a deterministic function of
## the day, the person and the world seed, like the rest of the
## simulation. One companion at a time: a given heart refuses
## new courtship, and so does a courted one - ask after one
## person at a time is not a rule the road enforces, but the
## bond itself is singular.

const COURT_BOND_MIN := 50
const BOND_DAYS_MIN := 7
const BOND_DEVOTION_MIN := 10
const REFUSAL_COOLDOWN_DAYS := 5
const CHILD_MIN_MARRIAGE_DAYS := 30
const CHILD_DAILY_CHANCE := 0.012
const MAX_CHILDREN := 4
const ESTRANGE_CHANCE := 0.25


static func stage_label(stage: String) -> String:
	match stage:
		"courting":
			return "Courting"
		"companion":
			return "Dao Companion"
		"estranged":
			return "Estranged"
	return ""


static func record_for(romance: Dictionary, npc_id: String) -> Dictionary:
	var value: Variant = romance.get(npc_id, {})
	return value if typeof(value) == TYPE_DICTIONARY else {}


static func stage_of(romance: Dictionary, npc_id: String) -> String:
	return String(record_for(romance, npc_id).get("stage", ""))


## The one sworn partner, or "" - the bond is singular.
static func companion_id(romance: Dictionary) -> String:
	for key in romance.keys():
		if stage_of(romance, String(key)) == "companion":
			return String(key)
	return ""


static func anyone_courting(romance: Dictionary) -> bool:
	for key in romance.keys():
		if stage_of(romance, String(key)) == "courting":
			return true
	return false


## What the T key would do beside this person today:
## "court", "pledge", "estranged", or "" for nothing to ask.
static func prompt_action(romance: Dictionary, npc_id: String, bond_score: int, day: int) -> String:
	var record := record_for(romance, npc_id)
	var stage := String(record.get("stage", ""))
	if stage == "companion":
		return ""
	if stage == "estranged":
		return ""
	if day < int(record.get("refused_until", 0)):
		return ""
	if stage == "courting":
		return "pledge" if _bond_ready(record, day) else ""
	if companion_id(romance) != "" or anyone_courting(romance):
		return ""
	return "court" if bond_score >= COURT_BOND_MIN else ""


static func _bond_ready(record: Dictionary, day: int) -> bool:
	var days_ok: bool = day - int(record.get("since", day)) >= BOND_DAYS_MIN
	var devotion_ok: bool = int(record.get("devotion", 0)) >= BOND_DEVOTION_MIN
	return days_ok and devotion_ok


## Courtship's odds: warmth carries most of it; a family-minded
## heart warms faster, and a Dao-hungry one asks what a shared
## road costs - until the warmth is high enough to answer itself.
static func courtship_chance(bond_score: int, goals: Array) -> float:
	var chance := 0.2 + clampf(float(bond_score - COURT_BOND_MIN) / 50.0, 0.0, 1.0) * 0.6
	if goals.has("goal.family"):
		chance += 0.15
	if goals.has("goal.pursue_dao") and bond_score < 75:
		chance -= 0.1
	return clampf(chance, 0.05, 0.95)


static func pledge_chance(bond_score: int, goals: Array) -> float:
	var chance := courtship_chance(bond_score, goals) + 0.15
	return clampf(chance, 0.1, 0.97)


static func roll_for(domain: String, npc_id: String, day: int, world_seed: int) -> float:
	return Rng.stream_from(world_seed, domain, hash(npc_id), day).randf()


## Ask after a person. Returns {ok, stage} and mutates the record.
static func ask_courtship(romance: Dictionary, npc_id: String, bond_score: int, goals: Array,
		day: int, world_seed: int) -> Dictionary:
	var record := record_for(romance, npc_id)
	if String(record.get("stage", "")) != "" or day < int(record.get("refused_until", 0)):
		return {"ok": false, "stage": String(record.get("stage", ""))}
	if roll_for("romance_court", npc_id, day, world_seed) < courtship_chance(bond_score, goals):
		record = {"stage": "courting", "since": day, "devotion": 0, "children": []}
		romance[npc_id] = record
		return {"ok": true, "stage": "courting"}
	record["refused_until"] = day + REFUSAL_COOLDOWN_DAYS
	romance[npc_id] = record
	return {"ok": false, "stage": ""}


## Ask for the sworn bond.
static func ask_pledge(romance: Dictionary, npc_id: String, bond_score: int, goals: Array,
		day: int, world_seed: int) -> Dictionary:
	var record := record_for(romance, npc_id)
	if String(record.get("stage", "")) != "courting" or not _bond_ready(record, day):
		return {"ok": false, "stage": String(record.get("stage", ""))}
	if roll_for("romance_pledge", npc_id, day, world_seed) < pledge_chance(bond_score, goals):
		record["stage"] = "companion"
		record["bond_day"] = day
		romance[npc_id] = record
		return {"ok": true, "stage": "companion"}
	record["refused_until"] = day + REFUSAL_COOLDOWN_DAYS
	romance[npc_id] = record
	return {"ok": false, "stage": "courting"}


## A day of shared life: devotion grows while two people are
## courting or sworn - one point a day, one more for a day they
## actually spoke (the caller passes the memory's talk count).
static func tend(romance: Dictionary, npc_id: String, talks_total: int) -> void:
	var record := record_for(romance, npc_id)
	var stage := String(record.get("stage", ""))
	if stage != "courting" and stage != "companion":
		return
	var spoken := maxi(0, talks_total - int(record.get("talks_seen", 0)))
	record["devotion"] = int(record.get("devotion", 0)) + 1 + spoken
	record["talks_seen"] = talks_total
	romance[npc_id] = record


## The daily roll for a child of the bond, once the marriage has
## had a season to settle. The caller names the child.
static func child_comes(romance: Dictionary, npc_id: String, day: int, world_seed: int) -> bool:
	var record := record_for(romance, npc_id)
	if String(record.get("stage", "")) != "companion":
		return false
	if day - int(record.get("bond_day", day)) < CHILD_MIN_MARRIAGE_DAYS:
		return false
	if (record.get("children", []) as Array).size() >= MAX_CHILDREN:
		return false
	return roll_for("romance_child", npc_id, day, world_seed) < CHILD_DAILY_CHANCE


static func add_child(romance: Dictionary, npc_id: String, child_name: String, day: int) -> void:
	var record := record_for(romance, npc_id)
	var children: Array = record.get("children", [])
	children.append({"name": child_name, "born_day": day})
	record["children"] = children
	romance[npc_id] = record


## Betrayal's teeth, checked daily by the caller: word of a
## wanted slaver reaches a partner eventually, and a courtship
## whose warmth has collapsed into hostility does not survive
## the night. Returns "" or the stage the record fell to.
static func check_strain(romance: Dictionary, npc_id: String, bond_score: int,
		wanted: bool, day: int, world_seed: int) -> String:
	var record := record_for(romance, npc_id)
	var stage := String(record.get("stage", ""))
	if stage != "courting" and stage != "companion":
		return ""
	if bond_score <= -40:
		record["stage"] = "estranged"
		record["estranged_day"] = day
		romance[npc_id] = record
		return "estranged"
	if wanted and roll_for("romance_strain", npc_id, day, world_seed) < ESTRANGE_CHANCE:
		record["stage"] = "estranged"
		record["estranged_day"] = day
		romance[npc_id] = record
		return "estranged"
	return ""

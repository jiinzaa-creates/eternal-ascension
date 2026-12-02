class_name WarEffort
extends RefCounted
## Work the living world asks for (W11).
##
## A town under a crisis begs relief shaped by its trouble;
## a house at war levies hands. Both are ordinary dynamic
## quests on the surface — but relief completes as a world
## act (Main lifts the crisis and steadies the town), and
## effort for the walker's own house lands as real strength
## in the world sim's ledger.


static func relief_entry(settlement_id: String, record: Dictionary, day: int) -> Dictionary:
	var crisis: Dictionary = record.get("crisis", {})
	var kind := String(crisis.get("kind", "unrest"))
	var town_name := String(record.get("name", "the town"))
	var first: Dictionary = {}
	match kind:
		"blight":
			first = {"kind": "collect", "target": "spirit_herb", "count": 4,
				"text": "Gather 4 spirit herbs for the blighted stores"}
		"bandit_pressure":
			first = {"kind": "kill", "target": "beast", "count": 4,
				"text": "Thin the wilds pressing the town's roads"}
		"beast_pressure":
			first = {"kind": "kill", "target": "beast", "count": 5,
				"text": "Drive the beasts from the town's fields"}
		"flood":
			first = {"kind": "craft", "target": "forge", "count": 2,
				"text": "Work the forge twice — beams, nails, repair"}
		_:
			first = {"kind": "collect", "target": "spirit_herb", "count": 3,
				"text": "Gather 3 spirit herbs for the town's stores"}
	return {
		"id": "quest.relief." + settlement_id,
		"title": "Relief for %s" % town_name,
		"summary": "%s suffers, and word reaches the road: help, and be remembered." % town_name,
		"giver": "",
		"auto": false,
		"requires": {},
		"expires_day": day + maxi(2, int(crisis.get("days_left", 3))),
		"completion": "Relief reaches %s, and the town steadies." % town_name,
		"steps": [first,
			{"kind": "deliver", "target": settlement_id, "text": "Bring the relief to %s" % town_name}],
		"reward": {"spirit_stones": 90, "contribution": 15},
		"relief_settlement": settlement_id,
	}


static func war_entry(pair: Array, name_a: String, name_b: String, house_to_aid: String, day: int) -> Dictionary:
	var own := house_to_aid != ""
	return {
		"id": "quest.war.%d" % day,
		"title": "The War Levy",
		"summary": "%s and %s are at war. The levy pays for beasts thinned and roads kept — %s." % [
			name_a, name_b, "and your own house counts the help" if own else "and both houses watch who helps"],
		"giver": "",
		"auto": false,
		"requires": {},
		"expires_day": day + 6,
		"completion": "The levy is paid, and the war keeps its own ledger.",
		"steps": [
			{"kind": "kill", "target": "beast", "count": 5, "text": "Slay 5 spirit beasts — the war levy"},
		],
		"reward": {"spirit_stones": 100, "contribution": 25 if own else 10},
		"war_house": house_to_aid,
		"war_pair": pair,
	}

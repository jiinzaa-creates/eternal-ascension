class_name SectWorld
extends RefCounted
## The twelve houses, living without the player.
##
## Each established sect carries strength, treasury and membership, derived
## at first from its population tier and then settled day by day: income
## from its economy, upkeep for its disciples, recruitment when the vault
## is full, strength trailing the other two. Rivalries seeded in the data
## can ignite into feuds that bleed both houses until a truce roll ends
## them; allies quietly hold each other up. Every draw is a pure function
## of (world seed, day, sect), so the world the player returns to is the
## world that would have been — and a reload can never reroll it.

const TIER_BASE := {
	"small": {"strength": 42, "treasury": 120, "members": 60, "cap": 90},
	"standard": {"strength": 60, "treasury": 220, "members": 140, "cap": 220},
	"great": {"strength": 80, "treasury": 380, "members": 260, "cap": 400},
}
const FEUD_IGNITE := 0.02
const FEUD_TRUCE := 0.05
## The great works, in the order a house raises them: first it
## learns, then it trains, then it earns, then it grows, and
## last it learns to defend itself. Each has a cost and a tooth
## in the daily settle below.
const FACILITIES := [
	{"id": "facility.library", "name": "Library", "cost": 300},
	{"id": "facility.training_hall", "name": "Training Hall", "cost": 350},
	{"id": "facility.alchemy_hall", "name": "Alchemy Hall", "cost": 400},
	{"id": "facility.forge_hall", "name": "Forge Hall", "cost": 400},
	{"id": "facility.spirit_garden", "name": "Spirit Garden", "cost": 450},
	{"id": "facility.formation_array", "name": "Formation Array", "cost": 500},
]
const BUILD_TREASURY := 550
const BUILD_CHANCE := 0.08
## The founder's own hall, seated at the table (W10).
const PLAYER_ID := "sect.player"


## The authored web lives nested in the data (W10): every
## reader goes through these two, never the top level.
static func _rivals_of(sect: Dictionary) -> Array:
	return (sect.get("relations", {}) as Dictionary).get("rivals", [])


static func _allies_of(sect: Dictionary) -> Array:
	return (sect.get("relations", {}) as Dictionary).get("allies", [])


static func relation_key(a: String, b: String) -> String:
	return (a + "|" + b) if a < b else (b + "|" + a)


static func relation_of(state: Dictionary, a: String, b: String) -> int:
	if a == b:
		return 0
	return int((state.get("relations", {}) as Dictionary).get(relation_key(a, b), 0))


static func _set_relation(store: Dictionary, a: String, b: String, score: int) -> void:
	if a == "" or b == "" or a == b:
		return
	var key := relation_key(a, b)
	if absi(score) > absi(int(store.get(key, 0))):
		store[key] = clampi(score, -100, 100)


static func seed_relations() -> Dictionary:
	var out: Dictionary = {}
	for value in Sects.sects():
		var sect: Dictionary = value
		var a := String(sect.get("id", ""))
		for rival in _rivals_of(sect):
			_set_relation(out, a, String(rival), -35)
		for ally in _allies_of(sect):
			_set_relation(out, a, String(ally), 35)
	return out


static func relation_words(score: int) -> String:
	if score >= 40:
		return "fast allies"
	if score >= 15:
		return "warm"
	if score <= -40:
		return "sworn rivals"
	if score <= -15:
		return "cold"
	return "no strong history"


static func display_name(state: Dictionary, id: String) -> String:
	if id == PLAYER_ID:
		return String(state.get("player_sect_name", "Your sect"))
	return String(Sects.sect(id).get("name", id))


## The founder's hall joins the world (W10): a record in the
## standing shape, its relations tilted by the founder's own
## house web — its rivals start cold, its allies warm.
static func register_player_sect(state: Dictionary, sect_name: String, home_house_id: String) -> Dictionary:
	var next := state.duplicate(true)
	var sects: Dictionary = next.get("sects", {})
	if not sects.has(PLAYER_ID):
		sects[PLAYER_ID] = {"strength": 30, "treasury": 100, "members": 1,
			"facilities": [], "fallen": false}
		next["sects"] = sects
	next["player_sect_name"] = sect_name
	var relations: Dictionary = next.get("relations", seed_relations())
	var home := Sects.sect(home_house_id)
	for value in Sects.sects():
		var other := String((value as Dictionary).get("id", ""))
		var tilt := 0
		if (_rivals_of(home) as Array).has(other):
			tilt = -20
		elif (_allies_of(home) as Array).has(other):
			tilt = 20
		if tilt != 0:
			_set_relation(relations, PLAYER_ID, other, tilt)
	next["relations"] = relations
	return next


static func facility_name(id: String) -> String:
	for value in FACILITIES:
		if String((value as Dictionary).get("id", "")) == id:
			return String((value as Dictionary).get("name", id))
	return id


static func _has_facility(entry: Dictionary, id: String) -> bool:
	return (entry.get("facilities", []) as Array).has(id)


static func _facility_income(entry: Dictionary) -> int:
	var income := 0
	if _has_facility(entry, "facility.alchemy_hall"):
		income += 2
	if _has_facility(entry, "facility.forge_hall"):
		income += 2
	return income


static func initial(day: int) -> Dictionary:
	var sects: Dictionary = {}
	for value in Sects.sects():
		var sect: Dictionary = value
		var base: Dictionary = TIER_BASE.get(String(sect.get("population", "standard")), TIER_BASE["standard"])
		sects[String(sect.get("id", ""))] = {
			"strength": int(base["strength"]),
			"treasury": int(base["treasury"]),
			"members": int(base["members"]),
			"facilities": [], "fallen": false,
		}
	return {"day": day, "sects": sects, "feuds": [], "wars": [], "pacts": [], "feud_days": {},
		"relations": seed_relations()}


static func sanitize(raw: Variant, day: int) -> Dictionary:
	var out := initial(day)
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var source: Dictionary = raw
	out["day"] = int(source.get("day", day))
	var raw_sects: Dictionary = source.get("sects", {})
	for id in (out["sects"] as Dictionary).keys():
		if raw_sects.has(id):
			var entry: Dictionary = raw_sects[id]
			var works: Array = []
			for work in (entry.get("facilities", []) as Array):
				var work_id := String(work)
				if facility_name(work_id) != work_id and not works.has(work_id):
					works.append(work_id)
			(out["sects"] as Dictionary)[id] = {
				"strength": clampi(int(entry.get("strength", 0)), 0, 130),
				"treasury": clampi(int(entry.get("treasury", 0)), -100, 2000),
				"members": clampi(int(entry.get("members", 0)), 0, 600),
				"facilities": works,
				"fallen": bool(entry.get("fallen", false)),
			}
	# The founder's hall survives the wash too (W10).
	if raw_sects.has(PLAYER_ID):
		var player_entry: Dictionary = raw_sects[PLAYER_ID]
		(out["sects"] as Dictionary)[PLAYER_ID] = {
			"strength": clampi(int(player_entry.get("strength", 30)), 0, 130),
			"treasury": clampi(int(player_entry.get("treasury", 100)), -100, 2000),
			"members": clampi(int(player_entry.get("members", 1)), 0, 600),
			"facilities": [],
			"fallen": false,
		}
	var saved_name: Variant = source.get("player_sect_name", "")
	if typeof(saved_name) == TYPE_STRING and String(saved_name) != "":
		out["player_sect_name"] = String(saved_name)
	var feuds: Array = []
	for pair in source.get("feuds", []):
		if typeof(pair) == TYPE_ARRAY and (pair as Array).size() == 2:
			var a := String(pair[0])
			var b := String(pair[1])
			if _known(a) and _known(b) and a != b:
				feuds.append([a, b] if a < b else [b, a])
	out["feuds"] = feuds
	for key in ["wars", "pacts"]:
		var pairs: Array = []
		for pair in source.get(key, []):
			if typeof(pair) == TYPE_ARRAY and (pair as Array).size() == 2:
				var a := String(pair[0])
				var b := String(pair[1])
				if _known(a) and _known(b) and a != b:
					pairs.append([a, b] if a < b else [b, a])
		out[key] = pairs
	var days_in: Dictionary = source.get("feud_days", {})
	for key in days_in.keys():
		out["feud_days"][String(key)] = clampi(int(days_in[key]), 0, 9999)
	var relations: Dictionary = seed_relations()
	var raw_relations: Dictionary = source.get("relations", {})
	for key in raw_relations.keys():
		var parts := String(key).split("|")
		if parts.size() == 2 and _known(parts[0]) and _known(parts[1]):
			relations[String(key)] = clampi(int(raw_relations[key]), -100, 100)
	out["relations"] = relations
	return out


static func _known(id: String) -> bool:
	return id == PLAYER_ID or not Sects.sect(id).is_empty()


static func _pairs_with(state: Dictionary, key: String, sect_id: String) -> Array:
	var out: Array = []
	for pair in state.get(key, []):
		if String(pair[0]) == sect_id:
			out.append(String(pair[1]))
		elif String(pair[1]) == sect_id:
			out.append(String(pair[0]))
	return out


static func warring_with(state: Dictionary, sect_id: String) -> Array:
	return _pairs_with(state, "wars", sect_id)


static func pacts_with(state: Dictionary, sect_id: String) -> Array:
	return _pairs_with(state, "pacts", sect_id)


static func is_fallen(state: Dictionary, sect_id: String) -> bool:
	var entry: Dictionary = (state.get("sects", {}) as Dictionary).get(sect_id, {})
	return bool(entry.get("fallen", false))


static func feuding_with(state: Dictionary, sect_id: String) -> Array:
	var out: Array = []
	for pair in state.get("feuds", []):
		if String(pair[0]) == sect_id:
			out.append(String(pair[1]))
		elif String(pair[1]) == sect_id:
			out.append(String(pair[0]))
	return out


static func _income(sect: Dictionary) -> int:
	var economy := String(sect.get("economy", "")).to_lower()
	var base := 9
	for keyword in ["trade", "market", "forge", "mine", "pill", "cores", "pleasure"]:
		if economy.contains(keyword):
			base = 13
			break
	return base


## Settle every day in (state.day, to_day]. Returns the new state and the
## day's notable events, oldest first, capped so a long absence reports
## only its loudest news.
static func settle_days(state: Dictionary, to_day: int, world_seed: int) -> Dictionary:
	var next := state.duplicate(true)
	var events: Array = []
	var notices: Array = []
	var from_day := int(next.get("day", to_day))
	if to_day <= from_day:
		return {"state": next, "events": events, "notices": notices}
	for day in range(from_day + 1, to_day + 1):
		_settle_day(next, day, world_seed, events, notices)
	next["day"] = to_day
	while events.size() > 6:
		events.pop_front()
		if not notices.is_empty():
			notices.pop_front()
	return {"state": next, "events": events, "notices": notices}


## A spoken event, remembered structurally (W20): the same
## sentence the toast carries, plus the kind and the names it
## turns on, so the world ledger can keep it after the toast
## fades. The sentence is read back out of the events array —
## the two records can never disagree.
static func _note(notices: Array, events: Array, kind: String, a: String, b: String) -> void:
	notices.append({"kind": kind, "text": String(events[events.size() - 1]), "a": a, "b": b})


static func _settle_day(state: Dictionary, day: int, world_seed: int, events: Array, notices: Array) -> void:
	var sects: Dictionary = state["sects"]
	for value in Sects.sects():
		var sect: Dictionary = value
		var id := String(sect.get("id", ""))
		if not sects.has(id):
			continue
		var entry: Dictionary = sects[id]
		if bool(entry.get("fallen", false)):
			# A broken house: the remnant scatters, the gate stands empty.
			entry["strength"] = maxi(5, int(entry["strength"]) - 1)
			entry["members"] = maxi(0, int(entry["members"]) - 1)
			sects[id] = entry
			continue
		var r := Rng.stream_from(world_seed, "sect_world", day * 31 + id.hash())
		entry["treasury"] = int(entry["treasury"]) + _income(sect) + _facility_income(entry) \
			+ int(entry["members"]) / 12 - int(entry["members"]) / 8
		var member_cap := int(TIER_BASE.get(
			String(sect.get("population", "standard")), TIER_BASE["standard"])["cap"])
		if _has_facility(entry, "facility.spirit_garden"):
			member_cap += 40
		if int(entry["treasury"]) > 40 and int(entry["members"]) < member_cap:
			entry["members"] = int(entry["members"]) + r.randi_range(0, 2)
		elif int(entry["treasury"]) < 0:
			entry["members"] = maxi(0, int(entry["members"]) - r.randi_range(0, 2))
			entry["treasury"] = maxi(-100, int(entry["treasury"]))
		var target := clampf(float(entry["members"]) * 0.32 + float(entry["treasury"]) / 12.0, 5.0, 120.0)
		if _has_facility(entry, "facility.library"):
			target += 6.0
		if _has_facility(entry, "facility.training_hall"):
			target += 8.0
		var strength := float(entry["strength"])
		entry["strength"] = int(round(strength + clampf(target - strength, -1.0, 1.0)))
		sects[id] = entry
	# Feuds: ignition, bleeding, truces — one pass over the rival web.
	var feuds: Array = state.get("feuds", [])
	for value in Sects.sects():
		var sect: Dictionary = value
		var a := String(sect.get("id", ""))
		for rival in _rivals_of(sect):
			var b := String(rival)
			if a >= b:
				continue
			var pair: Array = [a, b]
			var r := Rng.stream_from(world_seed, "sect_feud", day * 17 + (a + b).hash())
			if feuds.has(pair):
				var feud_key := a + "|" + b
				var feud_age := int((state.get("feud_days", {}) as Dictionary).get(feud_key, 0)) + 1
				(state["feud_days"] as Dictionary)[feud_key] = feud_age
				if feud_age >= 15 and r.randf() < 0.03:
					feuds.erase(pair)
					(state["wars"] as Array).append(pair)
					(state["feud_days"] as Dictionary).erase(feud_key)
					events.append("%s and %s pass from feud to open war." % [
						String(Sects.sect(a).get("name", a)), String(Sects.sect(b).get("name", b))])
					_note(notices, events, "war",
						String(Sects.sect(a).get("name", a)), String(Sects.sect(b).get("name", b)))
					continue
				for id in pair:
					if sects.has(id):
						var entry: Dictionary = sects[id]
						var loss := r.randi_range(1, 2)
						if _has_facility(entry, "facility.formation_array"):
							loss /= 2
						entry["strength"] = maxi(0, int(entry["strength"]) - loss)
						entry["members"] = maxi(0, int(entry["members"]) - r.randi_range(0, 1))
						sects[id] = entry
				if r.randf() < FEUD_TRUCE:
					feuds.erase(pair)
					(state["feud_days"] as Dictionary).erase(a + "|" + b)
					events.append("%s and %s call a truce; the feud cools." % [
						String(Sects.sect(a).get("name", a)), String(Sects.sect(b).get("name", b))])
					_note(notices, events, "truce",
						String(Sects.sect(a).get("name", a)), String(Sects.sect(b).get("name", b)))
			elif r.randf() < FEUD_IGNITE * _ignite_scale(state, a, b):
				if not bool((sects[a] as Dictionary).get("fallen", false)) and not bool((sects[b] as Dictionary).get("fallen", false)):
					feuds.append(pair)
					events.append("%s and %s are at feud — old rivalry, new blood." % [
						String(Sects.sect(a).get("name", a)), String(Sects.sect(b).get("name", b))])
					_note(notices, events, "feud",
						String(Sects.sect(a).get("name", a)), String(Sects.sect(b).get("name", b)))
	state["feuds"] = feuds
	# The founder's hall keeps its own quarrels (W10): houses
	# whose relations freeze past the line can feud with it,
	# under the same bleed, truce and escalation law.
	if sects.has(PLAYER_ID) and not bool((sects[PLAYER_ID] as Dictionary).get("fallen", false)):
		var player_feuds: Array = state.get("feuds", [])
		for value in Sects.sects():
			var other := String((value as Dictionary).get("id", ""))
			if other == "" or not sects.has(other):
				continue
			if bool((sects[other] as Dictionary).get("fallen", false)):
				continue
			var pair: Array = [PLAYER_ID, other] if PLAYER_ID < other else [other, PLAYER_ID]
			var r := Rng.stream_from(world_seed, "sect_feud", day * 17 + (String(pair[0]) + String(pair[1])).hash())
			if player_feuds.has(pair):
				var feud_key := String(pair[0]) + "|" + String(pair[1])
				var feud_age := int((state.get("feud_days", {}) as Dictionary).get(feud_key, 0)) + 1
				(state["feud_days"] as Dictionary)[feud_key] = feud_age
				if feud_age >= 15 and r.randf() < 0.03:
					player_feuds.erase(pair)
					(state["wars"] as Array).append(pair)
					(state["feud_days"] as Dictionary).erase(feud_key)
					events.append("%s and %s pass from feud to open war." % [
						display_name(state, String(pair[0])), display_name(state, String(pair[1]))])
					_note(notices, events, "war",
						display_name(state, String(pair[0])), display_name(state, String(pair[1])))
					continue
				for id in pair:
					var entry: Dictionary = sects[id]
					entry["strength"] = maxi(0, int(entry["strength"]) - r.randi_range(1, 2))
					entry["members"] = maxi(0, int(entry["members"]) - r.randi_range(0, 1))
					sects[id] = entry
				if r.randf() < FEUD_TRUCE:
					player_feuds.erase(pair)
					(state["feud_days"] as Dictionary).erase(feud_key)
					events.append("%s and %s call a truce; the feud cools." % [
						display_name(state, String(pair[0])), display_name(state, String(pair[1]))])
					_note(notices, events, "truce",
						display_name(state, String(pair[0])), display_name(state, String(pair[1])))
			elif relation_of(state, PLAYER_ID, other) <= -40 and r.randf() < FEUD_IGNITE:
				player_feuds.append(pair)
				events.append("%s and %s are at feud — the new hall is tested." % [
					display_name(state, other), display_name(state, PLAYER_ID)])
				_note(notices, events, "feud",
					display_name(state, other), display_name(state, PLAYER_ID))
		state["feuds"] = player_feuds
	# Wars: heavier bleeding, rare truces, and decision - a
	# broken house is absorbed by the one still standing.
	var wars: Array = state.get("wars", [])
	var ended_wars: Array = []
	for pair in wars:
		var a := String(pair[0])
		var b := String(pair[1])
		if not sects.has(a) or not sects.has(b):
			ended_wars.append(pair)
			continue
		var r := Rng.stream_from(world_seed, "sect_war", day * 19 + (a + b).hash())
		for id in pair:
			var entry: Dictionary = sects[id]
			entry["strength"] = maxi(0, int(entry["strength"]) - r.randi_range(2, 4))
			entry["members"] = maxi(0, int(entry["members"]) - r.randi_range(1, 3))
			entry["treasury"] = maxi(-100, int(entry["treasury"]) - 4)
			sects[id] = entry
		var ea: Dictionary = sects[a]
		var eb: Dictionary = sects[b]
		var loser := ""
		var winner := ""
		if int(ea["strength"]) < 25 and int(eb["strength"]) > 60:
			loser = a
			winner = b
		elif int(eb["strength"]) < 25 and int(ea["strength"]) > 60:
			loser = b
			winner = a
		if loser != "":
			if loser == PLAYER_ID:
				# The founder's gate does not fall (W10): a lost
				# war ends at its walls, strength floored.
				var held: Dictionary = sects[loser]
				held["strength"] = 15
				sects[loser] = held
				ended_wars.append(pair)
				events.append("%s breaks against the walls of %s and withdraws. The gate stands." % [
					display_name(state, winner), display_name(state, loser)])
				_note(notices, events, "held",
					display_name(state, winner), display_name(state, loser))
			else:
				var lost: Dictionary = sects[loser]
				var won: Dictionary = sects[winner]
				won["members"] = mini(600, int(won["members"]) + int(lost["members"]) / 3)
				won["treasury"] = mini(2000, int(won["treasury"]) + maxi(0, int(lost["treasury"])) / 4)
				sects[winner] = won
				lost["fallen"] = true
				lost["members"] = int(lost["members"]) / 10
				lost["strength"] = 5
				lost["treasury"] = 0
				sects[loser] = lost
				ended_wars.append(pair)
				events.append("%s is broken and absorbed by %s. Its gate stands empty." % [
					String(Sects.sect(loser).get("name", loser)), String(Sects.sect(winner).get("name", winner))])
				_note(notices, events, "fallen",
					String(Sects.sect(loser).get("name", loser)), String(Sects.sect(winner).get("name", winner)))
		elif r.randf() < 0.02:
			ended_wars.append(pair)
			events.append("%s and %s lay down their arms, both too bled to go on." % [
				String(Sects.sect(a).get("name", a)), String(Sects.sect(b).get("name", b))])
			_note(notices, events, "truce",
				String(Sects.sect(a).get("name", a)), String(Sects.sect(b).get("name", b)))
	for pair in ended_wars:
		wars.erase(pair)
	state["wars"] = wars
	# The fallen hold no other quarrels and swear no pacts.
	var live_feuds: Array = []
	for pair in (state.get("feuds", []) as Array):
		if not bool((sects.get(String(pair[0]), {}) as Dictionary).get("fallen", false)) and not bool((sects.get(String(pair[1]), {}) as Dictionary).get("fallen", false)):
			live_feuds.append(pair)
	state["feuds"] = live_feuds
	var live_pacts: Array = []
	for pair in (state.get("pacts", []) as Array):
		if not bool((sects.get(String(pair[0]), {}) as Dictionary).get("fallen", false)) and not bool((sects.get(String(pair[1]), {}) as Dictionary).get("fallen", false)):
			live_pacts.append(pair)
	state["pacts"] = live_pacts
	# Shadow: an unseen blade, a whispered name.
	for value in Sects.sects():
		var sect: Dictionary = value
		var a := String(sect.get("id", ""))
		for rival in _rivals_of(sect):
			var b := String(rival)
			if a >= b or not sects.has(a) or not sects.has(b):
				continue
			if bool((sects[a] as Dictionary).get("fallen", false)) or bool((sects[b] as Dictionary).get("fallen", false)):
				continue
			var r := Rng.stream_from(world_seed, "sect_shadow", day * 23 + (a + b).hash())
			if r.randf() < 0.006:
				var victim := b if r.randf() < 0.5 else a
				var suspect := a if victim == b else b
				var entry: Dictionary = sects[victim]
				entry["strength"] = maxi(0, int(entry["strength"]) - 6)
				entry["members"] = maxi(0, int(entry["members"]) - 3)
				sects[victim] = entry
				events.append("An elder of %s falls to an unseen blade. The jianghu whispers %s." % [
					String(Sects.sect(victim).get("name", victim)), String(Sects.sect(suspect).get("name", suspect))])
				_note(notices, events, "assassination",
					String(Sects.sect(victim).get("name", victim)), String(Sects.sect(suspect).get("name", suspect)))

	# Allies hold each other up.
	for value in Sects.sects():
		var sect: Dictionary = value
		var a := String(sect.get("id", ""))
		for ally in _allies_of(sect):
			var b := String(ally)
			if a >= b or not sects.has(a) or not sects.has(b):
				continue
			var sworn := (state.get("pacts", []) as Array).has([a, b])
			if int((sects[a] as Dictionary)["strength"]) > 60 and int((sects[b] as Dictionary)["strength"]) > 60:
				for id in [a, b]:
					var entry: Dictionary = sects[id]
					entry["strength"] = mini(130, int(entry["strength"]) + (2 if sworn else 1))
					sects[id] = entry
	# Pacts: strong allies can swear what they already practice.
	for value in Sects.sects():
		var sect: Dictionary = value
		var a := String(sect.get("id", ""))
		for ally in _allies_of(sect):
			var b := String(ally)
			if a >= b or not sects.has(a) or not sects.has(b):
				continue
			if (state.get("pacts", []) as Array).has([a, b]):
				continue
			if bool((sects[a] as Dictionary).get("fallen", false)) or bool((sects[b] as Dictionary).get("fallen", false)):
				continue
			if int((sects[a] as Dictionary)["strength"]) <= 60 or int((sects[b] as Dictionary)["strength"]) <= 60:
				continue
			var r := Rng.stream_from(world_seed, "sect_pact", day * 31 + (a + b).hash())
			if r.randf() < 0.005:
				(state["pacts"] as Array).append([a, b])
				events.append("%s and %s swear a pact of mutual aid." % [
					String(Sects.sect(a).get("name", a)), String(Sects.sect(b).get("name", b))])
				_note(notices, events, "pact",
					String(Sects.sect(a).get("name", a)), String(Sects.sect(b).get("name", b)))
	# Development: a house sitting on surplus raises the next
	# of its great works and pays for it from the treasury.
	for value in Sects.sects():
		var sect: Dictionary = value
		var id := String(sect.get("id", ""))
		if not sects.has(id):
			continue
		var entry: Dictionary = sects[id]
		if bool(entry.get("fallen", false)):
			continue
		if int(entry["treasury"]) <= BUILD_TREASURY:
			continue
		var built: Array = entry.get("facilities", [])
		if built.size() >= FACILITIES.size():
			continue
		var r := Rng.stream_from(world_seed, "sect_build", day * 29 + id.hash())
		if r.randf() >= BUILD_CHANCE:
			continue
		var next_work: Dictionary = FACILITIES[built.size()]
		entry["treasury"] = int(entry["treasury"]) - int(next_work["cost"])
		built.append(String(next_work["id"]))
		entry["facilities"] = built
		sects[id] = entry
		events.append("%s raises a %s." % [String(sect.get("name", id)), String(next_work["name"])])
		_note(notices, events, "work", String(sect.get("name", id)), String(next_work["name"]))
	state["sects"] = sects
	# Relations breathe (W10): quarrels cool the blood, wars
	# cool it faster, pacts warm it, and old history pulls
	# everyone back toward the authored web.
	var relations: Dictionary = state.get("relations", seed_relations())
	for pair in (state.get("feuds", []) as Array):
		_drift_relation(relations, String(pair[0]), String(pair[1]), -1)
	for pair in (state.get("wars", []) as Array):
		_drift_relation(relations, String(pair[0]), String(pair[1]), -2)
	for pair in (state.get("pacts", []) as Array):
		_drift_relation(relations, String(pair[0]), String(pair[1]), 1)
	if day % 5 == 0:
		var seeds := seed_relations()
		for key in relations.keys():
			if seeds.has(key):
				var current := int(relations[key])
				var seed_value := int(seeds[key])
				if current < seed_value:
					relations[key] = current + 1
				elif current > seed_value:
					relations[key] = current - 1
	state["relations"] = relations


static func _drift_relation(store: Dictionary, a: String, b: String, delta: int) -> void:
	var key := relation_key(a, b)
	store[key] = clampi(int(store.get(key, 0)) + delta, -100, 100)


static func _ignite_scale(state: Dictionary, a: String, b: String) -> float:
	var score := relation_of(state, a, b)
	if score <= -30:
		return 1.5
	if score >= 30:
		return 0.4
	return 1.0

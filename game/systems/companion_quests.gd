class_name CompanionQuests
extends RefCounted
## Companion quests: the personal ask (M51).
##
## A companion who trusts the player eventually wants
## something of their own - not board work, but a thing
## carried between the two of them. One ask per companion,
## ever: when it is done, it is a story they share, not a
## service that repeats. The shape is the bounty's, with a
## second step home: whatever the work, it ends by coming
## back to the one who asked.

const MIN_BOND := 25  # the Friend band's floor, in data/bonds.json
const REGARD_REWARD := 12


static func quest_id(npc_id: String) -> String:
	return "quest.companion." + npc_id


## Eligible: travelling together, bonded as friends, and the
## ask has never been made - the log holding any state or
## definition under the id means it was.
static func available_for(npc_id: String, bond_score: int, log: QuestLog) -> bool:
	if npc_id == "" or bond_score < MIN_BOND:
		return false
	var id := quest_id(npc_id)
	return log.definition(id).is_empty() and not log.states.has(id)


static func generate(npc_id: String, npc_name: String, day: int, world_seed: int, realm: int) -> Dictionary:
	var r := Rng.stream_from(world_seed, "companion_quest", day * 31 + npc_id.hash())
	var level := maxi(1, realm)
	var kind := r.randi_range(0, 2)
	var step: Dictionary = {}
	var title := ""
	var summary := ""
	match kind:
		0:
			step = {"kind": "kill", "target": "beast", "count": 3, "text": "Slay 3 spirit beasts"}
			title = "For %s: A Quieter Road" % npc_name
			summary = "%s walks the wild roads in their sleep. Quiet them." % npc_name
		1:
			step = {"kind": "collect", "target": "spirit_herb", "count": 3, "text": "Gather 3 spirit herbs"}
			summary = "%s keeps a remedy half-finished for want of herbs." % npc_name
			title = "For %s: The Half-Finished Remedy" % npc_name
		_:
			step = {"kind": "craft", "target": "forge", "count": 2, "text": "Work the forge twice"}
			title = "For %s: Work Owed the Forge" % npc_name
			summary = "%s owes the forge work they cannot do alone." % npc_name
	var home := {"kind": "return", "target": npc_id, "text": "Return to %s" % npc_name}
	return {
		"id": quest_id(npc_id),
		"title": title,
		"summary": summary,
		"giver": npc_id,
		"auto": false,
		"requires": {},
		"completion": "%s takes the news the way a debt is taken - quietly, and for good." % npc_name,
		"steps": [step, home],
		"reward": {"spirit_stones": 30 + 10 * level, "regard": REGARD_REWARD},
	}

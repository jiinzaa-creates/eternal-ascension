class_name Bounties
extends RefCounted
## Bounties: the market board's generated work.
##
## The authored graph tells the game's stories; the board
## feeds the days between them. A bounty is a quest
## definition made by (world seed, day) - a cull, a species
## hunt, a gathering, forge work, trade - with a count and
## a purse scaled to the realm of whoever reads it, and a
## day by which it must be answered. QuestLog takes it
## from there: tracker, reports, rewards, expiry.

const LIFETIME_DAYS := 5
const POST_CHANCE := 0.4


static func should_post(day: int, world_seed: int) -> bool:
	return Rng.stream_from(world_seed, "bounty_post", day * 13).randf() < POST_CHANCE


static func generate(day: int, world_seed: int, realm: int) -> Dictionary:
	var r := Rng.stream_from(world_seed, "bounty_roll", day * 13)
	var level := maxi(1, realm)
	var kind := r.randi_range(0, 4)
	var step: Dictionary = {}
	var title := ""
	var summary := ""
	var stones := 0
	match kind:
		0:
			var count := 3 + level
			step = {"kind": "kill", "target": "beast", "count": count, "text": "Slay %d spirit beasts" % count}
			title = "Bounty: Thin the Wilds"
			summary = "The roads grow teeth. The board pays for quieter paths."
			stones = 40 + 20 * level
		1:
			var beasts: Array = DB.spirit_beasts
			var species: Dictionary = beasts[r.randi_range(0, beasts.size() - 1)] if not beasts.is_empty() else {}
			var species_id := String(species.get("id", ""))
			step = {"kind": "kill", "target": species_id, "count": 3, "text": "Slay 3 %s" % String(species.get("name", "beasts"))}
			title = "Bounty: The %s Problem" % String(species.get("name", "Beast"))
			summary = "One kind makes the trouble, and the board names it."
			stones = 70 + 20 * level
		2:
			var count := 2 + level / 2
			step = {"kind": "collect", "target": "spirit_herb", "count": count, "text": "Gather %d spirit herbs" % count}
			title = "Bounty: The Apothecary's List"
			summary = "The apothecary's shelves are bare and the sick are not."
			stones = 30 + 15 * level
		3:
			step = {"kind": "craft", "target": "forge", "count": 2, "text": "Work the forge twice"}
			title = "Bounty: Smith's Hands Wanted"
			summary = "The forge takes more orders than the smith has hours."
			stones = 60 + 20 * level
		_:
			step = {"kind": "trade", "target": "market", "count": 3, "text": "Trade at the market 3 times"}
			title = "Bounty: Move the Goods"
			summary = "Stock sits, coin sleeps. The board pays movers."
			stones = 50 + 15 * level
	return {
		"id": "quest.bounty.%d" % day,
		"title": title,
		"summary": summary,
		"giver": "board.market",
		"auto": false,
		"requires": {},
		"expires_day": day + LIFETIME_DAYS,
		"completion": "The board pays out and strikes the notice.",
		"steps": [step],
		"reward": {"spirit_stones": stones},
	}

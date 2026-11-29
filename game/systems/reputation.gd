class_name Reputation
extends RefCounted
## Reputation: the world's account of the cultivator.
##
## Charisma's social score has always had a term for how
## the world rates the walker - and nothing fed it. This
## is the feeder: fame counted from witnessed deeds, not
## from anything the player can say about themselves.
## Deeds witnessed by the world (achievements), bosses
## felled, trial steps climbed, a sect seat held, realms
## walked. Notoriety is a different ledger - infamy, with
## its own teeth elsewhere; reputation counts deeds.

const TIER_NAMES := ["Unknown", "Noticed", "Respected", "Renowned", "Legend of the Province"]
const TIER_FLOORS := [0, 6, 15, 30, 50]


static func points(facts: Dictionary) -> int:
	var total := 0
	total += int(facts.get("deeds", 0)) * 2
	total += int(facts.get("trials", 0)) * 2
	total += int(facts.get("bosses", 0)) * 3
	total += 6 if bool(facts.get("seat", false)) else 0
	total += maxi(0, int(facts.get("realm", 1)) - 1)
	return total


static func tier(facts: Dictionary) -> int:
	var score := points(facts)
	var result := 0
	for i in TIER_FLOORS.size():
		if score >= TIER_FLOORS[i]:
			result = i
	return result


static func name_of(tier_value: int) -> String:
	return TIER_NAMES[clampi(tier_value, 0, TIER_NAMES.size() - 1)]


## Points still needed for the next tier, or 0 at the top.
static func to_next(facts: Dictionary) -> int:
	var current := tier(facts)
	if current >= TIER_FLOORS.size() - 1:
		return 0
	return TIER_FLOORS[current + 1] - points(facts)

class_name Theft
extends RefCounted

## Pickpocketing (Directive §12.2: item manipulation includes Steal).
## A conversation is cover: while talking, the player may lift the other
## person's purse — once per person per day, remembered like a kind word.
## Dexterity against the victim's realm and station; a guard's purse is
## the hardest in the market, a wanderer's barely worth the risk. The
## rules live here; the scene owns the stones, the memory and the shout.

const BASE_CHANCE := 0.50
const PER_DEX := 0.02
const PER_REALM := 0.03
const GUARD_PENALTY := 0.15
const MIN_CHANCE := 0.05
const MAX_CHANCE := 0.95
const NOTORIETY_ON_CAUGHT := 2
const REGARD_ON_CAUGHT := -8

## Purse contents in spirit stones, by the victim's station in the world
## (the dialogue voice is the station the game already speaks with).
const PURSES := {
	"merchant": [25, 60],
	"disciple": [10, 30],
	"guard": [8, 20],
	"townsfolk": [4, 15],
	"wanderer": [3, 10],
}


static func success_chance(dex: int, realm: int, guard: bool) -> float:
	var chance := BASE_CHANCE + float(dex - 10) * PER_DEX \
		- float(maxi(0, realm - 1)) * PER_REALM
	if guard:
		chance -= GUARD_PENALTY
	return clampf(chance, MIN_CHANCE, MAX_CHANCE)


static func purse_stones(voice: String, pick: int) -> int:
	var span: Array = PURSES.get(voice, PURSES["townsfolk"])
	var lo := int(span[0])
	var hi := int(span[1])
	return lo + abs(pick) % (hi - lo + 1)

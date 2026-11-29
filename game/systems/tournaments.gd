class_name Tournaments
extends RefCounted
## Sect tournaments: the internal competition of the twelve
## houses (M57). Every cycle one standing house tests its own
## disciples against each other - prizes out of the treasury,
## strength out of the sharpening, and sometimes a deputy
## proves the succession in front of everyone. Pure functions
## of (seed, day, world), like Occurrences: the tournament
## the world held is the one it would always have held.

const CYCLE_DAYS := 28
const TOURNAMENT_OFFSET := 7
const PRIZE_TREASURY := -20
const STRENGTH_GAIN := 2
const DEPUTY_BONUS := 1
const DEPUTY_WIN_CHANCE := 0.35


static func is_tournament_day(day: int) -> bool:
	return day > 0 and day % CYCLE_DAYS == TOURNAMENT_OFFSET


## The standing sects, in the order tournaments rotate over
## them - sorted, so the rotation never depends on how the
## world dictionary happened to be built.
static func standing(world: Dictionary) -> Array:
	var sects: Dictionary = world.get("sects", {})
	var ids: Array = sects.keys()
	ids.sort()
	return ids


## Which house holds the tournament on a day, or "" when the
## day holds none.
static func host_for(day: int, world: Dictionary) -> String:
	if not is_tournament_day(day):
		return ""
	var ids := standing(world)
	if ids.is_empty():
		return ""
	var cycle := day / CYCLE_DAYS
	return String(ids[cycle % ids.size()])


## The day's result for a host: what the treasury pays, what
## the house gains, and whether its deputy took the laurel.
static func resolve(day: int, world_seed: int, sect_id: String) -> Dictionary:
	var r: RandomNumberGenerator = Rng.stream("tournament", world_seed, day)
	var deputy_wins := r.randf() < DEPUTY_WIN_CHANCE
	return {
		"sect_id": sect_id,
		"deputy_wins": deputy_wins,
		"strength": STRENGTH_GAIN + (DEPUTY_BONUS if deputy_wins else 0),
		"treasury": PRIZE_TREASURY,
	}

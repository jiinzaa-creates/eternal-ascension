class_name Auctions
extends RefCounted
## The market-day auction (Directive §13): three rare lots, one rival
## purse per lot, bids held in escrow and returned the moment they are
## beaten.
##
## Every rule is pure. main.gd owns the lots, the stones and the gavel;
## this file owns the calendar, the arithmetic and the names.

const DAY_INTERVAL := 7
const DAY_OFFSET := 3
const LOT_COUNT := 3
const RIVAL_NAMES: Array[String] = [
	"Elder Luo's agent",
	"a Vermilion widow",
	"the Han family steward",
	"a wandering sword-buyer",
	"Mistress Fen",
	"a jade-faced broker",
	"the Qin quartermaster",
	"an anonymous elder",
]


## Market day falls every seventh day. Day 0 is the world's first
## morning, before any market has had time to gather.
static func is_auction_day(day: int) -> bool:
	return day > 0 and day % DAY_INTERVAL == DAY_OFFSET


## A lot opens at half its shop price: low enough to draw the room,
## high enough that the house is never giving the piece away.
static func start_bid(value: int) -> int:
	return maxi(1, int(floor(float(value) * 0.5)))


## Each call of the room costs a tenth more than the last, and always
## at least one stone, so a bidding war cannot stall at a standstill.
## Integer arithmetic on purpose: a tenth of 100 must be exactly 10,
## which float multiplication by 1.1 does not promise.
static func next_bid(current: int) -> int:
	return current + maxi(1, (current + 9) / 10)


## A rival's purse: between nine-tenths of the lot's worth and
## seventeen-tenths, rolled once and kept hidden. A determined
## rival for a treasure can cost the player nearly double its price.
static func rival_cap(value: int, roll: float) -> int:
	return maxi(1, int(floor(float(value) * (0.9 + clampf(roll, 0.0, 1.0) * 0.8))))


static func rival_name(index: int) -> String:
	return RIVAL_NAMES[((index % RIVAL_NAMES.size()) + RIVAL_NAMES.size()) % RIVAL_NAMES.size()]

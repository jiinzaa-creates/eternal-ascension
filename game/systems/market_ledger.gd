class_name MarketLedger
extends RefCounted
## One day's wake at one stall (W12).
##
## A stall remembers what the walker did there today: buys
## drain it (prices climb toward scarcity), sells glut it
## (prices fall). The memory is one day deep — yesterday's
## net is forgotten, which is the daily relaxation — and
## the whole thing enters the price law as a single factor
## beside the standing terms. A caravan in the region pulls
## the factor toward par: caravans arbitrage.

const GLUT := 0.70
const SCARCE := 1.40
const RATE := 0.002


static func sanitize(raw: Variant, day: int) -> Dictionary:
	var out: Dictionary = {"merchants": {}}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var merchants: Dictionary = (raw as Dictionary).get("merchants", {})
	if typeof(merchants) != TYPE_DICTIONARY:
		return out
	for id_value in merchants.keys():
		var entry: Variant = merchants[id_value]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		if int((entry as Dictionary).get("day", -1)) != day:
			continue
		(out["merchants"] as Dictionary)[String(id_value)] = {
			"day": day, "net": clampi(int((entry as Dictionary).get("net", 0)), -100000, 100000)}
	return out


static func record(state: Dictionary, merchant_id: String, day: int, delta: int) -> Dictionary:
	var next := sanitize(state, day)
	var merchants: Dictionary = next["merchants"]
	var entry: Dictionary = merchants.get(merchant_id, {"day": day, "net": 0})
	entry["net"] = clampi(int(entry.get("net", 0)) + delta, -100000, 100000)
	merchants[merchant_id] = entry
	next["merchants"] = merchants
	return next


static func net_of(state: Dictionary, merchant_id: String, day: int) -> int:
	if typeof(state) != TYPE_DICTIONARY:
		return 0
	var merchants: Variant = (state as Dictionary).get("merchants", {})
	if typeof(merchants) != TYPE_DICTIONARY:
		return 0
	var entry: Variant = (merchants as Dictionary).get(merchant_id, {})
	if typeof(entry) != TYPE_DICTIONARY:
		return 0
	if int((entry as Dictionary).get("day", -1)) != day:
		return 0
	return int((entry as Dictionary).get("net", 0))


static func local_factor(state: Dictionary, merchant_id: String, day: int, caravan_here: bool = false) -> float:
	var factor := clampf(1.0 + float(net_of(state, merchant_id, day)) * RATE, GLUT, SCARCE)
	if caravan_here:
		factor = lerpf(factor, 1.0, 0.5)
	return factor


## What the stall itself would tell you (W20): the same
## factor the price law charges, read aloud. A stall the
## day's trade has drained or glutted says so; a caravan in
## the country holds prices near par and says that instead.
## Near par, the stall has nothing to add.
static func stall_note(factor: float, caravan_here: bool) -> String:
	if factor >= 1.25:
		return "this stall runs dry — prices climb"
	if factor <= 0.80:
		return "this stall is glutted — prices sag"
	if caravan_here:
		return "a caravan is in the country — prices hold near par"
	return ""

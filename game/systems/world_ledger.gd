class_name WorldLedger
extends RefCounted
## The world's memory of itself (W20).
##
## Every daily sim already speaks in finished sentences when
## something changes — a war declared, a house absorbed, an
## elder murdered — but until now the words were toasted twice
## and forgotten. The ledger keeps them: a bounded ring of the
## last forty major events, each with its day, its kind, the
## sim's own sentence, and the names it turns on. Halls read it,
## townsfolk repeat it, and a reload cannot unhappen it — the
## ledger rides the save like every other state.
##
## An entry: {day, kind, text, a, b}. Kinds come from the sim
## that spoke: feud, war, truce, fallen, held, pact,
## assassination, work (SectWorld's notices), crisis
## (SettlementState's events), tiding (a world event's start).
## a and b are display names — the two houses of a war, the
## fallen and its absorber, the victim's house and the
## whispered suspect of a murder, a house and its new work.

const CAP := 40

const KINDS := ["feud", "war", "truce", "fallen", "held", "pact",
	"assassination", "work", "crisis", "tiding", "jianghu"]


static func _entry(day: int, kind: String, text: String, a: String, b: String) -> Dictionary:
	return {"day": day, "kind": kind, "text": text, "a": a, "b": b}


static func sanitize(raw: Variant) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for value in (raw as Array):
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		var text := String(entry.get("text", ""))
		if text == "":
			continue
		var kind := String(entry.get("kind", "jianghu"))
		if not KINDS.has(kind):
			kind = "jianghu"
		out.append(_entry(clampi(int(entry.get("day", 0)), 0, 99999), kind, text,
			String(entry.get("a", "")), String(entry.get("b", ""))))
	while out.size() > CAP:
		out.pop_front()
	return out


## One more event, remembered. Returns the new ledger; the
## caller's array is not mutated.
static func record(entries: Array, day: int, kind: String, text: String,
		a: String = "", b: String = "") -> Array:
	var next := sanitize(entries)
	if text == "":
		return next
	next.append(_entry(day, kind if KINDS.has(kind) else "jianghu", text, a, b))
	while next.size() > CAP:
		next.pop_front()
	return next


## A settle's worth of events at once, oldest first — the
## shape SectWorld's notices arrive in.
static func record_many(entries: Array, day: int, notices: Array) -> Array:
	var next := sanitize(entries)
	for value in notices:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var notice: Dictionary = value
		var text := String(notice.get("text", ""))
		if text == "":
			continue
		var kind := String(notice.get("kind", "jianghu"))
		next.append(_entry(int(notice.get("day", day)), kind if KINDS.has(kind) else "jianghu",
			text, String(notice.get("a", "")), String(notice.get("b", ""))))
	while next.size() > CAP:
		next.pop_front()
	return next


## The freshest entries, newest first.
static func recent(entries: Array, count: int) -> Array:
	var clean := sanitize(entries)
	var out: Array = []
	var i := clean.size() - 1
	while i >= 0 and out.size() < count:
		out.append(clean[i])
		i -= 1
	return out


## What a townsfolk makes of one entry: a remark in the sim's
## own terms, built from the names the entry carries. Kinds
## with no template — and entries missing their names — fall
## back to the sim's own sentence, which was always fit to
## repeat.
static func gossip_line(entry: Dictionary) -> String:
	var kind := String(entry.get("kind", ""))
	var a := String(entry.get("a", ""))
	var b := String(entry.get("b", ""))
	var text := String(entry.get("text", ""))
	if a == "" or text == "":
		return text
	match kind:
		"war":
			if b != "":
				return "They say %s and %s are at open war now — the roads feel it." % [a, b]
		"feud":
			if b != "":
				return "Bad blood between %s and %s, they say — a feud, fresh-bled." % [a, b]
		"truce":
			if b != "":
				return "%s and %s have called a truce, word is. For now." % [a, b]
		"fallen":
			if b != "":
				return "Heard? %s fell to %s. Its gate stands empty." % [a, b]
			return "Heard? %s has fallen. Its gate stands empty." % a
		"held":
			if b != "":
				return "%s broke against the walls of %s, they say — and the gate stands." % [a, b]
		"pact":
			if b != "":
				return "%s and %s have sworn a pact, word is. Strong houses hold together." % [a, b]
		"assassination":
			if b != "":
				return "An elder of %s was murdered, they whisper — and the whisper names %s." % [a, b]
			return "An elder of %s was murdered, they whisper. No name is spoken." % a
		"work":
			if b != "":
				return "%s has raised a %s, they say. Surplus, spent on stone." % [a, b]
	return text


## The freshest talk in the world: gossip lines for the newest
## entries, freshest first, ready to join a speaker's leads.
static func gossip_candidates(entries: Array, count: int = 3) -> Array:
	var out: Array = []
	for entry in recent(entries, count):
		var line := gossip_line(entry)
		if line != "":
			out.append(line)
	return out

class_name Travellers
extends RefCounted
## The roaming pool (Open-World W6).
##
## No NPC ever travelled between settlements: the world's people
## were born in a plaza and died in it. Travellers walk the road
## graph — one edge each, end to end and back, on legs timed by
## the road's length. Their positions are DERIVED from the seed,
## their index, and the clock, like everything else in this
## world: nothing about them is saved, and a body exists only
## while the player is near enough to meet it.

const POOL := 6


## The edge a traveller walks, a streamed pick from the graph's
## edges in their stable (a, b) order.
static func route_for(graph_data: Dictionary, seed_value: int, index: int) -> Dictionary:
	var edges: Array = (graph_data.get("edges", []) as Array).duplicate()
	edges.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ka := String(a["a"]) + "|" + String(a["b"])
		var kb := String(b["a"]) + "|" + String(b["b"])
		return ka < kb)
	if edges.is_empty():
		return {}
	var r := Rng.stream_from(seed_value, "traveller", index)
	return edges[r.randi_range(0, edges.size() - 1)]


## Where a traveller stands at a given hour, and which end of
## the road they are walking toward. Legs last the road's travel
## hours (never under two), and each traveller keeps their own
## phase so the pool does not march in step.
static func position_on(edge: Dictionary, graph_data: Dictionary, day: int, hour: float, index: int) -> Dictionary:
	var nodes: Dictionary = graph_data.get("nodes", {})
	var a: Dictionary = nodes.get(String(edge.get("a", "")), {})
	var b: Dictionary = nodes.get(String(edge.get("b", "")), {})
	if a.is_empty() or b.is_empty():
		return {}
	var leg := maxf(2.0, Travel.hours_for(float(edge.get("length", 0.0))))
	var cycle := leg * 2.0
	var t := fmod(float(maxi(day - 1, 0)) * 24.0 + hour + float(index) * 4.0, cycle)
	var frac := t / leg if t < leg else 2.0 - t / leg
	return {
		"position": (a["position"] as Vector2).lerp(b["position"], frac),
		"heading": b["position"] if t < leg else a["position"],
	}

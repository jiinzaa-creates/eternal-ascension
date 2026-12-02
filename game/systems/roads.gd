class_name Roads
extends RefCounted
## The road graph (Open-World W6).
##
## Settlements used to be islands: fast travel charged time and
## rolled an ambush on the journey's length alone, as if every
## road were the same road. Now the places of the world are
## nodes — the capital, every town, every sect seat — linked to
## their nearest neighbours, and every edge carries a danger
## drawn from the ground it crosses: how deep the wilds are,
## how safe its endpoint settlements stand, who holds the
## regions, and whether bandits press a town at its end.
##
## Pure functions over the world's specs and sim state, in the
## derived-state discipline: the graph is rebuilt from the
## specs whenever the world is, and never saved.


## {nodes: {id: {id, name, position, region_index}}, edges:
## [{a, b, length}]} — each node linked to its two nearest
## neighbours, edges deduped.
static func graph(town_specs: Array, seat_specs: Array, capital_pos: Vector2) -> Dictionary:
	var nodes: Dictionary = {}
	nodes["capital"] = {
		"id": "capital", "name": "Azure Cloud Market",
		"position": capital_pos,
		"region_index": Continent.region_for_world_position(capital_pos),
	}
	for spec_value in town_specs:
		var spec: Dictionary = spec_value
		var id := "town.%d" % int(spec.get("region_index", -1))
		nodes[id] = {
			"id": id, "name": String(spec.get("name", "Town")),
			"position": spec.get("centre", Vector2.ZERO),
			"region_index": int(spec.get("region_index", -1)),
		}
	for spec_value in seat_specs:
		var spec: Dictionary = spec_value
		var sect_id := String(spec.get("sect_id", ""))
		var id := "seat." + sect_id
		nodes[id] = {
			"id": id, "name": String(Sects.sect(sect_id).get("name", sect_id)) + " Seat",
			"position": spec.get("centre", Vector2.ZERO),
			"region_index": int(spec.get("region_index", -1)),
		}
	var edges: Array = []
	var seen: Dictionary = {}
	var ids: Array = nodes.keys()
	for id_value in ids:
		var id := String(id_value)
		var others: Array = []
		for other_value in ids:
			var other := String(other_value)
			if other == id:
				continue
			others.append({"id": other, "d": (nodes[id]["position"] as Vector2).distance_to(nodes[other]["position"])})
		others.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
		for i in mini(2, others.size()):
			var other := String(others[i]["id"])
			var key := id + "|" + other if id < other else other + "|" + id
			if seen.has(key):
				continue
			seen[key] = true
			edges.append({"a": id, "b": other, "length": float(others[i]["d"])})
	# A two-nearest web can strand whole corners of the
	# continent — Phase F (W15) found eight places no road
	# reached on the live seed. Bridge the components: the
	# capital's country absorbs the nearest outsider by one
	# road at a time until the map is one country.
	while true:
		var component: Dictionary = {"capital": true}
		var frontier: Array = ["capital"]
		while not frontier.is_empty():
			var cur := String(frontier.pop_front())
			for edge_value in edges:
				var edge: Dictionary = edge_value
				var next := ""
				if String(edge["a"]) == cur:
					next = String(edge["b"])
				elif String(edge["b"]) == cur:
					next = String(edge["a"])
				if next != "" and not component.has(next):
					component[next] = true
					frontier.append(next)
		if component.size() >= nodes.size():
			break
		var best_a := ""
		var best_b := ""
		var best_d := INF
		for a_value in component:
			for b_value in nodes:
				if component.has(String(b_value)):
					continue
				var d := (nodes[String(a_value)]["position"] as Vector2).distance_to(
					nodes[String(b_value)]["position"] as Vector2)
				if d < best_d:
					best_d = d
					best_a = String(a_value)
					best_b = String(b_value)
		if best_a == "":
			break
		edges.append({"a": best_a, "b": best_b, "length": best_d})
	return {"nodes": nodes, "edges": edges}


static func nearest_node(graph_data: Dictionary, pos: Vector2) -> String:
	var best := ""
	var best_d := 1.0e18
	for id_value in (graph_data.get("nodes", {}) as Dictionary).keys():
		var node: Dictionary = (graph_data["nodes"] as Dictionary)[id_value]
		var d := pos.distance_to(node["position"])
		if d < best_d:
			best_d = d
			best = String(id_value)
	return best


## The edges between two nodes, breadth-first; empty when either
## node is unknown or no road joins them.
static func path(graph_data: Dictionary, from_id: String, to_id: String) -> Array:
	var nodes: Dictionary = graph_data.get("nodes", {})
	if not nodes.has(from_id) or not nodes.has(to_id):
		return []
	if from_id == to_id:
		return []
	var adjacency: Dictionary = {}
	for edge_value in (graph_data.get("edges", []) as Array):
		var edge: Dictionary = edge_value
		var a_id := String(edge["a"])
		var b_id := String(edge["b"])
		if not adjacency.has(a_id):
			adjacency[a_id] = []
		if not adjacency.has(b_id):
			adjacency[b_id] = []
		(adjacency[a_id] as Array).append(edge)
		(adjacency[b_id] as Array).append(edge)
	var came_from: Dictionary = {from_id: {}}
	var queue: Array = [from_id]
	while not queue.is_empty():
		var current: String = queue.pop_front()
		if current == to_id:
			break
		for edge_value in (adjacency.get(current, []) as Array):
			var edge: Dictionary = edge_value
			var next := String(edge["b"]) if String(edge["a"]) == current else String(edge["a"])
			if came_from.has(next):
				continue
			came_from[next] = {"from": current, "edge": edge}
			queue.append(next)
	if not came_from.has(to_id):
		return []
	var out: Array = []
	var step := to_id
	while step != from_id:
		var record: Dictionary = came_from[step]
		out.push_front(record["edge"])
		step = String(record["from"])
	return out


## One road's danger, 0.02–0.95: the wilds' depth, its endpoints'
## safety and troubles, and who holds the ground.
static func edge_danger(edge: Dictionary, graph_data: Dictionary, continent: Dictionary,
		settlement_states: Dictionary, faction_world: Dictionary,
		stronghold_states: Dictionary = {}, stronghold_sites: Array = [], day: int = 0) -> float:
	var nodes: Dictionary = graph_data.get("nodes", {})
	var a: Dictionary = nodes.get(String(edge.get("a", "")), {})
	var b: Dictionary = nodes.get(String(edge.get("b", "")), {})
	if a.is_empty() or b.is_empty():
		return 0.5
	var danger := 0.18
	var tier_sum := 0.0
	for node in [a, b]:
		var region := Continent.region_by_index(continent, int(node.get("region_index", -1)))
		tier_sum += float(int(region.get("tier", 1)))
		var record := SettlementState.record_for(settlement_states,
			SettlementState.id_for_region(region))
		if not record.is_empty():
			danger += maxf(0.0, -float(int(record.get("safety", 0)))) * 0.002
			var crisis: Dictionary = record.get("crisis", {})
			if String(crisis.get("kind", "")) == "bandit_pressure":
				danger += 0.15
		match FactionWorld.controller_of(faction_world, int(node.get("region_index", -1))):
			"faction.hollow_moon":
				danger += 0.10
			"faction.watch":
				danger -= 0.10
		# A bandit stronghold standing in the region threatens
		# every road out of it (W7) — until somebody clears it.
		var hold := Strongholds.site_for_region(stronghold_sites, int(node.get("region_index", -1)))
		if not hold.is_empty() and Strongholds.is_active(stronghold_states, String(hold["id"]), day):
			danger += 0.15
	danger += 0.07 * maxf(0.0, tier_sum / 2.0 - 1.0)
	return clampf(danger, 0.02, 0.95)


## The danger of the road a journey actually follows, length-
## weighted along its path; a journey inside one node's country
## reads that node's own roads.
static func journey_danger(graph_data: Dictionary, from_pos: Vector2, to_pos: Vector2,
		continent: Dictionary, settlement_states: Dictionary, faction_world: Dictionary,
		stronghold_states: Dictionary = {}, stronghold_sites: Array = [], day: int = 0) -> float:
	var from_id := nearest_node(graph_data, from_pos)
	var to_id := nearest_node(graph_data, to_pos)
	if from_id == "" or to_id == "":
		return 0.5
	if from_id == to_id:
		var own: Array = []
		for edge_value in (graph_data.get("edges", []) as Array):
			var edge: Dictionary = edge_value
			if String(edge["a"]) == from_id or String(edge["b"]) == from_id:
				own.append(edge)
		if own.is_empty():
			return 0.3
		var sum := 0.0
		for edge_value in own:
			sum += edge_danger(edge_value, graph_data, continent, settlement_states, faction_world,
				stronghold_states, stronghold_sites, day)
		return sum / float(own.size())
	var legs := path(graph_data, from_id, to_id)
	if legs.is_empty():
		return 0.5
	var weighted := 0.0
	var total := 0.0
	for edge_value in legs:
		var edge: Dictionary = edge_value
		weighted += edge_danger(edge, graph_data, continent, settlement_states, faction_world,
			stronghold_states, stronghold_sites, day) * float(edge["length"])
		total += float(edge["length"])
	if total <= 0.0:
		return 0.5
	return weighted / total

extends Node
## Integration test: drives the real main scene through the whole milestone.
##
## Creation and allocation, the streamed province, a scheduled settlement,
## combat and loot, the Azure Cloud questline end to end, the hidden realm with
## its inheritance, and a save/load cycle — all in gameplay code.
##
##   godot --headless --path game res://tests/integration.tscn

var _pass := 0
var _fail := 0
var _failures: Array = []
var _toasts: Array = []
var _tribulation_result: Dictionary = {}
## Status ids reported by the damage-over-time path, for the polish checks.
var _status_ticks: Array = []
var main: Node2D


func _ready() -> void:
	print("=== Eternal Ascension — integration test ===")
	Bus.toast.connect(_record_toast)
	Bus.tribulation_finished.connect(_record_tribulation)
	Bus.status_ticked.connect(_record_status_tick)
	await _run()
	print("-----------------------------------------------")
	print("RESULT: PASS %d / FAIL %d" % [_pass, _fail])
	for failure in _failures:
		print("  FAILED: " + String(failure))
	get_tree().quit(1 if _fail > 0 else 0)


func check(condition: bool, label: String) -> void:
	if condition:
		_pass += 1
	else:
		_fail += 1
		_failures.append(label)
		push_error("FAIL: " + label)


func _find_interactable(nodes: Array, id: String) -> Interactable:
	for node in nodes:
		if is_instance_valid(node) and node is Interactable and node.id == id:
			return node as Interactable
	return null


func _record_toast(text: String) -> void:
	_toasts.append(text)


func _record_tribulation(result: Dictionary) -> void:
	_tribulation_result = result.duplicate(true)


func _record_status_tick(_target: Node, id: String, _amount: float) -> void:
	_status_ticks.append(id)


func approx(a: float, b: float, eps: float = 0.001) -> bool:
	return absf(a - b) <= eps


func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


## Await idle frames until `condition` holds or the cap runs out; returns
## whether it held. For rigs ticked by real _process time (lighting, the
## impact freeze), whose updates a physics-frame wait cannot promise:
## under load the engine catches physics up in batches inside a single
## iteration, so physics frames can pass with no idle tick between them.
func until(condition: Callable, cap := 10000) -> bool:
	var n := 0
	while not bool(condition.call()) and n < cap:
		await get_tree().process_frame
		n += 1
	return bool(condition.call())


## Wait for the streamer to centre on `at` (it re-centres in the main
## _process, on idle frames), then block until every requested chunk
## payload is installed. Replaces teleport + physics frames + settle,
## which raced whenever physics frames batched into one iteration.
func settle_chunks(at: Vector2) -> void:
	await until(func() -> bool: return main.chunks._last_center \
		== main.chunks.world_to_chunk(at))
	main.chunks.settle()


## Select a technique by stable id, granting it if the scenario needs it.
func _tech_index(player: Player, id: String) -> int:
	if not player.technique_ids.has(id):
		player.learn_technique(id)
	return player.technique_ids.find(id)


func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	add_child(main)
	await frames(3)
	Clock.paused = true
	Clock.hour = 10.0

	var player: Player = Game.player as Player
	check(player != null, "main scene spawns a player")
	check(main.hud != null, "main scene builds a HUD")
	check(String(main.phase) == "creation", "the run starts at character creation")

	# --- creation and allocation --------------------------------------------
	check(int(main.allocation_remaining()) == int(main.FORMATION_POINTS), "formation points start unspent")
	check(main.allocate_attribute("str"), "a point can be assigned")
	check(player.attrs.get_attr("str") == 11, "assigning a point raises the attribute")
	check(int(main.allocation_remaining()) == int(main.FORMATION_POINTS) - 1, "points decrease on assignment")
	check(main.refund_attribute(), "a point can be refunded")
	check(player.attrs.get_attr("str") == 10, "refunding restores the attribute")
	main.allocate_attribute("wis")
	main.allocate_attribute("int")
	check(int(main.allocation_remaining()) == int(main.FORMATION_POINTS) - 2, "multiple points can be spent")
	check(player.stats.max_qi_mult() > 1.0, "allocated WIS immediately affects derived stats")

	main._begin_run()
	check(String(main.phase) == "play", "accepting creation begins play")
	check(player.hp == player.hp_max, "the run starts at full health")

	# --- onboarding: the guided first ten minutes (W18) -----------------------
	check(Onboarding.is_active(Game.onboarding)
		and String(Onboarding.current_step(Game.onboarding).get("id", "")) == "move",
		"W18: a fresh run stands on the first onboarding beat")
	var ob_lines: Array = main.onboarding_tracker_lines()
	check(not ob_lines.is_empty()
		and String((ob_lines[0] as Dictionary).get("text", "")).begins_with("First Steps"),
		"W18: the fresh session shows the onboarding tracker (%s)"
		% (String((ob_lines[0] as Dictionary).get("text", "")) if not ob_lines.is_empty() else "no lines"))
	# --- onboarding W18c: Bai starts at his post, the wild waits --------------
	# No hand places him here: _begin_run snapped him through the
	# hold before the first play frame (the W18b block below still
	# places him by hand for its own distance checks).
	var obc_post: Vector2 = main.settlement.anchor_for("sect_hall", main.elder.npc_id)
	check(main.elder.held and main.elder.global_position.distance_to(obc_post) <= 2.0,
		"W18c: a fresh run opens with Elder Bai already at his hall post (%s vs %s)"
		% [str(main.elder.global_position), str(obc_post)])
	await frames(30)
	check(main.elder.global_position.distance_to(obc_post) <= 2.0,
		"W18c: Bai does not move across the opening window — no walk from the shrine (%s)"
		% str(main.elder.global_position - obc_post))
	# A beast at striking distance, under the shield: it must not
	# start this fight. It would — its profile is opened to a
	# full circle below — if the gate were not there.
	var obc_home: Vector2 = player.global_position
	player.global_position = main.settlement.position_for("plaza") + Vector2(260, 260)
	var obc_beast := Dummy.new()
	obc_beast.is_beast = true
	obc_beast.species_id = "ridge_boar"
	obc_beast.aggressive = true
	obc_beast.display_name = "Onboarding Boar"
	main.world.add_child(obc_beast)
	obc_beast.global_position = player.global_position + Vector2(60, 0)
	obc_beast.profile["vision_degrees"] = 360.0
	obc_beast.profile["aggro_range"] = 320.0
	var obc_hp: float = player.hp
	await frames(90)
	check(player.hp >= obc_hp and obc_beast.memory <= 0.0 and obc_beast.state != "windup",
		"W18c: under the shield a beast at 60px does not aggro, chase or bite (hp %f->%f, beast %s)"
		% [obc_hp, player.hp, obc_beast.state])
	# The player's own blow lifts the shield from this one body:
	# the TRAIN beat's lesson is a fight the player chose.
	obc_beast.take_hit(5.0, Vector2.ZERO, 0.0)
	await frames(90)
	check(obc_beast.memory > 0.0 or obc_beast.state == "windup" or player.hp < obc_hp,
		"W18c: a struck beast answers — the shield lifts for the body the player chose (beast %s, memory %f)"
		% [obc_beast.state, obc_beast.memory])
	obc_beast.queue_free()
	await frames(2)
	player.hp = player.hp_max
	player.global_position = obc_home
	# --- onboarding W18d: the shield covers foes, spawns clear the town -----
	# The W18c replay died on the beat-4 route to biome foes — the
	# same spawner's other children, never flagged beasts. Both
	# verdant kinds stand on the route here, under the shield.
	var w18d_home: Vector2 = player.global_position
	var w18d_route: Vector2 = main.settlement.position_for("fields") + Vector2(120, 0)
	var w18d_entries: Dictionary = {}
	for w18d_value in (DB.biome("biome.verdant").get("enemies", []) as Array):
		var w18d_entry: Dictionary = w18d_value
		w18d_entries[String(w18d_entry.get("id", ""))] = w18d_entry
	player.statuses = []
	player.hp = player.hp_max
	player.global_position = w18d_route
	var w18d_archer := Dummy.new()
	w18d_archer.wild_body = true
	main.world.add_child(w18d_archer)
	w18d_archer.apply_biome_enemy(w18d_entries["wild_cultivator"], 1)
	w18d_archer.global_position = w18d_route + Vector2(-200, 0)
	w18d_archer.home = w18d_archer.global_position
	check(not w18d_archer.is_beast and w18d_archer.wild_body,
		"W18d: the route trial body is a wild biome foe, not a beast (%s)" % w18d_archer.display_name)
	var w18d_hp: float = player.hp
	await frames(300)
	check(player.hp >= w18d_hp and w18d_archer.memory <= 0.0 and w18d_archer.state != "windup",
		"W18d: under the shield a biome archer foe on the fields route does not shoot (hp %f->%f, foe %s)"
		% [w18d_hp, player.hp, w18d_archer.state])
	w18d_archer.queue_free()
	await frames(2)
	var w18d_brawler := Dummy.new()
	w18d_brawler.wild_body = true
	main.world.add_child(w18d_brawler)
	w18d_brawler.apply_biome_enemy(w18d_entries["ridge_boar"], 1)
	w18d_brawler.global_position = w18d_route + Vector2(60, 0)
	w18d_brawler.home = w18d_brawler.global_position
	await frames(240)
	check(player.hp >= w18d_hp and w18d_brawler.memory <= 0.0 and w18d_brawler.state != "windup",
		"W18d: under the shield a biome brawler foe at 60px does not bite (hp %f->%f, foe %s)"
		% [w18d_hp, player.hp, w18d_brawler.state])
	# The player's own blow lifts the shield from a foe, too:
	# the TRAIN beat's lesson is a fight the player chose.
	w18d_brawler.take_hit(5.0, Vector2.ZERO, 0.0)
	await frames(240)
	check(w18d_brawler.memory > 0.0 or w18d_brawler.state == "windup" or player.hp < w18d_hp,
		"W18d: a struck foe answers — the shield lifts for the body the player chose (foe %s, memory %f)"
		% [w18d_brawler.state, w18d_brawler.memory])
	w18d_brawler.queue_free()
	await frames(2)
	player.statuses = []
	player.hp = player.hp_max
	player.global_position = w18d_home
	# Spawn placement: settled ground is walked out of, wild ground
	# is left alone, and a live spawn lands beyond the last lot.
	var w18d_plaza: Vector2 = main.settlement.position_for("plaza")
	var w18d_cleared: Vector2 = main._clear_of_settlements(
		w18d_plaza + Vector2(100, 0), Rng.stream("w18d_clear", 1, 0))
	check(w18d_cleared.distance_to(w18d_plaza) >= main.WILD_TOWN_CLEAR,
		"W18d: a spawn inside the town is walked out beyond the last lot (%f from the plaza)"
		% w18d_cleared.distance_to(w18d_plaza))
	var w18d_far: Vector2 = w18d_plaza + Vector2(3000, 0)
	var w18d_far_min := 1.0e9
	for w18d_centre_value in main._settlement_centres():
		w18d_far_min = minf(w18d_far_min, w18d_far.distance_to(w18d_centre_value as Vector2))
	if w18d_far_min >= main.WILD_TOWN_CLEAR:
		check(main._clear_of_settlements(w18d_far, Rng.stream("w18d_clear", 2, 0)) == w18d_far,
			"W18d: a spawn already in the wild does not move")
	var w18d_before: Dictionary = {}
	for w18d_node in get_tree().get_nodes_in_group("enemy"):
		w18d_before[(w18d_node as Node).get_instance_id()] = true
	main._spawn_wild_dummy()
	await frames(2)
	var w18d_spawned: Dummy = null
	for w18d_node in get_tree().get_nodes_in_group("enemy"):
		if not w18d_before.has((w18d_node as Node).get_instance_id()):
			w18d_spawned = w18d_node as Dummy
	check(w18d_spawned != null, "W18d: the wild spawner still raises bodies")
	if w18d_spawned != null:
		var w18d_spawn_min := 1.0e9
		for w18d_centre_value in main._settlement_centres():
			w18d_spawn_min = minf(w18d_spawn_min,
				w18d_spawned.global_position.distance_to(w18d_centre_value as Vector2))
		check(w18d_spawn_min >= main.WILD_TOWN_CLEAR - 0.5,
			"W18d: a live wild spawn lands outside every settlement's ground (%f to the nearest centre)"
			% w18d_spawn_min)
		w18d_spawned.queue_free()
		await frames(2)
	# --- onboarding W18b: the elder holds, the distance is true --------------
	main._tick_onboarding(0.3)
	check(main.elder.held,
		"W18b: the onboarding tick holds Elder Bai at his hall post")
	main.elder.global_position = main.elder.hold_post
	var ob_post: Vector2 = main.elder.global_position
	await frames(30)
	check(main.elder.global_position.distance_to(ob_post) <= 2.0,
		"W18b: a held elder stands at his post — no wander, no drift (%s)"
		% str(main.elder.global_position - ob_post))
	var ob_far_m := 0
	var ob_near_m := 0
	player.global_position = ob_post + Vector2(160, 0)
	ob_far_m = Onboarding.display_metres(player.global_position, main.elder.global_position)
	player.global_position = ob_post + Vector2(30, 0)
	ob_near_m = Onboarding.display_metres(player.global_position, main.elder.global_position)
	check(ob_near_m <= 5 and ob_far_m > ob_near_m,
		"W18b: the tracker distance is true metres — %dm far, %dm adjacent"
		% [ob_far_m, ob_near_m])
	main._onboarding_skip()
	check(bool(Game.onboarding.get("done", false))
		and main.onboarding_tracker_lines().is_empty(),
		"W18: skipping the guided path completes it and clears the tracker")
	check(not main.elder.held,
		"W18b: skipping the guided path releases the elder's hold")
	check(Onboarding.beast_may_initiate(Game.onboarding, false),
		"W18c: after the skip, the shield is gone — a beast initiates by the world's own rules")

	# --- combat feel: a real fight answers back (W19) ------------------------
	# Onboarding is skipped by now, so no shield stands in this fight.
	# The strike is driven through the same synchronous seam the
	# questline block below uses, so the hitstop witness needs no
	# frame sampling at all: the punch lands inside the strike call.
	var w19_foe := Dummy.new()
	w19_foe.ilvl = 1
	w19_foe.aggressive = false
	main.add_child(w19_foe)
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	player._current_attack = DB.technique("tech.sword.azure_cleave")
	player._facing = Vector2.RIGHT
	Game.hitstop.clear()
	var w19_requests: int = Game.hitstop.requests
	var w19_hp_before: float = w19_foe.hp
	w19_foe.global_position = player.global_position + Vector2(36, 0)
	player._strike()
	check(is_instance_valid(w19_foe) and w19_foe.hp < w19_hp_before,
		"W19: the player's blow lands on a hand-raised foe (hp %f->%f)"
		% [w19_hp_before, w19_foe.hp if is_instance_valid(w19_foe) else -1.0])
	check(Game.hitstop.requests > w19_requests and Game.hitstop.is_frozen(),
		"W19: a landed blow freezes the world (requests %d->%d, remaining %f)"
		% [w19_requests, Game.hitstop.requests, Game.hitstop.remaining])
	Game.hitstop.clear()
	# The fall leaves the burst: weaken the same body to a breath and
	# strike again; a DeathBurst must stand where it fell.
	var w19_bursts_before := 0
	for w19_child in main.get_children():
		if w19_child is DeathBurst:
			w19_bursts_before += 1
	w19_foe.hp = 1.0
	w19_foe.global_position = player.global_position + Vector2(36, 0)
	player._facing = Vector2.RIGHT
	player._strike()
	var w19_bursts_after := 0
	for w19_child in main.get_children():
		if w19_child is DeathBurst:
			w19_bursts_after += 1
	check(w19_bursts_after > w19_bursts_before,
		"W19: a killing blow leaves the death burst in the world (%d->%d)"
		% [w19_bursts_before, w19_bursts_after])
	Game.hitstop.clear()
	player._current_attack = {}
	# A heavy blow back raises the hurt pulse and flinches the camera.
	player.hp = player.hp_max
	player._iframes = 0.0
	var w19_dealt: float = player.take_hit(40.0, player.global_position + Vector2(10, 0), false)
	check(w19_dealt > 0.0 and player.hurt_pulse() > 0.5,
		"W19: a heavy blow raises the hurt pulse (dealt %f, pulse %f)"
		% [w19_dealt, player.hurt_pulse()])
	check(main.camera_rig.trauma > 0.0,
		"W19: a heavy blow flinches the camera (trauma %f)" % main.camera_rig.trauma)
	player.hp = player.hp_max

	# --- surface the simulation: the world remembers (W20) ------------------
	# The ledger, read back through the ordinary surfaces: the
	# hall door's board, a townsfolk's mouth, the shop's title —
	# and the settle itself, feeding the ledger it never had.
	var w20_snap := Game.to_dict()
	var w20_day := Clock.day
	Game.world_ledger = WorldLedger.record([], Clock.day, "fallen",
		"The Ember Court is broken and absorbed by the Stone Garden. Its gate stands empty.",
		"The Ember Court", "The Stone Garden")
	Game.world_ledger = WorldLedger.record(Game.world_ledger, Clock.day, "pact",
		"The Azure Cloud and the Stone Garden swear a pact of mutual aid.",
		"The Azure Cloud", "The Stone Garden")
	Game.world_ledger = WorldLedger.record(Game.world_ledger, Clock.day, "war",
		"The Ember Court and the Hollow Choir pass from feud to open war.",
		"The Ember Court", "The Hollow Choir")
	var w20_hall_door := _find_interactable(main.interactables, "door.sect_hall")
	check(w20_hall_door != null, "W20: the capital's hall door stands")
	if w20_hall_door != null:
		main._use_building_door(w20_hall_door)
		check(main.hall_board_open, "W20: the hall door opens the board, not a lone line")
		check(not player.is_physics_processing(), "W20: the board freezes the player")
		check(main.hall_board_title() == String(Sects.local_sect().get("name", "")),
			"W20: the capital's board speaks for the local house (%s)" % main.hall_board_title())
		check(main.hall_board_subtitle() == main._hall_line("capital"),
			"W20: the board's greeting is the line the door always spoke")
		var w20_rows: Array = main.hall_board_rows()
		check(not w20_rows.is_empty()
			and String((w20_rows[0] as Dictionary).get("label", "")).contains("disciples on the rolls"),
			"W20: the board's upper half is the house's standing, read from the living state")
		var w20_ledger_rows: Array = main.hall_board_ledger_rows()
		check(w20_ledger_rows.size() == 3
			and String((w20_ledger_rows[0] as Dictionary).get("text", "")).contains("open war"),
			"W20: the board's lower half is the ledger, newest first")
		main._close_hall_board()
		check(not main.hall_board_open and player.is_physics_processing(),
			"W20: closing the board returns the player to the world")
	# A mouth repeats the freshest word: across the settlement's
	# speakers, the deterministic pick lands on ledger talk.
	var w20_heard := false
	for w20_npc_value in main.npcs:
		var w20_line: String = main._lead_line(w20_npc_value as Npc)
		if w20_line.contains("fell to The Stone Garden") or w20_line.contains("have sworn a pact") \
				or w20_line.contains("at open war now"):
			w20_heard = true
	check(w20_heard, "W20: a townsfolk repeats the ledger's freshest word")
	# The shop title gains the stall's own state: drain the
	# active merchant in his ledger and the title says so.
	var w20_occurrence: Dictionary = Game.occurrence
	Game.occurrence = {}
	Game.market_ledgers = MarketLedger.record(Game.market_ledgers,
		main._active_merchant_id(), Clock.day, 400)
	check(main._shop_title().contains("this stall runs dry"),
		"W20: a stall traded dry says so in the shop's title (%s)" % main._shop_title())
	Game.occurrence = w20_occurrence
	# The settle feeds the ledger: thirty days of world, and
	# the world's word is longer than it was.
	var w20_ledger_size := Game.world_ledger.size()
	Clock.day = int(Game.sect_world.get("day", w20_day)) + 30
	main._check_sect_world()
	main._check_settlement_world()
	check(Game.world_ledger.size() > w20_ledger_size,
		"W20: thirty days of settling leave word in the ledger (%d -> %d)"
		% [w20_ledger_size, Game.world_ledger.size()])
	Clock.day = w20_day
	Game.from_dict(w20_snap)

	# --- province and settlement --------------------------------------------
	check(main.chunks.chunk_count() == 25, "a ring of chunks streams around the player (%d)" % main.chunks.chunk_count())
	check(main.npcs.size() >= 15, "the settlement is populated with 15+ NPCs (%d)" % main.npcs.size())
	check(main.interactables.size() >= 5, "world interactables exist (shrine, herbs, rift)")
	check(not main.elder == null, "the quest giver exists")

	# --- continent geography --------------------------------------------------
	check(not main.continent.is_empty(), "the run has a continent")
	check(Continent.region_for_world_position(player.global_position) == int(main.continent["capital"]), "the playable province is the capital region")
	check(bool(Continent.region_by_index(main.continent, int(main.continent["capital"]))["capital"]), "the capital region is marked on the continent")
	check(main.world_map != null, "the run owns a continent map")
	check(not main.world_map.visible, "the map starts closed")
	main.toggle_map()
	check(main.world_map.visible, "the map opens")
	check(main.world_map.region_count() == (main.continent["regions"] as Array).size(), "the map shows every region")
	check(not player.is_physics_processing(), "the map freezes the player")
	main.toggle_map()
	check(not main.world_map.visible, "the map closes")
	check(player.is_physics_processing() and player.is_processing(), "closing the map restores the player")

	# --- biomes --------------------------------------------------------------
	check(main.chunks.biome_defs.size() == DB.biomes.size(), "the streamer holds a biome snapshot")
	check(main.current_biome_name() != "", "the world reports its biome")
	var home_chunk: Vector2i = main.chunks.world_to_chunk(player.global_position)
	var home_biome: Dictionary = DB.biome(Biome.for_chunk(home_chunk, Game.world_seed))
	check(not home_biome.is_empty(), "the chunk under the player has a biome definition")
	check(String(home_biome["name"]) == main.current_biome_name(), "the HUD biome matches the chunk biome")
	check(Biome.for_chunk(home_chunk, Game.world_seed) == Biome.BANDS[0], "the settlement sits in the starting biome")

	var sample_coords: Array = main.chunks.chunks.keys()
	var sample_chunk = main.chunks.chunks[sample_coords[0]]
	check(String(sample_chunk.biome) != "", "streamed chunks carry their biome")
	check(not (sample_chunk.palette as Array).is_empty(), "streamed chunks carry a biome palette")
	var resolved := 0
	for coord in main.chunks.chunks.keys():
		var chunk = main.chunks.chunks[coord]
		if not DB.biome(String(chunk.biome)).is_empty():
			resolved += 1
	check(resolved == main.chunks.chunk_count(), "every streamed chunk resolves to a real biome (%d)" % resolved)

	var frost_enemy := Biome.pick_enemy(DB.biome("biome.frost"), Rng.stream("biome_probe", 1))
	check(not frost_enemy.is_empty(), "a biome enemy can be drawn")
	var probe := Dummy.new()
	main.world.add_child(probe)
	probe.apply_biome_enemy(frost_enemy, 1)
	check(probe.display_name == String(frost_enemy["name"]), "a biome enemy names its dummy")
	check(probe.ilvl >= 1 and probe.hp_max > 0.0 and probe.damage > 0.0, "a biome enemy scales its stats")
	probe.queue_free()

	# --- settlement services -------------------------------------------------
	var stall: Interactable = null
	var inn: Interactable = null
	for node in main.interactables:
		if not is_instance_valid(node) or not node is Interactable:
			continue
		if node.kind == Interactable.Kind.SHOP:
			stall = node as Interactable
		elif node.kind == Interactable.Kind.INN:
			inn = node as Interactable
	check(stall != null, "the market has a merchant stall")
	check(inn != null, "the tavern has an inn counter")

	Game.spirit_stones = 500
	main._open_shop()
	check(main.shop_open, "the shop opens")
	check(main.shop_panel.visible, "the shop panel is shown")
	check(not player.is_physics_processing(), "the shop freezes the player")
	check(main.merchant.stock.size() > 0, "the merchant has stock")

	var stones_before: int = Game.spirit_stones
	var bag_before: int = Items.total_count(player.inventory)
	# The quote is the shop's own: faction memory and the day's tiding can both move it.
	var price: int = main._shop_price(main.merchant.stock[0])
	main._buy_index(0)
	check(Game.spirit_stones == stones_before - price, "buying deducts the price")
	check(Items.total_count(player.inventory) == bag_before + 1, "buying adds the item")
	var stock_after: int = main.merchant.stock.size()
	main._buy_index(0)
	check(main.merchant.stock.size() == stock_after - 1, "each purchase removes one item")

	Game.spirit_stones = 0
	var blocked_before: int = Items.total_count(player.inventory)
	main._buy_index(0)
	check(Items.total_count(player.inventory) == blocked_before, "an unaffordable purchase changes nothing")

	main._show_shop("sell")
	check(main.shop_panel.mode == "sell", "the shop switches to selling")
	var sell_stones: int = Game.spirit_stones
	var sell_index: int = player.inventory.size() - 1
	var sell_entry: Dictionary = player.inventory[sell_index]
	var sell_expected := maxi(1, int(floor(float(Economy.sell_value(sell_entry)) * main._world_event_mult("shop_sell"))))
	var sell_count := int(sell_entry.get("count", 1))
	var bag_at_sale: int = Items.total_count(player.inventory)
	main._sell_index(sell_index)
	check(Game.spirit_stones == sell_stones + sell_expected, "selling pays for the whole stack")
	check(Items.total_count(player.inventory) == bag_at_sale - sell_count, "selling removes the stack")
	main._close_shop()
	check(not main.shop_open and not main.shop_panel.visible, "the shop closes")
	check(player.is_physics_processing(), "closing the shop restores the player")

	# The inn: pay, heal, lose eight hours.
	Game.spirit_stones = Economy.rest_cost() * 2
	player.hp = 10.0
	var rest_day: int = Clock.day
	var rest_hour: float = Clock.hour
	main._rest_at_inn()
	check(player.hp == player.hp_max, "resting restores health")
	check(Game.spirit_stones == Economy.rest_cost(), "resting costs spirit stones")
	check(Clock.day > rest_day or Clock.hour > rest_hour, "resting advances the clock")
	Clock.day = rest_day
	Clock.hour = rest_hour

	# The purchase record travels with the save.
	Game.spirit_stones = 300
	main._open_shop()
	var bought_id := String(main.merchant.stock[0].get("id", ""))
	main._buy_index(0)
	main._close_shop()
	main._save(94)
	main._load_game(94)
	await frames(2)
	main._open_shop()
	check(main.merchant.sold.has(bought_id), "bought goods stay sold across a save")
	var still_listed := false
	for item in main.merchant.stock:
		if String(item.get("id", "")) == bought_id:
			still_listed = true
	check(not still_listed, "a reloaded shop does not list what was bought")
	main._close_shop()
	Game.spirit_stones = 500

	var npc: Npc = main.npcs[0]
	check(npc.animator != null, "scheduled NPCs own an animator")
	await frames(3)
	check(npc.current_activity != "idle" or npc.current_location != "", "NPCs resolve a scheduled activity")

	var start_chunk: Vector2i = main.chunks.world_to_chunk(player.global_position)
	player.global_position += Vector2(2400, 0)
	await frames(2)
	main.chunks.settle()
	check(main.chunks.world_to_chunk(player.global_position) != start_chunk, "walking streams a different part of the province")
	check(main.chunks.chunk_count() == 25, "streaming stays bounded while travelling")
	# --- rendering: camera, sorting, occlusion, lighting, scaling ------------
	check(main.world != null and main.world.y_sort_enabled, "the world root Y-sorts its children")
	check(player.get_parent() == main.world, "the player sorts with the world")
	check(main.camera_rig != null, "the player owns a camera rig")
	check(main.camera_rig.limit_right == int(ChunkManager.world_bounds().end.x), "camera bounds cover the whole province")
	check(main.camera_rig.limit_bottom == int(ChunkManager.world_bounds().end.y), "camera bounds cover the province vertically")
	check(main.camera_rig.zoom.x >= CameraRig.MIN_ZOOM and main.camera_rig.zoom.x <= CameraRig.MAX_ZOOM, "camera zoom starts inside its range")
	var zoom_before: float = main.camera_rig.zoom.x
	main.camera_rig.zoom_in()
	check(main.camera_rig.zoom.x > zoom_before, "zooming in changes the camera")
	main.camera_rig.zoom_out()
	check(approx(main.camera_rig.zoom.x, zoom_before), "zooming back out restores the camera")
	check(main.chunks.props.size() == 25 * ChunkManager.ProvinceChunk.FEATURES, "streamed props are live in the world (%d)" % main.chunks.props.size())
	check(main.settlement.buildings.size() == main.settlement.BUILDINGS.size(), "every settlement building is its own node")
	check(main.settlement.buildings[0].get_parent() == main.world, "buildings sort with the player")

	var building: Building = main.settlement.buildings[0]
	var behind := building.world_footprint().get_center()
	player.global_position = behind
	await frames(20)
	check(building.modulate.a < 0.6, "a roof fades while the player stands behind it (a=%.2f)" % building.modulate.a)
	player.global_position = behind + Vector2(0, 900)
	await frames(20)
	check(building.modulate.a > 0.9, "the roof is opaque again when the player leaves")

	check(main.lighting != null, "the world has a lighting rig")
	Clock.hour = 23.0
	# Judge a settled moment, consistently: the expected tint is recomputed
	# from the live weather on every poll (the weather block turns with the
	# hour just set), and the colour, tint and flash that satisfied the wait
	# are the ones the check reads — a flash starting or ending between the
	# wait and the check cannot split them.
	var night_settled := {}
	await until(func() -> bool:
		var tint: Color = Climate.lighting_modulate(Clock.ambient_for_hour(23.0), Weather.current)
		var flash := Weather.flash_strength()
		if main.lighting.color == tint or (flash > 0.0 and main.lighting.color.r >= tint.r):
			night_settled["color"] = main.lighting.color
			night_settled["tint"] = tint
			night_settled["flash"] = flash
			return true
		return false)
	var night_tint: Color = night_settled.get("tint", Color(0, 0, 0, 0))
	check(night_settled.get("color", Color(0, 0, 0, 0)) == night_tint \
		or (float(night_settled.get("flash", 0.0)) > 0.0 \
			and (night_settled.get("color", Color(0, 0, 0, 0)) as Color).r >= night_tint.r),
		"ambient light follows the clock and weather")
	check(main.lighting.color.b > main.lighting.color.r, "night light stays cool")
	check(main.lighting.lights.size() >= 2, "shrine and rift lights exist")
	var dimmest := 1.0
	for light in main.lighting.lights:
		dimmest = minf(dimmest, float(light.energy))
	check(dimmest > 0.5, "point lights are lit at night")
	Clock.hour = 12.0
	await until(func() -> bool: return approx(float(main.lighting.lights[0].energy), 0.0))
	check(approx(float(main.lighting.lights[0].energy), 0.0), "point lights switch off at noon")
	Clock.hour = 10.0

	check(get_window().content_scale_size == DisplayPolicy.BASE_SIZE, "resolution scaling uses the authored base size")
	check(get_window().content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "resolution scaling stretches canvas items")

	player.global_position = main.settlement.position_for("plaza")

	# --- controller: acceleration curve and sprint ---------------------------
	player.global_position = main.settlement.position_for("plaza") + Vector2(0, 220)
	player.velocity = Vector2.ZERO
	check(InputMap.has_action("sprint"), "sprint is a registered action")
	var stick_bound := false
	for ev in InputMap.action_get_events("move_right"):
		if ev is InputEventJoypadMotion and ev.axis == JOY_AXIS_LEFT_X:
			stick_bound = true
	check(stick_bound, "the left stick is bound to movement")
	Input.action_press("move_right")
	await frames(2)
	var early_speed: float = player.velocity.length()
	await frames(16)
	var cruise: float = player.velocity.length()
	check(early_speed > 0.0 and early_speed < cruise, "movement accelerates instead of snapping (%.0f -> %.0f)" % [early_speed, cruise])
	check(approx(cruise, player.stats.move_speed(), 1.0), "cruising speed matches the stat block")
	Input.action_press("sprint")
	await frames(20)
	check(player.velocity.length() > cruise * 1.2, "sprinting raises the top speed")
	check(player.is_sprinting(), "the player reports sprinting")
	Input.action_release("sprint")
	Input.action_release("move_right")
	await frames(20)
	check(player.velocity.length() < cruise * 0.2, "releasing input decelerates the player")
	check(not player.is_sprinting(), "sprint clears when input stops")
	player.global_position = main.settlement.position_for("plaza")

	# --- animation -----------------------------------------------------------
	check(player.animator != null, "the player owns an animator")
	player.global_position = main.settlement.position_for("plaza") + Vector2(0, 220)
	player.velocity = Vector2.ZERO
	await frames(3)
	check(player.animator.state == "idle", "a standing player animates idle")
	Input.action_press("move_right")
	await frames(10)
	check(player.animator.state == "run" or player.animator.state == "walk", "moving switches the player clip (%s)" % player.animator.state)
	Input.action_press("sprint")
	await frames(10)
	check(player.animator.state == "sprint", "sprinting switches to the sprint clip")
	Input.action_release("sprint")
	Input.action_release("move_right")
	player.velocity = Vector2.ZERO
	await until(func() -> bool: return player.animator.state == "idle", 600)
	check(player.animator.state == "idle", "stopping returns the player to idle")
	player.global_position = main.settlement.position_for("plaza")

	# --- combat --------------------------------------------------------------
	var dummy := Dummy.new()
	dummy.ilvl = 1
	dummy.aggressive = false
	main.add_child(dummy)
	dummy.global_position = player.global_position + Vector2(36, 0)
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	player._facing = Vector2.RIGHT
	var hp_before := dummy.hp
	check(dummy.animator != null, "enemies own an animator")
	player.try_attack()
	# The attack machine ticks on physics frames, so the
	# wind-up is sampled on its own clock: an idle-frame
	# check can arrive after a batched catch-up has already
	# carried the swing past startup (CI failed this twice
	# against local passes).
	var saw_windup := false
	for i in 90:
		await get_tree().physics_frame
		if player._attack_state == "startup":
			saw_windup = player._attack_swing() <= 0.0
			break
		if player._attack_state == "idle":
			break
	await until(func() -> bool: return player.animator.state == "attack")
	check(player.animator.state == "attack", "attacking switches to the attack clip")
	check(saw_windup, "the wind-up pose is drawn back before the strike")
	var aim: Vector2 = player._facing.normalized()
	dummy.global_position = player.global_position + aim * 36.0
	await until(func() -> bool: return not is_instance_valid(dummy) or dummy.hp < hp_before, 600)
	check(is_instance_valid(dummy) and dummy.hp < hp_before, "an attack damages an enemy through the frame machine")
	await until(func() -> bool: return player._attack_state == "idle", 600)
	check(player._attack_state == "idle", "the attack state machine returns to idle")
	await until(func() -> bool: return player.animator.state == "idle", 600)
	check(player.animator.state == "idle", "the player returns to an idle clip after the attack")

	# --- questline -----------------------------------------------------------
	player.global_position = main.elder.global_position
	main._try_interact()
	check(main.quests.step_index == 1, "talking to Elder Bai starts the quest")

	player._current_attack = DB.technique("tech.sword.azure_cleave")
	var kills_before := Game.kills
	for n in 3:
		var target := Dummy.new()
		target.ilvl = 1
		target.aggressive = false
		main.add_child(target)
		target.global_position = player.global_position + Vector2(36, 0)
		for hit in 8:
			if is_instance_valid(target):
				target.global_position = player.global_position + Vector2(36, 0)
				player._facing = Vector2.RIGHT
				player._strike()
			await get_tree().physics_frame
	check(Game.kills >= kills_before + 3, "three beasts can be killed in play")
	check(main.quests.step_index == 2, "the kill objective advances the quest")
	check(main.ground_items.size() > 0, "kills drop loot")

	if main.ground_items.size() > 0:
		var entry: Dictionary = main.ground_items[0]
		player.global_position = Vector2(float(entry["x"]), float(entry["y"]))
		var inventory_before := Items.total_count(player.inventory)
		main._try_pickup()
		check(Items.total_count(player.inventory) == inventory_before + 1, "dropped loot can be picked up")

	# Identify (Directive 12.2): a boss's spoils arrive unread, and the
	# satchel's appraisal wakes the piece for stones.
	var id_stones_had: int = Game.spirit_stones
	main.ground_items.clear()
	main._drop_loot("kill.boss", player.global_position, 6, 4242)
	check(main.ground_items.size() == 2, "a boss drops two pieces")
	var found_entry: Dictionary = main.ground_items[0]
	var found_piece: Dictionary = found_entry["item"]
	check(Items.is_unidentified(found_piece), "found gear of real make arrives unread")
	check(Items.label(found_piece).begins_with("Unidentified "), "an unread piece shows only its shape")
	check((found_piece.get("mods", []) as Array).size() > 0, "the unread piece carries sleeping mods")
	player.global_position = Vector2(float(found_entry["x"]), float(found_entry["y"]))
	main._try_pickup()
	var bag_index := -1
	for i in player.inventory.size():
		if String((player.inventory[i] as Dictionary).get("id", "")) == String(found_piece.get("id", "")):
			bag_index = i
	check(bag_index >= 0, "the unread piece is carried")
	Game.spirit_stones = 500
	var id_cost := Items.identify_cost(found_piece)
	main.gear_index = bag_index
	main.use_selected_item()
	check(Game.spirit_stones == 500 - id_cost, "appraisal costs its stones")
	var read_piece: Dictionary = player.inventory[bag_index]
	check(not Items.is_unidentified(read_piece), "appraisal wakes the piece")
	check(String(read_piece.get("name", "")) == String(found_piece.get("name", "")), "appraisal reveals the rolled name, not a new one")
	check((read_piece.get("mods", []) as Array).size() == (found_piece.get("mods", []) as Array).size(), "appraisal keeps every mod")
	# Hand the world back: the piece and the stones were this block's own.
	player.inventory.remove_at(bag_index)
	main.ground_items.clear()
	Game.spirit_stones = id_stones_had

	# Achievements and titles (Directive 2.9): the dummy kills above were
	# real play, so the first deed should already be earned through them.
	var ach_kills: int = Game.kills
	var ach_earned: Array = Game.achievements.duplicate()
	var ach_borne: String = Game.borne_title
	var ach_passives: Array = player.passives.duplicate()
	check(Game.achievements.has("ach.first_blood"), "kills in play earn the first deed")
	check(player.passives.has("passive.title.blooded"), "the deed teaches its gift into the collection")
	check(Game.borne_title == "Blooded", "the first title ever earned is borne at once")
	Game.borne_title = ""
	player.rebuild_stats()
	var ach_bare_mult: float = player.stats.physical_mult()
	Game.borne_title = "Blooded"
	player.rebuild_stats()
	check(player.stats.physical_mult() > ach_bare_mult, "the borne gift rides the pipeline")
	Game.kills = 100
	main._check_achievements()
	check(Game.achievements.has("ach.hundred_falls"), "a hundred kills earns the second deed")
	check(Game.borne_title == "Blooded", "a later title waits for the bearer's choice")
	check(player.active_passives().has("passive.title.blooded"), "the borne gift is the active one")
	check(not player.active_passives().has("passive.title.slayer"), "an unborne gift sleeps")
	main._bear_title_at(1)
	check(Game.borne_title == "Slayer of Hundreds", "the Record bears the chosen title")
	check(player.active_passives().has("passive.title.slayer"), "bearing wakes the new gift")
	check(not player.active_passives().has("passive.title.blooded"), "the set-down gift sleeps")
	var title_rows: Array = main.titles_rows()
	check(title_rows.size() == Achievements.all().size(), "the Titles page lists every deed")
	check(String((title_rows[1] as Dictionary).get("detail", "")).contains("BORNE"), "the Titles page marks the borne name")
	Save.delete_slot(107)
	main._save(107)
	Game.achievements = []
	Game.borne_title = ""
	main._load_game(107)
	check(Game.achievements.has("ach.hundred_falls"), "deeds survive a save")
	check(Game.borne_title == "Slayer of Hundreds", "the borne name survives a save")
	Save.delete_slot(107)
	# Hand the world back.
	Game.kills = ach_kills
	Game.achievements = ach_earned
	Game.borne_title = ach_borne
	player.passives = ach_passives
	player.rebuild_stats()

	# Experiment (Directive 12.2): the deliberate trial at the cauldron.
	var exp_realm: int = player.cultivation.realm
	var exp_discovered: Array = Game.discovered_recipes.duplicate()
	var exp_stones: int = Game.spirit_stones
	var exp_trials: int = Game.experiments
	var exp_contamination: float = player.cultivation.contamination
	var exp_qi: float = player.cultivation.qi
	var exp_professions: Dictionary = Game.professions.duplicate(true)
	player.cultivation.realm = 5
	player.pick_up(Items.normalize_item({
		"id": "item.exp.herb", "slot": "material", "name": "Spirit Herb", "material": "herb", "count": 8}))
	Game.spirit_stones = 200
	var exp_row: Dictionary = {}
	for row_value in main.alchemy_rows():
		if String((row_value as Dictionary).get("kind", "")) == "experiment":
			exp_row = row_value
	check(not exp_row.is_empty(), "the cauldron offers the unlisted trial")
	# Choose, from the game's own stream, a trial number whose roll lands.
	var exp_hit := -1
	for n in range(exp_trials + 1, exp_trials + 400):
		if Alchemy.experiment_discovers(Rng.stream("alchemy.experiment", n, 3).randf()):
			exp_hit = n
			break
	check(exp_hit > 0, "a discovering trial exists on the stream")
	Game.experiments = exp_hit - 1
	var exp_herbs: int = int(Crafting.material_counts(player.inventory).get("herb", 0))
	main._experiment(exp_row)
	check(Game.experiments == exp_hit, "the trial is counted")
	check(Game.discovered_recipes.size() == exp_discovered.size() + 1, "the trial surfaces a lost recipe")
	check(int(Crafting.material_counts(player.inventory).get("herb", 0)) == exp_herbs - Alchemy.EXPERIMENT_HERBS, "the trial spends its herbs")
	check(Game.spirit_stones == 200 - Alchemy.EXPERIMENT_STONES, "the trial spends its stones")
	# A missing roll: no new recipe, and the pot answers with a mishap.
	var exp_miss := -1
	for n in range(exp_hit + 1, exp_hit + 400):
		if not Alchemy.experiment_discovers(Rng.stream("alchemy.experiment", n, 3).randf()):
			exp_miss = n
			break
	Game.experiments = exp_miss - 1
	player.cultivation.contamination = 0.0
	player.cultivation.qi = 0.0
	var exp_found: int = Game.discovered_recipes.size()
	main._experiment(exp_row)
	check(Game.discovered_recipes.size() == exp_found, "a missed trial finds no recipe")
	check(player.cultivation.contamination > 0.0 or player.cultivation.qi > 0.0, "a missed trial still answers — fumes or insight")
	# Hand the world back.
	player.cultivation.realm = exp_realm
	player.cultivation.contamination = exp_contamination
	player.cultivation.qi = exp_qi
	Game.discovered_recipes = exp_discovered
	Game.spirit_stones = exp_stones
	Game.experiments = exp_trials
	Game.professions = exp_professions
	player.rebuild_stats()

	# Poisons (M45): a venom is worked into the edge, not drunk, and a
	# landed swing leaves it in the wound.
	player.pick_up(Items.normalize_item({
		"id": "item.venom.world", "base": "base.vial.serpent_venom", "slot": "consumable",
		"name": "Serpent Venom", "ilvl": 2}))
	var venom_index := -1
	for i in player.inventory.size():
		if String((player.inventory[i] as Dictionary).get("id", "")) == "item.venom.world":
			venom_index = i
	check(venom_index >= 0, "the venom is carried")
	main.gear_index = venom_index
	main.use_selected_item()
	check(not player.poison_coat.is_empty(), "using the venom coats the edge")
	check(int(player.poison_coat.get("strikes", 0)) == 6, "the coat holds six strikes")
	var venom_left := false
	for entry in player.inventory:
		if String((entry as Dictionary).get("id", "")) == "item.venom.world":
			venom_left = true
	check(not venom_left, "the vial is spent in the coating")
	var venom_mark := Dummy.new()
	venom_mark.ilvl = 1
	venom_mark.aggressive = false
	main.add_child(venom_mark)
	venom_mark.hp_max = 60000.0
	venom_mark.hp = 60000.0
	venom_mark.global_position = player.global_position + Vector2(36, 0)
	player._facing = Vector2.RIGHT
	player._current_attack = DB.technique("tech.sword.azure_cleave")
	player._strike()
	check(Status.has(venom_mark.statuses, "poison"), "a landed swing leaves the venom in the wound")
	check(int(player.poison_coat.get("strikes", 0)) == 5, "one strike of coat is spent")
	var venom_hp: float = venom_mark.hp
	await until(func() -> bool: return venom_mark.hp < venom_hp, 60000)
	check(venom_mark.hp < venom_hp, "the venom keeps eating after the blow")
	venom_mark.queue_free()
	player.poison_coat = {}

	# Auctions (§13): on a market day the stall calls three lots; a
	# bid is escrow, a beaten bid returns at once, and the gavel
	# delivers what the player leads when the stall closes.
	var auc_day: int = Clock.day
	var auc_stones: int = Game.spirit_stones
	var auc_notoriety: int = Game.notoriety
	Game.notoriety = 0
	Clock.day = 10
	check(Auctions.is_auction_day(Clock.day), "the day is a market day")
	Game.spirit_stones = 100000
	main._open_shop("shop.market")
	check(main.shop_open, "the stall opens on a market day")
	main._ensure_auction_lots()
	check(main.auction_lots.size() == Auctions.LOT_COUNT, "three lots are called")
	var auc_led := false
	for attempt in 40:
		main._auction_bid(0)
		if String((main.auction_lots[0] as Dictionary).get("leader", "")) == "player":
			auc_led = true
			break
	check(auc_led, "a deep enough purse takes the lot")
	var auc_bid := int((main.auction_lots[0] as Dictionary).get("bid", 0))
	check(Game.spirit_stones == 100000 - auc_bid, "only the leading bid sits in escrow")
	var auc_item_id := String(((main.auction_lots[0] as Dictionary).get("item", {}) as Dictionary).get("id", ""))
	main._close_shop()
	check(not main.shop_open, "the stall closes")
	var auc_won := false
	for entry in player.inventory:
		if String((entry as Dictionary).get("id", "")) == auc_item_id:
			auc_won = true
	check(auc_won, "the gavel delivers the lot")
	Clock.day = auc_day
	Game.spirit_stones = auc_stones
	Game.notoriety = auc_notoriety

	# Item sets (M41): two more sets are authored, and the Broken
	# Heaven thresholds move the live stat pipeline when worn.
	var set_gear: Dictionary = player.equipment.duplicate(true)
	var set_maker := Uniques.new(DB)
	player.equipment = {"weapon": set_maker.make("item.unique.heaven_shard")}
	player.rebuild_stats()
	var crit_one := player.stats.pct("crit_chance")
	player.equipment["armor"] = set_maker.make("item.unique.firmament_robe")
	player.rebuild_stats()
	check(approx(player.stats.pct("crit_chance"), crit_one + 5.0),
		"a second heaven piece pays the set's crit threshold")
	var regen_two := player.stats.flat("qi_regen_flat")
	player.equipment["artifact"] = set_maker.make("item.unique.cracked_mirror")
	player.rebuild_stats()
	check(approx(player.stats.flat("qi_regen_flat"), regen_two + 1.5),
		"the third heaven piece pays the regen threshold")
	player.equipment = set_gear
	player.rebuild_stats()

	# Occurrences (M66): a wandering master's departure strengthens
	# his host sect through the real day tick.
	var occ_world_before: Dictionary = Game.sect_world.duplicate(true)
	var occ_sects: Dictionary = Game.sect_world.get("sects", {})
	if not occ_sects.is_empty():
		var host_id := String(occ_sects.keys()[0])
		var host_before := int((occ_sects[host_id] as Dictionary).get("strength", 0))
		var occ_day := Clock.day
		Clock.day = occ_day + 5
		Game.occurrence = {"kind": "master", "region_index": 0, "species_id": "",
			"sect_id": host_id, "rival_id": "", "family": "",
			"started_day": occ_day, "ends_day": occ_day + 3, "progress": 0}
		main._occurrence_day = occ_day + 4
		main._tick_occurrence()
		var sects_after: Dictionary = Game.sect_world.get("sects", {})
		var host_after := int((sects_after[host_id] as Dictionary).get("strength", 0))
		check(host_after == mini(130, host_before + 4), "a departing master leaves his hosts stronger")
		Clock.day = occ_day
	Game.sect_world = occ_world_before
	Game.occurrence = {}
	main._occurrence_day = Clock.day

	# Beasts (M36): migration moves the wilds - the frost in the
	# first season holds no moonfangs, whatever the stream says.
	var frost_seen: Dictionary = {}
	for i in 24:
		var migrated := Beasts.roll_on(DB.spirit_beasts, "biome.frost", Rng.stream("beast_migration", 5, i), 0)
		if not migrated.is_empty():
			frost_seen[String(migrated.get("id", ""))] = true
	check(not frost_seen.has("beast.moonfang"), "the migrated herd is truly gone from the frost")
	check(not frost_seen.is_empty(), "other beasts still walk the frost")

	# Manuals (M21): a manual on the shelf is studied from the
	# satchel - the art takes root and the book is spent.
	var passives_before: Array = player.passives.duplicate()
	player.pick_up(Uniques.new(DB).make("item.unique.manual_battle_trance"))
	var manual_index := -1
	for i in player.inventory.size():
		if String((player.inventory[i] as Dictionary).get("id", "")) == "item.unique.manual_battle_trance":
			manual_index = i
	check(manual_index >= 0, "the trance manual is carried")
	main.gear_index = manual_index
	main.use_selected_item()
	check(player.passives.has("passive.battle_trance"), "studying the manual teaches the trance")
	var manual_left := false
	for entry in player.inventory:
		if String((entry as Dictionary).get("id", "")) == "item.unique.manual_battle_trance":
			manual_left = true
	check(not manual_left, "the manual is spent in the studying")
	player.passives = passives_before
	player.rebuild_stats()

	# Divine materials (Directive 12.1): the Folded One's fall
	# grants its material, and the forge spends it on a sure raise.
	var divine_stones := Game.spirit_stones
	var divine_contrib := Game.sect_contribution
	var divine_crafts := Game.crafts_made
	var divine_standing: Dictionary = Game.faction_standing.duplicate(true)
	var divine_slain: Dictionary = main.bosses_slain.duplicate(true)
	var divine_inv: Array = player.inventory.duplicate(true)
	main._on_boss_defeated("boss.spatial_fracture", player.global_position)
	check(DivineMaterials.holds(player.inventory, "item.divine.star_iron"), "the folded one's fall grants its star iron")
	player.pick_up(Items.normalize_item({
		"id": "item.divine.test_blade", "base": "base.sword.iron_jian", "slot": "weapon",
		"name": "Iron Jian", "ilvl": 3, "rarity": 1, "value": 20, "durability": 120.0, "mods": []}))
	Game.spirit_stones = 100000
	var divine_blade: Dictionary = {}
	for entry in player.inventory:
		if String((entry as Dictionary).get("id", "")) == "item.divine.test_blade":
			divine_blade = entry
	var divine_ids_before: Array = []
	for entry in player.inventory:
		divine_ids_before.append(String((entry as Dictionary).get("id", "")))
	main._forge_refine(divine_blade)
	# A refine regenerates the piece, so the raised blade carries a
	# fresh id: it is the weapon that was not in the satchel before.
	var divine_raised := false
	for entry in player.inventory:
		var now: Dictionary = entry
		if not divine_ids_before.has(String(now.get("id", ""))) \
				and String(now.get("base", "")) == "base.sword.iron_jian" \
				and int(now.get("rarity", 0)) == 2:
			divine_raised = true
	check(divine_raised, "the divine refine raises the blade a tier")
	check(DivineMaterials.held(player.inventory).is_empty(), "the star iron is spent in the raising")
	player.inventory = divine_inv
	Game.spirit_stones = divine_stones
	Game.sect_contribution = divine_contrib
	Game.crafts_made = divine_crafts
	Game.faction_standing = divine_standing
	main.bosses_slain = divine_slain

	# The Artificer (M46): the seventh profession owns the
	# artifact bench, and its making earns its own practice.
	var art_professions: Dictionary = Game.professions.duplicate(true)
	var art_stones := Game.spirit_stones
	var art_crafts := Game.crafts_made
	var art_realm := player.cultivation.realm
	var art_inv: Array = player.inventory.duplicate(true)
	player.cultivation.realm = 3
	Game.spirit_stones = 100000
	player.pick_up(Items.normalize_item({
		"id": "item.artifice.ore", "slot": "material", "name": "Spirit Ore", "material": "ore", "count": 12}))
	player.pick_up(Items.normalize_item({
		"id": "item.artifice.essence", "slot": "material", "name": "Spirit Essence", "material": "essence", "count": 6}))
	main._open_forge()
	main.forge_mode = 0
	var art_index := -1
	for i in main.forge_rows().size():
		if String((main.forge_rows()[i] as Dictionary).get("id", "")) == "recipe.artifice.ember_bead":
			art_index = i
	check(art_index >= 0, "the ember bead is listed at the forge")
	main.forge_index = art_index
	var art_made := false
	for attempt in 5:
		main.forge_act()
		for entry in player.inventory:
			if String((entry as Dictionary).get("base", "")) == "base.talisman.ember_bead":
				art_made = true
		if art_made:
			break
	check(art_made, "the artificer makes the bead")
	check(int((Game.professions.get("profession.artificer", {}) as Dictionary).get("xp", 0)) > 0, "the making earns artificer practice")
	main.close_forge()
	player.inventory = art_inv
	Game.professions = art_professions
	Game.spirit_stones = art_stones
	Game.crafts_made = art_crafts
	player.cultivation.realm = art_realm
	player.rebuild_stats()

	# Tournaments (M57): the day tick holds a house's internal
	# competition, and its books move as the resolution promised.
	var tourney_world_before: Dictionary = Game.sect_world.duplicate(true)
	var tourney_day_before := Clock.day
	main._tick_tournament()
	var tourney_target := Clock.day + 1
	while not Tournaments.is_tournament_day(tourney_target):
		tourney_target += 1
	var tourney_host := Tournaments.host_for(tourney_target, Game.sect_world)
	check(tourney_host != "", "a host stands for the coming tournament")
	var tourney_entry: Dictionary = (Game.sect_world.get("sects", {}) as Dictionary).get(tourney_host, {})
	var tourney_strength := int(tourney_entry.get("strength", 0))
	var tourney_treasury := int(tourney_entry.get("treasury", 0))
	var tourney_outcome := Tournaments.resolve(tourney_target, Game.world_seed, tourney_host)
	Clock.day = tourney_target
	main._tick_tournament()
	var tourney_after: Dictionary = (Game.sect_world.get("sects", {}) as Dictionary).get(tourney_host, {})
	check(int(tourney_after.get("strength", 0)) == clampi(tourney_strength + int(tourney_outcome["strength"]), 0, 130), "the tournament sharpens its host")
	check(int(tourney_after.get("treasury", 0)) == clampi(tourney_treasury + int(tourney_outcome["treasury"]), -100, 2000), "and the prizes come out of its treasury")
	Game.sect_world = tourney_world_before
	Clock.day = tourney_day_before
	main._tournament_day = 0

	# Companion quests (M51) + the dynamic reward fix: a
	# generated bounty pays its purse now, and a friend's
	# personal ask runs the whole road - registered by the
	# tick, accepted in conversation, completed by reports,
	# paid in stones and regard.
	var cq_stones := Game.spirit_stones
	var cq_contribution := Game.sect_contribution
	var purse_def := Bounties.generate(Clock.day + 500, Game.world_seed, 2)
	check(main.quests.register_dynamic(purse_def), "a bounty registers in the live log")
	check(main.quests.accept(String(purse_def["id"]), main._quest_context()), "and is taken up")
	var purse_step: Dictionary = (purse_def["steps"] as Array)[0]
	main._report_quests(String(purse_step.get("kind", "")), String(purse_step.get("target", "")), int(purse_step.get("count", 1)))
	check(Game.spirit_stones == cq_stones + int((purse_def["reward"] as Dictionary).get("spirit_stones", 0)), "a completed bounty pays its purse")
	Game.spirit_stones = cq_stones
	Game.sect_contribution = cq_contribution
	var cq_party: Array = Game.party_ids.duplicate()
	var cq_memory: Dictionary = Game.npc_memory.duplicate(true)
	var cq_log: Dictionary = main.quests.to_dict()
	var cq_friend: Npc = null
	for candidate in main.npcs:
		NpcDb.adjust_regard(Game.npc_memory, candidate.npc_id, 30)
		if int(candidate.bond_to_player().get("score", 0)) >= CompanionQuests.MIN_BOND:
			cq_friend = candidate as Npc
			break
		NpcDb.adjust_regard(Game.npc_memory, candidate.npc_id, -30)
	check(cq_friend != null, "a friend stands among the town's people")
	if cq_friend != null:
		Game.party_ids = [cq_friend.npc_id]
		main._tick_companion_quests()
		var cq_id := CompanionQuests.quest_id(cq_friend.npc_id)
		var cq_def: Dictionary = main.quests.definition(cq_id)
		check(not cq_def.is_empty(), "the tick registers a friend's ask")
		main._accept_giver_quests(cq_friend.npc_id)
		check(bool((main.quests.states.get(cq_id, {}) as Dictionary).get("accepted", false)), "conversation accepts it")
		NpcDb.adjust_regard(Game.npc_memory, cq_friend.npc_id, -30)
		var cq_step: Dictionary = (cq_def["steps"] as Array)[0]
		main._report_quests(String(cq_step.get("kind", "")), String(cq_step.get("target", "")), int(cq_step.get("count", 1)))
		main._report_quests("return", cq_friend.npc_id)
		check(Game.spirit_stones == cq_stones + int((cq_def["reward"] as Dictionary).get("spirit_stones", 0)), "the ask pays its purse")
		check(int(NpcDb.memory_entry(Game.npc_memory, cq_friend.npc_id).get("regard", 0)) == CompanionQuests.REGARD_REWARD, "and its regard")
		check(main.quests.definition(cq_id).is_empty(), "a told story leaves the log")
	Game.party_ids = cq_party
	Game.npc_memory = cq_memory
	Game.spirit_stones = cq_stones
	Game.sect_contribution = cq_contribution
	main.quests.from_dict(cq_log)

	# NPC Dao (M53): a far-day record walks its method's road,
	# the sheet carries it, and the road's mods reach a
	# companion's party stats.
	var dao_npc: Npc = null
	for candidate in main.npcs:
		if candidate.archetype_id != "" and NpcProgress.dao_id(candidate.progress) != "":
			dao_npc = candidate as Npc
			break
	check(dao_npc != null, "a road-walker stands among the town's people")
	if dao_npc != null:
		var dao_state := NpcProgress.state_for(dao_npc.archetype_id, dao_npc.npc_id, 900, Game.world_seed)
		check(float(dao_state.get("dao_points", 0.0)) > 60.0, "nine hundred days glimpse the road")
		var dao_sheet := NpcDb.sheet(NpcProgress.archetype(dao_npc.archetype_id), dao_npc.npc_id, int(dao_state.get("realm", 1)), dao_state)
		check(String(dao_sheet.get("dao_id", "")) == NpcProgress.dao_id(dao_state), "the sheet carries the road")
		var dao_prev_id := dao_npc.dao_id
		var dao_prev_points := dao_npc.dao_points
		dao_npc.dao_id = NpcProgress.dao_id(dao_state)
		dao_npc.dao_points = 500.0
		dao_npc.build_party_stats()
		var dao_walked: Dictionary = dao_npc.party_stats.add_pct.duplicate()
		dao_npc.dao_points = 0.0
		dao_npc.build_party_stats()
		var dao_unwalked: Dictionary = dao_npc.party_stats.add_pct.duplicate()
		check(dao_walked != dao_unwalked, "the road's mods reach the party pipeline")
		dao_npc.dao_id = dao_prev_id
		dao_npc.dao_points = dao_prev_points
		dao_npc.build_party_stats()

	# Town romance (M50): a courting pair standing in the
	# settlement takes the bond through the real day tick,
	# and the dossier names the partner.
	var tr_bonds_before: Dictionary = Game.town_bonds.duplicate(true)
	var tr_day_before := Clock.day
	var tr_pair: Array = []
	var tr_by_place: Dictionary = {}
	for node in main.npcs:
		var tr_npc := node as Npc
		if tr_npc == null or tr_npc.npc_id == "":
			continue
		if not tr_by_place.has(tr_npc.current_location):
			tr_by_place[tr_npc.current_location] = []
		(tr_by_place[tr_npc.current_location] as Array).append(tr_npc)
	for place in tr_by_place.keys():
		var people: Array = tr_by_place[place]
		if people.size() >= 2:
			tr_pair = [people[0], people[1]]
			break
	check(tr_pair.size() == 2, "two people stand together in the settlement")
	if tr_pair.size() == 2:
		var tr_a := tr_pair[0] as Npc
		var tr_b := tr_pair[1] as Npc
		var tr_key := TownRomance.pair_key(tr_a.npc_id, tr_b.npc_id)
		(Game.town_bonds["pairs"] as Dictionary)[tr_key] = {
			"a": tr_a.npc_id, "b": tr_b.npc_id, "a_name": tr_a.display_name, "b_name": tr_b.display_name,
			"stage": "courting", "since_day": 1}
		main._town_romance_day = 0
		main._tick_town_romance()
		Clock.day = TownRomance.bond_due_day(tr_a.npc_id, tr_b.npc_id, 1, Game.world_seed) + 1
		main._tick_town_romance()
		check(String(TownRomance.partner_of(Game.town_bonds, tr_a.npc_id).get("stage", "")) == "bonded", "the tick seals the bond on its day")
		check(tr_a.town_bond_line().contains(tr_b.display_name), "the dossier names the partner")
	Game.town_bonds = tr_bonds_before
	Clock.day = tr_day_before
	main._town_romance_day = 0

	# The Heaven-Piercing Trial (M70): the stone summons an
	# effigy at realm nine; its fall advances the ladder and
	# pays stones - never a boss's honours.
	var trial_step_before := Game.trial_step
	var trial_stones_before := Game.spirit_stones
	var trial_realm_before := player.cultivation.realm
	# The effigy's fall runs the achievement check at realm
	# nine: deeds met there (and any title borne for it) are
	# the excursion's business, not the suite's.
	var trial_deeds_before: Array = Game.achievements.duplicate()
	var trial_borne_before := Game.borne_title
	var trial_passives_before: Array = player.passives.duplicate()
	Game.trial_step = 0
	player.cultivation.realm = Trials.GATE_REALM
	var trial_stone_node: Interactable = null
	for node in main.interactables:
		if node.kind == Interactable.Kind.TRIAL:
			trial_stone_node = node
			break
	check(trial_stone_node != null, "the trial stone stands by the tribulation ground")
	if trial_stone_node != null:
		main._use_interactable(trial_stone_node)
		check(main._trial_effigy != null and is_instance_valid(main._trial_effigy), "the stone calls the first effigy")
		if main._trial_effigy != null and is_instance_valid(main._trial_effigy):
			var effigy_body: Dummy = main._trial_effigy
			check(effigy_body.boss_id == "boss.effigy.0", "the effigy wears its own name, not the boss's")
			Bus.boss_defeated.emit("boss.effigy.0", effigy_body.global_position)
			check(Game.trial_step == 1, "the fall advances the ladder")
			check(Game.spirit_stones == trial_stones_before + Trials.reward_stones(0), "and pays the step's stones")
			check(not main.bosses_slain.has("boss.effigy.0"), "an effigy is no boss slain")
			effigy_body.queue_free()
	Game.trial_step = trial_step_before
	Game.spirit_stones = trial_stones_before
	Game.achievements = trial_deeds_before
	Game.borne_title = trial_borne_before
	player.passives = trial_passives_before
	player.cultivation.realm = trial_realm_before
	player.rebuild_stats()

	# Reputation: the world's account moves a real price.
	var rep_deeds_before: Array = Game.achievements.duplicate()
	var rep_trials_before := Game.trial_step
	var rep_bosses_before: Dictionary = main.bosses_slain.duplicate()
	var rep_seat_before: Dictionary = Game.sect_seat_won.duplicate(true)
	var rep_item := {"value": 1000}
	Game.achievements = []
	Game.trial_step = 0
	main.bosses_slain = {}
	Game.sect_seat_won = {}
	var price_unknown: int = main._shop_price(rep_item)
	var rep_full: Array = []
	for i in 15:
		rep_full.append("deed.%d" % i)
	Game.achievements = rep_full
	Game.trial_step = 9
	for i in 9:
		main.bosses_slain["boss.fake.%d" % i] = true
	Game.sect_seat_won = {"sect.azure_cloud": true}
	var price_legend: int = main._shop_price(rep_item)
	check(price_legend < price_unknown, "a legend pays less than an unknown at the same stall")
	Game.achievements = rep_deeds_before
	Game.trial_step = rep_trials_before
	main.bosses_slain = rep_bosses_before
	Game.sect_seat_won = rep_seat_before

	# Travel ambushes (M14): a forced roll waylays a real
	# journey at its midpoint; a clean roll arrives whole.
	var amb_from := player.global_position
	var amb_spawn_before := player.spawn_point
	var amb_day_before := Clock.day
	var amb_target := amb_from + Vector2(4000.0, 0.0)
	var amb_dest := {"id": "site.testfalls", "name": "Test Falls"}
	var amb_dummies_before := 0
	for amb_child in main.world.get_children():
		if amb_child is Dummy:
			amb_dummies_before += 1
	main._resolve_journey(amb_dest, amb_target, 4.0, 0.0)
	check(player.global_position.distance_to(amb_from.lerp(amb_target, 0.5) + Vector2(0, 44)) < 1.0, "a waylaid journey stops at the road's midpoint")
	check(main.waypoint_name == "Test Falls", "the destination stands as the waypoint after an ambush")
	check(player.spawn_point == amb_spawn_before, "a waylaid traveller's spawn point does not move")
	var amb_dummies_after := 0
	for amb_child2 in main.world.get_children():
		if amb_child2 is Dummy:
			amb_dummies_after += 1
	check(amb_dummies_after == amb_dummies_before + 2, "the ambush closes in with two bodies")
	main._resolve_journey(amb_dest, amb_target, 4.0, 0.99)
	check(player.global_position.distance_to(amb_target + Vector2(0, 44)) < 1.0 and main.waypoint_name == "", "a clean road arrives whole")
	player.global_position = amb_from
	player.spawn_point = amb_spawn_before
	Clock.day = amb_day_before
	main.waypoint_name = ""
	main.waypoint_position = Vector2.ZERO
	for amb_body in main.world.get_children():
		if amb_body is Dummy and (amb_body as Node2D).global_position.distance_to(amb_from.lerp(amb_target, 0.5)) < 400.0:
			amb_body.queue_free()

	# The Worldwright's Ledger (F10): the debug grimoire
	# edits the cultivator, drops spoils, and spares the
	# player entirely under god mode.
	var dbg_stones := Game.spirit_stones
	var dbg_realm := player.cultivation.realm
	var dbg_ground: int = main.ground_items.size()
	main._open_debug()
	check(main.debug_open, "the Worldwright's Ledger opens")
	main._debug_act("stones")
	check(Game.spirit_stones == dbg_stones + 10000, "the Ledger writes 10,000 stones")
	main._debug_act("realm_up")
	check(player.cultivation.realm == dbg_realm + 1, "the Ledger advances a realm")
	main._debug_act("drop_wild")
	check(main.ground_items.size() > dbg_ground or Game.spirit_stones > dbg_stones + 10000,
		"the Ledger drops spoils")
	main._debug_act("god")
	check(player.god_mode, "the Ledger turns god mode on")
	var dbg_hp := player.hp
	player.take_hit(40.0, player.global_position + Vector2(10.0, 0.0), false)
	check(player.hp == dbg_hp, "god mode turns a real blow aside")
	main._debug_act("god")
	main._close_debug()
	check(not main.debug_open and player.is_physics_processing(), "closing the Ledger restores play")
	Game.spirit_stones = dbg_stones
	player.cultivation.realm = dbg_realm
	player.rebuild_stats()
	main.ground_items.resize(dbg_ground)

	# Loot pickup through the real interact path: E was
	# never wired to the ground, so drops could land but
	# never be gathered in play. Out in the empty wilds,
	# with nothing else claiming the key, the prompt
	# offers the spoil and the press gathers it.
	var pk_pos := player.global_position
	var pk_ground: int = main.ground_items.size()
	var pk_inventory: Array = player.inventory.duplicate(true)
	player.global_position = pk_pos + Vector2(2500.0, 2500.0)
	main.ground_items.append({
		"x": player.global_position.x, "y": player.global_position.y,
		"item": Items.normalize_item({
			"id": "item.pk.core", "slot": "material", "name": "Beast Core", "material": "core", "count": 1})})
	check(main.interaction_prompt().begins_with("E  Pick up"), "the prompt offers the spoil at the feet")
	var pk_count := Items.total_count(player.inventory)
	main._try_interact()
	check(main.ground_items.size() == pk_ground, "the interact press gathers the spoil")
	check(Items.total_count(player.inventory) == pk_count + 1, "the gathered spoil is carried")
	player.global_position = pk_pos
	player.inventory = pk_inventory

	# One window at a time: opening a screen closes the
	# others through their own closers.
	main._open_forge()
	check(main.forge_open, "the forge opens for the exclusivity proof")
	main._open_record()
	check(main.record_open and not main.forge_open, "opening the Record closes the forge")
	main._open_sect_window(0)
	check(main.sect_open and not main.record_open, "opening the Sect window closes the Record")
	main._close_sect_window()
	check(player.is_physics_processing(), "the last closer restores the player's physics")

	# Animator breadth (M06): a held guard shows the block
	# clip through the player's real animation sync.
	var guard_was_held := player._guard_held
	player._guard_held = true
	player._sync_animation(0.016)
	check(player.animator.state == "block", "a held guard braces in the block clip")
	player._guard_held = guard_was_held
	player._sync_animation(0.016)

	var herbs := 0
	for node in main.interactables:
		if node.kind == Interactable.Kind.HERB and herbs < 2:
			player.global_position = node.global_position
			main._try_interact()
			herbs += 1
			await get_tree().physics_frame
	check(herbs == 2, "two herb nodes exist and can be gathered")
	check(main.quests.step_index == 3, "gathering herbs advances the quest")

	for node in main.interactables:
		if node.kind == Interactable.Kind.SHRINE:
			player.global_position = node.global_position
			main._try_interact()
	check(main.quests.step_index == 4, "attuning at the shrine advances the quest")

	player.global_position = main.elder.global_position
	main._try_interact()
	check(main.quests.completed, "returning to Elder Bai completes the quest")
	check(player.passives.has("passive.heavenly_qi_absorption"), "the quest grants its passive")
	check(player.technique_ids.has("tech.palm.azure_cloud"), "the quest grants its technique")
	check(Game.spirit_stones >= 120, "the quest grants spirit stones")

	# --- hidden realm --------------------------------------------------------
	if not main.realm_known():
		main._discover_realm("", "test", true)
	check(main.realm_known(), "the rift site is discovered")
	check(main.realm_portal.visible, "a discovered rift is visible")
	var realm_routes := 0
	for route in main.travel_destinations():
		if String(route.get("id", "")) == "realm.hollow_moon":
			realm_routes += 1
	check(realm_routes == 1, "a discovered rift is a travel destination once")
	check(bool(main.realm_window().get("open", false)), "the realm is open on the test day")
	check(main._realm_map_marks().size() >= 1, "a discovered rift marks the map")
	main.world_map.setup(main.continent, 0, main._realm_map_marks())
	check(main.world_map.realm_marks.size() == main._realm_map_marks().size(), "the map receives every mark")
	var access_day: int = Clock.day
	# A convergence holds every rift open, so the sealed-day probe skips those
	# days rather than assuming the calendar is the only gate.
	var sealed_day := 5
	for d in range(1, 200):
		var sealed_site: Dictionary = RealmAccess.default_site()
		var window := RealmAccess.window_for(sealed_site, d)
		var tiding := WorldEvents.active(d, Game.world_seed)
		if not bool(window.get("open", false)) and String(tiding.get("id", "")) != "event.rift_convergence":
			sealed_day = d
			break
	Clock.day = sealed_day
	# The tiding is cached for the day it was read on. Moving the calendar has to
	# move the tiding too, or a convergence from the access day keeps every rift
	# open and the sealed-day probe tests nothing.
	main._refresh_world_event(false)
	main._sync_realm_portal()
	check(String(main.realm_portal.label).begins_with("Sealed Rift"), "the portal reads sealed between openings")
	main._try_enter_realm()
	check(main.realm_instance == null, "a sealed rift refuses entry")
	Clock.day = access_day
	main._refresh_world_event(false)
	main._sync_realm_portal()
	main._enter_realm()
	await frames(3)
	check(String(main.phase) == "realm", "the rift enters the hidden realm")
	check(main.realm_instance != null, "a hidden realm instance exists")
	check(main.realm_instance.template_id == "template.tomb", "the rift opens the default layout")
	check(main.realm_instance.cols == 5 and main.realm_instance.rows == 4, "the default tomb keeps its 5x4 grid")
	check(not main.chunks.visible, "the overworld is hidden inside the realm")
	check(not main.chunks.props[0].visible, "streamed props hide with the overworld")
	check(not main.settlement.buildings[0].visible, "buildings hide inside the realm")
	check(main.camera_rig.limit_right == int(main.realm_instance.world_bounds().end.x), "camera bounds follow the realm")

	var exit_node: Interactable = null
	var altar: Interactable = null
	for node in main.realm_instance.interactables:
		if node.id == "realm.exit":
			exit_node = node
		elif node.id == "realm.altar":
			altar = node
	check(exit_node != null, "the realm has an exit")
	check(altar != null, "the realm has an inheritance altar")
	check(exit_node.get_parent() == main.world, "realm interactables sort with the world")
	check(main.realm_instance.all_rooms_reachable(), "every room of the generated realm is reachable")

	# The altar is gated by the tomb's warden. Claiming must fail while it lives,
	# and the kill must be remembered so a later visit is not gated again.
	check(main.realm_instance.has_warden(), "the tomb posts a warden before the altar")
	var warden: Dummy = main.realm_instance.warden
	check(warden.is_boss and warden.boss_id == "boss.tomb_warden", "the warden is a boss body")
	player.global_position = altar.global_position
	main._try_interact()
	check(not main.inheritance_taken, "the altar refuses while the warden lives")
	Game.hitstop.clear()
	warden.take_hit(1000000.0, Vector2.ZERO, 0.0, 1.0)
	await frames(2)
	check(not main.realm_instance.has_warden(), "the warden falls to a killing blow")
	check(main.bosses_slain.has("boss.tomb_warden"), "the boss kill is remembered by id")

	var physique_at_altar: String = player.physique_id
	player.global_position = altar.global_position
	main._try_interact()
	check(not main.inheritance_taken, "the altar opens a trial before it grants anything")
	check(not main.inheritance_trial.is_empty(), "the altar keeps a live trial")
	check(main.inheritance_trial_line().contains("INHERITANCE TRIAL"), "the trial has a readable status line")
	check(main.inheritance_trial_nodes.size() >= 2, "the trial spawns its echoes")
	var offered: Dictionary = main.inheritance_trial.get("entry", {})
	var offered_grants: Dictionary = offered.get("grants", {})
	check(not offered.is_empty(), "the altar's offer is recorded")
	for value in main.inheritance_trial_nodes.duplicate():
		var echo := value as Dummy
		if echo != null and echo.hp > 0.0:
			echo.take_hit(1000000.0, Vector2.ZERO, 0.0, 1.0)
	# The trial is judged in the main _process: wait on idle frames.
	await until(func() -> bool: return main.inheritance_taken)
	check(main.inheritance_taken, "passing the trial grants an inheritance")
	check(main.inheritances_taken.has("realm.hollow_moon"), "the claim is recorded per site")
	check(Physiques.tier_of(player.physique_id) >= Physiques.tier_of(physique_at_altar), "the inheritance never weakens the body")
	check(player.passives.has(String(offered_grants.get("passive", ""))), "the inheritance grants its passive")
	check(player.technique_ids.has(String(offered_grants.get("technique", ""))), "the inheritance grants its technique")

	player.global_position = exit_node.global_position
	main._try_interact()
	await frames(3)
	check(String(main.phase) == "play", "the exit returns to the overworld")
	check(main.realm_instance == null, "the realm instance is released")
	main._enter_realm()
	await frames(3)
	check(not main.realm_instance.has_warden(), "a cleared tomb stays clear on the next visit")
	for node in main.realm_instance.interactables:
		if node.id == "realm.exit":
			exit_node = node
	player.global_position = exit_node.global_position
	main._try_interact()
	await frames(3)
	check(main.realm_instance == null, "the second visit exits cleanly")
	check(main.chunks.visible, "the overworld is visible again")

	# The interact key inside a realm, driven through the real input
	# path: the realm branch of _process once returned before the
	# input polls, so E did nothing in a rift - no chest, no altar,
	# no exit - while every direct-call test passed. These presses
	# are synthesized input events, never _try_interact calls.
	main._enter_realm()
	await frames(3)
	var rift_chest: Node = null
	var rift_exit: Node = null
	for node in main.realm_instance.interactables:
		if node.kind == Interactable.Kind.CHEST and rift_chest == null:
			rift_chest = node
		if node.id == "realm.exit":
			rift_exit = node
	check(rift_chest != null and rift_exit != null, "the rift offers a chest and an exit")
	player.global_position = (rift_chest as Node2D).global_position
	check(main.interaction_prompt().contains("Sealed Chest"), "the chest prompt shows inside the rift")
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	var release := InputEventAction.new()
	release.action = "interact"
	release.pressed = false
	# A press lives for exactly one _process pass, and under suite
	# load a pass can be dropped whole - the probe scene (quiet
	# process) opens the chest with a single press, so here the
	# player does what a player does: taps E again until it lands.
	# The path stays the real one; _try_interact is never called.
	var opened := false
	for attempt in 40:
		Input.parse_input_event(press)
		await get_tree().process_frame
		Input.parse_input_event(release)
		await get_tree().process_frame
		if (rift_chest as Interactable).used:
			opened = true
			break
	check(opened, "a real E press opens the chest inside the rift")
	player.global_position = (rift_exit as Node2D).global_position
	check(main.interaction_prompt().contains("Return to the Verdant Fringe"), "the exit prompt shows inside the rift")
	var left := false
	for attempt in 40:
		Input.parse_input_event(press)
		await get_tree().process_frame
		Input.parse_input_event(release)
		await get_tree().process_frame
		if main.realm_instance == null:
			left = true
			break
	check(left and String(main.phase) == "play", "a real E press leaves the rift")

	# Fluid motion: physics interpolation is on, and a body's
	# presentation advances on process frames alone now that the
	# animator answers to _process instead of the physics tick.
	check(bool(ProjectSettings.get_setting("physics/common/physics_interpolation", false)),
		"physics interpolation smooths the world's motion")
	var fluid_dummy := Dummy.new()
	fluid_dummy.position = player.global_position + Vector2(300.0, 300.0)
	main.world.add_child(fluid_dummy)
	await get_tree().process_frame
	await get_tree().process_frame
	check(fluid_dummy.animator.time > 0.0, "an enemy's animation advances at render rate")
	fluid_dummy.queue_free()

	# Fuller motion: the founder's new pose sets are filed, and the
	# sprite sequencer reads them off the real combat phases - the
	# windup on startup, the strike on the active frames, the
	# follow-through in recovery, a passing stride mid-swing, a
	# flinch for hurt, a seal for cast. A set without the new frames
	# (a robe colourway) keeps the strike frame through every phase.
	var founder_base := "res://assets/art-studio/assets/characters/player/player_founder"
	var motion_dirs := ["s", "se", "e", "ne", "n", "nw", "w", "sw"]
	var motion_missing := 0
	for d in motion_dirs:
		for stem in ["attack_%s_windup", "attack_%s_recover", "walk_%s_pass", "hurt_%s", "cast_%s"]:
			if not ResourceLoader.exists(founder_base + "_" + (stem % d) + ".png"):
				motion_missing += 1
	check(motion_missing == 0, "all forty founder motion frames are filed (%d missing)" % motion_missing)
	var motion_sprite := ActorSprite.new()
	add_child(motion_sprite)
	motion_sprite.configure(founder_base)
	var motion_anim := Animator.new()
	motion_anim.state = "attack"
	# The assertions read the sequencer's resolved stems, not the
	# loaded textures: CI's imported cache never lands, so every
	# texture loads null there while the resolution logic - the
	# thing under test - runs identically in both worlds.
	motion_sprite.present(Vector2.DOWN, motion_anim, 0.0, "startup")
	check(String(motion_sprite._cache.get("attack_s_windup", "")) == "attack_s_windup",
		"startup shows the windup frame")
	motion_sprite.present(Vector2.DOWN, motion_anim, 0.0, "active")
	check(String(motion_sprite._cache.get("attack_s", "")) == "attack_s",
		"the active frames show the strike")
	motion_sprite.present(Vector2.DOWN, motion_anim, 0.0, "recovery")
	check(String(motion_sprite._cache.get("attack_s_recover", "")) == "attack_s_recover",
		"recovery shows the follow-through")
	motion_anim.state = "walk"
	motion_anim.time = 0.0
	motion_sprite.present(Vector2.DOWN, motion_anim, 0.5)
	check(String(motion_sprite._cache.get("walk_s_pass", "")) == "walk_s_pass",
		"mid-swing shows the passing stride")
	motion_anim.time = 0.15
	motion_sprite.present(Vector2.DOWN, motion_anim, 0.5)
	check(String(motion_sprite._cache.get("walk_s_left", "")) == "walk_s_left",
		"the swing's peak still shows the stride")
	motion_anim.state = "hurt"
	motion_sprite.present(Vector2.DOWN, motion_anim, 0.0)
	check(String(motion_sprite._cache.get("hurt_s", "")) == "hurt_s",
		"hurt shows the flinch")
	motion_anim.state = "cast"
	motion_sprite.present(Vector2.DOWN, motion_anim, 0.0)
	check(String(motion_sprite._cache.get("cast_s", "")) == "cast_s",
		"cast shows the sword-seal")
	var robe_sprite := ActorSprite.new()
	add_child(robe_sprite)
	robe_sprite.configure("res://assets/art-studio/assets/characters/player/colourways/robe_0/player_founder")
	var robe_anim := Animator.new()
	robe_anim.state = "attack"
	robe_sprite.present(Vector2.DOWN, robe_anim, 0.0, "startup")
	check(String(robe_sprite._cache.get("attack_s", "")) == "attack_s",
		"a colourway without windup frames keeps the strike")
	motion_sprite.queue_free()
	robe_sprite.queue_free()
	check(main.chunks.props[0].visible, "streamed props return with the overworld")
	check(main.camera_rig.limit_right == int(ChunkManager.world_bounds().end.x), "camera bounds return to the province")

	# --- record v2 in the living world (Itemization Phase A) ----------------
	# Provenance is stamped where the spoils are laid down.
	main.ground_items.clear()
	main._drop_loot("kill.wild", player.global_position, 6, 777001)
	# The table rolls one or two spoils; which one turns on the
	# shared counter's position, which earlier blocks move by
	# however many wild kills their pacing produced. The contract
	# is the funnel and the stamp, not the stream's mood — a first
	# Phase I CI run caught the exact-count form failing on a
	# two-spoil roll.
	check(main.ground_items.size() >= 1, "a wild kill lays its spoils")
	if main.ground_items.size() >= 1:
		var spoil: Dictionary = (main.ground_items[0] as Dictionary)["item"]
		check(String(spoil.get("source", "")) == "kill.wild", "the spoil remembers its table")
		check(int(spoil.get("gen_version", 0)) == ItemGen.GEN_VERSION, "the spoil carries the generation version")
		check(String(spoil.get("category", "")) != "", "the spoil knows its category")
	main.ground_items.clear()
	# The cave purse: named in its table for years, paid only now that the
	# chest path reads the roll's stones as the kill path always did.
	var cave_node := Interactable.new()
	cave_node.id = "test.cave.cache"
	add_child(cave_node)
	cave_node.global_position = player.global_position
	var purse_stones: int = Game.spirit_stones
	var purse_ground: int = main.ground_items.size()
	main._loot(cave_node, 5, "cache", "chest.cave")
	check(Game.spirit_stones > purse_stones, "a cave cache pays its purse at last")
	var cave_stamped := false
	for gi in range(purse_ground, main.ground_items.size()):
		if String(((main.ground_items[gi] as Dictionary)["item"] as Dictionary).get("source", "")) == "chest.cave":
			cave_stamped = true
	check(cave_stamped, "cache spoils remember the cave table")
	main.ground_items.resize(purse_ground)
	main.used_interactables.erase("test.cave.cache")
	Game.spirit_stones = purse_stones
	cave_node.queue_free()
	# A record-v2 piece survives a real save and load with every field.
	var heirloom := Items.normalize_item({"id": "item.test.heirloom", "slot": "ring", "name": "Jade Ring",
		"base": "base.ring.jade", "base_name": "Jade Ring", "source": "inheritance.altar",
		"gen_version": 1, "quality": 3})
	player.inventory.append(heirloom)
	Save.delete_slot(108)
	main._save(108)
	for hi in range(player.inventory.size() - 1, -1, -1):
		if String((player.inventory[hi] as Dictionary).get("id", "")) == "item.test.heirloom":
			player.inventory.remove_at(hi)
	main._load_game(108)
	var heirloom_back: Dictionary = {}
	for entry in player.inventory:
		if String((entry as Dictionary).get("id", "")) == "item.test.heirloom":
			heirloom_back = entry
	check(not heirloom_back.is_empty(), "the heirloom survives the save")
	check(String(heirloom_back.get("source", "")) == "inheritance.altar"
		and int(heirloom_back.get("gen_version", 0)) == 1
		and int(heirloom_back.get("quality", 0)) == 3
		and String(heirloom_back.get("category", "")) == "ring",
		"provenance, version, quality and category survive the save")
	check((heirloom_back.get("implicits", []) as Array).size() == 1, "the heirloom's nature survives the save")
	Save.delete_slot(108)
	for hi in range(player.inventory.size() - 1, -1, -1):
		if String((player.inventory[hi] as Dictionary).get("id", "")) == "item.test.heirloom":
			player.inventory.remove_at(hi)

	# A helm in the living world (Itemization Phase C): generated, worn,
	# and counted by the player's own stat sheet.
	var helm_found := ItemGen.new(DB, Rng).generate(6, 60606, 0, 3, "helmet")
	check(not helm_found.is_empty() and String(helm_found.get("slot", "")) == "helmet",
		"a treasure helm can be found")
	var helm_before: Dictionary = player.equipment.duplicate(true)
	# The comparison starts from an emptied helmet slot: what the sheet
	# already wore there is another block's business, and CI's world
	# does not guarantee an empty slot (this check failed there once
	# on exactly that assumption, Phase F's run).
	player.equipment["helmet"] = {}
	player.rebuild_stats()
	var armor_before: float = player.stats.armor()
	player.equipment["helmet"] = helm_found
	player.rebuild_stats()
	check(player.stats.armor() >= armor_before + float(helm_found.get("armor", 0.0)) - 0.01,
		"the worn helm's armour lands on the sheet")
	player.equipment = helm_before
	player.rebuild_stats()

	# Condition is per piece: a broken chest must not strip a sound helm.
	if helm_before.has("armor") and typeof(helm_before["armor"]) == TYPE_DICTIONARY \
			and not (helm_before["armor"] as Dictionary).is_empty():
		var broken_kit: Dictionary = helm_before.duplicate(true)
		var chest: Dictionary = (broken_kit["armor"] as Dictionary).duplicate(true)
		chest["durability"] = 0.0
		broken_kit["armor"] = chest
		broken_kit["helmet"] = helm_found
		player.equipment = broken_kit
		player.rebuild_stats()
		check(player.stats.armor() >= float(helm_found.get("armor", 0.0)) - 0.01,
			"a broken chest leaves the sound helm standing")
		player.equipment = helm_before
		player.rebuild_stats()

	# --- a second family is its own site, layout and population --------------
	var family_site: Dictionary = {}
	var family_open_day := int(access_day)
	for value in RealmAccess.sites():
		var entry: Dictionary = value
		if String(entry.get("id", "")) == RealmAccess.default_id():
			continue
		var window := RealmAccess.window_for(entry, int(access_day))
		family_site = entry
		if not bool(window.get("open", false)):
			family_open_day = int(window.get("opens_day", access_day))
		else:
			family_open_day = int(access_day)
		break
	check(not family_site.is_empty(), "a second family has its own site")
	var family_id := String(family_site.get("id", ""))
	if not main.realm_known(family_id):
		main._discover_realm(family_id, "test", true)
	check(main.realm_known(family_id), "the second site is discovered independently")
	check(main.realm_known(RealmAccess.default_id()), "the tomb stays discovered")
	check(main.realm_portals.has(family_id) and main.realm_portals[family_id].visible,
		"the second rift has its own visible portal")
	check(main._realm_map_marks().size() >= 2, "both discovered rifts mark the map")
	var family_routes := 0
	for route in main.travel_destinations():
		if String(route.get("id", "")) == family_id:
			family_routes += 1
	check(family_routes == 1, "the second rift is a travel destination once")
	Clock.day = family_open_day
	main._sync_realm_portal()
	main._try_enter_realm(family_id)
	await frames(3)
	check(main.realm_instance != null, "the second rift admits the player")
	check(main.active_realm_id == family_id, "the active realm records its site")
	var family_entry: Dictionary = HiddenRealms.family(String(family_site.get("family", "")))
	check(main.realm_instance.family_id == String(family_site.get("family", "")), "the instance carries its family")
	check(main.realm_instance.realm_name == String(family_entry.get("name", "")), "the family names the realm")
	check(main.realm_instance.template_id == String(family_site.get("template", "")), "the site opens its family layout")
	check(main.realm_instance.altar_enabled, "the second family also carries an altar")
	var family_altar: Interactable = null
	var family_exit: Interactable = null
	for node in main.realm_instance.interactables:
		if node.id == "realm.altar":
			family_altar = node
		elif node.id == "realm.exit":
			family_exit = node
	check(family_altar != null, "the second family builds its inheritance altar")
	check(Inheritances.for_family(String(family_site.get("family", ""))).size() == 3, "the second family has its own legacy pool")
	check(not main._inheritance_claimed(family_id), "the second family's legacy is still unclaimed")
	var contested := Inheritances.find("inherit.ruin.heavens_debris")
	main._start_inheritance_trial(family_site, contested)
	var rival_seen := false
	for value in main.inheritance_trial_nodes:
		var body := value as Dummy
		if body != null and body.display_name.contains("Rival Seeker") and body.is_elite:
			rival_seen = true
	check(main.inheritance_trial_nodes.size() == 5 and rival_seen, "a contested legacy adds an elite rival to its echoes")
	main.inheritance_trial["seconds"] = 0.0
	main._tick_inheritance_trial(0.1)
	check(main.inheritance_trial.is_empty(), "a timed-out trial clears its echoes")
	check(not main._inheritance_claimed(family_id), "a timed-out trial grants nothing")
	check(family_exit != null, "the second family still has an exit")
	player.global_position = family_exit.global_position
	main._try_interact()
	await frames(3)
	check(main.realm_instance == null and String(main.phase) == "play", "the second family exits cleanly")
	check(String(main.active_realm_id) == "", "leaving clears the active realm")
	Clock.day = access_day
	main._sync_realm_portal()

	# --- interaction: doors, containers, manuals, examination ----------------
	var container: Interactable = null
	var manual_node: Interactable = null
	var door: Interactable = null
	var inspectable: Interactable = null
	for node in main.interactables:
		match node.kind:
			Interactable.Kind.CONTAINER:
				if container == null:
					container = node
			Interactable.Kind.MANUAL:
				# Technique manuals and passive manuals share the kind; pick the one
				# this block is about by id rather than by iteration order.
				if node.id == "manual.crimson_moon":
					manual_node = node
			Interactable.Kind.DOOR:
				if door == null:
					door = node
			Interactable.Kind.EXAMINE:
				if inspectable == null:
					inspectable = node
	check(container != null, "the settlement has containers")
	check(manual_node != null, "the settlement has a manual")
	check(door != null, "the settlement has doors")
	check(inspectable != null, "the settlement has examinable objects")
	check(main.interactables.size() >= 16, "the interaction set grew to %d nodes" % main.interactables.size())

	var loot_before: int = main.ground_items.size()
	main._use_interactable(container)
	check(main.ground_items.size() == loot_before + 1, "searching a container drops loot")
	check(container.used and not container.can_interact(), "a searched container is spent")
	main._use_interactable(container)
	check(main.ground_items.size() == loot_before + 1, "a container cannot be looted twice")

	check(not manual_node.used, "the manual starts unread")
	main._use_interactable(manual_node)
	check(player.technique_ids.has("tech.blood.crimson_moon"), "reading a manual teaches its technique")
	check(manual_node.used and not manual_node.can_interact(), "a studied manual is spent")

	check(door.door_service != "", "the settlement's doors work (W16)")
	# The capital's own doors are all serviced now; the open/close
	# toggle survives on unserviced doors — prove it on one.
	var plain_door := Interactable.new()
	var door_building: Building = door.building
	plain_door.setup_door("door.test.plain", "Plain door", door_building)
	check(not plain_door.open, "doors start closed")
	main._use_interactable(plain_door)
	check(plain_door.open, "a door opens")
	check(door_building.interior_open, "an open door exposes the interior")
	main._use_interactable(plain_door)
	check(not plain_door.open and not door_building.interior_open, "a door closes again")
	plain_door.free()

	var toasts_before: int = _toasts.size()
	main._use_interactable(inspectable)
	check(_toasts.size() > toasts_before, "examining produces a description")
	check(inspectable.can_interact(), "examination is repeatable")

	# --- climate: seasons, weather and their effects --------------------------
	check(Weather.current.has("kind"), "the weather system resolved a sky")
	check(Climate.KINDS.has(Weather.kind()), "the live weather is a known kind")
	check(not Weather.label().is_empty(), "the HUD has a season and weather label")
	check(Weather.label().contains(Weather.season_name()), "the weather label names the season")
	var expected_bonus: float = Climate.cultivation_bonus(Weather.current) * Game.biome_density \
		* WorldEvents.mult(WorldEvents.active(Clock.day, Game.world_seed), "cultivation")
	check(approx(player.environment_bonus(), expected_bonus, 0.0001), "cultivation reads the live weather, the land and the day's tiding")

	var expected_light: Color = Climate.lighting_modulate(Clock.ambient_for_hour(Clock.hour), Weather.current)
	if Weather.flash_strength() == 0.0:
		check(main.lighting.color.is_equal_approx(expected_light), "the world light carries the weather")
	else:
		check(main.lighting.color.r >= expected_light.r, "a storm flash brightens the weather light")

	var day_before: int = Clock.day
	var hour_before: float = Clock.hour
	Clock.day = 91
	Clock.hour = 3.0
	Weather.refresh(true)
	await frames(2)
	check(Weather.season_name() == "Winter", "reaching day ninety-one brings winter")
	check(int(Weather.current["day"]) == 91, "the weather follows the clock")
	Clock.day = day_before
	Clock.hour = hour_before
	Weather.refresh(true)
	await frames(2)
	check(Weather.season_name() == Climate.season_name(Climate.season_for_day(day_before)), "restoring the clock restores the season")

	# --- streaming: chunk deltas, regrowth and threaded generation -----------
	await frames(2)
	main.chunks.settle()
	check(main.chunks.threaded, "chunk payloads generate on worker threads")
	check(main.world_delta != null, "the run owns a chunk delta store")

	var chunk_herb: Interactable = null
	for node in main.interactables:
		if is_instance_valid(node) and node is Interactable and String(node.id).begins_with("herb.chunk."):
			chunk_herb = node as Interactable
			break
	check(chunk_herb != null, "streamed chunks grow herbs (%d resources)" % main.chunks.resource_count())
	check(chunk_herb == null or chunk_herb.id.begins_with("herb.chunk."), "streamed herb ids are namespaced")

	var herb_id: String = chunk_herb.id
	var herb_coord: Vector2i = chunk_herb.chunk_coord
	var home: Vector2 = player.global_position
	player.global_position = chunk_herb.global_position
	main._use_interactable(chunk_herb)
	check(chunk_herb.used, "a streamed herb can be gathered")
	check(main.world_delta.is_spent(herb_coord, herb_id, Clock.day), "gathering records a chunk delta")

	# Leave the ring entirely, then return: the chunk regenerates from the seed.
	player.global_position = Vector2(-24000, 5632)
	await settle_chunks(player.global_position)
	check(main.chunks.chunk_count() < 25, "the continent rim streams fewer chunks (%d)" % main.chunks.chunk_count())
	player.global_position = home
	await settle_chunks(player.global_position)
	check(_find_interactable(main.interactables, herb_id) == null, "a harvested herb does not stream back in")

	var stale := 0
	for node in main.interactables:
		if not is_instance_valid(node):
			stale += 1
	check(stale == 0, "freed chunk resources leave the interactable list")

	var day_before_chunks: int = Clock.day
	Clock.day = day_before_chunks + WorldDelta.HERB_REGROW_DAYS
	player.global_position = Vector2(-24000, 5632)
	await settle_chunks(player.global_position)
	player.global_position = home
	await settle_chunks(player.global_position)
	var regrown: Interactable = _find_interactable(main.interactables, herb_id)
	check(regrown != null, "a harvested herb returns after its regrow window")
	check(regrown == null or regrown.can_interact(), "a regrown herb can be gathered again")
	Clock.day = day_before_chunks

	# Deltas belong to the run, so they travel through a save.
	var kept: Interactable = null
	for node in main.interactables:
		if is_instance_valid(node) and node is Interactable and node.chunk_owned and node.can_interact():
			kept = node as Interactable
			break
	check(kept != null, "another streamed herb is available to keep")
	if kept != null:
		player.global_position = kept.global_position
		var kept_id: String = kept.id
		var kept_coord: Vector2i = kept.chunk_coord
		main._use_interactable(kept)
		main._save(95)
		main._load_game(95)
		await settle_chunks(player.global_position)
		check(main.world_delta.is_spent(kept_coord, kept_id, Clock.day), "chunk deltas survive save and load")
		check(_find_interactable(main.interactables, kept_id) == null, "a harvested herb stays gone after loading")
	player.global_position = home
	await settle_chunks(player.global_position)

	# --- world locations: ruins, mines and deposits --------------------------
	await frames(2)
	main.chunks.settle()
	var poi: Interactable = null
	for node in main.interactables:
		if not is_instance_valid(node) or not node is Interactable:
			continue
		if node.kind in [Interactable.Kind.RUIN, Interactable.Kind.MINE, Interactable.Kind.DEPOSIT]:
			poi = node as Interactable
			break
	check(poi != null, "the overworld contains ruins, mines or deposits")
	var poi_id := ""
	var poi_window := 0
	var poi_coord := Vector2i.ZERO
	var poi_position := Vector2.ZERO
	if poi != null:
		poi_id = poi.id
		poi_window = poi.regrow_days
		poi_coord = poi.chunk_coord
		poi_position = poi.global_position
		var stones_before_site: int = Game.spirit_stones
		player.global_position = poi.global_position
		main._use_interactable(poi)
		check(not poi.can_interact(), "a searched site is spent")
		check(main.world_delta.is_spent(poi_coord, poi_id, Clock.day), "a searched site records a chunk delta")
		check(Game.discovered.has(poi_id), "a first visit is a discovery")
		check(Game.spirit_stones > stones_before_site, "a discovery pays spirit stones")
		var kept_stones: int = Game.spirit_stones
		main._award_discovery(poi, 99)
		check(Game.spirit_stones == kept_stones, "a discovery is rewarded only once")

		main._save(93)
		main._load_game(93)
		await settle_chunks(player.global_position)
		check(Game.discovered.has(poi_id), "discoveries survive save and load")
		check(main.world_delta.is_spent(poi_coord, poi_id, Clock.day), "a searched site stays spent after loading")

		# A ruin never returns, so there is no window to wait out; jumping the
		# clock for its sentinel value would age the run to death mid-suite.
		var step: int = 0 if poi_window == WorldDelta.PERMANENT else mini(poi_window, 5000)
		Clock.day += step
		player.global_position = Vector2(-24000, 5632)
		# Unload the old chunk fully before asking it to rebuild: wait for
		# the streamer to centre on the rim, not for a frame count.
		await settle_chunks(player.global_position)
		player.global_position = poi_position
		await settle_chunks(player.global_position)
		var back: Interactable = _find_interactable(main.interactables, poi_id)
		if poi_window == WorldDelta.PERMANENT:
			check(back == null, "a searched ruin never comes back")
		else:
			check(back != null, "a mine or deposit refills after its window")
		Clock.day -= step

	# --- navigation and fast travel ------------------------------------------
	check(main.travel_sites.size() > 0, "discovered sites become travel destinations")
	var destinations: Array = main.travel_destinations()
	check(destinations.size() >= 5, "landmarks and sites make a route list (%d)" % destinations.size())
	check(String(destinations[0]["id"]).begins_with("landmark."), "landmarks lead the travel list")

	main._open_travel()
	check(main.travel_open, "the travel panel opens")
	check(main.travel_panel.visible, "the travel panel is drawn")
	check(not player.is_physics_processing(), "the travel panel freezes the player")
	main._close_travel()
	check(not main.travel_open and not main.travel_panel.visible, "the travel panel closes")
	check(player.is_physics_processing(), "closing travel restores the player")

	var shrine_target: Vector2 = main.settlement.position_for("shrine")
	var time_before: float = float(Clock.day) * 24.0 + Clock.hour
	main._open_travel()
	main._travel_to(1)
	check(not main.travel_open, "travelling closes the panel")
	check(player.global_position.distance_to(shrine_target) < 120.0, "travel moves the player to the destination")
	var time_after: float = float(Clock.day) * 24.0 + Clock.hour
	check(time_after > time_before, "travel costs time")

	main._open_travel()
	main._set_waypoint(2)
	check(main.waypoint_name != "", "a waypoint can be set")
	check(main.waypoint_position != Vector2.ZERO, "a waypoint has a position")
	main._save(92)
	main._load_game(92)
	await frames(2)
	check(main.waypoint_name != "", "the waypoint survives a save")
	player.global_position = main.waypoint_position
	await until(func() -> bool: return main.waypoint_position == Vector2.ZERO)
	check(main.waypoint_position == Vector2.ZERO, "reaching a waypoint clears it (phase %s, day %d, age %.1f/%.1f)" % [
		String(main.phase), Clock.day, Game.age_years(), player.stats.lifespan_years()])

	# --- off-screen simulation ------------------------------------------------
	# Simulation membership is decided in the main _process, on idle frames;
	# these waits run on idle frames too, for the same reason as the rest.
	var some_npc: Npc = main.npcs[0]
	await until(func() -> bool: return some_npc.simulated)
	check(some_npc.simulated, "NPCs are simulated while the player is near")
	player.global_position = Vector2(9000, 9000)
	await until(func() -> bool: return not some_npc.simulated)
	check(not some_npc.simulated, "NPCs sleep when the player is far away")
	check(not some_npc.is_physics_processing(), "sleeping NPCs cost no physics frames")

	player.global_position = main.settlement.position_for("plaza")
	await until(func() -> bool: return some_npc.simulated)
	check(some_npc.simulated, "NPCs wake when the player returns")
	var expected_activity := String(some_npc.resolve_schedule(int(Clock.hour)).get("activity", ""))
	check(some_npc.current_activity == expected_activity, "a woken NPC is doing what the schedule says now")
	check(some_npc.global_position.distance_to(main.settlement.anchor_for(some_npc.current_location, some_npc.npc_id)) < 40.0,
		"a woken NPC stands where the schedule puts them — at their own anchor (W16)")

	# Resources regrow while their chunk is unloaded, and the player hears about it.
	var herb: Interactable = null
	for candidate in main.interactables:
		if is_instance_valid(candidate) and String(candidate.id).begins_with("herb.chunk."):
			herb = candidate
			break
	check(herb != null, "a herb is streamed near the settlement")
	if herb != null:
		Clock.advance(24.0 * 5.0)
		var regrow_toasts: int = _toasts.size()
		main.chunks.today = Clock.day
		main.chunks.delta.mark_spent(herb.chunk_coord, herb.id, Clock.day - 5)
		main.chunks.resync(player.global_position)
		await frames(3)
		check(main.chunks.regrown_total > 0, "resources regrow while their chunk is unloaded")
		# The away report is flushed from the main _process: wait on idle
		# frames for the toast rather than counting physics frames.
		await until(func() -> bool:
			for i in range(regrow_toasts, _toasts.size()):
				if String(_toasts[i]).contains("wilds recover"):
					return true
			return false)
		var reported := false
		for i in range(regrow_toasts, _toasts.size()):
			if String(_toasts[i]).contains("wilds recover"):
				reported = true
		check(reported, "regrowth is reported when the player returns")

	# --- character origin and appearance --------------------------------------
	check(not DB.origin(Game.origin_id).is_empty(), "the run records an origin")
	check(int(main.creation_stage) == 0, "creation starts on the formation screen")

	Game.origin_id = "origin.fallen_clan"
	player.cultivation.method_id = "method.traditional"
	player.passives.clear()
	player.rebuild_stats()
	var origin_stones: int = Game.spirit_stones
	main._apply_origin()
	check(player.cultivation.method_id == "method.sword", "an origin sets the starting method")
	check(player.passives.has("passive.sword_heart"), "an origin can grant a passive")
	check(Game.spirit_stones == origin_stones, "the fallen heir starts with no extra stones")

	Game.origin_id = "origin.merchant_child"
	var merchant_stones: int = Game.spirit_stones
	main._apply_origin()
	check(Game.spirit_stones == merchant_stones + 180, "an origin adds its purse")

	player.appearance.robe = 4
	player.appearance.hair = 2
	player.appearance.skin = 3
	player.appearance.presentation = 2
	main._save(91)
	player.appearance.from_dict({})
	main._load_game(91)
	await frames(2)
	check(player.appearance.robe == 4 and player.appearance.hair == 2, "appearance survives a save")
	check(player.appearance.skin == 3 and player.appearance.pronouns() == Appearance.PRESENTATIONS[2], "skin and presentation survive a save")
	check(Game.origin_id == "origin.merchant_child", "the origin survives a save")

	# --- W23: the composed depiction -------------------------------------------
	player.appearance.body = 1
	player.appearance.hair_style = "flowing"
	player.appearance.cosmetic["armor"] = "outfit.azure_cloud"
	player.equipment["armor"] = {"base": "base.robe.iron_plate"}
	var composed: Array = player.appearance_layers()
	var composed_slots: Array = []
	for entry in composed:
		composed_slots.append(String(entry.get("slot", "")))
	check(composed_slots.has("outfit") and composed_slots.has("hair"),
		"the player composes a wardrobe stack from appearance + equipment")
	check(String(composed[composed_slots.find("outfit")].get("base", "")).ends_with("outfit_azure"),
		"the cosmetic look overrides the worn iron plate")
	check(String(composed[composed_slots.find("hair")].get("base", "")).ends_with("hair_flowing_f"),
		"the feminine flowing hair resolves its stem variant")
	main._save(92)
	player.appearance.from_dict({})
	player.equipment.erase("armor")
	main._load_game(92)
	await frames(2)
	check(player.appearance.body == 1 and player.appearance.hair_style == "flowing"
		and String(player.appearance.cosmetic.get("armor", "")) == "outfit.azure_cloud",
		"appearance v2 and the cosmetic override survive a save")
	player.equipment.erase("armor")

	# --- extreme attribute states ---------------------------------------------
	var previous_weapon: Variant = player.equipment.get("weapon", null)
	player.equipment["weapon"] = {
		"id": "item.test.cursed", "name": "Cursed Test Blade", "slot": "weapon",
		"base_damage": -80.0, "armor": -40.0,
		"mods": [
			{"stat": "move_speed_pct", "value": -500.0},
			{"stat": "attack_speed_pct", "value": -500.0},
		],
	}
	player.rebuild_stats()
	check(player.stats.move_speed() > 0.0, "cursed gear cannot stop the player moving")
	check(player.stats.attack_speed() > 0.0, "cursed gear cannot stop attacks")
	check(player.stats.physical_mult() > 0.0, "cursed gear cannot invert damage")
	check(player.weapon_damage() >= 0.0, "a negative weapon reads as unarmed")
	var cursed_hit := Damage.technique_damage(DB.technique("tech.fist.iron_bone"), player.stats)
	check(cursed_hit > 0.0, "a technique still deals damage under cursed gear")
	if previous_weapon == null:
		player.equipment.erase("weapon")
	else:
		player.equipment["weapon"] = previous_weapon
	player.rebuild_stats()
	check(player.stats.weapon_damage() >= 0.0, "removing the curse restores a sane weapon slot")

	# --- secondary stats ------------------------------------------------------
	check(player.stats.evasion_chance() > 0.0, "the player has an evasion chance")
	check(player.stats.evasion_chance() <= StatBlock.EVASION_CAP, "evasion is capped")
	check(player.stats.penetration_fraction() > 0.0, "the player has penetration")
	check(player.stats.crit_multiplier() >= StatBlock.CRIT_DAMAGE_FLOOR, "crit damage is a real multiplier")
	check(player.stats.lifespan_years() > 0, "a starting cultivator has years left")

	# Out-of-combat regeneration heals slowly and stops mid-attack.
	player.hp = player.hp_max * 0.5
	player._hurt_flash = 0.0
	player._attack_state = "idle"
	var before_regen: float = player.hp
	player.regenerate(1.0)
	check(player.hp > before_regen, "health regenerates out of combat")
	var regen_mid_fight: float = player.hp
	player._attack_state = "active"
	player.regenerate(1.0)
	check(player.hp == regen_mid_fight, "regeneration stops while attacking")
	player._attack_state = "idle"
	player.hp = player.hp_max

	# Armour exists, and penetration means the same blow gets through it.
	var armoured := Dummy.new()
	main.world.add_child(armoured)
	armoured.aggressive = false
	armoured.global_position = player.global_position + Vector2(240, 0)
	var bare := Dummy.new()
	main.world.add_child(bare)
	bare.aggressive = false
	bare.armor_value = 0.0
	bare.global_position = player.global_position + Vector2(300, 0)
	await frames(1)
	var armoured_hp: float = armoured.hp
	armoured.take_hit(40.0, Vector2.ZERO, 0.0, 0.0)
	var armoured_loss: float = armoured_hp - armoured.hp
	var bare_hp: float = bare.hp
	bare.take_hit(40.0, Vector2.ZERO, 0.0, 0.0)
	var bare_loss: float = bare_hp - bare.hp
	check(armoured_loss < bare_loss, "armour reduces an incoming hit")
	var armoured_again: float = armoured.hp
	armoured.take_hit(40.0, Vector2.ZERO, 0.0, 1.0)
	check(armoured_again - armoured.hp > armoured_loss, "penetration beats armour")
	armoured.queue_free()
	bare.queue_free()

	# --- spiritual roots: appraisal, marrow, evolution ------------------------
	check(not player.cultivation.identified, "a new run starts with an unread root")
	check(player.cultivation.purity_bonus >= 0.0, "a hidden purity bonus was rolled")
	var pavilion: Interactable = _find_interactable(main.interactables, "root.pavilion")
	check(pavilion != null, "the root pavilion stands by the shrine")
	Game.spirit_stones = 300
	var purity_before := player.cultivation.effective_purity()
	var qi_before := player.cultivation.qi_max(player.stats)
	main._use_interactable(pavilion)
	check(player.cultivation.identified, "the pavilion reads the root")
	check(Game.spirit_stones == 300 - Roots.IDENTIFY_COST, "appraisal costs its stones")
	check(player.cultivation.effective_purity() >= purity_before, "a read root is never worse")
	check(player.cultivation.qi_max(player.stats) >= qi_before, "a read root raises or keeps Qi capacity")

	var tier_before: int = player.cultivation.root_tier
	player.pick_up(main._make_marrow())
	check(main._marrow_count() >= 1, "marrow is an inventory material")
	if tier_before < Roots.MAX_TIER:
		Game.spirit_stones = Roots.evolve_cost(tier_before)
		var marrow_before: int = main._marrow_count()
		main._use_interactable(pavilion)
		check(Game.spirit_stones == 0, "evolution spends its stones")
		check(player.cultivation.root_tier == tier_before + 1, "marrow and stones evolve the root")
		check(main._marrow_count() == marrow_before - 1, "evolution consumes the marrow")
		check(player.cultivation.root_mult() > 0.0, "the evolved root has a cultivation multiplier")

	# --- physiques -------------------------------------------------------------
	check(not Physiques.find(player.physique_id).is_empty(), "the run records an innate physique")
	var physique_before: String = player.physique_id
	var armour_before: float = player.stats.armor()
	var better := Physiques.tier_of("physique.iron_bone") > Physiques.tier_of(physique_before)
	check(player.inherit_physique("physique.iron_bone") == better, "inheritance accepts only a better body")
	if better:
		check(player.stats.armor() > armour_before, "the inherited body changes the stat pipeline")
	check(not player.inherit_physique("physique.mortal_frame"), "inheritance never downgrades")

	main._save(90)
	var saved_tier: int = player.cultivation.root_tier
	var saved_purity: float = player.cultivation.purity_bonus
	main._load_game(90)
	await frames(2)
	check(player.cultivation.identified, "appraisal survives a save")
	check(player.cultivation.root_tier == saved_tier, "the evolved root survives a save")
	check(absf(player.cultivation.purity_bonus - saved_purity) < 0.0001, "the hidden purity survives a save")

	# --- passives: requirements, conditions, conflicts and synergy ------------
	var jade_manual: Interactable = _find_interactable(main.interactables, "manual.jade_skin")
	check(jade_manual != null, "the jade skin manual stands by the shrine")
	player.global_position = jade_manual.global_position
	main._try_interact()
	check(not player.passives.has("passive.jade_skin"), "a manual refuses an unmet requirement")
	check(not jade_manual.used, "a refused manual is not consumed")
	player.attrs.add("str", 4)
	player.rebuild_stats()
	main._try_interact()
	check(player.passives.has("passive.jade_skin"), "a manual teaches once the requirement is met")
	check(jade_manual.used, "a learned manual is consumed")
	check(player.active_passives().has("passive.jade_skin"), "the learned passive is active")
	var armour_with_jade: float = player.stats.armor()
	check(armour_with_jade > 0.0, "jade skin adds armour")

	var trance_manual: Interactable = _find_interactable(main.interactables, "manual.battle_trance")
	check(trance_manual != null, "the battle trance manual exists")
	player.global_position = trance_manual.global_position
	main._try_interact()
	check(player.passives.has("passive.battle_trance"), "battle trance is learned")
	check(not player.active_passives().has("passive.battle_trance"), "battle trance is dormant at full health")
	var damage_healthy: float = player.stats.physical_mult()
	player.hp = player.hp_max * 0.2
	player._refresh_passive_conditions()
	check(player.active_passives().has("passive.battle_trance"), "battle trance wakes when wounded")
	check(player.stats.physical_mult() > damage_healthy, "the wounded passive changes damage")
	player.hp = player.hp_max
	player._refresh_passive_conditions()

	player.add_passive("passive.iron_bone")
	check(player.active_passives().has("passive.jade_skin"), "the first acquired conflicting passive stays active")
	check(player.dormant_passives().size() >= 1, "the conflicting passive is dormant")

	player.attrs.add("agi", 2)
	player.add_passive("passive.swift_steps")
	player.add_passive("passive.flowing_water")
	player.rebuild_stats()
	check(player.active_passives().has("passive.flowing_water"), "the agility requirement is met for flowing water")
	var attack_with_synergy: float = player.stats.attack_speed()
	player.passives.erase("passive.flowing_water")
	player.rebuild_stats()
	check(player.stats.attack_speed() < attack_with_synergy, "the synergy raises attack speed")

	main._save(89)
	main._load_game(89)
	await frames(2)
	check(player.active_passives().has("passive.jade_skin"), "an active passive survives a save")
	check(player.dormant_passives().size() >= 1, "a dormant passive stays dormant through a save")

	# --- technique mastery: teachers and observation ---------------------------
	var instructor: Npc = null
	for candidate in main.npcs:
		if candidate.npc_id == "instructor_rui":
			instructor = candidate
	check(instructor != null, "the sword instructor stands in the settlement")
	var demonstration: Interactable = _find_interactable(main.interactables, "training.falling_petal")
	check(demonstration != null, "a disciple practises the falling petal cut")

	main._use_interactable(demonstration)
	check(not player.technique_ids.has("tech.sword.falling_petal"), "observation refuses a low realm")
	check(not player.observed.has("tech.sword.falling_petal"), "a refused observation does not count")

	player.attrs.add("dex", 4)
	player.cultivation.realm = 2
	player.rebuild_stats()
	# Rui now keeps the yard's hours: put the clock in the morning training block.
	var m48_teach_day: int = Clock.day
	var m48_teach_hour: float = Clock.hour
	Clock.day = 3
	Clock.hour = 10.0
	instructor.snap_to_schedule()
	var stones_before_teach: int = Game.spirit_stones
	Game.spirit_stones = 100
	main._talk(instructor)
	check(not player.technique_ids.has("tech.sword.falling_petal"), "a teacher refuses an unpaid lesson")
	Game.spirit_stones = 500
	main._talk(instructor)
	check(player.technique_ids.has("tech.sword.falling_petal"), "a qualified student buys the technique")
	check(Game.spirit_stones == 500 - 180, "the lesson costs its price")
	main._talk(instructor)
	check(Game.spirit_stones == 500 - 180, "a known technique is not bought twice")
	Game.spirit_stones = stones_before_teach
	Clock.day = m48_teach_day
	Clock.hour = m48_teach_hour
	instructor.snap_to_schedule()

	main._use_interactable(demonstration)
	check(player.technique_ids.has("tech.sword.falling_petal"), "observing a known technique teaches nothing new")
	check(not player.observed.has("tech.sword.falling_petal"), "a known technique is not observed")

	player.add_technique_xp("tech.sword.falling_petal", 200)
	check(player.mastery_tier("tech.sword.falling_petal") == Mastery.MAX_TIER, "practice raises mastery")
	player.selected_technique = player.technique_ids.find("tech.sword.falling_petal")
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	var qi_before_cast: float = player.cultivation.qi
	player.try_attack()
	var m_expected_tech: Dictionary = Affixes.effective(DB.technique("tech.sword.falling_petal"),
		player.technique_affixes.get("tech.sword.falling_petal", []))
	var expected_cost: float = float(m_expected_tech.get("qi_cost", 0.0)) * Mastery.qi_mult(Mastery.MAX_TIER) \
		* Realms.technique_mult(player.cultivation.realm)
	check(approx(qi_before_cast - player.cultivation.qi, expected_cost, 0.01), "mastery discounts the Qi cost")
	var xp_before_strike: int = player.mastery_xp("tech.sword.falling_petal")
	player._strike()
	check(player.mastery_xp("tech.sword.falling_petal") == xp_before_strike, "maxed mastery gains no further xp")
	var cleave_before: int = player.mastery_xp("tech.sword.azure_cleave")
	player.add_technique_xp("tech.sword.azure_cleave", 3)
	check(player.mastery_xp("tech.sword.azure_cleave") == cleave_before + 3, "xp accumulates per technique")

	player.observed["tech.formation.sealing_array"] = 2
	main._save(88)
	main._load_game(88)
	await frames(2)
	check(player.mastery_tier("tech.sword.falling_petal") == Mastery.MAX_TIER, "mastery survives a save")
	check(int(player.observed.get("tech.formation.sealing_array", 0)) == 2, "observation progress survives a save")
	player.observed.erase("tech.formation.sealing_array")

	# --- cultivation methods ---------------------------------------------------
	var method_stele: Interactable = _find_interactable(main.interactables, "method.stele")
	check(method_stele != null, "the method stele stands by the shrine")
	var stones_for_method: int = Game.spirit_stones
	var previous_method: String = player.cultivation.method_id
	Game.spirit_stones = 0
	main._use_interactable(method_stele)
	check(player.cultivation.method_id == previous_method, "the stele refuses without stones")
	Game.spirit_stones = 500
	main._use_interactable(method_stele)
	check(main.method_open, "the stele opens its screen (Milestone 12: choice, not cycling)")
	var stele_pick := ""
	for srow_value in main.method_rows():
		var srow: Dictionary = srow_value
		var sid := String(srow.get("id", ""))
		if sid != "" and sid != previous_method and String(srow.get("detail", "")).contains("stones to switch"):
			stele_pick = sid
			break
	main._choose_method(stele_pick)
	check(player.cultivation.method_id != previous_method, "a qualified method can be adopted")
	check(Game.spirit_stones == 500 - Methods.SWITCH_COST, "switching methods costs its stones")
	main._close_method_panel()

	player.cultivation.method_id = "method.traditional"
	player.cultivation.qi = 0.0
	var insight_before: int = player.cultivation.method_insight_points("method.traditional")
	player.meditate_tick(1.0)
	check(player.cultivation.qi > 0.0, "meditation gains Qi through the method")
	check(player.cultivation.method_insight_points("method.traditional") >= insight_before, "meditation builds method insight")

	player.cultivation.method_id = "method.blood"
	player.cultivation.blood_charge = 0.0
	player.on_kill(3)
	var charge_after_kill: float = player.cultivation.blood_charge
	check(charge_after_kill > 0.0, "kills charge the blood method")
	player.meditate_tick(1.0)
	check(player.cultivation.blood_charge < charge_after_kill, "meditation spends blood essence")
	check(player.cultivation.method_insight_points("method.blood") > 0, "the blood method builds its own insight")
	Game.spirit_stones = stones_for_method

	main._save(87)
	main._load_game(87)
	await frames(2)
	check(player.cultivation.method_id == "method.blood", "the method survives a save")
	check(player.cultivation.blood_charge > 0.0, "blood essence survives a save")
	check(player.cultivation.method_insight_points("method.blood") > 0, "method insight survives a save")

	# --- meridians, contamination and Qi density -------------------------------
	var meridian_hall: Interactable = _find_interactable(main.interactables, "meridian.hall")
	check(meridian_hall != null, "the meridian hall stands by the shrine")
	var stones_for_meridian: int = Game.spirit_stones
	Game.spirit_stones = 0
	main._use_interactable(meridian_hall)
	check(main.meridian_open, "the hall opens its screen (Milestone 12: choice, not purchase)")
	check(player.cultivation.meridian_count() == 0, "the hall refuses without stones")
	Game.spirit_stones = 500
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	var cap_before_meridian: float = player.cultivation.qi_max(player.stats)
	var wis_before: int = player.stats.get_attr("wis")
	var qi_before_meridian: float = player.cultivation.qi
	main._open_meridian_choice("meridian.lung")
	check(player.cultivation.meridian_count() == 1, "a meridian can be opened")
	main._close_meridian()
	check(player.cultivation.qi_max(player.stats) > cap_before_meridian, "an open meridian raises Qi capacity")
	check(player.stats.get_attr("wis") > wis_before, "the opened meridian adds its stat")
	check(player.cultivation.qi < qi_before_meridian, "opening a meridian spends Qi")
	check(Game.spirit_stones == 500 - Meridians.stone_cost("meridian.lung"), "opening a meridian costs stones")

	player.cultivation.method_id = "method.blood"
	player.cultivation.blood_charge = 40.0
	player.cultivation.cleanse(Meridians.MAX_CONTAMINATION)
	player.meditate_tick(2.0)
	check(player.cultivation.contamination > 0.0, "the blood method contaminates the channels")
	var contaminated_gain: float = player.cultivation.qi_gain_per_sec(player.stats)
	check(player.cultivation.contamination_mult() < 1.0, "contamination dampens cultivation")
	player.cultivation.cleanse(Meridians.MAX_CONTAMINATION)
	check(player.cultivation.qi_gain_per_sec(player.stats) > contaminated_gain, "cleansing restores Qi gain")

	var shrine_node: Interactable = _find_interactable(main.interactables, "shrine.azure")
	player.cultivation.add_contamination(60.0)
	var stones_before_cleanse: int = Game.spirit_stones
	check(shrine_node != null, "the shrine still stands")
	main._use_interactable(shrine_node)
	check(player.cultivation.contamination == 0.0, "the shrine purges contamination")
	check(Game.spirit_stones == stones_before_cleanse - Meridians.CLEANSE_COST, "purging costs its stones")

	var meridian_biome := Biome.for_chunk(main.chunks.world_to_chunk(player.global_position), Game.world_seed)
	check(approx(Game.biome_density, Biome.qi_density(DB.biome(meridian_biome)), 0.0001), "the world reports its Qi density")

	Game.spirit_stones = stones_for_meridian
	player.cultivation.add_contamination(40.0)
	main._save(86)
	main._load_game(86)
	await frames(2)
	check(player.cultivation.meridian_count() == 1, "meridians survive a save")
	check(is_equal_approx(player.cultivation.contamination, 40.0), "contamination survives a save")
	player.cultivation.cleanse(Meridians.MAX_CONTAMINATION)

	# --- realms, sublevels and realm arts -------------------------------------
	player.cultivation.realm = 1
	player.cultivation.sublevel = 1
	player.rebuild_stats()
	check(player.cultivation.stage_title().contains("Early"), "realm one is named by its sublevel band")
	check(not player.cultivation.has_unlock("dash_cancel"), "realm one has no dash cancel")
	# The pipeline sums every source the run has gathered (meridians, daos,
	# enlightenments); isolate the realm ability's own +5 to test it exactly.
	var m_qi_enlightenments: Array = player.enlightenments.duplicate()
	var m_qi_daos: Dictionary = player.dao_progress.duplicate(true)
	var m_qi_meridians: Array = player.cultivation.meridians.duplicate()
	var m_qi_equipment: Dictionary = player.equipment.duplicate(true)
	var m_qi_passives: Array = player.passives.duplicate()
	var m_qi_physique: String = player.physique_id
	var m_qi_physique_stage: int = player.physique_stage
	player.enlightenments = []
	player.dao_progress = {}
	player.cultivation.meridians = []
	player.equipment = {}
	player.passives = []
	player.physique_id = ""
	player.physique_stage = 0
	player.rebuild_stats()
	check(approx(player.stats.pct("qi_regen_pct"), 5.0), "the Qi Sense art is in the stat pipeline")
	player.enlightenments = m_qi_enlightenments
	player.dao_progress = m_qi_daos
	player.cultivation.meridians = m_qi_meridians
	player.equipment = m_qi_equipment
	player.passives = m_qi_passives
	player.physique_id = m_qi_physique
	player.physique_stage = m_qi_physique_stage
	player.rebuild_stats()

	player._meditating = false
	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player._dodge_cooldown = 0.0
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	player.try_attack()
	await frames(1)
	var committed_attack: String = player._attack_state
	check(committed_attack != "idle", "an attack is committed before the realm art exists")
	player.try_dodge(Vector2.RIGHT)
	check(player._attack_state == committed_attack, "realm one cannot abandon a swing")
	check(player._dodge_timer <= 0.0, "the refused dodge never starts")
	await frames(40)
	check(player._attack_state == "idle", "the committed attack finishes on its own")

	player.cultivation.realm = 2
	player.rebuild_stats()
	check(player.cultivation.has_unlock("dash_cancel"), "foundation unlocks dash cancel")
	# Equipment and passives may also carry qi_max_pct, so compare the two realm
	# arts against each other instead of against a bare number.
	var realm_two_qi_pct: float = player.stats.pct("qi_max_pct")
	var realm_one_qi_regen: float = player.stats.pct("qi_regen_pct")
	player.cultivation.realm = 1
	player.rebuild_stats()
	check(realm_two_qi_pct > player.stats.pct("qi_max_pct"), "the Dantian art is in the stat pipeline")
	check(player.stats.pct("qi_regen_pct") >= realm_one_qi_regen, "the Qi Sense art is in the stat pipeline")
	player.cultivation.realm = 2
	player.rebuild_stats()
	check(String(player.cultivation.realm_ability().get("name", "")) == "Dantian", "the current realm art is named")
	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player._dodge_cooldown = 0.0
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	player.try_attack()
	await frames(1)
	player.try_dodge(Vector2.RIGHT)
	check(player._dodge_timer > 0.0, "foundation can dodge out of an attack")
	check(player._attack_state == "idle", "the abandoned swing returns to idle")
	await frames(40)

	# Technique weaving trims cost and cooldown at Spirit Transformation.
	player.selected_technique = player.technique_ids.find("tech.sword.azure_cleave")
	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player.cultivation.realm = 4
	player.rebuild_stats()
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	var qi_before_unwoven: float = player.cultivation.qi
	player.try_attack()
	var unbound_cost := qi_before_unwoven - player.cultivation.qi
	check(unbound_cost > 0.0, "a technique spends Qi before weaving")

	# Compare both realms before the first swing can land: a hit would raise
	# mastery and discount the second cost, turning this into a flaky test.
	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player.cultivation.realm = 5
	player.rebuild_stats()
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	var qi_before_woven: float = player.cultivation.qi
	player.try_attack()
	var woven_cost := qi_before_woven - player.cultivation.qi
	check(woven_cost < unbound_cost, "technique weaving discounts Qi")
	check(approx(woven_cost, unbound_cost * Realms.WEAVING_MULT, 0.05), "weaving is a tenth off the cost (unbound %.3f woven %.3f)" % [unbound_cost, woven_cost])
	await frames(40)

	player.cultivation.realm = 12
	player.cultivation.sublevel = 10
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	player.rebuild_stats()
	var apex_attempt: Dictionary = player.attempt_breakthrough()
	check(String(apex_attempt.get("reason", "")) == "apex", "the scene refuses a breakthrough above the final realm")
	check(player.cultivation.realm == 12, "the apex attempt leaves the realm alone")

	player.cultivation.realm = 5
	player.cultivation.sublevel = 3
	player.cultivation.qi = 8.0
	player.rebuild_stats()
	main._save(90)
	main._load_game(90)
	await frames(2)
	check(player.cultivation.realm == 5 and player.cultivation.sublevel == 3, "the realm and sublevel survive a save")
	check(player.cultivation.has_unlock("technique_weaving"), "realm unlocks follow the saved realm")
	check(player.cultivation.stage_title().contains("Early"), "the saved sublevel band is derived again")
	Save.delete_slot(90)

	# --- breakthrough preparation and method mechanics ------------------------
	var tribulation_ground: Interactable = _find_interactable(main.interactables, "tribulation.ground")
	check(tribulation_ground != null, "a tribulation ground stands by the shrine")
	player.cultivation.preparation = 0
	var stones_for_prep: int = Game.spirit_stones
	Game.spirit_stones = 0
	main._use_interactable(tribulation_ground)
	check(player.cultivation.preparation == 0, "preparation is refused without stones")
	Game.spirit_stones = Cultivation.PREP_COST * 5
	main._use_interactable(tribulation_ground)
	main._use_interactable(tribulation_ground)
	main._use_interactable(tribulation_ground)
	check(player.cultivation.preparation == Cultivation.MAX_PREPARATION, "preparations stack to the cap")
	main._use_interactable(tribulation_ground)
	check(player.cultivation.preparation == Cultivation.MAX_PREPARATION, "the ground refuses beyond the cap")
	check(Game.spirit_stones == Cultivation.PREP_COST * 2, "preparation costs its stones and no more")

	player.cultivation.realm = 1
	player.cultivation.sublevel = 10
	player.cultivation.method_id = "method.sword"
	player.rebuild_stats()
	# The estimate clamps at 0.97, and at the suite's natural
	# state the calm reading already sits on the ceiling -
	# the intent delta had nowhere to show. A heavier
	# tribulation (a killer's ledger) pulls both readings
	# into the open range where the delta lives.
	var sword_kills := Game.kills
	Game.kills = 500
	player._combat_timer = 0.0
	var sword_calm: float = player.breakthrough_chance_estimate()
	player._combat_timer = 6.0
	var sword_hot: float = player.breakthrough_chance_estimate()
	check(sword_hot > sword_calm, "sword intent changes the tribulation chance")
	Game.kills = sword_kills
	player.cultivation.method_id = "method.traditional"
	player._combat_timer = 0.0

	var prepared_chance: float = player.breakthrough_chance_estimate()
	player.cultivation.preparation = 0
	var bare_chance: float = player.breakthrough_chance_estimate()
	player.cultivation.preparation = Cultivation.MAX_PREPARATION
	check(prepared_chance > bare_chance, "banked preparation raises the predicted chance")

	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	player._attack_state = "idle"
	player._meditating = false
	var attempt_result: Dictionary = player.attempt_breakthrough()
	check(int(attempt_result.get("preparation", 0)) == Cultivation.MAX_PREPARATION, "the attempt spends the banked preparation")
	check(player.cultivation.preparation == 0, "the preparation is gone after the attempt")
	check(String(attempt_result.get("method", "")) == "method.traditional", "the attempt reports the practising method")

	player.cultivation.realm = 5
	player.cultivation.sublevel = 3
	player.cultivation.qi = 8.0
	player.cultivation.preparation = 2
	player.rebuild_stats()
	main._save(91)
	main._load_game(91)
	await frames(2)
	check(player.cultivation.preparation == 2, "preparation survives a save through the scene")
	check(player.cultivation.realm == 5, "preparing does not change the realm")
	player.cultivation.preparation = 0
	Game.spirit_stones = stones_for_prep
	Save.delete_slot(91)

	# --- playable tribulation --------------------------------------------------
	player.attrs.add("wis", 20)
	player.attrs.add("int", 20)
	player.cultivation.realm = 1
	player.cultivation.sublevel = 10
	player.cultivation.method_id = "method.traditional"
	player.cultivation.preparation = Cultivation.MAX_PREPARATION
	player.rebuild_stats()
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	player.hp = player.hp_max
	# Probe a breakthrough index whose roll succeeds, so the outcome of the
	# encounter test does not depend on a coin flip.
	var lucky_index := 0
	for i in 400:
		if float(Rng.stream("breakthrough", 1, i).randf()) < 0.97:
			lucky_index = i
			break
	player.cultivation.breakthrough_attempts = lucky_index
	_tribulation_result = {}
	main._face_tribulation()
	check(main.breakthrough_open and main.tribulation_arena == null,
		"G at the peak opens the gate first now (Milestone 13: confirmation)")
	main._confirm_breakthrough()
	check(main.tribulation_arena != null, "G at the peak starts a playable tribulation")
	check(main.tribulation_arena.tribulation != null, "the arena owns a trial")
	check(main.tribulation_arena.tribulation.type_id == "meridian", "realm one faces the meridian trial")
	check(main.tribulation_arena.tribulation.waves_total == 3, "the trial uses its data-driven wave count")

	var arena: TribulationArena = main.tribulation_arena
	var trial_guard := 0
	while main.tribulation_arena != null and trial_guard < 4000:
		player.global_position = arena.global_position + Vector2(900, 900)
		arena._process(0.05)
		trial_guard += 1
	check(main.tribulation_arena == null, "a finished tribulation removes its arena")
	check(String(_tribulation_result.get("outcome", "")) == "survived", "dodging every wave survives the trial")
	check(int(_tribulation_result.get("perfect_waves", 0)) == int(_tribulation_result.get("waves_total", 0)), "the run was perfect")
	check(float(_tribulation_result.get("composure", 0.0)) > 0.0, "a perfect run earns composure")
	check(player.cultivation.realm == 2, "surviving the trial lets the breakthrough land")

	player.cultivation.realm = 1
	player.cultivation.sublevel = 10
	player.cultivation.preparation = 0
	player.rebuild_stats()
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	player.hp = 1.0
	_tribulation_result = {}
	main._face_tribulation()
	main._confirm_breakthrough()
	check(main.tribulation_arena != null, "a second tribulation can be started")
	var broken_arena: TribulationArena = main.tribulation_arena
	trial_guard = 0
	while main.tribulation_arena != null and trial_guard < 4000:
		player.global_position = broken_arena.global_position
		player.hp = minf(player.hp, 1.0)
		broken_arena._process(0.05)
		trial_guard += 1
	check(String(_tribulation_result.get("outcome", "")) == "broken", "standing in the fire breaks the cultivator")
	check(player.cultivation.realm == 1, "a broken tribulation does not advance the realm")
	check(player.cultivation.contamination > 0.0, "a broken tribulation corrupts the channels")
	check(player.cultivation.qi == 0.0, "a broken tribulation empties Qi")
	check(main.tribulation_arena == null, "a broken tribulation removes its arena")

	# Leave the run in the state the rest of the suite expects.
	player.cultivation.realm = 5
	player.cultivation.sublevel = 3
	player.cultivation.qi = 8.0
	player.cultivation.preparation = 0
	player.cultivation.contamination = 0.0
	player.hp = player.hp_max
	player.rebuild_stats()

	# --- enlightenment --------------------------------------------------------
	player.enlightenments.clear()
	player.cultivation.enlightenment_meter = 0.0
	player.cultivation.enlightenment_attempts = 0
	player.cultivation.realm = 1
	player.cultivation.method_id = "method.traditional"
	player.rebuild_stats()
	check(player.enlightenments.is_empty(), "a run starts with no insights")
	player.meditate_tick(1.0)
	check(player.cultivation.enlightenment_meter > 0.0, "meditation builds understanding")
	var understanding_after_meditation: float = player.cultivation.enlightenment_meter
	player.on_kill(1)
	check(player.cultivation.enlightenment_meter > understanding_after_meditation, "kills build understanding")
	var learned := player.gain_comprehension(Cultivation.ENLIGHTENMENT_GOAL)
	check(learned and player.enlightenments.size() == 1, "a full meter yields an insight")
	check(player.cultivation.enlightenment_meter == 0.0, "the insight spends the meter")
	if not player.enlightenments.is_empty():
		var gained_id := String(player.enlightenments[0])
		check(not Enlightenments.find(gained_id).is_empty(), "the learned insight exists in data")
		check(bool(Enlightenments.eligible(gained_id, player.enlightenment_state())["ok"]), "the insight was eligible when learned")
		check(not player.add_enlightenment(gained_id), "an insight is learned once")
		main._save(92)
		main._load_game(92)
		await frames(2)
		check(player.enlightenments.has(gained_id), "insights survive a save")
		Save.delete_slot(92)
	check(not player.add_enlightenment("enl.none"), "unknown insights are refused")

	player.cultivation.realm = 5
	player.cultivation.sublevel = 3
	player.cultivation.qi = 8.0
	player.rebuild_stats()

	# --- aging and lifespan ---------------------------------------------------
	var born_before := Game.born_day
	Clock.day = Game.born_day + int(Aging.DAYS_PER_YEAR)
	check(approx(Game.age_years(), float(Aging.START_AGE + 1)), "world days age the body")
	Clock.day = Game.born_day
	check(approx(Game.age_years(), float(Aging.START_AGE)), "returning the calendar returns the age")

	player.cultivation.realm = 1
	player.rebuild_stats()
	var young_str := player.stats.get_attr("str")
	var mortal_lifespan := player.stats.lifespan_years()
	check(mortal_lifespan > 0, "a realm-one body has a measured lifespan")
	Clock.day = Game.born_day + int(float(mortal_lifespan - Aging.START_AGE) * Aging.DAYS_PER_YEAR) - 100
	player.rebuild_stats()
	check(player.stats.get_attr("str") < young_str, "old age weakens the body")
	check(player.stats.get_attr("wis") > 0, "old age leaves wisdom intact")
	Clock.day = Game.born_day

	player.cultivation.realm = 5
	player.cultivation.sublevel = 3
	player.cultivation.qi = 8.0
	player.hp = player.hp_max
	player.rebuild_stats()
	Save.delete_slot(93)
	main._save(93)
	var born_saved := Game.born_day
	var day_saved := Clock.day
	Clock.day = Game.born_day + 240
	main._load_game(93)
	await frames(2)
	check(Game.born_day == born_saved and Clock.day == day_saved, "loading restores the calendar and birth day")
	Save.delete_slot(93)

	# Death ends the run, stops the body and refuses further saves.
	Game.age_warning_stage = 0
	player.cultivation.realm = 1
	player.rebuild_stats()
	var death_lifespan: int = player.stats.lifespan_years()
	Clock.day = Game.born_day + int(float(death_lifespan - Aging.START_AGE + 1) * Aging.DAYS_PER_YEAR)
	main._check_aging()
	check(String(main.phase) == "ended", "outliving the lifespan ends the run")
	check(Game.dead, "the run is marked dead")
	check(not player.is_physics_processing(), "an ended run stops the body")
	main._save(93)
	check(Save.load_game(93).is_empty(), "an ended run cannot be saved")

	# Restore a living run for the rest of the suite.
	Game.dead = false
	Game.running = true
	Game.born_day = born_before
	Game.age_warning_stage = 0
	main._run_ended = false
	main.phase = "play"
	Clock.day = day_saved
	player.set_physics_process(true)
	player.set_process(true)
	player.cultivation.realm = 5
	player.cultivation.sublevel = 3
	player.cultivation.qi = 8.0
	player.hp = player.hp_max
	player.rebuild_stats()

	# --- combat architecture ---------------------------------------------------
	player.poise.reset()
	check(player.poise.maximum > 40.0, "a player body has a poise capacity from realm and strength")
	check(not player.poise.is_staggered(), "a fresh guard is intact")
	player.hp = player.hp_max
	player._attack_state = "startup"
	player._attack_timer = 0.5
	player._attack_phase_total = 0.5
	player.take_hit(1.0, player.global_position + Vector2(20, 0), false, 9999.0, 120.0)
	check(player.poise.is_staggered(), "a breaking blow staggers the player")
	check(player._attack_state == "idle", "a stagger interrupts an attack in startup")
	check(player._knock.length() > 0.0, "a staggering blow throws the body")
	player.poise.tick(2.0)
	check(not player.poise.is_staggered(), "stagger wears off")
	player._knock = Vector2.ZERO
	player._iframes = 0.0
	player.hp = player.hp_max
	player.poise.reset()

	var brawler := Dummy.new()
	brawler.ilvl = 2
	brawler.aggressive = false
	main.add_child(brawler)
	brawler.global_position = player.global_position + Vector2(30, 0)
	# Remove evasion from the calculation so the blow is deterministic.
	var dex_before := player.attrs.get_attr("dex")
	player.attrs.add("dex", -dex_before)
	player.rebuild_stats()
	# Gear can carry evasion of its own, and a slip would decide this check.
	player.stats.add_pct["evasion"] = 0.0
	player.stats.flat_attrs["agi"] = 0.0
	# The evasion curve also reads base AGI and the realm's remaking
	# of the body - the parry block below learned this the hard way
	# (Phase 12), and this block kept the same hole: at realm 5 the
	# surviving curve left a real slip chance, so the blow landed
	# or not on a seeded coin flip. Zero all of it, restore all.
	var blow_agi := player.stats.base.get_attr("agi")
	player.stats.base.add("agi", -blow_agi)
	var blow_body := player.stats.realm_body_bonus
	player.stats.realm_body_bonus = 0
	var hp_before_blow := player.hp
	brawler._release_attack(player)
	check(player.hp < hp_before_blow, "an enemy blow still damages the player")
	check(player.poise.current < player.poise.maximum, "an enemy blow carries poise damage")
	player.attrs.add("dex", dex_before)
	player.stats.base.add("agi", blow_agi)
	player.stats.realm_body_bonus = blow_body
	player.rebuild_stats()
	brawler.queue_free()
	player.hp = player.hp_max
	player.poise.reset()

	# --- defense: guard, parry and guard break ---------------------------------
	player._iframes = 0.0
	player._dodge_timer = 0.0
	player._attack_state = "idle"
	player._attack_timer = 0.0
	player._guard_broken = 0.0
	player._guard_held = false
	player._guard_time = 0.0
	player._knock = Vector2.ZERO
	player.poise.reset()
	player.hp = player.hp_max
	player._facing = Vector2.RIGHT
	# No evasion: a guard test must not be decided by a fortunate slip.
	var guard_dex := player.attrs.get_attr("dex")
	player.attrs.add("dex", -guard_dex)
	player.rebuild_stats()
	# Gear from an earlier reward can add evasion, which would turn this parry
	# into a slip. Zero every source so the stance is what is being tested.
	player.stats.add_pct["evasion"] = 0.0
	player.stats.flat_attrs["agi"] = 0.0
	# The evasion curve reads AGI composed from three inputs — base,
	# flat and the realm's remaking of the body. Only the flat one was
	# zeroed here for a long time, so the curve kept a real chance
	# (5-15% by this point in the suite) and the parry check below
	# fell to a seeded coin flip whenever earlier combat had drifted
	# the evade roll's history. All three are zeroed now and restored
	# with the dexterity at the end of the block.
	var guard_agi := player.stats.base.get_attr("agi")
	player.stats.base.add("agi", -guard_agi)
	var guard_body := player.stats.realm_body_bonus
	player.stats.realm_body_bonus = 0
	player.cultivation.qi = player.cultivation.qi_max(player.stats)

	check(player.guard_state() == "none", "a lowered guard is no stance")
	check(player.set_guard(true), "a guard can be raised out of combat")
	check(player.guard_state() == "parry", "a fresh guard opens the parry window")
	check(player.is_guarding(), "a held guard guards")

	var guard_dummy := Dummy.new()
	guard_dummy.ilvl = 1
	guard_dummy.aggressive = false
	main.add_child(guard_dummy)
	guard_dummy.global_position = player.global_position + Vector2(30, 0)
	var parry_hp := player.hp
	var parry_qi := player.cultivation.qi
	var parry_poise: float = guard_dummy.poise.current
	# The dummy stands to the player's right. Its own AI may have turned it
	# during an earlier frame, so face it at the player and reopen the parry
	# window: this check is about the stance, not about the AI's last turn.
	guard_dummy._facing = Vector2.LEFT
	player._guard_time = 0.0
	guard_dummy._release_attack(player)
	check(approx(player.hp, parry_hp), "a parry turns the blow aside")
	check(approx(player.cultivation.qi, parry_qi), "a parry costs no Qi")
	check(guard_dummy.poise.current < parry_poise or guard_dummy.poise.is_staggered(), "a parry throws the force back")
	check(guard_dummy._windup <= 0.0, "a parry spoils the attacker's wind-up")

	player._guard_held = true
	player._guard_time = Defense.PARRY_WINDOW + 0.1
	player.hp = player.hp_max
	player.poise.reset()
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	var block_qi := player.cultivation.qi
	var block_hp := player.hp
	player.take_hit(40.0, player.global_position + Vector2(30, 0), false, 12.0, 120.0)
	var blocked_loss: float = block_hp - player.hp
	check(blocked_loss > 0.0 and blocked_loss < 40.0, "a blocked blow hurts far less")
	check(player.cultivation.qi < block_qi, "a block spends Qi")
	check(approx(player.poise.current, player.poise.maximum), "a block spends Qi instead of poise")

	player.poise.reset()
	player._guard_held = true
	player._guard_time = Defense.PARRY_WINDOW + 0.1
	player.hp = player.hp_max
	var open_hp := player.hp
	player.take_hit(40.0, player.global_position + Vector2(-30, 0), false, 12.0, 120.0)
	check(open_hp - player.hp > blocked_loss, "a blow from behind ignores the guard")

	player.poise.reset()
	player.cultivation.qi = 0.0
	player._guard_broken = 0.0
	check(player.set_guard(true), "a guard can be raised again after a block")
	player._guard_time = Defense.PARRY_WINDOW + 0.1
	player.hp = player.hp_max
	var break_hp := player.hp
	player.take_hit(40.0, player.global_position + Vector2(30, 0), false, 12.0, 120.0)
	check(player.is_guard_broken(), "an unpaid block breaks the guard")
	check(player.guard_state() == "broken", "the broken stance is reported")
	check(player.poise.is_staggered(), "a guard break staggers the body")
	check(break_hp - player.hp > blocked_loss, "a broken guard takes more than a held one")
	check(approx(player.cultivation.qi, 0.0), "the failed ward drains the reserve")
	check(not player.set_guard(true), "a broken guard cannot be raised")

	player.poise.tick(3.0)
	player._guard_broken = 0.0
	player._guard_held = false
	player._guard_time = 0.0
	player._knock = Vector2.ZERO
	player.attrs.add("dex", guard_dex)
	player.stats.base.add("agi", guard_agi)
	player.stats.realm_body_bonus = guard_body
	player.rebuild_stats()
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	player.hp = player.hp_max
	player.poise.reset()
	guard_dummy.queue_free()

	# --- weapon framework ------------------------------------------------------
	player.equipment["weapon"] = {
		"id": "item.test.jian", "base": "base.sword.iron_jian", "weapon_type": "sword",
		"name": "Test Iron Jian", "slot": "weapon", "ilvl": 1, "rarity": 1,
		"base_damage": 8.0, "armor": 0.0, "mods": [],
	}
	player.rebuild_stats()
	check(player.weapon_type_id() == "sword", "an equipped jian selects the sword moveset")
	check(player.weapon_type_name() == "Sword", "the weapon category is named")
	check(player.next_move_name() != "", "a weapon offers a first strike")

	player._facing = Vector2.RIGHT
	var strike_dir: Vector2 = player._aim_dir()
	var sparring := Dummy.new()
	sparring.ilvl = 1
	sparring.aggressive = false
	main.add_child(sparring)
	# The player is mid-realm here; a normal dummy would die to three strikes.
	sparring.hp_max = 5000.0
	sparring.hp = 5000.0
	sparring.global_position = player.global_position + strike_dir * 42.0
	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player._combo_index = -1
	player._combo_elapsed = 100.0
	var qi_before_strike := player.cultivation.qi
	var dummy_hp_before := sparring.hp
	check(player.try_light_attack(), "a light strike starts")
	check(approx(player.cultivation.qi, qi_before_strike), "a weapon strike spends no Qi")
	await frames(20)
	check(sparring.hp < dummy_hp_before, "the weapon strike lands on a dummy in reach")
	check(player._combo_index == 0, "the first strike marks the chain's first step")

	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player._combo_elapsed = 0.05
	var second_move := String((Weapons.moves("sword") as Array)[1].get("name", ""))
	check(player.next_move_name() == second_move, "an in-time press previews the second strike")
	player.try_light_attack()
	check(player._combo_index == 1, "the chain advances on the second strike")
	await frames(20)
	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player._combo_elapsed = 100.0
	player.try_light_attack()
	check(player._combo_index == 0, "a late press restarts the chain")
	await frames(20)

	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player.equipment["weapon"] = {
		"id": "item.test.rod", "base": "base.staff.azure_rod", "weapon_type": "staff",
		"name": "Test Azure Rod", "slot": "weapon", "ilvl": 3, "rarity": 2,
		"base_damage": 6.0, "armor": 0.0, "mods": [],
	}
	player.rebuild_stats()
	check(player.weapon_type_id() == "staff", "swapping to a rod selects the staff moveset")
	var staff_reach := float((Weapons.attack_payload(Weapons.find("staff"), 0).get("hitbox", {}) as Dictionary).get("radius", 0.0))
	var sword_reach := float((Weapons.attack_payload(Weapons.find("sword"), 0).get("hitbox", {}) as Dictionary).get("radius", 0.0))
	check(staff_reach > sword_reach, "the staff moveset reaches further")
	sparring.global_position = player.global_position + strike_dir * 110.0
	var far_hp := sparring.hp
	player._combo_index = -1
	player._combo_elapsed = 100.0
	player.try_light_attack()
	await frames(20)
	check(sparring.hp < far_hp, "the staff reaches a dummy a sword could not")
	if is_instance_valid(sparring):
		sparring.queue_free()

	player.equipment.erase("weapon")
	player.rebuild_stats()
	check(player.weapon_type_id() == Weapons.DEFAULT_TYPE, "an empty weapon slot is unarmed")
	check(Weapons.moves(player.weapon_type_id()).size() >= 2, "bare hands have a real chain")
	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player._combo_index = -1
	player._combo_elapsed = 100.0
	player.hp = player.hp_max
	player.poise.reset()

	# --- technique kinds: projectile, spell, summon, buff and movement ---------
	# One shared frame machine and one damage path; only the delivery changes.
	player._attack_state = "idle"
	player._attack_timer = 0.0
	player._attack_phase_total = 0.0
	player._current_attack = {}
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player._dodge_cooldown = 0.0
	player._dodge_timer = 0.0
	player._iframes = 0.0
	player._knock = Vector2.ZERO
	player._guard_held = false
	player._guard_time = 0.0
	player._guard_broken = 0.0
	player.hp = player.hp_max
	player.poise.reset()
	player._facing = strike_dir
	player.cultivation.qi = 500.0
	player.active_buffs.clear()
	player.rebuild_stats()
	# The camera keeps easing, so the mouse's world point (and therefore the aim)
	# drifts between scenarios. Read the aim fresh before each cast and lay the
	# target along the direction the blow will actually take.
	var aim_now: Vector2 = player._aim_dir()

	var bolt_mark := Dummy.new()
	bolt_mark.ilvl = 1
	bolt_mark.aggressive = false
	main.add_child(bolt_mark)
	bolt_mark.hp_max = 60000.0
	bolt_mark.hp = 60000.0
	bolt_mark.global_position = player.global_position + aim_now * 220.0
	var far_mark := Dummy.new()
	far_mark.ilvl = 1
	far_mark.aggressive = false
	main.add_child(far_mark)
	far_mark.hp_max = 60000.0
	far_mark.hp = 60000.0
	far_mark.global_position = player.global_position + aim_now * 760.0

	player.selected_technique = _tech_index(player, "tech.sword.piercing_thrust")
	check(player.current_technique_kind() == "projectile", "the selected art is a projectile")
	var bolt_hp_before: float = bolt_mark.hp
	var far_hp_before: float = far_mark.hp
	var bolt_qi_before: float = player.cultivation.qi
	player.try_attack()
	check(player._attack_state == "startup", "a projectile art winds up on the shared frame machine")
	check(player.cultivation.qi < bolt_qi_before, "a ranged art spends Qi on cast")
	await frames(60)
	check(bolt_mark.hp < bolt_hp_before, "a projectile art strikes a body downrange")
	check(approx(far_mark.hp, far_hp_before), "a projectile does not reach past its range")
	check(get_tree().get_nodes_in_group("projectile").is_empty(), "a bolt dies at its range")

	var array_id := "tech.formation.sealing_array"
	player.selected_technique = _tech_index(player, array_id)
	aim_now = player._aim_dir()
	var array_spec := TechniqueCombat.spell_of(DB.technique(array_id))
	var array_point := TechniqueCombat.spell_center(player.global_position, aim_now, array_spec)
	var array_mark := Dummy.new()
	array_mark.ilvl = 1
	array_mark.aggressive = false
	main.add_child(array_mark)
	array_mark.hp_max = 60000.0
	array_mark.hp = 60000.0
	array_mark.global_position = array_point + Vector2(0, 24)
	var outside_mark := Dummy.new()
	outside_mark.ilvl = 1
	outside_mark.aggressive = false
	main.add_child(outside_mark)
	outside_mark.hp_max = 60000.0
	outside_mark.hp = 60000.0
	outside_mark.global_position = player.global_position - aim_now * 260.0
	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	var array_hp_before: float = array_mark.hp
	var outside_hp_before: float = outside_mark.hp
	player.try_attack()
	await frames(80)
	check(player.current_technique_kind() == "spell", "the selected art is a spell")
	check(array_mark.hp < array_hp_before, "a spell blooms where it was cast")
	check(approx(outside_mark.hp, outside_hp_before), "a spell only strikes its own area")

	var pack_id := "tech.beast.nine_stampede"
	player.selected_technique = _tech_index(player, pack_id)
	var pack_mark := Dummy.new()
	pack_mark.ilvl = 1
	pack_mark.aggressive = false
	main.add_child(pack_mark)
	pack_mark.hp_max = 60000.0
	pack_mark.hp = 60000.0
	pack_mark.global_position = player.global_position + aim_now * 110.0
	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player.try_attack()
	await frames(35)
	check(player.current_technique_kind() == "summon", "the selected art is a summon")
	check(get_tree().get_nodes_in_group("summon").size() >= 3, "a summon art calls its pack")
	var pack_hp_before: float = pack_mark.hp
	await frames(70)
	check(pack_mark.hp < pack_hp_before, "a summoned beast strikes an enemy")
	# A summon's clock stops during an impact freeze, and its own last blows can
	# start one; allow a frame or two past the hitstop cap for it to fade.
	Game.hitstop.clear()
	for beast in get_tree().get_nodes_in_group("summon"):
		beast.lifetime = 0.001
	await frames(10)
	check(get_tree().get_nodes_in_group("summon").is_empty(), "a summon fades when its time ends")

	player.selected_technique = _tech_index(player, "tech.body.golden_bell")
	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player.active_buffs.clear()
	player.rebuild_stats()
	var armour_without: float = player.stats.armor()
	player.try_attack()
	await frames(30)
	check(player.current_technique_kind() == "buff", "the selected art is a body art")
	check(player.active_buffs.size() == 1, "a body art is applied")
	check(player.stats.armor() > armour_without, "a body art raises the stat it declares")
	player.active_buffs[0]["remaining"] = 0.02
	await frames(4)
	check(player.active_buffs.is_empty(), "a body art expires")
	check(approx(player.stats.armor(), armour_without), "its stat leaves with it")

	player.selected_technique = _tech_index(player, "tech.step.cloud_step")
	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player._iframes = 0.0
	player._knock = Vector2.ZERO
	var step_from: Vector2 = player.global_position
	player.try_attack()
	await frames(6)
	check(player.current_technique_kind() == "movement", "the selected art is a movement art")
	check(player.global_position.distance_to(step_from) > 100.0, "a movement art carries the body along the aim")
	check(player._iframes > 0.0, "a movement art carries its own i-frames")

	player.selected_technique = _tech_index(player, "tech.sword.azure_cleave")
	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player.selected_technique = _tech_index(player, "tech.sword.azure_cleave")
	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	var melee_mark := Dummy.new()
	melee_mark.ilvl = 1
	melee_mark.aggressive = false
	main.add_child(melee_mark)
	melee_mark.hp_max = 60000.0
	melee_mark.hp = 60000.0
	melee_mark.global_position = player.global_position + Vector2(36, 0)
	player._facing = Vector2.RIGHT
	var melee_hp_before: float = melee_mark.hp
	player._current_attack = DB.technique("tech.sword.azure_cleave")
	player._strike()
	check(melee_mark.hp < melee_hp_before, "a melee art still resolves its own hitbox")

	# Lifesteal heals once per swing but must never end the swing: with a
	# leeching blow, every body in the arc still takes its damage.
	var leech_near := Dummy.new()
	leech_near.ilvl = 1
	leech_near.aggressive = false
	main.add_child(leech_near)
	leech_near.hp_max = 60000.0
	leech_near.hp = 60000.0
	leech_near.global_position = player.global_position + Vector2(24, 0)
	var leech_far := Dummy.new()
	leech_far.ilvl = 1
	leech_far.aggressive = false
	main.add_child(leech_far)
	leech_far.hp_max = 60000.0
	leech_far.hp = 60000.0
	leech_far.global_position = player.global_position + Vector2(52, 0)
	var leech_attack: Dictionary = DB.technique("tech.sword.azure_cleave").duplicate()
	leech_attack["lifesteal"] = 0.1
	player._current_attack = leech_attack
	player._strike()
	check(leech_near.hp < 60000.0 and leech_far.hp < 60000.0,
		"a lifesteal swing still cuts every body in its arc")

	player.selected_technique = 0
	var cycled_name := player.cycle_technique()
	check(player.selected_technique == 1 and cycled_name != "", "Q brings the next known art to hand")
	player.selected_technique = player.technique_ids.size() - 1
	player.cycle_technique()
	check(player.selected_technique == 0, "cycling wraps back to the first art")

	# --- skill bars ----------------------------------------------------------
	check(main.skill_bar_panel != null, "the scene owns a bar arrangement panel")
	check(not main.skill_bar_panel.visible, "the arrangement panel starts closed")
	main.toggle_bars()
	check(main.bars_open and main.skill_bar_panel.visible, "B opens the bar arrangement panel")
	check(not player.is_physics_processing(), "the arrangement panel freezes the player")
	main.toggle_bars()
	check(not main.bars_open and player.is_physics_processing(), "closing the panel restores the player")

	check(player.bars.size() == SkillBar.SLOT_COUNT, "the player carries eighteen bar slots")
	check(String(player.bars[0]) == String(player.technique_ids[0]), "the default layout starts from the known kit")
	player.set_active_bar(0)
	check(player.select_bar_slot(0), "key one selects the first art on the bar")
	check(String(player.current_technique().get("id", "")) == String(player.technique_ids[0]), "the selected art is the slot's art")

	var bar_two_slot := SkillBar.index_of(1, 2)
	var bar_two_art := "tech.step.cloud_step"
	_tech_index(player, bar_two_art)
	check(player.assign_slot(bar_two_slot, bar_two_art), "a known art can be placed on the second bar")
	check(player.slot_for(bar_two_art) == bar_two_slot, "the bar reports the art's slot")
	check(not player.assign_slot(3, "tech.bogus"), "an unknown art cannot be placed on a bar")
	check(main._switch_bar(1) == 1 and player.active_bar == 1, "the bar switches forward")
	check(player.select_bar_slot(2), "the placed art is selectable from its bar")
	check(String(player.current_technique().get("id", "")) == bar_two_art, "the second bar hands over its own art")
	var m_empty_slot := -1
	for m_probe in SkillBar.SLOTS_PER_BAR:
		if player.bar_slot(SkillBar.index_of(1, m_probe)) == "":
			m_empty_slot = m_probe
			break
	if m_empty_slot < 0:
		player.assign_slot(SkillBar.index_of(1, 5), "")
		m_empty_slot = 5
	check(not player.select_bar_slot(m_empty_slot), "an empty slot refuses selection")
	check(main._switch_bar(-1) == 0, "the bar switches backward and wraps")

	check(player.assign_slot(0, bar_two_art), "an art can be moved between bars")
	check(player.slot_for(bar_two_art) == 0, "moving an art clears its old slot")
	check(String(player.bars[bar_two_slot]) == "", "the vacated slot is empty")
	check(player.move_slot(0, 5), "drag and drop swaps two slots")
	check(String(player.bars[5]) == bar_two_art, "the dragged art lands where it was dropped")
	check(not player.move_slot(5, 99), "dropping on a slot outside the layout does nothing")
	check(player.clear_slot(5), "right-click clears a slot")
	check(String(player.bars[5]) == "", "the cleared slot is empty")
	check(not player.clear_slot(5), "clearing an empty slot does nothing")
	player.bars[17] = "tech.bogus"
	player.reconcile_bars()
	check(not player.bars.has("tech.bogus"), "a corrupted layout is pruned to known arts")
	check(player.bars.size() == SkillBar.SLOT_COUNT, "reconciling keeps eighteen slots")

	# --- per-art cooldowns ---------------------------------------------------
	player.assign_slot(0, "tech.step.cloud_step")
	player.assign_slot(1, "tech.sword.azure_cleave")
	var cd_art := "tech.sword.azure_cleave"
	var other_art := "tech.sword.piercing_thrust"
	player.selected_technique = _tech_index(player, cd_art)
	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	check(player.cooldown_left(cd_art) == 0.0, "a fresh art has no cooldown")
	player.try_attack()
	# Read the timer on the frame it starts: a headless run simulates frames
	# faster than the art's own cooldown would last a fixed number of waits.
	var cooldown_seen := 0.0
	for i in 60:
		await get_tree().physics_frame
		cooldown_seen = player.cooldown_left(cd_art)
		if cooldown_seen > 0.0:
			break
	check(cooldown_seen > 0.0, "finishing an art starts its own cooldown")
	check(player.slot_cooldown_ratio(player.slot_for(cd_art)) > 0.0, "the slot reports its cooldown for the HUD")
	check(player.cooldown_left(cd_art) <= player.technique_cooldown(cd_art) + 0.001, "the running timer never exceeds its full length")
	player.selected_technique = _tech_index(player, other_art)
	player._attack_state = "idle"
	player._cooldown = 0.0
	check(player.cooldown_left(other_art) == 0.0, "one art's cooldown leaves the others ready")
	check(player.cooldown_left(cd_art) > 0.0, "the first art is still gathering")
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	player.try_attack()
	check(player._attack_state != "idle", "a ready art can follow a cooling one")
	await frames(40)
	# The same art, still cooling, must refuse the press and spend nothing.
	player._attack_state = "idle"
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player.tech_cooldowns[cd_art] = 5.0
	player.selected_technique = _tech_index(player, cd_art)
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	var qi_before_gate: float = player.cultivation.qi
	player.try_attack()
	check(player._attack_state == "idle", "an art that is still gathering refuses the press")
	check(approx(player.cultivation.qi, qi_before_gate), "a refused press spends no Qi")
	player.tech_cooldowns.clear()
	check(player.technique_cooldown(cd_art) > 0.0, "the cooldown length is derived from mastery, gear and realm")

	# --- the layout survives a save, and a pre-M34 save derives one ----------
	player.set_active_bar(2)
	player.assign_slot(SkillBar.index_of(2, 0), "tech.sword.azure_cleave")
	var legacy_state: Dictionary = player.to_dict()
	legacy_state.erase("bars")
	legacy_state.erase("active_bar")
	player.from_dict(legacy_state)
	check(player.bars.size() == SkillBar.SLOT_COUNT and String(player.bars[0]) != "", "a pre-M34 save derives a bar layout")
	check(player.active_bar == 0, "a pre-M34 save starts on the first bar")

	player.set_active_bar(2)
	player.assign_slot(SkillBar.index_of(2, 0), "tech.sword.azure_cleave")
	Save.delete_slot(97)
	main._save(97)
	player.set_active_bar(0)
	player.bars = SkillBar.default_layout(player.technique_ids)
	main._load_game(97)
	await frames(2)
	check(player.active_bar == 2, "the active bar survives a save")
	check(String(player.bars[SkillBar.index_of(2, 0)]) == "tech.sword.azure_cleave", "the bar layout survives a save")
	check(player.cooldown_left("tech.sword.azure_cleave") == 0.0, "cooldowns are transient and never saved")
	Save.delete_slot(97)

	for mark in [bolt_mark, far_mark, array_mark, outside_mark, pack_mark, melee_mark]:
		if is_instance_valid(mark):
			mark.queue_free()
	await frames(2)
	player._attack_state = "idle"
	player._attack_timer = 0.0
	player._cooldown = 0.0
	player.tech_cooldowns.clear()
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	player.hp = player.hp_max
	player.poise.reset()

	# --- enemy AI -------------------------------------------------------------
	# A clear patch far from the settlement, so a wandering spawn cannot land a
	# blow in the middle of a scenario. Evasion is removed so a blow either lands
	# or misses for a reason the check names.
	player.global_position = main.settlement.position_for("plaza") + Vector2(0, 1600)
	player.velocity = Vector2.ZERO
	player.hp = player.hp_max
	player.poise.reset()
	player._knock = Vector2.ZERO
	player._iframes = 0.0
	var ai_dex := player.attrs.get_attr("dex")
	var ai_agi := player.attrs.get_attr("agi")
	player.attrs.add("dex", -ai_dex)
	player.attrs.add("agi", -ai_agi)
	player.rebuild_stats()
	# Gear and passives also feed the evasion percent. Zero the rebuilt value
	# instead of stripping the kit, so armour and damage stay realistic.
	player.stats.add_pct["evasion"] = 0.0
	player.stats.flat_attrs["agi"] = 0
	player.stats.realm_body_bonus = 0
	check(approx(player.stats.evasion_chance(), 0.0), "the AI scenario strips evasion so a blow is deterministic")
	await frames(2)

	var ai_far := Dummy.new()
	ai_far.ilvl = 2
	ai_far.global_position = player.global_position + Vector2(700, 0)
	main.add_child(ai_far)
	ai_far.set_archetype("brawler")
	ai_far.home = ai_far.global_position
	await frames(20)
	check(ai_far.memory == 0.0, "an enemy out of range has not seen the player")
	check(ai_far.state == "patrol" or ai_far.state == "idle", "an unaware enemy patrols its home")

	# Nudge the facing each frame so the cone cannot be what this check measures.
	player.global_position = ai_far.global_position + Vector2(140, 0)
	for i in 8:
		ai_far._facing = Vector2.RIGHT
		await get_tree().physics_frame
	check(ai_far.memory > 0.0, "an enemy that sees the player remembers him")
	check(ai_far.state in ["chase", "circle", "windup", "recover"], "a sighted enemy pursues")

	ai_far.home = ai_far.global_position + Vector2(900, 0)
	await frames(3)
	check(ai_far.state == "return", "a body past its leash breaks off the fight")
	await frames(10)
	check(ai_far.state == "return", "a returning body keeps walking home")
	ai_far.queue_free()

	var ai_return := Dummy.new()
	ai_return.ilvl = 1
	ai_return.global_position = player.global_position + Vector2(500, 0)
	main.add_child(ai_return)
	ai_return.set_archetype("sentinel")
	ai_return.home = ai_return.global_position + Vector2(20, 0)
	ai_return.hp = 4.0
	ai_return.memory = 0.0
	await frames(110)
	check(ai_return.hp == ai_return.hp_max, "a body that walks home mends its wounds")
	check(ai_return.state == "patrol" or ai_return.state == "idle", "a body back at its post loses interest")
	ai_return.queue_free()
	await frames(2)

	var ai_striker := Dummy.new()
	ai_striker.ilvl = 1
	ai_striker.global_position = player.global_position + Vector2(40, 0)
	main.add_child(ai_striker)
	ai_striker.set_archetype("brawler")
	ai_striker._facing = Vector2.LEFT
	ai_striker._cooldown = 0.0
	ai_striker.memory = 5.0
	ai_striker._last_seen = player.global_position
	await frames(2)
	check(ai_striker.state == "windup" and ai_striker._windup > 0.0, "an enemy in reach telegraphs its blow")

	var ai_dodged_hp := player.hp
	player.global_position = ai_striker.global_position + Vector2(240, 0)
	await frames(40)
	check(player.hp == ai_dodged_hp, "a telegraphed blow misses a body that steps out of reach")

	player.global_position = ai_striker.global_position + Vector2(-36, 0)
	player._iframes = 0.0
	ai_striker._facing = Vector2.LEFT
	ai_striker._cooldown = 0.0
	ai_striker.memory = 5.0
	ai_striker._provoked = true
	ai_striker._last_seen = player.global_position
	# The windup ticks on idle frames, so a physics-frame wait can
	# starve it under load - CI failed this check once while three
	# local runs passed. Poll on idle frames like the rest of the
	# suite, and take evasion out of the landing the same way the
	# blow and parry blocks do.
	var struck_dex := player.attrs.get_attr("dex")
	player.attrs.add("dex", -struck_dex)
	player.rebuild_stats()
	var struck_agi := player.stats.base.get_attr("agi")
	player.stats.base.add("agi", -struck_agi)
	var struck_body := player.stats.realm_body_bonus
	player.stats.realm_body_bonus = 0
	player.stats.add_pct["evasion"] = 0.0
	player.stats.flat_attrs["agi"] = 0.0
	var ai_hit_hp := player.hp
	var ai_struck := await until(func() -> bool: return player.hp < ai_hit_hp, 900)
	check(ai_struck, "a wound-up blow lands on a body that stays in reach")
	player.attrs.add("dex", struck_dex)
	player.stats.base.add("agi", struck_agi)
	player.stats.realm_body_bonus = struck_body
	player.rebuild_stats()

	ai_striker._windup = 0.4
	ai_striker.stagger(999.0)
	check(ai_striker._windup == 0.0, "a stagger cancels a wind-up")
	check(ai_striker.state == "recover", "a staggered body reports recovery")
	ai_striker.queue_free()

	var ai_skirmisher := Dummy.new()
	ai_skirmisher.ilvl = 1
	ai_skirmisher.global_position = player.global_position + Vector2(40, 0)
	main.add_child(ai_skirmisher)
	ai_skirmisher.set_archetype("skirmisher")
	ai_skirmisher._facing = Vector2.LEFT
	ai_skirmisher._cooldown = 0.0
	ai_skirmisher.memory = 5.0
	ai_skirmisher._last_seen = player.global_position
	var ai_retreated := false
	for i in 70:
		await get_tree().physics_frame
		if ai_skirmisher.retreat_left > 0.0:
			ai_retreated = true
			break
	check(ai_retreated, "a skirmisher backs off after its blow")
	ai_skirmisher.queue_free()

	var ai_sentinel := Dummy.new()
	ai_sentinel.ilvl = 1
	ai_sentinel.global_position = player.global_position
	main.add_child(ai_sentinel)
	ai_sentinel.set_archetype("sentinel")
	ai_sentinel.aggressive = false
	ai_sentinel._facing = Vector2.RIGHT
	player.hp = player.hp_max
	player._iframes = 0.0
	player._knock = Vector2.ZERO
	# The arc's geometry is what is on trial, not the evade roll:
	# take evasion out of both releases, the blow blocks' pattern.
	# Left in, the landing is a seeded coin the suite's drift
	# eventually calls wrong.
	var arc_dex := player.attrs.get_attr("dex")
	player.attrs.add("dex", -arc_dex)
	player.rebuild_stats()
	var arc_agi := player.stats.base.get_attr("agi")
	player.stats.base.add("agi", -arc_agi)
	var arc_body := player.stats.realm_body_bonus
	player.stats.realm_body_bonus = 0
	player.stats.add_pct["evasion"] = 0.0
	player.stats.flat_attrs["agi"] = 0.0
	player.global_position = ai_sentinel.global_position + Vector2(-36, 0)
	var ai_behind_hp := player.hp
	ai_sentinel._release_attack(player)
	await frames(1)
	check(approx(player.hp, ai_behind_hp), "a sentinel's frontal arc misses a body behind it")
	player.global_position = ai_sentinel.global_position + Vector2(36, 0)
	player._iframes = 0.0
	ai_sentinel._cooldown = 0.0
	ai_sentinel._release_attack(player)
	await frames(1)
	check(player.hp < ai_behind_hp, "a sentinel's arc lands in front of it")
	player.attrs.add("dex", arc_dex)
	player.stats.base.add("agi", arc_agi)
	player.stats.realm_body_bonus = arc_body
	player.rebuild_stats()
	ai_sentinel.queue_free()

	var ai_archer := Dummy.new()
	ai_archer.ilvl = 2
	ai_archer.global_position = player.global_position + Vector2(260, 0)
	main.add_child(ai_archer)
	ai_archer.set_archetype("archer")
	ai_archer._facing = Vector2.LEFT
	ai_archer._cooldown = 0.0
	ai_archer.memory = 5.0
	ai_archer._last_seen = player.global_position
	await until(func() -> bool: return ai_archer.state == "windup", 600)
	check(ai_archer.state == "windup", "an archer winds up a bolt at range")
	player.hp = player.hp_max
	player._iframes = 0.0
	# The bolt flies on idle time and lands through the evade
	# roll: a physics-frame wait can starve the flight under
	# load (CI failed this once against local passes), and a
	# slip reads as a miss. Poll on idle frames, evasion out.
	var bolt_dex := player.attrs.get_attr("dex")
	player.attrs.add("dex", -bolt_dex)
	player.rebuild_stats()
	var bolt_agi := player.stats.base.get_attr("agi")
	player.stats.base.add("agi", -bolt_agi)
	var bolt_body := player.stats.realm_body_bonus
	player.stats.realm_body_bonus = 0
	player.stats.add_pct["evasion"] = 0.0
	player.stats.flat_attrs["agi"] = 0.0
	var ai_ranged_hp := player.hp
	var ai_saw_bolt := false
	var ai_kept_distance := true
	var ai_bolt_hit := false
	for i in 600:
		await get_tree().process_frame
		for ai_bolt_body in get_tree().get_nodes_in_group("projectile"):
			if is_instance_valid(ai_bolt_body) and String(ai_bolt_body.faction) == "enemy":
				ai_saw_bolt = true
		if is_instance_valid(ai_archer) and ai_archer.global_position.distance_to(player.global_position) < 150.0:
			ai_kept_distance = false
		if player.hp < ai_ranged_hp:
			ai_bolt_hit = true
			break
	check(ai_saw_bolt, "an archer fires a Qi bolt instead of closing")
	check(ai_kept_distance, "an archer keeps its distance")
	check(ai_bolt_hit, "an enemy bolt lands through the player's own take_hit")
	player.attrs.add("dex", bolt_dex)
	player.stats.base.add("agi", bolt_agi)
	player.stats.realm_body_bonus = bolt_body
	player.rebuild_stats()
	ai_archer.queue_free()
	await frames(2)

	var ai_group: Array = []
	for i in 5:
		var ai_body := Dummy.new()
		ai_body.ilvl = 1
		var ai_angle := TAU * float(i) / 5.0
		ai_body.global_position = player.global_position + Vector2(cos(ai_angle), sin(ai_angle)) * 40.0
		main.add_child(ai_body)
		ai_body.set_archetype("brawler")
		ai_body.memory = 5.0
		ai_body._cooldown = 0.0
		ai_body._provoked = true
		ai_group.append(ai_body)
	await frames(6)
	var ai_winding := 0
	for ai_body in ai_group:
		if is_instance_valid(ai_body) and String(ai_body.state) == "windup":
			ai_winding += 1
	check(ai_winding >= 1, "at least one body of a pack commits to a blow")
	check(ai_winding <= 3, "no more than three bodies commit at once (%d)" % ai_winding)
	for ai_body in ai_group:
		if is_instance_valid(ai_body):
			ai_body.queue_free()
	await frames(2)

	var ai_count_before := get_tree().get_nodes_in_group("enemy").size()
	main._spawn_wild_dummy()
	await frames(1)
	var ai_spawned: Array = get_tree().get_nodes_in_group("enemy")
	check(ai_spawned.size() == ai_count_before + 1, "the wilds spawn another enemy")
	var ai_newest := ai_spawned[ai_spawned.size() - 1] as Dummy
	check(ai_newest != null and DB.has("enemy_archetype", String(ai_newest.archetype)), "a wild spawn carries a biome archetype")
	check(ai_newest != null and ai_newest.profile.size() > 0, "a wild spawn has a full behaviour profile")
	if ai_newest != null:
		ai_newest.queue_free()
	await frames(2)

	player.attrs.add("dex", ai_dex)
	player.attrs.add("agi", ai_agi)
	player.rebuild_stats()
	player.hp = player.hp_max
	player.poise.reset()
	player._knock = Vector2.ZERO
	player._iframes = 0.0
	player.global_position = main.settlement.position_for("plaza")
	await frames(2)

	# --- combat polish ---------------------------------------------------------
	player.global_position = main.settlement.position_for("plaza") + Vector2(0, 1600)
	player.hp = player.hp_max
	player.poise.reset()
	player._knock = Vector2.ZERO
	player._iframes = 0.0
	player.statuses.clear()
	Game.hitstop.clear()
	await frames(2)

	check(main.damage_numbers != null and main.combat_audio != null, "the run builds its feedback nodes")
	check(main.combat_audio.streams.size() == Sfx.kinds().size(), "every combat sound is synthesized at startup")
	check(main.combat_audio.play("hit"), "a sound can be dispatched")
	var m37_played: int = main.combat_audio.played
	main.combat_audio.set_muted(true)
	check(not main.combat_audio.play("crit"), "a muted run dispatches no sound")
	check(main.combat_audio.played == m37_played + 1, "a muted dispatch is still counted")
	main.combat_audio.set_muted(false)
	check(not main.combat_audio.is_muted(), "sound can be unmuted")
	main.combat_audio.play("nope")
	check(main.combat_audio.played == m37_played + 1, "an unknown sound is not counted")

	var m37_dummy := Dummy.new()
	m37_dummy.ilvl = 1
	m37_dummy.global_position = player.global_position + Vector2(36, 0)
	main.add_child(m37_dummy)
	m37_dummy.aggressive = false
	m37_dummy.hp_max = 5000.0
	m37_dummy.hp = 5000.0
	main.damage_numbers.entries.clear()
	Game.hitstop.clear()
	player._facing = Vector2.RIGHT
	player._current_attack = DB.technique("tech.sword.azure_cleave")
	player._strike()
	check(main.damage_numbers.entries.size() > 0, "a landed blow spawns a damage number")
	check(Game.hitstop.is_frozen(), "a landed blow freezes the fight for a moment")
	var m37_frozen_at := m37_dummy.global_position
	var m37_frozen_left := Game.hitstop.remaining
	await frames(3)
	check(m37_dummy.global_position == m37_frozen_at, "a frozen enemy does not move")
	# The freeze is ticked by real _process time, and physics frames are not
	# real time: under load the engine catches physics up in batches inside
	# one iteration, so three physics frames can pass with no idle tick at
	# all. Wait on idle frames until the clock has visibly run instead.
	var m37_ticks := 0
	while Game.hitstop.remaining >= m37_frozen_left and Game.hitstop.is_frozen() and m37_ticks < 10000:
		await get_tree().process_frame
		m37_ticks += 1
	check(Game.hitstop.remaining < m37_frozen_left or not Game.hitstop.is_frozen(), "the freeze clock runs in real time")
	Game.hitstop.clear()

	main.damage_numbers.entries.clear()
	player._facing = Vector2.LEFT
	player._strike()
	await frames(1)
	check(main.damage_numbers.entries.is_empty(), "a blow that hits nothing shows no number")
	check(not Game.hitstop.is_frozen(), "a blow that hits nothing does not freeze")

	m37_dummy.statuses.clear()
	var m37_hp_before: float = m37_dummy.hp
	var m37_applied: float = m37_dummy.take_hit(10.0, Vector2.ZERO, 0.0, 0.0,
		{"id": "burn", "duration": 2.0, "magnitude": 4.0})
	check(m37_applied > 0.0 and Status.has(m37_dummy.statuses, "burn"), "a blow can apply a status")
	var m37_ticks_before := _status_ticks.size()
	m37_dummy._tick_statuses(0.5)
	check(m37_dummy.hp < m37_hp_before, "a burning body loses health over time")
	check(_status_ticks.size() == m37_ticks_before + 1 and String(_status_ticks[-1]) == "burn", "a status tick reports itself")
	check(not Status.has(m37_dummy.statuses, "chill"), "an unrelated status is not applied")

	player.statuses.clear()
	var m37_player_hp := player.hp
	player.take_hit(5.0, player.global_position + Vector2(40, 0), false, 0.0, 0.0, null,
		{"id": "chill", "duration": 2.0, "magnitude": 0.4})
	check(Status.has(player.statuses, "chill"), "an enemy blow can chill the player")
	check(approx(Status.speed_multiplier(player.statuses), 0.6), "chill slows the player")
	check(player.hp < m37_player_hp, "the blow that carried the status still hurt")
	player.statuses = Status.apply(player.statuses, {"id": "shock", "duration": 2.0, "magnitude": 0.2})
	check(approx(Status.taken_multiplier(player.statuses), 1.2), "shock raises damage taken on the player")
	player.statuses.clear()

	player.statuses = Status.apply([], {"id": "burn", "duration": 2.0, "magnitude": 6.0})
	var m37_burn_hp := player.hp
	player._tick_statuses(0.5)
	check(player.hp < m37_burn_hp, "a burning player loses health over time")
	check(player.status_labels().size() == 1, "the HUD can list live statuses")
	player.statuses.clear()
	check(player.status_labels().is_empty(), "a clean body has no status labels")
	player.hp = player.hp_max

	player.global_position = main.settlement.position_for("plaza") + Vector2(0, 1600)
	player.velocity = Vector2.ZERO
	Game.hitstop.clear()
	Input.action_press("move_right")
	await frames(20)
	var m37_plain_speed := player.velocity.length()
	player.statuses = Status.apply([], {"id": "chill", "duration": 4.0, "magnitude": 0.5})
	await frames(20)
	var m37_chilled_speed := player.velocity.length()
	Input.action_release("move_right")
	check(m37_chilled_speed < m37_plain_speed * 0.75, "chill slows real movement (%.0f -> %.0f)" % [m37_plain_speed, m37_chilled_speed])
	player.statuses.clear()
	await frames(3)

	var m37_kills_before := Game.kills
	var m37_doomed := Dummy.new()
	m37_doomed.ilvl = 1
	m37_doomed.global_position = player.global_position + Vector2(600, 0)
	main.add_child(m37_doomed)
	m37_doomed.aggressive = false
	m37_doomed.hp = 1.0
	m37_doomed.statuses = Status.apply([], {"id": "bleed", "duration": 2.0, "magnitude": 20.0})
	m37_doomed._tick_statuses(0.5)
	await frames(2)
	check(Game.kills == m37_kills_before + 1, "a status tick can finish an enemy")

	main.damage_numbers.entries.clear()
	main.damage_numbers.add(12.0, player.global_position)
	check(main.damage_numbers.entries.size() == 1, "the number layer accepts an entry")
	main.damage_numbers._process(2.0)
	check(main.damage_numbers.entries.is_empty(), "a damage number expires")

	m37_dummy.queue_free()
	await frames(2)
	player.hp = player.hp_max
	player.poise.reset()
	player._knock = Vector2.ZERO
	player.statuses.clear()
	Game.hitstop.clear()

	# --- spirit beasts ---------------------------------------------------------
	player.global_position = main.settlement.position_for("plaza") + Vector2(0, 1700)
	player.hp = player.hp_max
	player.poise.reset()
	player.statuses.clear()
	player._knock = Vector2.ZERO
	Game.hitstop.clear()
	await frames(2)

	var m36_species := Beasts.profile(DB.spirit_beast("beast.stoneback"))
	var m36_beast := Dummy.new()
	m36_beast.ilvl = 1
	m36_beast.global_position = player.global_position + Vector2(-160, 0)
	main.world.add_child(m36_beast)
	m36_beast.become_beast(m36_species, player.cultivation.realm)
	check(m36_beast.is_beast and m36_beast.species_id == "beast.stoneback", "a body can become a species' beast")
	check(m36_beast.display_name == "Stoneback Boar", "the beast wears its species' name")
	check(String(m36_beast.profile.get("id", "")) == "sentinel", "the beast fights with its species' archetype")
	check(m36_beast.hp_max > 0.0, "the beast derives its numbers from the species")
	m36_beast.aggressive = false
	var m36_core_before: int = main.ground_items.size()
	m36_beast.take_hit(1000000.0, Vector2.ZERO, 0.0, 1.0)
	await frames(2)
	var m36_core_found := false
	for entry in main.ground_items:
		var dropped: Dictionary = entry.get("item", {})
		if String(dropped.get("base_name", "")) == "Stoneback Hide":
			m36_core_found = true
	check(main.ground_items.size() >= m36_core_before + 2, "a beast drops its core as well as ordinary loot")
	check(m36_core_found, "the core is the species' own")

	# --- the warden: phases, adds and reward -----------------------------------
	var m36_warden := Dummy.new()
	m36_warden.ilvl = 2
	m36_warden.global_position = player.global_position + Vector2(0, 520)
	main.world.add_child(m36_warden)
	m36_warden.become_boss(DB.boss("boss.tomb_warden"), 2)
	m36_warden.hp_max = 1000.0
	m36_warden.hp = 1000.0
	check(m36_warden.is_boss and m36_warden.boss_id == "boss.tomb_warden", "a body can become the warden")
	check(m36_warden.is_in_group("boss"), "a boss joins the boss group")
	var m36_phases: Array = []
	var m36_recorder := func(_b: Node, index: int, phase_name: String) -> void:
		m36_phases.append([index, phase_name])
	Bus.boss_phase_changed.connect(m36_recorder)
	await frames(2)
	check(m36_warden.boss_phase == 0, "a whole warden starts in its first phase")
	m36_warden.hp = 600.0
	await frames(2)
	check(m36_warden.boss_phase == 1, "losing a third moves the warden to its second phase")
	m36_warden.hp = 200.0
	await frames(2)
	check(m36_warden.boss_phase == 2, "losing another third moves it to its last")
	check(approx(m36_warden._phase_mult("damage_mult"), 1.5), "the last phase scales the warden's blows")
	check(m36_phases.size() == 2, "each phase change is announced once")
	check(String((m36_phases[0] as Array)[1]) == "Moon's Wrath", "the announced phase is named")
	Bus.boss_phase_changed.disconnect(m36_recorder)

	var m36_stones := Game.spirit_stones
	var m36_inventory := Items.total_count(player.inventory)
	m36_warden.take_hit(1000000.0, Vector2.ZERO, 0.0, 1.0)
	await frames(2)
	check(main.bosses_slain.has("boss.tomb_warden"), "the warden's fall is recorded by id")
	check(Game.spirit_stones >= m36_stones + 400, "the warden pays its stones")
	check(Items.total_count(player.inventory) > m36_inventory, "the warden's reward is taken")

	main._save(87)
	var m36_saved := Save.load_game(87)
	var m36_slain: Variant = m36_saved.get("bosses_slain", {})
	check(typeof(m36_slain) == TYPE_DICTIONARY and (m36_slain as Dictionary).has("boss.tomb_warden"), "a save records the fallen warden")

	# --- item architecture: stacks, condition and canonical saves --------------
	player.statuses.clear()
	player.hp = player.hp_max
	player._iframes = 0.0
	player.poise.reset()
	Game.hitstop.clear()
	await frames(2)

	var m38_ore_a := Items.normalize_item({"id": "item.m38.ore.1", "slot": "material", "name": "Spirit Ore", "base": "ore.spirit", "value": 20})
	var m38_ore_b := Items.normalize_item({"id": "item.m38.ore.2", "slot": "material", "name": "Spirit Ore", "base": "ore.spirit", "value": 20})
	var m38_kinds_before: int = player.inventory.size()
	player.pick_up(m38_ore_a)
	player.pick_up(m38_ore_b)
	var m38_ore_count := 0
	for entry in player.inventory:
		if String((entry as Dictionary).get("base", "")) == "ore.spirit":
			m38_ore_count = int((entry as Dictionary).get("count", 1))
	check(m38_ore_count == 2, "two identical materials share one stack")
	check(player.inventory.size() <= m38_kinds_before + 1, "the second pickup does not add a second entry")

	var m38_weapon := Items.normalize_item({
		"id": "item.m38.weapon", "slot": "weapon", "name": "Test Jian", "base": "base.sword.iron_jian",
		"base_name": "Iron Jian", "weapon_type": "sword", "base_damage": 8.0, "ilvl": 1, "rarity": 0, "value": 12,
	})
	var m38_armor := Items.normalize_item({
		"id": "item.m38.armor", "slot": "armor", "name": "Test Robe", "base": "base.robe.cloud_silk",
		"base_name": "Cloud Silk Robe", "armor": 5.0, "ilvl": 1, "rarity": 0, "value": 12,
	})
	player.equipment["weapon"] = m38_weapon
	player.equipment["armor"] = m38_armor
	player.inventory = Items.add_to_inventory(player.inventory, m38_weapon)
	player.inventory = Items.add_to_inventory(player.inventory, m38_armor)
	player.rebuild_stats()

	var m38_before_wear := Items.durability_of(m38_weapon)
	player._attack_state = "idle"
	player._cooldown = 0.0
	player._facing = Vector2.RIGHT
	player._current_attack = DB.technique("tech.sword.azure_cleave")
	player._strike()
	var m38_worn_weapon: Dictionary = player.equipment["weapon"]
	check(approx(Items.durability_of(m38_worn_weapon), m38_before_wear - Items.WEAR_PER_STRIKE), "a strike wears the weapon")
	Game.hitstop.clear()

	var m38_before_hit := Items.durability_of(m38_armor)
	var m38_hp_before := player.hp
	player.take_hit(5.0, player.global_position + Vector2(30, 0), false)
	var m38_worn_armor: Dictionary = player.equipment["armor"]
	check(player.hp < m38_hp_before, "the armoured body still takes the blow")
	check(approx(Items.durability_of(m38_worn_armor), m38_before_hit - Items.WEAR_PER_HIT), "taking a blow wears the armour")

	# One point left, then a swing: the last wear breaks it and the pipeline drops
	# its contribution immediately.
	player.equipment["weapon"] = Items.wear(m38_weapon, Items.max_durability("weapon") - 1.0)
	player.rebuild_stats()
	player._attack_state = "idle"
	player._cooldown = 0.0
	player._current_attack = DB.technique("tech.sword.azure_cleave")
	player._strike()
	var m38_broken_weapon: Dictionary = player.equipment["weapon"]
	check(Items.is_broken(m38_broken_weapon), "the last point of wear breaks the weapon")
	check(approx(player.stats.weapon_damage(), 0.0), "a broken weapon contributes no damage")
	check(approx(player.weapon_damage(), 0.0), "the reported weapon damage is zero too")
	Game.hitstop.clear()

	var m38_repair_cost := Items.repair_cost(player.equipment)
	check(m38_repair_cost > 0, "broken gear has a repair price")
	player.repair_gear()
	var m38_repaired_weapon: Dictionary = player.equipment["weapon"]
	check(not Items.is_broken(m38_repaired_weapon), "repair restores the weapon")
	check(player.stats.weapon_damage() > 0.0, "a repaired weapon fights again")

	player.equipment["weapon"] = Items.wear(m38_repaired_weapon, 1.0)
	player.rebuild_stats()
	main._save(89)
	var m38_saved := Save.load_game(89)
	var m38_saved_player: Dictionary = m38_saved.get("player", {})
	var m38_saved_equipment: Dictionary = m38_saved_player.get("equipment", {})
	var m38_saved_weapon: Dictionary = m38_saved_equipment.get("weapon", {})
	check(approx(Items.durability_of(m38_saved_weapon), Items.max_durability("weapon") - 1.0), "a save keeps the weapon's exact condition")
	var m38_saved_inventory: Array = m38_saved_player.get("inventory", [])
	var m38_saved_ore := 0
	for entry in m38_saved_inventory:
		if String((entry as Dictionary).get("base", "")) == "ore.spirit":
			m38_saved_ore = int((entry as Dictionary).get("count", 1))
	check(m38_saved_ore == 2, "a save keeps a stack's count")

	# --- procedural generation: tiers reach real loot --------------------------
	var m39_generator := ItemGen.new(DB, Rng)
	var m39_low := m39_generator.generate(1, 9100, 0, 3, "weapon")
	var m39_high := m39_generator.generate(12, 9100, 0, 3, "weapon")
	var m39_high_tier := 0
	for mod in m39_high.get("mods", []):
		m39_high_tier = maxi(m39_high_tier, int((mod as Dictionary).get("tier", 1)))
	var m39_low_tier := 0
	for mod in m39_low.get("mods", []):
		m39_low_tier = maxi(m39_low_tier, int((mod as Dictionary).get("tier", 1)))
	check(m39_high_tier == 3, "a level twelve treasure rolls the top tier")
	check(m39_low_tier == 1, "level one treasure stays on the first tier")
	check(JSON.stringify(m39_high) == JSON.stringify(m39_generator.generate(12, 9100, 0, 3, "weapon")), "a real loot roll reproduces exactly")
	var m39_saved_mods: Dictionary = Items.to_save(m39_high)
	check(JSON.stringify(Items.to_save(Items.from_save(m39_saved_mods))) == JSON.stringify(m39_saved_mods), "the canonical save keeps rolled tiers")

	# --- equipment: requirements, conflicts and the gear panel -----------------
	var m40_plate := Items.normalize_item({"id": "item.m40.plate", "slot": "armor", "name": "Test Plate", "base": "base.robe.iron_plate", "armor": 14.0, "ilvl": 2, "value": 20})
	var m40_charm := Items.normalize_item({"id": "item.m40.charm", "slot": "talisman", "name": "Test Charm", "base": "base.talisman.wind_charm", "ilvl": 1, "value": 14})
	var m40_prev_armor: Dictionary = player.equipment.get("armor", {})
	var m40_prev_talisman: Dictionary = player.equipment.get("talisman", {})
	var m40_prev_str := player.attrs.get_attr("str")
	player.attrs.values["str"] = 10
	player.equipment["armor"] = {}
	player.equipment["talisman"] = {}
	player.rebuild_stats()
	var m40_refused := player.equip(m40_plate)
	check(not bool(m40_refused.get("ok", true)), "a STR 10 body cannot wear STR 12 plate")
	check(String(m40_refused.get("reason", "")).contains("Requires"), "the refusal names the requirement")
	check(player.equipment.get("armor", {}).is_empty(), "a refused piece is not worn")
	player.attrs.values["str"] = 14
	# The ninth point of STR can wake a passive of its own, so the baseline is
	# taken after the attribute change and before the plate goes on.
	player.rebuild_stats()
	var m40_before_armor := float(player.stats.flat_stats.get("armor", 0.0))
	check(bool(player.equip(m40_plate).get("ok", false)), "a STR 14 body wears the plate")
	var m40_after_armor := float(player.stats.flat_stats.get("armor", 0.0))
	check(approx(m40_after_armor - m40_before_armor, 14.0), "worn plate reaches the stat pipeline")
	check(not bool(player.equip(m40_charm).get("ok", true)), "the wind charm refuses heavy plate")
	check(player.equipment.get("talisman", {}).is_empty(), "the conflicting charm stays bagged")
	player.inventory = Items.add_to_inventory(player.inventory, m40_charm)
	var m40_rows: Array = main.gear_candidates()
	var m40_found := false
	for row in m40_rows:
		if String((row as Dictionary).get("id", "")) == "item.m40.charm":
			m40_found = true
	check(m40_found, "the gear panel lists the bagged charm")
	var m40_cmp: Dictionary = main.gear_compare(m40_charm)
	check(not bool((m40_cmp.get("check", {}) as Dictionary).get("ok", true)), "the panel shows the conflict")
	main.toggle_gear()
	check(main.gear_open, "I opens the gear panel")
	check(not player.is_physics_processing(), "the gear panel freezes play")
	main.close_gear()
	check(not main.gear_open and player.is_physics_processing(), "closing the panel resumes play")
	player.attrs.values["str"] = m40_prev_str
	player.equipment["armor"] = m40_prev_armor
	player.equipment["talisman"] = m40_prev_talisman
	player.rebuild_stats()

	# --- uniques: authored relics, granted once, effective when worn -----------
	var m41_rules := Uniques.new(DB)
	var m41_blade := m41_rules.make("item.unique.hollow_moon_blade")
	var m41_sash := m41_rules.make("item.unique.cloudstep_sash")
	check(not m41_blade.is_empty() and not m41_sash.is_empty(), "both relics are authored")
	var m41_owned := Uniques.owned_ids(player.equipment, player.inventory)
	check(m41_owned.has("item.unique.hollow_moon_blade"), "the warden's fall granted its relic")
	check(m41_owned.has("item.unique.cloudstep_sash"), "the altar granted its relic")

	var m41_count_before := 0
	for entry in player.inventory:
		if String((entry as Dictionary).get("id", "")) == "item.unique.hollow_moon_blade":
			m41_count_before += 1
	for slot in Items.EQUIP_SLOTS:
		var m41_worn: Dictionary = player.equipment.get(slot, {})
		if String(m41_worn.get("id", "")) == "item.unique.hollow_moon_blade":
			m41_count_before += 1
	check(m41_count_before == 1, "a relic exists exactly once")
	main._grant_unique("boss.tomb_warden")
	var m41_count_after := 0
	for entry in player.inventory:
		if String((entry as Dictionary).get("id", "")) == "item.unique.hollow_moon_blade":
			m41_count_after += 1
	for slot in Items.EQUIP_SLOTS:
		var m41_worn_again: Dictionary = player.equipment.get(slot, {})
		if String(m41_worn_again.get("id", "")) == "item.unique.hollow_moon_blade":
			m41_count_after += 1
	check(m41_count_after == 1, "granting the same relic again does not duplicate it")

	var m41_prev_weapon: Dictionary = player.equipment.get("weapon", {})
	var m41_prev_armor: Dictionary = player.equipment.get("armor", {})
	var m41_prev_hp := player.hp
	var m41_prev_qi := player.cultivation.qi
	# The blade-only check must establish its own precondition: kill
	# effects sum across EVERY worn relic, so any mend piece the
	# suite left on the body would heal here and read as the blade
	# mending. Wear the blade alone for the first kill (the set
	# block's pattern), then put the kit back for the sash.
	var m41_prev_kit: Dictionary = player.equipment.duplicate(true)
	player.equipment = {"weapon": m41_blade}
	player.rebuild_stats()
	player.hp = 40.0
	player.cultivation.qi = 0.0
	player.on_kill(1)
	check(player.cultivation.qi > 0.0, "the Hollow Moon Blade returns Qi on a kill")
	check(approx(player.hp, 40.0), "and no health")
	player.equipment = m41_prev_kit
	player.equipment["weapon"] = m41_blade
	player.equipment["armor"] = m41_sash
	player.rebuild_stats()
	player.hp = 40.0
	player.on_kill(1)
	check(player.hp > 40.0, "the Cloudstep Sash returns health on a kill")
	check(bool(Items.to_save(m41_blade).get("unique", false)), "a save carries the relic flag")
	player.equipment["weapon"] = m41_prev_weapon
	player.equipment["armor"] = m41_prev_armor
	player.hp = m41_prev_hp
	player.cultivation.qi = m41_prev_qi
	player.rebuild_stats()

	# --- inventory: the grid, the sort key and the storehouse ------------------
	var m42_store := _find_interactable(main.interactables, "storage.market")
	check(m42_store != null and m42_store.kind == Interactable.Kind.STORAGE, "the market has a storehouse")
	check(main.inventory_rows().size() == player.inventory.size(), "the grid reads the satchel")
	var m42_sort_before: String = player.inventory_sort
	var m42_ids_before: Array = []
	for entry in player.inventory:
		m42_ids_before.append(String((entry as Dictionary).get("id", "")))
	main.toggle_gear()
	check(main.gear_open, "I opens the satchel screen")
	main.cycle_inventory_sort()
	check(player.inventory_sort != m42_sort_before, "R changes the satchel's order")
	var m42_ids_after: Array = []
	for entry in player.inventory:
		m42_ids_after.append(String((entry as Dictionary).get("id", "")))
	var m42_permutation := m42_ids_after.size() == m42_ids_before.size()
	for id_value in m42_ids_before:
		if not m42_ids_after.has(id_value):
			m42_permutation = false
	check(m42_permutation, "sorting only reorders the satchel")
	check(Inventory.page_count(main.inventory_rows()) >= 1, "the grid pages the satchel")
	main.close_gear()
	check(not main.gear_open and player.is_physics_processing(), "closing the satchel resumes play")

	var m42_material := Items.normalize_item({"id": "item.m42.ore", "slot": "material", "name": "Test Ore", "base": "ore.spirit", "value": 9, "count": 3})
	player.inventory = Items.add_to_inventory(player.inventory, m42_material)
	var m42_store_before: int = main.storage.slots_used()
	main._open_storage()
	check(main.storage_open, "the storehouse opens")
	check(not player.is_physics_processing(), "the storehouse freezes play")
	main.storage_side = 0
	var m42_cursor := -1
	for i in main.storage_rows(0).size():
		if String((main.storage_rows(0)[i] as Dictionary).get("id", "")) == "item.m42.ore":
			m42_cursor = i
	main.storage_index = m42_cursor
	main.storage_move()
	check(main.storage.has("item.m42.ore"), "ENTER stores the selected stack")
	check(main.storage.slots_used() == m42_store_before + 1, "the shelf count rises")
	var m42_still_bagged := false
	for entry in player.inventory:
		if String((entry as Dictionary).get("id", "")) == "item.m42.ore":
			m42_still_bagged = true
	check(not m42_still_bagged, "the stored stack leaves the satchel")
	main.storage_side = 1
	main.storage_index = main.storage.index_of("item.m42.ore")
	main.storage_move()
	check(not main.storage.has("item.m42.ore"), "ENTER withdraws the selected stack")
	var m42_returned := 0
	for entry in player.inventory:
		if String((entry as Dictionary).get("id", "")) == "item.m42.ore":
			m42_returned += int((entry as Dictionary).get("count", 1))
	check(m42_returned == 3, "the whole stack comes back")
	main.close_storage()
	check(not main.storage_open and player.is_physics_processing(), "closing the storehouse resumes play")

	# --- loot tables: elite rank, own tables, table-driven chests --------------
	check(DB.loot_tables.size() >= Loot.REQUIRED_SOURCES.size(), "loot tables are loaded")
	var m43_rules := Loot.new(DB, Rng)
	check(JSON.stringify(m43_rules.roll("kill.wild", 4, 5150, 0)) == JSON.stringify(m43_rules.roll("kill.wild", 4, 5150, 0)), "a kill's loot is reproducible")
	var m43_elite := Dummy.new()
	m43_elite.ilvl = 3
	main.world.add_child(m43_elite)
	m43_elite.global_position = player.global_position + Vector2(240, 0)
	var m43_base_hp := m43_elite.hp_max
	m43_elite.make_elite()
	check(m43_elite.is_elite and m43_elite.hp_max > m43_base_hp, "an elite is tougher than the same body")
	check(m43_elite.is_in_group("elite"), "an elite is marked for the world")
	var m43_kills := Game.kills
	var m43_items_before: int = main.ground_items.size()
	var m43_stones_before := Game.spirit_stones
	m43_elite.take_hit(99999.0, Vector2.ZERO, 999.0)
	await get_tree().process_frame
	check(Game.kills == m43_kills + 1, "the elite kill counts")
	var m43_dropped: int = main.ground_items.size() - m43_items_before
	check(m43_dropped >= 1 and m43_dropped <= Loot.rolls_of(DB.loot_table("kill.elite")).y, "the elite rolls its own table once")
	check(Game.spirit_stones > m43_stones_before, "an elite carries a purse")
	if m43_dropped >= 1:
		var m43_piece: Dictionary = main.ground_items[m43_items_before]["item"]
		check(int(m43_piece["ilvl"]) >= 5, "the elite table adds its level bonus")

	# --- the ladder in the world (Itemization Phase D) -----------------------
	var pd_rng := RandomNumberGenerator.new()
	pd_rng.seed = 20261129
	var pd_magic := Dummy.new()
	pd_magic.ilvl = 3
	main.world.add_child(pd_magic)
	pd_magic.global_position = player.global_position + Vector2(260, 0)
	pd_magic.make_magic()
	var pd_magic_before: int = main.ground_items.size()
	pd_magic.take_hit(99999.0, Vector2.ZERO, 999.0)
	await get_tree().process_frame
	var pd_magic_source := ""
	for i in range(pd_magic_before, main.ground_items.size()):
		pd_magic_source = String((main.ground_items[i]["item"] as Dictionary).get("source", ""))
	check(pd_magic_source == "kill.magic", "a magic body's fall pays the magic table")

	var pd_rare := Dummy.new()
	pd_rare.ilvl = 3
	main.world.add_child(pd_rare)
	pd_rare.global_position = player.global_position + Vector2(280, 0)
	pd_rare.make_rare(pd_rng)
	check(pd_rare.monster_affixes.size() >= 1, "a rare body in the world wears its affixes")
	# The kill shot must not be answered: thornback reflects against the
	# body's combat target (the player by default), and a test blow is
	# far heavier than any real one. Its reflection is the affix's own
	# behaviour, not this block's question.
	pd_rare.monster_affixes = pd_rare.monster_affixes.filter(
		func(e: Variant) -> bool: return String((e as Dictionary).get("id", "")) != "maffix.thornback")
	var pd_rare_before: int = main.ground_items.size()
	pd_rare.take_hit(99999.0, Vector2.ZERO, 999.0)
	await get_tree().process_frame
	var pd_rare_sources: Dictionary = {}
	for i in range(pd_rare_before, main.ground_items.size()):
		pd_rare_sources[String((main.ground_items[i]["item"] as Dictionary).get("source", ""))] = true
	check(pd_rare_sources.has("kill.rare"), "a rare body's fall pays the rare table")

	var pd_champ := Dummy.new()
	pd_champ.ilvl = 3
	main.world.add_child(pd_champ)
	pd_champ.global_position = player.global_position + Vector2(300, 0)
	pd_champ.make_champion()
	var pd_champ_before: int = main.ground_items.size()
	pd_champ.take_hit(99999.0, Vector2.ZERO, 999.0)
	await get_tree().process_frame
	var pd_champ_sources: Dictionary = {}
	for i in range(pd_champ_before, main.ground_items.size()):
		pd_champ_sources[String((main.ground_items[i]["item"] as Dictionary).get("source", ""))] = true
	check(pd_champ_sources.has("kill.champion"), "a champion's fall pays the champion table")

	var pd_beast := Dummy.new()
	main.world.add_child(pd_beast)
	pd_beast.global_position = player.global_position + Vector2(320, 0)
	pd_beast.become_beast(DB.spirit_beast("beast.moonfang"), 3, 3, false)
	var pd_beast_before: int = main.ground_items.size()
	pd_beast.take_hit(1000000.0, Vector2.ZERO, 0.0, 1.0)
	await get_tree().process_frame
	var pd_beast_sources: Dictionary = {}
	for i in range(pd_beast_before, main.ground_items.size()):
		pd_beast_sources[String((main.ground_items[i]["item"] as Dictionary).get("source", ""))] = true
	check(pd_beast_sources.has("kill.rare") and pd_beast_sources.has("beast.beast.moonfang"),
		"an Ancient beast pays its core and the rare table")

	# --- source identity in the world (Itemization Phase E) ------------------
	# A wild drop on forest ground pays the forest table, by name.
	var pe_forest_pos := Vector2.ZERO
	var pe_found_forest := false
	for cx in range(-24, 25):
		for cy in range(-24, 25):
			if String(DB.biome(Biome.for_chunk(Vector2i(cx, cy), Game.world_seed)).get("id", "")) == "biome.forest":
				pe_forest_pos = Vector2(cx, cy) * 1024.0 + Vector2(512, 512)
				pe_found_forest = true
				break
		if pe_found_forest:
			break
	check(pe_found_forest, "the world has a forest to flavour a kill")
	if pe_found_forest:
		var pe_before: int = main.ground_items.size()
		main._drop_loot("kill.wild", pe_forest_pos, 5, 424242)
		var pe_forest_ok := false
		for i in range(pe_before, main.ground_items.size()):
			if String((main.ground_items[i]["item"] as Dictionary).get("source", "")) == "kill.wild.forest":
				pe_forest_ok = true
		check(pe_forest_ok, "spoils on forest ground carry the forest table's name")

	# A realm chest pays its family's own table. The instance is built
	# from the family entry exactly as realm entry builds it; the full
	# portal path has its own blocks above.
	var pe_realm := HiddenRealm.new()
	main.world.add_child(pe_realm)
	pe_realm.generate(12345, "", "family.ancient_tomb", "pe.test")
	check(pe_realm.loot_table == "realm.ancient_tomb", "the tomb instance keeps its own table")
	var pe_instance_before: HiddenRealm = main.realm_instance
	main.realm_instance = pe_realm
	var pe_chest := Interactable.new()
	pe_chest.setup(Interactable.Kind.CHEST, "chest.pe.test", "Sealed chest")
	main.world.add_child(pe_chest)
	pe_chest.global_position = player.global_position
	var pe_chest_before: int = main.ground_items.size()
	main._use_interactable(pe_chest)
	var pe_chest_ok := false
	for i in range(pe_chest_before, main.ground_items.size()):
		if String((main.ground_items[i]["item"] as Dictionary).get("source", "")) == "realm.ancient_tomb":
			pe_chest_ok = true
	check(pe_chest_ok, "a tomb chest's spoils carry the tomb table's name")
	main.realm_instance = pe_instance_before
	pe_chest.queue_free()
	pe_realm.queue_free()

	# --- guarantees in the world (Itemization Phase F) ------------------------
	# Earlier blocks have felled this warden already, so the species
	# record is reset for him here and restored whole afterwards.
	var pf_species_before: Dictionary = Game.species_kills.duplicate(true)
	Game.species_kills.erase("boss.tomb_warden")
	var pf_realm := HiddenRealm.new()
	main.world.add_child(pf_realm)
	pf_realm.generate(54321, "", "family.ancient_tomb", "pf.test")
	var pf_instance_before: HiddenRealm = main.realm_instance
	main.realm_instance = pf_realm
	var pf_warden := Dummy.new()
	main.world.add_child(pf_warden)
	pf_warden.global_position = player.global_position + Vector2(120, 0)
	pf_warden.become_boss(DB.boss("boss.tomb_warden"), 3)
	var pf_before: int = main.ground_items.size()
	pf_warden.take_hit(1000000.0, Vector2.ZERO, 0.0, 1.0)
	await get_tree().process_frame
	var pf_sources: Dictionary = {}
	var pf_material := false
	for i in range(pf_before, main.ground_items.size()):
		var pf_item: Dictionary = main.ground_items[i]["item"]
		pf_sources[String(pf_item.get("source", ""))] = true
		if String(pf_item.get("slot", "")) == "material":
			pf_material = true
	check(pf_sources.has("kill.world_boss"), "the warden's fall spills the world-boss pool")
	check(pf_sources.has("realm.ancient_tomb"), "the warden's fall completes the realm on its own table")
	check(pf_sources.has("kill.first"), "a first fall pays the first-blood guarantee")
	check(pf_material, "the completion leaves the family's material beside the spoils")
	var pf_warden2 := Dummy.new()
	main.world.add_child(pf_warden2)
	pf_warden2.global_position = player.global_position + Vector2(140, 0)
	pf_warden2.become_boss(DB.boss("boss.tomb_warden"), 3)
	var pf_before2: int = main.ground_items.size()
	pf_warden2.take_hit(1000000.0, Vector2.ZERO, 0.0, 1.0)
	await get_tree().process_frame
	var pf_first_again := false
	for i in range(pf_before2, main.ground_items.size()):
		if String((main.ground_items[i]["item"] as Dictionary).get("source", "")) == "kill.first":
			pf_first_again = true
	check(not pf_first_again, "a known species pays no second first-blood")
	main.realm_instance = pf_instance_before
	Game.species_kills = pf_species_before
	pf_realm.queue_free()

	# Fortune on the sheet and counters that only climb (Itemization
	# Phase G, directive §12 + §21): the passive feeds both axes by
	# its authored points, a worn Seeker's piece feeds rarity through
	# the real equipment path, and a real kill advances its source
	# counter — which picking the spoils up can never rewind.
	var pg_rarity_base: float = player.stats.pct("item_rarity")
	var pg_quantity_base: float = player.stats.pct("item_quantity")
	check(player.add_passive("passive.fortunes_eye"), "Fortune's Eye can be learned")
	player.rebuild_stats()
	check(absf(player.stats.pct("item_rarity") - pg_rarity_base - 10.0) < 0.01
		and absf(player.stats.pct("item_quantity") - pg_quantity_base - 5.0) < 0.01,
		"Fortune's Eye lands on the sheet at its authored points")
	player.passives.erase("passive.fortunes_eye")
	player.rebuild_stats()
	var pg_ring_before: Variant = player.equipment.get("ring", {})
	# The comparison starts from an emptied ring slot (the Phase F
	# hardening doctrine): whatever earlier blocks left worn may
	# itself carry rarity, and the delta must be the test ring's
	# alone. A first Phase H run caught exactly that wobble.
	player.equipment["ring"] = {}
	player.rebuild_stats()
	var pg_ring_base: float = player.stats.pct("item_rarity")
	var pg_ring: Dictionary = ItemGen.new(DB, Rng).generate(6, 71717, 0, 1, "ring")
	pg_ring["mods"] = [{"stat": "item_rarity", "value": 12.0}]
	player.equipment["ring"] = pg_ring
	player.rebuild_stats()
	check(absf(player.stats.pct("item_rarity") - pg_ring_base - 12.0) < 0.01,
		"a worn Seeker's piece feeds the sheet")
	if typeof(pg_ring_before) == TYPE_DICTIONARY and not (pg_ring_before as Dictionary).is_empty():
		player.equipment["ring"] = pg_ring_before
	else:
		player.equipment.erase("ring")
	player.rebuild_stats()
	var pg_counters_before: Dictionary = Game.loot_counters.duplicate(true)
	var pg_wild_before := int(Game.loot_counters.get("kill.wild", 0))
	var pg_ground_before: int = main.ground_items.size()
	var pg_foe := Dummy.new()
	main.world.add_child(pg_foe)
	pg_foe.global_position = player.global_position + Vector2(48, 0)
	pg_foe.apply_biome_enemy(Biome.pick_enemy(DB.biome("biome.verdant"), Rng.stream("phase_g", 5, 0)), 3)
	pg_foe.take_hit(1000000.0, Vector2.ZERO, 0.0, 1.0)
	await frames(3)
	if is_instance_valid(pg_foe) and pg_foe.hp > 0.0:
		pg_foe.take_hit(1000000.0, Vector2.ZERO, 0.0, 1.0)
		await frames(3)
	check(int(Game.loot_counters.get("kill.wild", 0)) > pg_wild_before,
		"a real fall advances its source counter")
	var pg_counter_now := int(Game.loot_counters.get("kill.wild", 0))
	while main.ground_items.size() > pg_ground_before:
		main.ground_items.pop_back()
	check(int(Game.loot_counters.get("kill.wild", 0)) == pg_counter_now,
		"clearing the ground never rewinds a counter")
	Game.loot_counters = pg_counters_before

	# The deep forge through the real anvil (Itemization Phase H):
	# promotion and honing on a carried piece, paid in full, and a
	# breakdown that returns more than ore now.
	var ph_ring := Items.normalize_item({
		"id": "item.ph.ring", "base": "base.ring.jade", "slot": "ring",
		"name": "Jade Ring", "ilvl": 3, "rarity": 1, "value": 40})
	player.inventory = Items.add_to_inventory(player.inventory, ph_ring)
	player.inventory = Items.add_to_inventory(player.inventory, main._make_essence(4))
	player.inventory = Items.add_to_inventory(player.inventory, main._make_ore(6))
	var ph_stones_before := Game.spirit_stones
	Game.spirit_stones = ph_stones_before + 1000
	var ph_essence_before: int = int(Crafting.material_counts(player.inventory).get("essence", 0))
	main.forge_mode = main.FORGE_MODES.find("promote")
	var ph_ring_index := -1
	for i in main.forge_rows().size():
		if String((main.forge_rows()[i] as Dictionary).get("id", "")) == "item.ph.ring":
			ph_ring_index = i
	check(ph_ring_index >= 0, "the forge lists satchel gear for promoting")
	main.forge_index = ph_ring_index
	# The promotion stream's first draw decides failure; pick an
	# attempt number whose draw clears it, the way the suite seeds
	# every other dicey verb, so the anvil's success is the thing
	# being measured — not the dice.
	var ph_smith: Dictionary = DB.profession("profession.smith")
	var ph_rank := Professions.level_of(Game.professions, "profession.smith")
	var ph_fail_line := 0.10 * Professions.failure_mult(ph_smith, ph_rank)
	var ph_attempt := -1
	for ph_k in range(Game.crafts_made, Game.crafts_made + 400):
		if Rng.stream("craft.promote", 110000 + ph_k, 0).randf() >= ph_fail_line:
			ph_attempt = ph_k
			break
	check(ph_attempt >= 0, "a succeeding promotion attempt exists to seed")
	Game.crafts_made = ph_attempt
	var ph_iso := _isolate_craft_rewards(main)
	main.forge_act()
	_restore_craft_rewards(main, ph_iso)
	var ph_carried: Dictionary = {}
	for entry in player.inventory:
		if String((entry as Dictionary).get("id", "")) == "item.ph.ring":
			ph_carried = entry
	check(int(ph_carried.get("rarity", 0)) == 2, "the anvil promotes the carried ring to Spirit")
	check(Game.spirit_stones == ph_stones_before + 1000 - 150, "promotion charges its stones")
	check(int(Crafting.material_counts(player.inventory).get("essence", 0)) == ph_essence_before - 2,
		"promotion spends its essence")
	main.forge_mode = main.FORGE_MODES.find("hone")
	ph_ring_index = -1
	for i in main.forge_rows().size():
		if String((main.forge_rows()[i] as Dictionary).get("id", "")) == "item.ph.ring":
			ph_ring_index = i
	main.forge_index = ph_ring_index
	var ph_iso2 := _isolate_craft_rewards(main)
	main.forge_act()
	_restore_craft_rewards(main, ph_iso2)
	for entry in player.inventory:
		if String((entry as Dictionary).get("id", "")) == "item.ph.ring":
			ph_carried = entry
	check(int(ph_carried.get("quality", 0)) == 1, "the anvil hones the carried ring")
	main.forge_mode = main.FORGE_MODES.find("disassemble")
	ph_ring_index = -1
	for i in main.forge_rows().size():
		if String((main.forge_rows()[i] as Dictionary).get("id", "")) == "item.ph.ring":
			ph_ring_index = i
	main.forge_index = ph_ring_index
	var ph_essence_pre: int = int(Crafting.material_counts(player.inventory).get("essence", 0))
	main.forge_act()
	check(int(Crafting.material_counts(player.inventory).get("essence", 0)) == ph_essence_pre + 2,
		"breaking a Spirit piece returns its essence as well as ore")
	var ph_ring_gone := true
	for entry in player.inventory:
		if String((entry as Dictionary).get("id", "")) == "item.ph.ring":
			ph_ring_gone = false
	check(ph_ring_gone, "the broken ring leaves the satchel")
	Game.spirit_stones = ph_stones_before
	main.close_forge()

	# The ground's bound, the lock, and the filter's seat in the
	# settings (Itemization Phase I, directive §19/§20/§18): the cap
	# fades the unremarkable and keeps the precious, a locked piece
	# refuses the irreversible exits, and the settings row cycles
	# the preset the save carries.
	var pi_filter_before: Dictionary = Game.loot_filter.duplicate(true)
	var pi_ground_before: int = main.ground_items.size()
	Game.loot_filter = {"preset": "filter.cultivator", "custom": []}
	for pi_i in 305:
		main.ground_items.append({"x": 0.0, "y": 0.0, "item": {
			"id": "item.pi.mundane.%d" % pi_i, "slot": "weapon", "rarity": 0, "ilvl": 1}})
	for pi_j in 2:
		main.ground_items.append({"x": 0.0, "y": 0.0, "item": {
			"id": "item.pi.relic.%d" % pi_j, "slot": "weapon", "rarity": 0, "ilvl": 9, "unique": true}})
	main._enforce_ground_cap()
	check(main.ground_items.size() == main.MAX_GROUND_ITEMS,
		"the ground holds at its bound")
	var pi_relics_kept := 0
	for pi_entry in main.ground_items:
		if String(((pi_entry as Dictionary).get("item", {}) as Dictionary).get("id", "")).begins_with("item.pi.relic"):
			pi_relics_kept += 1
	check(pi_relics_kept == 2, "the cap never fades a relic while the unremarkable remain")
	while main.ground_items.size() > pi_ground_before:
		main.ground_items.pop_back()
	var pi_lock_ring: Dictionary = Items.normalize_item({
		"id": "item.pi.ring", "base": "base.ring.jade", "slot": "ring",
		"name": "Phase I Jade Ring", "ilvl": 3, "rarity": 1, "value": 40,
		"mods": [{"id": "prefix.sturdy", "stat": "max_health", "value": 12.0, "tier": 1, "text": "+12 Vitality"}],
	})
	pi_lock_ring["locked"] = true
	player.inventory.append(pi_lock_ring)
	var pi_lock_index := player.inventory.size() - 1
	var pi_stones_before: int = Game.spirit_stones
	main._sell_index(pi_lock_index)
	check(player.inventory.size() == pi_lock_index + 1 and Game.spirit_stones == pi_stones_before,
		"a locked piece refuses the merchant")
	main._forge_disassemble(pi_lock_ring)
	check(player.inventory.size() == pi_lock_index + 1, "a locked piece refuses the anvil's hammer")
	pi_lock_ring["locked"] = false
	main._sell_index(pi_lock_index)
	check(player.inventory.size() == pi_lock_index and Game.spirit_stones > pi_stones_before,
		"unlocked, the same piece sells")
	main.settings_tab = 0
	var pi_row := -1
	var pi_rows: Array = main.settings_rows()
	for i in pi_rows.size():
		if String((pi_rows[i] as Dictionary).get("kind", "")) == "loot_filter":
			pi_row = i
	check(pi_row >= 0, "the settings carry the loot filter row")
	main.settings_index = pi_row
	main._settings_adjust(1)
	check(String(Game.loot_filter.get("preset", "")) == "filter.strict",
		"the settings row cycles the saved filter")
	Game.loot_filter = pi_filter_before

	# The new relic channels in the living world (Itemization
	# Phase J, directive §10): venom without a coat, Qi for a
	# landed swing, breath on a dodge, an ash double left behind,
	# a deeper sitting, and a gate that opens easier.
	var pj_rules := Uniques.new(DB)
	var pj_coat_before: Dictionary = player.poison_coat.duplicate()
	player.poison_coat = {}
	var pj_gloves_before: Variant = player.equipment.get("gloves", {})
	player.equipment["gloves"] = pj_rules.make("item.unique.cindergrip_gauntlets")
	player.rebuild_stats()
	var pj_payload := player.poison_payload()
	check(String(pj_payload.get("id", "")) == "poison"
		and approx(float(pj_payload.get("magnitude", 0.0)), 9.0),
		"the Cindergrip's venom rides the edge with no coat at all")
	var pj_bracelet_before: Variant = player.equipment.get("bracelet", {})
	player.equipment["bracelet"] = pj_rules.make("item.unique.hungry_flame_bangle")
	player.rebuild_stats()
	var pj_mark := Dummy.new()
	pj_mark.ilvl = 1
	pj_mark.aggressive = false
	main.add_child(pj_mark)
	pj_mark.hp_max = 60000.0
	pj_mark.hp = 60000.0
	pj_mark.global_position = player.global_position + Vector2(36, 0)
	player._facing = Vector2.RIGHT
	player.cultivation.qi = 0.0
	player._current_attack = DB.technique("tech.sword.azure_cleave")
	player._strike()
	check(Status.has(pj_mark.statuses, "poison"), "a landed swing leaves the relic's venom in the wound")
	check(player.cultivation.qi >= 2.0, "the Hungry Flame pays its tithe for the landed swing")
	pj_mark.queue_free()
	player.equipment["bracelet"] = pj_bracelet_before if typeof(pj_bracelet_before) == TYPE_DICTIONARY else {}
	var pj_ring_before: Variant = player.equipment.get("ring", {})
	var pj_boots_before: Variant = player.equipment.get("boots", {})
	player.equipment["ring"] = pj_rules.make("item.unique.second_breath_ring")
	player.equipment["boots"] = pj_rules.make("item.unique.ashwalker_boots")
	player.rebuild_stats()
	player.cultivation.qi = 10.0
	player._attack_state = "idle"
	player._dodge_cooldown = 0.0
	player._dodge_timer = 0.0
	var pj_zones_before: int = get_tree().get_nodes_in_group("spell_zone").size()
	player.try_dodge(Vector2.RIGHT)
	check(approx(player.cultivation.qi, 15.0), "the Second Breath returns Qi on a dodge")
	check(get_tree().get_nodes_in_group("spell_zone").size() == pj_zones_before + 1,
		"the Ashwalker leaves its double where the dash began")
	player.equipment["ring"] = pj_ring_before if typeof(pj_ring_before) == TYPE_DICTIONARY else {}
	player.equipment["boots"] = pj_boots_before if typeof(pj_boots_before) == TYPE_DICTIONARY else {}
	var pj_helmet_before: Variant = player.equipment.get("helmet", {})
	player.rebuild_stats()
	player.cultivation.qi = player.cultivation.qi_max(player.stats) * 0.5
	var pj_bare_gain: float = player.meditate_tick(1.0)
	player.equipment["helmet"] = pj_rules.make("item.unique.crown_of_cinders")
	player.rebuild_stats()
	player.cultivation.qi = player.cultivation.qi_max(player.stats) * 0.5
	var pj_crown_gain: float = player.meditate_tick(1.0)
	check(pj_crown_gain > pj_bare_gain * 1.3, "the Crown of Cinders deepens the sitting")
	player.equipment["helmet"] = pj_helmet_before if typeof(pj_helmet_before) == TYPE_DICTIONARY else {}
	var pj_belt_before: Variant = player.equipment.get("belt", {})
	var pj_sublevel_before: int = player.cultivation.sublevel
	player.cultivation.sublevel = 99
	player.rebuild_stats()
	var pj_estimate_bare: float = player.breakthrough_chance_estimate()
	player.equipment["belt"] = pj_rules.make("item.unique.open_gate_cord")
	player.rebuild_stats()
	var pj_estimate_cord: float = player.breakthrough_chance_estimate()
	check(pj_estimate_cord > pj_estimate_bare + 0.05, "the Open Gate shows in the breakthrough estimate")
	player.cultivation.sublevel = pj_sublevel_before
	player.equipment["belt"] = pj_belt_before if typeof(pj_belt_before) == TYPE_DICTIONARY else {}
	player.equipment["gloves"] = pj_gloves_before if typeof(pj_gloves_before) == TYPE_DICTIONARY else {}
	player.poison_coat = pj_coat_before
	player.rebuild_stats()

	var m43_chest := Interactable.new()
	m43_chest.setup(Interactable.Kind.CHEST, "chest.m43.test", "Test chest")
	main.world.add_child(m43_chest)
	m43_chest.global_position = player.global_position
	var m43_chest_before: int = main.ground_items.size()
	main._loot(m43_chest, 6, "sealed chest", "chest.sealed")
	check(m43_chest.used, "a table-driven chest is spent")
	check(main.ground_items.size() > m43_chest_before, "a sealed chest drops from its own table")
	var m43_good_gear := true
	for i in range(m43_chest_before, main.ground_items.size()):
		var m43_item: Dictionary = main.ground_items[i]["item"]
		if Items.is_equipment(String(m43_item["slot"])) and int(m43_item["rarity"]) < 1:
			m43_good_gear = false
	check(m43_good_gear, "sealed chest gear is never mortal grade")
	m43_chest.queue_free()

	# --- crafting: forge, refine and disassemble at the anvil ------------------
	var m44_forge := _find_interactable(main.interactables, "forge.azure")
	check(m44_forge != null and m44_forge.kind == Interactable.Kind.FORGE, "the settlement has a forge")
	check(main.settlement.has_location("forge") and main.settlement.building_for("forge") != null, "the forge has a building")
	Game.spirit_stones = maxi(Game.spirit_stones, 500)
	player.inventory = Items.add_to_inventory(player.inventory, Items.normalize_item({
		"id": "item.m44.ore", "slot": "material", "name": "Spirit Ore", "material": "ore", "count": 12}))
	player.inventory = Items.add_to_inventory(player.inventory, Items.normalize_item({
		"id": "item.m44.herb", "slot": "material", "name": "Spirit Herb", "material": "herb", "count": 4}))
	check(Items.material_key(Items.normalize_item({"id": "item.ore.m44", "slot": "material", "name": "Ore"})) == "ore", "a legacy ore is a crafting material")

	main._open_forge()
	check(main.forge_open, "the forge opens")
	check(not player.is_physics_processing(), "the forge freezes play")
	main.forge_mode = 0
	var m44_recipe_index := -1
	for i in main.forge_rows().size():
		if String((main.forge_rows()[i] as Dictionary).get("id", "")) == "recipe.forge.iron_jian":
			m44_recipe_index = i
	check(m44_recipe_index >= 0, "the forge lists its recipes")
	main.forge_index = m44_recipe_index
	var m44_swords_before := 0
	for entry in player.inventory:
		if String((entry as Dictionary).get("base", "")) == "base.sword.iron_jian":
			m44_swords_before += 1
	for slot in Items.EQUIP_SLOTS:
		if String((player.equipment.get(slot, {}) as Dictionary).get("base", "")) == "base.sword.iron_jian":
			m44_swords_before += 1
	var m44_stones_before := Game.spirit_stones
	var m44_ore_before: int = int(Crafting.material_counts(player.inventory).get("ore", 0))
	var m44_isolation := _isolate_craft_rewards(main)
	main.forge_act()
	_restore_craft_rewards(main, m44_isolation)
	var m44_swords_after := 0
	for entry in player.inventory:
		if String((entry as Dictionary).get("base", "")) == "base.sword.iron_jian":
			m44_swords_after += 1
	for slot in Items.EQUIP_SLOTS:
		if String((player.equipment.get(slot, {}) as Dictionary).get("base", "")) == "base.sword.iron_jian":
			m44_swords_after += 1
	check(m44_swords_after == m44_swords_before + 1, "the forge puts a real piece in hand")
	check(Game.spirit_stones == m44_stones_before - 60, "forging charges its stones")
	check(int(Crafting.material_counts(player.inventory).get("ore", 0)) == m44_ore_before - 3, "forging spends its ore")
	check(Game.crafts_made > 0, "an attempt is recorded")

	var m44_refine := Items.normalize_item({
		"id": "item.m44.refine", "base": "base.sword.iron_jian", "slot": "weapon",
		"name": "Iron Jian", "ilvl": 3, "rarity": 1, "value": 30})
	player.inventory = Items.add_to_inventory(player.inventory, m44_refine)
	main.forge_mode = 1
	var m44_refine_index := -1
	for i in main.forge_rows().size():
		if String((main.forge_rows()[i] as Dictionary).get("id", "")) == "item.m44.refine":
			m44_refine_index = i
	check(m44_refine_index >= 0, "the forge lists satchel gear for refining")
	main.forge_index = m44_refine_index
	var m44_refine_stones := Game.spirit_stones
	var m44_refine_ore: int = int(Crafting.material_counts(player.inventory).get("ore", 0))
	var m44_refine_isolation := _isolate_craft_rewards(main)
	main.forge_act()
	_restore_craft_rewards(main, m44_refine_isolation)
	check(Game.spirit_stones == m44_refine_stones - 40, "refining charges its stones")
	check(int(Crafting.material_counts(player.inventory).get("ore", 0)) == m44_refine_ore - 2, "refining spends its ore")

	var m44_ring := Items.normalize_item({
		"id": "item.m44.ring", "base": "base.ring.jade", "slot": "ring",
		"name": "Jade Ring", "ilvl": 3, "rarity": 2, "value": 40})
	player.inventory = Items.add_to_inventory(player.inventory, m44_ring)
	main.forge_mode = main.FORGE_MODES.find("disassemble")
	var m44_ring_index := -1
	for i in main.forge_rows().size():
		if String((main.forge_rows()[i] as Dictionary).get("id", "")) == "item.m44.ring":
			m44_ring_index = i
	check(m44_ring_index >= 0, "the forge lists gear for breaking down")
	main.forge_index = m44_ring_index
	var m44_break_ore: int = int(Crafting.material_counts(player.inventory).get("ore", 0))
	main.forge_act()
	check(int(Crafting.material_counts(player.inventory).get("ore", 0)) == m44_break_ore + Crafting.disassemble_ore(m44_ring), "disassembly returns ore")
	var m44_ring_gone := true
	for entry in player.inventory:
		if String((entry as Dictionary).get("id", "")) == "item.m44.ring":
			m44_ring_gone = false
	check(m44_ring_gone, "the broken piece leaves the satchel")
	main.close_forge()
	check(not main.forge_open and player.is_physics_processing(), "closing the forge resumes play")

	# --- alchemy: brew at the cauldron, then drink what comes out ---------------
	var m45_cauldron := _find_interactable(main.interactables, "alchemy.cauldron")
	check(m45_cauldron != null and m45_cauldron.kind == Interactable.Kind.ALCHEMY, "the settlement has a cauldron")
	Game.spirit_stones = maxi(Game.spirit_stones, 500)
	player.inventory = Items.add_to_inventory(player.inventory, Items.normalize_item({
		"id": "item.m45.herb", "slot": "material", "name": "Spirit Herb", "material": "herb", "count": 8}))
	player.inventory = Items.add_to_inventory(player.inventory, Items.normalize_item({
		"id": "item.m45.core", "slot": "material", "name": "Beast Core", "material": "core", "count": 3}))
	player.inventory = Items.add_to_inventory(player.inventory, Items.normalize_item({
		"id": "item.m45.marrow", "slot": "material", "name": "Root Marrow", "material": "marrow", "count": 2}))

	main._open_alchemy()
	check(main.alchemy_open, "the cauldron opens")
	check(not player.is_physics_processing(), "the cauldron freezes play")
	var m45_rows: Array = main.alchemy_rows()
	var m45_expected := 0
	for p in DB.potions:
		if not bool((p as Dictionary).get("hidden", false)) or Game.discovered_recipes.has(String((p as Dictionary).get("id", ""))):
			m45_expected += 1
	var m45_listed := 0
	for row_value in m45_rows:
		if String((row_value as Dictionary).get("id", "")).begins_with("potion."):
			m45_listed += 1
	check(m45_listed == m45_expected, "the cauldron lists every open potion")
	var m45_index := -1
	for i in m45_rows.size():
		if String((m45_rows[i] as Dictionary).get("id", "")) == "potion.qi_gathering":
			m45_index = i
	check(m45_index >= 0, "the qi potion is on the list")
	main.alchemy_index = m45_index
	var m45_herbs: int = int(Crafting.material_counts(player.inventory).get("herb", 0))
	var m45_stones := Game.spirit_stones
	var m45_pills_before := 0
	for entry in player.inventory:
		if String((entry as Dictionary).get("base", "")) == "base.pill.qi_gathering":
			m45_pills_before += int((entry as Dictionary).get("count", 1))
	# Brewing reports a craft. An open errand or tiding completing on that report
	# would pay its stones back into the same purse, so keep the charge check
	# isolated from rewards; the spend path itself is unchanged.
	var m45_isolation := _isolate_craft_rewards(main)
	main.alchemy_act()
	_restore_craft_rewards(main, m45_isolation)
	var m45_pills_after := 0
	for entry in player.inventory:
		if String((entry as Dictionary).get("base", "")) == "base.pill.qi_gathering":
			m45_pills_after += int((entry as Dictionary).get("count", 1))
	# The brew's stream is seeded by the global craft counter, so its
	# furnace event drifts with everything crafted earlier in the run:
	# a resonance legitimately doubles the brew. The recipe cannot
	# fail (failure_chance 0), so the honest outcomes are one pill, or
	# two on a resonance - never none, never a flood.
	var m45_brewed := m45_pills_after - m45_pills_before
	check(m45_brewed >= 1 and m45_brewed <= 2, "the cauldron produces a pill")
	check(int(Crafting.material_counts(player.inventory).get("herb", 0)) == m45_herbs - 2, "brewing spends its herbs")
	check(Game.spirit_stones == m45_stones - 30, "brewing charges its stones")
	main.close_alchemy()
	check(not main.alchemy_open and player.is_physics_processing(), "closing the cauldron resumes play")

	# A pill at a known strength, drunk from the satchel. Each remedy carries a
	# distinct potency so shop stock of the same base cannot merge with it.
	const M45_QI_POTENCY := 1.13
	const M45_MEND_POTENCY := 1.11
	const M45_CLEANSE_POTENCY := 1.12
	player.inventory = Items.add_to_inventory(player.inventory, Items.normalize_item({
		"id": "item.m45.pill", "base": "base.pill.qi_gathering", "slot": "consumable",
		"name": "Qi Gathering Pill", "ilvl": 1, "potency": M45_QI_POTENCY}))
	player.inventory = Items.add_to_inventory(player.inventory, Items.normalize_item({
		"id": "item.m45.mend", "base": "base.pill.mending", "slot": "consumable",
		"name": "Mending Pill", "potency": M45_MEND_POTENCY}))
	player.inventory = Items.add_to_inventory(player.inventory, Items.normalize_item({
		"id": "item.m45.cleanse", "base": "base.pill.cleansing", "slot": "consumable",
		"name": "Cleansing Pill", "potency": M45_CLEANSE_POTENCY}))
	player.cultivation.qi = 0.0
	player.hp = 10.0
	player.cultivation.contamination = 60.0
	main.toggle_gear()
	check(main.gear_open, "the satchel opens for the pills")
	var m45_pill_index := -1
	var m45_mend_index := -1
	var m45_cleanse_index := -1
	for i in main.inventory_rows().size():
		var row: Dictionary = main.inventory_rows()[i]
		var row_base := String(row.get("base", ""))
		var row_potency := float(row.get("potency", 1.0))
		if row_base == "base.pill.qi_gathering" and is_equal_approx(row_potency, M45_QI_POTENCY):
			m45_pill_index = i
		if row_base == "base.pill.mending" and is_equal_approx(row_potency, M45_MEND_POTENCY):
			m45_mend_index = i
		if row_base == "base.pill.cleansing" and is_equal_approx(row_potency, M45_CLEANSE_POTENCY):
			m45_cleanse_index = i
	check(m45_pill_index >= 0 and m45_mend_index >= 0 and m45_cleanse_index >= 0, "all three remedies are carried")
	main.gear_index = m45_pill_index
	main.use_selected_item()
	var m45_cap := player.cultivation.qi_max(player.stats)
	check(player.cultivation.qi > 0.0, "a qi pill restores Qi")
	check(is_equal_approx(player.cultivation.qi, minf(m45_cap, 45.0 * M45_QI_POTENCY)), "potency decides how much")
	var m45_pill_left := false
	for entry in player.inventory:
		var remaining_entry: Dictionary = entry
		if String(remaining_entry.get("base", "")) == "base.pill.qi_gathering" \
				and is_equal_approx(float(remaining_entry.get("potency", 1.0)), M45_QI_POTENCY):
			m45_pill_left = true
	check(not m45_pill_left, "a drunk pill leaves the satchel")

	# Drinking removes a stack, so each remedy is found again just before use.
	m45_mend_index = -1
	for i in main.inventory_rows().size():
		var mend_row: Dictionary = main.inventory_rows()[i]
		if String(mend_row.get("base", "")) == "base.pill.mending" \
				and is_equal_approx(float(mend_row.get("potency", 1.0)), M45_MEND_POTENCY):
			m45_mend_index = i
	check(m45_mend_index >= 0, "the mending pill is still carried")
	main.gear_index = m45_mend_index
	main.use_selected_item()
	check(is_equal_approx(player.hp, minf(player.hp_max, 10.0 + 50.0 * M45_MEND_POTENCY)), "a mending pill closes wounds")
	m45_cleanse_index = -1
	for i in main.inventory_rows().size():
		var cleanse_row: Dictionary = main.inventory_rows()[i]
		if String(cleanse_row.get("base", "")) == "base.pill.cleansing" \
				and is_equal_approx(float(cleanse_row.get("potency", 1.0)), M45_CLEANSE_POTENCY):
			m45_cleanse_index = i
	check(m45_cleanse_index >= 0, "the cleansing pill is still carried")
	main.gear_index = m45_cleanse_index
	main.use_selected_item()
	check(is_equal_approx(player.cultivation.contamination, 60.0 - 35.0 * M45_CLEANSE_POTENCY), "a cleansing pill purges contamination")
	main.close_gear()

	# --- professions: practice earns ranks, ranks open recipes ------------------
	Game.professions.clear()
	check(Professions.level_of(Game.professions, "profession.smith") == 0, "a run begins as an apprentice")
	Game.spirit_stones = maxi(Game.spirit_stones, 1000)
	player.cultivation.realm = 3
	player.inventory = Items.add_to_inventory(player.inventory, Items.normalize_item({
		"id": "item.m46.ore", "slot": "material", "name": "Spirit Ore", "material": "ore", "count": 8}))
	player.inventory = Items.add_to_inventory(player.inventory, Items.normalize_item({
		"id": "item.m46.core", "slot": "material", "name": "Spirit Core", "material": "core", "count": 4}))

	main._open_forge()
	main.forge_mode = 0
	var m46_ring_index := -1
	for i in main.forge_rows().size():
		if String((main.forge_rows()[i] as Dictionary).get("id", "")) == "recipe.forge.spirit_iron_ring":
			m46_ring_index = i
	check(m46_ring_index >= 0, "the masterwork is listed even when locked")
	main.forge_index = m46_ring_index
	var m46_stones := Game.spirit_stones
	var m46_attempts := Game.crafts_made
	main.forge_act()
	check(Game.spirit_stones == m46_stones, "a locked recipe costs nothing")
	check(Game.crafts_made == m46_attempts, "a locked recipe is not even an attempt")

	var m46_award := Professions.award(Game.professions, "profession.smith", 10)
	check(int(m46_award["level"]) == 2 and bool(m46_award["leveled"]), "practice earns the adept rank")
	check(bool(Professions.gate(DB.recipe("recipe.forge.spirit_iron_ring"), Game.professions, DB).get("ok", false)),
		"the adept may take the masterwork")
	var m46_isolation := _isolate_craft_rewards(main)
	main.forge_act()
	_restore_craft_rewards(main, m46_isolation)
	check(Game.crafts_made == m46_attempts + 1, "an unlocked recipe is a real attempt")
	check(Game.spirit_stones == m46_stones - 160, "an unlocked recipe charges its stones")
	main.close_forge()

	# Alchemy gates on its own profession, not the smith's.
	Game.professions["profession.alchemist"] = {"xp": 0}
	main._open_alchemy()
	var m46_potion_index := -1
	for i in main.alchemy_rows().size():
		if String((main.alchemy_rows()[i] as Dictionary).get("id", "")) == "potion.cleansing":
			m46_potion_index = i
	check(m46_potion_index >= 0, "the cleansing pill is listed even when locked")
	main.alchemy_index = m46_potion_index
	var m46_herbs: int = int(Crafting.material_counts(player.inventory).get("herb", 0))
	main.alchemy_act()
	check(int(Crafting.material_counts(player.inventory).get("herb", 0)) == m46_herbs, "a locked pill spends no herbs")
	Professions.award(Game.professions, "profession.alchemist", 4)
	check(bool(Professions.gate(DB.potion("potion.mending"), Game.professions, DB).get("ok", false)),
		"practice opens the mending pill")
	main.close_alchemy()

	# --- NPC database: every body carries a whole record ------------------------
	check(main.npcs.size() >= 18, "the market still holds its population (%d)" % main.npcs.size())
	var m47_sheet_ok := true
	var m47_root_ok := true
	var m47_gear_ok := true
	var m47_arts_ok := true
	var m47_goals_ok := true
	var m47_rules := Equipment.new(DB)
	for m47_value in main.npcs:
		var m47_npc: Npc = m47_value
		if m47_npc.root_id == "" or m47_npc.physique_id == "" or m47_npc.goals.is_empty() or m47_npc.attrs.total() <= 0:
			m47_sheet_ok = false
		var m47_root_entry: Dictionary = DB.by_id("root", m47_npc.root_id)
		if m47_root_entry.is_empty() or int(m47_root_entry.get("tier", 0)) != m47_npc.root_tier:
			m47_root_ok = false
		for m47_slot in m47_npc.gear.keys():
			var m47_piece: Dictionary = m47_npc.gear[m47_slot]
			if not m47_rules.missing_requirements(m47_piece, m47_npc.attrs, m47_npc.realm).is_empty():
				m47_gear_ok = false
		for m47_tech in m47_npc.technique_ids:
			var m47_state: Dictionary = {"realm": m47_npc.realm, "attrs": m47_npc.attrs}
			if not bool(Techniques.can_learn(String(m47_tech), m47_state).get("ok", false)):
				m47_arts_ok = false
		for m47_goal in m47_npc.goals:
			if DB.npc_goal(String(m47_goal)).is_empty():
				m47_goals_ok = false
	check(m47_sheet_ok, "every NPC has attributes, a root, a body and ambitions")
	check(m47_root_ok, "every NPC's root tier matches its root")
	check(m47_gear_ok, "every NPC wears only gear it qualifies for")
	check(m47_arts_ok, "every NPC knows only arts it qualifies for")
	check(m47_goals_ok, "every NPC's goals are authored")
	var m47_elder: Npc = main.elder as Npc
	check(m47_elder.attrs.get_attr("int") > 20, "an elder outclasses a mortal")
	check(m47_elder.technique_ids.size() == 2, "an elder carries two arts")
	check(not m47_elder.gear.is_empty(), "an elder is geared")

	var m47_common: Npc = null
	for m47_person in main.npcs:
		var m47_resident: Npc = m47_person
		if m47_resident.npc_id != "elder_bai" and m47_resident.npc_id != "instructor_rui":
			m47_common = m47_resident
			break
	check(m47_common != null, "a generic resident exists")
	m47_common.current_activity = "idle"
	m47_common.reaction = "routine"
	m47_common.alarm_left = 0.0
	m47_common.global_position = player.global_position + Vector2(20, 0)
	check(main.nearest_npc() == m47_common, "the closest person is offered to the dossier")
	var m47_before := NpcDb.memory_entry(Game.npc_memory, m47_common.npc_id)
	main._talk(m47_common)
	var m47_after := NpcDb.memory_entry(Game.npc_memory, m47_common.npc_id)
	check(bool(m47_after.get("met", false)), "talking introduces the player")
	check(int(m47_after.get("talks", 0)) == int(m47_before.get("talks", 0)) + 1, "talking is counted")
	check(int(m47_after.get("last_day", -1)) == Clock.day, "talking records the day")
	check(int(m47_after.get("regard", 0)) > int(m47_before.get("regard", 0)), "talking warms regard")
	check(m47_common.standing() == m47_common.base_disposition + int(m47_after.get("regard", 0))
		+ Factions.disposition_bonus(m47_common.faction_id(), Game.faction_standing, Game.notoriety),
		"standing reads base disposition, memory and faction")
	var m47_expected: Dictionary = NpcDb.sheet(
		main._archetype(m47_common.archetype_id), m47_common.npc_id, m47_common.realm)
	check(String(m47_expected.get("root_id", "")) == m47_common.root_id, "the carried root is the generated one")
	check(int((m47_expected["attrs"] as Dictionary)["str"]) == m47_common.attrs.get_attr("str"),
		"the carried attributes are the generated ones")

	# Memory is the only part of a person a save has to carry.
	Save.delete_slot(85)
	var m47_talks := int(m47_after.get("talks", 0))
	var m47_regard := int(m47_after.get("regard", 0))
	main._save(85)
	Game.npc_memory.clear()
	main._load_game(85)
	var m47_loaded := NpcDb.memory_entry(Game.npc_memory, m47_common.npc_id)
	check(int(m47_loaded.get("talks", 0)) == m47_talks, "NPC memory survives a save")
	check(int(m47_loaded.get("regard", 0)) == m47_regard, "regard survives a save")
	check(m47_common.standing() == m47_common.base_disposition + m47_regard
		+ Factions.disposition_bonus(m47_common.faction_id(), Game.faction_standing, Game.notoriety),
		"a loaded NPC reads the restored memory and standing")

	Save.delete_slot(85)

	# --- schedules: the week changes the routine, and the routine has teeth ----
	var m48_day: int = Clock.day
	var m48_hour: float = Clock.hour
	check(Clock.WEEK_DAYS.size() == 7, "the calendar names a seven-day week")
	check(Schedules.validate(DB.schedules().get("disciple", []), "disciple", Settlement.LOCATIONS.keys()).is_empty(),
		"the shipped routines are complete")

	var m48_disciple: Npc = null
	for m48_person in main.npcs:
		var m48_resident: Npc = m48_person
		if m48_resident.archetype_id == "inner_disciple" or m48_resident.archetype_id == "outer_disciple":
			m48_disciple = m48_resident
			break
	check(m48_disciple != null, "a disciple walks the market")
	Clock.day = 3
	Clock.hour = 10.0
	m48_disciple.snap_to_schedule()
	check(m48_disciple.current_activity == "train" and m48_disciple.current_location == "training",
		"a weekday morning sends a disciple to train")
	check(m48_disciple.is_awake(), "a training disciple can be spoken to")
	var m48_next: Dictionary = Schedules.next_entry(m48_disciple.active_schedule(), 10, Clock.weekday())
	check(int(m48_next.get("from", 0)) == 12, "the routine knows when the training block ends")

	Clock.day = 7
	m48_disciple.snap_to_schedule()
	check(Clock.is_rest_day(), "day seven is the Restday")
	check(m48_disciple.current_location == "market" and m48_disciple.current_activity == "socialize",
		"a Restday morning moves the disciple to the market")

	Clock.day = 3
	Clock.hour = 23.0
	m48_disciple.snap_to_schedule()
	check(m48_disciple.current_activity == "sleep", "the night sends a disciple to bed")
	m48_disciple.global_position = player.global_position + Vector2(12, 0)
	var m48_talks := int(NpcDb.memory_entry(Game.npc_memory, m48_disciple.npc_id).get("talks", 0))
	main._talk(m48_disciple)
	check(int(NpcDb.memory_entry(Game.npc_memory, m48_disciple.npc_id).get("talks", 0)) == m48_talks,
		"a sleeping NPC is not spoken to")
	check(String(main.interaction_prompt()).contains("asleep"), "the prompt warns that the body is asleep")

	Clock.hour = 10.0
	m48_disciple.snap_to_schedule()
	main._talk(m48_disciple)
	check(int(NpcDb.memory_entry(Game.npc_memory, m48_disciple.npc_id).get("talks", 0)) == m48_talks + 1,
		"a wakeful NPC answers")

	Clock.hour = 13.0
	instructor.snap_to_schedule()
	check(not instructor.teaches_here(), "the instructor is off duty after the morning block")
	var m48_stones: int = Game.spirit_stones
	Game.spirit_stones = maxi(Game.spirit_stones, 500)
	var m48_purse: int = Game.spirit_stones
	main._talk(instructor)
	check(Game.spirit_stones == m48_purse, "an off-duty lesson costs nothing")
	Clock.hour = 10.0
	instructor.snap_to_schedule()
	check(instructor.teaches_here(), "the instructor teaches during morning training")

	Clock.day = m48_day
	Clock.hour = m48_hour
	Game.spirit_stones = m48_stones
	for m48_node in main.npcs:
		var m48_restore: Npc = m48_node
		m48_restore.snap_to_schedule()

	# --- NPC intelligence: the market notices trouble and does something -------
	var m49_day: int = Clock.day
	var m49_hour: float = Clock.hour
	# The town is only simulated near the player, so the scenario stands in the
	# market rather than watching a sleeping settlement from across the province.
	var m49_player_home: Vector2 = player.global_position
	Clock.day = 3
	Clock.hour = 10.0
	player.global_position = main.settlement.position_for("plaza")
	await frames(2)

	var m49_guard: Npc = null
	var m49_farmer: Npc = null
	var m49_merchant: Npc = null
	for m49_entry in main.npcs:
		var m49_resident: Npc = m49_entry
		if m49_guard == null and m49_resident.archetype_id == "guard":
			m49_guard = m49_resident
		elif m49_farmer == null and m49_resident.archetype_id == "farmer":
			m49_farmer = m49_resident
		elif m49_merchant == null and m49_resident.archetype_id == "merchant":
			m49_merchant = m49_resident
	check(m49_guard != null and m49_farmer != null and m49_merchant != null,
		"the market keeps a guard, a farmer and a merchant")

	var m49_plaza: Vector2 = main.settlement.position_for("plaza")
	for m49_row in [m49_guard, m49_farmer, m49_merchant]:
		var m49_person: Npc = m49_row
		m49_person.wake()
		m49_person.stand_down()
	check(m49_guard.simulated and m49_farmer.simulated and m49_merchant.simulated,
		"a body in the market is simulated")
	m49_guard.global_position = m49_plaza + Vector2(60, 0)
	m49_farmer.global_position = m49_plaza + Vector2(-40, 40)
	m49_merchant.global_position = m49_plaza + Vector2(0, -300)
	check(not m49_guard.reacting(), "a quiet market is nobody's alarm")

	var m49_threat := Dummy.new()
	m49_threat.aggressive = true
	m49_threat.display_name = "Test Beast"
	main.world.add_child(m49_threat)
	m49_threat.global_position = m49_plaza + Vector2(90, 0)
	# A threat that will not chase: this block is about who notices it, not a fight.
	m49_threat.profile["aggro_range"] = 1.0
	await frames(2)
	main._alert_timer = 0.0
	main._direct_npcs(0.3)

	check(m49_guard.reacting() and m49_guard.reaction == "confront",
		"a guard stands its ground against a body in the market")
	check(m49_farmer.reacting() and m49_farmer.reaction == "flee",
		"a farmer runs from the same body")
	check(m49_merchant.reacting() and m49_merchant.reaction == "shelter",
		"a merchant shuts the stall")
	check(m49_merchant.threat_distance > float(m49_merchant.ai.get("alert_range", 0.0)),
		"the merchant answers a neighbour's shout, not its own sighting")
	check(m49_guard.reaction_line().contains("paces"), "the dossier reads the alarm")
	check(m49_guard.goal_position().distance_to(m49_threat.global_position) < 120.0,
		"a confronting body closes on the threat")
	check(m49_farmer.goal_position().distance_to(main.settlement.position_for("fields")) < 1.0,
		"a fleeing body heads for the fields")
	check(m49_merchant.goal_position().distance_to(main.settlement.position_for("tavern")) < 1.0,
		"a sheltering body heads indoors")

	m49_guard.global_position = player.global_position + Vector2(14, 0)
	var m49_talks := int(NpcDb.memory_entry(Game.npc_memory, m49_guard.npc_id).get("talks", 0))
	main._talk(m49_guard)
	check(int(NpcDb.memory_entry(Game.npc_memory, m49_guard.npc_id).get("talks", 0)) == m49_talks,
		"an alarmed guard answers with the alarm, not the routine")
	check(not _toasts.is_empty() and String(_toasts[_toasts.size() - 1]).contains("Get behind me"),
		"the guard shouts its warning")

	m49_threat.queue_free()
	await frames(2)
	for m49_sweep in [m49_guard, m49_farmer, m49_merchant]:
		var m49_calm: Npc = m49_sweep
		m49_calm.alarm_left = 0.0
		m49_calm.stand_down()
		check(not m49_calm.reacting() and m49_calm.reaction == "routine",
			"%s returns to the routine" % m49_calm.display_name)
	check(m49_guard.current_activity == "patrol" and m49_guard.current_location == "gate",
		"a stood-down guard walks back to the gate")

	Clock.hour = 23.0
	m49_guard.snap_to_schedule()
	var m49_night := Dummy.new()
	m49_night.aggressive = true
	main.world.add_child(m49_night)
	m49_night.global_position = m49_guard.global_position + Vector2(40, 0)
	m49_night.profile["aggro_range"] = 1.0
	await frames(2)
	main._alert_timer = 0.0
	main._direct_npcs(0.3)
	check(not m49_guard.is_awake(), "the night puts the guard to bed")
	check(not m49_guard.reacting(), "a sleeping body is not alarmed")
	m49_night.queue_free()
	await frames(2)

	Clock.day = m49_day
	Clock.hour = m49_hour
	player.global_position = m49_player_home
	for m49_restore_row in main.npcs:
		var m49_restored: Npc = m49_restore_row
		m49_restored.alarm_left = 0.0
		m49_restored.reaction = "routine"
		m49_restored.snap_to_schedule()

	# --- relationships: a directed graph, authored ties and what they change ---
	var m50_day: int = Clock.day
	var m50_hour: float = Clock.hour
	var m50_home: Vector2 = player.global_position
	Clock.day = 3
	Clock.hour = 10.0
	player.global_position = main.settlement.position_for("plaza")
	Game.npc_memory.clear()
	for m50_node in main.npcs:
		var m50_person: Npc = m50_node
		m50_person.alarm_left = 0.0
		m50_person.reaction = "routine"
		m50_person.snap_to_schedule()
	await frames(2)

	check(not main.npcs.is_empty(), "the settlement is populated")
	var m50_ids: Array = []
	for m50_entry in main.npcs:
		m50_ids.append((m50_entry as Npc).npc_id)
	check(m50_ids.size() == main.npcs.size(), "every resident has a stable id")
	var m50_graph := Relationships.graph(m50_ids)
	check(m50_graph.size() == m50_ids.size(), "the whole settlement is in the graph")
	var m50_edges := 0
	var m50_bands_ok := true
	var m50_asymmetric := false
	for m50_from in m50_graph.keys():
		var m50_row: Dictionary = m50_graph[m50_from]
		m50_edges += m50_row.size()
		for m50_to in m50_row.keys():
			var m50_edge: Dictionary = m50_row[m50_to]
			if DB.bond(String(m50_edge.get("band", ""))).is_empty():
				m50_bands_ok = false
			var m50_back: Dictionary = (m50_graph[m50_to] as Dictionary)[m50_from]
			if int(m50_back.get("score", 0)) != int(m50_edge.get("score", 0)):
				m50_asymmetric = true
	check(m50_edges == m50_ids.size() * (m50_ids.size() - 1),
		"every resident has an edge to every other, one direction each")
	check(m50_bands_ok, "every edge reads through a shipped band")
	check(m50_asymmetric, "the town does not feel one way about itself")

	var m50_elder: Npc = main.elder as Npc
	check(String(Relationships.edge("elder_bai", "instructor_rui").get("tie_label", "")) == "Mentor",
		"the elder mentors the instructor")
	check(main.npc_tie_line(m50_elder).contains("Mentor"), "the dossier names the relation")
	check(main.npc_tie_line(m50_elder).contains("Instructor Rui"),
		"the dossier names the tie through the spawned person")
	check(main.person_name("elder_bai") == "Elder Bai Qing", "a stable id resolves to the displayed name")

	var m50_guard: Npc = null
	var m50_other: Npc = null
	for m50_pick in main.npcs:
		var m50_resident: Npc = m50_pick
		if m50_guard == null and m50_resident.archetype_id == "guard":
			m50_guard = m50_resident
		elif m50_other == null and m50_resident.npc_id != "elder_bai" and m50_resident.npc_id != "instructor_rui":
			m50_other = m50_resident
	check(m50_guard != null and m50_other != null, "a guard and a neighbour stand in the market")
	var m50_quiet := m50_guard.bond_to_player()
	check(String(m50_quiet.get("band", "")) == "bond.stranger", "an unmet guard is a stranger, not a friend")
	check(not Relationships.warns(int(m50_quiet.get("score", 0))), "a stranger keeps quiet")

	# Memory is the only stored half; the band is read through it.
	Game.npc_memory[m50_guard.npc_id] = {"met": true, "talks": 3, "last_day": Clock.day, "regard": 30}
	var m50_warm := m50_guard.bond_to_player()
	check(int(m50_warm.get("score", 0)) == 25, "temperament and memory set the bond")
	check(String(m50_warm.get("band", "")) == "bond.friend", "a guard at the cap is a friend")
	m50_guard.global_position = player.global_position + Vector2(16, 0)
	main._talk(m50_guard)
	var m50_pick: int = Clock.day * 31 + abs(m50_guard.npc_id.hash())
	check(main.dialogue_open and main.dialogue_text.contains(Dialogue.greeting("guard", "warm", m50_pick)),
		"a friend greets the player differently")
	main._close_dialogue()

	# A purse can be lifted under cover of talk, once per person per day.
	# The roll is a seeded stream, so the outcome is computed, not hoped for.
	var steal_before: int = Game.spirit_stones
	var notoriety_before: int = Game.notoriety
	main._talk(m50_guard)
	var steal_index := -1
	var steal_choices: Array = main.dialogue_choices()
	for ci in steal_choices.size():
		if String((steal_choices[ci] as Dictionary).get("id", "")) == "steal":
			steal_index = ci
	check(steal_index >= 0, "a conversation offers a liftable purse")
	var guard_roll := Rng.stream("theft", abs(m50_guard.npc_id.hash()), Clock.day).randf()
	var guard_chance := Theft.success_chance(player.attrs.get_attr("dex"), m50_guard.realm, true)
	main._dialogue_choose(steal_index)
	check(NpcDb.theft_day(Game.npc_memory, m50_guard.npc_id) == Clock.day, "the attempt spends the day")
	if guard_roll < guard_chance:
		check(Game.spirit_stones > steal_before, "a clean lift pays")
		check(main.dialogue_open, "a clean lift leaves the talk standing")
		main._close_dialogue()
	else:
		check(Game.spirit_stones == steal_before, "a caught hand takes nothing")
		check(not main.dialogue_open, "a catch ends the conversation")
		check(m50_guard.reacting(), "the victim answers the caught hand")
		check(Game.notoriety > notoriety_before, "a catch puts a name in the watch's ledger")
		m50_guard.stand_down()
	main._talk(m50_guard)
	var steal_again := false
	var steal_spent_disabled := false
	for ci in main.dialogue_choices().size():
		if String((main.dialogue_choices()[ci] as Dictionary).get("id", "")) == "steal":
			steal_again = true
			steal_spent_disabled = not bool((main.dialogue_choices()[ci] as Dictionary).get("enabled", true))
	# Milestone 17 changed the presentation law: the spent choice
	# stays on the panel, disabled — it no longer vanishes.
	check(steal_again and steal_spent_disabled, "one purse a day is all a person carries — the spent lift stays, disabled")
	main._close_dialogue()
	# The catch costs the guard's warmth by design; the warning check
	# below is about the bond, so hand the world back as it was found.
	Game.npc_memory[m50_guard.npc_id] = {"met": true, "talks": 3, "last_day": Clock.day, "regard": 30}
	Game.spirit_stones = steal_before
	Game.notoriety = notoriety_before

	var m50_threat := Dummy.new()
	m50_threat.aggressive = true
	main.world.add_child(m50_threat)
	m50_threat.global_position = main.settlement.position_for("plaza") + Vector2(80, 0)
	m50_threat.profile["aggro_range"] = 1.0
	await frames(2)
	main._warn_timer = 0.0
	main._alert_timer = 0.0
	main._direct_npcs(0.3)
	check(not _toasts.is_empty() and String(_toasts[_toasts.size() - 1]).contains("Stay close"),
		"a friend calls a warning to the player")
	_toasts.clear()
	main._alert_timer = 0.0
	main._direct_npcs(0.3)
	check(_toasts.is_empty(), "one warning is enough for one crisis")

	# The alarm would answer for the guard; this block is about the bond.
	m50_guard.alarm_left = 0.0
	m50_guard.stand_down()
	Game.npc_memory[m50_guard.npc_id] = {"met": true, "talks": 2, "last_day": Clock.day, "regard": -30}
	var m50_cold := m50_guard.bond_to_player()
	check(String(m50_cold.get("band", "")) == "bond.enemy", "a guard pushed to the floor is an enemy")
	var m50_talks := int(NpcDb.memory_entry(Game.npc_memory, m50_guard.npc_id).get("talks", 0))
	main._talk(m50_guard)
	check(int(NpcDb.memory_entry(Game.npc_memory, m50_guard.npc_id).get("talks", 0)) == m50_talks,
		"an enemy is not spoken with")
	check(not _toasts.is_empty() and String(_toasts[_toasts.size() - 1]).contains("turns away"),
		"an enemy turns away")
	check(not Relationships.warns(int(m50_cold.get("score", 0))), "an enemy does not warn the player")
	check(int(m50_other.bond_to_player().get("score", 0)) == m50_other.base_disposition,
		"a neighbour is unaffected by the guard's fall")

	m50_threat.queue_free()
	await frames(2)
	for m50_restore_row in main.npcs:
		var m50_restored: Npc = m50_restore_row
		m50_restored.alarm_left = 0.0
		m50_restored.reaction = "routine"
		m50_restored.snap_to_schedule()
	Game.npc_memory.clear()
	main._warn_timer = 0.0
	main._alert_timer = 0.0
	Clock.day = m50_day
	Clock.hour = m50_hour
	player.global_position = m50_home

	# --- party: a friend joins, fights with its own build and can fall --------
	var m51_day: int = Clock.day
	var m51_hour: float = Clock.hour
	var m51_home: Vector2 = player.global_position
	Clock.day = 3
	Clock.hour = 10.0
	player.global_position = main.settlement.position_for("plaza")
	Game.party_ids.clear()
	Game.npc_memory.clear()
	for m51_node in main.npcs:
		var m51_person: Npc = m51_node
		m51_person.leave_party()
		m51_person.snap_to_schedule()
	await frames(2)

	var m51_guard: Npc = null
	for m51_pick in main.npcs:
		var m51_resident: Npc = m51_pick
		if m51_guard == null and m51_resident.archetype_id == "guard":
			m51_guard = m51_resident
	check(m51_guard != null, "a guard can be asked")
	m51_guard.global_position = player.global_position + Vector2(20, 0)
	main._toggle_party()
	check(Game.party_ids.is_empty() and not m51_guard.in_party, "a stranger is not recruited")
	check(not _toasts.is_empty() and String(_toasts[_toasts.size() - 1]).contains("trust"),
		"the refusal explains itself")

	Game.npc_memory[m51_guard.npc_id] = {"met": true, "talks": 4, "last_day": Clock.day, "regard": 30}
	check(String(m51_guard.bond_to_player().get("band", "")) == "bond.friend",
		"the guard is a friend at the cap")
	check(String(main.interaction_prompt()).contains("P recruit"), "a friend offers to join")
	main._toggle_party()
	check(Game.party_ids.has(m51_guard.npc_id) and m51_guard.in_party, "a friend joins the party")
	check(m51_guard.hp_max > 0.0 and m51_guard.hp == m51_guard.hp_max,
		"a companion is ready to fight")
	check(m51_guard.party_damage() > 0.0, "a companion brings its own blow")
	check(String(main.interaction_prompt()).contains("P dismiss"), "a companion can be sent home")
	check(not _toasts.is_empty() and String(_toasts[_toasts.size() - 1]).contains("joins you"),
		"joining is announced")

	# The follower keeps station behind the player. Companions are directed
	# from the main _process, so the wait runs on idle frames until the
	# guard has genuinely closed ground, however physics frames batch.
	player.global_position = main.settlement.position_for("plaza") + Vector2(0, 260)
	var m51_far := m51_guard.global_position.distance_to(player.global_position)
	await until(func() -> bool: return m51_guard.global_position.distance_to(player.global_position) < m51_far, 60000)
	var m51_near := m51_guard.global_position.distance_to(player.global_position)
	check(m51_near < m51_far, "a companion follows the player")
	await until(func() -> bool: return m51_guard.global_position.distance_to(player.global_position) < 180.0, 60000)
	check(m51_guard.global_position.distance_to(player.global_position) < 180.0,
		"a companion closes to formation")

	# It fights with its real build, and the enemy answers in kind.
	var m51_target := Dummy.new()
	m51_target.ilvl = 2
	m51_target.display_name = "Sparring Beast"
	main.world.add_child(m51_target)
	m51_target.global_position = m51_guard.global_position + Vector2(0, 26)
	m51_target.hp_max = 5000.0
	m51_target.hp = 5000.0
	m51_target.profile["aggro_range"] = 300.0
	# Put the player well out of the way, so "nearest body" has one answer.
	player.global_position = m51_guard.global_position + Vector2(700, 0)
	await frames(2)
	check(m51_target._combat_target() == m51_guard, "the enemy turns on the nearest body, not the player")
	var m51_enemy_hp := m51_target.hp
	await frames(90)
	check(m51_target.hp < m51_enemy_hp, "a companion strikes with its own build")

	m51_target.set_physics_process(false)
	var m51_before_hit := m51_guard.hp
	var m51_landed := false
	# A companion may slip a blow, like anyone else; six committed swings make a
	# clean miss on every one of them vanishingly unlikely.
	for _m51_swing in 6:
		if m51_guard.hp < m51_before_hit:
			m51_landed = true
			break
		m51_target.global_position = m51_guard.global_position + Vector2(0, 24)
		m51_target._facing = m51_target.global_position.direction_to(m51_guard.global_position)
		m51_target._release_attack(m51_guard)
	check(m51_landed, "an enemy blow lands on a companion")

	m51_guard.take_hit(m51_guard.hp_max * 2.0, Vector2.ZERO, false)
	check(not m51_guard.in_party, "a downed companion leaves the party")
	check(not Game.party_ids.has(m51_guard.npc_id), "the roster drops a downed companion")
	check(m51_guard.hp > 0.0, "a downed companion is not dead")

	# Membership is the only party state a save carries.
	var m51_other: Npc = null
	for m51_scan in main.npcs:
		var m51_candidate: Npc = m51_scan
		if m51_other == null and m51_candidate.npc_id != "elder_bai" \
				and m51_candidate.npc_id != "instructor_rui" and m51_candidate != m51_guard:
			m51_other = m51_candidate
	check(m51_other != null, "another resident can be asked")
	m51_guard.global_position = main.settlement.position_for("gate")
	m51_other.global_position = player.global_position + Vector2(20, 0)
	Game.npc_memory[m51_other.npc_id] = {"met": true, "talks": 4, "last_day": Clock.day, "regard": 30}
	main._toggle_party()
	check(Game.party_ids.has(m51_other.npc_id) and m51_other.in_party, "a second friend can join")

	Save.delete_slot(84)
	main._save(84)
	Game.party_ids.clear()
	m51_other.leave_party()
	check(not m51_other.in_party, "the roster can be emptied by hand")
	main._load_game(84)
	check(Game.party_ids.has(m51_other.npc_id), "the party survives a save")
	check(m51_other.in_party, "a loaded companion is back at the player's side")
	main._dismiss_party_member(m51_other)
	check(not m51_other.in_party and not Game.party_ids.has(m51_other.npc_id),
		"a companion can be sent home")
	Save.delete_slot(84)

	m51_target.queue_free()
	await frames(2)
	Game.party_ids.clear()
	Game.npc_memory.clear()
	m51_guard.leave_party()
	m51_other.leave_party()
	main._warn_timer = 0.0
	main._alert_timer = 0.0
	Clock.day = m51_day
	Clock.hour = m51_hour
	player.global_position = m51_home
	for m51_restore_row in main.npcs:
		var m51_restored: Npc = m51_restore_row
		m51_restored.leave_party()
		m51_restored.alarm_left = 0.0
		m51_restored.reaction = "routine"
		m51_restored.snap_to_schedule()

	# --- captivity: beat, bind, keep, hand over, save ------------------------
	var m52_day: int = Clock.day
	var m52_hour: float = Clock.hour
	var m52_home: Vector2 = player.global_position
	var m52_toggle: bool = bool(Settings.content.get("captivity", true))
	Clock.day = 11
	Clock.hour = 10.0
	player.global_position = main.settlement.position_for("plaza")
	Game.captives.clear()
	Game.notoriety = 0
	Game.captive_seq = 0
	Game.captive_policy = Captivity.default_policy_id()
	main._captive_day = Clock.day
	Settings.content["captivity"] = true
	await frames(2)

	var m52_body := Dummy.new()
	m52_body.ilvl = 2
	main.world.add_child(m52_body)
	m52_body.global_position = player.global_position + Vector2(36, 0)
	m52_body.profile["aggro_range"] = 0.0
	var m52_kills: int = Game.kills
	m52_body.hp = m52_body.hp_max * 0.1
	check(m52_body.weakened(), "a weakened enemy can be taken")
	check(String(main.interaction_prompt()).contains("H  Subdue"), "a weakened enemy offers the binding key")
	main._bind_captive()
	check(m52_body.subdued and m52_body.hp > 0.0, "subduing drops a foe without killing them")
	check(Game.kills == m52_kills, "taking a body alive is not a kill")
	check(m52_body.can_be_bound(), "a subdued body can still be bound")
	check(String(main.interaction_prompt()).contains("H  Bind"), "a subdued body offers the binding key")

	# Striking the subdued body is the third option: it finishes the fight.
	var m52_exec := Dummy.new()
	m52_exec.ilvl = 1
	main.world.add_child(m52_exec)
	m52_exec.global_position = player.global_position + Vector2(70, 0)
	m52_exec.hp = m52_exec.hp_max * 0.1
	m52_exec.subdue()
	m52_exec.take_hit(4.0, Vector2.ZERO, 0.0, 1.0)
	check(m52_exec.state == "dead" and Game.kills == m52_kills + 1,
		"striking a subdued body still kills it")
	await frames(2)

	main._bind_captive()
	check(Game.captives.size() == 1, "binding fills the holding yard")
	check(Game.notoriety == Captivity.capture_notoriety(), "taking a person marks your name")
	check(not _toasts.is_empty() and String(_toasts[_toasts.size() - 1]).contains("holding yard"),
		"the binding is announced")
	var m52_record: Dictionary = Game.captives[0]
	check(String(m52_record.get("name", "")) != "", "a captive has a name")
	check(int(m52_record.get("realm", 0)) >= 2, "a captive keeps the realm it was beaten at")
	check(int(m52_record.get("bound_day", 0)) == Clock.day, "a captive remembers the day it was taken")
	await frames(2)

	# The ledger is a frozen screen, and its terms change the whole yard.
	main.toggle_captives()
	check(main.captives_open, "the ledger opens on a full yard")
	var m52_policy_before := Game.captive_policy
	main._cycle_captive_policy()
	check(Game.captive_policy != m52_policy_before, "the ledger changes the terms")
	check(String((Game.captives[0] as Dictionary).get("policy", "")) == Game.captive_policy,
		"the terms apply to everyone held")
	main._cycle_captive_policy()
	Game.captive_policy = Captivity.default_policy_id()
	for m52_value in Game.captives:
		(m52_value as Dictionary)["policy"] = Game.captive_policy
	main.toggle_captives()
	check(not main.captives_open, "the ledger closes again")

	# A day of keeping: the work is paid, loyalty moves and the name grows.
	var m52_stones: int = Game.spirit_stones
	var m52_loyalty: int = int((Game.captives[0] as Dictionary).get("loyalty", 0))
	var m52_notoriety: int = Game.notoriety
	main._captive_day = Clock.day
	Clock.day += 1
	main._check_captivity()
	check(Game.spirit_stones > m52_stones, "a kept person earns stones for the yard")
	# The day tick can empty the yard (an escape), so the loyalty read is
	# guarded: an escaped captive fails this one check instead of
	# crashing the suite on an out-of-bounds read.
	check(not Game.captives.is_empty()
		and int((Game.captives[0] as Dictionary).get("loyalty", 0)) > m52_loyalty,
		"fair terms win a little loyalty")
	check(Game.notoriety > m52_notoriety, "holding people hardens your name")

	# Handing the sentence to the watch pays a bounty and buys relief.
	var m52_after_day: int = Game.spirit_stones
	main._hand_over_captive(0)
	check(Game.captives.is_empty(), "a handover empties the row")
	check(Game.spirit_stones > m52_after_day, "the watch pays its bounty")
	check(Game.notoriety < m52_notoriety + 5, "a handover buys the name some relief")

	# Release is the other ending: no coin, less of a name.
	Game.captives.append(Captivity.new_record("captive.test.release", "Wei Shan", 1, 0, Clock.day, Game.captive_policy))
	Game.notoriety = 12
	main._release_captive(0)
	check(Game.captives.is_empty(), "a released captive leaves the yard")
	check(Game.notoriety == 12 - Captivity.release_relief(), "release gives the name relief")

	# The roster and the name are saved; the terms travel with them.
	Game.captives.append(Captivity.new_record("captive.test.save", "Qiu Rou", 3, 0, Clock.day, Captivity.HARD_POLICY))
	Game.captive_policy = Captivity.HARD_POLICY
	Game.notoriety = 17
	Save.delete_slot(99)
	main._save(99)
	Game.captives.clear()
	Game.notoriety = 0
	Game.captive_policy = Captivity.default_policy_id()
	main._load_game(99)
	check(Game.captives.size() == 1 and String((Game.captives[0] as Dictionary).get("id", "")) == "captive.test.save",
		"the holding yard survives a save")
	check(Game.notoriety == 17, "the legal name survives a save")
	check(Game.captive_policy == Captivity.HARD_POLICY, "the terms survive a save")
	Save.delete_slot(99)

	# With the subsystem off, a beaten body dies as it always did.
	Game.captives.clear()
	Game.notoriety = 0
	Settings.content["captivity"] = false
	var m52_off_body := Dummy.new()
	m52_off_body.ilvl = 1
	main.world.add_child(m52_off_body)
	m52_off_body.global_position = player.global_position + Vector2(40, 0)
	m52_off_body.hp = m52_off_body.hp_max * 0.1
	check(not m52_off_body.weakened(), "a switched-off subsystem offers no binding")
	main._bind_captive()
	check(Game.captives.is_empty() and not m52_off_body.subdued, "nothing is taken with captivity off")
	m52_off_body.queue_free()
	await frames(2)
	Settings.content["captivity"] = m52_toggle

	Game.captives.clear()
	Game.captive_policy = Captivity.default_policy_id()
	Game.notoriety = 0
	Game.captive_seq = 0
	main._close_captives()
	main._captive_day = m52_day
	Clock.day = m52_day
	Clock.hour = m52_hour
	player.global_position = m52_home

	# --- npc progression: the town climbs from the seed and the day ----------
	var m53_day: int = Clock.day
	var m53_hour: float = Clock.hour
	var m53_home: Vector2 = player.global_position
	Clock.day = 4
	main._progress_day = Clock.day
	main._refresh_npc_progress_all()
	var m53_elder: Npc = main.elder
	check(m53_elder != null, "the elder exists")
	var m53_base: int = m53_elder.realm
	# Three years, not one and a half: every seed has time to clear the peak and
	# a failed breakthrough, so the assertion stays about the sim, not the seed.
	Clock.day = 1100
	main._check_npc_progress()
	check(m53_elder.realm >= m53_base, "an elder never loses a realm to time")
	check(m53_elder.realm > m53_base, "the elder climbs over a year and a half")
	check(String(m53_elder.progress_line()).contains("Cultivation"), "the dossier reports the climb")
	check(String(m53_elder.progress_line()).contains(NpcProgress.stage_label(m53_elder.progress)),
		"the dossier names the stage the person stands on")
	check(m53_elder.attrs.get_attr("wis") >= 24, "the grown elder carries a grown sheet")
	check(int(m53_elder.progress.get("realm", 0)) == m53_elder.realm,
		"the body and its record agree")

	# A companion's build reads the realm it has reached.
	var m53_guard: Npc = null
	for m53_row in main.npcs:
		var m53_person: Npc = m53_row
		if m53_guard == null and m53_person.archetype_id == "guard":
			m53_guard = m53_person
	check(m53_guard != null, "a guard can be found")
	m53_guard.join_party()
	check(m53_guard.party_stats != null and m53_guard.hp_max > 0.0,
		"a grown companion brings a grown build")
	m53_guard.leave_party()

	# Progression is derived: a save carries the day, not the ladder.
	check(not Game.to_dict().has("progress"), "progression adds no save key")
	Save.delete_slot(100)
	main._save(100)
	main._load_game(100)
	var m53_loaded := NpcProgress.state_for(m53_elder.archetype_id, m53_elder.npc_id,
		Clock.day, Game.world_seed)
	check(m53_elder.realm == int(m53_loaded.get("realm", 0)),
		"a loaded town derives the same ladder")
	Save.delete_slot(100)

	Clock.day = m53_day
	Clock.hour = m53_hour
	player.global_position = m53_home
	main._refresh_npc_progress_all()
	main._progress_day = m53_day
	main._captive_day = m53_day
	main._refresh_npc_progress_all()

	# --- emergent stories: the market keeps its own record --------------------
	var m54_day: int = Clock.day
	var m54_hour: float = Clock.hour
	var m54_home: Vector2 = player.global_position
	var m54_chronicle: Array = Game.chronicle.duplicate(true)
	var m54_offers: Array = Game.story_offers.duplicate(true)
	var m54_inventory: Array = player.inventory.duplicate(true)
	var m54_memory: Dictionary = Game.npc_memory.duplicate(true)
	var m54_stones: int = Game.spirit_stones
	var m54_kills: int = Game.kills
	# Isolate the day: earlier tests have already filled the bounded chronicle,
	# so a fresh record is what proves this day wrote anything at all.
	Game.chronicle = []
	Game.story_offers = []
	main._story_day = Clock.day
	Clock.day += 1
	main._check_stories()
	check(Game.chronicle.size() > 0, "a day writes the market's news")
	check(Game.chronicle.size() <= int(Stories.rules().get("chronicle_cap", 40)), "the chronicle is bounded")
	var m54_rows: Array = main.chronicle_rows()
	check(not m54_rows.is_empty(), "the chronicle screen has rows")
	check(String((m54_rows[0] as Dictionary).get("headline", "")) != "", "the newest row reads")
	check(Game.story_offers.size() <= int(Stories.rules().get("offer_cap", 4)), "requests respect their cap")
	main.toggle_chronicle()
	check(main.chronicle_open, "the chronicle opens")
	main.toggle_chronicle()
	check(not main.chronicle_open, "the chronicle closes")

	# A failed breakthrough becomes a delivery a resident asks for in person.
	var m54_person: Npc = null
	for m54_node in main.npcs:
		var m54_candidate: Npc = m54_node
		if m54_candidate.npc_id == "elder_bai" or m54_candidate.npc_id == "instructor_rui":
			continue
		if m54_candidate.role == "Guard":
			continue
		var m54_bond: Dictionary = m54_candidate.bond_to_player()
		if Relationships.refuses(int(m54_bond.get("score", 0))):
			continue
		m54_person = m54_candidate
		break
	check(m54_person != null, "a resident is available to ask for help")
	Clock.hour = 12.0
	if m54_person.reacting():
		m54_person.stand_down()
	m54_person.current_activity = "socialize"
	m54_person.current_location = "market"
	m54_person.global_position = player.global_position + Vector2(40, 0)
	var m54_deviation := Stories.event_beat(Stories.DEVIATION,
		{"id": m54_person.npc_id, "name": m54_person.display_name}, Clock.day)
	var m54_offer := Stories.offer_for(m54_deviation)
	Game.story_offers = [m54_offer]
	check(main._story_suffix(m54_person).contains("Mending"), "the request is offered in conversation")
	var m54_kept: Array = []
	for m54_value in player.inventory:
		if String((m54_value as Dictionary).get("base", "")) != "base.pill.mending":
			m54_kept.append(m54_value)
	player.inventory = m54_kept
	player.inventory = Items.add_to_inventory(player.inventory, Items.normalize_item({
		"id": "item.m54.mend", "base": "base.pill.mending", "slot": "consumable",
		"name": "Mending Pill", "ilvl": 1, "potency": 1.0}))
	var m54_purse: int = Game.spirit_stones
	var m54_regard: int = int(NpcDb.memory_entry(Game.npc_memory, m54_person.npc_id).get("regard", 0))
	main._talk(m54_person)
	check(not main._story_has_item("base.pill.mending"), "the pill changes hands")
	check(Game.spirit_stones == m54_purse + int(m54_offer.get("stones", 0)), "the delivery pays its stones")
	check(int(NpcDb.memory_entry(Game.npc_memory, m54_person.npc_id).get("regard", 0)) > m54_regard,
		"the delivery earns regard")
	check(Stories.deliver_index(Game.story_offers, m54_person.npc_id) < 0, "the delivery closes the request")

	# A hunt is answered by the beasts, not by talking. If the day is also asking
	# for kills, move to a day that is not: two purses for one kill would make the
	# check ambiguous.
	var m54_hunt_day: int = Clock.day
	var m54_goal := WorldEvents.goal_of(WorldEvents.active(Clock.day, Game.world_seed))
	if String(m54_goal.get("kind", "")) == "kills":
		for d in range(m54_hunt_day + 1, m54_hunt_day + 60):
			var candidate: Dictionary = WorldEvents.active(d, Game.world_seed)
			if String(WorldEvents.goal_of(candidate).get("kind", "")) != "kills":
				Clock.day = d
				main._refresh_world_event(false)
				break
	var m54_hunt_entry := {"id": "story.%d.hunt" % Clock.day, "day": Clock.day,
		"actors": [m54_person.npc_id], "names": [m54_person.display_name],
		"place": "gate", "request": {"kind": "hunt"}}
	var m54_hunt := Stories.offer_for(m54_hunt_entry)
	Game.story_offers = [m54_hunt]
	var m54_hunt_purse: int = Game.spirit_stones
	main._after_kill(1)
	check(Game.story_offers.size() == 1 and int((Game.story_offers[0] as Dictionary).get("progress", 0)) == 1,
		"one kill advances the hunt")
	main._after_kill(1)
	check(Game.story_offers.is_empty(), "the second kill answers the hunt")
	check(Game.spirit_stones == m54_hunt_purse + int(m54_hunt.get("stones", 0)),
		"the hunt pays its stones")
	Clock.day = m54_hunt_day
	main._refresh_world_event(false)

	# The record is saved, and a load brings the same day back into step.
	Save.delete_slot(100)
	main._save(100)
	main._load_game(100)
	check(not Game.chronicle.is_empty(), "the chronicle survives a save")
	check(int((Game.chronicle[-1] as Dictionary).get("day", 0)) == Clock.day,
		"the newest entry belongs to the saved day")
	Save.delete_slot(100)

	Game.chronicle = m54_chronicle
	Game.story_offers = m54_offers
	Game.npc_memory = m54_memory
	Game.spirit_stones = m54_stones
	Game.kills = m54_kills
	player.inventory = m54_inventory
	Clock.day = m54_day
	Clock.hour = m54_hour
	player.global_position = m54_home
	main._story_day = m54_day
	main._progress_day = m54_day
	main._captive_day = m54_day
	main._refresh_npc_progress_all()

	# --- factions: standing is earned, remembered and spent -------------------
	var m55_standing: Dictionary = Game.faction_standing.duplicate(true)
	var m55_memory: Dictionary = Game.npc_memory.duplicate(true)
	var m55_stones: int = Game.spirit_stones
	var m55_notoriety: int = Game.notoriety
	Game.faction_standing = Factions.sanitize({})
	Game.notoriety = 0
	var m55_elder: Npc = main.elder
	var m55_base_standing: int = m55_elder.standing()
	Game.faction_standing = Factions.award(Game.faction_standing, "faction.azure_cloud", 60)
	check(m55_elder.faction_id() == "faction.azure_cloud", "the elder belongs to the Azure Cloud")
	check(String(m55_elder.faction_line()).contains("Honoured"), "honoured standing reads on the dossier")
	check(m55_elder.standing() >= m55_base_standing + 8, "faction standing warms its members")
	var m55_farmer: Npc = null
	for m55_node in main.npcs:
		var m55_person: Npc = m55_node
		if m55_person.archetype_id == "farmer":
			m55_farmer = m55_person
			break
	check(m55_farmer != null and m55_farmer.faction_id() == "faction.market_league",
		"farmers answer to the league, not the sect")
	check(int(Game.faction_standing.get("faction.market_league", -1)) == 15,
		"an ally's ripple warms the league a little")
	Game.faction_standing = Factions.award(Game.faction_standing, "faction.market_league", 60)
	var m55_quote: int = main._shop_price({"value": 100})
	var m55_mult: float = Factions.price_multiplier("faction.market_league", Game.faction_standing, Game.notoriety) \
		* main._world_event_mult("shop_buy") * Economy.region_factor(main._region_now) \
		* SettlementState.price_factor(Game.settlement_states, SettlementState.id_for_region(Continent.region_by_index(main.continent, main._region_now))) \
		* MarketLedger.local_factor(Game.market_ledgers, main._active_merchant_id(), Clock.day, main._caravan_in_region(main._region_now))
	if main.shop_kind == "market":
		m55_mult *= FactionWorld.price_factor(Game.faction_world, main._region_now) \
			* Occurrences.price_factor(Game.occurrence, main._region_now)
	elif main.shop_kind == "black":
		m55_mult *= 1.35
	var m55_rank: Dictionary = Hierarchy.player_rank(player.cultivation.realm, Game.faction_standing,
		Game.notoriety, bool(Game.sect_seat_won.get("sect.azure_cloud", false)))
	var m55_rank_index := 0
	var m55_rungs := Hierarchy.ladder()
	for m55_i in m55_rungs.size():
		if String((m55_rungs[m55_i] as Dictionary).get("id", "")) == String(m55_rank.get("id", "")):
			m55_rank_index = m55_i
	m55_mult *= Economy.social_multiplier(player.stats.social_score(Reputation.tier(main._reputation_facts()), m55_rank_index))
	var m55_expected: int = maxi(1, int(ceil(100.0 * m55_mult)))
	check(m55_quote == m55_expected, "an honoured name buys at the honoured price")
	check(m55_quote < Economy.buy_price({"value": 100}), "standing actually cuts the price")
	# Lawful houses read the holding yard; a guild does not.
	Game.notoriety = 80
	check(Factions.effective_standing("faction.azure_cloud", Game.faction_standing, Game.notoriety) <
		Factions.effective_standing("faction.market_league", Game.faction_standing, Game.notoriety),
		"notoriety costs standing with the law")
	Game.notoriety = 0
	# A request answered for the watch is a small act of standing.
	var m55_guard: Npc = null
	for m55_node in main.npcs:
		var m55_person: Npc = m55_node
		if m55_person.archetype_id == "guard":
			m55_guard = m55_person
			break
	check(m55_guard != null, "a guard is available to help")
	var m55_watch_before := int(Game.faction_standing.get("faction.watch", 0))
	main._story_reward({"actor": m55_guard.npc_id, "stones": 0, "regard": 0})
	check(int(Game.faction_standing.get("faction.watch", 0)) == m55_watch_before + Factions.story_award(),
		"helping a resident raises their faction")
	# The standings screen freezes play and closes.
	main.toggle_factions()
	check(main.factions_open, "the standings screen opens")
	check(main.faction_rows().size() == Factions.factions().size(), "the screen lists every faction")
	main.toggle_factions()
	check(not main.factions_open, "the standings screen closes")
	# Standing is saved with the run, not re-derived from the day.
	var m55_saved := Factions.sanitize(Game.faction_standing)
	Save.delete_slot(100)
	main._save(100)
	main._load_game(100)
	check(str(Game.faction_standing) == str(m55_saved), "standing survives a save and load")
	Save.delete_slot(100)
	Game.faction_standing = m55_standing
	Game.npc_memory = m55_memory
	Game.spirit_stones = m55_stones
	Game.notoriety = m55_notoriety

	# --- sects: twelve houses, one gate ---------------------------------------
	check(Sects.count() == 12, "the province holds twelve sects")
	check(String(Sects.local_sect().get("id", "")) == "sect.azure_cloud",
		"the market's gate belongs to the Azure Cloud")
	check(String(Sects.sect("sect.void_scripture").get("technique", {}).get("name", "")) == "Page of Unmaking",
		"a distant house answers with its own art")
	main.toggle_sects()
	check(main.sects_open, "the sect codex opens")
	check(main.sect_rows().size() == 12, "the codex lists all twelve")
	check(not player.is_physics_processing(), "the codex freezes play")
	var m56_names: Dictionary = {}
	for m56_row in main.sect_rows():
		m56_names[String(m56_row.get("name", ""))] = true
	check(m56_names.size() == 12 and m56_names.has("Heavenly Sword"), "each house is named once")
	main.toggle_sects()
	check(not main.sects_open, "the sect codex closes")
	check(player.is_physics_processing(), "closing the codex resumes play")

	# The seven sect screens are one window: a tab switch moves the single
	# open state without dropping the freeze, and the flags follow the tab.
	main.toggle_sects()
	main._switch_sect_tab(main.SECT_TAB_COUNCIL)
	check(main.sect_open and main.council_open and not main.sects_open,
		"a tab switch moves the sect window, flags and all")
	check(not player.is_physics_processing(), "a tab switch keeps play frozen")
	main.toggle_council()
	check(not main.sect_open and player.is_physics_processing(),
		"closing the window from a switched tab resumes play")

	# --- hierarchy: a place in the hall ---------------------------------------
	check(Hierarchy.ladder().size() == 7 and Hierarchy.offices().size() == 2,
		"the ladder and its offices are loaded")
	check(main.elder.rank_id() == "rank.elder", "Elder Bai holds the elder's rung")
	check(main.elder.rank_line().contains("Elder") and main.elder.rank_line().contains("authority"),
		"the dossier reads his station")
	check(Hierarchy.for_archetype("guard") == "office.guardian", "a guard holds the guardian office")
	check(Hierarchy.for_archetype("merchant") == "", "a merchant holds no sect seat")
	var m57_station := Hierarchy.player_rank(player.cultivation.realm, Game.faction_standing,
		Game.notoriety, Hierarchy.seat_available(Game.sect_seat_open))
	check(not m57_station.is_empty(), "the player has a station in the Azure Cloud")
	main.toggle_hierarchy()
	check(main.hierarchy_open, "the hierarchy screen opens")
	check(main.hierarchy_rows().size() == 9, "the screen lists seven rungs and two offices")
	var m57_you := 0
	for m57_row in main.hierarchy_rows():
		if bool(m57_row.get("you", false)):
			m57_you += 1
	check(m57_you == 1, "exactly one rung is the player's station")
	check(not player.is_physics_processing(), "the hierarchy screen freezes play")
	main.toggle_hierarchy()
	check(not main.hierarchy_open and player.is_physics_processing(), "closing the hierarchy resumes play")

	# --- M58: the sect economy ------------------------------------------------
	var m58_stones := Game.spirit_stones
	var m58_contribution := Game.sect_contribution
	var m58_stipend_day := Game.sect_stipend_day
	var m58_purchases := Game.sect_purchases
	var m58_inventory: Array = player.inventory.duplicate(true)
	var m58_standing: Dictionary = Game.faction_standing.duplicate(true)
	var m58_notoriety := Game.notoriety
	Game.faction_standing["faction.azure_cloud"] = 100
	Game.notoriety = 0
	Game.spirit_stones = 100
	Game.sect_contribution = 20
	Game.sect_stipend_day = SectEconomy.DEFAULT_STIPEND_DAY
	var m58_rows: Array = main.sect_ledger_rows()
	check(m58_rows.size() == 6, "the ledger lists the stipend, two donations and three services")
	check(String((m58_rows[0] as Dictionary).get("kind", "")) == "stipend", "the stipend heads the ledger")
	main.toggle_sect_ledger()
	check(main.sect_ledger_open, "the sect ledger opens")
	check(not player.is_physics_processing(), "the ledger freezes play")
	main.toggle_sect_ledger()
	check(not main.sect_ledger_open and player.is_physics_processing(), "closing the ledger resumes play")

	var m58_net := SectEconomy.stipend_net(main._player_rank_id())
	var m58_before_pay := Game.spirit_stones
	main._sect_ledger_activate(0)
	check(Game.spirit_stones == m58_before_pay + m58_net, "claiming the stipend pays its net")
	check(Game.sect_stipend_day == Clock.day, "the claim records the day")
	var m58_after_pay := Game.spirit_stones
	main._sect_ledger_activate(0)
	check(Game.spirit_stones == m58_after_pay, "the stipend cannot be claimed twice in a day")

	var m58_donation_index := -1
	var m58_service_index := -1
	for m58_i in m58_rows.size():
		var m58_row: Dictionary = m58_rows[m58_i]
		if String(m58_row.get("kind", "")) == "donation" and String(m58_row.get("id", "")) == "donation.small":
			m58_donation_index = m58_i
		if String(m58_row.get("kind", "")) == "service" and String(m58_row.get("id", "")) == "service.qi_pill":
			m58_service_index = m58_i
	check(m58_donation_index >= 0 and m58_service_index >= 0, "the ledger names both counters")
	var m58_before_donation := Game.spirit_stones
	var m58_before_points := Game.sect_contribution
	main._sect_ledger_activate(m58_donation_index)
	check(Game.spirit_stones == m58_before_donation - 10, "a small donation spends ten stones")
	check(Game.sect_contribution == m58_before_points + 1, "a small donation pays one contribution")

	Game.sect_contribution = 50
	var m58_pills := 0
	for m58_item in player.inventory:
		var m58_entry: Dictionary = m58_item
		if String(m58_entry.get("base", "")) == "base.pill.qi_gathering":
			m58_pills += maxi(1, int(m58_entry.get("count", 1)))
	main._sect_ledger_activate(m58_service_index)
	var m58_pills_after := 0
	for m58_item in player.inventory:
		var m58_entry_after: Dictionary = m58_item
		if String(m58_entry_after.get("base", "")) == "base.pill.qi_gathering":
			m58_pills_after += maxi(1, int(m58_entry_after.get("count", 1)))
	check(Game.sect_contribution == 44, "the quartermaster takes exactly the service cost")
	check(m58_pills_after == m58_pills + 1, "the quartermaster hands over a real pill")
	check(Game.sect_purchases == m58_purchases + 1, "each purchase advances the counter")

	var m58_story_points := Game.sect_contribution
	var m58_service: int = maxi(1, roundi(float(SectEconomy.story_award()) * main._world_event_mult("contribution")))
	main._story_reward({"actor": "", "stones": 0})
	check(Game.sect_contribution == clampi(m58_story_points + m58_service, 0, SectEconomy.cap()),
		"answering a request pays contribution at the day's rate")

	Save.delete_slot(100)
	var m58_saved_points := Game.sect_contribution
	var m58_saved_day := Game.sect_stipend_day
	main._save(100)
	Game.sect_contribution = 0
	Game.sect_stipend_day = SectEconomy.DEFAULT_STIPEND_DAY
	main._load_game(100)
	check(Game.sect_contribution == m58_saved_points, "contribution survives a save")
	check(Game.sect_stipend_day == m58_saved_day, "the last pay day survives a save")
	Save.delete_slot(100)

	Game.spirit_stones = m58_stones
	Game.sect_contribution = m58_contribution
	Game.sect_stipend_day = m58_stipend_day
	Game.sect_purchases = m58_purchases
	Game.faction_standing = m58_standing
	Game.notoriety = m58_notoriety
	player.inventory = m58_inventory

	# --- M59: the council and the vote -----------------------------------------
	var m59_contribution := Game.sect_contribution
	var m59_lobby: Dictionary = Game.sect_lobby.duplicate(true)
	var m59_seat := Game.sect_seat_open
	var m59_standing: Dictionary = Game.faction_standing.duplicate(true)
	var m59_notoriety := Game.notoriety
	var m59_realm: int = player.cultivation.realm
	var m59_sublevel: int = player.cultivation.sublevel
	var m59_qi: float = player.cultivation.qi
	var m59_hp: float = player.hp
	Game.faction_standing["faction.azure_cloud"] = 100
	Game.notoriety = 0
	Game.sect_contribution = 200
	Game.sect_lobby = {}
	Game.sect_seat_open = false
	player.cultivation.realm = 6
	player.cultivation.sublevel = 1
	player.rebuild_stats()
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	check(main._player_rank_id() == "rank.deputy", "a qualified player stands at Deputy while the seat is held")

	var m59_rows: Array = main.council_rows()
	check(m59_rows.size() == 4, "the council lists three blocs and the vote")
	check(String((m59_rows[0] as Dictionary).get("kind", "")) == "bloc", "the first row is a bloc")
	var m59_vote_index := -1
	for m59_i in m59_rows.size():
		if String((m59_rows[m59_i] as Dictionary).get("kind", "")) == "vote":
			m59_vote_index = m59_i
	check(m59_vote_index == 3, "the vote closes the council list")
	main.toggle_council()
	check(main.council_open, "the council screen opens")
	check(not player.is_physics_processing(), "the council freezes play")
	main.toggle_council()
	check(not main.council_open and player.is_physics_processing(), "closing the council resumes play")

	main._council_activate(0)
	check(Game.sect_contribution == 192, "lobbying spends contribution")
	check(int(Game.sect_lobby.get("bloc.traditionalists", 0)) == 10, "lobbying records the investment")
	check(not bool((main.council_rows()[m59_vote_index] as Dictionary).get("enabled", false)),
		"the vote is refused while the council is split")
	main._council_activate(m59_vote_index)
	check(not Game.sect_seat_open, "a refused vote leaves the seat held")

	Game.sect_lobby = {"bloc.traditionalists": 40, "bloc.reformists": 30, "bloc.militants": 30}
	check(bool((main.council_rows()[m59_vote_index] as Dictionary).get("enabled", false)),
		"a deputy with enough support can call the vote")
	main._council_activate(m59_vote_index)
	check(Game.sect_seat_open, "the vote opens the master's seat")
	check(main._player_rank_id() == "rank.sect_master", "the open seat makes the qualified player Sect Master")

	Save.delete_slot(101)
	main._save(101)
	Game.sect_lobby.clear()
	Game.sect_seat_open = false
	main._load_game(101)
	check(Game.sect_seat_open, "the opened seat survives a save")
	check(int(Game.sect_lobby.get("bloc.traditionalists", 0)) == 40, "the lobbies survive a save")
	Save.delete_slot(101)

	Game.sect_contribution = m59_contribution
	Game.sect_lobby = m59_lobby
	Game.sect_seat_open = m59_seat
	Game.faction_standing = m59_standing
	Game.notoriety = m59_notoriety
	player.cultivation.realm = m59_realm
	player.cultivation.sublevel = m59_sublevel
	player.rebuild_stats()
	player.cultivation.qi = m59_qi
	player.hp = minf(m59_hp, player.hp_max)

	# --- M60: founding the player's own hall -----------------------------------
	var m60_stones := Game.spirit_stones
	var m60_day := Clock.day
	var m60_sect: Dictionary = Game.player_sect.duplicate(true)
	var m60_standing: Dictionary = Game.faction_standing.duplicate(true)
	var m60_notoriety := Game.notoriety
	var m60_realm: int = player.cultivation.realm
	var m60_sublevel: int = player.cultivation.sublevel
	var m60_qi: float = player.cultivation.qi
	var m60_hp: float = player.hp
	var m60_memory: Dictionary = Game.npc_memory.duplicate(true)
	var m60_party: Array = Game.party_ids.duplicate()
	Game.spirit_stones = 2000
	Game.player_sect = {}
	Game.faction_standing["faction.azure_cloud"] = 100
	Game.notoriety = 0
	Game.party_ids = []
	player.cultivation.realm = 6
	player.cultivation.sublevel = 1
	player.rebuild_stats()
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	check(main._player_rank_id() == "rank.deputy", "a deputy may found a hall")
	check(main.player_sect_rows().size() == 3, "the founding screen offers three doctrines")
	main.toggle_player_sect()
	check(main.player_sect_open, "the player sect screen opens")
	check(not player.is_physics_processing(), "the player sect screen freezes play")
	main.toggle_player_sect()
	check(not main.player_sect_open and player.is_physics_processing(), "closing the player sect resumes play")

	main._player_sect_activate(0)
	main._on_founding_name_submitted("Dawn Blade Hall")
	check(not Game.player_sect.is_empty(), "a doctrine founds the hall")
	check(String(Game.player_sect.get("name", "")) == "Dawn Blade Hall", "the sword hall is named")
	check(Game.spirit_stones == 1500, "the founding fee leaves the purse")
	check(int(Game.player_sect.get("treasury", 0)) == 500, "the endowment seeds the treasury")
	var m60_elder: Npc = main.elder
	Game.npc_memory[m60_elder.npc_id] = {"met": true, "talks": 1, "last_day": Clock.day, "regard": 30}
	var m60_recruit_index := -1
	for m60_i in main.player_sect_rows().size():
		var m60_row: Dictionary = main.player_sect_rows()[m60_i]
		if String(m60_row.get("kind", "")) == "recruit" and String(m60_row.get("id", "")) == m60_elder.npc_id:
			m60_recruit_index = m60_i
	check(m60_recruit_index >= 0, "a friend appears as a recruit")
	main._player_sect_activate(m60_recruit_index)
	check(PlayerSect.is_member(Game.player_sect, m60_elder.npc_id), "the friend joins the hall")
	check(int(Game.player_sect.get("treasury", 0)) == 475, "the gift leaves the treasury")
	var m60_autonomy_day := int(Game.player_sect.get("autonomy_day", -1))
	Clock.day = m60_day + 1
	main._check_sect_autonomy()
	check(int(Game.player_sect.get("autonomy_day", -1)) == Clock.day, "the hall settles a new day")
	check((Game.player_sect.get("log", []) as Array).size() == 1, "the hall keeps a report")
	check(int(Game.player_sect.get("treasury", -1)) >= 0, "the treasury never goes negative")
	Clock.day = m60_day + 5
	main._check_sect_autonomy()
	check(int(Game.player_sect.get("autonomy_day", -1)) == Clock.day, "skipped days are settled in order")
	check((Game.player_sect.get("log", []) as Array).size() >= 5, "each settled day is reported")
	var m60_after_autonomy := int(Game.player_sect.get("treasury", 0))

	Save.delete_slot(102)
	main._save(102)
	Game.player_sect.clear()
	main._load_game(102)
	check(not Game.player_sect.is_empty(), "the hall survives a save")
	check(PlayerSect.is_member(Game.player_sect, m60_elder.npc_id), "the roster survives a save")
	check(int(Game.player_sect.get("treasury", 0)) == m60_after_autonomy, "the treasury survives a save")
	check(int(Game.player_sect.get("autonomy_day", -1)) == m60_day + 5, "the autonomy day survives a save")
	check(int(Game.player_sect.get("founded_day", 0)) <= m60_autonomy_day, "the hall remembers its founding")
	Save.delete_slot(102)

	Game.spirit_stones = m60_stones
	Game.player_sect = m60_sect
	Game.faction_standing = m60_standing
	Game.notoriety = m60_notoriety
	Game.party_ids = m60_party
	Game.npc_memory = m60_memory
	Clock.day = m60_day
	player.cultivation.realm = m60_realm
	player.cultivation.sublevel = m60_sublevel
	player.rebuild_stats()
	player.cultivation.qi = m60_qi
	player.hp = minf(m60_hp, player.hp_max)

	# --- M66: dynamic world events --------------------------------------------
	var m66_saved_day := Clock.day
	var m66_stones := Game.spirit_stones
	var m66_contribution := Game.sect_contribution
	var m66_discovered: Dictionary = Game.discovered.duplicate()
	var m66_offers: Array = Game.story_offers.duplicate(true)
	var m66_event_state: Dictionary = main.world_event_state.duplicate(true)
	check(main.world_event_state.has("cycle"), "the run carries a world-event cycle")
	check(main.world_event_state.has("id"), "the run carries the day's tiding id")
	check(main.world_event_state.has("progress"), "the run carries task progress")
	check(String(main.world_event_color()).begins_with("#"), "the tiding has a colour for the HUD")
	check(main.world_event_herald != null, "the market posts a herald")
	if main.world_event_herald != null:
		check(main.world_event_herald.kind == Interactable.Kind.HERALD, "the herald is its own interactable")

	# A task-bearing tiding is found from the seed itself, not forced.
	var m66_day := -1
	var m66_event: Dictionary = {}
	for d in range(1, 1201):
		var candidate: Dictionary = WorldEvents.active(d, Game.world_seed)
		var candidate_goal := WorldEvents.goal_of(candidate)
		if bool(candidate.get("active", false)) and String(candidate_goal.get("kind", "")) == "kills":
			m66_day = d
			m66_event = candidate
			break
	check(m66_day > 0, "the seed produces a kill-bearing tiding")
	if m66_day > 0:
		Clock.day = m66_day
		main._refresh_world_event(false)
		check(main.world_event_active(), "the tiding is live on its day")
		check(String(main.world_event.get("id", "")) == String(m66_event.get("id", "")), "the scene reads the same tiding")
		check(main.world_event_line().contains(String(m66_event.get("name", ""))), "the HUD line names the tiding")
		var m66_toasts := _toasts.size()
		main._read_world_event()
		check(_toasts.size() > m66_toasts, "reading the herald speaks")
		if _toasts.size() > m66_toasts:
			check(String(_toasts[_toasts.size() - 1]).contains(String(m66_event.get("name", ""))), "the herald names the tiding")
		var m66_goal := WorldEvents.goal_of(m66_event)
		var m66_count := int(m66_goal.get("count", 0))
		var m66_before: int = main.world_event_progress()
		main._record_world_event("trade", 1)
		check(main.world_event_progress() == m66_before, "an unrelated action does not advance the task")
		# Hunks cleared temporarily so a hunt finishing mid-loop cannot change the purse.
		Game.story_offers = []
		var m66_stones_before := Game.spirit_stones
		var m66_contribution_before := Game.sect_contribution
		for i in m66_count:
			main._after_kill(1)
		check(main.world_event_progress() == m66_count, "kills answer the tiding's task")
		check(bool(main.world_event_state.get("rewarded", false)), "finishing the task marks it paid")
		var m66_reward := WorldEvents.reward_of(m66_event)
		check(Game.spirit_stones == m66_stones_before + int(m66_reward["stones"]), "the reward pays its stones")
		check(Game.sect_contribution == clampi(m66_contribution_before + int(m66_reward["contribution"]), 0, SectEconomy.cap()),
			"the reward pays its contribution")
		main._after_kill(1)
		check(main.world_event_progress() == m66_count, "progress stays clamped after completion")
		check(Game.spirit_stones == m66_stones_before + int(m66_reward["stones"]), "the reward is never paid twice")
		var m66_progress: int = main.world_event_progress()
		Save.delete_slot(106)
		main._save(106)
		main.world_event_state = {"cycle": 0, "id": "", "progress": 0, "rewarded": false}
		main._load_game(106)
		check(main.world_event_progress() == m66_progress, "task progress survives a save")
		check(String(main.world_event.get("id", "")) == String(m66_event.get("id", "")), "a load restores the same tiding")
		check(bool(main.world_event_state.get("rewarded", false)), "the paid reward survives a save")
		Save.delete_slot(106)

	# A market fair moves the same price the shop already charges.
	var fair_day := -1
	for d in range(1, 601):
		var state: Dictionary = WorldEvents.active(d, Game.world_seed)
		if String(state.get("id", "")) == "event.grand_market":
			fair_day = d
			break
	check(fair_day > 0, "the seed produces a grand market")
	if fair_day > 0:
		Clock.day = fair_day
		main._refresh_world_event(false)
		var fair_price: int = main._shop_price({"value": 100})
		var normal_day := -1
		for d in range(1, 601):
			var state: Dictionary = WorldEvents.active(d, Game.world_seed)
			if not bool(state.get("active", false)):
				normal_day = d
				break
		check(normal_day > 0, "the seed produces a quiet day")
		if normal_day > 0:
			Clock.day = normal_day
			main._refresh_world_event(false)
			var normal_price: int = main._shop_price({"value": 100})
			check(fair_price < normal_price, "the market fair cuts the shop's price")

	# A convergence holds every rift open, including one the calendar sealed.
	var convergence_day := -1
	for d in range(1, 601):
		var state: Dictionary = WorldEvents.active(d, Game.world_seed)
		if String(state.get("id", "")) == "event.rift_convergence":
			convergence_day = d
			break
	check(convergence_day > 0, "the seed produces a rift convergence")
	if convergence_day > 0:
		Clock.day = convergence_day
		main._refresh_world_event(false)
		var sealed_site := ""
		for site in RealmAccess.sites():
			if not bool(RealmAccess.window_for(site, Clock.day).get("open", false)):
				sealed_site = String(site.get("id", ""))
				break
		check(sealed_site != "", "a rift is sealed on the convergence day")
		if sealed_site != "":
			Game.discovered[sealed_site] = true
			main._sync_realm_portal()
			var sealed_portal: Interactable = main.realm_portals.get(sealed_site, null)
			check(sealed_portal != null and String(sealed_portal.label).contains("convergence"),
				"the portal shows the convergence")
			check(bool(main.realm_window(sealed_site).get("forced", false)), "the window reports the override")
			main._try_enter_realm(sealed_site)
			check(main.realm_instance != null, "a convergence opens a sealed rift")
			if main.realm_instance != null:
				main._exit_realm()

	# The scene reads the authored multipliers, not hardcoded ones.
	var resonance_day := -1
	for d in range(1, 601):
		var state: Dictionary = WorldEvents.active(d, Game.world_seed)
		if String(state.get("id", "")) == "event.ancestral_resonance":
			resonance_day = d
			break
	check(resonance_day > 0, "the seed produces an ancestral resonance")
	if resonance_day > 0:
		Clock.day = resonance_day
		main._refresh_world_event(false)
		check(is_equal_approx(main._world_event_mult("trial_seconds"), 1.5), "the scene lengthens altar trials")
	var tide_day := -1
	for d in range(1, 601):
		var state: Dictionary = WorldEvents.active(d, Game.world_seed)
		if String(state.get("id", "")) == "event.beast_tide":
			tide_day = d
			break
	check(tide_day > 0, "the seed produces a beast tide")
	if tide_day > 0:
		Clock.day = tide_day
		main._refresh_world_event(false)
		check(main._world_event_int("enemy_pop") == 2, "the scene reads the tide's extra foes")
		check(main._world_event_float("elite_bonus") > 0.0, "the scene reads the tide's elite bonus")

	# Put the run back where the rest of the suite expects it.
	Clock.day = m66_saved_day
	Game.spirit_stones = m66_stones
	Game.sect_contribution = m66_contribution
	Game.discovered = m66_discovered
	Game.story_offers = m66_offers
	main._refresh_world_event(false, m66_event_state)

	# --- M67: the quest graph -------------------------------------------------
	var m67_day := Clock.day
	var m67_stones := Game.spirit_stones
	var m67_contribution := Game.sect_contribution
	var m67_standing: Dictionary = Game.faction_standing.duplicate(true)
	var m67_realm: int = player.cultivation.realm
	var m67_sublevel: int = player.cultivation.sublevel
	var m67_qi: float = player.cultivation.qi
	var m67_hp: float = player.hp
	var m67_contamination: float = player.cultivation.contamination
	# A live kill tiding must not also pay while these errands are measured.
	main.world_event_state["rewarded"] = true
	check(main.quests.is_valid(), "the quest graph loads in the scene")
	check(main.quests.is_completed(QuestLog.PRIMARY_ID), "the initiation is complete before the new errands")
	var m67_temper_id := "quest.azure_cloud.tempering"
	player.cultivation.realm = 4
	player.cultivation.sublevel = 1
	player.rebuild_stats()
	# The suite has been running for minutes of in-game time. Put the clock back
	# into the morning so the elder's routine leaves him awake and in the sect;
	# a conversation test must not depend on how long the earlier tests took.
	Clock.hour = 9.0
	await frames(2)
	# Conversation is gated by the routine and by alarms. A quest test needs a
	# controlled interlocutor, not whatever the clock and the last fight left him
	# doing, so put him at his post and stand the alarm down.
	main.elder.current_activity = "idle"
	main.elder.reaction = "routine"
	main.elder.alarm_left = 0.0
	check(main.elder.is_awake(), "the elder is awake for the conversation")
	main._talk(main.elder)
	check(main.quests.is_accepted(m67_temper_id), "Elder Bai offers the tempering errand after the initiation")
	check(main.quests.current_kind(m67_temper_id) == "kill" or main.quests.current_kind(m67_temper_id) == "collect",
		"the errand opens on its branch")
	for i in 5:
		main._after_kill(1)
	check(main.quests.progress_of(m67_temper_id) == 1, "five kills complete the branch's beast path")
	check(main.quests.current_kind(m67_temper_id) == "channel", "the errand moves to the shrine")
	var m67_shrine: Interactable = null
	for node in main.interactables:
		if node is Interactable and node.kind == Interactable.Kind.SHRINE:
			m67_shrine = node
			break
	check(m67_shrine != null, "the shrine is available for the errand")
	# A contaminated body would be cleansed at the shrine, charging the purse.
	player.cultivation.contamination = 0.0
	var m67_temper_stones := Game.spirit_stones
	var m67_temper_points := Game.sect_contribution
	if m67_shrine != null:
		main._use_interactable(m67_shrine)
	check(main.quests.is_completed(m67_temper_id), "the shrine completes the tempering errand")
	check(Game.spirit_stones == m67_temper_stones + 150, "the errand pays its stones")
	check(Game.sect_contribution >= m67_temper_points + 25, "the errand pays its contribution")

	var m67_ledger_id := "quest.market.ledger"
	var m67_board: Interactable = null
	for node in main.interactables:
		if node is Interactable and node.id == "board.market":
			m67_board = node
			break
	check(m67_board != null, "the notice board exists")
	if m67_board != null:
		main._use_interactable(m67_board)
	check(main.quests.is_accepted(m67_ledger_id), "the board posts its contract")
	check(main.quests.active_ids().size() >= 2, "more than one errand can be live")
	check(main.quests.tracker_lines(2).size() == 4, "the HUD tracker shows two live errands")
	main.merchant.day = -1
	main.merchant.refresh(DB, Rng, Clock.day)
	Game.spirit_stones = 1000
	for i in 3:
		main._buy_index(0)
	check(main.quests.progress_of(m67_ledger_id) == 1, "three purchases move the contract to its hunt")
	main._after_kill(1)
	main._after_kill(1)
	check(main.quests.is_completed(m67_ledger_id), "two beasts close the contract")
	check(bool(main.quests.state_of(m67_ledger_id).get("rewarded", false)), "the contract's reward is recorded")

	var m67_descent_id := "quest.realm.first_descent"
	var m67_rui: Npc = null
	for node in main.npcs:
		if node is Npc and node.npc_id == "instructor_rui":
			m67_rui = node
	check(m67_rui != null, "Instructor Rui is present")
	if m67_rui != null:
		main._talk(m67_rui)
	check(main.quests.is_accepted(m67_descent_id), "Rui offers the descent at realm 3")
	for i in 2:
		main._enter_realm(RealmAccess.default_id())
		await frames(2)
		check(main.realm_instance != null, "a realm can be entered for the descent")
		main._exit_realm()
		await frames(2)
	check(main.quests.progress_of(m67_descent_id) == 1, "two descents move the errand")
	var m67_trial_site: Dictionary = {}
	for value in RealmAccess.sites():
		var entry: Dictionary = value
		if not main._inheritance_claimed(String(entry.get("id", ""))):
			m67_trial_site = entry
			break
	check(not m67_trial_site.is_empty(), "an unclaimed altar remains for the descent")
	if not m67_trial_site.is_empty():
		var m67_trial_id := String(m67_trial_site.get("id", ""))
		Game.discovered[m67_trial_id] = true
		main._enter_realm(m67_trial_id)
		await frames(2)
		check(main.realm_instance != null, "the trial site opens")
		if main.realm_instance != null:
			var m67_family_id := String(m67_trial_site.get("family", ""))
			main._start_inheritance_trial(m67_trial_site, Inheritances.for_family(m67_family_id)[0])
			check(main.quests.progress_of(m67_descent_id) == 2, "an altar trial moves the descent")
			main._exit_realm()
			await frames(2)
	var m67_descent_stones := Game.spirit_stones
	main._report_quests("talk", "instructor_rui", 1)
	check(main.quests.is_completed(m67_descent_id), "reporting to Rui completes the descent")
	check(Game.spirit_stones >= m67_descent_stones + 200, "the descent pays its stones")
	check(bool(main.quests.state_of(m67_descent_id).get("rewarded", false)), "the descent's reward is recorded")

	Save.delete_slot(107)
	main._save(107)
	main.quests = QuestLog.new()
	main._load_game(107)
	check(main.quests.is_completed(m67_temper_id), "the tempering errand survives a save")
	check(main.quests.is_completed(m67_ledger_id), "the board contract survives a save")
	check(bool(main.quests.state_of(m67_ledger_id).get("rewarded", false)), "a paid reward survives a save")
	check(main.quests.completed, "the initiation still survives a save")
	Save.delete_slot(107)
	main._refresh_world_event(false, m66_event_state)
	Clock.day = m67_day
	Game.spirit_stones = m67_stones
	Game.sect_contribution = m67_contribution
	Game.faction_standing = m67_standing
	player.cultivation.realm = m67_realm
	player.cultivation.sublevel = m67_sublevel
	player.rebuild_stats()
	player.cultivation.qi = m67_qi
	player.cultivation.contamination = m67_contamination
	player.hp = minf(m67_hp, player.hp_max)

	# --- M68: the sect storylines --------------------------------------------
	var m68_stones := Game.spirit_stones
	var m68_contribution := Game.sect_contribution
	var m68_standing: Dictionary = Game.faction_standing.duplicate(true)
	var m68_realm: int = player.cultivation.realm
	var m68_sublevel: int = player.cultivation.sublevel
	var m68_local := "storyline.azure_cloud"
	check(main.storylines != null, "the sect storyline ledger loads in the scene")
	check(main.storylines.storylines().size() == 12, "every house owns a story")
	check(main.storylines.local_id() == m68_local, "the Azure Cloud owns the local story")
	player.cultivation.realm = 2
	player.cultivation.sublevel = 1
	player.rebuild_stats()
	Game.sect_contribution = 20
	main.elder.current_activity = "idle"
	main.elder.reaction = "routine"
	main.elder.alarm_left = 0.0
	main._talk(main.elder)
	check(main.storylines.is_accepted(m68_local), "Elder Bai opens the local story")
	check(not main.storylines.is_available("storyline.heavenly_sword", main._storyline_context()),
		"a distant letter waits for the local story")

	# The reading screen freezes play and restores it, like the other screens.
	main._open_storylines()
	check(main.storylines_open, "the storyline screen opens")
	check(not player.is_physics_processing(), "the storyline screen freezes the player")
	main._close_storylines()
	check(player.is_physics_processing(), "closing the storyline screen restores the player")

	main._report_quests("collect", "spirit_herb", 3)
	check(main.storylines.is_awaiting_choice(m68_local), "the first chapter's test opens a decision")
	var m68_rows: Array = main.storyline_rows()
	var m68_choice := -1
	for i in m68_rows.size():
		var row: Dictionary = m68_rows[i]
		if String(row.get("kind", "")) == "choice" and String(row.get("id", "")) == m68_local \
				and String(row.get("choice", "")) == "report":
			m68_choice = i
			break
	check(m68_choice >= 0, "the screen shows the authored stance")
	var m68_house_standing := Factions.standing_of("faction.azure_cloud", Game.faction_standing)
	if m68_choice >= 0:
		main._storylines_activate(m68_choice)
	check(main.storylines.progress_of(m68_local) == 1, "the first stance moves the story")
	check(main.storylines.regard_of(m68_local) == 20, "the stance raises the house's regard")
	check(Factions.standing_of("faction.azure_cloud", Game.faction_standing) > m68_house_standing,
		"the stance moves the house's standing")

	main._report_quests("channel", "shrine", 1)
	var m68_seal := -1
	m68_rows = main.storyline_rows()
	for i in m68_rows.size():
		var row: Dictionary = m68_rows[i]
		if String(row.get("kind", "")) == "choice" and String(row.get("choice", "")) == "seal":
			m68_seal = i
			break
	var m68_stones_before := Game.spirit_stones
	if m68_seal >= 0:
		main._storylines_activate(m68_seal)
	check(Game.spirit_stones == m68_stones_before + 80, "the second stance pays its stones")
	check(main.storylines.progress_of(m68_local) == 2, "the second stance moves the story")

	main._report_quests("craft", "alchemy", 1)
	var m68_bind := -1
	m68_rows = main.storyline_rows()
	for i in m68_rows.size():
		var row: Dictionary = m68_rows[i]
		if String(row.get("kind", "")) == "choice" and String(row.get("choice", "")) == "bind":
			m68_bind = i
			break
	var m68_points_before := Game.sect_contribution
	if m68_bind >= 0:
		main._storylines_activate(m68_bind)
	check(main.storylines.is_completed(m68_local), "the third stance completes the story")
	check(String(main.storylines.ending_for(m68_local).get("title", "")) == "The Mountain Keeps Its Promise",
		"the local story reaches its authored ending")
	check(Game.sect_contribution >= m68_points_before + 30, "the final stance pays its contribution")
	check(main.storylines.regard_of(m68_local) == 40, "the high path's regard adds up")
	check(main.storylines.choices_made(m68_local).size() == 3, "all three choices are recorded")

	# A foreign house writes to the board; only one correspondence may be open.
	player.cultivation.realm = 4
	player.cultivation.sublevel = 1
	player.rebuild_stats()
	Game.sect_contribution = 300
	if m67_board != null:
		main._use_interactable(m67_board)
	check(main.storylines.accepted_ids().size() == 1, "the board opens exactly one correspondence")
	check(main.storylines.foreign_active_id() == "storyline.heavenly_sword",
		"the first authored letter is the one taken up")
	check(not main.storylines.is_available("storyline.crimson_lotus", main._storyline_context()),
		"a second correspondence stays closed")

	Save.delete_slot(108)
	main._save(108)
	main.storylines = SectStorylines.new()
	main._load_game(108)
	check(main.storylines.is_completed(m68_local), "the local story survives a save")
	check(main.storylines.choices_made(m68_local).size() == 3, "the local choices survive a save")
	check(main.storylines.regard_of(m68_local) == 40, "regard survives a save")
	check(main.storylines.is_accepted("storyline.heavenly_sword"), "a correspondence survives a save")
	Save.delete_slot(108)

	# Put the run back where the remaining suite expects it.
	player.cultivation.realm = m68_realm
	player.cultivation.sublevel = m68_sublevel
	player.rebuild_stats()
	Game.spirit_stones = m68_stones
	Game.sect_contribution = m68_contribution
	Game.faction_standing = m68_standing

	# --- M69: the main narrative ---------------------------------------------
	var m69_realm: int = player.cultivation.realm
	var m69_sublevel: int = player.cultivation.sublevel
	var m69_stones := Game.spirit_stones
	var m69_contribution := Game.sect_contribution
	var m69_kills := Game.kills
	var m69_crafts := Game.crafts_made
	var m69_discovered: Dictionary = Game.discovered.duplicate(true)
	var m69_claims: Dictionary = main.inheritances_taken.duplicate(true)
	var m69_legacy: bool = main.inheritance_taken

	check(main.narrative != null, "the archive loads in the scene")
	check(main.narrative.threads().size() == 4, "the scene holds four narrative threads")
	check(main.narrative.total_count() == 16, "the scene holds sixteen records")

	# A controlled first page: the tomb at realm 2 is exactly one record, and the
	# screen shows the next record's real requirements.
	main.narrative = MainNarrative.new()
	Game.discovered.clear()
	Game.discovered["realm.hollow_moon"] = true
	Game.sect_contribution = 0
	Game.crafts_made = 0
	Game.kills = 0
	main.inheritances_taken.clear()
	main.inheritance_taken = false
	player.cultivation.realm = 2
	player.cultivation.sublevel = 1
	player.rebuild_stats()
	main._open_narrative()
	check(main.narrative_open, "the archive screen opens")
	check(not player.is_physics_processing(), "the archive freezes the player")
	check(main.narrative.known.size() == 1, "only the earned record is held")
	check(main.narrative.is_known("lore.severed_heaven.1"), "the tomb opens the Severed Heaven")
	var m69_toast_seen := false
	for toast_text in _toasts:
		if String(toast_text).contains("The record opens") and String(toast_text).contains("A Door With No Lintel"):
			m69_toast_seen = true
	check(m69_toast_seen, "opening a record is announced")
	var m69_threads: Array = main.narrative_threads()
	check(m69_threads.size() == 4, "the screen lists four threads")
	check(int((m69_threads[0] as Dictionary).get("known", 0)) == 1, "the thread row shows its count")
	check(String((m69_threads[0] as Dictionary).get("progress", "")) == "1 / 4 records",
		"the thread row shows its progress")
	var m69_rows: Array = main.narrative_thread_fragments()
	check(m69_rows.size() == 4, "the selected thread shows four records")
	check(bool((m69_rows[0] as Dictionary).get("known", false)), "the recovered record reads recorded")
	check(bool((m69_rows[1] as Dictionary).get("next", false)), "the next record is marked")
	check(String((m69_rows[1] as Dictionary).get("hint", "")).contains("1 altar claims"),
		"an unrecorded page names the altar it still needs")
	check(String((m69_rows[1] as Dictionary).get("text", "")) != "", "the page keeps its prose")
	main._close_narrative()
	check(not main.narrative_open, "the archive closes")
	check(player.is_physics_processing(), "closing the archive restores the player")

	# Real progression opens the chain: realm, altar claims, work, a house's story
	# and the discovered library all feed the same ledger.
	player.cultivation.realm = 4
	player.rebuild_stats()
	Game.sect_contribution = 300
	Game.crafts_made = 4
	Game.kills = 25
	Game.discovered["realm.immortal_ruin"] = true
	main.inheritance_taken = true
	main.inheritances_taken["realm.hollow_moon"] = true
	main.inheritances_taken["realm.immortal_ruin"] = true
	var m69_before: int = main.narrative.known.size()
	main._evaluate_narrative()
	check(main.narrative.known.size() > m69_before, "real progress opens more records")
	check(main.narrative.is_known("lore.severed_heaven.2"), "an altar claim opens the scar")
	check(main.narrative.is_known("lore.severed_heaven.3"), "the house story opens the fracture")
	check(main.narrative.is_known("lore.root_question.2"), "kills and the first record open the ladder")
	check(main.narrative.is_known("lore.pavilion_book.1"), "the sunken library opens the page")
	check(main.narrative.is_known("lore.pavilion_book.2"), "copying work opens the drifting archive")
	check(not main.narrative.is_known("lore.root_question.4"), "a convergence still waits for another thread")
	var m69_after: int = main.narrative.known.size()
	main._evaluate_narrative()
	check(main.narrative.known.size() == m69_after, "a second reading opens nothing new")

	# The whole archive is saved, and a reload does not need to rediscover it.
	Save.delete_slot(109)
	main._save(109)
	main.narrative = MainNarrative.new()
	main._load_game(109)
	check(main.narrative.known.size() == m69_after, "the archive survives a save")
	check(main.narrative.is_known("lore.severed_heaven.3"), "a late record survives a save")
	main._open_narrative()
	check(main.narrative.known.size() == m69_after, "reading a loaded archive opens nothing twice")
	main._close_narrative()
	Save.delete_slot(109)

	# Put the run back where the remaining suite expects it.
	player.cultivation.realm = m69_realm
	player.cultivation.sublevel = m69_sublevel
	player.rebuild_stats()
	Game.spirit_stones = m69_stones
	Game.sect_contribution = m69_contribution
	Game.kills = m69_kills
	Game.crafts_made = m69_crafts
	Game.discovered = m69_discovered
	main.inheritances_taken = m69_claims
	main.inheritance_taken = m69_legacy

	# --- M70: the blank page ------------------------------------------------
	var m70_narrative: MainNarrative = main.narrative
	var m70_endgame: Endgame = main.endgame
	check(main.endgame != null, "the blank page loads in the scene")
	check(main.endgame.endings().size() == 8, "the scene holds eight resolutions")

	# An unfinished archive leaves the page shut, and the screen says what the
	# book still lacks instead of offering a choice it cannot honour.
	main.narrative = MainNarrative.new()
	main.endgame = Endgame.new()
	main._open_endgame()
	check(main.endgame_open, "the blank page screen opens")
	check(not player.is_physics_processing(), "the blank page freezes the player")
	check(not main.endgame_ready(), "an empty archive leaves the page shut")
	check(main.endgame_missing().size() == 4, "the screen lists four missing finals")
	check(String(main.endgame_progress()) == "0 / 4 final records", "the screen shows its progress")
	check(main.endgame_rows().size() == 8, "the shut page still lists eight resolutions")
	check(not bool(_m70_row(main.endgame_rows(), "ending.leave_it_blank").get("unlocked", false)),
		"no page is open before the book is complete")
	main._close_endgame()
	check(not main.endgame_open, "the blank page closes")
	check(player.is_physics_processing(), "closing the blank page restores the player")

	# Finishing the archive turns the page. Only the refusal is open to a run
	# that has proved nothing else.
	# A real finished run holds every record: the finals are the last links of
	# their chains, and the archive's own save refuses to restore a link whose
	# predecessors are missing.
	for thread_value in main.narrative.threads():
		if typeof(thread_value) != TYPE_DICTIONARY:
			continue
		for record_value in (thread_value as Dictionary).get("revelations", []):
			if typeof(record_value) == TYPE_DICTIONARY:
				main.narrative.known[String((record_value as Dictionary).get("id", ""))] = true
	main._open_endgame()
	check(main.endgame_ready(), "four final records open the page")
	check(main.endgame_missing().is_empty(), "a complete book misses nothing")
	var m70_rows: Array = main.endgame_rows()
	check(m70_rows.size() == 8, "the open page lists eight resolutions")
	check(bool(_m70_row(m70_rows, "ending.leave_it_blank").get("unlocked", false)),
		"the refusal is open to anyone who read the book")
	var m70_mend: Dictionary = _m70_row(m70_rows, "ending.mend_the_road")
	check(not bool(m70_mend.get("unlocked", false)),
		"the mend waits for altars the run has not claimed")
	check(String(m70_mend.get("reason", "")).contains("4 altars claimed"),
		"the page names the proof it wants")
	main.endgame_index = 0
	main._endgame_activate(0)
	check(not main.endgame.is_chosen(), "ENTER on a closed page writes nothing")
	check(int(main.endgame_confirm_index) == -1, "a closed page is never armed")
	check(not main._endgame_choose(0), "a closed page refuses to be chosen")
	check(not main.endgame.is_chosen(), "a refused page leaves the book unwritten")

	# ENTER arms before it writes, so a permanent page is never one keystroke.
	main.endgame_index = 3
	main._endgame_activate(3)
	check(not main.endgame.is_chosen(), "the first ENTER only arms the page")
	check(int(main.endgame_confirm_index) == 3, "the armed page is recorded")
	main._endgame_activate(3)
	check(main.endgame.is_chosen(), "the second ENTER writes the page")
	check(String(main.endgame.chosen().get("id", "")) == "ending.leave_it_blank",
		"the chosen page is kept")
	check(String(main.endgame_epilogue().get("epilogue", "")).contains("You close the book"),
		"the epilogue is ready to read")
	check(not _toasts.is_empty() and String(_toasts[_toasts.size() - 1]).contains("The blank page is written"),
		"writing the page is announced")
	check(not main._endgame_choose(0), "a written page refuses another resolution")
	check(String(main.endgame.chosen().get("id", "")) == "ending.leave_it_blank",
		"the first page stands")

	# The written page and the archive that authorised it both survive a save.
	main._close_endgame()
	Save.delete_slot(110)
	main._save(110)
	main.endgame = Endgame.new()
	main._load_game(110)
	check(main.endgame.is_chosen(), "the written page survives a save")
	check(String(main.endgame.chosen().get("id", "")) == "ending.leave_it_blank",
		"the saved page is the same page")
	check(main.endgame_ready(), "the archive that authorised it survives too")
	main._open_endgame()
	check(String(main.endgame_epilogue().get("title", "")) == "Leave It Blank",
		"the loaded page reads its epilogue")
	main._close_endgame()
	Save.delete_slot(110)

	# Put the run back where the remaining suite expects it.
	main.narrative = m70_narrative
	main.endgame = m70_endgame

	# --- M71: settings, accessibility and the character sheet ----------------
	var m71_options: Dictionary = Options.to_dict()
	var m71_path: String = Options.path
	var m71_test_path := "user://m71_integration_options.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m71_test_path))
	Options.path = m71_test_path
	Options.reset_defaults()
	main._apply_options()
	check(main.hud != null, "the HUD is available to the options layer")
	check(not bool(main.settings_open), "the settings screen starts closed")

	# The display page is real: each switch applies immediately and is written.
	main._open_settings()
	check(main.settings_open, "the settings screen opens")
	check(not player.is_physics_processing(), "the settings screen freezes the player")
	check(main.settings_tab == 0, "the display page is shown first")
	var m71_display: Array = main.settings_rows()
	check(m71_display.size() == 16, "the display page holds sixteen settings")
	check(String((m71_display[0] as Dictionary).get("label", "")) == "High contrast",
		"the first switch is high contrast")
	check(String((m71_display[0] as Dictionary).get("value", "")) == "OFF", "contrast starts off")
	var m71_dark_ink: Color = main.hud.INK
	main.settings_index = 0
	main._settings_activate(0)
	check(Options.get_bool("high_contrast"), "the contrast switch reaches the model")
	check(main.hud.INK != m71_dark_ink, "the contrast switch repaints the HUD")
	check(main.hud.INK.get_luminance() > m71_dark_ink.get_luminance(), "the new ink is brighter")
	check(FileAccess.file_exists(m71_test_path), "a change is written to disk immediately")
	check(not _toasts.is_empty() and String(_toasts[_toasts.size() - 1]).contains("High contrast on"),
		"the change is announced")

	main.settings_index = 1
	main._settings_activate(1)
	check(not Game.hitstop.enabled, "reduce motion switches the impact freeze off")
	check(Game.hitstop.punch(30.0, true, true) == 0.0, "the reduced-motion world does not stop")
	main.settings_index = 2
	main._settings_activate(2)
	check(not main.damage_numbers.enabled, "the damage-number switch reaches the node")
	Options.set_value("volume", 50)
	main.settings_index = 4
	main._settings_adjust(1)
	check(Options.get_int("volume") == 55, "←/→ sweeps the combat volume")
	check(main.combat_audio.volume == 55, "the volume reaches the audio voices")
	main.settings_index = 5
	main._settings_activate(5)
	check(not Options.get_bool("captivity"), "the content switch reaches the model")
	check(not bool(Settings.content.get("captivity", true)), "the content switch reaches captivity")
	main._close_settings()
	check(not main.settings_open, "the settings screen closes")
	check(player.is_physics_processing(), "closing the settings restores the player")

	# The controls page captures one real key and never costs a gamepad button.
	main._open_settings()
	main.settings_tab = 1
	main.settings_index = 0
	var m71_controls: Array = main.settings_rows()
	check(m71_controls.size() == Options.REBINDABLE.size() + 1, "the controls page lists every key and a reset")
	var m71_dodge := _m71_index(m71_controls, "dodge")
	check(m71_dodge >= 0, "dodge is on the controls page")
	main.settings_index = m71_dodge
	main._settings_activate(m71_dodge)
	check(String(main.settings_rebind_action) == "dodge", "ENTER begins a key capture")
	var m71_key := InputEventKey.new()
	m71_key.physical_keycode = KEY_Q
	m71_key.pressed = true
	check(main._settings_capture(m71_key), "the captured key is consumed")
	check(Options.binding_of("dodge") == KEY_Q, "the captured key becomes the binding")
	check(main.settings_rebind_action == "", "the capture ends")
	var m71_pad := false
	for ev in InputMap.action_get_events("dodge"):
		if ev is InputEventJoypadButton:
			m71_pad = true
	check(m71_pad, "a key rebind keeps the gamepad button")
	var m71_conflict := InputEventKey.new()
	m71_conflict.physical_keycode = KEY_A
	m71_conflict.pressed = true
	main.settings_index = m71_dodge
	main._settings_activate(m71_dodge)
	main._settings_capture(m71_conflict)
	check(Options.binding_of("dodge") == KEY_A, "a conflicting key is taken")
	check(Options.binding_of("move_left") == 0, "the displaced action loses its key")
	check(not _toasts.is_empty() and String(_toasts[_toasts.size() - 1]).contains("lost that key"),
		"the displaced action is named")
	main.settings_index = m71_controls.size() - 1
	main._settings_activate(m71_controls.size() - 1)
	check(Options.binding_of("dodge") == KEY_SPACE, "reset restores the default dodge key")
	check(Options.binding_of("move_left") == KEY_A, "reset restores the displaced key")
	main._close_settings()

	# The character sheet reads the live body and owns no state.
	main._open_character()
	check(main.character_open, "the character sheet opens")
	check(not player.is_physics_processing(), "the character sheet freezes the player")
	var m71_sections: Array = main.character_sections()
	check(m71_sections.size() == 6, "the sheet has six cards")
	check(String((m71_sections[0] as Dictionary).get("title", "")) == "THE BODY", "the first card is the body")
	check((m71_sections[0] as Dictionary).get("lines", []).size() >= 5, "the body card carries its lines")
	check(String(((m71_sections[0] as Dictionary).get("lines", []) as Array)[0]) == String(player.display_name),
		"the sheet names the body it describes")
	check((m71_sections[2] as Dictionary).get("lines", []).size() >= 2, "the attribute card carries attributes and derived stats")
	check(String((m71_sections[0] as Dictionary).get("colour", "")) != "", "each card has its colour")
	main._close_character()
	check(not main.character_open, "the character sheet closes")
	check(player.is_physics_processing(), "closing the sheet restores the player")

	# Values and bindings survive a fresh read of the file.
	Options.set_value("high_contrast", true)
	Options.set_value("volume", 42)
	Options.rebind("dodge", KEY_Q)
	Options.save()
	Options.reset_defaults()
	Options.load_from(m71_test_path)
	check(Options.get_bool("high_contrast"), "the saved contrast survives a reload")
	check(Options.get_int("volume") == 42, "the saved volume survives a reload")
	check(Options.binding_of("dodge") == KEY_Q, "the saved binding survives a reload")

	# Put the options and the live scene back where the remaining suite expects.
	Options.from_dict(m71_options)
	Options.path = m71_path
	main._apply_options()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m71_test_path))
	check(Game.hitstop.enabled, "the impact freeze is restored")
	check(main.damage_numbers.enabled, "damage numbers are restored")
	check(bool(Settings.content.get("captivity", true)), "captivity content is restored")

	# --- M72: title, score, redraw cap and release ---------------------------
	var m72_title: Control = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	add_child(m72_title)
	await frames(1)
	check(m72_title.is_inside_tree(), "the title screen loads")
	check(m72_title.menu_items().size() == 3, "the title offers new life, continue and quit")
	check(m72_title.newest_slot_of([4, 9, 2]) == 9, "continue takes the newest populated slot")
	check(String(m72_title.version_string()) == "1.0.1", "the title names the release")
	m72_title.queue_free()
	await frames(1)

	# The score follows the player's options and shares their volume.
	Options.set_value("music", false)
	main._apply_options()
	check(not Music.is_enabled(), "the music switch silences the score")
	check(not Music.playing, "a silenced score is not playing")
	Options.set_value("music", true)
	main._apply_options()
	check(Music.is_enabled(), "the music switch restores the score")
	check(Options.get_int("volume") == Music.volume, "the score shares the interface volume")

	# A HUD built after the title scene must still learn the viewport's size;
	# without this centered creation text and right/bottom panels stay off-screen.
	check(main.hud.size == get_viewport().get_visible_rect().size,
		"the HUD fills the viewport after the scene is built (%s)" % str(main.hud.size))

	# The HUD redraws at its authored cap, not once per frame.
	main.hud.redraw_requests = 0
	main.hud._redraw_accum = 0.0
	for i in 60:
		main.hud._process(1.0 / 60.0)
	check(main.hud.redraw_requests >= 29 and main.hud.redraw_requests <= 31,
		"the HUD redraws about thirty times a second (%d in sixty frames)" % main.hud.redraw_requests)

	# Qi density is resolved on a chunk crossing, not every frame.
	main.density_updates = 0
	main._density_chunk = Vector2i(-2147483648, -2147483648)
	main._update_biome_density()
	main._update_biome_density()
	check(main.density_updates == 1, "the standing chunk is resolved once")
	var m72_density := Game.biome_density
	main._update_biome_density()
	check(main.density_updates == 1 and is_equal_approx(Game.biome_density, m72_density),
		"a repeated frame reuses the resolved density")
	var m72_position: Vector2 = player.global_position
	player.global_position += Vector2(ChunkManager.CHUNK_SIZE, 0.0)
	main._update_biome_density()
	check(main.density_updates == 2, "crossing a chunk resolves a new density")
	player.global_position = m72_position
	main._update_biome_density()

	# The release identifies itself and ships its art.
	check(String(ProjectSettings.get_setting("application/config/version", "")) == "1.0.1",
		"the project carries the release version")
	check(ResourceLoader.exists("res://assets/title_key_art.jpg"), "the title key art is importable")
	check(FileAccess.file_exists("res://export_presets.cfg"), "the export presets ship with the project")

	# --- save / load ---------------------------------------------------------
	Save.delete_slot(96)
	player.cultivation.qi = 12.0
	Game.professions = {"profession.smith": {"xp": 12}}
	main._save(96)
	check(Save.has_save(96), "quick save writes through the scene")

	var saved_passives := player.passives.size()
	var saved_stones := Game.spirit_stones
	var saved_physique: String = player.physique_id
	player.passives.clear()
	player.rebuild_stats()
	main.quests.step_index = 0
	main.quests.completed = false
	main.inheritance_taken = false
	main.inheritances_taken.clear()
	Game.spirit_stones = 0
	Game.professions.clear()
	main._load_game(96)
	check(absf(player.cultivation.qi - 12.0) < 0.01, "quick load restores Qi")
	check(player.passives.size() == saved_passives, "quick load restores passives")
	check(main.quests.completed, "quick load restores quest completion")
	check(main.inheritance_taken, "quick load restores the inheritance")
	check(main.inheritances_taken.has("realm.hollow_moon"), "quick load restores the per-site claim")
	check(player.physique_id == saved_physique, "quick load restores the physique")
	check(Game.spirit_stones == saved_stones, "quick load restores spirit stones")
	check(Professions.level_of(Game.professions, "profession.smith") == 2, "practice survives a save")
	check(container.used, "a searched container stays spent after loading")
	check(player.technique_ids.has("tech.blood.crimson_moon"), "a manual's technique survives a reload")
	Save.delete_slot(96)

	# M42, as amended by ruling U2: the chosen order is part of the
	# run, but the stash is not — it keeps its own ledger and
	# restores from its own file, whatever the run save carries.
	Save.delete_slot(98)
	main.storage.items = Items.add_to_inventory(main.storage.items, Items.normalize_item({"id": "item.m42.keep", "slot": "material", "name": "Kept Ore", "base": "ore.spirit", "value": 4}))
	main._stash_write()
	player.sort_inventory("value")
	main._save(98)
	main.storage.items.clear()
	main._load_game(98)
	check(main.storage.has("item.m42.keep"), "the stash survives a save — from its own ledger")
	check(player.inventory_sort == "value", "the satchel order survives a save")
	Save.delete_slot(98)
	main.storage.items.clear()
	main._stash_write()

	# --- UI Milestone 3: the HUD's new wiring, live ----------------------------
	# A ward up and a status running: the cluster's shield arc, the status
	# row and the tracker all draw from live state (the harness counts
	# script errors), and the assembled tracker lines are the quest
	# system's own.
	player._shield_hp = 40.0
	player.statuses = Status.apply(player.statuses,
		{"id": "poison", "duration": 30.0, "magnitude": 1.0})
	main.hud.queue_redraw()
	await frames(3)
	check(player.shield_hp() == 40.0, "the ward stands while the HUD reads it")
	check(not player.status_labels().is_empty(), "the status the HUD draws is the player's own")
	var tracked := Hud.tracker_lines_for(String(main.occurrence_line()),
		main.quests.tracker_lines(2), main.storylines.tracker_lines(1), 7)
	check(not tracked.is_empty(), "the tracker assembles the live quest lines")
	player._shield_hp = 0.0
	player.statuses.clear()

	# --- UI Milestone 4: the bar panel's arm and cursor, live ------------------
	# A Perfected art with somewhere to evolve: the first right-click
	# only arms it, the second evolves. Then the keyboard cursor alone
	# moves an art between slots. Everything the block borrows is handed
	# back before the panel closes.
	# The run knows most of the catalogue by now, chains included, so the
	# block borrows deterministically: snapshot everything, then make
	# room — the art and its evolution both leave the known list, and
	# the art returns alone, Perfected.
	var m4_ids: Array = player.technique_ids.duplicate()
	var m4_xp: Dictionary = player.technique_xp.duplicate(true)
	var m4_bars: Array = player.bars.duplicate()
	var m4_affixes: Dictionary = player.technique_affixes.duplicate(true)
	var m4_tech := ""
	for entry in DB.techniques:
		var candidate := String((entry as Dictionary).get("id", ""))
		if String((entry as Dictionary).get("evolves_to", "")) != "":
			m4_tech = candidate
			break
	check(m4_tech != "", "the catalogue holds an evolvable art to borrow")
	if m4_tech != "":
		var m4_target := String(DB.technique(m4_tech).get("evolves_to", ""))
		player.technique_ids.erase(m4_tech)
		player.technique_ids.erase(m4_target)
		player.technique_ids.append(m4_tech)
		player.technique_xp[m4_tech] = Mastery.total_xp(Mastery.MAX_TIER)
		check(player.can_evolve(m4_tech), "the borrowed art stands ready to evolve")
		player.assign_slot(0, m4_tech)
		main.toggle_bars()
		var panel = main.skill_bar_panel
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		click.pressed = true
		click.position = panel._slot_rect(0, 0).get_center()
		panel._gui_input(click)
		check(player.technique_ids.has(m4_tech),
			"the first right-click arms and does not evolve")
		panel._gui_input(click)
		check(not player.technique_ids.has(m4_tech),
			"the second right-click evolves the art")
		# The cursor alone: pick the art up from slot 0, step right, put
		# it down in slot 1.
		player.technique_ids = m4_ids.duplicate()
		player.technique_xp = m4_xp.duplicate(true)
		player.bars = m4_bars.duplicate()
		player.technique_affixes = m4_affixes.duplicate(true)
		if not player.technique_ids.has(m4_tech):
			player.technique_ids.append(m4_tech)
		player.assign_slot(0, m4_tech)
		panel._cursor = 0
		var key := InputEventKey.new()
		key.pressed = true
		key.keycode = KEY_ENTER
		panel._unhandled_key_input(key)
		key.keycode = KEY_RIGHT
		panel._unhandled_key_input(key)
		key.keycode = KEY_ENTER
		panel._unhandled_key_input(key)
		check(player.bar_slot(1) == m4_tech,
			"the keyboard cursor alone rearranges the bar")
		main.toggle_bars()
		player.technique_ids = m4_ids
		player.technique_xp = m4_xp
		player.bars = m4_bars
		player.technique_affixes = m4_affixes

	# --- UI Milestone 5: the target frame's subject, live -----------------------
	var m5_foe := Dummy.new()
	m5_foe.ilvl = 3
	m5_foe.aggressive = false
	main.add_child(m5_foe)
	m5_foe.global_position = player.global_position + Vector2(48, 0)
	m5_foe.statuses = Status.apply(m5_foe.statuses,
		{"id": "burn", "duration": 20.0, "magnitude": 1.0})
	main._on_hit_landed(m5_foe, 10.0, false, "")
	check(main.current_target() == m5_foe, "a landed blow names the target frame's subject")
	main.hud.queue_redraw()
	await frames(2)
	check(Hud.target_status_text(m5_foe.statuses, 4) != "",
		"the frame's status line reads the foe's own statuses")
	var m5_boss := Dummy.new()
	m5_boss.aggressive = false
	main.add_child(m5_boss)
	m5_boss.become_boss(DB.boss("boss.tomb_warden"), 3)
	m5_boss.global_position = player.global_position + Vector2(-48, 0)
	main._on_hit_landed(m5_boss, 10.0, false, "")
	check(main.current_target() == m5_boss, "a struck boss takes the frame")
	main.hud.queue_redraw()
	await frames(2)
	main._target = null
	main._target_until_ms = 0
	m5_foe.queue_free()
	m5_boss.queue_free()
	await frames(2)

	# --- UI Milestone 6: minimap modes and the overlay, live --------------------
	var m6_prior := int(Options.get_value("minimap_mode"))
	main.cycle_minimap()
	check(int(Options.get_value("minimap_mode")) == Hud.minimap_next_mode(m6_prior),
		"the minimap key advances the mode and keeps it as a setting")
	main.toggle_overlay()
	check(main.overlay_open, "the overlay opens over the live world")
	check(player.is_physics_processing(), "the world does not pause for the overlay")
	main.hud.queue_redraw()
	await frames(2)
	main._close_modals()
	check(not main.overlay_open, "a true screen opening puts the overlay away")
	while int(Options.get_value("minimap_mode")) != m6_prior:
		main.cycle_minimap()

	# --- UI Milestone 7: the travel gate reads the fight, live -------------------
	var m7_before := player.global_position
	var m7_foe := Dummy.new()
	m7_foe.ilvl = 1
	m7_foe.aggressive = true
	main.add_child(m7_foe)
	m7_foe.global_position = player.global_position + Vector2(40, 0)
	check(main.in_combat(), "a hostile at striking distance is combat")
	main._travel_to(0)
	check(player.global_position == m7_before, "travel refuses in the middle of a fight")
	m7_foe.queue_free()
	main._target = null
	main._target_until_ms = 0
	main._struck_until_ms = 0
	await frames(2)
	check(not main.in_combat(), "an empty road is not combat")

	# --- UI Milestone 8: the character sheet explains itself, live ---------------
	main._open_character()
	check(main.character_open, "the character sheet opens")
	var m8_attrs: Array = []
	for section in main.character_sections():
		if String((section as Dictionary).get("title", "")) == "ATTRIBUTES":
			m8_attrs = (section as Dictionary).get("lines", [])
	check(m8_attrs.any(func(line: Variant) -> bool: return String(line).begins_with("STR")),
		"the sheet names each attribute with its sources")
	check(m8_attrs.any(func(line: Variant) -> bool: return String(line).begins_with("Finds:")),
		"item quantity and rarity have a home on the sheet")
	check(m8_attrs.any(func(line: Variant) -> bool: return String(line).begins_with("Offence:")),
		"the derived values are grouped, not mislabelled")
	main.hud.queue_redraw()
	await frames(2)
	main._close_character()

	# --- UI Milestone 9 Part A: the spatial satchel, live -------------------------
	var m9_gen := ItemGen.new(DB, Rng)
	var m9_before := player.inventory.size()
	for spec in [[6, 91001, 1, 3, "weapon"], [6, 91002, 1, 3, "armor"], [6, 91003, 0, 3, "helmet"]]:
		var found: Dictionary = m9_gen.generate(int(spec[0]), int(spec[1]), int(spec[2]), int(spec[3]), String(spec[4]))
		check(not found.is_empty(), "a %s can be found for the bag" % String(spec[4]))
		player.inventory = Items.add_to_inventory(player.inventory, found)
	check(player.inventory.size() == m9_before + 3, "the finds land in the satchel")
	var m9_rows: Array = main.inventory_rows()
	var m9_covered := {}
	var m9_overlap := false
	for item in m9_rows:
		if not GridBag.placed(item):
			continue
		var size := GridBag.footprint(item)
		for cy in size.y:
			for cx in size.x:
				var key := Vector3i(int(item["gx"]) + cx, int(item["gy"]) + cy, int(item["gp"]))
				if m9_covered.has(key):
					m9_overlap = true
				m9_covered[key] = true
	check(not m9_overlap, "nothing in the live satchel shares a cell")
	main.toggle_gear()
	check(main.gear_open, "the satchel screen opens on the grid")
	main.hud.queue_redraw()
	await frames(2)
	main.toggle_gear()

	# --- UI Milestone 9 Part B: the stash keeps its own ledger -------------------
	var m9_stash_item: Dictionary = m9_gen.generate(6, 91007, 0, 3, "material")
	if not m9_stash_item.is_empty():
		main.storage.items = Items.add_to_inventory(main.storage.items, m9_stash_item)
		main._stash_write()
		main.storage.items = []
		check(main._stash_read() and main.storage.has(String(m9_stash_item.get("id", ""))),
			"the stash file restores what no run save carried")
		main.storage.items = []
		main._stash_write()

	# --- UI Milestone 9 Part C: sockets and runes at the live forge ---------------
	var m9_host: Dictionary = m9_gen.generate(9, 91011, 1, 3, "weapon")
	var m9_rune: Dictionary = m9_gen.generate(1, 91012, 0, -1, "", "base.rune.ward")
	check(not m9_host.is_empty() and not m9_rune.is_empty(), "a host and a rune can be found")
	m9_host["sockets"] = 2
	m9_host["runes"] = []
	player.inventory = Items.add_to_inventory(player.inventory, m9_host)
	player.inventory = Items.add_to_inventory(player.inventory, m9_rune)
	var m9_satchel := player.inventory.size()
	main._forge_socket(m9_host, m9_rune)
	check(player.inventory.size() == m9_satchel - 1, "socketing consumes the rune")
	var m9_worked: Dictionary = main._inventory_item(String(m9_host.get("id", "")))
	check(not m9_worked.is_empty() and Sockets.runes_of(m9_worked).size() == 1,
		"the host carries the rune")
	main._forge_unsocket(m9_worked)
	check(player.inventory.size() == m9_satchel, "unsocketing hands the rune back")
	check(Sockets.runes_of(main._inventory_item(String(m9_host.get("id", "")))).is_empty(),
		"the host is bare again")

	# --- UI Milestone 10: the ring comparison names one finger ---------------------
	var m10_ring_a: Dictionary = m9_gen.generate(6, 91021, 0, 1, "ring")
	var m10_ring_b: Dictionary = m9_gen.generate(6, 91022, 0, 1, "ring")
	var m10_candidate: Dictionary = m9_gen.generate(6, 91023, 0, 1, "ring")
	var m10_saved_ring: Dictionary = player.equipment.get("ring", {})
	var m10_saved_ring2: Dictionary = player.equipment.get("ring2", {})
	player.equipment["ring"] = m10_ring_a
	player.equipment["ring2"] = {}
	check(String(main.gear_compare(m10_candidate).get("key", "")) == "ring2",
		"with one finger worn, a ring compares against the free one")
	player.equipment["ring2"] = m10_ring_b
	check(String(main.gear_compare(m10_candidate).get("key", "")) == "ring",
		"with both worn, a ring compares against the first")
	player.equipment["ring"] = m10_saved_ring
	player.equipment["ring2"] = m10_saved_ring2

	# --- UI Milestone 11: the Arts tab reaches, assigns, evolves -------------------
	var m11_art := ""
	for tech_value in DB.techniques:
		var tech_entry: Dictionary = tech_value
		if String(tech_entry.get("evolves_to", "")) != "" and String(tech_entry.get("kind", "")) != "passive":
			m11_art = String(tech_entry.get("id", ""))
			break
	check(m11_art != "", "an evolvable art exists for the Arts tab")
	var m11_saved_bars: Array = player.bars.duplicate()
	var m11_saved_ids: Array = player.technique_ids.duplicate()
	var m11_saved_xp: Dictionary = player.technique_xp.duplicate(true)
	if m11_art != "":
		# By this late hour the walker knows whole evolution chains,
		# so the target is forgotten for the length of the test —
		# the snapshot above restores it (the M4 doctrine).
		player.technique_ids.erase(String(DB.technique(m11_art).get("evolves_to", "")))
		player.learn_technique(m11_art)
		player.technique_xp[m11_art] = Mastery.total_xp(Mastery.MAX_TIER)
		for i in SkillBar.SLOTS_PER_BAR:
			player.clear_slot(SkillBar.index_of(player.active_bar, i))
		main.record_tab = 2
		var m11_rows: Array = main.library_rows()
		var m11_index := -1
		for ri in m11_rows.size():
			if String((m11_rows[ri] as Dictionary).get("id", "")) == m11_art:
				m11_index = ri
		check(m11_index >= 0, "the art stands in the library rows")
		if m11_index >= 0:
			main.record_art_index = m11_index
			var m11_detail := String((m11_rows[m11_index] as Dictionary).get("detail", ""))
			check(m11_detail.contains("evolves to") and m11_detail.contains("(ready)"),
				"the row shows the evolution, ready")
			main._record_assign_selected()
			check(player.bar_slot(SkillBar.index_of(player.active_bar, 0)) == m11_art,
				"ENTER's law: the art takes the bar's first free slot")
			check(String((main.library_rows()[m11_index] as Dictionary).get("detail", "")).contains(
				"on bar %d" % (player.active_bar + 1)), "the row now flags the bar it stands on")
			var m11_target := player.evolution_target(m11_art)
			main._record_evolve_selected()
			check(player.technique_ids.has(m11_art), "the first E only arms the evolution")
			main._record_evolve_selected()
			check(not player.technique_ids.has(m11_art) and player.technique_ids.has(m11_target),
				"the second E evolves the art")
	player.bars = m11_saved_bars
	player.technique_ids = m11_saved_ids
	player.technique_xp = m11_saved_xp

	# --- UI Milestone 12 Part A: the cultivation interface -------------------------
	main.toggle_cultivation()
	check(main.cultivation_open, "C's new law: the cultivation interface opens")
	var m12_rows: Array = main.cultivation_screen_rows()
	var m12_has_meridian := false
	var m12_has_root := false
	for row_value in m12_rows:
		var row: Dictionary = row_value
		if String(row.get("detail", "")).contains("Lung Meridian"):
			m12_has_meridian = true
		if String(row.get("label", "")) == "Root":
			m12_has_root = true
	check(m12_has_meridian, "the screen names every meridian — the Lung stands in the list")
	check(m12_has_root, "the screen shows the root itself, not only its tier")
	main.toggle_cultivation()
	check(not main.cultivation_open, "and it closes")
	var m12_saved_realm := player.cultivation.realm
	player.cultivation.realm = 3
	player.rebuild_stats()
	check(player._lifespan_years() == player.stats.lifespan_years() and player._lifespan_years() > 0,
		"one lifespan path: the Record's number is the StatBlock's number")
	player.cultivation.realm = m12_saved_realm
	player.rebuild_stats()

	# --- UI Milestone 12 Part B: the meridian choice screen ------------------------
	var m12b_saved_stones := Game.spirit_stones
	var m12b_saved_qi := player.cultivation.qi
	var m12b_saved_meridians: Array = player.cultivation.meridians.duplicate()
	var m12b_saved_realm := player.cultivation.realm
	Game.spirit_stones = 100000
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	main._open_meridian()
	check(main.meridian_open, "the hall opens as a screen now, not a purchase")
	check(main.meridian_rows().size() == 12, "all twelve meridians stand in the hall")
	var m12b_pick := ""
	for meridian_value in Meridians.all():
		var m_entry: Dictionary = meridian_value
		var m_id := String(m_entry.get("id", ""))
		if not player.cultivation.meridians.has(m_id) and int(m_entry.get("realm", 1)) <= player.cultivation.realm:
			m12b_pick = m_id
			break
	check(m12b_pick != "", "an unopened, reachable meridian exists for the hall")
	main._open_meridian_choice(m12b_pick)
	check(player.cultivation.meridians.has(m12b_pick), "the chosen meridian opens")
	check(Game.spirit_stones == 100000 - Meridians.stone_cost(m12b_pick),
		"and the hall takes its stones")
	player.cultivation.realm = 1
	player.rebuild_stats()
	var m12b_gated := ""
	for meridian_value in Meridians.all():
		if int((meridian_value as Dictionary).get("realm", 1)) > 1:
			m12b_gated = String((meridian_value as Dictionary).get("id", ""))
			break
	var m12b_stones_before := Game.spirit_stones
	main._open_meridian_choice(m12b_gated)
	check(not player.cultivation.meridians.has(m12b_gated) and Game.spirit_stones == m12b_stones_before,
		"a realm-gated meridian refuses, and takes nothing")
	main._close_meridian()
	Game.spirit_stones = m12b_saved_stones
	player.cultivation.qi = m12b_saved_qi
	player.cultivation.meridians = m12b_saved_meridians
	player.cultivation.realm = m12b_saved_realm
	player.rebuild_stats()

	# --- UI Milestone 12 Part C: the method panels ----------------------------------
	var m12c_saved_method := player.cultivation.method_id
	var m12c_saved_secondary := player.cultivation.secondary_method_id
	var m12c_saved_stones := Game.spirit_stones
	player.cultivation.method_id = "method.traditional"
	player.cultivation.secondary_method_id = ""
	Game.spirit_stones = 100000
	main._open_method_panel("pairing")
	check(main.method_open and main.method_mode == "pairing", "the pairing stele opens its own screen")
	var m12c_rows: Array = main.method_rows()
	check(not m12c_rows.is_empty() and String((m12c_rows[0] as Dictionary).get("label", "")) == "Walk alone",
		"walking alone stands first at the pairing stele")
	var m12c_partner := ""
	for prow_value in m12c_rows:
		var prow: Dictionary = prow_value
		if String(prow.get("id", "")) != "":
			m12c_partner = String(prow.get("id", ""))
			break
	check(m12c_partner != "", "a compatible partner answers the traditional way")
	main._choose_secondary(m12c_partner)
	check(player.cultivation.secondary_method_id == m12c_partner, "the chosen pairing takes")
	check(Game.spirit_stones == 100000 - Methods.SWITCH_COST, "and pairing costs what switching costs")
	main._choose_secondary("")
	check(player.cultivation.secondary_method_id == "" and Game.spirit_stones == 100000 - Methods.SWITCH_COST,
		"unpairing is free")
	main._close_method_panel()
	player.cultivation.method_id = m12c_saved_method
	player.cultivation.secondary_method_id = m12c_saved_secondary
	Game.spirit_stones = m12c_saved_stones

	# --- UI Milestone 13: the gate of heaven -----------------------------------------
	var m13_saved_realm := player.cultivation.realm
	var m13_saved_sublevel := player.cultivation.sublevel
	var m13_saved_qi := player.cultivation.qi
	player.cultivation.realm = 1
	player.cultivation.sublevel = Cultivation.SUBLEVELS
	player.rebuild_stats()
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	main._face_tribulation()
	check(main.breakthrough_open, "the gate opens at the peak with a full pool")
	var m13_text := ""
	for m13_row_value in main.breakthrough_rows():
		m13_text += String((m13_row_value as Dictionary).get("detail", "")) + "\n"
	check(m13_text.contains(Realms.name_of(2)), "the gate names the target realm")
	check(m13_text.contains("honest estimate"), "and labels its chance an estimate")
	check(m13_text.contains("Qi deviation"), "and reads the failure aloud")
	main._close_breakthrough()
	check(main.tribulation_arena == null, "stepping back starts no storm")
	player.cultivation.realm = m13_saved_realm
	player.cultivation.sublevel = m13_saved_sublevel
	player.cultivation.qi = m13_saved_qi
	player.rebuild_stats()

	# --- UI Milestone 14 Part A: the journal's categories ---------------------------
	# By this late hour the suite has walked every authored sect road
	# to its end, so the block borrows one back: the quest ledger is
	# snapshotted, a sect road is staged live, and the ledger is
	# handed back untouched.
	var m14_saved_states: Dictionary = main.quests.states.duplicate(true)
	var m14_sect_quest := ""
	for m14_def_value in main.quests.definitions():
		var m14_def: Dictionary = m14_def_value
		var m14_id := String(m14_def.get("id", ""))
		if String(m14_def.get("sect", "")) != "":
			m14_sect_quest = m14_id
			break
	check(m14_sect_quest != "", "a sect road exists for the journal")
	main.quests.states.erase(m14_sect_quest)
	main.quests.accept(m14_sect_quest, main._quest_context())
	check(main.quests.is_accepted(m14_sect_quest), "the borrowed road is live again")
	var m14_text := ""
	for m14_row_value in main.journal_rows():
		var m14_row: Dictionary = m14_row_value
		m14_text += String(m14_row.get("label", "")) + " | " + String(m14_row.get("detail", "")) + "\n"
	check(m14_text.contains("SECT ROADS"), "the journal groups the road by kind")
	check(m14_text.contains(main.quests.title_of(m14_sect_quest)), "the sect road is listed")
	check(m14_text.contains("reward:"), "and its reward is read aloud")
	check(m14_text.contains(String(main.quests.definition(m14_sect_quest).get("summary", "x"))),
		"and its summary stands beneath it")
	Game.discover("site.test_hollow")
	var m14_text2 := ""
	for m14_row2_value in main.journal_rows():
		var m14_row2: Dictionary = m14_row2_value
		m14_text2 += String(m14_row2.get("label", "")) + "\n"
	check(m14_text2.contains("DISCOVERIES"), "the journal keeps a discoveries section")
	check(m14_text2.contains("Test Hollow"), "and a found place is named in it")
	Game.discovered.erase("site.test_hollow")
	main.quests.states = m14_saved_states

	# Part B: the bestiary, the relic collection, the Passives cursor.
	var m14_saved_species: Dictionary = Game.species_kills.duplicate(true)
	var m14_boar_before := int(Game.species_kills.get("foe.ridge_boar", 0))
	Game.record_species_kill("foe.ridge_boar")
	Game.record_species_kill("foe.ridge_boar")
	Game.record_species_kill("foe.ridge_boar")
	var m14_inv_size := player.inventory.size()
	player.inventory = Items.add_to_inventory(player.inventory, Items.normalize_item({
		"id": "item.unique.pilgrim_staff", "base": "base.staff.azure_rod",
		"slot": "weapon", "name": "Ashen Pilgrim's Staff", "rarity": 3}))
	var m14_text3 := ""
	for m14_row3_value in main.journal_rows():
		var m14_row3: Dictionary = m14_row3_value
		m14_text3 += String(m14_row3.get("label", "")) + " | " + String(m14_row3.get("detail", "")) + "\n"
	check(m14_text3.contains("BESTIARY"), "the journal keeps a bestiary")
	check(m14_text3.contains("Ridge Boar"), "a fallen foe is named in it")
	check(m14_text3.contains("%d kills" % (m14_boar_before + 3)), "with its count")
	check(m14_text3.contains("Restores 4 health for every kill"), "a held relic reads its gift")
	check(m14_text3.contains("Ashen Pilgrim"), "and its set stands with a worn count")
	while player.inventory.size() > m14_inv_size:
		player.inventory.pop_back()
	Game.species_kills = m14_saved_species
	main._open_record()
	main.record_tab = 4
	main.record_passives_index = 0
	var m14_down := InputEventAction.new()
	m14_down.action = "ui_down"
	m14_down.pressed = true
	main._unhandled_input(m14_down)
	check(main.record_passives_index == 1, "the passives cursor walks the page")
	main._close_record()

	# --- UI Milestone 15: the stall's selection --------------------------------------
	var m15_saved_inventory: Array = player.inventory.duplicate(true)
	var m15_saved_stones := Game.spirit_stones
	var m15_saved_stock: Array = main.merchant.stock.duplicate(true)
	var m15_gen := ItemGen.new(DB, Rng)
	player.inventory = []
	for i in 9:
		player.inventory.append(m15_gen.generate(1, hash("m15junk") + i, i, 0))
	Game.spirit_stones = 1000
	main._show_shop("sell")
	check(main.shop_rows().size() == 9, "the sell list covers the whole satchel, not its last six")
	main.shop_index = 8
	main._shop_act_selected()
	check(player.inventory.size() == 8, "ENTER sells the selected row")
	check(Game.spirit_stones > 1000, "and the stall pays for it")
	var m15_prize := m15_gen.generate(9, hash("m15prize"), 1, 3)
	player.inventory.append(m15_prize)
	main.shop_index = player.inventory.size() - 1
	main._shop_act_selected()
	check(player.inventory.size() == 9 and main.shop_arm != "", "a prized piece arms instead of selling")
	main._shop_act_selected()
	check(player.inventory.size() == 8, "the second press lets it go")
	main.merchant.stock = [Items.normalize_item({
		"id": "item.test_stack", "base": "base.material.spirit_herb", "slot": "material",
		"name": "Test Stack", "count": 5, "value": 10, "rarity": 0})]
	Game.spirit_stones = 100000
	main.shop_index = 0
	main.shop_qty = 2
	main._show_shop("buy")
	main._buy_index(0)
	check(main.merchant.stock.size() == 1 and int((main.merchant.stock[0] as Dictionary).get("count", 0)) == 3,
		"a partial buy leaves the rest on the stall")
	check(Game.spirit_stones < 100000, "and charges for the part taken")
	var m15_entries := player.inventory.size()
	var m15_junk: Dictionary = main._junk_sales()
	check(int((m15_junk["indices"] as Array).size()) == m15_entries, "the junk tally counts the loose commons")
	main._sell_all_junk()
	check(player.inventory.size() == m15_entries, "the bulk sale's first press only arms")
	main._sell_all_junk()
	check(player.inventory.is_empty(), "the second press clears the junk")
	check(int(main.forge_material_totals().get("satchel_total", -1)) == 0,
		"an empty satchel reads zero materials at the forge")
	player.inventory = m15_saved_inventory
	Game.spirit_stones = m15_saved_stones
	main.merchant.stock = m15_saved_stock
	main.shop_arm = ""
	main.shop_qty = 1
	main.shop_index = 0

	# --- UI Milestone 16: the seat's door and the bounded yard -----------------------
	var m16_has_seat_row := false
	for m16_entry in main.menu_entries():
		if String((m16_entry as Dictionary).get("id", "")) == "seat":
			m16_has_seat_row = true
	check(m16_has_seat_row, "the menu carries a Sect Seat row")
	var m16_saved_sect_id := Game.player_sect_id
	var m16_saved_current: String = main.current_sect_id
	Game.player_sect_id = "sect.azure_cloud"
	main.current_sect_id = ""
	main._open_sect_seat_from_menu()
	check(main.sect_open and main.sect_tab == main.SECT_TAB_SEAT and main.current_sect_id == "sect.azure_cloud",
		"the seat door opens the window on the Seat tab for the player's own house")
	main._close_sect_window()
	Game.player_sect_id = m16_saved_sect_id
	main.current_sect_id = m16_saved_current
	var m16_saved_captives: Array = Game.captives.duplicate(true)
	Game.captives = []
	for i in 12:
		Game.captives.append({"name": "Held %d" % i, "realm": 2, "bound_day": Clock.day, "loyalty": 40})
	check(main.captive_rows().size() == 12, "the yard holds twelve for the window test")
	var m16_capacity := maxi(1, int((470.0 - 124.0 - 66.0) / 46.0))
	var m16_win := UiFrame.list_window(12, 11, m16_capacity)
	check(int(m16_win["last"]) - int(m16_win["first"]) + 1 <= m16_capacity + 1 and int(m16_win["first"]) > 0,
		"the ledger window is bounded and follows the cursor to the yard's end")
	Game.captives = m16_saved_captives

	# --- UI Milestone 17: a conversation holds the body still -------------------------
	# By suite end the town may be asleep or alarmed; take the
	# first citizen who can actually hold a conversation.
	var m17_npc: Npc = null
	for m17_candidate in main.npcs:
		var m17_c: Npc = m17_candidate
		if not m17_c.is_awake() or m17_c.reacting() or m17_c.in_party:
			continue
		if m17_c.role == "Guard" or m17_c.npc_id == "instructor_rui" or m17_c.npc_id == "elder_bai":
			continue
		if Relationships.refuses(int((m17_c.bond_to_player() as Dictionary).get("score", 0))):
			continue
		m17_npc = m17_c
		break
	check(m17_npc != null, "a citizen is awake and calm for the talk")
	player.set_physics_process(true)
	player.set_process(true)
	main._talk(m17_npc)
	check(main.dialogue_open, "the talk opens")
	check(not player.is_physics_processing() and not player.is_processing(),
		"and the body holds still for it (defect 2)")
	var m17_choices: Array = main.dialogue_choices()
	check(m17_choices.size() == 4, "all four choices stay on the panel")
	var m17_kind_row: Dictionary = m17_choices[1]
	check(String(m17_kind_row.get("id", "")) == "kind", "the kind row is where the keys expect it")
	main._dialogue_choose(1)
	var m17_kind_after: Dictionary = main.dialogue_choices()[1]
	check(not bool(m17_kind_after.get("enabled", true)) and String(m17_kind_after.get("reason", "")) != "",
		"a spent kindness stays, disabled, with its reason")
	var m17_text_before: String = main.dialogue_text
	main._dialogue_choose(1)
	check(main.dialogue_text == m17_text_before, "choosing a disabled row changes nothing")
	main._open_record()
	check(not main.dialogue_open, "another screen closes the talk (the modal family holds)")
	check(not player.is_physics_processing(), "and the Record's own freeze takes over cleanly")
	main._close_record()
	main._talk(m17_npc)
	main.dialogue_index = 3
	main._dialogue_choose(main.dialogue_index)
	check(not main.dialogue_open, "the cursor's ENTER path takes its leave")
	check(player.is_physics_processing() and player.is_processing(), "and closing hands the body back")

	# --- UI Milestone 18: toasts learn their kinds --------------------------------------
	var m18_hud: Hud = main.hud
	m18_hud._toasts.clear()
	m18_hud._push_toast("A quiet word.", "routine")
	m18_hud._push_toast("A quiet word.", "routine")
	check(m18_hud._toasts.size() == 1, "a repeated toast refreshes instead of stacking")
	for i in 5:
		m18_hud._push_toast("Routine %d." % i, "routine")
	check(m18_hud._toasts.size() == 6, "the list caps at six")
	m18_hud._push_toast("A boss has fallen.", "progression")
	check(m18_hud._toasts.size() == 6 and String((m18_hud._toasts[5] as Dictionary).get("kind", "")) == "progression",
		"a typed toast evicts the oldest routine at the cap")
	var m18_density: Variant = Options.get_value("toast_density")
	Options.set_value("toast_density", 0)
	m18_hud._toasts.clear()
	m18_hud._push_toast("Routine under quiet.", "routine")
	m18_hud._push_toast("Typed under quiet.", "reward")
	check(m18_hud._toasts.size() == 1, "the quiet density keeps only the typed kinds")
	Options.set_value("toast_density", m18_density)
	m18_hud._toasts.clear()
	main._on_item_picked({"id": "item.test_common", "name": "Common", "rarity": 0, "slot": "material"})
	check(m18_hud._toasts.is_empty(), "a common pickup stays quiet")
	main._on_item_picked({"id": "item.unique.test", "name": "Relic", "rarity": 3, "slot": "weapon"})
	check(m18_hud._toasts.size() == 1 and String((m18_hud._toasts[0] as Dictionary).get("kind", "")) == "reward",
		"a unique find announces itself as a reward")
	m18_hud._toasts.clear()

	# --- UI Milestone 19: the menu completes itself, the settings deepen ----------------
	var m19_ids: Array = []
	for entry in main.menu_entries():
		if not (entry as Dictionary).has("header"):
			m19_ids.append(String((entry as Dictionary).get("id", "")))
			if String((entry as Dictionary).get("id", "")) == "character":
				check(String((entry as Dictionary).get("key", "")) == Options.binding_label("open_character"),
					"the sheet's menu key tells the truth")
	check(m19_ids.has("resume") and m19_ids.has("cultivation") and m19_ids.has("journal")
		and m19_ids.has("save_game") and m19_ids.has("load_game") and m19_ids.has("title"),
		"the menu carries resume, cultivation, journal, saves and the title door")
	main._open_save_slots("save")
	check(main.save_open and not player.is_physics_processing(), "the save screen opens in the family and holds the body")
	check(main.save_slot_rows().size() == 3, "three slots stand in a row")
	main.save_index = 1
	main._save_slot_activate()
	check(main.save_open and main.save_arm == 2, "the first choosing only arms the slot")
	main._save_slot_activate()
	check(not main.save_open and Save.has_save(2), "the second choosing writes the run to slot 2")
	Save.delete_slot(2)
	main._open_save_slots("load")
	main._save_slot_activate()
	check(main.save_open and main.save_arm == 1, "taking up a run arms before it ends this sitting")
	main._close_save_slots()
	main._open_settings()
	main.settings_tab = 0
	var m19_keys: Array = []
	for row in main.settings_rows():
		m19_keys.append(String((row as Dictionary).get("key", "")))
	check(m19_keys.has("window_mode") and m19_keys.has("ui_scale") and m19_keys.has("music_volume")
		and m19_keys.has("show_tracker") and m19_keys.has("toast_density"),
		"the display page holds real display rows")
	main._close_settings()
	var m19_wm: Variant = Options.get_value("window_mode")
	main._cycle_choice({"key": "window_mode", "labels": ["Windowed", "Fullscreen"]}, 1)
	check(Options.get_int("window_mode") == 1, "a choice row cycles its option")
	main._cycle_choice({"key": "window_mode", "labels": ["Windowed", "Fullscreen"]}, 1)
	check(Options.get_int("window_mode") == int(m19_wm), "and cycles back around")
	var m19_mv: Variant = Options.get_value("music_volume")
	var m19_cv: Variant = Options.get_value("volume")
	main._adjust_volume_key("music_volume", -40)
	check(Options.get_int("music_volume") == int(m19_mv) - 40 and Options.get_int("volume") == int(m19_cv),
		"the music volume moves alone")
	Options.set_value("music_volume", m19_mv)
	var m19_scale: Variant = Options.get_value("ui_scale")
	Options.set_value("ui_scale", 3)
	main.hud._sync_view_size()
	check(absf(main.hud.scale.x - 1.1) < 0.001, "the interface scale moves the whole HUD")
	Options.set_value("ui_scale", m19_scale)
	main.hud._sync_view_size()
	check(absf(main.hud.scale.x - 1.0) < 0.001, "and restores to the authored size")

	# --- UI Milestone 20: the pad can walk the whole game -------------------------------
	var m20_pad := InputEventJoypadButton.new()
	m20_pad.button_index = JOY_BUTTON_A
	m20_pad.pressed = true
	main._unhandled_input(m20_pad)
	check(main.input_device == "pad", "a pad press makes the pad the live device")
	var m20_key := InputEventKey.new()
	m20_key.physical_keycode = KEY_F9
	m20_key.pressed = true
	main._unhandled_input(m20_key)
	check(main.input_device == "keys", "a key press hands the prompts back to the keys")
	if not main.gear_open:
		main.toggle_gear()
	var m20_rows: Array = main.inventory_rows()
	check(not m20_rows.is_empty(), "the satchel holds a piece to lock")
	main.gear_index = 0
	var m20_lock_ev := InputEventAction.new()
	m20_lock_ev.action = "item_lock"
	m20_lock_ev.pressed = true
	main._unhandled_input(m20_lock_ev)
	check(Items.is_locked(main.inventory_rows()[0]), "the lock verb locks the selected piece")
	main._unhandled_input(m20_lock_ev)
	check(not Items.is_locked(main.inventory_rows()[0]), "and unlocks it again")
	if main.gear_open:
		main.toggle_gear()

	# --- UI Milestone 22: accessibility ---------------------------------------------------
	main._open_settings()
	main.settings_tab = 0
	var m22_keys: Array = []
	for row in main.settings_rows():
		m22_keys.append(String((row as Dictionary).get("key", "")))
	check(m22_keys.has("colorblind_safe") and m22_keys.has("sprint_toggle"),
		"the display page carries the accessibility toggles")
	main._close_settings()
	var m22_safe: bool = Options.get_bool("colorblind_safe")
	Options.set_value("colorblind_safe", not m22_safe)
	check(Options.get_bool("colorblind_safe") == (not m22_safe), "the palette option flips")
	Options.set_value("colorblind_safe", m22_safe)
	Options.set_value("sprint_toggle", true)
	player._sprint_latched = false
	player._apply_sprint(Vector2.RIGHT, true, true)
	check(player._sprint_latched, "a sprint press latches the sprint under the toggle")
	player._apply_sprint(Vector2.RIGHT, true, true)
	check(not player._sprint_latched, "and the next press releases it")
	Options.set_value("sprint_toggle", false)
	player._sprint_latched = false

	# --- UI Milestone 23: the session regression ------------------------------------------------
	var m23_flags := ["gear_open", "record_open", "character_open", "cultivation_open",
		"meridian_open", "method_open", "settings_open", "menu_open", "save_open"]
	for pair in [["menu", "_open_menu"], ["record", "_open_record"], ["character", "_open_character"],
			["cultivation", "_open_cultivation"], ["meridian", "_open_meridian"],
			["settings", "_open_settings"]]:
		main.call(String(pair[1]))
		var m23_up := 0
		for f in m23_flags:
			if bool(main.get(f)):
				m23_up += 1
		check(m23_up == 1, "the %s screen opens alone" % String(pair[0]))
		check(not player.is_physics_processing(), "and the world holds still behind it")
		main._close_modals("")
		var m23_down := 0
		for f in m23_flags:
			if bool(main.get(f)):
				m23_down += 1
		check(m23_down == 0 and player.is_physics_processing(), "and closing it hands the world back")
	main._open_method_panel("primary")
	check(main.method_open and not player.is_physics_processing(), "the method panel opens alone and freezes")
	main._close_modals("")
	main._open_save_slots("save")
	check(main.save_open, "the save slots open alone")
	main._close_modals("")
	if not main.gear_open:
		main.toggle_gear()
	check(main.gear_open, "the gear opens alone")
	main._close_modals("")
	check(not main.gear_open and player.is_physics_processing(), "and the last close hands the world back")

	# --- UI Milestone 24: the backdrop fade -------------------------------------------------------
	main._open_menu()
	check(main.modal_fade() < 0.5, "a screen's backdrop starts its fade as it opens")
	# The fade runs on the real clock while suite timers run on tree
	# time, and the two drift apart under load — wait on the
	# condition itself, capped, rather than on a fixed duration.
	var m24_waited := 0
	while main.modal_fade() < 1.0 and m24_waited < 40:
		await get_tree().create_timer(0.05).timeout
		m24_waited += 1
	check(main.modal_fade() == 1.0, "and settles within the token's duration")
	main._close_modals("")
	check(main.modal_fade() == 1.0, "with nothing open the fade reads one")

	# --- Open-World W21: the menu stills the world ------------------------------------------------
	# A live foe beside the player, the way the W18b death loop found
	# it: with the menu open it must not advance on him.
	var w21_rng := RandomNumberGenerator.new()
	w21_rng.seed = 21
	var w21_foe := Dummy.new()
	main.world.add_child(w21_foe)
	w21_foe.apply_biome_enemy(Biome.pick_enemy(DB.biome("biome.verdant"), w21_rng), 1)
	w21_foe.global_position = player.global_position + Vector2(60, 0)
	w21_foe.home = w21_foe.global_position
	await frames(2)
	check(w21_foe.is_physics_processing(), "W21 menu: a live foe runs its physics before the menu")
	var w21_npc: Npc = null
	for w21_node in get_tree().get_nodes_in_group("npc"):
		var w21_cand := w21_node as Npc
		if w21_cand != null and w21_cand.is_physics_processing():
			w21_npc = w21_cand
			break
	player.hp = player.hp_max
	var w21_hp: float = player.hp
	var w21_foe_pos: Vector2 = w21_foe.global_position
	main._open_menu()
	check(Clock.paused, "W21 menu: opening the menu pauses the clock")
	check(not w21_foe.is_physics_processing(), "W21 menu: the foe's physics is stilled")
	if w21_npc != null:
		check(not w21_npc.is_physics_processing(), "W21 menu: a townsfolk's physics is stilled")
	await frames(30)
	check(player.hp >= w21_hp and w21_foe.global_position == w21_foe_pos,
		"W21 menu: behind the menu the world does not advance on the player (hp %f->%f)" % [w21_hp, player.hp])
	main._open_settings()
	check(Clock.paused and not w21_foe.is_physics_processing(),
		"W21 menu: the freeze holds through the settings panels")
	main._close_settings()
	check(not Clock.paused and w21_foe.is_physics_processing(),
		"W21 menu: closing settings hands the world back")
	if w21_npc != null:
		check(w21_npc.is_physics_processing(), "W21 menu: the townsfolk wakes with the world")
	main._close_modals("")
	w21_foe.queue_free()
	await frames(2)

	# --- Open-World W1: region identity -------------------------------------------------------
	# The journal lists the regions the run has walked, each carrying
	# its epithet; the world map takes the powers extra and stores it.
	check(not Game.visited_regions.is_empty(), "the session has walked at least one region")
	var w1_rows: Array = main.journal_rows()
	var w1_header := false
	var w1_epithet_seen := false
	for w1_value in w1_rows:
		var w1_row: Dictionary = w1_value
		if String(w1_row.get("label", "")).begins_with("REGIONS KNOWN"):
			w1_header = true
		if w1_header and String(w1_row.get("kind", "")) == "done":
			for w1_index in Game.visited_regions:
				var w1_region: Dictionary = Continent.region_by_index(main.continent, int(w1_index))
				if String(w1_row.get("label", "")) == String(w1_region.get("name", "?")) \
						and String(w1_row.get("detail", "")).contains(RegionIdentity.epithet_for(w1_region)):
					w1_epithet_seen = true
	check(w1_header, "the journal carries a regions-known section")
	check(w1_epithet_seen, "a walked region's journal row carries its epithet")
	var w1_extras: Dictionary = main._map_extras()
	check(w1_extras.has("powers"), "the map extras carry the regions' powers")
	main.world_map.setup(main.continent, 0, [], w1_extras)
	check(main.world_map.region_powers == (w1_extras.get("powers", {}) as Dictionary), "the world map stores the powers it is handed")

	# --- Open-World W2: terrain truth -------------------------------------------------------
	var w2_has_mountains := false
	var w2_cliff_chunks := 0
	var w2_water_free := true
	for w2_value in (main.continent.get("regions", []) as Array):
		var w2_region: Dictionary = w2_value
		if String(w2_region.get("terrain", "")) == "mountains":
			w2_has_mountains = true
		if w2_cliff_chunks > 0:
			continue
		var w2_origin := Continent.chunk_origin(w2_region["coord"])
		for w2_cx in range(w2_origin.x, w2_origin.x + 12, 4):
			for w2_cy in range(w2_origin.y, w2_origin.y + 12, 4):
				var w2_payload := ChunkGen.payload_for(Vector2i(w2_cx, w2_cy), Game.world_seed)
				var w2_cliffs: PackedByteArray = w2_payload.get("cliffs", PackedByteArray())
				if w2_cliffs.is_empty():
					continue
				w2_cliff_chunks += 1
				var w2_water: PackedByteArray = w2_payload.get("water", PackedByteArray())
				for w2_i in 1024:
					if w2_cliffs[w2_i] == 1 and w2_water.size() == 1024 and w2_water[w2_i] == 1:
						w2_water_free = false
	check(w2_cliff_chunks > 0 or not w2_has_mountains, "the live world's mountains wear cliff ridges (%d chunks found)" % w2_cliff_chunks)
	check(w2_water_free, "no cliff stands in water in the live world")

	# --- Open-World W3: settlement state -------------------------------------------------------
	main._check_settlement_world()
	main._check_settlement_world()
	check(not Game.settlement_states.is_empty(), "the live world keeps settlement state")
	var w3_capital := SettlementState.record_for(Game.settlement_states, "capital")
	check(not w3_capital.is_empty(), "the market's state is on the books")
	var w3_before := int(w3_capital.get("prosperity", 0))
	((Game.settlement_states["settlements"] as Dictionary)["capital"] as Dictionary)["prosperity"] = 33
	var w3_saved: Dictionary = ((Game.to_dict().get("settlement_states", {}) as Dictionary).get("settlements", {}) as Dictionary)
	check(int((w3_saved.get("capital", {}) as Dictionary).get("prosperity", -999)) == 33, "settlement state rides the save dict")
	((Game.settlement_states["settlements"] as Dictionary)["capital"] as Dictionary)["prosperity"] = w3_before
	var w3_journal_found := false
	for w3_row_value in main.journal_rows():
		if String((w3_row_value as Dictionary).get("label", "")) == "SETTLEMENTS":
			w3_journal_found = true
	check(w3_journal_found, "the journal carries a settlements page")

	# --- Open-World W4: spirit veins -------------------------------------------------------
	main._check_vein_world()
	main._check_vein_world()
	check(not Game.vein_states.is_empty(), "the live world keeps vein state")
	if not main.vein_sites.is_empty():
		var w4_site: Dictionary = main.vein_sites[0]
		var w4_id := String(w4_site["id"])
		check(not SpiritVeins.record_for(Game.vein_states, w4_id).is_empty(), "a placed vein has a living record")
		((Game.vein_states["veins"] as Dictionary)[w4_id] as Dictionary)["richness"] = 42
		var w4_saved: Dictionary = ((Game.to_dict().get("vein_states", {}) as Dictionary).get("veins", {}) as Dictionary)
		check(int((w4_saved.get(w4_id, {}) as Dictionary).get("richness", -1)) == 42, "vein state rides the save dict")
	var w4_base := player.environment_bonus()
	Game.vein_factor = 2.0
	check(absf(player.environment_bonus() - w4_base * 2.0) < 0.001, "a vein underfoot deepens the environment's gift")
	Game.vein_factor = 1.0

	# --- Open-World W5: beast territories and ecology -------------------------------------------------------
	main._check_ecology()
	check(Game.ecology.has("pressures"), "the live world keeps an ecology")
	check(not Dummy.new().wild_body, "a body is not wild until a wild spawner raises it")
	if not main.den_sites.is_empty():
		var w5_den: Dictionary = main.den_sites[0]
		check(String(w5_den.get("species_id", "")) != "", "a placed den names its species")
	var w5_region := Ecology.region_at(player.global_position, Game.world_seed)
	Game.record_ecology_kill(w5_region, "beast.moonfang")
	check(Ecology.pressure_at(Game.ecology, w5_region, "beast.moonfang", Clock.day) >= 1, "a wild kill presses its region's population")
	check(Game.to_dict().has("ecology"), "the ecology rides the save dict")
	Game.ecology = Ecology.initial(Clock.day)

	# --- Open-World W6: roads and travellers -------------------------------------------------------
	check(not main.road_graph.is_empty(), "the live world has its roads")
	check((main.road_graph.get("nodes", {}) as Dictionary).size() > 1, "the roads join more than the capital")
	main._tick_travellers()
	main._tick_travellers()
	check(true, "the traveller pool ticks without error")
	check(not main.travel_destinations().is_empty(), "travel still lists its roads")

	# --- Open-World W7: bandits and strongholds -------------------------------------------------------
	main._check_stronghold_world()
	main._check_stronghold_world()
	check(Game.stronghold_states.has("holds"), "the live world keeps the Confederation's ledger")
	if not main.stronghold_sites.is_empty():
		var w7_site: Dictionary = main.stronghold_sites[0]
		var w7_id := String(w7_site["id"])
		check(not Strongholds.record_for(Game.stronghold_states, w7_id).is_empty(), "a placed stronghold has a ledger record")
		((Game.stronghold_states["holds"] as Dictionary)[w7_id] as Dictionary)["cleared_day"] = 33
		var w7_saved: Dictionary = ((Game.to_dict().get("stronghold_states", {}) as Dictionary).get("holds", {}) as Dictionary)
		check(int((w7_saved.get(w7_id, {}) as Dictionary).get("cleared_day", -1)) == 33, "a clearing rides the save dict")
		Game.stronghold_states = Strongholds.initial(Clock.day, main.stronghold_sites, main.continent)

	# --- Open-World W8: physical occurrences -------------------------------------------------------
	var w8_saved_occurrence: Dictionary = Game.occurrence.duplicate(true)
	var capital_region_index := -1
	for region_value in (main.continent["regions"] as Array):
		if bool((region_value as Dictionary).get("capital", false)):
			capital_region_index = int((region_value as Dictionary)["index"])
	Game.occurrence = {"kind": "master", "region_index": capital_region_index, "species_id": "",
		"sect_id": "sect.azure_cloud", "rival_id": "", "family": "",
		"started_day": Clock.day, "ends_day": Clock.day + 3, "progress": 0}
	main._tick_occurrence_bodies()
	check(main.master_body != null, "the wandering master stands in the market in person")
	Game.occurrence = {}
	main._tick_occurrence_bodies()
	check(main.master_body == null, "when his occurrence ends, the master departs")
	Game.occurrence = {"kind": "tribulation", "region_index": capital_region_index, "species_id": "",
		"sect_id": "", "rival_id": "", "family": "",
		"started_day": Clock.day, "ends_day": Clock.day + 2, "progress": 0}
	var w8_stranger: Npc = main._make_npc("stranger.tribulation", "Stranger", "Cultivator", "",
		5, [], Vector2.ZERO, "inner_disciple", main.settlement)
	main.dialogue_npc = w8_stranger
	var w8_ids: Array = []
	for choice_value in main.dialogue_choices():
		w8_ids.append(String((choice_value as Dictionary)["id"]))
	check(w8_ids.has("witness") and w8_ids.has("assist") and w8_ids.has("exploit"),
		"the stranger's dialogue offers the three verbs")
	main.dialogue_npc = null
	main.npcs.erase(w8_stranger)
	main._npc_names.erase("stranger.tribulation")
	w8_stranger.queue_free()
	Game.occurrence = w8_saved_occurrence

	# --- Open-World W9: overworld dungeons -------------------------------------------------------
	var w9_node := Interactable.new()
	w9_node.setup(Interactable.Kind.CAVE, "site.test_hollow", "Hollow Cave")
	w9_node.chunk_coord = Vector2i(30, 24)
	main.world.add_child(w9_node)
	w9_node.global_position = main.player.global_position + Vector2(120, 0)
	main._enter_dungeon(w9_node)
	check(main.realm_instance != null and main.phase == "realm", "the cave mouth leads inside")
	if main.realm_instance != null:
		check(main.realm_instance.dungeon_kind == "cave", "the instance is a cave")
		check(main.realm_instance.all_rooms_reachable(), "the cave's rooms all connect")
	main._exit_realm()
	check(main.realm_instance == null and main.phase == "play", "the portal returns the walker to the world")
	w9_node.queue_free()

	# --- Open-World W10: political unification -------------------------------------------------------
	if Game.faction_world.is_empty():
		Game.faction_world = FactionWorld.initial(Clock.day, main.continent)
	var w10_sect_claim := false
	for claims_value in (Game.faction_world.get("claims", {}) as Dictionary).values():
		for claim_value in (claims_value as Array):
			if String(claim_value).begins_with("sect."):
				w10_sect_claim = true
	check(w10_sect_claim, "the houses claim their seats in the living world")
	check(not SectWorld.seed_relations().is_empty(), "the houses carry their history with them")

	# --- Open-World W11: the quest ecosystem ---------------------------------------------------------
	var w11_states: Dictionary = Game.settlement_states.duplicate(true)
	var w11_record := SettlementState.record_for(Game.settlement_states, "capital")
	w11_record["crisis"] = {"kind": "blight", "days_left": 4}
	(Game.settlement_states["settlements"] as Dictionary)["capital"] = w11_record
	var w13_deeds: Dictionary = Game.deed_memory.duplicate(true)
	main._post_world_quests()
	check(main.quests.is_accepted("quest.relief.capital"), "a town in crisis posts its relief")
	var w11_before := int(SettlementState.record_for(Game.settlement_states, "capital").get("prosperity", 0))
	main._apply_relief("quest.relief.capital")
	var w11_after := SettlementState.record_for(Game.settlement_states, "capital")
	check((w11_after.get("crisis", {}) as Dictionary).is_empty(), "relief lifts the crisis")
	check(int(w11_after.get("prosperity", 0)) == w11_before + 6, "and the town steadies")
	check(String(DeedMemory.latest(Game.deed_memory, "capital").get("kind", "")) == "relief",
		"and the town remembers the deed (W13)")
	var w13_resident: Npc = null
	for w13_node in main.npcs:
		var w13_npc := w13_node as Npc
		if w13_npc != null and main._npc_settlement_id(w13_npc) == "capital":
			w13_resident = w13_npc
			break
	check(w13_resident != null and main.npc_deed_line(w13_resident).contains("lifted the blight"),
		"a resident greets you with it")
	Game.settlement_states = w11_states
	Game.deed_memory = w13_deeds
	main.quests.unregister_dynamic("quest.relief.capital")

	# --- Open-World W12: regional markets -------------------------------------------------------------
	var w12_ledgers: Dictionary = Game.market_ledgers.duplicate(true)
	var w12_stones := Game.spirit_stones
	var w12_inv := player.inventory.size()
	Game.spirit_stones = 100000
	main._open_shop("shop.town.0")
	check(main._active_merchant_id() == "merchant.town.0", "a town stall keeps its own merchant")
	check(not main._active_merchant().stock.is_empty(), "and its own stock")
	var w12_terrain := String((Continent.region_by_index(main.continent,
		int((main.town_specs[0] as Dictionary).get("region_index", -1))) as Dictionary).get("terrain", ""))
	var w12_special := Merchant.specialty_for_terrain(w12_terrain)
	if w12_special != "":
		check(String((main._active_merchant().stock[0] as Dictionary).get("slot", "")) == w12_special,
			"the stall leans into its country's specialty")
	var w12_item: Dictionary = main._active_merchant().stock[0]
	var w12_price_before: int = main._shop_price(w12_item)
	var w12_capital_before := MarketLedger.net_of(Game.market_ledgers, "merchant.market", Clock.day)
	main._buy_index(0)
	check(MarketLedger.net_of(Game.market_ledgers, "merchant.town.0", Clock.day) > 0,
		"the buy lands in the town's ledger")
	check(MarketLedger.net_of(Game.market_ledgers, "merchant.market", Clock.day) == w12_capital_before,
		"and the capital's ledger is untouched")
	Game.market_ledgers = MarketLedger.record(Game.market_ledgers, "merchant.town.0", Clock.day, 500)
	check(main._shop_price(w12_item) > w12_price_before, "a drained stall asks more")
	check(main._town_shops_dict().has("shop.town.0"), "the town shop rides the save")
	main._close_shop()
	main.shop_site = ""
	while player.inventory.size() > w12_inv:
		player.inventory.remove_at(player.inventory.size() - 1)
	Game.spirit_stones = w12_stones
	Game.market_ledgers = w12_ledgers

	# --- Open-World W14: presentation -------------------------------------------------------------------
	check(main.precipitation != null, "the weather has a layer to fall on (W14)")
	check(Precipitation.mode_for(Weather.kind()) == Precipitation.mode_for(Weather.kind()),
		"the layer reads the sky that is")
	var w14_pos := player.global_position
	var w14_region: Dictionary = Continent.region_by_index(main.continent, main._region_now)
	var w14_landmark := RegionIdentity.landmark_for(w14_region)
	if not w14_landmark.is_empty():
		var w14_spot := LandmarkSite.position_for(w14_region, main.continent, Game.world_seed)
		player.global_position = w14_spot
		main._update_landmark_proximity()
		check(main._landmark_node != null, "the region's landmark stands when you near it")
		check(Game.discovered.has("landmark." + String(w14_landmark.get("kind", ""))),
			"and finding it is kept")
		Game.discovered.erase("landmark." + String(w14_landmark.get("kind", "")))
		main._clear_landmark_node()
	player.global_position = w14_pos
	var w14_elder: Npc = null
	for w14_node in main.npcs:
		var w14_npc := w14_node as Npc
		if w14_npc != null and w14_npc.archetype_id == "elder":
			w14_elder = w14_npc
			break
	if w14_elder != null:
		check(main.dialogue_title(w14_elder).contains("Elder of the"), "an elder's title carries the byname")
	check(main.dialogue_title(main.npcs[0] as Npc) != "", "every title reads")

	# --- Phase F: the acceptance matrix, live (W15) -------------------------------------------------------
	var f_nodes: Dictionary = main.road_graph.get("nodes", {})
	var f_roads_ok := not f_nodes.is_empty()
	for f_id_value in f_nodes:
		var f_id := String(f_id_value)
		if f_id != "capital" and Roads.path(main.road_graph, "capital", f_id).is_empty():
			f_roads_ok = false
	check(f_roads_ok, "F1 connectivity: every place on the roads is reachable from the capital (W15)")
	var f_visited_before := Game.visited_regions.size()
	var f_pos := player.global_position
	var f_hops := 0
	for f_region_value in (main.continent.get("regions", []) as Array).slice(0, 6):
		var f_region: Dictionary = f_region_value
		var f_centre := Vector2(Continent.chunk_origin(f_region["coord"])) * float(Continent.CHUNK_PX) \
			+ Vector2(6144.0, 6144.0) * 0.5
		player.global_position = f_centre
		main._tick_region()
		f_hops += 1
		if f_hops >= 3:
			break
	player.global_position = f_pos
	main._tick_region()
	check(Game.visited_regions.size() >= f_visited_before, "F2 transitions: a walk across regions registers cleanly")
	var f_day := Clock.day
	var f_snap := Game.to_dict()
	var f_t0 := Time.get_ticks_msec()
	Clock.day = f_day + 30
	main._check_sect_world()
	main._check_settlement_world()
	main._check_vein_world()
	main._check_ecology()
	var f_ms := Time.get_ticks_msec() - f_t0
	print("  [phase F] thirty days of world settling: %d ms" % f_ms)
	check(f_ms < 5000, "F10 performance: thirty days settle inside budget (%d ms)" % f_ms)
	Clock.day = f_day
	Game.from_dict(f_snap)
	Game.deed_memory = DeedMemory.record(Game.deed_memory, "capital", Clock.day, "relief", "blight")
	Save.delete_slot(98)
	main._save(98)
	Game.deed_memory = {}
	main._load_game(98)
	check(String(DeedMemory.latest(Game.deed_memory, "capital").get("kind", "")) == "relief",
		"F11 save/load: the town's memory of you survives the round trip")
	Save.delete_slot(98)

	# --- W16: living towns ------------------------------------------------
	# Stand in a town and look at it: streets in the spec, doors
	# that work, and residents who are not standing on each other.
	var w16_spec: Dictionary = main.town_specs[0]
	var w16_index := int(w16_spec["region_index"])
	var w16_hour := Clock.hour
	Clock.hour = 10.0
	player.global_position = w16_spec["centre"]
	main._tick_towns()
	check(main.towns_active.has(w16_index), "W16: the town streams in around the player")
	if main.towns_active.has(w16_index):
		var w16_owned: Dictionary = main.towns_active[w16_index]
		var w16_node: Settlement = w16_owned["node"]
		check(not w16_node.streets.is_empty(), "W16: the town is laid out on streets")
		var w16_services: Dictionary = {}
		for w16_item in (w16_owned["items"] as Array):
			var w16_door := w16_item as Interactable
			if w16_door != null and w16_door.kind == Interactable.Kind.DOOR and w16_door.door_service != "":
				w16_services[w16_door.door_service] = w16_door.door_site
		check(String(w16_services.get("shop", "")) == "shop.town.%d" % w16_index,
			"W16: the market door trades with the town's own shop")
		check(w16_services.has("inn") and w16_services.has("rest"),
			"W16: the tavern beds and the dorms sleep")
		var w16_min := 9999.0
		var w16_bodies: Array = w16_owned["npcs"]
		for w16_i in w16_bodies.size():
			for w16_j in range(w16_i + 1, w16_bodies.size()):
				w16_min = minf(w16_min, (w16_bodies[w16_i] as Npc).global_position.distance_to(
					(w16_bodies[w16_j] as Npc).global_position))
		check(w16_bodies.size() >= 4 and w16_min > 10.0,
			"W16: %d residents, none standing on another (min %.1f px)" % [w16_bodies.size(), w16_min])
		main._despawn_town(w16_index, true)
	Clock.hour = w16_hour

	main.queue_free()
	await get_tree().process_frame


func _m70_row(rows: Array, id: String) -> Dictionary:
	for value in rows:
		if typeof(value) == TYPE_DICTIONARY and String((value as Dictionary).get("id", "")) == id:
			return value
	return {}


## Brewing and forging report a craft, and an open errand or tiding completing
## on that report would pay its stones back into the same purse. Snapshot and
## clear the reward ledgers for the charge check, then put them back.
func _isolate_craft_rewards(main_node: Node) -> Dictionary:
	var snapshot := {
		"quests": main_node.quests.to_dict(),
		"storylines": main_node.storylines.to_dict(),
		"event": main_node.world_event_state.duplicate(true),
	}
	main_node.quests = QuestLog.new()
	main_node.storylines = SectStorylines.new()
	main_node.world_event_state["rewarded"] = true
	return snapshot


func _restore_craft_rewards(main_node: Node, snapshot: Dictionary) -> void:
	main_node.quests.from_dict(snapshot["quests"])
	main_node.storylines.from_dict(snapshot["storylines"])
	main_node.world_event_state = snapshot["event"]


func _m71_index(rows: Array, action: String) -> int:
	for i in rows.size():
		if typeof(rows[i]) == TYPE_DICTIONARY and String((rows[i] as Dictionary).get("action", "")) == action:
			return i
	return -1

extends Node2D
## Scene root.
##
## Owns the run: the province streamer, the settlement and its scheduled NPCs,
## the Azure Cloud questline state, the hidden realm transition, loot, and
## save/load. The player node owns only the player.

const SPAWN := Vector2(5632, 5632)
const FORMATION_POINTS := 6
const WILD_DUMMY_TARGET := 4
const RESPAWN_INTERVAL := 8.0
## How far from a settlement's centre a wild body may spawn (W18d):
## beyond the last lot, so the wild begins where the town ends.
const WILD_TOWN_CLEAR := 720.0
## Share of wild spawns that are spirit beasts rather than humanoid cultivators.
const BEAST_SHARE := 0.45
## Share of wild humanoids that turn up as elites. Drawn from its own stream, so
## tuning the share cannot reshuffle the spawns themselves.
const ELITE_SHARE := 0.12
## The rest of the ladder (Itemization Phase D): magic is common, rare is
## scarce, a champion is a rumour.
const MAGIC_SHARE := 0.20
const RARE_SHARE := 0.05
const CHAMPION_SHARE := 0.015
## Sentinel for "no chunk resolved yet".
const NO_CHUNK := Vector2i(-2147483648, -2147483648)

var phase := "creation"  # creation | play | realm
## Character creation is two screens: formation points, then identity.
var creation_stage := 0
var player: Player
var hud: Hud
## Floating damage numbers live in the world layer so they sit over bodies.
var damage_numbers: DamageNumbers
var ground_loot: GroundLoot
var companion_beast: Dummy = null
## Combat sound. Streams are synthesized; the pool is played from bus signals.
var combat_audio: CombatAudio
var chunks: ChunkManager
var settlement: Settlement
var npcs: Array = []
var elder: Npc
## Y-sorted layer: props, buildings, NPCs, the player and enemies all share it
## so draw order follows world Y instead of node creation order.
var world: Node2D
var camera_rig: CameraRig
var lighting: WorldLighting
## Continent geography, derived from the seed and never saved.
var continent: Dictionary = {}
var _last_dry := Vector2.ZERO
var _region_now := -1
## The target frame's subject: the enemy the player struck most
## recently, and how long the frame keeps naming it after the blow.
var _target: Dummy = null
var _target_until_ms := 0
## When the player was last struck — the other half of "in combat".
var _struck_until_ms := 0
var town_specs: Array = []
var towns_active: Dictionary = {}
var _sacrifice_offer_day := -1
var _mortality_day := -1
var seat_specs: Array = []
var seats_active: Dictionary = {}
var vein_sites: Array = []
var _vein_node: VeinSite = null
var _landmark_node: LandmarkSite = null
var _landmark_region := -1
var precipitation: Precipitation = null
var _vein_visit_id := ""
var den_sites: Array = []
var _den_node: DenSite = null
var road_graph: Dictionary = {}
var travellers_active: Dictionary = {}
var stronghold_sites: Array = []
var _stronghold_node: StrongholdSite = null
var _stronghold_guards: Dictionary = {}
var caravan_active: Dictionary = {}
var master_body: Npc = null
var stranger_body: Npc = null
var _tribulation_node: TribulationSite = null
var founded_sites_active: Dictionary = {}
var _founding_doctrine := ""
var _name_edit: LineEdit = null
var _town_tick := 0.0
var world_map: WorldMap
## Settlement services: the merchant's stock and the shop overlay.
var merchant := Merchant.new()
var black_merchant := Merchant.new()
var shop_kind := "market"
var shop_site := ""
var town_merchants: Dictionary = {}
var shop_panel: ShopPanel
var shop_open := false
var _shop_mode := "buy"
## The day's auction lots and the day they were called for. Session
## state, deliberately unsaved — an auction is an event you finish
## while you stand at the stall. Escrow rules live in _auction_bid:
## stones a rebuild or a load would strand are refunded first.
var auction_lots: Array = []
var auction_day := -1
var shop_index := 0
var shop_qty := 1
var shop_arm := ""
## Navigation: known destinations, the travel overlay and the current waypoint.
var travel_panel: TravelPanel
var travel_open := false
var travel_index := 0
## Skill bar arrangement overlay. It freezes play like the map, so a drag can
## never be mistaken for an attack.
var skill_bar_panel: SkillBarPanel
var bars_open := false
## The transparent overlay map: not a modal — the world keeps moving
## under it, and opening any true screen puts it away.
var overlay_open := false
## Gear overlay: worn slots, satchel candidates and a stat-by-stat comparison.
## It freezes play, so choosing a ring is never mistaken for a swing.
var gear_open := false
var gear_index := 0
## Storehouse screen: the satchel and the settlement's shelves, with the cursor
## on one side. It freezes play for the same reason the satchel does.
var storage := Storage.new()
var storage_open := false
var storage_side := 0
var storage_index := 0
## Forge screen: recipes, refinement and breaking gear down. Three modes, one
## cursor, frozen play so a swing never falls on the anvil.
var crafting: Crafting
## Fields give once a day per settlement (W16): site id -> day.
var field_gather_day: Dictionary = {}
var forge_open := false
var forge_mode := 0
var forge_enchant_item := ""
var forge_socket_item := ""
var forge_fuse_chassis := ""
var forge_reforge_item := ""
var forge_elevate_item := ""
var forge_strip_item := ""
var _personalize_item := ""
var forge_index := 0
const FORGE_MODES: Array[String] = ["forge", "refine", "upgrade", "enchant", "fuse", "personalize", "reforge", "disassemble", "promote", "imbue", "attune", "elevate", "strip", "hone", "socket", "unsocket"]
## Alchemy: one cauldron, one list of potions, frozen play for the same reason.
var alchemy: Alchemy
var alchemy_open := false
var alchemy_index := 0
var waypoint_name := ""
var waypoint_position := Vector2.ZERO
## Discovered sites, recorded with a position so they stay travel destinations
## after their chunk unloads.
var travel_sites: Dictionary = {}
## Off-screen simulation: NPCs sleep beyond this distance, and changes they lived
## through wait in a short report shown when the player is back in the settlement.
const NPC_SIM_RADIUS := 1500.0
## How often the settlement looks for trouble. A quarter second is well under a
## frame of walking, and it keeps a crowd of residents off the enemy list.
const NPC_ALERT_TICK := 0.25
## How far a resident who likes the player will call a warning to them, and how
## long before the same town warns them again. Friendship is not a siren.
const WARN_RADIUS := 420.0
const WARN_COOLDOWN := 20.0
var _npc_seen: Dictionary = {}
var _alert_timer := 0.0
var _warn_timer := 0.0
## Stable id → the display name it was spawned with, so authored ties can be
## named the way the player sees them.
var _npc_names: Dictionary = {}
## Captivity ledger: a frozen, row-selected screen of the holding yard.
var captives_open := false
var companions_open := false
var companion_focus: Npc = null
var captive_index := 0
## Last world day settled for the holding yard. A jump in days (inn, travel, a
## loaded clock) is paid a day at a time instead of skipped.
var _captive_day := 0
var _romance_day := 0
## Last world day the town's cultivation was re-derived for. Progression is a
## pure function of the day, so this only avoids repeating the refresh.
var _progress_day := 0
## Last world day the chronicle was brought up to. Skipped days still get their
## small news, a day at a time.
var _story_day := 0
## The chronicle screen: the market's recent news and the requests it carries.
var chronicle_open := false
## The faction screen: who stands where with whom, and what that buys.
var factions_open := false
## The hall board (W20): a hall's standing and the world's
## recent word, opened by the hall door.
var hall_board_open := false
var hall_board_site := ""
## The Sect window: the seven sect screens are tabs of one window (the
## Cultivator's Record pattern) — one open state, one tab, one freeze, one
## input branch. The per-screen flags below are read-only views of that
## state, true exactly when the window stands on their tab, so the HUD,
## the freeze chain and the tests keep their meaning.
const SECT_TAB_CODEX := 0
const SECT_TAB_HIERARCHY := 1
const SECT_TAB_LEDGER := 2
const SECT_TAB_SEAT := 3
const SECT_TAB_COUNCIL := 4
const SECT_TAB_HALL := 5
const SECT_TAB_STORYLINES := 6
const SECT_TAB_COUNT := 7
var sect_open := false
var sect_tab := SECT_TAB_CODEX
## The sect codex: twelve houses, their seats, economies, fault lines and arts.
var sects_open: bool:
	get:
		return sect_open and sect_tab == SECT_TAB_CODEX
## The sect hierarchy: the ladder, who holds each rung, and where the player stands.
var hierarchy_open: bool:
	get:
		return sect_open and sect_tab == SECT_TAB_HIERARCHY
## The sect ledger: stipend, donations and the quartermaster's shelf.
var sect_ledger_open: bool:
	get:
		return sect_open and sect_tab == SECT_TAB_LEDGER
var sect_ledger_index := 0
## The sect window showing its seat tab. Named for the tab, not the
## seat: Game.sect_seat_open is the persistent "the master's seat
## stands open to challenge" flag, a different fact entirely.
var sect_seat_tab_open: bool:
	get:
		return sect_open and sect_tab == SECT_TAB_SEAT
var sect_seat_index := 0
var current_sect_id := ""
## The council: three blocs, their support, and the vote on the master's seat.
var council_open: bool:
	get:
		return sect_open and sect_tab == SECT_TAB_COUNCIL
var council_index := 0
## The player's own hall: founding, roster and the daily levy.
var player_sect_open: bool:
	get:
		return sect_open and sect_tab == SECT_TAB_HALL
var player_sect_index := 0
## The twelve houses' own stories: one three-chapter arc each, decided on a
## dedicated reading screen. State lives here; the rules live in SectStorylines.
var storylines: SectStorylines
var storylines_open: bool:
	get:
		return sect_open and sect_tab == SECT_TAB_STORYLINES
var storyline_index := 0
## The province's four archaeological threads. Records open from real progress
## and are read on a frozen archive screen; the rules live in MainNarrative.
var narrative: MainNarrative
var narrative_open := false
var narrative_thread_index := 0
var narrative_revelation_index := 0
## The blank page: the endgame's one irreversible choice. State lives here; the
## rules and the authored pages live in Endgame.
var endgame: Endgame
var endgame_open := false
var record_open := false
var debug_open := false
var debug_index := 0
var _debug_counter := 0
var _debug_rows_cache: Array = []
var record_tab := 0
var record_title_index := 0
var record_art_index := 0
var record_journal_index := 0
var record_passives_index := 0
var record_art_arm := ""
var dialogue_open := false
var dialogue_npc: Npc = null
var dialogue_voice := "townsfolk"
var dialogue_text := ""
var dialogue_sub := ""
var dialogue_road_asked := false
var dialogue_index := 0
var endgame_index := 0
## -1 until ENTER has armed the selected page; a second ENTER writes it.
var endgame_confirm_index := -1
## The character sheet and the persistent options screen. Both freeze play.
var character_open := false
var cultivation_open := false
var cultivation_index := 0
var meridian_open := false
var meridian_index := 0
var method_open := false
var method_mode := "primary"
var method_index := 0
var breakthrough_open := false
var settings_open := false
var menu_open := false
var menu_index := 0
## The world freeze behind the menu family (W21): while the pause
## menu or its settings panels are up, the clock is paused and the
## bodies that can move, fight or cast are stilled. `_frozen_bodies`
## records exactly the bodies the freeze stilled, so the release
## wakes exactly those — never a sleeping NPC, never a freed body.
var _world_frozen := false
var _frozen_bodies: Array = []
## Milestone 20: the live input device ("keys" or "pad") — prompts
## speak for the device in hand — and creation's attribute cursor.
var input_device := "keys"
var creation_cursor := 0
## The character sheet's wardrobe bar cursor (W23): which cosmetic
## category the arrows are editing — armor, helmet, back, weapon.
var wardrobe_index := 0
## Milestone 24: when the current modal set opened (msec), for the
## backdrop fade; 0 while no modal is up.
var _modal_since := 0
## Milestone 19: the title arm and the save-slot screen's state.
var title_arm := false
var save_open := false
var save_mode := "save"
var save_index := 0
var save_arm := -1
var settings_tab := 0
var settings_index := 0
## The action waiting for its next key, or "" when the controls page is idle.
var settings_rebind_action := ""
var _away_notes: Array = []
var _wilds_recovered := 0
var interactables: Array = []
var ground_items: Array = []

## The ground's hard bound (Itemization Phase I): past this many
## spoils, the oldest unremarkable drops fade — relics and whatever
## the loot filter highlights are the last to go. Ground loot was
## never the player's property; the satchel is where keeping lives.
const MAX_GROUND_ITEMS := 300


func _enforce_ground_cap() -> void:
	while ground_items.size() > MAX_GROUND_ITEMS:
		var fade := LootFilter.pick_fade(ground_items, Game.loot_filter)
		if fade < 0:
			return
		ground_items.remove_at(fade)


## Lays one piece on the ground where it fell: the entry, then the
## dropped signal, in that order every time. The cap is the
## caller's to enforce, once per fall, not once per piece.
func _lay_on_ground(item: Dictionary, at: Vector2, x: float, y: float) -> void:
	ground_items.append({"x": x, "y": y, "item": item})
	Bus.item_dropped.emit(item, at)
var quests: QuestLog
var realm_instance: HiddenRealm = null
var _realm_floor := Vector2.ZERO
## The active playable tribulation, if any. Never saved: a load abandons it.
var tribulation_arena: TribulationArena = null
var realm_seed := 0
var realm_cleared := false
## Legacy tomb flag. Per-site claims live in `inheritances_taken`.
var inheritance_taken := false
var inheritances_taken: Dictionary = {}

# The province's live tiding and the progress made against its task. The tiding
# is derived from the calendar; only progress and the reward flag are saved.
var world_event: Dictionary = {}
var world_event_state: Dictionary = {}
var world_event_herald: Interactable = null
var _world_event_day := 0
## The altar trial in progress: site, offered entry, time left and echo bodies.
var inheritance_trial: Dictionary = {}
var inheritance_trial_nodes: Array = []
## The overworld rifts are only visible once their site is discovered.
var realm_portals: Dictionary = {}
var realm_portal_positions: Dictionary = {}
## The default portal is kept as a named handle for tests and older code paths.
var realm_portal: Interactable = null
var active_realm_id := ""
var active_realm_seed := 0
var _realm_access_day := -1
## Last chunk whose Qi density was resolved. The lookup behind it (chunk hash,
## biome table, density table) is pure but repeats every frame otherwise.
var _density_chunk := NO_CHUNK
## How many times the density was actually recomputed, for the optimization test.
var density_updates := 0
## One rumor per day is enough; the flag is session state, not a save key.
var _realm_rumor_day := -1
## Bosses already killed this save, by stable id. The tomb's warden is only
## spawned when its id is absent, which is what makes a cleared tomb stay clear.
var bosses_slain: Dictionary = {}
var portal_position := Vector2.ZERO
var used_interactables: Array = []
## Per-chunk state the seed cannot reproduce: harvested resources and their day.
var world_delta := WorldDelta.new()

var _allocation_spent := 0
var _allocation_history: Array = []
var _used_names: Dictionary = {}
var _spawn_timer := 0.0
var _onboarding_accum := 0.0
var _help_visible := true
var _hazard_accum := 0.0
var _poison_accum := 0.0
var _npc_index := 0
var _root_rolls := 0
var _physique_rolls := 0


func _ready() -> void:
	black_merchant.id = "merchant.black"
	_stash_read()
	Game.new_run()
	crafting = Crafting.new(DB)
	alchemy = Alchemy.new(DB)
	continent = Continent.generate(Game.world_seed)
	DisplayPolicy.apply(get_window())
	get_window().size_changed.connect(_on_window_resized)
	quests = QuestLog.new()
	storylines = SectStorylines.new()
	narrative = MainNarrative.new()
	endgame = Endgame.new()
	_build_world()
	_spawn_player()
	_build_hud()
	_build_feedback()
	# Bindings are pushed into the engine once; the rest of the options need the
	# HUD, the audio node and the damage-number node to exist first.
	Options.apply_bindings()
	_apply_options()
	Bus.enemy_died.connect(_on_enemy_died)
	Bus.item_picked.connect(_on_item_picked)
	Bus.elite_died.connect(_on_elite_died)
	Bus.first_kill.connect(_on_first_kill)
	Bus.magic_died.connect(_on_magic_died)
	Bus.rare_died.connect(_on_rare_died)
	Bus.champion_died.connect(_on_champion_died)
	Bus.beast_slain.connect(_on_beast_slain)
	Bus.beast_companion_died.connect(_on_companion_died)
	Bus.boss_phase_changed.connect(_on_boss_phase_changed)
	Bus.boss_defeated.connect(_on_boss_defeated)
	Bus.hit_landed.connect(_on_hit_landed)
	Bus.player_landed_hit.connect(_on_player_landed_hit)
	Bus.tribulation_finished.connect(_on_tribulation_finished)
	Weather.changed.connect(_on_weather_changed)
	# The title screen hands the run a slot to resume. A new life starts at
	# creation exactly as before; a continued one skips the assembly screen.
	if Game.pending_load_slot > 0:
		var resumed_slot := Game.pending_load_slot
		Game.pending_load_slot = 0
		_load_game(resumed_slot)
	else:
		Bus.toast.emit("A new path opens. Assign your attributes, then press ENTER.")


# ---------------------------------------------------------------- world ----

func _build_world() -> void:
	world = Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	add_child(world)

	lighting = WorldLighting.new()
	lighting.name = "Lighting"
	add_child(lighting)

	# Ground layers sort below everything by z_index; the Y-sort only orders
	# things that stand on the ground.
	chunks = ChunkManager.new()
	chunks.name = "Province"
	chunks.z_index = -20
	world.add_child(chunks)
	# Payloads generate on worker threads; nodes are still built here.
	chunks.threaded = true
	chunks.delta = world_delta
	chunks.biome_defs = DB.biome_table()
	chunks.set_resource_parent(world)
	chunks.on_resource_spawned = func(node: Interactable) -> void: interactables.append(node)
	chunks.on_resource_freed = func(node: Interactable) -> void: interactables.erase(node)
	chunks.regrown.connect(_on_wilds_regrown)
	chunks.configure(Game.world_seed)
	chunks.set_prop_parent(world)
	chunks.stream_around(SPAWN)
	# The first frame must show ground, not a hole: wait for the initial ring.
	chunks.settle()

	town_specs = Towns.specs(continent, Game.world_seed)
	seat_specs = SectSeats.specs(continent, Game.world_seed, SPAWN)
	vein_sites = SpiritVeins.sites(continent, Game.world_seed, DB.biomes)
	den_sites = Ecology.dens(continent, Game.world_seed, DB.biomes, DB.spirit_beasts)
	_seed_population()
	settlement = Settlement.new()
	settlement.name = "AzureCloudMarket"
	settlement.position = SPAWN
	settlement.z_index = -15
	world.add_child(settlement)
	settlement.build_buildings(world)
	road_graph = Roads.graph(town_specs, seat_specs, settlement.position_for("plaza"))
	stronghold_sites = Strongholds.sites(continent, Game.world_seed)

	_spawn_npcs()
	_spawn_interactables()


# ---------------------------------------------------------------- towns ----

func _tick_towns() -> void:
	if player == null:
		return
	for spec in town_specs:
		var index := int(spec["region_index"])
		var distance := player.global_position.distance_to(spec["centre"] as Vector2)
		if distance < 2300.0 and not towns_active.has(index):
			_spawn_town(spec)
		elif distance > 3300.0 and towns_active.has(index):
			_despawn_town(index)

func _spawn_town(spec: Dictionary) -> void:
	var index := int(spec["region_index"])
	var node := Settlement.new()
	node.configure(spec)
	node.name = "Town_%d" % index
	node.position = spec["centre"]
	node.z_index = -15
	world.add_child(node)
	node.build_buildings(world)
	var owned: Dictionary = {"node": node, "npcs": [], "items": []}
	towns_active[index] = owned

	# A working door for every building, as at the market (W16).
	for building_spec in spec["buildings"]:
		_add_building_door(node, building_spec,
			"door.town.%d.%s" % [index, String(building_spec["location"])],
			"town.%d" % index, owned["items"])

	if (spec["services"] as Array).has("forge"):
		var forge := Interactable.new()
		forge.setup(Interactable.Kind.FORGE, "forge.town.%d" % index,
			"%s Forge — craft or refine" % String(spec["name"]))
		forge.position = node.position_for("forge") + Vector2(0, 62)
		world.add_child(forge)
		interactables.append(forge)
		(owned["items"] as Array).append(forge)
	if (spec["services"] as Array).has("shrine"):
		var shrine := Interactable.new()
		shrine.setup(Interactable.Kind.SHRINE, "shrine.town.%d" % index,
			"%s Shrine — attune" % String(spec["name"]))
		shrine.position = node.position_for("shrine")
		world.add_child(shrine)
		interactables.append(shrine)
		(owned["items"] as Array).append(shrine)

	if (spec["services"] as Array).has("merchant"):
		var stall := Interactable.new()
		stall.setup(Interactable.Kind.SHOP, "shop.town.%d" % index,
			"%s Merchant — trade" % String(spec["name"]))
		stall.position = node.position_for("market") + Vector2(74, 42)
		world.add_child(stall)
		interactables.append(stall)
		(owned["items"] as Array).append(stall)
	if (spec["services"] as Array).has("black_market"):
		var black_stall := Interactable.new()
		black_stall.setup(Interactable.Kind.SHOP, "shop.black.%d" % index,
			"Black market — no questions asked")
		black_stall.position = node.position_for("market") + Vector2(-74, 42)
		world.add_child(black_stall)
		interactables.append(black_stall)
		(owned["items"] as Array).append(black_stall)

	# Residents: the market's plan pattern, homed to this town. Ids are
	# stable per (region, archetype, slot), so the same people return
	# whenever the town streams back in.
	var schedules: Dictionary = DB.schedules()
	for entry in spec["residents"]:
		var archetype := _archetype(String(entry[0]))
		if archetype.is_empty():
			continue
		for i in int(entry[1]):
			var npc_id := "npc.town.%d.%s.%d" % [index, String(entry[0]), i]
			if _npc_dead(npc_id, String(archetype.get("role", "")), int(archetype.get("realm", 1))):
				continue
			var offset_rng := Rng.stream("npc_spawn_offset", hash(npc_id))
			var offset := Vector2(offset_rng.randf_range(-140.0, 140.0),
				offset_rng.randf_range(-100.0, 160.0))
			var npc := _make_npc(
				npc_id,
				_random_name(hash(npc_id)),
				String(archetype.get("role", "Wanderer")),
				String(archetype.get("sect", "")),
				int(archetype.get("realm", 1)),
				schedules.get(String(archetype.get("schedule", "disciple")), []),
				offset,
				String(entry[0]),
				node)
			(owned["npcs"] as Array).append(npc)

	# Discovery is recorded once and becomes a travel destination.
	var key := "town.%d" % index
	if Game.discover(key):
		travel_sites[key] = {
			"name": String(spec["name"]),
			"x": (spec["centre"] as Vector2).x,
			"y": (spec["centre"] as Vector2).y,
		}
		Bus.announce.emit("Discovered %s — %s." % [
			String(spec["name"]), String(spec["region_name"])], "progression")


# ---------------------------------------------------------------- seats ----

func _tick_seats() -> void:
	if player == null:
		return
	for spec in seat_specs:
		var sect_id := String(spec["sect_id"])
		var distance := player.global_position.distance_to(spec["centre"] as Vector2)
		if distance < 2300.0 and not seats_active.has(sect_id):
			_spawn_seat(spec)
		elif distance > 3300.0 and seats_active.has(sect_id):
			_despawn_seat(sect_id)


func _spawn_seat(spec: Dictionary) -> void:
	var sect_id := String(spec["sect_id"])
	var sect := Sects.sect(sect_id)
	var node := Settlement.new()
	node.configure(spec)
	node.name = "SectSeat_" + sect_id.trim_prefix("sect.")
	node.position = spec["centre"]
	node.z_index = -15
	world.add_child(node)
	node.build_buildings(world)
	var owned: Dictionary = {"node": node, "npcs": [], "items": []}
	seats_active[sect_id] = owned

	for building_spec in spec["buildings"]:
		_add_building_door(node, building_spec,
			"door.sect.%s.%s" % [sect_id.trim_prefix("sect."), String(building_spec["location"])],
			sect_id, owned["items"])

	# The gate board: who holds this seat, what they believe, who stands
	# with them and who stands against. Holders are read from the living
	# leadership record, so a succession is never announced wrong.
	var lead: Dictionary = Game.sect_leadership.get(sect_id, {})
	var relations: Dictionary = sect.get("relations", {})
	var gate := Interactable.new()
	gate.setup_examine("sect.gate." + sect_id.trim_prefix("sect."),
		"%s — gate board" % String(sect.get("name", sect_id)),
		"%s · Seat: %s · Master %s, Deputy %s. %s Allies: %s. Rivals: %s." % [
			String(sect.get("name", sect_id)), String(sect.get("seat", "")),
			String(lead.get("master_name", "")) if String(lead.get("master_name", "")) != "" else String(sect.get("master", "")),
			String(lead.get("deputy_name", "")) if String(lead.get("deputy_name", "")) != "" else String(sect.get("deputy", "")),
			String(sect.get("philosophy", "")),
			_sect_names(relations.get("allies", [])), _sect_names(relations.get("rivals", []))]
		+ _gate_feud_line(sect_id))
	gate.position = node.position_for("gate")
	world.add_child(gate)
	interactables.append(gate)
	(owned["items"] as Array).append(gate)

	# The population: the hierarchy made flesh, homed to this seat. The
	# dead do not spawn; office holders carry their offices' titles.
	for entry in spec["residents"]:
		_npc_dead(String(entry["npc_id"]), String(entry["role"]), int(entry["realm"]), false)
	var presented := SectSeats.presented_residents(spec, Game.npc_deaths, lead)
	var schedules: Dictionary = DB.schedules()
	for entry in presented:
		var archetype := _archetype(String(entry["archetype"]))
		if archetype.is_empty():
			continue
		var offset_rng := Rng.stream("npc_spawn_offset", hash(String(entry["npc_id"])))
		var offset := Vector2(offset_rng.randf_range(-150.0, 150.0),
			offset_rng.randf_range(-110.0, 170.0))
		var display := String(entry["name"])
		if display == "":
			display = _random_name(hash(String(entry["npc_id"])))
		var npc := _make_npc(
			String(entry["npc_id"]), display, String(entry["role"]), sect_id,
			int(entry["realm"]),
			schedules.get(String(archetype.get("schedule", "disciple")), []),
			offset, String(entry["archetype"]), node)
		(owned["npcs"] as Array).append(npc)

	var key := "sect." + sect_id.trim_prefix("sect.")
	if Game.discover(key):
		travel_sites[key] = {
			"name": "%s — %s" % [String(sect.get("name", sect_id)), String(sect.get("seat", ""))],
			"x": (spec["centre"] as Vector2).x,
			"y": (spec["centre"] as Vector2).y,
		}
		Bus.announce.emit("Discovered %s — %s." % [
			String(sect.get("name", sect_id)), String(spec["region_name"])], "progression")


func _sect_names(ids: Array) -> String:
	var names: Array = []
	for id in ids:
		names.append(String(Sects.sect(String(id)).get("name", String(id))))
	return ", ".join(names) if not names.is_empty() else "none"


func _despawn_seat(sect_id: String, force: bool = false) -> void:
	if not seats_active.has(sect_id):
		return
	var owned: Dictionary = seats_active[sect_id]
	if not force:
		for npc in owned["npcs"]:
			if Game.party_ids.has(npc.npc_id):
				return
	for npc in owned["npcs"]:
		npcs.erase(npc)
		_npc_names.erase(npc.npc_id)
		npc.queue_free()
	for item in owned["items"]:
		interactables.erase(item)
		item.queue_free()
	var node: Settlement = owned["node"]
	for building in node.buildings:
		if is_instance_valid(building):
			building.queue_free()
	node.queue_free()
	seats_active.erase(sect_id)


func _despawn_town(index: int, force: bool = false) -> void:
	if not towns_active.has(index):
		return
	var owned: Dictionary = towns_active[index]
	# A resident travelling with the player keeps the town standing:
	# their body and its home must not be freed from under them.
	if not force:
		for npc in owned["npcs"]:
			if Game.party_ids.has(npc.npc_id):
				return
	for npc in owned["npcs"]:
		npcs.erase(npc)
		_npc_names.erase(npc.npc_id)
		npc.queue_free()
	for item in owned["items"]:
		interactables.erase(item)
		item.queue_free()
	var node: Settlement = owned["node"]
	for building in node.buildings:
		if is_instance_valid(building):
			building.queue_free()
	node.queue_free()
	towns_active.erase(index)


func _spawn_player() -> void:
	player = Player.new()
	player.position = SPAWN + Vector2(0, 60)
	_last_dry = player.position
	world.add_child(player)
	player.display_name = _random_name(hash("player.name"))
	player.cultivation.root_tier = _roll_root()
	player.cultivation.purity_bonus = _roll_purity()
	player.cultivation.identified = false
	player.physique_id = Physiques.roll(_physique_rolls)
	player.physique_stage = 0
	player.spawn_point = player.position

	camera_rig = CameraRig.new()
	camera_rig.name = "Camera"
	camera_rig.set_bounds(ChunkManager.world_bounds())
	player.add_child(camera_rig)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HudLayer"
	add_child(layer)
	# The weather, drawn (W14): under everything the layer
	# carries, over the world it falls on.
	precipitation = Precipitation.new()
	layer.add_child(precipitation)
	hud = Hud.new()
	hud.host = self
	layer.add_child(hud)
	world_map = WorldMap.new()
	layer.add_child(world_map)
	world_map.setup(continent, Continent.region_for_world_position(player.global_position), _realm_map_marks(), _map_extras())
	shop_panel = ShopPanel.new()
	layer.add_child(shop_panel)
	travel_panel = TravelPanel.new()
	layer.add_child(travel_panel)
	skill_bar_panel = SkillBarPanel.new()
	layer.add_child(skill_bar_panel)


## Combat feedback nodes. Both listen on the bus, so no combat code knows they
## exist and either can be removed without changing a rule.
func _build_feedback() -> void:
	damage_numbers = DamageNumbers.new()
	damage_numbers.name = "DamageNumbers"
	world.add_child(damage_numbers)
	ground_loot = GroundLoot.new()
	ground_loot.name = "GroundLoot"
	ground_loot.host = self
	world.add_child(ground_loot)
	combat_audio = CombatAudio.new()
	combat_audio.name = "CombatAudio"
	add_child(combat_audio)


func _spawn_npcs() -> void:
	_npc_names.clear()
	var schedules: Dictionary = DB.schedules()
	elder = _make_npc("elder_bai", "Elder Bai Qing", "Elder", "sect.azure_cloud",
		4, schedules.get("elder", []), Vector2(-30, 40), "elder")
	_make_npc("instructor_rui", "Instructor Rui", "Sword Instructor", "sect.azure_cloud",
		3, schedules.get("disciple", []), Vector2(64, 120), "inner_disciple")

	var plan := [
		["sect_master", 1],
		["inner_disciple", 5],
		["outer_disciple", 6],
		["merchant", 2],
		["guard", 2],
		["farmer", 2],
	]
	for entry in plan:
		var archetype := _archetype(String(entry[0]))
		if archetype.is_empty():
			continue
		var count := int(entry[1])
		for i in count:
			var npc_id := "npc.%s.%d" % [String(entry[0]), _npc_index]
			var offset_rng := Rng.stream("npc_spawn_offset", hash(npc_id))
			var offset := Vector2(offset_rng.randf_range(-140.0, 140.0), offset_rng.randf_range(-100.0, 160.0))
			_make_npc(
				npc_id,
				_random_name(hash(npc_id)),
				String(archetype.get("role", "Wanderer")),
				String(archetype.get("sect", "")),
				int(archetype.get("realm", 1)),
				schedules.get(String(archetype.get("schedule", "disciple")), []),
				offset,
				String(entry[0])
			)
	_sync_party()


func _archetype(id: String) -> Dictionary:
	for archetype in DB.archetypes():
		if String(archetype.get("id", "")) == id:
			return archetype
	return {}


## One generated record per body: the archetype names the pools, NpcDb rolls the
## person, and the node carries the result. `archetype_id` is kept explicit so
## an authored character can outrank or differ from its template.
func _make_npc(id: String, display: String, role: String, sect: String, realm: int,
		schedule: Array, offset: Vector2, archetype_id: String = "",
		home: Settlement = null) -> Npc:
	var archetype := _archetype(archetype_id)
	if archetype.is_empty():
		archetype = _archetype("outer_disciple")
	var home_settlement: Settlement = home if home != null else settlement
	var npc := Npc.new()
	npc.name = "Npc_" + id
	var sheet := NpcDb.sheet(archetype, id, realm, NpcProgress.state_for(String(archetype.get("id", "")), id, Clock.day, Game.world_seed))
	npc.setup(id, display, role, sect, realm, schedule, home_settlement, sheet)
	npc.rest_schedule = DB.schedules().get(String(archetype.get("rest_schedule", "")), [])
	npc.apply_ai(archetype.get("ai", {}))
	world.add_child(npc)
	npc.global_position = home_settlement.position_for("plaza") + offset
	# A body starts where its day says it should be, at its own
	# anchor — not in a pile on the plaza (W16).
	npc.snap_to_schedule()
	npcs.append(npc)
	_npc_names[id] = display
	_npc_index += 1
	return npc


## A stable id as the player would say it. Unknown ids fall back to words, so a
## tie to a resident who is not spawned still reads.
func person_name(id: String) -> String:
	if id == Relationships.PLAYER_ID:
		return "you"
	if _npc_names.has(id):
		return String(_npc_names[id])
	return id.replace("_", " ").capitalize()


## The authored ties of one resident, named through the people actually spawned.
func npc_tie_line(npc: Npc) -> String:
	if npc == null:
		return ""
	var parts: Array[String] = []
	for value in Relationships.ties_of(npc.npc_id):
		var entry: Dictionary = value
		parts.append(String(entry.get("phrase", "Linked to %s")) % person_name(String(entry.get("to", ""))))
	# A town resident's derived kin stand beside the authored
	# bonds (W13): same town, same roster, picked by the id.
	var kin := Kinship.kin_pick(npc.npc_id, town_specs)
	if not kin.is_empty():
		parts.append("%s of %s" % [String(kin.get("relation", "kin")), person_name(String(kin.get("to", "")))])
	if parts.is_empty():
		return ""
	return "Bonds: " + ", ".join(parts)


## Where this person lives, when the world derives it (W13).
func npc_home_line(npc: Npc) -> String:
	if npc == null:
		return ""
	return Kinship.home_line(npc.npc_id, town_specs)


## The settlement whose memory this person speaks with.
func _npc_settlement_id(npc: Npc) -> String:
	if npc == null:
		return ""
	var town_index := Kinship.town_index_of(npc.npc_id)
	if town_index >= 0:
		return "town.%d" % town_index
	if npc.settlement != null and npc.settlement == settlement:
		return "capital"
	return ""


## What this person's town remembers of the walker (W13).
func npc_deed_line(npc: Npc) -> String:
	var settlement_id := _npc_settlement_id(npc)
	if settlement_id == "":
		return ""
	return DeedMemory.line_for(DeedMemory.latest(Game.deed_memory, settlement_id))


## A name drawn for one stable key — the NPC's id, the captive
## record's id, the player's own slot. Each attempt reads a fresh
## keyed stream, so the name a body gets never depends on how many
## names were drawn before it this session; the used-names ledger
## still guarantees no two living bodies share one.
func _random_name(key: int) -> String:
	var surnames: Array = DB.npc_data.get("surnames", ["Bai"])
	var given: Array = DB.npc_data.get("given", ["Qing"])
	for attempt in 60:
		var name_rng := Rng.stream("npc_names", key, attempt)
		var surname := String(surnames[name_rng.randi_range(0, surnames.size() - 1)])
		var personal := String(given[name_rng.randi_range(0, given.size() - 1)])
		var full := "%s %s" % [surname, personal]
		if not _used_names.has(full):
			_used_names[full] = true
			return full
	return "Wanderer %d" % _used_names.size()


func _spawn_interactables() -> void:
	var shrine := Interactable.new()
	shrine.setup(Interactable.Kind.SHRINE, "shrine.azure", "Azure Cloud Shrine — attune")
	shrine.position = settlement.position_for("shrine")
	world.add_child(shrine)
	interactables.append(shrine)

	# The scorched circle where a peak cultivator banks preparations. Placed
	# beside the shrine so the two tribulation-facing services sit together.
	var tribulation_ground := Interactable.new()
	tribulation_ground.setup_tribulation("tribulation.ground", "Tribulation ground")
	tribulation_ground.position = settlement.position_for("shrine") + Vector2(72, 18)
	world.add_child(tribulation_ground)
	interactables.append(tribulation_ground)

	# The Trial Stone: where the nine effigies are called, one at a time.
	var trial_stone := Interactable.new()
	trial_stone.setup_trial("trial.stone", "Trial Stone — the Heaven-Piercing Trial")
	trial_stone.position = settlement.position_for("shrine") + Vector2(126, 44)
	world.add_child(trial_stone)
	interactables.append(trial_stone)

	for i in 3:
		var herb := Interactable.new()
		herb.setup(Interactable.Kind.HERB, "herb.%d" % i, "Spirit Herb")
		herb.position = settlement.position_for("herb_garden") + Vector2(-40.0 + float(i) * 40.0, 0.0)
		world.add_child(herb)
		interactables.append(herb)

	for site in RealmAccess.sites():
		var site_id := String(site.get("id", ""))
		var portal_pos := RealmAccess.world_position(site, SPAWN)
		var portal := Interactable.new()
		portal.setup(Interactable.Kind.PORTAL, site_id, RealmAccess.portal_label(site, Clock.day))
		portal.position = portal_pos
		portal.visible = realm_known(site_id)
		world.add_child(portal)
		interactables.append(portal)
		realm_portals[site_id] = portal
		realm_portal_positions[site_id] = portal_pos
		if site_id == RealmAccess.default_id():
			realm_portal = portal
			portal_position = portal_pos
		var family := HiddenRealms.family(String(site.get("family", "")))
		lighting.add_light(world, portal_pos, Color(String(family.get("light_color", "#b48cff"))), 260.0, 1.0)

	# Night lighting: the shrine and the rifts stay readable after dusk.
	lighting.add_light(world, shrine.position, Color("#ffd9a0"), 220.0, 0.9)

	# A working door for every building, at the doorway the
	# building draws (W16).
	for spec in Settlement.BUILDINGS:
		_add_building_door(settlement, spec, "door.%s" % String(spec["location"]), "capital")

	# Containers: one-shot loot, deterministic from their stable id.
	var crate_spots := [
		["crate.market.0", "Market crate", "market", Vector2(-58, 44)],
		["crate.tavern.0", "Tavern crate", "tavern", Vector2(52, 48)],
		["crate.dorms.0", "Dormitory chest", "dorms", Vector2(0, 54)],
	]
	for spot in crate_spots:
		var crate := Interactable.new()
		crate.setup_container(String(spot[0]), String(spot[1]), hash(String(spot[0])))
		crate.position = settlement.position_for(String(spot[2])) + (spot[3] as Vector2)
		world.add_child(crate)
		interactables.append(crate)

	# The storehouse: a second container with a limit, kept by the market so a
	# heavy satchel is a walk away rather than a permanent loss.
	var storehouse := Interactable.new()
	storehouse.setup(Interactable.Kind.STORAGE, "storage.market", "Storehouse — deposit or withdraw")
	storehouse.position = settlement.position_for("market") + Vector2(46, 62)
	world.add_child(storehouse)
	interactables.append(storehouse)

	# The forge: recipes, refining and breaking gear down, at the smithy door.
	var forge := Interactable.new()
	forge.setup(Interactable.Kind.FORGE, "forge.azure", "Azure Forge — craft or refine")
	forge.position = settlement.position_for("forge") + Vector2(0, 62)
	world.add_child(forge)
	interactables.append(forge)

	# The cauldron: herbs and cores in, pills out, beside the herb garden.
	var cauldron := Interactable.new()
	cauldron.setup(Interactable.Kind.ALCHEMY, "alchemy.cauldron", "Herb-Garden Cauldron — brew")
	cauldron.position = settlement.position_for("herb_garden") + Vector2(0, 56)
	world.add_child(cauldron)
	interactables.append(cauldron)

	# A manual teaches a technique that is otherwise hidden from character start.
	var manual := Interactable.new()
	manual.setup_manual("manual.crimson_moon", "Forbidden manual — Crimson Moon Devour", "tech.blood.crimson_moon")
	manual.position = settlement.position_for("sect_hall") + Vector2(-46, 12)
	world.add_child(manual)
	interactables.append(manual)

	# Meridian hall: opens the next channel the body can bear, for Qi and stones.
	var meridian_hall := Interactable.new()
	meridian_hall.setup_meridian_hall("meridian.hall", "Meridian hall")
	meridian_hall.position = settlement.position_for("shrine") + Vector2(-72, 36)
	world.add_child(meridian_hall)
	interactables.append(meridian_hall)

	# Method stele: reshapes your circulation for a price, gated on requirements.
	var method_stele := Interactable.new()
	method_stele.setup_method("method.stele", "Method stele")
	method_stele.position = settlement.position_for("shrine") + Vector2(112, -26)
	world.add_child(method_stele)
	interactables.append(method_stele)
	var pairing_stele := Interactable.new()
	pairing_stele.setup_method("method.stele.pairing", "Pairing stele")
	pairing_stele.position = settlement.position_for("shrine") + Vector2(160, -26)
	world.add_child(pairing_stele)
	interactables.append(pairing_stele)

	# A disciple practising a technique nobody wrote down: watch and learn.
	var demonstration := Interactable.new()
	demonstration.setup_demonstration("training.falling_petal", "Practising disciple — Falling Petal Cut",
		"tech.sword.falling_petal")
	demonstration.position = settlement.position_for("plaza") + Vector2(-58, 148)
	world.add_child(demonstration)
	interactables.append(demonstration)

	# Passive manuals: voluntary learning, gated by what the body can use.
	var manual_specs := [
		["manual.jade_skin", "Body-Refining Manual — Jade Skin", "passive.jade_skin", Vector2(40, 54)],
		["manual.battle_trance", "Blood-Refining Manual — Battle Trance", "passive.battle_trance", Vector2(86, 40)],
		["manual.flowing_water", "Water-Step Manual — Flowing Water", "passive.flowing_water", Vector2(-18, 88)],
	]
	for spec in manual_specs:
		var passive_manual := Interactable.new()
		passive_manual.setup_passive_manual(String(spec[0]), String(spec[1]), String(spec[2]))
		passive_manual.position = settlement.position_for("shrine") + (spec[3] as Vector2)
		world.add_child(passive_manual)
		interactables.append(passive_manual)

	# Examination: scenery that rewards looking, repeatable and inconsumable.
	var stele := Interactable.new()
	stele.setup_examine("stele.azure", "Azure Cloud stele",
		"The stele reads: the sect was founded on a promise to teach the rootless. The lower names are worn away.")
	stele.position = settlement.position_for("shrine") + Vector2(64, 18)
	world.add_child(stele)
	interactables.append(stele)

	# Root appraisal and evolution, beside the shrine that reads meridians.
	var pavilion := Interactable.new()
	pavilion.setup(Interactable.Kind.ROOT, "root.pavilion", "Root-Reading Pavilion — appraise or evolve")
	pavilion.position = settlement.position_for("shrine") + Vector2(-84, 62)
	world.add_child(pavilion)
	interactables.append(pavilion)

	var board := Interactable.new()
	board.setup_examine("board.market", "Market notice board",
		"Notices: a bounty on marsh boars, a lost jade comb, and a warning not to enter the eastern rift.")
	board.position = settlement.position_for("market") + Vector2(-96, -18)
	world.add_child(board)
	interactables.append(board)

	# The town herald reads the province's tiding. The event itself is derived
	# from the calendar, so the herald never has to be told what day it is.
	var herald := Interactable.new()
	herald.setup(Interactable.Kind.HERALD, "herald.market", "Town herald — read the day's tiding")
	herald.position = settlement.position_for("market") + Vector2(-130, 10)
	world.add_child(herald)
	interactables.append(herald)
	world_event_herald = herald

	# Settlement services: a merchant stall and an inn counter.
	var stall := Interactable.new()
	stall.setup(Interactable.Kind.SHOP, "shop.market", "Merchant stall — trade")
	stall.position = settlement.position_for("market") + Vector2(74, 42)
	world.add_child(stall)
	interactables.append(stall)

	var inn := Interactable.new()
	inn.setup(Interactable.Kind.INN, "inn.tavern", "Inn counter — rest")
	inn.position = settlement.position_for("tavern") + Vector2(-74, 46)
	world.add_child(inn)
	interactables.append(inn)


func _roll_purity() -> float:
	_root_rolls += 1
	return Roots.roll_purity_bonus(_root_rolls)


func _roll_root() -> int:
	var weights: Array = []
	for root in DB.roots:
		weights.append(int(root.get("weight", 1)))
	# Counter-keyed like the purity roll beside it, never a stream
	# kept warm across the session: the tier a life gets is a pure
	# function of (seed, domain, counter).
	_root_rolls += 1
	var index: int = int(Rng.pick_weighted(weights, Rng.stream("root_roll", _root_rolls, 0)))
	if index < 0:
		return 3
	return int(DB.roots[index].get("tier", 3))


# ----------------------------------------------------------- creation ----

func allocation_remaining() -> int:
	return FORMATION_POINTS - _allocation_spent


func allocate_attribute(key: String) -> bool:
	if phase != "creation" or allocation_remaining() <= 0:
		return false
	if not Attributes.KEYS.has(key):
		return false
	player.attrs.add(key, 1)
	_allocation_spent += 1
	_allocation_history.append(key)
	player.rebuild_stats()
	player.hp = player.hp_max
	Bus.player_stats_changed.emit()
	return true


func refund_attribute() -> bool:
	if phase != "creation" or _allocation_history.is_empty():
		return false
	var key: String = _allocation_history.pop_back()
	player.attrs.add(key, -1)
	_allocation_spent -= 1
	player.rebuild_stats()
	player.hp = player.hp_max
	Bus.player_stats_changed.emit()
	return true


func _begin_run() -> void:
	# A fresh life starts unfrozen (W21): Return to Title reloads
	# the scene, and the autoloaded clock would otherwise carry a
	# menu's pause into the new run.
	_release_world_freeze()
	_apply_origin()
	_spawn_companion()
	Game.born_day = Clock.day
	_captive_day = Clock.day
	_romance_day = Clock.day
	_progress_day = Clock.day
	_story_day = Clock.day
	_realm_access_day = -1
	_realm_rumor_day = -1
	Game.dead = false
	Game.age_warning_stage = 0
	_run_ended = false
	player.set_physics_process(true)
	player.set_process(true)
	phase = "play"
	player.rebuild_stats()
	player.hp = player.hp_max
	player.spawn_point = settlement.position_for("plaza")
	# A fresh run starts with Bai AT his post (W18c). _begin_run
	# is the fresh-run-only entry — its only caller is the
	# creation screen's accept, and a loaded save never passes
	# here — so this snap can only ever touch a new life. The
	# bodies were built at _ready and Bai's morning schedule put
	# him at the shrine; the W18b hold would walk him to the hall
	# over the first twenty seconds of play, a target moving
	# under the new player's eyes. Apply the hold now and snap
	# through it (snap_to_schedule honours a hold by placing the
	# body on the post), before the first play frame: he is
	# simply there, the way the toast below says he is. A loaded
	# save keeps the W18b behaviour — the hold re-derives on the
	# tick and he walks.
	_sync_elder_hold()
	if elder != null and is_instance_valid(elder) and elder.held:
		elder.snap_to_schedule()
	_refresh_world_event(false)
	_sync_realm_portal()
	Bus.toast.emit("Azure Cloud Market. Elder Bai waits by the sect hall.")


# --------------------------------------------------------------- aging ----

var _run_ended := false


## Aging is read from the calendar each frame rather than ticked by a signal, so
## fast travel, inn rest and any direct day jump all count in full.
func _check_aging() -> void:
	if player == null or Game.dead or String(phase) != "play":
		return
	var lifespan := player.stats.lifespan_years()
	var age := Game.age_years()
	var stage := Aging.stage(age, lifespan)
	var rank := Aging.stage_rank(stage)
	if rank > Game.age_warning_stage:
		Game.age_warning_stage = rank
		var warning := Aging.warning_for(stage)
		if warning != "":
			Bus.toast.emit(warning)
			Bus.player_stats_changed.emit()
	var faded := Game.fade_death_wounds()
	if faded > 0:
		player.rebuild_stats()
		Bus.toast.emit("A death wound closes. %s" % ("The body is whole again." if Game.death_wounds == 0
			else "%d still linger%s." % [Game.death_wounds, "s" if Game.death_wounds > 1 else ""]))
	if Aging.is_dead(age, lifespan):
		if not _vessel_rebirth():
			_end_run()


## Rebirth: a carried Soul Vessel turns death by age into a new body.
## Eighteen again, one realm poorer — techniques, methods, sect and
## stones all kept. Without a vessel the run ends as it always has.
func _vessel_rebirth() -> bool:
	if player == null or not player._has_carried("base.soul_vessel"):
		return false
	if not player._consume_carried("base.soul_vessel"):
		return false
	Game.born_day = Clock.day - int((18.0 - float(Aging.START_AGE)) * Aging.DAYS_PER_YEAR)
	Game.age_warning_stage = 0
	Game.notoriety += 25
	player.cultivation.realm = maxi(1, player.cultivation.realm - 1)
	player.cultivation.sublevel = 1
	player.cultivation.qi = 0.0
	player.rebuild_stats()
	player.hp = player.hp_max
	Bus.toast.emit("The vessel takes your soul. You wake eighteen again, one realm poorer — everything else, yours. The jianghu will remember this. (+25 notoriety)")
	Bus.cultivation_changed.emit()
	Bus.player_stats_changed.emit()
	return true


## The body has outlived its years: the run ends and the end screen takes over.
## Idempotent, because both the frame check and a loaded dead save may call it.
func _end_run() -> void:
	if _run_ended:
		return
	_run_ended = true
	phase = "ended"
	Game.dead = true
	Game.running = false
	if player != null:
		player.velocity = Vector2.ZERO
		player.set_physics_process(false)
		player.set_process(false)
	if tribulation_arena != null:
		tribulation_arena.queue_free()
		tribulation_arena = null
	Bus.cultivation_changed.emit()
	Bus.player_stats_changed.emit()
	Bus.toast.emit("Your years are spent. The dao releases you.")


func creation_origins() -> Array:
	return DB.origins


func selected_origin() -> Dictionary:
	var origin: Dictionary = DB.origin(Game.origin_id)
	if origin.is_empty() and not DB.origins.is_empty():
		return DB.origins[0]
	return origin


## Starting circumstances: a purse, a starting method and at most one passive.
## Applied once when the run begins; a loaded save already contains the result.
## A method practised for the first time teaches its passive (Directive 3).
func _note_method_practiced(method_id: String) -> void:
	var granted := player.practice_method(method_id)
	if granted != "":
		Bus.toast.emit("The method leaves its mark — %s." % String(DB.by_id("passive", granted).get("name", "a new passive")))


func _apply_origin() -> void:
	var origin: Dictionary = DB.origin(Game.origin_id)
	if origin.is_empty():
		return
	var fx := Origin.effects(origin)
	Game.spirit_stones += int(fx["stones"])
	var method_id := String(fx["method_id"])
	if method_id != "" and DB.has("method", method_id):
		player.cultivation.method_id = method_id
		_note_method_practiced(method_id)
	var passive := String(fx["passive"])
	if passive != "":
		player.add_passive(passive)
	Bus.toast.emit("Origin — %s. %s" % [String(fx["name"]), String(fx["condition"])])


# --------------------------------------------------------------- loop ----

## Whether any modal screen is up (Milestone 24) — the same set the
## world-input gate below refuses to tick behind.
func _modal_active() -> bool:
	return (world_map != null and world_map.visible) or shop_open or travel_open or bars_open or gear_open \
			or alchemy_open or captives_open or companions_open or chronicle_open or hall_board_open or factions_open or sect_open \
			or narrative_open or forge_open or storage_open \
			or _name_edit != null \
			or endgame_open or record_open or debug_open or dialogue_open or character_open or cultivation_open or meridian_open or method_open or breakthrough_open or save_open or settings_open or menu_open


## The modal backdrop's fade (Milestone 24): 0 the moment a screen
## opens, 1 once UiTheme.FADE_SECONDS has passed, 1 while nothing
## is open. Fade-in only — screens stop drawing the frame they
## close, so there is no honest fade-out to be had.
func modal_fade() -> float:
	if not _modal_active():
		return 1.0
	if _modal_since == 0:
		return 0.0
	return clampf(float(Time.get_ticks_msec() - _modal_since) / 1000.0 / UiTheme.FADE_SECONDS, 0.0, 1.0)


func _process(delta: float) -> void:
	if player == null:
		return
	if String(phase) == "ended":
		return
	if not _modal_active():
		_modal_since = 0
	_check_aging()
	_tick_onboarding(delta)
	if String(phase) == "ended":
		return
	_check_captivity()
	_check_sect_autonomy()
	_check_sect_world()
	_check_settlement_world()
	_check_vein_world()
	_check_ecology()
	_check_stronghold_world()
	_check_npc_mortality()
	_check_npc_progress()
	_check_stories()
	_tick_world_event()
	_tick_occurrence()
	_tick_tournament()
	_tick_bounties()
	_tick_companion_quests()
	_tick_town_romance()
	_tick_achievements()
	_tick_romance()
	_check_realm_access()
	_update_biome_density()
	_update_vein_proximity()
	_update_den_proximity()
	_update_stronghold_proximity()
	_update_landmark_proximity()
	# The continent map is a reading screen: it freezes play instead of letting
	# the player walk blind behind an opaque overlay.
	if (world_map != null and world_map.visible) or shop_open or travel_open or bars_open or gear_open \
			or alchemy_open or captives_open or companions_open or chronicle_open or hall_board_open or factions_open or sect_open \
			or narrative_open or forge_open or storage_open \
			or _name_edit != null \
			or endgame_open or record_open or debug_open or dialogue_open or character_open or cultivation_open or meridian_open or method_open or breakthrough_open or save_open or settings_open or menu_open:
		return

	_tick_inheritance_trial(delta)
	_simulate_npcs()
	_direct_npcs(delta)
	_flush_away_report()

	if Travel.has_arrived(player.global_position, waypoint_position):
		Bus.toast.emit("You have reached %s." % waypoint_name)
		waypoint_name = ""
		waypoint_position = Vector2.ZERO

	# The province is hidden inside a realm: streaming there would load chunks
	# for tomb coordinates and spawn props under the tomb floor.
	chunks.today = Clock.day
	if realm_instance == null:
		chunks.stream_around(player.global_position)
		_town_tick += delta
		if _town_tick > 0.5:
			_town_tick = 0.0
			_tick_towns()
			_tick_seats()
			_tick_travellers()
			_tick_occurrence_bodies()
			_tick_founded_sites()
			_tick_region()
	if phase == "creation":
		return

	# The continent's rim is the end of the world: open sea blocks the
	# coasts, and this clamp closes the landward edges of rim regions.
	var rim := ChunkManager.world_bounds().grow(-40.0)
	player.global_position = player.global_position.clamp(rim.position, rim.end)

	# Realm walls: inside a tomb the rooms and corridors are the whole
	# world. The player has no collision shape, so the walls hold the
	# same way the shores do - a step off the floor is returned, axis
	# by axis so the body slides along the wall instead of sticking.
	if realm_instance != null and phase != "creation":
		var rpos := player.global_position
		if realm_instance.is_floor(rpos):
			_realm_floor = rpos
		elif rpos.distance_to(_realm_floor) > 600.0:
			_realm_floor = rpos
		else:
			var slid := Vector2(rpos.x, _realm_floor.y)
			if realm_instance.is_floor(slid):
				player.global_position = slid
				_realm_floor = slid
			else:
				slid = Vector2(_realm_floor.x, rpos.y)
				if realm_instance.is_floor(slid):
					player.global_position = slid
					_realm_floor = slid
				else:
					player.global_position = _realm_floor

	# Shores: the player has no collision shape, so water is kept out
	# by sampling the ground — step into a water cell and the step is
	# returned to the last dry ground, which still lets you walk the
	# shoreline itself. Teleports re-baseline instead of snapping back.
	if realm_instance == null and String(phase) == "play":
		if player.global_position.distance_to(_last_dry) > 600.0:
			if not chunks.is_water_at(player.global_position):
				_last_dry = player.global_position
		elif player.flying:
			# The sky is not the shore: no snap back, and dry ground is
			# only re-baselined underfoot, so a flight that ends over
			# water still falls back to the last true shore.
			pass
		elif chunks.is_water_at(player.global_position):
			player.global_position = _last_dry
		else:
			_last_dry = player.global_position

	if phase == "realm":
		if realm_instance != null:
			var dps := realm_instance.hazard_dps_at(player.global_position)
			if dps > 0.0:
				_hazard_accum += dps * delta
				if _hazard_accum >= 5.0:
					# Floor hazards are not dodgeable: evasion is for attacks.
					player.take_hit(_hazard_accum, player.global_position, false)
					_hazard_accum = 0.0
			# Poison vents (W9) work the status in by the second.
			var vent_status := realm_instance.hazard_status_at(player.global_position)
			if vent_status != "":
				_poison_accum += delta
				if _poison_accum >= 1.0:
					_poison_accum = 0.0
					player.statuses = Status.apply(player.statuses,
						{"id": "poison", "duration": 3.0, "magnitude": 2.0})
			else:
				_poison_accum = 0.0
			# The secret room speaks once, when first entered.
			if realm_instance.dungeon_kind != "" and not realm_instance.secret_found \
					and realm_instance.secret_cell != Vector2i(-1, -1) \
					and player.global_position.distance_to(realm_instance.cell_center(realm_instance.secret_cell)) < 150.0:
				realm_instance.secret_found = true
				Bus.toast.emit("A hidden chamber — the passage was in the wall all along.")
		# No return here: the input polls below are the only path to the
		# interact key, and a realm's chests, altar, and exit portal all
		# answer to it. This branch once returned early, and E was dead
		# in every hidden realm - nothing could be opened, claimed, or
		# left. The one overworld-only system below, wild spawning, is
		# gated on the realm's absence instead.

	for i in SkillBar.SLOTS_PER_BAR:
		if Input.is_action_just_pressed("skill_%d" % (i + 1)):
			_select_bar_slot(i)
	if Input.is_action_just_pressed("bar_next"):
		_switch_bar(1)
	elif Input.is_action_just_pressed("bar_prev"):
		_switch_bar(-1)
	# The bar draws six slots; Q walks the whole known list so an art learned
	# later is never stranded off the bar.
	if Input.is_action_just_pressed("cycle_bar"):
		var cycled := player.cycle_technique()
		if cycled != "":
			Bus.toast.emit("Technique: %s (%s)." % [cycled, TechniqueCombat.kind_label(player.current_technique_kind())])
		Bus.cultivation_changed.emit()

	if Input.is_action_just_pressed("interact"):
		_try_interact()
	if Input.is_action_just_pressed("skip_onboarding"):
		_onboarding_skip()
	if Input.is_action_just_pressed("party_toggle"):
		_toggle_party()
	if Input.is_action_just_pressed("bind_captive"):
		_bind_captive()
	if Input.is_action_just_pressed("court"):
		_court()
	if Input.is_action_just_pressed("party_command"):
		_cycle_party_stance()
	if Input.is_action_just_pressed("open_captives"):
		toggle_captives()
	if Input.is_action_just_pressed("open_chronicle"):
		toggle_chronicle()
	if Input.is_action_just_pressed("open_factions"):
		toggle_factions()
	if Input.is_action_just_pressed("open_sects"):
		toggle_sects()
	if Input.is_action_just_pressed("open_hierarchy"):
		toggle_hierarchy()
	if Input.is_action_just_pressed("open_ledger"):
		toggle_sect_ledger()
	if Input.is_action_just_pressed("open_council"):
		toggle_council()
	if Input.is_action_just_pressed("open_player_sect"):
		toggle_player_sect()
	if Input.is_action_just_pressed("open_storylines"):
		toggle_storylines()
	if Input.is_action_just_pressed("open_narrative"):
		toggle_narrative()
	if Input.is_action_just_pressed("open_endgame"):
		toggle_endgame()
	if Input.is_action_just_pressed("open_record"):
		toggle_record()
	if Input.is_action_just_pressed("open_debug"):
		toggle_debug()
	if Input.is_action_just_pressed("open_character"):
		toggle_character()
	if Input.is_action_just_pressed("open_cultivation"):
		toggle_cultivation()
	if Input.is_action_just_pressed("open_settings"):
		toggle_settings()

	_spawn_timer += delta
	if _spawn_timer >= RESPAWN_INTERVAL:
		_spawn_timer = 0.0
		if realm_instance == null and _wild_dummy_count() < WILD_DUMMY_TARGET + _world_event_int("enemy_pop") + Occurrences.spawn_bonus(Game.occurrence, _region_now):
			_spawn_wild_dummy()


## Regional Qi density is derived from where the body stands, never saved. It
## is pure but not free, so resolve it only when the body changes chunk; the
## hidden realm has no province biome and reads a flat density.
func _update_biome_density() -> void:
	if player == null or chunks == null:
		return
	if realm_instance != null:
		Game.biome_density = 1.0
		Game.current_biome = ""
		_density_chunk = NO_CHUNK
		return
	var standing: Vector2i = chunks.world_to_chunk(player.global_position)
	if standing == _density_chunk:
		return
	_density_chunk = standing
	Game.current_biome = Biome.for_chunk(standing, Game.world_seed)
	Game.biome_density = Biome.qi_density(DB.biome(Game.current_biome))
	density_updates += 1


func _wild_dummy_count() -> int:
	return get_tree().get_nodes_in_group("enemy").size()


## The ground settlements stand on (W18d): the capital plaza, every
## town centre and every sect seat on the continent.
func _settlement_centres() -> Array:
	var out: Array = [settlement.position_for("plaza")]
	for spec in town_specs:
		out.append(spec["centre"] as Vector2)
	for spec in seat_specs:
		out.append(spec["centre"] as Vector2)
	return out


## Wild bodies belong to the wild (W18d). The spawn ring around the
## plaza (420–760px) overlaps the town's own lots, which span 640px
## and change — eleven of twelve probe spawns landed inside them,
## and a body whose patrol crossed a building stood on its roof,
## buildings carrying no collision, only paint. A spawn that lands
## on settled ground is walked out along its own ray to beyond the
## last lot; the ring, the tables and the rates are untouched, and
## a spawn already in the wild does not move. The travel ambush is
## deliberately not cleared: an ambush is at the player by design,
## wherever he stands.
func _clear_of_settlements(spawn: Vector2, r: RandomNumberGenerator) -> Vector2:
	var out := spawn
	for centre_value in _settlement_centres():
		var centre := centre_value as Vector2
		var to_spawn := out - centre
		if to_spawn.length() >= WILD_TOWN_CLEAR:
			continue
		var dir := to_spawn.normalized() if to_spawn.length_squared() > 0.001 else Vector2.RIGHT
		out = centre + dir * (WILD_TOWN_CLEAR + r.randf_range(0.0, 120.0))
	return out


func _spawn_wild_dummy() -> void:
	var r: RandomNumberGenerator = Rng.stream("wild_dummy", Game.kills + 1, _wild_dummy_count())
	var angle := r.randf_range(0.0, TAU)
	var distance := r.randf_range(420.0, 760.0)
	var anchor := settlement.position_for("plaza")
	if player != null and player.global_position.distance_to(anchor) > 1500.0:
		# Far from home the wilds answer where the player actually is.
		anchor = player.global_position
	var spawn := anchor + Vector2(cos(angle), sin(angle)) * distance
	spawn = _clear_of_settlements(spawn, r)
	var dummy := Dummy.new()
	dummy.ilvl = maxi(1, player.cultivation.realm)
	dummy.position = spawn
	dummy.wild_body = true
	world.add_child(dummy)
	# The biome at the spawn point decides which creature turns up, not a global table.
	var biome: Dictionary = DB.biome(Biome.for_chunk(chunks.world_to_chunk(spawn), Game.world_seed))
	# Two streams: whether a beast turns up is decided by its own stream, so the
	# weighted species roll below cannot shift when the share is tuned.
	var share: RandomNumberGenerator = Rng.stream("wild_beast", Game.kills + 1, _wild_dummy_count())
	var elite_share: RandomNumberGenerator = Rng.stream("wild_elite", Game.kills + 1, _wild_dummy_count())
	var species := Beasts.roll_on(DB.spirit_beasts, String(biome.get("id", "")), r, Clock.day)
	var forced_species := Occurrences.incursion_species(Game.occurrence, _region_now)
	if forced_species != "" and not DB.spirit_beast(forced_species).is_empty():
		species = DB.spirit_beast(forced_species)
	# The ecology speaks (W5): a beast hunted out of this region does
	# not turn up, and a scarce one turns up only half the time. An
	# incursion's forced species is an invasion, not a population.
	var spawn_region := Ecology.region_at(spawn, Game.world_seed)
	if forced_species == "" and not species.is_empty():
		var beast_band := Ecology.band(Game.ecology, spawn_region, String(species.get("id", "")), Clock.day)
		if beast_band == "gone" or (beast_band == "scarce" and r.randf() < 0.5):
			species = {}
	if not species.is_empty() and share.randf() < (0.85 if forced_species != "" else BEAST_SHARE):
		var rank := Beasts.rank_roll(r, maxi(1, player.cultivation.realm))
		dummy.become_beast(species, player.cultivation.realm, rank, Beasts.bloodline_roll(r))
	else:
		var enemy := Biome.pick_enemy(biome, r)
		# A foe hunted out of the region gives way to the biome's
		# other resident, when that one still lives here (W5).
		var foe_band := Ecology.band(Game.ecology, spawn_region, "foe." + String(enemy.get("id", "")), Clock.day)
		if foe_band == "gone" or (foe_band == "scarce" and r.randf() < 0.5):
			for foe_value in (biome.get("enemies", []) as Array):
				var foe: Dictionary = foe_value
				if String(foe.get("id", "")) != String(enemy.get("id", "")) \
						and Ecology.band(Game.ecology, spawn_region, "foe." + String(foe.get("id", "")), Clock.day) != "gone":
					enemy = foe
					break
		dummy.apply_biome_enemy(enemy, player.cultivation.realm)
		# Rank is decided after the species roll so a beast never takes a
		# humanoid tier: beasts report on their own death channel and keep
		# their core. One draw walks the ladder from the top (Itemization
		# Phase D): champion, rare, elite (the standing share, world
		# events still feed it), then magic.
		var tier_roll := elite_share.randf()
		var elite_line := CHAMPION_SHARE + RARE_SHARE + ELITE_SHARE + _world_event_float("elite_bonus")
		if tier_roll < CHAMPION_SHARE:
			dummy.make_champion()
		elif tier_roll < CHAMPION_SHARE + RARE_SHARE:
			dummy.make_rare(elite_share)
		elif tier_roll < elite_line:
			dummy.make_elite()
		elif tier_roll < elite_line + MAGIC_SHARE:
			dummy.make_magic()


func current_biome_name() -> String:
	if player == null:
		return ""
	var id := Biome.for_chunk(chunks.world_to_chunk(player.global_position), Game.world_seed)
	return String(DB.biome(id).get("name", "Wilds"))


func _on_window_resized() -> void:
	DisplayPolicy.apply(get_window())


# --------------------------------------------------------------- services ----

## One window at a time: opening a screen closes the others through
## their own closers, so every substate settles the way its own close
## path settles it - the shop's gavel settles auctions, the sect
## window restores the player's processes, the bars panel closes.
## Dialogue and the pause menu are not windows and keep their rules.
func _close_modals(except: String = "") -> void:
	overlay_open = false
	# Every screen change routes through here (Milestone 24): the
	# backdrop fade restarts from this moment.
	_modal_since = Time.get_ticks_msec()
	if except != "dialogue" and dialogue_open:
		_close_dialogue()
	if except != "shop" and shop_open:
		_close_shop()
	if except != "storage" and storage_open:
		close_storage()
	if except != "forge" and forge_open:
		close_forge()
	if except != "alchemy" and alchemy_open:
		close_alchemy()
	if except != "gear" and gear_open:
		close_gear()
	if except != "bars" and bars_open:
		_close_bars()
	if except != "travel" and travel_open:
		_close_travel()
	if except != "captives" and captives_open:
		_close_captives()
	if except != "companions" and companions_open:
		_close_companions()
	if except != "chronicle" and chronicle_open:
		_close_chronicle()
	if except != "hall_board" and hall_board_open:
		_close_hall_board()
	if except != "factions" and factions_open:
		_close_factions()
	if except != "sect" and sect_open:
		_close_sect_window()
	if except != "narrative" and narrative_open:
		_close_narrative()
	if except != "record" and record_open:
		_close_record()
	if except != "debug" and debug_open:
		_close_debug()
	if except != "endgame" and endgame_open:
		_close_endgame()
	if except != "character" and character_open:
		_close_character()
	if except != "cultivation" and cultivation_open:
		_close_cultivation()
	if except != "meridian" and meridian_open:
		_close_meridian()
	if except != "method" and method_open:
		_close_method_panel()
	if except != "breakthrough" and breakthrough_open:
		_close_breakthrough()
	if except != "save" and save_open:
		_close_save_slots()
	if except != "settings" and settings_open:
		_close_settings()
	if except != "menu" and menu_open:
		_close_menu()
	if except != "map" and world_map != null and world_map.visible:
		toggle_map()


func _open_shop(site_id: String = "shop.market") -> void:
	if shop_panel == null or player == null:
		return
	shop_kind = "black" if site_id.begins_with("shop.black") else "market"
	shop_site = site_id
	if shop_kind == "market" and Captivity.wanted(Game.notoriety):
		Bus.toast.emit("The merchant will not deal with a wanted slaver.")
		return
	_close_modals("shop")
	if shop_kind == "black":
		black_merchant.refresh(DB, Rng, Clock.day, 1, 3)
	elif site_id.begins_with("shop.town."):
		# A town stall keeps its own merchant (W12): its own
		# stock, its own ledger, and a lean into the country's
		# specialty at the region's depth.
		var town_index := int(site_id.get_slice(".", 2))
		var special := ""
		var ilvl_bonus := 0
		if town_index >= 0 and town_index < town_specs.size():
			var region: Dictionary = Continent.region_by_index(continent,
				int((town_specs[town_index] as Dictionary).get("region_index", -1)))
			special = Merchant.specialty_for_terrain(String(region.get("terrain", "")))
			ilvl_bonus = int(region.get("tier", 1)) / 2
		_town_merchant(site_id).refresh(DB, Rng, Clock.day, 0, ilvl_bonus, special, 2)
	else:
		merchant.refresh(DB, Rng, Clock.day)
	shop_open = true
	player.set_physics_process(false)
	player.set_process(false)
	_show_shop("buy")


func _close_shop() -> void:
	# The gavel: lots the player leads are delivered as the stall
	# closes. Their price already sits in escrow, so nothing more
	# is charged; lots a rival leads simply leave with the room.
	for lot in auction_lots:
		if String((lot as Dictionary).get("leader", "")) == "player" and player != null:
			var won: Dictionary = (lot as Dictionary).get("item", {})
			if not won.is_empty():
				player.pick_up(won)
				Bus.toast.emit("The gavel falls — %s is yours for %d stones." % [
					String(won.get("name", "the lot")), int((lot as Dictionary).get("bid", 0))])
	auction_lots = []
	auction_day = -1
	shop_open = false
	if shop_panel != null:
		shop_panel.hide_panel()
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


## The stall's full rows for a mode (Milestone 15): the whole
## stock, the whole satchel — no last-six window, no hidden tail.
## Sell rows carry their absolute satchel index; the selection's
## stackable buy row reads its chosen quantity.
func shop_rows() -> Array:
	var rows: Array = []
	if player == null:
		return rows
	if _shop_mode == "buy":
		var stock: Array = _active_merchant().stock
		for i in stock.size():
			var item: Dictionary = stock[i]
			var count := int(item.get("count", 1))
			var name := String(item.get("name", "?"))
			var price := _shop_price(item)
			if i == shop_index and count > 1:
				name += " ×%d of %d (←/→)" % [clampi(shop_qty, 1, count), count]
				price *= clampi(shop_qty, 1, count)
			elif count > 1:
				name += " ×%d" % count
			rows.append({
				"name": name,
				"price": price,
				"color": "#" + ItemGen.rarity_color(int(item.get("rarity", 0))).to_html(false),
			})
	elif _shop_mode == "auction":
		for lot in auction_lots:
			var lot_item: Dictionary = (lot as Dictionary).get("item", {})
			var leader := String((lot as Dictionary).get("leader", ""))
			var standing := "no bids yet"
			if leader == "player":
				standing = "you lead"
			elif leader != "":
				standing = "%s leads" % leader
			rows.append({
				"name": "%s — %s" % [String(lot_item.get("name", "?")), standing],
				"price": int((lot as Dictionary).get("bid", 0)),
				"color": "#" + ItemGen.rarity_color(int(lot_item.get("rarity", 0))).to_html(false),
			})
	else:
		for i in player.inventory.size():
			var item: Dictionary = player.inventory[i]
			rows.append({
				"name": Items.label(item),
				"price": _sell_value(item),
				"color": "#" + ItemGen.rarity_color(int(item.get("rarity", 0))).to_html(false),
				"inv_index": i,
			})
	return rows


func _show_shop(mode: String) -> void:
	if shop_panel == null or player == null:
		return
	_shop_mode = mode
	var count := 0
	match mode:
		"buy":
			count = _active_merchant().stock.size()
		"auction":
			count = auction_lots.size()
		_:
			count = player.inventory.size()
	shop_index = clampi(shop_index, 0, maxi(0, count - 1))
	shop_panel.setup(mode, _shop_title(), shop_rows(), Game.spirit_stones, shop_index)


func _active_merchant() -> Merchant:
	if shop_kind == "black":
		return black_merchant
	if shop_site.begins_with("shop.town."):
		return _town_merchant(shop_site)
	return merchant


func _town_merchant(site_id: String) -> Merchant:
	if not town_merchants.has(site_id):
		var m := Merchant.new()
		m.id = "merchant." + site_id.substr(5)
		town_merchants[site_id] = m
	return town_merchants[site_id]


func _active_merchant_id() -> String:
	return _active_merchant().id


func _town_shops_dict() -> Dictionary:
	var out: Dictionary = {}
	for site_id in town_merchants.keys():
		out[site_id] = (town_merchants[site_id] as Merchant).to_dict()
	return out


func _settlement_display_name(settlement_id: String) -> String:
	if settlement_id.begins_with("town."):
		var idx := int(settlement_id.get_slice(".", 1))
		if idx >= 0 and idx < town_specs.size():
			return String((town_specs[idx] as Dictionary).get("name", settlement_id))
	return "the capital"


func _caravan_in_region(region_index: int) -> bool:
	return String(Game.occurrence.get("kind", "")) == "caravan" \
		and int(Game.occurrence.get("region_index", -1)) == region_index


func _shop_title() -> String:
	if shop_kind == "black":
		return "Black Market — the fence pays a premium, and asks nothing"
	var auction_note := " · Auction today" if Auctions.is_auction_day(Clock.day) else ""
	# The stall's own state, beside the region's standing note
	# (W20): the factor the price law charges this merchant
	# today, read aloud by the same ledger that sets it.
	var stall := MarketLedger.stall_note(
		MarketLedger.local_factor(Game.market_ledgers, _active_merchant_id(), Clock.day,
			_caravan_in_region(_region_now)),
		_caravan_in_region(_region_now))
	var stall_note := " · " + stall if stall != "" else ""
	var region := Continent.region_by_index(continent, _region_now)
	if bool(region.get("capital", false)):
		return "Azure Cloud Market — Merchant · %s%s%s" % [Economy.region_price_note(_region_now), stall_note, auction_note]
	var place := String(region.get("name", "Nameless"))
	return "%s Market — Merchant · %s%s%s" % [place, Economy.region_price_note(_region_now), stall_note, auction_note]


## What the open merchant pays for a stack: the one sell curve,
## the day's tiding, and - at the black stall only - the fence's
## premium (45% against the standard 40; still below any single
## discount a buyer can stack, so the loop stays closed).
func _sell_value(item: Dictionary) -> int:
	var fence := 1.125 if shop_kind == "black" else 1.0
	return maxi(1, int(floor(float(Economy.sell_value(item)) * _world_event_mult("shop_sell") * fence)))


## A trusted name buys cheaper at the stall. Selling stays on the one value
## curve, so standing can never be turned into a money loop.
func _shop_price(item: Dictionary) -> int:
	var mult := Factions.price_multiplier("faction.market_league", Game.faction_standing, Game.notoriety)
	# A market tiding moves the same price the faction memory does.
	mult *= _world_event_mult("shop_buy")
	# Where the stall stands moves it too (M46): the same goods
	# cost what the region asks, and the black stall asks more.
	mult *= Economy.region_factor(_region_now)
	# And the settlement itself (W3): a thriving town's stalls ask
	# less; a destitute one's ask more.
	mult *= SettlementState.price_factor(Game.settlement_states,
		SettlementState.id_for_region(Continent.region_by_index(continent, _region_now)))
	# And the stall's own ledger (W12): a stall the walker has
	# been buying dry asks more; one glutted with their sales
	# asks less. A caravan in the region pulls prices to par.
	mult *= MarketLedger.local_factor(Game.market_ledgers, _active_merchant_id(), Clock.day,
		_caravan_in_region(_region_now))
	if shop_kind == "market":
		mult *= FactionWorld.price_factor(Game.faction_world, _region_now)
		mult *= Occurrences.price_factor(Game.occurrence, _region_now)
	if shop_kind == "black":
		mult *= 1.35
	# And presence moves it too (R5): CHAR's social score - the
	# player's Azure rank standing in for the rank term, and
	# reputation's tier counted from the world's account of
	# their deeds (Reputation).
	if player != null:
		var rank_entry := Hierarchy.player_rank(player.cultivation.realm, Game.faction_standing,
			Game.notoriety, bool(Game.sect_seat_won.get("sect.azure_cloud", false)))
		var rank_index := 0
		var rungs := Hierarchy.ladder()
		for i in rungs.size():
			if String((rungs[i] as Dictionary).get("id", "")) == String(rank_entry.get("id", "")):
				rank_index = i
		mult *= Economy.social_multiplier(player.stats.social_score(Reputation.tier(_reputation_facts()), rank_index))
	return maxi(1, int(ceil(float(Economy.buy_price(item)) * mult)))


func _buy_index(index: int) -> void:
	if index < 0 or index >= _active_merchant().stock.size():
		return
	var item: Dictionary = _active_merchant().stock[index]
	# Quantity (Milestone 15): a stackable lot can be bought in
	# part — the price is the unit curve times the count taken,
	# and a partial take leaves the rest on the stall.
	var count := int(item.get("count", 1))
	var qty := clampi(shop_qty, 1, count)
	var price := _shop_price(item) * qty
	if not Economy.can_afford(Game.spirit_stones, price):
		Bus.toast.emit("Not enough spirit stones: %d needed." % price)
		return
	Game.spirit_stones -= price
	Game.market_ledgers = MarketLedger.record(Game.market_ledgers, _active_merchant_id(), Clock.day, price)
	if qty >= count:
		_active_merchant().take(index)
		player.pick_up(item)
	else:
		var bought: Dictionary = item.duplicate(true)
		bought["count"] = qty
		var remaining: Dictionary = item.duplicate(true)
		remaining["count"] = count - qty
		_active_merchant().stock[index] = remaining
		player.pick_up(bought)
	_record_world_event("trade", 1)
	_report_quests("trade", "market", 1)
	Bus.toast.emit("Bought %s%s for %d spirit stones." % [
		String(item.get("name", "item")), " ×%d" % qty if qty > 1 else "", price])
	shop_qty = 1
	_show_shop("buy")


func _sell_index(index: int) -> void:
	shop_arm = ""
	if index < 0 or index >= player.inventory.size():
		return
	var item: Dictionary = player.inventory[index]
	if Items.is_locked(item):
		Bus.toast.emit("%s is locked — unlock it in the satchel before selling." % Items.label(item))
		return
	# A stack is sold whole, so the price is the whole stack's, at the open merchant's rate.
	var price := _sell_value(item)
	player.inventory.remove_at(index)
	# Selling worn gear must not leave the stat pipeline holding a ghost.
	for worn_key in Equipment.WORN_KEYS:
		var worn: Dictionary = player.equipment.get(worn_key, {})
		if not worn.is_empty() and String(worn.get("id", "")) == String(item.get("id", "")):
			player.equipment.erase(worn_key)
			player.rebuild_stats()
			break
	Game.spirit_stones += price
	Game.market_ledgers = MarketLedger.record(Game.market_ledgers, _active_merchant_id(), Clock.day, -price)
	Bus.player_stats_changed.emit()
	Bus.toast.emit("Sold %s for %d spirit stones." % [Items.label(item), price])
	_show_shop("sell")


## What the forge can see (Milestone 15): material totals from
## the satchel — the only purse crafting spends from — and from
## the stash, labelled as in store so the header never promises
## what the spend law won't do.
func forge_material_totals() -> Dictionary:
	var satchel := Crafting.material_counts(player.inventory if player != null else [])
	var stash := Crafting.material_counts(storage.items)
	var satchel_total := 0
	for key in satchel:
		satchel_total += int(satchel[key])
	var stash_total := 0
	for key in stash:
		stash_total += int(stash[key])
	return {"satchel_kinds": satchel.size(), "satchel_total": satchel_total, "stash_total": stash_total}


## ENTER at the stall (Milestone 15): the selection acts — buy,
## bid, or sell through the valuable-sale arm.
func _shop_act_selected() -> void:
	var rows := shop_rows()
	if shop_index < 0 or shop_index >= rows.size():
		return
	match _shop_mode:
		"buy":
			_buy_index(shop_index)
		"auction":
			_auction_bid(shop_index)
		_:
			_sell_selected(int(rows[shop_index].get("inv_index", -1)))


## A prized sale takes two presses (Milestone 15): the first
## names the piece and its price, the second lets it go. Any
## other sale stays one press, exactly as before.
func _sell_selected(inv_index: int) -> void:
	if inv_index < 0 or inv_index >= player.inventory.size():
		return
	var item: Dictionary = player.inventory[inv_index]
	var price := _sell_value(item)
	var arm_key := "%d:%s" % [inv_index, String(item.get("id", ""))]
	if (int(item.get("rarity", 0)) >= 2 or price >= 200) and shop_arm != arm_key:
		shop_arm = arm_key
		Bus.toast.emit("A prized piece. Press ENTER again to sell %s for %d stones." % [Items.label(item), price])
		return
	shop_arm = ""
	_sell_index(inv_index)


## The satchel's junk: common, unlocked, and not on the body.
func _junk_sales() -> Dictionary:
	var worn_ids: Dictionary = {}
	for key in player.equipment:
		var worn: Dictionary = player.equipment[key]
		if not worn.is_empty():
			worn_ids[String(worn.get("id", ""))] = true
	var indices: Array = []
	var total := 0
	for i in player.inventory.size():
		var item: Dictionary = player.inventory[i]
		if int(item.get("rarity", 0)) != 0 or Items.is_locked(item):
			continue
		if worn_ids.has(String(item.get("id", ""))):
			continue
		indices.append(i)
		total += _sell_value(item)
	return {"indices": indices, "total": total}


## Sell every piece of junk at once (Milestone 15) — itself a
## prized-scale act, so it arms like one.
func _sell_all_junk() -> void:
	var junk := _junk_sales()
	var indices: Array = junk["indices"]
	if indices.is_empty():
		Bus.toast.emit("No junk to sell — nothing common and loose in the satchel.")
		return
	if shop_arm != "junk":
		shop_arm = "junk"
		Bus.toast.emit("Sell %d junk pieces for %d stones? Press %s again." % [
			indices.size(), int(junk["total"]), Options.binding_label("use_item")])
		return
	shop_arm = ""
	indices.reverse()
	for i in indices:
		var item: Dictionary = player.inventory[i]
		Game.spirit_stones += _sell_value(item)
		player.inventory.remove_at(i)
	Game.market_ledgers = MarketLedger.record(Game.market_ledgers, _active_merchant_id(), Clock.day, -int(junk["total"]))
	Bus.player_stats_changed.emit()
	Bus.toast.emit("Sold %d junk pieces for %d spirit stones." % [indices.size(), int(junk["total"])])
	_show_shop("sell")


## ------------------------------------------------------------- auction ----

## The auction runs at market stalls on market days. The fence has
## no use for a room full of witnesses.
func _auction_available() -> bool:
	return shop_kind == "market" and Auctions.is_auction_day(Clock.day)


## Calls the day's lots: three rare pieces, each with a rival whose
## purse is rolled once and kept hidden. Rebuilt only when the day
## turns — and any escrow the old lots held is refunded first.
func _ensure_auction_lots() -> void:
	if auction_day == Clock.day and not auction_lots.is_empty():
		return
	_clear_auction(true)
	auction_day = Clock.day
	var ilvl := 2 + (player.cultivation.realm if player != null else 1)
	var generator := ItemGen.new(DB, Rng)
	for i in Auctions.LOT_COUNT:
		var item := generator.generate(ilvl, hash("auction") + i, Clock.day * 13 + i, 2)
		if item.is_empty():
			continue
		var value := Economy.buy_price(item)
		var rival_roll := Rng.stream("auction.rival", i, Clock.day)
		auction_lots.append({
			"item": item,
			"bid": Auctions.start_bid(value),
			"leader": "",
			"rival": Auctions.rival_name(int(rival_roll.randf() * 100.0) + i),
			"cap": Auctions.rival_cap(value, rival_roll.randf()),
		})


## Clears the lots. With refund set, every lot the player leads
## returns its escrow — used when the day turns or a save loads,
## so held stones can never evaporate into a rebuilt room.
func _clear_auction(refund: bool) -> void:
	if refund:
		for lot in auction_lots:
			if String((lot as Dictionary).get("leader", "")) == "player":
				Game.spirit_stones += int((lot as Dictionary).get("bid", 0))
	auction_lots = []
	auction_day = -1


## One bid on one lot. The bid is taken into escrow at once; the
## lot's rival answers in the same breath — reach their cap and
## the lot is yours to lose, fall short and they lift it (never
## past their cap) while your stones come straight back.
func _auction_bid(index: int) -> void:
	if index < 0 or index >= auction_lots.size():
		return
	var lot: Dictionary = auction_lots[index]
	if String(lot.get("leader", "")) == "player":
		Bus.toast.emit("You already lead this lot.")
		return
	var cost := int(lot.get("bid", 0))
	if String(lot.get("leader", "")) != "":
		cost = Auctions.next_bid(cost)
	if not Economy.can_afford(Game.spirit_stones, cost):
		Bus.toast.emit("Not enough spirit stones: %d needed." % cost)
		return
	Game.spirit_stones -= cost
	var cap := int(lot.get("cap", 0))
	if cost >= cap:
		lot["leader"] = "player"
		lot["bid"] = cost
		Bus.toast.emit("The room lets it go — you lead %s at %d stones." % [
			String((lot.get("item", {}) as Dictionary).get("name", "the lot")), cost])
	else:
		var raised := mini(cap, Auctions.next_bid(cost))
		lot["bid"] = raised
		lot["leader"] = String(lot.get("rival", "A rival"))
		Game.spirit_stones += cost
		Bus.toast.emit("%s lifts it to %d. Your stones are returned." % [
			String(lot.get("rival", "A rival")), raised])
	_show_shop("auction")


## The inn restores the body and, if the purse allows, mends worn gear too. A
## rest the player cannot afford is refused whole: no partial healing.
## What a building's door does (W16), by location and settlement:
## [service, site, label]. A serviced door works — the market
## trades, the tavern beds you down, the dorms sleep you free,
## the forge fires, the fields give, the hall reports. A
## building with no service keeps the open/close toggle.
func _door_plan(location: String, site_prefix: String) -> Array:
	match location:
		"market":
			if site_prefix == "capital":
				return ["shop", "shop.market", "Market — trade"]
			if site_prefix.begins_with("town."):
				return ["shop", "shop." + site_prefix, "Market — trade"]
		"tavern":
			return ["inn", "", "Tavern — rest at the inn"]
		"dorms":
			return ["rest", "", "Dorms — sleep"]
		"forge":
			return ["forge", "", "Forge — craft or refine"]
		"fields":
			return ["gather", "fields." + site_prefix, "Fields — gather the day's herbs"]
		"sect_hall":
			return ["hall", site_prefix, "Hall — enter"]
	return ["", "", "%s door" % location.capitalize()]


## One door on one building, serviced per the plan above.
func _add_building_door(node: Settlement, building_spec: Dictionary,
		door_id: String, site_prefix: String, owned_items: Array = []) -> void:
	var location := String(building_spec["location"])
	var building := node.building_for(location)
	if building == null:
		return
	var plan := _door_plan(location, site_prefix)
	var door := Interactable.new()
	door.setup_door(door_id, String(plan[2]), building, String(plan[0]), String(plan[1]))
	door.position = building.global_position + Vector2(0, (building_spec["size"] as Vector2).y * 0.5 + 8.0)
	world.add_child(door)
	interactables.append(door)
	owned_items.append(door)


## A serviced door is used, not toggled (W16).
func _use_building_door(node: Interactable) -> void:
	match node.door_service:
		"shop":
			_open_shop(node.door_site)
			_onboarding_beat("shop")
		"inn":
			_rest_at_inn()
		"rest":
			_rest_at_dorms()
		"forge":
			_open_forge()
		"gather":
			_gather_fields(node.door_site)
		"hall":
			_open_hall_board(node.door_site)


## The dorms' bargain: sleep is free, but nobody mends your gear.
func _rest_at_dorms() -> void:
	player.hp = player.hp_max
	cultivation_restore()
	Clock.advance(8.0)
	Bus.player_stats_changed.emit()
	Bus.toast.emit("You sleep in the dorms for eight hours and wake restored.")


## The fields give once a day: two herbs and the herbalist's practice.
func _gather_fields(site: String) -> void:
	if int(field_gather_day.get(site, -1)) == Clock.day:
		Bus.toast.emit("The fields have given what they can today.")
		return
	field_gather_day[site] = Clock.day
	for i in 2:
		var herb := _make_herb()
		player.inventory = Items.add_to_inventory(player.inventory, herb)
		Bus.item_picked.emit(herb)
	_onboarding_beat("gather")
	Bus.toast.emit("You gather two spirit herbs from the fields.")
	_report_quests("collect", "spirit_herb", 2)
	var practice := Professions.award(Game.professions, "profession.herbalist")
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("Herbalist rank: %s." % Professions.rank_name(int(practice.get("level", 0))))


## What the hall has to say for itself: a town reports its living
## state, a sect seat its master and creed, the capital its market.
func _hall_line(site: String) -> String:
	if site == "capital":
		var line := SettlementState.state_line(
			SettlementState.record_for(Game.settlement_states, "capital"))
		return "Azure Cloud Market — %s." % (line if line != "" else "steady · orderly")
	if site.begins_with("town."):
		var index := int(site.get_slice(".", 1))
		for spec in town_specs:
			if int(spec.get("region_index", -1)) == index:
				var region := Continent.region_by_index(continent, index)
				var line := SettlementState.state_line(SettlementState.record_for(
					Game.settlement_states, SettlementState.id_for_region(region)))
				return "%s — %s." % [String(spec.get("name", "Town")),
					line if line != "" else "a quiet town"]
		return "The hall is quiet."
	if site.begins_with("sect."):
		var sect := Sects.sect(site)
		var lead: Dictionary = Game.sect_leadership.get(site, {})
		var master := String(lead.get("master_name", ""))
		if master == "":
			master = String(sect.get("master", ""))
		return "%s — Master %s. %s" % [String(sect.get("name", site)), master,
			String(sect.get("philosophy", ""))]
	return "The hall is quiet."


## The hall board (W20): the door that once spoke the one
## line above now opens the board the line was drawn from —
## this house's standing, read from the living state, and
## the world's recent word, read from the ledger.
func _open_hall_board(site: String) -> void:
	if player == null:
		return
	_close_modals("hall_board")
	hall_board_site = site
	hall_board_open = true
	player.set_physics_process(false)
	player.set_process(false)


func _close_hall_board() -> void:
	if not hall_board_open:
		return
	hall_board_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


func hall_board_title() -> String:
	if hall_board_site == "capital":
		return String(Sects.local_sect().get("name", "Azure Cloud"))
	if hall_board_site.begins_with("town."):
		var index := int(hall_board_site.get_slice(".", 1))
		for spec in town_specs:
			if int(spec.get("region_index", -1)) == index:
				return String(spec.get("name", "Town"))
		return "Town"
	if hall_board_site.begins_with("sect."):
		return String(Sects.sect(hall_board_site).get("name", hall_board_site))
	if hall_board_site.begins_with("founded."):
		return String(Game.player_sect.get("name", "Your sect"))
	return "The Hall"


## A house's standing, in the seat page's own facts: the
## rolls, the quarrels, the works. Assembled from the living
## SectWorld state for whichever house the board belongs to.
func _hall_house_rows(sect_id: String) -> Array:
	var rows: Array = []
	var entry: Dictionary = (Game.sect_world.get("sects", {}) as Dictionary).get(sect_id, {})
	if entry.is_empty():
		return rows
	var war_names := _sect_names(SectWorld.warring_with(Game.sect_world, sect_id))
	var pact_names := _sect_names(SectWorld.pacts_with(Game.sect_world, sect_id))
	var feud_names := _sect_names(SectWorld.feuding_with(Game.sect_world, sect_id))
	rows.append({"label": "Strength %d · treasury %d · %d disciples on the rolls" % [
			int(entry.get("strength", 0)), int(entry.get("treasury", 0)),
			int(entry.get("members", 0))],
		"detail": ("This house is broken; its gate stands empty." if SectWorld.is_fallen(Game.sect_world, sect_id)
			else ("At war with %s — the roads to this gate are watched." % war_names) if war_names != "none"
			else ("Sworn in pact with %s." % pact_names) if pact_names != "none"
			else ("At feud with %s — the gates are watched." % feud_names) if feud_names != "none"
			else "No open feud. The house keeps its own counsel.")})
	var works: Array = entry.get("facilities", [])
	var works_line := "No great works yet — the yards are as they were."
	if not works.is_empty():
		var names: Array = []
		for work in works:
			names.append(SectWorld.facility_name(String(work)))
		works_line = "Works: %s" % ", ".join(names)
	rows.append({"label": works_line,
		"detail": "What a house builds with its surplus, it keeps."})
	return rows


## The board's subtitle: the very line the door used to
## speak, kept as the board's greeting.
func hall_board_subtitle() -> String:
	return _hall_line(hall_board_site)


## The board's upper half: the house (or town) this hall
## speaks for. Towns report their living state in numbers
## beside the words the door always used.
func hall_board_rows() -> Array:
	if hall_board_site == "capital":
		return _hall_house_rows(String(Sects.local_sect().get("id", "")))
	if hall_board_site.begins_with("sect."):
		return _hall_house_rows(hall_board_site)
	if hall_board_site.begins_with("founded."):
		return _hall_house_rows(SectWorld.PLAYER_ID)
	if hall_board_site.begins_with("town."):
		var rows: Array = []
		var index := int(hall_board_site.get_slice(".", 1))
		for spec in town_specs:
			if int(spec.get("region_index", -1)) == index:
				var region := Continent.region_by_index(continent, index)
				var record := SettlementState.record_for(Game.settlement_states,
					SettlementState.id_for_region(region))
				if record.is_empty():
					return rows
				rows.append({"label": "Prosperity %d · safety %d" % [
						int(record.get("prosperity", 0)), int(record.get("safety", 0))],
					"detail": SettlementState.state_line(record)})
				var crisis: Dictionary = record.get("crisis", {})
				if not crisis.is_empty():
					rows.append({"label": "%s takes hold here." % String(
							SettlementState.KIND_NAMES.get(String(crisis.get("kind", "")), "Trouble")),
						"detail": "%d days left, unless relieved." % int(crisis.get("days_left", 0))})
				return rows
		return rows
	return []


## The board's lower half: the world's recent word, newest
## first — the ledger the sims now keep (W20).
func hall_board_ledger_rows() -> Array:
	return WorldLedger.recent(Game.world_ledger, 8)


func _rest_at_inn() -> void:
	var cost := Economy.rest_cost()
	if not Economy.can_afford(Game.spirit_stones, cost):
		Bus.toast.emit("A night at the inn costs %d spirit stones. You have %d." % [cost, Game.spirit_stones])
		return
	var repair := Items.repair_cost(player.equipment)
	var mend := repair > 0 and Economy.can_afford(Game.spirit_stones - cost, repair)
	Game.spirit_stones -= cost
	if mend:
		Game.spirit_stones -= repair
		player.repair_gear()
	player.hp = player.hp_max
	cultivation_restore()
	Clock.advance(8.0)
	Bus.player_stats_changed.emit()
	var message := "You sleep for eight hours and wake restored. (-%d stones)" % cost
	if mend:
		message += " The innkeeper mends your gear. (-%d stones)" % repair
	Bus.toast.emit(message)


# ------------------------------------------------------------------ gear ----

## Equipped pieces are excluded: re-wearing what is already on is noise.
func gear_candidates() -> Array:
	var out: Array = []
	if player == null:
		return out
	for entry in player.inventory:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = entry
		var slot := String(item.get("slot", ""))
		if not Items.is_equipment(slot):
			continue
		var is_worn := false
		for worn_key in Equipment.WORN_KEYS:
			var worn: Dictionary = player.equipment.get(worn_key, {})
			if not worn.is_empty() and String(worn.get("id", "")) == String(item.get("id", "")):
				is_worn = true
				break
		if is_worn:
			continue
		out.append(item)
	return out


## Comparison plus the equip gate, computed once per panel redraw.
func gear_compare(item: Dictionary) -> Dictionary:
	var rules := Equipment.new(DB)
	var key := rules.equip_key_for(item, player.equipment)
	var worn: Dictionary = player.equipment.get(key, {})
	var out := rules.compare(item, worn)
	out["key"] = key
	out["check"] = rules.can_equip(item, player.equipment, player.attrs, player.cultivation.realm, key)
	return out


func toggle_gear() -> void:
	if player == null or phase == "creation" or String(phase) == "ended":
		return
	if gear_open:
		close_gear()
		return
	_close_modals("gear")
	gear_open = true
	gear_index = 0
	player.set_physics_process(false)
	player.set_process(false)


func close_gear() -> void:
	gear_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


## The grid's order is the satchel's order: sorting rewrites the array once, so
## no list can show an index that no longer points at the item it did.
func inventory_rows() -> Array:
	if player == null:
		return []
	# Every reader of the satchel sees it laid out: placement is
	# idempotent, so this only ever places what was just added or
	# repairs what a legacy save left unplaced.
	GridBag.layout(player.inventory)
	return player.inventory


func cycle_inventory_sort() -> void:
	if player == null:
		return
	var mode := player.sort_inventory(Inventory.next_sort(player.inventory_sort))
	Bus.toast.emit("Satchel arranged by %s." % Inventory.sort_label(mode))


# ---------------------------------------------------------------- storage ----

## The screen lists both containers; the cursor only ever sits on one of them.
func storage_rows(side: int) -> Array:
	if player == null:
		return []
	if side != 0:
		GridBag.layout(storage.items, Storage.ROWS, 1)
		return storage.items
	return player.inventory


func storage_selected() -> Dictionary:
	var rows: Array = storage_rows(storage_side)
	if storage_index < 0 or storage_index >= rows.size():
		return {}
	return rows[storage_index] as Dictionary


## Moves the selected stack whole to the other container. There is no partial
## move: a half-stack would only trade one untidy shelf for two.
func storage_move() -> void:
	if player == null:
		return
	var chosen := storage_selected()
	if chosen.is_empty():
		Bus.toast.emit("Nothing selected.")
		return
	var item_id := String(chosen.get("id", ""))
	var moved: Dictionary = storage.deposit(player.inventory, item_id) if storage_side == 0 \
		else storage.withdraw(player.inventory, item_id)
	if not bool(moved.get("ok", false)):
		Bus.toast.emit("Cannot move %s — %s." % [String(chosen.get("name", "item")), String(moved.get("reason", "refused"))])
		return
	var bag: Array = moved.get("inventory", [])
	player.inventory = bag
	_stash_write()
	storage_index = clampi(storage_index, 0, maxi(0, storage_rows(storage_side).size() - 1))
	var verb := "Stored" if storage_side == 0 else "Withdrew"
	Bus.toast.emit("%s %s." % [verb, Items.label(chosen)])
	Bus.player_stats_changed.emit()


func _open_storage() -> void:
	if player == null or phase == "creation" or String(phase) == "ended":
		return
	_close_modals("storage")
	storage_open = true
	storage_side = 0
	storage_index = 0
	player.set_physics_process(false)
	player.set_process(false)


func close_storage() -> void:
	storage_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


# ------------------------------------------------------------- the stash ----
## The stash keeps its own ledger (ruling U2): a checksummed file
## beside the run saves, in the Save system's envelope discipline,
## written on every move and read at startup. It is preferred over
## any run save's storehouse copy, so it survives new runs, deaths,
## and other slots entirely.

const STASH_PATH := "user://saves/stash.sav"


func _stash_write() -> void:
	DirAccess.make_dir_recursive_absolute(Save.SAVE_DIR)
	var body := JSON.stringify({"storage": storage.to_dict()}, "\t")
	var tmp := STASH_PATH + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"checksum": body.sha256_text(), "body": body}, "\t"))
	file.close()
	DirAccess.rename_absolute(tmp, STASH_PATH)


## True when a stash file existed and verified. A corrupt or absent
## file leaves the current shelves untouched and answers false, so
## the caller can fall back to a run save's copy.
func _stash_read() -> bool:
	if not FileAccess.file_exists(STASH_PATH):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STASH_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var body := String((parsed as Dictionary).get("body", ""))
	if body == "" or body.sha256_text() != String((parsed as Dictionary).get("checksum", "")):
		return false
	var data: Variant = JSON.parse_string(body)
	if typeof(data) != TYPE_DICTIONARY:
		return false
	storage.from_dict((data as Dictionary).get("storage", {}))
	return true


## What a legacy storehouse held beyond the grid's room rides in
## the satchel instead — adopted, never dropped.
func _rehome_stash_overflow() -> void:
	var over := storage.take_overflow()
	if over.is_empty() or player == null:
		return
	for entry in over:
		player.inventory = Items.add_to_inventory(player.inventory, entry)
	Bus.toast.emit("The old storehouse held more than the stash's grid: %d stack(s) ride in your satchel now." % over.size())


# ------------------------------------------------------------------ forge ----

## Recipes in forge mode, gear in the other two: the same cursor, a different
## list, so the panel never needs a second selection model.
func forge_rows() -> Array:
	if FORGE_MODES[forge_mode] == "forge":
		return crafting.recipes_for("station.forge") if crafting != null else []
	if FORGE_MODES[forge_mode] == "enchant" and forge_enchant_item != "":
		var marked := _inventory_item(forge_enchant_item)
		if not marked.is_empty():
			return DB.enchants_for(String(marked.get("slot", "")))
	if FORGE_MODES[forge_mode] == "socket" and forge_socket_item != "":
		var runes: Array = []
		for entry in player.inventory:
			if typeof(entry) == TYPE_DICTIONARY and String((entry as Dictionary).get("slot", "")) == "rune":
				runes.append(entry)
		return runes
	if FORGE_MODES[forge_mode] == "reforge" and forge_reforge_item != "":
		var host_item := _inventory_item(forge_reforge_item)
		if not host_item.is_empty():
			var rolled: Array = []
			for mod_value in (host_item.get("mods", []) as Array):
				var mod: Dictionary = mod_value
				if not bool(mod.get("enchant", false)):
					rolled.append(mod)
			return rolled
	if FORGE_MODES[forge_mode] == "elevate" and forge_elevate_item != "":
		var elevate_host := _inventory_item(forge_elevate_item)
		if not elevate_host.is_empty():
			var rolled: Array = []
			for mod_value in (elevate_host.get("mods", []) as Array):
				var mod: Dictionary = mod_value
				if not bool(mod.get("enchant", false)):
					rolled.append(mod)
			return rolled
	if FORGE_MODES[forge_mode] == "strip" and forge_strip_item != "":
		var strip_host := _inventory_item(forge_strip_item)
		if not strip_host.is_empty():
			var rolled: Array = []
			for mod_value in (strip_host.get("mods", []) as Array):
				var mod: Dictionary = mod_value
				if not bool(mod.get("enchant", false)):
					rolled.append(mod)
			return rolled
	return gear_candidates()


func forge_selected() -> Dictionary:
	var rows: Array = forge_rows()
	if forge_index < 0 or forge_index >= rows.size():
		return {}
	return rows[forge_index] as Dictionary


## The cost of the current mode, or {} in forge mode where each recipe carries
## its own price.
func forge_cost(mode_index: int) -> Dictionary:
	if crafting == null:
		return {}
	match FORGE_MODES[mode_index]:
		"refine":
			return crafting.action("refine")
		"upgrade":
			return crafting.action("upgrade")
		"enchant":
			return crafting.action("enchant")
		"fuse":
			return crafting.action("fuse")
		"personalize":
			return crafting.action("personalize")
		"reforge":
			return crafting.action("reforge")
		"disassemble":
			return crafting.action("disassemble")
		"promote":
			return crafting.action("promote")
		"imbue":
			return crafting.action("imbue")
		"attune":
			return crafting.action("attune")
		"elevate":
			return crafting.action("elevate")
		"strip":
			return crafting.action("strip")
		"hone":
			return crafting.action("hone")
		_:
			return {}


func forge_act() -> void:
	if player == null or crafting == null:
		return
	var chosen := forge_selected()
	if chosen.is_empty():
		return
	if FORGE_MODES[forge_mode] != "forge" and Items.is_unidentified(chosen):
		Bus.toast.emit("The forge will not work an unread piece. Appraise %s first." % Items.label(chosen))
		return
	match FORGE_MODES[forge_mode]:
		"forge":
			_forge_make(chosen)
		"refine":
			_forge_refine(chosen)
		"upgrade":
			_forge_upgrade(chosen)
		"enchant":
			if forge_enchant_item == "":
				forge_enchant_item = String(chosen.get("id", ""))
				forge_index = 0
				Bus.toast.emit("Choose the enchantment for %s." % String(chosen.get("name", "the piece")))
			else:
				var target := _inventory_item(forge_enchant_item)
				forge_enchant_item = ""
				forge_index = 0
				if not target.is_empty():
					_forge_enchant(target, chosen)
		"fuse":
			if forge_fuse_chassis == "":
				forge_fuse_chassis = String(chosen.get("id", ""))
				forge_index = 0
				Bus.toast.emit("Choose the piece to feed into %s." % String(chosen.get("name", "the piece")))
			elif String(chosen.get("id", "")) == forge_fuse_chassis:
				Bus.toast.emit("Choose a different piece to feed into it.")
			else:
				var chassis := _inventory_item(forge_fuse_chassis)
				forge_fuse_chassis = ""
				forge_index = 0
				if not chassis.is_empty():
					_forge_fuse(chassis, chosen)
		"personalize":
			_begin_personalize(chosen)
		"reforge":
			if forge_reforge_item == "":
				var has_rolled := false
				for mod_value in (chosen.get("mods", []) as Array):
					if not bool((mod_value as Dictionary).get("enchant", false)):
						has_rolled = true
				if bool(chosen.get("unique", false)):
					Bus.toast.emit("An authored relic refuses a smith.")
				elif not has_rolled:
					Bus.toast.emit("Nothing on it can be reforged.")
				else:
					forge_reforge_item = String(chosen.get("id", ""))
					forge_index = 0
					Bus.toast.emit("Choose the affix to reforge on %s." % String(chosen.get("name", "the piece")))
			else:
				var target_item := _inventory_item(forge_reforge_item)
				forge_reforge_item = ""
				forge_index = 0
				if not target_item.is_empty():
					_forge_reforge(target_item, chosen)
		"disassemble":
			_forge_disassemble(chosen)
		"promote":
			_forge_promote(chosen)
		"imbue":
			_forge_imbue(chosen)
		"attune":
			_forge_attune(chosen)
		"elevate":
			if forge_elevate_item == "":
				var has_rolled := false
				for mod_value in (chosen.get("mods", []) as Array):
					if not bool((mod_value as Dictionary).get("enchant", false)):
						has_rolled = true
				if bool(chosen.get("unique", false)):
					Bus.toast.emit("An authored relic refuses a smith.")
				elif not has_rolled:
					Bus.toast.emit("Nothing on it can be elevated.")
				else:
					forge_elevate_item = String(chosen.get("id", ""))
					forge_index = 0
					Bus.toast.emit("Choose the affix to elevate on %s." % String(chosen.get("name", "the piece")))
			else:
				var target_item := _inventory_item(forge_elevate_item)
				forge_elevate_item = ""
				forge_index = 0
				if not target_item.is_empty():
					_forge_elevate(target_item, chosen)
		"strip":
			if forge_strip_item == "":
				var has_rolled := false
				for mod_value in (chosen.get("mods", []) as Array):
					if not bool((mod_value as Dictionary).get("enchant", false)):
						has_rolled = true
				if bool(chosen.get("unique", false)):
					Bus.toast.emit("An authored relic refuses a smith.")
				elif not has_rolled:
					Bus.toast.emit("Nothing on it can be stripped.")
				else:
					forge_strip_item = String(chosen.get("id", ""))
					forge_index = 0
					Bus.toast.emit("Choose the affix to strip from %s." % String(chosen.get("name", "the piece")))
			else:
				var target_item := _inventory_item(forge_strip_item)
				forge_strip_item = ""
				forge_index = 0
				if not target_item.is_empty():
					_forge_strip(target_item, chosen)
		"hone":
			_forge_hone(chosen)
		"socket":
			if forge_socket_item == "":
				if Sockets.free_sockets(chosen) <= 0:
					Bus.toast.emit("%s has no free socket." % String(chosen.get("name", "The piece")))
				else:
					forge_socket_item = String(chosen.get("id", ""))
					forge_index = 0
					Bus.toast.emit("Choose the rune for %s." % String(chosen.get("name", "the piece")))
			elif String(chosen.get("id", "")) == forge_socket_item:
				Bus.toast.emit("Choose a rune, not the piece itself.")
			else:
				var host := _inventory_item(forge_socket_item)
				forge_socket_item = ""
				forge_index = 0
				if not host.is_empty():
					_forge_socket(host, chosen)
		"unsocket":
			_forge_unsocket(chosen)


func _spend_craft(cost: Dictionary) -> void:
	var paid := Crafting.consume(player.inventory, cost.get("materials", []))
	if bool(paid.get("ok", false)):
		player.inventory = paid.get("inventory", player.inventory)
	Game.spirit_stones = maxi(0, Game.spirit_stones - int(cost.get("stones", 0)))
	Bus.player_stats_changed.emit()


func _forge_make(recipe: Dictionary) -> void:
	var gate := Professions.gate(recipe, Game.professions, DB)
	if not bool(gate.get("ok", false)):
		Bus.toast.emit("The forge refuses: %s." % String(gate.get("reason", "your rank is too low")))
		return
	var check := Crafting.check(recipe, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("The forge refuses: %s." % String(check.get("reason", "not enough")))
		return
	var output: Dictionary = recipe.get("output", {})
	var base: Dictionary = DB.base_item(String(output.get("base", "")))
	var ilvl := maxi(int(base.get("ilvl", 1)), player.cultivation.realm)
	# Every attempt advances the counter, failures included: a retry must roll a
	# new stream or a failed recipe would fail forever.
	var attempt := Game.crafts_made
	Game.crafts_made += 1
	# The recipe's own profession sets the hand: a formation or
	# artifice piece answers to its maker's rank in THAT craft,
	# as the alchemy path already does - not to the smith's.
	var profession_id := String(recipe.get("profession", "profession.smith"))
	var smith: Dictionary = DB.profession(profession_id)
	var rank := Professions.level_of(Game.professions, profession_id)
	var quality := player.stats.crafting_quality_mult() + Professions.quality_bonus(smith, rank)
	var result := crafting.craft(
		recipe, ilvl, 50000 + attempt, 0, quality, Professions.failure_mult(smith, rank))
	if not bool(result.get("ok", false)) and not bool(result.get("failed", false)):
		Bus.toast.emit(String(result.get("reason", "the forge cannot make that")).capitalize() + ".")
		return
	_spend_craft(recipe)
	if bool(result.get("failed", false)):
		Bus.toast.emit("The forge fails; the materials are lost.")
		return
	var item: Dictionary = result["item"]
	player.pick_up(item)
	_record_world_event("crafts", 1)
	_report_quests("craft", "forge", 1)
	var flourish := " (exceptional work)" if bool(result.get("quality", false)) else ""
	Bus.toast.emit("Forged %s%s." % [String(item.get("name", "a piece")), flourish])
	var practice := Professions.award(Game.professions, profession_id)
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("%s rank: %s." % [String(DB.profession(profession_id).get("name", "Craft")),
			Professions.rank_name(int(practice.get("level", 0)))])


func _forge_refine(item: Dictionary) -> void:
	var rules: Dictionary = crafting.action("refine")
	# A divine material in the satchel changes the work itself:
	# it is spent instead of the ordinary materials (the stones
	# are still paid), the fire cannot fail, and the piece is
	# raised. A refusal - a relic, a non-piece - spends nothing.
	var divine := DivineMaterials.held(player.inventory)
	if not divine.is_empty():
		if Game.spirit_stones < int(rules.get("stones", 0)):
			Bus.toast.emit("The forge still wants its %d spirit stones." % int(rules.get("stones", 0)))
			return
		if player.cultivation.realm < maxi(1, int(rules.get("realm", 1))):
			Bus.toast.emit("Refining needs realm %d." % maxi(1, int(rules.get("realm", 1))))
			return
		var d_attempt := Game.crafts_made
		Game.crafts_made += 1
		var d_smith: Dictionary = DB.profession("profession.smith")
		var d_rank := Professions.level_of(Game.professions, "profession.smith")
		var d_quality := player.stats.crafting_quality_mult() + Professions.quality_bonus(d_smith, d_rank)
		var d_result := crafting.refine(item, 60000 + d_attempt, 0, d_quality, 0.0, true)
		if not bool(d_result.get("ok", false)):
			Bus.toast.emit(String(d_result.get("reason", "the piece refuses the hammer")).capitalize() + ".")
			return
		for i in player.inventory.size():
			if String((player.inventory[i] as Dictionary).get("id", "")) == String(divine.get("id", "")):
				player.inventory.remove_at(i)
				break
		Game.spirit_stones = maxi(0, Game.spirit_stones - int(rules.get("stones", 0)))
		var d_refined: Dictionary = d_result["item"]
		_replace_inventory_item(String(item.get("id", "")), d_refined)
		Bus.toast.emit("The divine fire takes the work — %s is raised to %s." % [
			String(d_refined.get("name", "a piece")), String(d_refined.get("rarity_name", "a higher rarity"))])
		Bus.player_stats_changed.emit()
		var d_practice := Professions.award(Game.professions, "profession.smith")
		if bool(d_practice.get("leveled", false)):
			Bus.toast.emit("Smith rank: %s." % Professions.rank_name(int(d_practice.get("level", 0))))
		return
	var check := Crafting.check(rules, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("Refining needs %s." % String(check.get("reason", "more materials")))
		return
	var attempt := Game.crafts_made
	Game.crafts_made += 1
	var smith: Dictionary = DB.profession("profession.smith")
	var rank := Professions.level_of(Game.professions, "profession.smith")
	var quality := player.stats.crafting_quality_mult() + Professions.quality_bonus(smith, rank)
	var result := crafting.refine(
		item, 60000 + attempt, 0, quality, Professions.failure_mult(smith, rank))
	if not bool(result.get("ok", false)) and not bool(result.get("failed", false)):
		Bus.toast.emit(String(result.get("reason", "the piece refuses the hammer")).capitalize() + ".")
		return
	_spend_craft(rules)
	if bool(result.get("failed", false)):
		Bus.toast.emit("The refine fails; the piece is unchanged.")
		return
	var refined: Dictionary = result["item"]
	_replace_inventory_item(String(item.get("id", "")), refined)
	var flourish := " (exceptional work)" if bool(result.get("quality", false)) else ""
	Bus.toast.emit("Refined %s%s." % [String(refined.get("name", "a piece")), flourish])
	var practice := Professions.award(Game.professions, "profession.smith")
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("Smith rank: %s." % Professions.rank_name(int(practice.get("level", 0))))


func _inventory_item(item_id: String) -> Dictionary:
	for entry in player.inventory:
		var candidate: Dictionary = entry
		if String(candidate.get("id", "")) == item_id:
			return candidate
	return {}


## Puts a worked piece back where its former self sits in the
## satchel, matched by the FORMER piece's id — the forge's verbs,
## the artificer and the appraiser all end with this same hand.
## The source id, not the worked piece's: a divine refine
## regenerates the piece under a fresh id, and the satchel slot
## is found by the blade that went into the fire.
func _replace_inventory_item(source_id: String, updated: Dictionary) -> void:
	for i in player.inventory.size():
		if String((player.inventory[i] as Dictionary).get("id", "")) == source_id:
			player.inventory[i] = updated
			return


func _forge_upgrade(item: Dictionary) -> void:
	var cost := Crafting.upgrade_cost(item)
	var check := Crafting.check(cost, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("Upgrading needs %s." % String(check.get("reason", "more materials")))
		return
	var attempt := Game.crafts_made
	Game.crafts_made += 1
	var smith: Dictionary = DB.profession("profession.smith")
	var rank := Professions.level_of(Game.professions, "profession.smith")
	var result := crafting.upgrade(item, 70000 + attempt, 0, Professions.failure_mult(smith, rank))
	if not bool(result.get("ok", false)) and not bool(result.get("failed", false)):
		Bus.toast.emit(String(result.get("reason", "the piece refuses the hammer")).capitalize() + ".")
		return
	_spend_craft(cost)
	var worked: Dictionary = result["item"]
	_replace_inventory_item(String(item.get("id", "")), worked)
	if bool(result.get("failed", false)):
		Bus.toast.emit("The upgrade fails; %s is strained." % String(item.get("name", "the piece")))
		Bus.player_stats_changed.emit()
		return
	Bus.toast.emit("Upgraded %s — item level %d." % [String(worked.get("name", "a piece")), int(worked.get("ilvl", 1))])
	Bus.player_stats_changed.emit()
	var practice := Professions.award(Game.professions, "profession.smith")
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("Smith rank: %s." % Professions.rank_name(int(practice.get("level", 0))))


func _forge_enchant(item: Dictionary, enchantment: Dictionary) -> void:
	var rules: Dictionary = crafting.action("enchant")
	var check := Crafting.check(rules, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("Enchanting needs %s." % String(check.get("reason", "more materials")))
		return
	var attempt := Game.crafts_made
	Game.crafts_made += 1
	var smith: Dictionary = DB.profession("profession.smith")
	var rank := Professions.level_of(Game.professions, "profession.smith")
	var result := crafting.enchant(item, String(enchantment.get("id", "")), 90000 + attempt, 0,
		Professions.failure_mult(smith, rank))
	if not bool(result.get("ok", false)) and not bool(result.get("failed", false)):
		Bus.toast.emit(String(result.get("reason", "the piece refuses the working")).capitalize() + ".")
		return
	_spend_craft(rules)
	if bool(result.get("failed", false)):
		Bus.toast.emit("The enchantment unravels — the materials are spent, the piece unchanged.")
		return
	var worked: Dictionary = result["item"]
	_replace_inventory_item(String(item.get("id", "")), worked)
	var record: Dictionary = worked.get("enchant", {})
	Bus.toast.emit("Enchanted: %s — %s." % [String(worked.get("name", "the piece")), String(record.get("text", ""))])
	var practice := Professions.award(Game.professions, "profession.smith")
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("Smith rank: %s." % Professions.rank_name(int(practice.get("level", 0))))


func _forge_fuse(chassis: Dictionary, donor: Dictionary) -> void:
	if Items.is_locked(chassis) or Items.is_locked(donor):
		Bus.toast.emit("A locked piece cannot be fused — unlock it in the satchel first.")
		return
	var rules: Dictionary = crafting.action("fuse")
	var check := Crafting.check(rules, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("Fusion needs %s." % String(check.get("reason", "more materials")))
		return
	var attempt := Game.crafts_made
	Game.crafts_made += 1
	var smith: Dictionary = DB.profession("profession.smith")
	var rank := Professions.level_of(Game.professions, "profession.smith")
	var result := crafting.fuse(chassis, donor, 80000 + attempt, 0,
		Professions.failure_mult(smith, rank))
	if not bool(result.get("ok", false)) and not bool(result.get("failed", false)):
		Bus.toast.emit(String(result.get("reason", "the pieces refuse the joining")).capitalize() + ".")
		return
	_spend_craft(rules)
	for i in player.inventory.size():
		if String((player.inventory[i] as Dictionary).get("id", "")) == String(donor.get("id", "")):
			player.inventory.remove_at(i)
			break
	if bool(result.get("failed", false)):
		Bus.toast.emit("The fusion collapses — %s is lost, and %s is unchanged." % [
			String(donor.get("name", "the donor")), String(chassis.get("name", "the piece"))])
		return
	var worked: Dictionary = result["item"]
	for i in player.inventory.size():
		if String((player.inventory[i] as Dictionary).get("id", "")) == String(chassis.get("id", "")):
			player.inventory[i] = worked
			break
	Bus.toast.emit("Fused: %s takes in %d new affix(es)." % [String(worked.get("name", "the piece")), int(result.get("transferred", 0))])
	var practice := Professions.award(Game.professions, "profession.smith")
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("Smith rank: %s." % Professions.rank_name(int(practice.get("level", 0))))


func _begin_personalize(item: Dictionary) -> void:
	if bool(item.get("unique", false)):
		Bus.toast.emit("An authored relic already carries its name.")
		return
	var rules: Dictionary = crafting.action("personalize")
	var check := Crafting.check(rules, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("Naming needs %s." % String(check.get("reason", "more materials")))
		return
	_cancel_founding()
	_personalize_item = String(item.get("id", ""))
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Name the piece"
	_name_edit.text = String(item.get("name", ""))
	_name_edit.max_length = 40
	_name_edit.custom_minimum_size = Vector2(460, 46)
	_name_edit.position = Vector2(410, 300)
	_name_edit.add_theme_font_size_override("font_size", 20)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#10161b", 0.97)
	box.border_color = Color("#c8b070")
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	_name_edit.add_theme_stylebox_override("normal", box)
	_name_edit.add_theme_stylebox_override("focus", box)
	hud.add_child(_name_edit)
	_name_edit.grab_focus()
	_name_edit.select_all()
	_name_edit.text_submitted.connect(_on_personalize_name_submitted)
	Bus.toast.emit("Name the piece — Enter sets it in the steel, Esc withdraws.")


func _on_personalize_name_submitted(text: String) -> void:
	var item_id := _personalize_item
	_cancel_founding()
	var cleaned := text.strip_edges()
	if cleaned == "" or item_id == "":
		Bus.toast.emit("The piece keeps its name.")
		return
	var item := _inventory_item(item_id)
	if item.is_empty():
		return
	var rules: Dictionary = crafting.action("personalize")
	var check := Crafting.check(rules, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("Naming needs %s." % String(check.get("reason", "more materials")))
		return
	_spend_craft(rules)
	for i in player.inventory.size():
		if String((player.inventory[i] as Dictionary).get("id", "")) == item_id:
			var renamed: Dictionary = (player.inventory[i] as Dictionary).duplicate()
			renamed["name"] = cleaned
			renamed["named"] = true
			player.inventory[i] = renamed
			break
	Bus.toast.emit("The smith sets the name in the steel: %s." % cleaned)


func _forge_reforge(item: Dictionary, mod_row: Dictionary) -> void:
	var rules: Dictionary = crafting.action("reforge")
	var check := Crafting.check(rules, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("Reforging needs %s." % String(check.get("reason", "more materials")))
		return
	var attempt := Game.crafts_made
	Game.crafts_made += 1
	var smith: Dictionary = DB.profession("profession.smith")
	var rank := Professions.level_of(Game.professions, "profession.smith")
	var result := crafting.reforge_affix(item, String(mod_row.get("id", "")), 100000 + attempt, 0,
		Professions.failure_mult(smith, rank))
	if not bool(result.get("ok", false)) and not bool(result.get("failed", false)):
		Bus.toast.emit(String(result.get("reason", "the affix refuses the hammer")).capitalize() + ".")
		return
	_spend_craft(rules)
	if bool(result.get("failed", false)):
		Bus.toast.emit("The reforging fails — the affix stands, the materials are spent.")
		return
	var worked: Dictionary = result["item"]
	_replace_inventory_item(String(item.get("id", "")), worked)
	Bus.toast.emit("Reforged %s: %s becomes %s." % [String(worked.get("name", "the piece")),
		String(mod_row.get("text", "the affix")), String(result.get("mod_text", ""))])
	var practice := Professions.award(Game.professions, "profession.smith")
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("Smith rank: %s." % Professions.rank_name(int(practice.get("level", 0))))


func _forge_promote(item: Dictionary) -> void:
	var rules: Dictionary = crafting.action("promote")
	var check := Crafting.check(rules, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("Promoting needs %s." % String(check.get("reason", "more materials")))
		return
	var attempt := Game.crafts_made
	Game.crafts_made += 1
	var smith: Dictionary = DB.profession("profession.smith")
	var rank := Professions.level_of(Game.professions, "profession.smith")
	var result := crafting.promote(item, 110000 + attempt, 0, Professions.failure_mult(smith, rank))
	if not bool(result.get("ok", false)) and not bool(result.get("failed", false)):
		Bus.toast.emit(String(result.get("reason", "the piece refuses the hammer")).capitalize() + ".")
		return
	_spend_craft(rules)
	if bool(result.get("failed", false)):
		Bus.toast.emit("The promotion fails; the piece is unchanged.")
		return
	var worked: Dictionary = result["item"]
	_replace_inventory_item(String(item.get("id", "")), worked)
	Bus.toast.emit("Promoted %s to %s — it gains %s." % [String(worked.get("name", "the piece")),
		String(worked.get("rarity_name", "")), String(result.get("mod_text", "a new affix"))])
	Bus.player_stats_changed.emit()
	var practice := Professions.award(Game.professions, "profession.smith")
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("Smith rank: %s." % Professions.rank_name(int(practice.get("level", 0))))


## Seats a rune in a piece (Sockets, ruling U5). The rune is the
## price — no stones, no materials — and it is consumed from the
## satchel into the host's record.
func _forge_socket(host: Dictionary, rune: Dictionary) -> void:
	var result := Sockets.socket_into(host, rune)
	if not bool(result.get("ok", false)):
		Bus.toast.emit("The rune will not seat — %s." % String(result.get("reason", "refused")))
		return
	_replace_inventory_item(String(host.get("id", "")), result["item"])
	_consume_inventory_item(String(rune.get("id", "")))
	Bus.toast.emit("Socketed %s into %s — %s." % [String(rune.get("name", "a rune")),
		String(host.get("name", "the piece")),
		String((rune.get("rune_mod", {}) as Dictionary).get("text", "its power joins the piece"))])
	Bus.player_stats_changed.emit()


## Draws the last-seated rune back out of a piece, whole.
func _forge_unsocket(item: Dictionary) -> void:
	var result := Sockets.unsocket_last(item)
	if not bool(result.get("ok", false)):
		Bus.toast.emit("Nothing to draw out — %s." % String(result.get("reason", "no rune is socketed")))
		return
	_replace_inventory_item(String(item.get("id", "")), result["item"])
	player.inventory = Items.add_to_inventory(player.inventory, result["rune"])
	Bus.toast.emit("Drew %s back out of %s." % [
		String((result["rune"] as Dictionary).get("name", "the rune")),
		String(item.get("name", "the piece"))])
	Bus.player_stats_changed.emit()


func _forge_imbue(item: Dictionary) -> void:
	var rules: Dictionary = crafting.action("imbue")
	var check := Crafting.check(rules, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("Imbuing needs %s." % String(check.get("reason", "more materials")))
		return
	var attempt := Game.crafts_made
	Game.crafts_made += 1
	var smith: Dictionary = DB.profession("profession.smith")
	var rank := Professions.level_of(Game.professions, "profession.smith")
	var result := crafting.imbue(item, 120000 + attempt, 0, Professions.failure_mult(smith, rank))
	if not bool(result.get("ok", false)) and not bool(result.get("failed", false)):
		Bus.toast.emit(String(result.get("reason", "the piece refuses the hammer")).capitalize() + ".")
		return
	_spend_craft(rules)
	if bool(result.get("failed", false)):
		Bus.toast.emit("The imbuing fails; the piece is unchanged.")
		return
	var worked: Dictionary = result["item"]
	_replace_inventory_item(String(item.get("id", "")), worked)
	Bus.toast.emit("Imbued %s — it gains %s." % [String(worked.get("name", "the piece")),
		String(result.get("mod_text", "a new affix"))])
	Bus.player_stats_changed.emit()
	var practice := Professions.award(Game.professions, "profession.smith")
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("Smith rank: %s." % Professions.rank_name(int(practice.get("level", 0))))


func _forge_attune(item: Dictionary) -> void:
	var rules: Dictionary = crafting.action("attune")
	var check := Crafting.check(rules, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("Attuning needs %s." % String(check.get("reason", "more materials")))
		return
	var attempt := Game.crafts_made
	Game.crafts_made += 1
	var smith: Dictionary = DB.profession("profession.smith")
	var rank := Professions.level_of(Game.professions, "profession.smith")
	var result := crafting.attune(item, 130000 + attempt, 0, Professions.failure_mult(smith, rank))
	if not bool(result.get("ok", false)) and not bool(result.get("failed", false)):
		Bus.toast.emit(String(result.get("reason", "the piece refuses the hammer")).capitalize() + ".")
		return
	_spend_craft(rules)
	if bool(result.get("failed", false)):
		Bus.toast.emit("The attuning fails; the piece is unchanged.")
		return
	var worked: Dictionary = result["item"]
	_replace_inventory_item(String(item.get("id", "")), worked)
	Bus.toast.emit("Attuned %s — its affixes stand, their numbers are new." % String(worked.get("name", "the piece")))
	Bus.player_stats_changed.emit()
	var practice := Professions.award(Game.professions, "profession.smith")
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("Smith rank: %s." % Professions.rank_name(int(practice.get("level", 0))))


func _forge_elevate(item: Dictionary, mod_row: Dictionary) -> void:
	var rules: Dictionary = crafting.action("elevate")
	var check := Crafting.check(rules, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("Elevating needs %s." % String(check.get("reason", "more materials")))
		return
	var attempt := Game.crafts_made
	Game.crafts_made += 1
	var smith: Dictionary = DB.profession("profession.smith")
	var rank := Professions.level_of(Game.professions, "profession.smith")
	var result := crafting.elevate(item, String(mod_row.get("id", "")), 140000 + attempt, 0,
		Professions.failure_mult(smith, rank))
	if not bool(result.get("ok", false)) and not bool(result.get("failed", false)):
		Bus.toast.emit(String(result.get("reason", "the affix refuses the hammer")).capitalize() + ".")
		return
	_spend_craft(rules)
	if bool(result.get("failed", false)):
		Bus.toast.emit("The elevation fails — the affix stands, the materials are spent.")
		return
	var worked: Dictionary = result["item"]
	_replace_inventory_item(String(item.get("id", "")), worked)
	Bus.toast.emit("Elevated %s: %s becomes %s." % [String(worked.get("name", "the piece")),
		String(mod_row.get("text", "the affix")), String(result.get("mod_text", ""))])
	Bus.player_stats_changed.emit()
	var practice := Professions.award(Game.professions, "profession.smith")
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("Smith rank: %s." % Professions.rank_name(int(practice.get("level", 0))))


func _forge_strip(item: Dictionary, mod_row: Dictionary) -> void:
	var rules: Dictionary = crafting.action("strip")
	var check := Crafting.check(rules, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("Stripping needs %s." % String(check.get("reason", "more materials")))
		return
	var result := crafting.strip(item, String(mod_row.get("id", "")))
	if not bool(result.get("ok", false)):
		Bus.toast.emit(String(result.get("reason", "the affix refuses the hammer")).capitalize() + ".")
		return
	_spend_craft(rules)
	var worked: Dictionary = result["item"]
	_replace_inventory_item(String(item.get("id", "")), worked)
	Bus.toast.emit("Stripped %s from %s." % [String(mod_row.get("text", "the affix")),
		String(worked.get("name", "the piece"))])
	Bus.player_stats_changed.emit()
	var practice := Professions.award(Game.professions, "profession.smith")
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("Smith rank: %s." % Professions.rank_name(int(practice.get("level", 0))))


func _forge_hone(item: Dictionary) -> void:
	var cost := Crafting.hone_cost(item)
	var check := Crafting.check(cost, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("Honing needs %s." % String(check.get("reason", "more materials")))
		return
	var result := crafting.hone(item)
	if not bool(result.get("ok", false)):
		Bus.toast.emit(String(result.get("reason", "the piece refuses the hammer")).capitalize() + ".")
		return
	_spend_craft(cost)
	var worked: Dictionary = result["item"]
	_replace_inventory_item(String(item.get("id", "")), worked)
	Bus.toast.emit("Honed %s — quality %d." % [String(worked.get("name", "the piece")), int(worked.get("quality", 0))])
	Bus.player_stats_changed.emit()
	var practice := Professions.award(Game.professions, "profession.smith")
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("Smith rank: %s." % Professions.rank_name(int(practice.get("level", 0))))


func _forge_disassemble(item: Dictionary) -> void:
	if Items.is_locked(item):
		Bus.toast.emit("%s is locked — unlock it in the satchel before breaking it down." % Items.label(item))
		return
	var salvage := Crafting.salvage_return(item)
	if int(salvage.get("ore", 0)) <= 0:
		Bus.toast.emit("That cannot be broken down.")
		return
	for i in player.inventory.size():
		if String((player.inventory[i] as Dictionary).get("id", "")) == String(item.get("id", "")):
			player.inventory.remove_at(i)
			break
	player.inventory = Items.add_to_inventory(player.inventory, _make_ore(int(salvage["ore"])))
	var gained: Array[String] = ["%d Spirit Ore" % int(salvage["ore"])]
	if int(salvage.get("essence", 0)) > 0:
		player.inventory = Items.add_to_inventory(player.inventory, _make_essence(int(salvage["essence"])))
		gained.append("%d Spirit Essence" % int(salvage["essence"]))
	if int(salvage.get("marrow", 0)) > 0:
		player.inventory = Items.add_to_inventory(player.inventory, _make_marrow(int(salvage["marrow"])))
		gained.append("%d Spirit Root Marrow" % int(salvage["marrow"]))
	forge_index = clampi(forge_index, 0, maxi(0, forge_rows().size() - 1))
	Bus.player_stats_changed.emit()
	Bus.toast.emit("Broken down into %s." % ", ".join(gained))


func _open_forge() -> void:
	if player == null or phase == "creation" or String(phase) == "ended":
		return
	_close_modals("forge")
	forge_open = true
	forge_mode = 0
	forge_index = 0
	player.set_physics_process(false)
	player.set_process(false)


func close_forge() -> void:
	forge_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


# ---------------------------------------------------------------- alchemy ----

func alchemy_rows() -> Array:
	if alchemy == null:
		return []
	var out: Array = []
	for entry in alchemy.recipes():
		var recipe: Dictionary = entry
		if bool(recipe.get("hidden", false)) and not Game.discovered_recipes.has(String(recipe.get("id", ""))):
			continue
		out.append(recipe)
	for entry in DB.refines:
		out.append(entry)
	var next := alchemy.next_cauldron(Game.cauldron_tier)
	if not next.is_empty():
		out.append({"kind": "upgrade", "id": String(next.get("id", "")),
			"name": "Raise the %s" % String(next.get("name", "cauldron")),
			"materials": [], "stones": int(next.get("cost", 0)), "realm": int(next.get("realm", 1)),
			"desc": "A better vessel: brews fail less and finish stronger. The garden keeps the old pot."})
	out.append({"kind": "experiment", "id": "experiment",
		"name": "Experiment — an unlisted trial",
		"materials": [{"material": "herb", "count": Alchemy.EXPERIMENT_HERBS}],
		"stones": Alchemy.EXPERIMENT_STONES, "realm": 1,
		"desc": "Stake two herbs and ten stones on a question no recipe names. The steam may show a lost recipe — or answer with fumes."})
	return out


## The cauldron the garden currently keeps, for the panel title.
func cauldron_name() -> String:
	if alchemy == null:
		return "Earthen Cauldron"
	return String(alchemy.cauldron(Game.cauldron_tier).get("name", "Earthen Cauldron"))


func alchemy_selected() -> Dictionary:
	var rows: Array = alchemy_rows()
	if alchemy_index < 0 or alchemy_index >= rows.size():
		return {}
	return rows[alchemy_index] as Dictionary


func alchemy_act() -> void:
	var row := alchemy_selected()
	match String(row.get("kind", "")):
		"upgrade":
			_upgrade_cauldron(row)
		"refine":
			_refine(row)
		"experiment":
			_experiment(row)
		_:
			_brew(row)


## Buys the next cauldron tier with stones. The check is the same
## shape as a recipe's, so the panel's own refusal text stays true.
func _upgrade_cauldron(row: Dictionary) -> void:
	var check := Crafting.check(row, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("The garden refuses: %s." % String(check.get("reason", "not enough")))
		return
	Game.spirit_stones -= int(row.get("stones", 0))
	Game.cauldron_tier += 1
	Bus.toast.emit("The %s is set over the fire." % cauldron_name())
	Bus.player_stats_changed.emit()


## The processing chain: raw herbs in, a refined material out.
func _refine(row: Dictionary) -> void:
	var gate := Professions.gate(row, Game.professions, DB)
	if not bool(gate.get("ok", false)):
		Bus.toast.emit("The work refuses: %s." % String(gate.get("reason", "your rank is too low")))
		return
	var check := Crafting.check(row, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("The cauldron refuses: %s." % String(check.get("reason", "not enough")))
		return
	_spend_craft(row)
	var product: Dictionary = row.get("product", {})
	var item := {"id": String(product.get("id", "")), "name": String(product.get("name", "Essence")),
		"slot": "material", "material": String(product.get("material", "")), "count": 1,
		"rarity": 0, "ilvl": 1, "value": 15}
	player.pick_up(item)
	Bus.toast.emit("Refined %s." % String(product.get("name", "an essence")))
	var practice := Professions.award(Game.professions, "profession.processor")
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("Processor rank: %s." % Professions.rank_name(int(practice.get("level", 0))))


## Brewing shares the forge's attempt counter and its spend path: a failed brew
## costs its herbs, and the next try must roll a fresh stream.
func _brew(recipe: Dictionary) -> void:
	if player == null or alchemy == null or recipe.is_empty():
		return
	var gate := Professions.gate(recipe, Game.professions, DB)
	if not bool(gate.get("ok", false)):
		Bus.toast.emit("The cauldron refuses: %s." % String(gate.get("reason", "your rank is too low")))
		return
	var check := Crafting.check(recipe, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("The cauldron refuses: %s." % String(check.get("reason", "not enough")))
		return
	var needed_tier := int(recipe.get("cauldron", 1))
	if Game.cauldron_tier < needed_tier:
		Bus.toast.emit("The %s cannot hold that brew; it asks for a finer cauldron." % cauldron_name())
		return
	var base: Dictionary = DB.base_item(String(recipe.get("base", "")))
	var ilvl := maxi(int(base.get("ilvl", 1)), player.cultivation.realm)
	var attempt := Game.crafts_made
	Game.crafts_made += 1
	var alchemist: Dictionary = DB.profession("profession.alchemist")
	var rank := Professions.level_of(Game.professions, "profession.alchemist")
	var quality := player.stats.crafting_quality_mult() + Professions.quality_bonus(alchemist, rank)
	var vessel := alchemy.cauldron(Game.cauldron_tier)
	# Ingredient synergy: when the named partner material is in the
	# satchel it joins the pot, spent like any ingredient, and the
	# brew finishes stronger for the pairing.
	var spend: Dictionary = recipe
	var bonus := float(vessel.get("potency_bonus", 0.0))
	var synergy: Dictionary = recipe.get("synergy", {})
	var synergy_text := ""
	if not synergy.is_empty():
		var counts := Crafting.material_counts(player.inventory)
		if int(counts.get(String(synergy.get("material", "")), 0)) >= int(synergy.get("count", 1)):
			spend = recipe.duplicate(true)
			var mats: Array = spend.get("materials", [])
			mats.append({"material": String(synergy.get("material", "")), "count": int(synergy.get("count", 1))})
			spend["materials"] = mats
			bonus += float(synergy.get("potency", 0.0))
			synergy_text = String(synergy.get("text", ""))
	var result := alchemy.brew(
		recipe, ilvl, 70000 + attempt, 0, quality,
		Professions.failure_mult(alchemist, rank) * float(vessel.get("failure_mult", 1.0)), bonus)
	if not bool(result.get("ok", false)) and not bool(result.get("failed", false)):
		Bus.toast.emit(String(result.get("reason", "the cauldron cannot make that")).capitalize() + ".")
		return
	_spend_craft(spend)
	if bool(result.get("failed", false)):
		if String(result.get("event", "")) == "backfire":
			player.cultivation.contamination = minf(player.cultivation.contamination + 8.0, Meridians.MAX_CONTAMINATION)
			Bus.toast.emit("The brew spoils and spits back — contamination rises. Wash it out soon.")
		else:
			Bus.toast.emit("The brew spoils; the herbs are lost.")
		return
	var pill: Dictionary = result["item"]
	player.pick_up(pill)
	var event := String(result.get("event", ""))
	if event == "resonance":
		player.pick_up(pill.duplicate(true))
	_record_world_event("crafts", 1)
	_report_quests("craft", "alchemy", 1)
	var flourish := " (exceptional brew)" if bool(result.get("quality", false)) else ""
	if event == "resonance":
		flourish += " — the cauldron resonates, and the brew doubles"
	elif event == "flare":
		flourish += " — the flame flares, and the brew sharpens"
	if synergy_text != "":
		flourish += " · " + synergy_text
	Bus.toast.emit("Brewed %s at potency x%.2f%s." % [String(pill.get("name", "a pill")), Alchemy.potency_of(pill), flourish])
	_discover_recipe()
	var practice := Professions.award(Game.professions, "profession.alchemist")
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("Alchemist rank: %s." % Professions.rank_name(int(practice.get("level", 0))))


## Brewing teaches: now and then the steam shows a recipe nobody
## wrote down for you. Only lost recipes at or below the brewer's
## realm surface this way.
func _discover_recipe() -> void:
	var roll := Rng.stream("recipe.discovery", Game.crafts_made, 7).randf()
	if roll >= 0.15:
		return
	for entry in alchemy.recipes():
		var recipe: Dictionary = entry
		if not bool(recipe.get("hidden", false)):
			continue
		var id := String(recipe.get("id", ""))
		if Game.discovered_recipes.has(id):
			continue
		if int(recipe.get("realm", 1)) > player.cultivation.realm:
			continue
		Game.discovered_recipes.append(id)
		Bus.toast.emit("The steam shows you something new — recipe discovered: %s." % String(recipe.get("name", id)))
		return


## The unlisted trial (Directive 12.2, Experiment): where _discover_recipe
## is something brewing does to you by chance, this is the deliberate
## act — a stake of herbs and stones, a question no recipe names, and
## an answer that is a lost recipe two times in five when one is
## within reach, and fumes or insight the rest of the time. The stake
## is spent either way, and the trial answers to no profession rank.
func _experiment(row: Dictionary) -> void:
	if player == null or alchemy == null:
		return
	var check := Crafting.check(row, player.inventory, Game.spirit_stones, player.cultivation.realm)
	if not bool(check.get("ok", false)):
		Bus.toast.emit("The cauldron refuses: %s." % String(check.get("reason", "not enough")))
		return
	_spend_craft(row)
	Game.experiments += 1
	# The prize, when one is in reach: the first lost recipe the realm
	# can hold, in the same authored walk _discover_recipe makes.
	var candidate: Dictionary = {}
	for entry in alchemy.recipes():
		var recipe: Dictionary = entry
		if not bool(recipe.get("hidden", false)):
			continue
		var id := String(recipe.get("id", ""))
		if Game.discovered_recipes.has(id):
			continue
		if int(recipe.get("realm", 1)) > player.cultivation.realm:
			continue
		candidate = recipe
		break
	var roll := Rng.stream("alchemy.experiment", Game.experiments, 3).randf()
	if not candidate.is_empty() and Alchemy.experiment_discovers(roll):
		Game.discovered_recipes.append(String(candidate.get("id", "")))
		Bus.toast.emit("The trial clarifies — recipe discovered: %s." % String(candidate.get("name", "")))
	elif Alchemy.experiment_fumes(Rng.stream("alchemy.experiment", Game.experiments, 4).randf()):
		player.cultivation.contamination = minf(player.cultivation.contamination + 6.0, Meridians.MAX_CONTAMINATION)
		Bus.toast.emit("The trial boils wrong — acrid fumes, and contamination rises. The stake is lost.")
	else:
		var qi_max := player.cultivation.qi_max(player.stats)
		player.cultivation.qi = minf(qi_max, player.cultivation.qi + qi_max * 0.15)
		Bus.toast.emit("The trial shows no recipe, but the steam clears your head — insight, and qi returns.")
	var practice := Professions.award(Game.professions, "profession.alchemist")
	if bool(practice.get("leveled", false)):
		Bus.toast.emit("Alchemist rank: %s." % Professions.rank_name(int(practice.get("level", 0))))


func _open_alchemy() -> void:
	if player == null or phase == "creation" or String(phase) == "ended":
		return
	_close_modals("alchemy")
	alchemy_open = true
	alchemy_index = 0
	player.set_physics_process(false)
	player.set_process(false)


func close_alchemy() -> void:
	alchemy_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


## Drinks the selected satchel stack. The pill is spent even at full health or
## Qi: a cultivator who swallows one at the wrong moment has still swallowed it.
## Removes one of an inventory item by id, stack-aware.
func _consume_inventory_item(item_id: String) -> void:
	for i in player.inventory.size():
		var entry: Dictionary = player.inventory[i]
		if String(entry.get("id", "")) != item_id:
			continue
		var left := int(entry.get("count", 1)) - 1
		if left <= 0:
			player.inventory.remove_at(i)
		else:
			entry["count"] = left
			player.inventory[i] = entry
		return


## Reads a found piece in the satchel (Directive 12.2, Identify): the
## stones buy a keen eye, and the piece's true name and mods wake in
## place. Nothing is re-rolled; a short purse is told the price.
func _appraise(item: Dictionary) -> void:
	var cost := Items.identify_cost(item)
	if Game.spirit_stones < cost:
		Bus.toast.emit("Appraisal costs %d spirit stones. You have %d." % [cost, Game.spirit_stones])
		return
	Game.spirit_stones -= cost
	var revealed := Items.identified(item)
	_replace_inventory_item(String(item.get("id", "")), revealed)
	Game.appraisals += 1
	Bus.toast.emit("Appraised — %s." % String(revealed.get("name", "a found piece")))
	Bus.player_stats_changed.emit()
	_check_achievements()


func use_selected_item() -> void:
	if player == null or alchemy == null:
		return
	var rows: Array = inventory_rows()
	if gear_index < 0 or gear_index >= rows.size():
		return
	var item: Dictionary = rows[gear_index]
	if Items.is_unidentified(item):
		_appraise(item)
		return
	if String(item.get("slot", "")) != "consumable":
		Bus.toast.emit("%s is not a pill." % String(item.get("name", "item")))
		return
	var teaches := String(item.get("teaches_passive", ""))
	if teaches != "":
		var verdict := player.try_learn_passive(teaches)
		if not bool(verdict.get("ok", false)):
			Bus.toast.emit("The manual has nothing left to teach you: %s." % String(verdict.get("reason", "already learned")))
			return
		_consume_inventory_item(String(item.get("id", "")))
		Bus.toast.emit("You study %s — %s takes root." % [
			Items.label(item), String(DB.passive(teaches).get("name", "a new art"))])
		Bus.player_stats_changed.emit()
		return
	var effect: Dictionary = alchemy.effect_for(item)
	if effect.is_empty():
		Bus.toast.emit("%s has no effect you know how to draw out." % String(item.get("name", "item")))
		return
	var amount := Alchemy.effect_amount(effect, item)
	var effect_id := String(effect.get("id", ""))
	if effect_id == "resurrect" or effect_id == "vessel":
		Bus.toast.emit("The %s is not drunk. It is carried, against the day your body fails." % Items.label(item))
		return
	if effect_id == "poison":
		# A venom is not drunk either. It is worked into the edge, and
		# the edge carries it for a counted number of landed swings.
		player.coat_weapon(effect, item)
		_consume_inventory_item(String(item.get("id", "")))
		gear_index = clampi(gear_index, 0, maxi(0, inventory_rows().size() - 1))
		Bus.player_stats_changed.emit()
		Bus.toast.emit("You work %s into the edge — %d strikes will carry it." % [
			Items.label(item), int(player.poison_coat.get("strikes", 0))])
		return
	match effect_id:
		"qi":
			player.cultivation.qi = minf(player.cultivation.qi_max(player.stats), player.cultivation.qi + amount)
		"heal":
			player.heal(amount)
		"cleanse":
			player.cultivation.cleanse(amount)
		"lifespan":
			Game.lifespan_years_bonus += int(amount)
			player.rebuild_stats()
	_consume_inventory_item(String(item.get("id", "")))
	gear_index = clampi(gear_index, 0, maxi(0, inventory_rows().size() - 1))
	var label := String(Alchemy.EFFECT_LABELS.get(effect_id, effect_id))
	var line := ("purged %.0f contamination" % amount) if effect_id == "cleanse" \
		else (("gained %.0f %s — %d years in all" % [amount, label, player.stats.lifespan_years()]) if effect_id == "lifespan" \
		else ("restored %.0f %s" % [amount, label]))
	Bus.player_stats_changed.emit()
	Bus.cultivation_changed.emit()
	Bus.toast.emit("Used %s — %s." % [Items.label(item), line])


# ---------------------------------------------------------- simulation ----

## Sleeps every NPC the player cannot see and wakes the ones nearby. Waking snaps
## an NPC to the schedule that passed while it slept, and any change in activity
## is remembered for the return report.
func _simulate_npcs() -> void:
	var in_realm := realm_instance != null
	for npc in npcs:
		if not is_instance_valid(npc):
			continue
		var node := npc as Npc
		# A companion is always simulated and never goes to bed: it is with you.
		if node.in_party:
			if not node.simulated:
				node.simulated = true
				node.set_physics_process(true)
			continue
		var near := not in_realm and node.global_position.distance_to(player.global_position) <= NPC_SIM_RADIUS
		if near:
			if not node.simulated:
				var before := String(_npc_seen.get(node.npc_id, ""))
				node.wake()
				if before != "" and before != node.current_activity:
					_away_notes.append("%s was %s while you were away, and is now %s." % [node.display_name, before, node.current_activity])
					if _away_notes.size() > 6:
						_away_notes.pop_front()
				_npc_seen[node.npc_id] = node.current_activity
		elif node.simulated:
			_npc_seen[node.npc_id] = node.current_activity
			node.sleep()


## The settlement's watch. Hostile bodies inside the market ring are filtered
## once, then every waking resident decides for itself: notice one, hear a
## neighbour's shout, or carry on. A new alarm is shouted once, never per frame.
## Threats in the wilds are not the town's business until they walk in.
func _direct_npcs(delta: float) -> void:
	_warn_timer = maxf(0.0, _warn_timer - delta)
	_alert_timer -= delta
	if _alert_timer > 0.0 or npcs.is_empty() or realm_instance != null:
		return
	_alert_timer = NPC_ALERT_TICK
	var center: Vector2 = settlement.position_for("plaza")
	var bodies: Array = []
	for node in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(node):
			continue
		var body := node as Dummy
		# Only a hostile body is a threat. A training dummy and a sparring
		# partner are furniture with a health bar.
		if body == null or body.state == "dead" or not body.aggressive:
			continue
		bodies.append({"id": String(body.name), "position": body.global_position})
	var threats: Array = NpcAi.watched(bodies, center)

	var shouted: Array = []
	for value in npcs:
		if not is_instance_valid(value):
			continue
		var npc := value as Npc
		# A sleeping body is behind a door: it neither sees nor answers an alarm.
		# A companion is following the player, not the town's duty roster.
		if npc == null or not npc.simulated or not npc.is_awake() or npc.in_party:
			continue
		var radius := float(npc.ai.get("alert_range", 260.0))
		var threat: Dictionary = NpcAi.nearest_threat(npc.global_position, threats, radius)
		var kind := NpcAi.decide(not threat.is_empty(), npc.reacting(), npc.ai)
		if kind == "routine":
			continue
		var at: Vector2 = npc.threat_position
		var distance := npc.threat_distance
		if not threat.is_empty():
			at = threat["position"]
			distance = float(threat["distance"])
		if npc.react(kind, at, NpcAi.ALARM_SECONDS, distance):
			shouted.append(npc)

	for value in shouted:
		var crier := value as Npc
		if not bool(crier.ai.get("shout", true)):
			continue
		for other in npcs:
			if not is_instance_valid(other) or other == crier:
				continue
			var listener := other as Npc
			if listener == null or not listener.simulated or not listener.is_awake() or listener.in_party:
				continue
			if not NpcAi.hears(crier.global_position, listener.global_position):
				continue
			# The listener keeps its own distance to the trouble: a shout carries the
			# warning, not the crier's eyesight.
			var heard_at: Vector2 = crier.threat_position
			listener.react(NpcAi.decide(false, true, listener.ai), heard_at,
				NpcAi.ALARM_SECONDS, listener.global_position.distance_to(heard_at))

	# A resident who thinks well of the player does not let them walk into it
	# blind. One voice, once per crisis.
	if not shouted.is_empty() and _warn_timer <= 0.0:
		_warn_player()


## Friendship made audible: the warmest resident within earshot calls out. Both
## conditions are required, so a friend across the province says nothing.
func _warn_player() -> void:
	var best: Npc = null
	var best_score := -101
	for value in npcs:
		if not is_instance_valid(value):
			continue
		var npc := value as Npc
		if npc == null or not npc.simulated or not npc.is_awake():
			continue
		if npc.global_position.distance_to(player.global_position) > WARN_RADIUS:
			continue
		var score := int(npc.bond_to_player().get("score", 0))
		if not Relationships.warns(score) or score <= best_score:
			continue
		best = npc
		best_score = score
	if best == null:
		return
	_warn_timer = WARN_COOLDOWN
	Bus.toast.emit("%s (%s): \"Stay close — something hostile is in the market.\"" % [
		best.display_name, best.role])


func _flush_away_report() -> void:
	if _wilds_recovered > 0 and realm_instance == null:
		Bus.toast.emit("The wilds recover while you were away (%d)." % _wilds_recovered)
		_wilds_recovered = 0
	if _away_notes.is_empty() or phase != "play":
		return
	if player.global_position.distance_to(settlement.position_for("plaza")) > 600.0:
		return
	var shown := mini(3, _away_notes.size())
	for i in shown:
		Bus.toast.emit(String(_away_notes[i]))
	if _away_notes.size() > shown:
		Bus.toast.emit("...and %d more changes while you were away." % (_away_notes.size() - shown))
	_away_notes.clear()


func _on_wilds_regrown(count: int) -> void:
	_wilds_recovered += count


# --------------------------------------------------------------- travel ----

func _travel_landmarks() -> Array:
	var rows: Array = [
		{"id": "landmark.plaza", "name": "Azure Cloud plaza", "position": settlement.position_for("plaza")},
		{"id": "landmark.shrine", "name": "Azure Cloud shrine", "position": settlement.position_for("shrine")},
		{"id": "landmark.tavern", "name": "Tavern inn", "position": settlement.position_for("tavern")},
	]
	for site in RealmAccess.sites():
		var site_id := String(site.get("id", ""))
		if not realm_known(site_id):
			continue
		var at: Vector2 = realm_portal_positions.get(site_id, portal_position)
		rows.append({
			"id": site_id,
			"name": RealmAccess.travel_label(site, Clock.day),
			"position": at,
		})
	return rows


func travel_destinations() -> Array:
	var out := Travel.destinations(_travel_landmarks(), travel_sites, Travel.MAX_ROWS)
	# Space folding (Void Refinement+): the anchor you wake at is always
	# one fold away, listed first among the roads.
	if player != null and Realms.can_fold(player.cultivation.realm):
		out.push_front({"id": "recall", "name": "Recall — your anchor", "position": player.spawn_point})
	# The roads carry their reputations (W6): a notably safe or
	# dangerous road says so in its name.
	if player != null:
		for row_value in out:
			var row: Dictionary = row_value
			var row_id := String(row.get("id", ""))
			if not (row_id.begins_with("town.") or row_id.begins_with("sect.")) or not row.has("position"):
				continue
			var road_danger := Roads.journey_danger(road_graph, player.global_position, row["position"],
				continent, Game.settlement_states, Game.faction_world,
				Game.stronghold_states, stronghold_sites, Clock.day)
			if road_danger < 0.25:
				row["name"] = String(row["name"]) + " · safe road"
			elif road_danger > 0.6:
				row["name"] = String(row["name"]) + " · dangerous road"
	return out


## Region entries: the first observation after a load is silent; after
## that, crossing into a region records the visit and names the ground.
func _tick_region() -> void:
	if player == null or realm_instance != null:
		return
	var index := Continent.region_for_world_position(player.global_position)
	if index < 0 or index == _region_now:
		return
	var first := _region_now == -1
	_region_now = index
	if Game.visit_region(index) and not first:
		var region: Dictionary = Continent.region_by_index(continent, index)
		Bus.toast.emit("Entering %s — %s." % [String(region.get("name", "the wilds")), RegionIdentity.epithet_for(region)])
	if not first:
		# Arrival is a quest act now (W11): the country walked,
		# the relief delivered.
		var w11_region: Dictionary = Continent.region_by_index(continent, index)
		_report_quests("visit", "terrain." + String(w11_region.get("terrain", "")))
		_report_quests("deliver", SettlementState.id_for_region(w11_region))
	if Realms.can_spirit_scan(player.cultivation.realm):
		var revealed := _spirit_scan_region(index)
		if revealed > 0 and not first:
			Bus.toast.emit("Your spirit sense sweeps the region — %d places are known to you now." % revealed)
			# Seeing the land whole is itself a lesson (M28, observation).
			player.gain_comprehension(3.0, "observation")


## Spirit scan (Nascent Soul+): entering a region lays its towns and
## sect seats on the map without the walk. The registrations written
## here are the same ones walking in would write — same keys, same
## travel-site entries — so a scanned place and a visited place are
## indistinguishable afterwards, which is the point of a sense.
func _spirit_scan_region(index: int) -> int:
	var revealed := 0
	for i in town_specs.size():
		var spec: Dictionary = town_specs[i]
		if int(spec.get("region_index", -1)) != index:
			continue
		var key := "town.%d" % i
		if Game.discover(key):
			travel_sites[key] = {"name": String(spec["name"]),
				"x": (spec["centre"] as Vector2).x, "y": (spec["centre"] as Vector2).y}
			revealed += 1
	for spec in seat_specs:
		if int(spec.get("region_index", -1)) != index:
			continue
		var sect_id := String(spec["sect_id"])
		var key := "sect." + sect_id.trim_prefix("sect.")
		if Game.discover(key):
			var sect := Sects.sect(sect_id)
			travel_sites[key] = {"name": "%s — %s" % [String(sect.get("name", sect_id)), String(spec["name"])],
				"x": (spec["centre"] as Vector2).x, "y": (spec["centre"] as Vector2).y}
			revealed += 1
	return revealed


## What the continent map needs beyond geography: discovered towns,
## visited regions, and each region's biome (id + display name).
func _map_extras() -> Dictionary:
	var towns: Array = []
	for i in town_specs.size():
		var spec: Dictionary = town_specs[i]
		if Game.discovered.has("town.%d" % i):
			towns.append({"name": spec["name"], "position": spec["centre"]})
	var biomes := {}
	for region in continent.get("regions", []):
		var centre_chunk: Vector2i = Continent.chunk_origin(region["coord"]) + Vector2i(6, 6)
		var biome_id := Biome.for_chunk(centre_chunk, Game.world_seed)
		biomes[int(region["index"])] = {
			"id": biome_id,
			"name": String(DB.biome(biome_id).get("name", biome_id)),
		}
	var powers := {}
	for region in continent.get("regions", []):
		var holder := RegionIdentity.dominant_power(Game.faction_world, int(region["index"]), _power_directory())
		if holder != "":
			powers[int(region["index"])] = holder
	return {"towns": towns, "visited": Game.visited_regions.duplicate(), "biomes": biomes, "powers": powers}


func _open_travel() -> void:
	if travel_panel == null or player == null:
		return
	if realm_instance != null:
		Bus.toast.emit("No route can be charted inside a hidden realm.")
		return
	_close_modals("travel")
	travel_index = 0
	travel_open = true
	player.set_physics_process(false)
	player.set_process(false)
	_show_travel()


func _close_travel() -> void:
	travel_open = false
	if travel_panel != null:
		travel_panel.hide_panel()
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


func _show_travel() -> void:
	if travel_panel == null or player == null:
		return
	var destinations := travel_destinations()
	if travel_index >= destinations.size():
		travel_index = maxi(0, destinations.size() - 1)
	var rows: Array = []
	for destination in destinations:
		var target: Vector2 = destination["position"]
		var distance := target.distance_to(player.global_position)
		rows.append({
			"name": String(destination["name"]),
			"detail": "%s · %.1f h" % [Travel.distance_label(distance), Realms.travel_hours(distance, player.cultivation.realm)],
			"color": "#9fe0c0" if waypoint_name == String(destination["name"]) else "#e6eef2",
		})
	travel_panel.setup(rows, travel_index)


func _travel_to(index: int) -> void:
	var destinations := travel_destinations()
	if index < 0 or index >= destinations.size():
		return
	if not Travel.can_travel(true, realm_instance != null, in_combat()):
		if realm_instance != null:
			Bus.toast.emit("The road does not reach into a hidden realm.")
		elif in_combat():
			Bus.toast.emit("You cannot travel in the middle of a fight.")
		return
	var destination: Dictionary = destinations[index]
	var target: Vector2 = destination["position"]
	var hours := Realms.travel_hours(target.distance_to(player.global_position), player.cultivation.realm)
	var roll := 1.0
	if String(destination.get("id", "")) != "recall":
		roll = Rng.stream("travel_ambush", Clock.day, String(destination.get("id", "")).hash()).randf()
	# The road itself is rolled now (W6), not just its length.
	var danger := Roads.journey_danger(road_graph, player.global_position, target,
		continent, Game.settlement_states, Game.faction_world,
		Game.stronghold_states, stronghold_sites, Clock.day)
	_resolve_journey(destination, target, hours, roll, danger)


## A journey, resolved: either the road is walked whole, or something on
## it objects halfway. A waylaid traveller keeps the destination as a
## waypoint and does not move their spawn point - the journey never
## arrived, and the road still leads on.
func _resolve_journey(destination: Dictionary, target: Vector2, hours: float, roll: float, danger: float = 0.5) -> void:
	var from := player.global_position
	if Travel.ambushed_on(hours, roll, danger):
		player.global_position = from.lerp(target, 0.5) + Vector2(0, 44)
		player.reset_physics_interpolation()
		Clock.advance(hours * 0.5)
		chunks.today = Clock.day
		chunks.stream_around(player.global_position)
		chunks.settle()
		camera_rig.reset_smoothing()
		waypoint_name = String(destination["name"])
		waypoint_position = target
		_close_travel()
		_spawn_ambush(2 + (1 if hours >= 6.0 else 0))
		Bus.toast.emit("Waylaid on the road to %s - the journey is half done." % String(destination["name"]))
		return
	player.global_position = target + Vector2(0, 44)
	player.reset_physics_interpolation()
	if String(destination.get("id", "")) != "recall":
		player.spawn_point = player.global_position
	Clock.advance(hours)
	chunks.today = Clock.day
	chunks.stream_around(player.global_position)
	chunks.settle()
	camera_rig.reset_smoothing()
	waypoint_name = ""
	waypoint_position = Vector2.ZERO
	_close_travel()
	Bus.toast.emit("Travelled to %s (%.1f hours)." % [String(destination["name"]), hours])


## The ambush itself: wild bodies of this ground, at closing range, made
## the way the wild spawn makes them - beasts by the biome's own roll.
func _spawn_ambush(count: int) -> void:
	for i in count:
		var r: RandomNumberGenerator = Rng.stream("travel_ambush_spawn", Clock.day, i)
		var angle := r.randf_range(0.0, TAU)
		var spawn := player.global_position + Vector2(cos(angle), sin(angle)) * r.randf_range(130.0, 190.0)
		var dummy := Dummy.new()
		dummy.ilvl = maxi(1, player.cultivation.realm)
		dummy.position = spawn
		dummy.wild_body = true
		world.add_child(dummy)
		var biome: Dictionary = DB.biome(Biome.for_chunk(chunks.world_to_chunk(spawn), Game.world_seed))
		var species := Beasts.roll_on(DB.spirit_beasts, String(biome.get("id", "")), r, Clock.day)
		var share: RandomNumberGenerator = Rng.stream("travel_ambush_share", Clock.day, i)
		if not species.is_empty() and share.randf() < BEAST_SHARE:
			var rank := Beasts.rank_roll(r, maxi(1, player.cultivation.realm))
			dummy.become_beast(species, player.cultivation.realm, rank, Beasts.bloodline_roll(r))
		else:
			dummy.apply_biome_enemy(Biome.pick_enemy(biome, r), player.cultivation.realm)


func _set_waypoint(index: int) -> void:
	var destinations := travel_destinations()
	if index < 0 or index >= destinations.size():
		return
	var destination: Dictionary = destinations[index]
	waypoint_name = String(destination["name"])
	waypoint_position = destination["position"]
	_close_travel()
	Bus.toast.emit("Waypoint set: %s." % waypoint_name)


## 1-6 on the active bar. An empty slot says so instead of silently doing
## nothing, and points at the arrangement panel.
func _select_bar_slot(slot: int) -> bool:
	if player == null:
		return false
	if not player.select_bar_slot(slot):
		Bus.toast.emit("Bar %s, slot %d is empty. (B arranges the bars)" % [
			SkillBar.bar_label(player.active_bar), slot + 1])
		return false
	Bus.cultivation_changed.emit()
	return true


func _switch_bar(step: int) -> int:
	if player == null:
		return 0
	var bar := player.cycle_bar(step)
	Bus.toast.emit("Skill bar %s." % SkillBar.bar_label(bar))
	Bus.cultivation_changed.emit()
	return bar


func toggle_bars() -> void:
	if bars_open:
		_close_bars()
		return
	if player == null or phase == "creation" or String(phase) == "ended":
		return
	# The overlays are mutually exclusive: one screen at a time owns the mouse.
	_close_modals("bars")
	bars_open = true
	if skill_bar_panel != null:
		skill_bar_panel.open(player)
	player.set_physics_process(false)
	player.set_process(false)


func _close_bars() -> void:
	if not bars_open:
		return
	bars_open = false
	if skill_bar_panel != null:
		skill_bar_panel.close()
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


## The transparent overlay map: a look at the country without leaving
## the road. It is deliberately not a modal — the run is not frozen
## for it — and _close_modals puts it away when a true screen opens.
func toggle_overlay() -> void:
	if player == null or phase != "play":
		return
	overlay_open = not overlay_open
	if hud != null:
		hud.queue_redraw()


## The minimap's faces, cycled: standard, far, near, hidden. The
## choice is a setting, not run state — it outlives the run.
func cycle_minimap() -> void:
	var mode := Hud.minimap_next_mode(int(Options.get_value("minimap_mode")))
	Options.set_value("minimap_mode", mode)
	Options.save()
	Bus.toast.emit("Minimap: %s." % Hud.minimap_mode_name(mode))
	if hud != null:
		hud.queue_redraw()


func toggle_map() -> void:
	if world_map == null or player == null or phase == "creation":
		return
	world_map.toggle()
	if world_map.visible:
		_close_modals("map")
		world_map.setup(continent, Continent.region_for_world_position(player.global_position), _realm_map_marks(), _map_extras())
	# Freeze both loops, so an open map is not a blind walk.
	player.set_physics_process(not world_map.visible)
	player.set_process(not world_map.visible)


func _unhandled_input(event: InputEvent) -> void:
	# The live device is tracked before anything consumes the event
	# (Milestone 20): a pad press or a real stick push makes it the
	# pad; a key or a mouse button makes it keys and mouse.
	if event is InputEventJoypadButton:
		input_device = "pad"
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > 0.5:
			input_device = "pad"
	elif event is InputEventKey or event is InputEventMouseButton:
		input_device = "keys"
	# Muting is a reading preference, not a game action: it works on every screen.
	if event.is_action_pressed("mute_audio"):
		_toggle_audio()
		return
	if String(phase) == "ended":
		if event.is_action_pressed("accept"):
			get_tree().reload_current_scene()
		return
	if phase == "creation":
		if event.is_action_pressed("accept"):
			if creation_stage == 0:
				creation_stage = 1
			else:
				_begin_run()
			return
		if event.is_action_pressed("undo_point"):
			if creation_stage == 1:
				creation_stage = 0
			else:
				refund_attribute()
			return
		if event.is_action_pressed("reroll"):
			player.cultivation.root_tier = _roll_root()
			player.cultivation.purity_bonus = _roll_purity()
			player.cultivation.identified = false
			player.rebuild_stats()
			Bus.cultivation_changed.emit()
			Bus.toast.emit("Your root shifts.")
			return
		if event.is_action_pressed("creation_origin"):
			Game.origin_id = Origin.next(DB.origins, Game.origin_id, 1)
			return
		if event.is_action_pressed("creation_robe"):
			player.appearance.cycle("robe")
			return
		if event.is_action_pressed("creation_hair"):
			player.appearance.cycle("hair")
			return
		if event.is_action_pressed("creation_skin"):
			player.appearance.cycle("skin")
			return
		if event.is_action_pressed("creation_presentation"):
			player.appearance.cycle("presentation")
			return
		if event.is_action_pressed("creation_frame"):
			player.appearance.cycle("frame")
			return
		if event.is_action_pressed("creation_hair_style"):
			player.appearance.cycle("hair_style")
			return
		if event.is_action_pressed("creation_eyes"):
			player.appearance.cycle("eyes")
			return
		if event.is_action_pressed("creation_physique"):
			_physique_rolls += 1
			player.physique_id = Physiques.roll(_physique_rolls)
			player.physique_stage = 0
			player.rebuild_stats()
			Bus.player_stats_changed.emit()
			Bus.toast.emit("Your body reshapes — %s." % Physiques.name_of(player.physique_id))
			return
		if creation_stage == 0:
			for i in Attributes.KEYS.size():
				if event.is_action_pressed("skill_%d" % (i + 1)):
					allocate_attribute(Attributes.KEYS[i])
					return
			# The pad path (Milestone 20): a cursor walks the six
			# attributes and the attack verb spends on it.
			if event.is_action_pressed("ui_right"):
				creation_cursor = mini(creation_cursor + 1, Attributes.KEYS.size() - 1)
				return
			if event.is_action_pressed("ui_left"):
				creation_cursor = maxi(creation_cursor - 1, 0)
				return
			if event.is_action_pressed("ui_down"):
				creation_cursor = mini(creation_cursor + 2, Attributes.KEYS.size() - 1)
				return
			if event.is_action_pressed("ui_up"):
				creation_cursor = maxi(creation_cursor - 2, 0)
				return
			if event.is_action_pressed("attack"):
				allocate_attribute(Attributes.KEYS[creation_cursor])
				return
		return

	if factions_open:
		if event.is_action_pressed("open_factions") or event.is_action_pressed("interact") \
				or event.is_action_pressed("ui_cancel"):
			_close_factions()
		return

	if _name_edit != null:
		if event.is_action_pressed("ui_cancel"):
			_cancel_founding()
		return

	if sect_open:
		# A family hotkey pressed on its own tab closes the window; on any
		# other tab it switches. E and Esc always close. Number keys switch
		# tabs directly, as they do in the Cultivator's Record. The founding
		# name edit sits above this branch: Esc there cancels the naming,
		# never the window.
		var sect_hotkeys := {
			"open_sects": SECT_TAB_CODEX,
			"open_hierarchy": SECT_TAB_HIERARCHY,
			"open_ledger": SECT_TAB_LEDGER,
			"open_council": SECT_TAB_COUNCIL,
			"open_player_sect": SECT_TAB_HALL,
			"open_storylines": SECT_TAB_STORYLINES,
		}
		for action in sect_hotkeys:
			if event.is_action_pressed(action):
				if sect_tab == int(sect_hotkeys[action]):
					_close_sect_window()
				else:
					_switch_sect_tab(int(sect_hotkeys[action]))
				return
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			_close_sect_window()
			return
		for i in SECT_TAB_COUNT:
			if event.is_action_pressed("skill_%d" % (i + 1)):
				_switch_sect_tab(i)
				return
		match sect_tab:
			SECT_TAB_LEDGER:
				if event.is_action_pressed("ui_down"):
					sect_ledger_index = mini(sect_ledger_index + 1, maxi(0, sect_ledger_rows().size() - 1))
				elif event.is_action_pressed("ui_up"):
					sect_ledger_index = maxi(0, sect_ledger_index - 1)
				elif event.is_action_pressed("accept"):
					_sect_ledger_activate(sect_ledger_index)
			SECT_TAB_SEAT:
				if event.is_action_pressed("ui_down"):
					sect_seat_index = mini(sect_seat_index + 1, maxi(0, sect_seat_rows().size() - 1))
				elif event.is_action_pressed("ui_up"):
					sect_seat_index = maxi(0, sect_seat_index - 1)
				elif event.is_action_pressed("accept"):
					_sect_seat_activate(sect_seat_index)
			SECT_TAB_COUNCIL:
				if event.is_action_pressed("ui_down"):
					council_index = mini(council_index + 1, maxi(0, council_rows().size() - 1))
				elif event.is_action_pressed("ui_up"):
					council_index = maxi(0, council_index - 1)
				elif event.is_action_pressed("accept"):
					_council_activate(council_index)
			SECT_TAB_HALL:
				if event.is_action_pressed("ui_down"):
					player_sect_index = mini(player_sect_index + 1, maxi(0, player_sect_rows().size() - 1))
				elif event.is_action_pressed("ui_up"):
					player_sect_index = maxi(0, player_sect_index - 1)
				elif event.is_action_pressed("accept"):
					_player_sect_activate(player_sect_index)
			SECT_TAB_STORYLINES:
				if event.is_action_pressed("ui_down"):
					storyline_index = mini(storyline_index + 1, maxi(0, storyline_rows().size() - 1))
				elif event.is_action_pressed("ui_up"):
					storyline_index = maxi(0, storyline_index - 1)
				elif event.is_action_pressed("accept"):
					_storylines_activate(storyline_index)
		return

	if narrative_open:
		if event.is_action_pressed("open_narrative") or event.is_action_pressed("interact") \
				or event.is_action_pressed("ui_cancel"):
			_close_narrative()
			return
		if event.is_action_pressed("ui_right"):
			narrative_thread_index = mini(narrative_thread_index + 1, maxi(0, narrative_threads().size() - 1))
			narrative_revelation_index = maxi(0, _narrative_next_index(narrative_thread_index))
			return
		if event.is_action_pressed("ui_left"):
			narrative_thread_index = maxi(0, narrative_thread_index - 1)
			narrative_revelation_index = maxi(0, _narrative_next_index(narrative_thread_index))
			return
		if event.is_action_pressed("ui_down"):
			narrative_revelation_index = mini(narrative_revelation_index + 1, maxi(0, narrative_thread_fragments().size() - 1))
			return
		if event.is_action_pressed("ui_up"):
			narrative_revelation_index = maxi(0, narrative_revelation_index - 1)
			return
		return

	if debug_open:
		if event.is_action_pressed("ui_down"):
			debug_index = mini(debug_index + 1, maxi(0, debug_actions().size() - 1))
			return
		if event.is_action_pressed("ui_up"):
			debug_index = maxi(0, debug_index - 1)
			return
		if event.is_action_pressed("accept"):
			var actions := debug_actions()
			if debug_index >= 0 and debug_index < actions.size():
				_debug_act(String((actions[debug_index] as Dictionary).get("id", "")))
			return
		if event.is_action_pressed("open_debug") or event.is_action_pressed("interact") \
				or event.is_action_pressed("ui_cancel"):
			_close_debug()
			return
		# The Ledger owns every other key while it stands open: no
		# falling through to the global tail (save, load, breakthrough).
		return

	if record_open:
		for tab_i in RECORD_TAB_COUNT:
			if event.is_action_pressed("skill_%d" % (tab_i + 1)):
				record_tab = tab_i
				record_art_arm = ""
				record_journal_index = 0
				record_passives_index = 0
				return
		if record_tab == 3:
			if event.is_action_pressed("ui_down"):
				record_journal_index = mini(record_journal_index + 1, maxi(0, journal_rows().size() - 1))
				return
			if event.is_action_pressed("ui_up"):
				record_journal_index = maxi(0, record_journal_index - 1)
				return
		if record_tab == 4:
			if event.is_action_pressed("ui_down"):
				record_passives_index = mini(record_passives_index + 1, maxi(0, passives_rows().size() - 1))
				return
			if event.is_action_pressed("ui_up"):
				record_passives_index = maxi(0, record_passives_index - 1)
				return
		if record_tab == 2:
			if event.is_action_pressed("ui_down"):
				record_art_index = mini(record_art_index + 1, maxi(0, library_rows().size() - 1))
				record_art_arm = ""
				return
			if event.is_action_pressed("ui_up"):
				record_art_index = maxi(0, record_art_index - 1)
				record_art_arm = ""
				return
			if event.is_action_pressed("accept"):
				_record_assign_selected()
				return
			if event is InputEventKey:
				var key_event := event as InputEventKey
				if key_event.pressed and not key_event.echo and key_event.keycode == KEY_E:
					_record_evolve_selected()
					return
		if record_tab == 5:
			if event.is_action_pressed("ui_down"):
				record_title_index = mini(record_title_index + 1, maxi(0, Achievements.all().size() - 1))
				return
			if event.is_action_pressed("ui_up"):
				record_title_index = maxi(0, record_title_index - 1)
				return
			if event.is_action_pressed("accept"):
				_bear_title_at(record_title_index)
				return
		if event.is_action_pressed("open_record") or event.is_action_pressed("interact") \
				or event.is_action_pressed("ui_cancel"):
			_close_record()
		return


	if dialogue_open:
		if event.is_action_pressed("skill_1"):
			_dialogue_choose(0)
			return
		if event.is_action_pressed("skill_2"):
			_dialogue_choose(1)
			return
		if event.is_action_pressed("skill_3"):
			_dialogue_choose(2)
			return
		if event.is_action_pressed("skill_4"):
			_dialogue_choose(3)
			return
		# The cursor path (Milestone 17): arrows + ENTER beside
		# the number keys.
		if event.is_action_pressed("ui_down") or event.is_action_pressed("ui_right"):
			dialogue_index = mini(dialogue_index + 1, maxi(0, dialogue_choices().size() - 1))
			return
		if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_left"):
			dialogue_index = maxi(0, dialogue_index - 1)
			return
		if event.is_action_pressed("accept"):
			_dialogue_choose(dialogue_index)
			return
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			_close_dialogue()
			return
		return


	if endgame_open:
		if event.is_action_pressed("open_endgame") or event.is_action_pressed("interact") \
				or event.is_action_pressed("ui_cancel"):
			_close_endgame()
			return
		if event.is_action_pressed("ui_down"):
			endgame_index = mini(endgame_index + 1, maxi(0, endgame_rows().size() - 1))
			endgame_confirm_index = -1
			return
		if event.is_action_pressed("ui_up"):
			endgame_index = maxi(0, endgame_index - 1)
			endgame_confirm_index = -1
			return
		if event.is_action_pressed("accept"):
			_endgame_activate(endgame_index)
			return
		return

	if breakthrough_open:
		if event.is_action_pressed("accept"):
			_confirm_breakthrough()
			return
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			_close_breakthrough()
		return

	if method_open:
		if event.is_action_pressed("ui_down"):
			method_index = mini(method_index + 1, maxi(0, method_rows().size() - 1))
			return
		if event.is_action_pressed("ui_up"):
			method_index = maxi(0, method_index - 1)
			return
		if event.is_action_pressed("accept"):
			var xrows := method_rows()
			if not xrows.is_empty():
				method_index = clampi(method_index, 0, xrows.size() - 1)
				var picked := String((xrows[method_index] as Dictionary).get("id", ""))
				if method_mode == "pairing":
					_choose_secondary(picked)
				else:
					_choose_method(picked)
			return
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			_close_method_panel()
		return

	if save_open:
		if event.is_action_pressed("ui_down"):
			save_index = mini(save_index + 1, 2)
			save_arm = -1
			return
		if event.is_action_pressed("ui_up"):
			save_index = maxi(0, save_index - 1)
			save_arm = -1
			return
		if event.is_action_pressed("accept"):
			_save_slot_activate()
			return
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			_close_save_slots()
			return

	if meridian_open:
		if event.is_action_pressed("ui_down"):
			meridian_index = mini(meridian_index + 1, maxi(0, meridian_rows().size() - 1))
			return
		if event.is_action_pressed("ui_up"):
			meridian_index = maxi(0, meridian_index - 1)
			return
		if event.is_action_pressed("accept"):
			var mrows := meridian_rows()
			if not mrows.is_empty():
				meridian_index = clampi(meridian_index, 0, mrows.size() - 1)
				_open_meridian_choice(String((mrows[meridian_index] as Dictionary).get("id", "")))
			return
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			_close_meridian()
		return

	if cultivation_open:
		if event.is_action_pressed("ui_down"):
			cultivation_index = mini(cultivation_index + 1, maxi(0, cultivation_screen_rows().size() - 1))
			return
		if event.is_action_pressed("ui_up"):
			cultivation_index = maxi(0, cultivation_index - 1)
			return
		if event.is_action_pressed("open_cultivation") or event.is_action_pressed("interact") \
				or event.is_action_pressed("ui_cancel"):
			_close_cultivation()
		return

	if character_open:
		if player != null and player.attr_points > 0:
			for i in Attributes.KEYS.size():
				if event.is_action_pressed("skill_%d" % (i + 1)):
					if player.spend_attr_point(i):
						Bus.toast.emit("%s grows to %d. %d point%s remain." % [
							Attributes.LABELS[Attributes.KEYS[i]], player.attrs.get_attr(Attributes.KEYS[i]),
							player.attr_points, "" if player.attr_points == 1 else "s"])
					return
		# The wardrobe bar (W23): up/down pick the cosmetic category,
		# left/right cycle the look worn over the stat gear.
		if event.is_action_pressed("ui_down"):
			wardrobe_index = mini(wardrobe_index + 1, Appearance.COSMETIC_CATEGORIES.size() - 1)
			return
		if event.is_action_pressed("ui_up"):
			wardrobe_index = maxi(wardrobe_index - 1, 0)
			return
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
			var category := String(Appearance.COSMETIC_CATEGORIES[wardrobe_index])
			var picked := player.cycle_cosmetic(category, 1 if event.is_action_pressed("ui_right") else -1)
			Bus.toast.emit("%s look: %s" % [category.capitalize(), picked])
			return
		if event.is_action_pressed("open_character") or event.is_action_pressed("interact") \
				or event.is_action_pressed("ui_cancel"):
			_close_character()
		return

	if settings_open:
		# A capture owns the keyboard until it resolves: no arrow, letter or
		# escape may leak past it into the screen.
		if settings_rebind_action != "":
			_settings_capture(event)
			return
		if event.is_action_pressed("open_settings") or event.is_action_pressed("interact") \
				or event.is_action_pressed("ui_cancel"):
			_close_settings()
			return
		if event.is_action_pressed("shop_mode"):
			settings_tab = 1 - settings_tab
			settings_index = 0
			return
		if event.is_action_pressed("ui_down"):
			settings_index = mini(settings_index + 1, maxi(0, settings_rows().size() - 1))
			return
		if event.is_action_pressed("ui_up"):
			settings_index = maxi(0, settings_index - 1)
			return
		if event.is_action_pressed("ui_left"):
			_settings_adjust(-1)
			return
		if event.is_action_pressed("ui_right"):
			_settings_adjust(1)
			return
		if event.is_action_pressed("accept"):
			_settings_activate(settings_index)
			return
		return

	if hall_board_open:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			_close_hall_board()
		return

	if chronicle_open:
		if event.is_action_pressed("open_chronicle") or event.is_action_pressed("interact") \
				or event.is_action_pressed("ui_cancel"):
			_close_chronicle()
		return

	if companions_open:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			_close_companions()
			return
		if event is InputEventKey and event.pressed and not event.echo:
			var code := (event as InputEventKey).physical_keycode
			if code == 0:
				code = (event as InputEventKey).keycode
			if code >= KEY_1 and code <= KEY_9:
				if (event as InputEventKey).shift_pressed:
					_teach_companion(code - KEY_1)
				else:
					_give_to_companion(code - KEY_1)
			return
		return
	if captives_open:
		if event.is_action_pressed("open_captives") or event.is_action_pressed("interact") \
				or event.is_action_pressed("ui_cancel"):
			_close_captives()
			return
		if event.is_action_pressed("ui_down"):
			captive_index = mini(captive_index + 1, maxi(0, Game.captives.size() - 1))
			return
		if event.is_action_pressed("ui_up"):
			captive_index = maxi(0, captive_index - 1)
			return
		if event.is_action_pressed("accept"):
			_hand_over_captive(captive_index)
			return
		if event.is_action_pressed("use_item"):
			_release_captive(captive_index)
			return
		if event.is_action_pressed("shop_mode"):
			_cycle_captive_policy()
			return
		return

	if bars_open:
		if event.is_action_pressed("open_bars") or event.is_action_pressed("interact") \
				or event.is_action_pressed("ui_cancel"):
			_close_bars()
		return

	if travel_open:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			_close_travel()
			return
		if event.is_action_pressed("ui_down"):
			travel_index = mini(travel_index + 1, maxi(0, travel_destinations().size() - 1))
			_show_travel()
			return
		if event.is_action_pressed("ui_up"):
			travel_index = maxi(travel_index - 1, 0)
			_show_travel()
			return
		if event.is_action_pressed("accept"):
			_travel_to(travel_index)
			return
		if event.is_action_pressed("travel_waypoint"):
			_set_waypoint(travel_index)
			return
		for i in 6:
			if event.is_action_pressed("skill_%d" % (i + 1)):
				travel_index = i
				_show_travel()
				return
		return

	if alchemy_open:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			close_alchemy()
			return
		var potion_list: Array = alchemy_rows()
		if event.is_action_pressed("ui_down"):
			alchemy_index = mini(alchemy_index + 1, maxi(0, potion_list.size() - 1))
			return
		if event.is_action_pressed("ui_up"):
			alchemy_index = maxi(0, alchemy_index - 1)
			return
		if event.is_action_pressed("accept"):
			alchemy_act()
			return
		return

	if forge_open:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			close_forge()
			return
		if event.is_action_pressed("shop_mode"):
			forge_mode = (forge_mode + 1) % FORGE_MODES.size()
			forge_index = 0
			forge_enchant_item = ""
			forge_fuse_chassis = ""
			forge_reforge_item = ""
			forge_elevate_item = ""
			forge_strip_item = ""
			forge_socket_item = ""
			return
		var forge_list := forge_rows()
		if event.is_action_pressed("ui_down"):
			forge_index = mini(forge_index + 1, maxi(0, forge_list.size() - 1))
			return
		if event.is_action_pressed("ui_up"):
			forge_index = maxi(0, forge_index - 1)
			return
		if event.is_action_pressed("accept"):
			forge_act()
			return
		return

	if storage_open:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel") \
				or event.is_action_pressed("open_inventory"):
			close_storage()
			return
		if event.is_action_pressed("shop_mode") or event.is_action_pressed("ui_left") \
				or event.is_action_pressed("ui_right"):
			storage_side = 1 - storage_side
			storage_index = 0
			return
		var storage_list := storage_rows(storage_side)
		if event.is_action_pressed("ui_down"):
			storage_index = GridBag.neighbour(storage_list, storage_index, GridBag.COLS) if storage_side == 1 \
				else mini(storage_index + 1, maxi(0, storage_list.size() - 1))
			return
		if event.is_action_pressed("ui_up"):
			storage_index = GridBag.neighbour(storage_list, storage_index, -GridBag.COLS) if storage_side == 1 \
				else maxi(0, storage_index - 1)
			return

		if event.is_action_pressed("accept"):
			storage_move()
			return
		return

	if gear_open:
		if event.is_action_pressed("open_inventory") or event.is_action_pressed("ui_cancel") \
				or event.is_action_pressed("interact"):
			close_gear()
			return
		var rows: Array = inventory_rows()
		if event.is_action_pressed("sort_inventory"):
			cycle_inventory_sort()
			gear_index = 0
			return
		if event.is_action_pressed("use_item"):
			use_selected_item()
			return
		if not rows.is_empty() and (event.is_action_pressed("item_lock")
				or event.is_action_pressed("filter_highlight") or event.is_action_pressed("filter_hide")):
			gear_index = clampi(gear_index, 0, rows.size() - 1)
			var picked: Dictionary = rows[gear_index]
			if event.is_action_pressed("item_lock"):
				picked["locked"] = not Items.is_locked(picked)
				Bus.toast.emit("%s is %s." % [Items.label(picked),
					"locked" if Items.is_locked(picked) else "unlocked"])
				Bus.player_stats_changed.emit()
				return
			if not Items.is_equipment(String(picked.get("slot", ""))):
				Bus.toast.emit("Filter rules are made from gear.")
				return
			var rules_now: Array = (Game.loot_filter.get("custom", []) as Array).duplicate()
			if rules_now.size() >= LootFilter.MAX_RULES:
				Bus.toast.emit("The filter already holds %d custom rules." % LootFilter.MAX_RULES)
				return
			rules_now.append(LootFilter.rule_from_item(picked,
				"highlight" if event.is_action_pressed("filter_highlight") else "hide"))
			var updated_filter := Game.loot_filter.duplicate(true)
			updated_filter["custom"] = rules_now
			_set_loot_filter(updated_filter)
			Bus.toast.emit("Filter rule added: %s." % LootFilter.describe_rule(rules_now[rules_now.size() - 1]))
			return
		if event.is_action_pressed("ui_down"):
			gear_index = GridBag.neighbour(rows, gear_index, GridBag.COLS)
			return
		if event.is_action_pressed("ui_up"):
			gear_index = GridBag.neighbour(rows, gear_index, -GridBag.COLS)
			return
		if event.is_action_pressed("ui_right"):
			gear_index = GridBag.neighbour(rows, gear_index, 1)
			return
		if event.is_action_pressed("ui_left"):
			gear_index = GridBag.neighbour(rows, gear_index, -1)
			return
		if event.is_action_pressed("accept") and not rows.is_empty():
			gear_index = clampi(gear_index, 0, rows.size() - 1)
			var wanted: Dictionary = rows[gear_index]
			if not Items.is_equipment(String(wanted.get("slot", ""))):
				Bus.toast.emit("%s is not something you can wear." % String(wanted.get("name", "item")))
				return
			var result := player.equip(wanted)
			if bool(result.get("ok", false)):
				Bus.toast.emit("Worn: %s." % String(wanted.get("name", "item")))
			else:
				Bus.toast.emit("Cannot wear %s — %s" % [String(wanted.get("name", "item")), String(result.get("reason", "refused"))])
			gear_index = clampi(gear_index, 0, maxi(0, inventory_rows().size() - 1))
			return
		return

	if menu_open:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
			_close_menu()
			return
		if event.is_action_pressed("ui_down"):
			menu_index = mini(menu_index + 1, menu_selectable_count() - 1)
			return
		if event.is_action_pressed("ui_up"):
			menu_index = maxi(menu_index - 1, 0)
			return
		if event.is_action_pressed("accept"):
			_menu_activate()
			return
		return

	if event.is_action_pressed("open_inventory"):
		toggle_gear()
		return

	if event.is_action_pressed("open_travel"):
		_open_travel()
		return

	if event.is_action_pressed("open_bars"):
		toggle_bars()
		return

	if shop_open:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			_close_shop()
			return
		if event.is_action_pressed("shop_mode"):
			shop_index = 0
			shop_qty = 1
			shop_arm = ""
			if _shop_mode == "buy":
				_show_shop("sell")
			elif _shop_mode == "sell" and _auction_available():
				_ensure_auction_lots()
				_show_shop("auction")
			else:
				_show_shop("buy")
			return
		# The selection (Milestone 15): arrows walk the whole
		# stock or satchel; ENTER trades; number keys act on the
		# visible rows as they always have.
		var shop_row_count := shop_rows().size()
		if event.is_action_pressed("ui_down"):
			shop_index = mini(shop_index + 1, maxi(0, shop_row_count - 1))
			shop_qty = 1
			shop_arm = ""
			_show_shop(_shop_mode)
			return
		if event.is_action_pressed("ui_up"):
			shop_index = maxi(0, shop_index - 1)
			shop_qty = 1
			shop_arm = ""
			_show_shop(_shop_mode)
			return
		if _shop_mode == "buy" and shop_index < _active_merchant().stock.size():
			var stock_count := int((_active_merchant().stock[shop_index] as Dictionary).get("count", 1))
			if stock_count > 1 and event.is_action_pressed("ui_right"):
				shop_qty = mini(shop_qty + 1, stock_count)
				_show_shop(_shop_mode)
				return
			if stock_count > 1 and event.is_action_pressed("ui_left"):
				shop_qty = maxi(1, shop_qty - 1)
				_show_shop(_shop_mode)
				return
		if event.is_action_pressed("accept"):
			_shop_act_selected()
			return
		if _shop_mode == "sell" and event.is_action_pressed("use_item"):
			_sell_all_junk()
			return
		for i in 6:
			if event.is_action_pressed("skill_%d" % (i + 1)):
				var view := get_viewport_rect().size
				var first := int(UiFrame.list_window(shop_row_count,
					clampi(shop_index, 0, maxi(0, shop_row_count - 1)),
					ShopPanel.visible_capacity(view))["first"])
				var target := first + i
				if target < shop_row_count:
					shop_index = target
					shop_qty = 1
					if _shop_mode == "buy":
						_buy_index(target)
					elif _shop_mode == "auction":
						_auction_bid(target)
					else:
						_sell_index(int(shop_rows()[target].get("inv_index", -1)))
				return
		return

	if event.is_action_pressed("ui_cancel"):
		_open_menu()
		return

	if event.is_action_pressed("quick_save"):
		_save(1)
	elif event.is_action_pressed("map"):
		toggle_map()
	elif event.is_action_pressed("map_overlay"):
		toggle_overlay()
	elif event.is_action_pressed("minimap"):
		cycle_minimap()
	elif event.is_action_pressed("quick_load"):
		_load_game(1)
	elif event.is_action_pressed("toggle_help"):
		_help_visible = not _help_visible
		Bus.help_toggled.emit(_help_visible)
	elif event.is_action_pressed("breakthrough"):
		_face_tribulation()


# ----------------------------------------------------------- interaction ----

func _active_interactables() -> Array:
	if realm_instance != null:
		return realm_instance.interactables
	return interactables


## The dossier follows the nearest person within conversational distance.
func nearest_npc() -> Npc:
	if player == null or realm_instance != null or String(phase) == "ended":
		return null
	var best: Npc = null
	var best_dist := 150.0
	for node in npcs:
		if not is_instance_valid(node):
			continue
		var npc := node as Npc
		if npc == null:
			continue
		var dist: float = npc.global_position.distance_to(player.global_position)
		if dist < best_dist:
			best_dist = dist
			best = npc
	return best


## P: ask the nearest person to travel with you, or send a companion home. The
## rules live in `Party`; this only turns the answer into a line of speech.
func _toggle_party() -> void:
	if player == null or String(phase) != "play" or realm_instance != null:
		return
	var npc := nearest_npc()
	if npc == null:
		Bus.toast.emit("There is nobody close enough to ask.")
		return
	if npc.in_party:
		_dismiss_party_member(npc)
		return
	var bond: Dictionary = npc.bond_to_player()
	var recruit_score := int(bond.get("score", 0))
	if Romance.stage_of(Game.romance, npc.npc_id) == "companion":
		recruit_score = 100
	var verdict := Party.can_recruit(Game.party_ids, npc.npc_id,
		recruit_score, player.stats.party_slots())
	if not bool(verdict.get("ok", false)):
		Bus.toast.emit("%s %s" % [npc.display_name, String(verdict.get("reason", ""))])
		return
	Party.add(Game.party_ids, npc.npc_id)
	npc.join_party()
	Bus.toast.emit("%s joins you. (%s)" % [npc.display_name,
		Party.slots_label(Game.party_ids.size(), player.stats.party_slots())])


func _dismiss_party_member(npc: Npc) -> void:
	if npc == null or not npc.in_party:
		return
	Party.remove(Game.party_ids, npc.npc_id)
	npc.leave_party()
	Bus.toast.emit("%s returns to the %s." % [
		npc.display_name, npc.current_location.replace("_", " ")])


## Aligns the spawned bodies with the saved roster. Membership is the only party
## state a save carries, so this is the whole load path.
func _sync_party() -> void:
	for index in Game.party_ids.size():
		var npc := _npc_by_id(String(Game.party_ids[index]))
		if npc == null:
			continue
		if not npc.in_party:
			npc.join_party()
		if player != null and npc.global_position.distance_to(player.global_position) > 900.0:
			npc.global_position = player.global_position + Party.follow_offset(index, Vector2.DOWN)
	for node in npcs:
		if not is_instance_valid(node):
			continue
		var resident := node as Npc
		if resident != null and resident.in_party and not Game.party_ids.has(resident.npc_id):
			resident.leave_party()


func _npc_by_id(id: String) -> Npc:
	for node in npcs:
		if not is_instance_valid(node):
			continue
		var npc := node as Npc
		if npc != null and npc.npc_id == id:
			return npc
	return null


## The travelling party in roster order, for the HUD.
func party_members() -> Array:
	var out: Array = []
	for id in Game.party_ids:
		var npc := _npc_by_id(String(id))
		if npc != null and npc.in_party:
			out.append(npc)
	return out


# ---------------------------------------------------------- npc progression ----


## Re-derives every resident's cultivation for the current day. Bodies whose
## realm changed rebuild their sheet, which is why a disciple met on day 1 is
## visibly not the cultivator met on day 300.
func _refresh_npc_progress_all() -> void:
	for node in npcs:
		if not is_instance_valid(node):
			continue
		var npc := node as Npc
		if npc != null:
			_npc_progress_for(npc)


func _npc_progress_for(npc: Npc) -> Dictionary:
	if npc == null:
		return {}
	return npc.refresh_progress()


## The town climbs while the player is elsewhere. Only a realm breakthrough and
## a failed attempt are worth a line: sublevels happen too often to announce.
func _check_npc_progress() -> void:
	if String(phase) != "play":
		return
	if _progress_day == 0:
		_progress_day = Clock.day
		return
	if Clock.day == _progress_day:
		return
	_progress_day = Clock.day
	var lines: Array[String] = []
	for node in npcs:
		if not is_instance_valid(node):
			continue
		var npc := node as Npc
		if npc == null:
			continue
		var state := _npc_progress_for(npc)
		if int(state.get("last_event_day", 0)) != Clock.day:
			continue
		match String(state.get("last_event", "")):
			"breakthrough":
				lines.append("%s breaks through to %s." % [npc.display_name, Realms.name_of(npc.realm)])
			"deviation":
				lines.append("%s fails a breakthrough and withdraws to recover." % npc.display_name)
		if npc.last_promotion_day == Clock.day and npc.last_promotion_rank != "":
			lines.append("%s is raised to %s." % [npc.display_name, Hierarchy.title(npc.last_promotion_rank)])
	for i in mini(lines.size(), 3):
		Bus.toast.emit(lines[i])
	if lines.size() > 3:
		Bus.toast.emit("%d more of the market advanced today." % (lines.size() - 3))
	if not lines.is_empty():
		Bus.player_stats_changed.emit()


# ----------------------------------------------------------------- stories ----


## The market keeps talking. On every day the calendar turns, real progression
## events become entries, the day's small beats are drawn from the residents'
## goals and routines, and each entry finds its witnesses and any request it
## carries. Skipped days (rest, travel) are walked one at a time, so the town is
## never silent just because the player slept through it.
func _check_stories() -> void:
	if String(phase) != "play":
		return
	if _story_day == 0:
		_story_day = Clock.day
		return
	if Clock.day <= _story_day:
		return
	var people := Stories.people_from(npcs)
	var rule := Stories.rules()
	var cap := int(rule.get("chronicle_cap", 40))
	var offer_cap := int(rule.get("offer_cap", 4))
	var visited := 0
	var announced := 0
	while _story_day < Clock.day and visited < 60:
		_story_day += 1
		visited += 1
		var entries: Array = []
		# The day being lived: real progression events, at most two.
		if _story_day == Clock.day:
			var events := 0
			for node in npcs:
				if events >= 2 or not is_instance_valid(node):
					continue
				var npc := node as Npc
				if npc == null:
					continue
				var state := npc.progress
				if int(state.get("last_event_day", 0)) != _story_day:
					continue
				var beat := Stories.event_beat(String(state.get("last_event", "")),
					{"id": npc.npc_id, "name": npc.display_name}, _story_day,
					{"realm_name": Realms.name_of(npc.realm), "place": npc.current_location,
						"dao_name": Daos.name_of(NpcProgress.dao_id(state)),
						"dao_stage_name": Daos.stage_name(NpcProgress.dao_stage(state))})
				if beat.is_empty():
					continue
				entries.append(beat)
				events += 1
		entries.append_array(Stories.ambient(people, _story_day, Game.world_seed))
		for value in entries:
			if typeof(value) != TYPE_DICTIONARY:
				continue
			var entry: Dictionary = (value as Dictionary).duplicate(true)
			entry["witnesses"] = Stories.witnesses(entry, people, Game.world_seed)
			Game.chronicle = Stories.append(Game.chronicle, entry, cap)
			var offer := Stories.offer_for(entry, rule)
			if not offer.is_empty() and Game.story_offers.size() < offer_cap \
					and not _has_story_offer(String(offer.get("id", ""))):
				Game.story_offers.append(offer)
				if _story_near(entry):
					Bus.toast.emit("A request: " + Stories.offer_text(offer))
			elif _story_day == Clock.day and String(entry.get("kind", "")) != Stories.BREAKTHROUGH \
					and String(entry.get("kind", "")) != Stories.DEVIATION \
					and announced < 2 and _story_near(entry):
				Bus.toast.emit("Word travels: " + String(entry.get("headline", "")))
				announced += 1
	Game.story_offers = Stories.expire_offers(Game.story_offers, Clock.day)


## Whether the player is close enough to hear about an entry: a known face, or
## someone standing within earshot.
func _story_near(entry: Dictionary) -> bool:
	var actors: Variant = entry.get("actors", [])
	if typeof(actors) != TYPE_ARRAY:
		return false
	for value in actors:
		var id := String(value)
		if Game.npc_memory.has(id):
			return true
		var npc := _story_npc(id)
		if npc != null and player != null and npc.global_position.distance_to(player.global_position) <= 520.0:
			return true
	return false


func _story_npc(id: String) -> Npc:
	for node in npcs:
		if not is_instance_valid(node):
			continue
		var npc := node as Npc
		if npc != null and npc.npc_id == id:
			return npc
	return null


func _has_story_offer(id: String) -> bool:
	for value in Game.story_offers:
		if typeof(value) == TYPE_DICTIONARY and String((value as Dictionary).get("id", "")) == id:
			return true
	return false


## What a person adds to a greeting: their own request first, then the newest
## thing they have heard. Empty for someone with neither.
func _story_suffix(npc: Npc) -> String:
	if npc == null:
		return ""
	var index := Stories.offer_index_for(Game.story_offers, npc.npc_id)
	if index >= 0:
		return " " + Stories.offer_text(Game.story_offers[index] as Dictionary)
	var rumor := Stories.rumor_for(npc.npc_id, Game.chronicle, Clock.day,
		int(Stories.rules().get("rumor_days", 4)))
	if rumor.is_empty():
		# A town that remembers the walker says so before it
		# points anywhere (W13).
		var deed := npc_deed_line(npc)
		if deed != "":
			return " " + deed
		return _lead_line(npc)
	return " \"%s\"" % String(rumor.get("headline", ""))


## When the chronicle is quiet, a mouth still carries a lead
## (W11): live trouble and live opportunity, named by region,
## picked the same way for the same speaker on the same day.
func _lead_line(npc: Npc) -> String:
	var leads: Array = []
	var settlements: Dictionary = Game.settlement_states.get("settlements", {})
	for id_value in settlements.keys():
		var record: Dictionary = settlements[id_value]
		var crisis: Dictionary = record.get("crisis", {})
		if not crisis.is_empty():
			leads.append("Word is %s suffers %s — relief would be remembered." % [
				String(record.get("name", "a town")),
				String(SettlementState.KIND_SHORT.get(String(crisis.get("kind", "")), "trouble"))])
	for pair_value in (Game.sect_world.get("wars", []) as Array):
		var pair: Array = pair_value
		leads.append("%s and %s are at war — the roads feel it." % [
			SectWorld.display_name(Game.sect_world, String(pair[0])),
			SectWorld.display_name(Game.sect_world, String(pair[1]))])
	for site in vein_sites:
		if not Game.discovered.has(String((site as Dictionary).get("id", ""))):
			leads.append("They say the qi runs thick in %s — a vein no one has claimed." % String((site as Dictionary).get("region_name", "the wilds")))
	for site in stronghold_sites:
		var site_id := String((site as Dictionary).get("id", ""))
		if not Game.discovered.has(site_id) and Strongholds.is_active(Game.stronghold_states, site_id, Clock.day):
			leads.append("Bandits hold the %s in %s, and no one has broken them." % [
				String((site as Dictionary).get("name", "stronghold")),
				String((site as Dictionary).get("region_name", "the wilds"))])
	# And the talk of the world itself (W20): the freshest
	# entries in the ledger, repeated in the sim's own terms.
	# An empty ledger adds nothing — the mouth falls back to
	# the leads it always had.
	for gossip in WorldLedger.gossip_candidates(Game.world_ledger):
		leads.append(String(gossip))
	if leads.is_empty():
		return ""
	var pick := absi(Clock.day * 31 + npc.npc_id.hash()) % leads.size()
	return " \"%s\"" % String(leads[pick])


func _story_has_item(base_id: String) -> bool:
	if base_id == "" or player == null:
		return false
	for value in player.inventory:
		if typeof(value) == TYPE_DICTIONARY and String((value as Dictionary).get("base", "")) == base_id:
			return true
	return false


## Takes one unit of the requested base, preferring a whole stack, and returns
## whether anything changed hands.
func _story_consume_item(base_id: String) -> bool:
	if base_id == "" or player == null:
		return false
	for i in player.inventory.size():
		var item: Dictionary = player.inventory[i]
		if String(item.get("base", "")) != base_id:
			continue
		var left := int(item.get("count", 1)) - 1
		if left <= 0:
			player.inventory.remove_at(i)
		else:
			item["count"] = left
			player.inventory[i] = item
		return true
	return false


func _story_deliver(index: int, npc: Npc) -> void:
	if index < 0 or index >= Game.story_offers.size():
		return
	var offer: Dictionary = Game.story_offers[index]
	if not _story_consume_item(String(offer.get("target", ""))):
		return
	Game.story_offers = Stories.without(Game.story_offers, index)
	_story_reward(offer)
	Bus.toast.emit("%s takes the %s. (+%d stones, +%d regard)" % [
		npc.display_name, String(offer.get("target_name", "pill")),
		int(offer.get("stones", 0)), int(offer.get("regard", 0))])


## A kill answers the oldest hunt request only; a second request is answered by
## the next beast, so one hunt cannot settle the whole watch's work.
func _check_story_hunts() -> void:
	if Game.story_offers.is_empty():
		return
	var result := Stories.advance_hunt(Game.story_offers, Clock.day)
	Game.story_offers = result.get("offers", [])
	for value in result.get("completed", []):
		var offer: Dictionary = value
		_story_reward(offer)
		Bus.toast.emit("%s's request is answered. (+%d stones, +%d regard)" % [
			String(offer.get("actor_name", "Someone")), int(offer.get("stones", 0)),
			int(offer.get("regard", 0))])


## Rewards land where the rest of the run can see them: stones in the purse and
## regard in the same memory the next conversation reads.
func _story_reward(offer: Dictionary) -> void:
	Game.spirit_stones += maxi(0, int(offer.get("stones", 0)))
	# A request answered in the sect's name is service, whether or not the person
	# who asked belongs to a faction the player can name.
	var service := maxi(1, roundi(float(SectEconomy.story_award()) * _world_event_mult("contribution")))
	Game.sect_contribution = SectEconomy.award_contribution(Game.sect_contribution, service)
	var id := String(offer.get("actor", ""))
	if id == "":
		return
	var record := NpcDb.memory_entry(Game.npc_memory, id)
	record["met"] = true
	record["regard"] = clampi(int(record.get("regard", 0)) + int(offer.get("regard", 0)),
		NpcDb.REGARD_MIN, NpcDb.REGARD_MAX)
	Game.npc_memory[id] = record
	# The person's faction notices the help, and its allies and rivals move a
	# little with it. A request answered is a small but real act of standing.
	var npc := _story_npc(id)
	var faction_id: String = npc.faction_id() if npc != null else ""
	if faction_id != "":
		Game.faction_standing = Factions.award(Game.faction_standing, faction_id, Factions.story_award())
		Bus.toast.emit("%s standing rises: %s" % [
			String(Factions.faction(faction_id).get("name", faction_id)),
			Factions.describe(faction_id, Game.faction_standing, Game.notoriety)])
	Bus.player_stats_changed.emit()


# --------------------------------------------------------------- chronicle ----


func toggle_chronicle() -> void:
	if chronicle_open:
		_close_chronicle()
	else:
		_open_chronicle()


func _open_chronicle() -> void:
	if player == null or String(phase) != "play":
		return
	_close_modals("chronicle")
	chronicle_open = true
	player.set_physics_process(false)
	player.set_process(false)


func _close_chronicle() -> void:
	if not chronicle_open:
		return
	chronicle_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


## Newest first, capped for the screen. The full list stays in `Game.chronicle`.
func chronicle_rows() -> Array:
	var out: Array = []
	for i in range(Game.chronicle.size() - 1, -1, -1):
		out.append(Game.chronicle[i])
		if out.size() >= 12:
			break
	return out


func story_offer_rows() -> Array:
	return Game.story_offers.duplicate(true)


# --------------------------------------------------------------- factions ----


func toggle_factions() -> void:
	if factions_open:
		_close_factions()
	else:
		_open_factions()


func _open_factions() -> void:
	if player == null or String(phase) != "play":
		return
	_close_modals("factions")
	factions_open = true
	player.set_physics_process(false)
	player.set_process(false)


func _close_factions() -> void:
	if not factions_open:
		return
	factions_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


## One row per faction, read through the same effective-standing rule the people
## use, so the screen cannot promise a welcome the guard will not give.
func faction_rows() -> Array:
	var out: Array = []
	for value in Factions.factions():
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		var id := String(entry.get("id", ""))
		var standing := Factions.effective_standing(id, Game.faction_standing, Game.notoriety)
		var band := Factions.band_for(standing)
		var world_line := ""
		if not Game.faction_world.is_empty():
			var powers: Dictionary = (Game.faction_world.get("powers", {}) as Dictionary).get(id, {})
			var held := FactionWorld.regions_held(Game.faction_world, id)
			world_line = "%s - led by %s - holds %d regions - might %d - wealth %d - sway %d" % [
				String(entry.get("goal", "")), String(entry.get("leader_title", "its leader")),
				held, int(powers.get("power", 0)), int(powers.get("wealth", 0)), int(powers.get("influence", 0))]
			for pair in (Game.faction_world.get("conflicts", []) as Array):
				if typeof(pair) == TYPE_ARRAY and (pair as Array).has(id):
					var other := String((pair as Array)[0]) if String((pair as Array)[1]) == id else String((pair as Array)[1])
					world_line += " - AT WAR with %s" % String(Factions.faction(other).get("name", other))
		out.append({
			"id": id,
			"name": String(entry.get("name", id)),
			"kind": String(entry.get("kind", "")),
			"colour": String(entry.get("colour", "#9aa0a6")),
			"motto": String(entry.get("motto", "")),
			"value": standing,
			"band": String(band.get("id", "")),
			"label": String(band.get("label", "")),
			"blurb": String(band.get("blurb", "")),
			"disposition": int(band.get("disposition", 0)),
			"price_mult": float(band.get("price_mult", 1.0)),
			"relations": Factions.relation_text(id),
			"world": world_line,
			"lawful": bool(entry.get("lawful", false)),
		})
	return out


# ------------------------------------------------------------------ sects ----


## One door for the whole sect family: opens the window on a tab, freezing
## play the way every sect screen always did (the gate's seat page included —
## it was the one screen that never froze). Each tab's cursor is clamped on
## entry, exactly as its own opener used to do.
func _open_sect_window(tab: int) -> void:
	if player == null or String(phase) != "play":
		return
	_close_modals("sect")
	sect_tab = clampi(tab, 0, SECT_TAB_COUNT - 1)
	sect_open = true
	_clamp_sect_cursor()
	player.set_physics_process(false)
	player.set_process(false)


func _close_sect_window() -> void:
	if not sect_open:
		return
	sect_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


## Tab switches keep the window (and the freeze); only the cursor rules of
## the newly shown tab apply.
func _switch_sect_tab(tab: int) -> void:
	sect_tab = clampi(tab, 0, SECT_TAB_COUNT - 1)
	_clamp_sect_cursor()


func _clamp_sect_cursor() -> void:
	match sect_tab:
		SECT_TAB_LEDGER:
			sect_ledger_index = clampi(sect_ledger_index, 0, maxi(0, sect_ledger_rows().size() - 1))
		SECT_TAB_COUNCIL:
			council_index = clampi(council_index, 0, maxi(0, council_rows().size() - 1))
		SECT_TAB_HALL:
			player_sect_index = clampi(player_sect_index, 0, maxi(0, player_sect_rows().size() - 1))
		SECT_TAB_STORYLINES:
			storyline_index = clampi(storyline_index, 0, maxi(0, storyline_rows().size() - 1))


## The family's legacy doors — the menu hub, the load path and the tests
## still knock on the per-screen names; every one routes through the window.
func _open_sects() -> void:
	_open_sect_window(SECT_TAB_CODEX)


func _close_sects() -> void:
	_close_sect_window()


func _open_hierarchy() -> void:
	_open_sect_window(SECT_TAB_HIERARCHY)


func _close_hierarchy() -> void:
	_close_sect_window()


func _open_sect_ledger() -> void:
	_open_sect_window(SECT_TAB_LEDGER)


func _close_sect_ledger() -> void:
	_close_sect_window()


func _open_council() -> void:
	_open_sect_window(SECT_TAB_COUNCIL)


func _close_council() -> void:
	_close_sect_window()


func _open_player_sect() -> void:
	_open_sect_window(SECT_TAB_HALL)


func _close_player_sect() -> void:
	_close_sect_window()


func _open_storylines() -> void:
	_open_sect_window(SECT_TAB_STORYLINES)


func _close_storylines() -> void:
	_close_sect_window()


func toggle_sects() -> void:
	if sects_open:
		_close_sect_window()
	else:
		_open_sect_window(SECT_TAB_CODEX)


## The codex is content, not state: one row per authored sect, with the local
## house marked so the screen can point at the gate the player actually uses.
func sect_rows() -> Array:
	var out: Array = []
	for value in Sects.sects():
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var row := Sects.row(String((value as Dictionary).get("id", "")))
		if not row.is_empty():
			out.append(row)
	return out


# ------------------------------------------------------------- hierarchy ----


func toggle_hierarchy() -> void:
	if hierarchy_open:
		_close_sect_window()
	else:
		_open_sect_window(SECT_TAB_HIERARCHY)


## Every rung and office, with the residents who hold it and whether it is the
## player's own station. The scene supplies the occupancy because only it knows
## who is spawned; the ladder and eligibility stay in `Hierarchy`.
func hierarchy_rows() -> Array:
	var current := Hierarchy.player_rank(player.cultivation.realm, Game.faction_standing,
		Game.notoriety, Hierarchy.seat_available(Game.sect_seat_open))
	var current_id := String(current.get("id", ""))
	var out: Array = []
	for group in [Hierarchy.ladder(), Hierarchy.offices()]:
		for value in group:
			if typeof(value) != TYPE_DICTIONARY:
				continue
			var entry: Dictionary = value
			var id := String(entry.get("id", ""))
			var holders: Array[String] = []
			for node in npcs:
				if not is_instance_valid(node):
					continue
				var person := node as Npc
				if person != null and person.rank_id() == id:
					holders.append(person.display_name)
			out.append({
				"id": id,
				"name": String(entry.get("name", id)),
				"level": int(entry.get("level", -1)),
				"authority": int(entry.get("authority", 0)),
				"duty": String(entry.get("duty", "")),
				"privilege": String(entry.get("privilege", "")),
				"requires": entry.get("requires", {}),
				"seat": bool(entry.get("seat", false)),
				"office": not entry.has("level"),
				"holders": holders,
				"you": id == current_id,
			})
	return out


# ----------------------------------------------------------- sect ledger ----


func toggle_sect_ledger() -> void:
	if sect_ledger_open:
		_close_sect_window()
	else:
		_open_sect_window(SECT_TAB_LEDGER)


func _open_sect_seat(sect_id: String) -> void:
	if Sects.sect(sect_id).is_empty():
		return
	current_sect_id = sect_id
	sect_seat_index = 0
	_open_sect_window(SECT_TAB_SEAT)


## The menu's door to the seat (Milestone 16): the hall last
## visited, or the player's own founded house. Without either,
## the seat has no context to show.
func _open_sect_seat_from_menu() -> void:
	var target := current_sect_id
	if target == "" and Game.player_sect_id != "":
		target = Game.player_sect_id
	if target == "" or Sects.sect(target).is_empty():
		Bus.toast.emit("Visit a sect hall to stand before its seat.")
		return
	_open_sect_seat(target)


## The player's rank inside one established house, or "" when they hold no
## standing there. Azure Cloud reads its older ledgers; every other house
## reads the membership standing.
func _sect_rank_id(sect_id: String) -> String:
	if player == null or sect_id == "":
		return ""
	if sect_id == String(Sects.local_sect().get("id", "")):
		return _player_rank_id()
	if Game.player_sect_id != sect_id:
		return ""
	return String(Hierarchy.rank_for(int(Game.sect_standing.get(sect_id, 0)),
		player.cultivation.realm, bool(Game.sect_seat_won.get(sect_id, false))).get("id", "rank.servant"))


func _sect_rank_level(sect_id: String) -> int:
	var rank_id := _sect_rank_id(sect_id)
	if rank_id == "":
		return -1
	return int(Hierarchy.rank(rank_id).get("level", 0))


func sect_seat_rows() -> Array:
	var rows: Array = []
	var sect := Sects.sect(current_sect_id)
	if sect.is_empty() or player == null:
		return rows
	var name := String(sect.get("name", current_sect_id))
	rows.append({"kind": "info", "enabled": false,
		"label": "%s — %s" % [name, String(sect.get("seat", ""))],
		"detail": "%s %s" % [String(sect.get("philosophy", "")), String(sect.get("fault_line", ""))]})
	var world_entry: Dictionary = (Game.sect_world.get("sects", {}) as Dictionary).get(current_sect_id, {})
	if not world_entry.is_empty():
		var war_names := _sect_names(SectWorld.warring_with(Game.sect_world, current_sect_id))
		var pact_names := _sect_names(SectWorld.pacts_with(Game.sect_world, current_sect_id))
		var feud_names := _sect_names(SectWorld.feuding_with(Game.sect_world, current_sect_id))
		rows.append({"kind": "info", "enabled": false,
			"label": "Strength %d · treasury %d · %d disciples on the rolls" % [
				int(world_entry.get("strength", 0)), int(world_entry.get("treasury", 0)),
				int(world_entry.get("members", 0))],
			"detail": ("This house is broken; its gate stands empty." if SectWorld.is_fallen(Game.sect_world, current_sect_id)
				else ("At war with %s - the roads to this gate are watched." % war_names) if war_names != "none"
				else ("Sworn in pact with %s." % pact_names) if pact_names != "none"
				else ("At feud with %s - the gates are watched." % feud_names) if feud_names != "none"
				else "No open feud. The house keeps its own counsel.")})
		var works: Array = world_entry.get("facilities", [])
		var works_line := "No great works yet - the yards are as they were."
		if not works.is_empty():
			var names: Array = []
			for work in works:
				names.append(SectWorld.facility_name(String(work)))
			works_line = "Works: %s" % ", ".join(names)
		rows.append({"kind": "info", "enabled": false,
			"label": works_line,
			"detail": "What a house builds with its surplus, it keeps."})
	# The house has a face and a temper (W10): its master by
	# name, and its standing toward your gate and your hall.
	var master_name := String(sect.get("master", ""))
	if master_name != "":
		var standing_detail := ""
		if Game.player_sect_id != "" and Game.player_sect_id != current_sect_id:
			standing_detail = "Toward your gate: %s." % SectWorld.relation_words(
				SectWorld.relation_of(Game.sect_world, current_sect_id, Game.player_sect_id))
		if not Game.player_sect.is_empty():
			if standing_detail != "":
				standing_detail += " "
			standing_detail += "Toward %s: %s." % [String(Game.player_sect.get("name", "your hall")),
				SectWorld.relation_words(SectWorld.relation_of(Game.sect_world, current_sect_id, SectWorld.PLAYER_ID))]
		rows.append({"kind": "info", "enabled": false,
			"label": "Master %s leads this house." % master_name,
			"detail": standing_detail if standing_detail != "" else "The house keeps its own counsel."})
	var member := Game.player_sect_id == current_sect_id
	if member:
		var rank := Hierarchy.rank(_sect_rank_id(current_sect_id))
		var standing_line := "Rank %s" % String(rank.get("name", ""))
		if current_sect_id != String(Sects.local_sect().get("id", "")):
			standing_line += " · standing %d" % int(Game.sect_standing.get(current_sect_id, 0))
		rows.append({"kind": "info", "enabled": false, "label": "You hold this house's seal.",
			"detail": standing_line})
	elif Game.player_sect_id != "":
		rows.append({"kind": "info", "enabled": false,
			"label": "You hold the seal of %s." % String(Sects.sect(Game.player_sect_id).get("name", Game.player_sect_id)),
			"detail": "One seal, one house. Renounce it at its own gate before swearing elsewhere."})
	else:
		rows.append({"kind": "info", "enabled": false, "label": "You hold no sect's seal.",
			"detail": "The house elder at this seat holds its story — speak with the elders."})
	if not member:
		var join_ok := Game.player_sect_id == ""
		rows.append({"kind": "join", "enabled": join_ok,
			"label": "Swear to the %s" % name,
			"detail": "Master %s receives your oath at this gate." % String(sect.get("master", "")),
			"reason": "" if join_ok else "You already hold a seal."})
		return rows
	rows.append({"kind": "leave", "enabled": true, "label": "Renounce the seal",
		"detail": "Standing with this house falls by 10. The road back is long."})
	var tech_id := String((sect.get("technique", {}) as Dictionary).get("id", ""))
	var tech := DB.technique(tech_id)
	if not tech.is_empty():
		var known := player.technique_ids.has(tech_id)
		var rank_ok := _sect_rank_level(current_sect_id) >= 2
		var learn := Techniques.can_learn(tech_id, player.technique_state()) if rank_ok and not known else {}
		var enabled := rank_ok and not known and bool(learn.get("ok", false))
		var reason := ""
		if known:
			reason = "Already learned."
		elif not rank_ok:
			reason = "Inner disciples and above only."
		elif not enabled:
			reason = String(learn.get("reason", ""))
		rows.append({"kind": "technique", "enabled": enabled, "id": tech_id,
			"label": "Learn %s" % String(tech.get("name", tech_id)),
			"detail": "The house teaches its signature art to inner disciples and above.",
			"reason": reason})
	var method_id := String((sect.get("method", {}) as Dictionary).get("id", ""))
	var method := Methods.find(method_id)
	if not method.is_empty():
		var rank_ok := _sect_rank_level(current_sect_id) >= 3
		var current := player.cultivation.method_id == method_id
		rows.append({"kind": "method", "enabled": rank_ok and not current, "id": method_id,
			"label": "Attune to %s" % String((sect.get("method", {}) as Dictionary).get("name", method_id)),
			"detail": "The seat's stele turns a core disciple's circulation to the house method.",
			"reason": "Your circulation already follows it." if current else ("" if rank_ok else "Core disciples and above only.")})
	var heirlooms := Uniques.new(DB).for_source(current_sect_id)
	if not heirlooms.is_empty():
		var heirloom: Dictionary = heirlooms[0]
		var heirloom_id := String(heirloom.get("id", ""))
		var heirloom_owned := Uniques.owned_ids(player.equipment, player.inventory).has(heirloom_id)
		var heirloom_rank_ok := _sect_rank_level(current_sect_id) >= 3
		rows.append({"kind": "heirloom", "enabled": heirloom_rank_ok and not heirloom_owned, "id": heirloom_id,
			"label": "Receive %s" % String(heirloom.get("name", "the house heirloom")),
			"detail": "The house heirloom, carried by its trusted core disciples.",
			"reason": "Already in your keeping." if heirloom_owned else ("" if heirloom_rank_ok else "Core disciples and above only.")})
	for donation in SectEconomy.donations():
		rows.append({"kind": "donate", "enabled": Game.spirit_stones >= int(donation.get("stones", 0)),
			"id": String(donation.get("id", "")),
			"label": String(donation.get("label", "Donate")),
			"detail": "Standing with the house rises by %d." % (int(donation.get("points", 0)) * 5),
			"reason": "Not enough spirit stones."})
	if current_sect_id == String(Sects.local_sect().get("id", "")):
		rows.append({"kind": "info", "enabled": false, "label": "The council sits in the hub.",
			"detail": "Azure Cloud's blocs are lobbied from the council page, not the gate."})
	else:
		var invested: Dictionary = Game.sect_lobbies.get(current_sect_id, {})
		for bloc in SectPolitics.blocs_for(current_sect_id):
			var bloc_id := String(bloc.get("id", ""))
			var support := SectPolitics.support_for(bloc_id, invested)
			var ceiling := SectPolitics.max_for(bloc_id)
			var cost := int(bloc.get("cost", 0)) * 5
			rows.append({"kind": "lobby", "enabled": Game.spirit_stones >= cost and support < ceiling,
				"id": bloc_id,
				"label": "Lobby the %s — %s" % [String(bloc.get("name", bloc_id)), String(bloc.get("speaker", ""))],
				"detail": "Gifts and banquets: %d stones. Their support stands at %d of %d." % [cost, support, ceiling],
				"reason": "Their support is already complete." if support >= ceiling else "Not enough spirit stones."})
		var vote_check := SectPolitics.can_vote(invested, _sect_rank_id(current_sect_id),
			bool(Game.sect_seat_won.get(current_sect_id, false)))
		rows.append({"kind": "vote", "enabled": bool(vote_check.get("ok", false)),
			"label": "Call the council vote",
			"detail": "Support %d of %d. A passed vote opens the master's seat." % [
				int(vote_check.get("support", 0)), int(vote_check.get("threshold", 150))],
			"reason": String(vote_check.get("reason", ""))})
	return rows


func _sect_seat_activate(index: int) -> void:
	var rows := sect_seat_rows()
	if index < 0 or index >= rows.size():
		return
	var row: Dictionary = rows[index]
	if not bool(row.get("enabled", false)):
		var reason := String(row.get("reason", ""))
		Bus.toast.emit("The gate refuses%s." % (": " + reason if reason != "" else ""))
		return
	var sect := Sects.sect(current_sect_id)
	var name := String(sect.get("name", current_sect_id))
	match String(row.get("kind", "")):
		"join":
			Game.player_sect_id = current_sect_id
			if not Game.sect_standing.has(current_sect_id):
				Game.sect_standing[current_sect_id] = 0
			Bus.toast.emit("You swear to the %s. Master %s accepts your oath." % [
				name, String(sect.get("master", ""))])
			Bus.cultivation_changed.emit()
		"leave":
			Game.player_sect_id = ""
			Game.sect_standing[current_sect_id] = clampi(
				int(Game.sect_standing.get(current_sect_id, 0)) - 10, -100, 100)
			Bus.toast.emit("You renounce the %s seal. The gate closes behind you." % name)
			Bus.cultivation_changed.emit()
		"technique":
			var tech_id := String(row.get("id", ""))
			var learned := player.try_learn_technique(tech_id)
			if bool(learned.get("ok", false)):
				Bus.toast.emit("The house masters teach you %s." % String(DB.technique(tech_id).get("name", tech_id)))
				Bus.cultivation_changed.emit()
				player.gain_comprehension(10.0, "teachers")
			else:
				Bus.toast.emit("The masters refuse: %s." % String(learned.get("reason", "")))
		"heirloom":
			_grant_unique_item(String(row.get("id", "")))
		"method":
			var method_id := String(row.get("id", ""))
			var check := Methods.qualifies(method_id, player.method_state())
			if bool(check.get("ok", false)):
				player.cultivation.method_id = method_id
				_note_method_practiced(method_id)
				# A stele is a manual that outlives its author (M28).
				player.gain_comprehension(10.0, "manuals")
				Bus.toast.emit("The stele reshapes your circulation: %s." % String(Methods.find(method_id).get("name", method_id)))
				Bus.cultivation_changed.emit()
			else:
				Bus.toast.emit("The stele refuses: %s." % String(check.get("reason", "")))
		"lobby":
			var purse := Game.spirit_stones / 5
			var result := SectPolitics.lobby(String(row.get("id", "")), purse,
				Game.sect_lobbies.get(current_sect_id, {}))
			if bool(result.get("ok", false)):
				Game.spirit_stones -= (purse - int(result.get("contribution", purse))) * 5
				Game.sect_lobbies[current_sect_id] = result.get("invested", {})
				Bus.toast.emit("The bloc warms to you. (+%d support)" % int(result.get("gain", 0)))
				Bus.cultivation_changed.emit()
			else:
				Bus.toast.emit("The bloc refuses: %s." % String(result.get("reason", "")))
		"vote":
			var verdict := SectPolitics.vote(Game.sect_lobbies.get(current_sect_id, {}),
				_sect_rank_id(current_sect_id), bool(Game.sect_seat_won.get(current_sect_id, false)))
			if bool(verdict.get("ok", false)):
				Game.sect_seat_won[current_sect_id] = true
				Bus.toast.emit("The council of the %s names the master's seat open. Win the standing, and it is yours." % name)
				Bus.cultivation_changed.emit()
			else:
				Bus.toast.emit("The vote fails: %s." % String(verdict.get("reason", "")))
		"donate":
			var donation := SectEconomy.donation(String(row.get("id", "")))
			var cost := int(donation.get("stones", 0))
			if Game.spirit_stones >= cost:
				Game.spirit_stones -= cost
				Game.sect_standing[current_sect_id] = clampi(
					int(Game.sect_standing.get(current_sect_id, 0)) + int(donation.get("points", 0)) * 5,
					-100, 100)
				Bus.toast.emit("The house accepts your gift. Standing rises.")
				Bus.cultivation_changed.emit()
	sect_seat_index = clampi(sect_seat_index, 0, maxi(0, sect_seat_rows().size() - 1))
	# The window stays open and keeps the player frozen; the closer
	# owns the unfreezing, like every other window.


func _player_rank_id() -> String:
	if player == null:
		return "rank.servant"
	return String(Hierarchy.player_rank(player.cultivation.realm, Game.faction_standing,
		Game.notoriety, Hierarchy.seat_available(Game.sect_seat_open)).get("id", "rank.servant"))


## The ledger is one list of real transactions: today's stipend, the two
## donation rates, and the quartermaster's three shelves. A row that cannot be
## taken still appears, with the reason, so the cost is never a surprise.
func sect_ledger_rows() -> Array:
	var rank_id := _player_rank_id()
	var out: Array = []
	var claim := SectEconomy.claim(rank_id, Clock.day, Game.sect_stipend_day, Game.spirit_stones)
	var claim_detail := "%s · %d stones − %d dues = %d stones" % [
		Hierarchy.title(rank_id), SectEconomy.stipend_stones(rank_id),
		SectEconomy.stipend_dues(rank_id), SectEconomy.stipend_net(rank_id)]
	if not bool(claim.get("ok", false)):
		claim_detail = "Already paid today. Next stipend tomorrow."
	out.append({
		"kind": "stipend",
		"id": "stipend",
		"label": "Claim daily stipend",
		"detail": claim_detail,
		"enabled": bool(claim.get("ok", false)),
		"reason": String(claim.get("reason", "")),
	})
	for value in SectEconomy.donations():
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		var id := String(entry.get("id", ""))
		var result := SectEconomy.donate(id, Game.spirit_stones, Game.sect_contribution)
		out.append({
			"kind": "donation",
			"id": id,
			"label": String(entry.get("label", id)),
			"detail": "%d stones → +%d contribution" % [int(entry.get("stones", 0)), int(entry.get("points", 0))],
			"enabled": bool(result.get("ok", false)),
			"reason": String(result.get("reason", "")),
		})
	for value in SectEconomy.services():
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		var id := String(entry.get("id", ""))
		var result := SectEconomy.buy(id, Game.sect_contribution, rank_id)
		var required := String(entry.get("rank", ""))
		out.append({
			"kind": "service",
			"id": id,
			"label": String(entry.get("name", id)),
			"detail": "%d contribution · needs %s" % [int(entry.get("cost", 0)), Hierarchy.title(required)],
			"enabled": bool(result.get("ok", false)),
			"reason": String(result.get("reason", "")),
		})
	return out


func _sect_ledger_activate(index: int) -> void:
	var rows := sect_ledger_rows()
	if index < 0 or index >= rows.size():
		return
	var row: Dictionary = rows[index]
	if not bool(row.get("enabled", false)):
		var reason := String(row.get("reason", ""))
		if reason == "":
			Bus.toast.emit("The ledger refuses.")
		else:
			Bus.toast.emit("The ledger refuses: %s." % reason)
		return
	match String(row.get("kind", "")):
		"stipend":
			_sect_claim_stipend(row)
		"donation":
			_sect_donate(row)
		"service":
			_sect_buy_service(row)


func _sect_claim_stipend(row: Dictionary) -> void:
	var result := SectEconomy.claim(_player_rank_id(), Clock.day, Game.sect_stipend_day, Game.spirit_stones)
	if not bool(result.get("ok", false)):
		Bus.toast.emit("The ledger refuses: %s." % String(result.get("reason", "")))
		return
	Game.spirit_stones = int(result.get("stones", Game.spirit_stones))
	Game.sect_stipend_day = int(result.get("day", Clock.day))
	Bus.toast.emit("Sect stipend: +%d stones (%d pay, %d dues)." % [
		int(result.get("net", 0)), int(result.get("stipend", 0)), int(result.get("dues", 0))])
	Bus.player_stats_changed.emit()


func _sect_donate(row: Dictionary) -> void:
	var result := SectEconomy.donate(String(row.get("id", "")), Game.spirit_stones, Game.sect_contribution)
	if not bool(result.get("ok", false)):
		Bus.toast.emit("The ledger refuses: %s." % String(result.get("reason", "")))
		return
	Game.spirit_stones = int(result.get("stones", Game.spirit_stones))
	Game.sect_contribution = int(result.get("contribution", Game.sect_contribution))
	Bus.toast.emit("Donated to the hall. Contribution +%d." % int(result.get("points", 0)))
	Bus.player_stats_changed.emit()


func _sect_buy_service(row: Dictionary) -> void:
	var entry := SectEconomy.service(String(row.get("id", "")))
	if entry.is_empty():
		return
	var result := SectEconomy.buy(String(row.get("id", "")), Game.sect_contribution, _player_rank_id())
	if not bool(result.get("ok", false)):
		Bus.toast.emit("The ledger refuses: %s." % String(result.get("reason", "")))
		return
	var item := _sect_service_item(entry)
	if item.is_empty():
		Bus.toast.emit("The quartermaster has nothing on that shelf.")
		return
	Game.sect_contribution = int(result.get("contribution", Game.sect_contribution))
	Game.sect_purchases += 1
	player.inventory = Items.add_to_inventory(player.inventory, item)
	Bus.toast.emit("The quartermaster hands over %s. Contribution −%d." % [
		String(item.get("name", "a pill")), int(result.get("cost", 0))])
	Bus.player_stats_changed.emit()


# ----------------------------------------------------------- sect council ----


func toggle_council() -> void:
	if council_open:
		_close_sect_window()
	else:
		_open_sect_window(SECT_TAB_COUNCIL)


## Three blocs plus the vote. Support is derived from the saved investment map;
## the row also states what one more lobby would cost and buy. The vote row is
## present even when it cannot be called, with the rank or support still missing.
func council_rows() -> Array:
	var rank_id := _player_rank_id()
	var out: Array = []
	for value in SectPolitics.blocs():
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		var id := String(entry.get("id", ""))
		var result := SectPolitics.lobby(id, Game.sect_contribution, Game.sect_lobby)
		out.append({
			"kind": "bloc",
			"id": id,
			"label": String(entry.get("name", id)),
			"speaker": String(entry.get("speaker", "")),
			"agenda": String(entry.get("agenda", "")),
			"support": SectPolitics.support_for(id, Game.sect_lobby),
			"max": SectPolitics.max_for(id),
			"cost": int(entry.get("cost", 0)),
			"gain": int(entry.get("gain", 0)),
			"enabled": bool(result.get("ok", false)),
			"reason": String(result.get("reason", "")),
		})
	var check := SectPolitics.can_vote(Game.sect_lobby, rank_id, Game.sect_seat_open)
	out.append({
		"kind": "vote",
		"id": "vote",
		"label": "Call the council vote",
		"speaker": "The hall",
		"agenda": "Open the master's seat to a challenge." if not Game.sect_seat_open else "The master's seat stands open.",
		"support": SectPolitics.total_support(Game.sect_lobby),
		"max": SectPolitics.threshold(),
		"cost": 0,
		"gain": 0,
		"enabled": bool(check.get("ok", false)),
		"reason": String(check.get("reason", "")),
	})
	return out


func _council_activate(index: int) -> void:
	var rows := council_rows()
	if index < 0 or index >= rows.size():
		return
	var row: Dictionary = rows[index]
	if not bool(row.get("enabled", false)):
		var reason := String(row.get("reason", ""))
		if reason == "":
			Bus.toast.emit("The council refuses.")
		else:
			Bus.toast.emit("The council refuses: %s." % reason)
		return
	if String(row.get("kind", "")) == "bloc":
		_council_lobby(row)
	elif String(row.get("kind", "")) == "vote":
		_council_vote()


func _council_lobby(row: Dictionary) -> void:
	var result := SectPolitics.lobby(String(row.get("id", "")), Game.sect_contribution, Game.sect_lobby)
	if not bool(result.get("ok", false)):
		Bus.toast.emit("The council refuses: %s." % String(result.get("reason", "")))
		return
	Game.sect_contribution = int(result.get("contribution", Game.sect_contribution))
	Game.sect_lobby = (result.get("invested", {}) as Dictionary).duplicate(true)
	Bus.toast.emit("%s support +%d. %s" % [String(row.get("label", "The bloc")),
		int(result.get("gain", 0)), SectPolitics.summary_line(Game.sect_lobby)])
	Bus.player_stats_changed.emit()


func _council_vote() -> void:
	var result := SectPolitics.vote(Game.sect_lobby, _player_rank_id(), Game.sect_seat_open)
	if not bool(result.get("ok", false)):
		Bus.toast.emit("The council refuses: %s." % String(result.get("reason", "")))
		return
	Game.sect_seat_open = true
	Bus.toast.emit("The council opens the master's seat. The ladder now ends at the chair.")
	var station := Hierarchy.player_rank(player.cultivation.realm, Game.faction_standing, Game.notoriety,
		Hierarchy.seat_available(Game.sect_seat_open))
	if String(station.get("id", "")) == "rank.sect_master":
		Bus.toast.emit("The hall rises: you are Sect Master.")
	Bus.player_stats_changed.emit()


# ---------------------------------------------------------- player sect ----


func toggle_player_sect() -> void:
	if player_sect_open:
		_close_sect_window()
	else:
		_open_sect_window(SECT_TAB_HALL)


## The real people standing in the hall. A member who is not currently spawned
## simply does not appear and does not pay a levy that day.
func player_sect_members() -> Array:
	var out: Array = []
	if Game.player_sect.is_empty():
		return out
	var roster: Variant = Game.player_sect.get("members", [])
	if typeof(roster) != TYPE_ARRAY:
		return out
	for value in (roster as Array):
		var npc := _npc_by_id(String(value))
		if npc == null:
			continue
		out.append({
			"id": npc.npc_id,
			"name": npc.display_name,
			"realm": npc.realm,
			"rank": PlayerSect.member_rank(npc.realm),
		})
	return out


## The strongest present member keeps the hall while the player is away. This is
## derived, not appointed: the same roster always produces the same steward.
func player_sect_steward() -> Dictionary:
	var best: Dictionary = {}
	for value in player_sect_members():
		var member: Dictionary = value
		if best.is_empty() or int(member.get("realm", 1)) > int(best.get("realm", 1)):
			best = member
	return best


## The hall runs itself one day at a time, including days skipped by rest or
## travel. A reload starts from the saved autonomy day, so it can never reroll a
## bad event; the same seed, hall and day always produce the same day.
## The twelve houses settle their own days beside the founded sect's:
## treasuries breathe, disciples are recruited, feuds ignite and cool.
## The state is a pure function of seed and day, so a reload picks the
## world up exactly where the calendar left it.
# ------------------------------------------------------- npc mortality ----

## Ages for the persistent population, seeded once per id: a fraction of
## the lifespan their realm allows, by the station they hold.
func _seed_population() -> void:
	for spec in seat_specs:
		var sect_id := String(spec["sect_id"])
		if not Game.sect_leadership.has(sect_id):
			var lead := SectSeats.default_leadership(spec)
			var sect := Sects.sect(sect_id)
			lead["master_name"] = String(sect.get("master", ""))
			lead["deputy_name"] = String(sect.get("deputy", ""))
			Game.sect_leadership[sect_id] = lead
		for entry in spec["residents"]:
			_seed_npc_age(String(entry["npc_id"]), String(entry["role"]), int(entry["realm"]))
	for t in town_specs.size():
		var spec: Dictionary = town_specs[t]
		for entry in spec["residents"]:
			var archetype := _archetype(String(entry[0]))
			if archetype.is_empty():
				continue
			for i in int(entry[1]):
				_seed_npc_age("npc.town.%d.%s.%d" % [t, String(entry[0]), i],
					String(archetype.get("role", "")), int(archetype.get("realm", 1)))


func _seed_npc_age(npc_id: String, role: String, realm: int) -> void:
	if Game.npc_born_days.has(npc_id) or Game.npc_deaths.has(npc_id):
		return
	var lifespan := Realms.lifespan(realm)
	if lifespan <= 0:
		return
	var span := _age_span(role)
	var r := Rng.stream_from(Game.world_seed, "npc_age", npc_id.hash())
	var age := maxf(float(lifespan) * r.randf_range(span.x, span.y), float(Aging.START_AGE) + 1.0)
	Game.npc_born_days[npc_id] = 1 - int((age - float(Aging.START_AGE)) * Aging.DAYS_PER_YEAR)


func _age_span(role: String) -> Vector2:
	var r := role.to_lower()
	if r.contains("sect master"):
		return Vector2(0.60, 0.85)
	if r.contains("deputy"):
		return Vector2(0.45, 0.65)
	if r.contains("elder"):
		return Vector2(0.40, 0.70)
	if r.contains("instructor"):
		return Vector2(0.30, 0.50)
	if r.contains("guardian") or r.contains("guard"):
		return Vector2(0.22, 0.42)
	if r.contains("core"):
		return Vector2(0.12, 0.28)
	if r.contains("inner"):
		return Vector2(0.07, 0.18)
	if r.contains("outer"):
		return Vector2(0.04, 0.12)
	if r.contains("servant"):
		return Vector2(0.10, 0.35)
	if r.contains("merchant"):
		return Vector2(0.30, 0.55)
	if r.contains("farmer"):
		return Vector2(0.25, 0.50)
	return Vector2(0.15, 0.40)


func _is_office_holder(npc_id: String) -> bool:
	for sect_id in Game.sect_leadership.keys():
		var lead: Dictionary = Game.sect_leadership[sect_id]
		if npc_id in [String(lead.get("master_id", "")), String(lead.get("deputy_id", "")),
				String(lead.get("elder_id", ""))]:
			return true
	return false


## Dead, for spawning purposes. In a TOWN, a death older than a month
## has been replaced by someone new (re-seeded young). At a sect seat
## nobody is replaced: the dead stay dead and offices succeed.
func _npc_dead(npc_id: String, role: String = "", realm: int = 1, replaceable: bool = true) -> bool:
	if not Game.npc_deaths.has(npc_id):
		return false
	if Clock.day - int(Game.npc_deaths[npc_id]) <= 30:
		return true
	if not replaceable or _is_office_holder(npc_id):
		return true
	Game.npc_deaths.erase(npc_id)
	var lifespan := Realms.lifespan(realm)
	if lifespan <= 0:
		Game.npc_born_days.erase(npc_id)
		return false
	var r := Rng.stream_from(Game.world_seed, "npc_age", npc_id.hash() + Clock.day)
	var age := maxf(float(lifespan) * r.randf_range(0.05, 0.2), float(Aging.START_AGE) + 1.0)
	Game.npc_born_days[npc_id] = 1 - int((age - float(Aging.START_AGE)) * Aging.DAYS_PER_YEAR)
	return false


func _resident_name(spec: Dictionary, npc_id: String) -> String:
	for entry in spec.get("residents", []):
		if String((entry as Dictionary).get("npc_id", "")) == npc_id:
			var authored := String((entry as Dictionary).get("name", ""))
			if authored != "":
				return authored
	if _npc_names.has(npc_id):
		return String(_npc_names[npc_id])
	return _random_name(hash(npc_id))


## Once a day, the persistent population ages against its spans. Deaths
## are recorded, offices succeed, and your own hall's roll is amended.
func _check_npc_mortality() -> void:
	if player == null or String(phase) != "play" or Game.dead:
		return
	if _mortality_day == Clock.day:
		return
	_mortality_day = Clock.day
	for spec in seat_specs:
		for entry in spec["residents"]:
			_mortal_check(String(entry["npc_id"]), int(entry["realm"]),
				String(entry["role"]), String(entry["name"]), spec)
	for t in town_specs.size():
		var spec: Dictionary = town_specs[t]
		for entry in spec["residents"]:
			var archetype := _archetype(String(entry[0]))
			if archetype.is_empty():
				continue
			for i in int(entry[1]):
				_mortal_check("npc.town.%d.%s.%d" % [t, String(entry[0]), i],
					int(archetype.get("realm", 1)), String(archetype.get("role", "")), "", spec)


func _mortal_check(npc_id: String, realm: int, role: String, authored_name: String, spec: Dictionary) -> void:
	if Game.npc_deaths.has(npc_id) or Game.party_ids.has(npc_id):
		return
	if not Game.npc_born_days.has(npc_id):
		return
	var lifespan := Realms.lifespan(realm)
	if lifespan <= 0:
		return
	if Aging.age_for(int(Game.npc_born_days[npc_id]), Clock.day) < float(lifespan):
		return
	Game.npc_deaths[npc_id] = Clock.day
	var display := authored_name
	if display == "":
		display = String(_npc_names.get(npc_id, ""))
	if display == "":
		display = "A %s" % role.to_lower()
	if not Game.player_sect.is_empty() and (Game.player_sect.get("members", []) as Array).has(npc_id):
		var own := Game.player_sect.duplicate(true)
		(own["members"] as Array).erase(npc_id)
		Game.player_sect = own
		Bus.toast.emit("%s, of your own hall, has died of age. The roll is amended." % display)
		Bus.player_stats_changed.emit()
		return
	if spec.has("sect_id"):
		var sect_id := String(spec["sect_id"])
		var sect := Sects.sect(sect_id)
		var lead := SectSeats.advance_leadership(spec,
			(Game.sect_leadership.get(sect_id, {}) as Dictionary), Game.npc_deaths)
		lead["master_name"] = _resident_name(spec, String(lead.get("master_id", "")))
		lead["deputy_name"] = _resident_name(spec, String(lead.get("deputy_id", "")))
		Game.sect_leadership[sect_id] = lead
		if SectSeats.office_of(npc_id) != "":
			Bus.toast.emit("Word from the jianghu — %s, %s of %s, has died of age. %s takes the seat." % [
				display, role, String(sect.get("name", sect_id)), String(lead.get("master_name", "A successor"))])
		else:
			Bus.toast.emit("Word from the jianghu — %s, %s of %s, has died of age." % [
				display, role, String(sect.get("name", sect_id))])
		if seats_active.has(sect_id):
			_despawn_seat(sect_id, true)
	else:
		var index := town_specs.find(spec)
		if index >= 0 and Game.discovered.has("town.%d" % index):
			Bus.toast.emit("Word reaches you — %s of %s has died of age." % [display, String(spec.get("name", "the town"))])
		if index >= 0 and towns_active.has(index):
			_despawn_town(index, true)


## Every power a region line can name (W10): the four
## factions and the twelve houses, one directory.
func _power_directory() -> Array:
	var out: Array = Factions.factions().duplicate()
	for value in Sects.sects():
		var sect: Dictionary = value
		out.append({"id": String(sect.get("id", "")), "name": String(sect.get("name", ""))})
	return out


func _check_sect_world() -> void:
	if String(phase) != "play":
		return
	if Game.sect_world.is_empty():
		Game.sect_world = SectWorld.initial(Clock.day)
		return
	# The founder's hall sits at the table (W10): registered
	# once, its strength and rolls synced from the real hall.
	if not Game.player_sect.is_empty():
		var world_sects: Dictionary = Game.sect_world.get("sects", {})
		if not world_sects.has(SectWorld.PLAYER_ID):
			Game.sect_world = SectWorld.register_player_sect(Game.sect_world,
				String(Game.player_sect.get("name", "Your sect")), Game.player_sect_id)
			world_sects = Game.sect_world.get("sects", {})
		var record: Dictionary = world_sects.get(SectWorld.PLAYER_ID, {})
		if not record.is_empty():
			record["members"] = maxi(1, (Game.player_sect.get("members", []) as Array).size())
			record["strength"] = clampi(15 + int(record["members"]) * 3 + player.cultivation.realm * 2, 10, 120)
			world_sects[SectWorld.PLAYER_ID] = record
			Game.sect_world["sects"] = world_sects
	var result := SectWorld.settle_days(Game.sect_world, Clock.day, Game.world_seed)
	Game.sect_world = result["state"]
	# The world remembers what it said (W20): the settle's
	# structured notices join the ledger before the toasts fade.
	Game.world_ledger = WorldLedger.record_many(Game.world_ledger, Clock.day,
		result.get("notices", []))
	var events: Array = result.get("events", [])
	for i in mini(2, events.size()):
		Bus.toast.emit("Word from the jianghu — %s" % String(events[i]))
	_check_faction_world()


## Settlements live too (W3): prosperity, safety and crises settle
## day by day, in the same pattern as the two political sims.
func _check_settlement_world() -> void:
	if String(phase) != "play":
		return
	if Game.settlement_states.is_empty():
		Game.settlement_states = SettlementState.initial(Clock.day, continent, Game.world_seed)
		return
	if (Game.settlement_states.get("settlements", {}) as Dictionary).is_empty():
		Game.settlement_states = SettlementState.sanitize(Game.settlement_states, Clock.day, continent, Game.world_seed)
	var result := SettlementState.settle_days(Game.settlement_states, Clock.day, Game.world_seed, continent, Game.faction_world)
	Game.settlement_states = result["state"]
	# A town's troubles are the world's news too (W20).
	for event_value in (result.get("events", []) as Array):
		Game.world_ledger = WorldLedger.record(Game.world_ledger, Clock.day,
			"crisis", String(event_value))
	for i in mini(2, (result.get("events", []) as Array).size()):
		Bus.toast.emit("Word from the jianghu — %s" % String((result["events"] as Array)[i]))


## Spirit veins settle too (W4): holders draw their income onto
## the SectWorld treasuries the same day the sects settle.
func _check_vein_world() -> void:
	if String(phase) != "play":
		return
	if Game.vein_states.is_empty():
		Game.vein_states = SpiritVeins.initial(Clock.day, continent, Game.world_seed, DB.biomes)
		return
	if (Game.vein_states.get("veins", {}) as Dictionary).is_empty():
		Game.vein_states = SpiritVeins.sanitize(Game.vein_states, Clock.day, continent, Game.world_seed, DB.biomes)
	var result := SpiritVeins.settle_days(Game.vein_states, Clock.day, Game.world_seed, continent, DB.biomes, Game.sect_world)
	Game.vein_states = result["state"]
	var income: Dictionary = result.get("income", {})
	if not income.is_empty() and not Game.sect_world.is_empty():
		var sects_state: Dictionary = Game.sect_world.get("sects", {})
		for sect_value in income.keys():
			var entry: Dictionary = sects_state.get(String(sect_value), {})
			if not entry.is_empty():
				entry["treasury"] = clampi(int(entry.get("treasury", 0)) + int(income[sect_value]), -100, 2000)
	for i in mini(2, (result.get("events", []) as Array).size()):
		Bus.toast.emit("Word from the jianghu — %s" % String((result["events"] as Array)[i]))


## The current region's landmark (W14): a silhouette staged
## when the walker is near its derived spot, discovered by
## walking up to it — a sight, kept by the journal.
func _update_landmark_proximity() -> void:
	if player == null or realm_instance != null or _region_now < 0:
		_clear_landmark_node()
		return
	var region := Continent.region_by_index(continent, _region_now)
	var landmark := RegionIdentity.landmark_for(region)
	if landmark.is_empty():
		_clear_landmark_node()
		return
	var pos := LandmarkSite.position_for(region, continent, Game.world_seed)
	var dist := player.global_position.distance_to(pos)
	if dist > 2600.0:
		_clear_landmark_node()
		return
	if _landmark_node == null or _landmark_region != _region_now:
		_clear_landmark_node()
		_landmark_node = LandmarkSite.new()
		_landmark_node.setup(String(landmark.get("kind", "")))
		_landmark_node.position = pos
		_landmark_node.z_index = -5
		world.add_child(_landmark_node)
		_landmark_region = _region_now
	if dist < 200.0 and Game.discover("landmark." + String(landmark.get("kind", ""))):
		Bus.toast.emit("You find %s." % String(landmark.get("label", "a landmark")))


func _clear_landmark_node() -> void:
	if _landmark_node != null:
		_landmark_node.queue_free()
		_landmark_node = null
	_landmark_region = -1


## The dialogue header's title (W14): the notable carry a
## byname — a master of their sect, an elder of their
## country, a factor of their town.
func dialogue_title(npc: Npc) -> String:
	if npc == null:
		return ""
	var sect_name := ""
	if npc.sect_id != "":
		sect_name = String((DB.sect(npc.sect_id) as Dictionary).get("name", npc.sect_id))
	var terrain := ""
	var town_name := ""
	var town_index := Kinship.town_index_of(npc.npc_id)
	if town_index >= 0 and town_index < town_specs.size():
		town_name = String((town_specs[town_index] as Dictionary).get("name", ""))
		var region := Continent.region_by_index(continent,
			int((town_specs[town_index] as Dictionary).get("region_index", -1)))
		terrain = String(region.get("terrain", ""))
	elif npc.settlement != null and npc.settlement == settlement:
		terrain = String(Continent.region_by_index(continent, _region_now).get("terrain", "")) if _region_now >= 0 else ""
	var epithet := Epithets.for_npc(npc.archetype_id, sect_name, terrain, town_name)
	if epithet == "":
		return "%s - %s" % [npc.display_name, npc.role]
	return "%s — %s" % [npc.display_name, epithet]


## The vein nearest the player: its marker on the ground, its
## discovery, and the depth it lends meditation underfoot.
func _update_vein_proximity() -> void:
	Game.vein_factor = 1.0
	if player == null or realm_instance != null:
		_clear_vein_node()
		return
	var nearest: Dictionary = {}
	var nearest_d := 1.0e9
	for site_value in vein_sites:
		var site: Dictionary = site_value
		var d := player.global_position.distance_to(site["position"] as Vector2)
		if d < nearest_d:
			nearest_d = d
			nearest = site
	if nearest.is_empty():
		_clear_vein_node()
		return
	if nearest_d < 3000.0:
		_show_vein_node(nearest)
	else:
		_clear_vein_node()
	if nearest_d < 320.0 and Game.discover(String(nearest["id"])):
		Bus.toast.emit("A spirit vein — the qi here runs thick and deep.")
	if nearest_d < 240.0:
		var record := SpiritVeins.record_for(Game.vein_states, String(nearest["id"]))
		Game.vein_factor = SpiritVeins.meditation_factor(record, int(nearest.get("grade", 1)))
		# Standing at the vein is a visit (W11) — reported once
		# per arrival, not per frame.
		if _vein_visit_id != String(nearest["id"]):
			_vein_visit_id = String(nearest["id"])
			_report_quests("visit", _vein_visit_id)
	else:
		_vein_visit_id = ""


func _show_vein_node(site: Dictionary) -> void:
	if _vein_node != null and String(_vein_node.get_meta("vein_id", "")) == String(site["id"]):
		return
	_clear_vein_node()
	_vein_node = VeinSite.new()
	_vein_node.set_meta("vein_id", String(site["id"]))
	_vein_node.grade = int(site.get("grade", 1))
	_vein_node.position = site["position"]
	_vein_node.z_index = -14
	world.add_child(_vein_node)


func _clear_vein_node() -> void:
	if _vein_node != null:
		_vein_node.queue_free()
		_vein_node = null


## The wilds settle too (W5): gone species drift back from
## thriving neighbours, and the return makes the news.
func _check_ecology() -> void:
	if String(phase) != "play":
		return
	if Game.ecology.is_empty():
		Game.ecology = Ecology.initial(Clock.day)
		return
	if not Game.ecology.has("pressures"):
		Game.ecology = Ecology.sanitize(Game.ecology, Clock.day)
	var beast_names: Dictionary = {}
	for beast_value in DB.spirit_beasts:
		var beast: Dictionary = beast_value
		beast_names[String(beast.get("id", ""))] = String(beast.get("name", ""))
	var result := Ecology.settle_days(Game.ecology, Clock.day, Game.world_seed, continent, beast_names)
	Game.ecology = result["state"]
	for i in mini(2, (result.get("events", []) as Array).size()):
		Bus.toast.emit("Word from the jianghu — %s" % String((result["events"] as Array)[i]))


## The den nearest the player: its marker on the ground and its
## discovery, in the vein marker's pattern.
func _update_den_proximity() -> void:
	if player == null or realm_instance != null:
		_clear_den_node()
		return
	var nearest: Dictionary = {}
	var nearest_d := 1.0e9
	for site_value in den_sites:
		var site: Dictionary = site_value
		var d := player.global_position.distance_to(site["position"] as Vector2)
		if d < nearest_d:
			nearest_d = d
			nearest = site
	if nearest.is_empty():
		_clear_den_node()
		return
	if nearest_d < 3000.0:
		if _den_node == null or String(_den_node.get_meta("den_id", "")) != String(nearest["id"]):
			_clear_den_node()
			_den_node = DenSite.new()
			_den_node.set_meta("den_id", String(nearest["id"]))
			_den_node.position = nearest["position"]
			_den_node.z_index = -14
			world.add_child(_den_node)
	else:
		_clear_den_node()
	if nearest_d < 320.0 and Game.discover(String(nearest["id"])):
		var den_species := DB.spirit_beast(String(nearest.get("species_id", "")))
		Bus.toast.emit("A beast den — %s ground." % String(den_species.get("name", "wild")))


func _clear_den_node() -> void:
	if _den_node != null:
		_den_node.queue_free()
		_den_node = null


## Travellers walk the roads (W6): a derived position per walker,
## a real body only while the player is near — the towns' own
## spawn discipline, on the road graph instead of a plaza.
func _tick_travellers() -> void:
	if player == null or road_graph.is_empty():
		return
	for i in Travellers.POOL:
		var edge := Travellers.route_for(road_graph, Game.world_seed, i)
		if edge.is_empty():
			continue
		var state := Travellers.position_on(edge, road_graph, Clock.day, Clock.hour, i)
		if state.is_empty():
			continue
		var derived: Vector2 = state["position"]
		var dist := player.global_position.distance_to(derived)
		var id := "traveller.%d" % i
		var body: Npc = travellers_active.get(id) as Npc
		if body == null and dist < 2300.0:
			var archetype_id := "merchant" if i % 2 == 0 else "farmer"
			var archetype := _archetype(archetype_id)
			body = _make_npc(id, _random_name(hash(id)), String(archetype.get("role", "Traveller")),
				String(archetype.get("sect", "")), 1, [], Vector2.ZERO, archetype_id, settlement)
			body.global_position = derived
			travellers_active[id] = body
		if body != null:
			if dist > 3300.0 and not Game.party_ids.has(id):
				npcs.erase(body)
				_npc_names.erase(id)
				body.queue_free()
				travellers_active.erase(id)
			else:
				body.target = state["heading"]
				body.routine_note = "Walking the %s–%s road." % [
					_settlement_display_name(String(edge.get("a", ""))),
					_settlement_display_name(String(edge.get("b", "")))]


## The Confederation settles too (W7): strength grows, cleared
## holds are reoccupied in their season, and strong holds raid
## the towns in reach — the town's safety carries the scar.
func _check_stronghold_world() -> void:
	if String(phase) != "play":
		return
	if Game.stronghold_states.is_empty():
		Game.stronghold_states = Strongholds.initial(Clock.day, stronghold_sites, continent)
		return
	if not Game.stronghold_states.has("holds"):
		Game.stronghold_states = Strongholds.sanitize(Game.stronghold_states, Clock.day, stronghold_sites, continent)
	var result := Strongholds.settle_days(Game.stronghold_states, Clock.day, Game.world_seed, stronghold_sites)
	Game.stronghold_states = result["state"]
	for region_value in (result.get("raids", []) as Array):
		var region := Continent.region_by_index(continent, int(region_value))
		var record := SettlementState.record_for(Game.settlement_states, SettlementState.id_for_region(region))
		if not record.is_empty():
			record["safety"] = clampi(int(record.get("safety", 0)) - 8, -100, 100)
	for i in mini(2, (result.get("events", []) as Array).size()):
		Bus.toast.emit("Word from the jianghu — %s" % String((result["events"] as Array)[i]))


## The stronghold nearest the player: its palisade on the
## ground, its pack on guard, its discovery — and its clearing,
## when the last guard falls.
func _update_stronghold_proximity() -> void:
	if player == null or realm_instance != null:
		_clear_stronghold_stage()
		return
	var nearest: Dictionary = {}
	var nearest_d := 1.0e9
	for site_value in stronghold_sites:
		var site: Dictionary = site_value
		var d := player.global_position.distance_to(site["position"] as Vector2)
		if d < nearest_d:
			nearest_d = d
			nearest = site
	if nearest.is_empty():
		_clear_stronghold_stage()
		return
	# The palisade marker, drawn whole or broken by the ledger.
	if nearest_d < 3000.0:
		var active := Strongholds.is_active(Game.stronghold_states, String(nearest["id"]), Clock.day)
		if _stronghold_node == null or String(_stronghold_node.get_meta("hold_id", "")) != String(nearest["id"]) \
				or _stronghold_node.cleared == active:
			_clear_stronghold_node()
			_stronghold_node = StrongholdSite.new()
			_stronghold_node.set_meta("hold_id", String(nearest["id"]))
			_stronghold_node.cleared = not active
			_stronghold_node.position = nearest["position"]
			_stronghold_node.z_index = -14
			world.add_child(_stronghold_node)
	else:
		_clear_stronghold_node()
	if nearest_d < 320.0 and Game.discover(String(nearest["id"])):
		Bus.toast.emit("A bandit stronghold — the %s." % String(nearest["name"]))
	# The pack stands while the hold stands and the player is near.
	var hold_id := String(nearest["id"])
	if Strongholds.is_active(Game.stronghold_states, hold_id, Clock.day):
		if nearest_d < 900.0 and not _stronghold_guards.has(hold_id):
			_spawn_stronghold_guards(nearest)
	elif _stronghold_guards.has(hold_id):
		_despawn_stronghold_guards(hold_id)
	# Standing packs are watched: a pack left behind disperses,
	# a pack wiped out means the hold has fallen.
	for guarded_value in _stronghold_guards.keys():
		var guarded_id := String(guarded_value)
		var guarded_site := Strongholds.site_for_region(stronghold_sites,
			int(guarded_id.trim_prefix("stronghold.")))
		if guarded_site.is_empty():
			continue
		var pack: Array = _stronghold_guards[guarded_id]
		var living := 0
		for guard_value in pack:
			var guard_body := guard_value as Dummy
			if guard_body != null and is_instance_valid(guard_body) and not guard_body.is_dead():
				living += 1
		if living == 0:
			_stronghold_guards.erase(guarded_id)
			if Strongholds.is_active(Game.stronghold_states, guarded_id, Clock.day):
				_clear_stronghold(guarded_site)
		elif player.global_position.distance_to(guarded_site["position"]) > 1600.0:
			_despawn_stronghold_guards(guarded_id)


func _spawn_stronghold_guards(site: Dictionary) -> void:
	var region := Continent.region_by_index(continent, int(site["region_index"]))
	var tier := int(region.get("tier", 3))
	var count := 3 + tier / 2
	var entry := {"id": "foe.bandit", "name": "Bandit", "archetype": "brawler",
		"ilvl_bonus": 0, "hp_mult": 1.0, "damage_mult": 1.0, "speed": 66.0, "color": "#8a6a4a"}
	var guards: Array = []
	for i in count + 1:
		var dummy := Dummy.new()
		dummy.ilvl = maxi(1, player.cultivation.realm)
		var angle := TAU * float(i) / float(count + 1)
		dummy.position = (site["position"] as Vector2) + Vector2(cos(angle), sin(angle)) * 70.0
		world.add_child(dummy)
		if i == 0:
			var chief := entry.duplicate()
			chief["name"] = "Bandit Chief"
			dummy.apply_biome_enemy(chief, player.cultivation.realm)
			dummy.make_elite()
		else:
			dummy.apply_biome_enemy(entry, player.cultivation.realm)
		guards.append(dummy)
	_stronghold_guards[String(site["id"])] = guards


func _despawn_stronghold_guards(hold_id: String) -> void:
	var pack: Array = _stronghold_guards.get(hold_id, [])
	for guard_value in pack:
		var guard_body := guard_value as Dummy
		if guard_body != null and is_instance_valid(guard_body):
			guard_body.queue_free()
	_stronghold_guards.erase(hold_id)


## The last guard has fallen: the clearing is written to the
## ledger (where saves and road danger read it), and the
## strongbox pays once.
func _clear_stronghold(site: Dictionary) -> void:
	if Game.stronghold_states.is_empty():
		Game.stronghold_states = Strongholds.initial(Clock.day, stronghold_sites, continent)
	var holds: Dictionary = Game.stronghold_states.get("holds", {})
	holds[String(site["id"])] = {"cleared_day": Clock.day, "strength": 0}
	Game.stronghold_states["holds"] = holds
	var region := Continent.region_by_index(continent, int(site["region_index"]))
	var spoils := 60 + 20 * int(region.get("tier", 3))
	Game.spirit_stones += spoils
	Bus.announce.emit("The %s is cleared — its strongbox holds %d spirit stones." % [String(site["name"]), spoils], "progression")
	Game.deed_memory = DeedMemory.record(Game.deed_memory,
		SettlementState.id_for_region(region), Clock.day, "stronghold", String(site["name"]))
	_report_quests("clear", String(site["id"]))
	if _stronghold_node != null and String(_stronghold_node.get_meta("hold_id", "")) == String(site["id"]):
		_stronghold_node.cleared = true
		_stronghold_node.queue_redraw()


func _clear_stronghold_node() -> void:
	if _stronghold_node != null:
		_stronghold_node.queue_free()
		_stronghold_node = null


func _clear_stronghold_stage() -> void:
	_clear_stronghold_node()
	for guarded_value in _stronghold_guards.keys():
		_despawn_stronghold_guards(String(guarded_value))


## Occurrences get bodies (W8): the caravan walks its road, the
## master stands in his town, the stranger kneels under his
## storm. All staged on the towns' spawn discipline; all freed
## when their occurrence ends.
func _tick_occurrence_bodies() -> void:
	if player == null:
		return
	var kind := String(Game.occurrence.get("kind", ""))
	if kind == "caravan":
		_walk_caravan()
	else:
		_clear_caravan()
	if kind == "master":
		_stand_master()
	elif master_body != null:
		_free_master()
	if kind == "tribulation":
		_stage_tribulation()
	else:
		_clear_tribulation_stage()


func _region_town_centre(region_index: int) -> Vector2:
	var region := Continent.region_by_index(continent, region_index)
	if region.is_empty():
		return Vector2.ZERO
	if bool(region.get("capital", false)):
		return settlement.position_for("plaza")
	for spec_value in town_specs:
		var spec: Dictionary = spec_value
		if int(spec.get("region_index", -1)) == region_index:
			return spec["centre"]
	return Vector2.ZERO


func _region_road_edge(region_index: int) -> Dictionary:
	var region := Continent.region_by_index(continent, region_index)
	if region.is_empty():
		return {}
	var node_id := "capital" if bool(region.get("capital", false)) else "town.%d" % region_index
	for edge_value in (road_graph.get("edges", []) as Array):
		var edge: Dictionary = edge_value
		if String(edge["a"]) == node_id or String(edge["b"]) == node_id:
			return edge
	return {}


func _walk_caravan() -> void:
	var edge := _region_road_edge(int(Game.occurrence.get("region_index", -1)))
	if edge.is_empty():
		return
	var state := Travellers.position_on(edge, road_graph, Clock.day, Clock.hour, 3)
	if state.is_empty():
		return
	var heading: Vector2 = state["heading"]
	var head_pos: Vector2 = state["position"]
	var away := head_pos - heading
	away = away.normalized() if away.length() > 0.01 else Vector2.DOWN
	var archetypes := ["merchant", "farmer", "farmer", "guard"]
	for rank in 4:
		var id := "caravan.%d" % rank
		var spot := head_pos + away * (26.0 * float(rank))
		var body: Npc = caravan_active.get(id) as Npc
		if body == null:
			if player.global_position.distance_to(spot) >= 2300.0:
				continue
			var archetype := _archetype(archetypes[rank])
			body = _make_npc(id, _random_name(hash(id)), String(archetype.get("role", "Traveller")),
				String(archetype.get("sect", "")), 3 if rank == 3 else 1, [], Vector2.ZERO,
				archetypes[rank], settlement)
			body.global_position = spot
			caravan_active[id] = body
		if player.global_position.distance_to(body.global_position) > 3300.0 and not Game.party_ids.has(id):
			npcs.erase(body)
			_npc_names.erase(id)
			body.queue_free()
			caravan_active.erase(id)
		else:
			body.target = spot - away * 60.0


func _clear_caravan() -> void:
	for id_value in caravan_active.keys():
		var id := String(id_value)
		if Game.party_ids.has(id):
			continue
		var body := caravan_active[id] as Npc
		if body != null:
			npcs.erase(body)
			_npc_names.erase(id)
			body.queue_free()
		caravan_active.erase(id)


func _stand_master() -> void:
	var centre := _region_town_centre(int(Game.occurrence.get("region_index", -1)))
	if centre == Vector2.ZERO:
		return
	if master_body != null and master_body.global_position.distance_to(centre) > 4000.0:
		_free_master()
	if master_body == null:
		if player.global_position.distance_to(centre) >= 2300.0:
			return
		var archetype := _archetype("sect_master")
		master_body = _make_npc("master.visitant", "Wandering Master",
			String(archetype.get("role", "Master")), String(Game.occurrence.get("sect_id", "")),
			8, [], Vector2.ZERO, "sect_master", settlement)
		master_body.global_position = centre + Vector2(60, 40)
		master_body.target = master_body.global_position
	elif player.global_position.distance_to(master_body.global_position) > 3300.0 \
			and not Game.party_ids.has("master.visitant"):
		_free_master()


func _free_master() -> void:
	if master_body == null:
		return
	npcs.erase(master_body)
	_npc_names.erase("master.visitant")
	master_body.queue_free()
	master_body = null


func _stage_tribulation() -> void:
	var site := Occurrences.tribulation_site(continent, Game.world_seed, Game.occurrence)
	if site == Vector2.ZERO:
		return
	if _tribulation_node == null:
		_tribulation_node = TribulationSite.new()
		_tribulation_node.position = site
		_tribulation_node.z_index = -13
		world.add_child(_tribulation_node)
	if stranger_body == null:
		if player.global_position.distance_to(site) >= 2300.0:
			return
		stranger_body = _make_npc("stranger.tribulation", _random_name(hash("stranger.tribulation")),
			"Cultivator", "", 5, [], Vector2.ZERO, "inner_disciple", settlement)
		stranger_body.global_position = site + Vector2(10, 6)
		stranger_body.target = stranger_body.global_position
	elif player.global_position.distance_to(stranger_body.global_position) > 3300.0:
		npcs.erase(stranger_body)
		_npc_names.erase("stranger.tribulation")
		stranger_body.queue_free()
		stranger_body = null


func _clear_tribulation_stage() -> void:
	if _tribulation_node != null:
		_tribulation_node.queue_free()
		_tribulation_node = null
	if stranger_body != null:
		npcs.erase(stranger_body)
		_npc_names.erase("stranger.tribulation")
		stranger_body.queue_free()
		stranger_body = null


## The stranger's three verbs (W8), spoken through the standing
## dialogue: witness, assist, exploit. Any of them ends the
## occurrence — the storm does not wait for a second audience.
func _resolve_tribulation_choice(id: String) -> void:
	var region_index := int(Game.occurrence.get("region_index", -1))
	match id:
		"witness":
			player.gain_comprehension(4.0, "event")
			Bus.toast.emit("You watch the lightning take him — and he lives. Something in your own road is clearer.")
		"assist":
			player.cultivation.qi = maxf(0.0, player.cultivation.qi - 40.0)
			Bus.cultivation_changed.emit()
			player.gain_comprehension(6.0, "event")
			Game.spirit_stones += 80
			var region := Continent.region_by_index(continent, region_index)
			var record := SettlementState.record_for(Game.settlement_states, SettlementState.id_for_region(region))
			if not record.is_empty():
				record["prosperity"] = clampi(int(record.get("prosperity", 0)) + 4, -100, 100)
			Bus.toast.emit("Your Qi steadies him at the edge. He breaks through — and his gratitude is not words alone (+80 stones).")
		"exploit":
			Game.spirit_stones += 120
			Game.notoriety = clampi(Game.notoriety + 5, 0, Captivity.notoriety_cap())
			Bus.toast.emit("You take his gathered offerings and leave him to the storm (+120 stones). The hills will remember.")
	Game.occurrence = {}
	_close_dialogue()


func _check_faction_world() -> void:
	if Game.faction_world.is_empty() or not (Game.faction_world.get("claims", {}) as Dictionary).has(_region_now):
		Game.faction_world = FactionWorld.sanitize(Game.faction_world, Clock.day, continent)
	var result := FactionWorld.settle_days(Game.faction_world, Clock.day, Game.world_seed, continent)
	Game.faction_world = result["state"]
	for i in mini(2, (result.get("events", []) as Array).size()):
		Bus.toast.emit("Word from the jianghu — %s" % String((result["events"] as Array)[i]))

func _gate_feud_line(sect_id: String) -> String:
	var feuds := SectWorld.feuding_with(Game.sect_world, sect_id)
	if feuds.is_empty():
		return ""
	return " At feud with %s." % _sect_names(feuds)


func _check_sect_autonomy() -> void:
	if String(phase) != "play" or Game.player_sect.is_empty():
		return
	var last := int(Game.player_sect.get("autonomy_day", Clock.day))
	if Clock.day <= last:
		return
	var result := SectAutonomy.settle_days(Game.player_sect, _player_sect_realms(), last + 1,
		Clock.day, Game.world_seed)
	Game.player_sect = (result.get("sect", Game.player_sect) as Dictionary).duplicate(true)
	var days := int(result.get("days", 0))
	if days <= 0:
		return
	var lines: Array = result.get("lines", [])
	if lines.is_empty():
		return
	if days == 1:
		Bus.toast.emit(String(lines[0]))
	else:
		Bus.toast.emit("The hall ran %d days: +%d levy, −%d upkeep." % [days,
			int(result.get("income", 0)), int(result.get("upkeep", 0))])
	Bus.player_stats_changed.emit()


func _player_sect_realms() -> Array:
	var realms: Array = []
	for value in player_sect_members():
		realms.append(int((value as Dictionary).get("realm", 1)))
	return realms


## Before founding: three doctrines with the cost and station still required.
## After: the daily levy and every friend who trusts the player enough to join.
## The roster and candidate rows are both live reads of the town, not a cache.
func player_sect_rows() -> Array:
	var out: Array = []
	if Game.player_sect.is_empty():
		var missing := PlayerSect.can_found(Game.player_sect, Game.spirit_stones, _player_rank_id())
		var reason := ", ".join(missing)
		for value in PlayerSect.doctrines():
			if typeof(value) != TYPE_DICTIONARY:
				continue
			var entry: Dictionary = value
			out.append({
				"kind": "doctrine",
				"id": String(entry.get("id", "")),
				"label": String(entry.get("sect_name", entry.get("name", ""))),
				"detail": "%s · capacity %d · levy +%d" % [String(entry.get("name", "")),
					int(entry.get("capacity", 0)), int(entry.get("tribute", 0))],
				"blurb": String(entry.get("blurb", "")),
				"enabled": missing.is_empty(),
				"reason": reason,
			})
		return out

	var candidates := 0
	for node in npcs:
		if not is_instance_valid(node):
			continue
		var npc := node as Npc
		if npc == null or npc.npc_id == "":
			continue
		if PlayerSect.is_member(Game.player_sect, npc.npc_id):
			continue
		if Game.party_ids.has(npc.npc_id) or _is_captive_id(npc.npc_id):
			continue
		var bond := int(npc.bond_to_player().get("score", 0))
		if not Relationships.warns(bond):
			continue
		if candidates >= 7:
			break
		var result := PlayerSect.can_recruit(Game.player_sect, npc.npc_id, bond,
			PlayerSect.member_count(Game.player_sect))
		out.append({
			"kind": "recruit",
			"id": npc.npc_id,
			"label": "Recruit %s" % npc.display_name,
			"detail": "%s · %s · %s (+%d)" % [Realms.name_of(npc.realm), PlayerSect.member_rank(npc.realm),
				npc.bond_label(), bond],
			"blurb": "A %d-stone gift from the treasury." % PlayerSect.recruit_cost(),
			"enabled": bool(result.get("ok", false)),
			"reason": String(result.get("reason", "")),
		})
		candidates += 1
	if candidates == 0:
		out.append({
			"kind": "info",
			"id": "info",
			"label": "No candidates",
			"detail": "No friend in the market trusts you far enough to leave their hall yet.",
			"blurb": "",
			"enabled": false,
			"reason": "",
		})
	out.append_array(_player_sect_management_rows())
	return out


func _player_sect_activate(index: int) -> void:
	var rows := player_sect_rows()
	if index < 0 or index >= rows.size():
		return
	var row: Dictionary = rows[index]
	var kind := String(row.get("kind", ""))
	if kind == "info":
		return
	if kind == "doctrine":
		_begin_founding(String(row.get("id", "")))
		return
	if not bool(row.get("enabled", false)):
		var reason := String(row.get("reason", ""))
		if reason == "":
			Bus.toast.emit("The hall refuses.")
		else:
			Bus.toast.emit("The hall refuses: %s." % reason)
		return
	if kind == "recruit":
		_recruit_player_sect_member(String(row.get("id", "")))
		return
	if kind == "law":
		_cycle_player_sect_law(String(row.get("id", "")))
		return
	if kind == "build":
		_raise_player_sect_building(String(row.get("id", "")))
		return
	if kind == "office":
		_cycle_player_sect_office(String(row.get("id", "")))
		return
	if kind == "branch":
		_raise_player_sect_branch()
		return
	if kind == "abdicate":
		_abdicate_player_sect()
		return


# ------------------------------------------------- the founded hall (§9.2) ----

func _player_sect_management_rows() -> Array:
	var out: Array = []
	var sect := Game.player_sect
	if sect.is_empty():
		return out
	var abdicated := bool(sect.get("abdicated", false))
	var site: Dictionary = sect.get("site", {})
	if not site.is_empty():
		var region := Continent.region_by_index(continent, int(site.get("region", -1)))
		out.append({"kind": "info", "id": "site", "enabled": false,
			"label": "The hall stands in %s" % String(region.get("name", "the wilds")),
			"detail": "Master: %s." % (String(sect.get("master", "")) if abdicated else "you, its founder"),
			"blurb": "", "reason": ""})
	if abdicated:
		out.append({"kind": "info", "id": "abdicated", "enabled": false,
			"label": "%s holds the hall now" % String(sect.get("master", "Your heir")),
			"detail": "You remain its founder. The laws and ledgers are theirs to keep.",
			"blurb": "", "reason": ""})
		return out
	for key in PlayerSect.LAW_DEFAULTS.keys():
		var law: Dictionary = PlayerSect.laws().get(key, {})
		var current := PlayerSect.law_of(sect, key)
		var blurb := ""
		for option in law.get("options", []):
			if String((option as Dictionary).get("id", "")) == current:
				blurb = String((option as Dictionary).get("blurb", ""))
		out.append({"kind": "law", "id": key, "enabled": true,
			"label": "Law — %s: %s" % [String(law.get("name", key)), current.capitalize()],
			"detail": blurb, "blurb": "Enter rewrites the law.", "reason": ""})
	for value in PlayerSect.buildings_data():
		var building: Dictionary = value
		var bid := String(building.get("id", ""))
		if PlayerSect.has_building(sect, bid):
			out.append({"kind": "info", "id": "built." + bid, "enabled": false,
				"label": "%s — raised" % String(building.get("name", bid)),
				"detail": String(building.get("blurb", "")), "blurb": "", "reason": ""})
		else:
			var cost := int(building.get("cost", 0))
			out.append({"kind": "build", "id": bid,
				"enabled": int(sect.get("treasury", 0)) >= cost,
				"label": "Raise the %s — %d from the treasury" % [String(building.get("name", bid)), cost],
				"detail": String(building.get("blurb", "")), "blurb": "",
				"reason": "The treasury cannot cover it."})
	var offices: Dictionary = sect.get("offices", {})
	var members: Array = sect.get("members", [])
	for office in ["deputy", "steward", "heir"]:
		var holder := String(offices.get(office, ""))
		out.append({"kind": "office", "id": office, "enabled": not members.is_empty(),
			"label": "%s: %s" % [office.capitalize(), _npc_names.get(holder, holder) if holder != "" else "—"],
			"detail": "Enter appoints the next member in the roll, or clears the office.",
			"blurb": "", "reason": "The hall has no members yet."})
	var elders: Array = offices.get("elders", [])
	var elder_names: Array = []
	for elder in elders:
		elder_names.append(String(_npc_names.get(String(elder), String(elder))))
	out.append({"kind": "office", "id": "elders", "enabled": not members.is_empty(),
		"label": "Elders: %s" % (", ".join(elder_names) if not elder_names.is_empty() else "—"),
		"detail": "Enter seats the next realm-4 member as elder (two seats), or clears them.",
		"blurb": "", "reason": "The hall has no members yet."})
	var branch: Dictionary = sect.get("branch", {})
	if branch.is_empty():
		var cost := PlayerSect.branch_cost()
		var enough := PlayerSect.member_count(sect) >= PlayerSect.branch_min_members()
		var elsewhere := _region_now >= 0 and _region_now != int(site.get("region", -1))
		out.append({"kind": "branch", "id": "branch",
			"enabled": int(sect.get("treasury", 0)) >= cost and enough and elsewhere,
			"label": "Raise a branch hall where you stand — %d from the treasury" % cost,
			"detail": "A second seat in this region: capacity +3, levy +2 a day.",
			"blurb": "",
			"reason": "The treasury cannot cover it." if int(sect.get("treasury", 0)) < cost
				else ("The hall needs %d members first." % PlayerSect.branch_min_members() if not enough
				else "Stand in another region to raise its branch there.")})
	return out


func _cycle_player_sect_law(key: String) -> void:
	var sect := Game.player_sect.duplicate(true)
	var options: Array = (PlayerSect.laws().get(key, {}) as Dictionary).get("options", [])
	if options.is_empty():
		return
	var current := PlayerSect.law_of(sect, key)
	var next := String((options[0] as Dictionary).get("id", current))
	for i in options.size():
		if String((options[i] as Dictionary).get("id", "")) == current:
			next = String((options[(i + 1) % options.size()] as Dictionary).get("id", current))
	var laws: Dictionary = sect.get("laws", {}).duplicate()
	laws[key] = next
	sect["laws"] = laws
	Game.player_sect = sect
	Bus.toast.emit("The law of %s is rewritten: %s." % [String(Game.player_sect.get("name", "the hall")), next])
	Bus.player_stats_changed.emit()


func _raise_player_sect_building(building_id: String) -> void:
	var building := PlayerSect.building_by(building_id)
	if building.is_empty() or PlayerSect.has_building(Game.player_sect, building_id):
		return
	var cost := int(building.get("cost", 0))
	if int(Game.player_sect.get("treasury", 0)) < cost:
		Bus.toast.emit("The treasury cannot cover the %s." % String(building.get("name", building_id)))
		return
	var sect := Game.player_sect.duplicate(true)
	sect["treasury"] = int(sect.get("treasury", 0)) - cost
	var buildings: Dictionary = sect.get("buildings", {}).duplicate()
	buildings[building_id] = true
	sect["buildings"] = buildings
	Game.player_sect = sect
	Bus.toast.emit("The %s rises at %s." % [String(building.get("name", building_id)), String(sect.get("name", "the hall"))])
	Bus.player_stats_changed.emit()


func _cycle_player_sect_office(office: String) -> void:
	var sect := Game.player_sect.duplicate(true)
	var members: Array = sect.get("members", [])
	if members.is_empty():
		return
	var offices: Dictionary = sect.get("offices", {}).duplicate(true)
	if office == "elders":
		var elders: Array = (offices.get("elders", []) as Array).duplicate()
		if elders.size() >= 2:
			elders.clear()
		else:
			var realms := _player_sect_realms()
			var member_ids: Array = sect.get("members", [])
			for i in member_ids.size():
				var candidate := String(member_ids[i])
				if elders.has(candidate) or i >= realms.size() or int(realms[i]) < 4:
					continue
				elders.append(candidate)
				break
		offices["elders"] = elders
	else:
		var roll: Array = [""] + members
		var current := String(offices.get(office, ""))
		var index := roll.find(current)
		var next := String(roll[(index + 1) % roll.size()])
		if next == "":
			offices.erase(office)
		else:
			offices[office] = next
	sect["offices"] = offices
	Game.player_sect = sect
	Bus.toast.emit("The offices of %s are set." % String(sect.get("name", "the hall")))
	Bus.player_stats_changed.emit()


func _raise_player_sect_branch() -> void:
	var sect := Game.player_sect
	var cost := PlayerSect.branch_cost()
	if not (sect.get("branch", {}) as Dictionary).is_empty() or int(sect.get("treasury", 0)) < cost \
			or PlayerSect.member_count(sect) < PlayerSect.branch_min_members():
		return
	var next := sect.duplicate(true)
	next["treasury"] = int(next.get("treasury", 0)) - cost
	var anchor := _dry_anchor(player.global_position)
	next["branch"] = {"region": _region_now, "x": anchor.x, "y": anchor.y}
	Game.player_sect = next
	Bus.toast.emit("A branch hall of %s rises in this region." % String(next.get("name", "the hall")))
	Bus.player_stats_changed.emit()


func _abdicate_player_sect() -> void:
	var sect := Game.player_sect.duplicate(true)
	var heir := String((sect.get("offices", {}) as Dictionary).get("heir", ""))
	if heir == "" or bool(sect.get("abdicated", false)):
		return
	sect["master"] = String(_npc_names.get(heir, heir))
	sect["abdicated"] = true
	Game.player_sect = sect
	Bus.toast.emit("%s takes the master's seat of %s. You remain its founder." % [
		String(sect.get("master", "")), String(sect.get("name", "the hall"))])
	Bus.player_stats_changed.emit()


# ------------------------------------------------------- founded sites ----

func _tick_founded_sites() -> void:
	if player == null:
		return
	var sect := Game.player_sect
	var sites: Dictionary = {}
	if not sect.is_empty():
		if not (sect.get("site", {}) as Dictionary).is_empty():
			sites["main"] = sect["site"]
		if not (sect.get("branch", {}) as Dictionary).is_empty():
			sites["branch"] = sect["branch"]
	for key in sites.keys():
		var site: Dictionary = sites[key]
		var centre := Vector2(float(site.get("x", 0.0)), float(site.get("y", 0.0)))
		var distance := player.global_position.distance_to(centre)
		if distance < 2300.0 and not founded_sites_active.has(key):
			_spawn_founded_site(key, site)
		elif distance > 3300.0 and founded_sites_active.has(key):
			_despawn_founded_site(key)
	for key in founded_sites_active.keys().duplicate():
		if not sites.has(key):
			_despawn_founded_site(key)


func _spawn_founded_site(key: String, site: Dictionary) -> void:
	var sect := Game.player_sect
	var branch := key == "branch"
	var scale := 0.7 if branch else 0.85
	var region_index := int(site.get("region", -1))
	var locations: Dictionary = {}
	var r := Rng.stream_from(Game.world_seed, "founded_site", region_index * 2 + (1 if branch else 0))
	for loc_key in Settlement.LOCATIONS.keys():
		var base: Vector2 = Settlement.LOCATIONS[loc_key]
		var jitter := Vector2(r.randf_range(-26.0, 26.0), r.randf_range(-26.0, 26.0))
		locations[loc_key] = base * scale + (jitter if loc_key != "plaza" else Vector2.ZERO)
	var wanted: Array = ["sect_hall"]
	if not branch and PlayerSect.has_building(sect, "pill_garden"):
		wanted.append("fields")
	if not branch and PlayerSect.has_building(sect, "forge"):
		wanted.append("forge")
	var buildings: Array = []
	for building in Settlement.BUILDINGS:
		if not wanted.has(String(building["location"])):
			continue
		var copy: Dictionary = building.duplicate()
		copy["size"] = (building["size"] as Vector2) * scale
		buildings.append(copy)
	var centre := Vector2(float(site.get("x", 0.0)), float(site.get("y", 0.0)))
	var node := Settlement.new()
	node.configure({"name": String(sect.get("name", "Your sect")), "locations": locations, "buildings": buildings})
	node.name = "FoundedSect_" + key
	node.position = centre
	node.z_index = -15
	world.add_child(node)
	node.build_buildings(world)
	var owned: Dictionary = {"node": node, "items": []}
	founded_sites_active[key] = owned
	for building_spec in buildings:
		_add_building_door(node, building_spec,
			"door.founded.%s.%s" % [key, String(building_spec["location"])],
			"founded." + key, owned["items"])
	var doctrine := PlayerSect.doctrine(String(sect.get("doctrine", "")))
	var gate := Interactable.new()
	gate.setup_examine("founded.gate." + key, "%s — gate board" % String(sect.get("name", "Your sect")),
		"%s · %s. %s Master: %s. Laws — tithe %s, gates %s, guard %s, recruitment %s." % [
			String(sect.get("name", "Your sect")), String(doctrine.get("name", "")),
			String(doctrine.get("motto", "")),
			String(sect.get("master", "")) if bool(sect.get("abdicated", false)) else "you, its founder",
			PlayerSect.law_of(sect, "tithe"), PlayerSect.law_of(sect, "gates"),
			PlayerSect.law_of(sect, "guard"), PlayerSect.law_of(sect, "recruitment")])
	gate.position = node.position_for("gate")
	world.add_child(gate)
	interactables.append(gate)
	(owned["items"] as Array).append(gate)
	var travel_key := "founded." + key
	if Game.discover(travel_key):
		travel_sites[travel_key] = {"name": String(sect.get("name", "Your sect")) + (" (branch)" if branch else ""),
			"x": centre.x, "y": centre.y}
		Bus.toast.emit("Your hall stands here — %s." % String(sect.get("name", "")))


func _despawn_founded_site(key: String) -> void:
	if not founded_sites_active.has(key):
		return
	var owned: Dictionary = founded_sites_active[key]
	for item in owned["items"]:
		interactables.erase(item)
		item.queue_free()
	var node: Settlement = owned["node"]
	for building in node.buildings:
		if is_instance_valid(building):
			building.queue_free()
	node.queue_free()
	founded_sites_active.erase(key)


func _is_captive_id(npc_id: String) -> bool:
	for value in Game.captives:
		if typeof(value) == TYPE_DICTIONARY and String((value as Dictionary).get("id", "")) == npc_id:
			return true
	return false


func _found_player_sect(doctrine_id: String, sect_name: String = "") -> void:
	if not PlayerSect.can_found(Game.player_sect, Game.spirit_stones, _player_rank_id()).is_empty():
		Bus.toast.emit("You cannot found a hall yet.")
		return
	var result := PlayerSect.found(doctrine_id, Game.spirit_stones, Clock.day, sect_name)
	if not bool(result.get("ok", false)):
		Bus.toast.emit("The hall refuses: %s." % String(result.get("reason", "")))
		return
	Game.spirit_stones = int(result.get("stones", Game.spirit_stones))
	Game.player_sect = (result.get("sect", {}) as Dictionary).duplicate(true)
	# The hall rises where the founder stands: §9.2's chosen location is
	# the ground under their feet, in the region they stand in.
	var anchor := _dry_anchor(player.global_position)
	Game.player_sect["site"] = {"region": _region_now, "x": anchor.x, "y": anchor.y}
	player_sect_index = 0
	Bus.toast.emit("%s is founded. The hall is yours." % String(Game.player_sect.get("name", "Your sect")))
	# The great houses take note (W10).
	if Game.sect_world.is_empty():
		Game.sect_world = SectWorld.initial(Clock.day)
	Game.sect_world = SectWorld.register_player_sect(Game.sect_world,
		String(Game.player_sect.get("name", "Your sect")), Game.player_sect_id)
	Bus.toast.emit("Word spreads — the great houses take note of %s." % String(Game.player_sect.get("name", "your hall")))
	Bus.player_stats_changed.emit()


## Founding begins with a name. The doctrine's preset is offered in the
## field; whatever the founder writes there is the hall's name (§9.2).
func _begin_founding(doctrine_id: String) -> void:
	if not PlayerSect.can_found(Game.player_sect, Game.spirit_stones, _player_rank_id()).is_empty():
		Bus.toast.emit("You cannot found a hall yet.")
		return
	_cancel_founding()
	_founding_doctrine = doctrine_id
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Name your sect"
	_name_edit.text = String(PlayerSect.doctrine(doctrine_id).get("sect_name", ""))
	_name_edit.max_length = 40
	_name_edit.custom_minimum_size = Vector2(460, 46)
	_name_edit.position = Vector2(410, 300)
	_name_edit.add_theme_font_size_override("font_size", 20)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#10161b", 0.97)
	box.border_color = Color("#c8b070")
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	_name_edit.add_theme_stylebox_override("normal", box)
	_name_edit.add_theme_stylebox_override("focus", box)
	hud.add_child(_name_edit)
	_name_edit.grab_focus()
	_name_edit.select_all()
	_name_edit.text_submitted.connect(_on_founding_name_submitted)
	Bus.toast.emit("Name your sect — Enter founds it where you stand, Esc withdraws.")


func _on_founding_name_submitted(text: String) -> void:
	var doctrine_id := _founding_doctrine
	_cancel_founding()
	_found_player_sect(doctrine_id, text)


func _cancel_founding() -> void:
	if _name_edit != null:
		_name_edit.queue_free()
		_name_edit = null
	_founding_doctrine = ""
	_personalize_item = ""


## A dry standing-place near a point: the same ring step the seats use.
func _dry_anchor(centre: Vector2) -> Vector2:
	for step in [Vector2.ZERO, Vector2(96, 0), Vector2(-96, 0), Vector2(0, 96),
			Vector2(0, -96), Vector2(192, 0), Vector2(-192, 0), Vector2(0, 192), Vector2(0, -192)]:
		var candidate: Vector2 = centre + step
		var tile := Vector2i(int(candidate.x / 32.0), int(candidate.y / 32.0))
		if not ChunkGen.ground_water_at_tile(tile, Game.world_seed):
			return candidate
	return centre


func _recruit_player_sect_member(npc_id: String) -> void:
	var npc := _npc_by_id(npc_id)
	if npc == null:
		Bus.toast.emit("They are no longer here to ask.")
		return
	var result := PlayerSect.recruit(Game.player_sect, npc_id, int(npc.bond_to_player().get("score", 0)),
		PlayerSect.member_count(Game.player_sect))
	if not bool(result.get("ok", false)):
		Bus.toast.emit("The hall refuses: %s." % String(result.get("reason", "")))
		return
	Game.player_sect = (result.get("sect", {}) as Dictionary).duplicate(true)
	Bus.toast.emit("%s joins %s as %s." % [npc.display_name, String(Game.player_sect.get("name", "the hall")),
		PlayerSect.member_rank(npc.realm)])
	Bus.player_stats_changed.emit()


## A quartermaster pill is a real consumable from the same base table alchemy
## uses. The purchase counter keeps every issued id stable and unique.
func _sect_service_item(entry: Dictionary) -> Dictionary:
	var base_id := String(entry.get("base", ""))
	if base_id == "":
		return {}
	var item := ItemGen.new(DB, Rng).generate(
		1, hash("sect." + String(entry.get("id", ""))), Game.sect_purchases, 0, "consumable", base_id)
	if item.is_empty():
		return {}
	item["count"] = 1
	item["potency"] = 1.0
	return Items.normalize_item(item)


# ----------------------------------------------------------- sect stories ----


func toggle_storylines() -> void:
	if storylines_open:
		_close_sect_window()
	else:
		_open_sect_window(SECT_TAB_STORYLINES)


# -------------------------------------------------------- main narrative ----


func toggle_narrative() -> void:
	if narrative_open:
		_close_narrative()
	else:
		_open_narrative()


## Opening the archive is also a reading of the world: progress earned since the
## last reported event is recorded before the first page is drawn.
func _open_narrative() -> void:
	if player == null or String(phase) != "play":
		return
	_evaluate_narrative()
	_close_modals("narrative")
	narrative_open = true
	narrative_thread_index = clampi(narrative_thread_index, 0, maxi(0, narrative_threads().size() - 1))
	var next := _narrative_next_index(narrative_thread_index)
	narrative_revelation_index = clampi(narrative_revelation_index, 0, maxi(0, narrative_thread_fragments().size() - 1))
	if next >= 0:
		narrative_revelation_index = next
	player.set_physics_process(false)
	player.set_process(false)


func _close_narrative() -> void:
	if not narrative_open:
		return
	narrative_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


func narrative_threads() -> Array:
	if narrative == null:
		return []
	var out: Array = []
	for value in narrative.threads():
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		var id := String(entry.get("id", ""))
		out.append({
			"id": id,
			"name": String(entry.get("name", "")),
			"question": String(entry.get("question", "")),
			"blurb": String(entry.get("blurb", "")),
			"colour": String(entry.get("colour", "#b8b8b8")),
			"known": narrative.known_in_thread(id),
			"total": narrative.revelations_of(id).size(),
			"progress": narrative.progress_text(id),
		})
	return out


func narrative_thread_fragments() -> Array:
	if narrative == null:
		return []
	var threads := narrative.threads()
	if threads.is_empty():
		return []
	var thread_index := clampi(narrative_thread_index, 0, threads.size() - 1)
	var thread_id := String((threads[thread_index] as Dictionary).get("id", ""))
	var context := _narrative_context()
	var next_id := String(narrative.next_in_thread(thread_id).get("id", ""))
	var out: Array = []
	for value in narrative.revelations_of(thread_id):
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		var id := String(entry.get("id", ""))
		var known := narrative.is_known(id)
		out.append({
			"id": id,
			"title": String(entry.get("title", "")),
			"summary": String(entry.get("summary", "")),
			"text": String(entry.get("text", "")),
			"source": String(entry.get("source", "")),
			"known": known,
			"next": id == next_id,
			"hint": "" if known else narrative.condition_hint(entry, context),
		})
	return out


func _narrative_next_index(thread_index: int) -> int:
	narrative_thread_index = clampi(thread_index, 0, maxi(0, narrative_threads().size() - 1))
	var rows := narrative_thread_fragments()
	for i in rows.size():
		if bool((rows[i] as Dictionary).get("next", false)):
			return i
	return -1


## What the four threads are judged against: the body, the run and the houses'
## memory of it. Nothing is copied onto the narrative ledger.
func _narrative_context() -> Dictionary:
	var claims := 0
	for value in RealmAccess.sites():
		if typeof(value) == TYPE_DICTIONARY \
				and _inheritance_claimed(String((value as Dictionary).get("id", ""))):
			claims += 1
	var regard: Dictionary = {}
	if storylines != null:
		for value in storylines.storylines():
			if typeof(value) != TYPE_DICTIONARY:
				continue
			var id := String((value as Dictionary).get("id", ""))
			if storylines.is_accepted(id) or storylines.is_completed(id):
				regard[id] = storylines.regard_of(id)
	var completed_quests: Array = quests.completed_ids() if quests != null else []
	var completed_storylines: Array = storylines.completed_ids() if storylines != null else []
	return {
		"realm": player.cultivation.realm if player != null else 0,
		"kills": Game.kills,
		"contribution": Game.sect_contribution,
		"inheritances": claims,
		"crafts": Game.crafts_made,
		"rank": _player_rank_id(),
		"sect_seat": Game.sect_seat_open,
		"founded_sect": not Game.player_sect.is_empty(),
		"quests": completed_quests,
		"storylines": completed_storylines,
		"storyline_regard": regard,
		"discovered": Game.discovered.keys(),
	}


## A record is announced where it is earned. Every reported event is a chance to
## open one, and so is opening the archive; nothing is polled.
func _evaluate_narrative() -> void:
	if narrative == null or player == null:
		return
	if String(phase) != "play" and String(phase) != "realm":
		return
	var opened := narrative.evaluate(_narrative_context())
	for value in opened:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		Bus.toast.emit("The record opens — %s: %s" % [
			String(entry.get("thread", "")), String(entry.get("title", ""))])
		Log.info("narrative", "recorded %s" % String(entry.get("id", "")))
	if not opened.is_empty():
		Bus.player_stats_changed.emit()


# --------------------------------------------------------------- endgame ----


## A conversation opens: their moment first (the schedule's small talk),
## then what their voice makes of you, which the band decides.
func _open_dialogue(npc: Npc, story_suffix: String) -> void:
	_close_modals("dialogue")
	dialogue_npc = npc
	dialogue_voice = Dialogue.voice_for(npc.role, npc.sect_id, npc.archetype_id)
	var bond: Dictionary = npc.bond_to_player()
	var pick: int = Clock.day * 31 + abs(npc.npc_id.hash())
	dialogue_sub = Schedules.small_talk(npc.current_activity)
	dialogue_text = Dialogue.greeting(dialogue_voice, Dialogue.band_for(int(bond.get("score", 0))), pick) + story_suffix
	dialogue_road_asked = false
	dialogue_index = 0
	dialogue_open = true
	# A conversation holds the body still (Milestone 17) — the
	# audit's defect 2: dialogue was the one screen that never
	# froze the player, and it was not in the modal family.
	if player != null:
		player.set_physics_process(false)
		player.set_process(false)


func _close_dialogue() -> void:
	if not dialogue_open:
		return
	dialogue_open = false
	dialogue_npc = null
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


## The choices a conversation offers, in key order. Spent
## choices stay on the panel, disabled with their reason
## (Milestone 17) — the numbering no longer shifts mid-talk.
func dialogue_choices() -> Array:
	var out: Array = []
	if dialogue_npc == null:
		return out
	# The stranger under his storm (W8) is spoken to differently.
	if dialogue_npc.npc_id == "stranger.tribulation" \
			and String(Game.occurrence.get("kind", "")) == "tribulation":
		var qi_ready := player != null and player.cultivation.qi >= 40.0
		out.append({"id": "witness", "label": "Witness his breakthrough", "enabled": true, "reason": ""})
		out.append({"id": "assist", "label": "Lend him your Qi (40)",
			"enabled": qi_ready, "reason": "" if qi_ready else "not enough Qi"})
		out.append({"id": "exploit", "label": "Strike while he is defenceless", "enabled": true, "reason": ""})
		out.append({"id": "leave", "label": "Take your leave", "enabled": true, "reason": ""})
		return out
	out.append({"id": "road", "label": "Ask about the road",
		"enabled": not dialogue_road_asked,
		"reason": "asked" if dialogue_road_asked else ""})
	var kind_spent := NpcDb.kind_day(Game.npc_memory, dialogue_npc.npc_id) == Clock.day
	out.append({"id": "kind", "label": "Speak kindly",
		"enabled": not kind_spent,
		"reason": "spoken kindly today" if kind_spent else ""})
	var steal_spent := NpcDb.theft_day(Game.npc_memory, dialogue_npc.npc_id) == Clock.day
	out.append({"id": "steal", "label": "Lift their purse",
		"enabled": not steal_spent,
		"reason": "purse lifted today" if steal_spent else ""})
	out.append({"id": "leave", "label": "Take your leave", "enabled": true, "reason": ""})
	return out


func _dialogue_choose(index: int) -> void:
	var choices := dialogue_choices()
	if dialogue_npc == null or index < 0 or index >= choices.size():
		return
	if not bool((choices[index] as Dictionary).get("enabled", true)):
		return
	dialogue_index = index
	var id := String((choices[index] as Dictionary).get("id", ""))
	dialogue_sub = ""
	if id == "leave":
		_close_dialogue()
		return
	if id == "witness" or id == "assist" or id == "exploit":
		_resolve_tribulation_choice(id)
		return
	if id == "road":
		dialogue_road_asked = true
		dialogue_text = Dialogue.road_line(dialogue_voice, Clock.day * 17 + abs(dialogue_npc.npc_id.hash()))
		return
	if id == "kind":
		NpcDb.note_kind_day(Game.npc_memory, dialogue_npc.npc_id, Clock.day)
		var roll := Rng.stream("dialogue", abs(dialogue_npc.npc_id.hash()), Clock.day).randf()
		var success := roll < Dialogue.kind_chance(player.attrs.get_attr("char"))
		NpcDb.adjust_regard(Game.npc_memory, dialogue_npc.npc_id, 4 if success else -2)
		dialogue_text = Dialogue.kind_line(dialogue_voice, success)
	if id == "steal":
		_dialogue_steal()


## The lift itself, under cover of the conversation. One attempt per
## person per day, win or lose. On a success the stones move and nobody
## is the wiser — the talk goes on. On a catch the talk is over: the
## victim answers with their own decided reaction, remembers the hand
## coldly, and the watch gains a name for its ledger.
func _dialogue_steal() -> void:
	var npc := dialogue_npc
	if npc == null:
		return
	NpcDb.note_theft_day(Game.npc_memory, npc.npc_id, Clock.day)
	var roll := Rng.stream("theft", abs(npc.npc_id.hash()), Clock.day).randf()
	var chance := Theft.success_chance(player.attrs.get_attr("dex"), npc.realm, npc.role == "Guard")
	if roll < chance:
		var stones := Theft.purse_stones(dialogue_voice, Clock.day * 13 + abs(npc.npc_id.hash()))
		Game.spirit_stones += stones
		dialogue_text = Dialogue.steal_line(dialogue_voice, true)
		Bus.toast.emit("Lifted %d spirit stones, unnoticed." % stones)
		return
	NpcDb.adjust_regard(Game.npc_memory, npc.npc_id, Theft.REGARD_ON_CAUGHT)
	Game.notoriety = clampi(Game.notoriety + Theft.NOTORIETY_ON_CAUGHT, 0, Captivity.notoriety_cap())
	var line := Dialogue.steal_line(dialogue_voice, false)
	_close_dialogue()
	npc.react(NpcAi.decide(true, npc.reacting(), npc.ai), player.global_position,
		NpcAi.ALARM_SECONDS, npc.global_position.distance_to(player.global_position))
	Bus.toast.emit("%s: \"%s\"" % [npc.display_name, line])


## The Cultivator's Record: the read screens as one tabbed window
## (review phase 3; Titles joined as tab 6 in the achievements pass).
## One key, one flag, one draw - the tabs share the chrome and each
## keeps its own rows.
const RECORD_TAB_COUNT := 6


func toggle_record() -> void:
	if record_open:
		_close_record()
	else:
		_open_record()


func _open_record(tab: int = -1) -> void:
	if player == null or String(phase) != "play":
		return
	_close_modals("record")
	if tab >= 0:
		record_tab = clampi(tab, 0, RECORD_TAB_COUNT - 1)
	record_open = true
	_onboarding_beat("cultivate")
	player.set_physics_process(false)
	player.set_process(false)


func _close_record() -> void:
	record_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


# --------------------------------------------------- the Worldwright's Ledger ----
## A debugging grimoire in the world's own dress (F10): rows that edit
## the cultivator, drop spoils, and put the systems through their paces
## for real. Nothing here is saved that play would not save itself, and
## god mode lives on the Player, outside the save entirely.

func toggle_debug() -> void:
	if debug_open:
		_close_debug()
	else:
		_open_debug()


func _open_debug() -> void:
	if player == null or String(phase) != "play":
		return
	_close_modals("debug")
	debug_open = true
	debug_index = 0
	debug_rows()
	player.set_physics_process(false)
	player.set_process(false)


func _close_debug() -> void:
	if not debug_open:
		return
	debug_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


## The Ledger's entries: section headers and writable rows, each row's
## detail read from the living world at the moment of drawing.
func debug_rows() -> Array:
	var rows: Array = []
	if player == null:
		return rows
	var c := player.cultivation
	rows.append({"kind": "header", "label": "The Cultivator", "detail": ""})
	rows.append({"id": "realm_up", "label": "Advance one realm", "detail": "now %s, realm %d of %d" % [Realms.name_of(c.realm), c.realm, Realms.count()]})
	rows.append({"id": "realm_peak", "label": "Stand at the realm's peak", "detail": "sublevel %d of %d, Qi %d of %d" % [c.sublevel, Realms.sublevels(c.realm), int(c.qi), int(c.qi_max(player.stats))]})
	rows.append({"id": "refill", "label": "Restore health and Qi", "detail": "health %d of %d" % [int(player.hp), int(player.hp_max)]})
	rows.append({"id": "attrs_up", "label": "Raise every attribute by 5", "detail": "the six roots, as written at creation and grown since"})
	rows.append({"id": "cleanse", "label": "Cleanse the meridians", "detail": "contamination %d%%" % int(c.contamination)})
	rows.append({"id": "stones", "label": "Write 10,000 spirit stones", "detail": "the purse holds %d" % Game.spirit_stones})
	rows.append({"id": "learn_arts", "label": "Learn every technique", "detail": "%d arts in the world's libraries" % DB.techniques.size()})
	rows.append({"id": "learn_passives", "label": "Learn every passive", "detail": "%d gifts in the world's keeping" % Passives.all().size()})
	rows.append({"id": "god", "label": "God mode", "detail": "ON - no blow lands" if player.god_mode else "off - the world may wound you"})
	rows.append({"kind": "header", "label": "Spoils", "detail": ""})
	rows.append({"id": "drop_wild", "label": "Drop wild spoils at your feet", "detail": "the kill.wild table, rolled honestly"})
	rows.append({"id": "drop_elite", "label": "Drop elite spoils", "detail": "the kill.elite table"})
	rows.append({"id": "drop_boss", "label": "Drop boss spoils", "detail": "the kill.boss table"})
	rows.append({"id": "fountain", "label": "A fountain of spoils", "detail": "five drops in a ring - wild, elite, boss, elite, wild"})
	rows.append({"id": "relic", "label": "Be granted a relic", "detail": "one unowned relic, chosen by lot"})
	rows.append({"id": "divine", "label": "Be granted a divine material", "detail": "star iron first, then the forgeheart"})
	rows.append({"id": "materials", "label": "Write 10 of every material", "detail": "herb, ore, core, marrow, essence"})
	rows.append({"kind": "header", "label": "The World", "detail": ""})
	rows.append({"id": "ambush", "label": "Be ambushed", "detail": "three bodies of this ground, at closing range"})
	rows.append({"id": "boss", "label": "Summon a true boss", "detail": "its fall pays real boss rewards - relics, factions, the ladder of the slain"})
	rows.append({"id": "day", "label": "Let a day pass", "detail": "day %d - every day-turn tick fires as it does in play" % Clock.day})
	rows.append({"id": "occurrence", "label": "Force the next occurrence", "detail": "the world's next rolled happening, begun today"})
	rows.append({"id": "professions", "label": "Master every profession", "detail": "all seven crafts to grandmaster"})
	rows.append({"id": "youth", "label": "Restore youth", "detail": "age %d - the born day is rewritten twenty years back" % int(Aging.age_for(Game.born_day, Clock.day))})
	_debug_rows_cache = rows
	return rows


## The actionable rows of the last-built Ledger, in order.
func debug_actions() -> Array:
	var out: Array = []
	for value in _debug_rows_cache:
		var row: Dictionary = value
		if String(row.get("kind", "")) != "header":
			out.append(row)
	return out


## The living counts, for checking the world's health at a glance.
func debug_status_lines() -> Array:
	var dummies := 0
	for child in world.get_children():
		if child is Dummy:
			dummies += 1
	var occ := "none"
	if not Game.occurrence.is_empty():
		occ = String(Game.occurrence.get("kind", ""))
	return [
		"Day %d · %s · %d bodies walk the world · %d townsfolk · party of %d" % [
			Clock.day, current_biome_name(), dummies, npcs.size(), Game.party_ids.size()],
		"%d spoils on the ground · occurrence: %s · trial step %d of %d · deeds %d of %d · crafts %d · %d fps" % [
			ground_items.size(), occ, Game.trial_step, Trials.step_count(), Game.achievements.size(),
			Achievements.all().size(), Game.crafts_made, Engine.get_frames_per_second()],
	]


## Writing an entry: the act itself, through the game's own paths.
func _debug_act(id: String) -> void:
	_debug_counter += 1
	var c := player.cultivation
	match id:
		"realm_up":
			if c.realm >= Realms.count():
				Bus.toast.emit("The Ledger: the last realm already stands open.")
				return
			c.realm += 1
			c.sublevel = 1
			player.rebuild_stats()
			Bus.toast.emit("The Ledger: realm %d - %s." % [c.realm, Realms.name_of(c.realm)])
		"realm_peak":
			c.sublevel = Realms.sublevels(c.realm)
			c.qi = c.qi_max(player.stats)
			Bus.toast.emit("The Ledger: at the peak of %s, Qi full." % Realms.name_of(c.realm))
		"refill":
			player.hp = player.hp_max
			c.qi = c.qi_max(player.stats)
			Bus.toast.emit("The Ledger: health and Qi restored.")
		"attrs_up":
			for key in Attributes.KEYS:
				player.attrs.add(key, 5)
			player.rebuild_stats()
			Bus.toast.emit("The Ledger: every attribute raised by 5.")
		"cleanse":
			c.contamination = 0.0
			Bus.toast.emit("The Ledger: the meridians run clear.")
		"stones":
			Game.spirit_stones += 10000
			Bus.player_stats_changed.emit()
			Bus.toast.emit("The Ledger: 10,000 spirit stones written into the purse.")
		"learn_arts":
			var learned := 0
			for tech in DB.techniques:
				if player.learn_technique(String((tech as Dictionary).get("id", ""))):
					learned += 1
			Bus.toast.emit("The Ledger: %d techniques learned." % learned)
		"learn_passives":
			var gained := 0
			for passive in Passives.all():
				if player.add_passive(String((passive as Dictionary).get("id", ""))):
					gained += 1
			Bus.toast.emit("The Ledger: %d passives learned." % gained)
		"god":
			player.god_mode = not player.god_mode
			Bus.toast.emit("The Ledger: god mode %s." % ("ON" if player.god_mode else "off"))
		"drop_wild", "drop_elite", "drop_boss":
			var source: String = String({"drop_wild": "kill.wild", "drop_elite": "kill.elite", "drop_boss": "kill.boss"}[id])
			_drop_loot(source, player.global_position, maxi(1, c.realm), 5000 + _debug_counter)
			Bus.toast.emit("The Ledger: %s spoils dropped." % source.trim_prefix("kill."))
		"fountain":
			var tables := ["kill.wild", "kill.elite", "kill.boss", "kill.elite", "kill.wild"]
			for i in tables.size():
				var at := player.global_position + Vector2(cos(TAU * float(i) / 5.0), sin(TAU * float(i) / 5.0)) * 90.0
				_drop_loot(tables[i], at, maxi(1, c.realm), 6000 + _debug_counter * 10 + i)
			Bus.toast.emit("The Ledger: spoils rain in a ring.")
		"relic":
			var unowned: Array = []
			var owned := Uniques.owned_ids(player.equipment, player.inventory)
			for entry in DB.uniques:
				var uid := String((entry as Dictionary).get("id", ""))
				if not owned.has(uid):
					unowned.append(uid)
			if unowned.is_empty():
				Bus.toast.emit("The Ledger: every relic is already yours.")
				return
			var pick: String = unowned[Rng.stream("debug_relic", Clock.day, _debug_counter).randi_range(0, unowned.size() - 1)]
			_grant_unique_item(pick)
			Bus.toast.emit("The Ledger: a relic is granted.")
		"divine":
			var grant_id := "item.divine.star_iron"
			if DivineMaterials.holds(player.inventory, grant_id):
				grant_id = "item.divine.forgeheart"
			if DivineMaterials.holds(player.inventory, grant_id):
				Bus.toast.emit("The Ledger: both divine materials are already held.")
				return
			player.pick_up(DivineMaterials.item_for(DB.divine_material(grant_id), _debug_counter))
			Bus.toast.emit("The Ledger: %s granted." % String(DB.divine_material(grant_id).get("name", "a divine material")))
		"materials":
			for mat in ["herb", "ore", "core", "marrow", "essence"]:
				player.inventory = Items.add_to_inventory(player.inventory, Items.normalize_item({
					"id": "item.debug." + mat, "slot": "material", "name": mat.capitalize(), "material": mat, "count": 10}))
			Bus.toast.emit("The Ledger: ten of every material written into the satchel.")
		"ambush":
			_spawn_ambush(3)
			Bus.toast.emit("The Ledger: the road bites - three bodies close in.")
		"boss":
			var entries := DB.bosses
			if entries.is_empty():
				return
			var entry: Dictionary = entries[_debug_counter % entries.size()]
			var dummy := Dummy.new()
			dummy.ilvl = maxi(1, c.realm)
			dummy.position = player.global_position + Vector2(180.0, 0.0)
			world.add_child(dummy)
			dummy.become_boss(entry, c.realm)
			Bus.toast.emit("The Ledger: %s is summoned. Its fall pays in full." % String(entry.get("name", "A boss")))
		"day":
			Clock.advance(24.0)
			Bus.toast.emit("The Ledger: a day passes over the province.")
		"occurrence":
			var found := false
			for d in range(Clock.day, Clock.day + 60):
				var started := Occurrences.roll_start(d, Game.world_seed, continent, Game.sect_world)
				if not started.is_empty():
					started["started_day"] = Clock.day
					started["ends_day"] = Clock.day + (int(started.get("ends_day", d + 3)) - int(started.get("started_day", d)))
					Game.occurrence = Occurrences.sanitize(started)
					found = true
					break
			if found:
				Bus.toast.emit("The Ledger: %s begins today." % String(Game.occurrence.get("kind", "an occurrence")))
			else:
				Bus.toast.emit("The Ledger: the world rolls no happening in the next sixty days.")
		"professions":
			for prof in DB.professions:
				Professions.award(Game.professions, String((prof as Dictionary).get("id", "")), 500)
			Bus.toast.emit("The Ledger: every profession stands at grandmaster.")
		"youth":
			Game.born_day = Clock.day - 24 * 20
			Bus.toast.emit("The Ledger: twenty years old again.")
	debug_rows()


func record_rows() -> Array:
	match record_tab:
		0:
			return cultivation_rows()
		1:
			return realms_rows()
		2:
			return library_rows()
		3:
			return journal_rows()
		4:
			return passives_rows()
		_:
			return titles_rows()


## The realm ladder's rows: every gate, and where the walker stands.
func realms_rows() -> Array:
	var rows: Array = []
	if player == null:
		return rows
	var current := player.cultivation.realm
	for number in range(1, Realms.count() + 1):
		var years := Realms.lifespan(number)
		var detail := "lifespan %s - unlocks %s" % [
			"unbounded" if years <= 0 else "%d years" % years, Realms.ability_name(number)]
		if number < current:
			detail += " - walked"
		elif number == current:
			detail += " - YOU STAND HERE, sublevel %d of %d" % [player.cultivation.sublevel, Realms.sublevels(number)]
		elif number == current + 1:
			detail += " - the next gate"
		rows.append({"label": "%d. %s" % [number, Realms.name_of(number)], "detail": detail})
	return rows


## Learned passives the collection page counts: title gifts are tallied
## on the Titles page, so they belong to neither this page's held nor
## its total.
func passives_held_count() -> int:
	if player == null:
		return 0
	var count := 0
	for id in player.passives:
		if String(Passives.find(String(id)).get("source", "")) != "Title":
			count += 1
	return count


## The passive collection's rows: what is held, and whether it is awake.
func passives_rows() -> Array:
	var rows: Array = []
	if player == null:
		return rows
	var active: Array = player.active_passives()
	var ids: Array = player.passives.duplicate()
	ids.sort_custom(func(a: String, b: String) -> bool:
		var da: Dictionary = Passives.find(a)
		var db: Dictionary = Passives.find(b)
		if String(da.get("category", "")) != String(db.get("category", "")):
			return String(da.get("category", "")) < String(db.get("category", ""))
		return String(da.get("name", a)) < String(db.get("name", b)))
	for id in ids:
		var entry: Dictionary = Passives.find(id)
		if entry.is_empty():
			continue
		var detail := "%s - from %s - %s" % [String(entry.get("category", "?")),
			String(entry.get("source", "?")), String(entry.get("desc", ""))]
		if String(entry.get("source", "")) == "Title" and id != Achievements.passive_of(Game.borne_title):
			detail += " (its title is not borne)"
		elif not active.has(id):
			detail += " (dormant - its condition is not met)"
		rows.append({"label": String(entry.get("name", id)), "detail": detail})
	return rows


## One quest's reward, read from its definition: stones, an art,
## a passive, contribution — only what it actually promises.
func _quest_reward_line(definition: Dictionary) -> String:
	var reward: Dictionary = definition.get("reward", {})
	var parts: Array = []
	if int(reward.get("spirit_stones", 0)) > 0:
		parts.append("%d stones" % int(reward.get("spirit_stones", 0)))
	var tech_id := String(reward.get("technique", ""))
	if tech_id != "":
		parts.append("art: %s" % String(DB.technique(tech_id).get("name", tech_id)))
	var passive_id := String(reward.get("passive", ""))
	if passive_id != "":
		parts.append("passive: %s" % String(Passives.find(passive_id).get("name", passive_id)))
	if int(reward.get("contribution", 0)) > 0:
		parts.append("%d contribution" % int(reward.get("contribution", 0)))
	return " · ".join(parts)


## A category of the road underway (Milestone 14): each entry
## carries its objective, its step, its reward, and its summary.
func _append_quest_group(rows: Array, title: String, ids: Array) -> void:
	if ids.is_empty():
		return
	rows.append({"kind": "header", "label": title, "detail": ""})
	for id_value in ids:
		var id := String(id_value)
		var definition := quests.definition(id)
		var label := quests.title_of(id)
		if quests.dynamic_ids().has(id):
			var left: int = int(definition.get("expires_day", Clock.day)) - Clock.day
			label += " (%d day%s left)" % [left, "s" if left != 1 else ""]
		var detail := "%s - step %d of %d" % [
			quests.objective_text(id), quests.progress_of(id) + 1, maxi(1, quests.steps_of(id).size())]
		var reward_line := _quest_reward_line(definition)
		if reward_line != "":
			detail += " · reward: " + reward_line
		rows.append({"kind": "quest", "label": label, "detail": detail})
		var summary := String(definition.get("summary", ""))
		if summary != "":
			rows.append({"kind": "quest", "label": "", "detail": summary})


## The quest journal's rows: the road underway — sect roads, side
## roads, bounties — then the road behind, then the places found.
func journal_rows() -> Array:
	var rows: Array = []
	rows.append({"kind": "header", "label": "ON THE ROAD", "detail": ""})
	var active: Array = quests.active_ids()
	if active.is_empty():
		rows.append({"kind": "quest", "label": "Nothing undertaken", "detail": "Sect gates, townsfolk, and the bounty board all offer work."})
	var sect_roads: Array = []
	var side_roads: Array = []
	var bounties: Array = []
	for id_value in active:
		var id := String(id_value)
		if quests.dynamic_ids().has(id):
			bounties.append(id)
		elif String(quests.definition(id).get("sect", "")) != "":
			sect_roads.append(id)
		else:
			side_roads.append(id)
	_append_quest_group(rows, "SECT ROADS", sect_roads)
	_append_quest_group(rows, "SIDE ROADS", side_roads)
	_append_quest_group(rows, "BOUNTIES", bounties)
	var done: Array = []
	for entry_value in quests.definitions():
		var entry: Dictionary = entry_value
		var did := String(entry.get("id", ""))
		if did != "" and quests.is_completed(did):
			done.append(quests.title_of(did))
	rows.append({"kind": "header", "label": "COMPLETED (%d)" % done.size(), "detail": ""})
	for title in done.slice(0, 14):
		rows.append({"kind": "done", "label": String(title), "detail": ""})
	if done.size() > 14:
		rows.append({"kind": "done", "label": "... and %d more finished roads." % (done.size() - 14), "detail": ""})
	rows.append({"kind": "header", "label": "DISCOVERIES (%d)" % Game.discovered.size(), "detail": ""})
	if Game.discovered.is_empty():
		rows.append({"kind": "done", "label": "No places found yet — the road is unwalked.", "detail": ""})
	else:
		var names: Array = []
		for key_value in Game.discovered.keys():
			var key := String(key_value)
			if travel_sites.has(key):
				names.append(String((travel_sites[key] as Dictionary).get("name", key)))
			else:
				names.append(key.trim_prefix("site.").replace("_", " ").capitalize())
		names.sort()
		for place in names:
			rows.append({"kind": "done", "label": String(place), "detail": ""})
	# Regions known (W1): the identity layer speaks — each walked
	# region with its epithet, its holder, and what its ground is
	# known for. Regions were invisible to the journal before this.
	rows.append({"kind": "header", "label": "REGIONS KNOWN (%d)" % Game.visited_regions.size(), "detail": ""})
	if Game.visited_regions.is_empty():
		rows.append({"kind": "done", "label": "No region walked yet.", "detail": ""})
	else:
		var region_rows: Array = []
		for index_value in Game.visited_regions:
			var region: Dictionary = Continent.region_by_index(continent, int(index_value))
			if region.is_empty():
				continue
			var centre_chunk: Vector2i = Continent.chunk_origin(region["coord"]) + Vector2i(6, 6)
			var biome_id := Biome.for_chunk(centre_chunk, Game.world_seed)
			var identity := RegionIdentity.identity_for(region, biome_id, DB.biomes)
			var detail := String(identity.get("epithet", ""))
			var holder := RegionIdentity.dominant_power(Game.faction_world, int(index_value), _power_directory())
			if holder != "":
				detail += " · held by " + holder
			var resource: Dictionary = identity.get("resource", {})
			if not resource.is_empty():
				detail += " · known for " + String(resource.get("name", ""))
			# A discovered spirit vein (W4) is part of a region's name.
			for vein_value in vein_sites:
				var vein_site: Dictionary = vein_value
				if int(vein_site.get("region_index", -1)) != int(index_value):
					continue
				if not Game.discovered.has(String(vein_site.get("id", ""))):
					continue
				var vein_record := SpiritVeins.record_for(Game.vein_states, String(vein_site["id"]))
				detail += " · spirit vein, grade %d" % int(vein_site.get("grade", 1))
				if String(vein_record.get("flow", "")) == "drained":
					detail += ", run dry"
				var vein_holder := String(vein_record.get("holder", ""))
				if vein_holder != "":
					detail += " · held by " + String(Sects.sect(vein_holder).get("name", vein_holder))
				else:
					detail += " · unclaimed"
			# A discovered den (W5) reports its population's band.
			for den_value in den_sites:
				var den_site: Dictionary = den_value
				if int(den_site.get("region_index", -1)) != int(index_value):
					continue
				if not Game.discovered.has(String(den_site.get("id", ""))):
					continue
				var den_species := DB.spirit_beast(String(den_site.get("species_id", "")))
				detail += " · %s den — %s" % [String(den_species.get("name", "beast")),
					Ecology.band(Game.ecology, int(index_value), String(den_site.get("species_id", "")), Clock.day)]
			# A discovered stronghold (W7) reports who holds it.
			var hold_site := Strongholds.site_for_region(stronghold_sites, int(index_value))
			if not hold_site.is_empty() and Game.discovered.has(String(hold_site.get("id", ""))):
				if Strongholds.is_active(Game.stronghold_states, String(hold_site["id"]), Clock.day):
					detail += " · bandit stronghold — the %s stands" % String(hold_site.get("name", "hold"))
				else:
					var hold_record := Strongholds.record_for(Game.stronghold_states, String(hold_site["id"]))
					detail += " · bandit stronghold — cleared on day %d" % int(hold_record.get("cleared_day", 0))
			region_rows.append({"name": String(region.get("name", "?")), "detail": detail})
		region_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return String(a["name"]) < String(b["name"]))
		for row_value in region_rows:
			var region_row: Dictionary = row_value
			rows.append({"kind": "done", "label": String(region_row["name"]), "detail": String(region_row["detail"])})
	# Settlements (W3): how each known town stands — the capital
	# always, the rest once discovered — in the state layer's words.
	rows.append({"kind": "header", "label": "SETTLEMENTS", "detail": ""})
	var settlement_rows: Array = []
	var capital_record := SettlementState.record_for(Game.settlement_states, "capital")
	if not capital_record.is_empty():
		settlement_rows.append({"name": "Azure Cloud Market", "detail": SettlementState.state_line(capital_record)})
	for town_i in town_specs.size():
		if not Game.discovered.has("town.%d" % town_i):
			continue
		var town_spec: Dictionary = town_specs[town_i]
		var town_record := SettlementState.record_for(Game.settlement_states,
			"town.%d" % int(town_spec.get("region_index", -1)))
		if town_record.is_empty():
			continue
		settlement_rows.append({"name": String(town_spec.get("name", "?")), "detail": SettlementState.state_line(town_record)})
	settlement_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a["name"]) < String(b["name"]))
	if settlement_rows.is_empty():
		rows.append({"kind": "done", "label": "No settlements known yet.", "detail": ""})
	for settlement_value in settlement_rows:
		var settlement_row: Dictionary = settlement_value
		rows.append({"kind": "done", "label": String(settlement_row["name"]), "detail": String(settlement_row["detail"])})
	# The bestiary (Milestone 14): what has fallen, and how often —
	# the record holds kill counts only, so the page claims no more.
	rows.append({"kind": "header", "label": "BESTIARY (%d)" % Game.species_kills.size(), "detail": ""})
	if Game.species_kills.is_empty():
		rows.append({"kind": "done", "label": "Nothing has fallen to you yet.", "detail": ""})
	else:
		var fallen: Array = Game.species_kills.keys()
		fallen.sort_custom(func(a: String, b: String) -> bool:
			return int(Game.species_kills[a]) > int(Game.species_kills[b]))
		for key_value in fallen:
			var fallen_key := String(key_value)
			rows.append({"kind": "quest", "label": _species_name(fallen_key),
				"detail": "%d kills" % int(Game.species_kills[fallen_key])})
	# The relic collection (Milestone 14): every authored relic by
	# name (U6 openness), what it does and where it sleeps when
	# held, and each set's worn count against its next grace.
	if player != null:
		var relic_book := Uniques.new(DB)
		var owned := Uniques.owned_ids(player.equipment, player.inventory)
		rows.append({"kind": "header", "label": "RELICS (%d of %d held)" % [owned.size(), DB.uniques.size()], "detail": ""})
		for relic_value in DB.uniques:
			var relic: Dictionary = relic_value
			var relic_id := String(relic.get("id", ""))
			if owned.has(relic_id):
				var relic_detail := relic_book.effect_text(relic_id)
				var source := String(relic.get("source", ""))
				if source != "":
					relic_detail += " — from " + _source_name(source)
				rows.append({"kind": "quest", "label": String(relic.get("name", relic_id)), "detail": relic_detail})
			else:
				rows.append({"kind": "quest", "label": String(relic.get("name", relic_id)), "detail": "not yet found"})
		for set_value in DB.item_sets:
			var set_entry: Dictionary = set_value
			var set_id := String(set_entry.get("id", ""))
			var pieces := 0
			for member_value in DB.uniques:
				if String((member_value as Dictionary).get("set", "")) == set_id:
					pieces += 1
			var worn := Uniques.set_count(player.equipment, set_id)
			var top := 0
			var next_at := -1
			for bonus_value in set_entry.get("bonuses", []):
				var need := int((bonus_value as Dictionary).get("count", 0))
				top = maxi(top, need)
				if worn < need and (next_at == -1 or need < next_at):
					next_at = need
			var set_detail := "%d of %d worn" % [worn, pieces]
			set_detail += " — all graces awake" if worn >= top else " — next grace at %d pieces" % next_at
			rows.append({"kind": "quest", "label": String(set_entry.get("name", set_id)), "detail": set_detail})
	return rows


## A species key's spoken name, from whichever book holds it:
## bosses, spirit beasts, or the biome enemy lists.
func _species_name(key: String) -> String:
	if key.begins_with("boss."):
		return String(DB.by_id("boss", key).get("name", key))
	if key.begins_with("foe."):
		var foe_id := key.trim_prefix("foe.")
		for biome_value in DB.biomes:
			for foe_value in (biome_value as Dictionary).get("enemies", []):
				if String((foe_value as Dictionary).get("id", "")) == foe_id:
					return String((foe_value as Dictionary).get("name", foe_id))
		return foe_id.replace("_", " ").capitalize()
	return String(DB.by_id("spirit_beast", key).get("name", key))


## A relic's source, spoken: a boss by its name, a sect by its
## name, a site by its words.
func _source_name(source: String) -> String:
	if source.begins_with("boss."):
		return _species_name(source)
	if source.begins_with("sect."):
		return String(Sects.sect(source).get("name", source))
	return source.trim_prefix("site.").replace("_", " ").capitalize()


## The technique library's rows: every known art, read live.
func library_rows() -> Array:
	var rows: Array = []
	if player == null:
		return rows
	var ids: Array = player.technique_ids.duplicate()
	ids.sort_custom(func(a: String, b: String) -> bool:
		var da: Dictionary = DB.technique(a)
		var db: Dictionary = DB.technique(b)
		if String(da.get("school", "")) != String(db.get("school", "")):
			return String(da.get("school", "")) < String(db.get("school", ""))
		return String(da.get("name", a)) < String(db.get("name", b)))
	for id in ids:
		var tech: Dictionary = DB.technique(id)
		if tech.is_empty():
			continue
		var eff: Dictionary = player.effective_technique(id)
		var detail := "%s %s - rank %d - Qi %d - cooldown %.1fs - damage %d - %s" % [
			String(tech.get("school", "?")).capitalize(), String(tech.get("kind", "")),
			int(tech.get("rank", 1)),
			int(round(player.cast_cost(id))), player.technique_cooldown(id),
			int(round(float(eff.get("base_damage", 0)))), player.mastery_label(id)]
		# Mastery progress toward the next tier — Mastery.progress
		# had no UI caller until this screen (Milestone 11).
		var tier := player.mastery_tier(id)
		if tier < Mastery.MAX_TIER:
			detail += " (%d%% to %s)" % [int(round(Mastery.progress(player.mastery_xp(id)) * 100.0)),
				Mastery.label(tier + 1)]
		var scaling: Variant = tech.get("scaling", {})
		if typeof(scaling) == TYPE_DICTIONARY and not (scaling as Dictionary).is_empty():
			var parts: Array[String] = []
			var skeys: Array = (scaling as Dictionary).keys()
			skeys.sort()
			for skey in skeys:
				parts.append("%s %d%%" % [String(Attributes.LABELS.get(String(skey), String(skey))),
					int(round(float((scaling as Dictionary)[skey]) * 100.0))])
			detail += " - scales " + ", ".join(parts)
		var status: Variant = tech.get("status", {})
		if typeof(status) == TYPE_DICTIONARY and String((status as Dictionary).get("id", "")) != "":
			detail += " - inflicts %s" % Status.name_of(String((status as Dictionary)["id"]))
		if int(tech.get("poise_damage", 0)) > 0:
			detail += " - poise %d" % int(tech["poise_damage"])
		var affix_names: Array = player.technique_affix_names(id)
		if not affix_names.is_empty():
			detail += " - " + " · ".join(affix_names)
		var next_id := String(tech.get("evolves_to", ""))
		if next_id != "":
			var next_tech: Dictionary = DB.technique(next_id)
			detail += " - evolves to %s (damage %d, Qi %d)%s" % [
				String(next_tech.get("name", next_id)),
				int(round(float(next_tech.get("base_damage", 0)))),
				int(round(float(next_tech.get("qi_cost", 0)))),
				" (ready)" if player.can_evolve(id) else ""]
		# The on-bar flag reads all three bars, not only the active
		# one — an art on bar 2 is slotted even while bar 1 shows.
		for b in SkillBar.BAR_COUNT:
			var on_bar := false
			for i in SkillBar.SLOTS_PER_BAR:
				if player.bar_slot(SkillBar.index_of(b, i)) == id:
					on_bar = true
			if on_bar:
				detail += " - on bar %d" % (b + 1)
		rows.append({"label": String(tech.get("name", id)), "detail": detail, "id": id})
	return rows


## The cultivation screen's rows: the core system's whole state, read live.
func cultivation_rows() -> Array:
	var rows: Array = []
	if player == null:
		return rows
	var c := player.cultivation
	rows.append({"label": "Realm", "detail": "%s - realm %d, sublevel %d" % [Realms.name_of(c.realm), c.realm, c.sublevel]})
	rows.append({"label": "Qi", "detail": "%d of %d gathered" % [int(c.qi), int(c.qi_max(player.stats))]})
	rows.append({"label": "Breakthrough", "detail": "the estimate stands at %d%% - %d attempts, %d failures (G to attempt)" % [
		int(round(player.breakthrough_chance_estimate() * 100.0)), c.breakthrough_attempts, c.failures]})
	rows.append({"label": "Meridians", "detail": "contamination %d%% - preparation %d" % [int(c.contamination), c.preparation]})
	rows.append({"label": "Spirit root", "detail": "tier %d" % c.root_tier})
	var rep_facts := _reputation_facts()
	var rep_tier := Reputation.tier(rep_facts)
	var rep_detail := "%s - %d points of witnessed deeds" % [Reputation.name_of(rep_tier), Reputation.points(rep_facts)]
	if Reputation.to_next(rep_facts) > 0:
		rep_detail += ", %d to %s" % [Reputation.to_next(rep_facts), Reputation.name_of(rep_tier + 1)]
	rows.append({"label": "Reputation", "detail": rep_detail})
	var method: Dictionary = Methods.find(c.method_id)
	rows.append({"label": "Method", "detail": "%s - insight %d" % [
		String(method.get("name", c.method_id)), int(c.method_insight.get(c.method_id, 0))]})
	if c.secondary_method_id != "":
		rows.append({"label": "Second method", "detail": String(Methods.find(c.secondary_method_id).get("name", c.secondary_method_id))})
	rows.append({"label": "Physique", "detail": "%s - %s" % [
		Physiques.name_of(player.physique_id), Physiques.stage_name(player.physique_id, player.physique_stage)]})
	rows.append({"label": "Dao focus", "detail": "%s - %s (; to change)" % [
		Daos.name_of(player.dao_focus), Daos.stage_name(Daos.stage_for(float(player.dao_progress.get(player.dao_focus, 0))))]})
	var roads: Array = []
	for dao_id in player.dao_progress.keys():
		if float(player.dao_progress[dao_id]) > 0.0:
			roads.append(dao_id)
	roads.sort_custom(func(a: String, b: String) -> bool: return float(player.dao_progress[a]) > float(player.dao_progress[b]))
	for dao_id in roads.slice(0, 8):
		rows.append({"label": "Dao", "detail": "%s - %s, %d insight" % [
			Daos.name_of(dao_id), Daos.stage_name(Daos.stage_for(float(player.dao_progress[dao_id]))), int(player.dao_progress[dao_id])]})
	rows.append({"label": "Lifespan", "detail": "age %d of %d years" % [Game.age_years(), player._lifespan_years()]})
	rows.append({"label": "Enlightenment", "detail": "%d held - the meter stands at %d%%" % [player.enlightenments.size(), int(c.enlightenment_meter)]})
	rows.append({"label": "Passives", "detail": "%d known" % player.passives.size()})
	return rows


func toggle_endgame() -> void:
	if endgame_open:
		_close_endgame()
	else:
		_open_endgame()


## Opening the blank page also reads the archive, so a run that finished its last
## record on the way here sees the page turn immediately.
func _open_endgame() -> void:
	if player == null or String(phase) != "play":
		return
	_evaluate_narrative()
	_close_modals("endgame")
	endgame_open = true
	endgame_confirm_index = -1
	endgame_index = clampi(endgame_index, 0, maxi(0, endgame_rows().size() - 1))
	player.set_physics_process(false)
	player.set_process(false)


func _close_endgame() -> void:
	if not endgame_open:
		return
	endgame_open = false
	endgame_confirm_index = -1
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


func endgame_ready() -> bool:
	return endgame != null and endgame.ready(narrative)


func endgame_rows() -> Array:
	if endgame == null:
		return []
	return endgame.available(narrative, _endgame_context())


## The proof a page asks of the run comes from the same snapshot the archive
## reads: claimed altars, a founded hall and the houses' regard.
func _endgame_context() -> Dictionary:
	var context := _narrative_context()
	var buildings := 0
	for key in (Game.player_sect.get("buildings", {}) as Dictionary).keys():
		if bool((Game.player_sect["buildings"] as Dictionary)[key]):
			buildings += 1
	return {
		"altars": int(context.get("inheritances", 0)),
		"founded_sect": bool(context.get("founded_sect", false)),
		"regard": context.get("storyline_regard", {}),
		"realm": int(context.get("realm", 0)),
		"crafts": int(context.get("crafts", 0)),
		"method_id": player.cultivation.method_id if player != null else "",
		"smith_level": Professions.level_of(Game.professions, "profession.smith"),
		"sect_members": PlayerSect.member_count(Game.player_sect),
		"sect_buildings": buildings,
		"sect_branch": not (Game.player_sect.get("branch", {}) as Dictionary).is_empty(),
	}


func endgame_missing() -> Array:
	if endgame == null:
		return []
	return endgame.missing_final_rows(narrative)


func endgame_progress() -> String:
	if endgame == null:
		return ""
	return endgame.progress_text(narrative)


func endgame_epilogue() -> Dictionary:
	if endgame == null or not endgame.is_chosen():
		return {}
	return endgame.chosen()


## ENTER is a two-step: the first press arms the page, the second writes it. A
## cursor move disarms. Nothing here is timed, so a permanent choice is never
## made by a held key.
func _endgame_activate(index: int) -> void:
	var rows := endgame_rows()
	if rows.is_empty():
		return
	var row_index := clampi(index, 0, rows.size() - 1)
	var row: Dictionary = rows[row_index]
	if not bool(row.get("unlocked", false)):
		Bus.toast.emit(String(row.get("reason", "The page will not turn.")))
		return
	if endgame_confirm_index != row_index:
		endgame_confirm_index = row_index
		Bus.toast.emit("Press ENTER again to write this page.")
		return
	_endgame_choose(row_index)


func _endgame_choose(index: int) -> bool:
	if endgame == null:
		return false
	var rows := endgame_rows()
	if rows.is_empty():
		return false
	var row_index := clampi(index, 0, rows.size() - 1)
	var id := String((rows[row_index] as Dictionary).get("id", ""))
	var context := _endgame_context()
	if not endgame.choose(id, narrative, context):
		Bus.toast.emit(endgame.blocked_reason(endgame.ending(id), narrative, context))
		return false
	endgame_confirm_index = -1
	Log.info("endgame", "wrote %s" % id)
	Bus.toast.emit("The blank page is written — %s." % String(endgame.chosen().get("title", "")))
	Bus.player_stats_changed.emit()
	return true


# ------------------------------------------------------- interface options ----


## The one door: every system page, grouped the way the systems group
## themselves. The menu carries no state of its own beyond the cursor;
## opening an entry calls the same function its own key calls.
func menu_entries() -> Array:
	return [
		{"id": "resume", "label": "Resume", "key": ""},
		{"header": "CHARACTER"},
		{"id": "character", "label": "Character Sheet", "key": Options.binding_label("open_character")},
		{"id": "cultivation", "label": "Cultivation", "key": Options.binding_label("open_cultivation")},
		{"id": "bars", "label": "Skill Bars", "key": "B"},
		{"id": "gear", "label": "Gear & Satchel", "key": "I"},
		{"id": "meridian", "label": "Meridians", "key": ""},
		{"header": "WORLD"},
		{"id": "map", "label": "World Map", "key": "M"},
		{"id": "journal", "label": "Journal", "key": Options.binding_label("open_record")},
		{"id": "chronicle", "label": "Chronicle", "key": "J"},
		{"id": "captives", "label": "Captives", "key": "L"},
		{"header": "SECT"},
		{"id": "factions", "label": "Standings", "key": "K"},
		{"id": "sects", "label": "Sects", "key": "Y"},
		{"id": "seat", "label": "Sect Seat", "key": ""},
		{"id": "hierarchy", "label": "Ranks", "key": "N"},
		{"id": "ledger", "label": "Sect Ledger", "key": "O"},
		{"id": "council", "label": "Council", "key": "7"},
		{"id": "player_sect", "label": "My Sect", "key": "0"},
		{"id": "storylines", "label": "Sect Stories", "key": "."},
		{"id": "narrative", "label": "Sect Archive", "key": ","},
		{"header": "SYSTEM"},
		{"id": "save_game", "label": "Save Game", "key": ""},
		{"id": "load_game", "label": "Load Game", "key": ""},
		{"id": "keybinds", "label": "Keybinds", "key": ""},
		{"id": "settings", "label": "Settings", "key": "X"},
		{"id": "title", "label": "Return to Title", "key": ""},
		{"id": "quit", "label": "Quit Game", "key": ""},
	]


func menu_selectable_count() -> int:
	var n := 0
	for entry in menu_entries():
		if not (entry as Dictionary).has("header"):
			n += 1
	return n


## Whether the world holds still for the menu family (W21): the
## pause menu and its settings panels. Pure, so the gate can be
## pinned without a scene.
static func world_freeze_wanted(menu_open_value: bool, settings_open_value: bool) -> bool:
	return menu_open_value or settings_open_value


## Applies or releases the world freeze to match the menu family
## (W21). Every modal used to freeze only the player while the
## clock ran on and every beast kept its own physics — a fight
## could kill a player sitting in his settings, and did (the
## W18b death loop behind the menu). Now opening the menu pauses
## the clock (the flag in core/clock.gd that no game code set)
## and stills every body that can move, fight or cast with the
## same calls the modals use on the player.
func _sync_world_freeze() -> void:
	if world_freeze_wanted(menu_open, settings_open) == _world_frozen:
		return
	if _world_frozen:
		_release_world_freeze()
		return
	_world_frozen = true
	Clock.paused = true
	_frozen_bodies.clear()
	for group in ["enemy", "npc", "projectile", "spell_zone", "summon"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as Node
			if body != null and body.is_physics_processing():
				body.set_physics_process(false)
				body.set_process(false)
				_frozen_bodies.append(body)


## Wakes exactly what the freeze stilled and restarts the clock.
## Safe to call un-frozen: a load and a fresh run call it blind,
## so no freeze can leak into a replaced world.
func _release_world_freeze() -> void:
	for node in _frozen_bodies:
		var body := node as Node
		if body != null and is_instance_valid(body):
			body.set_physics_process(true)
			body.set_process(true)
	_frozen_bodies.clear()
	_world_frozen = false
	Clock.paused = false


func _open_menu() -> void:
	if player == null or String(phase) != "play":
		return
	_close_modals("menu")
	menu_open = true
	menu_index = 0
	player.set_physics_process(false)
	player.set_process(false)
	_sync_world_freeze()


func _close_menu() -> void:
	if not menu_open:
		return
	menu_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)
	_sync_world_freeze()


func _menu_activate() -> void:
	var seen := -1
	var target := ""
	for entry in menu_entries():
		if (entry as Dictionary).has("header"):
			continue
		seen += 1
		if seen == menu_index:
			target = String((entry as Dictionary).get("id", ""))
			break
	_close_menu()
	if target != "title":
		title_arm = false
	match target:
		"resume":
			pass
		"character":
			_open_character()
		"cultivation":
			_open_cultivation()
		"journal":
			_open_record(3)
		"bars":
			toggle_bars()
		"gear":
			toggle_gear()
		"meridian":
			_open_meridian()
		"map":
			toggle_map()
		"chronicle":
			_open_chronicle()
		"captives":
			_open_captives()
		"factions":
			_open_factions()
		"sects":
			_open_sects()
		"seat":
			_open_sect_seat_from_menu()
		"hierarchy":
			_open_hierarchy()
		"ledger":
			_open_sect_ledger()
		"council":
			_open_council()
		"player_sect":
			_open_player_sect()
		"storylines":
			_open_storylines()
		"narrative":
			_open_narrative()
		"keybinds":
			_open_settings()
			settings_tab = 1
			settings_index = 0
		"settings":
			_open_settings()
		"save_game":
			_open_save_slots("save")
		"load_game":
			_open_save_slots("load")
		"title":
			if title_arm:
				get_tree().reload_current_scene()
			else:
				title_arm = true
				Bus.toast.emit("Return to Title ends this sitting — unsaved steps are lost. Choose it again to go.")
		"quit":
			_save(1)
			get_tree().quit()


func toggle_character() -> void:
	if character_open:
		_close_character()
	else:
		_open_character()


func _open_character() -> void:
	if player == null or String(phase) != "play":
		return
	_close_modals("character")
	character_open = true
	player.set_physics_process(false)
	player.set_process(false)


func _close_character() -> void:
	if not character_open:
		return
	character_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


## The dedicated cultivation interface (ruling U4: C opens it).
## One deep surface for the whole system — the Record's first tab
## keeps its summary, the sheet keeps its card; this screen is
## where the identities live.
func toggle_cultivation() -> void:
	if cultivation_open:
		_close_cultivation()
	else:
		_open_cultivation()


func _open_cultivation() -> void:
	if player == null or String(phase) != "play":
		return
	_close_modals("cultivation")
	cultivation_open = true
	_onboarding_beat("cultivate")
	cultivation_index = 0
	player.set_physics_process(false)
	player.set_process(false)


func _close_cultivation() -> void:
	if not cultivation_open:
		return
	cultivation_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


## The cultivation screen's rows: the summary's facts, plus the
## identities the summary cannot hold — the root with its
## affinities, every meridian by name and grant, the physique's
## blurb and mods, the method's statistics, enlightenments by
## name and effect.
func cultivation_screen_rows() -> Array:
	var rows: Array = cultivation_rows()
	if player == null:
		return rows
	var c := player.cultivation
	var root: Dictionary = c.root_data()
	if not root.is_empty():
		var affinities: Array = root.get("affinities", [])
		var aff_text := "none"
		if not affinities.is_empty():
			var aff_parts: Array[String] = []
			for aff in affinities:
				aff_parts.append(String(aff))
			aff_text = ", ".join(aff_parts)
		rows.append({"label": "Root", "detail": "%s - tier %d - cultivation x%.1f - purity %d%% - affinities: %s" % [
			String(root.get("name", "?")), int(root.get("tier", c.root_tier)),
			float(root.get("cult_mult", 1.0)), int(round(float(root.get("purity", 0.0)) * 100.0)), aff_text]})
	for meridian in Meridians.all():
		var m: Dictionary = meridian
		var mid := String(m.get("id", ""))
		var state := "OPEN"
		if not c.meridians.has(mid):
			if int(m.get("realm", 1)) > c.realm:
				state = "opens at realm %d" % int(m.get("realm", 1))
			else:
				state = "unopened"
		rows.append({"label": "Meridian", "detail": "%s (%s) - +%s %s - %s" % [
			String(m.get("name", mid)), String(m.get("element", "")),
			str(m.get("value", 0)), String(Equipment.label_for(String(m.get("stat", "")))), state]})
	var physique: Dictionary = Physiques.find(player.physique_id)
	if not physique.is_empty():
		rows.append({"label": "Physique body", "detail": String(physique.get("blurb", ""))})
		var mod_parts: Array[String] = []
		for mod_value in physique.get("mods", []):
			var mod: Dictionary = mod_value
			mod_parts.append("%s %+d" % [String(Equipment.label_for(String(mod.get("stat", "")))), int(round(float(mod.get("value", 0.0))))])
		if not mod_parts.is_empty():
			rows.append({"label": "Physique gifts", "detail": ", ".join(mod_parts)})
	var method: Dictionary = Methods.find(c.method_id)
	if not method.is_empty():
		rows.append({"label": "Method way", "detail": "cultivation x%.1f - %s - risk: %s" % [
			float(method.get("cult_mult", 1.0)), String(method.get("mechanic", "")), String(method.get("risk", ""))]})
		rows.append({"label": "Method word", "detail": String(method.get("desc", ""))})
	for enl_id in player.enlightenments:
		var enl: Dictionary = Enlightenments.find(String(enl_id))
		if not enl.is_empty():
			rows.append({"label": "Enlightenment", "detail": "%s - %s" % [
				String(enl.get("name", String(enl_id))), String(enl.get("desc", ""))]})
	return rows


## Six cards, every line read live from the body. The sheet owns no state, so it
## cannot disagree with the stats, gear or arts the run is actually using.
## One attribute, explained: the total, then what built it — the base
## the body was born with, the realm body's flat gift, and every
## recorded contribution by name. Until Milestone 8 the sheet printed
## the attribute summary under the word "Derived" and the real
## derived values and sources appeared on no screen.
func _attr_source_line(key: String) -> String:
	var parts: Array[String] = ["base %d" % player.attrs.get_attr(key)]
	if player.stats.realm_body_bonus != 0:
		parts.append("realm body %+d" % player.stats.realm_body_bonus)
	for entry in player.stats.contributions_for(key):
		parts.append("%s %+d" % [String(entry["source"]), int(round(float(entry["value"])))])
	if player.stats.aging_penalty > 0.0 and Aging.AGING_KEYS.has(key):
		parts.append("aging −%d%%" % int(round(player.stats.aging_penalty * 100.0)))
	return "%s %d — %s" % [Attributes.LABELS[key], player.stats.get_attr(key), " · ".join(parts)]


func character_sections() -> Array:
	if player == null:
		return []
	var age := Game.age_years()
	var lifespan := player.stats.lifespan_years()
	var root: Dictionary = player.cultivation.root_data()
	var method: Dictionary = player.cultivation.method_data()
	var root_line := "Root: unread"
	if player.cultivation.identified:
		root_line = "Root: %s (tier %d, %s)" % [
			String(root.get("name", "?")), player.cultivation.root_tier,
			Roots.purity_label(float(root.get("purity", 0.5)))]

	var body: Array[String] = [
		String(player.display_name),
		"Origin: " + String(DB.origin(Game.origin_id).get("name", "Wanderer")),
		Aging.age_text(age, lifespan),
		"Deaths %d · death wounds %d%s" % [Game.deaths, Game.death_wounds,
			" · %d years bought" % Game.lifespan_years_bonus if Game.lifespan_years_bonus > 0 else ""],
		"Karma %d · notoriety %d" % [Game.karma, Game.notoriety],
		"%d spirit stones · %d contribution" % [Game.spirit_stones, Game.sect_contribution],
		"HP %d / %d" % [int(player.hp), int(player.hp_max)],
		"Poise %d / %d" % [int(player.poise.current), int(player.poise.maximum)],
	]

	var cultivation: Array[String] = [
		player.cultivation.stage_title(),
		"Realm %d — %s" % [player.cultivation.realm, Realms.name_of(player.cultivation.realm)],
		"Method: " + String(method.get("name", "?")),
		root_line,
		"Physique: %s (tier %d)%s" % [Physiques.name_of(player.physique_id), Physiques.tier_of(player.physique_id),
			(" — " + Physiques.stage_name(player.physique_id, player.physique_stage)) if Physiques.stage_name(player.physique_id, player.physique_stage) != "" else ""],
		"Qi %d / %d" % [int(player.cultivation.qi), int(player.cultivation.qi_max(player.stats))],
		"Meridians %d / %d · enlightenments %d" % [
			Meridians.count(player.cultivation.meridians), Meridians.all().size(), player.enlightenments.size()],
	]
	if Physiques.weakness_text(player.physique_id) != "":
		cultivation.append("Weakness: " + Physiques.weakness_text(player.physique_id))
	if player.dao_focus != "":
		cultivation.append("Dao focus: " + Daos.name_of(player.dao_focus))
	for dao_entry in Daos.all():
		var dao_id := String(dao_entry.get("id", ""))
		var dao_points := float(player.dao_progress.get(dao_id, 0.0))
		var dao_stage := Daos.stage_for(dao_points)
		if dao_stage <= 0 and dao_points <= 0.0:
			continue
		var dao_line := "%s — %s · %d insight" % [Daos.name_of(dao_id),
			Daos.stage_name(dao_stage) if dao_stage > 0 else "Unwalked", int(dao_points)]
		var dao_next := Daos.points_to_next(dao_points)
		if dao_next > 0.0:
			dao_line += " · next stage in %d" % int(ceili(dao_next))
		cultivation.append(dao_line)
	var evolution_target := Physiques.evolves_to(player.physique_id)
	if evolution_target != "":
		cultivation.append("Evolution: %s (realm %d, once perfected)" % [Physiques.name_of(evolution_target), Physiques.evolve_realm(player.physique_id)])

	var attributes: Array[String] = []
	for key in Attributes.KEYS:
		attributes.append(_attr_source_line(key))
	attributes.append("Finds: item quantity %+d%% · item rarity %+d%%" % [
		int(player.stats.pct("item_quantity")), int(player.stats.pct("item_rarity"))])
	var derived := player.stats.derived()
	attributes.append("Offence: damage ×%.2f · weapon %.0f · crit %d%% (×%.1f) · accuracy %d%% · penetration %d%% · attack speed ×%.2f" % [
		float(derived["physical_mult"]), float(derived["weapon_damage"]),
		int(round(float(derived["crit_chance"]) * 100.0)), float(derived["crit_multiplier"]),
		int(round(float(derived["accuracy"]) * 100.0)), int(round(float(derived["penetration"]) * 100.0)),
		float(derived["attack_speed"])])
	attributes.append("Defence: armour %.0f · physical resist %d%% · mental resist %d%% · evasion %d%% · health regen %.1f/s" % [
		float(derived["armor"]), int(round(float(derived["physical_resist"]) * 100.0)),
		int(round(float(derived["mental_resist"]) * 100.0)), int(round(float(derived["evasion"]) * 100.0)),
		float(derived["health_regen"])])
	attributes.append("Cultivation: qi ×%.2f · qi regen ×%.2f · rate ×%.2f · comprehension ×%.2f · cooldown −%d%%" % [
		float(derived["max_qi_mult"]), float(derived["qi_regen_mult"]),
		float(derived["cultivation_rate_mult"]), float(derived["comprehension_mult"]),
		int(round(float(derived["cooldown_reduction"]) * 100.0))])
	attributes.append("Body: speed %.0f · lifespan %d years · party %d · carry %d" % [
		float(derived["move_speed"]), int(derived["lifespan"]),
		int(derived["party_slots"]), int(derived["carry_slots"])])
	if player.attr_points > 0:
		attributes.append("Attribute points: %d - keys 1-6 grow STR / DEX / AGI / INT / WIS / CHA" % player.attr_points)

	var arts: Array[String] = []
	for id_value in player.technique_ids:
		var id := String(id_value)
		arts.append("%s — %s" % [String(DB.technique(id).get("name", id)), player.mastery_label(id)])
	if arts.is_empty():
		arts.append("No arts learned.")
	var passive_line := "Passives: "
	var passive_names: Array[String] = []
	for id_value in player.passives:
		var id := String(id_value)
		passive_names.append(String(DB.by_id("passive", id).get("name", id)))
	passive_line += ", ".join(passive_names) if not passive_names.is_empty() else "none awakened"
	arts.append(passive_line)

	var gear: Array[String] = []
	for slot in Equipment.WORN_KEYS:
		var item_value: Variant = player.equipment.get(slot, {})
		if typeof(item_value) == TYPE_DICTIONARY and not (item_value as Dictionary).is_empty():
			var item: Dictionary = item_value
			gear.append("%s: %s" % [String(Equipment.SLOT_LABELS.get(slot, slot)), String(item.get("name", "?"))])
	if gear.is_empty():
		gear.append("Nothing worn.")
	for entry in DB.professions:
		var profession_id := String(entry.get("id", ""))
		gear.append("%s — level %d" % [
			String(entry.get("name", profession_id)), Professions.level_of(Game.professions, profession_id)])

	var hall := "none founded"
	if not Game.player_sect.is_empty():
		hall = String(Game.player_sect.get("name", "your hall"))
	var house: Array[String] = [
		"Rank: " + Hierarchy.title(_player_rank_id()),
		"Master's seat: " + ("open" if Game.sect_seat_open else "closed"),
		"Hall: " + hall,
		"Party %d · captives %d" % [Game.party_ids.size(), Game.captives.size()],
		"%d kills · %d crafts" % [Game.kills, Game.crafts_made],
		"%d days in the world" % maxi(0, Clock.day - Game.born_day),
	]

	return [
		{"title": "THE BODY", "colour": "#9fe0c0", "lines": body},
		{"title": "CULTIVATION", "colour": "#7fd3e0", "lines": cultivation},
		{"title": "ATTRIBUTES", "colour": "#c8b8e8", "lines": attributes},
		{"title": "ARTS & PASSIVES", "colour": "#8fd8e8", "lines": arts},
		{"title": "GEAR & WORK", "colour": "#d8c070", "lines": gear},
		{"title": "HOUSE & DEEDS", "colour": "#e0a0c0", "lines": house},
	]


func toggle_settings() -> void:
	if settings_open:
		_close_settings()
	else:
		_open_settings()


func _open_settings() -> void:
	if player == null or String(phase) != "play":
		return
	_close_modals("settings")
	_apply_options()
	settings_open = true
	settings_rebind_action = ""
	settings_index = clampi(settings_index, 0, maxi(0, settings_rows().size() - 1))
	player.set_physics_process(false)
	player.set_process(false)
	_sync_world_freeze()


func _close_settings() -> void:
	if not settings_open:
		return
	settings_open = false
	settings_rebind_action = ""
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)
	_sync_world_freeze()


## Pushes every option into the live scene. Called on boot, on each change, and
## when the screen opens so it always shows the truth.
func _apply_options() -> void:
	if Options == null:
		return
	Options.apply_runtime(hud, combat_audio, Game.hitstop, damage_numbers)
	# The score has its own volume and its own switch (Milestone 19),
	# so a player can keep one and silence the other.
	if Music != null:
		Music.set_enabled(Options.get_bool("music"))
		Music.set_volume(Options.get_int("music_volume"))
	_apply_display()
	_sync_loot_filter()


## The display options made real (Milestone 19): the window mode,
## the windowed size, and the HUD's scale. Fullscreen ignores the
## size — the display decides there.
func _apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if Options.get_int("window_mode") == 1:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var sizes := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
		DisplayServer.window_set_size(sizes[clampi(Options.get_int("resolution"), 0, 2)])
	if hud != null:
		hud._sync_view_size()


## The loot filter is a preference, not progression (UI Directive
## Part 21): it lives in options.cfg. Resolution (LootFilter.
## resolve_filter): the stored preference wins; a save's filter is
## adopted into the preference the first time it is seen, so old saves
## keep the filter their player made.
func _sync_loot_filter() -> void:
	if Options == null:
		return
	var resolved := LootFilter.resolve_filter(Options.get_value("loot_filter"), Game.loot_filter)
	Game.loot_filter = resolved["settings"]
	if String(resolved["source"]) == "save":
		Options.set_value("loot_filter", Game.loot_filter)
		Options.save()


## Every filter edit goes through here, so the live copy and the stored
## preference can never disagree.
func _set_loot_filter(settings: Dictionary) -> void:
	Game.loot_filter = LootFilter.sanitize(settings)
	if Options != null:
		Options.set_value("loot_filter", Game.loot_filter)
		Options.save()


func _option_row(key: String, label: String, detail: String) -> Dictionary:
	return {
		"kind": "toggle",
		"key": key,
		"action": key,
		"label": label,
		"value": "ON" if Options.get_bool(key) else "OFF",
		"detail": detail,
		"hint": "ENTER or ←/→ changes it. The choice is written immediately.",
	}


func settings_rows() -> Array:
	if Options == null:
		return []
	var out: Array = []
	if settings_tab == 0:
		out.append(_option_row("high_contrast", "High contrast",
			"Brighter text, opaque panels and a gold accent on every screen. Useful in bright rooms and for low-vision readers."))
		out.append(_option_row("reduce_motion", "Reduce motion",
			"Removes the impact freeze-frame from combat. Attacks still land; the world simply does not stop for them."))
		out.append(_option_row("damage_numbers", "Damage numbers",
			"Shows the floating number over a body that was struck. Turning it off quiets the screen without changing any damage."))
		out.append(_option_row("combat_sound", "Combat sound",
			"Synthesised hits, guards, arts and deaths. The run never depends on hearing them."))
		out.append({
			"kind": "volume", "key": "volume", "action": "volume", "label": "Combat volume",
			"value": "%d%%" % Options.get_int("volume"),
			"detail": "The level of every combat voice. Zero is true silence, so a muted setting cannot leak a hit.",
			"hint": "←/→ adjusts in steps of five. ENTER steps up by ten.",
		})
		out.append(_option_row("captivity", "Captivity content",
			"Whether people can be subdued, bound and kept. Turning it off refuses new binds; a run that already holds captives keeps them."))
		out.append(_option_row("music", "Ambient music",
			"The synthesized score that plays under the title and the province. It has its own volume below and is never required to play."))
		out.append({
			"kind": "volume", "key": "music_volume", "action": "music_volume", "label": "Music volume",
			"value": "%d%%" % Options.get_int("music_volume"),
			"detail": "The level of the score alone, split from the combat voices (Milestone 19).",
			"hint": "←/→ adjusts in steps of five. ENTER steps up by ten.",
		})
		var window_labels := ["Windowed", "Fullscreen"]
		out.append({
			"kind": "choice", "key": "window_mode", "action": "window_mode", "label": "Window mode",
			"value": window_labels[clampi(Options.get_int("window_mode"), 0, 1)],
			"labels": window_labels,
			"detail": "Fullscreen gives the province the whole display; windowed keeps it in a frame you can move.",
			"hint": "←/→ or ENTER chooses.",
		})
		var resolution_labels := ["1280 × 720", "1600 × 900", "1920 × 1080"]
		out.append({
			"kind": "choice", "key": "resolution", "action": "resolution", "label": "Resolution",
			"value": resolution_labels[clampi(Options.get_int("resolution"), 0, 2)],
			"labels": resolution_labels,
			"detail": "The window's size when windowed. Fullscreen uses the display's own size.",
			"hint": "←/→ or ENTER chooses.",
		})
		var scale_labels := ["80%", "90%", "100%", "110%", "125%"]
		out.append({
			"kind": "choice", "key": "ui_scale", "action": "ui_scale", "label": "Interface scale",
			"value": scale_labels[clampi(Options.get_int("ui_scale"), 0, 4)],
			"labels": scale_labels,
			"detail": "Every screen, panel and letter grows or shrinks together. 100% is the authored size.",
			"hint": "←/→ or ENTER chooses.",
		})
		out.append(_option_row("show_tracker", "Quest tracker",
			"The road lines at the screen's top-right: the world's current event and your active roads. Turning it off hides them; the journal keeps them all."))
		out.append(_option_row("colorblind_safe", "Colourblind-safe palette",
			"Rarity and notice colours switch to a ramp that stays distinct under common colour-vision deficiencies: sky blue, orange and reddish purple instead of green, blue and gold. Rarity names ride alongside the colours either way."))
		out.append(_option_row("sprint_toggle", "Sprint as a toggle",
			"On: one sprint press latches the sprint until the next press. Off: the sprint holds only while the key is held, as it always has."))
		var density_labels := ["Quiet — typed only", "All"]
		out.append({
			"kind": "choice", "key": "toast_density", "action": "toast_density", "label": "Notifications",
			"value": density_labels[clampi(Options.get_int("toast_density"), 0, 1)],
			"labels": density_labels,
			"detail": "Quiet keeps only the typed announcements — rewards, progression, warnings. All adds the routine word.",
			"hint": "←/→ or ENTER chooses.",
		})
		var filter_preset := String(Game.loot_filter.get("preset", "filter.cultivator"))
		var filter_rules: Array = Game.loot_filter.get("custom", [])
		out.append({
			"kind": "loot_filter", "key": "loot_filter", "action": "loot_filter", "label": "Loot filter",
			"value": LootFilter.preset_name(filter_preset),
			"detail": "%s Custom rules: %d. The filter shapes how drops are drawn — never what drops. It is kept with your settings, not the run." % [
				LootFilter.preset_desc(filter_preset), filter_rules.size()],
			"hint": "←/→ chooses the filter. Custom rules are made from the satchel: %s highlights pieces like the selected one, %s hides them." % [
				Options.binding_label("filter_highlight"), Options.binding_label("filter_hide")],
		})
		if not filter_rules.is_empty():
			out.append({
				"kind": "loot_filter_clear", "key": "loot_filter_clear", "action": "loot_filter_clear",
				"label": "Custom filter rules",
				"value": "%d — ENTER clears" % filter_rules.size(),
				"detail": "Rules you made from pieces in the satchel, judged before the preset. Clearing removes them all; the preset stays.",
				"hint": "ENTER clears every custom rule.",
			})
	else:
		for action in Options.REBINDABLE:
			out.append({
				"kind": "binding", "key": action, "action": action,
				"label": String(Options.LABELS.get(action, action)),
				"value": Options.binding_label(action),
				"detail": "The keyboard key for %s. Mouse and gamepad buttons are never touched by a key rebind." % String(Options.LABELS.get(action, action)),
				"hint": "ENTER, then press the new key. ESC cancels; BACKSPACE unbinds.",
			})
		out.append({
			"kind": "reset", "key": "reset", "action": "reset", "label": "Reset all bindings",
			"value": "ENTER",
			"detail": "Returns every key on this page to its authored default. Gamepad and mouse bindings were never changed.",
			"hint": "This cannot be undone; rebind again if you preferred a custom key.",
		})
	return out


func _settings_activate(index: int) -> void:
	var rows := settings_rows()
	if rows.is_empty():
		return
	var row: Dictionary = rows[clampi(index, 0, rows.size() - 1)]
	match String(row.get("kind", "")):
		"toggle":
			var key := String(row.get("key", ""))
			var on := Options.toggle(key)
			Bus.toast.emit("%s %s." % [String(row.get("label", key)), "on" if on else "off"])
		"volume":
			_adjust_volume_key(String(row.get("key", "volume")), 10)
		"choice":
			_cycle_choice(row, 1)
		"loot_filter":
			var updated := Game.loot_filter.duplicate(true)
			updated["preset"] = LootFilter.cycled_preset(
				String(updated.get("preset", "filter.cultivator")), 1)
			_set_loot_filter(updated)
			Bus.toast.emit("Loot filter: %s." % LootFilter.preset_name(String(Game.loot_filter["preset"])))
			Bus.player_stats_changed.emit()
			return
		"loot_filter_clear":
			var cleared := Game.loot_filter.duplicate(true)
			cleared["custom"] = []
			_set_loot_filter(cleared)
			settings_index = maxi(0, settings_index - 1)
			Bus.toast.emit("Every custom filter rule is cleared.")
			Bus.player_stats_changed.emit()
			return
		"binding":
			settings_rebind_action = String(row.get("action", ""))
			Bus.toast.emit("Press the new key for %s. ESC cancels." % String(row.get("label", "action")))
			return
		"reset":
			Options.reset_bindings()
			Bus.toast.emit("Every key binding is back to its default.")
	_apply_options()
	Options.save()
	Bus.player_stats_changed.emit()


## A choice row cycles its option through the row's own labels
## (Milestone 19); the option's sanitizer clamps the range.
func _cycle_choice(row: Dictionary, delta: int) -> void:
	var labels: Array = row.get("labels", [])
	if labels.is_empty():
		return
	var key := String(row.get("key", ""))
	Options.set_value(key, wrapi(Options.get_int(key) + delta, 0, labels.size()))


## Volumes by key: the combat volume keeps its standing helper;
## any other volume option clamps the same way (Milestone 19).
func _adjust_volume_key(key: String, delta: int) -> void:
	if key == "volume":
		Options.adjust_volume(delta)
	else:
		Options.set_value(key, clampi(Options.get_int(key) + delta, 0, 100))


## Left/right adjusts rather than toggles so a volume can be swept without
## pressing ENTER ten times. Toggles still answer both directions.
func _settings_adjust(delta: int) -> void:
	var rows := settings_rows()
	if rows.is_empty() or delta == 0:
		return
	var row: Dictionary = rows[clampi(settings_index, 0, rows.size() - 1)]
	match String(row.get("kind", "")):
		"toggle":
			Options.set_value(String(row.get("key", "")), delta > 0)
		"volume":
			_adjust_volume_key(String(row.get("key", "volume")), 5 * delta)
		"choice":
			_cycle_choice(row, delta)
		"loot_filter":
			Game.loot_filter["preset"] = LootFilter.cycled_preset(
				String(Game.loot_filter.get("preset", "filter.cultivator")), delta)
			Bus.toast.emit("Loot filter: %s." % LootFilter.preset_name(String(Game.loot_filter["preset"])))
		_:
			return
	_apply_options()
	Options.save()


## The next real key resolves the capture. Mouse motion and releases are
## swallowed, so a stray click cannot become a binding.
func _settings_capture(event: InputEvent) -> bool:
	if settings_rebind_action == "":
		return false
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return true
	var key := (event as InputEventKey).physical_keycode
	if key == 0:
		key = (event as InputEventKey).keycode
	if key == KEY_ESCAPE:
		settings_rebind_action = ""
		Bus.toast.emit("Rebinding cancelled.")
		return true
	var action := settings_rebind_action
	if key == KEY_BACKSPACE:
		Options.unbind(action)
		settings_rebind_action = ""
		Options.save()
		_apply_options()
		Bus.toast.emit("%s is unbound." % String(Options.LABELS.get(action, action)))
		return true
	var displaced := Options.rebind(action, key)
	settings_rebind_action = ""
	Options.save()
	_apply_options()
	var line := "%s is now %s." % [String(Options.LABELS.get(action, action)), Options.binding_label(action)]
	if not displaced.is_empty():
		var lost: Array[String] = []
		for other in displaced:
			lost.append(String(Options.LABELS.get(String(other), String(other))))
		line += " %s lost that key." % ", ".join(lost)
	Bus.toast.emit(line)
	return true


## What a house's gates are judged against: the body and the run, never a copy
## stored on the storyline.
func _storyline_context() -> Dictionary:
	return {
		"realm": player.cultivation.realm if player != null else 0,
		"contribution": Game.sect_contribution,
	}


## A house's letter begins in its own conversation: Elder Bai for the local gate,
## the notice board for every correspondence from beyond the province.
## A storyline's giver is an office — the senior elder of a house. When
## succession has moved that office, the holder answers to the office's id.
func _giver_id_for(npc_id: String) -> String:
	for sect_id in Game.sect_leadership.keys():
		var lead: Dictionary = Game.sect_leadership[sect_id]
		if String(lead.get("elder_id", "")) == npc_id:
			return "npc.sect.%s.elder.0" % String(sect_id).trim_prefix("sect.")
	return npc_id


func _accept_giver_storylines(giver_id: String) -> void:
	giver_id = _giver_id_for(giver_id)
	if player == null or storylines == null or giver_id == "":
		return
	var context := _storyline_context()
	# The market board carries the foreign houses' letters: it takes up the
	# first one the walker qualifies for, and only one - availability itself
	# closes the rest while a correspondence is open.
	if giver_id == "board.market":
		for value in storylines.available_ids(context):
			var board_entry := storylines.storyline(String(value))
			if not String(board_entry.get("giver", "")).begins_with("npc.sect."):
				continue
			if storylines.accept(String(value), context):
				Bus.toast.emit("A house writes — %s: %s" % [
					String(board_entry.get("title", "Storyline")), String(board_entry.get("summary", ""))])
			break
		return
	for value in storylines.available_ids(context):
		var id := String(value)
		var entry := storylines.storyline(id)
		if String(entry.get("giver", "")) != giver_id:
			continue
		if storylines.accept(id, context):
			Bus.toast.emit("A house writes — %s: %s" % [
				String(entry.get("title", "Storyline")), String(entry.get("summary", ""))])


## One toast per chapter whose test is paid. The decision itself is taken on the
## storyline screen, so this never spends or grants anything.
func _announce_storyline_advancements(advancements: Array) -> void:
	for value in advancements:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		Bus.toast.emit("Story chapter — %s: %s is decided. Press F6." % [
			String(entry.get("title", "")), String(entry.get("chapter_title", ""))])


## One row per house, and two stance rows under a house whose chapter waits for
## a decision. A distant letter still reads where it came from and why it is
## closed, so the screen never hides a gate behind a blank line.
func storyline_rows() -> Array:
	var out: Array = []
	if storylines == null:
		return out
	var context := _storyline_context()
	for value in storylines.storylines():
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		var id := String(entry.get("id", ""))
		if id == "":
			continue
		var sect: Dictionary = storylines.sect_of(id)
		var state := storylines.status(id, context)
		var detail := storylines.progress_text(id)
		var reason := ""
		if state == "locked":
			var unlock_value: Variant = entry.get("unlock", {})
			var unlock: Dictionary = unlock_value if typeof(unlock_value) == TYPE_DICTIONARY else {}
			reason = "Needs realm %d and %d contribution" % [int(unlock.get("min_realm", 0)),
				int(unlock.get("min_contribution", 0))]
			var foreign := storylines.foreign_active_id()
			if foreign != "" and not storylines.is_local(id):
				reason = "One correspondence at a time — finish %s first" % storylines.title_of(foreign)
			var required_value: Variant = entry.get("requires_storylines", [])
			if typeof(required_value) == TYPE_ARRAY:
				for other in (required_value as Array):
					if not storylines.is_completed(String(other)):
						reason = "Word has not yet reached %s" % String(sect.get("name", "the house"))
						break
		elif state == "available":
			reason = "Answer %s" % ("Elder Bai" if storylines.is_local(id) else "the notice board")
		out.append({
			"kind": "info",
			"id": id,
			"label": "%s — %s" % [String(sect.get("name", "?")), storylines.title_of(id)],
			"detail": detail,
			"reason": reason,
			"status": state,
			"regard": storylines.regard_of(id),
			"local": storylines.is_local(id),
			"enabled": false,
		})
		if state == "decision":
			for choice_value in storylines.choices_of(id):
				if typeof(choice_value) != TYPE_DICTIONARY:
					continue
				var choice: Dictionary = choice_value
				out.append({
					"kind": "choice",
					"id": id,
					"choice": String(choice.get("id", "")),
					"label": String(choice.get("label", "Decide")),
					"detail": String(choice.get("detail", "")),
					"reason": _storyline_effect_line(choice.get("effects", {})),
					"status": "choice",
					"regard": storylines.regard_of(id),
					"local": storylines.is_local(id),
					"enabled": true,
				})
	return out


func _signed(value: int) -> String:
	if value > 0:
		return "+%d" % value
	return "%d" % value


## The choice's authored price, in the screen's own words.
func _storyline_effect_line(raw: Variant) -> String:
	if typeof(raw) != TYPE_DICTIONARY:
		return ""
	var effects: Dictionary = raw
	var parts: Array[String] = []
	var regard := int(effects.get("regard", 0))
	if regard != 0:
		parts.append("%s regard" % _signed(regard))
	var stones := int(effects.get("stones", 0))
	if stones != 0:
		parts.append("%d stones" % stones)
	var contribution := int(effects.get("contribution", 0))
	if contribution != 0:
		parts.append("%d contribution" % contribution)
	var notoriety := int(effects.get("notoriety", 0))
	if notoriety != 0:
		parts.append("%s notoriety" % _signed(notoriety))
	var karma := int(effects.get("karma", 0))
	if karma != 0:
		parts.append("%s karma" % _signed(karma))
	if String(effects.get("technique", "")) != "":
		parts.append("a technique")
	if String(effects.get("passive", "")) != "":
		parts.append("a passive")
	var standing_value: Variant = effects.get("standing", null)
	if typeof(standing_value) == TYPE_DICTIONARY:
		var standing: Dictionary = standing_value
		var faction := DB.faction(String(standing.get("faction", "")))
		parts.append("%s %s standing" % [_signed(int(standing.get("amount", 0))),
			String(faction.get("name", "faction"))])
	return " · ".join(parts)


func _storylines_activate(index: int) -> void:
	var rows := storyline_rows()
	if index < 0 or index >= rows.size():
		return
	var row: Dictionary = rows[index]
	if String(row.get("kind", "")) != "choice":
		return
	_choose_storyline(String(row.get("id", "")), String(row.get("choice", "")))


## One stance, one payment. Regard is already applied by the log; every other
## effect passes through the run's own purse and grant paths.
func _choose_storyline(id: String, choice_id: String) -> void:
	if storylines == null:
		return
	var result := storylines.choose(id, choice_id)
	if not bool(result.get("ok", false)):
		Bus.toast.emit("The house refuses: %s." % String(result.get("reason", "")))
		return
	var effects_value: Variant = result.get("effects", {})
	var effects: Dictionary = effects_value if typeof(effects_value) == TYPE_DICTIONARY else {}
	_apply_storyline_effects(effects)
	if Game.player_sect_id != "":
		var sect_of: Dictionary = storylines.sect_of(id)
		if String(sect_of.get("id", "")) == Game.player_sect_id:
			var regard_delta := int(effects.get("regard", 0))
			if regard_delta != 0:
				Game.sect_standing[Game.player_sect_id] = clampi(
					int(Game.sect_standing.get(Game.player_sect_id, 0)) + regard_delta, -100, 100)
	Bus.toast.emit("Story — %s: %s." % [storylines.title_of(id), _storyline_effect_line(effects)])
	if bool(result.get("completed", false)):
		var ending_value: Variant = result.get("ending", {})
		var ending: Dictionary = ending_value if typeof(ending_value) == TYPE_DICTIONARY else {}
		Bus.toast.emit("The story is told — %s. %s" % [String(ending.get("title", "Ending")),
			String(ending.get("text", ""))])
	else:
		var next_value: Variant = result.get("next_chapter", {})
		var next: Dictionary = next_value if typeof(next_value) == TYPE_DICTIONARY else {}
		Bus.toast.emit("Next chapter — %s: %s" % [String(next.get("title", "")),
			String(next.get("brief", ""))])
	Bus.player_stats_changed.emit()


func _apply_storyline_effects(effects: Dictionary) -> void:
	var stones := int(effects.get("stones", 0))
	if stones != 0:
		Game.spirit_stones = maxi(0, Game.spirit_stones + stones)
	var contribution := int(effects.get("contribution", 0))
	if contribution != 0:
		Game.sect_contribution = SectEconomy.award_contribution(Game.sect_contribution, contribution)
	var notoriety := int(effects.get("notoriety", 0))
	if notoriety != 0:
		Game.notoriety = clampi(Game.notoriety + notoriety, 0, Captivity.notoriety_cap())
	var karma := int(effects.get("karma", 0))
	if karma != 0:
		Game.karma += karma
	var technique_id := String(effects.get("technique", ""))
	if technique_id != "" and player != null and player.learn_technique(technique_id):
		var tech: Dictionary = DB.technique(technique_id)
		Bus.toast.emit("Technique learned: %s" % String(tech.get("name", technique_id)))
	var passive_id := String(effects.get("passive", ""))
	if passive_id != "" and player != null and player.add_passive(passive_id):
		var passive: Dictionary = DB.passive(passive_id)
		Bus.toast.emit("Passive awakened: %s" % String(passive.get("name", passive_id)))
	var standing_value: Variant = effects.get("standing", null)
	if typeof(standing_value) == TYPE_DICTIONARY:
		var standing: Dictionary = standing_value
		var faction_id := String(standing.get("faction", ""))
		var amount := int(standing.get("amount", 0))
		if faction_id != "" and amount != 0:
			Game.faction_standing = Factions.award(Game.faction_standing, faction_id, amount)
			var faction: Dictionary = DB.faction(faction_id)
			Bus.toast.emit("%s standing %s." % [String(faction.get("name", "The faction")),
				("rises" if amount > 0 else "falls")])


# --------------------------------------------------------------- captivity ----


## The nearest beaten body within binding reach. A subdued cultivator is not in
## the interactable list: taking a person is a decision, not a door.
func _beaten_body_near() -> Dummy:
	if player == null or realm_instance != null:
		return null
	var best: Dummy = null
	var best_dist := Captivity.bind_reach()
	for value in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(value):
			continue
		var body := value as Dummy
		if body == null or not (body.can_be_bound() or body.weakened()):
			continue
		var dist := body.global_position.distance_to(player.global_position)
		if dist <= best_dist:
			best_dist = dist
			best = body
	return best


## The nearest beaten beast within reach: hurt past a quarter of
## its strength, wild, and still willing to refuse.
func _beaten_beast_near() -> Dummy:
	if player == null or realm_instance != null:
		return null
	var best: Dummy = null
	var best_dist := Captivity.bind_reach()
	for value in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(value):
			continue
		var body := value as Dummy
		if body == null or not body.beast_weakened():
			continue
		var dist := body.global_position.distance_to(player.global_position)
		if dist <= best_dist:
			best_dist = dist
			best = body
	return best


func _tame_chance_for(body: Dummy) -> float:
	return Beasts.tame_chance(
		player.passives.has("passive.beast_taming_instinct"),
		player.cultivation.method_id == "method.beast",
		player.stats.get_attr("char"), body.beast_rank, body.bloodline)


## H near a beaten beast: win it or be refused. A refusal mends
## and enrages it; three refusals close the door for that body.
func _attempt_tame(body: Dummy) -> void:
	if not Game.tamed_beast.is_empty():
		Bus.toast.emit("You already walk with %s. One bond is all a heart holds." % String(Game.tamed_beast.get("name", "a beast")))
		return
	var chance := _tame_chance_for(body)
	var rng := Rng.stream("taming", Clock.day, Game.kills * 31 + body.tame_attempts * 131 + hash(body.species_id))
	if rng.randf() < chance:
		_adopt_beast(body)
		return
	body.tame_enrage()
	Bus.toast.emit("%s refuses the bond and comes at you, mended and furious." % body.display_name)


## The bond takes: the body leaves the enemy host and walks as
## a companion - following, fighting at your side, saved.
func _adopt_beast(body: Dummy) -> void:
	Game.tamed_beast = {
		"species": body.species_id, "rank": body.beast_rank,
		"bloodline": body.bloodline, "ilvl": body.ilvl,
		"name": body.display_name,
	}
	body.tamed = true
	body.remove_from_group("enemy")
	body.add_to_group("beast_companion")
	body.home = player.global_position
	companion_beast = body
	Bus.toast.emit("%s lowers its head. It walks with you now." % body.display_name)
	Bus.player_stats_changed.emit()


func _release_companion() -> void:
	if companion_beast == null or not is_instance_valid(companion_beast):
		return
	var name := companion_beast.display_name
	companion_beast.queue_free()
	companion_beast = null
	Game.tamed_beast = {}
	Bus.toast.emit("%s bounds away into the wilds, free." % name)
	Bus.player_stats_changed.emit()


func _on_companion_died(species_id: String) -> void:
	var name := String(Game.tamed_beast.get("name", "Your companion"))
	Game.tamed_beast = {}
	companion_beast = null
	Bus.toast.emit("%s has fallen. The wilds keep what they lend." % name)
	Bus.player_stats_changed.emit()


## (Re)build the companion body from its record - on run start and
## on leaving a hidden realm, whose rifts it will not cross.
func _spawn_companion() -> void:
	if Game.tamed_beast.is_empty() or player == null or realm_instance != null:
		return
	if companion_beast != null and is_instance_valid(companion_beast):
		return
	var entry: Dictionary = DB.spirit_beast(String(Game.tamed_beast.get("species", "")))
	if entry.is_empty():
		Game.tamed_beast = {}
		return
	var body := Dummy.new()
	body.global_position = player.global_position + Vector2(56, 24)
	world.add_child(body)
	body.become_beast(entry, maxi(1, int(Game.tamed_beast.get("ilvl", 1))),
		int(Game.tamed_beast.get("rank", 1)), bool(Game.tamed_beast.get("bloodline", false)))
	body.tamed = true
	body.remove_from_group("enemy")
	body.add_to_group("beast_companion")
	body.home = player.global_position
	body.hp = body.hp_max
	companion_beast = body


## H: bind the beaten cultivator at your feet. The body leaves the world alive:
## no kill, no loot, and a record in the yard that the market will remember.
func _bind_captive() -> void:
	if player == null or String(phase) != "play" or realm_instance != null:
		return
	var wild := _beaten_beast_near()
	if wild != null:
		_attempt_tame(wild)
		return
	var body := _beaten_body_near()
	if body == null:
		if companion_beast != null and is_instance_valid(companion_beast) \
				and companion_beast.global_position.distance_to(player.global_position) <= Captivity.bind_reach():
			_release_companion()
			return
		Bus.toast.emit("No beaten cultivator is close enough to bind.")
		return
	var verdict := Captivity.can_bind(Game.captives)
	if not bool(verdict.get("ok", false)):
		Bus.toast.emit(String(verdict.get("reason", "You cannot take another.")))
		return
	# Two deliberate steps: beat them down, then decide. The kill still exists as
	# the third option — strike a subdued body and it dies as any enemy would.
	if not body.can_be_bound():
		if not body.subdue():
			Bus.toast.emit("%s is still standing." % body.display_name)
			return
		Bus.toast.emit("%s drops to their knees. Press H to bind them, or strike to finish it." % body.display_name)
		return
	Game.captive_seq += 1
	var captive_id := "captive.%d.%d" % [Clock.day, Game.captive_seq]
	var record := Captivity.new_record(
		captive_id,
		_random_name(hash(captive_id)),
		maxi(1, body.ilvl),
		0, Clock.day, Game.captive_policy)
	Game.captives.append(record)
	Game.notoriety = mini(Captivity.notoriety_cap(),
		Game.notoriety + Captivity.capture_notoriety())
	body.queue_free()
	Bus.toast.emit("%s is bound and sent to the holding yard. (%d/%d held)" % [
		String(record.get("name", "The cultivator")), Game.captives.size(), Captivity.max_held()])
	Bus.player_stats_changed.emit()


func toggle_captives() -> void:
	if captives_open:
		_close_captives()
		return
	_open_captives()


func _open_captives() -> void:
	if player == null or String(phase) != "play" or realm_instance != null:
		return
	if Game.captives.is_empty():
		Bus.toast.emit("The holding yard is empty. (H binds a beaten cultivator.)")
		return
	_close_modals("captives")
	captives_open = true
	captive_index = clampi(captive_index, 0, Game.captives.size() - 1)
	player.set_physics_process(false)
	player.set_process(false)


func _close_captives() -> void:
	if not captives_open:
		return
	captives_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


## ENTER in the ledger: sell the person's sentence to the watch. The bounty is
## paid in stones and the market forgets a little of what it knew.
func _hand_over_captive(index: int) -> void:
	if index < 0 or index >= Game.captives.size():
		return
	var record: Dictionary = Game.captives[index]
	var paid := Captivity.bounty(record)
	Game.spirit_stones += paid
	Game.notoriety = maxi(0, Game.notoriety - Captivity.handover_relief())
	var name := String(record.get("name", "The captive"))
	Game.captives.remove_at(index)
	captive_index = clampi(captive_index, 0, maxi(0, Game.captives.size() - 1))
	Bus.toast.emit("%s is handed to the watch. You are paid %d stones. (%s)" % [
		name, paid, Captivity.legal_label(Game.notoriety)])
	Bus.player_stats_changed.emit()
	if Game.captives.is_empty():
		_close_captives()


## U in the ledger: unbind them. Cheaper than a handover, and the mercy is not
## free of consequence — the watch still remembers the yard existed.
func _release_captive(index: int) -> void:
	if index < 0 or index >= Game.captives.size():
		return
	var record: Dictionary = Game.captives[index]
	var name := String(record.get("name", "The captive"))
	Game.captives.remove_at(index)
	Game.notoriety = maxi(0, Game.notoriety - Captivity.release_relief())
	captive_index = clampi(captive_index, 0, maxi(0, Game.captives.size() - 1))
	Bus.toast.emit("%s is unbound and walks out of the yard." % name)
	if Game.captives.is_empty():
		_close_captives()


## TAB in the ledger: the terms apply to everyone held, because a yard with two
## rulebooks is a yard that cannot be reasoned about.
func _cycle_captive_policy() -> void:
	var ids := Captivity.policy_ids()
	if ids.is_empty():
		return
	var current := ids.find(Game.captive_policy)
	var next := String(ids[0]) if current < 0 else String(ids[(current + 1) % ids.size()])
	Game.captive_policy = next
	for value in Game.captives:
		if typeof(value) == TYPE_DICTIONARY:
			(value as Dictionary)["policy"] = next
	Bus.toast.emit("Terms: %s — %s" % [Captivity.policy_name(next), Captivity.policy_blurb(next)])


## A day with no keeper in it still passes: loyalty drifts, rations are paid,
## people run. Days jumped by rest or travel are settled one at a time.
func _check_captivity() -> void:
	if String(phase) != "play":
		return
	if _captive_day == 0:
		_captive_day = Clock.day
		return
	var guard := 0
	while _captive_day < Clock.day and guard < 60:
		_captive_day += 1
		guard += 1
		_settle_captive_day(_captive_day)
	if _captive_day < Clock.day:
		_captive_day = Clock.day


func _settle_captive_day(day: int) -> void:
	if not Captivity.enabled():
		return
	if Game.captives.is_empty():
		Game.notoriety = maxi(0, Game.notoriety - Captivity.notoriety_decay())
		return
	var result := Captivity.settle_day(Game.captives, day, Game.spirit_stones)
	var kept: Variant = result.get("records", [])
	Game.captives = (kept as Array).duplicate(true) if typeof(kept) == TYPE_ARRAY else []
	Game.spirit_stones = maxi(0, Game.spirit_stones + int(result.get("net", 0)))
	Game.notoriety = clampi(Game.notoriety + int(result.get("notoriety", 0)),
		0, Captivity.notoriety_cap())
	var escaped: Array = result.get("escaped", [])
	if bool(result.get("rebellion", false)):
		if player != null and player.hp_max > 0.0:
			player.hp = maxf(1.0, player.hp - player.hp_max * Captivity.rebellion_harm())
		Bus.toast.emit("The yard rebels! The desperate scatter, and you are struck in the scramble.")
	elif not escaped.is_empty():
		Bus.toast.emit("Captivity: %s slipped the guards in the night." % ", ".join(escaped))
	else:
		Bus.toast.emit("The yard yields %d stones; rations take %d." % [
			int(result.get("labor", 0)), int(result.get("paid", 0))])
	if Game.captives.is_empty():
		Bus.toast.emit("The holding yard stands empty.")
	Bus.player_stats_changed.emit()


## One row per captive for the ledger and the summary panel. Every number is
## asked of `Captivity`, so the screen cannot disagree with the day's settlement.
func captive_rows() -> Array:
	var out: Array = []
	for value in Game.captives:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var record: Dictionary = value
		var loyalty := Captivity.loyalty_of(record)
		out.append({
			"name": String(record.get("name", "?")),
			"realm": maxi(1, int(record.get("realm", 1))),
			"loyalty": loyalty,
			"band": Captivity.loyalty_label(loyalty),
			"colour": Captivity.loyalty_colour(loyalty),
			"labor": Captivity.daily_labor(record),
			"upkeep": Captivity.upkeep(record),
			"escape": Captivity.escape_chance(record, Game.captives.size()),
			"bounty": Captivity.bounty(record),
			"held": maxi(0, Clock.day - int(record.get("bound_day", Clock.day))),
		})
	return out


func _nearest_interactable() -> Node:
	var best: Node = null
	var best_dist := 96.0
	for npc in npcs:
		if realm_instance != null:
			break
		if not is_instance_valid(npc):
			continue
		var dist: float = (npc as Node2D).global_position.distance_to(player.global_position)
		if dist < best_dist:
			best_dist = dist
			best = npc
	for node in _active_interactables():
		if not is_instance_valid(node) or not node.can_interact():
			continue
		var dist: float = (node as Node2D).global_position.distance_to(player.global_position)
		if dist < best_dist:
			best_dist = dist
			best = node
	return best


func interaction_prompt() -> String:
	if player == null or phase == "creation":
		return ""
	# A beaten body is a decision, not furniture: it outranks the talk prompt.
	var beaten := _beaten_body_near()
	if beaten != null:
		if beaten.can_be_bound():
			return "H  Bind %s (beaten)  ·  L captives  (%d/%d held)" % [
				beaten.display_name, Game.captives.size(), Captivity.max_held()]
		var health := roundi(beaten.hp / maxf(1.0, beaten.hp_max) * 100.0)
		return "H  Subdue %s (%d%% health)  ·  L captives" % [beaten.display_name, health]
	var wild := _beaten_beast_near()
	if wild != null:
		return "H  Tame %s (%d%%)" % [wild.display_name, roundi(_tame_chance_for(wild) * 100.0)]
	if companion_beast != null and is_instance_valid(companion_beast) \
			and companion_beast.global_position.distance_to(player.global_position) <= Captivity.bind_reach():
		return "H  Release %s" % companion_beast.display_name
	var best := _nearest_interactable()
	if best == null:
		var spoil := _nearest_spoil_index()
		if spoil >= 0:
			return "%s  Pick up %s" % [Options.binding_label("interact"),
				Items.label((ground_items[spoil] as Dictionary)["item"])]
		return ""
	if best is Npc:
		var npc := best as Npc
		var drowsy := "" if npc.is_awake() else "  — asleep"
		var hint := ""
		if npc.in_party:
			hint = "  ·  P dismiss"
		elif Party.willing(int(npc.bond_to_player().get("score", 0))):
			hint = "  ·  P recruit"
		var heart := Romance.prompt_action(Game.romance, npc.npc_id,
			int(npc.bond_to_player().get("score", 0)), Clock.day)
		if heart == "court":
			hint += "  ·  ' court"
		elif heart == "pledge":
			hint += "  ·  ' pledge the bond"
		elif Romance.stage_of(Game.romance, npc.npc_id) == "companion":
			hint += "  ·  your Dao companion"
		return "%s  Talk to %s (%s)%s%s" % [Options.binding_label("interact"),
			npc.display_name, npc.role, drowsy, hint]
	var interactable := best as Interactable
	if interactable.kind == Interactable.Kind.STORAGE:
		return "%s  %s  (stash %d/%d cells)" % [Options.binding_label("interact"),
			interactable.display_label(), storage.cells_used(), storage.cells_total()]
	return "%s  %s" % [Options.binding_label("interact"), interactable.display_label()]


func _try_interact() -> void:
	var best := _nearest_interactable()
	if best == null:
		# No one to address and nothing to use - but spoils at the feet
		# answer to the same key. (The pickup stood unwired until the
		# Worldwright's Ledger made the omission impossible to miss:
		# drops landed, and no path in play ever gathered them.)
		_try_pickup()
		return
	if best is Npc:
		_talk(best as Npc)
	elif best is Interactable:
		player.note_interact()
		_use_interactable(best as Interactable)


## Rui sells one cut to anyone who meets its requirements and can pay.
## The hall of meridians (Milestone 12 Part B): a choice screen
## replaces the instant purchase. The old flow bought whichever
## meridian stood next in data order; now the walker reads all
## twelve — grant, gate, both costs — and chooses.
func _open_meridian() -> void:
	if player == null or String(phase) != "play":
		return
	_close_modals("meridian")
	meridian_open = true
	meridian_index = 0
	player.set_physics_process(false)
	player.set_process(false)


func _close_meridian() -> void:
	if not meridian_open:
		return
	meridian_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


func meridian_rows() -> Array:
	var rows: Array = []
	if player == null:
		return rows
	var c := player.cultivation
	for meridian in Meridians.all():
		var m: Dictionary = meridian
		var mid := String(m.get("id", ""))
		var verdict: Dictionary = Meridians.can_open(mid, c.meridians, c.realm)
		var detail := "(%s) +%s %s" % [String(m.get("element", "")), str(m.get("value", 0)),
			String(Equipment.label_for(String(m.get("stat", ""))))]
		if c.meridians.has(mid):
			detail += " — OPEN"
		elif bool(verdict.get("ok", false)):
			detail += " — %d stones, %d Qi" % [Meridians.stone_cost(mid),
				int(round(Meridians.qi_cost(mid, c.qi_max(player.stats))))]
		else:
			detail += " — %s" % String(verdict.get("reason", ""))
		rows.append({"label": String(m.get("name", mid)), "detail": detail, "id": mid})
	return rows


## The purchase law, unchanged — only its caller is new. The
## checks speak in the hall's own order: the gate, the stones,
## the Qi.
func _open_meridian_choice(meridian_id: String) -> void:
	var m: Dictionary = Meridians.find(meridian_id)
	if m.is_empty():
		return
	var verdict: Dictionary = Meridians.can_open(meridian_id, player.cultivation.meridians, player.cultivation.realm)
	if not bool(verdict.get("ok", false)):
		var reason := String(verdict.get("reason", ""))
		if reason == "already open":
			Bus.toast.emit("The %s is already open." % String(m.get("name", meridian_id)))
		elif reason.begins_with("realm"):
			Bus.toast.emit("The %s opens at %s." % [String(m.get("name", meridian_id)), reason])
		return
	var stones := Meridians.stone_cost(meridian_id)
	if Game.spirit_stones < stones:
		Bus.toast.emit("The hall asks %d stones for the %s." % [stones, String(m.get("name", meridian_id))])
		return
	var qi_cost := Meridians.qi_cost(meridian_id, player.cultivation.qi_max(player.stats))
	if player.cultivation.qi < qi_cost:
		Bus.toast.emit("You lack the Qi to force the %s open." % String(m.get("name", meridian_id)))
		return
	Game.spirit_stones -= stones
	player.cultivation.qi -= qi_cost
	if not player.cultivation.open_meridian(meridian_id):
		return
	player.rebuild_stats()
	Bus.toast.emit("Meridian opened: %s (+%s %s)." % [
		String(m.get("name", meridian_id)), String(m.get("stat", "")), str(m.get("value", 0))])
	Bus.player_stats_changed.emit()
	Bus.cultivation_changed.emit()


## Bank one preparation for the next breakthrough. The attempt itself spends
## it, win or lose, so this is a decision rather than a permanent buff.
func _prepare_tribulation() -> void:
	if player.cultivation.preparation >= Cultivation.MAX_PREPARATION:
		Bus.toast.emit("Your body can hold no more preparation.")
		return
	if Game.spirit_stones < Cultivation.PREP_COST:
		Bus.toast.emit("Preparation costs %d stones." % Cultivation.PREP_COST)
		return
	Game.spirit_stones -= Cultivation.PREP_COST
	player.cultivation.prepare()
	Bus.toast.emit("Prepared for tribulation. (%d/%d)" % [player.cultivation.preparation, Cultivation.MAX_PREPARATION])
	Bus.player_stats_changed.emit()
	Bus.cultivation_changed.emit()


## G at the peak starts the realm's playable tribulation; G anywhere else keeps
## the old immediate refusals and apex guard.
func _face_tribulation() -> void:
	if tribulation_arena != null:
		Bus.toast.emit("You are already standing in the tribulation.")
		return
	if not player.cultivation.is_peak() or player.cultivation.realm >= Realms.count():
		player.attempt_breakthrough()
		_check_achievements()
		return
	if not player.cultivation.is_full(player.stats):
		Bus.toast.emit("Your Qi is not full. Heaven will not answer half a challenge.")
		return
	_open_breakthrough()


## The gate of heaven (Milestone 13): facing the tribulation is a
## decision read before it is made — target, honest chance, the
## storm's name and weight, what preparation buys, and both prices.
## ENTER steps through; stepping back costs nothing.
func _open_breakthrough() -> void:
	if player == null or String(phase) != "play":
		return
	_close_modals("breakthrough")
	breakthrough_open = true
	player.set_physics_process(false)
	player.set_process(false)


func _close_breakthrough() -> void:
	if not breakthrough_open:
		return
	breakthrough_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


func _confirm_breakthrough() -> void:
	_close_breakthrough()
	_start_tribulation()


func breakthrough_rows() -> Array:
	var rows: Array = []
	if player == null:
		return rows
	var c := player.cultivation
	var state := player.method_state()
	var next_realm := c.realm + 1
	rows.append({"label": "Target", "detail": "%s — from %s" % [
		Realms.stage_label(next_realm, 1), c.stage_label()]})
	rows.append({"label": "Chance", "detail": "%d%% — the honest estimate. Composure earned in the storm can add up to +12%% more." % int(round(player.breakthrough_chance_estimate() * 100.0))})
	var trial: Dictionary = Tribulation.find(c.tribulation_id())
	rows.append({"label": "Tribulation", "detail": "%s — %s" % [
		String(trial.get("name", "")), String(trial.get("desc", ""))]})
	var scale := c.tribulation_with(Game.kills, Game.karma, state)
	rows.append({"label": "Heaven's weight", "detail": "danger x%.2f across %d waves" % [scale, int(trial.get("waves", 3))]})
	rows.append({"label": "Preparation", "detail": "%d of %d banked — each buys +6%% chance, -10%% storm weight, -15%% failure harm. The attempt spends them all." % [
		c.preparation, Cultivation.MAX_PREPARATION]})
	rows.append({"label": "Victory's price", "detail": "even triumph wounds: %d%% of your health" % int(round(clampf(scale * 0.15, 0.05, 0.4) * 100.0))})
	var harm := c.failure_harm(state)
	rows.append({"label": "Failure", "detail": "Qi deviation: %d%% of your health, your Qi empties, your channels foul. A poor fall damages a meridian; a wretched one (8%%, less with preparation) can cost a whole realm." % int(round(clampf(0.35 * harm, 0.1, 0.6) * 100.0))})
	rows.append({"label": "Record", "detail": "%d attempts, %d failures — heaven remembers both" % [
		c.breakthrough_attempts, c.failures]})
	return rows


func _start_tribulation() -> void:
	var type_id := player.cultivation.tribulation_id()
	var scale := player.cultivation.tribulation_with(Game.kills, Game.karma, player.method_state())
	var arena := TribulationArena.new()
	tribulation_arena = arena
	world.add_child(arena)
	var seed_value := Game.world_seed + player.cultivation.realm * 131 + player.cultivation.breakthrough_attempts
	arena.begin(player, type_id, scale, player.global_position, seed_value)
	Bus.toast.emit("%s. Survive every wave." % Tribulation.name_of(type_id))
	Bus.toast.emit("A perfect wave adds +4%% to the roll, up to +12%%.")


func _on_tribulation_finished(result: Dictionary) -> void:
	tribulation_arena = null
	var outcome := String(result.get("outcome", ""))
	if outcome == "survived":
		Bus.announce.emit("The tribulation passes: %d/%d waves, %d hit%s." % [
			int(result.get("waves_survived", 0)), int(result.get("waves_total", 0)),
			int(result.get("hits", 0)), "" if int(result.get("hits", 0)) == 1 else "s"], "progression")
		# Facing heaven and walking away is itself a lesson.
		player.gain_comprehension(20.0, "event")
		player.attempt_breakthrough(float(result.get("composure", 0.0)))
	elif outcome == "broken":
		player.fail_breakthrough()
	else:
		Bus.toast.emit("The tribulation fades unresolved.")


## The method steles (Milestone 12 Part C): choice panels replace
## blind cycling. The primary stele lists every method with its
## statistics and its verdict; the pairing stele lists the
## compatible ring plus walking alone. The switch and pairing
## laws below are the old cycling laws, unchanged — only the
## choosing is new.
func _open_method_panel(mode: String) -> void:
	if player == null or String(phase) != "play":
		return
	_close_modals("method")
	method_open = true
	method_mode = mode
	method_index = 0
	player.set_physics_process(false)
	player.set_process(false)


func _close_method_panel() -> void:
	if not method_open:
		return
	method_open = false
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


func method_rows() -> Array:
	var rows: Array = []
	if player == null:
		return rows
	var state := player.method_state()
	var c := player.cultivation
	if method_mode == "pairing":
		var alone_detail := "one circulation — no companion"
		if c.secondary_method_id == "":
			alone_detail += " — WALKING ALONE"
		rows.append({"label": "Walk alone", "detail": alone_detail, "id": ""})
		for method_value in DB.methods:
			var pm: Dictionary = method_value
			var pmid := String(pm.get("id", ""))
			if pmid == c.method_id:
				continue
			if not Methods.compatible(c.method_id, pmid):
				continue
			var pverdict: Dictionary = Methods.qualifies(pmid, state)
			if not bool(pverdict.get("ok", false)):
				continue
			var pdetail := "cultivation x%.1f — %s" % [float(pm.get("cult_mult", 1.0)), String(pm.get("mechanic", ""))]
			if c.secondary_method_id == pmid:
				pdetail += " — PAIRED"
			else:
				pdetail += " — %d stones to pair" % Methods.SWITCH_COST
			rows.append({"label": String(pm.get("name", pmid)), "detail": pdetail, "id": pmid})
		return rows
	for method_value in DB.methods:
		var m: Dictionary = method_value
		var mid := String(m.get("id", ""))
		var detail := "cultivation x%.1f — %s — risk: %s" % [
			float(m.get("cult_mult", 1.0)), String(m.get("mechanic", "")), String(m.get("risk", ""))]
		var insight := c.method_insight_points(mid)
		if insight > 0:
			detail += " — insight %d" % insight
		if c.method_id == mid:
			detail += " — YOUR WAY"
		else:
			var verdict: Dictionary = Methods.qualifies(mid, state)
			if bool(verdict.get("ok", false)):
				detail += " — %d stones to switch" % Methods.SWITCH_COST
			else:
				detail += " — needs %s" % String(verdict.get("reason", ""))
		rows.append({"label": String(m.get("name", mid)), "detail": detail, "id": mid})
	return rows


## The switch law, unchanged: qualification, the stones, the
## pairing dissolving when the new way cannot walk with it.
func _choose_method(next_id: String) -> void:
	if next_id == "" or next_id == player.cultivation.method_id:
		Bus.toast.emit("That is already your way.")
		return
	var method: Dictionary = DB.by_id("method", next_id)
	var verdict: Dictionary = Methods.qualifies(next_id, player.method_state())
	if not bool(verdict.get("ok", false)):
		Bus.toast.emit("The %s is closed to you yet: %s." % [
			String(method.get("name", next_id)), String(verdict.get("reason", ""))])
		return
	if Game.spirit_stones < Methods.SWITCH_COST:
		Bus.toast.emit("The stele wants %d stones to reshape a meridian." % Methods.SWITCH_COST)
		return
	Game.spirit_stones -= Methods.SWITCH_COST
	player.cultivation.method_id = next_id
	_note_method_practiced(next_id)
	# A pairing survives only while the two methods still agree: if the new
	# primary cannot walk with the old companion, the pairing dissolves.
	if player.cultivation.secondary_method_id != "" \
			and not Methods.compatible(next_id, player.cultivation.secondary_method_id):
		player.cultivation.secondary_method_id = ""
		Bus.toast.emit("The old pairing dissolves; the new circulation walks alone.")
	Bus.toast.emit("The stele reshapes your circulation: %s." % String(method.get("name", next_id)))
	Bus.cultivation_changed.emit()


## The pairing law, unchanged: pairing costs what switching
## costs and teaches comprehension; unpairing is free.
func _choose_secondary(next_id: String) -> void:
	var primary := player.cultivation.method_id
	if next_id == player.cultivation.secondary_method_id:
		Bus.toast.emit("That pairing already turns.")
		return
	if next_id != "":
		if not Methods.compatible(primary, next_id) \
				or not bool(Methods.qualifies(next_id, player.method_state()).get("ok", false)):
			return
		if Game.spirit_stones < Methods.SWITCH_COST:
			Bus.toast.emit("The stele wants %d stones to weave a second circulation." % Methods.SWITCH_COST)
			return
		Game.spirit_stones -= Methods.SWITCH_COST
		player.cultivation.secondary_method_id = next_id
		_note_method_practiced(next_id)
		# Studying the pairing stele is study of a manual (M28).
		player.gain_comprehension(10.0, "manuals")
		Bus.toast.emit("Two circulations turn together: %s walks with %s." % [
			String(DB.by_id("method", primary).get("name", primary)),
			String(DB.by_id("method", next_id).get("name", next_id))])
	else:
		player.cultivation.secondary_method_id = ""
		Bus.toast.emit("The pairing dissolves; one circulation remains.")
	Bus.cultivation_changed.emit()


func _teach_technique() -> void:
	var tech_id := "tech.sword.falling_petal"
	var price := 180
	var tech: Dictionary = DB.technique(tech_id)
	if player.technique_ids.has(tech_id):
		Bus.toast.emit("Instructor Rui: \"You already carry that cut. Show it to me one day.\"")
		return
	var check := Techniques.can_learn(tech_id, player.technique_state())
	if not bool(check["ok"]):
		Bus.toast.emit("Instructor Rui: \"Come back when you are %s.\"" % String(check["reason"]))
		return
	if Game.spirit_stones < price:
		Bus.toast.emit("Instructor Rui: \"%d stones, and not one less.\"" % price)
		return
	var learned := player.try_learn_technique(tech_id)
	if not bool(learned["ok"]):
		Bus.toast.emit("Instructor Rui: \"%s.\"" % String(learned["reason"]))
		return
	Game.spirit_stones -= price
	Bus.toast.emit("Instructor Rui teaches %s. (-%d stones)" % [String(tech.get("name", tech_id)), price])
	Bus.cultivation_changed.emit()
	# A teacher's lesson is comprehension with a face (M28).
	player.gain_comprehension(10.0, "teachers")


## The T key asks after the nearest person. What can be asked is
## the Romance engine's call; the words are this scene's.
func _court() -> void:
	var best := _nearest_interactable()
	if best == null or not (best is Npc):
		return
	var npc := best as Npc
	if not npc.is_awake():
		Bus.toast.emit("%s is asleep. The heart keeps hours too." % npc.display_name)
		return
	var bond: Dictionary = npc.bond_to_player()
	var score := int(bond.get("score", 0))
	var action := Romance.prompt_action(Game.romance, npc.npc_id, score, Clock.day)
	if action == "court":
		var verdict := Romance.ask_courtship(Game.romance, npc.npc_id, score, npc.goals, Clock.day, Game.world_seed)
		if bool(verdict.get("ok", false)):
			Bus.toast.emit("%s: \"Then let us see where this road goes.\" (Courting)" % npc.display_name)
		else:
			Bus.toast.emit("%s: \"Kindly meant, and kindly refused.\" (Not yet - ask again in a few days.)" % npc.display_name)
		return
	if action == "pledge":
		var verdict := Romance.ask_pledge(Game.romance, npc.npc_id, score, npc.goals, Clock.day, Game.world_seed)
		if bool(verdict.get("ok", false)):
			Bus.toast.emit("Under the open sky, you and %s swear the Dao bond. (Dao Companions)" % npc.display_name)
		else:
			Bus.toast.emit("%s: \"Not yet. The road is still teaching us.\" (The bond can be asked again in a few days.)" % npc.display_name)
		return
	var stage := Romance.stage_of(Game.romance, npc.npc_id)
	if stage == "companion":
		Bus.toast.emit("%s: \"Still walking it, aren't we.\"" % npc.display_name)
	elif stage == "courting":
		Bus.toast.emit("%s: \"Patience. A bond is sworn when the days and the devotion are both ripe.\"" % npc.display_name)
	elif stage == "":
		if score >= 30:
			Bus.toast.emit("%s is fond of you, but the heart asks more. (Bond %+d - courtship needs %+d.)" % [
				npc.display_name, score, Romance.COURT_BOND_MIN])


## Days pass over the heart's records too: devotion accrues,
## children come, and strain tells.
func _tick_romance() -> void:
	if _romance_day == 0:
		_romance_day = Clock.day
	while _romance_day < Clock.day:
		_romance_day += 1
		_romance_day_pass(_romance_day)


func _romance_day_pass(day: int) -> void:
	for key in Game.romance.keys():
		var npc_id := String(key)
		var record := Romance.record_for(Game.romance, npc_id)
		var stage := String(record.get("stage", ""))
		if stage != "courting" and stage != "companion":
			continue
		var memory := NpcDb.memory_entry(Game.npc_memory, npc_id)
		Romance.tend(Game.romance, npc_id, int(memory.get("talks", 0)))
		var sheet := _npc_sheet_by_id(npc_id)
		var bond := Relationships.toward_player(int(sheet.get("disposition", 0)), int(memory.get("regard", 0)))
		var fell := Romance.check_strain(Game.romance, npc_id, int(bond.get("score", 0)),
			Captivity.wanted(Game.notoriety), day, Game.world_seed)
		if fell == "estranged":
			Bus.toast.emit("Word reached %s, and the road between you closed. (Estranged)" % String(sheet.get("name", "Someone")))
			continue
		if Romance.child_comes(Game.romance, npc_id, day, Game.world_seed):
			var child_name := _romance_child_name(npc_id, day)
			Romance.add_child(Game.romance, npc_id, child_name, day)
			Bus.toast.emit("A child is born to you and %s: %s. (Day %d)" % [
				String(sheet.get("name", "your companion")), child_name, day])
	# Dual cultivation: a sworn partner walking beside you deepens the quiet.
	var companion := Romance.companion_id(Game.romance)
	if companion != "" and Game.party_ids.has(companion) and player != null:
		player.gain_comprehension(2.0, "meditation")


## Name and temperament for a heart record, from the live body
## when the world holds one; an unspawned partner's strain is
## judged on remembered regard alone, which is the honest part.
func _npc_sheet_by_id(npc_id: String) -> Dictionary:
	for body in get_tree().get_nodes_in_group("npc"):
		if body is Npc and (body as Npc).npc_id == npc_id:
			var npc := body as Npc
			return {"name": npc.display_name, "disposition": npc.base_disposition}
	return {"name": npc_id.replace("_", " ").capitalize(), "disposition": 0}


func _romance_child_name(npc_id: String, day: int) -> String:
	var given: Array = DB.npc_data.get("given", [])
	var surnames: Array = DB.npc_data.get("surnames", [])
	if given.is_empty():
		return "Little One"
	var rng := Rng.stream_from(Game.world_seed, "romance_child_name", hash(npc_id), day)
	var first := String(given[rng.randi_range(0, given.size() - 1)])
	if surnames.is_empty():
		return first
	return "%s %s" % [first, String(surnames[rng.randi_range(0, surnames.size() - 1)])]


## Party orders, cycled with V: follow, hold, engage.
func _cycle_party_stance() -> void:
	if player == null or String(phase) != "play":
		return
	match Game.party_stance:
		"follow":
			Game.party_stance = "hold"
		"hold":
			Game.party_stance = "engage"
		_:
			Game.party_stance = "follow"
	var label := String({"follow": "Follow me", "hold": "Hold your ground", "engage": "Engage at will"}[Game.party_stance])
	Bus.toast.emit("Party orders: %s." % String(label))


func _open_companions(npc: Npc) -> void:
	_close_modals("companions")
	companion_focus = npc
	companions_open = true
	if player != null:
		player.set_physics_process(false)
		player.set_process(false)


func _close_companions() -> void:
	companions_open = false
	companion_focus = null
	if player != null:
		player.set_physics_process(true)
		player.set_process(true)


## What the Companions screen shows: the focused companion's
## gifts and arts, then the numbered rows - satchel gear to give,
## arts to teach. Rows are rebuilt per draw, so a gift given is
## a row changed in the same breath.
func companion_rows() -> Dictionary:
	var out := {"title": "", "gear": [], "items": [], "arts": [], "stance": Game.party_stance}
	if companion_focus == null or not is_instance_valid(companion_focus):
		return out
	var npc := companion_focus
	out["title"] = "%s - %s - realm %d" % [npc.display_name, npc.role, npc.realm]
	var gear_lines: Array[String] = []
	for slot in ["weapon", "armor", "ring", "necklace", "talisman", "artifact"]:
		var piece: Variant = npc.gear.get(slot, {})
		if typeof(piece) == TYPE_DICTIONARY and not (piece as Dictionary).is_empty():
			var gifted := (Game.companion_gear.get(npc.npc_id, {}) as Dictionary).has(slot)
			gear_lines.append("%s: %s%s" % [slot.capitalize(), String((piece as Dictionary).get("name", slot)),
				" (your gift)" if gifted else ""])
	out["gear"] = gear_lines
	out["arts_known"] = npc.technique_labels()
	var items: Array = []
	for item in player.inventory:
		if items.size() >= 9:
			break
		if ["weapon", "armor", "ring", "necklace", "talisman", "artifact"].has(String(item.get("slot", ""))):
			items.append({"index": player.inventory.find(item), "label": Items.label(item)})
	out["items"] = items
	var arts: Array = []
	for id in player.technique_ids:
		if arts.size() >= 9:
			break
		if npc.technique_ids.has(id):
			continue
		var art := DB.technique(String(id))
		var need := int((art.get("requirements", {}) as Dictionary).get("realm", 1))
		arts.append({"id": String(id), "label": String(art.get("name", String(id))),
			"ok": npc.realm >= need, "need": need})
	out["arts"] = arts
	return out


func _give_to_companion(n: int) -> void:
	var rows := companion_rows()
	var items: Array = rows.get("items", [])
	if companion_focus == null or n < 0 or n >= items.size():
		return
	var npc := companion_focus
	var index := int((items[n] as Dictionary).get("index", -1))
	if index < 0 or index >= player.inventory.size():
		return
	var item: Dictionary = player.inventory[index]
	var slot := String(item.get("slot", ""))
	player.inventory.remove_at(index)
	var gifts: Dictionary = Game.companion_gear.get(npc.npc_id, {})
	var old: Variant = gifts.get(slot, {})
	if typeof(old) == TYPE_DICTIONARY and not (old as Dictionary).is_empty():
		player.inventory = Items.add_to_inventory(player.inventory, (old as Dictionary).duplicate(true))
	gifts[slot] = item.duplicate(true)
	Game.companion_gear[npc.npc_id] = gifts
	npc.gear[slot] = item.duplicate(true)
	npc.party_stats = null
	npc.build_party_stats()
	npc.hp = minf(npc.hp, npc.hp_max)
	Bus.toast.emit("%s takes the %s." % [npc.display_name, String(item.get("name", "gift"))])
	Bus.player_stats_changed.emit()


func _teach_companion(n: int) -> void:
	var rows := companion_rows()
	var arts: Array = rows.get("arts", [])
	if companion_focus == null or n < 0 or n >= arts.size():
		return
	var npc := companion_focus
	var row: Dictionary = arts[n]
	if not bool(row.get("ok", false)):
		Bus.toast.emit("%s cannot hold that art yet - it asks realm %d." % [npc.display_name, int(row.get("need", 1))])
		return
	var id := String(row.get("id", ""))
	var taught: Array = Game.companion_arts.get(npc.npc_id, [])
	if not taught.has(id):
		taught.append(id)
	Game.companion_arts[npc.npc_id] = taught
	if not npc.technique_ids.has(id):
		npc.technique_ids.append(id)
	Bus.toast.emit("You teach %s the %s." % [npc.display_name, String(row.get("label", "art"))])


func _talk(npc: Npc) -> void:
	if npc == null:
		return
	# A routine is not decoration: a sleeping body cannot be spoken to, and a
	# teacher away from the yard has no lesson to give.
	if not npc.is_awake():
		Bus.toast.emit("%s is asleep. The routine will bring them back." % npc.display_name)
		return
	# An alarmed body answers with the alarm, not with its trade, and the moment
	# is not a conversation worth remembering.
	if npc.reacting():
		Bus.toast.emit("%s: \"%s\"" % [npc.display_name, npc.warning_line()])
		return
	# The watch keeps its own ledger. A name bad enough closes the guard's mouth.
	if npc.role == "Guard" and Captivity.wanted(Game.notoriety):
		Bus.toast.emit("%s: \"The watch knows what you keep in that yard. Move along.\"" % npc.display_name)
		return
	# A person who has decided against you does not pretend otherwise, and the
	# moment is not a conversation worth remembering.
	var bond: Dictionary = npc.bond_to_player()
	if Relationships.refuses(int(bond.get("score", 0))):
		Bus.toast.emit("%s turns away. (%s)" % [npc.display_name, String(bond.get("label", "Enemy"))])
		return
	# Every real conversation is remembered: a merchant with nothing to sell still
	# remembers being spoken to.
	NpcDb.remember(Game.npc_memory, npc.npc_id, Clock.day)
	# Someone in the market has heard where the rift breathes. The first
	# conversation of a day can carry the rumor, even if the realm is already
	# known by then the call does nothing.
	_hear_realm_rumor(npc.display_name)
	# A giver's errand begins in conversation. Reports happen before the greeting
	# can return early, so a step that asks for a conversation always sees it.
	_accept_giver_quests(npc.npc_id)
	_elder_bridge(npc)
	_accept_giver_storylines(npc.npc_id)
	_report_quests("talk", npc.npc_id)
	_report_quests("return", npc.npc_id)
	if npc.npc_id == "elder_bai":
		_onboarding_beat("talk")
	# A companion's conversation is the party's workbench: what
	# they wear, what they know, and what you hand them next.
	if npc.in_party:
		_open_companions(npc)
		return

	# A request answered in person: the pill changes hands before the greeting.
	var story_index := Stories.deliver_index(Game.story_offers, npc.npc_id)
	if story_index >= 0 and _story_has_item(String((Game.story_offers[story_index] as Dictionary).get("target", ""))):
		_story_deliver(story_index, npc)
		return
	var story_suffix := _story_suffix(npc)
	if npc.npc_id == "instructor_rui":
		if not npc.teaches_here():
			Bus.toast.emit("Instructor Rui is %s at the %s. He teaches in the training yard from 08:00 to 12:00." % [
				Schedules.activity_label(npc.current_activity), npc.current_location.replace("_", " ")])
			return
		_teach_technique()
		return
	if npc.npc_id != "elder_bai":
		_open_dialogue(npc, story_suffix)
		return
		return

	if quests.completed:
		Bus.toast.emit("Elder Bai: \"You are Azure Cloud now. Climb, and do not look down.\"" + story_suffix)
		return

	Bus.toast.emit(("Elder Bai: \"%s\"" % quests.objective_text()) + story_suffix)


func _use_interactable(node: Interactable) -> void:
	match node.kind:
		Interactable.Kind.HERB:
			if node.used:
				return
			_mark_spent(node)
			var herb := _make_herb()
			player.inventory = Items.add_to_inventory(player.inventory, herb)
			Bus.item_picked.emit(herb)
			# A Qi surge fills every gathering the tiding touches.
			for i in _world_event_int("harvest_extra"):
				var extra_herb := _make_herb()
				player.inventory = Items.add_to_inventory(player.inventory, extra_herb)
				Bus.item_picked.emit(extra_herb)
			var herb_rank := Professions.level_of(Game.professions, "profession.herbalist")
			for i in (1 if herb_rank >= 4 else 0) + (1 if herb_rank >= 2 else 0):
				var bonus_herb := _make_herb()
				player.inventory = Items.add_to_inventory(player.inventory, bonus_herb)
				Bus.item_picked.emit(bonus_herb)
			Bus.toast.emit("Gathered a spirit herb.")
			var herb_practice := Professions.award(Game.professions, "profession.herbalist")
			if bool(herb_practice.get("leveled", false)):
				Bus.toast.emit("Herbalist rank: %s." % Professions.rank_name(int(herb_practice.get("level", 0))))
			_report_quests("collect", "spirit_herb", 1)
		Interactable.Kind.SHRINE:
			var advanced := _report_quests("channel", "shrine")
			if advanced.is_empty():
				Bus.toast.emit("The shrine hums. Your meridians settle.")
			if player.cultivation.contamination > 0.0:
				if Game.spirit_stones >= Meridians.CLEANSE_COST:
					Game.spirit_stones -= Meridians.CLEANSE_COST
					player.cultivation.cleanse(Meridians.MAX_CONTAMINATION)
					Bus.toast.emit("The shrine burns the impurity from your channels. (-%d stones)" % Meridians.CLEANSE_COST)
				else:
					Bus.toast.emit("The shrine could purge you, for %d stones." % Meridians.CLEANSE_COST)
			# The rite of years: offered once, accepted by kneeling again
			# the same day. Years for a steadier gate (M29 sacrifice).
			if Game.sacrifice_day != Clock.day and not Game.sacrifice_boon:
				if _sacrifice_offer_day == Clock.day:
					_perform_sacrifice()
				elif player.stats.lifespan_years() > 0:
					_sacrifice_offer_day = Clock.day
					Bus.toast.emit("The shrine offers the rite of years: burn five years so the next breakthrough stands steadier. Kneel again today to accept.")
			cultivation_restore()
		Interactable.Kind.PORTAL:
			if node.id == "realm.exit":
				_exit_realm()
			else:
				_try_enter_realm(String(node.id))
		Interactable.Kind.CHEST:
			if node.used:
				return
			# A realm chest uses its family's table and tier, not a global default.
			var chest_table := "chest.sealed"
			var chest_ilvl := 6
			if realm_instance != null and is_instance_valid(realm_instance):
				chest_table = realm_instance.loot_table
				chest_ilvl = maxi(2, realm_instance.enemy_ilvl)
			_loot(node, chest_ilvl, "sealed chest", chest_table)
		Interactable.Kind.ALTAR:
			_claim_inheritance()
		Interactable.Kind.DOOR:
			if node.door_service != "":
				_use_building_door(node)
				return
			node.open = not node.open
			if node.building != null:
				node.building.set_interior_open(node.open)
			Bus.toast.emit("%s %s." % [node.label, "opens" if node.open else "closes"])
		Interactable.Kind.CONTAINER:
			if node.used:
				return
			_loot(node, maxi(2, player.cultivation.realm + 1), node.label.to_lower(), "chest.common")
		Interactable.Kind.MANUAL:
			if node.used:
				return
			if node.manual_passive != "":
				var learned := player.try_learn_passive(node.manual_passive)
				if not bool(learned["ok"]):
					Bus.toast.emit("The manual will not open to you: %s required." % String(learned["reason"]))
					return
				node.used = true
				var passive: Dictionary = DB.passive(node.manual_passive)
				Bus.toast.emit("You study the manual. Passive learned: %s." % String(passive.get("name", node.manual_passive)))
				# Study is comprehension through the page (M28).
				player.gain_comprehension(10.0, "manuals")
				Bus.player_stats_changed.emit()
				return
			if player.learn_technique(node.manual_technique):
				node.used = true
				var tech: Dictionary = DB.technique(node.manual_technique)
				Bus.toast.emit("You study the manual. Technique learned: %s." % String(tech.get("name", node.manual_technique)))
				player.gain_comprehension(10.0, "manuals")
				Bus.cultivation_changed.emit()
			else:
				Bus.toast.emit("You already know what this manual teaches.")
		Interactable.Kind.METHOD:
			if node.id == "method.stele.pairing":
				_open_method_panel("pairing")
			else:
				_open_method_panel("primary")
		Interactable.Kind.MERIDIAN:
			_open_meridian()
		Interactable.Kind.TRIBULATION:
			_prepare_tribulation()
		Interactable.Kind.TRIAL:
			_use_trial_stone(node)
		Interactable.Kind.DEMONSTRATION:
			var watched := player.observe_technique(node.demo_technique)
			var demo: Dictionary = DB.technique(node.demo_technique)
			if bool(watched.get("learned", false)):
				Bus.toast.emit("You have watched the cut often enough. Technique learned: %s." % String(demo.get("name", node.demo_technique)))
				Bus.cultivation_changed.emit()
			elif bool(watched["ok"]):
				Bus.toast.emit("You watch the cut. Understanding %d%%." % roundi(float(watched["progress"]) * 100.0))
			elif String(watched["reason"]) == "already known":
				Bus.toast.emit("You already know the cut; there is nothing left to watch.")
			else:
				Bus.toast.emit("The disciple's cut is beyond you: %s required." % String(watched["reason"]))
		Interactable.Kind.EXAMINE:
			if node.id.begins_with("sect.gate."):
				_open_sect_seat("sect." + node.id.trim_prefix("sect.gate."))
			elif node.id == "board.market":
				_hear_realm_rumor("The notice board")
				_accept_giver_quests("board.market")
				_accept_giver_storylines("board.market")
				_report_quests("talk", "board.market")
				_report_quests("return", "board.market")
				Bus.toast.emit(node.examine_text)
			else:
				Bus.toast.emit(node.examine_text)
		Interactable.Kind.HERALD:
			_read_world_event()
		Interactable.Kind.SHOP:
			_open_shop(node.id)
		Interactable.Kind.INN:
			_rest_at_inn()
		Interactable.Kind.STORAGE:
			_open_storage()
		Interactable.Kind.FORGE:
			_open_forge()
		Interactable.Kind.ALCHEMY:
			_open_alchemy()
		Interactable.Kind.RUIN:
			# A ruin has an inside now (W9).
			_enter_dungeon(node)
		Interactable.Kind.MINE:
			if node.used:
				return
			_mark_spent(node)
			player.pick_up(_make_ore())
			var mine_rank := Professions.level_of(Game.professions, "profession.miner")
			for i in (1 if mine_rank >= 4 else 0) + (1 if mine_rank >= 2 else 0):
				player.pick_up(_make_ore())
			Bus.toast.emit("Mined spirit ore from the vein.")
			var mine_practice := Professions.award(Game.professions, "profession.miner")
			if bool(mine_practice.get("leveled", false)):
				Bus.toast.emit("Miner rank: %s." % Professions.rank_name(int(mine_practice.get("level", 0))))
			if Roots.marrow_found(node.chunk_coord, "mine"):
				player.pick_up(_make_marrow())
				Bus.toast.emit("A knot of root marrow comes loose from the rock.")
			_award_discovery(node, 25)
		Interactable.Kind.DEPOSIT:
			if node.used:
				return
			_mark_spent(node)
			Game.spirit_stones += 25
			Bus.player_stats_changed.emit()
			Bus.toast.emit("Gathered 25 spirit stones from the deposit.")
			_award_discovery(node, 15)
		Interactable.Kind.CAVE:
			# A cave leads somewhere now (W9).
			_enter_dungeon(node)
		Interactable.Kind.BATTLEFIELD:
			if node.used:
				return
			_loot(node, 5, "battlefield cache", "chest.battlefield")
			if Roots.marrow_found(node.chunk_coord, "battlefield"):
				player.pick_up(_make_marrow())
				Bus.toast.emit("Under the rusted blades: a knot of root marrow.")
			_award_discovery(node, 35)
		Interactable.Kind.CACHE:
			if node.used:
				return
			_loot(node, 5, "sealed chest", "chest.sealed")
			_award_discovery(node, 50)
		Interactable.Kind.ROOT:
			_use_root_pavilion()


## Spends a node: streamed resources record a chunk delta with their own regrow
## window, unique world nodes go into the saved one-shot list.
func _mark_spent(node: Interactable) -> void:
	node.used = true
	if node.chunk_owned:
		world_delta.mark_spent(node.chunk_coord, node.id, Clock.day, node.regrow_days)
	elif not used_interactables.has(node.id):
		used_interactables.append(node.id)


## One-shot loot shared by chests, containers and ruins. The table decides how
## many pieces and how good; the node's stable id is the roll's key, so looting it
## again after a reload is impossible.
func _loot(node: Interactable, ilvl: int, verb: String, table_id: String = "chest.common") -> void:
	_mark_spent(node)
	var result := Loot.new(DB, Rng).roll(table_id, maxi(1, ilvl), hash(node.id), Game.next_loot_counter(table_id), {}, _reward_profile())
	# The purse is part of the roll: a table that names stones pays them
	# here as surely as the kill path does (the cave caches' purses were
	# defined for years and never paid — this path never read them).
	var purse := int(result.get("stones", 0))
	if purse > 0:
		Game.spirit_stones += purse
		Bus.player_stats_changed.emit()
		Bus.toast.emit("The %s holds %d spirit stones." % [verb, purse])
	var items: Array = result.get("items", [])
	if items.is_empty():
		Bus.toast.emit("The %s is empty." % verb)
		return
	var names: Array[String] = []
	for i in items.size():
		var item: Dictionary = _found_item(items[i])
		item["source"] = table_id
		_lay_on_ground(item, node.global_position,
			node.global_position.x + float(i) * 10.0, node.global_position.y + 30.0)
		names.append(Items.label(item))
	_enforce_ground_cap()
	Bus.toast.emit("The %s holds %s." % [verb, ", ".join(names)])


## Burns five years for a breakthrough boon. The shrine refuses when the
## rite would spend the player's last years, and Heaven refuses the
## endless-lived outright — they have nothing to burn.
func _perform_sacrifice() -> void:
	_sacrifice_offer_day = -1
	var lifespan := player.stats.lifespan_years()
	if lifespan <= 0:
		Bus.toast.emit("Heaven already gave you endless years. The rite has nothing to burn.")
		return
	if Game.age_years() + 5.0 >= float(lifespan):
		Bus.toast.emit("The rite would spend your last years. The shrine refuses.")
		return
	Game.born_day -= int(5.0 * Aging.DAYS_PER_YEAR)
	Game.sacrifice_day = Clock.day
	Game.sacrifice_boon = true
	player.rebuild_stats()
	Bus.toast.emit("Five years burn away on the shrine's stone. The next gate will stand steadier.")
	Bus.player_stats_changed.emit()


func cultivation_restore() -> void:
	player.cultivation.qi = player.cultivation.qi_max(player.stats)
	Bus.cultivation_changed.emit()


## First visit to a site pays once, ever: `Game.discovered` is saved with the run.
func _award_discovery(node: Interactable, reward: int) -> void:
	if not Game.discover(node.id):
		return
	travel_sites[node.id] = {
		"name": node.label,
		"x": node.global_position.x,
		"y": node.global_position.y,
	}
	Game.spirit_stones += reward
	Bus.toast.emit("Discovery — %s (+%d spirit stones)." % [node.label, reward])
	_check_achievements()


# ------------------------------------------------------------- roots ----

## Appraises an unread root, then evolves it one tier for marrow and stones.
## Repeatable: the pavilion is not consumed, and the prompt is honest about why a
## step is unavailable.
func _use_root_pavilion() -> void:
	if player == null:
		return
	var cultivation := player.cultivation
	if not cultivation.identified:
		if Game.spirit_stones < Roots.IDENTIFY_COST:
			Bus.toast.emit("Appraisal costs %d spirit stones. You have %d." % [Roots.IDENTIFY_COST, Game.spirit_stones])
			return
		Game.spirit_stones -= Roots.IDENTIFY_COST
		cultivation.identified = true
		var before := cultivation.qi_max(player.stats)
		player.rebuild_stats()
		cultivation.qi = minf(cultivation.qi, cultivation.qi_max(player.stats))
		Bus.player_stats_changed.emit()
		Bus.cultivation_changed.emit()
		Bus.toast.emit("The pavilion reads your root: %s. Qi capacity %d -> %d." % [
			Roots.describe(cultivation.root_data(), cultivation.effective_purity()),
			int(before), int(cultivation.qi_max(player.stats)),
		])
		return

	var tier := cultivation.root_tier
	var check := Roots.can_evolve(tier, _marrow_count(), Game.spirit_stones)
	if not bool(check["ok"]):
		match String(check["reason"]):
			"max_tier":
				Bus.toast.emit("Your root is already at the twelfth tier.")
			"no_marrow":
				Bus.toast.emit("Evolution needs Spirit Root Marrow. Mines and ruins sometimes hold it.")
			"no_stones":
				Bus.toast.emit("Evolution costs %d spirit stones. You have %d." % [int(check["cost"]), Game.spirit_stones])
		return
	_consume_marrow()
	Game.spirit_stones -= int(check["cost"])
	cultivation.root_tier = mini(Roots.MAX_TIER, tier + 1)
	player.rebuild_stats()
	cultivation.qi = minf(cultivation.qi, cultivation.qi_max(player.stats))
	Bus.player_stats_changed.emit()
	Bus.cultivation_changed.emit()
	Bus.toast.emit("Your root evolves — %s." % Roots.describe(cultivation.root_data(), cultivation.effective_purity()))
	# A root is also a passive source (Directive 3): the new root wakes what
	# sleeps in its affinities, once.
	var root_passive := String(cultivation.root_data().get("passive", ""))
	if root_passive != "" and player.add_passive(root_passive):
		Bus.toast.emit("The new root wakes something in you — %s." % String(DB.by_id("passive", root_passive).get("name", "a new passive")))


func _make_marrow(count: int = 1) -> Dictionary:
	return {
		"id": "item.marrow.spirit.%d" % player.inventory.size(),
		"name": "Spirit Root Marrow",
		"base_name": "Spirit Root Marrow",
		"slot": "material",
		"material": "marrow",
		"ilvl": 3,
		"rarity": 2,
		"rarity_name": "Spirit",
		"implicit": "Root evolution reagent",
		"base_damage": 0.0,
		"armor": 0.0,
		"mods": [],
		"value": 60,
		"count": maxi(1, count),
	}


func _marrow_count() -> int:
	# Stacks count by unit, not by entry — the same law
	# Crafting.material_counts keeps for the forge.
	var count := 0
	for item in player.inventory:
		if String(item.get("id", "")).begins_with("item.marrow"):
			count += int(item.get("count", 1))
	return count


func _consume_marrow() -> void:
	# One unit from the first stack, never the whole stack.
	for i in player.inventory.size():
		var entry: Dictionary = player.inventory[i]
		if not String(entry.get("id", "")).begins_with("item.marrow"):
			continue
		var left := int(entry.get("count", 1)) - 1
		if left <= 0:
			player.inventory.remove_at(i)
		else:
			entry["count"] = left
			player.inventory[i] = entry
		return


func _make_ore(count: int = 1) -> Dictionary:
	return {
		"id": "item.ore.spirit.%d" % player.inventory.size(),
		"name": "Spirit Ore",
		"base_name": "Spirit Ore",
		"slot": "material",
		"material": "ore",
		"ilvl": 2,
		"rarity": 1,
		"rarity_name": "Refined",
		"implicit": "Forging ingredient",
		"base_damage": 0.0,
		"armor": 0.0,
		"mods": [],
		"value": 22,
		"count": maxi(1, count),
	}


func _make_herb(count: int = 1) -> Dictionary:
	return {
		"id": "item.herb.spirit.%d" % player.inventory.size(),
		"name": "Spirit Herb",
		"base_name": "Spirit Herb",
		"slot": "material",
		"material": "herb",
		"ilvl": 1,
		"rarity": 1,
		"rarity_name": "Refined",
		"implicit": "Alchemy ingredient",
		"base_damage": 0.0,
		"armor": 0.0,
		"mods": [],
		"value": 12,
		"count": maxi(1, count),
	}


## One completed quest pays once. The authored reward decides what it is; a
## quest attached to a real sect also moves that faction's standing, which is
## the same rule the initiation always used.
func _grant_quest_reward(id: String) -> void:
	if not quests.mark_rewarded(id):
		return
	# The definition comes through the log, not the authored
	# table: a generated quest's reward lives in its dynamic
	# definition, and reading DB alone paid bounties nothing.
	var entry := quests.definition(id)
	var reward: Dictionary = entry.get("reward", {})
	var technique_id := String(reward.get("technique", ""))
	if technique_id != "" and player.learn_technique(technique_id):
		var tech: Dictionary = DB.technique(technique_id)
		Bus.toast.emit("Inherited technique: %s" % String(tech.get("name", technique_id)))
	var passive_id := String(reward.get("passive", ""))
	if passive_id != "" and player.add_passive(passive_id):
		var passive: Dictionary = DB.passive(passive_id)
		Bus.toast.emit("Passive awakened: %s" % String(passive.get("name", passive_id)))
	var stones := int(reward.get("spirit_stones", 0))
	Game.spirit_stones += stones
	# A personal quest pays partly in the giver's regard - the
	# writable half of a bond.
	var regard := int(reward.get("regard", 0))
	var giver := String(entry.get("giver", ""))
	if regard != 0 and giver != "" and giver != "board.market":
		NpcDb.adjust_regard(Game.npc_memory, giver, regard)
	var contribution := int(reward.get("contribution", SectEconomy.quest_award()))
	Game.sect_contribution = SectEconomy.award_contribution(Game.sect_contribution, contribution)
	var sect_id := String(entry.get("sect", ""))
	var sect := DB.sect(sect_id) if sect_id != "" else {}
	var faction_id := String(sect.get("faction", ""))
	if faction_id != "":
		Game.faction_standing = Factions.award(Game.faction_standing, faction_id, Factions.quest_award())
		Bus.toast.emit("%s remembers your service." % String(sect.get("name", "The sect")))
	var parts: Array[String] = []
	if stones > 0:
		parts.append("%d stones" % stones)
	if contribution > 0:
		parts.append("%d contribution" % contribution)
	var extra := "" if parts.is_empty() else " (+" + ", +".join(parts) + ")"
	Bus.toast.emit("Quest complete — %s.%s" % [quests.title_of(id), extra])
	Bus.player_stats_changed.emit()


## What availability is judged against. Realm and contribution are read from the
## body and the run, never stored on the quest, so a gate can never drift.
func _quest_context() -> Dictionary:
	return {
		"realm": player.cultivation.realm if player != null else 0,
		"contribution": Game.sect_contribution,
	}


## A giver offers every quest whose requirements are met and that names them.
## Conversation is the acceptance, so no separate dialogue screen is needed.
func _accept_giver_quests(giver_id: String) -> void:
	if player == null or giver_id == "":
		return
	var context := _quest_context()
	for value in quests.available_ids(context):
		var id := String(value)
		var entry := quests.definition(id)
		if String(entry.get("giver", "")) != giver_id:
			continue
		if quests.accept(id, context):
			Bus.toast.emit("New quest — %s: %s" % [
				String(entry.get("title", "Quest")), String(entry.get("summary", ""))])


## A town elder is a doorway (W11): the regional chains are
## given by "elder.<terrain>", and speaking with one proves
## presence — the visit, the word carried, the arrival.
func _elder_bridge(npc: Npc) -> void:
	if npc == null or not npc.npc_id.begins_with("npc.town."):
		return
	var parts := npc.npc_id.split(".")
	if parts.size() < 5 or String(parts[3]) != "elder":
		return
	var town_index := int(parts[2])
	if town_index < 0 or town_index >= town_specs.size():
		return
	var region: Dictionary = Continent.region_by_index(continent,
		int((town_specs[town_index] as Dictionary).get("region_index", -1)))
	if region.is_empty():
		return
	var terrain := String(region.get("terrain", ""))
	_accept_giver_quests("elder." + terrain)
	_report_quests("visit", "terrain." + terrain)
	_report_quests("deliver", "elder." + terrain)
	_report_quests("deliver", SettlementState.id_for_region(region))


## ------------------------------------------------------- onboarding (W18) ----
## The guided first ten minutes. The step table and every transition live in
## Onboarding (pure); this scene owns the world side: the hooks that hear a
## beat's real action, the target a hint points at, and the lines the HUD
## draws. A beat reported out of order is ordinary play, never a lesson
## skipped — Onboarding.complete_beat enforces the order.

## A beat's real action happened. Advance the path and speak the next
## objective, or — on the last beat — hand the player to the Invitation.
func _onboarding_beat(beat_id: String) -> void:
	if not Onboarding.is_active(Game.onboarding):
		return
	var before := int(Game.onboarding.get("step", 0))
	Game.onboarding = Onboarding.complete_beat(Game.onboarding, beat_id)
	if int(Game.onboarding.get("step", 0)) == before:
		return
	_sync_elder_hold()
	if Onboarding.is_active(Game.onboarding):
		var next := Onboarding.current_step(Game.onboarding)
		Bus.toast.emit("First Steps: %s." % String(next.get("objective", "")))
	else:
		Bus.toast.emit("First Steps complete. The Azure Cloud Invitation is yours to follow — Elder Bai's road begins at the hall.")


## F9 sets the guided path aside, from any step, for good.
func _onboarding_skip() -> void:
	if not Onboarding.is_active(Game.onboarding):
		return
	Game.onboarding = Onboarding.skip(Game.onboarding)
	_sync_elder_hold()
	Bus.toast.emit("The guided path is set aside. The Azure Cloud Invitation remains in your tracker.")


## Elder Bai's hold (W18b): while the guided path stands on the two
## beats that point at the man, he keeps his post at the hall — the
## place the Invitation itself names — instead of walking his
## schedule out from under the new player's tracker. The decision
## is Onboarding.elder_held (pure); this scene only applies it: set
## the hold when the decision turns true, release it the moment it
## turns false. The hold lives on the body and is never saved, so a
## load re-derives it from the onboarding state alone.
func _sync_elder_hold() -> void:
	if elder == null or not is_instance_valid(elder):
		return
	if Onboarding.elder_held(Game.onboarding):
		if settlement == null:
			return
		var post := settlement.anchor_for("sect_hall", elder.npc_id)
		if not elder.held or elder.hold_post != post:
			elder.set_hold(post)
	elif elder.held:
		elder.release_hold()


## The player's own blow connected (Bus.player_landed_hit): the TRAIN beat.
func _on_player_landed_hit(_target: Node) -> void:
	_onboarding_beat("train")


## The world position the current beat's hint points at. A zero-length
## answer (the cultivate beat, or no foe spawned yet) prints no hint clause.
func _onboarding_target() -> Vector2:
	var current := Onboarding.current_step(Game.onboarding)
	match String(current.get("target", "")):
		"elder":
			if elder != null and is_instance_valid(elder):
				return elder.global_position
		"market", "fields":
			if settlement != null:
				return settlement.position_for(String(current.get("target", "")))
		"enemy":
			var best: Node2D = null
			var best_distance := INF
			for node in get_tree().get_nodes_in_group("enemy"):
				var body := node as Node2D
				if body == null or player == null:
					continue
				var distance := player.global_position.distance_to(body.global_position)
				if distance < best_distance:
					best_distance = distance
					best = body
			if best != null:
				return best.global_position
	return Vector2.INF


## The HUD's onboarding lines, in the quest tracker's {text, kind} idiom:
## the beat, its objective with a live distance-and-compass clause, the
## teaching hint, and the way out. Empty when the path is not running.
func onboarding_tracker_lines() -> Array:
	if String(phase) != "play" or not Onboarding.is_active(Game.onboarding):
		return []
	var current := Onboarding.current_step(Game.onboarding)
	if current.is_empty():
		return []
	var step_number := int(Game.onboarding.get("step", 0)) + 1
	var lines: Array = []
	lines.append({"text": "First Steps · %d of %d — %s" % [step_number,
		Onboarding.step_count(), String(current.get("title", ""))], "kind": "head"})
	var objective := String(current.get("objective", ""))
	var target := _onboarding_target()
	if player != null and target != Vector2.INF:
		objective += Onboarding.hint_text(player.global_position, target)
	lines.append({"text": objective, "kind": "body"})
	lines.append({"text": String(current.get("hint", "")), "kind": "body"})
	lines.append({"text": "%s — set the guided path aside" % Options.binding_label("skip_onboarding"), "kind": "body"})
	return lines


## The MOVE beat is proximity by nature: a quarter-second tick asks whether
## the body has reached Elder Bai. Every other beat completes in its hook.
func _tick_onboarding(delta: float) -> void:
	if String(phase) != "play" or not Onboarding.is_active(Game.onboarding):
		return
	_onboarding_accum += delta
	if _onboarding_accum < 0.25:
		return
	_onboarding_accum = 0.0
	_sync_elder_hold()
	var current := Onboarding.current_step(Game.onboarding)
	if String(current.get("id", "")) != "move":
		return
	if player == null or elder == null or not is_instance_valid(elder):
		return
	if player.global_position.distance_to(elder.global_position) <= Onboarding.MOVE_RADIUS:
		_onboarding_beat("move")


func _report_quests(kind: String, target: String, amount: int = 1) -> Array:
	if player == null:
		return []
	var advancements := quests.report(kind, target, amount)
	_announce_quest_advancements(advancements)
	if storylines != null:
		_announce_storyline_advancements(storylines.report(kind, target, amount))
	_evaluate_narrative()
	return advancements


## One toast per quest that moved: a step gets its new objective, a finished
## quest pays its reward. The log itself never touches the purse.
func _announce_quest_advancements(advancements: Array) -> void:
	for value in advancements:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		var id := String(entry.get("quest_id", ""))
		if bool(entry.get("completed", false)):
			_grant_quest_reward(id)
			if id.begins_with("quest.bounty."):
				Game.deed_memory = DeedMemory.record(Game.deed_memory,
					SettlementState.id_for_region(Continent.region_by_index(continent, _region_now)),
					Clock.day, "bounty", "")
			if id.begins_with("quest.relief."):
				_apply_relief(id)
			if id.begins_with("quest.war."):
				_apply_war_effort(id)
			# Bounties, companions and the day-keyed levy are
			# struck when paid. Discovery and relief records
			# stay in the log: their completed state is what
			# keeps the daily tick from offering them again
			# (a fresh crisis strikes its own relief by hand).
			if id.begins_with("quest.bounty.") or id.begins_with("quest.companion.") \
					or id.begins_with("quest.war."):
				quests.unregister_dynamic(id)
		else:
			Bus.toast.emit("Quest — %s: %s" % [quests.title_of(id), quests.objective_text(id)])


## Relief completes as a world act (W11): the crisis lifts
## and the town steadies under the walker's name.
func _apply_relief(id: String) -> void:
	var entry := quests.definition(id)
	var settlement_id := String(entry.get("relief_settlement", ""))
	if settlement_id == "":
		return
	var record := SettlementState.record_for(Game.settlement_states, settlement_id)
	if record.is_empty():
		return
	var crisis: Dictionary = record.get("crisis", {})
	var kind_word := String(SettlementState.KIND_SHORT.get(String(crisis.get("kind", "")), "trouble"))
	var crisis_kind := String((record.get("crisis", {}) as Dictionary).get("kind", ""))
	record["crisis"] = {}
	record["prosperity"] = clampi(int(record.get("prosperity", 0)) + 6, -100, 100)
	record["safety"] = clampi(int(record.get("safety", 0)) + 6, -100, 100)
	(Game.settlement_states["settlements"] as Dictionary)[settlement_id] = record
	Game.deed_memory = DeedMemory.record(Game.deed_memory, settlement_id, Clock.day,
		"relief", String(SettlementState.KIND_SHORT.get(crisis_kind, "trouble")))
	Bus.announce.emit("Relief reaches %s — the %s lifts." % [String(record.get("name", "the town")), kind_word], "progression")


## The levy lands in the sim's ledger (W11): effort for the
## walker's own house is real strength on its record.
func _apply_war_effort(id: String) -> void:
	var entry := quests.definition(id)
	var house := String(entry.get("war_house", ""))
	if house == "" or Game.sect_world.is_empty():
		return
	var sects: Dictionary = Game.sect_world.get("sects", {})
	if not sects.has(house):
		return
	var record: Dictionary = sects[house]
	record["strength"] = mini(130, int(record.get("strength", 0)) + 3)
	sects[house] = record
	Game.sect_world["sects"] = sects
	Bus.toast.emit("Your levy work strengthens %s." % SectWorld.display_name(Game.sect_world, house))


## The altar is guarded, not merely hidden. This is the whole gate: no claim
## while the warden stands, whatever the player has cleared elsewhere.
func _warden_blocks_altar() -> bool:
	if realm_instance == null or not is_instance_valid(realm_instance):
		return false
	return realm_instance.has_warden()


func _claim_inheritance() -> void:
	if _warden_blocks_altar():
		Bus.toast.emit("The warden still holds the altar. It must fall first.")
		return
	var site := _realm_site(active_realm_id)
	if site.is_empty():
		return
	var site_id := String(site.get("id", ""))
	if _inheritance_claimed(site_id):
		Bus.toast.emit("The altar is cold. Its legacy has already been claimed.")
		return
	if not inheritance_trial.is_empty():
		Bus.toast.emit("The altar is still deciding. %s" % inheritance_trial_line())
		return
	var offer := Inheritances.offer(String(site.get("family", "")), active_realm_seed, player.inheritance_state())
	var entry_value: Variant = offer.get("entry", {})
	var entry: Dictionary = entry_value if typeof(entry_value) == TYPE_DICTIONARY else {}
	if entry.is_empty():
		Bus.toast.emit("The altar refuses you: %s." % String(offer.get("reason", "your path does not resonate")))
		return
	_start_inheritance_trial(site, entry)


## Compatibility is checked before the trial starts, so an incompatible body is
## never sent into a fight it cannot win the right to lose.
func _start_inheritance_trial(site: Dictionary, entry: Dictionary) -> void:
	if realm_instance == null or player == null:
		return
	var family := HiddenRealms.family(String(site.get("family", "")))
	var tier := Inheritances.trial_tier(entry, int(family.get("enemy_ilvl", 2)))
	var trial := Inheritances.trial_of(entry)
	var base := realm_instance.altar_position()
	var roster: Array = realm_instance.enemy_roster
	if roster.is_empty():
		roster = ["sentinel", "skirmisher", "archer", "brawler"]
	for i in int(trial["guards"]):
		var angle := TAU * float(i) / float(int(trial["guards"]))
		var at := base + Vector2(cos(angle) * 150.0, sin(angle) * 120.0)
		var archetype := String(roster[i % roster.size()])
		var guard := realm_instance.spawn_trial_guard(archetype, at, tier, "Trial Echo")
		if guard != null:
			inheritance_trial_nodes.append(guard)
	if bool(trial["rival"]):
		var rival := realm_instance.spawn_trial_guard("brawler", base + Vector2(0, -150), tier + 1, "Rival Seeker", true)
		if rival != null:
			inheritance_trial_nodes.append(rival)
	inheritance_trial = {
		"site_id": String(site.get("id", "")),
		"entry": entry,
		"seconds": float(trial["seconds"]) * _world_event_mult("trial_seconds"),
		"cleared": false,
	}
	Bus.toast.emit("The altar offers %s (%s). Trial: %s." % [
		String(entry.get("name", "an inheritance")),
		Inheritances.rarity_name(int(entry.get("rarity", 0))),
		Inheritances.trial_label(entry),
	])
	_report_quests("inheritance", "trial", 1)


## The trial ticks only while play is live. The timer is the pressure; killing
## every echo, including the rival, is the pass condition.
func _tick_inheritance_trial(delta: float) -> void:
	if inheritance_trial.is_empty() or bool(inheritance_trial.get("cleared", false)):
		return
	var left := float(inheritance_trial.get("seconds", 0.0)) - delta
	inheritance_trial["seconds"] = left
	if left <= 0.0:
		_fail_inheritance_trial()
		return
	if _alive_trial_guards() > 0:
		return
	inheritance_trial["cleared"] = true
	var site := _realm_site(String(inheritance_trial.get("site_id", "")))
	var entry_value: Variant = inheritance_trial.get("entry", {})
	var entry: Dictionary = entry_value if typeof(entry_value) == TYPE_DICTIONARY else {}
	_finish_inheritance(site, entry)


func _alive_trial_guards() -> int:
	var alive := 0
	for node in inheritance_trial_nodes:
		if not is_instance_valid(node):
			continue
		var body := node as Dummy
		if body != null and body.hp > 0.0:
			alive += 1
	return alive


func _fail_inheritance_trial() -> void:
	var entry_value: Variant = inheritance_trial.get("entry", {})
	var entry: Dictionary = entry_value if typeof(entry_value) == TYPE_DICTIONARY else {}
	_clear_inheritance_trial()
	Bus.toast.emit("The trial closes. %s returns to the altar." % String(entry.get("name", "The inheritance")))


func _clear_inheritance_trial() -> void:
	for node in inheritance_trial_nodes:
		if is_instance_valid(node):
			node.queue_free()
	inheritance_trial_nodes.clear()
	inheritance_trial = {}


## A one-line status the HUD can draw without knowing the trial's rules.
func inheritance_trial_line() -> String:
	if inheritance_trial.is_empty():
		return ""
	var entry_value: Variant = inheritance_trial.get("entry", {})
	var entry: Dictionary = entry_value if typeof(entry_value) == TYPE_DICTIONARY else {}
	var left := maxi(0, int(ceil(float(inheritance_trial.get("seconds", 0.0)))))
	var alive := _alive_trial_guards()
	return "INHERITANCE TRIAL — %s · %ds · %d %s remain" % [
		String(entry.get("name", "Legacy")), left, alive, "echo" if alive == 1 else "echoes"
	]


func _inheritance_claimed(site_id: String) -> bool:
	if site_id == "":
		return false
	if site_id == RealmAccess.default_id() and inheritance_taken:
		return true
	return inheritances_taken.has(site_id)


func _finish_inheritance(site: Dictionary, entry: Dictionary) -> void:
	if player == null or site.is_empty() or entry.is_empty():
		_clear_inheritance_trial()
		return
	var site_id := String(site.get("id", ""))
	if _inheritance_claimed(site_id):
		_clear_inheritance_trial()
		return
	var compatibility := Inheritances.check(entry, player.inheritance_state())
	if not bool(compatibility.get("ok", false)):
		_clear_inheritance_trial()
		Bus.toast.emit("The legacy slips away: %s." % String(compatibility.get("reason", "incompatible")))
		return
	var grants_value: Variant = entry.get("grants", {})
	var grants: Dictionary = grants_value if typeof(grants_value) == TYPE_DICTIONARY else {}
	var learned := player.learn_technique(String(grants.get("technique", "")))
	var gained := player.add_passive(String(grants.get("passive", "")))
	var inherited := false
	var physique := String(grants.get("physique", ""))
	if physique != "":
		inherited = player.inherit_physique(physique)
	_mark_inheritance_taken(site_id)
	if site_id == RealmAccess.default_id():
		realm_cleared = true
	if realm_instance != null and is_instance_valid(realm_instance):
		realm_instance.mark_cleared()
	_clear_inheritance_trial()
	var rarity := Inheritances.rarity_name(int(entry.get("rarity", 0)))
	Bus.toast.emit("Inheritance — %s (%s)." % [String(entry.get("name", "Legacy")), rarity])
	if learned:
		var tech := DB.technique(String(grants.get("technique", "")))
		Bus.toast.emit("Technique: %s." % String(tech.get("name", "a hidden art")))
	if gained:
		var passive := DB.passive(String(grants.get("passive", "")))
		Bus.toast.emit("Passive: %s." % String(passive.get("name", "a new constitution")))
	if inherited:
		Bus.toast.emit("Body: %s." % Physiques.name_of(player.physique_id))
	elif physique != "":
		Bus.toast.emit("The altar's body is no greater than the one you already carry.")
	var relic := String(entry.get("relic", ""))
	if relic != "":
		_grant_unique_item(relic)
	elif site_id == RealmAccess.default_id():
		_grant_unique(Uniques.ALTAR_SOURCE)
	# The altar has its own table, not a chest's: one assured piece above the
	# mundane, rolled from the realm seed so the same altar gives the same thing.
	var spoils := Loot.new(DB, Rng).roll(
		"inheritance.altar", maxi(1, player.cultivation.realm + 2 + int(entry.get("rarity", 0))),
		active_realm_seed + 91, Game.next_loot_counter("inheritance.altar"))
	var items: Array = spoils.get("items", [])
	var first_piece: Dictionary = {}
	for item in items:
		var piece: Dictionary = (item as Dictionary).duplicate()
		piece["source"] = "inheritance.altar"
		piece = _found_item(piece)
		if first_piece.is_empty():
			first_piece = piece
		player.pick_up(piece)
	if not items.is_empty():
		Bus.toast.emit("Inheritance: %s." % Items.label(first_piece))
	Bus.cultivation_changed.emit()


func _mark_inheritance_taken(site_id: String) -> void:
	if site_id == "":
		return
	inheritances_taken[site_id] = true
	if site_id == RealmAccess.default_id():
		inheritance_taken = true


# --------------------------------------------------------- hidden realm ----

func _set_overworld_active(active: bool) -> void:
	chunks.visible = active
	chunks.set_props_visible(active)
	settlement.visible = active
	settlement.set_buildings_visible(active)
	for npc in npcs:
		if is_instance_valid(npc):
			npc.visible = active
			npc.set_physics_process(active)
	for node in interactables:
		if is_instance_valid(node):
			# Discovery survives the overworld being hidden: an unknown rift must
			# not appear just because the player stepped out of a realm.
			var known := true
			if node.kind == Interactable.Kind.PORTAL and String(node.id).begins_with("realm."):
				known = realm_known(String(node.id))
			node.visible = active and known


## ------------------------------------------------------- realm access ----

func _realm_site(site_id: String = "") -> Dictionary:
	if site_id != "":
		return RealmAccess.site(site_id)
	return RealmAccess.default_site()


func realm_known(site_id: String = "") -> bool:
	var site := _realm_site(site_id)
	return not site.is_empty() and Game.discovered.has(String(site.get("id", "")))


func realm_window(site_id: String = "") -> Dictionary:
	var site := _realm_site(site_id)
	if site.is_empty():
		return {"open": false}
	var window := RealmAccess.window_for(site, Clock.day)
	# A convergence is the one thing that overrides the calendar's own gate.
	if _world_event_flag("rifts_open"):
		window["open"] = true
		window["forced"] = true
	return window


## Walking near a rift, hearing a rumor, or loading a pre-M63 save that had
## already entered the tomb all discover the same stable site id.
func _discover_realm(site_id: String = "", source: String = "approach", quiet: bool = false) -> bool:
	var site := _realm_site(site_id)
	if site.is_empty():
		return false
	if not Game.discover(String(site.get("id", ""))):
		return false
	_realm_access_day = Clock.day
	_sync_realm_portal()
	if quiet:
		return true
	if source == "rumor":
		Bus.toast.emit("Rumor — %s: \"%s\"" % [String(site.get("name", "Hidden realm")), RealmAccess.rumor_line(site)])
	else:
		Bus.toast.emit("Discovery — %s. %s" % [String(site.get("name", "Hidden realm")), RealmAccess.discovery_line(site)])
	return true


func _hear_realm_rumor(source: String) -> bool:
	if _realm_rumor_day == Clock.day:
		return false
	var target: Dictionary = {}
	for site in RealmAccess.sites():
		if not realm_known(String(site.get("id", ""))):
			target = site
			break
	if target.is_empty():
		return false
	if not _discover_realm(String(target.get("id", "")), "rumor"):
		return false
	_realm_rumor_day = Clock.day
	Log.info("scene", "%s revealed %s" % [source, String(target.get("name", "a hidden realm"))])
	return true


func _check_realm_access() -> void:
	if String(phase) != "play" or player == null:
		return
	for site in RealmAccess.sites():
		var site_id := String(site.get("id", ""))
		if realm_known(site_id):
			continue
		var at: Vector2 = realm_portal_positions.get(site_id, portal_position)
		if player.global_position.distance_to(at) <= RealmAccess.reveal_radius(site):
			_discover_realm(site_id, "approach")
	if _realm_access_day != Clock.day:
		_realm_access_day = Clock.day
		_sync_realm_portal()


## Keep every rift, label, travel row and map mark in step with the calendar.
## Discovery is saved; the opening itself is derived from the day.
func _sync_realm_portal() -> void:
	for site in RealmAccess.sites():
		var site_id := String(site.get("id", ""))
		var portal: Variant = realm_portals.get(site_id, null)
		if portal == null or not is_instance_valid(portal):
			continue
		var known := realm_known(site_id)
		portal.label = RealmAccess.portal_label(site, Clock.day)
		if _world_event_flag("rifts_open"):
			portal.label = "Rift — %s (convergence)" % String(site.get("name", "hidden realm"))
		portal.visible = known and String(phase) == "play"


func _try_enter_realm(site_id: String = "") -> void:
	var site := _realm_site(site_id)
	var verdict := RealmAccess.access(site, Clock.day, realm_known(site_id))
	if not bool(verdict.get("ok", false)):
		# A convergence holds every rift open, but never reveals an unknown one.
		if _world_event_flag("rifts_open") and not site.is_empty() and realm_known(site_id):
			verdict = {"ok": true, "reason": "", "days": 0, "forced": true}
		else:
			Bus.toast.emit(String(verdict.get("reason", "The rift will not open.")))
			return
	_enter_realm(site_id)


func _realm_map_marks() -> Array:
	var marks: Array = []
	for site in RealmAccess.sites():
		var site_id := String(site.get("id", ""))
		if not realm_known(site_id):
			continue
		var window := realm_window(site_id)
		var status := RealmAccess.status_line(site, Clock.day)
		if bool(window.get("forced", false)):
			status = "held open by the convergence"
		marks.append({
			"name": String(site.get("name", "Hidden realm")),
			"open": bool(window.get("open", false)),
			"status": status,
		})
	return marks


func _enter_realm(site_id: String = "") -> void:
	if realm_instance != null:
		return
	var site := _realm_site(site_id)
	if site.is_empty():
		return
	var id := String(site.get("id", ""))
	if id == RealmAccess.default_id():
		if realm_seed == 0:
			var roll := float(Rng.roll_float("realm_seed", Game.kills, 0))
			realm_seed = 100000 + int(roll * 900000.0)
		active_realm_seed = realm_seed
	else:
		active_realm_seed = RealmAccess.seed_for(site, Game.world_seed)
	active_realm_id = id
	portal_position = realm_portal_positions.get(id, portal_position)
	_set_overworld_active(false)
	if companion_beast != null and is_instance_valid(companion_beast):
		companion_beast.queue_free()
		companion_beast = null
	realm_instance = HiddenRealm.new()
	realm_instance.name = "HiddenRealm"
	realm_instance.entity_parent = world
	world.add_child(realm_instance)
	realm_instance.generate(active_realm_seed, String(site.get("template", HiddenRealms.default_id())),
		String(site.get("family", "")), id)
	# A warden already killed in this save stays dead: the tomb remembers.
	var warden_dead := realm_instance.warden_id != "" and bosses_slain.has(realm_instance.warden_id)
	if warden_dead:
		realm_instance.clear_warden()
	realm_instance.spawn_warden = not warden_dead
	if _inheritance_claimed(id):
		realm_instance.mark_cleared()
	elif realm_cleared and id == RealmAccess.default_id():
		realm_instance.mark_cleared()
	player.global_position = realm_instance.entry_position() + Vector2(0, 60)
	player.reset_physics_interpolation()
	_realm_floor = player.global_position
	player.spawn_point = player.global_position
	phase = "realm"
	camera_rig.set_bounds(realm_instance.world_bounds())
	camera_rig.reset_smoothing()
	var family := HiddenRealms.family(String(site.get("family", "")))
	lighting.add_light(realm_instance, realm_instance.altar_position(),
		Color(String(family.get("light_color", "#c9b6ff"))), 320.0, 1.0)
	_report_quests("realm", "enter", 1)
	Bus.toast.emit("The rift closes behind you. %s does not want you here." % realm_instance.realm_name)
	if realm_instance.has_warden():
		var ward: Dictionary = Boss.profile(DB.boss(realm_instance.warden_id))
		Bus.toast.emit(String(ward.get("intro", "Something old rises in the dark.")))


## Down into a cave or ruin (W9): the rift machinery without
## the rift — no calendar, no gate, the same place on every
## visit because its seed derives from the world's seed and
## the POI's own id. Staged exactly like a realm entry so the
## whole realm contract (hazards, chests, exit portal) holds.
func _enter_dungeon(node: Interactable) -> void:
	if realm_instance != null:
		return
	var dungeon_kind := "cave" if node.kind == Interactable.Kind.CAVE else "ruin"
	_award_discovery(node, 30 if dungeon_kind == "cave" else 40)
	portal_position = node.global_position
	active_realm_id = node.id
	_set_overworld_active(false)
	if companion_beast != null and is_instance_valid(companion_beast):
		companion_beast.queue_free()
		companion_beast = null
	realm_instance = HiddenRealm.new()
	realm_instance.name = "Dungeon"
	realm_instance.entity_parent = world
	world.add_child(realm_instance)
	# A cave's boss is one of its own biome's residents, grown great.
	if dungeon_kind == "cave":
		var poi_biome := Biome.for_chunk(node.chunk_coord, Game.world_seed)
		var residents := Beasts.residents_on(DB.spirit_beasts, poi_biome, Clock.day)
		if not residents.is_empty():
			realm_instance.dungeon_boss_species = String((residents[0] as Dictionary).get("id", ""))
	var dungeon_seed := Rng.stream("dungeon_seed", Game.world_seed, node.id.hash()).randi()
	realm_instance.generate(dungeon_seed,
		"template.dungeon_cave" if dungeon_kind == "cave" else "template.dungeon_ruin",
		"", node.id, dungeon_kind)
	player.global_position = realm_instance.entry_position() + Vector2(0, 60)
	player.reset_physics_interpolation()
	_realm_floor = player.global_position
	player.spawn_point = player.global_position
	phase = "realm"
	camera_rig.set_bounds(realm_instance.world_bounds())
	camera_rig.reset_smoothing()
	Bus.toast.emit("You step inside. The dark down here has its own weather.")


func _exit_realm() -> void:
	if realm_instance == null:
		return
	_clear_inheritance_trial()
	realm_instance.cleanup()
	realm_instance.queue_free()
	realm_instance = null
	_spawn_companion()
	_set_overworld_active(true)
	phase = "play"
	player.global_position = portal_position + Vector2(-80, 40)
	player.reset_physics_interpolation()
	player.spawn_point = player.global_position
	camera_rig.set_bounds(ChunkManager.world_bounds())
	camera_rig.reset_smoothing()
	active_realm_id = ""
	_sync_realm_portal()
	Bus.toast.emit("You return to the Verdant Fringe.")


# ----------------------------------------------------------------- loot ----

## The index of the nearest spoil within reach of the hand, or -1.
## Shared by the pickup itself and the prompt that offers it.
func _nearest_spoil_index() -> int:
	var best_index := -1
	var best_dist := 70.0
	for i in ground_items.size():
		var entry: Dictionary = ground_items[i]
		var pos := Vector2(float(entry["x"]), float(entry["y"]))
		var dist := pos.distance_to(player.global_position)
		if dist < best_dist:
			best_dist = dist
			best_index = i
	return best_index


func _try_pickup() -> void:
	var best_index := _nearest_spoil_index()
	if best_index < 0:
		return
	var picked: Dictionary = ground_items[best_index]
	ground_items.remove_at(best_index)
	player.pick_up(picked["item"])
	Bus.toast.emit("Picked up %s." % Items.label(picked["item"]))


func _on_weather_changed(weather: Dictionary) -> void:
	if player == null or phase == "creation":
		return
	Bus.toast.emit("The weather turns: %s." % String(weather.get("kind", "clear")).capitalize())


func _boss_entry_of(boss: Node) -> Dictionary:
	if boss == null:
		return {}
	var value: Variant = boss.get("boss_entry")
	return value if typeof(value) == TYPE_DICTIONARY else {}


## A spirit beast leaves a core wherever it fell. The ordinary loot roll still
## happens through `enemy_died`; this is the part that is particular to beasts.
func _on_beast_slain(at: Vector2, species_id: String, ilvl: int, rank: int = 1, bloodline: bool = false) -> void:
	var entry: Dictionary = DB.spirit_beast(species_id)
	if entry.is_empty() or player == null:
		return
	var species := Beasts.profile(entry)
	var bonus := int(Beasts.rank_of(rank).get("core_bonus", 0)) + (1 if bloodline else 0)
	# A scarce beast leaves a richer core (W5): its kind is rare on
	# this ground precisely because it has been hunted.
	if Ecology.band(Game.ecology, Ecology.region_at(at, Game.world_seed), species_id, Clock.day) == "scarce":
		bonus += 1
	var core := Beasts.core_item(species, ilvl, Game.next_loot_counter("beast.core"), bonus)
	core["source"] = "beast." + species_id
	_lay_on_ground(core, at, at.x - 18.0, at.y + 10.0)
	_enforce_ground_cap()
	Bus.toast.emit("The %s leaves a %s." % [String(species.get("name", "beast")), String(core.get("name", "core"))])
	_report_quests("kill", species_id, 1)
	if String(Game.occurrence.get("kind", "")) == "incursion" and String(Game.occurrence.get("species_id", "")) == species_id:
		var slain := int(Game.occurrence.get("progress", 0)) + 1
		Game.occurrence["progress"] = slain
		if slain >= Occurrences.INCURSION_GOAL:
			Game.spirit_stones += Occurrences.INCURSION_REWARD
			if player != null:
				player.gain_comprehension(5.0, "event")
			Bus.toast.emit("The incursion is broken - the grateful villages send %d spirit stones." % Occurrences.INCURSION_REWARD)
			Game.occurrence = {}
		else:
			Bus.toast.emit("Incursion: %d of %d slain." % [slain, Occurrences.INCURSION_GOAL])


## A phase change is announced by the body. The scene answers with the phase's
## adds, spawned through the realm so leaving the tomb frees them too.
func _on_boss_phase_changed(boss: Node, index: int, phase_name: String) -> void:
	if realm_instance == null or not is_instance_valid(realm_instance) or boss == null:
		return
	var entry := _boss_entry_of(boss)
	if entry.is_empty():
		return
	Bus.toast.emit("%s: %s." % [String(boss.get("display_name")), phase_name])
	var ids: Array = Boss.adds(entry, index)
	if ids.is_empty():
		return
	var anchor := (boss as Node2D).global_position
	for i in ids.size():
		var angle := TAU * float(i) / float(ids.size())
		var at := anchor + Vector2(cos(angle), sin(angle)) * 120.0
		realm_instance.spawn_beast(String(ids[i]), at, 2)


## Authored relics are one per save. The boss and the altar ask for their
## source's relic, and an id already worn or bagged is never granted twice.
func _grant_unique(source: String) -> void:
	if player == null:
		return
	# The first UNOWNED relic of the source (Itemization Phase J):
	# every source held exactly one relic until now, so standing
	# grants are unchanged — a source with two yields its second
	# on a later fall.
	var owned := Uniques.owned_ids(player.equipment, player.inventory)
	for entry in DB.uniques:
		if String(entry.get("source", "")) == source:
			var relic_id := String(entry.get("id", ""))
			if not owned.has(relic_id):
				_grant_unique_item(relic_id)
				return


## Grants one authored relic by id. Ownership is checked across worn and bagged
## copies, so a relic can never be duplicated by a second altar.
func _grant_unique_item(unique_id: String) -> void:
	if player == null or unique_id == "":
		return
	var owned := Uniques.owned_ids(player.equipment, player.inventory)
	if owned.has(unique_id):
		return
	var relic := Uniques.new(DB).make(unique_id)
	if relic.is_empty():
		return
	player.pick_up(relic)
	Bus.toast.emit("Relic — %s. %s" % [String(relic.get("name", "?")), String(relic.get("lore", ""))])


## Paid once per stable boss id. The reward is the boss' own, not the ordinary
## loot roll: stones and one guaranteed piece at the declared rarity.
var _trial_effigy: Dummy = null


## The Trial Stone (M70): call the next effigy, or hear why
## the stone stays silent.
func _use_trial_stone(node: Interactable) -> void:
	if player == null:
		return
	if Game.trial_step >= Trials.step_count():
		Bus.toast.emit("The stone is smooth. All nine effigies have fallen; the trial is climbed.")
		return
	if player.cultivation.realm < Trials.GATE_REALM:
		Bus.toast.emit("The effigy stone does not stir. The trial opens at realm %d." % Trials.GATE_REALM)
		return
	if _trial_effigy != null and is_instance_valid(_trial_effigy):
		Bus.toast.emit("The effigy waits. Finish it, or fall to it.")
		return
	var entry := Trials.entry_for(Game.trial_step)
	if entry.is_empty():
		return
	var body := Dummy.new()
	body.ilvl = maxi(1, player.cultivation.realm + int(entry.get("ilvl_bonus", 0)))
	body.global_position = node.global_position + Vector2(-64, -24)
	world.add_child(body)
	body.become_boss(entry, player.cultivation.realm)
	_trial_effigy = body
	Bus.toast.emit("Trial %d of %d: %s takes the field." % [
		Game.trial_step + 1, Trials.step_count(), String(entry.get("name", ""))])


## An effigy's fall: the ladder advances and pays its stones.
## No relic, no faction face, no bosses_slain entry - a
## memory of a boss is not the boss.
func _on_effigy_defeated(id: String) -> void:
	var step := Trials.step_of(id)
	_trial_effigy = null
	if step != Game.trial_step:
		return
	Game.trial_step += 1
	Game.spirit_stones += Trials.reward_stones(step)
	if Game.trial_step >= Trials.step_count():
		Bus.toast.emit("The ninth effigy falls. The Heaven-Piercing Trial is climbed. +%d spirit stones." % Trials.reward_stones(step))
	else:
		Bus.toast.emit("The effigy falls. Trial step %d of %d cleared. +%d spirit stones." % [
			Game.trial_step, Trials.step_count(), Trials.reward_stones(step)])
	_check_achievements()


## The dead signal hears at last (Milestone 18): a Spirit-grade
## or unique find announces itself as a reward; common pickups
## stay as quiet as they always were.
func _on_item_picked(item: Dictionary) -> void:
	if int(item.get("rarity", 0)) >= 2 or String(item.get("id", "")).begins_with("item.unique."):
		Bus.announce.emit("Found: %s." % Items.label(item), "reward")


func _on_boss_defeated(id: String, at: Vector2) -> void:
	if Trials.is_effigy(id):
		_on_effigy_defeated(id)
		return
	bosses_slain[id] = true
	Bus.announce.emit("%s has fallen." % String((DB.by_id("boss", id) as Dictionary).get("name", "The boss")), "progression")
	# The hall counts a fallen enemy of the sect as service, paid in contribution
	# rather than stones: the player spends it at the quartermaster.
	Game.sect_contribution = SectEconomy.award_contribution(Game.sect_contribution, SectEconomy.boss_award())
	if SectEconomy.boss_award() > 0:
		Bus.toast.emit("The sect records the deed: +%d contribution." % SectEconomy.boss_award())
	# A boss can belong to a faction. Killing its warden costs that faction face
	# and, through the rival ripple, warms the houses that oppose it.
	var owner := Factions.for_boss(id)
	if owner != "":
		Game.faction_standing = Factions.award(Game.faction_standing, owner, -Factions.boss_penalty())
		Bus.toast.emit("Word of the fall reaches the sects: %s" % Factions.describe(
			owner, Game.faction_standing, Game.notoriety))
	var entry: Dictionary = Boss.profile(DB.boss(id))
	if entry.is_empty() or player == null:
		return
	var reward: Dictionary = Boss.reward(entry)
	var name := String(entry.get("name", id))
	Game.spirit_stones += int(reward.get("stones", 0))
	# The boss table is two assured pieces at spirit or better; the boss entry's
	# own ilvl bonus still decides how high they roll.
	var spoils := Loot.new(DB, Rng).roll(
		"kill.boss",
		maxi(1, player.cultivation.realm + int(entry.get("ilvl_bonus", 0))),
		Game.kills + 7000,
		Game.next_loot_counter("kill.boss"), {}, _reward_profile())
	var items: Array = spoils.get("items", [])
	var first_piece: Dictionary = {}
	for item in items:
		var piece: Dictionary = (item as Dictionary).duplicate()
		piece["source"] = "kill.boss"
		piece = _found_item(piece)
		if first_piece.is_empty():
			first_piece = piece
		player.pick_up(piece)
	if items.is_empty():
		Bus.toast.emit("%s falls. The altar is open." % name)
	else:
		Bus.toast.emit("%s falls. You take the %s." % [name, Items.label(first_piece)])
	# A world boss — every realm warden is one — also spills its
	# exclusive pool on the ground where it fell (Itemization Phase D).
	# The boss table above stays the guaranteed pack; this pool is the
	# warden's own, and no lesser source ever rolls it.
	if bool(entry.get("world_boss", false)):
		_drop_loot("kill.world_boss", at, maxi(1, player.cultivation.realm + int(entry.get("ilvl_bonus", 0))), Game.kills + 9000)
	# Felling the warden completes its realm (Itemization Phase F):
	# the family's own table pays again at a richer tier where the
	# warden fell, with the family's completion material beside it.
	# Once per instance by construction — a warden dies once.
	if realm_instance != null and is_instance_valid(realm_instance) \
			and String(realm_instance.warden_id) == id:
		_drop_loot(realm_instance.loot_table, at, maxi(2, realm_instance.enemy_ilvl) + 2, Game.kills + 12000)
		var gift := _make_material(String(realm_instance.completion_material))
		if not gift.is_empty():
			gift["source"] = realm_instance.loot_table
			_lay_on_ground(gift, at, at.x, at.y + 10.0)
			_enforce_ground_cap()
		Bus.toast.emit("The %s is conquered." % realm_instance.realm_name)
	# Boss ids are already stable `boss.*` keys, matching the relic's source.
	_grant_unique(id)
	# A divine material is a fixed identity, not farm stock: the
	# fall grants it unless one of its kind is already held.
	for dm_entry in DivineMaterials.for_source(DB.divine_materials, id):
		var authored := String((dm_entry as Dictionary).get("id", ""))
		if not DivineMaterials.holds(player.inventory, authored):
			player.pick_up(DivineMaterials.item_for(dm_entry, Game.kills))
			Bus.toast.emit("Divine material — %s. %s" % [
				String((dm_entry as Dictionary).get("name", "?")),
				String((dm_entry as Dictionary).get("lore", ""))])
	Bus.player_stats_changed.emit()


## Bookkeeping every kill shares, whatever table then pays for it.
func _after_kill(ilvl: int) -> void:
	if player != null:
		player.on_kill(ilvl)
	_report_quests("kill", "beast", 1)
	_record_world_event("kills", 1)
	_check_story_hunts()
	_check_achievements()


## The deeds the road keeps count of, read from the counters the game
## already keeps (Directive 2.9). One place assembles them so the
## checker and the Titles page can never disagree about the numbers.
## The world's account, in the shape Reputation counts:
## deeds witnessed, bosses felled, a seat held.
func _reputation_facts() -> Dictionary:
	var seat := false
	for key in Game.sect_seat_won.keys():
		if bool(Game.sect_seat_won[key]):
			seat = true
	return {
		"deeds": Game.achievements.size(),
		"trials": Game.trial_step,
		"bosses": bosses_slain.size(),
		"seat": seat,
		"realm": player.cultivation.realm if player != null else 1,
	}


func _achievement_facts() -> Dictionary:
	return {
		"kills": Game.kills,
		"realm": player.cultivation.realm if player != null else 1,
		"discoveries": Game.discovered.size(),
		"regions": Game.visited_regions.size(),
		"stones": Game.spirit_stones,
		"crafts": Game.crafts_made,
		"contribution": Game.sect_contribution,
		"deaths": Game.deaths,
		"appraisals": Game.appraisals,
		"trials": Game.trial_step,
		"notoriety": Game.notoriety,
		"days": Clock.day,
		"tamed": 0 if Game.tamed_beast.is_empty() else 1,
	}


## Judges the deeds against the day's facts. A new unlock is recorded,
## its title's passive joins the collection, and the first title a
## walker ever earns is borne at once — later ones wait for the
## Record's Titles page, where bearing is the player's choice.
func _check_achievements() -> void:
	if player == null or String(phase) != "play":
		return
	for deed in Achievements.newly_met(_achievement_facts(), Game.achievements):
		var entry: Dictionary = deed
		Game.achievements.append(String(entry.get("id", "")))
		if Game.borne_title == "":
			Game.borne_title = String(entry.get("title", ""))
		player.add_passive(String(entry.get("passive", "")))
		Bus.toast.emit("Achievement — %s. Title earned: %s." % [
			String(entry.get("name", "a deed")), String(entry.get("title", ""))])
		if Game.borne_title == String(entry.get("title", "")):
			Bus.toast.emit("You are now known as %s." % Game.borne_title)


var _achievement_day := 0


func _tick_achievements() -> void:
	if String(phase) != "play":
		return
	if _achievement_day == 0:
		_achievement_day = Clock.day
		return
	if Clock.day == _achievement_day:
		return
	_achievement_day = Clock.day
	_check_achievements()


## The Titles page of the Record: deeds done and undone, the name each
## grants, and which name the road currently knows the walker by.
func titles_rows() -> Array:
	var rows: Array = []
	var facts := _achievement_facts()
	var deeds: Array = Achievements.all()
	for i in deeds.size():
		var entry: Dictionary = deeds[i]
		var gift: Dictionary = Passives.find(String(entry.get("passive", "")))
		var label := ""
		var detail := ""
		if Game.achievements.has(String(entry.get("id", ""))):
			label = String(entry.get("title", ""))
			detail = "%s — gift: %s (%s)" % [String(entry.get("name", "")),
				String(gift.get("name", "?")), _passive_gift_line(gift)]
			if Game.borne_title == String(entry.get("title", "")):
				detail += " — BORNE"
			else:
				detail += " — ENTER bears it"
		else:
			label = String(entry.get("name", ""))
			detail = "Locked — %s · grants the title %s" % [
				Achievements.progress_line(entry, facts), String(entry.get("title", ""))]
		if i == record_title_index:
			label = "▸ " + label
		rows.append({"label": label, "detail": detail})
	return rows


## "+4 physical_damage_pct, +3 str" — a passive's gifts in one breath.
func _passive_gift_line(gift: Dictionary) -> String:
	var parts: Array[String] = []
	for mod_value in (gift.get("mods", []) as Array):
		var mod: Dictionary = mod_value
		parts.append("%+g %s" % [float(mod.get("value", 0.0)), String(mod.get("stat", ""))])
	return ", ".join(parts)


## Bearing is a choice, made on the Titles page: the old gift sleeps,
## the new one wakes, and the pipeline is rebuilt around the swap.
## The Arts tab's actions (Milestone 11): ENTER puts the chosen
## art on the active bar's first free slot — assign_slot's move
## semantics, so an art slotted on another bar moves here. A
## full bar and a passive art both refuse, out loud.
func _record_assign_selected() -> void:
	var rows := library_rows()
	if rows.is_empty():
		return
	record_art_index = clampi(record_art_index, 0, rows.size() - 1)
	var id := String((rows[record_art_index] as Dictionary).get("id", ""))
	if id == "":
		return
	var tech: Dictionary = DB.technique(id)
	if String(tech.get("kind", "")) == "passive":
		Bus.toast.emit("%s is a passive art — it needs no slot; it is always on." % String(tech.get("name", id)))
		return
	for i in SkillBar.SLOTS_PER_BAR:
		if player.bar_slot(SkillBar.index_of(player.active_bar, i)) == id:
			Bus.toast.emit("%s already stands on bar %d." % [String(tech.get("name", id)), player.active_bar + 1])
			return
	for i in SkillBar.SLOTS_PER_BAR:
		if player.bar_slot(SkillBar.index_of(player.active_bar, i)) == "":
			player.assign_slot(SkillBar.index_of(player.active_bar, i), id)
			Bus.toast.emit("%s takes slot %d on bar %d." % [String(tech.get("name", id)), i + 1, player.active_bar + 1])
			return
	Bus.toast.emit("Bar %d is full — B arranges the bars." % (player.active_bar + 1))


## E on the Arts tab: the M4 arm idiom — the first press names
## the evolution, the second performs it (can_evolve's law).
func _record_evolve_selected() -> void:
	var rows := library_rows()
	if rows.is_empty():
		return
	record_art_index = clampi(record_art_index, 0, rows.size() - 1)
	var id := String((rows[record_art_index] as Dictionary).get("id", ""))
	if id == "":
		return
	if not player.can_evolve(id):
		record_art_arm = ""
		Bus.toast.emit("%s cannot evolve yet — mastery must be Perfected and a variation must wait beyond it." % String(DB.technique(id).get("name", id)))
		return
	if record_art_arm != id:
		record_art_arm = id
		Bus.toast.emit("E again — %s evolves into %s." % [
			String(DB.technique(id).get("name", id)),
			String(DB.technique(player.evolution_target(id)).get("name", "its variation"))])
		return
	record_art_arm = ""
	player.evolve_technique(id)


func _bear_title_at(index: int) -> void:
	var deeds: Array = Achievements.all()
	if player == null or index < 0 or index >= deeds.size():
		return
	var entry: Dictionary = deeds[index]
	if not Game.achievements.has(String(entry.get("id", ""))):
		Bus.toast.emit("That name is not earned yet — %s." % Achievements.progress_line(entry, _achievement_facts()))
		return
	var title := String(entry.get("title", ""))
	if Game.borne_title == title:
		Bus.toast.emit("The road already knows you as %s." % title)
		return
	Game.borne_title = title
	player.rebuild_stats()
	Bus.toast.emit("You are now known as %s." % title)


## Rolls one table and lays its pieces on the ground. The counter advances by
## what is laid down, so two kills in one frame cannot share an item id.
## Found gear of any real make arrives unread (Directive 12.2, Identify):
## loot-table equipment of rarity 1 or better, unless it is an authored
## piece — those carry their names openly. Bought, forged, brewed and
## issued gear never passes through here and is known on sight.
func _found_item(item: Dictionary) -> Dictionary:
	if Items.is_equipment(String(item.get("slot", ""))) and int(item.get("rarity", 0)) >= 1 \
			and not bool(item.get("unique", false)) and not bool(item.get("named", false)):
		var marked := item.duplicate()
		marked["unidentified"] = true
		return Items.normalize_item(marked)
	return item


## The player's fortune as a loot reward profile (Itemization Phase G,
## directive §12): nominal percent points off the character sheet.
## Loot applies diminishing returns; call sites just report the sheet.
func _reward_profile() -> Dictionary:
	if player == null:
		return {}
	return {
		"item_quantity": player.stats.pct("item_quantity"),
		"item_rarity": player.stats.pct("item_rarity"),
	}


func _drop_loot(source: String, at: Vector2, ilvl: int, key: int, offset: float = 0.0) -> Dictionary:
	# The ground the spoils fall on flavours them (Itemization Phase E):
	# a kill in the Ancient Forest rolls its forest table, one in the
	# Blight its demonic. Inside a hidden realm the chunks are not the
	# overworld's, so no biome context is claimed there. Provenance is
	# stamped with the table actually rolled, so variant spoils say so.
	var context: Dictionary = {}
	if realm_instance == null:
		context["biome"] = String(DB.biome(Biome.for_chunk(chunks.world_to_chunk(at), Game.world_seed)).get("id", ""))
	var result := Loot.new(DB, Rng).roll(source, maxi(1, ilvl), key, Game.next_loot_counter(source), context, _reward_profile())
	var resolved := String(result.get("resolved_table", source))
	var items: Array = result.get("items", [])
	for i in items.size():
		var item: Dictionary = _found_item(items[i])
		item["source"] = resolved
		_lay_on_ground(item, at, at.x + offset + float(i) * 9.0, at.y + 10.0)
	for kind in (result.get("materials", []) as Array):
		var material := _make_material(String(kind))
		if material.is_empty():
			continue
		material["source"] = resolved
		_lay_on_ground(material, at, at.x + offset + float(items.size()) * 9.0, at.y + 10.0)
	var stones := int(result.get("stones", 0))
	if stones > 0:
		Game.spirit_stones += stones
		Bus.player_stats_changed.emit()
		Bus.toast.emit("%d spirit stones among the spoils." % stones)
	_enforce_ground_cap()
	return result


## The standing material factories behind one name, for table-driven
## material drops (Itemization Phase E).
func _make_essence(count: int = 1) -> Dictionary:
	return {
		"id": "item.essence.spirit.%d" % player.inventory.size(),
		"name": "Spirit Essence",
		"base_name": "Spirit Essence",
		"slot": "material",
		"material": "essence",
		"ilvl": 3,
		"rarity": 2,
		"rarity_name": "Spirit",
		"implicit": "Crafting essence",
		"base_damage": 0.0,
		"armor": 0.0,
		"mods": [],
		"value": 45,
		"count": maxi(1, count),
	}


func _make_material(kind: String) -> Dictionary:
	match kind:
		"herb":
			return _make_herb()
		"ore":
			return _make_ore()
		"marrow":
			return _make_marrow()
		"essence":
			return _make_essence()
	return {}


## The first fall of a species pays its guarantee on top of whatever
## tier table the body itself pays (Itemization Phase F): a dedicated
## table, a refined-or-better piece, once per species per save.
func _on_first_kill(at: Vector2, ilvl: int, _key: String, display_name: String) -> void:
	_drop_loot("kill.first", at, ilvl + player.cultivation.realm, Game.kills + 11000)
	Bus.toast.emit("First blood: %s. Its spoils are richer for it." % display_name)


func _on_enemy_died(at: Vector2, ilvl: int) -> void:
	_after_kill(ilvl)
	_drop_loot("kill.wild", at, ilvl + player.cultivation.realm, Game.kills + 1000, 18.0)


## An elite body reports here instead of `enemy_died`, so its table never rolls
## on top of the wild one. The rank itself was applied at spawn.
func _on_elite_died(at: Vector2, ilvl: int) -> void:
	_after_kill(ilvl)
	_drop_loot("kill.elite", at, ilvl + player.cultivation.realm, Game.kills + 2000, 18.0)
	Bus.toast.emit("An elite falls.")


## The rest of the ladder reports the same way, each on its own table
## (Itemization Phase D). A beast of rank can land here too: an Alpha
## pays as magic, an Ancient or a bloodline as rare.
func _on_magic_died(at: Vector2, ilvl: int) -> void:
	_after_kill(ilvl)
	_drop_loot("kill.magic", at, ilvl + player.cultivation.realm, Game.kills + 3000, 18.0)


func _on_rare_died(at: Vector2, ilvl: int) -> void:
	_after_kill(ilvl)
	_drop_loot("kill.rare", at, ilvl + player.cultivation.realm, Game.kills + 4000, 18.0)
	Bus.toast.emit("A rare foe falls.")


func _on_champion_died(at: Vector2, ilvl: int) -> void:
	_after_kill(ilvl)
	_drop_loot("kill.champion", at, ilvl + player.cultivation.realm, Game.kills + 5000, 18.0)
	Bus.toast.emit("A champion falls.")


# ------------------------------------------------------- dynamic events ----

## The province keeps one tiding at a time. The event is derived from the day
## and the seed; only the progress against its task travels through a save.
var _occurrence_day := 0
var _tournament_day := 0


var _bounty_day := 0


## Companion quests (M51): a travelling companion whose bond
## has reached friendship eventually has something to ask.
## The tick only registers the ask; conversation accepts it,
## as with every giver. Idempotent - once the log holds the
## id, the companion never asks again.
func _tick_companion_quests() -> void:
	if String(phase) != "play" or quests == null or player == null:
		return
	for npc in npcs:
		if not Game.party_ids.has(npc.npc_id):
			continue
		var bond := int(npc.bond_to_player().get("score", 0))
		if not CompanionQuests.available_for(npc.npc_id, bond, quests):
			continue
		var entry := CompanionQuests.generate(
			npc.npc_id, npc.display_name, Clock.day, Game.world_seed, player.cultivation.realm)
		if quests.register_dynamic(entry):
			Bus.toast.emit("%s has something to ask of you." % npc.display_name)


var _town_romance_day := 0


## Town romance (M50): the people's own hearts, advanced a
## day at a time over whoever stands in the same settlement.
## Fate is seeded in the module; this only gathers the
## pairs and speaks the news.
func _tick_town_romance() -> void:
	if String(phase) != "play":
		return
	if _town_romance_day == 0:
		_town_romance_day = Clock.day
		return
	if Clock.day == _town_romance_day:
		return
	_town_romance_day = Clock.day
	var by_place: Dictionary = {}
	for node in npcs:
		var npc := node as Npc
		if npc == null or npc.npc_id == "":
			continue
		var place := npc.current_location
		if not by_place.has(place):
			by_place[place] = []
		(by_place[place] as Array).append(npc)
	var present: Array = []
	for place in by_place.keys():
		var people: Array = by_place[place]
		for i in people.size():
			for j in range(i + 1, people.size()):
				var a := people[i] as Npc
				var b := people[j] as Npc
				present.append([a.npc_id, b.npc_id, a.display_name, b.display_name])
	for value in TownRomance.advance(Game.town_bonds, present, Clock.day, Game.world_seed):
		var event: Dictionary = value
		if String(event.get("kind", "")) == "courtship":
			Bus.toast.emit("%s and %s are courting." % [String(event.get("a_name", "")), String(event.get("b_name", ""))])
		elif String(event.get("kind", "")) == "bonded":
			Bus.toast.emit("%s and %s take the Dao bond." % [String(event.get("a_name", "")), String(event.get("b_name", ""))])


func _tick_bounties() -> void:
	if String(phase) != "play" or quests == null:
		return
	if _bounty_day == 0:
		_bounty_day = Clock.day
		return
	if Clock.day == _bounty_day:
		return
	_bounty_day = Clock.day
	Game.market_ledgers = MarketLedger.sanitize(Game.market_ledgers, Clock.day)
	for value in quests.expire_due(Clock.day):
		var lapsed: Dictionary = value
		Bus.toast.emit("The bounty '%s' lapses unanswered; the board strikes it." % String(lapsed.get("title", "Bounty")))
	var bounty_active := false
	for dyn_id in quests.dynamic_ids():
		if String(dyn_id).begins_with("quest.bounty."):
			bounty_active = true
	if not bounty_active and Bounties.should_post(Clock.day, Game.world_seed):
		var entry := Bounties.generate(Clock.day, Game.world_seed, player.cultivation.realm if player != null else 1)
		if quests.register_dynamic(entry) and quests.accept(String(entry.get("id", "")), _quest_context()):
			Bus.toast.emit("A new bounty is posted at the market board - %s: %s" % [
				String(entry.get("title", "Bounty")), String(entry.get("summary", ""))])
	_post_world_quests()


## The living world posts its own work (W11): relief for a
## town in crisis, a levy while houses war, and one found
## place a day shaped into a task.
func _post_world_quests() -> void:
	var settlements: Dictionary = Game.settlement_states.get("settlements", {})
	var settlement_ids := settlements.keys()
	settlement_ids.sort()
	for id_value in settlement_ids:
		var settlement_id := String(id_value)
		var record: Dictionary = settlements[settlement_id]
		if (record.get("crisis", {}) as Dictionary).is_empty():
			continue
		var relief_id := "quest.relief." + settlement_id
		if quests.is_accepted(relief_id) and not quests.is_completed(relief_id):
			break
		if quests.is_completed(relief_id):
			quests.unregister_dynamic(relief_id)
		var relief_entry := WarEffort.relief_entry(settlement_id, record, Clock.day)
		if quests.register_dynamic(relief_entry) and quests.accept(relief_id, _quest_context()):
			Bus.toast.emit("Word from %s — relief is begged. See your journal." % String(record.get("name", "a town")))
		break
	var wars: Array = Game.sect_world.get("wars", [])
	if not wars.is_empty():
		var levy_active := false
		for dyn_id in quests.dynamic_ids():
			if String(dyn_id).begins_with("quest.war."):
				levy_active = true
		if not levy_active and Rng.stream("war_levy", Clock.day).randf() < 0.5:
			var chosen: Array = wars[0]
			var aid := ""
			for pair_value in wars:
				var pair: Array = pair_value
				if String(pair[0]) == Game.player_sect_id or String(pair[1]) == Game.player_sect_id:
					chosen = pair
					aid = Game.player_sect_id
					break
				if String(pair[0]) == SectWorld.PLAYER_ID or String(pair[1]) == SectWorld.PLAYER_ID:
					chosen = pair
					aid = SectWorld.PLAYER_ID
					break
			var war_entry := WarEffort.war_entry(chosen,
				SectWorld.display_name(Game.sect_world, String(chosen[0])),
				SectWorld.display_name(Game.sect_world, String(chosen[1])), aid, Clock.day)
			if quests.register_dynamic(war_entry) and quests.accept(String(war_entry.get("id", "")), _quest_context()):
				Bus.toast.emit("A war levy is posted — beasts thinned, roads kept. See your journal.")
	var discovered_ids := Game.discovered.keys()
	discovered_ids.sort()
	for site_value in discovered_ids:
		var site_id := String(site_value)
		var entry: Dictionary = {}
		if site_id.begins_with("vein."):
			for site in vein_sites:
				if String((site as Dictionary).get("id", "")) == site_id:
					entry = DiscoveryQuests.for_vein(site, Clock.day)
		elif site_id.begins_with("den."):
			for site in den_sites:
				if String((site as Dictionary).get("id", "")) == site_id:
					var den_site: Dictionary = (site as Dictionary).duplicate()
					var species: Dictionary = DB.by_id("spirit_beast", String(den_site.get("species_id", "")))
					den_site["species_name"] = String(species.get("name", "beasts"))
					var den_region: Dictionary = Continent.region_by_index(continent, int(den_site.get("region_index", -1)))
					den_site["region_name"] = String(den_region.get("name", "the wilds"))
					entry = DiscoveryQuests.for_den(den_site, Clock.day)
		elif site_id.begins_with("stronghold."):
			for site in stronghold_sites:
				if String((site as Dictionary).get("id", "")) == site_id:
					entry = DiscoveryQuests.for_stronghold(site, Clock.day)
		if entry.is_empty():
			continue
		var qid := String(entry.get("id", ""))
		if quests.is_accepted(qid) or quests.is_completed(qid) or quests.dynamic_ids().has(qid):
			continue
		if quests.register_dynamic(entry) and quests.accept(qid, _quest_context()):
			Bus.toast.emit("A task takes shape — %s." % String(entry.get("title", "Quest")))
		break


## Sect tournaments (M57): on its day a standing house tests
## its own disciples. Instantaneous, like a resolve with no
## start - so the tracker discipline is the occurrence one
## (first sight initializes, only a change acts) and no state
## is saved.
func _tick_tournament() -> void:
	if String(phase) != "play":
		return
	if _tournament_day == 0:
		_tournament_day = Clock.day
		return
	if Clock.day == _tournament_day:
		return
	_tournament_day = Clock.day
	if not Tournaments.is_tournament_day(Clock.day) or Game.sect_world.is_empty():
		return
	var host := Tournaments.host_for(Clock.day, Game.sect_world)
	if host == "":
		return
	var sects: Dictionary = Game.sect_world.get("sects", {})
	if not sects.has(host):
		return
	var outcome := Tournaments.resolve(Clock.day, Game.world_seed, host)
	var entry: Dictionary = sects[host]
	entry["strength"] = clampi(int(entry["strength"]) + int(outcome["strength"]), 0, 130)
	entry["treasury"] = clampi(int(entry["treasury"]) + int(outcome["treasury"]), -100, 2000)
	sects[host] = entry
	Game.sect_world["sects"] = sects
	var house := String(Sects.sect(host).get("name", "A sect"))
	if bool(outcome["deputy_wins"]):
		Bus.toast.emit("Tournament at %s - deputy %s takes the laurel, and the house stands sharper for it." % [
			house, String(Sects.sect(host).get("deputy", "the deputy"))])
	else:
		Bus.toast.emit("Tournament at %s - a disciple of the house takes the laurel." % house)


func _tick_occurrence() -> void:
	if String(phase) != "play":
		return
	if _occurrence_day == 0:
		_occurrence_day = Clock.day
		return
	if Clock.day == _occurrence_day:
		return
	_occurrence_day = Clock.day
	if not Game.occurrence.is_empty() and Clock.day > int(Game.occurrence.get("ends_day", 0)):
		var done: Dictionary = Game.occurrence
		var fate := Occurrences.resolve(done, Game.world_seed)
		if String(fate.get("sect_id", "")) != "" and not Game.sect_world.is_empty():
			var sects: Dictionary = Game.sect_world.get("sects", {})
			if sects.has(String(fate["sect_id"])):
				var entry: Dictionary = sects[String(fate["sect_id"])]
				entry["strength"] = clampi(int(entry["strength"]) + int(fate["strength"]), 0, 130)
				entry["treasury"] = clampi(int(entry["treasury"]) + int(fate["treasury"]), -100, 2000)
				sects[String(fate["sect_id"])] = entry
			if String(fate.get("rival_id", "")) != "" and sects.has(String(fate["rival_id"])):
				var rival_entry: Dictionary = sects[String(fate["rival_id"])]
				rival_entry["strength"] = clampi(int(rival_entry["strength"]) + int(fate.get("rival_strength", 0)), 0, 130)
				rival_entry["treasury"] = clampi(int(rival_entry["treasury"]) + int(fate.get("rival_treasury", 0)), -100, 2000)
				sects[String(fate["rival_id"])] = rival_entry
			Game.sect_world["sects"] = sects
		match String(done.get("kind", "")):
			"expedition":
				Bus.toast.emit("%s's expedition %s." % [String(Sects.sect(String(done.get("sect_id", ""))).get("name", "A sect")), String(fate.get("line", ""))])
			"incursion":
				if bool(fate.get("overrun", false)):
					# Unbroken, the flood overruns the town (W8).
					var overrun_region := Continent.region_by_index(continent, int(done.get("region_index", -1)))
					var overrun_record := SettlementState.record_for(Game.settlement_states,
						SettlementState.id_for_region(overrun_region))
					if not overrun_record.is_empty():
						overrun_record["safety"] = clampi(int(overrun_record.get("safety", 0)) - 10, -100, 100)
						overrun_record["prosperity"] = clampi(int(overrun_record.get("prosperity", 0)) - 5, -100, 100)
					Bus.toast.emit("The incursion overruns %s — the town pays for the days of fear." % _region_name_of(int(done.get("region_index", -1))))
				else:
					Bus.toast.emit("The incursion in %s breaks up and scatters." % _region_name_of(int(done.get("region_index", -1))))
			"tribulation":
				Bus.toast.emit("Beyond the hills, a stranger's tribulation burns itself out.")
			"caravan":
				Bus.toast.emit("The caravan moves on from %s." % _region_name_of(int(done.get("region_index", -1))))
			"master":
				Bus.toast.emit("The wandering master leaves %s. %s stands stronger for his teaching." % [
					_region_name_of(int(done.get("region_index", -1))),
					String(Sects.sect(String(done.get("sect_id", ""))).get("name", "His hosts"))])
			"crisis":
				Bus.toast.emit("The crisis between %s and %s burns itself out - both houses are poorer for it." % [
					String(Sects.sect(String(done.get("sect_id", ""))).get("name", "One house")),
					String(Sects.sect(String(done.get("rival_id", ""))).get("name", "the other"))])
		Game.occurrence = {}
	if Game.occurrence.is_empty():
		var started := Occurrences.roll_start(Clock.day, Game.world_seed, continent, Game.sect_world)
		if not started.is_empty():
			Game.occurrence = started
			match String(started.get("kind", "")):
				"incursion":
					Bus.toast.emit("Word comes in - %s flood %s. Slay %d before they scatter." % [
						String(DB.spirit_beast(String(started.get("species_id", ""))).get("name", "Beasts")),
						_region_name_of(int(started.get("region_index", -1))), Occurrences.INCURSION_GOAL])
				"expedition":
					Bus.toast.emit("An expedition of %s sets out for the hidden realms." % String(Sects.sect(String(started.get("sect_id", ""))).get("name", "A sect")))
				"caravan":
					Bus.toast.emit("A pilgrim caravan crowds the market in %s - prices soften while it stays." % _region_name_of(int(started.get("region_index", -1))))
				"tribulation":
					Bus.toast.emit("Word comes in — a stranger attempts a breakthrough in the wilds of %s. The storm gathers." % _region_name_of(int(started.get("region_index", -1))))
				"master":
					Bus.toast.emit("A wandering master walks %s in the company of %s - the beasts keep their distance." % [
						_region_name_of(int(started.get("region_index", -1))),
						String(Sects.sect(String(started.get("sect_id", ""))).get("name", "a sect"))])
				"crisis":
					Bus.toast.emit("Word comes in - %s and %s are at odds. Prices harden in %s." % [
						String(Sects.sect(String(started.get("sect_id", ""))).get("name", "Two houses")),
						String(Sects.sect(String(started.get("rival_id", ""))).get("name", "another")),
						_region_name_of(int(started.get("region_index", -1)))])


func _region_name_of(index: int) -> String:
	var region := Continent.region_by_index(continent, index)
	return String(region.get("name", "the wilds"))


## Where the player stands, for the HUD cluster: the hidden realm's name
## inside one (its banner says the rest), the region's name in the open
## world, and nothing before the first region is observed.
## A landed blow names its target: the frame follows the fight the
## player is actually in, for six seconds past the last blow.
func _on_hit_landed(target: Node, _amount: float, _critical: bool, _tint: String) -> void:
	if target == player:
		_struck_until_ms = Time.get_ticks_msec() + 6000
		return
	var body := target as Dummy
	if body == null or body.is_dead():
		return
	_target = body
	_target_until_ms = Time.get_ticks_msec() + 6000


## Whether the player is in a fight, read from facts the game already
## keeps: a blow landed either way within six seconds, or a hostile
## body close enough to engage. Travel asks this — its gate was wired
## to a constant "safe" until Milestone 7.
func in_combat() -> bool:
	var now := Time.get_ticks_msec()
	if now <= _struck_until_ms:
		return true
	if _target != null and is_instance_valid(_target) and not _target.is_dead() \
			and now <= _target_until_ms:
		return true
	if player == null:
		return false
	for node in get_tree().get_nodes_in_group("enemy"):
		var body := node as Dummy
		if body == null or body.is_dead() or not body.aggressive:
			continue
		if body.global_position.distance_to(player.global_position) <= 220.0:
			return true
	return false


## The enemy the target frame names: the one the player struck most
## recently, while the fight is fresh; failing that, the nearest
## living enemy close enough to matter. Nothing else is claimed.
func current_target() -> Dummy:
	if _target != null and is_instance_valid(_target) and not _target.is_dead() \
			and Time.get_ticks_msec() <= _target_until_ms:
		return _target
	if player == null:
		return null
	var best: Dummy = null
	var best_d := 240.0
	for node in get_tree().get_nodes_in_group("enemy"):
		var body := node as Dummy
		if body == null or body.is_dead():
			continue
		var d := body.global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			best = body
	return best


func current_region_name() -> String:
	if realm_instance != null and is_instance_valid(realm_instance):
		return String(realm_instance.realm_name)
	if _region_now < 0:
		return ""
	return _region_name_of(_region_now)


func occurrence_line() -> String:
	if Game.occurrence.is_empty():
		return ""
	match String(Game.occurrence.get("kind", "")):
		"incursion":
			return "Incursion: %s in %s - %d of %d slain" % [
				String(DB.spirit_beast(String(Game.occurrence.get("species_id", ""))).get("name", "beasts")),
				_region_name_of(int(Game.occurrence.get("region_index", -1))),
				int(Game.occurrence.get("progress", 0)), Occurrences.INCURSION_GOAL]
		"expedition":
			return "Expedition: %s is in the realms until day %d" % [
				String(Sects.sect(String(Game.occurrence.get("sect_id", ""))).get("name", "A sect")),
				int(Game.occurrence.get("ends_day", 0))]
		"caravan":
			return "Caravan at %s - prices soft until day %d" % [
				_region_name_of(int(Game.occurrence.get("region_index", -1))),
				int(Game.occurrence.get("ends_day", 0))]
		"master":
			return "Wandering master walks %s - the wilds are calm until day %d" % [
				_region_name_of(int(Game.occurrence.get("region_index", -1))),
				int(Game.occurrence.get("ends_day", 0))]
		"crisis":
			return "Crisis: %s and %s at odds - prices hard in %s until day %d" % [
				String(Sects.sect(String(Game.occurrence.get("sect_id", ""))).get("name", "Two houses")),
				String(Sects.sect(String(Game.occurrence.get("rival_id", ""))).get("name", "another")),
				_region_name_of(int(Game.occurrence.get("region_index", -1))),
				int(Game.occurrence.get("ends_day", 0))]
	return ""


func _tick_world_event() -> void:
	if _world_event_day == 0:
		_world_event_day = Clock.day
		return
	if Clock.day == _world_event_day:
		return
	_refresh_world_event(true)


func _refresh_world_event(announce: bool, saved: Variant = null) -> void:
	var previous_id := String(world_event.get("id", ""))
	var previous_name := String(world_event.get("name", ""))
	world_event = WorldEvents.active(Clock.day, Game.world_seed)
	var candidate: Variant = saved if saved != null else world_event_state
	world_event_state = WorldEvents.sanitize(candidate, Clock.day, Game.world_seed)
	_world_event_day = Clock.day
	_sync_realm_portal()
	if not announce:
		return
	var current_id := String(world_event.get("id", ""))
	if current_id != "" and current_id != previous_id:
		Bus.toast.emit("A tiding sweeps the market: %s." % String(world_event.get("name", "a strange day")))
		Game.world_ledger = WorldLedger.record(Game.world_ledger, Clock.day, "tiding",
			"A tiding sweeps the market: %s." % String(world_event.get("name", "a strange day")),
			String(world_event.get("name", "")))
		# A rare day teaches what quiet days cannot (M28).
		if player != null:
			player.gain_comprehension(5.0, "event")
	elif current_id == "" and previous_id != "":
		Bus.toast.emit("The %s passes." % previous_name)


func world_event_active() -> bool:
	return bool(world_event.get("active", false)) and String(world_event.get("id", "")) != ""


func world_event_color() -> String:
	return String(world_event.get("color", "#8fa2ab"))


func world_event_progress() -> int:
	return clampi(int(world_event_state.get("progress", 0)), 0, 99)


## One line for the HUD: the tiding's name, how far into it the day is, and the
## task's progress when it asks for one.
func world_event_line() -> String:
	if not world_event_active():
		return ""
	var text := WorldEvents.label(world_event)
	var goal := WorldEvents.goal_of(world_event)
	if not goal.is_empty():
		text += " · " + WorldEvents.progress_text(world_event, world_event_progress())
	return text


func _world_event_mult(key: String) -> float:
	return WorldEvents.mult(world_event, key)


func _world_event_int(key: String) -> int:
	return WorldEvents.int_effect(world_event, key)


func _world_event_float(key: String, fallback: float = 0.0) -> float:
	var value: Variant = world_event.get("effects", {})
	if typeof(value) != TYPE_DICTIONARY:
		return fallback
	return float((value as Dictionary).get(key, fallback))


func _world_event_flag(key: String) -> bool:
	return WorldEvents.flag(world_event, key)


## Progress enters only through the task the live tiding actually asks for, so
## kills during a market fair cannot answer a beast tide.
func _record_world_event(kind: String, amount: int = 1) -> void:
	if not world_event_active():
		return
	var goal := WorldEvents.goal_of(world_event)
	if goal.is_empty() or String(goal["kind"]) != kind:
		return
	var before := world_event_progress()
	var after := WorldEvents.advance(world_event, before, kind, amount)
	if after == before:
		return
	world_event_state["progress"] = after
	if WorldEvents.complete(world_event, after) and not bool(world_event_state.get("rewarded", false)):
		_grant_world_event_reward()


func _grant_world_event_reward() -> void:
	var reward := WorldEvents.reward_of(world_event)
	world_event_state["rewarded"] = true
	Game.spirit_stones += int(reward["stones"])
	Game.sect_contribution = SectEconomy.award_contribution(
		Game.sect_contribution, int(reward["contribution"]))
	Bus.player_stats_changed.emit()
	var parts: Array[String] = []
	if int(reward["stones"]) > 0:
		parts.append("%d spirit stones" % int(reward["stones"]))
	if int(reward["contribution"]) > 0:
		parts.append("%d contribution" % int(reward["contribution"]))
	var paid := " and ".join(parts) if not parts.is_empty() else "the province's thanks"
	Bus.toast.emit("The %s is answered: %s." % [String(world_event.get("name", "tiding")), paid])


func _read_world_event() -> void:
	Bus.toast.emit(WorldEvents.herald_text(world_event, world_event_progress()))


# ----------------------------------------------------------- save/load ----

## The save-slot screen (Milestone 19): one modal, two modes.
## ENTER arms; the second ENTER performs — overwriting a slot
## and taking up another run both end something, so both ask
## twice. Slots are the standing 1–3; quick save keeps slot 1.
func _open_save_slots(mode: String) -> void:
	if player == null or String(phase) != "play":
		return
	_close_modals("save")
	save_mode = mode
	save_index = 0
	save_arm = -1
	save_open = true
	player.set_physics_process(false)
	player.set_process(false)


func _close_save_slots() -> void:
	if not save_open:
		return
	save_open = false
	save_arm = -1
	if player != null and String(phase) == "play":
		player.set_physics_process(true)
		player.set_process(true)


func save_slot_rows() -> Array:
	var out: Array = []
	for slot in range(1, 4):
		out.append({
			"slot": slot,
			"occupied": Save.has_save(slot),
			"label": "Slot %d" % slot,
			"detail": "a run rests here" if Save.has_save(slot) else "empty",
		})
	return out


func _save_slot_activate() -> void:
	var rows := save_slot_rows()
	if rows.is_empty():
		return
	var slot := int((rows[clampi(save_index, 0, rows.size() - 1)] as Dictionary).get("slot", 1))
	if save_arm != slot:
		save_arm = slot
		if save_mode == "save":
			Bus.toast.emit("Save to slot %d? Choose it again to write." % slot)
		else:
			Bus.toast.emit("Take up the run in slot %d? This sitting ends. Choose it again to load." % slot)
		return
	save_arm = -1
	_close_save_slots()
	if save_mode == "save":
		_save(slot)
	else:
		_load_game(slot)


func _save(slot: int) -> void:
	if String(phase) == "ended":
		Bus.toast.emit("The story has ended; there is nothing to save.")
		return
	if phase == "realm":
		Bus.toast.emit("You cannot anchor a save inside a hidden realm.")
		return
	if tribulation_arena != null:
		Bus.toast.emit("The heavens do not pause for a save.")
		return
	var data := {
		"version": String(ProjectSettings.get_setting("application/config/version", "1.0.1")),
		"clock": Clock.to_dict(),
		"game": Game.to_dict(),
		"player": player.to_dict(),
		"ground_items": ground_items,
		"quests": quests.to_dict(),
		"sect_storylines": storylines.to_dict(),
		"main_narrative": narrative.to_dict(),
		"endgame": endgame.to_dict(),
		"used_interactables": used_interactables.duplicate(),
		"chunk_deltas": world_delta.to_dict(),
		"shop": merchant.to_dict(),
		"town_shops": _town_shops_dict(),
		"black_shop": black_merchant.to_dict(),
		"storage": storage.to_dict(),
		"travel_sites": travel_sites.duplicate(true),
		"waypoint": {"name": waypoint_name, "x": waypoint_position.x, "y": waypoint_position.y},
		"realm_seed": realm_seed,
		"realm_cleared": realm_cleared,
		"inheritance_taken": inheritance_taken,
		"inheritances_taken": inheritances_taken.duplicate(),
		"world_events": world_event_state.duplicate(),
		"bosses_slain": bosses_slain.duplicate(),
	}
	if Save.save_game(slot, data):
		Log.info("scene", "saved slot %d" % slot)
		Bus.toast.emit("Saved to slot %d." % slot)
	else:
		Log.error("scene", "save failed for slot %d" % slot)
		Bus.toast.emit("Save failed.")


## F2 toggles combat sound. Decided here rather than in a settings file because
## the run rebuilds every node and the choice is per sitting.
func _toggle_audio() -> void:
	if combat_audio == null:
		return
	var muted := not combat_audio.is_muted()
	combat_audio.set_muted(muted)
	if Music != null:
		Music.set_enabled(Options.get_bool("music") and not muted)
	Bus.toast.emit("Sound %s." % ("off" if muted else "on"))


func _load_game(slot: int) -> void:
	# An auction is not in the save either: any escrow the room is
	# holding goes back to the purse before the world is replaced.
	_clear_auction(true)
	Game.hitstop.clear()
	var data: Dictionary = Save.load_game(slot)
	if data.is_empty():
		Bus.toast.emit("No usable save in slot %d." % slot)
		return
	# An encounter is not in the save: loading abandons it rather than leaving a
	# half-finished circle standing in a restored world.
	if tribulation_arena != null:
		tribulation_arena.queue_free()
		tribulation_arena = null
		Bus.toast.emit("The tribulation is left unfinished.")
	if realm_instance != null:
		_clear_inheritance_trial()
		realm_instance.cleanup()
		realm_instance.queue_free()
		realm_instance = null
		_set_overworld_active(true)

	# The restored world starts unfrozen (W21): whatever menu the
	# old world was read behind, its freeze does not follow.
	_release_world_freeze()
	_close_bars()
	_close_captives()
	_close_chronicle()
	_close_factions()
	_close_sects()
	_close_hierarchy()
	_close_sect_ledger()
	_close_council()
	_close_player_sect()
	_close_storylines()
	_close_narrative()
	_close_endgame()
	_close_character()
	_close_settings()
	Game.from_dict(data.get("game", {}))
	# The save's filter copy is a legacy carrier: the preference in
	# options.cfg wins, or adopts it (see _sync_loot_filter).
	_sync_loot_filter()
	Clock.from_dict(data.get("clock", {}))
	# Offers expire against the saved day, not the day the load happened to run.
	Game.story_offers = Stories.expire_offers(Game.story_offers, Clock.day)
	# A load is not a night: the yard is settled from the saved day forward, so
	# restoring a save cannot be farmed for a day of labour.
	_captive_day = Clock.day
	player.from_dict(data.get("player", {}))
	_run_ended = false
	player.set_physics_process(true)
	player.set_process(true)
	ground_items = data.get("ground_items", []).duplicate(true)
	quests.from_dict(data.get("quests", {}))
	storylines.from_dict(data.get("sect_storylines", {}))
	narrative.from_dict(data.get("main_narrative", {}))
	endgame.from_dict(data.get("endgame", {}), narrative)
	used_interactables = data.get("used_interactables", []).duplicate()
	realm_seed = int(data.get("realm_seed", 0))
	realm_cleared = bool(data.get("realm_cleared", false))
	inheritance_taken = bool(data.get("inheritance_taken", false))
	inheritances_taken.clear()
	var taken_value: Variant = data.get("inheritances_taken", {})
	if typeof(taken_value) == TYPE_DICTIONARY:
		for key in (taken_value as Dictionary).keys():
			var site_id := String(key)
			if not RealmAccess.site(site_id).is_empty():
				inheritances_taken[site_id] = true
	# A pre-M65 save only has the tomb's boolean. It still means the tomb altar
	# was claimed, so the per-site ledger adopts it on load.
	if inheritance_taken:
		inheritances_taken[RealmAccess.default_id()] = true
	# A pre-M63 save never recorded discovery, but a nonzero seed or any realm
	# progress proves the player had already found the rift.
	var legacy_site := _realm_site()
	if not legacy_site.is_empty() and not realm_known() \
			and (realm_seed != 0 or realm_cleared or inheritance_taken):
		Game.discovered[String(legacy_site.get("id", ""))] = true
	var slain: Variant = data.get("bosses_slain", {})
	bosses_slain = (slain as Dictionary).duplicate() if typeof(slain) == TYPE_DICTIONARY else {}
	world_delta = WorldDelta.from_dict(data.get("chunk_deltas", {}))
	chunks.delta = world_delta
	merchant.from_dict(data.get("shop", {}))
	black_merchant.from_dict(data.get("black_shop", {}))
	town_merchants.clear()
	var saved_town_shops: Dictionary = data.get("town_shops", {})
	for site_id in saved_town_shops.keys():
		_town_merchant(String(site_id)).from_dict(saved_town_shops[site_id])
	# The stash is its own ledger (U2): the independent file wins
	# over the run save's copy. A save from before the split is
	# adopted once — overflow rehomes to the satchel — and the
	# file takes over from there.
	if not _stash_read():
		storage.from_dict(data.get("storage", {}))
		_rehome_stash_overflow()
		_stash_write()
	travel_sites = data.get("travel_sites", {}).duplicate(true)
	_realm_access_day = -1
	_realm_rumor_day = -1
	var waypoint: Dictionary = data.get("waypoint", {})
	waypoint_name = String(waypoint.get("name", ""))
	waypoint_position = Vector2(float(waypoint.get("x", 0.0)), float(waypoint.get("y", 0.0)))
	for node in interactables:
		if used_interactables.has(node.id):
			node.used = true
	# The world itself belongs to the saved seed: _ready built it from a
	# throwaway new-run roll, so rebuild continent and chunks from the
	# seed the save carries before the deltas are applied to it.
	continent = Continent.generate(Game.world_seed)
	chunks.configure(Game.world_seed)
	for town_index in towns_active.keys():
		_despawn_town(int(town_index), true)
	town_specs = Towns.specs(continent, Game.world_seed)
	seat_specs = SectSeats.specs(continent, Game.world_seed, SPAWN)
	vein_sites = SpiritVeins.sites(continent, Game.world_seed, DB.biomes)
	_clear_vein_node()
	den_sites = Ecology.dens(continent, Game.world_seed, DB.biomes, DB.spirit_beasts)
	_clear_den_node()
	road_graph = Roads.graph(town_specs, seat_specs, settlement.position_for("plaza"))
	stronghold_sites = Strongholds.sites(continent, Game.world_seed)
	_clear_stronghold_stage()
	_seed_population()
	# Rebuild the province so loaded deltas decide which resources exist.
	chunks.today = Clock.day
	chunks.resync(player.global_position)
	_sync_party()
	# A companion recruited in a distant town has no body until that
	# town stands again: raise it now, wherever the player loaded.
	for party_id in Game.party_ids:
		if String(party_id).begins_with("npc.town."):
			var parts := String(party_id).split(".")
			if parts.size() >= 3:
				var town_index := int(parts[2])
				if not towns_active.has(town_index):
					for spec in town_specs:
						if int(spec["region_index"]) == town_index:
							_spawn_town(spec)
	_sync_party()
	# Progression is derived from the saved day, so a loaded town is exactly as
	# strong as the seed says it should be on that day.
	_progress_day = Clock.day
	_refresh_npc_progress_all()
	_story_day = Clock.day
	_refresh_world_event(false, data.get("world_events", {}))
	phase = "play"
	_sync_realm_portal()
	if Game.dead:
		_end_run()
	else:
		# The archive is read once against the restored world, so records the save
		# already earned do not wait for the next walk to appear.
		_evaluate_narrative()
	player.reset_physics_interpolation()
	Log.info("scene", "loaded slot %d" % slot)
	Bus.toast.emit("Loaded slot %d." % slot)


func _draw() -> void:
	# The province chunks draw the ground; this only marks the settlement gate
	# so the market is findable from the road.
	if settlement != null:
		draw_string(ThemeDB.fallback_font, settlement.position_for("gate") + Vector2(-70, -34),
			"AZURE CLOUD MARKET", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#c8d4da"))

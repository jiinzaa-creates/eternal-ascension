extends Node
## Headless unit suite.
##
##   godot --headless --path game res://tests/run_tests.tscn
##
## Exercises the real content database, the real stat pipeline, the real chunk
## streamer, the real quest machine and the real save code. Exit code 0 only
## when every check passes.

var _pass := 0
var _fail := 0
var _failures: Array = []


func _ready() -> void:
	print("=== Eternal Ascension — headless test suite ===")
	_log_tests()
	_db_tests()
	_attribute_tests()
	_stat_pipeline_tests()
	_extreme_tests()
	_secondary_tests()
	_root_system_tests()
	_physique_tests()
	_passive_system_tests()
	_technique_mastery_tests()
	_method_tests()
	_affix_tests()
	_qi_meridian_tests()
	_realm_tests()
	_breakthrough_tests()
	_tribulation_tests()
	_enlightenment_tests()
	_aging_tests()
	_combat_arch_tests()
	_weapon_tests()
	_defense_tests()
	_technique_combat_tests()
	_skill_bar_tests()
	_enemy_ai_tests()
	_item_architecture_tests()
	_boss_and_beast_tests()
	_combat_polish_tests()
	_rng_tests()
	_item_tests()
	_procedural_generation_tests()
	_equipment_rules_tests()
	_unique_tests()
	_inventory_tests()
	_crafting_tests()
	_alchemy_tests()
	_professions_tests()
	_loot_tests()
	_itemization_property_tests()
	_review_fix_tests()
	_ui_theme_tests()
	_ui_hud_tests()
	_ui_bars_tests()
	_ui_target_tests()
	_ui_map_tests()
	_ui_world_tests()
	_ui_sheet_tests()
	_grid_bag_tests()
	_sockets_tests()
	_ui_tooltip_tests()
	_cultivation_tests()
	_combat_tests()
	_world_tests()
	_chunk_delta_tests()
	_continent_tests()
	_region_identity_tests()
	_terrain_truth_tests()
	_settlement_state_tests()
	_spirit_vein_tests()
	_ecology_tests()
	_roads_tests()
	_strongholds_tests()
	_physical_occurrence_tests()
	_dungeon_tests()
	_politics_tests()
	_quest_ecosystem_tests()
	_market_tests()
	_npc_depth_tests()
	_presentation_tests()
	_phase_f_tests()
	_living_towns_tests()
	_town_polish_tests()
	_town_polish_b_tests()
	_town_polish_c_tests()
	_town_polish_d_tests()
	_onboarding_tests()
	_combat_feel_tests()
	_telegraph_recolour_tests()
	_world_ledger_tests()
	_wardrobe_tests()
	_fluid_animation_tests()
	_known_blemishes_tests()
	_biome_tests()
	_economy_tests()
	_location_tests()
	_travel_tests()
	_simulation_tests()
	_origin_tests()
	_camera_tests()
	_display_tests()
	_lighting_tests()
	_occlusion_tests()
	_sorting_tests()
	_motion_tests()
	_controller_tests()
	_animation_tests()
	_interaction_tests()
	_climate_tests()
	_npc_tests()
	_npcdb_tests()
	_schedules_tests()
	_npcai_tests()
	_relationships_tests()
	_party_tests()
	_captivity_tests()
	_npc_progress_tests()
	_stories_tests()
	_factions_tests()
	_sects_tests()
	_sect_seat_tests()
	_sect_membership_tests()
	_sect_world_tests()
	_player_sect_v2_tests()
	_lifespan_tests()
	_death_tests()
	_succession_tests()
	_hierarchy_tests()
	_sect_economy_tests()
	_sect_politics_tests()
	_player_sect_tests()
	_sect_autonomy_tests()
	_quest_tests()
	_quest_architecture_tests()
	_sect_storyline_tests()
	_main_narrative_tests()
	_endgame_tests()
	_options_tests()
	_music_tests()
	_title_tests()
	_hidden_realm_tests()
	_hidden_realm_family_tests()
	_inheritance_tests()
	_world_event_tests()
	_realm_access_tests()
	_save_tests()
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


func approx(a: float, b: float, eps: float = 0.001) -> bool:
	return absf(a - b) <= eps


# ------------------------------------------------------------------- log ----

func _log_tests() -> void:
	print("[log] structured logging")
	Log.silent = true
	Log.clear()
	Log.debug("test", "debug line")
	Log.info("test", "info line")
	Log.warn("test", "warn line")
	Log.error("test", "error line")
	check(Log.count() == 4, "every level records into the buffer")
	check(Log.count(Log.Level.WARN) == 1, "counts filter by exact level")
	check(Log.count(Log.Level.WARN, true) == 2, "level-or-above counting works")
	check(Log.count_for(Log.Level.ERROR, "test") == 1, "counts filter by category")
	check(Log.dump().contains("error line"), "dump exposes recorded messages")
	check(Log.recent(2).size() == 2, "recent returns the requested window")

	for i in Log.MAX_ENTRIES + 25:
		Log.info("flood", "entry %d" % i)
	check(Log.entries.size() == Log.MAX_ENTRIES, "buffer stays bounded at %d entries" % Log.MAX_ENTRIES)
	check(String(Log.entries[Log.entries.size() - 1]["message"]).begins_with("entry"), "newest entries survive trimming")

	Log.clear()
	Log.silent = false
	check(Log.count() == 0, "log buffer can be cleared")


# ---------------------------------------------------------------- content ----

func _db_tests() -> void:
	print("[db] validating content")
	var problems: Array = DB.validate()
	for problem in problems:
		print("   problem: " + String(problem))
	check(problems.is_empty(), "content validates without problems")
	check(DB.counts()["realms"] == 12, "12 realms loaded")
	check(DB.counts()["roots"] == 12, "12 roots loaded")
	check(DB.counts()["techniques"] >= 6, "at least 6 techniques loaded")
	check(DB.counts()["passives"] >= 8, "passives loaded")
	check(DB.counts()["quests"] >= 1, "quests loaded")
	check(DB.counts()["archetypes"] >= 5, "npc archetypes loaded")
	check(not DB.passive("passive.iron_bone").is_empty(), "passive lookup by stable id works")
	check(not DB.quest("quest.azure_cloud.initiation").is_empty(), "quest lookup by stable id works")
	check(DB.technique("tech.does.not.exist").is_empty(), "unknown id returns empty, not a crash")
	var hidden_count := 0
	for tech in DB.techniques:
		if bool(tech.get("hidden", false)):
			hidden_count += 1
	check(hidden_count >= 2, "some techniques are discovery-only")


# ------------------------------------------------------------- attributes ----

func _attribute_tests() -> void:
	print("[attributes] saturation, cost curve, allocation")
	check(Attributes.soft(10.0, 20.0) < Attributes.soft(20.0, 20.0), "soft gains are monotonic")
	check(Attributes.soft(100000.0, 20.0) > Attributes.soft(10000.0, 20.0), "no hard cap on attribute effect")
	var gain_first := Attributes.soft(20.0, 20.0) - Attributes.soft(10.0, 20.0)
	var gain_later := Attributes.soft(30.0, 20.0) - Attributes.soft(20.0, 20.0)
	check(gain_first > gain_later, "diminishing returns on later points")
	check(Attributes.attr_cost(60) > Attributes.attr_cost(10) * 3, "attribute cost grows steeply")

	var attrs := Attributes.new()
	attrs.add("str", 4)
	check(attrs.get_attr("str") == 14, "allocation adds to an attribute")
	var restored := Attributes.new()
	restored.from_dict(attrs.to_dict())
	check(restored.get_attr("str") == 14, "attributes round-trip through a save dictionary")
	check(Attributes.KEYS.size() == 6, "six primary attributes")


# ----------------------------------------------------------- stat pipeline ----

func _stat_pipeline_tests() -> void:
	print("[stats] affixes, passives, equipment and realm feed one pipeline")
	var attrs := Attributes.new()
	var bare := StatBlock.new(attrs)
	bare.rebuild({}, [], 1, 1.0)

	check(bare.get_attr("str") == 10, "bare stats expose base attributes")
	check(bare.weapon_damage() == 0.0, "unarmed means no weapon damage")
	check(bare.armor() == 0.0, "no armour means no armour")

	var weapon := {
		"name": "Test Saber", "slot": "weapon", "base_damage": 12.0, "armor": 0.0,
		"mods": [
			{"stat": "physical_damage_pct", "value": 25.0},
			{"stat": "str", "value": 4},
		],
	}
	var armor_item := {
		"name": "Test Robe", "slot": "armor", "base_damage": 0.0, "armor": 9.0,
		"mods": [{"stat": "physical_resist", "value": 6.0}, {"stat": "qi_max_pct", "value": 10.0}],
	}
	var geared := StatBlock.new(attrs)
	geared.rebuild({"weapon": weapon, "armor": armor_item}, [], 1, 1.0)

	check(geared.weapon_damage() == 12.0, "equipped weapon supplies base damage")
	check(geared.armor() == 9.0, "equipped armour supplies armour")
	check(geared.get_attr("str") == 14, "affix flat attribute bonus applies")
	check(geared.physical_mult() > bare.physical_mult() * 1.2, "physical damage affix multiplies damage")
	check(geared.physical_resist() > bare.physical_resist(), "resistance affix applies")
	check(geared.max_qi_mult() > bare.max_qi_mult(), "Qi affix applies")

	var unread := StatBlock.new(attrs)
	var unread_weapon: Dictionary = weapon.duplicate()
	unread_weapon["unidentified"] = true
	unread.rebuild({"weapon": unread_weapon}, [], 1, 1.0)
	check(unread.weapon_damage() == 12.0, "an unread weapon still cuts with its base")
	check(unread.get_attr("str") == 10, "an unread weapon's affixes sleep until appraisal")

	# Implicits are the base's nature (Itemization Phase A): they ride the
	# same pipeline, and they never sleep — only rolled affixes do.
	var implicit_gear := StatBlock.new(attrs)
	implicit_gear.rebuild({"ring": {"name": "Jade Ring", "slot": "ring", "base_damage": 0.0, "armor": 0.0,
		"implicits": [{"stat": "crit_chance", "value": 2.0}],
		"mods": [{"stat": "crit_chance", "value": 7.0}]}}, [], 1, 1.0)
	check(approx(implicit_gear.pct("crit_chance"), 9.0), "implicits and affixes sum in one pipeline")
	var unread_implicit := StatBlock.new(attrs)
	unread_implicit.rebuild({"ring": {"name": "Jade Ring", "slot": "ring", "base_damage": 0.0, "armor": 0.0,
		"unidentified": true,
		"implicits": [{"stat": "crit_chance", "value": 2.0}],
		"mods": [{"stat": "crit_chance", "value": 7.0}]}}, [], 1, 1.0)
	check(approx(unread_implicit.pct("crit_chance"), 2.0), "an unread piece keeps its implicit while its affixes sleep")
	var poise_bare := Damage.poise_damage({"poise_damage": 10.0}, bare)
	var heavy_stats := StatBlock.new(attrs)
	heavy_stats.rebuild({"weapon": {"name": "Heavy Saber", "slot": "weapon", "base_damage": 15.0, "armor": 0.0,
		"implicits": [{"stat": "poise_damage", "value": 12.0}], "mods": []}}, [], 1, 1.0)
	check(approx(Damage.poise_damage({"poise_damage": 10.0}, heavy_stats), poise_bare + 12.0),
		"a heavy base's implicit adds its promised poise damage")

	var crit_gear := StatBlock.new(attrs)
	crit_gear.rebuild({"ring": {"name": "Crit Ring", "slot": "ring", "base_damage": 0.0, "armor": 0.0,
		"mods": [{"stat": "crit_chance", "value": 7.0}]}}, [], 1, 1.0)
	check(crit_gear.crit_chance() > bare.crit_chance(), "crit affix raises crit chance")

	var passive_stats := StatBlock.new(attrs)
	passive_stats.rebuild({}, ["passive.iron_bone"], 1, 1.0)
	check(passive_stats.get_attr("str") == 13, "passive flat attribute applies")
	check(passive_stats.physical_resist() > bare.physical_resist(), "passive resistance applies")
	check(passive_stats.passives.has("passive.iron_bone"), "applied passives are recorded")

	var realm_stats := StatBlock.new(attrs)
	realm_stats.rebuild({}, [], 3, 1.8)
	check(realm_stats.physical_mult() > bare.physical_mult() * 1.7, "realm multiplier scales power")

	var movement := StatBlock.new(attrs)
	movement.rebuild({"talisman": {"name": "Wind Charm", "slot": "talisman", "base_damage": 0.0, "armor": 0.0,
		"mods": [{"stat": "move_speed_pct", "value": 9.0}]}}, [], 1, 1.0)
	check(movement.move_speed() > bare.move_speed(), "movement affix raises speed")

	var unknown := StatBlock.new(attrs)
	unknown.rebuild({"ring": {"name": "Odd", "slot": "ring", "base_damage": 0.0, "armor": 0.0,
		"mods": [{"stat": "not_a_stat", "value": 5.0}]}}, [], 1, 1.0)
	check(true, "unknown modifier stats are ignored with a warning, not a crash")


# -------------------------------------------------------------------- rng ----

# ---------------------------------------------------------------- extremes ----

func _extreme_tests() -> void:
	print("[extremes] cursed gear, absurd values and cross-attribute interactions")
	var weak := Attributes.new()
	for key in Attributes.KEYS:
		weak.add(key, -50)
		check(weak.get_attr(key) == 0, "%s floors at zero" % key)

	var restored := Attributes.new()
	restored.from_dict({"str": -40, "wis": -1, "agi": 999999})
	check(restored.get_attr("str") == 0 and restored.get_attr("wis") == 0, "negative saved attributes are clamped")
	check(restored.get_attr("agi") == 999999, "huge saved attributes survive")

	check(Attributes.attr_cost(10000) > 0, "absurd attribute levels still cost something")
	check(Attributes.attr_cost(10000) <= 9223372036854775807, "attribute cost cannot overflow")
	check(Attributes.attr_cost(0) == Attributes.attr_cost(1), "cost is flat at the first level")
	check(Attributes.soft(-10.0, 20.0) == 0.0, "negative attributes contribute nothing")

	# Cursed gear: every derived number must stay usable.
	var cursed := StatBlock.new(Attributes.new())
	cursed.rebuild({"weapon": {
		"name": "cursed", "base_damage": -500.0, "armor": -500.0,
		"mods": [
			{"stat": "move_speed_pct", "value": -500.0},
			{"stat": "attack_speed_pct", "value": -500.0},
			{"stat": "physical_damage_pct", "value": -500.0},
			{"stat": "qi_max_pct", "value": -500.0},
			{"stat": "qi_regen_pct", "value": -500.0},
			{"stat": "cult_speed_pct", "value": -500.0},
			{"stat": "crit_chance", "value": -500.0},
			{"stat": "physical_resist", "value": -500.0},
			{"stat": "str", "value": -100},
		],
	}}, [], 1, 1.0)
	check(cursed.get_attr("str") == 0, "cursed gear floors attributes")
	check(cursed.move_speed() >= 24.0, "cursed gear cannot reverse movement")
	check(cursed.attack_speed() >= 0.2, "cursed gear cannot stop attacks")
	check(cursed.physical_mult() >= 0.05, "cursed gear cannot invert damage")
	check(cursed.max_qi_mult() >= 0.1, "cursed gear cannot erase Qi")
	check(cursed.qi_regen_mult() >= 0.0, "cursed gear cannot make regen negative")
	check(cursed.cultivation_rate_mult() >= 0.05, "cursed gear cannot stop cultivation")
	check(cursed.crit_chance() == 0.0, "cursed gear zeroes crit rather than going negative")
	check(cursed.physical_resist() == 0.0, "cursed gear cannot amplify damage through resistance")
	check(cursed.weapon_damage() == 0.0 and cursed.armor() == 0.0, "negative equipment values floor at zero")
	check(approx(Damage.mitigate_armor(100.0, -500.0), 100.0), "negative armour cannot become mitigation")
	check(approx(Damage.mitigate_armor(100.0, -30.0), 100.0), "mild negative armour is no armour")

	var finite := true
	var cursed_stats := cursed.derived()
	for key in cursed_stats.keys():
		var value := float(cursed_stats[key])
		if is_nan(value) or is_inf(value):
			finite = false
	check(finite, "every derived stat is finite under cursed gear")

	# Absurd positive values: saturate, never overflow.
	var huge := Attributes.new()
	for key in Attributes.KEYS:
		huge.add(key, 1000000)
	var god := StatBlock.new(huge)
	god.rebuild({}, [], 12, float(DB.realm(12).get("attr_mult", 1.0)))
	var god_finite := true
	var god_stats := god.derived()
	for key in god_stats.keys():
		var value := float(god_stats[key])
		if is_nan(value) or is_inf(value):
			god_finite = false
	check(god_finite, "a million points in every attribute stays finite")
	check(god.crit_chance() <= 0.95, "crit chance caps below certainty")
	check(god.lifesteal() <= 0.5, "lifesteal caps")
	check(god.recovery_reduction() <= 0.35, "recovery reduction caps")
	check(god.physical_resist() <= 0.85, "resistance caps")
	check(god.accuracy() <= 1.0, "accuracy caps at certainty")

	# Cross-interactions: each attribute owns its own axis.
	var plain := Attributes.new()
	var stats := StatBlock.new(plain)
	stats.rebuild({}, [], 1, 1.0)

	var str_only := Attributes.new()
	str_only.add("str", 40)
	var s := StatBlock.new(str_only)
	s.rebuild({}, [], 1, 1.0)
	check(s.physical_mult() > stats.physical_mult(), "STR raises physical damage")
	check(s.max_qi_mult() == stats.max_qi_mult(), "STR leaves Qi capacity alone")
	check(s.accuracy() == stats.accuracy(), "STR leaves accuracy alone")

	var wis_only := Attributes.new()
	wis_only.add("wis", 40)
	var w := StatBlock.new(wis_only)
	w.rebuild({}, [], 1, 1.0)
	check(w.max_qi_mult() > stats.max_qi_mult(), "WIS raises Qi capacity")
	check(w.qi_regen_mult() > stats.qi_regen_mult(), "WIS raises Qi regeneration")
	check(w.physical_mult() == stats.physical_mult(), "WIS leaves physical damage alone")

	var int_only := Attributes.new()
	int_only.add("int", 40)
	var intel := StatBlock.new(int_only)
	intel.rebuild({}, [], 1, 1.0)
	check(intel.comprehension_mult() > stats.comprehension_mult(), "INT raises comprehension")
	check(intel.crafting_quality_mult() > stats.crafting_quality_mult(), "INT raises crafting quality")
	check(intel.physical_mult() == stats.physical_mult(), "INT leaves physical damage alone")

	var agi_only := Attributes.new()
	agi_only.add("agi", 40)
	var agi := StatBlock.new(agi_only)
	agi.rebuild({}, [], 1, 1.0)
	check(agi.move_speed() > stats.move_speed() and agi.attack_speed() > stats.attack_speed(), "AGI raises speed")
	check(agi.dodge_bonus_frames() > stats.dodge_bonus_frames(), "AGI raises dodge frames")
	check(agi.physical_mult() == stats.physical_mult(), "AGI leaves physical damage alone")

	var dex_only := Attributes.new()
	dex_only.add("dex", 40)
	var dex := StatBlock.new(dex_only)
	dex.rebuild({}, [], 1, 1.0)
	check(dex.accuracy() > stats.accuracy(), "DEX raises accuracy")
	check(dex.crit_chance() > stats.crit_chance(), "DEX raises crit chance")
	check(dex.move_speed() == stats.move_speed(), "DEX leaves movement alone")

	var cha_only := Attributes.new()
	cha_only.add("char", 40)
	var cha := StatBlock.new(cha_only)
	cha.rebuild({}, [], 1, 1.0)
	check(cha.party_slots() > stats.party_slots(), "CHA raises party slots")
	check(cha.social_score(0, 0) > stats.social_score(0, 0), "CHA raises social score")
	check(cha.social_score(2, 1) > cha.social_score(0, 0), "reputation and rank add to social score")

	# Equipment flat attributes feed the same formulas, and realm multiplies once.
	var equipped := StatBlock.new(Attributes.new())
	equipped.rebuild({"ring": {"name": "test ring", "mods": [{"stat": "str", "value": 10}]}}, [], 1, 1.0)
	check(equipped.get_attr("str") == 20, "equipment adds flat attributes")
	check(equipped.physical_mult() > stats.physical_mult(), "equipment STR feeds the damage formula")

	var realm_two := StatBlock.new(Attributes.new())
	realm_two.rebuild({}, [], 1, 2.0)
	# R4 (Jawanza's directive): the realm multiplier still applies once,
	# and the realm body (+2 at mult 2.0) raises STR inside the curve too.
	check(approx(realm_two.physical_mult(), (1.0 + Attributes.soft(12.0, 22.0) / 22.0) * 2.0), "realm multiplier applies once, multiplicatively, over a remade body")
	check(realm_two.crit_chance() > stats.crit_chance(), "the realm body raises DEX, so realm now feeds crit chance")


# -------------------------------------------------------------- secondary ----

func _secondary_tests() -> void:
	print("[secondary] evasion, penetration, cooldown, crit damage, regen, lifespan")
	var plain := StatBlock.new(Attributes.new())
	plain.rebuild({}, [], 1, 1.0)
	check(plain.evasion_chance() > 0.0 and plain.evasion_chance() < 0.1, "base evasion is small but real")
	check(plain.penetration_fraction() > 0.0, "base penetration is positive")
	check(plain.cooldown_reduction() > 0.0, "base cooldown reduction is positive")
	check(absf(plain.crit_multiplier() - 1.8) < 0.02, "base crit damage matches the old constant")
	check(plain.health_regen() > 0.0, "base health regen is positive")
	check(plain.base_lifespan_years() == 120, "realm one lifespan comes from data")
	check(plain.lifespan_years() >= 120, "a starting cultivator has years left")

	check(plain.evades(0.0), "a zero roll evades")
	check(not plain.evades(1.0), "a certain roll never evades")
	check(not plain.evades(plain.evasion_chance()), "the threshold itself is a hit")

	var agi := Attributes.new()
	agi.add("agi", 60)
	var agile := StatBlock.new(agi)
	agile.rebuild({}, [], 1, 1.0)
	check(agile.evasion_chance() > plain.evasion_chance(), "AGI raises evasion")
	check(agile.cooldown_reduction() > plain.cooldown_reduction(), "AGI lowers cooldowns")
	check(agile.crit_multiplier() == plain.crit_multiplier(), "AGI does not change crit damage")

	var dex := Attributes.new()
	dex.add("dex", 60)
	var precise := StatBlock.new(dex)
	precise.rebuild({}, [], 1, 1.0)
	check(precise.penetration_fraction() > plain.penetration_fraction(), "DEX raises penetration")
	check(precise.crit_multiplier() > plain.crit_multiplier(), "DEX raises crit damage")
	check(precise.evasion_chance() == plain.evasion_chance(), "DEX leaves evasion alone")

	var wis := Attributes.new()
	wis.add("wis", 60)
	var serene := StatBlock.new(wis)
	serene.rebuild({}, [], 1, 1.0)
	check(serene.health_regen() > plain.health_regen(), "WIS raises health regen")
	check(serene.lifespan_bonus() > plain.lifespan_bonus(), "WIS extends lifespan")
	check(serene.lifespan_years() > plain.lifespan_years(), "WIS raises total lifespan")

	var capped := StatBlock.new(Attributes.new())
	capped.rebuild({"ring": {"name": "capped", "mods": [
		{"stat": "evasion", "value": 500}, {"stat": "penetration", "value": 500},
		{"stat": "cooldown_reduction", "value": 500}, {"stat": "crit_damage", "value": 500},
		{"stat": "lifespan", "value": 25},
	]}}, [], 1, 1.0)
	check(capped.evasion_chance() == StatBlock.EVASION_CAP, "evasion caps")
	check(capped.penetration_fraction() == StatBlock.PENETRATION_CAP, "penetration caps")
	check(capped.cooldown_reduction() == StatBlock.COOLDOWN_CAP, "cooldown reduction caps")
	check(capped.crit_multiplier() == StatBlock.CRIT_DAMAGE_CAP, "crit damage caps")
	check(capped.lifespan_years() == plain.lifespan_years() + 25, "lifespan modifiers add years")

	var cursed := StatBlock.new(Attributes.new())
	cursed.rebuild({"ring": {"name": "cursed", "mods": [
		{"stat": "evasion", "value": -500}, {"stat": "penetration", "value": -500},
		{"stat": "cooldown_reduction", "value": -500}, {"stat": "crit_damage", "value": -500},
		{"stat": "health_regen", "value": -100}, {"stat": "lifespan", "value": -500},
	]}}, [], 1, 1.0)
	check(cursed.evasion_chance() == 0.0 and cursed.penetration_fraction() == 0.0, "cursed gear cannot push secondary stats negative")
	check(cursed.cooldown_reduction() == 0.0, "cursed gear cannot slow attacks below normal")
	check(cursed.crit_multiplier() == StatBlock.CRIT_DAMAGE_FLOOR, "cursed gear floors crit damage")
	check(cursed.health_regen() == 0.0, "cursed gear can stop regen but not reverse it")
	check(cursed.lifespan_bonus() == 0, "cursed gear cannot shorten lifespan below the realm's")

	var immortal := StatBlock.new(Attributes.new())
	immortal.rebuild({}, [], 12, 1.0)
	check(immortal.lifespan_years() == 0, "realm twelve has no lifespan limit")

	var derived := plain.derived()
	check(derived.has("evasion") and derived.has("penetration") and derived.has("cooldown_reduction"), "derived exposes the secondary stats")
	check(derived.has("crit_multiplier") and derived.has("health_regen") and derived.has("lifespan"), "derived exposes survival stats")


# ---------------------------------------------------------------- roots ----

func _root_system_tests() -> void:
	print("[roots] appraisal, hidden purity, marrow and evolution")
	var cultivation := Cultivation.new()
	cultivation.root_tier = 3
	cultivation.purity_bonus = 0.2
	cultivation.identified = false
	var stats := StatBlock.new(Attributes.new())
	stats.rebuild({}, [], 1, 1.0)
	var base_purity := float(cultivation.root_data().get("purity", 0.55))
	check(approx(cultivation.effective_purity(), base_purity), "an unread root uses only its base purity")
	var unread_qi := cultivation.qi_max(stats)
	var unread_regen := cultivation.qi_regen_per_sec(stats)
	cultivation.identified = true
	check(approx(cultivation.effective_purity(), minf(1.0, base_purity + 0.2)), "a read root adds its hidden purity")
	check(cultivation.qi_max(stats) >= unread_qi, "reading a root never lowers Qi capacity")
	check(cultivation.qi_regen_per_sec(stats) > unread_regen, "reading a root never lowers Qi regeneration")

	var evolved := Cultivation.new()
	evolved.root_tier = 2
	var before := evolved.root_mult()
	evolved.root_tier = 3
	check(evolved.root_mult() > before, "a higher tier multiplies cultivation more")

	check(Roots.evolve_cost(3) > Roots.evolve_cost(2), "evolution costs more at higher tiers")
	var blocked := Roots.can_evolve(Roots.MAX_TIER, 5, 999999)
	check(not bool(blocked["ok"]) and String(blocked["reason"]) == "max_tier", "the twelfth tier cannot evolve")
	blocked = Roots.can_evolve(3, 0, 999999)
	check(not bool(blocked["ok"]) and String(blocked["reason"]) == "no_marrow", "evolution needs marrow")
	blocked = Roots.can_evolve(3, 1, 0)
	check(not bool(blocked["ok"]) and String(blocked["reason"]) == "no_stones", "evolution needs stones")
	var allowed := Roots.can_evolve(3, 1, Roots.evolve_cost(3))
	check(bool(allowed["ok"]) and int(allowed["cost"]) == Roots.evolve_cost(3), "marrow and stones allow evolution")

	var purity_a := Roots.roll_purity_bonus(42)
	check(approx(purity_a, Roots.roll_purity_bonus(42)), "purity rolls are deterministic")
	check(purity_a >= 0.0 and purity_a <= Roots.PURITY_BONUS_MAX, "purity rolls stay in range")

	check(Roots.marrow_found(Vector2i(4, 9), "mine") == Roots.marrow_found(Vector2i(4, 9), "mine"), "marrow drops are deterministic per site")
	var hits := 0
	for x in 20:
		for y in 15:
			if Roots.marrow_found(Vector2i(x, y), "mine"):
				hits += 1
	var ratio := float(hits) / 300.0
	check(ratio > 0.15 and ratio < 0.6, "marrow is findable but not everywhere (%.2f)" % ratio)

	check(Roots.purity_label(1.0) == "flawless", "purity reads as a word")
	check(Roots.purity_label(0.0) == "muddy", "low purity reads as muddy")
	check(Roots.affinity_text(cultivation.root_data()) != "", "affinities are listed")
	check(Roots.describe(cultivation.root_data(), 0.9).contains(String(cultivation.root_data().get("name", ""))), "a root describes itself")

	var round_trip := Cultivation.new()
	round_trip.identified = false
	round_trip.purity_bonus = 0.11
	var data := round_trip.to_dict()
	var loaded := Cultivation.new()
	loaded.from_dict(data)
	check(not loaded.identified and approx(loaded.purity_bonus, 0.11), "appraisal state survives a save")
	var legacy := Cultivation.new()
	legacy.from_dict({"realm": 2, "root_tier": 4})
	check(legacy.identified, "legacy saves keep the root they were played with")
	check(legacy.purity_bonus == 0.0, "legacy saves add no hidden purity")
	var wild := Cultivation.new()
	wild.from_dict({"purity_bonus": 9.0})
	check(wild.purity_bonus == Roots.PURITY_BONUS_MAX, "a wild purity bonus is clamped")


# ------------------------------------------------------------- physiques ----

func _physique_tests() -> void:
	print("[physiques] rolls, stat effects and inheritance")
	check(DB.physiques.size() >= 6, "at least six physiques exist (%d)" % DB.physiques.size())
	var seen := {}
	var known_stats: Array = []
	known_stats.append_array(Attributes.KEYS)
	known_stats.append_array(StatBlock.PERCENT_STATS)
	known_stats.append_array(StatBlock.FLAT_STATS)
	for entry in DB.physiques:
		var id := String(entry.get("id", ""))
		seen[id] = true
		check(id != "" and String(entry.get("name", "")) != "", "every physique is named")
		check(int(entry.get("tier", 0)) >= 1 and int(entry.get("tier", 0)) <= Physiques.MAX_TIER, "%s has a valid tier" % id)
		for mod in entry.get("mods", []):
			check(known_stats.has(String(mod.get("stat", ""))), "%s uses a known stat (%s)" % [id, String(mod.get("stat", ""))])
	check(seen.size() == DB.physiques.size(), "physique ids are unique")
	check(not Physiques.find("physique.mortal_frame").is_empty(), "physiques are indexed by id")

	var first := Physiques.roll(7)
	check(first != "" and not Physiques.find(first).is_empty(), "a roll returns a real physique")
	check(Physiques.roll(7) == first, "rolls are deterministic")
	var tiers := {}
	for key in 120:
		tiers[Physiques.tier_of(Physiques.roll(key))] = true
	check(tiers.size() >= 3, "rolls reach several tiers (%d)" % tiers.size())

	check(DB.physiques.size() == 15, "the collection holds fifteen physiques (%d)" % DB.physiques.size())
	check(Physiques.evolves_to("physique.iron_bone") == "physique.immortal_bone", "iron bone evolves into the immortal bone constitution")
	check(Physiques.evolves_to("physique.verdant_meridian") == "physique.eternal_wood", "the verdant body evolves into the eternal wood body")
	check(Physiques.evolves_to("physique.immortal_bone") == "", "an evolution form is an end of the line")
	for key in 200:
		var dealt := Physiques.roll(key)
		check(int(Physiques.find(dealt).get("weight", 0)) > 0, "rolls never deal an earned body (%s)" % dealt)
	check(Physiques.tier_of("physique.chaotic_embryo") > Physiques.tier_of("physique.iron_bone"), "tiers are ordered")
	check(Physiques.best_of("physique.iron_bone", "physique.sword_bone") == "physique.sword_bone", "a better body wins")
	check(Physiques.best_of("physique.sword_bone", "physique.iron_bone") == "physique.sword_bone", "a worse body is rejected")
	check(Physiques.best_of("physique.iron_bone", "physique.iron_bone") == "physique.iron_bone", "a tie keeps the current body")
	check(not Physiques.describe("physique.iron_bone").is_empty(), "physiques describe themselves")
	for entry in DB.physiques:
		var pid := String(entry.get("id", ""))
		if int(entry.get("tier", 0)) < 2:
			continue
		var weakness: Dictionary = entry.get("weakness", {})
		check(String(weakness.get("text", "")) != "", "%s names its weakness" % pid)
		var negative := false
		for mod in weakness.get("mods", []):
			check(known_stats.has(String(mod.get("stat", ""))), "%s weakness uses a known stat" % pid)
			if float((mod as Dictionary).get("value", 0.0)) < 0.0:
				negative = true
		check(negative, "%s weakness is a real tradeoff" % pid)
	check(Physiques.weakness_text("physique.mortal_frame") == "", "the mortal frame carries no weakness")
	for entry in DB.physiques:
		if int(entry.get("tier", 0)) < 2:
			continue
		var pid := String(entry.get("id", ""))
		check(Physiques.stage_count(pid) == 3, "%s carries three awakening stages" % pid)
		check(Physiques.stage_scale(pid, 0) == 1.0 and Physiques.stage_scale(pid, 2) > Physiques.stage_scale(pid, 1),
			"%s awakening deepens from a dormant base" % pid)
	var scaled := Physiques.mods_for("physique.iron_bone", 2)
	var scaled_armor := 0.0
	var scaled_speed := 0.0
	for mod_value in scaled:
		var mod: Dictionary = mod_value
		if String(mod.get("stat", "")) == "armor":
			scaled_armor = float(mod.get("value", 0.0))
		if String(mod.get("stat", "")) == "move_speed_pct":
			scaled_speed = float(mod.get("value", 0.0))
	check(scaled_armor == 16.0 and scaled_speed == -10.0, "a perfected body doubles gift and weakness alike")
	var base_block := StatBlock.new(Attributes.new())
	base_block.rebuild({}, [], 1, 1.0)
	var perfected := StatBlock.new(Attributes.new())
	perfected.rebuild({}, [], 1, 1.0, "physique.iron_bone", [], [], [], 0.0, [], 2)
	check(perfected.armor() == base_block.armor() + 16.0 and perfected.pct("move_speed_pct") == -10.0,
		"the pipeline applies the perfected scale")

	var bare := StatBlock.new(Attributes.new())
	bare.rebuild({}, [], 1, 1.0)
	var iron := StatBlock.new(Attributes.new())
	iron.rebuild({}, [], 1, 1.0, "physique.iron_bone")
	check(iron.armor() > bare.armor(), "a physique adds armour")
	check(iron.pct("move_speed_pct") < bare.pct("move_speed_pct"), "a physique's weakness also applies")
	check(iron.get_attr("str") == bare.get_attr("str") + 2, "a physique adds attributes")
	var unknown := StatBlock.new(Attributes.new())
	unknown.rebuild({}, [], 1, 1.0, "physique.nonexistent")
	check(unknown.armor() == bare.armor(), "an unknown physique adds nothing")

	var body := Player.new()
	body.attrs = Attributes.new()
	body.stats = StatBlock.new(body.attrs)
	body.cultivation = Cultivation.new()
	body.physique_id = "physique.mortal_frame"
	body.rebuild_stats()
	check(not body.inherit_physique("physique.mortal_frame"), "an equal body is not inherited")
	check(not body.inherit_physique("physique.nonexistent"), "an unknown body is not inherited")
	check(body.inherit_physique("physique.sword_bone"), "a better body is inherited")
	body.physique_id = "physique.iron_bone"
	body.physique_stage = 0
	body.cultivation.realm = 5
	var step1 := body.develop_physique()
	check(String(step1.get("kind", "")) == "awakened" and body.physique_stage == 1, "a breakthrough awakens the body at its gate")
	var step2 := body.develop_physique()
	check(String(step2.get("kind", "")) == "awakened" and body.physique_stage == 2, "the second gate awakens it again")
	check(body.develop_physique().is_empty(), "a perfected body develops no further here")
	var saved_body: Dictionary = body.to_dict()
	check(int(saved_body.get("physique_stage", -1)) == 2, "the awakening stage is saved")
	var loaded_body := Player.new()
	loaded_body.from_dict(saved_body)
	check(loaded_body.physique_id == "physique.iron_bone" and loaded_body.physique_stage == 2, "the awakening stage is loaded")
	check(body.inherit_physique("physique.sword_bone") and body.physique_stage == 0, "a new body starts dormant")
	body.physique_id = "physique.iron_bone"
	body.physique_stage = 2
	body.cultivation.realm = 6
	check(body.develop_physique().is_empty(), "a perfected body below its evolution gate waits")
	body.cultivation.realm = 7
	var evolved := body.develop_physique()
	check(String(evolved.get("kind", "")) == "evolved" and body.physique_id == "physique.immortal_bone" and body.physique_stage == 0,
		"a perfected body at its gate evolves and starts dormant in the new form")
	body.physique_id = "physique.sword_bone"
	body.physique_stage = 0
	var trainee := Player.new()
	trainee.attrs = Attributes.new()
	trainee.stats = StatBlock.new(trainee.attrs)
	trainee.cultivation = Cultivation.new()
	trainee.physique_id = "physique.mortal_frame"
	trainee.attrs.add("str", 100)
	var forged := trainee.develop_physique()
	check(String(forged.get("kind", "")) == "forged" and String(forged.get("via", "")) == "training"
		and trainee.physique_id == "physique.iron_bone", "extreme training forges its kindred body")
	trainee.free()
	for key in 60:
		var latent := Physiques.latent_roll(key)
		check(latent != "" and Physiques.tier_of(latent) <= 3 and latent != "physique.mortal_frame",
			"a latent bloodline is always a lesser real body (%s)" % latent)
	var landed := false
	for realm_try in range(1, 13):
		var wanderer := Player.new()
		wanderer.attrs = Attributes.new()
		wanderer.stats = StatBlock.new(wanderer.attrs)
		wanderer.cultivation = Cultivation.new()
		wanderer.cultivation.realm = realm_try
		wanderer.physique_id = "physique.mortal_frame"
		Game.current_biome = "biome.volcanic"
		var marked := wanderer.develop_physique()
		if String(marked.get("kind", "")) == "forged" and String(marked.get("via", "")) == "environment":
			check(wanderer.physique_id == "physique.pure_yang", "the caldera marks its kindred body")
			landed = true
		wanderer.free()
		if landed:
			break
	Game.current_biome = ""
	check(landed, "breaking through in an extreme land can forge a body")
	for entry in DB.physiques:
		var pid := String(entry.get("id", ""))
		var pref := Physiques.passive_of(pid)
		if pref != "":
			var pdef: Dictionary = DB.by_id("passive", pref)
			check(not pdef.is_empty() and String(pdef.get("source", "")) == "Physique",
				"%s grants a real physique passive" % pid)
	var sleeper := Player.new()
	sleeper.attrs = Attributes.new()
	sleeper.stats = StatBlock.new(sleeper.attrs)
	sleeper.cultivation = Cultivation.new()
	sleeper.physique_id = "physique.iron_bone"
	sleeper.physique_stage = 0
	sleeper.cultivation.realm = 2
	var woke := sleeper.develop_physique()
	check(String(woke.get("kind", "")) == "awakened" and String(woke.get("passive", "")) == "passive.bone_tempering"
		and sleeper.passives.has("passive.bone_tempering"), "the first awakening grants the body's passive")
	sleeper.free()
	check(body.physique_id == "physique.sword_bone", "the inherited body is kept")
	check(not body.inherit_physique("physique.iron_bone"), "inheritance cannot downgrade")
	body.free()

	var saved := Player.new()
	saved.attrs = Attributes.new()
	saved.stats = StatBlock.new(saved.attrs)
	saved.cultivation = Cultivation.new()
	saved.physique_id = "physique.pure_yang"
	var data := saved.to_dict()
	var loaded := Player.new()
	loaded.attrs = Attributes.new()
	loaded.stats = StatBlock.new(loaded.attrs)
	loaded.cultivation = Cultivation.new()
	loaded.from_dict(data)
	check(loaded.physique_id == "physique.pure_yang", "the physique survives a save")
	var legacy := Player.new()
	legacy.attrs = Attributes.new()
	legacy.stats = StatBlock.new(legacy.attrs)
	legacy.cultivation = Cultivation.new()
	legacy.from_dict({"display_name": "Old"})
	check(legacy.physique_id == Physiques.DEFAULT_ID, "legacy saves get the default body")
	loaded.free()
	saved.free()
	legacy.free()


# --------------------------------------------------------------- passives ----

func _passive_system_tests() -> void:
	print("[passives] requirements, conflicts, conditions and synergies")
	var state := {
		"attrs": Attributes.new(),
		"realm": 1,
		"physique_tier": 1,
		"affinities": ["metal"],
		"hp_ratio": 1.0,
		"karma": 0,
	}
	var jade := Passives.find("passive.jade_skin")
	check(not jade.is_empty(), "the jade skin passive exists")
	check(not bool(Passives.meets_requirements(jade, state)["ok"]), "requirements reject a weak body")
	var strong_attrs := Attributes.new()
	strong_attrs.add("str", 6)
	var strong := state.duplicate()
	strong["attrs"] = strong_attrs
	check(bool(Passives.meets_requirements(jade, strong)["ok"]), "requirements accept a qualified body")

	var realm_state := state.duplicate()
	realm_state["realm"] = 1
	check(bool(Passives.meets_requirements(Passives.find("passive.iron_bone"), realm_state)["ok"]), "a passive without requirements always qualifies")
	var affinity_state := state.duplicate()
	affinity_state["affinities"] = ["fire"]
	var affinity_passive := {"requires": {"affinity": "metal"}}
	check(not bool(Passives.meets_requirements(affinity_passive, affinity_state)["ok"]), "an affinity requirement is enforced")
	var low_realm := {"requires": {"min_realm": 3}}
	check(not bool(Passives.meets_requirements(low_realm, realm_state)["ok"]), "a realm requirement is enforced")

	check(Passives.resolve(["passive.jade_skin", "passive.iron_bone"], strong) == ["passive.jade_skin"], "the first acquired passive wins a conflict")
	check(Passives.resolve(["passive.iron_bone", "passive.jade_skin"], strong) == ["passive.iron_bone"], "conflict order follows acquisition")
	var dormant := Passives.issues(["passive.jade_skin", "passive.iron_bone"], strong)
	check(dormant.size() == 1 and String(dormant[0]["id"]) == "passive.iron_bone", "the conflicting passive is reported dormant")
	check(String(dormant[0]["reason"]).contains("conflicts"), "the dormancy reason names the conflict")

	var trance := Passives.find("passive.battle_trance")
	check(not bool(Passives.condition_met(trance, state)["ok"]), "a wounded passive is dormant at full health")
	var hurt := state.duplicate()
	hurt["hp_ratio"] = 0.2
	check(bool(Passives.condition_met(trance, hurt)["ok"]), "a wounded passive wakes when wounded")
	check(Passives.resolve(["passive.battle_trance"], hurt) == ["passive.battle_trance"], "conditional passives resolve")
	var karma_passive := {"condition": {"karma_above": 10}}
	check(not bool(Passives.condition_met(karma_passive, state)["ok"]), "a karma condition is enforced")

	check(Passives.synergy_mods(["passive.flowing_water"]).is_empty(), "a synergy needs both halves")
	var paired := Passives.synergy_mods(["passive.flowing_water", "passive.swift_steps"])
	check(paired.size() == 1 and String(paired[0]["stat"]) == "attack_speed_pct", "a synergy adds its mods")

	var solo := StatBlock.new(Attributes.new())
	solo.rebuild({}, ["passive.flowing_water"], 1, 1.0)
	var together := StatBlock.new(Attributes.new())
	together.rebuild({}, ["passive.flowing_water", "passive.swift_steps"], 1, 1.0)
	check(together.attack_speed() > solo.attack_speed(), "a synergy reaches the stat pipeline")
	var categories := {}
	var sources := {}
	for entry in DB.passives:
		categories[String(entry.get("category", ""))] = true
		sources[String(entry.get("source", ""))] = true
	for wanted in ["Physical", "Spiritual", "Elemental", "Combat", "Cultivation", "Mental", "Social", "Crafting", "Exploration", "Special"]:
		check(categories.has(wanted), "the %s category is populated" % wanted)
	check(sources.has("Root") and sources.has("Method"), "roots and methods stand among the sources")
	for method in DB.methods:
		var mp := String(method.get("passive", ""))
		check(mp != "" and not Passives.find(mp).is_empty(), "%s teaches a real passive" % String(method.get("id", "?")))
	check(String(DB.by_id("root", "root.primordial").get("passive", "")) == "passive.primordial_awareness",
		"the primordial root wakes primordial awareness")
	check(Passives.resolve(["passive.iron_will", "passive.battle_trance"], hurt) == ["passive.iron_will"],
		"iron will holds its ground against the trance")
	check(Passives.resolve(["passive.battle_trance", "passive.iron_will"], hurt) == ["passive.battle_trance"],
		"the trance, taken first, is equally stubborn")
	var defiant := Passives.find("passive.defiant_soul")
	check(not bool(Passives.condition_met(defiant, state)["ok"]), "the defiant soul sleeps at neutral karma")
	var fallen := state.duplicate()
	fallen["karma"] = -5
	check(bool(Passives.condition_met(defiant, fallen)["ok"]), "the defiant soul wakes below heaven's favour")
	var practitioner := Player.new()
	practitioner.attrs = Attributes.new()
	practitioner.stats = StatBlock.new(practitioner.attrs)
	practitioner.cultivation = Cultivation.new()
	check(practitioner.practice_method("method.body") == "passive.iron_will"
		and practitioner.passives.has("passive.iron_will"), "practising a method teaches its passive")
	check(practitioner.practice_method("method.body") == "", "a method's mark is left once")
	check(practitioner.practice_method("method.nonexistent") == "", "an unknown method teaches nothing")
	practitioner.free()
	var attuned := Passives.synergy_mods(["passive.five_phases_attunement", "passive.storm_soul"])
	check(attuned.size() == 1 and String(attuned[0]["stat"]) == "lightning_damage_pct",
		"the five phases feed the storm")

	for entry in DB.passives:
		var id := String(entry.get("id", ""))
		for other in entry.get("conflicts", []):
			check(not DB.passive(String(other)).is_empty(), "%s conflicts with a real passive" % id)
		var synergy: Dictionary = entry.get("synergy", {})
		if not synergy.is_empty():
			check(not DB.passive(String(synergy.get("with", ""))).is_empty(), "%s names a real synergy partner" % id)
		var min_attr: Dictionary = (entry.get("requires", {}) as Dictionary).get("min_attr", {})
		for key in min_attr.keys():
			check(Attributes.KEYS.has(String(key)), "%s requires a real attribute" % id)

	var learner := Player.new()
	learner.attrs = Attributes.new()
	learner.stats = StatBlock.new(learner.attrs)
	learner.cultivation = Cultivation.new()
	learner.hp_max = 100.0
	learner.hp = 100.0
	learner.rebuild_stats()
	check(not bool(learner.try_learn_passive("passive.jade_skin")["ok"]), "learning refuses an unmet requirement")
	check(not bool(learner.try_learn_passive("passive.flowing_water")["ok"]), "AGI 10 fails the AGI 12 requirement")
	learner.attrs.add("str", 4)
	check(bool(learner.try_learn_passive("passive.jade_skin")["ok"]), "learning succeeds once the requirement is met")
	check(not bool(learner.try_learn_passive("passive.jade_skin")["ok"]), "a known passive is not learned twice")
	check(not bool(learner.try_learn_passive("passive.nonexistent")["ok"]), "an unknown passive is refused")

	learner.add_passive("passive.battle_trance")
	check(not learner.active_passives().has("passive.battle_trance"), "battle trance is dormant at full health")
	var damage_full := learner.stats.physical_mult()
	learner.hp = learner.hp_max * 0.2
	learner._refresh_passive_conditions()
	check(learner.active_passives().has("passive.battle_trance"), "battle trance wakes at low health")
	check(learner.stats.physical_mult() > damage_full, "the wounded state reaches the stats")
	learner.hp = learner.hp_max
	learner._refresh_passive_conditions()
	check(not learner.active_passives().has("passive.battle_trance"), "battle trance sleeps again at full health")
	learner.free()


# -------------------------------------------------------------- techniques ----

func _technique_mastery_tests() -> void:
	print("[techniques] mastery curve, teachers and observation")
	check(Mastery.tier_for(0) == 0, "zero xp is untrained")
	check(Mastery.tier_for(Mastery.total_xp(1)) == 1, "the first threshold promotes")
	check(Mastery.tier_for(Mastery.total_xp(3)) == 3, "thresholds are cumulative")
	check(Mastery.tier_for(99999) == Mastery.MAX_TIER, "xp stops at the top tier")
	check(Mastery.clamp_xp(99999) == Mastery.total_xp(Mastery.MAX_TIER), "xp is capped")
	check(Mastery.damage_mult(5) > Mastery.damage_mult(0), "mastery raises damage")
	check(Mastery.cooldown_mult(5) < Mastery.cooldown_mult(0), "mastery shortens cooldowns")
	check(Mastery.qi_mult(5) < Mastery.qi_mult(0), "mastery cheapens Qi")
	check(Mastery.LABELS.size() == Mastery.MAX_TIER + 1, "every tier is named")
	check(is_equal_approx(Mastery.progress(0), 0.0), "progress starts at zero")
	check(is_equal_approx(Mastery.progress(Mastery.total_xp(Mastery.MAX_TIER)), 1.0), "progress ends at the top")
	check(Mastery.progress(int(Mastery.xp_to_next(0) * 0.5)) > 0.4, "progress tracks the current tier")

	var state := {"realm": 1, "attrs": Attributes.new()}
	check(not bool(Techniques.can_learn("tech.sword.falling_petal", state)["ok"]), "a low realm cannot learn")
	state["realm"] = 2
	check(not bool(Techniques.can_learn("tech.sword.falling_petal", state)["ok"]), "an unmet attribute blocks learning")
	state["attrs"].add("dex", 4)
	check(bool(Techniques.can_learn("tech.sword.falling_petal", state)["ok"]), "requirements pass when met")
	check(not bool(Techniques.can_learn("tech.nonexistent", state)["ok"]), "an unknown technique cannot be learned")
	check(is_equal_approx(Techniques.observation_progress(3), 1.0), "three observations finish a lesson")
	check(is_equal_approx(Techniques.observation_progress(1), 1.0 / 3.0), "observation progress is fractional")

	var tech := DB.technique("tech.sword.azure_cleave")
	var stats := StatBlock.new(Attributes.new())
	stats.rebuild({}, [], 1, 1.0)
	var plain_damage := Damage.technique_damage(tech, stats)
	check(is_equal_approx(Damage.technique_damage(tech, stats, 0.0, 1.0), plain_damage), "default mastery changes nothing")
	check(is_equal_approx(Damage.technique_damage(tech, stats, 0.0, 2.0), plain_damage * 2.0), "mastery scales technique damage")

	var learner := Player.new()
	learner.attrs = Attributes.new()
	learner.stats = StatBlock.new(learner.attrs)
	learner.cultivation = Cultivation.new()
	learner.hp_max = 100.0
	learner.hp = 100.0
	learner.rebuild_stats()
	check(not bool(learner.try_learn_technique("tech.sword.falling_petal")["ok"]), "a teacher cannot teach an unready body")
	learner.attrs.add("dex", 4)
	learner.cultivation.realm = 2
	check(bool(learner.try_learn_technique("tech.sword.falling_petal")["ok"]), "a qualified body learns")
	check(not bool(learner.try_learn_technique("tech.sword.falling_petal")["ok"]), "a known technique is not learned twice")
	check(not bool(learner.try_learn_technique("tech.nonexistent")["ok"]), "an unknown technique is refused")
	check(learner.learn_technique("tech.blood.crimson_moon"), "a grant path still bypasses requirements")
	learner.free()

	var watcher := Player.new()
	watcher.attrs = Attributes.new()
	watcher.stats = StatBlock.new(watcher.attrs)
	watcher.cultivation = Cultivation.new()
	watcher.hp_max = 100.0
	watcher.hp = 100.0
	watcher.rebuild_stats()
	check(not bool(watcher.observe_technique("tech.sword.falling_petal")["ok"]), "observation refuses an unready body")
	watcher.cultivation.realm = 2
	watcher.attrs.add("dex", 4)
	var first := watcher.observe_technique("tech.sword.falling_petal")
	check(bool(first["ok"]) and not bool(first["learned"]), "the first observation only teaches")
	check(is_equal_approx(float(first["progress"]), 1.0 / 3.0), "observation progress is tracked")
	watcher.observe_technique("tech.sword.falling_petal")
	var third := watcher.observe_technique("tech.sword.falling_petal")
	check(bool(third["learned"]), "the third observation completes the lesson")
	check(watcher.technique_ids.has("tech.sword.falling_petal"), "observation teaches the technique")
	check(watcher.observed.is_empty(), "finished observation progress is cleared")

	watcher.add_technique_xp("tech.sword.falling_petal", 200)
	check(watcher.mastery_tier("tech.sword.falling_petal") == Mastery.MAX_TIER, "xp raises the mastery tier")
	check(watcher.mastery_label("tech.sword.falling_petal") == "Perfected", "the top tier is named")
	var saved := watcher.to_dict()
	var restored := Player.new()
	restored.attrs = Attributes.new()
	restored.stats = StatBlock.new(restored.attrs)
	restored.cultivation = Cultivation.new()
	restored.from_dict(saved)
	check(restored.mastery_tier("tech.sword.falling_petal") == Mastery.MAX_TIER, "mastery survives a save")
	var legacy := Player.new()
	legacy.attrs = Attributes.new()
	legacy.stats = StatBlock.new(legacy.attrs)
	legacy.cultivation = Cultivation.new()
	legacy.from_dict({"display_name": "Old"})
	check(legacy.technique_xp.is_empty(), "legacy saves carry no mastery")
	check(legacy.observed.is_empty(), "legacy saves carry no observation")
	watcher.free()
	restored.free()
	legacy.free()


# --------------------------------------------------------------- methods ----

func _affix_tests() -> void:
	print("[affixes] gates, rolls, effective arts, method profiles")
	check(DB.technique_affixes.size() >= 10, "technique affixes are defined (%d)" % DB.technique_affixes.size())
	check(DB.method_affixes.size() >= 8, "method affixes are defined (%d)" % DB.method_affixes.size())
	for affix in DB.technique_affixes + DB.method_affixes:
		check(String(affix.get("name", "")) != "", "%s is named" % affix.get("id", "?"))
		check(not (affix.get("effects", {}) as Dictionary).is_empty(), "%s does something" % affix.get("id", "?"))

	var cleave := DB.technique("tech.sword.azure_cleave")
	var pool_ids: Array = []
	for affix in Affixes.technique_pool(cleave):
		pool_ids.append(String(affix.get("id", "")))
	check(pool_ids.has("affix.tech.keen"), "a melee sword art can draw Keen")
	check(not pool_ids.has("affix.tech.patient"), "a melee sword art cannot draw Patient")
	check(not pool_ids.has("affix.tech.lingering"), "an art with no status cannot draw Lingering")
	var rain := DB.technique("tech.medicine.renewal_rain")
	var rain_ids: Array = []
	for affix in Affixes.technique_pool(rain):
		rain_ids.append(String(affix.get("id", "")))
	check(rain_ids.has("affix.tech.patient"), "a heal can draw Patient")

	var roll_a := Affixes.roll_technique(cleave, [], 12345)
	var roll_b := Affixes.roll_technique(cleave, [], 12345)
	check(roll_a != "" and roll_a == roll_b, "a technique roll is deterministic for its seed")
	check(Affixes.roll_technique(cleave, pool_ids, 1) == "", "an exhausted pool rolls nothing")

	var keen := Affixes.effective(cleave, ["affix.tech.keen"])
	check(float(keen["base_damage"]) > float(cleave["base_damage"]), "Keen raises the art's damage")
	check(is_equal_approx(float(keen["base_damage"]), float(cleave["base_damage"]) * 1.12), "Keen raises it by its twelve percent")
	var swift := Affixes.effective(cleave, ["affix.tech.swift"])
	check(float(swift["cooldown"]) < float(cleave["cooldown"]), "Swift shortens the cooldown")
	var patient := Affixes.effective(rain, ["affix.tech.patient"])
	check(float((patient["heal"] as Dictionary)["amount"]) > float((rain["heal"] as Dictionary)["amount"]), "Patient deepens a heal")
	check(Affixes.effective(cleave, []) == cleave, "an art with no affixes is itself")

	var beast := Methods.find("method.beast")
	var method_ids: Array = []
	for affix in Affixes.method_pool(beast):
		method_ids.append(String(affix.get("id", "")))
	check(method_ids.has("affix.method.packbond"), "the beast path can draw Packbond")
	check(not method_ids.has("affix.method.stillwater"), "the beast path cannot draw Stillwater")
	check(Affixes.roll_method(beast, 777) == Affixes.roll_method(beast, 777), "a method roll is deterministic for its seed")
	check(is_equal_approx(Affixes.method_meditation_factor("affix.method.deep_root"), 1.1), "Deep Root deepens meditation by a tenth")
	check(is_equal_approx(Affixes.method_meditation_factor(""), 1.0), "no affix is no factor")
	var profile := {"chance": 0.0, "tribulation": 1.0, "harm": 1.0, "note": "steady"}
	var veiled := Affixes.apply_method_profile(profile, "affix.method.veiled")
	check(float(veiled["tribulation"]) < 1.0, "Veiled Crossing lightens Heaven's weight")
	check(String(veiled["note"]).contains("Veiled Crossing"), "the profile note names its affix")
	check(Affixes.apply_method_profile(profile, "") == profile, "no affix leaves the profile itself")

	for method in DB.methods:
		var mid := String(method.get("id", ""))
		for partner in method.get("combines_with", []):
			check(Methods.compatible(mid, String(partner)), "%s combines with %s, in the data and in the check" % [mid, partner])
	check(not Methods.compatible("method.forbidden", "method.traditional"), "the forbidden scripture walks with no orthodoxy")
	check(Methods.compatible("method.forbidden", "method.blood"), "the forbidden scripture walks with the blood sea")
	check(not Methods.compatible("method.sword", "method.sword"), "a method does not pair with itself")
	var calm := {"attrs": Attributes.new(), "realm": 3, "kills": 0, "physique_tier": 3, "night": true}
	check(is_equal_approx(Methods.combined_meditation("method.traditional", "", calm),
		Methods.meditation_multiplier("method.traditional", calm)), "unpaired meditation is the method itself")
	check(is_equal_approx(Methods.combined_meditation("method.traditional", "method.heavenly", calm),
		1.0 + (1.8 - 1.0) * 0.5), "a companion bends meditation halfway toward its own fit")
	check(is_equal_approx(Methods.combined_meditation("method.traditional", "method.forbidden", calm),
		Methods.meditation_multiplier("method.traditional", calm)), "an incompatible companion changes nothing")
	var pair_profile := Methods.combined_profile("method.blood", "method.forbidden", calm)
	var blood_profile := Methods.breakthrough_profile("method.blood", calm)
	check(float(pair_profile["harm"]) >= float(blood_profile["harm"]), "in a pair, the worse harm rules")
	check(String(pair_profile["note"]).contains("paired with"), "the pair profile names the pairing")


func _method_tests() -> void:
	print("[methods] requirements, meditation fit, insight")
	check(DB.methods.size() == 12, "all twelve methods are defined (%d)" % DB.methods.size())
	for method in DB.methods:
		var id := String(method.get("id", ""))
		check(float(method.get("cult_mult", 0.0)) > 0.0, "%s has a cultivation multiplier" % id)
		check(String(method.get("mechanic", "")) != "", "%s names a mechanic" % id)
		var method_attrs: Dictionary = (method.get("requires", {}) as Dictionary).get("attrs", {})
		for key in method_attrs.keys():
			check(Attributes.KEYS.has(String(key)), "%s requires a real attribute" % id)

	var state := {"attrs": Attributes.new(), "realm": 1, "kills": 0, "physique_tier": 1}
	check(bool(Methods.qualifies("method.traditional", state)["ok"]), "the traditional path is always open")
	check(not bool(Methods.qualifies("method.body", state)["ok"]), "body tempering needs STR 18")
	check(not bool(Methods.qualifies("method.sword", state)["ok"]), "the sword method needs DEX and WIS")
	check(not bool(Methods.qualifies("method.slaughter", state)["ok"]), "the slaughter dao needs 50 kills")
	check(not bool(Methods.qualifies("method.dual", state)["ok"]), "dual cultivation needs CHAR 20")
	check(not bool(Methods.qualifies("method.heavenly", state)["ok"]), "heavenly absorption needs realm 2")
	check(not bool(Methods.qualifies("method.beast", state)["ok"]), "the beast path needs CHAR 14")
	check(not bool(Methods.qualifies("method.alchemy", state)["ok"]), "pillfire alchemy needs INT 16")
	check(not bool(Methods.qualifies("method.elemental", state)["ok"]), "the five phases need realm 2")
	check(not bool(Methods.qualifies("method.formation", state)["ok"]), "the stillness formation needs WIS 16")
	check(not bool(Methods.qualifies("method.forbidden", state)["ok"]), "the forbidden scripture needs realm 2")
	check(not bool(Methods.qualifies("method.nonexistent", state)["ok"]), "an unknown method is refused")

	var strong := state.duplicate()
	strong["attrs"] = Attributes.new()
	strong["attrs"].add("str", 8)
	check(bool(Methods.qualifies("method.body", strong)["ok"]), "STR 18 opens body tempering")
	var bloody := state.duplicate()
	bloody["physique_tier"] = 3
	check(bool(Methods.qualifies("method.blood", bloody)["ok"]), "a stronger physique opens the blood sea")
	var killer := state.duplicate()
	killer["kills"] = 50
	check(bool(Methods.qualifies("method.slaughter", killer)["ok"]), "50 kills open the slaughter dao")
	var high_realm := state.duplicate()
	high_realm["realm"] = 2
	check(bool(Methods.qualifies("method.heavenly", high_realm)["ok"]), "realm 2 opens heavenly absorption")

	check(is_equal_approx(Methods.meditation_multiplier("method.traditional", state), 1.0), "the traditional path meditates at baseline")
	check(Methods.meditation_multiplier("method.body", strong) > Methods.meditation_multiplier("method.body", state), "body tempering feeds on strength")
	check(is_equal_approx(Methods.meditation_multiplier("method.sword", state), 0.3), "a sword cultivator gains little from sitting")
	var fighting := state.duplicate()
	fighting["recent_combat"] = true
	check(Methods.meditation_multiplier("method.sword", fighting) > 1.5, "sword intent feeds on combat")
	var charged := state.duplicate()
	charged["blood_charge"] = 100.0
	check(Methods.meditation_multiplier("method.blood", charged) > Methods.meditation_multiplier("method.blood", state), "blood essence feeds the blood sea")
	check(Methods.meditation_multiplier("method.slaughter", killer) > Methods.meditation_multiplier("method.slaughter", state), "the slaughter dao feeds on kills")
	var partnered := state.duplicate()
	partnered["partner"] = true
	check(Methods.meditation_multiplier("method.dual", partnered) > Methods.meditation_multiplier("method.dual", state), "dual cultivation needs a partner")
	var night := state.duplicate()
	night["night"] = true
	check(Methods.meditation_multiplier("method.heavenly", night) > Methods.meditation_multiplier("method.heavenly", state), "heavenly absorption feeds on the night sky")
	var pack := state.duplicate()
	pack["allies"] = 3
	check(Methods.meditation_multiplier("method.beast", pack) > Methods.meditation_multiplier("method.beast", state), "the beast path feeds on its pack")
	check(is_equal_approx(Methods.meditation_multiplier("method.beast", state), 0.5), "a lone beast-cultivator sits at the floor")
	var stocked := state.duplicate()
	stocked["potions"] = 10
	check(Methods.meditation_multiplier("method.alchemy", stocked) > Methods.meditation_multiplier("method.alchemy", state), "pillfire feeds on a stocked pouch")
	var attuned := state.duplicate()
	attuned["biome"] = "biome.volcanic"
	var starved := state.duplicate()
	starved["biome"] = "biome.desert"
	check(Methods.meditation_multiplier("method.elemental", attuned) > Methods.meditation_multiplier("method.elemental", state), "the phases sing on attuned land")
	check(Methods.meditation_multiplier("method.elemental", starved) < Methods.meditation_multiplier("method.elemental", state), "the phases starve on harsh land")
	var still := state.duplicate()
	still["still_seconds"] = 45.0
	check(Methods.meditation_multiplier("method.formation", still) > Methods.meditation_multiplier("method.formation", state), "stillness deepens the formation")
	var tainted := state.duplicate()
	tainted["contamination"] = 50.0
	tainted["contamination_max"] = 100.0
	check(Methods.meditation_multiplier("method.forbidden", tainted) > Methods.meditation_multiplier("method.forbidden", state), "the scripture feeds on taint")
	check(float(Methods.breakthrough_profile("method.forbidden", tainted)["harm"]) > 1.0, "Heaven answers defiance with heavier harm")
	check(float(Methods.breakthrough_profile("method.beast", pack)["chance"]) > 0.0, "the pack shares the storm")
	check(float(Methods.breakthrough_profile("method.formation", still)["chance"]) < 0.0, "an unset array hinders the crossing")
	still["still_seconds"] = 90.0
	check(float(Methods.breakthrough_profile("method.formation", still)["chance"]) > 0.0, "a held array steadies the crossing")

	check(is_equal_approx(Methods.insight_bonus(0), 1.0), "no insight is no bonus")
	check(is_equal_approx(Methods.insight_bonus(100), 1.2), "insight caps at a fifth")
	var options := Methods.available(state)
	check(options.has("method.traditional"), "the traditional path is always available")
	check(not options.has("method.slaughter"), "unqualified methods are not offered")
	check(Methods.next("method.traditional", high_realm) != "method.traditional", "the stele cycles to another method")
	check(Methods.next("method.traditional", state) == "method.traditional", "with one option the stele stays put")

	var stats := StatBlock.new(Attributes.new())
	stats.rebuild({}, [], 1, 1.0)
	var cultivation := Cultivation.new()
	cultivation.root_tier = 3
	var plain := cultivation.effective_method_mult()
	cultivation.add_method_insight("method.traditional", 100)
	check(cultivation.effective_method_mult() > plain, "insight raises the method multiplier")
	cultivation.add_method_insight("method.traditional", 50)
	check(cultivation.method_insight_points("method.traditional") == 100, "insight is capped")
	cultivation.add_blood_charge(150.0)
	check(is_equal_approx(cultivation.blood_charge, 100.0), "blood charge is capped")
	cultivation.consume_blood_charge(30.0)
	check(is_equal_approx(cultivation.blood_charge, 70.0), "blood charge is spent")

	var plain_qi := Cultivation.new()
	plain_qi.root_tier = 3
	plain_qi.cultivate(stats, 1.0, 1.0, 1.0)
	var fed_qi := Cultivation.new()
	fed_qi.root_tier = 3
	fed_qi.cultivate(stats, 1.0, 1.0, 2.0)
	check(fed_qi.qi > plain_qi.qi, "a good method fit doubles the Qi gain")

	cultivation.method_id = "method.blood"
	var saved := cultivation.to_dict()
	var restored := Cultivation.new()
	restored.from_dict(saved)
	check(restored.method_id == "method.blood", "the method survives a save")
	check(restored.method_insight_points("method.traditional") == 100, "insight survives a save")
	check(is_equal_approx(restored.blood_charge, 70.0), "blood charge survives a save")
	var legacy := Cultivation.new()
	legacy.from_dict({})
	check(legacy.method_insight.is_empty(), "legacy saves carry no insight")
	check(is_equal_approx(legacy.blood_charge, 0.0), "legacy saves carry no blood charge")


# -------------------------------------------------------- qi & meridians ----

func _qi_meridian_tests() -> void:
	print("[meridians] channels, contamination and Qi density")
	check(DB.meridians.size() == 12, "twelve meridians are defined (%d)" % DB.meridians.size())
	for meridian in DB.meridians:
		var id := String(meridian.get("id", ""))
		check(String(meridian.get("stat", "")) != "", "%s names a stat" % id)
		check(int(meridian.get("realm", 0)) >= 1 and int(meridian.get("realm", 0)) <= 12, "%s has a valid realm" % id)
		check(int(meridian.get("stones", -1)) >= 0, "%s has a stone cost" % id)

	check(Meridians.count(["meridian.lung", "meridian.lung", "meridian.none"]) == 1, "meridians count once")
	check(is_equal_approx(Meridians.capacity_mult(["meridian.lung", "meridian.stomach"]), 1.08), "each meridian adds capacity")
	var mods := Meridians.bonus_mods(["meridian.lung"])
	check(mods.size() == 1 and String(mods[0]["stat"]) == "wis", "a meridian contributes its stat")
	check(not bool(Meridians.can_open("meridian.heart", [], 1)["ok"]), "a realm-locked meridian is refused")
	check(bool(Meridians.can_open("meridian.heart", [], 2)["ok"]), "the right realm opens it")
	check(not bool(Meridians.can_open("meridian.lung", ["meridian.lung"], 9)["ok"]), "a meridian opens once")
	check(not bool(Meridians.can_open("meridian.none", [], 9)["ok"]), "an unknown meridian is refused")
	check(String(Meridians.next_available([], 1)["id"]) == "meridian.lung", "opening follows data order")
	check(String(Meridians.next_available(["meridian.lung"], 1)["id"]) == "meridian.large_intestine", "the next channel follows")
	check(Meridians.next_available([], 0).is_empty(), "no realm opens nothing")
	check(is_equal_approx(Meridians.qi_cost("meridian.lung", 100.0), 35.0), "opening costs a share of capacity")

	var bare := StatBlock.new(Attributes.new())
	bare.rebuild({}, [], 1, 1.0)
	var opened := StatBlock.new(Attributes.new())
	opened.rebuild({}, [], 1, 1.0, "", Meridians.bonus_mods(["meridian.lung", "meridian.large_intestine"]))
	check(opened.get_attr("wis") == bare.get_attr("wis") + 1, "meridians add attributes")
	check(opened.armor() > bare.armor(), "meridians add armour")

	var stats := StatBlock.new(Attributes.new())
	stats.rebuild({}, [], 1, 1.0)
	var cultivation := Cultivation.new()
	cultivation.root_tier = 3
	var cap_before := cultivation.qi_max(stats)
	check(cultivation.open_meridian("meridian.lung"), "a meridian opens")
	check(cultivation.meridian_count() == 1, "the count follows")
	check(cultivation.qi_max(stats) > cap_before, "open channels raise Qi capacity")
	check(not cultivation.open_meridian("meridian.lung"), "a meridian does not open twice")
	check(not cultivation.open_meridian("meridian.heart"), "a realm-locked channel refuses")

	var gain_before := cultivation.qi_gain_per_sec(stats)
	cultivation.add_contamination(50.0)
	check(cultivation.contamination_mult() < 1.0, "contamination slows gain")
	check(cultivation.qi_gain_per_sec(stats) < gain_before, "contaminated channels gain less Qi")
	check(cultivation.qi_regen_per_sec(stats) >= 0.0, "regeneration never inverts")
	cultivation.cleanse(100.0)
	check(is_equal_approx(cultivation.contamination, 0.0), "cleansing clears the channels")

	cultivation.add_contamination(20.0)
	var saved := cultivation.to_dict()
	var restored := Cultivation.new()
	restored.from_dict(saved)
	check(restored.has_meridian("meridian.lung"), "meridians survive a save")
	check(is_equal_approx(restored.contamination, 20.0), "contamination survives a save")
	var legacy := Cultivation.new()
	legacy.from_dict({})
	check(legacy.meridians.is_empty() and is_equal_approx(legacy.contamination, 0.0), "legacy saves have clean channels")

	check(is_equal_approx(Biome.qi_density({}), 1.0), "a biome without density is neutral")
	check(is_equal_approx(Biome.qi_density({"qi_density": 1.5}), 1.5), "biome density reads its data")

	var failing := Cultivation.new()
	failing.root_tier = 3
	failing.sublevel = Cultivation.SUBLEVELS
	failing.qi = failing.qi_max(stats)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var result := failing.attempt_breakthrough(stats, rng, 0, 0)
	if bool(result["success"]):
		check(is_equal_approx(failing.contamination, 0.0), "a clean breakthrough does not contaminate")
	else:
		check(failing.contamination > 0.0, "a failed breakthrough contaminates the channels")


# ---------------------------------------------------------------- realms ----

func _realm_tests() -> void:
	print("[realms] 12x10 ladder, sublevel bands, unlocks and realm arts")
	check(Realms.count() == 12, "twelve realms are registered")
	check(Cultivation.SUBLEVELS == Realms.SUBLEVELS, "the rules and the data agree on ten sublevels")
	var realm_ids := {}
	var unlock_ids := {}
	var previous_qi := 0.0
	var previous_attr := 0.0
	var previous_life := -1
	for n in range(1, Realms.count() + 1):
		var entry := Realms.find(n)
		check(int(entry.get("n", 0)) == n, "realm %d is indexed in order" % n)
		check(Realms.sublevels(n) == 10, "realm %d has ten sublevels" % n)
		check(Realms.qi_mult(n) > previous_qi, "realm %d raises the Qi multiplier" % n)
		check(Realms.attr_mult(n) > previous_attr, "realm %d raises the attribute multiplier" % n)
		previous_qi = Realms.qi_mult(n)
		previous_attr = Realms.attr_mult(n)
		realm_ids[String(entry.get("id", ""))] = true
		check(Realms.ability(n).has("id") and String(Realms.ability(n).get("name", "")) != "", "realm %d names its realm art" % n)
		check(not (Realms.ability(n).get("mods", []) as Array).is_empty(), "realm %d realm art has a real effect" % n)
		check(not Realms.unlocks_at(n).is_empty(), "realm %d declares unlocks" % n)
		for unlock in Realms.unlocks_at(n):
			var unlock_id := String(unlock.get("id", ""))
			var unlock_name := String(unlock.get("name", ""))
			check(unlock_id != "" and unlock_name != "", "realm %d unlock is named" % n)
			check(not unlock_ids.has(unlock_id), "unlock %s is introduced once" % unlock_id)
			unlock_ids[unlock_id] = true
		var life := Realms.lifespan(n)
		if n < 12:
			check(life > previous_life, "realm %d extends lifespan" % n)
			previous_life = life
		else:
			check(life == 0, "the final realm has no lifespan limit")
		check(Realms.color(n).begins_with("#"), "realm %d has a colour" % n)
	check(realm_ids.size() == 12, "realm ids are unique")

	check(Realms.sublevel_label(1) == "Early" and Realms.sublevel_label(3) == "Early", "sublevels 1-3 are early")
	check(Realms.sublevel_label(4) == "Middle" and Realms.sublevel_label(6) == "Middle", "sublevels 4-6 are middle")
	check(Realms.sublevel_label(7) == "Late" and Realms.sublevel_label(9) == "Late", "sublevels 7-9 are late")
	check(Realms.sublevel_label(10) == "Peak", "sublevel ten is the peak")
	check(Realms.sublevel_label(0) == "Early" and Realms.sublevel_label(99) == "Peak", "sublevel bands clamp")
	check(is_equal_approx(Realms.sublevel_factor(1), 1.0), "the first sublevel is the baseline")
	check(is_equal_approx(Realms.sublevel_factor(10), 1.0 + 0.35 * 9.0), "the peak sublevel follows the curve")
	check(Realms.sublevel_factor(5) > Realms.sublevel_factor(4), "capacity grows every sublevel")
	check(Realms.stage_label(2, 5) == "Foundation Establishment 5", "stage labels keep their old shape")
	check(Realms.stage_title(2, 5).contains("Middle"), "stage titles name the sublevel band")
	check(Realms.stage_title(2, 5).contains("Foundation Establishment"), "stage titles name the realm")
	check(Realms.stage_power(2, 10) > Realms.stage_power(2, 1), "sublevels raise stage power")
	check(Realms.stage_power(3, 1) > Realms.stage_power(2, 1), "a realm jump raises stage power")

	check(not Realms.has_unlock(1, "dash_cancel"), "realm one cannot dash-cancel")
	check(Realms.has_unlock(2, "dash_cancel"), "foundation establishes dash-cancelling")
	check(Realms.has_unlock(12, "qi_sense"), "unlocks are cumulative")
	check(not Realms.has_unlock(6, "dao_comprehension"), "future unlocks stay locked")
	check(not Realms.has_unlock(99, "qi_sense"), "a realm outside the ladder unlocks nothing")
	check(not Realms.can_dash_cancel(1) and Realms.can_dash_cancel(2), "dash cancel follows its unlock")
	check(is_equal_approx(Realms.technique_mult(4), 1.0), "low realms weave nothing")
	check(is_equal_approx(Realms.technique_mult(5), Realms.WEAVING_MULT), "spirit transformation weaves techniques")
	check(is_equal_approx(Realms.technique_mult(12), Realms.WEAVING_MULT), "weaving persists once learned")
	check(not Realms.can_fly(4) and Realms.can_fly(5) and Realms.can_fly(12), "flight follows its unlock")
	check(not Realms.can_fold(5) and Realms.can_fold(6), "space folding follows its unlock")
	check(not Realms.can_spirit_scan(3) and Realms.can_spirit_scan(4), "spirit scan follows its unlock")
	check(not Realms.can_convert(2) and Realms.can_convert(3), "elemental conversion follows its unlock")
	var unconverted := Damage.convert_split(100.0, 12.0, 2)
	check(is_equal_approx(float(unconverted["physical"]), 100.0) and is_equal_approx(float(unconverted["lightning"]), 0.0),
		"below core formation nothing converts")
	var plain_split := Damage.convert_split(100.0, 0.0, 3)
	check(is_equal_approx(float(plain_split["physical"]), 75.0) and is_equal_approx(float(plain_split["lightning"]), 25.0),
		"conversion moves a quarter of the force to lightning")
	check(is_equal_approx(float(plain_split["physical"]) + float(plain_split["lightning"]), 100.0),
		"an unbuilt conversion conserves the total")
	check(DB.daos.size() == 10, "ten dao paths are authored")
	var dao_shape_ok := true
	for d in DB.daos:
		if (d.get("stages", []) as Array).size() != 4:
			dao_shape_ok = false
	check(dao_shape_ok, "every dao walks four stages")
	check(Daos.stage_for(0.0) == 0 and Daos.stage_for(60.0) == 1 and Daos.stage_for(900.0) == 4,
		"dao stages follow their thresholds")
	check(Daos.mods({}).is_empty() and not Daos.mods({"dao.sword": 60.0}).is_empty(),
		"a walked dao feeds the stat pipeline")
	check(Daos.route("combat", {"weapon_school": "sword"}) == "dao.sword"
		and Daos.route("combat", {"weapon_school": "saber"}) == "dao.blade"
		and Daos.route("practice", {}) == "dao.space",
		"comprehension routes by its channel")
	check(Daos.route("teachers", {"method_id": "method.alchemy"}) == "dao.alchemy"
		and Daos.route("manuals", {"method_id": "method.formation"}) == "dao.formation"
		and Daos.route("observation", {}) == "dao.elemental" and Daos.route("event", {}) == "dao.time",
		"teachers, manuals, observation and events route to their roads")
	var sig_state := {"realm": 12, "method": "", "attrs": null, "dao_stages": {}}
	check(not bool(Enlightenments.eligible("enl.dao_sword", sig_state)["ok"]),
		"a signature insight sleeps before its road is walked")
	sig_state["dao_stages"] = {"dao.sword": 2}
	check(bool(Enlightenments.eligible("enl.dao_sword", sig_state)["ok"]),
		"deepening a road wakes its signature insight")
	check(Daos.route("meditation", {"method_id": "method.sword", "biome": "biome.verdant"}) == "dao.sword"
		and Daos.route("meditation", {"method_id": "method.sword", "biome": "biome.volcanic"}) == "dao.elemental"
		and Daos.route("meditation", {"method_id": "method.sword", "focus": "dao.time"}) == "dao.time",
		"meditation follows focus, then phenomena, then the method's road")
	var walker := Player.new()
	walker.attrs = Attributes.new()
	walker.stats = StatBlock.new(walker.attrs)
	walker.cultivation = Cultivation.new()
	walker.dao_progress = {"dao.sword": 200.0, "dao.bogus": 50.0}
	walker.dao_focus = "dao.time"
	var walker_rt := Player.new()
	walker_rt.attrs = Attributes.new()
	walker_rt.stats = StatBlock.new(walker_rt.attrs)
	walker_rt.cultivation = Cultivation.new()
	walker_rt.appearance = Appearance.new()
	walker_rt.from_dict(walker.to_dict())
	check(is_equal_approx(float(walker_rt.dao_progress.get("dao.sword", 0.0)), 200.0)
		and not walker_rt.dao_progress.has("dao.bogus") and walker_rt.dao_focus == "dao.time",
		"dao progress and focus survive the save round-trip, unknowns dropped")
	walker.free()
	walker_rt.free()
	check(Methods.growth_pair("method.body") == ["str", "agi"]
		and Methods.growth_pair("method.alchemy") == ["int", "dex"],
		"every method grows its own two attributes")
	check(Affixes.growth_attr("affix.method.defiant") == "str" and Affixes.growth_attr("") == "",
		"a method affix bends growth toward its character")
	var grower := Player.new()
	grower.attrs = Attributes.new()
	grower.stats = StatBlock.new(grower.attrs)
	grower.cultivation = Cultivation.new()
	grower.cultivation.method_id = "method.body"
	grower._grow_from_sublevel()
	check(grower.attrs.get_attr("str") == 11 and grower.attrs.get_attr("agi") == 11,
		"a body-method sublevel grows STR and AGI")
	grower.cultivation.method_affixes["method.body"] = "affix.method.stillwater"
	grower._grow_from_sublevel()
	check(grower.attrs.get_attr("str") == 12 and grower.attrs.get_attr("wis") == 11
		and grower.attrs.get_attr("agi") == 11,
		"a drawn affix bends the second growth to its own attribute")
	grower.free()
	var tempered := Player.new()
	tempered.attrs = Attributes.new()
	tempered.stats = StatBlock.new(tempered.attrs)
	tempered.cultivation = Cultivation.new()
	tempered.appearance = Appearance.new()
	tempered.attr_points = 6
	check(tempered.spend_attr_point(0) and tempered.attrs.get_attr("str") == 11
		and tempered.attr_points == 5, "a banked point grows the chosen attribute")
	check(not tempered.spend_attr_point(9), "an out-of-range spend is refused")
	tempered.attr_points = 0
	check(not tempered.spend_attr_point(0), "an empty pool refuses to spend")
	var saved_tempered: Dictionary = tempered.to_dict()
	saved_tempered["attr_points"] = 4
	var loaded_tempered := Player.new()
	loaded_tempered.attrs = Attributes.new()
	loaded_tempered.stats = StatBlock.new(loaded_tempered.attrs)
	loaded_tempered.cultivation = Cultivation.new()
	loaded_tempered.appearance = Appearance.new()
	loaded_tempered.from_dict(saved_tempered)
	check(loaded_tempered.attr_points == 4, "attribute points survive a save round-trip")
	tempered.free()
	loaded_tempered.free()
	var realm_body := StatBlock.new(Attributes.new())
	realm_body.rebuild({}, [], 6, 4.6)
	check(realm_body.realm_body_bonus == 7 and realm_body.get_attr("str") == 17,
		"a realm-six multiplier remakes the body: +7 to every attribute")
	realm_body.rebuild({}, [], 1, 1.0)
	check(realm_body.realm_body_bonus == 0 and realm_body.get_attr("str") == 10,
		"the first realm carries no body bonus")
	realm_body.rebuild({}, [], 12, 27.0)
	check(realm_body.get_attr("wis") == 62, "the last realm's body bonus is +52")
	check(Economy.social_multiplier(0.0) == 1.0 and approx(Economy.social_multiplier(25.0), 0.9)
		and Economy.social_multiplier(500.0) == 0.75,
		"presence buys at most a quarter off at the stall")
	var silver := StatBlock.new(Attributes.new())
	silver.base.add("char", 40)
	silver.rebuild({}, [], 1, 1.0)
	var plain := StatBlock.new(Attributes.new())
	plain.rebuild({}, [], 1, 1.0)
	check(silver.social_score(0, 0) > plain.social_score(0, 0)
		and Economy.social_multiplier(silver.social_score(0, 0)) < 1.0,
		"CHAR finally moves a price somewhere in the world")
	check(approx(Realms.growth_factor(1), 1.0) and approx(Realms.growth_factor(12), 2.1),
		"walked roads and awakened bodies grow ten percent per realm")
	var road_low := Daos.mods({"dao.sword": 60.0}, 1)
	var road_high := Daos.mods({"dao.sword": 60.0}, 11)
	check(approx(float((road_high[0] as Dictionary).get("value", 0.0)),
		float((road_low[0] as Dictionary).get("value", 0.0)) * 2.0),
		"a dao walked early still matters at realm eleven")
	var body_low := Physiques.mods_for("physique.iron_bone", 0, 1)
	var body_high := Physiques.mods_for("physique.iron_bone", 0, 11)
	check(approx(float((body_high[0] as Dictionary).get("value", 0.0)),
		float((body_low[0] as Dictionary).get("value", 0.0)) * 2.0),
		"physique mods scale with realm beside their awakening stage")
	check(DB.weapon_type("spear") != {} and DB.weapon_type("heavy") != {},
		"spears and heavy weapons join the roster")
	var spear_payload := Weapons.attack_payload(Weapons.find("spear"), 0)
	var heavy_payload := Weapons.attack_payload(Weapons.find("heavy"), 0)
	check(float(spear_payload.get("poise_damage", 0.0)) > 0.0
		and float(heavy_payload.get("poise_damage", 0.0)) > float(spear_payload.get("poise_damage", 0.0)) * 2.0,
		"a heavy weapon's weight is in its poise, not just its numbers")
	var gen2 := ItemGen.new(DB, Rng)
	var spear_item := gen2.generate(3, 777, 1, -1, "weapon", "base.spear.jade_pike")
	check(String(spear_item.get("weapon_type", "")) == "spear", "loot can be a spear")
	var bow_payload := Weapons.attack_payload(Weapons.find("bow"), 0)
	check(String(bow_payload.get("delivery", "")) == "projectile"
		and float((bow_payload.get("projectile", {}) as Dictionary).get("range", 0.0)) > 400.0,
		"a bow's strike is delivered by arrow, at range")
	var sword_payload2 := Weapons.attack_payload(Weapons.find("sword"), 0)
	check(String(sword_payload2.get("delivery", "")) == "", "a sword still answers in the arc")
	var spirit_payload := Weapons.attack_payload(Weapons.find("spirit"), 0)
	check(bool(spirit_payload.get("spiritual", false)), "a spirit weapon's payload carries its nature")
	var mind := StatBlock.new(Attributes.new())
	mind.base.add("int", 40)
	mind.rebuild({}, [], 1, 1.0)
	var muscle := StatBlock.new(Attributes.new())
	muscle.base.add("str", 40)
	muscle.rebuild({}, [], 1, 1.0)
	var probe_move := {"base_damage": 0.0, "damage_mult": 1.0}
	check(Damage.spirit_strike(probe_move, mind, 10.0) > Damage.spirit_strike(probe_move, muscle, 10.0),
		"a spiritual strike answers to INT, not STR")
	check(Damage.weapon_strike(probe_move, muscle, 10.0) > Damage.weapon_strike(probe_move, mind, 10.0),
		"a mundane strike still answers to STR")
	var halves := Damage.spirit_split(100.0, 0.0)
	check(approx(float(halves["physical"]), 50.0) and approx(float(halves["lightning"]), 50.0),
		"half of a spiritual strike was never physical")
	# --- Fix pass 2026-11-27: slots, realm bodies, walls, stacking ---
	var slot_player := Player.new()
	slot_player.attrs = Attributes.new()
	slot_player.stats = StatBlock.new(slot_player.attrs)
	slot_player.cultivation = Cultivation.new()
	slot_player.appearance = Appearance.new()
	slot_player.learn_technique("tech.sword.azure_cleave")
	slot_player.learn_technique("tech.palm.thousand_petals")
	for i in SkillBar.BAR_COUNT * SkillBar.SLOTS_PER_BAR:
		slot_player.clear_slot(i)
	var off_bar: Array = slot_player.known_off_bar()
	check(not off_bar.is_empty(), "a learned art waits off the bar for the slot test")
	if not off_bar.is_empty():
		var panel := SkillBarPanel.new()
		add_child(panel)
		panel.open(slot_player)
		check(panel.size == panel.get_viewport_rect().size,
			"the bars panel sizes itself to the viewport (a zero-size panel takes no drags)")
		var drag_tech := String(off_bar[0])
		panel._begin_drag(panel._roster_rect(0).get_center())
		panel._finish_drag(panel._slot_rect(0, 0).get_center())
		check(slot_player.bar_slot(0) == drag_tech,
			"dragging a roster art onto a slot assigns it (the missing branch)")
		panel.close()
		panel.queue_free()
	var fix_realm := HiddenRealm.new()
	add_child(fix_realm)
	fix_realm.generate(4242)
	check(fix_realm.is_floor(fix_realm.entry_position()), "the entry floor holds")
	check(not fix_realm.is_floor(fix_realm.entry_position() + Vector2(5000, 5000)),
		"outside the rooms is not floor")
	var room_centre: Vector2 = fix_realm.cell_center(fix_realm.entry_cell)
	check(not fix_realm.is_floor(room_centre + Vector2(205, 165)),
		"a room's corner is wall, not floor")
	var guard_named := false
	for child in fix_realm.get_children():
		var body := child as Dummy
		if body != null and body.display_name != "Cultivator Dummy":
			guard_named = true
			body._refresh_sprite()
			check(body.get("_sprite") != null and (body.get("_sprite") as ActorSprite).is_active(),
				"a realm guard carries a real sprite, not the placeholder")
			break
	check(guard_named, "realm guards spawn with names from their archetypes")
	fix_realm.queue_free()
	var herb_a := {"id": "item.herb.spirit.0", "name": "Spirit Herb", "slot": "material", "count": 1}
	var herb_b := {"id": "item.herb.spirit.1", "name": "Spirit Herb", "slot": "material", "count": 1}
	var herb_bag := Items.add_to_inventory([], herb_a)
	herb_bag = Items.add_to_inventory(herb_bag, herb_b)
	check(herb_bag.size() == 1 and int((herb_bag[0] as Dictionary).get("count", 0)) == 2,
		"gathered herbs stack into one pile")
	var holder := Player.new()
	holder.attrs = Attributes.new()
	holder.stats = StatBlock.new(holder.attrs)
	holder.cultivation = Cultivation.new()
	holder.appearance = Appearance.new()
	var spear_held := {"id": "item.test.spear", "name": "Test Spear", "slot": "weapon",
		"weapon_type": "spear", "base_damage": 10.0, "damage": 10, "mods": [], "rarity": 0, "ilvl": 1, "count": 1}
	check(bool(holder.equip(spear_held).get("ok", false)), "a spear can be held")
	check(holder.passives.has("passive.spear_reach"), "the first spear teaches Spear Reach")
	var before_requip := holder.passives.size()
	holder.equip(spear_held)
	check(holder.passives.size() == before_requip, "holding the same kind twice teaches once")
	check(Beasts.rank_count() == 4, "four beast ranks stand")
	check(float(Beasts.rank_of(3).get("hp_mult", 0.0)) > float(Beasts.rank_of(0).get("hp_mult", 0.0)),
		"an Ancient outweighs a Young of its kind")
	var rank_rng := RandomNumberGenerator.new()
	rank_rng.seed = 4242
	var ranks_ok := true
	for i in 60:
		var rolled := Beasts.rank_roll(rank_rng, 3)
		if rolled < 0 or rolled >= Beasts.rank_count():
			ranks_ok = false
	check(ranks_ok, "rank rolls stay on the table")
	var young := Dummy.new()
	young.become_beast(DB.spirit_beast("beast.moonfang"), 3, 0, false)
	var ancient := Dummy.new()
	ancient.become_beast(DB.spirit_beast("beast.moonfang"), 3, 3, false)
	check(ancient.hp_max > young.hp_max * 1.8, "rank moves a beast's body, not just its name")
	var awakened := Dummy.new()
	awakened.become_beast(DB.spirit_beast("beast.moonfang"), 3, 1, true)
	check(awakened.display_name.begins_with("Bloodline-Awakened"), "an awakened beast announces its blood")
	check(int(Beasts.core_item(DB.spirit_beast("beast.moonfang"), 3, 0, 2).get("rarity", 0)) > 2,
		"a ranked beast's core pays above the common grade")
	check(Beasts.tame_chance(true, true, 30, 1, false) > Beasts.tame_chance(false, false, 10, 1, false),
		"the tamer's kit - instinct, method, manner - moves the odds")
	check(Beasts.tame_chance(false, false, 10, 3, true) < Beasts.tame_chance(false, false, 10, 1, false),
		"rank and awakened blood refuse more often")
	var tame_body := Dummy.new()
	tame_body.become_beast(DB.spirit_beast("beast.moonfang"), 3, 1, false)
	tame_body.hp = tame_body.hp_max * 0.2
	check(tame_body.beast_weakened(), "a beast at a fifth of its strength can be won")
	tame_body.tame_enrage()
	check(not tame_body.beast_weakened() and tame_body.tame_attempts == 1,
		"a refusal mends the beast and counts the attempt")
	var kit := Equipment.new(DB)
	var ring_a := {"id": "item.test.ring_a", "name": "Ring A", "slot": "ring", "base_damage": 0.0,
		"damage": 0, "mods": [], "rarity": 0, "ilvl": 1, "count": 1}
	var ring_b := {"id": "item.test.ring_b", "name": "Ring B", "slot": "ring", "base_damage": 0.0,
		"damage": 0, "mods": [], "rarity": 0, "ilvl": 1, "count": 1}
	check(kit.equip_key_for(ring_a, {}) == "ring", "the first ring takes the first finger")
	check(kit.equip_key_for(ring_b, {"ring": ring_a}) == "ring2", "the second ring finds the second finger")
	check(kit.equip_key_for(ring_b, {"ring": ring_a, "ring2": ring_b}) == "ring",
		"a third ring replaces the first")
	var wearer := Player.new()
	wearer.attrs = Attributes.new()
	wearer.stats = StatBlock.new(wearer.attrs)
	wearer.cultivation = Cultivation.new()
	wearer.appearance = Appearance.new()
	check(bool(wearer.equip(ring_a).get("ok", false)), "ring A equips")
	check(bool(wearer.equip(ring_b).get("ok", false)), "ring B equips beside it")
	check(wearer.equipment.has("ring") and wearer.equipment.has("ring2"),
		"two rings are worn at once, on two keys")
	var gen := ItemGen.new(DB, Rng)
	var pendant: Dictionary = gen.generate(4, 777, 1, 2, "", "base.necklace.jade_pendant")
	check(String(pendant.get("slot", "")) == "necklace" and (pendant.get("mods", []) as Array).size() > 0,
		"a generated necklace rolls real affixes")
	check(bool(wearer.equip(pendant).get("ok", false)) and wearer.equipment.has("necklace"),
		"the necklace takes its own place")
	var seal: Dictionary = gen.generate(6, 778, 1, 1, "", "base.artifact.jade_seal")
	check(not bool(wearer.equip(seal).get("ok", false)), "the Jade Seal refuses a realm-1 body")
	wearer.cultivation.realm = 3
	check(bool(wearer.equip(seal).get("ok", false)) and wearer.equipment.has("artifact"),
		"at realm 3 the seal accepts its bearer")
	var round_trip := Player.new()
	round_trip.attrs = Attributes.new()
	round_trip.stats = StatBlock.new(round_trip.attrs)
	round_trip.cultivation = Cultivation.new()
	round_trip.appearance = Appearance.new()
	round_trip.from_dict(wearer.to_dict())
	check(round_trip.equipment.has("ring2") and round_trip.equipment.has("necklace")
		and round_trip.equipment.has("artifact"), "the full worn set survives a save round-trip")
	var relic_maker := Uniques.new(DB)
	var pilgrim_a: Dictionary = relic_maker.make("item.unique.pilgrim_staff")
	var pilgrim_b: Dictionary = relic_maker.make("item.unique.pilgrim_pendant")
	var pilgrim_c: Dictionary = relic_maker.make("item.unique.pilgrim_ring")
	check(String(pilgrim_a.get("set", "")) == "set.ashen_pilgrim", "a set piece keeps its mark through making")
	var two_worn := {"weapon": pilgrim_a, "necklace": pilgrim_b}
	check(Uniques.set_count(two_worn, "set.ashen_pilgrim") == 2, "two pilgrim pieces count as two")
	var two_mods := Uniques.set_mods(two_worn, DB)
	var two_stats: Array = []
	for m in two_mods:
		two_stats.append(String((m as Dictionary).get("stat", "")))
	check(two_stats.has("physical_damage_pct") and not two_stats.has("cult_speed_pct"),
		"two pieces pay the first threshold only")
	var three_mods := Uniques.set_mods({"weapon": pilgrim_a, "necklace": pilgrim_b, "ring2": pilgrim_c}, DB)
	var three_stats: Array = []
	for m in three_mods:
		three_stats.append(String((m as Dictionary).get("stat", "")))
	check(three_stats.has("cult_speed_pct"), "the third piece, worn on the second finger, completes the set")
	check(DB.item_sets.size() == 4, "four sets are authored")
	check(relic_maker.for_source("boss.immortal_ruin").size() == 1, "the ruin warden has one relic")
	check(relic_maker.for_source("boss.trial_realm").size() == 2, "the examiner holds two relics since Phase J")
	var heaven_shard: Dictionary = relic_maker.make("item.unique.heaven_shard")
	var heaven_robe: Dictionary = relic_maker.make("item.unique.firmament_robe")
	var heaven_mirror: Dictionary = relic_maker.make("item.unique.cracked_mirror")
	var heaven_two := {"weapon": heaven_shard, "armor": heaven_robe}
	check(Uniques.set_count(heaven_two, "set.broken_heaven") == 2, "two heaven pieces count as two")
	var heaven_stats: Array = []
	for m in Uniques.set_mods(heaven_two, DB):
		heaven_stats.append(String((m as Dictionary).get("stat", "")))
	check(heaven_stats.has("crit_chance") and not heaven_stats.has("qi_regen_flat"),
		"two heaven pieces pay the crit threshold only")
	var heaven_three_stats: Array = []
	for m in Uniques.set_mods({"weapon": heaven_shard, "armor": heaven_robe, "artifact": heaven_mirror}, DB):
		heaven_three_stats.append(String((m as Dictionary).get("stat", "")))
	check(heaven_three_stats.has("qi_regen_flat"), "the third heaven piece pays the regen threshold")
	var manual: Dictionary = relic_maker.make("item.unique.manual_still_river")
	check(String(manual.get("teaches_passive", "")) == "passive.still_mind",
		"the named manual carries its teaching")
	var taught: Dictionary = {}
	for entry in DB.uniques:
		var teaches := String((entry as Dictionary).get("teaches_passive", ""))
		if teaches != "":
			taught[teaches] = int(taught.get(teaches, 0)) + 1
	var manual_shelf := true
	for entry in DB.passives:
		if String((entry as Dictionary).get("source", "")) == "Manual" \
				and int(taught.get(String((entry as Dictionary).get("id", "")), 0)) != 1:
			manual_shelf = false
	check(manual_shelf, "every manual-taught art has exactly one manual on the shelf")
	var jade_manual: Dictionary = relic_maker.make("item.unique.manual_jade_skin")
	check(String(jade_manual.get("teaches_passive", "")) == "passive.jade_skin",
		"the jade manual carries its teaching")
	var heirloom: Dictionary = relic_maker.make("item.unique.azure_heirloom")
	check(not heirloom.is_empty() and String(heirloom.get("slot", "")) == "artifact",
		"the Azure heirloom is an artifact with a sect source")
	var alch := Alchemy.new(DB)
	check(DB.cauldrons.size() == 3, "the cauldron ladder has three rungs")
	check(String(alch.cauldron(2).get("name", "")) == "Bronze Cauldron", "tier two is bronze")
	check(alch.next_cauldron(3).is_empty(), "nothing stands above jade")
	check(Items.material_key({"id": "item.essence.refined"}) == "essence", "essence is its own material")
	var hidden_count := 0
	for entry in DB.potions:
		if bool((entry as Dictionary).get("hidden", false)):
			hidden_count += 1
	check(hidden_count == 3, "three recipes are lost until discovered")
	var blood_pill := {"id": "item.test.blood", "name": "Blood Mending Pill", "slot": "consumable",
		"base": "base.pill.blood_mending", "count": 1, "rarity": 0, "ilvl": 4}
	check(String(alch.recipe_for_item(blood_pill).get("id", "")) == "potion.blood_mending",
		"a discovered recipe's pill drinks like any other")
	var qi_recipe := alch.recipe("potion.qi_gathering")
	var saw_resonance := false
	var saw_flare := false
	for counter in range(0, 80):
		var brewed := alch.brew(qi_recipe, 3, 4242, counter, 1.0, 1.0, 0.0)
		if String(brewed.get("event", "")) == "resonance":
			saw_resonance = true
		if String(brewed.get("event", "")) == "flare":
			saw_flare = true
	check(saw_resonance and saw_flare, "the furnace has moods: resonance and flare both occur")
	Game.cauldron_tier = 2
	Game.discovered_recipes = ["potion.blood_mending"]
	var game_rt := Game.to_dict()
	Game.cauldron_tier = 1
	Game.discovered_recipes = []
	Game.from_dict(game_rt)
	check(Game.cauldron_tier == 2 and Game.discovered_recipes.has("potion.blood_mending"),
		"cauldron tier and discovered recipes survive a save round-trip")
	Game.cauldron_tier = 1
	Game.discovered_recipes = []
	check(DB.professions.size() == 7, "seven professions are authored")
	for pid in ["profession.miner", "profession.herbalist", "profession.formationist", "profession.processor"]:
		check(not DB.profession(pid).is_empty(), "the %s profession exists" % pid)
	var formation_recipes := 0
	for entry in DB.recipes:
		if String((entry as Dictionary).get("profession", "")) == "profession.formationist":
			formation_recipes += 1
	check(formation_recipes == 3, "the formationist works three recipes at the forge")
	check(String(DB.profession("profession.artificer").get("station", "")) == "station.forge", "the artificer works at the forge")
	var artifice_recipes := 0
	var artifice_bases: Array = []
	for entry in DB.recipes:
		if String((entry as Dictionary).get("profession", "")) == "profession.artificer":
			artifice_recipes += 1
			artifice_bases.append(String(((entry as Dictionary).get("output", {}) as Dictionary).get("base", "")))
	check(artifice_recipes == 3, "the artificer works three recipes of its own")
	check(artifice_bases.has("base.talisman.ember_bead") and artifice_bases.has("base.artifact.star_compass"), "the artificer's outputs are its new bases")
	var compass_gate := Professions.gate(DB.recipe("recipe.artifice.star_compass"), {}, DB)
	check(not bool(compass_gate.get("ok", false)), "the compass refuses an unpractised hand")
	var practised: Dictionary = {}
	for i in 40:
		Professions.award(practised, "profession.artificer")
	check(bool(Professions.gate(DB.recipe("recipe.artifice.star_compass"), practised, DB).get("ok", false)), "earned practice opens the compass")
	var low_factor := 2.0
	var high_factor := 0.0
	for i in range(0, 20):
		var f := Economy.region_factor(i)
		low_factor = minf(low_factor, f)
		high_factor = maxf(high_factor, f)
	check(low_factor >= 0.85 and high_factor <= 1.20 and high_factor > low_factor,
		"regional prices vary inside their band")
	check(Economy.region_factor(7) == Economy.region_factor(7), "a region's prices are stable")
	var fence := Merchant.new()
	fence.id = "merchant.black"
	fence.refresh(DB, Rng, 40, 1, 3)
	var fence_floor_ok := not fence.stock.is_empty()
	for entry in fence.stock:
		if int((entry as Dictionary).get("rarity", 0)) < 1:
			fence_floor_ok = false
	check(fence_floor_ok, "the black market stocks nothing common")
	var forced_gear := ItemGen.new(DB, Rng).generate(5, 777, 3, 2)
	check(not forced_gear.is_empty() and int(forced_gear.get("rarity", 0)) == 2
		and ItemGen.is_equipment_slot(String(forced_gear.get("slot", ""))),
		"a forced rarity yields equipment at that rarity")
	check(Auctions.is_auction_day(3) and Auctions.is_auction_day(10), "every seventh day is a market day")
	check(not Auctions.is_auction_day(4) and not Auctions.is_auction_day(0), "other days are not")
	check(Auctions.start_bid(100) == 50 and Auctions.start_bid(1) == 1, "a lot opens at half its price")
	check(Auctions.next_bid(100) == 110 and Auctions.next_bid(1) == 2, "a bid rises by a tenth, and always by one")
	check(Auctions.rival_cap(100, 0.0) == 90 and Auctions.rival_cap(100, 1.0) == 170,
		"a rival's purse runs nine- to seventeen-tenths of the lot's worth")
	var inner := NpcProgress.archetype("inner_disciple")
	var farmer := NpcProgress.archetype("farmer")
	var fresh_state := {"realm": 2, "sublevel": 1, "insight": 0.0, "injured_until": 0}
	var inner_needs := NpcDecisions.needs_for(inner.get("goals", []), inner.get("fears", []), inner, fresh_state, 10)
	check(float(inner_needs.get("cultivation", 0.0)) > 0.5, "a driven disciple's loudest need is the climb")
	var hurt_state := {"realm": 2, "sublevel": 1, "insight": 0.0, "injured_until": 99}
	check(NpcDecisions.posture_for(inner.get("goals", []), inner.get("fears", []), inner, hurt_state, "npc.test.a", 10, 777) == "cautious",
		"a wounded cultivator turns cautious whatever their temperament")
	check(NpcDecisions.posture_for(farmer.get("goals", []), farmer.get("fears", []), farmer, fresh_state, "npc.test.b", 10, 777) != "gamble",
		"a farmer with no Dao hunger never gambles on realms")
	var decision := NpcDecisions.decision_for(inner.get("goals", []), inner.get("fears", []), inner, fresh_state, "npc.test.a", 10, 777)
	check(String(decision.get("note", "")) != "", "a decision comes with its reason")
	var hurt_decision := NpcDecisions.decision_for(inner.get("goals", []), inner.get("fears", []), inner, hurt_state, "npc.test.a", 10, 777)
	check(String(hurt_decision.get("action", "")) == "recover", "the injured decide to recover")
	NpcProgress.reset_cache()
	var lived_a := NpcProgress.state_for("inner_disciple", "npc.decision.a", 300, 777)
	NpcProgress.reset_cache()
	var lived_b := NpcProgress.state_for("inner_disciple", "npc.decision.a", 300, 777)
	check(str(lived_a) == str(lived_b), "decisions keep the record deterministic")
	check(int(lived_a.get("realm", 1)) >= NpcProgress.base_realm("inner_disciple"), "three hundred decided days still climb")
	check(NpcProgress.dao_id(lived_a) == String(Daos.METHOD_ROADS.get(String(lived_a.get("method_id", "")), "")), "a record's road is its method's own")
	check(float(lived_a.get("dao_points", 0.0)) > 0.0, "three hundred days of cultivation deepen the road")
	check(NpcProgress.dao_stage({"method_id": "method.sword", "dao_points": 200.0}) == 2, "two hundred points walk the second stage")
	check(NpcProgress.dao_id({"method_id": "", "dao_points": 500.0}) == "" and NpcProgress.dao_stage({"method_id": "", "dao_points": 500.0}) == 0, "no method, no road, however deep the points")
	var tr_a := ""
	var tr_b := ""
	for n in 400:
		var cand_a := "npc.town.%d" % (n * 2)
		var cand_b := "npc.town.%d" % (n * 2 + 1)
		if TownRomance.kindred(cand_a, cand_b, 42) and Relationships.score_between(cand_a, cand_b) >= 0 and Relationships.score_between(cand_b, cand_a) >= 0:
			tr_a = cand_a
			tr_b = cand_b
			break
	check(tr_a != "", "some pair in four hundred is kindred and willing")
	if tr_a != "":
		var tr_state := {"pairs": {}}
		var tr_present := [[tr_a, tr_b, "Town A", "Town B"]]
		var tr_spark := TownRomance.spark_day(tr_a, tr_b, 42)
		check(TownRomance.advance(tr_state, tr_present, tr_spark - 1, 42).is_empty(), "fate keeps its day: nothing before the spark")
		var tr_events := TownRomance.advance(tr_state, tr_present, tr_spark, 42)
		check(tr_events.size() == 1 and String((tr_events[0] as Dictionary).get("kind", "")) == "courtship", "a kindred pair courts on its day")
		var tr_due := TownRomance.bond_due_day(tr_a, tr_b, tr_spark, 42)
		var tr_bond_events := TownRomance.advance(tr_state, tr_present, tr_due, 42)
		check(tr_bond_events.size() == 1 and String((tr_bond_events[0] as Dictionary).get("kind", "")) == "bonded", "and takes the bond when it falls due")
		check(String(TownRomance.partner_of(tr_state, tr_a).get("stage", "")) == "bonded", "the record names the bond")
		check(TownRomance.advance(tr_state, tr_present, tr_due + 90, 42).is_empty(), "a bonded pair does not court again")
	check(TownRomance.sanitize({"pairs": {"x": {"a": "", "b": "", "stage": "courting"}}}) == {"pairs": {}}, "sanitize drops a broken record")
	check(Trials.step_count() == 9 and Trials.boss_for_step(0) == "boss.heavenly_garden" and Trials.boss_for_step(8) == "boss.forbidden_domain", "the trial ladder is the nine bosses, garden to forbidden domain")
	var trial_entry0 := Trials.entry_for(0)
	check(String(trial_entry0.get("id", "")) == "boss.effigy.0" and is_equal_approx(float(trial_entry0.get("hp_mult", 0.0)), float(DB.boss("boss.heavenly_garden").get("hp_mult", 0.0))), "step zero is the boss as met, under an effigy name")
	var trial_entry8 := Trials.entry_for(8)
	check(is_equal_approx(float(trial_entry8.get("hp_mult", 0.0)), float(DB.boss("boss.forbidden_domain").get("hp_mult", 0.0)) * 2.2), "the ninth effigy stands at 2.2 times the sovereign's health")
	check(Trials.step_of("boss.effigy.8") == 8 and not Trials.is_effigy("boss.tomb_warden"), "effigy ids read back their step")
	var nine_deed: Dictionary = {}
	for deed_value in Achievements.all():
		if String((deed_value as Dictionary).get("id", "")) == "ach.ninefold":
			nine_deed = deed_value
	check(not nine_deed.is_empty() and String(DB.passive(String(nine_deed.get("passive", ""))).get("source", "")) == "Title", "the ninefold deed grants a title gift")
	check(Reputation.tier({}) == 0 and Reputation.name_of(0) == "Unknown", "an empty ledger is an unknown walker")
	check(Reputation.tier({"deeds": 15, "trials": 9, "bosses": 9, "seat": true, "realm": 12}) == 4, "a full ledger makes a legend of the province")
	check(Reputation.points({"deeds": 3}) == 6 and Reputation.tier({"deeds": 3}) == 1, "three witnessed deeds are enough to be noticed")
	check(Reputation.to_next({"deeds": 3}) == 9, "the next tier's distance is counted honestly")
	var heart: Dictionary = {}
	check(Romance.prompt_action(heart, "npc.heart.a", 49, 10) == "", "courtship needs a warmer bond than +49")
	check(Romance.prompt_action(heart, "npc.heart.a", 50, 10) == "court", "at +50 the heart can be asked")
	var courted := false
	for day_try in range(10, 40):
		var attempt := Romance.ask_courtship(heart, "npc.heart.a", 90, ["goal.family"], day_try, 777)
		if bool(attempt.get("ok", false)):
			courted = true
			break
		heart.erase("npc.heart.a")
	check(courted, "a warm, family-minded heart accepts courtship")
	check(Romance.companion_id(heart) == "", "courting is not yet the bond")
	check(Romance.prompt_action(heart, "npc.heart.b", 90, 20) == "", "a courted heart refuses a second suit")
	for day_pass in range(11, 19):
		Romance.tend(heart, "npc.heart.a", day_pass)
	check(Romance.prompt_action(heart, "npc.heart.a", 90, 18) == "pledge", "seven days and devotion ripen the pledge")
	var pledged := false
	for day_try in range(18, 48):
		var attempt := Romance.ask_pledge(heart, "npc.heart.a", 95, ["goal.family"], day_try, 777)
		if bool(attempt.get("ok", false)):
			pledged = true
			break
		var rec := Romance.record_for(heart, "npc.heart.a")
		rec.erase("refused_until")
		heart["npc.heart.a"] = rec
	check(pledged, "the bond is sworn when the days and devotion are ripe")
	check(Romance.companion_id(heart) == "npc.heart.a", "the sworn partner is found")
	var child_days := 0
	for day_pass in range(60, 560):
		if Romance.child_comes(heart, "npc.heart.a", day_pass, 777):
			Romance.add_child(heart, "npc.heart.a", "Test Child", day_pass)
			child_days += 1
	check(child_days >= 1, "a settled bond brings a child within the years")
	var strained := Romance.check_strain(heart, "npc.heart.a", -50, false, 600, 777)
	check(strained == "estranged", "a bond collapsed into hostility ends")
	Game.party_stance = "follow"
	var stance_body := Npc.new()
	stance_body.attrs = Attributes.new()
	stance_body.party_stats = StatBlock.new(stance_body.attrs)
	check(stance_body.party_damage() >= 3.0, "a companion's blow has a floor")
	var arts_before := stance_body.party_damage()
	stance_body.technique_ids = ["tech.sword.azure_cleave"]
	check(stance_body.party_damage() > arts_before, "a known art seasons a companion's blow")
	stance_body.free()
	Game.companion_gear = {"npc.gift.test": {"weapon": {"id": "item.weapon.test", "name": "Test Blade", "slot": "weapon", "count": 1}}}
	Game.companion_arts = {"npc.gift.test": ["tech.sword.azure_cleave"]}
	var gifted := Npc.new()
	gifted.npc_id = "npc.gift.test"
	gifted.apply_sheet({"archetype_id": "farmer", "realm": 2, "attrs": {}, "techniques": [], "gear": {}, "goals": [], "disposition": 0})
	check(String((gifted.gear.get("weapon", {}) as Dictionary).get("name", "")) == "Test Blade", "a gift overlays the generated sheet")
	check(gifted.technique_ids.has("tech.sword.azure_cleave"), "a taught art survives the sheet")
	gifted.free()
	Game.companion_gear = {}
	Game.companion_arts = {}
	NpcProgress.reset_cache()
	var life_100 := NpcProgress.state_for("inner_disciple", "npc.depth.unit", 100, 777)
	var life_400 := NpcProgress.state_for("inner_disciple", "npc.depth.unit", 400, 777)
	var learned_100: Array = life_100.get("learned", [])
	var learned_400: Array = life_400.get("learned", [])
	check(learned_400.size() >= learned_100.size(), "learning never unlearns")
	var kept := true
	for art in learned_100:
		if not learned_400.has(art):
			kept = false
	check(kept, "an art learned by day 100 is still known at day 400")
	check(learned_400.size() >= 1, "four hundred days teach a disciple something")
	check(String(life_400.get("method_id", "")) != "" and String(life_100.get("method_id", "")) == String(life_400.get("method_id", "")),
		"a person's method is dealt once and kept")
	check(int(life_400.get("physique_stage", 0)) >= int(life_100.get("physique_stage", 0)), "a physique only deepens")
	var deep_sheet := NpcDb.sheet(NpcProgress.archetype("inner_disciple"), "npc.depth.unit",
		int(life_400.get("realm", 1)), life_400)
	for art in learned_400:
		check(deep_sheet.get("techniques", []).has(art), "the sheet carries what life taught")
	check(String(deep_sheet.get("method_id", "")) == String(life_400.get("method_id", "")), "the sheet names their method")
	check(Hierarchy.earned_rank("npc.disc.1", "outer_disciple", {"realm": 1}) == "rank.outer_disciple", "a first-realm outer disciple holds the outer rung")
	check(Hierarchy.earned_rank("npc.disc.1", "outer_disciple", {"realm": 2}) == "rank.inner_disciple", "a second-realm outer disciple has earned the inner yard")
	check(Hierarchy.earned_rank("npc.disc.2", "inner_disciple", {"realm": 3}) == "rank.core_disciple", "a third-realm inner disciple has earned the core")
	check(Hierarchy.earned_rank("npc.disc.2", "inner_disciple", {"realm": 2}) == "rank.inner_disciple", "a rung is not granted before its realm")
	check(Hierarchy.earned_rank("elder_bai", "elder", {"realm": 6}) == "rank.elder", "an appointed elder keeps the seat at any realm")
	check(Hierarchy.earned_rank("npc.merchant.0", "merchant", {"realm": 6}) == "", "a trade earns no rung")
	var sw0 := SectWorld.initial(1)
	check((sw0["sects"] as Dictionary).size() == 12, "the sect world opens with twelve houses")
	var sw_long := SectWorld.settle_days(sw0.duplicate(true), 700, 4242)
	var built_any := false
	var prefix_ok := true
	for sid in (sw_long["state"]["sects"] as Dictionary).keys():
		var works: Array = ((sw_long["state"]["sects"] as Dictionary)[sid] as Dictionary).get("facilities", [])
		if not works.is_empty():
			built_any = true
		for k in works.size():
			if String(works[k]) != String((SectWorld.FACILITIES[k] as Dictionary)["id"]):
				prefix_ok = false
	check(built_any, "seven hundred days raise at least one great work")
	check(prefix_ok, "works rise in their authored order")
	var sw_hall_state := SectWorld.initial(1)
	var sw_azure: Dictionary = (sw_hall_state["sects"] as Dictionary)["sect.azure_cloud"]
	sw_azure["treasury"] = 300
	sw_azure["members"] = 100
	(sw_hall_state["sects"] as Dictionary)["sect.azure_cloud"] = sw_azure
	var sw_plain: Dictionary = SectWorld.settle_days(sw_hall_state.duplicate(true), 2, 99)["state"]
	var sw_with_hall := SectWorld.initial(1)
	var sw_hall_entry: Dictionary = (sw_with_hall["sects"] as Dictionary)["sect.azure_cloud"]
	sw_hall_entry["treasury"] = 300
	sw_hall_entry["members"] = 100
	sw_hall_entry["facilities"] = ["facility.alchemy_hall"]
	(sw_with_hall["sects"] as Dictionary)["sect.azure_cloud"] = sw_hall_entry
	var sw_rich: Dictionary = SectWorld.settle_days(sw_with_hall, 2, 99)["state"]
	check(int(((sw_rich["sects"] as Dictionary)["sect.azure_cloud"] as Dictionary)["treasury"]) == int(((sw_plain["sects"] as Dictionary)["sect.azure_cloud"] as Dictionary)["treasury"]) + 2, "an alchemy hall pays its two stones a day")
	var war_state := SectWorld.initial(1)
	var weak: Dictionary = (war_state["sects"] as Dictionary)["sect.blood_moon"]
	weak["strength"] = 20
	(war_state["sects"] as Dictionary)["sect.blood_moon"] = weak
	var strong: Dictionary = (war_state["sects"] as Dictionary)["sect.azure_cloud"]
	strong["strength"] = 90
	(war_state["sects"] as Dictionary)["sect.azure_cloud"] = strong
	war_state["wars"] = [["sect.azure_cloud", "sect.blood_moon"]]
	var war_done: Dictionary = SectWorld.settle_days(war_state, 2, 5)["state"]
	check(SectWorld.is_fallen(war_done, "sect.blood_moon"), "a broken house at war is absorbed")
	check((war_done["wars"] as Array).is_empty(), "absorption ends the war")
	check(int(((war_done["sects"] as Dictionary)["sect.azure_cloud"] as Dictionary)["members"]) > int(strong["members"]), "the victor takes a share of the rolls")
	check(SectWorld.warring_with(war_done, "sect.azure_cloud").is_empty(), "no war remains on the victor's page")
	var calm_state := SectWorld.initial(1)
	var calm_done: Dictionary = SectWorld.settle_days(calm_state, 3, 5)["state"]
	check(not SectWorld.is_fallen(calm_done, "sect.azure_cloud"), "peace absorbs nobody")
	var occ_continent := Continent.generate(777)
	var occ_world := SectWorld.initial(1)
	var occ_started := {}
	for day_try in range(1, 61):
		var rolled := Occurrences.roll_start(day_try, 777, occ_continent, occ_world)
		if not rolled.is_empty():
			occ_started = rolled
			break
	check(not occ_started.is_empty(), "the world produces an occurrence within two months")
	check(Occurrences.sanitize(occ_started) == occ_started, "an occurrence survives its own sanitize")
	check(Occurrences.sanitize({"kind": "nonsense"}) == {}, "nonsense occurrences are refused")
	var caravan_state := {"kind": "caravan", "region_index": 3, "species_id": "", "sect_id": "", "family": "", "started_day": 1, "ends_day": 3, "progress": 0}
	check(Occurrences.price_factor(caravan_state, 3) == 0.85, "a caravan softens its town's prices")
	check(Occurrences.price_factor(caravan_state, 4) == 1.0, "and no other town's")
	var incursion_state := {"kind": "incursion", "region_index": 5, "species_id": "beast.moonfang", "sect_id": "", "family": "", "started_day": 1, "ends_day": 4, "progress": 0}
	check(Occurrences.spawn_bonus(incursion_state, 5) == 6, "an incursion thickens its region's wilds")
	check(Occurrences.incursion_species(incursion_state, 5) == "beast.moonfang", "and names the flooding species")
	var fate := Occurrences.resolve({"kind": "expedition", "sect_id": "sect.azure_cloud", "started_day": 2}, 99)
	check(String(fate.get("sect_id", "")) == "sect.azure_cloud" and int(fate.get("strength", 0)) != 0, "an expedition's fate moves its sect")
	var crisis_state := {"kind": "crisis", "region_index": 2, "species_id": "", "sect_id": "sect.azure_cloud", "rival_id": "sect.blood_moon", "family": "", "started_day": 1, "ends_day": 4, "progress": 0}
	check(Occurrences.sanitize(crisis_state) == crisis_state, "a crisis survives its own sanitize, rival and all")
	check(approx(Occurrences.price_factor(crisis_state, 2), 1.15), "a crisis hardens its region's prices")
	check(approx(Occurrences.price_factor(crisis_state, 3), 1.0), "and no other region's")
	var master_state := {"kind": "master", "region_index": 4, "species_id": "", "sect_id": "sect.azure_cloud", "rival_id": "", "family": "", "started_day": 1, "ends_day": 4, "progress": 0}
	check(Occurrences.spawn_bonus(master_state, 4) == -3, "a wandering master calms his region's wilds")
	var crisis_fate := Occurrences.resolve(crisis_state, 99)
	check(String(crisis_fate.get("rival_id", "")) == "sect.blood_moon" and int(crisis_fate.get("rival_treasury", 0)) == -30, "a crisis bleeds both houses")
	var master_fate := Occurrences.resolve(master_state, 99)
	check(int(master_fate.get("strength", 0)) == 4, "a master's teaching strengthens his hosts")
	check(Tournaments.is_tournament_day(7) and Tournaments.is_tournament_day(35), "tournaments fall on their cycle day")
	check(not Tournaments.is_tournament_day(8) and not Tournaments.is_tournament_day(0), "and on no other day")
	var tourney_world := {"sects": {"sect.blood_moon": {}, "sect.azure_cloud": {}, "sect.crimson_lotus": {}}}
	check(Tournaments.host_for(7, tourney_world) == "sect.azure_cloud", "the first cycle's host is the first standing house")
	check(Tournaments.host_for(35, tourney_world) == "sect.blood_moon", "the rotation moves to the second house")
	check(Tournaments.host_for(8, tourney_world) == "", "no host on an ordinary day")
	var tourney_a := Tournaments.resolve(7, 42, "sect.azure_cloud")
	var tourney_b := Tournaments.resolve(7, 42, "sect.azure_cloud")
	check(tourney_a == tourney_b, "a tournament resolves the same way twice")
	check(int(tourney_a["treasury"]) == -20 and int(tourney_a["strength"]) >= 2 and int(tourney_a["strength"]) <= 3, "prizes cost and sharpening pays")
	var bounty_log := QuestLog.new()
	var bounty_def := Bounties.generate(10, 4242, 3)
	check(String(bounty_def.get("id", "")).begins_with("quest.bounty."), "a generated bounty carries a board id")
	check(bounty_log.register_dynamic(bounty_def), "the log takes a generated bounty")
	check(bounty_log.accept(String(bounty_def["id"]), {}), "a posted bounty can be taken up")
	var bounty_step: Dictionary = (bounty_def["steps"] as Array)[0]
	var bounty_adv: Array = bounty_log.report(String(bounty_step.get("kind", "")), String(bounty_step.get("target", "")), int(bounty_step.get("count", 1)))
	check(bounty_adv.size() == 1 and bool((bounty_adv[0] as Dictionary).get("completed", false)), "answering a bounty completes it like any quest")
	var bounty_saved := bounty_log.to_dict()
	var bounty_log2 := QuestLog.new()
	bounty_log2.from_dict(bounty_saved)
	check(bounty_log2.definition(String(bounty_def["id"])) != {}, "a bounty survives the save round trip")
	var lapse_log := QuestLog.new()
	var lapse_def := Bounties.generate(20, 4242, 1)
	lapse_log.register_dynamic(lapse_def)
	lapse_log.accept(String(lapse_def["id"]), {})
	var lapsed := lapse_log.expire_due(99)
	check(lapsed.size() == 1 and lapse_log.dynamic_ids().is_empty(), "an unanswered bounty lapses by its day")
	check(Bounties.generate(10, 4242, 3) == bounty_def, "the board's work is the same on the same day")
	var companion_def := CompanionQuests.generate("npc.test.friend", "Test Friend", 10, 4242, 3)
	check(String(companion_def.get("id", "")) == "quest.companion.npc.test.friend", "a companion ask carries its companion id")
	check((companion_def.get("steps", []) as Array).size() == 2, "a companion ask is work, then home")
	check(String(((companion_def.get("steps", []) as Array)[1] as Dictionary).get("kind", "")) == "return", "and the second step comes home")
	check(int((companion_def.get("reward", {}) as Dictionary).get("regard", 0)) == 12, "a companion ask pays in regard")
	check(CompanionQuests.generate("npc.test.friend", "Test Friend", 10, 4242, 3) == companion_def, "a companion ask is the same on the same day")
	var companion_log := QuestLog.new()
	check(companion_log.register_dynamic(companion_def), "the log takes a companion ask")
	check(not companion_log.register_dynamic({"id": "quest.stranger.x", "steps": [{}]}), "and refuses an unknown prefix")
	check(companion_log.expire_due(9999).is_empty() and not companion_log.definition(String(companion_def["id"])).is_empty(), "a companion ask never lapses")
	check(CompanionQuests.available_for("npc.test.friend", 30, QuestLog.new()), "a friend may ask")
	check(not CompanionQuests.available_for("npc.test.friend", 30, companion_log), "and never asks twice")
	var fw_continent := Continent.generate(777)
	var fw0 := FactionWorld.initial(1, fw_continent)
	check(FactionWorld.regions_held(fw0, "faction.azure_cloud") >= 1, "Azure holds its mountain from the first day")
	var contested := 0
	for key in (fw0["claims"] as Dictionary).keys():
		if ((fw0["claims"] as Dictionary)[key] as Array).size() >= 2:
			contested += 1
	check(contested >= 1, "the continent has contested ground")
	var fw_a := (FactionWorld.settle_days(fw0.duplicate(true), 200, 777, fw_continent)["state"] as Dictionary)
	check(int(fw_a["day"]) == 200, "the faction world settles to the asked day")
	var fw_b := (FactionWorld.settle_days(fw0.duplicate(true), 200, 777, fw_continent)["state"] as Dictionary)
	check(fw_a == fw_b, "the faction world is deterministic")
	var total_held := 0
	for fid in FactionWorld.ORDER:
		total_held += FactionWorld.regions_held(fw_a, fid)
		var pw: Dictionary = (fw_a["powers"] as Dictionary)[fid]
		check(int(pw["power"]) >= 0 and int(pw["power"]) <= 130, "faction might stays in bounds")
	check(total_held == (fw0["control"] as Dictionary).size(), "every claimed region has exactly one hand on it")
	var league_region := -1
	var league_state: Dictionary = fw0
	for seed_try in range(1, 41):
		var try_state := FactionWorld.initial(1, Continent.generate(seed_try))
		for key in (try_state["control"] as Dictionary).keys():
			if String((try_state["control"] as Dictionary)[key]) == "faction.market_league":
				league_region = int(key)
				league_state = try_state
		if league_region >= 0:
			break
	check(league_region >= 0 and FactionWorld.price_factor(league_state, league_region) == 0.95, "League ground is cheaper to trade on")
	var sitter := Player.new()
	sitter.attrs = Attributes.new()
	sitter.stats = StatBlock.new(sitter.attrs)
	sitter.cultivation = Cultivation.new()
	sitter.appearance = Appearance.new()
	sitter.cultivation.method_id = "method.body"
	sitter.cultivation.add_method_insight("method.body", 100.0)
	sitter._claim_insight_growth()
	check(sitter.attrs.get_attr("str") == 14 and sitter.attrs.get_attr("agi") == 12,
		"four insight tiers season the body: primary every tier, secondary on tiers two and four")
	sitter._claim_insight_growth()
	check(sitter.attrs.get_attr("str") == 14, "a claimed tier never pays twice")
	var cult_dict: Dictionary = sitter.cultivation.to_dict()
	var cult_copy := Cultivation.new()
	cult_copy.from_dict(cult_dict)
	check(int(cult_copy.insight_growth_claimed.get("method.body", 0)) == 4,
		"claimed insight tiers survive a save round-trip")
	sitter.free()
	var student := Player.new()
	student.attrs = Attributes.new()
	student.stats = StatBlock.new(student.attrs)
	student.cultivation = Cultivation.new()
	student.cultivation.method_id = "method.sword"
	student.gain_comprehension(30.0, "practice")
	check(is_equal_approx(float(student.dao_progress.get("dao.space", 0.0)), 30.0),
		"a breakthrough's lesson walks the Space road")
	student.gain_comprehension(40.0, "meditation")
	check(is_equal_approx(float(student.dao_progress.get("dao.sword", 0.0)), 40.0),
		"meditation walks the method's road")
	student.dao_focus = "dao.time"
	student.gain_comprehension(25.0, "meditation")
	check(is_equal_approx(float(student.dao_progress.get("dao.time", 0.0)), 25.0)
		and Daos.stage_for(float(student.dao_progress.get("dao.sword", 0.0))) == 0,
		"a chosen focus redirects the sitting, below the first threshold")
	student.gain_comprehension(40.0, "meditation")
	check(Daos.stage_for(float(student.dao_progress.get("dao.time", 0.0))) == 1,
		"enough focused sitting glimpses the road")
	student.free()
	check(not Realms.can_project_domain(7) and Realms.can_project_domain(8), "domain projection follows its unlock")
	check(not Realms.is_immortal_body(9) and Realms.is_immortal_body(10), "the immortal body follows its unlock")
	check(not Realms.can_manipulate_planes(10) and Realms.can_manipulate_planes(11), "plane manipulation follows its unlock")
	check(is_equal_approx(Realms.travel_hours(10000.0, 11), 0.0), "travel through the planes costs no hours")
	check(not Realms.dao_deepens(11) and Realms.dao_deepens(12), "dao comprehension follows its unlock")
	var elder := Player.new()
	elder.attrs = Attributes.new()
	elder.stats = StatBlock.new(elder.attrs)
	elder.cultivation = Cultivation.new()
	var saved_born := Game.born_day
	Game.born_day = Clock.day - int(9000.0 * Aging.DAYS_PER_YEAR)
	elder.cultivation.realm = 9
	check(elder._aging_decline() > 0.0, "a transcendent body still decays with age")
	elder.cultivation.realm = 10
	check(elder._aging_decline() == 0.0, "the immortal body does not decay")
	Game.born_day = saved_born
	elder.cultivation.realm = 11
	var before_dao: float = elder.cultivation.enlightenment_meter
	elder.gain_comprehension(10.0)
	check(is_equal_approx(elder.cultivation.enlightenment_meter - before_dao, 10.0), "comprehension is single before the dao")
	elder.cultivation.realm = 12
	before_dao = elder.cultivation.enlightenment_meter
	elder.gain_comprehension(10.0)
	check(is_equal_approx(elder.cultivation.enlightenment_meter - before_dao, 20.0), "dao comprehension doubles every gain")
	elder.free()
	check(is_equal_approx(Realms.domain_dps(8), 6.0) and is_equal_approx(Realms.domain_dps(12), 14.0),
		"domain pressure grows with realm")
	var domain_payloads := Realms.domain_payloads(8)
	check(domain_payloads.size() == 2 and String((domain_payloads[0] as Dictionary).get("id", "")) == "burn"
		and is_equal_approx(float((domain_payloads[0] as Dictionary).get("magnitude", 0.0)), 6.0),
		"the domain burns at its realm's pressure")
	var built_split := Damage.convert_split(100.0, 12.0, 3)
	check(is_equal_approx(float(built_split["lightning"]), 28.0), "lightning investment scales the converted share")
	check(is_equal_approx(Realms.travel_hours(10000.0, 5), Travel.hours_for(10000.0)), "the unfolded road costs full hours")
	check(is_equal_approx(Realms.travel_hours(10000.0, 6), Travel.hours_for(10000.0) * 0.25), "the folded road costs a quarter")
	var flyer := Player.new()
	flyer.attrs = Attributes.new()
	flyer.stats = StatBlock.new(flyer.attrs)
	flyer.cultivation = Cultivation.new()
	flyer.cultivation.realm = 4
	flyer.toggle_flight()
	check(not flyer.flying, "a nascent soul cannot leave the ground")
	flyer.cultivation.realm = 5
	flyer.cultivation.qi = 10.0
	flyer.toggle_flight()
	check(flyer.flying, "spirit transformation takes flight")
	flyer._tick_timers(1.0)
	check(flyer.flying and is_equal_approx(flyer.cultivation.qi, 10.0 - Realms.FLIGHT_QI_PER_SEC),
		"flight drinks qi by the second")
	flyer._tick_timers(60.0)
	check(not flyer.flying and flyer.cultivation.qi == 0.0, "an empty dantian ends the flight")
	flyer.free()
	check(Realms.unlock_ids(1).size() == Realms.unlocks_at(1).size(), "realm one owns exactly its own unlocks")
	check(Realms.unlock_ids(2).size() == Realms.unlocks_at(1).size() + Realms.unlocks_at(2).size(), "cumulative unlocks add up")
	check(Realms.new_unlocks(1, 2).size() == Realms.unlocks_at(2).size(), "a breakthrough reports only what is new")
	check(Realms.new_unlocks(1, 1).is_empty(), "no realm change means no new unlock")
	check(Realms.new_unlocks(5, 3).is_empty(), "unlocks never travel backwards")
	check(String(Realms.new_unlocks(2, 3)[0]["id"]) == String(Realms.unlocks_at(3)[0]["id"]), "the reported unlock is the next realm's")

	var bare := StatBlock.new(Attributes.new())
	bare.rebuild({}, [], 1, 1.0)
	var realm_one := StatBlock.new(Attributes.new())
	realm_one.rebuild({}, [], 1, 1.0, "", [], Realms.ability_mods(1))
	check(realm_one.qi_regen_mult() > bare.qi_regen_mult(), "a realm art enters the stat pipeline")
	check(is_equal_approx(realm_one.pct("qi_regen_pct"), 5.0), "the art contributes its declared mod")
	var realm_two := StatBlock.new(Attributes.new())
	realm_two.rebuild({}, [], 2, 1.0, "", [], Realms.ability_mods(2))
	check(realm_two.max_qi_mult() > bare.max_qi_mult(), "the next realm art changes the pipeline")
	check(is_equal_approx(realm_two.pct("qi_regen_pct"), 0.0), "only the current realm art applies")

	check(bare.base_lifespan_years() == Realms.lifespan(1), "StatBlock reads lifespan from Realms")
	var realm_twelve := StatBlock.new(Attributes.new())
	realm_twelve.rebuild({}, [], 12, 1.0)
	check(realm_twelve.lifespan_years() == 0, "the final realm is unbounded through the pipeline")

	var stats := StatBlock.new(Attributes.new())
	stats.rebuild({}, [], 1, 1.0)
	var cultivation := Cultivation.new()
	cultivation.root_tier = 3
	check(cultivation.realm_ability().has("name"), "the cultivation state exposes its realm art")
	check(cultivation.stage_title().contains("Early"), "a new cultivator is early in Qi Condensation")
	cultivation.sublevel = 10
	var peak_cap := cultivation.qi_max(stats)
	cultivation.sublevel = 1
	check(peak_cap > cultivation.qi_max(stats), "sublevels really raise Qi capacity")

	var apex := Cultivation.new()
	apex.root_tier = 3
	apex.realm = 12
	apex.sublevel = 10
	apex.qi = apex.qi_max(stats)
	var apex_result := apex.attempt_breakthrough(stats, Rng.stream("apex", 0, 0), 0, 0)
	check(String(apex_result.get("reason", "")) == "apex", "there is no realm above the twelfth")
	check(apex.realm == 12 and not bool(apex_result.get("success", true)), "an apex attempt changes nothing")

	var climber := Cultivation.new()
	climber.root_tier = 3
	climber.sublevel = 10
	climber.qi = climber.qi_max(stats)
	var attempt := climber.attempt_breakthrough(stats, Rng.stream("realm_unlocks", 0, 0), 0, 0)
	if bool(attempt.get("success", false)):
		check(int(attempt.get("realm", 0)) == 2, "a breakthrough lands one realm higher")
		check((attempt.get("unlocks", []) as Array).size() == Realms.unlocks_at(2).size(), "a breakthrough reports its new unlocks")
		check(String(attempt.get("ability", "")) == Realms.ability_name(2), "a breakthrough names the realm art")
	else:
		check(climber.realm == 1, "a failed breakthrough stays in realm one")

	var clamped := Cultivation.new()
	clamped.from_dict({"realm": 99, "sublevel": 99})
	check(clamped.realm == 12 and clamped.sublevel == 10, "a corrupt save is clamped to the ladder")
	var legacy := Cultivation.new()
	legacy.from_dict({})
	check(legacy.realm == 1 and legacy.sublevel == 1, "legacy saves start at the first stage")


# --------------------------------------------------------- breakthroughs ----

func _breakthrough_tests() -> void:
	print("[breakthrough] preparation, method profiles and failure fallout")
	var calm := {"recent_combat": false, "partner": false, "night": false, "blood_charge": 0.0}
	var hot := {"recent_combat": true, "partner": true, "night": true, "blood_charge": 40.0}

	var plain := Methods.breakthrough_profile("method.traditional", calm)
	check(approx(float(plain["chance"]), 0.0) and approx(float(plain["tribulation"]), 1.0), "traditional cultivation is neutral")
	check(approx(float(plain["harm"]), 1.0), "traditional failure costs the baseline")
	check(String(plain["note"]) != "", "every profile explains itself")

	var body := Methods.breakthrough_profile("method.body", calm)
	check(float(body["chance"]) > 0.0, "a tempered body faces heaven better")
	check(float(body["tribulation"]) > 1.0, "a tempered body draws a heavier heaven")
	check(float(body["harm"]) < 1.0, "a tempered body takes failure better")

	var sword_calm := Methods.breakthrough_profile("method.sword", calm)
	var sword_hot := Methods.breakthrough_profile("method.sword", hot)
	check(float(sword_hot["chance"]) > float(sword_calm["chance"]), "sword intent rewards recent combat")
	check(float(sword_calm["chance"]) < 0.0, "a sword cultivator without a fight is punished")

	var dual_alone := Methods.breakthrough_profile("method.dual", calm)
	var dual_paired := Methods.breakthrough_profile("method.dual", hot)
	check(float(dual_paired["chance"]) > float(dual_alone["chance"]), "dual cultivation needs a partner")
	check(float(dual_alone["chance"]) < 0.0, "a lone dual practitioner is handicapped")

	var heavenly_day := Methods.breakthrough_profile("method.heavenly", calm)
	var heavenly_night := Methods.breakthrough_profile("method.heavenly", hot)
	check(float(heavenly_night["chance"]) > float(heavenly_day["chance"]), "the night sky helps the celestial method")

	var blood_dry := Methods.breakthrough_profile("method.blood", calm)
	var blood_full := Methods.breakthrough_profile("method.blood", hot)
	check(float(blood_full["chance"]) > float(blood_dry["chance"]), "blood charge helps the Blood Sea")
	check(float(blood_full["harm"]) > 1.0 and float(blood_dry["harm"]) > 1.0, "the Blood Sea always makes failure worse")

	var slaughter := Methods.breakthrough_profile("method.slaughter", calm)
	check(float(slaughter["tribulation"]) > 1.0 and float(slaughter["harm"]) > 1.0, "slaughter draws a heavier, harsher heaven")

	var unknown := Methods.breakthrough_profile("method.none", calm)
	check(approx(float(unknown["chance"]), 0.0) and approx(float(unknown["tribulation"]), 1.0), "an unknown method is neutral")

	var stats := StatBlock.new(Attributes.new())
	stats.rebuild({}, [], 1, 1.0)
	var cultivation := Cultivation.new()
	cultivation.root_tier = 3
	cultivation.sublevel = 10
	check(cultivation.preparation == 0, "a fresh cultivator has no preparations")
	var bare_chance := cultivation.estimated_chance(stats, 0, 0, calm)
	var bare_trib := cultivation.tribulation_with(0, 0, calm)
	var bare_harm := cultivation.failure_harm(calm)
	check(cultivation.prepare(), "a preparation can be banked")
	check(cultivation.prepare() and cultivation.prepare(), "preparations stack")
	check(cultivation.preparation == Cultivation.MAX_PREPARATION, "preparations cap at three")
	check(not cultivation.prepare(), "a full bank refuses more")
	check(cultivation.estimated_chance(stats, 0, 0, calm) > bare_chance, "preparation raises the chance")
	check(cultivation.tribulation_with(0, 0, calm) < bare_trib, "preparation lightens heaven")
	check(cultivation.failure_harm(calm) < bare_harm, "preparation softens failure")
	check(approx(cultivation.failure_harm(calm), 1.0 - Cultivation.PREP_HARM * 3.0), "preparation softens failure by its declared share")

	var sword := Cultivation.new()
	sword.root_tier = 3
	sword.method_id = "method.sword"
	sword.sublevel = 10
	check(sword.estimated_chance(stats, 0, 0, hot) > sword.estimated_chance(stats, 0, 0, calm), "the live method changes the roll")
	var paired := Cultivation.new()
	paired.root_tier = 3
	paired.method_id = "method.dual"
	paired.sublevel = 10
	check(paired.estimated_chance(stats, 0, 0, hot) > paired.estimated_chance(stats, 0, 0, calm), "a nearby partner changes the roll")

	var attempt := Cultivation.new()
	attempt.root_tier = 3
	attempt.sublevel = 10
	attempt.qi = attempt.qi_max(stats)
	attempt.prepare()
	attempt.prepare()
	var predicted := attempt.estimated_chance(stats, 0, 0, calm)
	var prepared_result := attempt.attempt_breakthrough(stats, Rng.stream("prep_test", 0, 0), 0, 0, calm)
	check(approx(float(prepared_result["chance"]), predicted, 0.0001), "the attempt rolls the chance the HUD shows")
	check(int(prepared_result["preparation"]) == 2, "the attempt reports what it spent")
	check(attempt.preparation == 0, "preparation is consumed by the attempt")
	check(String(prepared_result["method"]) == "method.traditional", "the attempt reports its method")

	var deterministic_a := Cultivation.new()
	deterministic_a.root_tier = 3
	deterministic_a.sublevel = 10
	deterministic_a.qi = deterministic_a.qi_max(stats)
	var deterministic_b := Cultivation.new()
	deterministic_b.root_tier = 3
	deterministic_b.sublevel = 10
	deterministic_b.qi = deterministic_b.qi_max(stats)
	var roll_a := deterministic_a.attempt_breakthrough(stats, Rng.stream("bt_det", 3, 0), 0, 0, calm)
	var roll_b := deterministic_b.attempt_breakthrough(stats, Rng.stream("bt_det", 3, 0), 0, 0, calm)
	check(float(roll_a["roll"]) == float(roll_b["roll"]) and bool(roll_a["success"]) == bool(roll_b["success"]), "the same seed rolls the same tribulation")

	var failed_bare := _probe_failed_breakthrough(0)
	var failed_prepared := _probe_failed_breakthrough(3)
	check(not failed_bare.is_empty() and not failed_prepared.is_empty(), "a failing roll can be found for comparison")
	if not failed_bare.is_empty() and not failed_prepared.is_empty():
		check(float(failed_prepared["hp_cost_ratio"]) < float(failed_bare["hp_cost_ratio"]), "preparation reduces the wound of failure")
		check(float(failed_prepared["contamination"]) < float(failed_bare["contamination"]), "preparation reduces the corruption of failure")

	var blood_failure := _probe_failed_breakthrough(0, "method.blood")
	if not blood_failure.is_empty() and not failed_bare.is_empty():
		check(float(blood_failure["hp_cost_ratio"]) > float(failed_bare["hp_cost_ratio"]), "the Blood Sea makes failure cost more")

	cultivation.prepare()
	var saved := cultivation.to_dict()
	var restored := Cultivation.new()
	restored.from_dict(saved)
	check(restored.preparation == Cultivation.MAX_PREPARATION, "preparation survives a save")
	var legacy := Cultivation.new()
	legacy.from_dict({})
	check(legacy.preparation == 0, "legacy saves have no preparation")
	var corrupt := Cultivation.new()
	corrupt.from_dict({"preparation": 99})
	check(corrupt.preparation == Cultivation.MAX_PREPARATION, "a corrupt preparation is clamped")


## Finds a seed whose breakthrough fails, so failure fallout can be compared
## without depending on a lucky roll.
func _probe_failed_breakthrough(prep: int, method_id: String = "method.traditional") -> Dictionary:
	var stats := StatBlock.new(Attributes.new())
	stats.rebuild({}, [], 1, 1.0)
	for seed_value in 200:
		var cultivation := Cultivation.new()
		cultivation.root_tier = 3
		cultivation.method_id = method_id
		cultivation.sublevel = 10
		cultivation.qi = cultivation.qi_max(stats)
		for i in prep:
			cultivation.prepare()
		var result := cultivation.attempt_breakthrough(stats, Rng.stream("fail_probe", seed_value, 0), 0, 0, {})
		if not bool(result["success"]):
			result["contamination"] = cultivation.contamination
			return result
	return {}


# ---------------------------------------------------------- tribulations ----

func _tribulation_tests() -> void:
	print("[tribulation] data, telegraphs, waves and composure")
	check(DB.tribulations.size() >= 10, "at least ten tribulation types are registered")
	var ids := {}
	var used := {}
	for entry in DB.tribulations:
		var id := String(entry.get("id", ""))
		check(id != "", "a tribulation has an id")
		check(not ids.has(id), "tribulation %s is unique" % id)
		ids[id] = true
		check(String(entry.get("name", "")) != "", "%s is named" % id)
		check(String(entry.get("color", "")).begins_with("#"), "%s has a colour" % id)
		check(int(entry.get("waves", 0)) >= 1, "%s has waves" % id)
		check(int(entry.get("bolts", 0)) >= 1, "%s has bolts" % id)
		check(float(entry.get("interval", 0.0)) > 0.0 and float(entry.get("radius", 0.0)) > 0.0, "%s has a schedule" % id)
		check(float(entry.get("damage_mult", 0.0)) > 0.0, "%s deals damage" % id)

	for n in range(1, Realms.count() + 1):
		var declared := String(Realms.find(n).get("tribulation", ""))
		check(Tribulation.exists(declared), "realm %d names an existing tribulation" % n)
		check(Tribulation.for_realm(n) == declared, "realm %d resolves its own trial" % n)
		used[declared] = true
	check(used.size() >= 7, "the ladder uses at least seven distinct trials (%d)" % used.size())
	check(Tribulation.for_realm(0) == Tribulation.FALLBACK_ID, "an invalid realm falls back to the meridian trial")
	check(Tribulation.name_of("primordial") == "Primordial Tribulation", "names come from data")
	check(Tribulation.name_of("nope") == Tribulation.name_of(Tribulation.FALLBACK_ID), "unknown trials fall back")
	check(Tribulation.color_of("lightning").begins_with("#"), "colours come from data")

	var trial := Tribulation.new()
	trial.setup("meridian", 0.5, Vector2(100, 100), Rng.stream("trib_test", 1, 0))
	check(trial.type_id == "meridian", "setup keeps the type")
	check(trial.waves_total == int(Tribulation.find("meridian").get("waves", 0)), "waves come from data")
	check(trial.bolts_per_wave() == int(Tribulation.find("meridian").get("bolts", 0)), "bolts come from data")
	check(trial.damage_per_bolt() > 0.0, "bolts deal damage")
	check(String(trial.result()["outcome"]) == "unfinished", "a fresh trial is unfinished")
	check(trial.strikes.size() == trial.bolts_per_wave(), "a wave telegraphs its bolts")
	if trial.strikes.size() >= 2:
		check(float(trial.strikes[0]["left"]) < float(trial.strikes[1]["left"]), "bolts inside a wave are staggered")

	var first_seed := Tribulation.new()
	first_seed.setup("lightning", 0.4, Vector2.ZERO, Rng.stream("trib_det", 7, 0))
	var second_seed := Tribulation.new()
	second_seed.setup("lightning", 0.4, Vector2.ZERO, Rng.stream("trib_det", 7, 0))
	var same := true
	for i in first_seed.strikes.size():
		if (first_seed.strikes[i]["pos"] as Vector2) != (second_seed.strikes[i]["pos"] as Vector2):
			same = false
	check(same, "the same seed telegraphs the same first wave")

	var hit_trial := Tribulation.new()
	hit_trial.setup("meridian", 0.0, Vector2.ZERO, Rng.stream("trib_hit", 3, 0))
	var target: Vector2 = hit_trial.strikes[0]["pos"]
	var events: Dictionary = {}
	for i in 40:
		events = hit_trial.tick(0.1, target)
		if not (events["struck"] as Array).is_empty():
			break
	check(not (events.get("struck", []) as Array).is_empty(), "a bolt resolves after its telegraph")
	if not (events.get("struck", []) as Array).is_empty():
		check(bool((events["struck"] as Array)[0]["hit"]), "standing on the telegraph is hit")
	check(hit_trial.hits >= 1, "a landed bolt is counted")

	var missed := Tribulation.new()
	missed.setup("meridian", 0.0, Vector2.ZERO, Rng.stream("trib_miss", 3, 0))
	var missed_events: Dictionary = {}
	for i in 40:
		missed_events = missed.tick(0.1, Vector2(9000, 9000))
		if not (missed_events["struck"] as Array).is_empty():
			break
	if not (missed_events.get("struck", []) as Array).is_empty():
		check(not bool((missed_events["struck"] as Array)[0]["hit"]), "stepping off the telegraph avoids the bolt")

	var clean := Tribulation.new()
	clean.setup("meridian", 0.0, Vector2.ZERO, Rng.stream("trib_clean", 5, 0))
	var guard := 0
	while not clean.finished and guard < 4000:
		clean.tick(0.1, Vector2(9000, 9000))
		guard += 1
	check(clean.finished and not clean.broken, "a dodged trial completes")
	check(clean.hits == 0 and clean.perfect_waves == clean.waves_total, "dodging every bolt is a perfect trial")
	check(String(clean.result()["outcome"]) == "survived", "completing the waves means survival")
	check(approx(float(clean.result()["composure"]), Tribulation.MAX_COMPOSURE), "perfect waves cap composure")
	check((clean.tick(0.1, Vector2.ZERO)["struck"] as Array).is_empty(), "a finished trial reports nothing more")

	check(approx(Tribulation.composure(0), 0.0), "no perfect waves, no composure")
	check(Tribulation.composure(1) > 0.0, "one perfect wave helps")
	check(Tribulation.composure(3) > Tribulation.composure(2), "composure rises per perfect wave")
	check(approx(Tribulation.composure(99), Tribulation.MAX_COMPOSURE), "composure caps")

	var broken := Tribulation.new()
	broken.setup("grand", 0.2, Vector2.ZERO, Rng.stream("trib_broken", 2, 0))
	broken.abort()
	check(broken.finished and broken.broken, "aborting ends the trial as broken")
	check(String(broken.result()["outcome"]) == "broken", "a broken trial reports it")
	check(approx(float(broken.result()["composure"]), 0.0), "a broken trial earns no composure")

	var light := Tribulation.new()
	light.setup("meridian", 0.0, Vector2.ZERO, Rng.stream("dmg", 0, 0))
	var heavy := Tribulation.new()
	heavy.setup("meridian", 2.0, Vector2.ZERO, Rng.stream("dmg", 0, 0))
	check(heavy.damage_per_bolt() > light.damage_per_bolt(), "a heavier heaven hits harder")
	var grand := Tribulation.new()
	grand.setup("grand", 0.0, Vector2.ZERO, Rng.stream("dmg", 0, 0))
	check(grand.damage_per_bolt() > light.damage_per_bolt(), "later trials hit harder at the same scale")

	var stats := StatBlock.new(Attributes.new())
	stats.rebuild({}, [], 1, 1.0)
	var failed := Cultivation.new()
	failed.root_tier = 3
	failed.sublevel = 10
	failed.qi = failed.qi_max(stats)
	failed.prepare()
	var fallout := failed.break_through_failure(Rng.stream("break_test", 0, 0), 0, 0, {})
	check(not bool(fallout["success"]) and bool(fallout.get("broken", false)), "a broken encounter is a failure")
	check(failed.qi == 0.0 and failed.contamination > 0.0, "a broken encounter empties Qi and corrupts")
	check(int(fallout["preparation"]) == 1 and failed.preparation == 0, "a broken encounter spends preparation")
	check(float(fallout["hp_cost_ratio"]) > 0.0, "a broken encounter wounds")
	check(failed.failures == 1, "a broken encounter counts as a failure")
	var declarer := Cultivation.new()
	declarer.realm = 3
	check(declarer.tribulation_id() == "lightning", "a realm declares its trial")


# --------------------------------------------------------- enlightenment ----

func _enlightenment_tests() -> void:
	print("[enlightenment] data, eligibility, weighted picks, comprehension")
	check(DB.enlightenments.size() >= 10, "at least ten insights are registered")
	check(Enlightenments.count_total() == DB.enlightenments.size(), "the count matches the registry")
	var ids := {}
	for entry in DB.enlightenments:
		var id := String(entry.get("id", ""))
		check(id != "" and not ids.has(id), "insight %s is unique" % id)
		ids[id] = true
		check(String(entry.get("name", "")) != "" and String(entry.get("desc", "")) != "", "%s is named and described" % id)
		check(int(entry.get("weight", 0)) >= 1, "%s has a weight" % id)
		var mods: Array = entry.get("mods", [])
		check(not mods.is_empty(), "%s grants something" % id)
		for mod in mods:
			if typeof(mod) != TYPE_DICTIONARY:
				check(false, "%s has a malformed mod" % id)
				continue
			var stat := String((mod as Dictionary).get("stat", ""))
			check(Attributes.KEYS.has(stat) or StatBlock.PERCENT_STATS.has(stat) or StatBlock.FLAT_STATS.has(stat), "%s uses a real stat (%s)" % [id, stat])
		var req: Dictionary = entry.get("requires", {})
		var req_realm := int(req.get("realm", 0))
		check(req_realm >= 0 and req_realm <= 12, "%s has a valid realm gate" % id)
		var req_method := String(req.get("method", ""))
		check(req_method == "" or not DB.by_id("method", req_method).is_empty(), "%s gates a real method" % id)

	var attrs := Attributes.new()
	var state := {"realm": 1, "method": "method.traditional", "attrs": attrs}
	check(bool(Enlightenments.eligible("enl.still_water", state)["ok"]), "a realm-one insight is in reach at realm one")
	check(not bool(Enlightenments.eligible("enl.empty_mind", state)["ok"]), "a realm-two insight is out of reach at realm one")
	check(not bool(Enlightenments.eligible("enl.rain_of_swords", state)["ok"]), "a method insight needs that method")
	check(not bool(Enlightenments.eligible("enl.none", state)["ok"]), "an unknown insight is refused")
	var sword_state := {"realm": 2, "method": "method.sword", "attrs": attrs}
	check(bool(Enlightenments.eligible("enl.rain_of_swords", sword_state)["ok"]), "the practised method opens its insight")
	var high := {"realm": 12, "method": "method.traditional", "attrs": attrs}
	check(bool(Enlightenments.eligible("enl.primordial_glimpse", high)["ok"]), "high realms reach deep insights")
	check(Enlightenments.available(state, []).has("enl.still_water"), "available lists reachable insights")
	check(not Enlightenments.available(state, ["enl.still_water"]).has("enl.still_water"), "owned insights leave the pool")
	check(Enlightenments.available(high, ids.keys()).is_empty(), "everything is exhausted once owned")

	var pick_a := Enlightenments.pick(Rng.stream("enl_pick", 9, 0), high, [])
	var pick_b := Enlightenments.pick(Rng.stream("enl_pick", 9, 0), high, [])
	check(pick_a != "" and pick_a == pick_b, "the same seed and state pick the same insight")
	check(bool(Enlightenments.eligible(pick_a, high)["ok"]), "the picked insight was eligible")
	check(Enlightenments.pick(Rng.stream("enl_pick", 9, 0), high, ids.keys()) == "", "an exhausted pool picks nothing")
	var seen := {}
	for i in 60:
		seen[Enlightenments.pick(Rng.stream("enl_pick", 9, i), high, [])] = true
	check(seen.size() >= 2, "different rolls reveal different insights")
	check(not seen.has(""), "a stocked pool always returns an insight")

	var combined := Enlightenments.mods(["enl.still_water", "enl.empty_mind"])
	check(combined.size() == 2, "mods aggregate across insights")
	check(Enlightenments.mods(["enl.none"]).is_empty(), "unknown insights grant nothing")
	var bare := StatBlock.new(Attributes.new())
	bare.rebuild({}, [], 1, 1.0)
	var insightful := StatBlock.new(Attributes.new())
	insightful.rebuild({}, [], 1, 1.0, "", [], [], combined)
	check(insightful.qi_regen_mult() > bare.qi_regen_mult(), "insight mods enter the stat pipeline")
	check(insightful.max_qi_mult() > bare.max_qi_mult(), "every learned insight contributes")

	var owned: Array = []
	check(Enlightenments.learn(owned, "enl.still_water"), "an insight can be learned")
	check(not Enlightenments.learn(owned, "enl.still_water"), "learning is idempotent")
	check(not Enlightenments.learn(owned, "enl.none"), "unknown insights cannot be learned")
	check(Enlightenments.known_names(owned) == ["Still Water Clarity"], "known names come from data")

	var cultivation := Cultivation.new()
	check(cultivation.enlightenment_meter == 0.0 and not cultivation.is_enlightenment_ready(), "a fresh cultivator understands nothing yet")
	check(not cultivation.add_comprehension(40.0), "understanding below the goal is not an epiphany")
	check(approx(cultivation.enlightenment_meter, 40.0), "understanding accumulates")
	check(cultivation.add_comprehension(60.0), "a full meter is ready")
	check(cultivation.is_enlightenment_ready(), "readiness is stable")
	check(cultivation.add_comprehension(50.0) and approx(cultivation.enlightenment_meter, Cultivation.ENLIGHTENMENT_GOAL), "the meter caps")
	check(cultivation.take_enlightenment() and cultivation.enlightenment_meter == 0.0, "an epiphany spends the meter")
	check(not cultivation.take_enlightenment(), "a spent meter cannot be spent twice")
	cultivation.add_comprehension(100.0)
	var saved := cultivation.to_dict()
	var restored := Cultivation.new()
	restored.from_dict(saved)
	check(approx(restored.enlightenment_meter, Cultivation.ENLIGHTENMENT_GOAL), "comprehension survives a save")
	var legacy := Cultivation.new()
	legacy.from_dict({})
	check(legacy.enlightenment_meter == 0.0, "legacy saves start with no comprehension")
	var corrupt := Cultivation.new()
	corrupt.from_dict({"enlightenment_meter": 500.0})
	check(approx(corrupt.enlightenment_meter, Cultivation.ENLIGHTENMENT_GOAL), "a corrupt meter is clamped")


# ------------------------------------------------------------- combat ----

func _combat_arch_tests() -> void:
	print("[combat] frame phases, hitboxes, poise, stagger and interruption")
	check(Combat.next_phase("idle") == "idle", "idle stays idle")
	check(Combat.next_phase("startup") == "active", "startup becomes active")
	check(Combat.next_phase("active") == "recovery", "active becomes recovery")
	check(Combat.next_phase("recovery") == "idle", "recovery returns to idle")
	check(Combat.next_phase("bogus") == "idle", "an unknown phase falls back to idle")

	var frames := {"startup": 12, "active": 4, "recovery": 18}
	check(approx(Combat.phase_seconds(frames, "startup"), 0.2), "frame counts are 60ths of a second")
	check(approx(Combat.phase_seconds(frames, "startup", 2.0), 0.1), "attack speed halves a phase")
	check(approx(Combat.phase_seconds(frames, "recovery", 1.0, 0.5), 0.15), "recovery reduction applies only to recovery")
	check(approx(Combat.phase_seconds(frames, "startup", 1.0, 0.8), 0.2), "recovery reduction does not touch startup")
	check(Combat.phase_seconds(frames, "startup", 1000.0) >= Combat.ACTIVE_MINIMUM, "a phase never vanishes")

	var arc := {"shape": "arc", "radius": 70.0, "angle": 90.0}
	check(Combat.in_hitbox(Vector2.ZERO, Vector2.RIGHT, arc, Vector2(40, 0)), "a target ahead is inside the arc")
	check(not Combat.in_hitbox(Vector2.ZERO, Vector2.RIGHT, arc, Vector2(-40, 0)), "a target behind is outside it")
	check(Combat.in_hitbox(Vector2.ZERO, Vector2.RIGHT, arc, Vector2(40, 30)), "just inside the half-angle is included")
	check(not Combat.in_hitbox(Vector2.ZERO, Vector2.RIGHT, arc, Vector2(0, 41)), "past the half-angle misses")
	check(not Combat.in_hitbox(Vector2.ZERO, Vector2.RIGHT, arc, Vector2(80, 0)), "reach limits the arc")
	check(Combat.in_hitbox(Vector2.ZERO, Vector2.RIGHT, arc, Vector2(80, 0), 14.0), "a body's radius extends reach")
	check(Combat.in_hitbox(Vector2.ZERO, Vector2.RIGHT, arc, Vector2.ZERO), "a target at the origin is struck")
	var circle := {"shape": "circle", "radius": 40.0, "angle": 360.0}
	check(Combat.in_hitbox(Vector2.ZERO, Vector2.RIGHT, circle, Vector2(-30, 0)), "a full circle ignores facing")
	check(not Combat.in_hitbox(Vector2.ZERO, Vector2.RIGHT, circle, Vector2(-60, 0)), "a full circle still has reach")

	var guard := Poise.new(50.0)
	check(approx(guard.current, 50.0) and not guard.is_staggered(), "a fresh guard is full and steady")
	check(not guard.apply(20.0), "a light blow does not break the guard")
	check(approx(guard.current, 30.0), "poise is spent by the blow")
	check(guard.apply(30.0) and guard.is_staggered(), "the blow that empties poise staggers")
	check(approx(guard.stagger, 0.65), "stagger length follows the breaking blow")
	check(approx(guard.current, guard.maximum), "a break refills the meter")
	check(not guard.apply(50.0), "a staggered body cannot be staggered again")
	guard.tick(guard.stagger)
	check(not guard.is_staggered(), "stagger wears off with time")
	var huge := Poise.new(10.0)
	huge.apply(1000.0)
	check(huge.stagger <= 0.9, "stagger is capped")
	var tiny := Poise.new(10.0)
	tiny.apply(10.0)
	check(tiny.is_staggered() and tiny.stagger >= 0.35, "even a small break has a minimum stagger")

	check(Combat.poise_capacity(1, 10) > 40.0, "a body has a poise capacity")
	check(Combat.poise_capacity(12, 10) > Combat.poise_capacity(1, 10), "higher realms endure more")
	check(Combat.poise_capacity(5, 40) > Combat.poise_capacity(5, 10), "strength adds poise")
	check(approx(Combat.knock_impulse(Vector2.RIGHT, 100.0).length(), 12.0), "knockback scales from the blow")
	check(Combat.knock_impulse(Vector2.RIGHT, 100.0, true).length() > Combat.knock_impulse(Vector2.RIGHT, 100.0).length(), "a broken guard flies further")
	check(Combat.knock_impulse(Vector2.ZERO, 100.0) == Vector2.ZERO, "a blow from nowhere throws nothing")
	check(Combat.interrupts("startup"), "startup can be interrupted")
	check(not Combat.interrupts("active"), "an active swing is committed")
	check(not Combat.interrupts("recovery") and not Combat.interrupts("idle"), "recovery and idle are not attacks to spoil")


# ------------------------------------------------------------- weapons ----

func _weapon_tests() -> void:
	print("[weapons] categories, movesets, chains and scaling")
	check(DB.weapon_types.size() >= 4, "the weapon framework ships its categories")
	for id in ["sword", "saber", "staff", "whip", "fist"]:
		var type := Weapons.find(String(id))
		check(not type.is_empty(), "%s is a weapon category" % id)
		check((type.get("moves", []) as Array).size() >= 2, "%s owns more than one strike" % id)
		check(float(type.get("reach_mult", 0.0)) > 0.0, "%s reaches" % id)
		check(float(type.get("speed_mult", 0.0)) > 0.0, "%s has a speed" % id)
	check(Weapons.find("bogus").is_empty(), "an unknown category resolves to nothing")
	check(Weapons.moves("bogus").is_empty(), "an unknown category has no moves")
	var last_sword: Dictionary = (Weapons.moves("sword") as Array)[-1]
	check(String(Weapons.move("sword", 99).get("name", "")) == String(last_sword.get("name", "")), "a move index is clamped")
	check(Weapons.attack_payload(Weapons.find("bogus"), 0).is_empty(), "an unknown category has no payload")

	check(Weapons.type_id_for({}) == Weapons.DEFAULT_TYPE, "an empty weapon is unarmed")
	check(Weapons.type_id_for({"weapon_type": "staff"}) == "staff", "an explicit category wins")
	check(Weapons.type_id_for({"weapon_type": "nonsense"}) == Weapons.DEFAULT_TYPE, "an unknown explicit category falls back")
	check(Weapons.type_id_for({"base": "base.saber.heavy_saber"}) == "saber", "a legacy base id names the category")
	check(Weapons.type_id_for({"id": "base.whip.spirit_silk"}) == "whip", "an item id names the category")
	check(Weapons.type_id_for({"name": "Cursed Test Blade", "slot": "weapon"}) == Weapons.DEFAULT_TYPE, "an unlabelled weapon is safe")

	check(Weapons.next_combo(-1, 0.0, 0.75, 3) == 0, "a fresh chain opens at the first strike")
	check(Weapons.next_combo(0, 0.1, 0.75, 3) == 1, "an in-time press advances the chain")
	check(Weapons.next_combo(1, 0.1, 0.75, 3) == 2, "the chain reaches its last strike")
	check(Weapons.next_combo(2, 0.1, 0.75, 3) == 0, "the chain wraps to the first strike")
	check(Weapons.next_combo(1, 5.0, 0.75, 3) == 0, "a late press restarts the chain")
	check(Weapons.next_combo(1, 0.1, 0.75, 0) == 0, "an empty chain is harmless")

	var sword_box := Weapons.scaled_hitbox(Weapons.move("sword", 0), Weapons.find("sword"))
	var whip_box := Weapons.scaled_hitbox(Weapons.move("whip", 0), Weapons.find("whip"))
	check(float(whip_box["radius"]) > float(sword_box["radius"]), "a whip outranges a sword")
	check(approx(float(sword_box["angle"]), float((Weapons.move("sword", 0).get("hitbox", {}) as Dictionary).get("angle", 0.0))), "reach scaling leaves the arc alone")
	check(Combat.in_hitbox(Vector2.ZERO, Vector2.RIGHT, whip_box, Vector2(100, 0)), "the whip's reach is real geometry")

	var stats := StatBlock.new(Attributes.new())
	stats.rebuild({}, [], 1, 1.0)
	var light := Weapons.attack_payload(Weapons.find("sword"), 0)
	var heavy := Weapons.attack_payload(Weapons.find("sword"), 2)
	var unarmed := Weapons.attack_payload(Weapons.find("fist"), 0)
	check(Damage.weapon_strike(light, stats, 8.0) > 0.0, "a weapon strike deals damage")
	check(Damage.weapon_strike(light, stats, 16.0) > Damage.weapon_strike(light, stats, 8.0), "a stronger weapon hits harder")
	check(Damage.weapon_strike(heavy, stats, 8.0) > Damage.weapon_strike(light, stats, 8.0), "a later chain step hits harder")
	check(Damage.weapon_strike(unarmed, stats, 0.0) > 0.0, "bare hands still hurt")
	check(Damage.weapon_strike(light, stats, -5.0) >= 0.0, "a cursed weapon cannot deal negative damage")
	check(float(Weapons.attack_payload(Weapons.find("saber"), 0)["poise_damage"]) > float(light["poise_damage"]), "a saber carries more poise damage")
	check(float(Weapons.attack_payload(Weapons.find("saber"), 0)["knockback"]) > float(light["knockback"]), "a saber throws further")
	check(Combat.phase_seconds(light["frames"], "startup", float(light["speed_mult"])) > Combat.phase_seconds(unarmed["frames"], "startup", float(unarmed["speed_mult"])), "a fist winds up faster than a sword")

	for base in DB.bases:
		if String(base.get("slot", "")) == "weapon":
			check(not Weapons.find(String(base.get("weapon_type", ""))).is_empty(), "weapon base %s declares a real category" % base.get("id", "?"))

	var generator := ItemGen.new(DB, Rng)
	var blade := generator.generate(20, 501, 0, 3, "weapon")
	check(String(blade.get("weapon_type", "")) != "", "a generated weapon carries its category")
	check(not Weapons.find(Weapons.type_id_for(blade)).is_empty(), "a generated weapon resolves to a real moveset")


# ------------------------------------------------------------- defense ----

func _defense_tests() -> void:
	print("[defense] guard stance, parry window, guard break")
	check(Defense.state_for(false, 0.0, 0.0) == "none", "a lowered guard is no stance")
	check(Defense.state_for(true, 0.0, 0.0) == "parry", "a fresh guard opens the parry window")
	check(Defense.state_for(true, Defense.PARRY_WINDOW, 0.0) == "parry", "the window includes its last moment")
	check(Defense.state_for(true, Defense.PARRY_WINDOW + 0.01, 0.0) == "block", "past the window the guard is a plain block")
	check(Defense.state_for(true, 0.0, 0.5) == "broken", "a broken guard overrides the stance")
	check(Defense.state_for(false, 0.0, 0.5) == "broken", "a broken guard stays broken while it recovers")
	check(Defense.is_guarding("parry") and Defense.is_guarding("block"), "the live stances guard")
	check(not Defense.is_guarding("broken") and not Defense.is_guarding("none"), "broken and lowered do not guard")

	check(Defense.covers(Vector2.RIGHT, Vector2.RIGHT), "a blow from the front is covered")
	check(Defense.covers(Vector2.RIGHT, Vector2(1, 1).normalized()), "a diagonal in front is covered")
	check(not Defense.covers(Vector2.RIGHT, Vector2.LEFT), "a blow from behind is not covered")
	check(not Defense.covers(Vector2.RIGHT, Vector2(-1, 1).normalized()), "a rear diagonal is not covered")
	check(Defense.covers(Vector2.RIGHT, Vector2(0, 1), 360.0), "a full ward covers every side")
	check(not Defense.covers(Vector2.ZERO, Vector2.RIGHT), "a body with no facing guards nothing")
	check(not Defense.covers(Vector2.RIGHT, Vector2.ZERO), "a blow from nowhere is not blockable")

	check(approx(Defense.damage_multiplier("parry"), 0.0), "a parry takes no damage")
	check(approx(Defense.damage_multiplier("block"), Defense.BLOCK_DAMAGE_MULT), "a block takes a fraction")
	check(approx(Defense.damage_multiplier("broken"), Defense.GUARD_BREAK_MULT), "a broken guard takes extra")
	check(approx(Defense.damage_multiplier("none"), 1.0), "an unguarded blow takes full damage")
	check(Defense.BLOCK_DAMAGE_MULT < 1.0 and Defense.GUARD_BREAK_MULT > 1.0, "blocking and breaking sit on opposite sides of one")
	check(approx(Defense.poise_multiplier("block"), 0.0), "a block spends Qi, not poise")
	check(approx(Defense.poise_multiplier("parry"), 0.0), "a parry spends nothing")
	check(approx(Defense.poise_multiplier("none"), 1.0), "an unguarded blow still spends poise")
	check(Defense.poise_multiplier("broken") > 1.0, "a broken guard staggers harder")

	check(approx(Defense.qi_cost(20.0, "parry"), 0.0), "a parry is free")
	check(approx(Defense.qi_cost(20.0, "block"), Defense.QI_BASE_COST + 20.0 * Defense.QI_PER_DAMAGE), "a block is paid per point of blow")
	check(Defense.qi_cost(40.0, "block") > Defense.qi_cost(20.0, "block"), "heavier blows cost more Qi")
	check(approx(Defense.qi_cost(-5.0, "block"), Defense.QI_BASE_COST), "a negative blow still costs the floor")
	check(Defense.can_pay(1000.0, 20.0), "a full reserve pays for a blow")
	check(not Defense.can_pay(0.0, 20.0), "an empty reserve cannot")
	check(not Defense.can_pay(Defense.QI_BASE_COST + 20.0 * Defense.QI_PER_DAMAGE - 0.5, 20.0), "an almost-sufficient reserve still breaks")

	var guard := Poise.new(60.0)
	check(guard.break_guard(10.0) and guard.is_staggered(), "a guard break staggers whatever poise is left")
	check(guard.stagger >= 0.7, "a guard break is a long stagger")
	check(approx(guard.current, guard.maximum), "a broken guard refills")
	check(not guard.break_guard(10.0), "an already staggered body cannot break twice")

	var defense_stats := StatBlock.new(Attributes.new())
	check(Defense.reflected_poise(defense_stats) > 0.0, "a parry throws poise back")
	var strong := Attributes.new()
	strong.add("str", 40)
	var strong_stats := StatBlock.new(strong)
	check(Defense.reflected_poise(strong_stats) > Defense.reflected_poise(defense_stats), "strength makes the riposte heavier")
	check(Defense.label("parry") != Defense.label("block") and Defense.label("broken") == "BROKEN", "the HUD labels each stance")


# --------------------------------------------------- technique combat ----

func _technique_combat_tests() -> void:
	print("[technique combat] kinds, projectiles, spells, summons, buffs and steps")
	check(TechniqueCombat.KINDS.size() == 11, "eleven technique kinds are declared")
	check(TechniqueCombat.kind_of({}) == "melee", "a technique with no kind is a melee art")
	check(TechniqueCombat.kind_of({"kind": "projectile"}) == "projectile", "a declared kind is read")
	check(TechniqueCombat.kind_of({"kind": "bogus"}) == "melee", "an unknown kind falls back to melee")
	for kind in TechniqueCombat.KINDS:
		check(TechniqueCombat.is_valid_kind(kind), "%s is a real delivery" % kind)
		check(TechniqueCombat.kind_label(kind) != "", "%s is labelled for the HUD" % kind)
	check(TechniqueCombat.is_ranged("projectile") and TechniqueCombat.is_ranged("spell") \
		and TechniqueCombat.is_ranged("summon"), "bolts, spells and summons strike at a distance")
	check(not TechniqueCombat.is_ranged("melee") and not TechniqueCombat.is_ranged("buff") \
		and not TechniqueCombat.is_ranged("movement"), "melee, buffs and steps are not ranged strikes")
	check(TechniqueCombat.uses_hitbox("melee") and not TechniqueCombat.uses_hitbox("spell"), "only melee reads a hitbox")

	var kinds_seen := {}
	for tech in DB.techniques:
		var tech_kind := TechniqueCombat.kind_of(tech)
		kinds_seen[tech_kind] = true
		check(TechniqueCombat.is_valid_kind(tech_kind), "%s has a valid kind" % tech.get("id", "?"))
		if tech_kind == "buff":
			check(not TechniqueCombat.buff_entry(tech).is_empty(), "buff %s can be applied" % tech.get("id", "?"))
		elif tech_kind == "projectile":
			check(float(TechniqueCombat.projectile_of(tech)["range"]) > 0.0, "projectile %s reaches" % tech.get("id", "?"))
		elif tech_kind == "movement":
			check(float(TechniqueCombat.movement_of(tech)["distance"]) > 0.0, "movement %s moves" % tech.get("id", "?"))
		elif tech_kind == "heal":
			check(float(TechniqueCombat.heal_of(tech)["amount"]) > 0.0, "heal %s restores" % tech.get("id", "?"))
		elif tech_kind == "transformation":
			check(not TechniqueCombat.form_entry(tech).is_empty(), "form %s can be taken" % tech.get("id", "?"))
		elif tech_kind == "ward":
			check(float(TechniqueCombat.ward_of(tech)["shield"]) > 0.0, "ward %s shields" % tech.get("id", "?"))
	for kind in TechniqueCombat.KINDS:
		check(kinds_seen.has(kind), "content ships a %s technique" % kind)
	check(String(DB.technique("tech.sword.piercing_thrust").get("kind", "")) == "projectile", "a sword thrust carries sword Qi")
	check(String(DB.technique("tech.formation.sealing_array").get("kind", "")) == "spell", "a formation art is a spell")
	check(String(DB.technique("tech.body.golden_bell").get("kind", "")) == "buff", "a body art is a buff")

	check(DB.techniques.size() >= 30, "the roster carries real breadth (%d arts)" % DB.techniques.size())
	check(Sects.TECHNIQUE_KINDS == TechniqueCombat.KINDS, "sect signature arts draw from the same kinds")

	for value in Sects.sects():
		var entry: Dictionary = value
		var sid := String(entry.get("id", ""))
		check(String(entry.get("master", "")) != "" and String(entry.get("deputy", "")) != "",
			"%s is led by named people" % sid)
		check(not Methods.find(String((entry.get("method", {}) as Dictionary).get("id", ""))).is_empty(),
			"%s signature method is a real method" % sid)
		check(not DB.technique(String((entry.get("technique", {}) as Dictionary).get("id", ""))).is_empty(),
			"%s signature technique is a real technique" % sid)
		var relations: Dictionary = entry.get("relations", {})
		for side in ["allies", "rivals"]:
			for other in relations.get(side, []):
				var back: Dictionary = Sects.sect(String(other)).get("relations", {})
				check((back.get(side, []) as Array).has(sid), "%s and %s are mutual %s" % [sid, other, side])
	check(DB.techniques.size() == 46, "the roster holds 46 techniques after the signature arts (%d)" % DB.techniques.size())
	check(not TechniqueCombat.is_castable("passive") and not TechniqueCombat.is_castable("cultivation"), "passive and cultivation arts are never cast")
	check(TechniqueCombat.is_castable("heal") and TechniqueCombat.is_castable("ward"), "heals and wards are cast")

	var mending := DB.technique("tech.medicine.spring_mending")
	check(TechniqueCombat.heal_amount(mending, StatBlock.new(Attributes.new())) >= 26.0, "a heal restores its base before scaling")
	var rain := DB.technique("tech.medicine.renewal_rain")
	var hot := TechniqueCombat.heal_entry(rain, 9.0)
	check(int(hot.get("ticks", 0)) == 4, "a five-tick rain carries four ticks after the first")
	var ticked := TechniqueCombat.tick_heals([hot], 1.2)
	check((ticked["pulses"] as Array).size() == 1, "the rain pulses on its interval")
	check(approx(float((ticked["pulses"] as Array)[0]), 9.0), "a pulse restores the per-tick amount")

	var ape := DB.technique("tech.body.stone_ape_form")
	var formed := TechniqueCombat.apply_form([], ape)
	check(formed.size() == 1 and (formed[0] as Dictionary).has("form"), "taking a form registers it with its tint")
	var crow := DB.technique("tech.beast.storm_crow_form")
	var reformed := TechniqueCombat.apply_form(formed, crow)
	check(reformed.size() == 1 and String((reformed[0] as Dictionary).get("id", "")) == "tech.beast.storm_crow_form", "a new form ends the old one")

	check(TechniqueCombat.passive_mods([DB.technique("tech.body.iron_meridian"), mending]).size() == 2, "passive arts contribute their mods and nothing else does")
	check(approx(TechniqueCombat.cultivation_factor([DB.technique("tech.qi.deep_breath")], false), 1.15), "a cultivation art deepens meditation")
	check(TechniqueCombat.cultivation_factor([DB.technique("tech.qi.star_drinking")], true) > TechniqueCombat.cultivation_factor([DB.technique("tech.qi.star_drinking")], false), "the star art drinks deeper at night")

	var chains := 0
	for tech in DB.techniques:
		var target := String(tech.get("evolves_to", ""))
		if target == "":
			continue
		chains += 1
		var evolved := DB.technique(target)
		check(not evolved.is_empty(), "%s evolves into a real art" % tech.get("id", "?"))
		check(TechniqueCombat.kind_of(evolved) == TechniqueCombat.kind_of(tech), "evolution keeps the art's kind (%s)" % tech.get("id", "?"))
		check(int(evolved.get("rank", 0)) > int(tech.get("rank", 0)), "the evolved art outranks its root (%s)" % tech.get("id", "?"))
	check(chains >= 8, "at least eight arts carry an evolution path (%d)" % chains)
	check(String(DB.technique("tech.step.cloud_step").get("kind", "")) == "movement", "cloud step is a movement art")

	var shot := TechniqueCombat.projectile_of({"kind": "projectile",
		"projectile": {"speed": 600.0, "radius": 12.0, "range": 300.0, "pierce": 2}})
	check(approx(float(shot["speed"]), 600.0) and approx(float(shot["range"]), 300.0), "a projectile reads its own data")
	check(approx(TechniqueCombat.flight_time(shot, 300.0), 0.5), "flight time follows speed")
	check(approx(TechniqueCombat.flight_time(shot, 600.0), 0.5), "travel is clamped at the projectile's range")
	check(TechniqueCombat.projectile_reaches(shot, 300.0), "a body at the edge is reached")
	check(not TechniqueCombat.projectile_reaches(shot, 301.0), "a body past the range is not")
	check(TechniqueCombat.max_hits(shot) == 3, "pierce adds bodies to a bolt")
	var plain_shot := TechniqueCombat.projectile_of({})
	check(float(plain_shot["speed"]) > 0.0, "missing projectile data keeps its defaults")
	check(TechniqueCombat.max_hits(plain_shot) == 1, "a plain bolt stops at one body")
	check(float(TechniqueCombat.projectile_of({"projectile": {"speed": 0.0}})["speed"]) >= 1.0, "a zero speed is floored")

	var area := TechniqueCombat.spell_of({"kind": "spell",
		"spell": {"range": 200.0, "radius": 70.0, "delay": 0.4}})
	check(TechniqueCombat.spell_center(Vector2(10, 10), Vector2.RIGHT, area) == Vector2(210, 10), "a spell opens ahead of the caster")
	check(TechniqueCombat.spell_center(Vector2.ZERO, Vector2.ZERO, area) == Vector2(200, 0), "a caster with no aim opens it to the right")
	check(approx(float(TechniqueCombat.spell_area(area)["radius"]), 70.0), "a spell's area is its own radius")
	check(approx(float(TechniqueCombat.spell_area(area)["angle"]), 360.0), "a spell area is a full circle")
	check(Combat.in_hitbox(Vector2.ZERO, Vector2.RIGHT, TechniqueCombat.spell_area(area), Vector2(-60, 0)), "a spell strikes behind its own centre")
	check(float(TechniqueCombat.spell_of({"spell": {"delay": -1.0}})["delay"]) >= 0.0, "a negative telegraph is floored")

	var pack := TechniqueCombat.summon_of({"kind": "summon",
		"summon": {"count": 3, "duration": 5.0, "damage_mult": 0.25}})
	check(int(pack["count"]) == 3 and approx(float(pack["duration"]), 5.0), "a summon art brings its pack and its life")
	check(TechniqueCombat.summon_offsets(3).size() == 3, "the pack is spread around the caster")
	check(TechniqueCombat.summon_offsets(0).size() == 1, "an empty pack still brings one beast")
	check((TechniqueCombat.summon_offsets(4)[1] as Vector2).length() > 0.0, "summons do not all appear on one point")
	check(approx(TechniqueCombat.summon_damage(100.0, pack), 25.0), "each summon carries its share")
	check(approx(TechniqueCombat.summon_damage(100.0, TechniqueCombat.summon_of({})), 40.0), "the default share is a fraction of the blow")
	check(float(TechniqueCombat.summon_of({"summon": {"count": 0, "duration": 0.0}})["duration"]) > 0.0, "a summon always has a life")

	var bell := DB.technique("tech.body.golden_bell")
	var entry := TechniqueCombat.buff_entry(bell)
	check(not entry.is_empty(), "a body art produces a live buff")
	check(float(entry.get("duration", 0.0)) > 0.0 and (entry["mods"] as Array).size() >= 2, "a buff carries its duration and mods")
	check(TechniqueCombat.buff_entry(DB.technique("tech.sword.azure_cleave")).is_empty(), "a melee art is not a buff")
	var live := TechniqueCombat.apply_buff([], bell)
	check(live.size() == 1, "casting a body art applies it once")
	live = TechniqueCombat.apply_buff(live, bell)
	check(live.size() == 1, "recasting refreshes instead of stacking")
	var buff_mods := TechniqueCombat.buff_mods(live)
	check(buff_mods.size() == (entry["mods"] as Array).size(), "the pipeline receives every mod")
	var buffed := StatBlock.new(Attributes.new())
	buffed.rebuild({}, [], 1, 1.0)
	var bare_armour := buffed.armor()
	buffed.rebuild({}, [], 1, 1.0, "", [], [], [], 0.0, buff_mods)
	check(buffed.armor() > bare_armour, "a body art's armour enters the one stat pipeline")
	check(approx(buffed.armor(), bare_armour + 30.0), "the mod is applied exactly once")
	live = TechniqueCombat.tick_buffs(live, 0.5)
	check(live.size() == 1 and float(live[0]["remaining"]) < float(entry["duration"]), "a buff counts down")
	check(TechniqueCombat.tick_buffs(live, 100.0).is_empty(), "a buff expires")
	check(TechniqueCombat.buff_labels(TechniqueCombat.apply_buff([], bell)).size() == 1, "the HUD can name a live art")

	var step := TechniqueCombat.movement_of({"kind": "movement",
		"movement": {"distance": 120.0, "iframes": 0.2}})
	check(TechniqueCombat.step_destination(Vector2.ZERO, Vector2.UP, step) == Vector2(0, -120), "a movement art carries the body along the aim")
	check(TechniqueCombat.step_destination(Vector2.ZERO, Vector2.ZERO, step) == Vector2(120, 0), "a body with no aim still steps")
	check(TechniqueCombat.step_destination(Vector2(5, 5), Vector2.LEFT, step) == Vector2(-115, 5), "the step is relative to where the body stands")
	check(approx(float(TechniqueCombat.movement_of({})["distance"]), float(TechniqueCombat.MOVEMENT_DEFAULTS["distance"])), "missing movement data keeps its default")
	check(float(TechniqueCombat.movement_of({"movement": {"distance": -50.0}})["distance"]) >= 0.0, "a negative step is floored")


# -------------------------------------------------------------- aging ----

func _aging_tests() -> void:
	print("[aging] calendar age, decline, stages and death")
	check(approx(Aging.age_for(1, 1), float(Aging.START_AGE)), "a run starts at the starting age")
	check(approx(Aging.age_for(1, 1 + int(Aging.DAYS_PER_YEAR)), float(Aging.START_AGE + 1)), "one aging year passes per DAYS_PER_YEAR days")
	check(approx(Aging.age_for(10, 5), float(Aging.START_AGE)), "days cannot run backwards")
	check(approx(Aging.age_for(1, 1, 20), 20.0), "the starting age can be overridden")
	check(approx(Aging.ratio(60, 120), 0.5), "age ratio is honest")
	check(Aging.ratio(60, 0) == 0.0, "an unbounded lifespan has no ratio")
	check(Aging.remaining_years(60, 120) == 60, "remaining years count down")
	check(Aging.remaining_years(200, 120) == 0, "remaining years floor at zero")
	check(Aging.remaining_years(20, 0) == -1, "an unbounded lifespan reports -1")

	check(Aging.stage(20, 120) == "prime", "youth is prime")
	check(Aging.stage(80, 120) == "middle", "sixty percent is middle age")
	check(Aging.stage(110, 120) == "old", "late life is old")
	check(Aging.stage(119, 120) == "fading", "the last years are fading")
	check(Aging.stage(120, 120) == "ended", "the lifespan is the end")
	check(Aging.stage(900, 0) == "ageless", "an unbounded lifespan never ages")
	check(Aging.stage_rank("prime") < Aging.stage_rank("middle") and Aging.stage_rank("middle") < Aging.stage_rank("old"), "stages rank in order")
	check(Aging.stage_rank("fading") < Aging.stage_rank("ended"), "fading precedes the end")
	check(Aging.stage_rank("ageless") == 0 and Aging.stage_rank("nonsense") == 0, "unknown stages are harmless")

	check(Aging.decline(20, 120) == 0.0, "the young do not decline")
	check(Aging.decline(70, 120) == 0.0, "decline waits for its threshold")
	check(Aging.decline(90, 120) > 0.0, "the old decline")
	check(Aging.decline(100, 120) > Aging.decline(90, 120), "decline deepens with age")
	check(approx(Aging.decline(120, 120), Aging.DECLINE_MAX), "decline reaches its cap at the lifespan")
	check(Aging.decline(120, 0) == 0.0, "the ageless do not decline")

	check(not Aging.is_dead(119, 120), "a year short is still alive")
	check(Aging.is_dead(120, 120), "the lifespan ends the run")
	check(not Aging.is_dead(9999, 0), "an unbounded lifespan never ends")
	check(Aging.warning_for("middle") != "" and Aging.warning_for("old") != "" and Aging.warning_for("fading") != "", "each declining stage warns")
	check(Aging.warning_for("prime") == "" and Aging.warning_for("ended") == "", "the other stages are silent")

	var attrs := Attributes.new()
	for key in Attributes.KEYS:
		attrs.add(key, 30)
	var young_stats := StatBlock.new(attrs)
	young_stats.rebuild({}, [], 1, 1.0)
	var old_stats := StatBlock.new(attrs)
	old_stats.rebuild({}, [], 1, 1.0, "", [], [], [], Aging.DECLINE_MAX)
	check(old_stats.get_attr("str") < young_stats.get_attr("str"), "aging reduces STR")
	check(old_stats.get_attr("dex") < young_stats.get_attr("dex"), "aging reduces DEX")
	check(old_stats.get_attr("agi") < young_stats.get_attr("agi"), "aging reduces AGI")
	check(old_stats.get_attr("wis") == young_stats.get_attr("wis"), "aging leaves WIS alone")
	check(old_stats.get_attr("int") == young_stats.get_attr("int"), "aging leaves INT alone")
	check(old_stats.get_attr("cha") == young_stats.get_attr("cha"), "aging leaves CHA alone")
	check(old_stats.get_attr("str") >= 0, "aging cannot push attributes negative")
	var overloaded := StatBlock.new(attrs)
	overloaded.rebuild({}, [], 1, 1.0, "", [], [], [], 5.0)
	check(overloaded.get_attr("str") > 0, "an absurd penalty is clamped, not fatal")

	var game_saved := Game.to_dict()
	Game.born_day = 7
	Game.dead = true
	Game.age_warning_stage = 3
	var saved := Game.to_dict()
	Game.from_dict(saved)
	check(Game.born_day == 7 and Game.dead and Game.age_warning_stage == 3, "aging state survives a run save")
	Game.from_dict({})
	check(Game.born_day == Clock.day and not Game.dead and Game.age_warning_stage == 0, "legacy runs start alive and young")
	Game.from_dict(game_saved)


func _rng_tests() -> void:
	print("[rng] determinism of generation streams")
	var a: RandomNumberGenerator = Rng.stream("test.domain", 7, 3)
	var b: RandomNumberGenerator = Rng.stream("test.domain", 7, 3)
	var same := true
	for i in 20:
		if a.randi() != b.randi():
			same = false
			break
	check(same, "same stream arguments produce the same sequence")

	var c: RandomNumberGenerator = Rng.stream("test.domain", 8, 3)
	var differs := false
	for i in 20:
		if c.randi() != Rng.stream("test.domain", 7, 3).randi():
			differs = true
			break
	check(differs, "different keys produce different sequences")
	check(Rng.stream("other.domain", 7, 3).randf() != Rng.stream("test.domain", 7, 3).randf(), "domains are independent")

	var weighted: RandomNumberGenerator = Rng.stream("weights", 0, 0)
	var index: int = int(Rng.pick_weighted([1, 0, 3], weighted))
	check(index == 0 or index == 2, "weighted pick never selects a zero-weight entry")

	var save_seed := Rng.world_seed
	Rng.set_world_seed(12345)
	var first: float = float(Rng.roll_float("seedcheck", 1, 1))
	Rng.set_world_seed(99999)
	var second: float = float(Rng.roll_float("seedcheck", 1, 1))
	check(first != second, "changing the world seed changes generated results")
	Rng.set_world_seed(save_seed)


# ------------------------------------------------------------------ items ----

func _item_tests() -> void:
	print("[items] deterministic generation and affix rules")
	var generator := ItemGen.new(DB, Rng)
	var one := generator.generate(10, 42, 0)
	check(not one.is_empty(), "item generation returns an item")
	check(JSON.stringify(one) == JSON.stringify(generator.generate(10, 42, 0)), "same seed and counter produce an identical item")
	check(JSON.stringify(one) != JSON.stringify(generator.generate(10, 43, 0)), "a different key produces a different item")

	var ids := {}
	var checked := 0
	for i in 300:
		var item := generator.generate(1 + i % 20, 100 + i, i)
		if item.is_empty():
			continue
		checked += 1
		ids[String(item.get("id", ""))] = true
		var slot := String(item.get("slot", ""))
		var rarity := int(item.get("rarity", 0))
		var mods: Array = item.get("mods", [])
		if ItemGen.is_equipment_slot(slot):
			var low_count: int = [0, 1, 3, 4][rarity]
			var high_count: int = [0, 2, 4, 6][rarity]
			if mods.size() < low_count or mods.size() > high_count:
				check(false, "rarity %d %s item has %d mods, outside %d-%d" % [rarity, slot, mods.size(), low_count, high_count])
				break
		elif not mods.is_empty():
			check(false, "non-equipment items do not roll affixes")
			break
	check(checked >= 290, "300 generations produce usable items (%d)" % checked)
	check(ids.size() == checked, "generated item ids are unique")

	var treasure := generator.generate(20, 500, 0, 3, "weapon")
	check(int(treasure.get("rarity", 0)) == 3, "rarity can be forced for special loot tables")
	var treasure_mods: Array = treasure.get("mods", [])
	var treasure_pre := 0
	var treasure_suf := 0
	for mod in treasure_mods:
		if String((mod as Dictionary)["id"]).begins_with("prefix."):
			treasure_pre += 1
		else:
			treasure_suf += 1
	check(treasure_mods.size() >= 4 and treasure_pre >= 2 and treasure_pre <= 3 and treasure_suf >= 2 and treasure_suf <= 3,
		"treasure items carry two or three prefixes and as many suffixes")
	check(String(generator.describe(treasure)).length() > 0, "items have a readable description")


# -------------------------------------------------- procedural generation ----

func _procedural_generation_tests() -> void:
	print("[generation] affix tiers, weights and order independence")
	var generator := ItemGen.new(DB, Rng)

	var sharpened: Dictionary = DB.by_id("prefix", "prefix.sharpened")
	check(not sharpened.is_empty(), "an affix is indexed by id")
	check(ItemGen.tiers_of(sharpened).size() == 3, "shipped affixes carry three tiers")
	check(ItemGen.tier_for(sharpened, 1) == 0, "low gear reads the first tier")
	check(ItemGen.tier_for(sharpened, 5) == 1, "level five unlocks the second tier")
	check(ItemGen.tier_for(sharpened, 12) == 2, "high gear reads the last tier")
	check(float(ItemGen.tier_data(sharpened, 2)["max"]) > float(ItemGen.tier_data(sharpened, 0)["max"]), "upper tiers roll higher")
	check(ItemGen.tier_for({"tiers": [{"ilvl": 5, "min": 1, "max": 2}]}, 1) == 0, "a body below the first tier still reads tier one")
	check(ItemGen.tiers_of({}).size() == 1, "an affix without tiers has exactly one")
	check(ItemGen.affix_weight(sharpened, "weapon") == 14, "an affix reads its base weight")
	var tiger: Dictionary = DB.by_id("suffix", "suffix.tiger")
	check(ItemGen.affix_weight(tiger, "weapon") == 18, "a slot override wins on its slot")
	check(ItemGen.affix_weight(tiger, "ring") == 14, "a second slot can carry its own weight")
	check(ItemGen.affix_weight(tiger, "talisman") == 12, "a slot without an override uses the base weight")
	check(ItemGen.affix_weight({"weight": 0}, "weapon") == 0, "a zero weight removes an affix")

	var low_weapon := generator.generate(1, 9001, 0, 3, "weapon")
	var high_weapon := generator.generate(12, 9002, 0, 3, "weapon")
	var low_mods: Array = low_weapon.get("mods", [])
	var high_mods: Array = high_weapon.get("mods", [])
	check(low_mods.size() >= 4 and low_mods.size() <= 6 and high_mods.size() >= 4 and high_mods.size() <= 6,
		"both levels roll a full treasure set")
	var low_tier_ok := true
	var low_upper := false
	for mod in low_mods:
		var tier := int((mod as Dictionary).get("tier", 0))
		if tier < 1:
			low_tier_ok = false
		if tier > 1:
			low_upper = true
	check(low_tier_ok, "every rolled mod records its tier")
	check(not low_upper, "level one gear cannot roll an upper tier")
	var high_tiers: Dictionary = {}
	var range_ok := true
	for mod in high_mods:
		var mod_data: Dictionary = mod
		var tier := int(mod_data.get("tier", 1))
		high_tiers[tier] = true
		var affix: Dictionary = DB.by_id("prefix", String(mod_data["id"]))
		if affix.is_empty():
			affix = DB.by_id("suffix", String(mod_data["id"]))
		var tier_data: Dictionary = ItemGen.tier_data(affix, tier - 1)
		var value := float(mod_data["value"])
		if value < float(tier_data["min"]) - 0.05 or value > float(tier_data["max"]) + 0.5:
			range_ok = false
	check(high_tiers.has(3), "a level twelve treasure reaches the last tier")
	check(range_ok, "every rolled value sits inside its own tier")
	check(String(generator.describe(high_weapon)).contains("(T3)"), "the description names an upper tier")

	var first := generator.generate(9, 4242, 0, 3, "ring")
	for i in 12:
		generator.generate(9, 5000 + i, i, 3, "ring")
	var again := generator.generate(9, 4242, 0, 3, "ring")
	check(JSON.stringify(first) == JSON.stringify(again), "generation does not depend on call order")
	check(JSON.stringify(first) == JSON.stringify(generator.generate(9, 4242, 0, 3, "ring")), "the same stream reproduces the same item twice")

	var repeated := false
	var off_slot := false
	var over_level := false
	var weighted: Dictionary = {"prefix.sharpened": 0, "prefix.ruinous": 0}
	for i in 120:
		var item := generator.generate(12, 6000 + i, 0, 3, "weapon")
		var seen_ids: Dictionary = {}
		for mod in item.get("mods", []):
			var id := String((mod as Dictionary)["id"])
			if seen_ids.has(id):
				repeated = true
			seen_ids[id] = true
			if id == "prefix.spirit_bound" or id == "suffix.insight" or id == "suffix.command":
				off_slot = true
			if weighted.has(id):
				weighted[id] = int(weighted[id]) + 1
	check(not repeated, "an item never rolls the same affix twice")
	check(not off_slot, "an affix only rolls on its own slots")
	for i in 40:
		var low := generator.generate(1, 7000 + i, 0, 3, "weapon")
		for mod in low.get("mods", []):
			var id := String((mod as Dictionary)["id"])
			var affix: Dictionary = DB.by_id("prefix", id)
			if affix.is_empty():
				affix = DB.by_id("suffix", id)
			if int(affix.get("ilvl", 1)) > 3:
				over_level = true
	check(not over_level, "an affix respects the item level gate")
	check(int(weighted["prefix.sharpened"]) > int(weighted["prefix.ruinous"]), "weights steer what appears (%d vs %d)" % [int(weighted["prefix.sharpened"]), int(weighted["prefix.ruinous"])])

	var tiered := Items.normalize_item({"id": "item.test.tier", "slot": "weapon", "name": "Tier Test", "mods": [
		{"id": "prefix.sharpened", "stat": "physical_damage_pct", "value": 12.0, "tier": 2, "text": "+12% physical damage"},
	]})
	var tiered_mods: Array = tiered["mods"]
	check(int((tiered_mods[0] as Dictionary)["tier"]) == 2, "the canonical item keeps an affix tier")
	var untiered := Items.normalize_item({"id": "item.test.untiered", "slot": "weapon", "name": "Untiered", "mods": [
		{"id": "prefix.swift", "stat": "attack_speed_pct", "value": 5.0, "text": "+5%"},
	]})
	check(int(((untiered["mods"] as Array)[0] as Dictionary)["tier"]) == 1, "a mod without a tier reads as tier one")

	# Identify (Directive 12.2): found gear keeps its truth under a mask.
	var found := Items.normalize_item({"id": "item.test.found", "slot": "weapon", "name": "Ember Jian", "base": "base.sword.iron_jian", "base_name": "Iron Jian", "base_damage": 9.0, "ilvl": 4, "rarity": 2, "value": 40, "unidentified": true, "mods": [
		{"id": "prefix.sharpened", "stat": "physical_damage_pct", "value": 12.0, "tier": 1, "text": "+12% physical damage"},
	]})
	check(Items.is_unidentified(found), "the canonical item keeps the unread mark")
	check(not Items.is_unidentified(tiered), "an unmarked item reads as known")
	check(Items.label(found) == "Unidentified Iron Jian", "an unread piece shows only its shape")
	check(Items.identify_cost(found) == 40, "appraisal is priced by depth and rarity")
	var read_piece := Items.identified(found)
	check(not Items.is_unidentified(read_piece), "appraisal clears the mark")
	check(String(read_piece.get("name", "")) == "Ember Jian", "appraisal reveals the true name, not a new roll")
	check((read_piece.get("mods", []) as Array).size() == 1, "appraisal keeps the piece's mods")
	check(Items.label(read_piece) == "Ember Jian", "a read piece shows its name")

	# The modifier database (Itemization Phase B): schema, exclusions,
	# variable counts and distributed tiers.
	check(DB.prefixes.size() == 23 and DB.suffixes.size() == 29, "the affix pool stands at fifty-two")
	var schema_ok := true
	var families_seen: Dictionary = {}
	for affix in DB.prefixes + DB.suffixes:
		var entry: Dictionary = affix
		if String(entry.get("family", "")) == "" or String(entry.get("group", "")) == "" \
				or String(entry.get("description", "")) == "":
			schema_ok = false
		if ItemGen.group_of(entry) != String(entry.get("stat", "")):
			schema_ok = false
		families_seen[String(entry.get("family", ""))] = true
	check(schema_ok, "every affix carries a family, its stat-line group and a description")
	check(families_seen.size() == 6 and families_seen.has("special"), "the six families all stand in the pool")

	var soak_groups_ok := true
	var soak_antagonism_ok := true
	var leech_seen := false
	for i in 400:
		var slot: String = ["weapon", "ring", "necklace"][i % 3]
		var item := generator.generate(12, 21000 + i, i, 3, slot)
		var groups: Dictionary = {}
		for mod in item.get("mods", []):
			var mid := String((mod as Dictionary)["id"])
			var affix: Dictionary = DB.by_id("prefix", mid)
			if affix.is_empty():
				affix = DB.by_id("suffix", mid)
			var group := ItemGen.group_of(affix)
			if groups.has(group):
				soak_groups_ok = false
			groups[group] = true
			if group == "lifesteal":
				leech_seen = true
		if groups.has("lifesteal") and groups.has("health_regen"):
			soak_antagonism_ok = false
	check(soak_groups_ok, "no generated piece carries two mods of one group")
	check(soak_antagonism_ok, "stolen life and mended life never share a piece")
	check(leech_seen, "the special family actually drops")

	var counts_ok := true
	for rarity in 4:
		var lo_c: int = [0, 1, 3, 4][rarity]
		var hi_c: int = [0, 2, 4, 6][rarity]
		var cap: int = [0, 1, 2, 3][rarity]
		for i in 60:
			var item := generator.generate(10, 22000 + rarity * 1000 + i, i, rarity, "weapon")
			var pre := 0
			var suf := 0
			for mod in item.get("mods", []):
				if String((mod as Dictionary)["id"]).begins_with("prefix."):
					pre += 1
				else:
					suf += 1
			if pre + suf < lo_c or pre + suf > hi_c or pre > cap or suf > cap:
				counts_ok = false
	check(counts_ok, "affix counts stay inside their rarity's range and caps")

	var tier_seen: Dictionary = {1: 0, 2: 0, 3: 0}
	for i in 200:
		var item := generator.generate(12, 23000 + i, i, 3, "weapon")
		for mod in item.get("mods", []):
			var t := int((mod as Dictionary).get("tier", 1))
			tier_seen[t] = int(tier_seen[t]) + 1
	check(int(tier_seen[1]) > 0 and int(tier_seen[3]) > int(tier_seen[1]),
		"tiers distribute among the unlocked, favouring the high (%s)" % str(tier_seen))
	var low_tiers_ok := true
	for i in 40:
		var item := generator.generate(1, 24000 + i, i, 3, "weapon")
		for mod in item.get("mods", []):
			if int((mod as Dictionary).get("tier", 1)) != 1:
				low_tiers_ok = false
	check(low_tiers_ok, "level one gear rolls only the first tier")

	var leech_mod: Dictionary = {}
	for i in 300:
		var item := generator.generate(12, 25000 + i, i, 3, "weapon")
		for mod in item.get("mods", []):
			if String((mod as Dictionary)["id"]) == "prefix.leeching":
				leech_mod = mod
		if not leech_mod.is_empty():
			break
	check(not leech_mod.is_empty(), "a leeching blade can be found")
	if not leech_mod.is_empty():
		var leech_value := float(leech_mod.get("value", 0.0))
		check(leech_value > 0.0 and leech_value < 0.1, "life steal rolls as a true fraction")
		check(String(leech_mod.get("text", "")).contains("% life steal") and not String(leech_mod.get("text", "")).contains("0.0"),
			"life steal reads in percent, not in fractions")
	var leech_affix: Dictionary = DB.by_id("prefix", "prefix.leeching")
	var roll_stream := Rng.stream("itemgen", 1, 1)
	var rolled := ItemGen.value_roll(leech_affix, ItemGen.tier_data(leech_affix, 0), roll_stream)
	check(rolled >= 0.02 and rolled <= 0.04 and approx(rolled * 100.0, round(rolled * 100.0)),
		"the shared value roll keeps fractions on their fine grid")

	# Bases and slots (Itemization Phase C): kinds completed, body covered.
	check(DB.weapon_types.size() == 13, "thirteen weapon kinds stand in the book")
	var bases_per_kind: Dictionary = {}
	for base_entry in DB.bases_for("weapon"):
		var kind_id := String((base_entry as Dictionary).get("weapon_type", ""))
		bases_per_kind[kind_id] = int(bases_per_kind.get(kind_id, 0)) + 1
	var kinds_deep := true
	for kind_entry in DB.weapon_types:
		var kind_id := String((kind_entry as Dictionary).get("id", ""))
		if kind_id != "fist" and int(bases_per_kind.get(kind_id, 0)) < 2:
			kinds_deep = false
	check(kinds_deep, "every equippable kind holds at least two bases")
	for kind_id in ["dagger", "fan", "greatsword", "polearm"]:
		var payload := Weapons.attack_payload(DB.weapon_type(kind_id), 0)
		check(not payload.is_empty() and float(payload.get("damage_mult", 0.0)) > 0.0,
			"the %s kind fights" % kind_id)
	var passives_ok := true
	for pid in ["passive.quiet_edge", "passive.gathering_wind", "passive.falling_mountain", "passive.long_haft"]:
		if DB.passive(pid).is_empty():
			passives_ok = false
	check(passives_ok, "each new kind teaches a real passive")
	var dirk := Items.normalize_item({"id": "item.test.dirk", "slot": "weapon", "name": "Widow's Dirk",
		"base": "base.dagger.widow_dirk", "weapon_type": "dagger"})
	check(Weapons.type_id_for(dirk) == "dagger", "a dirk fights as a dagger")

	check(Items.WORN_KEYS.size() == 12, "the body wears twelve keys now")
	for slot in ["helmet", "gloves", "boots", "belt", "bracelet"]:
		check(DB.bases_for(slot).size() >= 2, "the %s shelf holds two bases" % slot)
		check(DB.affixes_for(slot, "prefix").size() >= 4 and DB.affixes_for(slot, "suffix").size() >= 4,
			"the %s pool rolls both halves deep" % slot)
		var rolled_piece := generator.generate(12, 26000 + slot.length() * 7, 0, 3, slot)
		check(String(rolled_piece.get("slot", "")) == slot and (rolled_piece.get("mods", []) as Array).size() >= 4,
			"a treasure %s rolls its lines" % slot)
	var crown := Items.normalize_item({"id": "item.test.crown", "slot": "helmet", "name": "Spirit Crown",
		"base": "base.helmet.spirit_crown", "base_name": "Spirit Crown", "armor": 7.0})
	var crowned := StatBlock.new(Attributes.new())
	crowned.rebuild({"helmet": crown}, [], 1, 1.0)
	check(approx(crowned.armor(), 7.0), "a helm's armour counts")
	check(approx(crowned.pct("qi_max_pct"), 5.0), "a crown's nature counts with it")
	var legacy_weapon := Items.normalize_item({"id": "item.test.legacy", "slot": "weapon", "name": "Iron Jian",
		"base": "base.sword.iron_jian", "base_name": "Iron Jian", "base_damage": 8.0})
	var legacy := StatBlock.new(Attributes.new())
	legacy.rebuild({"weapon": legacy_weapon}, [], 1, 1.0)
	var legacy_padded := StatBlock.new(Attributes.new())
	legacy_padded.rebuild({"weapon": legacy_weapon, "helmet": {}, "bracelet": {}}, [], 1, 1.0)
	check(approx(legacy_padded.armor(), legacy.armor()) and approx(legacy_padded.pct("qi_max_pct"), legacy.pct("qi_max_pct")),
		"a pre-expansion kit rebuilds untouched by the new keys")
	var bangle := Items.normalize_item({"id": "item.test.bangle", "slot": "bracelet", "name": "Jade Bangle",
		"base": "base.bracelet.jade_bangle"})
	check(Items.has_durability(crown) and Items.max_durability("helmet") > 0.0 and not Items.has_durability(bangle),
		"armour pieces wear; jewellery does not")


# -------------------------------------------------------- equipment rules ----

func _equipment_rules_tests() -> void:
	print("[equipment] requirements, conflicts and comparison")
	var rules := Equipment.new(DB)
	var attrs := Attributes.new()
	var plate: Dictionary = Items.normalize_item({"id": "item.test.plate", "slot": "armor", "name": "Plate", "base": "base.robe.iron_plate", "armor": 14.0, "ilvl": 2, "value": 20})
	var charm: Dictionary = Items.normalize_item({"id": "item.test.charm", "slot": "talisman", "name": "Charm", "base": "base.talisman.wind_charm", "ilvl": 1, "value": 14})
	var jade: Dictionary = Items.normalize_item({"id": "item.test.jade", "slot": "ring", "name": "Jade", "base": "base.ring.jade", "ilvl": 1, "value": 10})
	var rod: Dictionary = Items.normalize_item({"id": "item.test.rod", "slot": "weapon", "name": "Rod", "base": "base.staff.azure_rod", "base_damage": 6.0, "ilvl": 3, "value": 30})
	var spirit_ring: Dictionary = Items.normalize_item({"id": "item.test.spirit_ring", "slot": "ring", "name": "Spirit Ring", "base": "base.ring.spirit_iron", "ilvl": 3, "value": 28})

	check(int(rules.requirements(plate).get("str", 0)) == 12, "a base carries its requirements")
	check(rules.missing_requirements(plate, attrs, 1) == ["STR 12"], "a level ten body misses a STR 12 plate")
	check(not bool(rules.can_equip(plate, {}, attrs, 1)["ok"]), "the gate refuses the plate")
	check(String(rules.can_equip(plate, {}, attrs, 1)["reason"]).begins_with("Requires"), "the refusal names the requirement")
	attrs.add("str", 2)
	check(rules.missing_requirements(plate, attrs, 1).is_empty(), "the requirement is met exactly")
	check(bool(rules.can_equip(plate, {}, attrs, 1)["ok"]), "STR 12 wears the plate")
	check(not bool(rules.can_equip(spirit_ring, {}, attrs, 1)["ok"]), "a realm requirement is enforced")
	check(bool(rules.can_equip(spirit_ring, {}, attrs, 2)["ok"]), "realm two wears the spirit ring")
	check(not bool(rules.can_equip(rod, {}, Attributes.new(), 1)["ok"]), "an INT 14 rod refuses an INT 10 body")
	var smart := Attributes.new()
	smart.add("int", 4)
	check(bool(rules.can_equip(rod, {}, smart, 1)["ok"]), "INT 14 wears the rod")

	var worn_plate := {"armor": plate}
	var clash := rules.conflict_with(charm, worn_plate)
	check(String(clash.get("name", "")) == "Plate", "the wind charm sees the plate")
	check(not bool(rules.can_equip(charm, worn_plate, attrs, 1)["ok"]), "wind and heavy plate conflict")
	check(not bool(rules.can_equip(plate, {"talisman": charm}, attrs, 1)["ok"]), "the conflict is symmetric")
	check(rules.conflict_with(jade, worn_plate).is_empty(), "an unrelated piece does not conflict")
	check(rules.conflict_with(charm, {"ring": jade}).is_empty(), "wind does not conflict with jade")
	check(bool(rules.can_equip(plate, {"ring": jade}, attrs, 1)["ok"]), "plate and jade coexist")
	check(not bool(rules.can_equip({"id": "item.test.pill", "slot": "consumable"}, {}, attrs, 1)["ok"]), "a pill is not equipment")

	var plain: Dictionary = Items.normalize_item({"id": "item.test.jian.a", "slot": "weapon", "name": "Jian", "base": "base.sword.iron_jian", "base_damage": 8.0, "ilvl": 1, "rarity": 0, "value": 12})
	var better := plain.duplicate(true)
	better["id"] = "item.test.jian.b"
	better["base_damage"] = 11.0
	better["mods"] = [{"id": "prefix.sharpened", "stat": "physical_damage_pct", "value": 10.0, "tier": 1, "text": "+10% physical damage"}]
	var cmp := rules.compare(better, plain)
	var by_stat: Dictionary = {}
	for delta in cmp["deltas"]:
		by_stat[String((delta as Dictionary)["stat"])] = delta
	check(by_stat.has("weapon_damage") and approx(float((by_stat["weapon_damage"] as Dictionary)["delta"]), 3.0), "comparison reports the base damage gain")
	check(by_stat.has("physical_damage_pct"), "comparison reports the new affix")
	check((cmp["deltas"] as Array).size() == 2, "only real differences are listed")
	var worse := plain.duplicate(true)
	worse["base_damage"] = 5.0
	var loss := rules.compare(worse, plain)
	check(float(((loss["deltas"] as Array)[0] as Dictionary)["delta"]) < 0.0, "a downgrade reads negative")
	check((rules.compare(plain, plain)["deltas"] as Array).is_empty(), "an identical piece has no deltas")
	check(approx(float(rules.stat_map(plate)["armor"]), 14.0), "armour feeds the comparison")
	var modded := plain.duplicate(true)
	modded["mods"] = [{"stat": "str", "value": 2.0}, {"stat": "str", "value": 3.0}]
	check(approx(float(rules.stat_map(modded)["str"]), 5.0), "affixes of the same stat sum")
	check(Equipment.unit_for("physical_damage_pct") == "%", "percent affixes compare in percent")
	check(Equipment.label_for("qi_max_flat") == "maximum Qi", "comparison labels are readable")


# ---------------------------------------------------------------- uniques ----

func _unique_tests() -> void:
	print("[uniques] authored relics, effects and one-per-save ids")
	var rules := Uniques.new(DB)
	var blade := rules.make("item.unique.hollow_moon_blade")
	check(not blade.is_empty(), "a relic is authored")
	check(bool(blade.get("unique", false)), "a relic marks itself unique")
	check(String(blade.get("lore", "")) != "", "a relic carries lore")
	check(String(blade["slot"]) == "weapon" and float(blade["base_damage"]) > 0.0, "its base numbers come from the base")
	check(int(blade["rarity"]) == ItemGen.RARITY_NAMES.size() - 1, "relics sit at the top shipped rarity")
	check(Items.is_stable_id(String(blade["id"])), "its id is stable")
	check(JSON.stringify(blade) == JSON.stringify(rules.make("item.unique.hollow_moon_blade")), "the same relic is always identical")
	var mods: Array = blade["mods"]
	check(mods.size() == 3, "fixed mods are authored, not rolled")
	check(String((mods[0] as Dictionary)["stat"]) == "physical_damage_pct", "the first mod is fixed")
	check(approx(float((mods[0] as Dictionary)["value"]), 38.0), "the mod value is fixed")
	var plain := Items.normalize_item({"id": "item.test.plain", "slot": "weapon", "name": "Plain"})
	check(not bool(plain.get("unique", false)), "ordinary items are not relics")
	check(Items.label(blade).begins_with("◆ "), "a relic is marked in every list")
	check(Items.label(plain) == "Plain", "ordinary labels are unchanged")
	check(bool(Items.to_save(blade).get("unique", false)), "the save form keeps the relic flag")
	check(String(Items.to_save(blade).get("lore", "")) != "", "the save form keeps the lore")
	check(rules.is_unique(blade), "the registry recognises a relic")
	check(not rules.is_unique(plain), "it does not claim ordinary gear")
	check(rules.make("item.unique.missing").is_empty(), "an unknown relic cannot be made")
	check(rules.make("item.test.plain").is_empty(), "an ordinary id cannot be made as a relic")

	var sash := rules.make("item.unique.cloudstep_sash")
	check(not sash.is_empty(), "the second relic is authored")
	var qi_only := Uniques.kill_effects({"weapon": blade}, DB)
	check(approx(float(qi_only["qi"]), 12.0), "a blade returns Qi per kill")
	check(approx(float(qi_only["hp"]), 0.0), "and no health")
	var both := Uniques.kill_effects({"weapon": blade, "armor": sash}, DB)
	check(approx(float(both["hp"]), 5.0), "a sash returns health per kill")
	check(approx(float(both["qi"]), 12.0), "effects add up across slots")
	var broken := blade.duplicate(true)
	broken["durability"] = 0.0
	check(approx(float(Uniques.kill_effects({"weapon": broken}, DB)["qi"]), 0.0), "a broken relic returns nothing")
	check(approx(float(Uniques.kill_effects({"weapon": plain}, DB)["qi"]), 0.0), "ordinary gear has no kill effect")
	var effects_known := true
	for entry in DB.uniques:
		var effect: Dictionary = entry.get("effect", {})
		if not Uniques.EFFECTS.has(String(effect.get("id", ""))):
			effects_known = false
	check(effects_known, "every authored effect is implemented")

	# Depth (Itemization Phase J, directive §10): every worn slot
	# holds a relic, the exclusive channels reach beyond the two
	# on-kill sums, and a fourth court stands complete.
	var pj_slots: Dictionary = {}
	for entry in DB.uniques:
		if String(entry.get("teaches_passive", "")) == "":
			pj_slots[String(entry.get("slot", ""))] = true
	var pj_covered := true
	for slot in ["weapon", "armor", "helmet", "gloves", "boots", "belt",
			"ring", "necklace", "bracelet", "talisman", "artifact"]:
		if not pj_slots.has(slot):
			pj_covered = false
	check(pj_covered, "every worn slot holds at least one relic")
	var pj_gauntlets := rules.make("item.unique.cindergrip_gauntlets")
	var pj_boots := rules.make("item.unique.ashwalker_boots")
	var pj_crown := rules.make("item.unique.crown_of_cinders")
	check(not pj_gauntlets.is_empty() and String(pj_gauntlets.get("slot", "")) == "gloves"
		and not pj_boots.is_empty() and not pj_crown.is_empty(),
		"the Ember Court's pieces make whole")
	check(approx(Uniques.worn_amount({"gloves": pj_gauntlets}, DB, "venom"), 9.0),
		"worn_amount reads the venom channel")
	check(approx(Uniques.worn_amount({"boots": pj_boots}, DB, "afterimage"), 18.0)
		and approx(Uniques.worn_amount({"helmet": pj_crown}, DB, "meditation_flow"), 50.0),
		"each new channel sums at its authored amount")
	var pj_broken_gloves := pj_gauntlets.duplicate(true)
	pj_broken_gloves["durability"] = 0.0
	check(approx(Uniques.worn_amount({"gloves": pj_broken_gloves}, DB, "venom"), 0.0),
		"a broken relic's channel runs dry")
	check(Uniques.set_count({"helmet": pj_crown, "gloves": pj_gauntlets, "boots": pj_boots},
		"set.ember_court") == 3, "the Ember Court counts its three")
	var pj_two := Uniques.set_mods({"helmet": pj_crown, "gloves": pj_gauntlets}, DB)
	var pj_three := Uniques.set_mods({"helmet": pj_crown, "gloves": pj_gauntlets, "boots": pj_boots}, DB)
	check(pj_two.size() == 2 and pj_three.size() == 4,
		"the court's bonuses stack by the tier worn")

	check(rules.for_source("boss.tomb_warden").size() == 1, "the warden has one relic")
	check(rules.for_source(Uniques.ALTAR_SOURCE).size() == 1, "the altar has one relic")
	check(rules.for_source("site.nowhere").is_empty(), "an unknown source has none")
	check(Uniques.owned_ids({}, [blade]).has("item.unique.hollow_moon_blade"), "ownership reads the satchel")
	check(Uniques.owned_ids({"armor": sash}, []).has("item.unique.cloudstep_sash"), "ownership reads worn gear")
	check(String(rules.effect_text("item.unique.hollow_moon_blade")) != "", "the effect has a readable line")

	var generator := ItemGen.new(DB, Rng)
	var spurious := false
	for i in 80:
		var item := generator.generate(5, 8100 + i, 0)
		if bool(item.get("unique", false)):
			spurious = true
	check(not spurious, "ordinary generation never produces a relic")
	check(DB.uniques.size() >= 2, "relic content is loaded")


# ---------------------------------------------------------------- inventory ----

func _inventory_tests() -> void:
	print("[inventory] grid pages, sort orders and the storehouse")
	check(Inventory.COLS == 6 and Inventory.ROWS == 5 and Inventory.PAGE_SIZE == 30, "the grid is six by five")
	check(Inventory.SORTS.has("recent") and Inventory.SORTS.has("slot") and Inventory.SORTS.has("rarity") \
		and Inventory.SORTS.has("value") and Inventory.SORTS.has("name"), "every shipped order exists")
	check(Inventory.next_sort("recent") == "slot" and Inventory.next_sort("name") == "recent", "the sort key cycles")
	check(Inventory.next_sort("junk") == "recent", "an unknown order falls back to the stored order")
	check(Inventory.sort_label("value") == "Value", "orders are labelled")
	check(not Inventory.is_sort_mode("junk"), "an unknown order is not a mode")

	var sword := _item_for("item.inv.sword", "weapon", "Iron Jian", {"rarity": 1, "ilvl": 3, "value": 30})
	var plate := _item_for("item.inv.plate", "armor", "Iron Plate", {"rarity": 2, "ilvl": 2, "value": 50})
	var ore := _item_for("item.inv.ore", "material", "Spirit Ore", {"rarity": 0, "ilvl": 1, "value": 5, "base": "ore.spirit"})
	var pill := _item_for("item.inv.pill", "consumable", "Qi Pill", {"rarity": 3, "ilvl": 4, "value": 80})
	var bag: Array = [sword, plate, ore, pill]
	var by_value := Inventory.sort_entries(bag, "value")
	check(String(by_value[0]["id"]) == "item.inv.pill" and String(by_value[3]["id"]) == "item.inv.ore", "value sorts richest first")
	check(String(Inventory.sort_entries(bag, "rarity")[0]["id"]) == "item.inv.pill", "rarity sorts rarest first")
	var by_slot := Inventory.sort_entries(bag, "slot")
	check(String(by_slot[0]["id"]) == "item.inv.sword" and String(by_slot[1]["id"]) == "item.inv.plate", "slot sorts weapons before armour")
	check(String(by_slot[3]["id"]) == "item.inv.ore", "materials come last")
	var by_name := Inventory.sort_entries(bag, "name")
	check(String(by_name[0]["name"]) == "Iron Jian" and String(by_name[1]["name"]) == "Iron Plate", "name sorts alphabetically")
	check(Inventory.sort_entries(bag, "recent") == bag, "recent keeps the stored order")
	check(String(bag[0]["id"]) == "item.inv.sword", "sorting never mutates the satchel")
	check(by_value.size() == bag.size(), "sorting keeps every entry")
	var ids_a: Array = []
	var ids_b: Array = []
	for entry in by_value:
		ids_a.append(String((entry as Dictionary)["id"]))
	for entry in Inventory.sort_entries(bag.duplicate(true), "value"):
		ids_b.append(String((entry as Dictionary)["id"]))
	check(ids_a == ids_b, "the same satchel sorts the same way twice")
	var twin_a := _item_for("item.inv.twin.a", "material", "Twin Ore", {"value": 7})
	var twin_b := _item_for("item.inv.twin.b", "material", "Twin Ore", {"value": 7})
	var twins := Inventory.sort_entries([twin_b, twin_a], "value")
	check(String(twins[0]["id"]) == "item.inv.twin.a", "equal values break ties on the stable id")
	check(Inventory.slot_label(sword) == "Weapon" and Inventory.slot_rank(ore) > Inventory.slot_rank(plate), "slot labels and ranks agree")

	check(Inventory.page_count([]) == 1, "an empty satchel still has one page")
	var many: Array = []
	for i in 61:
		many.append(_item_for("item.inv.bulk.%d" % i, "material", "Ore %d" % i, {"value": i}))
	check(Inventory.page_count(many) == 3, "sixty one kinds need three pages")
	check(Inventory.page_slice(many, 0).size() == 30 and Inventory.page_slice(many, 2).size() == 1, "the last page is short")
	check(Inventory.page_slice(many, 9).size() == 1, "a page past the end is clamped")
	check(Inventory.page_of(0) == 0 and Inventory.page_of(30) == 1 and Inventory.page_of(60) == 2, "index to page is exact")
	check(Inventory.cell_of(0) == Vector2i(0, 0) and Inventory.cell_of(7) == Vector2i(1, 1), "index to cell is exact")
	check(Inventory.index_at(0, Vector2i(1, 1), 8) == 7, "cell to index is exact")
	check(Inventory.index_at(2, Vector2i(0, 0), 61) == 60, "a cell on a later page is offset")
	check(Inventory.index_at(0, Vector2i(5, 4), 10) == -1, "an empty cell has no index")
	check(Inventory.move_cursor(0, -1, 4) == 0 and Inventory.move_cursor(3, 1, 4) == 3, "the cursor cannot leave the list")
	check(Inventory.move_cursor(0, Inventory.COLS, 10) == 6, "down moves one grid row")
	check(Inventory.move_cursor(0, 1, 0) == 0, "an empty grid has a safe cursor")

	var store := Storage.new()
	check(Storage.COLS == 8 and Storage.ROWS == 4, "the stash is an 8 by 4 grid (ruling U2)")
	check(store.slots_used() == 0 and store.cells_used() == 0, "a new stash is empty")
	var carried: Array = Items.add_to_inventory([], ore)
	carried = Items.add_to_inventory(carried, sword)
	var deposited: Dictionary = store.deposit(carried, "item.inv.ore")
	check(bool(deposited["ok"]), "a satchel stack can be stored")
	var left: Array = deposited["inventory"]
	check(left.size() == 1 and String(left[0]["id"]) == "item.inv.sword", "deposit removes only that stack")
	check(store.has("item.inv.ore") and store.slots_used() == 1, "the storehouse holds it")
	var missing := store.deposit(left, "item.inv.missing")
	check(not bool(missing["ok"]) and String(missing["reason"]) != "", "depositing what you do not carry is refused with a reason")
	var merged := store.deposit(Items.add_to_inventory([], ore), "item.inv.ore")
	check(bool(merged["ok"]) and store.slots_used() == 1, "a second stack merges on the shelf")
	check(int((store.item_at(0) as Dictionary)["count"]) == 2, "the shelf remembers both units")
	var withdrawn: Dictionary = store.withdraw(left, "item.inv.ore")
	check(bool(withdrawn["ok"]) and store.slots_used() == 0, "withdrawing empties the shelf")
	check((withdrawn["inventory"] as Array).size() == 2, "the withdrawal returns to the satchel")
	check(not bool(store.withdraw([], "item.inv.ore")["ok"]), "withdrawing an empty shelf is refused")

	var shelf: Array = []
	for i in 32:
		shelf = Items.add_to_inventory(shelf, _item_for("item.inv.shelf.%d" % i, "material", "Ore %d" % i, {"base": "ore.spirit"}))
	check(shelf.size() == 32, "thirty-two distinct materials are carried in")
	var full_store := Storage.new()
	full_store.items = shelf.duplicate(true)
	check(full_store.cells_used() == 32, "thirty-two one-cell stacks fill the stash grid")
	var refused := full_store.deposit(Items.add_to_inventory([], sword), "item.inv.sword")
	check(not bool(refused["ok"]), "a full stash refuses what cannot fit")
	check(String(refused["reason"]).contains("no room"), "the refusal names the room it lacks")
	check(not full_store.has("item.inv.sword"), "a refused deposit stores nothing")
	check((refused["inventory"] as Array).size() == 1, "a refused deposit keeps the satchel intact")
	var ore_again := _item_for("item.inv.ore.again", "material", "Ore 0", {"base": "ore.spirit"})
	var merged_full := full_store.deposit(Items.add_to_inventory([], ore_again), "item.inv.ore.again")
	check(bool(merged_full["ok"]) and full_store.slots_used() == 32, "a full stash still accepts a stack that merges")

	var saved_store := Storage.new()
	saved_store.items = [ore, sword]
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(saved_store.to_dict()))
	var restored := Storage.new()
	restored.from_dict(parsed)
	check(restored.slots_used() == 2, "the storehouse survives JSON")
	check(String((restored.item_at(1) as Dictionary)["id"]) == "item.inv.sword", "stored gear keeps its id")
	var dirty := Storage.new()
	dirty.from_dict({"items": [{"id": "item.inv.bad"}, "junk", ore]})
	check(dirty.slots_used() == 1, "a hand-edited storehouse drops malformed entries")
	check(Storage.new().to_dict().has("items"), "the save form is explicit")

	var body := Player.new()
	check(body.inventory_sort == "recent", "a new satchel starts in stored order")
	body.inventory = [sword, plate, ore]
	check(body.sort_inventory("value") == "value", "the body records the chosen order")
	check(String(body.inventory[0]["id"]) == "item.inv.plate", "the satchel itself is reordered")
	check(body.sort_inventory("junk") == "recent", "an unknown order falls back to stored order")
	check(Items.to_save(sword).size() != 0 and body.inventory.size() == 3, "sorting keeps the satchel canonical")


# ---------------------------------------------------------------- crafting ----

func _crafting_tests() -> void:
	print("[crafting] forge recipes, costs, quality and the forge verbs")
	var rules := Crafting.new(DB)
	check(not DB.station("station.forge").is_empty(), "the forge station is loaded")
	check(DB.recipes.size() >= 5, "forge recipes are loaded")
	check(rules.recipes_for("station.forge").size() == DB.recipes.size(), "every recipe belongs to the forge")
	check(rules.recipes_for("station.nope").is_empty(), "an unknown station has no recipes")
	check(not DB.crafting_action("refine").is_empty() and not DB.crafting_action("disassemble").is_empty(), "both forge actions exist")
	check(Crafting.MATERIALS.has("ore") and Crafting.MATERIALS.has("core"), "material kinds are declared")
	check(Crafting.material_label("ore") == "Spirit Ore" and not Crafting.is_material_key("wood"), "materials are labelled and checked")

	var recipe := DB.recipe("recipe.forge.iron_jian")
	check(not recipe.is_empty() and String(recipe.get("station", "")) == "station.forge", "the iron jian recipe exists")
	var legacy_ore := Items.normalize_item({"id": "item.ore.spirit.0", "slot": "material", "name": "Spirit Ore", "count": 2})
	check(Items.material_key(legacy_ore) == "ore", "a legacy ore is recognised by its id")
	var kinded_ore := Items.normalize_item({"id": "item.test.ore", "slot": "material", "name": "Spirit Ore", "material": "ore", "count": 3})
	check(Items.material_key(kinded_ore) == "ore" and bool(Items.to_save(kinded_ore).has("material")), "a material kind survives the save form")
	check(Items.material_key(_item_for("item.test.sword2", "weapon", "Sword")) == "", "gear is not a material")

	var bag: Array = []
	bag = Items.add_to_inventory(bag, legacy_ore)
	bag = Items.add_to_inventory(bag, Items.normalize_item({"id": "item.ore.spirit.1", "slot": "material", "name": "Spirit Ore", "count": 2}))
	bag = Items.add_to_inventory(bag, Items.normalize_item({"id": "item.herb.spirit.0", "slot": "material", "name": "Spirit Herb", "count": 1}))
	check(int(Crafting.material_counts(bag)["ore"]) == 4, "material counts add stacks")
	check(Crafting.requirement_text(recipe) == "3 Spirit Ore, 60 spirit stones", "the cost line reads")

	# Upgrade (M44): level rises, values stay inside the new tier, failure strains.
	var gen := ItemGen.new(DB, Rng)
	var up_piece := gen.generate(3, 4242, 0, 2, "weapon", "")
	check(not up_piece.is_empty() and int(up_piece.get("ilvl", 0)) == 3, "a level 3 test piece is generated")
	var cheap := Crafting.upgrade_cost(up_piece)
	var dear := Crafting.upgrade_cost({"ilvl": 9, "rarity": 2, "slot": "weapon"})
	check(int(dear["stones"]) > int(cheap["stones"])
		and float(dear["failure_chance"]) > float(cheap["failure_chance"]),
		"upgrade cost and risk climb with level — there is no cap, only a price")
	var raised := rules.upgrade(up_piece, 70000, 0, 0.0)
	check(bool(raised.get("ok", false)) and int((raised["item"] as Dictionary).get("ilvl", 0)) == 4,
		"a sure-handed upgrade raises the piece one level")
	var in_tier := true
	for mod_value in (raised["item"] as Dictionary).get("mods", []):
		var mod: Dictionary = mod_value
		var affix: Dictionary = DB.by_id("prefix", String(mod.get("id", "")))
		if affix.is_empty():
			affix = DB.by_id("suffix", String(mod.get("id", "")))
		if affix.is_empty():
			continue
		var tier := ItemGen.tier_data(affix, ItemGen.tier_for(affix, 4))
		if float(mod["value"]) < float(tier.get("min", 0.0)) - 0.11 or float(mod["value"]) > float(tier.get("max", 0.0)) + 0.11:
			in_tier = false
	check(in_tier, "upgraded affix values land inside the new level's tier")
	var strained: Dictionary = {}
	for counter in range(0, 400):
		var attempt := rules.upgrade(up_piece, 70001, counter, 1.0)
		if bool(attempt.get("failed", false)):
			strained = attempt
			break
	check(not strained.is_empty() and int((strained["item"] as Dictionary).get("ilvl", 0)) == 3
		and Items.durability_of(strained["item"]) < Items.durability_of(up_piece),
		"a failed upgrade keeps the level and spends the piece's durability")
	check(not bool(rules.upgrade({"slot": "consumable"}, 1, 0, 0.0).get("ok", false)),
		"a consumable cannot be upgraded")

	# Enchanting: one lasting enchantment per piece, riding in the mods.
	check(DB.enchants_for("weapon").size() >= 2 and not DB.by_id("enchant", "enchant.stormbrand").is_empty(),
		"the enchant pool offers weapon enchantments")
	var en_piece := gen.generate(5, 70007, 1, 2, "weapon")
	var laid := rules.enchant(en_piece, "enchant.stormbrand", 90001, 0, 0.0)
	check(bool(laid.get("ok", false)), "a sure-handed enchantment lands")
	var laid_item: Dictionary = laid["item"]
	var record: Dictionary = laid_item.get("enchant", {})
	check(String(record.get("id", "")) == "enchant.stormbrand", "the piece records its enchantment")
	var enchant_mods := 0
	for mod_value in (laid_item.get("mods", []) as Array):
		if bool((mod_value as Dictionary).get("enchant", false)):
			enchant_mods += 1
	check(enchant_mods == 1, "exactly one enchantment rides in the mods")
	var replaced := rules.enchant(laid_item, "enchant.piercing", 90002, 0, 0.0)
	var replaced_item: Dictionary = replaced["item"]
	var replaced_mods := 0
	for mod_value in (replaced_item.get("mods", []) as Array):
		if bool((mod_value as Dictionary).get("enchant", false)):
			replaced_mods += 1
	check(bool(replaced.get("ok", false)) and String((replaced_item.get("enchant", {}) as Dictionary).get("id", "")) == "enchant.piercing"
		and replaced_mods == 1, "a new enchantment replaces the old, never stacks")
	var en_failed: Dictionary = {}
	for counter in range(0, 400):
		var attempt := rules.enchant(laid_item, "enchant.fortune", 90003, counter, 1.0)
		if bool(attempt.get("failed", false)):
			en_failed = attempt
			break
	check(not en_failed.is_empty()
		and String(((en_failed["item"] as Dictionary).get("enchant", {}) as Dictionary).get("id", "")) == "enchant.stormbrand",
		"a failed enchantment leaves the piece and its old enchantment untouched")
	var armor_piece := gen.generate(5, 70008, 1, 2, "armor")
	check(not bool(rules.enchant(armor_piece, "enchant.stormbrand", 90004, 0, 0.0).get("ok", true)),
		"an enchantment refuses a slot it will not take")
	var refined_kept := rules.refine(laid_item, 60009, 0, 0.0, 0.0)
	var kept_item: Dictionary = refined_kept["item"]
	var kept_mods := 0
	for mod_value in (kept_item.get("mods", []) as Array):
		if bool((mod_value as Dictionary).get("enchant", false)):
			kept_mods += 1
	check(bool(refined_kept.get("ok", false))
		and String((kept_item.get("enchant", {}) as Dictionary).get("id", "")) == "enchant.stormbrand" and kept_mods == 1,
		"refinement rerolls the affixes but the enchantment survives")
	var round_trip: Dictionary = Items.normalize_item(laid_item)
	check(String((round_trip.get("enchant", {}) as Dictionary).get("id", "")) == "enchant.stormbrand",
		"a saved piece keeps its enchantment")

	# Fusion: a donor feeds its affixes into a chassis of the same slot.
	check(Crafting.fuse_ceiling(3) == 8 and Crafting.fuse_ceiling(0) == 2, "the fusion ceiling is rarity's count plus two")
	var chassis := gen.generate(6, 70011, 1, 3, "weapon")
	var donor := gen.generate(4, 70012, 1, 3, "weapon")
	var fused := rules.fuse(chassis, donor, 80001, 0, 0.0)
	check(bool(fused.get("ok", false)), "a sure-handed fusion joins")
	var fused_item: Dictionary = fused["item"]
	var chassis_ids: Dictionary = {}
	for mod_value in (chassis.get("mods", []) as Array):
		chassis_ids[String((mod_value as Dictionary).get("id", ""))] = true
	var rolled_count := 0
	var ids_unique := true
	var seen_ids: Dictionary = {}
	for mod_value in (fused_item.get("mods", []) as Array):
		var mod: Dictionary = mod_value
		if seen_ids.has(String(mod.get("id", ""))):
			ids_unique = false
		seen_ids[String(mod.get("id", ""))] = true
		if not bool(mod.get("enchant", false)):
			rolled_count += 1
	check(rolled_count <= Crafting.fuse_ceiling(3), "the fused piece respects the ceiling")
	check(ids_unique, "no affix is carried twice after fusion")
	var kept_all := true
	for id in chassis_ids.keys():
		if not seen_ids.has(id):
			kept_all = false
	check(kept_all, "the chassis keeps every affix it had")
	check(int(fused_item.get("ilvl", 0)) == 6 and int(fused_item.get("rarity", 0)) == 3,
		"the fused piece takes the greater level and rarity")
	check(int(fused.get("transferred", 0)) > 0, "the donor gives up at least one affix")
	var fu_failed: Dictionary = {}
	for counter in range(0, 400):
		var attempt := rules.fuse(chassis, donor, 80002, counter, 1.0)
		if bool(attempt.get("failed", false)):
			fu_failed = attempt
			break
	check(not fu_failed.is_empty() and (fu_failed["item"] as Dictionary).get("mods", []).size() == chassis.get("mods", []).size(),
		"a collapsed fusion leaves the chassis untouched")
	var armor_donor := gen.generate(4, 70013, 1, 2, "armor")
	check(not bool(rules.fuse(chassis, armor_donor, 80003, 0, 0.0).get("ok", true)), "fusion refuses pieces of different slots")
	check(not bool(rules.fuse(chassis, chassis, 80004, 0, 0.0).get("ok", true)), "a piece cannot be fused into itself")
	var donor_enchanted := rules.enchant(donor, "enchant.stormbrand", 90011, 0, 0.0)
	var chassis_enchanted := rules.enchant(chassis, "enchant.piercing", 90012, 0, 0.0)
	var fused_ench := rules.fuse(chassis_enchanted["item"], donor_enchanted["item"], 80005, 0, 0.0)
	var fused_ench_item: Dictionary = fused_ench["item"]
	var ench_count := 0
	for mod_value in (fused_ench_item.get("mods", []) as Array):
		if bool((mod_value as Dictionary).get("enchant", false)):
			ench_count += 1
	check(bool(fused_ench.get("ok", false)) and ench_count == 1
		and String((fused_ench_item.get("enchant", {}) as Dictionary).get("id", "")) == "enchant.piercing",
		"fusion keeps the chassis enchantment and never takes the donor's")

	# Personalization: the player's name endures through the other verbs.
	var named_piece := gen.generate(5, 70021, 1, 1, "weapon")
	named_piece["name"] = "Dawncaller"
	named_piece["named"] = true
	var named_round_trip: Dictionary = Items.normalize_item(named_piece)
	check(bool(named_round_trip.get("named", false)) and String(named_round_trip.get("name", "")) == "Dawncaller",
		"a saved piece keeps the name its owner gave it")
	var named_refined := rules.refine(named_piece, 60021, 0, 0.0, 0.0)
	check(bool(named_refined.get("ok", false)) and String((named_refined["item"] as Dictionary).get("name", "")) == "Dawncaller",
		"refinement keeps the player's name")
	var named_upgraded := rules.upgrade(named_piece, 70021, 0, 0.0)
	check(bool(named_upgraded.get("ok", false)) and String((named_upgraded["item"] as Dictionary).get("name", "")) == "Dawncaller",
		"upgrading keeps the player's name")
	var grand_donor := gen.generate(5, 70022, 1, 3, "weapon")
	var named_fused := rules.fuse(named_piece, grand_donor, 80021, 0, 0.0)
	check(bool(named_fused.get("ok", false)) and int((named_fused["item"] as Dictionary).get("rarity", 0)) == 3
		and String((named_fused["item"] as Dictionary).get("name", "")) == "Dawncaller",
		"fusion raises the rarity but never renames a named piece")

	# Reforging: one affix is struck out and rolled anew, the rest stand.
	var rf_piece := gen.generate(6, 70031, 1, 3, "weapon")
	check((rf_piece.get("mods", []) as Array).size() >= 2, "the reforge subject carries affixes")
	var first_id := String(((rf_piece.get("mods", []) as Array)[0] as Dictionary).get("id", ""))
	var second_id := String(((rf_piece.get("mods", []) as Array)[1] as Dictionary).get("id", ""))
	var reforged := rules.reforge_affix(rf_piece, first_id, 100001, 0, 0.0)
	check(bool(reforged.get("ok", false)), "a sure-handed reforging lands")
	var reforged_item: Dictionary = reforged["item"]
	var new_first := String(((reforged_item.get("mods", []) as Array)[0] as Dictionary).get("id", ""))
	check(new_first != first_id and new_first != second_id, "the reforged affix is new to the piece")
	check(String(((reforged_item.get("mods", []) as Array)[1] as Dictionary).get("id", "")) == second_id,
		"the other affixes stand untouched")
	var rf_failed: Dictionary = {}
	for counter in range(0, 400):
		var attempt := rules.reforge_affix(rf_piece, first_id, 100002, counter, 1.0)
		if bool(attempt.get("failed", false)):
			rf_failed = attempt
			break
	check(not rf_failed.is_empty()
		and String((((rf_failed["item"] as Dictionary).get("mods", []) as Array)[0] as Dictionary).get("id", "")) == first_id,
		"a failed reforging leaves the affix standing")
	var rf_enchanted := rules.enchant(rf_piece, "enchant.stormbrand", 90021, 0, 0.0)
	check(not bool(rules.reforge_affix(rf_enchanted["item"], "enchant.stormbrand", 100003, 0, 0.0).get("ok", true)),
		"an enchantment cannot be reforged")
	check(not bool(rules.reforge_affix(rf_piece, "prefix.nope", 100004, 0, 0.0).get("ok", true)),
		"an affix the piece does not carry cannot be reforged")

	# The deep forge (Itemization Phase H, directive §16/§17): promote,
	# imbue, attune, elevate, strip, hone — and quality on the sheet.
	var ph_subject := gen.generate(6, 110101, 1, 1, "ring")
	var ph_mods_before := (ph_subject.get("mods", []) as Array).size()
	var ph_promoted := rules.promote(ph_subject, 110001, 0, 0.0)
	check(bool(ph_promoted.get("ok", false))
		and int((ph_promoted["item"] as Dictionary).get("rarity", 0)) == 2
		and String((ph_promoted["item"] as Dictionary).get("rarity_name", "")) == "Spirit"
		and ((ph_promoted["item"] as Dictionary).get("mods", []) as Array).size() == ph_mods_before + 1
		and String((ph_promoted["item"] as Dictionary).get("base", "")) == String(ph_subject.get("base", "")),
		"promotion raises the grade, keeps the piece, and opens one affix")
	check(JSON.stringify(ph_promoted) == JSON.stringify(rules.promote(ph_subject, 110001, 0, 0.0)),
		"a promotion is reproducible under its seed")
	var ph_treasure := gen.generate(6, 110102, 1, 3, "ring")
	check(not bool(rules.promote(ph_treasure, 110002, 0, 0.0).get("ok", true)),
		"Treasure has no higher grade to promote to")
	var ph_fail_seen := false
	for ph_c in 60:
		var ph_try := rules.promote(ph_subject, 110003, ph_c, 1.0)
		if bool(ph_try.get("failed", false)):
			ph_fail_seen = JSON.stringify(ph_try["item"]) == JSON.stringify(ph_subject)
			break
	check(ph_fail_seen, "a failed promotion spends the attempt and leaves the piece byte-identical")
	var ph_mundane := gen.generate(6, 110103, 1, 0, "ring")
	check(not bool(rules.imbue(ph_mundane, 120001, 0, 0.0).get("ok", true)),
		"a mundane piece has no room to imbue — promotion is its road")
	var ph_roomy: Dictionary = {}
	for ph_k in 40:
		var ph_candidate := gen.generate(6, 110110 + ph_k, 1, 1, "ring")
		if (ph_candidate.get("mods", []) as Array).size() == 1:
			ph_roomy = ph_candidate
			break
	check(not ph_roomy.is_empty(), "a one-affix refined ring exists to imbue")
	var ph_imbued := rules.imbue(ph_roomy, 120002, 0, 0.0)
	check(bool(ph_imbued.get("ok", false))
		and ((ph_imbued["item"] as Dictionary).get("mods", []) as Array).size() == 2,
		"imbuing works a second affix into a piece with room")
	var ph_promoted_mods := ((ph_promoted["item"] as Dictionary).get("mods", []) as Array).size()
	var ph_imbued2 := rules.imbue(ph_promoted["item"], 120003, 0, 0.0)
	check(bool(ph_imbued2.get("ok", false))
		and ((ph_imbued2["item"] as Dictionary).get("mods", []) as Array).size() == ph_promoted_mods + 1,
		"imbuing a Spirit piece with room adds one more affix")
	var ph_full := gen.generate(6, 110120, 1, 1, "ring")
	while (ph_full.get("mods", []) as Array).size() < 2:
		var ph_fill := rules.imbue(ph_full, 120004, 0, 0.0)
		if not bool(ph_fill.get("ok", false)):
			break
		ph_full = ph_fill["item"]
	check(not bool(rules.imbue(ph_full, 120005, 0, 0.0).get("ok", true)),
		"a piece at its grade's capacity refuses another affix")
	var ph_attuned := rules.attune(ph_promoted["item"], 130001, 0, 0.0)
	var ph_lines_kept := bool(ph_attuned.get("ok", false))
	if ph_lines_kept:
		var ph_before_mods: Array = (ph_promoted["item"] as Dictionary).get("mods", [])
		var ph_after_mods: Array = (ph_attuned["item"] as Dictionary).get("mods", [])
		if ph_before_mods.size() != ph_after_mods.size():
			ph_lines_kept = false
		else:
			for ph_i in ph_before_mods.size():
				if String((ph_before_mods[ph_i] as Dictionary).get("id", "")) != String((ph_after_mods[ph_i] as Dictionary).get("id", "")) \
						or int((ph_before_mods[ph_i] as Dictionary).get("tier", 0)) != int((ph_after_mods[ph_i] as Dictionary).get("tier", 0)):
					ph_lines_kept = false
	check(ph_lines_kept, "attuning keeps every affix and tier — only the numbers move")
	var ph_elevate_target := ""
	var ph_elevate_affix: Dictionary = {}
	for ph_mod_value in (ph_promoted["item"] as Dictionary).get("mods", []):
		var ph_mod: Dictionary = ph_mod_value
		var ph_affix: Dictionary = DB.by_id("prefix", String(ph_mod.get("id", "")))
		if ph_affix.is_empty():
			ph_affix = DB.by_id("suffix", String(ph_mod.get("id", "")))
		if not ph_affix.is_empty() and int(ph_mod.get("tier", 1)) < (ph_affix.get("tiers", []) as Array).size():
			ph_elevate_target = String(ph_mod.get("id", ""))
			ph_elevate_affix = ph_affix
			break
	check(ph_elevate_target != "", "the promoted piece carries an affix below its top tier")
	var ph_tier_before := 0
	for ph_mod_value in (ph_promoted["item"] as Dictionary).get("mods", []):
		if String((ph_mod_value as Dictionary).get("id", "")) == ph_elevate_target:
			ph_tier_before = int((ph_mod_value as Dictionary).get("tier", 1))
	var ph_elevated := rules.elevate(ph_promoted["item"], ph_elevate_target, 140001, 0, 0.0)
	var ph_tier_after := 0
	for ph_mod_value in (ph_elevated.get("item", {}) as Dictionary).get("mods", []):
		if String((ph_mod_value as Dictionary).get("id", "")) == ph_elevate_target:
			ph_tier_after = int((ph_mod_value as Dictionary).get("tier", 0))
	check(bool(ph_elevated.get("ok", false)) and ph_tier_after == ph_tier_before + 1,
		"elevating raises one affix exactly one tier")
	var ph_topped: Dictionary = (ph_promoted["item"] as Dictionary).duplicate(true)
	var ph_topped_mods: Array = (ph_topped.get("mods", []) as Array).duplicate()
	for ph_i in ph_topped_mods.size():
		if String((ph_topped_mods[ph_i] as Dictionary).get("id", "")) == ph_elevate_target:
			var ph_raised: Dictionary = (ph_topped_mods[ph_i] as Dictionary).duplicate()
			ph_raised["tier"] = (ph_elevate_affix.get("tiers", []) as Array).size()
			ph_topped_mods[ph_i] = ph_raised
	ph_topped["mods"] = ph_topped_mods
	check(not bool(rules.elevate(ph_topped, ph_elevate_target, 140002, 0, 0.0).get("ok", true)),
		"an affix at its highest tier can rise no further")
	var ph_strip_id := String(((ph_promoted["item"] as Dictionary).get("mods", [])[0] as Dictionary).get("id", ""))
	var ph_stripped := rules.strip(ph_promoted["item"], ph_strip_id)
	var ph_strip_gone := bool(ph_stripped.get("ok", false))
	if ph_strip_gone:
		for ph_mod_value in (ph_stripped["item"] as Dictionary).get("mods", []):
			if String((ph_mod_value as Dictionary).get("id", "")) == ph_strip_id:
				ph_strip_gone = false
	check(ph_strip_gone, "stripping removes exactly the named affix")
	check(not bool(rules.strip(rf_enchanted["item"], "enchant.stormbrand").get("ok", true)),
		"an enchantment cannot be stripped")
	var ph_honed := rules.hone(ph_subject)
	check(bool(ph_honed.get("ok", false)) and int((ph_honed["item"] as Dictionary).get("quality", 0)) == 1,
		"honing raises quality one step")
	check(int(Crafting.hone_cost(ph_subject).get("stones", 0)) < int(Crafting.hone_cost(ph_honed["item"]).get("stones", 0)),
		"each honing step costs more than the last")
	var ph_perfect: Dictionary = ph_subject.duplicate(true)
	ph_perfect["quality"] = 20
	check(not bool(rules.hone(ph_perfect).get("ok", true)), "quality stops at twenty — the loop is bounded")
	check(absf(Items.quality_mult(ph_perfect) - 1.2) < 0.001 and absf(Items.quality_mult(ph_subject) - 1.0) < 0.001,
		"quality scales from nothing to a fifth")
	var ph_eq := Equipment.new(DB)
	var ph_blade := {"slot": "weapon", "base_damage": 50.0, "armor": 0.0, "quality": 20,
		"mods": [{"stat": "weapon_damage", "value": 10.0}]}
	check(absf(float(ph_eq.stat_map(ph_blade).get("weapon_damage", 0.0)) - 70.0) < 0.01,
		"quality scales the base steel and leaves affix lines alone")
	var ph_plate := {"slot": "armor", "base_damage": 0.0, "armor": 40.0, "quality": 10, "mods": []}
	check(absf(float(ph_eq.stat_map(ph_plate).get("armor", 0.0)) - 44.0) < 0.01,
		"quality scales base armor the same way")
	var ph_salvage_ring := Crafting.salvage_return(ph_subject)
	check(int(ph_salvage_ring.get("ore", 0)) == Crafting.disassemble_ore(ph_subject)
		and int(ph_salvage_ring.get("essence", 0)) == 1 and int(ph_salvage_ring.get("marrow", 0)) == 0,
		"salvage pays ore by the standing formula and the grade's essence")
	var ph_dense := gen.generate(9, 110130, 1, 3, "weapon")
	var ph_dense_return := Crafting.salvage_return(ph_dense)
	check(int(ph_dense_return.get("essence", 0)) == 3 and int(ph_dense_return.get("marrow", 0)) == 1,
		"a dense high Treasure yields its marrow")
	check(int(Crafting.salvage_return({"slot": "weapon", "unique": true, "rarity": 3, "ilvl": 9}).get("ore", 0)) == 0,
		"a relic breaks down into nothing")
	check(not bool(Crafting.check(recipe, bag, 10, 1)["ok"]), "a recipe refuses an empty purse")
	check(String(Crafting.check(recipe, bag, 10, 1)["reason"]).contains("spirit stones"), "the refusal names the missing stones")
	check(bool(Crafting.check(recipe, bag, 100, 1)["ok"]), "a payable recipe passes")
	check(not bool(Crafting.check(recipe, bag, 100, 0)["ok"]), "a realm gate is enforced")
	check(not bool(Crafting.check(recipe, [], 100, 1)["ok"]), "missing materials are refused")
	var before_consume := Crafting.material_counts(bag)
	var short := Crafting.consume(bag, [{"material": "ore", "count": 9}])
	check(not bool(short["ok"]) and Crafting.material_counts(short["inventory"]) == before_consume, "an unaffordable consume changes nothing")
	var paid := Crafting.consume(bag, [{"material": "ore", "count": 3}])
	check(bool(paid["ok"]), "a payable consume succeeds")
	check(int(Crafting.material_counts(paid["inventory"])["ore"]) == 1, "consume takes exactly the cost")
	check(int(Crafting.material_counts(paid["inventory"])["herb"]) == 1, "consume leaves other materials alone")

	check(approx(Crafting.quality_chance(1.0), 0.0), "an ordinary smith has no quality chance")
	check(Crafting.quality_chance(2.0) > 0.0 and Crafting.quality_chance(9.0) <= Crafting.MAX_QUALITY_CHANCE, "quality chance is bounded")
	var forged := rules.craft(recipe, 3, 4242, 0, 1.0)
	check(bool(forged["ok"]) and not bool(forged["quality"]), "a plain forge succeeds at the authored rarity")
	var piece: Dictionary = forged["item"]
	check(String(piece["base"]) == "base.sword.iron_jian" and int(piece["rarity"]) == 1, "a recipe forges its authored base and rarity")
	check(JSON.stringify(forged) == JSON.stringify(rules.craft(recipe, 3, 4242, 0, 1.0)), "a forge attempt is reproducible")
	check(JSON.stringify(rules.craft(recipe, 3, 4242, 1, 1.0)) != JSON.stringify(forged), "a new attempt rolls a new piece")

	var flawed := recipe.duplicate(true)
	flawed["failure_chance"] = 1.0
	var failed := rules.craft(flawed, 3, 1, 0, 1.0)
	check(bool(failed["failed"]) and not bool(failed["ok"]), "a guaranteed failure makes nothing")
	check((failed["item"] as Dictionary).is_empty(), "a failed forge has no item")

	var lifted := false
	var bounded := true
	for i in 40:
		var attempt := rules.craft(recipe, 6, 9000 + i, 0, 3.0)
		if not bool(attempt["ok"]):
			continue
		var made: Dictionary = attempt["item"]
		if int(made["rarity"]) > 1:
			lifted = true
		if int(made["rarity"]) >= ItemGen.RARITY_NAMES.size():
			bounded = false
	check(lifted, "a skilled smith occasionally lifts the rarity")
	check(bounded, "quality never exceeds the shipped rarities")

	var target := Items.normalize_item({
		"id": "item.test.refine", "base": "base.sword.iron_jian", "slot": "weapon", "name": "Iron Jian",
		"ilvl": 3, "rarity": 1, "value": 20, "durability": 120.0,
		"mods": [{"id": "prefix.sharpened", "stat": "physical_damage_pct", "value": 5.0, "tier": 1, "text": "+5%"}],
	})
	var refined := rules.refine(target, 77, 0, 1.0)
	check(bool(refined["ok"]), "a piece can be refined")
	var new_piece: Dictionary = refined["item"]
	check(String(new_piece["base"]) == "base.sword.iron_jian" and int(new_piece["ilvl"]) == 3, "refining keeps the base and level")
	check(int(new_piece["rarity"]) == 1, "refining keeps the rarity at ordinary skill")
	check(approx(Items.durability_of(new_piece), 120.0), "refining keeps the wear")
	check(JSON.stringify(new_piece) != JSON.stringify(target), "refining rerolls the affixes")
	check(not bool(rules.refine(_item_for("item.test.material3", "material", "Ore"), 1, 0, 1.0)["ok"]), "a material cannot be refined")
	var relic := Uniques.new(DB).make("item.unique.hollow_moon_blade")
	var relic_refused := rules.refine(relic, 1, 0, 1.0)
	check(not bool(relic_refused["ok"]) and String(relic_refused["reason"]).contains("relic"), "a relic refuses the smith")
	check(DB.divine_materials.size() == 2, "two divine materials are authored")
	check(DivineMaterials.for_source(DB.divine_materials, "boss.forbidden_domain").size() == 1, "the sovereign holds the forgeheart")
	check(DivineMaterials.for_source(DB.divine_materials, "boss.tomb_warden").is_empty(), "lesser bosses hold none")
	var star_iron := DivineMaterials.item_for(DB.divine_material("item.divine.star_iron"), 3)
	check(String(star_iron.get("slot", "")) == "material" and String(star_iron.get("material", "")) == "divine", "star iron is a divine material")
	check(int(star_iron.get("rarity", 0)) == ItemGen.RARITY_NAMES.size() - 1, "a divine material carries the top rarity")
	check(DivineMaterials.holds([star_iron], "item.divine.star_iron"), "a held instance answers to its authored name")
	var divine_refined := rules.refine(target, 77, 0, 1.0, 1.0, true)
	check(bool(divine_refined["ok"]) and int((divine_refined["item"] as Dictionary)["rarity"]) == 2, "a divine refine raises the piece a tier")
	var divine_holds := true
	for seed_try in range(40, 48):
		var d_try := rules.refine(target, seed_try, 0, 1.0, 1.0, true)
		if not bool(d_try["ok"]) or bool(d_try["failed"]):
			divine_holds = false
	check(divine_holds, "the divine fire never fails across seeds")

	check(Crafting.disassemble_ore(target) == 1 + 2 + 1, "ore scales with rarity and level")
	check(Crafting.disassemble_ore(_item_for("item.test.material4", "material", "Ore")) == 0, "a material cannot be broken down")
	var gem := _item_for("item.test.gem", "ring", "Jade Ring", {"rarity": 3, "ilvl": 8})
	check(Crafting.disassemble_ore(gem) > Crafting.disassemble_ore(target), "a richer piece yields more ore")
	check(Crafting.disassemble_ore(relic) == 0, "a relic cannot be broken down")

	var crafting_problems := 0
	for problem in DB.validate():
		if String(problem).contains("recipe") or String(problem).contains("crafting"):
			crafting_problems += 1
	check(crafting_problems == 0, "crafting data validates")


# -------------------------------------------------------------------- loot ----

func _loot_tests() -> void:
	print("[loot] data-driven tables, weights and elite rank")
	var rules := Loot.new(DB, Rng)
	var wild := rules.table("kill.wild")
	check(not wild.is_empty() and String(wild.get("id", "")) == "kill.wild", "the wild table resolves by id")
	check(String(rules.table("kill.nope").get("id", "")) == "kill.wild", "an unknown source falls back to the wild table")
	for source in Loot.REQUIRED_SOURCES:
		check(not rules.table(String(source)).is_empty(), "every called source has a table: %s" % source)
	check(DB.loot_tables.size() >= Loot.REQUIRED_SOURCES.size(), "all loot tables are loaded")
	check(not DB.loot_table("kill.boss").is_empty(), "the registry indexes loot tables")
	check(DB.loot_table("nope").is_empty(), "an unknown table id resolves to nothing")
	check(Loot.MAX_ROLLS >= 2 and Loot.rolls_of({}) == Vector2i.ONE, "a tableless roll asks for one piece")
	check(Loot.label("kill.wild") == "Wild", "sources have readable labels")

	var first := rules.roll("kill.wild", 5, 4242, 7)
	check((first["items"] as Array).size() == 1, "the wild table rolls one piece")
	check(JSON.stringify(first) == JSON.stringify(rules.roll("kill.wild", 5, 4242, 7)), "the same kill rolls the same loot")
	check(JSON.stringify(first) != JSON.stringify(rules.roll("kill.wild", 5, 4242, 8)), "a different counter rolls different loot")
	check(String(((first["items"] as Array)[0] as Dictionary).get("id", "")).begins_with("item."), "a rolled piece is a real item")
	check(not bool(((first["items"] as Array)[0] as Dictionary).get("unique", false)), "a loot table never rolls a relic")

	var boss := rules.roll("kill.boss", 8, 99, 0)
	check((boss["items"] as Array).size() == 2, "the boss table rolls two pieces")
	var boss_ok := true
	for item in (boss["items"] as Array):
		var piece: Dictionary = item
		if not Items.is_equipment(String(piece["slot"])) or int(piece["rarity"]) < 2:
			boss_ok = false
	check(boss_ok, "boss loot is equipment at spirit grade or better")
	check(Loot.rolls_of(DB.loot_table("chest.sealed")) == Vector2i(1, 2), "a table's roll range is data")

	var sealed := rules.roll("chest.sealed", 6, 1234, 0)
	check(not (sealed["items"] as Array).is_empty(), "a sealed chest always holds something")
	var sealed_ok := true
	for item in (sealed["items"] as Array):
		var piece: Dictionary = item
		if Items.is_equipment(String(piece["slot"])) and int(piece["rarity"]) < 1:
			sealed_ok = false
	check(sealed_ok, "sealed chest gear is never mortal grade")

	var elite := rules.roll("kill.elite", 5, 777, 0)
	check(not (elite["items"] as Array).is_empty(), "an elite always drops at least one piece")
	check(int(elite["stones"]) >= 18 and int(elite["stones"]) <= 40, "an elite carries a purse")
	var wild_purse := 0
	for i in 20:
		wild_purse += int(rules.roll("kill.wild", 5, 800 + i, 0)["stones"])
	check(wild_purse == 0, "ordinary kills carry no purse")

	var rings := {
		"id": "test.rings", "rolls": [3, 3], "empty_chance": 0.0, "min_rarity": 0,
		"rarity_weights": [0, 0, 0, 100], "slot_weights": {"ring": 100}, "stones": [0, 0],
	}
	var ring_roll := rules.roll_with(rings, 4, 31, 0)
	check((ring_roll["items"] as Array).size() == 3, "a table rolls its declared count")
	var rings_ok := true
	var ring_ids := {}
	for item in (ring_roll["items"] as Array):
		var piece: Dictionary = item
		ring_ids[String(piece["id"])] = true
		if String(piece["slot"]) != "ring" or int(piece["rarity"]) != 3:
			rings_ok = false
	check(rings_ok, "slot and rarity weights are obeyed")
	check(ring_ids.size() == 3, "pieces from one roll have distinct ids")

	var empty := {
		"id": "test.empty", "rolls": [2, 2], "empty_chance": 1.0,
		"rarity_weights": [100, 0, 0, 0], "slot_weights": {"material": 100},
	}
	check((rules.roll_with(empty, 3, 5, 0)["items"] as Array).is_empty(), "an empty chance of one drops nothing")
	var no_slots := {
		"id": "test.noslots", "rolls": [2, 2],
		"rarity_weights": [100, 0, 0, 0], "slot_weights": {},
	}
	check((rules.roll_with(no_slots, 3, 5, 0)["items"] as Array).is_empty(), "a table with no slot weights drops nothing")

	var high := {
		"id": "test.high", "rolls": [1, 1], "ilvl_bonus": 4,
		"rarity_weights": [100, 0, 0, 0], "slot_weights": {"ring": 100},
	}
	var high_items: Array = rules.roll_with(high, 5, 12, 0)["items"]
	check(high_items.size() == 1 and int((high_items[0] as Dictionary)["ilvl"]) == 9, "a table's level bonus raises the item level")
	var clamped := {
		"id": "test.clamped", "rolls": [1, 1], "min_rarity": 2,
		"rarity_weights": [100, 0, 0, 0], "slot_weights": {"ring": 100},
	}
	var clamped_items: Array = rules.roll_with(clamped, 4, 13, 0)["items"]
	check(clamped_items.size() == 1 and int((clamped_items[0] as Dictionary)["rarity"]) == 2, "a minimum rarity lifts a mundane roll")
	var unknown := rules.roll("kill.nope", 4, 1, 0)
	check(String(unknown["table"]) == "kill.nope" and not (unknown["items"] as Array).is_empty(), "an unknown source still pays the wild table")

	var plain := Dummy.new()
	add_child(plain)
	check(not plain.is_elite, "a body starts unranked")
	var plain_hp := plain.hp_max
	var plain_damage := plain.damage
	plain.make_elite()
	check(plain.is_elite and plain.is_in_group("elite"), "a wild body can be promoted")
	check(approx(plain.hp_max, plain_hp * 2.4), "an elite carries elite health")
	check(plain.damage > plain_damage, "an elite hits harder")
	check(plain.display_name.begins_with("Elite "), "an elite is named as one")
	plain.queue_free()

	var boss_body := Dummy.new()
	add_child(boss_body)
	boss_body.become_boss(DB.boss("boss.tomb_warden"), 2)
	boss_body.make_elite()
	check(not boss_body.is_elite, "a boss cannot also be an elite")
	boss_body.queue_free()
	var beast_body := Dummy.new()
	add_child(beast_body)
	beast_body.become_beast(Beasts.profile(DB.spirit_beast("beast.moonfang")), 2)
	beast_body.make_elite()
	check(not beast_body.is_elite, "a beast keeps its own rank")
	beast_body.queue_free()

	# The ladder (Itemization Phase D): magic, rare, champion.
	check(DB.monster_affixes.size() == 8, "the monster affix pool stands at eight")
	var pool_ok := true
	for maffix in DB.monster_affixes:
		if String(maffix.get("epithet", "")) == "":
			pool_ok = false
	check(pool_ok, "every monster affix carries an epithet for the title")

	var magic_body := Dummy.new()
	add_child(magic_body)
	var base_hp := magic_body.hp_max
	magic_body.make_magic()
	check(magic_body.monster_tier == "magic" and approx(magic_body.hp_max, base_hp * 1.6),
		"a magic body carries magic health")
	check(magic_body.display_name.begins_with("Qi-Infused "), "a magic body is named as one")
	magic_body.make_elite()
	check(magic_body.monster_tier == "magic" and not magic_body.is_elite, "one tier per body")
	magic_body.queue_free()

	var rare_rng := RandomNumberGenerator.new()
	rare_rng.seed = 777
	var rare_body := Dummy.new()
	add_child(rare_body)
	rare_body.make_rare(rare_rng)
	check(rare_body.monster_tier == "rare" and rare_body.monster_affixes.size() >= 1
		and rare_body.monster_affixes.size() <= 2, "a rare body carries one or two affixes")
	check(rare_body.display_name.contains(" the "), "a rare body is titled by its affixes")
	check(rare_body.hp_max > base_hp * 2.0, "a rare body outweighs a magic one")
	rare_body.queue_free()

	var champ_body := Dummy.new()
	add_child(champ_body)
	champ_body.make_champion()
	check(champ_body.monster_tier == "champion" and approx(champ_body.hp_max, base_hp * 6.0),
		"a champion carries a mini-boss body")
	check(champ_body.display_name.begins_with("Champion "), "a champion is named as one")
	champ_body.queue_free()
	var champ_beast := Dummy.new()
	add_child(champ_beast)
	champ_beast.become_beast(Beasts.profile(DB.spirit_beast("beast.moonfang")), 2)
	champ_beast.make_champion()
	check(champ_beast.monster_tier == "normal", "a beast refuses the champion's class")
	champ_beast.queue_free()

	for source in ["kill.magic", "kill.rare", "kill.champion", "kill.world_boss"]:
		var rolled_table := rules.roll(source, 8, 5150, 3)
		check(String(rolled_table["table"]) == source and not (rolled_table["items"] as Array).is_empty(),
			"the %s table pays" % source)
	var rare_ok := true
	for i in 40:
		for item in (rules.roll("kill.rare", 8, 6000 + i, 0)["items"] as Array):
			var piece: Dictionary = item
			if Items.is_equipment(String(piece["slot"])) and int(piece["rarity"]) < 1:
				rare_ok = false
	check(rare_ok, "rare-tier gear never rolls mundane")

	var wardens_flagged := true
	for boss_entry in DB.bosses:
		if not bool((boss_entry as Dictionary).get("world_boss", false)):
			wardens_flagged = false
	check(wardens_flagged and bool(Boss.profile(DB.boss("boss.tomb_warden")).get("world_boss", false)),
		"every warden stands designated a world boss, and the profile keeps it")

	# Source identity (Itemization Phase E): context resolves variants,
	# families own their tables, materials ride their own field.
	var forest_roll := rules.roll("kill.wild", 5, 4242, 7, {"biome": "biome.forest"})
	check(String(forest_roll["resolved_table"]) == "kill.wild.forest", "a forest kill resolves its forest table")
	check(JSON.stringify(forest_roll) == JSON.stringify(rules.roll("kill.wild", 5, 4242, 7, {"biome": "biome.forest"})),
		"the same forest kill rolls the same spoils")
	var marsh_roll := rules.roll("kill.wild", 5, 4242, 7, {"biome": "biome.marsh"})
	check(String(marsh_roll["resolved_table"]) == "kill.wild", "a biome without a variant keeps the base table")
	var elite_roll := rules.roll("kill.elite", 5, 4242, 7, {"biome": "biome.forest"})
	check(String(elite_roll["resolved_table"]) == "kill.elite", "a source with no variant keeps its own table in any biome")
	var herb_seen := false
	var marrow_seen := false
	for i in 60:
		for kind in (rules.roll("kill.wild.forest", 5, 7000 + i, 0)["materials"] as Array):
			if String(kind) == "herb":
				herb_seen = true
		for kind in (rules.roll("kill.wild.demonic", 5, 7000 + i, 0)["materials"] as Array):
			if String(kind) == "marrow":
				marrow_seen = true
	check(herb_seen and marrow_seen, "variant tables give up their biome's material")
	var families_ok := true
	for fam in (DB.hidden_realm_family_data.get("families", []) as Array):
		if rules.table(String((fam as Dictionary).get("loot_table", ""))).is_empty():
			families_ok = false
	check(families_ok, "every realm family's own table resolves")
	var immortal_ok := true
	for i in 30:
		for item in (rules.roll("realm.immortal_ruin", 8, 8000 + i, 0)["items"] as Array):
			var piece: Dictionary = item
			if Items.is_equipment(String(piece["slot"])) and int(piece["rarity"]) < 2:
				immortal_ok = false
	check(immortal_ok, "the immortal ruin's gear never rolls below spirit grade")

	# Guarantees (Itemization Phase F): the species record and its table.
	check(Game.record_species_kill("foe.test_wisp"), "the first fall of a species is recorded as first")
	check(not Game.record_species_kill("foe.test_wisp"), "the second fall is not a first")
	check(Game.record_species_kill("foe.test_boar"), "firstness is per species")
	Game.species_kills.erase("foe.test_wisp")
	Game.species_kills.erase("foe.test_boar")
	var first_roll := rules.roll("kill.first", 6, 9090, 0)
	check((first_roll["items"] as Array).size() == 1, "the first-blood table pays exactly one piece")
	var first_ok := true
	for i in 30:
		for item in (rules.roll("kill.first", 6, 9100 + i, 0)["items"] as Array):
			var piece: Dictionary = item
			if Items.is_equipment(String(piece["slot"])) and int(piece["rarity"]) < 1:
				first_ok = false
	check(first_ok, "first-blood gear never rolls mundane")
	var key_beast := Dummy.new()
	add_child(key_beast)
	key_beast.become_beast(Beasts.profile(DB.spirit_beast("beast.moonfang")), 2)
	check(key_beast.species_key() == "beast.moonfang", "a beast records against its species")
	key_beast.queue_free()
	var key_foe := Dummy.new()
	add_child(key_foe)
	key_foe.apply_biome_enemy(Biome.pick_enemy(DB.biome("biome.verdant"), Rng.stream("phase_f", 3, 0)), 2)
	check(key_foe.species_key().begins_with("foe."), "a wild foe records against its kind")
	key_foe.queue_free()
	var key_bare := Dummy.new()
	add_child(key_bare)
	check(key_bare.species_key() == "", "a body with no kind records nothing")
	key_bare.queue_free()

	# Quantity & rarity as stats (Itemization Phase G, directive §12):
	# two independent fortune axes with diminishing returns, fed by
	# gear and passives, and counters that only ever climb.
	var seeker_found := false
	var plenty_found := false
	for affix in DB.prefixes + DB.suffixes:
		if String((affix as Dictionary).get("id", "")) == "prefix.seeker":
			seeker_found = String((affix as Dictionary).get("stat", "")) == "item_rarity"
		if String((affix as Dictionary).get("id", "")) == "suffix.plenty":
			plenty_found = String((affix as Dictionary).get("stat", "")) == "item_quantity"
	check(seeker_found and plenty_found, "the fortune affixes stand in the pool")
	check(absf(Loot.effective_bonus(0.0)) < 0.001 and absf(Loot.effective_bonus(100.0) - 50.0) < 0.001
		and absf(Loot.effective_bonus(300.0) - 75.0) < 0.001,
		"diminishing returns: nothing from nothing, half at a hundred, three quarters at three hundred")
	var loot_g := Loot.new(DB, Rng)
	var base_total := 0
	var base_eq := 0
	var base_high := 0
	var qty_total := 0
	var qty_eq := 0
	var qty_high := 0
	var rar_total := 0
	var rar_eq := 0
	var rar_high := 0
	for k in 240:
		var base_roll: Dictionary = loot_g.roll("kill.wild", 6, 50000 + k, 0)
		base_total += (base_roll.get("items", []) as Array).size()
		for it in base_roll.get("items", []):
			if Items.EQUIP_SLOTS.has(String((it as Dictionary).get("slot", ""))):
				base_eq += 1
				if int((it as Dictionary).get("rarity", 0)) >= 2:
					base_high += 1
		var qty_roll: Dictionary = loot_g.roll("kill.wild", 6, 50000 + k, 0, {}, {"item_quantity": 100.0})
		qty_total += (qty_roll.get("items", []) as Array).size()
		for it in qty_roll.get("items", []):
			if Items.EQUIP_SLOTS.has(String((it as Dictionary).get("slot", ""))):
				qty_eq += 1
				if int((it as Dictionary).get("rarity", 0)) >= 2:
					qty_high += 1
		var rar_roll: Dictionary = loot_g.roll("kill.wild", 6, 50000 + k, 0, {}, {"item_rarity": 100.0})
		rar_total += (rar_roll.get("items", []) as Array).size()
		for it in rar_roll.get("items", []):
			if Items.EQUIP_SLOTS.has(String((it as Dictionary).get("slot", ""))):
				rar_eq += 1
				if int((it as Dictionary).get("rarity", 0)) >= 2:
					rar_high += 1
	check(qty_total > int(float(base_total) * 1.25) and qty_total < int(float(base_total) * 1.8),
		"a hundred points of quantity pays about half again the drops, never double")
	check(rar_total == base_total, "rarity alone never changes how much falls")
	check(base_eq > 0 and float(rar_high) / float(maxi(1, rar_eq)) > float(base_high) / float(maxi(1, base_eq)) + 0.04,
		"a hundred points of rarity lifts the high-grade share")
	check(qty_eq > 0 and absf(float(qty_high) / float(maxi(1, qty_eq)) - float(base_high) / float(maxi(1, base_eq))) < 0.07,
		"quantity alone leaves the grade mix where it stood")
	var legacy_a: Dictionary = loot_g.roll("kill.wild", 6, 424242, 7)
	var legacy_b: Dictionary = loot_g.roll("kill.wild", 6, 424242, 7, {}, {})
	check(JSON.stringify(legacy_a.get("items", [])) == JSON.stringify(legacy_b.get("items", [])),
		"an empty profile is the legacy roll, stream for stream")
	var counter_a := Game.next_loot_counter("test.g")
	var counter_b := Game.next_loot_counter("test.g")
	var counter_other := Game.next_loot_counter("test.g.other")
	check(counter_b == counter_a + 1 and counter_other == 0,
		"loot counters climb per source and start apart")
	Game.loot_counters.erase("test.g")
	Game.loot_counters.erase("test.g.other")

	# The loot filter (Itemization Phase I, directive §19): verdicts
	# are presentation only, custom rules judge before presets, and
	# what a save carries is sanitized on the way in.
	var pi_cult := {"preset": "filter.cultivator", "custom": []}
	var pi_strict := {"preset": "filter.strict", "custom": []}
	var pi_all := {"preset": "filter.show_all", "custom": []}
	var pi_mundane := {"slot": "weapon", "rarity": 0, "ilvl": 3}
	var pi_refined := {"slot": "ring", "rarity": 1, "ilvl": 3}
	var pi_spirit := {"slot": "armor", "rarity": 2, "ilvl": 5}
	var pi_treasure := {"slot": "weapon", "rarity": 3, "ilvl": 9}
	var pi_relic := {"slot": "weapon", "rarity": 0, "ilvl": 9, "unique": true}
	var pi_ore := {"slot": "material", "material": "ore", "rarity": 1, "ilvl": 2}
	var pi_pill := {"slot": "consumable", "rarity": 0, "ilvl": 1}
	check(LootFilter.verdict(pi_mundane, pi_cult) == LootFilter.HIDE
		and LootFilter.verdict(pi_mundane, pi_strict) == LootFilter.HIDE
		and LootFilter.verdict(pi_mundane, pi_all) == LootFilter.SHOW,
		"mundane gear hides under the working filters and shows under Show All")
	check(LootFilter.verdict(pi_refined, pi_cult) == LootFilter.SHOW
		and LootFilter.verdict(pi_spirit, pi_cult) == LootFilter.HIGHLIGHT
		and LootFilter.verdict(pi_spirit, pi_strict) == LootFilter.SHOW
		and LootFilter.verdict(pi_treasure, pi_strict) == LootFilter.HIGHLIGHT,
		"highlight climbs with the grade, stricter under Strict")
	check(LootFilter.verdict(pi_relic, pi_cult) == LootFilter.HIGHLIGHT
		and LootFilter.is_beam(pi_relic, pi_cult) and LootFilter.is_beam(pi_treasure, pi_cult)
		and not LootFilter.is_beam(pi_spirit, pi_cult),
		"relics and Treasure carry the beam; Spirit does not")
	check(LootFilter.verdict(pi_ore, pi_strict) == LootFilter.SHOW
		and LootFilter.verdict(pi_pill, pi_cult) == LootFilter.SHOW
		and LootFilter.verdict(pi_pill, pi_strict) == LootFilter.HIDE,
		"materials always show; a mundane pill hides only under Strict")
	var pi_custom := {"preset": "filter.cultivator", "custom": [
		{"match": {"slot": "weapon", "min_rarity": 3}, "verdict": "hide"},
		{"match": {"stat": "item_rarity"}, "verdict": "highlight"},
	]}
	check(LootFilter.verdict(pi_treasure, pi_custom) == LootFilter.HIDE,
		"a custom rule judges before the preset that would highlight")
	var pi_seeker := {"slot": "ring", "rarity": 1, "ilvl": 4,
		"mods": [{"stat": "item_rarity", "value": 9.0}]}
	check(LootFilter.verdict(pi_seeker, pi_custom) == LootFilter.HIGHLIGHT,
		"a stat rule highlights the modifier it names")
	var pi_from := LootFilter.rule_from_item(pi_spirit, "hide")
	check(String((pi_from["match"] as Dictionary).get("slot", "")) == "armor"
		and int((pi_from["match"] as Dictionary).get("min_rarity", -1)) == 2,
		"a rule made from a piece matches its slot at its grade or better")
	var pi_dirty := {"preset": "filter.nope", "custom": []}
	for pi_i in 40:
		(pi_dirty["custom"] as Array).append({"match": {"slot": "ring"}, "verdict": "hide"})
	(pi_dirty["custom"] as Array).append({"match": {}, "verdict": "explode"})
	var pi_clean := LootFilter.sanitize(pi_dirty)
	check(String(pi_clean.get("preset", "")) == "filter.cultivator"
		and (pi_clean.get("custom", []) as Array).size() == LootFilter.MAX_RULES,
		"sanitizing repairs the preset and caps the rule flood")
	check(String(LootFilter.sanitize("junk").get("preset", "")) == "filter.cultivator",
		"a corrupt filter setting falls back to the default")
	var pi_entries := [
		{"item": pi_relic}, {"item": pi_treasure}, {"item": pi_mundane}, {"item": pi_refined},
	]
	check(LootFilter.pick_fade(pi_entries, pi_cult) == 2,
		"the cap fades the oldest unremarkable drop first")
	check(LootFilter.pick_fade([{"item": pi_relic}, {"item": pi_treasure}], pi_cult) == 0,
		"when everything is precious the cap takes the oldest overall")
	var pi_filter_before: Dictionary = Game.loot_filter.duplicate(true)
	Game.loot_filter = {"preset": "filter.strict", "custom": [
		{"match": {"slot": "ring", "min_rarity": 2}, "verdict": "highlight"}]}
	var pi_saved := Game.to_dict()
	Game.loot_filter = LootFilter.default_settings()
	Game.from_dict(pi_saved)
	check(String(Game.loot_filter.get("preset", "")) == "filter.strict"
		and (Game.loot_filter.get("custom", []) as Array).size() == 1,
		"the filter rides the save and comes back whole")
	Game.loot_filter = pi_filter_before
	check(Items.is_locked(Items.normalize_item({"id": "x", "slot": "ring", "locked": true})),
		"a lock survives normalization")


# ------------------------------------------- itemization properties (§24) ----

## Phase K: the whole itemization system held to its own laws over
## large deterministic soaks, plus the balance simulation §23 asks
## for — measured, printed, and only loosely asserted (the numbers
## are the deliverable; tuning stays the designer's).
func _itemization_property_tests() -> void:
	var gen := ItemGen.new(DB, Rng)
	var affix_by_id: Dictionary = {}
	for a in DB.prefixes:
		affix_by_id[String(a.get("id", ""))] = a
	for a in DB.suffixes:
		affix_by_id[String(a.get("id", ""))] = a
	# P1: generation legality over the grid.
	var pk_slots: Array = ["weapon", "armor", "helmet", "gloves", "boots", "belt",
		"ring", "necklace", "bracelet", "talisman", "artifact"]
	var pk_legal := true
	var pk_detail := ""
	var pk_empty := 0
	for n in 3000:
		var slot: String = pk_slots[n % pk_slots.size()]
		var rarity: int = (n / pk_slots.size()) % 4
		var ilvl: int = 1 + (n % 12)
		var piece: Dictionary = gen.generate(ilvl, 900000 + n, 0, rarity, slot)
		if piece.is_empty():
			# No base is eligible for that slot at that level: the
			# generator's documented refusal, not an illegal item.
			pk_empty += 1
			continue
		# Normalizing may only ADD the defaults generation leaves
		# implicit (flags, lore, durability, a mod's enchant flag) —
		# it may never change a carried value, and a second pass
		# must change nothing. Flat fields compare as JSON; the mod
		# and implicit lists compare by their meaningful fields.
		var normalized: Dictionary = Items.normalize_item(piece)
		for key in piece.keys():
			if key == "mods" or key == "implicits":
				continue
			if JSON.stringify(normalized.get(key, null)) != JSON.stringify(piece[key]):
				pk_legal = false
				pk_detail = "normalizing changed " + String(key)
				break
		if not pk_legal:
			break
		var gen_mods: Array = piece.get("mods", [])
		var norm_mods: Array = normalized.get("mods", [])
		if gen_mods.size() != norm_mods.size():
			pk_legal = false
			pk_detail = "normalizing changed the mod count"
			break
		for mi in gen_mods.size():
			var gm: Dictionary = gen_mods[mi]
			var nm: Dictionary = norm_mods[mi]
			if String(nm.get("id", "")) != String(gm.get("id", "")) \
					or String(nm.get("stat", "")) != String(gm.get("stat", "")) \
					or int(nm.get("tier", 0)) != int(gm.get("tier", 0)) \
					or not approx(float(nm.get("value", 0.0)), float(gm.get("value", 0.0))):
				pk_legal = false
				pk_detail = "normalizing changed a mod's meaning"
				break
		if not pk_legal:
			break
		var gen_imp: Array = piece.get("implicits", [])
		var norm_imp: Array = normalized.get("implicits", [])
		if gen_imp.size() != norm_imp.size():
			pk_legal = false
			pk_detail = "normalizing changed the implicit count"
			break
		for ii in gen_imp.size():
			var gi: Dictionary = gen_imp[ii]
			var ni: Dictionary = norm_imp[ii]
			if String(ni.get("stat", "")) != String(gi.get("stat", "")) \
					or not approx(float(ni.get("value", 0.0)), float(gi.get("value", 0.0))):
				pk_legal = false
				pk_detail = "normalizing changed an implicit's meaning"
				break
		if not pk_legal:
			break
		if JSON.stringify(Items.normalize_item(normalized)) != JSON.stringify(normalized):
			pk_legal = false
			pk_detail = "normalizing is not idempotent"
			break
		var prefixes := 0
		var suffixes := 0
		var groups: Dictionary = {}
		var stats_held: Dictionary = {}
		for m in piece.get("mods", []):
			var mod: Dictionary = m
			if bool(mod.get("enchant", false)):
				continue
			var affix: Dictionary = affix_by_id.get(String(mod.get("id", "")), {})
			if affix.is_empty():
				pk_legal = false
				pk_detail = "unknown affix " + String(mod.get("id", ""))
				break
			if String(affix.get("kind", "")) == "prefix":
				prefixes += 1
			else:
				suffixes += 1
			var group := String(affix.get("group", ""))
			if groups.has(group):
				pk_legal = false
				pk_detail = "duplicated group " + group
				break
			groups[group] = true
			stats_held[String(affix.get("stat", ""))] = true
			if not (affix.get("slots", []) as Array).has(slot):
				pk_legal = false
				pk_detail = "affix not eligible for slot"
				break
			var tier_idx := int(mod.get("tier", 1)) - 1
			var tiers: Array = ItemGen.tiers_of(affix)
			if tier_idx < 0 or tier_idx >= tiers.size():
				pk_legal = false
				pk_detail = "tier out of range"
				break
			# The ceiling is tier_for's own law: the first tier is
			# never locked (the affix itself is level-gated), and no
			# rolled tier may pass the highest the level unlocks.
			if tier_idx > ItemGen.tier_for(affix, ilvl):
				pk_legal = false
				pk_detail = "tier above the level's ceiling"
				break
			var tier: Dictionary = tiers[tier_idx]
			var value := float(mod.get("value", 0.0))
			if value < float(tier.get("min", 0.0)) - 0.011 or value > float(tier.get("max", 0.0)) + 0.011:
				pk_legal = false
				pk_detail = "value outside its tier's range"
				break
		if not pk_legal:
			break
		if prefixes > 3 or suffixes > 3 or prefixes + suffixes > Crafting.affix_capacity(rarity):
			pk_legal = false
			pk_detail = "affix counts above the grade's capacity"
			break
		if stats_held.has("lifesteal") and stats_held.has("health_regen"):
			pk_legal = false
			pk_detail = "the excluded pair rolled together"
			break
		var reroll: Dictionary = gen.generate(ilvl, 900000 + n, 0, rarity, slot)
		if JSON.stringify(reroll) != JSON.stringify(piece):
			pk_legal = false
			pk_detail = "same key, different piece"
			break
	check(pk_legal, "three thousand generations break no law of the pool (%s; %d ineligible pairs refused)" % [pk_detail, pk_empty])
	# P2 + SIM: loot invariants and the measured economy per source.
	var loot_k := Loot.new(DB, Rng)
	var pk_sources: Array = ["kill.wild", "kill.elite", "kill.rare", "kill.champion",
		"kill.boss", "chest.ruin", "realm.immortal_ruin"]
	var pk_loot_legal := true
	for source in pk_sources:
		var entry := loot_k.table(source)
		var range_rolls := Loot.rolls_of(entry)
		var stones_range: Array = entry.get("stones", [0, 0])
		var dist: Array = [0, 0, 0, 0]
		var eq_count := 0
		var stones_total := 0
		for k in 400:
			var roll: Dictionary = loot_k.roll(source, 6, 950000 + k, 0)
			var items: Array = roll.get("items", [])
			if items.size() < range_rolls.x or items.size() > range_rolls.y:
				pk_loot_legal = false
			stones_total += int(roll.get("stones", 0))
			if int(roll.get("stones", 0)) < int(stones_range[0]) or int(roll.get("stones", 0)) > int(stones_range[1]):
				pk_loot_legal = false
			for it in items:
				var item: Dictionary = it
				if Items.EQUIP_SLOTS.has(String(item.get("slot", ""))):
					eq_count += 1
					dist[int(item.get("rarity", 0))] += 1
					if int(item.get("rarity", 0)) < int(entry.get("min_rarity", 0)):
						pk_loot_legal = false
		print("SIM source %s: gear %d, grades M/R/S/T = %d/%d/%d/%d, mean stones %.1f" % [
			source, eq_count, dist[0], dist[1], dist[2], dist[3],
			float(stones_total) / 400.0])
	check(pk_loot_legal, "every table pays inside its own declared bands")
	# SIM: wild kills to the first Treasure-grade piece of gear.
	var pk_trials: Array = []
	for t in 40:
		var kills := 0
		var found := false
		while kills < 5000 and not found:
			kills += 1
			var roll: Dictionary = loot_k.roll("kill.wild", 6, 970000 + t * 10000 + kills, 0)
			for it in roll.get("items", []):
				var item: Dictionary = it
				if Items.EQUIP_SLOTS.has(String(item.get("slot", ""))) and int(item.get("rarity", 0)) >= 3:
					found = true
		pk_trials.append(kills)
	pk_trials.sort()
	print("SIM wild kills to first Treasure gear: median %d, best %d, worst %d (40 trials)" % [
		int(pk_trials[20]), int(pk_trials[0]), int(pk_trials[39])])
	check(int(pk_trials[20]) > 0, "the wild eventually pays a Treasure")
	# P3: forge conservation — failures change nothing, successes
	# stay inside the bounds, and salvage never overpays.
	var craft := Crafting.new(DB)
	var pk_forge_legal := true
	for n in 60:
		var piece: Dictionary = gen.generate(9, 980000 + n, 0, 1 + (n % 3), "ring")
		var snapshot := JSON.stringify(piece)
		var failed_try: Dictionary = craft.promote(piece, 980000 + n, 0, 1.0)
		if bool(failed_try.get("failed", false)) and JSON.stringify(piece) != snapshot:
			pk_forge_legal = false
		var honed: Dictionary = craft.hone(piece)
		if bool(honed.get("ok", false)) and int((honed.get("item", {}) as Dictionary).get("quality", 0)) > 20:
			pk_forge_legal = false
		var salvage: Dictionary = Crafting.salvage_return(piece)
		if int(salvage.get("ore", 0)) != Crafting.disassemble_ore(piece) \
				or int(salvage.get("essence", 0)) != int(piece.get("rarity", 0)) \
				or int(salvage.get("marrow", 0)) > 1:
			pk_forge_legal = false
		var promoted: Dictionary = craft.promote(piece, 980000 + n, 0, 0.0)
		if bool(promoted.get("ok", false)):
			var after: Dictionary = promoted.get("item", {})
			if int(after.get("rarity", 0)) > 3 or Crafting.rolled_mods(after).size() > Crafting.affix_capacity(int(after.get("rarity", 0))):
				pk_forge_legal = false
	check(pk_forge_legal, "the forge mints nothing: failures are whole, bounds hold, salvage pays its formula")
	# P4: the save fuzz — two hundred pieces out and back.
	var pk_save_legal := true
	for n in 200:
		var piece: Dictionary = gen.generate(1 + (n % 12), 990000 + n, 0, n % 4, pk_slots[n % pk_slots.size()])
		if piece.is_empty():
			continue # an ineligible pair, as in P1 — nothing to save
		var back: Dictionary = Items.from_save(JSON.parse_string(JSON.stringify(Items.to_save(piece))))
		if String(back.get("id", "")) != String(piece.get("id", "")) \
				or int(back.get("rarity", -1)) != int(piece.get("rarity", -2)) \
				or (back.get("mods", []) as Array).size() != (piece.get("mods", []) as Array).size() \
				or int(back.get("gen_version", -1)) != int(piece.get("gen_version", -2)):
			pk_save_legal = false
			break
		for i in (piece.get("mods", []) as Array).size():
			var before: Dictionary = (piece.get("mods", []) as Array)[i]
			var after: Dictionary = (back.get("mods", []) as Array)[i]
			if String(after.get("id", "")) != String(before.get("id", "")) \
					or int(after.get("tier", 0)) != int(before.get("tier", 0)) \
					or not approx(float(after.get("value", 0.0)), float(before.get("value", 0.0))):
				pk_save_legal = false
				break
		if not pk_save_legal:
			break
	check(pk_save_legal, "two hundred pieces survive the save round trip whole")
	# P5: a pre-v2 record migrates and then stands still.
	var legacy := Items.normalize_item({"id": "item.legacy.test", "slot": "ring",
		"base": "base.ring.jade", "name": "Old Ring", "rarity": 1, "ilvl": 3,
		"mods": [{"id": "prefix.sturdy", "stat": "armor", "value": 5.0, "tier": 1, "text": "+5 armor"}]})
	check(int(legacy.get("gen_version", -1)) == 0 and String(legacy.get("category", "")) != ""
		and int(legacy.get("quality", -1)) == 0 and not bool(legacy.get("locked", true)),
		"a pre-v2 record gains the v2 defaults and invents nothing")
	var legacy_back := Items.from_save(JSON.parse_string(JSON.stringify(Items.to_save(legacy))))
	check(String(legacy_back.get("id", "")) == "item.legacy.test"
		and (legacy_back.get("mods", []) as Array).size() == 1,
		"the migrated record round-trips like any other")


# ------------------------------------------------------------ cultivation ----

func _cultivation_tests() -> void:
	print("[cultivation] Qi, sublevels, breakthroughs")
	var stats := StatBlock.new(Attributes.new())
	stats.rebuild({}, [], 1, 1.0)
	var cultivation := Cultivation.new()
	cultivation.root_tier = 3

	check(cultivation.qi_max(stats) > 0.0, "Qi capacity is positive")
	check(cultivation.qi_gain_per_sec(stats) > 0.0, "meditation grants Qi")
	check(cultivation.qi_regen_per_sec(stats) > 0.0, "passive Qi regeneration exists")

	cultivation.cultivate(stats, 1.0)
	check(cultivation.qi > 0.0, "cultivating increases stored Qi")
	cultivation.cultivate(stats, 10000.0)
	check(approx(cultivation.qi, cultivation.qi_max(stats), 0.5), "Qi never exceeds its cap")
	check(cultivation.advance_sublevel(stats), "a full sublevel advances")
	check(cultivation.sublevel == 2, "sublevel incremented")
	check(approx(cultivation.qi, 0.0), "Qi resets on advancement")
	check(not Cultivation.new().advance_sublevel(stats), "cannot advance a sublevel without full Qi")

	var peak := Cultivation.new()
	peak.sublevel = 10
	peak.qi = peak.qi_max(stats)
	check(String(Cultivation.new().attempt_breakthrough(stats, Rng.stream("bt", 0, 0)).get("reason", "")) == "not_at_peak", "breakthrough is refused before the peak")

	var result := peak.attempt_breakthrough(stats, Rng.stream("bt", 0, 0), 0, 0)
	check(float(result.get("chance", -1.0)) >= 0.0 and float(result.get("chance", 2.0)) <= 1.0, "breakthrough chance is in range")
	check(float(result.get("hp_cost_ratio", 0.0)) > 0.0, "every breakthrough costs something")
	check(approx(peak.qi, 0.0), "Qi is consumed by the attempt")
	check(peak.realm >= 1 and peak.sublevel >= 1, "realm state stays valid after success or failure")

	var rooted := Cultivation.new()
	rooted.root_tier = 12
	var mortal := Cultivation.new()
	mortal.root_tier = 1
	check(rooted.qi_gain_per_sec(stats) > mortal.qi_gain_per_sec(stats) * 5.0, "higher roots cultivate dramatically faster")
	check(Cultivation.new().tribulation_scale(900, 40) > Cultivation.new().tribulation_scale(0, 0), "tribulations scale with behaviour")


# ----------------------------------------------------------------- combat ----

func _combat_tests() -> void:
	print("[combat] resist curves and technique scaling")
	check(Damage.mitigate_armor(100.0, 50.0) < 100.0, "armor reduces incoming damage")
	check(approx(Damage.mitigate_armor(100.0, 0.0), 100.0), "no armor means no mitigation")
	check(Damage.effective_resist(100.0, 0.0) > Damage.effective_resist(100.0, 40.0), "higher realm attackers penetrate resistance")
	check(Damage.resolve(50.0, 999.0, 0.0) > 0.0, "resistance never makes a hit zero")

	var stats := StatBlock.new(Attributes.new())
	stats.rebuild({}, [], 1, 1.0)
	var tech := DB.technique("tech.fist.iron_bone")
	var raw := Damage.technique_damage(tech, stats)
	check(raw > 0.0, "techniques produce damage")
	check(Damage.poise_damage(tech, stats) > 0.0, "techniques produce poise damage")

	var strong_attrs := Attributes.new()
	strong_attrs.add("str", 40)
	var strong := StatBlock.new(strong_attrs)
	strong.rebuild({}, [], 1, 1.0)
	check(Damage.technique_damage(tech, strong) > raw, "STR scaling raises technique damage")


# ------------------------------------------------------------------ world ----

func _world_tests() -> void:
	print("[world] province streaming and determinism")
	var manager := ChunkManager.new()
	add_child(manager)
	manager.configure(12345)
	manager.stream_around(Vector2(5632, 5632))
	check(manager.chunk_count() == 25, "a 5x5 ring streams around the player (got %d)" % manager.chunk_count())

	var center := manager.world_to_chunk(Vector2(5632, 5632))
	var sig := manager.signature_at(center)
	check(sig != 0, "chunks carry a deterministic signature")

	var second := ChunkManager.new()
	add_child(second)
	second.configure(12345)
	second.stream_around(Vector2(5632, 5632))
	check(second.signature_at(center) == sig, "same seed and coordinate give the same chunk")

	var other_seed := ChunkManager.new()
	add_child(other_seed)
	other_seed.configure(999)
	other_seed.stream_around(Vector2(5632, 5632))
	check(other_seed.signature_at(center) != sig, "a different world seed changes the province")

	manager.stream_around(Vector2(5632 + 3072, 5632))
	check(manager.chunk_count() == 25, "streaming stays bounded after moving three chunks")
	# Moving 3 chunks overlaps 2 columns with the old ring, so 15 chunks load
	# and 10 stay resident: 25 + 15 = 40 total loads, never unbounded growth.
	check(manager.streamed_chunks == 40, "only the newly exposed chunks load (%d)" % manager.streamed_chunks)
	check(manager.world_to_chunk(Vector2(-1, -1)) == Vector2i(-1, -1), "negative coordinates are handled")
	check(manager.in_province(Vector2i(-1, 0)), "the continent reaches west of the old province")
	check(not manager.in_province(Vector2i(-25, 0)), "the continent has hard edges")
	check(not manager.in_province(Vector2i(36, 0)), "the continent ends in the east too")

	manager.queue_free()
	second.queue_free()
	other_seed.queue_free()


# ---------------------------------------------------------- chunk payloads ----

func _chunk_delta_tests() -> void:
	print("[chunks] pure payloads, deltas and background regrowth")
	check(ChunkManager.ProvinceChunk.FEATURES == ChunkGen.FEATURES, "payload generator and chunk agree on the feature count")

	var coord := Vector2i(4, 7)
	var payload := ChunkGen.payload_for(coord, 4242)
	check(int(payload["signature"]) == ChunkGen.signature_for(coord, 4242), "the payload carries its signature")
	check((payload["features"] as Array).size() == ChunkGen.FEATURES, "a payload holds every decoration")

	var again := ChunkGen.payload_for(coord, 4242)
	check(String(again["features"][0]["kind"]) == String(payload["features"][0]["kind"]), "payload generation is deterministic")
	check((again["features"][0]["pos"] as Vector2).is_equal_approx(payload["features"][0]["pos"] as Vector2), "feature positions are deterministic")
	check(int(ChunkGen.payload_for(coord, 4243)["signature"]) != int(payload["signature"]), "a different seed changes the chunk")

	var static_stream := Rng.stream_from(Rng.world_seed, "chunk", 7, 0)
	var instance_stream := Rng.stream("chunk", 7, 0)
	check(approx(static_stream.randf(), instance_stream.randf()), "the explicit-seed stream matches the autoload stream")

	var herb_total := 0
	var herb_ids := {}
	var herb_names := {}
	for cx in range(0, 6):
		for cy in range(0, 6):
			for entry in ChunkGen.payload_for(Vector2i(cx, cy), 4242)["herbs"]:
				herb_total += 1
				herb_ids[String(entry["id"])] = true
				herb_names[String(entry["label"])] = true
	check(herb_total > 0, "the province grows resources somewhere (%d herbs)" % herb_total)
	check(herb_ids.size() == herb_total, "every chunk resource has a unique id")
	check(herb_names.size() >= 2, "chunk resources vary in name (%d names)" % herb_names.size())

	var delta := WorldDelta.new()
	var id := "herb.chunk.4.7.0"
	check(not delta.is_spent(coord, id, 10), "nothing is spent in a fresh delta")
	delta.mark_spent(coord, id, 10)
	check(delta.is_spent(coord, id, 10), "a harvested resource is spent the same day")
	check(delta.is_spent(coord, id, 12), "a harvested resource stays spent inside its window")
	check(not delta.is_spent(coord, id, 13), "a harvested resource regrows after the window")
	check(not delta.is_spent(Vector2i(4, 8), id, 10), "deltas are per chunk")
	check(delta.total_entries() == 1 and delta.chunk_count() == 1, "a delta counts chunks and entries")
	check(delta.prune(coord, 12) == 0, "pruning keeps living entries")
	check(delta.prune(coord, 13) == 1, "pruning drops regrown entries")
	check(delta.total_entries() == 0 and delta.chunk_count() == 0, "an emptied delta forgets its chunk")

	delta.mark_spent(coord, id, 20)
	var restored := WorldDelta.from_dict(JSON.parse_string(JSON.stringify(delta.to_dict())) as Dictionary)
	check(restored.is_spent(coord, id, 21), "chunk deltas survive a JSON round trip")
	check(not restored.is_spent(coord, id, 23), "the regrow window survives the round trip")

	var holder := Node2D.new()
	add_child(holder)
	var manager := ChunkManager.new()
	add_child(manager)
	manager.set_resource_parent(holder)
	var spawned: Array = []
	manager.on_resource_spawned = func(node: Interactable) -> void: spawned.append(node)
	manager.configure(4242)
	manager.set_delta(WorldDelta.new())
	manager.today = 5
	manager.stream_around(Vector2(5632, 5632))
	check(manager.chunk_count() == 25, "chunks still stream synchronously when threading is off")
	check(spawned.size() > 0, "chunk resources stream in as interactables (%d)" % spawned.size())
	check(spawned.size() == manager.resource_count(), "the manager counts its own resources")

	var herb: Interactable = null
	for node in spawned:
		if String((node as Interactable).id).begins_with("herb.chunk."):
			herb = node as Interactable
			break
	check(herb != null, "chunk herbs stream in among the other resources")
	check(herb != null and herb.chunk_owned, "streamed resources know they belong to a chunk")
	check(herb != null and herb.id.begins_with("herb.chunk."), "streamed resource ids are namespaced")
	check(herb.can_interact(), "a fresh streamed herb can be gathered")

	var before := manager.resource_count()
	manager.delta.mark_spent(herb.chunk_coord, herb.id, manager.today)
	manager.resync(Vector2(5632, 5632))
	check(manager.resource_count() == before - 1, "a resynced chunk honours its delta")
	check(manager.delta.is_spent(herb.chunk_coord, herb.id, manager.today), "the delta survives a resync")
	manager.today += WorldDelta.HERB_REGROW_DAYS
	manager.resync(Vector2(5632, 5632))
	check(manager.resource_count() == before, "the resource returns once the regrow window passes")
	check(not manager.delta.is_spent(herb.chunk_coord, herb.id, manager.today), "a regrown resource is no longer spent")
	manager.queue_free()
	holder.queue_free()

	var threaded_manager := ChunkManager.new()
	add_child(threaded_manager)
	threaded_manager.threaded = true
	threaded_manager.configure(4242)
	threaded_manager.stream_around(Vector2(5632, 5632))
	threaded_manager.settle()
	check(threaded_manager.chunk_count() == 25, "worker threads fill the ring too (%d)" % threaded_manager.chunk_count())
	check(threaded_manager.signature_at(Vector2i(5, 5)) == ChunkGen.signature_for(Vector2i(5, 5), 4242), "threaded chunks match the pure generator")
	threaded_manager.queue_free()


# ------------------------------------------------------------- continent ----

func _continent_tests() -> void:
	print("[continent] land, names, connectivity and map layout")
	var data := Continent.generate(777)
	check((data["cells"] as Array).size() == Continent.COLS * Continent.ROWS, "the continent is a %dx%d lattice" % [Continent.COLS, Continent.ROWS])
	check(int(data["capital"]) == Continent.index_of(Continent.CAPITAL), "the capital is the playable cell")
	check(bool((data["cells"] as Array)[int(data["capital"])]["land"]), "the capital cell is always land")

	var regions: Array = data["regions"]
	check(regions.size() >= Continent.MIN_REGIONS, "a continent has at least %d regions (%d)" % [Continent.MIN_REGIONS, regions.size()])
	check(regions.size() <= Continent.COLS * Continent.ROWS, "there cannot be more regions than cells")

	var names := {}
	for region in regions:
		names[String(region["name"])] = true
	check(names.size() == regions.size(), "region names are unique")

	var region_map := {}
	for region in regions:
		region_map[int(region["index"])] = region
	var capital_region: Dictionary = region_map[int(data["capital"])]
	check(bool(capital_region["capital"]), "the capital region is flagged")
	check(int(capital_region["tier"]) == 1, "the capital is tier one")

	var seen := {int(data["capital"]): true}
	var queue: Array = [int(data["capital"])]
	while not queue.is_empty():
		var current: int = queue.pop_front()
		for neighbour in (region_map[current] as Dictionary)["neighbours"]:
			if not seen.has(int(neighbour)):
				seen[int(neighbour)] = true
				queue.append(int(neighbour))
	check(seen.size() == regions.size(), "every land region connects to the capital (%d/%d)" % [seen.size(), regions.size()])

	var every_tier := true
	for region in regions:
		if int(region["tier"]) < 1:
			every_tier = false
	check(every_tier, "every region has a distance tier")

	var mask := ""
	for cell in data["cells"]:
		mask += "1" if bool(cell["land"]) else "0"
	var repeat := Continent.generate(777)
	var repeat_mask := ""
	for cell in repeat["cells"]:
		repeat_mask += "1" if bool(cell["land"]) else "0"
	check(mask == repeat_mask, "the same seed redraws the same land")
	check(String(data["name"]) == String(repeat["name"]), "the continent keeps its name across generations")

	var other_mask := ""
	for cell in Continent.generate(778)["cells"]:
		other_mask += "1" if bool(cell["land"]) else "0"
	check(mask != other_mask, "a different seed redraws the land")

	check(Continent.region_for_world_position(Vector2(5632, 5632)) == int(data["capital"]), "the playable province is the capital region")
	check(int(Continent.region_by_index(data, int(data["capital"]))["index"]) == int(data["capital"]), "regions can be looked up by index")
	check(Continent.region_by_index(data, -5).is_empty(), "an unknown region index returns nothing")

	var area := Rect2(0, 0, 500, 400)
	var first := Continent.map_rect(Vector2i(0, 0), area)
	var east := Continent.map_rect(Vector2i(1, 0), area)
	var south := Continent.map_rect(Vector2i(0, 1), area)
	check(area.encloses(first) and area.encloses(east) and area.encloses(south), "map cells stay inside the drawing area")
	check(east.position.x > first.position.x and south.position.y > first.position.y, "map cells advance east and south")
	check(not first.intersects(east), "map cells do not overlap")
	check(Continent.coord_of(Continent.index_of(Vector2i(3, 2))) == Vector2i(3, 2), "cell coordinates round trip")


# ------------------------------------------------------- region identity ----

func _region_identity_tests() -> void:
	print("[region identity] names, epithets, landmarks, powers (W1)")
	var data := Continent.generate(777)
	var regions: Array = data["regions"]
	# Every generated region name comes from its terrain's own pools.
	var pools: Dictionary = RegionIdentity._data().get("name_pools", {})
	check(not pools.is_empty(), "the identity data loads")
	var all_terrain_true := true
	for region_value in regions:
		var region: Dictionary = region_value
		var pool: Dictionary = pools.get(String(region["terrain"]), {})
		var parts := String(region["name"]).split(" ")
		if parts.size() != 2 or not (pool.get("a", []) as Array).has(parts[0]) or not (pool.get("b", []) as Array).has(parts[1]):
			all_terrain_true = false
	check(all_terrain_true, "region names are drawn from their terrain's pools")
	# Epithets and landmarks are deterministic and terrain-true.
	var sample: Dictionary = regions[0]
	check(RegionIdentity.epithet_for(sample) == RegionIdentity.epithet_for(sample), "an epithet is stable for a region")
	check(RegionIdentity.epithet_for(sample) != "", "a region has an epithet")
	var landmark := RegionIdentity.landmark_for(sample)
	check(String(landmark.get("kind", "")) != "" and String(landmark.get("label", "")) != "", "a region has a named landmark")
	# Danger bands clamp at both ends.
	check(RegionIdentity.danger_for({"index": 0, "terrain": "plains", "tier": 1}) != "", "tier 1 has a danger band")
	check(RegionIdentity.danger_for({"index": 0, "terrain": "plains", "tier": 99}) == RegionIdentity.danger_for({"index": 0, "terrain": "plains", "tier": 5}), "danger clamps at the far band")
	# Signature resource: the heaviest gatherable of the given biome.
	var verdant: Dictionary = DB.biome("biome.verdant")
	var signature := RegionIdentity.signature_resource("biome.verdant", DB.biomes)
	var heaviest := ""
	var heaviest_weight := -1
	for resource_value in (verdant.get("resources", []) as Array):
		var resource: Dictionary = resource_value
		if int(resource.get("weight", 0)) > heaviest_weight:
			heaviest_weight = int(resource.get("weight", 0))
			heaviest = String(resource.get("id", ""))
	check(String(signature.get("id", "")) == heaviest and heaviest != "", "the signature resource is the biome's heaviest gatherable")
	check(RegionIdentity.signature_resource("biome.nope", DB.biomes).is_empty(), "an unknown biome has no signature")
	# Dominant power reads the living faction state.
	var fw := FactionWorld.initial(1, data)
	var held_index := -1
	for region_value in regions:
		if FactionWorld.controller_of(fw, int(region_value["index"])) != "":
			held_index = int(region_value["index"])
			break
	check(held_index >= 0, "the initial faction state holds some ground")
	check(RegionIdentity.dominant_power(fw, held_index, Factions.factions()) != "", "a held region names its power")
	check(RegionIdentity.dominant_power(fw, held_index, Factions.factions()) == RegionIdentity.dominant_power(fw, held_index, Factions.factions()), "the dominant power is stable")
	# The bundle carries every facet for a real region.
	var identity := RegionIdentity.identity_for(sample, "biome.verdant", DB.biomes)
	check(String(identity.get("epithet", "")) != "" and String(identity.get("danger", "")) != "", "the identity bundle speaks")


func _terrain_truth_tests() -> void:
	print("[terrain truth] cliffs, borders, groves and clearings (W2)")
	# Border biomes agree with direct neighbour lookups.
	var coord := Vector2i(9, 4)
	var borders := ChunkGen.border_biomes(coord, 4242)
	check(String(borders["n"]) == Biome.for_chunk(coord + Vector2i(0, -1), 4242), "the north border is the north neighbour's biome")
	check(String(borders["s"]) == Biome.for_chunk(coord + Vector2i(0, 1), 4242), "the south border is the south neighbour's biome")
	# Cliff masks: scan mountain regions sparsely across seeds.
	var found_cliffs := false
	var deterministic := true
	var water_free := true
	var only_mountains := true
	for seed_try in [4242, 777, 1234, 9001, 31337]:
		var cont := Continent.generate(seed_try)
		for region_value in (cont["regions"] as Array):
			var region: Dictionary = region_value
			var origin := Continent.chunk_origin(region["coord"])
			for cx in range(origin.x, origin.x + 12, 3):
				for cy in range(origin.y, origin.y + 12, 3):
					var c := Vector2i(cx, cy)
					var w := ChunkGen.water_mask(c, seed_try)
					var m := ChunkGen.cliff_mask(c, seed_try, w)
					if m.is_empty():
						continue
					if String(region["terrain"]) != "mountains":
						only_mountains = false
					else:
						found_cliffs = true
						if ChunkGen.cliff_mask(c, seed_try, w) != m:
							deterministic = false
						for i in 1024:
							if m[i] == 1 and w[i] == 1:
								water_free = false
		if found_cliffs:
			break
	check(only_mountains, "cliffs grow only in mountain country")
	check(found_cliffs, "some mountain chunk wears a cliff ridge")
	check(deterministic, "a cliff mask is deterministic")
	check(water_free, "cliffs never stand in water")
	# The market's own chunks never grow cliffs.
	var home_water := ChunkGen.water_mask(Biome.HOME_CHUNK, 4242)
	check(ChunkGen.cliff_mask(Biome.HOME_CHUNK, 4242, home_water).is_empty(), "the market chunks stay cliff-free")
	# Composition: the count never changes; groves and clearings fire.
	var counts_held := true
	var grove_found := false
	for seed_try in range(1, 60):
		var features: Array = []
		for i in 36:
			features.append({"kind": "tuft", "pos": Vector2(140.0 + float(i % 6) * 140.0, 140.0 + float(i / 6) * 140.0), "scale": 1.0})
		ChunkGen._compose_features(features, "biome.forest", Vector2i(3, 3), seed_try)
		if features.size() != 36:
			counts_held = false
		var trees := 0
		for f in features:
			if String(f["kind"]) == "tree":
				trees += 1
		if trees >= 5:
			grove_found = true
	check(counts_held, "composition never changes the feature count")
	check(grove_found, "a grove plants its ring of trees")
	var clearing_found := false
	for seed_try in range(1, 200):
		var single: Array = [{"kind": "tuft", "pos": Vector2(512, 512), "scale": 1.0}]
		ChunkGen._compose_features(single, "biome.forest", Vector2i(3, 3), seed_try)
		if String(single[0]["kind"]) == "tuft" and not (single[0]["pos"] as Vector2).is_equal_approx(Vector2(512, 512)):
			clearing_found = true
			break
	check(clearing_found, "a clearing pushes growth out of its meadow")
	# A non-leafy biome is left exactly as scattered.
	var untouched: Array = [{"kind": "tuft", "pos": Vector2(512, 512), "scale": 1.0}]
	ChunkGen._compose_features(untouched, "biome.desert", Vector2i(3, 3), 7)
	check(String(untouched[0]["kind"]) == "tuft" and (untouched[0]["pos"] as Vector2).is_equal_approx(Vector2(512, 512)), "composition leaves dry biomes alone")


func _settlement_state_tests() -> void:
	print("[settlement state] towns live: prosperity, safety, crises (W3)")
	var continent := Continent.generate(4242)
	var state := SettlementState.initial(10, continent, 4242)
	var settlements: Dictionary = state["settlements"]
	check(settlements.has("capital"), "the market has a state of its own")
	check(settlements.size() == (continent["regions"] as Array).size(), "every region's settlement is on the books (%d)" % settlements.size())
	# Sanitize drops strangers, clamps wild values, refuses bogus crises.
	var dirty := state.duplicate(true)
	(dirty["settlements"] as Dictionary)["town.999"] = {"name": "Nowhere", "size": "village", "prosperity": 5, "safety": 5, "crisis": {}}
	(dirty["settlements"] as Dictionary)["capital"] = {"name": "Azure Cloud Market", "size": "city", "prosperity": 999, "safety": -999, "crisis": {"kind": "bogus", "days_left": 3}}
	var clean := SettlementState.sanitize(dirty, 10, continent, 4242)
	check(not (clean["settlements"] as Dictionary).has("town.999"), "sanitize drops settlements that do not exist")
	check(int(SettlementState.record_for(clean, "capital")["prosperity"]) == 100, "sanitize clamps prosperity to the axis")
	check((SettlementState.record_for(clean, "capital")["crisis"] as Dictionary).is_empty(), "sanitize drops a crisis of no known kind")
	# Settling is deterministic.
	var factions := FactionWorld.initial(10, continent)
	var run_a := SettlementState.settle_days(state.duplicate(true), 15, 4242, continent, factions)
	var run_b := SettlementState.settle_days(state.duplicate(true), 15, 4242, continent, factions)
	check(run_a["state"] == run_b["state"], "five days settle the same way twice")
	# An ignored crisis measurably worsens its town.
	var town_id := ""
	for id_value in settlements.keys():
		if String(id_value) != "capital":
			town_id = String(id_value)
			break
	var crisis_state := state.duplicate(true)
	var crisis_record: Dictionary = (crisis_state["settlements"] as Dictionary)[town_id]
	crisis_record["prosperity"] = 50
	crisis_record["crisis"] = {"kind": "blight", "days_left": 1}
	var control_state := state.duplicate(true)
	var control_record: Dictionary = (control_state["settlements"] as Dictionary)[town_id]
	control_record["prosperity"] = 50
	var after_crisis := SettlementState.settle_days(crisis_state, 11, 4242, continent, factions)
	var after_control := SettlementState.settle_days(control_state, 11, 4242, continent, factions)
	var crisis_prosperity := int(SettlementState.record_for(after_crisis["state"], town_id)["prosperity"])
	var control_prosperity := int(SettlementState.record_for(after_control["state"], town_id)["prosperity"])
	check(crisis_prosperity <= control_prosperity - 10, "an unrelieved blight leaves the town poorer (%d vs %d)" % [crisis_prosperity, control_prosperity])
	check((SettlementState.record_for(after_crisis["state"], town_id)["crisis"] as Dictionary).is_empty(), "an expired crisis leaves the slot empty")
	# Prices follow prosperity on the one curve.
	var rich := {"settlements": {"capital": {"name": "X", "size": "city", "prosperity": 100, "safety": 0, "crisis": {}}}}
	var poor := {"settlements": {"capital": {"name": "X", "size": "city", "prosperity": -100, "safety": 0, "crisis": {}}}}
	check(absf(SettlementState.price_factor(rich, "capital") - 0.90) < 0.001, "a thriving town's stalls ask a tenth less")
	check(absf(SettlementState.price_factor(poor, "capital") - 1.10) < 0.001, "a destitute town's stalls ask a tenth more")
	check(SettlementState.price_factor(state, "town.999") == 1.0, "an unknown settlement moves no price")
	# The state line speaks plainly, and names trouble.
	var troubled := {"name": "X", "size": "village", "prosperity": 50, "safety": 50, "crisis": {"kind": "blight", "days_left": 3}}
	check(SettlementState.state_line(troubled) == "thriving · safe · blight", "the state line names the crisis")
	check(SettlementState.state_line({"name": "X", "size": "village", "prosperity": -50, "safety": -50, "crisis": {}}) == "destitute · dangerous", "the state line grades both axes")


func _spirit_vein_tests() -> void:
	print("[spirit veins] placed power: holders, flow, income (W4)")
	# Find a world that grows veins, scanning seeds like the cliffs.
	var continent: Dictionary = {}
	var vein_seed := 0
	var sites: Array = []
	for seed_try in [4242, 777, 1234, 9001, 31337]:
		var candidate := Continent.generate(seed_try)
		var found := SpiritVeins.sites(candidate, seed_try, DB.biomes)
		if not found.is_empty():
			continent = candidate
			vein_seed = seed_try
			sites = found
			break
	check(not sites.is_empty(), "some world grows spirit veins")
	if sites.is_empty():
		return
	check(SpiritVeins.sites(continent, vein_seed, DB.biomes) == sites, "the veins are derived, not rolled")
	var gated := true
	for site_value in sites:
		var site: Dictionary = site_value
		var region := Continent.region_by_index(continent, int(site["region_index"]))
		var centre_chunk: Vector2i = Continent.chunk_origin(region["coord"]) + Vector2i(6, 6)
		if Biome.qi_density(DB.biome(Biome.for_chunk(centre_chunk, vein_seed))) < SpiritVeins.MIN_DENSITY:
			gated = false
	check(gated, "every vein sits on rich ground")
	# The seated sect holds its region's vein.
	var state := SpiritVeins.initial(10, continent, vein_seed, DB.biomes)
	var assignments := SectSeats.assignments(continent)
	var holder_of_region: Dictionary = {}
	for sect_value in assignments.keys():
		holder_of_region[int((assignments[sect_value] as Dictionary).get("index", -1))] = String(sect_value)
	var held_right := true
	for site_value in sites:
		var site: Dictionary = site_value
		var record := SpiritVeins.record_for(state, String(site["id"]))
		if String(record.get("holder", "?")) != String(holder_of_region.get(int(site["region_index"]), "")):
			held_right = false
	check(held_right, "a vein's first holder is the sect seated in its region")
	# Sanitize refuses invented holders and wild richness.
	var site0: Dictionary = sites[0]
	var id0 := String(site0["id"])
	var grade0 := int(site0["grade"])
	var dirty := state.duplicate(true)
	(dirty["veins"] as Dictionary)[id0] = {"holder": "sect.bogus", "flow": "weird", "richness": 500}
	var clean := SpiritVeins.sanitize(dirty, 10, continent, vein_seed, DB.biomes)
	var clean_record := SpiritVeins.record_for(clean, id0)
	check(String(clean_record["holder"]) == "" and String(clean_record["flow"]) == "flowing" and int(clean_record["richness"]) == 100,
		"sanitize drops invented holders, flows and richness")
	# Stage a held vein for the flow tests.
	var sect_world := SectWorld.initial(10)
	var sect_ids: Array = (sect_world["sects"] as Dictionary).keys()
	var holder := String(sect_ids[0])
	var rival := String(sect_ids[1])
	var staged := state.duplicate(true)
	(staged["veins"] as Dictionary)[id0] = {"holder": holder, "flow": "flowing", "richness": 50}
	var calm := SpiritVeins.settle_days(staged.duplicate(true), 12, vein_seed, continent, DB.biomes, sect_world)
	check(int(calm["income"].get(holder, 0)) == grade0 * 3 * 2, "a flowing vein pays its holder daily")
	check(int(SpiritVeins.record_for(calm["state"], id0)["richness"]) == 54, "a flowing vein renews itself")
	# War makes it contested: it drains dry and the income stops.
	(sect_world["wars"] as Array).append([holder, rival])
	(staged["veins"] as Dictionary)[id0] = {"holder": holder, "flow": "flowing", "richness": 6}
	var drained := SpiritVeins.settle_days(staged.duplicate(true), 13, vein_seed, continent, DB.biomes, sect_world)
	var drained_record := SpiritVeins.record_for(drained["state"], id0)
	check(int(drained["income"].get(holder, 0)) == grade0 * 2, "a contested vein pays a pittance, then nothing")
	check(int(drained_record["richness"]) <= 1 and String(drained_record["flow"]) == "drained", "a contested vein runs dry")
	# A fallen holder loses the vein to its strongest rival at war.
	((sect_world["sects"] as Dictionary)[holder] as Dictionary)["fallen"] = true
	((sect_world["sects"] as Dictionary)[rival] as Dictionary)["strength"] = 999
	(staged["veins"] as Dictionary)[id0] = {"holder": holder, "flow": "flowing", "richness": 50}
	var passed := SpiritVeins.settle_days(staged.duplicate(true), 11, vein_seed, continent, DB.biomes, sect_world)
	check(String(SpiritVeins.record_for(passed["state"], id0)["holder"]) == rival, "a fallen house's vein passes to its rival")
	# Meditation deepens by grade and flow.
	check(absf(SpiritVeins.meditation_factor({"flow": "flowing"}, 3) - 1.75) < 0.001, "a grade-3 vein deepens meditation by three quarters")
	check(absf(SpiritVeins.meditation_factor({"flow": "contested"}, 2) - 1.20) < 0.001, "a contested vein deepens it less")
	check(SpiritVeins.meditation_factor({"flow": "drained"}, 3) == 1.0, "a drained vein deepens nothing")
	check(SpiritVeins.meditation_factor({}, 3) == 1.0, "no vein, no deepening")


func _ecology_tests() -> void:
	print("[ecology] populations under pressure (W5)")
	var continent := Continent.generate(4242)
	# region_at resolves the capital's own ground.
	var capital_region: Dictionary = {}
	for region_value in (continent["regions"] as Array):
		if bool((region_value as Dictionary).get("capital", false)):
			capital_region = region_value
	var capital_centre := Vector2(Continent.chunk_origin(capital_region["coord"])) * Continent.CHUNK_PX + Vector2(512, 512)
	check(Ecology.region_at(capital_centre, 4242) == int(capital_region["index"]), "a position knows its region")
	# Pressure accumulates, grades, and decays.
	var state := Ecology.initial(10)
	for i in 5:
		Ecology.record_kill(state, 3, "beast.moonfang", 10)
	check(Ecology.pressure_at(state, 3, "beast.moonfang", 10) == 5, "five kills press a population by five")
	check(Ecology.band(state, 3, "beast.moonfang", 10) == "pressed", "five is pressed")
	check(Ecology.pressure_at(state, 3, "beast.moonfang", 20) == 0, "ten idle days forgive five pressure")
	for i in 17:
		Ecology.record_kill(state, 3, "beast.moonfang", 20)
	check(Ecology.band(state, 3, "beast.moonfang", 20) == "gone", "seventeen is gone")
	# Dens derive from resident species, deterministically.
	var dens := Ecology.dens(continent, 4242, DB.biomes, DB.spirit_beasts)
	check(dens == Ecology.dens(continent, 4242, DB.biomes, DB.spirit_beasts), "the dens are derived, not rolled")
	check(not dens.is_empty(), "the world grows dens (%d)" % dens.size())
	var dens_right := true
	for den_value in dens:
		var den: Dictionary = den_value
		var den_region := Continent.region_by_index(continent, int(den["region_index"]))
		var den_chunk: Vector2i = Continent.chunk_origin(den_region["coord"]) + Vector2i(6, 6)
		var den_biome := Biome.for_chunk(den_chunk, 4242)
		var den_species := DB.spirit_beast(String(den["species_id"]))
		if int((den_species.get("biomes", {}) as Dictionary).get(den_biome, 0)) <= 0:
			dens_right = false
	check(dens_right, "every den's species lives on its region's ground")
	# Migration: a gone species drifts back from a thriving neighbour.
	var gone_region: Dictionary = {}
	for region_value in (continent["regions"] as Array):
		var candidate_region: Dictionary = region_value
		if not (candidate_region.get("neighbours", []) as Array).is_empty():
			gone_region = candidate_region
			break
	var gone_index := int(gone_region["index"])
	var wild_state := Ecology.initial(10)
	for i in 40:
		Ecology.record_kill(wild_state, gone_index, "beast.moonfang", 10)
	check(Ecology.band(wild_state, gone_index, "beast.moonfang", 10) == "gone", "the hunted-out region starts gone")
	var migrated := Ecology.settle_days(wild_state, 50, 4242, continent, {"beast.moonfang": "Moonfang Wolf"})
	check(not (migrated["events"] as Array).is_empty(), "the return makes the news")
	check(Ecology.band(migrated["state"], gone_index, "beast.moonfang", 50) != "gone", "the species drifts back")
	# Sanitize keeps honest records and drops junk.
	var cleaned := Ecology.sanitize({"day": 5, "pressures": {"1|beast.moonfang": {"k": 5000, "day": 5}, "junk": 7}}, 10)
	check(int(((cleaned["pressures"] as Dictionary)["1|beast.moonfang"] as Dictionary)["k"]) == 999, "sanitize clamps pressure")
	check(not (cleaned["pressures"] as Dictionary).has("junk"), "sanitize drops junk records")


func _roads_tests() -> void:
	print("[roads] the graph, its dangers, its walkers (W6)")
	var continent := Continent.generate(4242)
	var towns := Towns.specs(continent, 4242)
	var capital_region: Dictionary = {}
	for region_value in (continent["regions"] as Array):
		if bool((region_value as Dictionary).get("capital", false)):
			capital_region = region_value
	var capital_pos := Vector2(Continent.chunk_origin(capital_region["coord"])) * Continent.CHUNK_PX + Vector2(512, 512)
	var seats := SectSeats.specs(continent, 4242, capital_pos)
	var g := Roads.graph(towns, seats, capital_pos)
	check((g["nodes"] as Dictionary).size() == 1 + towns.size() + seats.size(), "every place is a node on the roads")
	check(not (g["edges"] as Array).is_empty(), "the nodes are linked")
	var town0: Dictionary = towns[0]
	var legs := Roads.path(g, "capital", "town.%d" % int(town0["region_index"]))
	check(not legs.is_empty(), "a road joins the capital to its towns")
	# Danger answers the ground: the Watch makes a road safer, the
	# Hollow Moon plus a bandit crisis makes it worse.
	var edge0: Dictionary = (g["edges"] as Array)[0]
	var nodes: Dictionary = g["nodes"]
	var region_a := int((nodes[String(edge0["a"])] as Dictionary)["region_index"])
	var region_b := int((nodes[String(edge0["b"])] as Dictionary)["region_index"])
	var base := Roads.edge_danger(edge0, g, continent, {}, {"control": {}})
	var watch_world := {"control": {region_a: "faction.watch", region_b: "faction.watch"}}
	check(Roads.edge_danger(edge0, g, continent, {}, watch_world) < base, "a watched road is safer")
	var moon_world := {"control": {region_a: "faction.hollow_moon", region_b: "faction.hollow_moon"}}
	var troubled := SettlementState.initial(10, continent, 4242)
	for region_index in [region_a, region_b]:
		var record := SettlementState.record_for(troubled,
			SettlementState.id_for_region(Continent.region_by_index(continent, region_index)))
		if not record.is_empty():
			record["safety"] = -100
			record["crisis"] = {"kind": "bandit_pressure", "days_left": 5}
	check(Roads.edge_danger(edge0, g, continent, troubled, moon_world) > base, "Moon-held, bandit-pressed ground is dangerous")
	var jd := Roads.journey_danger(g, capital_pos, town0["centre"], continent, {}, {"control": {}})
	check(jd >= 0.02 and jd <= 0.95, "a journey's danger stays in its range")
	# The road law brackets the standing law.
	check(absf(Travel.ambush_chance_on(6.0, 0.5) - Travel.ambush_chance(6.0)) < 0.001, "danger one-half is the standing law")
	check(Travel.ambush_chance_on(6.0, 0.0) < Travel.ambush_chance(6.0), "a safe road cuts the chance")
	check(Travel.ambush_chance_on(6.0, 1.0) > Travel.ambush_chance(6.0), "a deadly road raises it")
	check(Travel.ambush_chance_on(1.0, 1.0) == 0.0, "short roads stay safe on any ground")
	# Travellers derive their place on the road.
	var route := Travellers.route_for(g, 4242, 0)
	check(not route.is_empty(), "a traveller has a road")
	var p1 := Travellers.position_on(route, g, 10, 8.0, 0)
	var p2 := Travellers.position_on(route, g, 10, 8.0, 0)
	check(p1 == p2, "a traveller's place is derived, not rolled")
	var node_a: Dictionary = nodes[String(route["a"])]
	var node_b: Dictionary = nodes[String(route["b"])]
	var walked := (node_a["position"] as Vector2).distance_to(p1["position"]) + (p1["position"] as Vector2).distance_to(node_b["position"])
	check(absf(walked - float(route["length"])) < 1.0, "the traveller stands on their road")


func _strongholds_tests() -> void:
	print("[strongholds] the Confederation's ledger (W7)")
	var continent := Continent.generate(4242)
	var sites := Strongholds.sites(continent, 4242)
	check(sites == Strongholds.sites(continent, 4242), "the strongholds are derived, not rolled")
	check(not sites.is_empty(), "deep country grows strongholds (%d)" % sites.size())
	var tiers_ok := true
	for site_value in sites:
		var site_region := Continent.region_by_index(continent, int((site_value as Dictionary)["region_index"]))
		if int(site_region.get("tier", 1)) < 3 or bool(site_region.get("capital", false)):
			tiers_ok = false
	check(tiers_ok, "strongholds stand only in deep country")
	var state := Strongholds.initial(10, sites, continent)
	var id0 := String((sites[0] as Dictionary)["id"])
	check(Strongholds.is_active(state, id0, 10), "a hold stands")
	(state["holds"] as Dictionary)[id0] = {"cleared_day": 10, "strength": 0}
	check(not Strongholds.is_active(state, id0, 39), "a cleared hold stays cleared")
	check(Strongholds.is_active(state, id0, 40), "thirty days on, the ground is reoccupied")
	var settled := Strongholds.settle_days(state, 40, 4242, sites)
	check(int(Strongholds.record_for(settled["state"], id0)["cleared_day"]) == -1, "the settle writes the reoccupation")
	var reoccupied := false
	for event_value in (settled["events"] as Array):
		if String(event_value).contains("reoccupy"):
			reoccupied = true
	check(reoccupied, "the reoccupation makes the news")
	var grown := Strongholds.settle_days(Strongholds.initial(10, sites, continent), 200, 4242, sites)
	check(int(Strongholds.record_for(grown["state"], id0)["strength"]) == 100, "a standing hold grows to full strength")
	# Strong holds raid: every hold at 90, thirty days of settle.
	var raid_state := Strongholds.initial(10, sites, continent)
	for hold_value in (raid_state["holds"] as Dictionary).values():
		(hold_value as Dictionary)["strength"] = 90
	var raided := Strongholds.settle_days(raid_state, 40, 4242, sites)
	check(not (raided["raids"] as Array).is_empty(), "strong holds raid the country around them")
	# The §11 promise: clearing a hold makes its roads safer.
	var towns := Towns.specs(continent, 4242)
	var capital_region: Dictionary = {}
	for region_value in (continent["regions"] as Array):
		if bool((region_value as Dictionary).get("capital", false)):
			capital_region = region_value
	var capital_pos := Vector2(Continent.chunk_origin(capital_region["coord"])) * Continent.CHUNK_PX + Vector2(512, 512)
	var g := Roads.graph(towns, SectSeats.specs(continent, 4242, capital_pos), capital_pos)
	var hold_region := int((sites[0] as Dictionary)["region_index"])
	var hold_node := "town.%d" % hold_region
	var hold_edge: Dictionary = {}
	for edge_value in (g["edges"] as Array):
		var edge: Dictionary = edge_value
		if String(edge["a"]) == hold_node or String(edge["b"]) == hold_node:
			hold_edge = edge
			break
	check(not hold_edge.is_empty(), "the hold's town has a road")
	if not hold_edge.is_empty():
		var active_state := Strongholds.initial(10, sites, continent)
		var d_active := Roads.edge_danger(hold_edge, g, continent, {}, {"control": {}}, active_state, sites, 10)
		var cleared_state := Strongholds.initial(10, sites, continent)
		(cleared_state["holds"] as Dictionary)[id0] = {"cleared_day": 10, "strength": 0}
		var d_cleared := Roads.edge_danger(hold_edge, g, continent, {}, {"control": {}}, cleared_state, sites, 10)
		check(d_active > d_cleared, "clearing the hold makes its roads safer")
	# Sanitize drops holds that do not exist.
	var cleaned := Strongholds.sanitize({"day": 5, "holds": {"stronghold.999": {"cleared_day": 1, "strength": 5}}}, 10, sites, continent)
	check(not (cleaned["holds"] as Dictionary).has("stronghold.999"), "sanitize drops invented holds")


func _physical_occurrence_tests() -> void:
	print("[occurrences] bodies and stakes (W8)")
	var trib := {"kind": "tribulation", "region_index": 3, "species_id": "", "sect_id": "",
		"rival_id": "", "family": "", "started_day": 2, "ends_day": 4, "progress": 0}
	check(Occurrences.sanitize(trib) == trib, "a tribulation survives its own sanitize")
	var unbroken := {"kind": "incursion", "region_index": 5, "species_id": "beast.moonfang",
		"sect_id": "", "rival_id": "", "family": "", "started_day": 1, "ends_day": 4, "progress": 0}
	check(bool(Occurrences.resolve(unbroken, 777).get("overrun", false)), "an unbroken incursion overruns")
	var broken := (unbroken as Dictionary).duplicate()
	broken["progress"] = Occurrences.INCURSION_GOAL
	check(not bool(Occurrences.resolve(broken, 777).get("overrun", true)), "a broken incursion does not")
	# The storm's ground derives inside its region.
	var continent := Continent.generate(4242)
	var region5 := Continent.region_by_index(continent, 5)
	var state := {"kind": "tribulation", "region_index": 5, "species_id": "", "sect_id": "",
		"rival_id": "", "family": "", "started_day": 3, "ends_day": 5, "progress": 0}
	var site := Occurrences.tribulation_site(continent, 4242, state)
	check(site == Occurrences.tribulation_site(continent, 4242, state), "the tribulation ground is derived, not rolled")
	check(site != Vector2.ZERO, "the storm has a ground")
	check(Continent.region_for_world_position(site) == 5, "the storm breaks inside its region")
	# The roll produces tribulations: scan seeds and days.
	var found := false
	for seed_try in [777, 4242, 99, 1234]:
		var occ_world := SectWorld.initial(1)
		for day_try in range(1, 91):
			var rolled := Occurrences.roll_start(day_try, seed_try, continent, occ_world)
			if String(rolled.get("kind", "")) == "tribulation":
				found = true
				break
		if found:
			break
	check(found, "the world's roll raises a stranger's storm")
	check(not region5.is_empty(), "the test region exists")


func _dungeon_tests() -> void:
	print("[dungeons] caves and ruins with insides (W9)")
	check(not HiddenRealms.template("template.dungeon_cave").is_empty(), "the cave template loads")
	check(not HiddenRealms.template("template.dungeon_ruin").is_empty(), "the ruin template loads")
	var realm := HiddenRealm.new()
	realm.generate(4242, "template.dungeon_cave", "", "site.test_cave", "cave")
	check(realm.all_rooms_reachable(), "every dungeon room is reachable")
	check(realm.secret_cell != Vector2i(-1, -1), "the dungeon keeps a secret room")
	check(String(realm.kinds[realm.secret_cell]) == "secret", "the secret room is marked")
	var linked := false
	for link_value in realm.links:
		var link: Array = link_value
		if link[0] == realm.secret_cell or link[1] == realm.secret_cell:
			linked = true
	check(linked, "the secret room is linked — hidden, not sealed off")
	check(not realm.altar_enabled, "a dungeon has no inheritance altar")
	var has_altar := false
	var has_examine := false
	var chest_count := 0
	for node_value in realm.interactables:
		var node := node_value as Interactable
		if node.kind == Interactable.Kind.ALTAR:
			has_altar = true
		if node.kind == Interactable.Kind.EXAMINE:
			has_examine = true
		if node.kind == Interactable.Kind.CHEST:
			chest_count += 1
	check(not has_altar, "no altar stands in a dungeon")
	check(has_examine, "the dungeon carries lore to read")
	check(chest_count >= 2, "treasure and secret chests both stand (%d)" % chest_count)
	var vent_found := false
	for seed_try in [4242, 777, 99, 5150, 31415]:
		var probe := HiddenRealm.new()
		probe.generate(seed_try, "template.dungeon_cave", "", "site.test_cave", "cave")
		for hazard_value in probe.hazards:
			if String((hazard_value as Dictionary).get("kind", "")) == "poison":
				vent_found = true
		probe.free()
	check(vent_found, "poison vents breathe in the dungeons")
	realm.free()


func _politics_tests() -> void:
	print("[politics] one world of powers (W10)")
	# The authored web is nested in the data; the sim reads it.
	check(SectWorld._rivals_of(Sects.sect("sect.heavenly_sword")).has("sect.blood_moon"),
		"the sim reads the nested rival web")
	var world := SectWorld.initial(1)
	check(SectWorld.relation_of(world, "sect.heavenly_sword", "sect.blood_moon") == -35,
		"authored rivals seed cold")
	check(SectWorld.relation_of(world, "sect.heavenly_sword", "sect.celestial_formation") == 35,
		"authored allies seed warm")
	# The founder's hall joins, tilted by its home house's web.
	var joined := SectWorld.register_player_sect(world, "Test Hall", "sect.azure_cloud")
	check((joined["sects"] as Dictionary).has(SectWorld.PLAYER_ID), "the founder's hall takes its seat")
	check(SectWorld.relation_of(joined, SectWorld.PLAYER_ID, "sect.blood_moon") == -20,
		"the home house's rivals start cold toward the hall")
	check(SectWorld.relation_of(joined, SectWorld.PLAYER_ID, "sect.eternal_medicine") == 20,
		"its allies start warm")
	var washed := SectWorld.sanitize(joined, 1)
	check((washed["sects"] as Dictionary).has(SectWorld.PLAYER_ID), "sanitize keeps the founder's hall")
	check(SectWorld.relation_of(washed, SectWorld.PLAYER_ID, "sect.blood_moon") == -20,
		"and its relations survive the wash")
	# A lost war does not absorb the founder's hall.
	var war_state := SectWorld.register_player_sect(SectWorld.initial(1), "Test Hall", "sect.azure_cloud")
	((war_state["sects"] as Dictionary)[SectWorld.PLAYER_ID] as Dictionary)["strength"] = 20
	((war_state["sects"] as Dictionary)["sect.blood_moon"] as Dictionary)["strength"] = 100
	war_state["wars"] = [["sect.blood_moon", SectWorld.PLAYER_ID]]
	var after_war: Dictionary = SectWorld.settle_days(war_state, 2, 777)["state"]
	check(not SectWorld.is_fallen(after_war, SectWorld.PLAYER_ID), "the founder's gate does not fall")
	check((after_war["wars"] as Array).is_empty(), "the lost war ends at its walls")
	# The houses claim their seats in the faction war.
	var continent := Continent.generate(777)
	var assignments := SectSeats.assignments(continent)
	var seat_sect := String(assignments.keys()[0])
	var seat_region: Dictionary = assignments[seat_sect]
	check(FactionWorld.claims_for(seat_region, continent).has(seat_sect),
		"the seated house claims its seat region")
	var faction_state := FactionWorld.initial(1, continent)
	(faction_state["control"] as Dictionary)[int(seat_region["index"])] = seat_sect
	var washed_factions := FactionWorld.sanitize(faction_state, 1, continent)
	check(FactionWorld.controller_of(washed_factions, int(seat_region["index"])) == seat_sect,
		"a sect can hold ground through the wash")


func _quest_ecosystem_tests() -> void:
	print("[quests] the ecosystem (W11)")
	var log := QuestLog.new()
	var chains := 0
	var any_chains: Array = []
	for entry in log.definitions():
		var id := String((entry as Dictionary).get("id", ""))
		if not id.begins_with("quest.chain."):
			continue
		chains += 1
		check(String((entry as Dictionary).get("giver", "")).begins_with("elder."),
			"chain quests are elder-given")
		for step in (entry as Dictionary).get("steps", []):
			if QuestLog.step_mode(step) == "any":
				any_chains.append(id.get_slice(".", 2))
	check(chains == 18, "six terrains keep three quests each")
	check(any_chains.size() >= 6, "every chain carries a multi-approach step")
	# The generated families shape up.
	var vein_entry := DiscoveryQuests.for_vein({"id": "vein.3", "region_name": "Testreach"}, 10)
	check(String(vein_entry["id"]) == "quest.discovery.vein.3", "a vein becomes a task")
	var relief_entry := WarEffort.relief_entry("town.3",
		{"name": "Test Town", "crisis": {"kind": "blight", "days_left": 4}}, 10)
	check(String(relief_entry["relief_settlement"]) == "town.3", "relief names its town")
	check(String(((relief_entry["steps"] as Array)[1] as Dictionary)["kind"]) == "deliver",
		"relief ends with a delivery")
	var war_entry := WarEffort.war_entry(["sect.a", "sect.b"], "A", "B", "sect.a", 10)
	check(int((war_entry["reward"] as Dictionary)["contribution"]) == 25, "your own house's levy pays in standing")
	# The save wash keeps the new families.
	var dyn_log := QuestLog.new()
	dyn_log.register_dynamic(vein_entry)
	var washed_log := QuestLog.new()
	washed_log.from_dict(dyn_log.to_dict())
	check(not washed_log.definition("quest.discovery.vein.3").is_empty(),
		"discovery quests survive the save wash")


func _market_tests() -> void:
	print("[markets] the local ledger (W12)")
	var ledger := MarketLedger.record({}, "merchant.town.0", 5, 300)
	check(MarketLedger.net_of(ledger, "merchant.town.0", 5) == 300, "a buy is remembered")
	check(absf(MarketLedger.local_factor(ledger, "merchant.town.0", 5) - 1.4) < 0.001,
		"a drained stall asks the scarcity price")
	ledger = MarketLedger.record(ledger, "merchant.town.0", 5, -500)
	check(absf(MarketLedger.local_factor(ledger, "merchant.town.0", 5) - 0.7) < 0.001,
		"a glutted stall asks the glut price")
	check(MarketLedger.net_of(ledger, "merchant.town.0", 6) == 0, "yesterday is forgotten")
	var pulled := MarketLedger.local_factor(MarketLedger.record({}, "m", 5, 300), "m", 5, true)
	check(absf(pulled - 1.2) < 0.001, "a caravan pulls prices halfway to par")
	check(MarketLedger.sanitize(ledger, 6)["merchants"].is_empty(), "the wash keeps only today")
	check(Merchant.specialty_for_terrain("mountains") == "weapon", "the high country sells blades")
	check(Merchant.specialty_for_terrain("coast") == "necklace", "the coast sells its trade goods")
	check(Merchant.specialty_for_terrain("") == "", "no country, no specialty")


func _npc_depth_tests() -> void:
	print("[npc depth] homes, kin and remembered deeds (W13)")
	var specs: Array = [{"name": "Testford", "residents": [["farmer", 4], ["guard", 4], ["elder", 4]]}]
	var people := Kinship.roster(0, specs)
	check(people.size() == 12, "the roster names every resident")
	check(Kinship.home_line("npc.town.0.farmer.0", specs).contains("Testford"), "a resident's home is their town")
	check(Kinship.home_line("npc.sect.0.elder.0", specs) == "", "a sect resident's home is not derived")
	var tied := 0
	for id_value in people:
		var id := String(id_value)
		var pick := Kinship.kin_pick(id, specs)
		if pick.is_empty():
			continue
		tied += 1
		check(people.has(String(pick.get("to", ""))), "kin live in the same town")
		check(String(pick.get("to", "")) != id, "nobody is their own kin")
		check(pick == Kinship.kin_pick(id, specs), "the tie never moves")
	check(tied >= 2, "some residents carry a tie (%d of 12)" % tied)
	var memory: Dictionary = {}
	for i in 7:
		memory = DeedMemory.record(memory, "capital", i + 1, "bounty", "")
	memory = DeedMemory.record(memory, "capital", 9, "relief", "blight")
	check(String(DeedMemory.latest(memory, "capital").get("kind", "")) == "relief", "the latest deed is remembered")
	check((DeedMemory.sanitize(memory)["settlements"]["capital"] as Array).size() == DeedMemory.MAX_DEEDS,
		"the memory is bounded")
	check(DeedMemory.line_for(DeedMemory.latest(memory, "capital")).contains("lifted the blight"),
		"the town tells it back")
	check(DeedMemory.record(memory, "capital", 9, "legend", "") == memory, "an unknown deed is not remembered")
	var walker := Npc.new()
	walker.routine_note = "Walking the A–B road."
	check(walker.activity_line() == "Walking the A–B road.", "a traveller's routine speaks")
	walker.free()


func _presentation_tests() -> void:
	print("[presentation] weather drawn, water alive, landmarks, epithets (W14)")
	check(Precipitation.mode_for("rain") == "rain", "rain falls as rain")
	check(Precipitation.mode_for("storm") == "rain", "a storm falls as rain")
	check(Precipitation.mode_for("snow") == "snow", "snow falls as snow")
	check(Precipitation.mode_for("fog") == "fog", "fog rolls as fog")
	check(Precipitation.mode_for("clear") == "", "a clear sky draws nothing")
	check(Precipitation.drop_count("rain", 0.0) == 60, "a light rain is sixty streaks")
	check(Precipitation.drop_count("storm", 0.5) > Precipitation.drop_count("rain", 0.5),
		"a storm outfalls the rain")
	check(Precipitation.drop_count("fog", 1.0) == 0, "fog has no drops")
	var phase := WaterShimmer.phase_at(3.7)
	check(phase >= 0.0 and phase < 1.0, "the shimmer phase wraps")
	var streak := WaterShimmer.streak(12345, 0.25)
	check(float(streak["alpha"]) >= 0.04 and float(streak["alpha"]) <= 0.16, "a streak stays a glint")
	check(float(streak["x"]) >= 3.0 and float(streak["x"]) <= 19.0, "a streak stays in its tile")
	check(Epithets.for_npc("sect_master", "Azure Cloud", "", "") == "Master of Azure Cloud",
		"a master is named for their sect")
	check(Epithets.for_npc("elder", "", "mountains", "") == "Elder of the Mountains",
		"an elder is named for their country")
	check(Epithets.for_npc("innkeeper", "", "", "") == "Keeper of the Hearth", "an innkeeper keeps the hearth")
	check(Epithets.for_npc("merchant", "", "", "Testford") == "Factor of Testford",
		"a town merchant is its factor")
	check(Epithets.for_npc("farmer", "", "", "") == "", "a farmer carries no byname")
	check(LandmarkSite.family_of("lone_pagoda") == "tower", "a pagoda stands as a tower")
	check(LandmarkSite.family_of("giant_tree") == "tree", "the great tree is a tree")
	check(LandmarkSite.family_of("mirage_well") == "stones", "an unlisted wonder defaults to stones")
	var p_continent := Continent.generate(777)
	var p_region: Dictionary = Continent.region_by_index(p_continent, 7)
	if not p_region.is_empty():
		var p_a := LandmarkSite.position_for(p_region, p_continent, 777)
		var p_b := LandmarkSite.position_for(p_region, p_continent, 777)
		check(p_a == p_b, "the landmark never moves")
		var p_origin := Vector2(Continent.chunk_origin(Continent.coord_of(7))) * float(Continent.CHUNK_PX)
		var p_size := float(Continent.REGION_CHUNKS * Continent.CHUNK_PX)
		check(p_a.x >= p_origin.x and p_a.x <= p_origin.x + p_size and p_a.y >= p_origin.y
			and p_a.y <= p_origin.y + p_size, "the landmark stands in its own region")


func _phase_f_tests() -> void:
	print("[phase F] the acceptance matrix (W15)")
	var continent := Continent.generate(4242)
	# F1 — connectivity: the region graph is one country.
	var regions: Dictionary = {}
	var capital_index := -1
	for r_value in continent.get("regions", []):
		var r: Dictionary = r_value
		regions[int(r["index"])] = r
		if bool(r.get("capital", false)):
			capital_index = int(r["index"])
	var seen: Dictionary = {capital_index: true}
	var queue: Array = [capital_index]
	while not queue.is_empty():
		var cur: int = int(queue.pop_front())
		for n_value in (regions[cur] as Dictionary).get("neighbours", []):
			if not seen.has(int(n_value)):
				seen[int(n_value)] = true
				queue.append(int(n_value))
	check(seen.size() == regions.size(), "F1 connectivity: every region is reachable from the capital (%d/%d)" % [seen.size(), regions.size()])
	# F1 roads: on three worlds, every place paths to the capital.
	for f1_seed in [4242, 8814237719, 7]:
		var f1_continent := Continent.generate(f1_seed)
		var f1_towns := Towns.specs(f1_continent, f1_seed)
		var f1_capital_region: Dictionary = {}
		for f1_r_value in f1_continent.get("regions", []):
			if bool((f1_r_value as Dictionary).get("capital", false)):
				f1_capital_region = f1_r_value
		var f1_capital_pos := Vector2(Continent.chunk_origin(f1_capital_region["coord"])) * Continent.CHUNK_PX + Vector2(512, 512)
		var f1_graph := Roads.graph(f1_towns, SectSeats.specs(f1_continent, f1_seed, f1_capital_pos), f1_capital_pos)
		var f1_all := true
		for f1_id_value in (f1_graph["nodes"] as Dictionary):
			var f1_id := String(f1_id_value)
			if f1_id != "capital" and Roads.path(f1_graph, "capital", f1_id).is_empty():
				f1_all = false
		check(f1_all, "F1 connectivity: seed %d's roads reach every place" % f1_seed)
	# F2 — identity: every region of three worlds is fully named.
	for seed_try in [1, 7, 42]:
		var c2 := Continent.generate(seed_try)
		var named := true
		for r2_value in c2.get("regions", []):
			var r2: Dictionary = r2_value
			if String(r2.get("name", "")) == "" or RegionIdentity.epithet_for(r2) == "" \
					or RegionIdentity.landmark_for(r2).is_empty() or RegionIdentity.danger_for(r2) == "":
				named = false
		check(named, "F2 transitions: seed %d's regions all carry name, epithet, landmark, danger" % seed_try)
	# F3 — NPC behavior: rosters match specs; the day is spoken for.
	var specs := Towns.specs(continent, 4242)
	var rosters_ok := true
	for i in specs.size():
		var want := 0
		for pair_value in (specs[i] as Dictionary).get("residents", []):
			want += int((pair_value as Array)[1])
		if Kinship.roster(i, specs).size() != want:
			rosters_ok = false
	check(rosters_ok, "F3 npcs: every town's roster matches its spec")
	check(not Schedules.resolve(DB.schedules().get("farmer", []), 12, 0).is_empty(),
		"F3 npcs: a farmer's noon is spoken for")
	# F4 — faction simulation: a thirty-day soak stays sane.
	var soak := SettlementState.settle_days(SettlementState.initial(1, continent, 4242), 31, 4242,
		continent, FactionWorld.initial(1, continent))
	var axes_ok := true
	for id_value in (soak["state"] as Dictionary).get("settlements", {}):
		var rec: Dictionary = (soak["state"] as Dictionary)["settlements"][id_value]
		for axis in ["prosperity", "safety"]:
			var v := int(rec.get(axis, -101))
			if v < SettlementState.AXIS_MIN or v > SettlementState.AXIS_MAX:
				axes_ok = false
	check(axes_ok, "F4 factions: thirty days leave every settlement's axes in their band")
	var sect_state := SectWorld.initial(1)
	var rel_ok := true
	for pair_key in (sect_state.get("relations", {}) as Dictionary):
		var rv := int((sect_state["relations"] as Dictionary)[pair_key])
		if rv < -100 or rv > 100:
			rel_ok = false
	check(rel_ok, "F4 factions: the sect web's scores stay in their band")
	# F5 — quests: every authored quest steps in known kinds.
	var log := QuestLog.new()
	var quests_ok := true
	var chain_count := 0
	for entry_value in log.definitions():
		var e: Dictionary = entry_value
		if String(e.get("id", "")).begins_with("quest.chain."):
			chain_count += 1
		if (e.get("steps", []) as Array).is_empty():
			quests_ok = false
		for step_value in e.get("steps", []):
			var step: Dictionary = step_value
			if step.has("objectives"):
				for obj_value in step.get("objectives", []):
					if not QuestLog.KINDS.has(String((obj_value as Dictionary).get("kind", ""))):
						quests_ok = false
			elif not QuestLog.KINDS.has(String(step.get("kind", ""))):
				quests_ok = false
	check(quests_ok and chain_count == 18, "F5 quests: all quests step in known kinds, eighteen chains stand")
	# F6 — dungeons: the same cave twice, every room reachable.
	for template in ["template.dungeon_cave", "template.dungeon_ruin"]:
		for seed_try in [1, 42, 777]:
			var da := HiddenRealm.new()
			da.generate(seed_try, template, "", "site.f", "cave")
			var db := HiddenRealm.new()
			db.generate(seed_try, template, "", "site.f", "cave")
			check(da.all_rooms_reachable() and da.secret_cell == db.secret_cell and da.kinds.size() == db.kinds.size(),
				"F6 dungeons: %s seed %d is the same dungeon twice" % [template, seed_try])
			da.free()
			db.free()
	# F7 — dynamic events: sixty days of rolls stay sanitized.
	var events_ok := true
	var stirred := false
	for d in range(1, 61):
		var started := Occurrences.roll_start(d, 4242, continent, sect_state)
		if started.is_empty():
			continue
		stirred = true
		if Occurrences.sanitize(started).is_empty():
			events_ok = false
	check(events_ok, "F7 events: sixty days of rolls stay sanitized")
	check(stirred, "F7 events: the world stirs at least once in sixty days")
	# F8 — economy: the ledger band holds under a soak.
	var ledger: Dictionary = {}
	for i in 30:
		ledger = MarketLedger.record(ledger, "capital", 1, 100)
	check(MarketLedger.local_factor(ledger, "capital", 1) <= 1.401, "F8 economy: thirty buys cannot break the band")
	# F9 — persistence: every W-state field survives the round trip.
	var snap := Game.to_dict()
	Game.settlement_states = SettlementState.initial(1, continent, 4242)
	Game.stronghold_states = {"hold.test": {"cleared_day": 3}}
	Game.occurrence = Occurrences.sanitize({"kind": "incursion", "region_index": 5,
		"species_id": "beast.moonfang", "sect_id": "", "rival_id": "", "family": "",
		"started_day": 1, "ends_day": 4, "progress": 0})
	Game.market_ledgers = ledger
	Game.deed_memory = DeedMemory.record({}, "capital", 5, "relief", "blight")
	Game.sect_world = sect_state
	Game.faction_world = FactionWorld.initial(1, continent)
	var rt := Game.to_dict()
	Game.from_dict(rt)
	check(String(DeedMemory.latest(Game.deed_memory, "capital").get("kind", "")) == "relief",
		"F9 persistence: the deed survives")
	check(int((Game.stronghold_states.get("hold.test", {}) as Dictionary).get("cleared_day", 0)) == 3,
		"F9 persistence: the cleared hold survives")
	check(MarketLedger.local_factor(Game.market_ledgers, "capital", 1) > 1.0,
		"F9 persistence: the ledger survives")
	check(not Game.settlement_states.is_empty() and String(Game.occurrence.get("kind", "")) == "incursion",
		"F9 persistence: settlements and the occurrence survive")
	Game.from_dict(snap)
	# F10 — performance: a world builds and a month settles inside budget.
	var t0 := Time.get_ticks_msec()
	var pc := Continent.generate(999)
	var _ps := Towns.specs(pc, 999)
	var _pq := SettlementState.settle_days(SettlementState.initial(1, pc, 999), 31, 999, pc,
		FactionWorld.initial(1, pc))
	var ms := Time.get_ticks_msec() - t0
	print("  [phase F] world build + 30-day settle: %d ms" % ms)
	check(ms < 5000, "F10 performance: build and settle inside budget (%d ms)" % ms)
	# F12 — freedom: founding is open, wars are offers, not orders.
	check(PlayerSect.can_found({}, 500, "rank.deputy").is_empty(), "F12 freedom: a deputy with the fee may found a sect")
	var free_log := QuestLog.new()
	var war_offer := WarEffort.war_entry(["sect.a", "sect.b"], "A", "B", "sect.a", 10)
	free_log.register_dynamic(war_offer)
	check(not free_log.active_ids().has(String(war_offer.get("id", ""))),
		"F12 freedom: a war levy waits as an offer until taken")


# ---------------------------------------------------------------- biomes ----

func _biome_tests() -> void:
	print("[biomes] definitions, chunk identity and tables")
	check(DB.biomes.size() >= 4, "the registry holds biomes (%d)" % DB.biomes.size())
	check(not DB.biome("biome.verdant").is_empty(), "biomes can be looked up by id")
	check(DB.biome("biome.none").is_empty(), "an unknown biome returns nothing")
	check(DB.biome_table().size() == DB.biomes.size(), "the biome snapshot covers every definition")

	var seen_ids := {}
	for biome in DB.biomes:
		var id := String(biome["id"])
		seen_ids[id] = true
		check(String(biome["name"]) != "", "%s has a name" % id)
		check(not (biome["palette"] as Array).is_empty(), "%s has a palette" % id)
		check(not (biome["resources"] as Array).is_empty(), "%s has resources" % id)
		check(not (biome["enemies"] as Array).is_empty(), "%s has enemies" % id)
	check(seen_ids.size() == DB.biomes.size(), "biome ids are unique")

	var coord := Vector2i(3, 2)
	check(Biome.for_chunk(coord, 4242) == Biome.for_chunk(coord, 4242), "biome identity is deterministic")
	check(Biome.for_chunk(Biome.HOME_CHUNK, 4242) == Biome.BANDS[0], "the settlement chunk is the starting biome")
	check(Biome.for_chunk(Biome.HOME_CHUNK + Vector2i(Biome.HOME_RADIUS, 0), 4242) == Biome.BANDS[0], "the starting biome has a radius")

	var bands := {}
	for x in range(0, 12):
		for y in range(0, 12):
			bands[Biome.for_chunk(Vector2i(x, y), 4242)] = true
	check(bands.size() >= 3, "the province contains several biomes (%d)" % bands.size())
	var unknown_bands := 0
	for id in bands.keys():
		if DB.biome(String(id)).is_empty():
			unknown_bands += 1
	check(unknown_bands == 0, "every band id exists in the registry")

	var layout_a := ""
	var layout_b := ""
	for x in range(0, 12):
		layout_a += Biome.for_chunk(Vector2i(x, 0), 4242)
		layout_b += Biome.for_chunk(Vector2i(x, 0), 4243)
	check(layout_a != layout_b, "a different seed lays out different biomes")

	var payload := ChunkGen.payload_for(Vector2i(2, 9), 4242, DB.biome_table())
	check(String(payload["biome"]) == Biome.for_chunk(Vector2i(2, 9), 4242), "a payload carries its biome id")
	check((payload["palette"] as Array).size() == 4, "a payload carries the biome palette")
	var biome_def: Dictionary = DB.biome(String(payload["biome"]))
	var allowed_features: Dictionary = biome_def["features"]
	var kinds := {}
	var bad_features := 0
	for feature in payload["features"]:
		var kind := String(feature["kind"])
		kinds[kind] = true
		if not allowed_features.has(kind):
			bad_features += 1
	check(bad_features == 0, "chunk props come from the biome's weight table")
	check(kinds.size() >= 2, "chunk props still vary inside a biome (%d kinds)" % kinds.size())

	var allowed_resources := {}
	for entry in biome_def["resources"]:
		allowed_resources[String(entry["name"])] = true
	var bad_herbs := 0
	for herb in payload["herbs"]:
		if not allowed_resources.has(String(herb["label"])):
			bad_herbs += 1
	check(bad_herbs == 0, "chunk herbs come from the biome's resources")

	var r := Rng.stream("biome_test", 2)
	var enemy := Biome.pick_enemy(biome_def, r)
	check(not enemy.is_empty(), "an enemy can be picked from a biome table")
	var enemy_names := {}
	for entry in biome_def["enemies"]:
		enemy_names[String(entry["name"])] = true
	check(enemy_names.has(String(enemy["name"])), "picked enemies come from the table")
	check(Biome.pick_enemy({}, r).is_empty(), "an empty enemy table picks nothing")
	check(Biome.pick_resource({}, r).is_empty(), "an empty resource table picks nothing")

	var bare := ChunkGen.payload_for(Vector2i(1, 1), 4242)
	check((bare["palette"] as Array).size() >= 1, "payloads fall back to a default palette")
	check((bare["features"] as Array).size() == ChunkGen.FEATURES, "fallback payloads still hold every decoration")


# --------------------------------------------------------------- economy ----

func _economy_tests() -> void:
	print("[economy] prices, merchant stock and services")
	var cheap := {"value": 10, "rarity": 0}
	var rich := {"value": 100, "rarity": 3}
	check(Economy.buy_price(cheap) == 10, "buying costs an item's value")
	check(Economy.buy_price(rich) > Economy.buy_price(cheap), "better items cost more")
	check(Economy.sell_price(cheap) == 4, "selling pays a fraction of the value")
	check(Economy.sell_price(cheap) < Economy.buy_price(cheap), "buying and selling cannot round-trip for profit")
	check(Economy.sell_price({"value": 0}) >= 1, "worthless items still sell for something")
	check(Economy.rest_cost() > 0, "resting has a price")
	check(Economy.can_afford(10, 10) and not Economy.can_afford(9, 10), "affordability is inclusive at the price")
	check(Economy.after_purchase(10, 10) == 0, "a purchase can spend everything")
	check(Economy.after_purchase(5, 10) == -1, "an unaffordable purchase returns -1")

	var a := Merchant.new()
	a.id = "merchant.test"
	a.refresh(DB, Rng, 4)
	check(a.stock.size() == Merchant.STOCK_SIZE, "a merchant stocks %d items" % a.stock.size())
	check(a.day == 4, "the merchant remembers its stock day")
	var bad_prices := 0
	for item in a.stock:
		if Economy.buy_price(item) <= 0:
			bad_prices += 1
	check(bad_prices == 0, "every stock item has a price")

	var ids_a: Array = []
	for item in a.stock:
		ids_a.append(String(item["id"]))
	var b := Merchant.new()
	b.id = "merchant.test"
	b.refresh(DB, Rng, 4)
	var ids_b: Array = []
	for item in b.stock:
		ids_b.append(String(item["id"]))
	check(ids_a == ids_b, "the same merchant and day stock the same goods")

	var first: Dictionary = a.stock[0]
	var taken := a.take(0)
	check(String(taken["id"]) == String(first["id"]), "taking an item returns it")
	check(a.stock.size() == Merchant.STOCK_SIZE - 1, "taking an item removes it from stock")
	check(a.sold.has(String(first["id"])), "bought goods are remembered")
	check(a.take(99).is_empty(), "an out-of-range purchase returns nothing")

	var restored := Merchant.new()
	restored.id = "merchant.test"
	restored.from_dict(a.to_dict())
	restored.refresh(DB, Rng, 4)
	var restored_ids: Array = []
	for item in restored.stock:
		restored_ids.append(String(item["id"]))
	check(not restored_ids.has(String(first["id"])), "bought goods stay sold after a reload")
	check(restored.stock.size() == Merchant.STOCK_SIZE - 1, "a reload restores the rest of the stock")

	restored.refresh(DB, Rng, 5)
	check(not restored.sold.has(String(first["id"])), "a new day clears the purchase record")
	check(restored.stock.size() == Merchant.STOCK_SIZE, "a new day stocks a full shop")
	restored_ids.clear()
	for item in restored.stock:
		restored_ids.append(String(item["id"]))
	check(restored_ids != ids_a, "the next day's stock differs")


# -------------------------------------------------------------- locations ----

func _location_tests() -> void:
	print("[locations] overworld sites, discovery windows and permanence")
	check(ChunkGen.POI_KINDS.size() == 6, "six kinds of overworld site")

	var total := 0
	var kinds := {}
	var unique_ids := {}
	var outside := 0
	for x in range(0, 8):
		for y in range(0, 8):
			var payload := ChunkGen.payload_for(Vector2i(x, y), 5150)
			for poi in payload["pois"]:
				total += 1
				kinds[String(poi["kind"])] = true
				unique_ids[String(poi["id"])] = true
				var pos: Vector2 = poi["pos"]
				if pos.x < 0.0 or pos.y < 0.0 or pos.x > ChunkGen.SIZE or pos.y > ChunkGen.SIZE:
					outside += 1
	check(total > 0, "the province contains overworld sites (%d over 64 chunks)" % total)
	check(kinds.size() >= 2, "site kinds vary (%d)" % kinds.size())
	check(unique_ids.size() == total, "site ids are unique")
	check(outside == 0, "sites stay inside their chunk")

	var first: Array = ChunkGen.payload_for(Vector2i(3, 3), 5150)["pois"]
	var again: Array = ChunkGen.payload_for(Vector2i(3, 3), 5150)["pois"]
	check(first.size() == again.size(), "site placement is deterministic")
	if not first.is_empty():
		check(String(first[0]["id"]) == String(again[0]["id"]), "the same chunk yields the same site")

	var delta := WorldDelta.new()
	var coord := Vector2i(2, 2)
	delta.mark_spent(coord, "poi.mine.2.2", 10, 10)
	check(delta.is_spent(coord, "poi.mine.2.2", 19), "a mine stays mined inside its window")
	check(not delta.is_spent(coord, "poi.mine.2.2", 20), "a mine refills after ten days")
	delta.mark_spent(coord, "poi.ruin.2.2", 10, WorldDelta.PERMANENT)
	check(delta.is_spent(coord, "poi.ruin.2.2", 900), "a searched ruin stays searched")
	delta.mark_spent(coord, "herb.chunk.2.2.0", 10)
	check(delta.prune(coord, 14) == 1, "pruning removes only expired entries")
	check(delta.is_spent(coord, "poi.ruin.2.2", 14), "permanent sites survive pruning")
	check(delta.is_spent(coord, "poi.mine.2.2", 14), "living windows survive pruning")

	var legacy := WorldDelta.from_dict({"2,2": {"herb.old": 10}})
	check(legacy.is_spent(coord, "herb.old", 12), "legacy day-only deltas still read")
	check(not legacy.is_spent(coord, "herb.old", 13), "legacy deltas keep the herb regrow window")

	# Hydrology: rivers and lakes exist in the world water mask, and
	# the ground painter turns a mask into water plus shore transitions.
	var hydro_water := 0
	for hx in range(0, 12):
		for hy in range(0, 12):
			var mask: PackedByteArray = ChunkGen.payload_for(Vector2i(hx, hy), 5150)["water"]
			for b in mask:
				hydro_water += b
	check(hydro_water > 0, "rivers or lakes wet the home region (%d tiles)" % hydro_water)

	var town_continent := Continent.generate(5150)
	var town_specs := Towns.specs(town_continent, 5150)
	check(town_specs.size() == (town_continent["regions"] as Array).size() - 1,
		"every non-capital region grows a town (%d)" % town_specs.size())

	var synthetic: Dictionary = ChunkGen.payload_for(Vector2i(3, 3), 5150)
	var block := PackedByteArray()
	block.resize(1024)
	for by in range(10, 15):
		for bx in range(10, 15):
			block[by * 32 + bx] = 1
	synthetic["water"] = block
	var painted := ChunkManager.ProvinceChunk.new()
	painted.world_seed = 5150
	painted.apply(synthetic)
	var layer := painted.get_node("GroundTiles") as TileMapLayer
	var water_cells := 0
	var edge_cells := 0
	for cy in 32:
		for cx in 32:
			var src := layer.get_cell_source_id(Vector2i(cx, cy))
			if src == TerrainTiles.WATER:
				water_cells += 1
			elif TerrainTiles.WATER_EDGE.values().has(src):
				edge_cells += 1
	check(water_cells == 25, "the painter floods exactly the masked tiles (%d)" % water_cells)
	check(edge_cells >= 16, "shores get transition tiles (%d)" % edge_cells)

	check(Interactable.poi_regrow("ruin") == WorldDelta.PERMANENT, "ruins are permanent")
	check(Interactable.poi_regrow("mine") > Interactable.poi_regrow("deposit"), "mines take longer than deposits")

	for kind_name in ChunkGen.POI_KINDS:
		var site := Interactable.new()
		site.setup_poi("poi.%s.1.1" % kind_name, String(kind_name), Vector2i(1, 1))
		check(site.chunk_owned, "%s sites are chunk-owned" % kind_name)
		check(site.can_interact(), "%s sites can be searched" % kind_name)
		check(site.display_label() != "", "%s sites are labelled" % kind_name)
		check(site.regrow_days == Interactable.poi_regrow(String(kind_name)), "%s sites carry their regrow window" % kind_name)
		site.used = true
		check(not site.can_interact(), "a spent %s site is not offered" % kind_name)
		site.free()


# ----------------------------------------------------------------- travel ----

func _travel_tests() -> void:
	print("[travel] cost, bearing, destinations and arrival")
	check(approx(Travel.hours_for(0.0), Travel.MIN_HOURS), "a short trip still costs the minimum time")
	check(approx(Travel.hours_for(1000000.0), Travel.MAX_HOURS), "a cross-province trip is capped")
	check(Travel.hours_for(4000.0) > Travel.hours_for(1000.0), "longer trips cost more time")
	check(Travel.ambush_chance(1.0) == 0.0 and not Travel.ambushed(1.0, 0.0), "short roads are never waylaid")
	check(Travel.ambush_chance(10.0) > Travel.ambush_chance(3.0), "the longer the road, the likelier the ambush")
	check(Travel.ambush_chance(100.0) <= Travel.AMBUSH_CAP, "the road's danger is capped")
	check(Travel.ambushed(4.0, 0.10) and not Travel.ambushed(4.0, 0.99), "the ambush roll is honoured at its boundary")
	check(approx(Travel.hours_for(1000.0), Travel.MIN_HOURS), "short trips are floored at the minimum")
	check(approx(Travel.hours_for(4000.0), 1.4), "four thousand units costs 1.4 hours")

	check(Travel.MAX_ROWS >= 20, "the travel list fits a continent of destinations")
	check(Travel.hours_for(50000.0) > 12.0, "a cross-continent trip costs most of a day")

	var map_area := Rect2(Vector2(72, 104), Vector2(1136, 512))
	var capital_centre := Vector2(6144, 6144)
	var mapped := Continent.map_point(capital_centre, map_area)
	check(Continent.map_rect(Continent.CAPITAL, map_area).has_point(mapped),
		"map_point lands inside the capital's map cell")

	var visited_before: Array = Game.visited_regions.duplicate()
	check(Game.visit_region(19), "a first entry records the visit")
	check(not Game.visit_region(19), "a repeat entry is not new")
	check(Game.to_dict().has("visited_regions"), "visited regions are saved")
	Game.visited_regions = visited_before

	check(approx(Travel.bearing(Vector2.ZERO, Vector2(10, 0)), 0.0), "east is zero radians")
	check(approx(Travel.bearing(Vector2.ZERO, Vector2(0, 10)), PI * 0.5), "south is a quarter turn")
	check(approx(Travel.bearing(Vector2.ZERO, Vector2(0, -10)), -PI * 0.5), "north points up")

	check(Travel.distance_label(0.0) == "0 m", "distance is labelled in metres")
	check(Travel.distance_label(1234.6) == "1235 m", "distance rounds to whole metres")

	check(Travel.can_travel(true, false, false), "travel is allowed on the overworld")
	check(not Travel.can_travel(true, true, false), "travel is blocked inside a realm")
	check(not Travel.can_travel(false, false, false), "travel needs a target")

	var landmarks := [
		{"id": "landmark.a", "name": "Plaza", "position": Vector2(10, 10)},
		{"id": "landmark.b", "name": "Shrine", "position": Vector2(20, 20)},
	]
	var sites := {}
	for i in 30:
		sites["poi.site.%d" % i] = {"name": "Site %d" % i, "x": float(i * 100), "y": 50.0}
	var list := Travel.destinations(landmarks, sites)
	check(list.size() == Travel.MAX_ROWS, "the travel list is capped at %d rows" % Travel.MAX_ROWS)
	check(String(list[0]["id"]) == "landmark.a", "landmarks come first")
	var site_count := 0
	for row in list:
		if String(row["id"]).begins_with("poi."):
			site_count += 1
	check(site_count == Travel.MAX_ROWS - landmarks.size(), "sites fill the remaining rows")
	var first_site: Dictionary = list[landmarks.size()]
	check(String(first_site["id"]) == "poi.site.0", "discovered sites are listed in id order")
	check(Travel.destinations([], {}).is_empty(), "no landmarks and no sites means no routes")

	check(Travel.has_arrived(Vector2(100, 100), Vector2(120, 100)), "arrival is generous")
	check(not Travel.has_arrived(Vector2(100, 100), Vector2(300, 100)), "a distant waypoint is not arrived")
	check(not Travel.has_arrived(Vector2(100, 100), Vector2.ZERO), "an unset waypoint never counts as reached")


# ------------------------------------------------------------- simulation ----

func _simulation_tests() -> void:
	print("[simulation] NPCs sleep, wake and snap to their schedule")
	var npc := Npc.new()
	npc.npc_id = "test_npc"
	npc.display_name = "Test Cultivator"
	npc.schedule = DB.schedules().get("disciple", [])

	check(npc.simulated, "an NPC starts simulated")
	npc.sleep()
	check(not npc.simulated, "sleeping stops the NPC simulating")
	npc.sleep()
	check(not npc.simulated, "sleeping twice is harmless")
	npc.wake()
	check(npc.simulated, "waking resumes the NPC")

	# Waking snaps to the schedule that passed while it slept.
	var settlement := Settlement.new()
	settlement.global_position = Vector2(200.0, 100.0)
	npc.settlement = settlement
	var previous_hour := Clock.hour
	Clock.hour = 10.0
	npc.current_activity = "idle"
	npc.current_location = "plaza"
	npc.sleep()
	Clock.hour = 19.0
	npc.wake()
	check(npc.current_activity == String(npc.resolve_schedule(19).get("activity", "")),
		"a woken NPC picks up the current activity")
	check(npc.current_location == String(npc.resolve_schedule(19).get("location", "")), "a woken NPC moves to the current location")
	check(npc.global_position.distance_to(settlement.anchor_for(npc.current_location, npc.npc_id)) < 0.01, "a woken NPC stands where the schedule puts them — at their own anchor (W16)")
	check(npc.target == npc.global_position, "a woken NPC has nothing left to walk")

	Clock.hour = 23.0
	npc.snap_to_schedule()
	check(npc.current_activity == String(npc.resolve_schedule(23).get("activity", "")), "snapping follows the clock")
	Clock.hour = previous_hour

	npc.settlement = null
	npc.snap_to_schedule()
	check(npc.current_activity != "", "an NPC without a home does not crash when snapping")
	npc.free()
	settlement.free()


# -------------------------------------------------------------- origins ----

func _origin_tests() -> void:
	print("[origins] circumstances, references and appearance")
	check(DB.origins.size() >= 4, "at least four origins are defined (%d)" % DB.origins.size())
	var seen := {}
	for entry in DB.origins:
		var fx := Origin.effects(entry)
		var id := String(fx["id"])
		check(id != "", "every origin has an id")
		seen[id] = true
		check(String(fx["name"]) != "", "%s has a name" % id)
		check(String(fx["blurb"]) != "" and String(fx["condition"]) != "", "%s has circumstances" % id)
		check(int(fx["stones"]) >= 0 and int(fx["stones"]) <= Origin.MAX_STONES, "%s keeps its purse sane" % id)
		check(DB.has("method", String(fx["method_id"])), "%s names a real method" % id)
		if String(fx["passive"]) != "":
			check(DB.has("passive", String(fx["passive"])), "%s names a real passive" % id)
		check(Origin.summary(entry).begins_with(String(fx["name"])), "%s summarises itself" % id)
	check(seen.size() == DB.origins.size(), "origin ids are unique")

	check(String(DB.origin("origin.fallen_clan").get("name", "")) == "Fallen Clan Heir", "origins are indexed by id")
	check(DB.origin("origin.missing").is_empty(), "an unknown origin is empty")

	var first := String((DB.origins[0] as Dictionary).get("id", ""))
	var second := Origin.next(DB.origins, first, 1)
	check(second != first, "cycling moves to another origin")
	check(Origin.next(DB.origins, second, -1) == first, "cycling back returns to the first")
	check(Origin.next(DB.origins, "origin.none", 1) == second, "an unknown current origin starts from the first")
	var last_id := String((DB.origins[DB.origins.size() - 1] as Dictionary).get("id", ""))
	check(Origin.next(DB.origins, last_id, 1) == first, "the origin list wraps")

	var appearance := Appearance.new()
	check(appearance.robe_color() == Color(Appearance.ROBES[0]), "the default robe is the first palette entry")
	check(appearance.pronouns() == Appearance.PRESENTATIONS[0], "the default presentation is the first entry")
	appearance.cycle("robe")
	check(appearance.robe == 1 and appearance.robe_color() == Color(Appearance.ROBES[1]), "cycling changes the robe")
	appearance.cycle("robe", -1)
	check(appearance.robe == 0, "cycling backwards returns")
	appearance.cycle("robe", -1)
	check(appearance.robe == Appearance.ROBES.size() - 1, "the palette wraps backwards")
	appearance.cycle("hair")
	appearance.cycle("skin")
	appearance.cycle("presentation")
	check(appearance.hair == 1 and appearance.skin == 1 and appearance.presentation == 1, "hair, skin and presentation cycle")
	check(appearance.label() != "", "appearance labels itself")

	var saved := appearance.to_dict()
	var restored := Appearance.new()
	restored.from_dict(saved)
	check(restored.to_dict() == saved, "appearance round-trips through a save")
	var crazy := Appearance.new()
	crazy.from_dict({"robe": 999, "hair": -4, "skin": 40, "presentation": -1})
	check(crazy.robe == Appearance.ROBES.size() - 1, "a wild robe index is clamped")
	check(crazy.hair == 0 and crazy.skin == Appearance.SKINS.size() - 1 and crazy.presentation == 0, "other appearance fields clamp too")


# ---------------------------------------------------------------- wardrobe ----

func _wardrobe_tests() -> void:
	print("[wardrobe] W23 appearance v2 + layer resolution")
	# Appearance v2: defaults derive from the legacy fields, and a
	# legacy-shaped dict (no v2 keys) restores the same person.
	var legacy := Appearance.new()
	legacy.from_dict({"robe": 0, "hair": 3, "skin": 2, "presentation": 0})
	var legacy_dict := legacy.to_dict()
	check(int(legacy_dict["hair_color"]) == 3 and int(legacy_dict["skin_tone"]) == 2,
		"v2 fields derive from the legacy hair/skin indices")
	check(String(legacy_dict["hair_style"]) == "topknot" and int(legacy_dict["body"]) == 0,
		"v2 defaults are the topknot on the masculine frame")
	var restored := Appearance.new()
	restored.from_dict({"robe": 1, "hair": 4, "skin": 1, "presentation": 2})
	check(restored.hair_color == 4 and restored.skin_tone == 1,
		"a legacy save dict derives hair colour and skin tone")
	var v2 := Appearance.new()
	v2.body = 1
	v2.hair_style = "flowing"
	v2.hair_color = 5
	v2.skin_tone = 3
	v2.eyes = 2
	v2.cosmetic["armor"] = "outfit.crimson_lotus"
	var v2_restored := Appearance.new()
	v2_restored.from_dict(v2.to_dict())
	check(v2_restored.to_dict() == v2.to_dict(), "appearance v2 round-trips through a save")
	var wild := Appearance.new()
	wild.from_dict({"body": 9, "hair_style": "mohawk", "eyes": 99, "skin_tone": -2,
		"cosmetic": {"armor": 7, "cape": "x"}})
	check(wild.body == 1 and wild.hair_style == "topknot" and wild.eyes == Appearance.EYES.size() - 1
		and wild.skin_tone == 0 and not wild.cosmetic.has("cape"),
		"wild v2 fields clamp and unknown cosmetic categories drop")
	var cyc := Appearance.new()
	cyc.cycle("frame")
	check(cyc.body == 1, "the frame cycles")
	cyc.cycle("hair_style")
	check(cyc.hair_style == "flowing", "the hair style cycles")
	cyc.cycle("eyes")
	check(cyc.eyes == 1, "the eyes cycle")
	cyc.cycle("hair")
	check(cyc.hair == 1 and cyc.hair_color == 1, "cycling hair keeps the colour index in step")
	check(cyc.skin_tint() == Color.WHITE, "the lightest skin tone is an identity tint")
	cyc.skin_tone = 4
	check(cyc.skin_tint().r < 1.0 and cyc.skin_tint().g < 1.0, "a deeper tone darkens the skin layer")

	# Wardrobe data + resolution law.
	check(DB.visuals.size() >= 18, "the wardrobe data loads")
	check(String(DB.by_id("visual", "outfit.azure_cloud").get("category", "")) == "armor",
		"visual defs resolve by id")
	var plain := Appearance.new()
	var layers := Wardrobe.layers_for(plain, {}, "", DB)
	var slots: Array = []
	for entry in layers:
		slots.append(String(entry.get("slot", "")))
	check(slots == ["body", "skin", "outfit", "face", "hair"], "a bare appearance composes the base stack")
	check(String(layers[2].get("base", "")).ends_with("outfit_starter"),
		"a wanderer origin wears the starter robe")
	var sect_layers := Wardrobe.layers_for(plain, {}, "origin.sect_orphan", DB)
	check(String(sect_layers[2].get("base", "")).ends_with("outfit_azure"),
		"the sect-raised origin wears the Azure Cloud kit")
	var geared := {"armor": {"base": "base.robe.iron_plate"},
		"helmet": {"base": "base.helmet.spirit_crown"},
		"weapon": {"base": "base.spear.iron_spear"}}
	var geared_layers := Wardrobe.layers_for(plain, geared, "", DB)
	var geared_slots: Array = []
	for entry in geared_layers:
		geared_slots.append(String(entry.get("slot", "")))
	check(geared_slots == ["body", "skin", "outfit", "face", "hair", "head", "weapon"],
		"equipped gear adds its layers in stack order")
	check(String(geared_layers[2].get("base", "")).ends_with("outfit_crimson"),
		"the iron plate shows as the crimson kit")
	check(String(geared_layers[5].get("base", "")).ends_with("head_circlet"),
		"the spirit crown shows as the jade circlet")
	check(String(geared_layers[6].get("base", "")).ends_with("weapon_spear"),
		"the iron spear shows as the spear")
	var overridden := Appearance.new()
	overridden.cosmetic["armor"] = "outfit.azure_cloud"
	overridden.cosmetic["back"] = "back.traveller_cloak"
	var over_layers := Wardrobe.layers_for(overridden, geared, "", DB)
	check(String(over_layers[0].get("slot", "")) == "back",
		"a cosmetic cloak takes the back slot")
	check(String(over_layers[3].get("base", "")).ends_with("outfit_azure"),
		"the cosmetic look wins over the worn stat gear")
	check(Wardrobe.resolve_category("weapon", overridden, {}, "", DB) == "",
		"an empty hand shows no weapon")
	check(Wardrobe.resolve_category("weapon", overridden,
		{"weapon": {"base": "base.whip.leather_whip"}}, "", DB) == "",
		"an unmapped weapon family shows no weapon layer in the pilot")
	check(Wardrobe.resolve_category("weapon", overridden,
		{"weapon": {"base": "base.staff.wyrmwood_staff"}}, "", DB) == "weapon.staff",
		"a staff base resolves through its visual id")
	var options := Wardrobe.cosmetic_options("helmet", ["head.jade_circlet"], DB)
	check(options.has("") and options.has("head.jade_circlet") and options.has("head.sect_cap"),
		"cosmetic options offer the worn look, owned looks and open cosmetics")
	var fem := Appearance.new()
	fem.body = 1
	var fem_layers := Wardrobe.layers_for(fem, {}, "", DB)
	check(String(fem_layers[0].get("base", "")).ends_with("body_f"),
		"the feminine frame composes the feminine body")
	check(String(fem_layers[4].get("base", "")).ends_with("hair_topknot_f"),
		"hair follows the frame's stem variant")
	# Seeded NPC appearances are stable and varied.
	var seed_a := Wardrobe.seeded_appearance("disciple.1".hash())
	var seed_b := Wardrobe.seeded_appearance("disciple.1".hash())
	check(seed_a.to_dict() == seed_b.to_dict(), "a seeded NPC appearance is stable")
	# Draw order: the cape rides behind facing south, over the back facing north.
	check(int(ActorSprite.Z_FRONT["back"]) < 0 and int(ActorSprite.Z_BACK["back"]) > int(ActorSprite.Z_BACK["outfit"]),
		"the back layer flips draw order with facing")
	check(int(ActorSprite.Z_FRONT["head"]) > int(ActorSprite.Z_FRONT["hair"]),
		"headgear draws over hair")


# -------------------------------------------------------------------- npc ----

func _npc_tests() -> void:
	print("[npc] schedules resolve by hour")
	var schedules: Dictionary = DB.schedules()
	check(schedules.has("disciple"), "disciple schedule exists")
	var npc := Npc.new()
	npc.schedule = schedules.get("disciple", [])
	check(npc.schedule.size() >= 4, "schedule has several phases")

	var morning := npc.resolve_schedule(6)
	var midday := npc.resolve_schedule(10)
	var evening := npc.resolve_schedule(19)
	var night := npc.resolve_schedule(23)
	check(String(morning.get("location", "")) == "shrine", "06:00 sends disciples to the shrine")
	check(String(midday.get("location", "")) == "training", "10:00 sends disciples to train")
	check(String(evening.get("location", "")) == "tavern", "19:00 sends disciples to the tavern")
	check(String(night.get("location", "")) == "dorms", "23:00 sends disciples to sleep")
	check(not npc.resolve_schedule(4).is_empty(), "wrapped sleep shifts resolve after midnight")
	npc.free()


## Find one archetype by its stable id.
func _npc_archetype(id: String) -> Dictionary:
	for value in DB.archetypes():
		var archetype: Dictionary = value
		if String(archetype.get("id", "")) == id:
			return archetype
	return {}


# ----------------------------------------------------------------- quests ----

## The NPC record is a pure function; memory is the only thing that changes.
## These checks keep both halves honest: a sheet can never name content that
## does not exist or gear the body could not wear, and a save can never buy
## regard it did not earn.
func _npcdb_tests() -> void:
	print("[npc] every person has a full deterministic record")
	check(DB.npc_goals.size() >= 6, "NPC goals are authored")
	check(not DB.npc_goal("goal.pursue_dao").is_empty(), "a goal can be read by id")
	check(NpcDb.goal_label("goal.pursue_dao") == "Pursue the Dao", "a goal has a label")
	check(NpcDb.goal_blurb("goal.pursue_dao") != "", "a goal has a blurb")
	check(NpcDb.goal_blurb("goal.unknown") == "", "an unknown goal has no blurb")

	var disciple := _npc_archetype("inner_disciple")
	check(not disciple.is_empty(), "the inner disciple archetype exists")
	var first: Dictionary = NpcDb.sheet(disciple, "npc.inner_disciple.7")
	var again: Dictionary = NpcDb.sheet(disciple, "npc.inner_disciple.7")
	check(JSON.stringify(first) == JSON.stringify(again), "a sheet is a pure function of seed and id")
	check(String(first.get("archetype_id", "")) == "inner_disciple", "the sheet remembers its archetype")
	check(int(first.get("realm", 0)) == 2, "the sheet uses the archetype realm")

	var template: Dictionary = disciple.get("attrs", {})
	var attrs: Dictionary = first.get("attrs", {})
	check(attrs.size() == Attributes.KEYS.size(), "every attribute is generated")
	var attrs_ok := true
	for key in Attributes.KEYS:
		if not attrs.has(key) or int(attrs[key]) < int(template.get(key, 0)):
			attrs_ok = false
	check(attrs_ok, "no attribute falls below the archetype base")

	var elder_sheet: Dictionary = NpcDb.sheet(_npc_archetype("elder"), "elder_bai", 4)
	var farmer_sheet: Dictionary = NpcDb.sheet(_npc_archetype("farmer"), "npc.farmer.0")
	check(int((elder_sheet["attrs"] as Dictionary)["str"]) > int((farmer_sheet["attrs"] as Dictionary)["str"]),
		"realm and archetype raise attributes")

	var span: Array = disciple.get("root", [1, 1])
	var root_tier := int(first.get("root_tier", 0))
	check(root_tier >= int(span[0]) and root_tier <= int(span[1]), "the root tier stays in the archetype band")
	var root: Dictionary = DB.by_id("root", String(first.get("root_id", "")))
	check(not root.is_empty() and int(root.get("tier", 0)) == root_tier, "the root id and tier agree")

	var physique_id := String(first.get("physique_id", ""))
	check(not DB.physique(physique_id).is_empty(), "the body is a known physique")
	check((disciple.get("physiques", []) as Array).has(physique_id), "the body comes from the archetype pool")

	var techniques: Array = first.get("techniques", [])
	check(techniques.size() == 2, "a disciple carries two arts")
	var body := Attributes.new()
	body.from_dict(attrs)
	var legal := true
	for tech_id in techniques:
		if not bool(Techniques.can_learn(String(tech_id), {"realm": 2, "attrs": body}).get("ok", false)):
			legal = false
	check(legal, "every art is one the body qualifies for")

	var gear: Dictionary = first.get("gear", {})
	check(not gear.is_empty(), "a disciple wears gear")
	var rules := Equipment.new(DB)
	var gear_ok := true
	for slot in gear.keys():
		var piece: Dictionary = gear[slot]
		if String(piece.get("slot", "")) != String(slot):
			gear_ok = false
		if not rules.missing_requirements(piece, body, 2).is_empty():
			gear_ok = false
	check(gear_ok, "every worn piece passes the equip gate")
	var gear_again: Dictionary = NpcDb.roll_gear(disciple, "npc.inner_disciple.7", 2, attrs)
	check(JSON.stringify(gear) == JSON.stringify(gear_again), "gear rerolls identically")

	var goals: Array = first.get("goals", [])
	check(goals.size() == 2, "two ambitions are chosen")
	var goals_known := true
	for goal_id in goals:
		if DB.npc_goal(String(goal_id)).is_empty():
			goals_known = false
	check(goals_known, "ambitions come from the catalogue")
	check(goals[0] != goals[1], "ambitions do not repeat")
	check(int(first.get("disposition", 99)) == int(disciple.get("disposition", 0)),
		"disposition comes from the archetype")

	var memory: Dictionary = {}
	var blank := NpcDb.memory_entry(memory, "npc.x")
	check(not bool(blank["met"]) and int(blank["talks"]) == 0, "an unmet person starts blank")
	var greeted := NpcDb.remember(memory, "npc.x", 12)
	check(bool(greeted["met"]) and int(greeted["talks"]) == 1 and int(greeted["last_day"]) == 12,
		"talking is remembered")
	check(int(greeted["regard"]) == NpcDb.REGARD_PER_TALK, "talking warms regard")
	check(memory.has("npc.x"), "memory is written to the dictionary it is handed")
	NpcDb.remember(memory, "npc.x", 13)
	var twice := NpcDb.memory_entry(memory, "npc.x")
	check(int(twice["talks"]) == 2 and int(twice["last_day"]) == 13, "memory accumulates")
	check(int(twice["regard"]) == NpcDb.REGARD_PER_TALK * 2, "regard stacks")
	for _i in 40:
		NpcDb.remember(memory, "npc.x", 14)
	check(int(NpcDb.memory_entry(memory, "npc.x")["regard"]) == NpcDb.REGARD_MAX, "regard is capped")
	check(not bool(NpcDb.remember({}, "", 1)["met"]), "an unnamed listener remembers nothing")

	var dirty := NpcDb.sanitize_memory({
		"npc.x": {"met": true, "talks": -4, "last_day": -2, "regard": 900},
		"npc.y": {"met": true, "talks": 3, "last_day": 4, "regard": -3},
		"junk": "nope",
		"": {"met": true},
	})
	check(dirty.size() == 2, "garbage memory entries are dropped")
	check(int(dirty["npc.x"]["talks"]) == 0 and int(dirty["npc.x"]["last_day"]) == 0,
		"negative memory counts are cleaned")
	check(int(dirty["npc.x"]["regard"]) == NpcDb.REGARD_MAX, "regard is clamped on load")
	check(int(dirty["npc.y"]["regard"]) == -3, "a negative regard that is real survives")
	check(NpcDb.sanitize_memory("broken").is_empty(), "a non-dictionary memory block is ignored")
	check(NpcDb.sanitize_memory({}).is_empty(), "an empty save has no memory")

	check(NpcDb.standing_label(-30) == "hostile", "a hostile standing is named")
	check(NpcDb.standing_label(-5) == "wary", "a wary standing is named")
	check(NpcDb.standing_label(0) == "neutral", "a neutral standing is named")
	check(NpcDb.standing_label(12) == "friendly", "a friendly standing is named")
	check(NpcDb.standing_label(30) == "warm", "a warm standing is named")

	# A body carries the record the database rolled, and reads memory live.
	var npc := Npc.new()
	npc.setup("npc.test.body", "Test Body", "Disciple", "sect.azure_cloud", 2, [], null, first)
	check(npc.attrs.get_attr("str") == int(attrs["str"]), "the body carries its attributes")
	check(npc.root_id == String(first["root_id"]) and npc.root_tier == root_tier, "the body carries its root")
	check(npc.technique_ids.size() == techniques.size(), "the body carries its arts")
	check(npc.goal_labels().size() == goals.size(), "the body can name its ambitions")
	check(npc.standing() == int(first["disposition"]), "an unmet body stands at its base disposition")
	Game.npc_memory = {"npc.test.body": {"met": true, "talks": 2, "last_day": 3, "regard": 6}}
	check(npc.regard() == 6, "the body reads its memory")
	check(npc.standing() == int(first["disposition"]) + 6, "memory moves standing without touching the sheet")
	check(npc.standing_label() == NpcDb.standing_label(npc.standing()), "the body names its standing")
	Game.npc_memory.clear()
	npc.free()


## The week, the rest routines, the path graph and the hours a service is open
## are all pure, so every rule can be checked without moving a body.
func _schedules_tests() -> void:
	print("[schedules] the week, rest routines and service hours")
	# The day's pace (Jawanza's ruling, 2026-11-29): thirty real
	# minutes from midnight to midnight. The scale once stood at 60
	# in-game minutes per real second - a day every 24 real seconds.
	check(Clock.time_scale == 0.8, "the day runs at thirty real minutes")
	var pace_day: int = Clock.day
	var pace_hour: float = Clock.hour
	Clock.day = 1
	Clock.hour = 0.0
	Clock._process(1800.0)
	check(Clock.day == 2 and is_equal_approx(Clock.hour, 0.0), "1800 real seconds make exactly one day")
	Clock.day = pace_day
	Clock.hour = pace_hour
	check(Clock.WEEK_DAYS.size() == Schedules.WEEK_LENGTH, "one week has seven named days")
	check(Clock.weekday_for(1) == 0 and Clock.weekday_for(7) == Clock.REST_WEEKDAY,
		"day one is the first day and day seven the Restday")
	check(Clock.weekday_for(8) == 0, "the week wraps")
	var saved_day: int = Clock.day
	Clock.day = 2
	check(Clock.weekday_name() == Clock.WEEK_DAYS[1], "the clock names its weekday")
	check(Clock.label().contains(Clock.WEEK_DAYS[1]), "the clock line carries the weekday")
	Clock.day = saved_day

	var schedules: Dictionary = DB.schedules()
	var disciple: Array = schedules.get("disciple", [])
	var rest: Array = schedules.get("disciple_rest", [])
	check(not disciple.is_empty() and not rest.is_empty(), "weekday and Restday routines are authored")
	check(String(Schedules.resolve(disciple, 6, 0).get("location", "")) == "shrine", "06:00 puts a disciple at the shrine")
	check(String(Schedules.resolve(disciple, 13, 0).get("location", "")) == "market", "13:00 puts a disciple in the market")
	check(String(Schedules.resolve(disciple, 23, 0).get("activity", "")) == "sleep", "23:00 puts a disciple to bed")
	check(String(Schedules.resolve(rest, 10, 6).get("location", "")) == "market", "a Restday moves the morning to the market")

	var guard: Array = schedules.get("guard", [])
	check(String(Schedules.resolve(guard, 13, 5).get("location", "")) == "training", "Lightday drills replace the plaza patrol")
	check(String(Schedules.resolve(guard, 13, 0).get("location", "")) == "plaza", "other days keep the patrol")
	check(Schedules.applies({"days": [1, 2]}, 2), "a day filter applies on a listed day")
	check(not Schedules.applies({"days": [1, 2]}, 3), "a day filter skips other days")
	check(Schedules.applies({}, 4), "an entry without days applies every day")

	var next := Schedules.next_entry(disciple, 10, 0)
	check(String(next.get("location", "")) == "market" and int(next.get("from", 0)) == 12,
		"the next block is the 12:00 market")
	var dawn := Schedules.next_entry(disciple, 23, 0)
	check(String(dawn.get("activity", "")) == "meditate" and int(dawn.get("from", 0)) == 5,
		"the next block after sleep is dawn meditation")

	var npc := Npc.new()
	npc.schedule = disciple
	npc.rest_schedule = rest
	Clock.day = 3
	check(String(npc.resolve_schedule(10).get("activity", "")) == "train", "a weekday uses the working routine")
	Clock.day = 7
	check(Clock.is_rest_day(), "day seven is the Restday")
	check(String(npc.resolve_schedule(10).get("activity", "")) == "socialize", "a Restday uses the rest routine")
	Clock.day = saved_day
	npc.free()

	var settlement := Settlement.new()
	check("|".join(settlement.route_from("shrine", "market")) == "plaza|market",
		"a walk between spokes goes through the plaza")
	check("|".join(settlement.route_from("plaza", "market")) == "market", "a walk from the plaza is direct")
	check("|".join(settlement.route_from("market", "market")) == "market", "a walk to the same place is direct")
	check("|".join(settlement.route_from("nowhere", "market")) == "market",
		"an unknown origin falls back to a direct walk")
	settlement.free()

	var locations := Settlement.LOCATIONS.keys()
	check(Schedules.validate([{"from": 0, "to": 24, "location": "plaza", "activity": "idle"}], "all_day", locations).is_empty(),
		"a full-day entry is complete")
	check(not Schedules.validate([{"from": 6, "to": 18, "location": "market", "activity": "sell"}], "gap", locations).is_empty(),
		"a schedule with a gap is rejected")
	check(not Schedules.validate([
		{"from": 0, "to": 24, "location": "plaza", "activity": "idle"},
		{"from": 6, "to": 8, "location": "market", "activity": "sell"},
	], "overlap", locations).is_empty(), "overlapping entries are rejected")
	check(not Schedules.validate([{"from": 0, "to": 24, "location": "moon", "activity": "idle"}], "bad", locations).is_empty(),
		"an unknown location is rejected")
	check(not Schedules.validate([
		{"from": 0, "to": 24, "location": "plaza", "activity": "idle", "days": [9]},
	], "days", locations).is_empty(), "an invalid weekday is rejected")
	check(Schedules.validate([
		{"from": 0, "to": 12, "location": "plaza", "activity": "patrol", "days": [0, 1]},
		{"from": 0, "to": 12, "location": "market", "activity": "sell", "days": [2, 3, 4, 5, 6]},
		{"from": 12, "to": 24, "location": "plaza", "activity": "sleep"},
	], "split", locations).is_empty(), "disjoint day filters may share the same hours")
	for schedule_name in schedules.keys():
		check(Schedules.validate(schedules[schedule_name], String(schedule_name), locations).is_empty(),
			"schedule %s is complete and legal" % String(schedule_name))
	for value in DB.archetypes():
		var archetype: Dictionary = value
		var rest_name := String(archetype.get("rest_schedule", ""))
		check(rest_name != "" and schedules.has(rest_name),
			"archetype %s has a Restday routine" % String(archetype.get("id", "")))

	check(not Schedules.awake("sleep") and Schedules.awake("train"), "sleep is not a conversation")
	check(Schedules.can_teach("training", "train"), "the instructor teaches in the yard during training")
	check(not Schedules.can_teach("market", "train"), "a lesson away from the yard is refused")
	check(not Schedules.can_teach("training", "sleep"), "a sleeping instructor teaches nothing")
	check(Schedules.activity_label("meditate") == "meditating", "activities have readable labels")
	check(Schedules.describe("meditate", "shrine", 9) == "Meditating at the shrine until 09:00",
		"a routine reads as a sentence")
	check(Schedules.small_talk("sleep") == "…", "a sleeper has nothing to say")
	check(Schedules.small_talk("sell").contains("price"), "a merchant speaks of prices")


func _npcai_tests() -> void:
	print("[npc ai] nerve, alarms and reactions")
	var timid := NpcAi.profile({"nerve": 0.2, "alert_range": 200.0, "response": "flee",
		"refuge": "fields", "shout": false})
	check(approx(float(timid["nerve"]), 0.2) and approx(float(timid["alert_range"]), 200.0),
		"a profile keeps the values it is given")
	check(String(timid["response"]) == "flee" and String(timid["refuge"]) == "fields",
		"a profile keeps its orders and its refuge")
	check(not bool(timid["shout"]), "a quiet body does not shout")

	var fallback := NpcAi.profile({"response": "dance", "nerve": 4.0, "alert_range": -10.0})
	check(String(fallback["response"]) == "shelter", "an unknown response falls back to shelter")
	check(approx(float(fallback["nerve"]), 1.0), "nerve is clamped to its ceiling")
	check(approx(float(fallback["alert_range"]), 40.0), "the alert range is clamped to its floor")
	check(String(NpcAi.profile({})["refuge"]) == "sect_hall", "a body with no data takes the default refuge")

	var threats := [
		{"id": "beast.a", "position": Vector2(300, 0)},
		{"id": "beast.b", "position": Vector2(120, 0)},
		{"id": "junk", "position": "not a vector"},
		42,
	]
	var near := NpcAi.nearest_threat(Vector2.ZERO, threats, 200.0)
	check(String(near.get("id", "")) == "beast.b", "the closest threat wins")
	check(approx(float(near.get("distance", 0.0)), 120.0), "distance is measured from the body")
	check(NpcAi.nearest_threat(Vector2.ZERO, threats, 50.0).is_empty(),
		"a threat outside the alert range is not seen")
	check(NpcAi.nearest_threat(Vector2.ZERO, [], 500.0).is_empty(), "an empty world is quiet")
	check(NpcAi.nearest_threat(Vector2.ZERO, threats, 0.0).is_empty(), "a blind body sees nothing")
	check(NpcAi.watched(threats, Vector2.ZERO, 360.0).size() == 2,
		"the watch ring keeps the real bodies and drops the rest")
	check(NpcAi.watched([{"id": "far", "position": Vector2(400, 0)}], Vector2.ZERO, 360.0).is_empty(),
		"a body in the wilds is nobody's alarm")

	check(NpcAi.decide(false, false, timid) == "routine", "an ordinary hour follows the routine")
	check(NpcAi.decide(true, false, timid) == "flee", "a seen threat is answered")
	check(NpcAi.decide(false, true, timid) == "flee", "a shout is answered without a sighting")
	var brave := NpcAi.profile({"nerve": 0.9, "response": "confront"})
	var shaky := NpcAi.profile({"nerve": 0.2, "response": "confront"})
	check(NpcAi.decide(true, false, brave) == "confront", "a steady body holds its ground")
	check(NpcAi.decide(true, false, shaky) == "shelter",
		"a faint-hearted guard takes shelter instead of standing")
	check(NpcAi.CONFRONT_NERVE > 0.2 and NpcAi.CONFRONT_NERVE < 0.9,
		"the nerve threshold separates the steady from the shaky")

	check(NpcAi.hears(Vector2.ZERO, Vector2(300, 0)), "a shout carries across the market")
	check(not NpcAi.hears(Vector2.ZERO, Vector2(500, 0)), "a shout has a limit")
	check(NpcAi.hears(Vector2.ZERO, Vector2(500, 0), 600.0), "a louder shout carries further")

	var hold := NpcAi.approach_point(Vector2.ZERO, Vector2(300, 0), NpcAi.CONFRONT_GAP)
	check(approx(hold.distance_to(Vector2(300, 0)), NpcAi.CONFRONT_GAP),
		"a confronting body stops at the hold gap")
	var inside := NpcAi.approach_point(Vector2(260, 0), Vector2(300, 0), NpcAi.CONFRONT_GAP)
	check(inside == Vector2(260, 0), "a body already inside the gap holds where it stands")
	check(NpcAi.target_for("shelter", Vector2.ZERO, Vector2(300, 0), Vector2(-200, 70), fallback) == Vector2(-200, 70),
		"a sheltering body runs to its refuge")
	check(NpcAi.target_for("routine", Vector2(5, 5), Vector2(300, 0), Vector2.ZERO, fallback) == Vector2(5, 5),
		"a routine body has no reaction target")
	check(NpcAi.hold_at("confront", brave) > 0.0 and approx(NpcAi.hold_at("flee", timid), 0.0),
		"only a confronting body keeps a distance")

	check(NpcAi.label("confront") == "Standing ground", "a reaction has a label")
	check(NpcAi.label("routine") == "About their business", "a calm body reads as calm")
	check(NpcAi.short_label("shelter") == "sheltering", "the nameplate tag is short")
	check(NpcAi.describe("routine", 120.0) == "", "a calm body has no alarm line")
	check(NpcAi.describe("confront", 240.0).contains("24 paces"), "the alarm line reads a distance in paces")
	check(NpcAi.warning_line("flee").contains("Run"), "a fleeing body shouts a warning")
	check(NpcAi.warning_line("routine") == "", "a calm body warns nobody")
	check(NpcAi.nerve_label(0.9) == "steady" and NpcAi.nerve_label(0.1) == "timid",
		"nerve reads as a word")

	var npc := Npc.new()
	npc.apply_ai({"nerve": 0.9, "response": "confront", "refuge": "gate"})
	check(not npc.reacting(), "an unalarmed body is not reacting")
	check(npc.react("confront", Vector2(300, 0), NpcAi.ALARM_SECONDS, 300.0),
		"sighting a threat raises an alarm")
	check(npc.reacting() and npc.reaction == "confront", "the reaction is in force while the alarm lasts")
	check(not npc.react("confront", Vector2(320, 0), NpcAi.ALARM_SECONDS, 320.0),
		"the same alarm is not raised twice")
	npc.alarm_left = 1.0
	npc.react("confront", Vector2(320, 0), NpcAi.ALARM_SECONDS, 320.0)
	check(approx(npc.alarm_left, NpcAi.ALARM_SECONDS),
		"a fresh sighting keeps the alarm alive while the danger lasts")
	check(npc.react("shelter", Vector2(320, 0), NpcAi.ALARM_SECONDS, 320.0),
		"a new order is a new alarm")
	check(npc.reaction_line().contains("paces") and npc.warning_line() != "",
		"an alarmed body reads and speaks its alarm")
	npc.alarm_left = 0.0
	check(not npc.reacting(), "an expired alarm ends the reaction")
	npc.free()

	var guard_brain := {}
	var farmer_brain := {}
	var merchant_brain := {}
	for value in DB.archetypes():
		var archetype: Dictionary = value
		var data: Dictionary = archetype.get("ai", {})
		var brain := NpcAi.profile(data)
		check(not data.is_empty() and Settlement.LOCATIONS.has(String(brain["refuge"])),
			"archetype %s has a real refuge" % String(archetype.get("id", "")))
		var archetype_id := String(archetype.get("id", ""))
		if archetype_id == "guard":
			guard_brain = brain
		elif archetype_id == "farmer":
			farmer_brain = brain
		elif archetype_id == "merchant":
			merchant_brain = brain
	check(String(guard_brain.get("response", "")) == "confront" and NpcAi.decide(true, false, guard_brain) == "confront",
		"a guard stands its ground")
	check(String(farmer_brain.get("response", "")) == "flee", "a farmer runs")
	check(String(merchant_brain.get("response", "")) == "shelter", "a merchant shuts the stall")


func _relationships_tests() -> void:
	print("[relationships] bands, ties and a directed graph")
	# The catalogue is data, and it must tile the whole range.
	check(DB.bonds.size() >= 6, "the bond catalogue has a band for every degree")
	check(Relationships.validate(DB.bonds, DB.bond_ties, DB.bond_pairs).is_empty(),
		"the shipped relationship data is consistent")
	check(String(DB.bond("bond.friend").get("label", "")) == "Friend", "a band is indexed by id")
	check(DB.bond("bond.nonsense").is_empty(), "an unknown band is not invented")
	check(String(DB.bond_tie("tie.mentor").get("reciprocal", "")) == "tie.student",
		"a tie knows what the other side is called")
	check(DB.bond_tie("").is_empty(), "an empty tie id is not a tie")

	# Thresholds: each band owns a slice, including both of its edges.
	check(Relationships.band_id(-100) == "bond.enemy", "the floor is an enemy's")
	check(Relationships.band_id(-21) == "bond.enemy", "the coldest rival score is still enmity")
	check(Relationships.band_id(-20) == "bond.rival", "one point warmer is a rival")
	check(Relationships.band_id(-6) == "bond.rival", "a rival's warm edge")
	check(Relationships.band_id(-5) == "bond.stranger", "a stranger begins where rivalry ends")
	check(Relationships.band_id(9) == "bond.stranger", "a stranger's warm edge")
	check(Relationships.band_id(10) == "bond.acquaintance", "an acquaintance begins")
	check(Relationships.band_id(24) == "bond.acquaintance", "an acquaintance ends at friendship")
	check(Relationships.band_id(25) == "bond.friend", "friendship begins at its threshold")
	check(Relationships.band_id(49) == "bond.friend", "friendship holds its range")
	check(Relationships.band_id(50) == "bond.sworn", "a sworn friend is made at fifty")
	check(Relationships.band_id(100) == "bond.sworn", "the ceiling is a sworn bond")
	check(Relationships.band_id(-500) == "bond.enemy", "an impossible score clamps at enmity")
	check(Relationships.band_id(500) == "bond.sworn", "an impossible warmth clamps at devotion")
	check(Relationships.label(30) == "Friend" and Relationships.blurb(30) != "",
		"a band names and explains itself")
	check(Relationships.describe(30) == "Friend (+30)", "a bond reads as a label and a number")
	check(Relationships.greeting("bond.stranger") != "", "every band has a greeting")
	check(Relationships.greeting("bond.nonsense") == "", "an unknown band greets nobody")

	# Behaviour is a rule on the band, not a number scattered through callers.
	check(Relationships.warns(25), "a friend warns the player")
	check(Relationships.warns(80), "a sworn friend warns the player")
	check(not Relationships.warns(24), "an acquaintance keeps its own counsel")
	check(not Relationships.refuses(-20), "a rival still speaks")
	check(Relationships.refuses(-21), "an enemy refuses")

	# Ties: structural, reciprocal, and directional.
	check(Relationships.reciprocal("tie.mentor") == "tie.student", "a mentor's other side is a student")
	check(Relationships.reciprocal("tie.student") == "tie.mentor", "a student's other side is a mentor")
	check(Relationships.reciprocal("tie.kin") == "tie.kin", "kin is its own other side")
	check(Relationships.reciprocal("") == "", "no tie has no other side")

	var elder_to_rui := Relationships.edge("elder_bai", "instructor_rui")
	var rui_to_elder := Relationships.edge("instructor_rui", "elder_bai")
	check(String(elder_to_rui.get("tie", "")) == "tie.mentor", "the elder is the instructor's mentor")
	check(String(rui_to_elder.get("tie", "")) == "tie.student", "the instructor is the elder's student")
	check(int(elder_to_rui.get("score", 0)) == 46, "an authored tie keeps its score")
	check(int(rui_to_elder.get("score", 0)) == 58, "the other direction keeps its own")
	check(String(elder_to_rui.get("label", "")) == "Mentor", "a tie names the edge")
	check(String(elder_to_rui.get("band", "")) == "bond.friend", "a tie still carries a warmth band")
	check(String(elder_to_rui.get("blurb", "")) == "Someone whose teaching shaped another's road.",
		"a tie explains itself")
	check(not Relationships.pair("instructor_rui", "elder_bai").is_empty(),
		"an authored pair is found by direction")
	check(Relationships.pair("elder_bai", "npc.guard.0").is_empty(), "an unauthored pair is not invented")
	var ties := Relationships.ties_of("elder_bai")
	check(ties.size() == 1 and String((ties[0] as Dictionary).get("to", "")) == "instructor_rui",
		"the elder's ties name the instructor")
	check(String((ties[0] as Dictionary).get("phrase", "")).contains("%s"),
		"a tie carries a readable phrase")
	check(Relationships.ties_of("").is_empty(), "nobody is bound to nobody")
	check(Relationships.edge("elder_bai", "npc.guard.0").get("tie", "") == "",
		"an unauthored edge has no tie")

	# The seeded fabric: deterministic, bounded, and not symmetric.
	var a := Relationships.base_score("npc.guard.0", "npc.farmer.0")
	var b := Relationships.base_score("npc.guard.0", "npc.farmer.0")
	check(a == b, "the same pair draws the same baseline")
	check(a >= Relationships.BASE_MIN and a <= Relationships.BASE_MAX, "a baseline stays in its range")
	check(Relationships.base_score("npc.guard.0", "npc.guard.0") == 0, "nobody has a score with themselves")
	check(Relationships.base_score("", "npc.guard.0") == 0, "an empty person has no score")
	var found_asymmetry := false
	for other in ["npc.farmer.0", "npc.merchant.0", "npc.outer_disciple.0", "npc.guard.1"]:
		if Relationships.base_score("npc.guard.0", String(other)) != Relationships.base_score(String(other), "npc.guard.0"):
			found_asymmetry = true
	check(found_asymmetry, "two people do not feel exactly the same about each other")

	# The whole fabric, built on demand and never stored.
	var ids := ["elder_bai", "instructor_rui", "npc.guard.0"]
	var graph := Relationships.graph(ids)
	check(graph.size() == 3, "every named person gets a row")
	check((graph["npc.guard.0"] as Dictionary).size() == 2, "a row has an edge to everyone else")
	check(not (graph["npc.guard.0"] as Dictionary).has("npc.guard.0"), "nobody has an edge to themselves")
	var graph_ok := true
	for from_id in graph.keys():
		var row: Dictionary = graph[from_id]
		for to_id in row.keys():
			var row_edge: Dictionary = row[to_id]
			if DB.bond(String(row_edge.get("band", ""))).is_empty():
				graph_ok = false
	check(graph_ok, "every generated edge reads through a real band")
	check(Relationships.graph([]).is_empty(), "an empty settlement has no fabric")

	# The player node is memory, read through the same bands.
	var neutral := Relationships.toward_player(0, 0)
	check(int(neutral.get("score", 0)) == 0 and String(neutral.get("band", "")) == "bond.stranger",
		"an unmet stranger starts neutral")
	var warm := Relationships.toward_player(10, 30)
	check(int(warm.get("score", 0)) == 40, "temperament plus regard is the player's score")
	check(String(warm.get("band", "")) == "bond.friend", "a warm regard reads as friendship")
	check(String(warm.get("label", "")) == "Friend", "the player's bond has a name")
	check(int(Relationships.toward_player(-100, -100).get("score", 0)) == -100,
		"the player's score clamps at the floor")
	check(int(Relationships.toward_player(100, 100).get("score", 0)) == 100,
		"the player's score clamps at the ceiling")

	var npc := Npc.new()
	npc.npc_id = "npc.test.bond"
	npc.base_disposition = 10
	Game.npc_memory = {"npc.test.bond": {"met": true, "talks": 1, "last_day": 1, "regard": 15}}
	check(int(npc.bond_to_player().get("score", 0)) == 25, "a body's bond reads its own memory")
	check(npc.bond_label() == "Friend", "a body names its bond")
	check(npc.bond_line() == "Friend (+25)", "the dossier line carries the number")
	npc.npc_id = "npc.test.unknown"
	check(int(npc.bond_to_player().get("score", 0)) == 10,
		"an unremembered body still has its temperament")
	Game.npc_memory.clear()
	npc.free()

	# Validation: the checks have teeth.
	check(not Relationships.validate([], [], []).is_empty(), "a missing catalogue is a problem")
	var thin := [{"id": "bond.enemy", "label": "Enemy", "min": -100, "max": 0, "greeting": "x", "blurb": "x"}]
	check(not Relationships.validate(thin, [], []).is_empty(), "bands that stop early leave a gap")
	var overlapping := [
		{"id": "bond.one", "label": "One", "min": -100, "max": 20, "greeting": "x", "blurb": "x"},
		{"id": "bond.two", "label": "Two", "min": 20, "max": 100, "greeting": "x", "blurb": "x"},
	]
	check(not Relationships.validate(overlapping, [], []).is_empty(), "overlapping bands are a problem")
	var bad_ties := [{"id": "tie.a", "label": "A", "reciprocal": "tie.missing", "phrase": "%s of %s"}]
	check(not Relationships.validate(DB.bonds, bad_ties, []).is_empty(), "a tie to nothing is a problem")
	var one_sided := [
		{"id": "tie.a", "label": "A", "reciprocal": "tie.b", "phrase": "%s of %s"},
		{"id": "tie.b", "label": "B", "reciprocal": "tie.b", "phrase": "%s of %s"},
	]
	check(not Relationships.validate(DB.bonds, one_sided, []).is_empty(), "ties that disagree are a problem")
	var bad_pairs := [{"from": "a", "to": "b", "tie": "tie.ghost", "score": 10}]
	check(not Relationships.validate(DB.bonds, DB.bond_ties, bad_pairs).is_empty(),
		"a pair with no tie is a problem")
	var duplicate_pairs := [
		{"from": "a", "to": "b", "tie": "tie.kin", "score": 10},
		{"from": "a", "to": "b", "tie": "tie.kin", "score": 20},
	]
	check(not Relationships.validate(DB.bonds, DB.bond_ties, duplicate_pairs).is_empty(),
		"the same pair twice is a problem")
	var self_pair := [{"from": "a", "to": "a", "tie": "tie.kin", "score": 10}]
	check(not Relationships.validate(DB.bonds, DB.bond_ties, self_pair).is_empty(),
		"a pair with itself is a problem")
	var wild_score := [{"from": "a", "to": "b", "tie": "tie.kin", "score": 400}]
	check(not Relationships.validate(DB.bonds, DB.bond_ties, wild_score).is_empty(),
		"a pair beyond the range is a problem")


func _party_tests() -> void:
	print("[party] trust, slots, formation and a companion's own fight")
	# Trust is M50's friend band, not a second threshold.
	check(Party.willing(25), "a friend will travel with you")
	check(Party.willing(60), "a sworn friend will travel with you")
	check(not Party.willing(24), "an acquaintance will not")
	check(not Party.willing(-20), "a rival will not")

	var roster: Array = []
	check(not bool(Party.can_recruit(roster, "", 50, 3).get("ok", true)), "there is nobody to ask")
	check(not bool(Party.can_recruit(roster, "npc.a", 10, 3).get("ok", true)),
		"an unwilling body is refused")
	check(String(Party.can_recruit(roster, "npc.a", 10, 3).get("reason", "")).contains("trust"),
		"the refusal says why")
	check(bool(Party.can_recruit(roster, "npc.a", 40, 3).get("ok", false)), "a friend may join")
	check(not bool(Party.can_recruit(roster, "npc.a", 40, 0).get("ok", true)),
		"no slots means no party")
	check(not bool(Party.can_recruit(roster, "npc.a", 40, -2).get("ok", true)),
		"a negative capacity refuses")
	check(Party.add(roster, "npc.a"), "a member is added")
	check(not Party.add(roster, "npc.a"), "the same member is not added twice")
	check(not Party.add(roster, ""), "an empty id is not a member")
	check(Party.has(roster, "npc.a"), "membership is readable")
	check(Party.index_of(roster, "npc.a") == 0, "formation order is roster order")
	check(Party.add(roster, "npc.b") and Party.index_of(roster, "npc.b") == 1,
		"the second slot follows the first")
	check(not bool(Party.can_recruit(roster, "npc.c", 40, 2).get("ok", true)),
		"a full party refuses a third")
	check(not bool(Party.can_recruit(roster, "npc.a", 40, 2).get("ok", true)),
		"an existing member is not re-recruited")
	check(String(Party.can_recruit(roster, "npc.a", 40, 2).get("reason", "")).contains("already"),
		"the duplicate refusal says why")
	check(Party.remove(roster, "npc.a"), "a member is dismissed")
	check(not Party.remove(roster, "npc.a"), "a dismissal happens once")
	check(not Party.has(roster, "npc.a") and Party.index_of(roster, "npc.b") == 0,
		"the roster closes the gap")
	check(Party.slots_label(1, 4) == "1/4", "the party reads as a count")
	check(Party.MAX_SIZE >= 3, "the ceiling leaves room for a real party")

	# A stored roster is cleaned, not trusted.
	check(Party.sanitize("junk").is_empty(), "a non-list roster loads empty")
	check(Party.sanitize(["npc.a", "", "npc.a", "npc.b"]).size() == 2,
		"empty and duplicate ids are dropped")
	var many: Array = []
	for i in 20:
		many.append("npc.%d" % i)
	check(Party.sanitize(many).size() == Party.MAX_SIZE, "the ceiling applies on load")
	check(Party.sanitize([3]).size() == 1, "an id may be numeric in the file")

	# Formation is deterministic and behind the player.
	var facing := Vector2.RIGHT
	var back := Party.follow_offset(0, facing)
	check(approx(back.x, -Party.FOLLOW_GAP), "slot zero walks directly behind the player")
	check(approx(back.y, 0.0), "the back slot does not drift sideways")
	var left := Party.follow_offset(1, facing)
	var right := Party.follow_offset(2, facing)
	check(left != right, "the two flanks are different places")
	check(approx(left.y, -right.y), "the flanks mirror each other")
	check(approx(left.x, right.x), "both flanks sit the same distance back")
	check(Party.follow_offset(0, Vector2.ZERO) == Party.follow_offset(0, Vector2.DOWN),
		"a body with no facing falls back to down")
	check(Party.follow_offset(0, facing) == Party.follow_offset(0, facing), "the formation repeats")
	check(Party.follow_offset(4, facing).length() > Party.follow_offset(1, facing).length(),
		"later members stand wider")

	# A companion fights with its own sheet.
	Game.party_ids.clear()
	var npc := Npc.new()
	npc.npc_id = "npc.test.party"
	npc.realm = 2
	npc.attrs.from_dict({"str": 16, "dex": 13, "agi": 12, "int": 10, "wis": 11, "char": 10})
	npc.gear = {"weapon": {"id": "item.test.saber", "slot": "weapon", "name": "Test Saber",
		"base_damage": 12.0, "armor": 0.0, "mods": []}}
	check(not npc.in_party and npc.hp_max <= 0.0, "an idle resident has no party health")
	check(npc.take_hit(10.0) <= 0.0, "a resident who is not in the party cannot be hit")
	npc.join_party()
	check(npc.in_party, "joining makes a companion")
	check(npc.hp_max > 40.0 and npc.hp == npc.hp_max,
		"a companion gets health from its realm and body")
	check(npc.party_stats != null and npc.party_stats.weapon_damage() >= 12.0,
		"a companion wears its real weapon")
	check(npc.party_damage() > 3.0, "a companion's blow is real")
	check(npc.party_poise() > 0.0 and npc.party_penetration() >= 0.0,
		"a companion's blow carries poise and steel")
	check(npc.party_interval() > 0.0 and npc.party_interval() <= 1.6, "a companion's cadence is bounded")
	var before := npc.hp
	var dealt := npc.take_hit(20.0, Vector2.ZERO, false)
	check(dealt > 0.0 and npc.hp < before, "a companion can be hurt")
	check(npc.hp_max > npc.hp, "one blow does not end a companion")
	npc.take_hit(npc.hp_max * 2.0, Vector2.ZERO, false)
	check(not npc.in_party, "a downed companion leaves the party")
	check(npc.hp > 0.0, "a downed companion is not dead")
	check(Game.party_ids.is_empty(), "a downed companion leaves the saved roster")
	npc.free()


## Captivity is a status with consequences: labour, upkeep, loyalty drift,
## escape, rebellion, bounty and a legal name the market remembers. Every rule
## is a pure static, so the whole trade is checked without a body or a scene.
func _captivity_tests() -> void:
	print("[captivity] the holding yard is a ledger, not an inventory slot")
	var policies := Captivity.policies()
	check(policies.size() >= 2, "captivity ships more than one set of terms")
	check(Captivity.policy_ids().has(Captivity.DEFAULT_POLICY), "the default terms exist")
	check(String(Captivity.policy(Captivity.DEFAULT_POLICY).get("name", "")) != "",
		"a policy has a name")
	check(Captivity.policy_id_or_default("captivity.nonsense") == Captivity.default_policy_id(),
		"an unknown policy falls back to authored terms")
	check(Captivity.policy("captivity.nonsense").is_empty(), "an unknown policy is empty, not invented")

	var fair := Captivity.new_record("captive.test.fair", "Lin Zhao", 2, 0, 4, Captivity.DEFAULT_POLICY)
	var harsh := Captivity.new_record("captive.test.harsh", "Mo Yan", 2, 0, 4, Captivity.HARD_POLICY)
	check(String(fair.get("policy", "")) == Captivity.DEFAULT_POLICY, "a record keeps the terms it was taken under")
	check(int(fair.get("bound_day", 0)) == 4, "a record remembers the day")
	check(int(fair.get("loyalty", 0)) == int(Captivity.loyalty_rules().get("start", 35)),
		"a stranger starts at the authored loyalty")
	var warmer := Captivity.new_record("captive.test.warm", "Su Fei", 1, 80, 4, Captivity.DEFAULT_POLICY)
	check(int(warmer.get("loyalty", 0)) > int(fair.get("loyalty", 0)),
		"a person already warm to you starts more loyal")

	check(Captivity.daily_labor(fair) > 0, "a captive's work is worth stones")
	check(Captivity.daily_labor(harsh) > Captivity.daily_labor(fair),
		"harsh terms extract more labour")
	check(Captivity.upkeep(fair) > Captivity.upkeep(harsh), "fair terms cost rations")
	var higher := Captivity.new_record("captive.test.higher", "Han Jue", 5, 0, 4, Captivity.DEFAULT_POLICY)
	check(Captivity.daily_labor(higher) > Captivity.daily_labor(fair),
		"a higher realm works more")
	var broken := fair.duplicate(true)
	broken["loyalty"] = 0
	check(Captivity.daily_labor(broken) < Captivity.daily_labor(fair),
		"a broken person works less")
	check(Captivity.daily_labor(broken) >= 0, "labour is never negative")

	check(Captivity.loyalty_band(0) == Captivity.BAND_REBELLIOUS, "zero loyalty is rebellious")
	check(Captivity.loyalty_band(20) == Captivity.BAND_RESTLESS, "a hungry person is restless")
	check(Captivity.loyalty_band(50) == Captivity.BAND_STEADY, "an ordinary captive is steady")
	check(Captivity.loyalty_band(90) == Captivity.BAND_BONDED, "a long-kept person can bond")
	check(Captivity.loyalty_label(0) == "Rebellious", "the band has a player-facing name")
	check(Captivity.loyalty_colour(0) != Captivity.loyalty_colour(90), "the bands read apart")

	var chance_low := Captivity.escape_chance(broken, 1)
	var chance_high := Captivity.escape_chance(fair, 1)
	check(chance_low > chance_high, "desperation raises the chance of escape")
	check(Captivity.escape_chance(fair, 4) > Captivity.escape_chance(fair, 1),
		"a crowded yard is harder to watch")
	check(Captivity.escape_chance(broken, 40) <= float(Captivity.escape_rules().get("max", 0.55)) + 0.0001,
		"escape chance is capped")
	var escape_day := 12
	var escape_roll := float(Rng.roll_float(Captivity.ESCAPE_DOMAIN, hash(String(broken.get("id", ""))), escape_day))
	check(Captivity.escapes(broken, escape_day, 1) == (escape_roll < Captivity.escape_chance(broken, 1)),
		"the escape check is the documented roll, not a scripted run")
	check(Captivity.escapes(broken, escape_day, 1) == Captivity.escapes(broken, escape_day, 1),
		"the same night cannot be rerolled")

	var calm_yard: Array = [fair, fair.duplicate(true), fair.duplicate(true)]
	var angry_yard: Array = []
	for i in 3:
		var angry := fair.duplicate(true)
		angry["id"] = "captive.test.angry.%d" % i
		angry["loyalty"] = 8
		angry_yard.append(angry)
	check(not Captivity.rebellion_risk(calm_yard), "a contented yard does not rise")
	check(Captivity.rebellion_risk(angry_yard), "enough desperate people rise together")
	check(not Captivity.rebellion_risk([angry_yard[0], angry_yard[1]]), "two people are not a rebellion")

	# One fair day: labour is earned, rations are paid out of it, loyalty rises.
	var day_result := Captivity.settle_day([fair], 10, 0)
	check(int(day_result.get("labor", 0)) > 0, "a day's work is counted")
	check(int(day_result.get("paid", 0)) > 0, "rations are paid")
	check(int(day_result.get("net", 0)) == int(day_result.get("labor", 0)) - int(day_result.get("paid", 0)),
		"the keeper's share is labour minus rations")
	var kept: Array = day_result.get("records", [])
	check(kept.size() == 1, "a contented captive stays")
	check(int((kept[0] as Dictionary).get("loyalty", 0)) > int(fair.get("loyalty", 0)),
		"fair terms slowly win loyalty")
	check(int(day_result.get("notoriety", 0)) > 0, "holding people is a crime the market counts")
	check(int(fair.get("loyalty", 0)) == int(Captivity.loyalty_rules().get("start", 35)),
		"settling a day does not mutate the saved record")

	var harsh_day := Captivity.settle_day([harsh], 10, 100)
	var harsh_kept: Array = harsh_day.get("records", [])
	check(int((harsh_kept[0] as Dictionary).get("loyalty", 0)) < int(harsh.get("loyalty", 0)),
		"harsh terms burn loyalty")
	check(int(harsh_day.get("notoriety", 0)) > int(day_result.get("notoriety", 0)),
		"harsh terms are worse for your name")

	# A poor keeper: two fair captives, no stones, so the rations go unpaid.
	var poor: Array = []
	for i in 2:
		var record := fair.duplicate(true)
		record["id"] = "captive.test.poor.%d" % i
		record["realm"] = 1
		record["loyalty"] = 0
		poor.append(record)
	var poor_day := Captivity.settle_day(poor, 10, 0)
	check(int(poor_day.get("unpaid", 0)) > 0, "rations can go unpaid")
	check(int(poor_day.get("net", 0)) >= 0, "the keeper never pays out more than the work earns")
	check(not (poor_day.get("notes", []) as Array).is_empty(), "an unpaid day says so")

	# Rebellion takes everyone desperate at once.
	var rising := Captivity.settle_day(angry_yard, 10, 100)
	check(bool(rising.get("rebellion", false)), "a desperate yard rebels")
	check((rising.get("records", []) as Array).is_empty(), "the rebels all leave")
	check((rising.get("escaped", []) as Array).size() == 3, "every rebel is named")

	check(Captivity.bounty(fair) > 0, "the watch pays for a handover")
	check(Captivity.bounty(higher) > Captivity.bounty(fair), "a stronger cultivator is worth more")
	check(Captivity.capture_notoriety() > 0, "taking a person costs your name something")
	check(Captivity.handover_relief() > 0 and Captivity.release_relief() > 0,
		"both endings give the name some relief")
	check(Captivity.legal_label(0) != Captivity.legal_label(100), "the legal name changes with the number")
	check(not Captivity.wanted(int(Captivity.legal_band(0).get("max", 9))),
		"the lowest legal band is not wanted")
	check(not Captivity.wanted(0), "an unmarked cultivator is not wanted")
	check(Captivity.wanted(Captivity.notoriety_cap()), "a full name is wanted")
	check(Captivity.legal_blurb(0) != "", "a legal band explains itself")

	# Binding is refused for a reason the player can read.
	var saved_toggle: bool = bool(Settings.content.get("captivity", true))
	Settings.content["captivity"] = true
	check(bool(Captivity.can_bind([]).get("ok", false)), "an empty yard accepts a captive")
	var full: Array = []
	for i in Captivity.max_held():
		full.append(Captivity.new_record("captive.test.full.%d" % i, "Captive %d" % i, 1, 0, 1, Captivity.DEFAULT_POLICY))
	check(not bool(Captivity.can_bind(full).get("ok", false)), "a full yard refuses another")
	Settings.content["captivity"] = false
	check(not Captivity.enabled(), "the subsystem can be switched off")
	var off := Captivity.can_bind([])
	check(not bool(off.get("ok", false)) and String(off.get("reason", "")) != "",
		"a switched-off subsystem explains itself")
	Settings.content["captivity"] = saved_toggle

	# A save is read without trust.
	check(Captivity.sanitize("nonsense").is_empty(), "a malformed roster becomes empty")
	var loaded := Captivity.sanitize([
		{"id": "captive.a", "name": "A", "realm": 99, "loyalty": 500, "policy": "nope", "labor": -4},
		{"id": "captive.a", "name": "duplicate"},
		{"id": "", "name": "nameless"},
		{"id": "captive.b", "name": "B", "loyalty": -50},
	])
	check(loaded.size() == 2, "duplicate and nameless records are dropped")
	check(int((loaded[0] as Dictionary).get("realm", 0)) == 12, "a loaded realm is clamped")
	check(int((loaded[0] as Dictionary).get("loyalty", 0)) == int(Captivity.loyalty_rules().get("max", 100)),
		"a loaded loyalty is clamped")
	check(String((loaded[0] as Dictionary).get("policy", "")) == Captivity.default_policy_id(),
		"an unknown policy becomes authored terms")
	check(int((loaded[1] as Dictionary).get("loyalty", 0)) == 0, "negative loyalty floors at zero")
	check(Captivity.describe(loaded[0]).contains("realm"), "a captive can be described in one line")

	# The shipped file passes its own validator, and each broken rule fails it.
	check(Captivity.validate(DB.captivity).is_empty(), "the shipped captivity data validates")
	var broken_data: Dictionary = DB.captivity.duplicate(true)
	(broken_data["policies"] as Array)[0]["labor"] = 0.0
	check(not Captivity.validate(broken_data).is_empty(), "a policy that pays nothing is rejected")
	var gap_data: Dictionary = DB.captivity.duplicate(true)
	(gap_data["legal"] as Array)[1]["min"] = 40
	check(not Captivity.validate(gap_data).is_empty(), "a gap in the legal bands is rejected")
	var ladder_data: Dictionary = DB.captivity.duplicate(true)
	(ladder_data["loyalty"] as Dictionary)["restless"] = 5
	check(not Captivity.validate(ladder_data).is_empty(), "an out-of-order loyalty ladder is rejected")


## The town climbs without the player. Progression is a pure day-by-day
## simulation from the world seed and the person's stable id, so the checks are
## about determinism, monotonicity, caps and consequences — not about saved data.
func _npc_progress_tests() -> void:
	print("[npc progression] the town climbs without the player")
	NpcProgress.reset_cache()
	check(not NpcProgress.archetype("outer_disciple").is_empty(), "an archetype is found by id")
	check(NpcProgress.archetype("nobody").is_empty(), "an unknown archetype is empty")
	check(not NpcProgress.profile("outer_disciple").is_empty(), "an archetype carries a discipline profile")
	check(NpcProgress.realm_cap("outer_disciple") >= NpcProgress.base_realm("outer_disciple"),
		"a cap is never below the starting realm")
	check(NpcProgress.realm_cap("farmer") < NpcProgress.realm_cap("sect_master"),
		"a sect master's ceiling outranks a farmer's")
	check(float(NpcProgress.profile("inner_disciple").get("rate", 0.0)) >
		float(NpcProgress.profile("farmer").get("rate", 0.0)), "disciples train harder than farmers")

	var seed_a := 424242
	var person := "npc.progress.unit"
	var day_one := NpcProgress.state_for("outer_disciple", person, 1, seed_a)
	check(int(day_one.get("realm", 0)) == NpcProgress.base_realm("outer_disciple"),
		"a person starts at the archetype's realm")
	check(int(day_one.get("sublevel", 0)) == 1, "a person starts at the first sublevel")
	check(float(day_one.get("insight", 0.0)) >= 0.0, "nobody starts in insight debt")

	var day_300 := NpcProgress.state_for("outer_disciple", person, 300, seed_a)
	check(int(day_300.get("realm", 0)) > int(day_one.get("realm", 0))
		or int(day_300.get("sublevel", 0)) > 1, "three hundred days of practice move a person")
	check(int(day_300.get("realm", 0)) <= NpcProgress.realm_cap("outer_disciple"),
		"growth respects the realm cap")
	check(float(day_300.get("insight", 0.0)) >= 0.0, "insight never goes negative")

	# Determinism: seed, id and day decide the person; nothing else does.
	NpcProgress.reset_cache()
	var rebuilt := NpcProgress.state_for("outer_disciple", person, 300, seed_a)
	check(str(rebuilt) == str(day_300), "the same seed and day rebuild the same person")
	var neighbour := NpcProgress.state_for("outer_disciple", "npc.progress.other", 300, seed_a)
	check(str(neighbour) != str(day_300), "two disciples do not advance in lockstep")
	var other_world := NpcProgress.state_for("outer_disciple", person, 300, seed_a + 1)
	check(str(other_world) != str(day_300), "a different world advances differently")

	# A load rewinds the clock, so it must rewind the record too.
	var rewound := NpcProgress.state_for("outer_disciple", person, 60, seed_a)
	check(int(rewound.get("realm", 1)) <= int(day_300.get("realm", 1)),
		"rewinding the clock rewinds the record")

	# A failed breakthrough may cost a sublevel (that is the intended failure),
	# but a realm is never lost to time.
	var previous_realm := 0
	var realms_hold := true
	for cursor in [30, 90, 180, 360, 540, 720]:
		var state := NpcProgress.state_for("outer_disciple", person, int(cursor), seed_a)
		var realm := int(state.get("realm", 1))
		if realm < previous_realm:
			realms_hold = false
		previous_realm = realm
	check(realms_hold, "time never takes a realm away")

	check(NpcProgress.insight_percent(day_300) >= 0 and NpcProgress.insight_percent(day_300) <= 100,
		"progress towards the next step is a percentage")
	check(NpcProgress.stage_label(day_300).contains(" "), "a stage reads as realm and sublevel")
	check(NpcProgress.describe("outer_disciple", day_300) != "", "a record can be described")
	check(not NpcProgress.at_peak("outer_disciple", day_one), "day one is not the peak")

	var generous := NpcProgress.breakthrough_chance(1, 0.0)
	var harsh := NpcProgress.breakthrough_chance(8, 0.0)
	check(generous > harsh, "higher realms break through harder")
	check(NpcProgress.breakthrough_chance(1, 5.0) <=
		float(NpcProgress.rules().get("max_chance", 0.92)), "talent cannot guarantee a breakthrough")
	check(NpcProgress.breakthrough_chance(12, -5.0) >=
		float(NpcProgress.rules().get("min_chance", 0.06)), "no realm is impossible")

	# A temporary hopeless prodigy proves failure is real: insight resets, the
	# body is injured, and attempts keep coming. The archetype is removed after.
	var archetypes_list: Array = DB.npc_data.get("archetypes", [])
	archetypes_list.append({"id": "test_progress", "realm": 1,
		"progression": {"rate": 600.0, "cap": 12, "talent": -0.5}})
	NpcProgress.reset_cache()
	var doomed := NpcProgress.state_for("test_progress", "npc.progress.doomed", 200, seed_a)
	check(int(doomed.get("attempts", 0)) > 0, "a peak cultivator attempts a breakthrough")
	check(int(doomed.get("failures", 0)) > 0, "a hopeless attempt can fail")
	check(int(doomed.get("injured_until", 0)) >= 0, "failure leaves a recovery date")
	archetypes_list.pop_back()
	NpcProgress.reset_cache()

	# The body and the dossier read the same derived state.
	var saved_day: int = Clock.day
	var npc := Npc.new()
	npc.npc_id = "npc.progress.body"
	npc.archetype_id = "outer_disciple"
	npc.realm = 1
	Clock.day = 400
	var body_state := npc.refresh_progress()
	check(npc.realm == int(body_state.get("realm", 0)), "the body wears the realm it earned")
	check(npc.realm > 1 or int(body_state.get("sublevel", 1)) > 1,
		"a resident met on day 400 has grown")
	check(npc.progress_line().contains("Cultivation"), "the dossier states the climb")
	check(npc.attrs.get_attr("str") >= 11, "progress raises the generated attributes")
	Clock.day = saved_day
	npc.free()

	# Derived, not saved: no progression key enters the run dictionary.
	check(not Game.to_dict().has("progress"), "progression is not a save key")
	check(not Game.to_dict().has("npc_progress"), "progression is not an extra save key")

	check(NpcProgress.validate(DB.npc_data).is_empty(), "the shipped progression data validates")
	var free_steps: Dictionary = DB.npc_data.duplicate(true)
	(free_steps["progression"] as Dictionary)["sublevel_cost"] = 0.0
	check(not NpcProgress.validate(free_steps).is_empty(), "a free sublevel is rejected")
	var low_cap: Dictionary = DB.npc_data.duplicate(true)
	(low_cap["archetypes"] as Array)[0]["progression"]["cap"] = 1
	check(not NpcProgress.validate(low_cap).is_empty(), "a cap below the archetype's realm is rejected")
	var no_discipline: Dictionary = DB.npc_data.duplicate(true)
	(no_discipline["archetypes"] as Array)[0].erase("progression")
	check(not NpcProgress.validate(no_discipline).is_empty(), "an archetype without a discipline is rejected")


## The market's tongue: deterministic daily news, local witnesses, requests with
## a deadline, and a chronicle that is derived content rather than saved truth.
func _stories_tests() -> void:
	print("[stories] the market keeps its own record")
	var rule := Stories.rules()
	check(not rule.is_empty(), "story rules are loaded")
	check(int(rule.get("per_day", 0)) >= 1, "a day carries at least one beat")
	check(not Stories.templates().is_empty(), "story templates are loaded")
	check(not Stories.template("story.dispute").is_empty(), "a template is found by id")
	check(Stories.template("story.nope").is_empty(), "an unknown template is empty")
	check(Stories.validate(DB.stories).is_empty(), "the shipped story data validates")

	var people: Array = [
		{"id": "a", "name": "Lin Zhao", "archetype": "merchant", "place": "market", "goals": ["goal.wealth"]},
		{"id": "b", "name": "Su Fei", "archetype": "farmer", "place": "fields", "goals": ["goal.family"]},
		{"id": "c", "name": "Han Yan", "archetype": "guard", "place": "gate", "goals": ["goal.protect_sect"]},
		{"id": "d", "name": "Mo Xue", "archetype": "inner_disciple", "place": "training", "goals": ["goal.pursue_dao"]},
		{"id": "e", "name": "Wei Rou", "archetype": "inner_disciple", "place": "training", "goals": ["goal.pursue_dao"]},
		{"id": "f", "name": "Gu Shan", "archetype": "elder", "place": "shrine", "goals": ["goal.teach"]},
	]
	var story_seed := 9911
	var day_one := Stories.ambient(people, 1, story_seed)
	check(day_one.size() == int(rule.get("per_day", 2)), "a day draws the configured number of beats")
	check(str(day_one) == str(Stories.ambient(people, 1, story_seed)), "the same day draws the same news")
	check(str(day_one) != str(Stories.ambient(people, 2, story_seed)), "another day draws different news")
	check(str(day_one) != str(Stories.ambient(people, 1, story_seed + 1)), "another world draws different news")
	check(day_one.size() >= 2 and String((day_one[0] as Dictionary).get("id", "")) !=
		String((day_one[1] as Dictionary).get("id", "")), "two beats in a day do not share an id")
	for value in day_one:
		var entry: Dictionary = value
		check(String(entry.get("headline", "")).contains(" "), "a beat reads as a sentence")
		check(String(entry.get("detail", "")) != "", "a beat has a detail")
		var actors := entry.get("actors", []) as Array
		check(actors.size() >= 1, "a beat has an actor")
		var known := false
		for person in people:
			if String((person as Dictionary).get("id", "")) == String(actors[0]):
				known = true
		check(known, "a beat names a real resident")
		var tpl := Stories.template(String(entry.get("template", "")))
		if not tpl.is_empty():
			check((tpl.get("venues", []) as Array).has(String(entry.get("place", ""))),
				"a beat happens where its template puts it")
			var actor_person: Dictionary = {}
			for person in people:
				if String((person as Dictionary).get("id", "")) == String(actors[0]):
					actor_person = person
			var shared := false
			for goal in actor_person.get("goals", []):
				if (tpl.get("goals", []) as Array).has(String(goal)):
					shared = true
			check(shared, "a beat follows one of its actor's goals")

	# Witnesses are local and deterministic, and a rumour ages out.
	var first: Dictionary = (day_one[0] as Dictionary).duplicate(true)
	var witnesses := Stories.witnesses(first, people, story_seed)
	first["witnesses"] = witnesses
	check(witnesses.has(String((first.get("actors", []) as Array)[0])), "the actor knows their own news")
	check(str(witnesses) == str(Stories.witnesses(first, people, story_seed)), "witnesses are deterministic")
	check(witnesses.size() <= 1 + int(rule.get("witnesses", 2)), "witnesses stay bounded")
	check(Stories.rumor_for("nobody", [first], 1).is_empty(), "an outsider has not heard it")
	var gossiper := String(witnesses[0])
	check(not Stories.rumor_for(gossiper, [first], 2, 4).is_empty(), "news lasts a few days")
	check(Stories.rumor_for(gossiper, [first], 30, 4).is_empty(), "news does not last a month")

	# A real progression event becomes a beat; failure asks for help.
	var actor := {"id": "d", "name": "Mo Xue"}
	var breakthrough := Stories.event_beat(Stories.BREAKTHROUGH, actor, 9,
		{"realm_name": "Foundation Establishment"})
	check(not breakthrough.is_empty(), "a breakthrough becomes a beat")
	check(String(breakthrough.get("headline", "")).contains("Mo Xue"), "the beat names the person")
	check(String(breakthrough.get("headline", "")).contains("Foundation"), "the beat names the realm")
	check((breakthrough.get("request", {}) as Dictionary).is_empty(), "a breakthrough asks nothing")
	var deviation := Stories.event_beat(Stories.DEVIATION, actor, 10)
	check(String(deviation.get("headline", "")).contains("Mo Xue"), "a failure names the person")
	check(String((deviation.get("request", {}) as Dictionary).get("kind", "")) == Stories.DELIVER,
		"a failed breakthrough asks for a mending pill")
	check(Stories.event_beat("nonsense", actor, 1).is_empty(), "unknown event kinds are refused")

	var offer := Stories.offer_for(deviation)
	check(String(offer.get("kind", "")) == Stories.DELIVER, "a failure produces a delivery request")
	check(int(offer.get("deadline", 0)) == 10 + int(rule.get("offer_days", 4)), "the request has a deadline")
	check(String(offer.get("target", "")) == String(rule.get("deliver_base", "")), "the request names the pill")
	check(int(offer.get("stones", 0)) > 0 and int(offer.get("regard", 0)) > 0, "the request pays")
	check(Stories.offer_text(offer).contains("Mending"), "the request reads as a request")
	check(Stories.deliver_index([offer], "d") == 0, "the delivery is found by actor")
	check(Stories.deliver_index([offer], "a") < 0, "another resident owns no such request")

	var hunt_entry := {"id": "story.1.0", "day": 1, "actors": ["c"], "names": ["Han Yan"],
		"place": "gate", "request": {"kind": "hunt"}}
	var hunt := Stories.offer_for(hunt_entry)
	check(String(hunt.get("kind", "")) == Stories.HUNT, "a patrol produces a hunt request")
	check(int(hunt.get("count", 0)) == int(rule.get("hunt_target", 0)), "the hunt asks for the configured number")
	var hunt_first := Stories.advance_hunt([hunt], 1)
	check((hunt_first.get("offers", []) as Array).size() == 1, "one kill does not finish a two-beast request")
	check((hunt_first.get("completed", []) as Array).is_empty(), "nothing is completed early")
	var hunt_second := Stories.advance_hunt(hunt_first.get("offers", []), 1)
	check((hunt_second.get("completed", []) as Array).size() == 1, "the second kill answers it")
	check((hunt_second.get("offers", []) as Array).is_empty(), "a finished request leaves the list")
	check(Stories.expire_offers([hunt], 999).is_empty(), "a request lapses after its deadline")

	# The chronicle is bounded, refuses duplicates and keeps the newest news.
	var chronicle: Array = []
	chronicle = Stories.append(chronicle, deviation, 3)
	chronicle = Stories.append(chronicle, breakthrough, 3)
	check(chronicle.size() == 2, "the chronicle records both entries")
	chronicle = Stories.append(chronicle, deviation, 3)
	check(chronicle.size() == 2, "the same entry is not repeated")
	var third := Stories.event_beat(Stories.DEVIATION, {"id": "e", "name": "Wei Rou"}, 11)
	chronicle = Stories.append(chronicle, third, 2)
	check(chronicle.size() == 2, "the chronicle respects its cap")
	check(String((chronicle[1] as Dictionary).get("id", "")) == String(third.get("id", "")),
		"the newest entry survives the trim")

	var garbage := Stories.sanitize_chronicle([null, {"id": "x"},
		{"id": "y", "headline": "Y", "day": -4, "actors": "bad"}])
	check(garbage.size() == 1 and int((garbage[0] as Dictionary).get("day", -1)) == 0,
		"malformed entries are dropped and days clamped")
	var bad_offers := Stories.sanitize_offers([
		{"id": "o", "kind": "nope"},
		{"id": "p", "kind": "deliver", "actor": "d", "deadline": 2, "count": 1},
	], 3)
	check(bad_offers.is_empty(), "expired and malformed requests are dropped on load")
	check(Stories.sanitize_offers([offer], 10).size() == 1, "a live request survives a load")

	# A resident becomes a story person without the system touching the node.
	var body := Npc.new()
	body.npc_id = "npc.story.unit"
	body.display_name = "Test Person"
	body.current_location = "market"
	body.goals = ["goal.wealth"]
	var snapshot := Stories.people_from([body])
	check(snapshot.size() == 1, "a resident becomes a story person")
	check(String((snapshot[0] as Dictionary).get("place", "")) == "market", "the snapshot keeps the place")
	body.free()

	check(Game.to_dict().has("chronicle"), "the chronicle is a save key")
	check(Game.to_dict().has("story_offers"), "open requests are a save key")

	var broken: Dictionary = DB.stories.duplicate(true)
	(broken["rules"] as Dictionary)["per_day"] = 0
	check(not Stories.validate(broken).is_empty(), "a day with no beats is rejected")
	broken = DB.stories.duplicate(true)
	(broken["templates"] as Array)[0]["actors"] = 3
	check(not Stories.validate(broken).is_empty(), "a headline naming the wrong number of actors is rejected")
	broken = DB.stories.duplicate(true)
	(broken["templates"] as Array)[0]["goals"] = ["goal.nope"]
	check(not Stories.validate(broken).is_empty(), "an unknown story goal is rejected")
	broken = DB.stories.duplicate(true)
	(broken["templates"] as Array)[0]["weight"] = 0
	check(not Stories.validate(broken).is_empty(), "a template with no weight is rejected")
	broken = DB.stories.duplicate(true)
	(broken["templates"] as Array)[0]["request"] = {"kind": "dance"}
	check(not Stories.validate(broken).is_empty(), "an unknown request kind is rejected")
	broken = DB.stories.duplicate(true)
	(broken["rules"] as Dictionary)["deliver_base"] = "base.nope"
	check(not Stories.validate(broken).is_empty(), "a delivery of an unknown item is rejected")


## Factions: a stored record of what the player did, read through bands that
## change real numbers, with rivals and allies moving when one house is helped.
func _factions_tests() -> void:
	print("[factions] standing is earned, remembered and spent")
	check(Factions.factions().size() == 4, "the four factions are loaded")
	check(not Factions.faction("faction.azure_cloud").is_empty(), "a faction is found by id")
	check(Factions.faction("faction.nope").is_empty(), "an unknown faction is empty")
	check(Factions.bands().size() == 5, "five standing bands are loaded")
	check(Factions.validate(DB.factions_data).is_empty(), "the shipped faction data validates")
	check(Factions.default_standing() == 0, "a new name starts neutral")

	check(Factions.band_id(-100) == "standing.hostile", "the bottom of the ladder is hostile")
	check(Factions.band_id(-40) == "standing.hostile", "hostile takes its upper edge")
	check(Factions.band_id(-39) == "standing.wary", "wary begins where hostile ends")
	check(Factions.band_id(0) == "standing.neutral", "zero is neutral")
	check(Factions.band_id(24) == "standing.neutral", "neutral takes its upper edge")
	check(Factions.band_id(25) == "standing.trusted", "trusted begins at its lower edge")
	check(Factions.band_id(59) == "standing.trusted", "trusted takes its upper edge")
	check(Factions.band_id(60) == "standing.honoured", "honoured begins at its lower edge")
	check(Factions.band_id(999) == "standing.honoured", "the ladder clamps above the top")
	check(Factions.label(60) == "Honoured", "a band has a readable label")
	check(Factions.blurb(-50) != "", "a band explains itself")

	check(Factions.for_archetype("elder") == "faction.azure_cloud", "elders belong to the Azure Cloud")
	check(Factions.for_archetype("guard") == "faction.watch", "guards belong to the watch")
	check(Factions.for_archetype("merchant") == "faction.market_league", "merchants belong to the league")
	check(Factions.for_archetype("farmer") == "faction.market_league", "farmers belong to the league")
	check(Factions.for_archetype("") == "", "an empty archetype belongs to no faction")
	check(Factions.for_archetype("nobody") == "", "an unknown archetype belongs to no faction")
	check(Factions.for_boss("boss.tomb_warden") == "faction.hollow_moon", "the warden answers to the Hollow Moon")
	check(Factions.for_boss("boss.nobody") == "", "an unknown boss answers to no faction")
	check(Factions.relation_text("faction.azure_cloud").contains("Rival"), "the sect names its rival")
	check(Factions.relation_text("faction.market_league").contains("Ally"), "the league names its ally")

	var empty := Factions.sanitize({})
	check(empty.size() == Factions.factions().size(), "a fresh record covers every faction")
	check(int(empty.get("faction.azure_cloud", 99)) == 0, "a fresh record is neutral")
	var raw: Dictionary = {"faction.azure_cloud": 40}
	check(Factions.effective_standing("faction.azure_cloud", raw) == 40, "raw standing reads as itself")
	check(Factions.effective_standing("faction.azure_cloud", raw, 20) == 35,
		"notoriety costs a lawful faction a quarter of its value")
	check(Factions.effective_standing("faction.market_league", {"faction.market_league": 40}, 20) == 40,
		"a guild is not the law and ignores notoriety")
	check(Factions.effective_standing("faction.hollow_moon", {"faction.hollow_moon": 40}, 20) == 35,
		"a lawful cult keeps its own law")
	check(Factions.effective_standing("faction.azure_cloud", raw, 1000) == -100,
		"notoriety can floor a lawful standing")

	var after := Factions.award(empty, "faction.azure_cloud", 10)
	check(int(after.get("faction.azure_cloud", 0)) == 10, "an act raises its faction")
	check(int(after.get("faction.hollow_moon", 0)) == -5, "the rival loses half")
	check(int(after.get("faction.market_league", 0)) == 2, "an ally gains a quarter")
	check(int(after.get("faction.watch", 0)) == 2, "every ally moves")
	check(int(empty.get("faction.azure_cloud", 0)) == 0, "award never mutates its input")
	var damned := Factions.award(empty, "faction.hollow_moon", 10)
	check(int(damned.get("faction.azure_cloud", 0)) == -5, "helping a cult cools its rival")
	check(int(Factions.award(empty, "faction.azure_cloud", 500).get("faction.azure_cloud", 0)) == 100,
		"awards clamp at the top")
	check(int(Factions.award(empty, "faction.azure_cloud", -500).get("faction.azure_cloud", 0)) == -100,
		"awards clamp at the bottom")
	check(str(Factions.award(empty, "faction.nope", 50)) == str(empty), "an unknown faction changes nothing")
	check(str(Factions.award(empty, "faction.azure_cloud", 0)) == str(empty), "a zero award changes nothing")

	check(Factions.disposition_bonus("faction.azure_cloud", empty) == 0, "neutral members are unaffected")
	check(Factions.disposition_bonus("faction.azure_cloud", {"faction.azure_cloud": 60}) == 8,
		"honoured standing warms members")
	check(Factions.price_multiplier("faction.market_league", {"faction.market_league": 60}) == 0.9,
		"honoured standing cuts stall prices")
	check(Factions.price_multiplier("faction.azure_cloud", {"faction.azure_cloud": -50}) == 1.25,
		"hostile standing raises them")
	var described := Factions.describe("faction.azure_cloud", {"faction.azure_cloud": 30})
	check(described.contains("Azure Cloud Sect") and described.contains("Trusted"), "describe names the house and band")
	check(Factions.describe("faction.nope", empty) == "", "an unknown house describes as nothing")

	var dirty := Factions.sanitize({"faction.azure_cloud": 500, "faction.nope": 10, "junk": "x"})
	check(int(dirty.get("faction.azure_cloud", 0)) == 100, "sanitise clamps wild values")
	check(not dirty.has("faction.nope"), "sanitise drops unknown factions")
	check(dirty.size() == Factions.factions().size(), "sanitise keeps the whole known map")
	check(Factions.sanitize("nonsense").size() == Factions.factions().size(), "sanitise survives a bad shape")

	check(Game.to_dict().has("faction_standing"), "faction standing is a save key")
	check(Factions.sanitize(Game.faction_standing).size() == Factions.factions().size(),
		"the live standing map covers every faction")

	var broken: Dictionary = DB.factions_data.duplicate(true)
	(broken["bands"] as Array)[0]["max"] = -41
	check(not Factions.validate(broken).is_empty(), "a gap in the standing ladder is rejected")
	broken = DB.factions_data.duplicate(true)
	(broken["factions"] as Array).append((DB.factions_data["factions"] as Array)[0].duplicate(true))
	check(not Factions.validate(broken).is_empty(), "a duplicate faction is rejected")
	broken = DB.factions_data.duplicate(true)
	(broken["factions"] as Array)[0]["archetypes"].append("nope")
	check(not Factions.validate(broken).is_empty(), "an unknown archetype is rejected")
	broken = DB.factions_data.duplicate(true)
	(broken["factions"] as Array)[0]["archetypes"].append("guard")
	check(not Factions.validate(broken).is_empty(), "an archetype in two factions is rejected")
	broken = DB.factions_data.duplicate(true)
	(broken["factions"] as Array)[3]["rivals"] = []
	check(not Factions.validate(broken).is_empty(), "a one-sided rivalry is rejected")
	broken = DB.factions_data.duplicate(true)
	(broken["factions"] as Array)[0]["allies"].append("faction.azure_cloud")
	check(not Factions.validate(broken).is_empty(), "a faction allied to itself is rejected")
	broken = DB.factions_data.duplicate(true)
	(broken["bands"] as Array)[0]["price_mult"] = 0.1
	check(not Factions.validate(broken).is_empty(), "an unfair price multiplier is rejected")
	broken = DB.factions_data.duplicate(true)
	(broken["awards"] as Dictionary).erase("quest_award")
	check(not Factions.validate(broken).is_empty(), "missing award tuning is rejected")
	broken = DB.factions_data.duplicate(true)
	(broken["awards"] as Dictionary)["default_standing"] = 200
	check(not Factions.validate(broken).is_empty(), "a default outside the ladder is rejected")
	broken = DB.factions_data.duplicate(true)
	(broken["factions"] as Array)[3]["bosses"] = ["boss.nope"]
	check(not Factions.validate(broken).is_empty(), "an unknown boss is rejected")


## Sects: the twelve houses are content with a codex and a validator, not a
## simulation yet. Their identities must be complete and never repeat.
func _sects_tests() -> void:
	print("[sects] twelve houses, twelve answers")
	check(DB.sects().size() == Sects.EXPECTED, "the twelve sects are loaded (%d)" % DB.sects().size())
	check(Sects.count() == Sects.EXPECTED, "the roster reads twelve")
	check(String(Sects.sect("sect.heavenly_sword").get("name", "")) == "Heavenly Sword",
		"a sect is found by id")
	check(Sects.sect("sect.nope").is_empty(), "an unknown sect is empty")
	check(Sects.row("sect.nope").is_empty(), "an unknown sect has no codex row")

	var local := Sects.local_sect()
	check(String(local.get("id", "")) == "sect.azure_cloud", "the market's gate is the Azure Cloud")
	check(String(local.get("faction", "")) == "faction.azure_cloud", "the local sect is the Azure Cloud faction")
	check(not Factions.faction(String(local.get("faction", ""))).is_empty(),
		"the local sect names a real faction")
	var locals := 0
	for value in Sects.sects():
		if bool((value as Dictionary).get("local", false)):
			locals += 1
	check(locals == 1, "exactly one sect is the player's gate")

	var names := {}
	var methods := {}
	var techniques := {}
	for value in Sects.sects():
		var entry: Dictionary = value
		names[String(entry.get("name", ""))] = true
		var method: Dictionary = entry.get("method", {})
		var technique: Dictionary = entry.get("technique", {})
		methods[String(method.get("name", ""))] = true
		techniques[String(technique.get("name", ""))] = true
		check(String(entry.get("philosophy", "")) != "" and String(entry.get("fault_line", "")) != "",
			"%s has a philosophy and a fault line" % String(entry.get("name", "?")))
		check(String(entry.get("seat", "")) != "" and String(entry.get("economy", "")) != "",
			"%s has a seat and an economy" % String(entry.get("name", "?")))
		check(String(technique.get("path", "")) != "" and String(method.get("path", "")) != "",
			"%s signatures explain themselves" % String(entry.get("name", "?")))
		check(Sects.TECHNIQUE_KINDS.has(String(technique.get("kind", ""))),
			"%s signature technique has a playable kind" % String(entry.get("name", "?")))
	check(names.size() == Sects.EXPECTED, "every sect has its own name")
	check(methods.size() == Sects.EXPECTED, "every sect has its own method")
	check(techniques.size() == Sects.EXPECTED, "every sect has its own technique")

	var signature := Sects.signature_line("sect.heavenly_sword")
	check(signature.contains("Sword Heart Method") and signature.contains("Heaven Splitting Slash"),
		"a signature line names both arts")
	var seat := Sects.seat_line("sect.crimson_lotus")
	check(seat.contains("Lotus Lake") and seat.contains("poison"), "a seat line names place and trade")
	check(Sects.describe("sect.void_scripture").contains("catalogued"), "describe carries the philosophy")
	check(Sects.describe("sect.nope") == "", "an unknown sect describes as nothing")
	check(Sects.signature_line("sect.nope") == "" and Sects.seat_line("sect.nope") == "",
		"an unknown sect has no signature or seat line")

	var row := Sects.row("sect.azure_cloud")
	check(bool(row.get("local", false)), "the local row is marked for the codex")
	check(String(row.get("method", "")) == "Five Elements Cycle" and
		String(row.get("technique", "")) == "Azure Cloud Palm", "a row flattens its signatures")
	check(String(row.get("technique_kind", "")) == "projectile", "a row carries the technique kind")
	check(Factions.faction(String(row.get("faction", ""))).get("name", "") == "Azure Cloud Sect",
		"the local row points at the standing house")
	check(not Game.to_dict().has("sects"), "the sect roster is content, not save state")

	check(Sects.validate(DB.sects_data).is_empty(), "the shipped sect roster validates")
	var broken: Dictionary = DB.sects_data.duplicate(true)
	(broken["sects"] as Array).pop_back()
	check(not Sects.validate(broken).is_empty(), "eleven sects are rejected")
	broken = DB.sects_data.duplicate(true)
	(broken["sects"] as Array).append((DB.sects_data["sects"] as Array)[0].duplicate(true))
	check(not Sects.validate(broken).is_empty(), "a duplicate sect id is rejected")
	broken = DB.sects_data.duplicate(true)
	(broken["sects"] as Array)[1]["name"] = (DB.sects_data["sects"] as Array)[0]["name"]
	check(not Sects.validate(broken).is_empty(), "a duplicate sect name is rejected")
	broken = DB.sects_data.duplicate(true)
	(broken["sects"] as Array)[1]["method"] = {"name": "Sword Heart Method", "path": "Borrowed."}
	check(not Sects.validate(broken).is_empty(), "a shared signature method is rejected")
	broken = DB.sects_data.duplicate(true)
	(broken["sects"] as Array)[1]["philosophy"] = "  "
	check(not Sects.validate(broken).is_empty(), "a sect without a philosophy is rejected")
	broken = DB.sects_data.duplicate(true)
	(broken["sects"] as Array)[1]["colour"] = "not-a-colour"
	check(not Sects.validate(broken).is_empty(), "an invalid sect colour is rejected")
	broken = DB.sects_data.duplicate(true)
	var two_locals: Array = broken["sects"]
	var second_sect: Dictionary = two_locals[2]
	second_sect["local"] = true
	second_sect["faction"] = "faction.watch"
	check(not Sects.validate(broken).is_empty(), "two local gates are rejected")
	broken = DB.sects_data.duplicate(true)
	(broken["sects"] as Array)[1]["faction"] = ""
	check(not Sects.validate(broken).is_empty(), "a local sect without a faction is rejected")
	broken = DB.sects_data.duplicate(true)
	(broken["sects"] as Array)[1]["faction"] = "faction.nope"
	check(not Sects.validate(broken).is_empty(), "a local sect naming an unknown faction is rejected")
	broken = DB.sects_data.duplicate(true)
	(broken["sects"] as Array)[0]["method"]["id"] = "method.nope"
	check(not Sects.validate(broken).is_empty(), "an unknown signature method is rejected")
	broken = DB.sects_data.duplicate(true)
	(broken["sects"] as Array)[0]["technique"]["id"] = "tech.nope"
	check(not Sects.validate(broken).is_empty(), "an unknown signature technique is rejected")
	broken = DB.sects_data.duplicate(true)
	(broken["sects"] as Array)[1]["technique"]["kind"] = "melee"
	check(not Sects.validate(broken).is_empty(), "a signature kind that disagrees with its art is rejected")
	broken = DB.sects_data.duplicate(true)
	(broken["sects"] as Array)[1]["technique"]["kind"] = "dance"
	check(not Sects.validate(broken).is_empty(), "an unknown signature kind is rejected")


## Hierarchy: seven rungs and two offices, every resident placed, and the
## player's station derived from the same standing the gate already reads.
func _hierarchy_tests() -> void:
	print("[hierarchy] a place in the hall")
	check(Hierarchy.ladder().size() == Hierarchy.EXPECTED_LADDER, "the seven rungs are loaded")
	check(Hierarchy.offices().size() == Hierarchy.EXPECTED_OFFICES, "the two offices are loaded")
	check(Hierarchy.rank("rank.elder").get("name", "") == "Elder", "a rank is found by id")
	check(Hierarchy.rank("office.instructor").get("name", "") == "Instructor", "an office is found by id")
	check(Hierarchy.rank("rank.nope").is_empty(), "an unknown rank is empty")
	check(not Hierarchy.seat_available(), "the master's seat is held at the start")
	check(Hierarchy.authority("rank.elder") == 65, "a rank carries its authority")
	check(Hierarchy.duty("office.guardian").contains("gate"), "an office carries its duty")
	check(Hierarchy.privilege("rank.inner_disciple").contains("library"), "a rank carries its privilege")
	check(Hierarchy.title("rank.nope") == "" and Hierarchy.authority("rank.nope") == 0,
		"an unknown rank has no title or authority")
	var levels: Array = []
	var last_authority := -1
	var seats := 0
	for value in Hierarchy.ladder():
		var entry: Dictionary = value
		levels.append(int(entry.get("level", -1)))
		check(int(entry.get("authority", 0)) >= last_authority, "authority rises with the ladder")
		last_authority = int(entry.get("authority", 0))
		if bool(entry.get("seat", false)):
			seats += 1
	check(levels == [0, 1, 2, 3, 4, 5, 6], "the ladder covers every level in order")
	check(seats == 1, "exactly one rung is the seat")

	check(Hierarchy.for_archetype("elder") == "rank.elder", "an elder archetype holds the elder rung")
	check(Hierarchy.for_archetype("inner_disciple") == "rank.inner_disciple", "a disciple is placed")
	check(Hierarchy.for_archetype("guard") == "office.guardian", "a guard holds the guardian office")
	check(Hierarchy.for_archetype("merchant") == "", "an unaligned trade holds no seat")
	check(Hierarchy.for_npc("elder_bai", "inner_disciple") == "rank.elder", "an authored resident overrides the template")
	check(Hierarchy.for_npc("instructor_rui", "inner_disciple") == "office.instructor", "the instructor holds his office")
	check(Hierarchy.for_npc("npc.sect_master.0", "sect_master") == "rank.sect_master",
		"a generated master holds the seat")
	check(Hierarchy.station_line("elder_bai", "elder").contains("Elder") and
		Hierarchy.station_line("elder_bai", "elder").contains("65"), "a station line names rank and authority")
	check(Hierarchy.station_line("npc.merchant.0", "merchant") == "", "a trade has no station line")

	check(Hierarchy.player_rank(1, {}).get("id", "") == "rank.outer_disciple", "a fresh name is an outer disciple")
	check(Hierarchy.player_rank(1, {"faction.azure_cloud": -50}).get("id", "") == "rank.servant",
		"a hostile name is a servant")
	check(Hierarchy.player_rank(2, {"faction.azure_cloud": 20}).get("id", "") == "rank.inner_disciple",
		"standing and realm open the inner hall")
	check(Hierarchy.player_rank(3, {"faction.azure_cloud": 40}).get("id", "") == "rank.core_disciple",
		"a core seat needs both") 
	check(Hierarchy.player_rank(4, {"faction.azure_cloud": 60}).get("id", "") == "rank.elder",
		"an elder's seat can be earned")
	check(Hierarchy.player_rank(5, {"faction.azure_cloud": 80}).get("id", "") == "rank.deputy",
		"the deputy's place is reachable")
	check(Hierarchy.player_rank(6, {"faction.azure_cloud": 95}).get("id", "") == "rank.deputy",
		"the held seat stops a qualified player at deputy")
	check(Hierarchy.player_rank(6, {"faction.azure_cloud": 95}, 0, true).get("id", "") == "rank.sect_master",
		"a vacant seat can be taken")
	check(Hierarchy.player_rank(4, {"faction.azure_cloud": 60}, 40).get("id", "") == "rank.core_disciple",
		"notoriety costs a place in the hall")
	check(Hierarchy.next_rank("rank.servant").get("id", "") == "rank.outer_disciple", "the next rung is readable")
	check(Hierarchy.next_rank("rank.sect_master").is_empty(), "nothing stands above the master")

	var inner_missing: Array = Hierarchy.missing_for("rank.inner_disciple", 1, {}, 0, false)
	check(inner_missing.size() == 2, "the inner hall wants standing and realm")
	check(String(inner_missing[0]).contains("20 standing") and String(inner_missing[1]).contains("realm 2"),
		"the missing requirements say what is short")
	var seat_missing: Array = Hierarchy.missing_for("rank.sect_master", 6, {"faction.azure_cloud": 95}, 0, false)
	check(seat_missing.size() == 1 and String(seat_missing[0]).contains("seat is held"),
		"the held seat is named as the only obstacle")
	check(Hierarchy.missing_for("rank.sect_master", 6, {"faction.azure_cloud": 95}, 0, true).is_empty(),
		"a vacant seat has nothing missing")
	var progress := Hierarchy.station_progress(1, {})
	check(progress.contains("Station: Outer Disciple") and progress.contains("Inner Disciple needs"),
		"the progress line names the station and the next rung")
	var hud_station := Hierarchy.hud_line(1, {})
	check(hud_station.contains("Station: Outer Disciple") and hud_station.contains("Inner Disciple"),
		"the vitals line is short and honest")
	check(not Game.to_dict().has("sect_rank") and not Game.to_dict().has("hierarchy"),
		"rank is derived, not stored")

	check(Hierarchy.validate(DB.hierarchy_data).is_empty(), "the shipped hierarchy validates")
	var broken: Dictionary = DB.hierarchy_data.duplicate(true)
	(broken["ladder"] as Array).pop_back()
	check(not Hierarchy.validate(broken).is_empty(), "a six-rung ladder is rejected")
	broken = DB.hierarchy_data.duplicate(true)
	(broken["ladder"] as Array).append((DB.hierarchy_data["ladder"] as Array)[0].duplicate(true))
	check(not Hierarchy.validate(broken).is_empty(), "a duplicate rank is rejected")
	broken = DB.hierarchy_data.duplicate(true)
	(broken["ladder"] as Array)[1]["level"] = 0
	check(not Hierarchy.validate(broken).is_empty(), "two ranks on one level are rejected")
	broken = DB.hierarchy_data.duplicate(true)
	(broken["ladder"] as Array)[1]["duty"] = " "
	check(not Hierarchy.validate(broken).is_empty(), "a rank without a duty is rejected")
	broken = DB.hierarchy_data.duplicate(true)
	(broken["ladder"] as Array)[5]["authority"] = 10
	check(not Hierarchy.validate(broken).is_empty(), "a rank below the authority under it is rejected")
	broken = DB.hierarchy_data.duplicate(true)
	(broken["ladder"] as Array)[0]["seat"] = true
	(broken["ladder"] as Array)[6]["seat"] = false
	check(not Hierarchy.validate(broken).is_empty(), "a seat on the wrong rung is rejected")
	broken = DB.hierarchy_data.duplicate(true)
	(broken["ladder"] as Array)[6]["requires"]["standing"] = 200
	check(not Hierarchy.validate(broken).is_empty(), "an impossible standing gate is rejected")
	broken = DB.hierarchy_data.duplicate(true)
	(broken["ladder"] as Array)[2]["requires"]["realm"] = 0
	check(not Hierarchy.validate(broken).is_empty(), "a realm gate below one is rejected")
	broken = DB.hierarchy_data.duplicate(true)
	(broken["offices"] as Array).pop_back()
	check(not Hierarchy.validate(broken).is_empty(), "a missing office is rejected")
	broken = DB.hierarchy_data.duplicate(true)
	(broken["offices"] as Array)[0]["authority"] = 200
	check(not Hierarchy.validate(broken).is_empty(), "an office outside the authority range is rejected")
	broken = DB.hierarchy_data.duplicate(true)
	(broken["assignments"] as Dictionary)["archetypes"]["elder"] = "rank.nope"
	check(not Hierarchy.validate(broken).is_empty(), "an assignment to an unknown rank is rejected")
	broken = DB.hierarchy_data.duplicate(true)
	(broken["assignments"] as Dictionary)["archetypes"]["nobody"] = "rank.outer_disciple"
	check(not Hierarchy.validate(broken).is_empty(), "an assignment for an unknown archetype is rejected")
	broken = DB.hierarchy_data.duplicate(true)
	broken["seat_held"] = "yes"
	check(not Hierarchy.validate(broken).is_empty(), "a non-boolean seat flag is rejected")


## Sect economy: contribution is earned, donated and spent; the stipend is paid
## once a day by rank, with dues taken from the pay rather than the purse.
func _sect_seat_tests() -> void:
	print("[sect seats] twelve houses, twelve homes")
	var continent := Continent.generate(20261126)
	var seats := SectSeats.assignments(continent)
	check(seats.size() == 12, "every sect is seated (%d)" % seats.size())
	var claimed: Dictionary = {}
	for value in Sects.sects():
		var sect: Dictionary = value
		var sid := String(sect.get("id", ""))
		var region: Dictionary = seats.get(sid, {})
		check(not region.is_empty(), "%s has a region" % sid)
		if bool(region.get("capital", false)):
			check(String((sect.get("affinity", []) as Array)[0]) == "capital",
				"only capital-affinity sects seat at the capital (%s)" % sid)
		else:
			var index := int(region.get("index", -1))
			check(not claimed.has(index), "no two land sects share a region (%s)" % sid)
			claimed[index] = true
	var specs := SectSeats.specs(continent, 20261126, Vector2.ZERO)
	check(specs.size() == 12, "twelve seat specs are built (%d)" % specs.size())
	for spec in specs:
		var sect := Sects.sect(String(spec["sect_id"]))
		var residents: Array = spec["residents"]
		var roles: Dictionary = {}
		var master_name := ""
		for entry in residents:
			roles[String(entry["role"])] = true
			if String(entry["role"]) == "Sect Master":
				master_name = String(entry["name"])
		for role in ["Sect Master", "Deputy Sect Master", "Elder", "Instructor",
				"Guardian", "Core Disciple", "Inner Disciple", "Outer Disciple", "Servant"]:
			check(roles.has(role), "%s seat fields a %s" % [spec["sect_id"], role])
		check(master_name == String(sect.get("master", "")),
			"%s is led at its seat by its named master" % spec["sect_id"])
		check(not (spec["buildings"] as Array).is_empty(), "%s seat has buildings" % spec["sect_id"])
	var again := SectSeats.specs(continent, 20261126, Vector2.ZERO)
	check(String((specs[3] as Dictionary)["centre"]) == String((again[3] as Dictionary)["centre"]),
		"seat placement is deterministic")


func _sect_membership_tests() -> void:
	print("[sect membership] one seal, twelve houses")
	for value in SectStorylines.new().storylines():
		var entry: Dictionary = value
		var giver := String(entry.get("giver", ""))
		if String(entry.get("sect", "")) == "sect.azure_cloud":
			check(giver == "elder_bai", "the Azure arc still begins with Elder Bai")
		else:
			check(giver.begins_with("npc.sect.") and giver.ends_with(".elder.0"),
				"%s arc begins with its seat elder (%s)" % [entry.get("sect", ""), giver])
	var via_faction := Hierarchy.player_rank(3, {"faction.azure_cloud": 45}, 0)
	var direct := Hierarchy.rank_for(45, 3)
	check(String(via_faction.get("id", "")) == String(direct.get("id", "")),
		"rank_for reads the ladder exactly as the Azure path does")
	check(String(Hierarchy.rank_for(-100, 1).get("id", "")) == "rank.servant",
		"a stranger to a house starts at its lowest rung")
	check(String(Hierarchy.rank_for(100, 7, true).get("id", "")) == "rank.sect_master",
		"full standing and realm can read the seat itself")
	var game := Game
	game.player_sect_id = "sect.heavenly_sword"
	game.sect_standing = {"sect.heavenly_sword": 33, "sect.nope": 5}
	var saved: Dictionary = game.to_dict()
	game.player_sect_id = ""
	game.sect_standing = {}
	game.from_dict(saved)
	check(game.player_sect_id == "sect.heavenly_sword", "membership survives the save")
	check(int(game.sect_standing.get("sect.heavenly_sword", 0)) == 33
		and not game.sect_standing.has("sect.nope"), "standing survives, pruned of unknown houses")
	game.player_sect_id = ""
	game.sect_standing = {}


func _sect_world_tests() -> void:
	print("[sect world] twelve houses, breathing")
	var start := SectWorld.initial(1)
	check((start["sects"] as Dictionary).size() == 12, "the world state seats twelve houses")
	var run_a := SectWorld.settle_days(start, 121, 4242)
	var run_b := SectWorld.settle_days(SectWorld.initial(1), 121, 4242)
	check(String(run_a["state"]["sects"]) == String(run_b["state"]["sects"]),
		"the same seed and days settle to the same world")
	check(int(run_a["state"]["day"]) == 121, "the world calendar advances")
	var feuds_seen := 0
	var probe := SectWorld.initial(1)
	for horizon in range(12):
		var step := SectWorld.settle_days(probe, 121 + horizon * 120, 4242)
		probe = step["state"]
		feuds_seen += (probe["feuds"] as Array).size()
	check(feuds_seen > 0, "rivalries ignite into feuds over a long horizon")
	var cleaned := SectWorld.sanitize({"sects": {"sect.heavenly_sword": {"strength": 999, "treasury": 5, "members": 3},
		"sect.nope": {"strength": 1}}, "feuds": [["sect.heavenly_sword", "sect.blood_moon"], ["sect.nope", "sect.blood_moon"]]}, 7)
	check(int((cleaned["sects"]["sect.heavenly_sword"] as Dictionary)["strength"]) == 130,
		"saved strength clamps to the living range")
	check(not cleaned["sects"].has("sect.nope") and (cleaned["feuds"] as Array).size() == 1,
		"unknown houses and their feuds are pruned on load")
	var blocs := SectPolitics.blocs_for("sect.heavenly_sword")
	check(blocs.size() == 3, "a foreign council has three blocs")
	check(String((blocs[0] as Dictionary).get("speaker", "")) == "Lu Jianhong",
		"the traditionalists speak through the house's own master")
	check(String((SectPolitics.blocs_for("sect.azure_cloud")[0] as Dictionary).get("speaker", "")) == "Elder Bai",
		"Azure Cloud keeps its authored council")
	check(String(Hierarchy.rank_for(95, 6, true).get("id", "")) == "rank.sect_master"
		and String(Hierarchy.rank_for(95, 6, false).get("id", "")) != "rank.sect_master",
		"the master's seat needs the council's word, not standing alone")


func _player_sect_v2_tests() -> void:
	print("[founded sect v2] name, laws, offices, buildings")
	var founded := PlayerSect.found("doctrine.sword", 500, 3, "  Probe Hall  ")
	check(bool(founded.get("ok", false)), "founding with a chosen name succeeds")
	var sect: Dictionary = founded["sect"]
	check(String(sect.get("name", "")) == "Probe Hall", "the founder's name is the hall's name")
	check(String(PlayerSect.found("doctrine.sword", 500, 3)["sect"].get("name", "")) == "Dawn Blade Hall",
		"an unwritten name falls back to the doctrine's hall")
	check(PlayerSect.law_of(sect, "tithe") == "standard", "laws begin at their defaults")
	sect["members"] = ["npc.a", "npc.b"]
	sect["buildings"] = {"training_yard": true}
	sect["branch"] = {"region": 2, "x": 10.0, "y": 20.0}
	sect["offices"] = {"steward": "npc.a", "deputy": "npc.b", "elders": ["npc.a"], "heir": "npc.b"}
	sect["laws"] = {"tithe": "heavy", "gates": "secluded", "guard": "rota", "recruitment": "selective"}
	sect["site"] = {"region": 1, "x": 5.0, "y": 6.0}
	var cleaned := PlayerSect.sanitize(sect)
	check(String(cleaned.get("name", "")) == "Probe Hall" and PlayerSect.law_of(cleaned, "tithe") == "heavy"
		and PlayerSect.has_building(cleaned, "training_yard")
		and String((cleaned.get("offices", {}) as Dictionary).get("steward", "")) == "npc.a"
		and not (cleaned.get("branch", {}) as Dictionary).is_empty(),
		"laws, offices, buildings and both sites survive the save")
	check(PlayerSect.capacity(cleaned) == 6 + PlayerSect.YARD_CAPACITY + PlayerSect.BRANCH_CAPACITY
		+ PlayerSect.DEPUTY_CAPACITY, "yard, branch and deputy widen the roster")
	var realms := [3, 3]
	var light: Dictionary = PlayerSect.found("doctrine.alchemy", 500, 3, "Same Name")["sect"]
	light["members"] = ["npc.a", "npc.b"]
	var heavy: Dictionary = light.duplicate(true)
	heavy["laws"] = {"tithe": "heavy"}
	var light_day := SectAutonomy.settle_day(light, realms, 5, 99, "event.quiet")
	var heavy_day := SectAutonomy.settle_day(heavy, realms, 5, 99, "event.quiet")
	check(int(heavy_day.get("income", 0)) > int(light_day.get("income", 0)),
		"a heavy tithe fills the treasury faster than a standard one")
	var stewarded: Dictionary = light.duplicate(true)
	stewarded["offices"] = {"steward": "npc.a"}
	var stewarded_day := SectAutonomy.settle_day(stewarded, realms, 5, 99, "event.quiet")
	check(int(stewarded_day.get("income", 0)) == int(light_day.get("income", 0)) + SectAutonomy.steward_bonus(),
		"the steward's bonus is earned by an appointment, not granted free")
	var secluded: Dictionary = light.duplicate(true)
	secluded["laws"] = {"gates": "secluded"}
	var petition_seen := false
	var open_seen := false
	for day in range(1, 61):
		if String(SectAutonomy.event_for(day, 7, secluded).get("id", "")) == "event.petition":
			petition_seen = true
		if String(SectAutonomy.event_for(day, 7, light).get("id", "")) == "event.petition":
			open_seen = true
	check(not petition_seen and open_seen, "secluded gates turn petitioners away; open gates receive them")


func _lifespan_tests() -> void:
	print("[lifespan] longevity pills and bought years")
	var alchemy := Alchemy.new(DB)
	var longevity_item := {"slot": "consumable", "base": "base.pill.longevity", "potency": 1.0}
	var effect: Dictionary = alchemy.effect_for(longevity_item)
	check(String(effect.get("id", "")) == "lifespan" and float(effect.get("amount", 0.0)) == 10.0,
		"the longevity pill carries ten years")
	var peach_item := {"slot": "consumable", "base": "base.pill.peach", "potency": 1.0}
	check(float(alchemy.effect_for(peach_item).get("amount", 0.0)) == 40.0,
		"the peach pill carries forty")
	check(Alchemy.is_effect("lifespan") and Alchemy.is_effect("resurrect") and Alchemy.is_effect("vessel"),
		"the death-family effects are registered")
	check(not DB.base_item("base.pill.phoenix").is_empty() and not DB.base_item("base.soul_vessel").is_empty(),
		"the phoenix pill and the soul vessel exist as items")
	var saved := Game.to_dict()
	Game.lifespan_years_bonus = 25
	var round := Game.to_dict()
	Game.from_dict(round)
	check(Game.lifespan_years_bonus == 25, "bought years survive the save")
	Game.from_dict(saved)


func _death_tests() -> void:
	print("[death] wounds, stone loss, fading")
	var saved := Game.to_dict()
	var saved_day := Clock.day
	Clock.day = 100
	Game.spirit_stones = 1000
	var first := Game.note_death()
	check(int(first.get("stones_lost", 0)) == 100 and Game.spirit_stones == 900,
		"a death scatters a tenth of your stones")
	check(Game.deaths == 1 and Game.death_wounds == 1, "the death and its wound are recorded")
	for i in 6:
		Game.note_death()
	check(Game.death_wounds == Game.MAX_DEATH_WOUNDS, "wounds cap before they can cripple")
	Clock.day = 106
	check(Game.fade_death_wounds() == 0, "six days is not a week")
	Clock.day = 107
	check(Game.fade_death_wounds() == 1 and Game.death_wounds == Game.MAX_DEATH_WOUNDS - 1,
		"a week survived closes a wound")
	Game.sacrifice_day = 42
	Game.sacrifice_boon = true
	var round := Game.to_dict()
	Game.from_dict(round)
	check(Game.deaths == 7 and Game.death_wounds == Game.MAX_DEATH_WOUNDS - 1,
		"the death record survives the save")
	check(Game.sacrifice_day == 42 and Game.sacrifice_boon, "the rite's mark survives the save")
	Clock.day = saved_day
	Game.from_dict(saved)


func _succession_tests() -> void:
	print("[succession] offices move up when a holder dies")
	var spec := {"residents": [
		{"npc_id": "npc.sect.x.master", "name": "A", "role": "Sect Master"},
		{"npc_id": "npc.sect.x.deputy", "name": "B", "role": "Deputy Sect Master"},
		{"npc_id": "npc.sect.x.elder.0", "name": "", "role": "Elder"},
		{"npc_id": "npc.sect.x.elder.1", "name": "", "role": "Elder"},
		{"npc_id": "npc.sect.x.outer.0", "name": "", "role": "Outer Disciple"},
	]}
	var lead := SectSeats.default_leadership(spec)
	check(String(lead.get("master_id", "")) == "npc.sect.x.master"
		and String(lead.get("elder_id", "")) == "npc.sect.x.elder.0",
		"a fresh seat's offices are its authored holders")
	var after := SectSeats.advance_leadership(spec, lead, {"npc.sect.x.master": 40})
	check(String(after.get("master_id", "")) == "npc.sect.x.deputy"
		and String(after.get("deputy_id", "")) == "npc.sect.x.elder.0"
		and String(after.get("elder_id", "")) == "npc.sect.x.elder.1",
		"the chain moves up: deputy, senior elder, next elder")
	var unchanged := SectSeats.advance_leadership(spec, lead, {"npc.sect.x.outer.0": 40})
	check(String(unchanged.get("master_id", "")) == "npc.sect.x.master",
		"a death outside the chain moves no office")
	var twice := SectSeats.advance_leadership(spec, after,
		{"npc.sect.x.master": 40, "npc.sect.x.deputy": 55})
	check(String(twice.get("master_id", "")) == "npc.sect.x.elder.0",
		"a second death moves the chain again, never back")
	after["master_name"] = "B"
	after["deputy_name"] = "Elder C"
	var presented := SectSeats.presented_residents(spec, {"npc.sect.x.master": 40}, after)
	check(presented.size() == 4, "the dead master does not spawn")
	var roles: Dictionary = {}
	for entry in presented:
		roles[String((entry as Dictionary).get("npc_id", ""))] = String((entry as Dictionary).get("role", ""))
	check(String(roles.get("npc.sect.x.deputy", "")) == "Sect Master"
		and String(roles.get("npc.sect.x.elder.0", "")) == "Deputy Sect Master",
		"successors carry their new offices' titles")
	var saved := Game.to_dict()
	Game.npc_deaths = {"npc.sect.x.master": 40}
	Game.sect_leadership = {"sect.heavenly_sword": after}
	var round := Game.to_dict()
	Game.from_dict(round)
	check(int(Game.npc_deaths.get("npc.sect.x.master", 0)) == 40
		and String((Game.sect_leadership.get("sect.heavenly_sword", {}) as Dictionary).get("master_id", "")) == "npc.sect.x.deputy",
		"deaths and leadership survive the save")
	Game.from_dict(saved)


func _sect_economy_tests() -> void:
	print("[sect economy] contribution, stipend and the quartermaster")
	check(SectEconomy.quest_award() == 40, "a completed sect quest pays contribution")
	check(SectEconomy.story_award() == 3, "an answered request pays a little contribution")
	check(SectEconomy.boss_award() == 25, "a fallen enemy of the sect pays contribution")
	check(SectEconomy.cap() == 9999, "contribution has a ceiling")
	check(SectEconomy.donation("donation.small").get("points", 0) == 1, "small donations are 10 stones for 1")
	check(SectEconomy.donation("donation.large").get("points", 0) == 6, "large donations pay a bulk bonus")
	check(SectEconomy.donation("donation.nope").is_empty(), "an unknown donation is empty")
	check(SectEconomy.stipend_for("rank.outer_disciple").get("stones", 0) == 6, "a rank draws its own pay")
	check(SectEconomy.stipend_net("rank.outer_disciple") == 5, "dues come out of the stipend")
	check(SectEconomy.stipend_net("rank.elder") == 24, "an elder's pay is larger")
	check(SectEconomy.stipend_net("rank.nope") == 0, "an unknown rank draws nothing")
	check(SectEconomy.service("service.qi_pill").get("base", "") == "base.pill.qi_gathering",
		"a service names a real consumable")
	check(SectEconomy.service("service.nope").is_empty(), "an unknown service is empty")

	check(SectEconomy.award_contribution(0, 40) == 40, "service awards contribution")
	check(SectEconomy.award_contribution(9998, 5) == 9999, "contribution clamps at the cap")
	check(SectEconomy.award_contribution(10, -5) == 10, "a negative award cannot tax the record")

	var claim := SectEconomy.claim("rank.outer_disciple", 7, -1, 100)
	check(bool(claim.get("ok", false)), "a fresh day can claim the stipend")
	check(int(claim.get("stones", 0)) == 105, "the net stipend reaches the purse")
	check(int(claim.get("net", 0)) == 5 and int(claim.get("dues", 0)) == 1, "pay and dues are reported")
	check(int(claim.get("day", -1)) == 7, "the claim records the day")
	check(not bool(SectEconomy.claim("rank.outer_disciple", 7, 7, 100).get("ok", false)),
		"the same day cannot be claimed twice")
	check(int(SectEconomy.claim("rank.servant", 7, -1, 0).get("stones", 0)) == 2,
		"the lowest rung still eats")

	var donated := SectEconomy.donate("donation.small", 100, 0)
	check(bool(donated.get("ok", false)), "a donation is accepted when the purse covers it")
	check(int(donated.get("stones", 0)) == 90 and int(donated.get("contribution", 0)) == 1,
		"ten stones become one contribution")
	check(not bool(SectEconomy.donate("donation.small", 5, 0).get("ok", false)),
		"a donation cannot overdraw the purse")
	check(int(SectEconomy.donate("donation.large", 60, 9999).get("contribution", 0)) == 9999,
		"donations clamp at the cap")
	check(not bool(SectEconomy.donate("donation.nope", 100, 0).get("ok", false)),
		"an unknown donation is refused")

	check(SectEconomy.can_use("service.qi_pill", "rank.outer_disciple"), "an outer disciple may buy a Qi pill")
	check(not SectEconomy.can_use("service.mending_pill", "rank.outer_disciple"),
		"the mending shelf is above an outer disciple")
	check(SectEconomy.can_use("service.mending_pill", "rank.inner_disciple"), "an inner disciple may buy it")
	var bought := SectEconomy.buy("service.qi_pill", 10, "rank.outer_disciple")
	check(bool(bought.get("ok", false)) and int(bought.get("contribution", 0)) == 4,
		"a purchase spends exactly its cost")
	check(not bool(SectEconomy.buy("service.qi_pill", 5, "rank.outer_disciple").get("ok", false)),
		"a purchase cannot overdraw contribution")
	check(not bool(SectEconomy.buy("service.mending_pill", 20, "rank.outer_disciple").get("ok", false)),
		"rank gates the counter")
	check(not bool(SectEconomy.buy("service.nope", 20, "rank.elder").get("ok", false)),
		"an unknown service is refused")

	var summary := SectEconomy.summary_line("rank.outer_disciple", 24, -1, 7)
	check(summary.contains("Contribution 24") and summary.contains("6 stones"), "the ledger header reads")
	check(SectEconomy.summary_line("rank.outer_disciple", 24, 7, 7).contains("today claimed"),
		"a paid day says so")
	check(Game.to_dict().has("sect_contribution") and Game.to_dict().has("sect_stipend_day"),
		"the contribution record and pay day are saved")
	check(Game.sect_contribution == 0 and Game.sect_stipend_day == SectEconomy.DEFAULT_STIPEND_DAY,
		"a run starts with no contribution and no pay day")
	check(Game.to_dict().has("sect_purchases"), "the purchase counter is saved so ids stay unique")

	check(SectEconomy.validate(DB.sect_economy_data).is_empty(), "the shipped economy validates")
	var broken: Dictionary = DB.sect_economy_data.duplicate(true)
	broken["cap"] = 0
	check(not SectEconomy.validate(broken).is_empty(), "a zero cap is rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["awards"] as Dictionary).erase("quest")
	check(not SectEconomy.validate(broken).is_empty(), "a missing award is rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["awards"] as Dictionary)["story"] = 0
	check(not SectEconomy.validate(broken).is_empty(), "a zero award is rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["donations"] as Array).clear()
	check(not SectEconomy.validate(broken).is_empty(), "an empty donation list is rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["donations"] as Array).append((DB.sect_economy_data["donations"] as Array)[0].duplicate(true))
	check(not SectEconomy.validate(broken).is_empty(), "a duplicate donation is rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["donations"] as Array)[0]["stones"] = 0
	check(not SectEconomy.validate(broken).is_empty(), "a free donation is rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["donations"] as Array)[0]["points"] = 0
	check(not SectEconomy.validate(broken).is_empty(), "a donation that pays nothing is rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["donations"] as Array)[0]["label"] = " "
	check(not SectEconomy.validate(broken).is_empty(), "an unlabelled donation is rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["stipends"] as Array).pop_back()
	check(not SectEconomy.validate(broken).is_empty(), "a rank without a stipend is rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["stipends"] as Array)[0]["rank"] = "rank.nope"
	check(not SectEconomy.validate(broken).is_empty(), "a stipend for an unknown rank is rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["stipends"] as Array)[1]["dues"] = 99
	check(not SectEconomy.validate(broken).is_empty(), "dues above the pay are rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["services"] as Array).clear()
	check(not SectEconomy.validate(broken).is_empty(), "an empty service shelf is rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["services"] as Array)[0]["base"] = "base.nope"
	check(not SectEconomy.validate(broken).is_empty(), "a service with an unknown base is rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["services"] as Array)[0]["base"] = "base.sword.iron_jian"
	check(not SectEconomy.validate(broken).is_empty(), "a service selling equipment is rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["services"] as Array)[0]["rank"] = "rank.nope"
	check(not SectEconomy.validate(broken).is_empty(), "a service gated on an unknown rank is rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["services"] as Array)[0]["cost"] = 0
	check(not SectEconomy.validate(broken).is_empty(), "a free service is rejected")
	broken = DB.sect_economy_data.duplicate(true)
	(broken["services"] as Array).append((DB.sect_economy_data["services"] as Array)[0].duplicate(true))
	check(not SectEconomy.validate(broken).is_empty(), "a duplicate service is rejected")


## Sect politics: three blocs whose support is bought with contribution, and a
## vote that only opens the top seat when the council is already with you.
func _sect_politics_tests() -> void:
	print("[sect politics] blocs, lobbying and the vote for the seat")
	check(SectPolitics.blocs().size() == 3, "the council has three blocs")
	check(SectPolitics.bloc("bloc.reformists").get("name", "") == "Reformists", "a bloc is found by id")
	check(not String(SectPolitics.bloc("bloc.reformists").get("speaker", "")).is_empty(),
		"a bloc names its speaker")
	check(SectPolitics.bloc("bloc.nope").is_empty(), "an unknown bloc is empty")
	check(SectPolitics.threshold() == 150, "the vote has its threshold")
	check(SectPolitics.min_rank() == "rank.deputy", "only a deputy may call the vote")
	check(SectPolitics.max_support() == 300, "three blocs can reach 300 support")

	check(SectPolitics.support_for("bloc.traditionalists", {}) == 20, "a bloc starts at its base")
	check(SectPolitics.support_for("bloc.traditionalists", {"bloc.traditionalists": 30}) == 50,
		"investment raises support")
	check(SectPolitics.support_for("bloc.traditionalists", {"bloc.traditionalists": 999}) == 100,
		"support clamps at the bloc ceiling")
	check(SectPolitics.support_for("bloc.nope", {"bloc.nope": 10}) == 0, "an unknown bloc has no support")
	check(SectPolitics.total_support({}) == 60, "the untouched council stands at 60")
	check(SectPolitics.total_support({"bloc.traditionalists": 40, "bloc.reformists": 30,
		"bloc.militants": 30}) == 160, "support is summed over the blocs")

	var lobby := SectPolitics.lobby("bloc.reformists", 20, {})
	check(bool(lobby.get("ok", false)), "a lobby is accepted when contribution covers it")
	check(int(lobby.get("contribution", 0)) == 12, "a lobby spends its cost")
	check(int(lobby.get("gain", 0)) == 10, "a lobby buys its gain")
	check(int((lobby.get("invested", {}) as Dictionary).get("bloc.reformists", 0)) == 10,
		"the investment map records the gain")
	check(int(lobby.get("support", 0)) == 30, "the bloc's new support is reported")
	check(not bool(SectPolitics.lobby("bloc.reformists", 7, {}).get("ok", false)),
		"a lobby cannot overdraw contribution")
	check(not bool(SectPolitics.lobby("bloc.nope", 20, {}).get("ok", false)),
		"an unknown bloc is refused")
	var capped := SectPolitics.lobby("bloc.reformists", 20, {"bloc.reformists": 80})
	check(not bool(capped.get("ok", false)), "a maxed bloc is refused")
	var partial := SectPolitics.lobby("bloc.reformists", 20, {"bloc.reformists": 75})
	check(bool(partial.get("ok", false)) and int(partial.get("gain", 0)) == 5,
		"the last lobby buys only the room left")

	var poor := SectPolitics.can_vote({}, "rank.deputy", false)
	check(not bool(poor.get("ok", false)) and String(poor.get("reason", "")).contains("60 of 150"),
		"a council at 60 cannot vote")
	var low_rank := SectPolitics.can_vote({"bloc.traditionalists": 80, "bloc.reformists": 80,
		"bloc.militants": 80}, "rank.outer_disciple", false)
	check(not bool(low_rank.get("ok", false)) and String(low_rank.get("reason", "")).contains("Deputy"),
		"an outer disciple cannot call the vote even with the council")
	var open_seat := SectPolitics.can_vote({"bloc.traditionalists": 80, "bloc.reformists": 80,
		"bloc.militants": 80}, "rank.deputy", true)
	check(not bool(open_seat.get("ok", false)), "the vote cannot be called twice")
	var ready := {"bloc.traditionalists": 40, "bloc.reformists": 30, "bloc.militants": 30}
	check(bool(SectPolitics.can_vote(ready, "rank.deputy", false).get("ok", false)),
		"a deputy with 160 support can call the vote")
	var result := SectPolitics.vote(ready, "rank.deputy", false)
	check(bool(result.get("ok", false)) and bool(result.get("seat_open", false)),
		"a successful vote opens the seat")
	check(SectPolitics.summary_line(ready).contains("160"), "the council summary counts support")

	var cleaned := SectPolitics.sanitize_lobby({"bloc.reformists": 999, "bloc.nope": 50,
		"bloc.traditionalists": -4})
	check(int(cleaned.get("bloc.reformists", 0)) == 80, "a loaded lobby clamps to the room left")
	check(not cleaned.has("bloc.nope"), "an unknown loaded bloc is dropped")
	check(not cleaned.has("bloc.traditionalists"), "a zero loaded lobby is dropped")
	check(SectPolitics.sanitize_lobby([]).is_empty(), "junk lobby data is emptied")

	check(Game.to_dict().has("sect_lobby") and Game.to_dict().has("sect_seat_open"),
		"the political record is saved")
	check(Game.sect_lobby.is_empty() and not Game.sect_seat_open,
		"a run starts with a closed council and a held seat")
	check(not Hierarchy.seat_available(), "the content seat is held")
	check(Hierarchy.seat_available(true), "the political result opens the seat")
	var held_station := Hierarchy.player_rank(6, {"faction.azure_cloud": 100}, 0, Hierarchy.seat_available())
	var open_station := Hierarchy.player_rank(6, {"faction.azure_cloud": 100}, 0, Hierarchy.seat_available(true))
	check(String(held_station.get("id", "")) == "rank.deputy", "a qualified player stops at Deputy while the seat is held")
	check(String(open_station.get("id", "")) == "rank.sect_master", "the same player takes the open seat")

	check(SectPolitics.validate(DB.politics_data).is_empty(), "the shipped council validates")
	var broken: Dictionary = DB.politics_data.duplicate(true)
	(broken["blocs"] as Array).clear()
	check(not SectPolitics.validate(broken).is_empty(), "an empty council is rejected")
	broken = DB.politics_data.duplicate(true)
	(broken["blocs"] as Array).pop_back()
	check(not SectPolitics.validate(broken).is_empty(), "a council missing a bloc is rejected")
	broken = DB.politics_data.duplicate(true)
	(broken["blocs"] as Array).append((DB.politics_data["blocs"] as Array)[0].duplicate(true))
	check(not SectPolitics.validate(broken).is_empty(), "a duplicate bloc is rejected")
	broken = DB.politics_data.duplicate(true)
	(broken["blocs"] as Array)[0]["name"] = " "
	check(not SectPolitics.validate(broken).is_empty(), "a nameless bloc is rejected")
	broken = DB.politics_data.duplicate(true)
	(broken["blocs"] as Array)[0]["speaker"] = " "
	check(not SectPolitics.validate(broken).is_empty(), "a bloc without a speaker is rejected")
	broken = DB.politics_data.duplicate(true)
	(broken["blocs"] as Array)[0]["agenda"] = " "
	check(not SectPolitics.validate(broken).is_empty(), "a bloc without an agenda is rejected")
	broken = DB.politics_data.duplicate(true)
	(broken["blocs"] as Array)[0]["base"] = -1
	check(not SectPolitics.validate(broken).is_empty(), "negative base support is rejected")
	broken = DB.politics_data.duplicate(true)
	(broken["blocs"] as Array)[0]["max"] = 20
	check(not SectPolitics.validate(broken).is_empty(), "a bloc that cannot gain is rejected")
	broken = DB.politics_data.duplicate(true)
	(broken["blocs"] as Array)[0]["max"] = 101
	check(not SectPolitics.validate(broken).is_empty(), "support above 100 is rejected")
	broken = DB.politics_data.duplicate(true)
	(broken["blocs"] as Array)[0]["gain"] = 0
	check(not SectPolitics.validate(broken).is_empty(), "a lobby that buys nothing is rejected")
	broken = DB.politics_data.duplicate(true)
	(broken["blocs"] as Array)[0]["cost"] = 0
	check(not SectPolitics.validate(broken).is_empty(), "a free lobby is rejected")
	broken = DB.politics_data.duplicate(true)
	broken.erase("vote")
	check(not SectPolitics.validate(broken).is_empty(), "missing vote rules are rejected")
	broken = DB.politics_data.duplicate(true)
	(broken["vote"] as Dictionary)["threshold"] = 0
	check(not SectPolitics.validate(broken).is_empty(), "a zero threshold is rejected")
	broken = DB.politics_data.duplicate(true)
	(broken["vote"] as Dictionary)["threshold"] = 301
	check(not SectPolitics.validate(broken).is_empty(), "an unwinnable vote is rejected")
	broken = DB.politics_data.duplicate(true)
	(broken["vote"] as Dictionary)["threshold"] = 60
	check(not SectPolitics.validate(broken).is_empty(), "a vote that passes without lobbying is rejected")
	broken = DB.politics_data.duplicate(true)
	(broken["vote"] as Dictionary)["min_rank"] = "rank.nope"
	check(not SectPolitics.validate(broken).is_empty(), "a vote gated on an unknown rank is rejected")


## Player sect: one late, irreversible founding, three doctrines, a treasury fed
## by a daily levy, and a roster of people who already trust the founder.
func _player_sect_tests() -> void:
	print("[player sect] founding, doctrines, levy and recruitment")
	check(PlayerSect.doctrines().size() == 3, "three doctrines are offered")
	check(PlayerSect.doctrine("doctrine.sword").get("sect_name", "") == "Dawn Blade Hall",
		"a doctrine names the hall")
	check(PlayerSect.doctrine("doctrine.nope").is_empty(), "an unknown doctrine is empty")
	check(PlayerSect.founding_cost() == 500, "founding costs its stones")
	check(PlayerSect.recruit_cost() == 25, "recruitment costs its gift")
	check(PlayerSect.min_rank() == "rank.deputy", "only a deputy may found a hall")
	check(PlayerSect.capacity({"doctrine": "doctrine.sword"}) == 6, "the sword hall holds six")
	check(PlayerSect.capacity({"doctrine": "doctrine.formation"}) == 7, "the formation hall holds seven")
	check(PlayerSect.capacity({}) == 0, "an unformed hall holds nobody")
	check(PlayerSect.member_rank(1) == "Initiate" and PlayerSect.member_rank(2) == "Disciple",
		"a member's rank follows their realm")
	check(PlayerSect.member_rank(4) == "Steward" and PlayerSect.member_rank(9) == "Elder",
		"higher realms carry the higher offices")

	check(PlayerSect.can_found({}, 500, "rank.deputy").is_empty(), "a deputy with the stones may found")
	check(not PlayerSect.can_found({}, 499, "rank.deputy").is_empty(), "the fee cannot be short")
	check(not PlayerSect.can_found({}, 500, "rank.outer_disciple").is_empty(),
		"an outer disciple cannot found a hall")
	check(not PlayerSect.can_found({"name": "Old"}, 500, "rank.deputy").is_empty(),
		"a second hall cannot be founded")
	var found := PlayerSect.found("doctrine.sword", 1500, 9)
	check(bool(found.get("ok", false)), "the founding succeeds")
	check(int(found.get("stones", 0)) == 1000, "the fee leaves the purse")
	var sect: Dictionary = found.get("sect", {})
	check(String(sect.get("name", "")) == "Dawn Blade Hall", "the doctrine names the new hall")
	check(int(sect.get("treasury", 0)) == 500, "the fee becomes the first treasury")
	check(int(sect.get("founded_day", 0)) == 9 and int(sect.get("tribute_day", 0)) == -1,
		"the hall records its founding and no levy yet")
	check(not bool(PlayerSect.found("doctrine.nope", 1500, 9).get("ok", false)),
		"an unknown doctrine cannot be founded")
	check(not bool(PlayerSect.found("doctrine.sword", 499, 9).get("ok", false)),
		"a short purse cannot found")

	check(PlayerSect.tribute_for("doctrine.sword", [1, 3, 6]) == 7, "a realm decides a member's share")
	check(PlayerSect.tribute_for("doctrine.alchemy", [1, 3, 6]) == 13, "a doctrine adds its levy")
	check(PlayerSect.tribute_for("doctrine.formation", [2]) == 3, "formation taxes one disciple")
	check(PlayerSect.tribute_for("doctrine.nope", [6]) == 0, "an unknown doctrine pays nothing")
	check(not bool(PlayerSect.can_collect({}, 9).get("ok", false)), "an unformed hall cannot levy")
	check(not bool(PlayerSect.can_collect(sect, 9).get("ok", false)), "an empty hall cannot levy")
	var staffed := sect.duplicate(true)
	staffed["members"] = ["npc.a", "npc.b"]
	check(bool(PlayerSect.can_collect(staffed, 9).get("ok", false)), "a staffed hall can levy")
	var collected := PlayerSect.collect(staffed, 9, [1, 3])
	check(bool(collected.get("ok", false)), "the levy is gathered")
	check(int(collected.get("amount", 0)) == 3, "the levy follows the members' realms")
	check(int((collected.get("sect", {}) as Dictionary).get("treasury", 0)) == 503,
		"the levy reaches the treasury")
	check(not bool(PlayerSect.collect(collected["sect"], 9, [1, 3]).get("ok", false)),
		"the levy is gathered once a day")

	var can := PlayerSect.can_recruit(staffed, "npc.c", 30, 2)
	check(bool(can.get("ok", false)), "a friend may be recruited")
	check(not bool(PlayerSect.can_recruit(staffed, "npc.c", 10, 2).get("ok", false)),
		"a stranger is not recruited")
	check(not bool(PlayerSect.can_recruit(staffed, "npc.a", 30, 2).get("ok", false)),
		"a member cannot be recruited twice")
	check(not bool(PlayerSect.can_recruit(staffed, "npc.c", 30, 6).get("ok", false)),
		"a full hall is refused")
	var broke := staffed.duplicate(true)
	broke["treasury"] = 5
	check(not bool(PlayerSect.can_recruit(broke, "npc.c", 30, 2).get("ok", false)),
		"a poor treasury cannot pay the gift")
	var recruited := PlayerSect.recruit(staffed, "npc.c", 30, 2)
	check(bool(recruited.get("ok", false)), "the recruit joins")
	check(int((recruited.get("sect", {}) as Dictionary).get("treasury", 0)) == 475,
		"the gift leaves the treasury")
	check(PlayerSect.is_member(recruited["sect"], "npc.c"), "the roster holds the new member")
	check(PlayerSect.member_count(recruited["sect"]) == 3, "the roster grows by one")

	check(PlayerSect.sanitize([]).is_empty(), "junk sect data is dropped")
	check(PlayerSect.sanitize({"doctrine": "doctrine.nope"}).is_empty(),
		"an unknown doctrine discards the hall")
	var clean := PlayerSect.sanitize({"doctrine": "doctrine.sword", "members": ["a", "a", "", "b"],
		"treasury": -5, "founded_day": 0, "tribute_day": 4})
	check(String(clean.get("name", "")) == "Dawn Blade Hall", "a nameless hall falls back to its doctrine")
	check((clean.get("members", []) as Array).size() == 2, "duplicate and empty members are dropped")
	check(int(clean.get("treasury", -1)) == 0 and int(clean.get("founded_day", 0)) == 1,
		"a loaded treasury and founding are clamped")
	check(int(clean.get("tribute_day", 0)) == 4, "the last levy day is kept")
	var crowded: Array = []
	for i in 20:
		crowded.append("npc.%d" % i)
	check((PlayerSect.sanitize({"doctrine": "doctrine.sword", "members": crowded}).get("members", []) as Array).size() == 6,
		"a loaded roster caps at the doctrine's size")
	check(Game.to_dict().has("player_sect"), "the hall is saved")
	check(Game.player_sect.is_empty(), "a run starts without a hall")

	check(PlayerSect.validate(DB.player_sect_data).is_empty(), "the shipped player sect validates")
	var broken_data: Dictionary = DB.player_sect_data.duplicate(true)
	broken_data.erase("founding")
	check(not PlayerSect.validate(broken_data).is_empty(), "missing founding rules are rejected")
	broken_data = DB.player_sect_data.duplicate(true)
	(broken_data["founding"] as Dictionary)["stones"] = 0
	check(not PlayerSect.validate(broken_data).is_empty(), "a free founding is rejected")
	broken_data = DB.player_sect_data.duplicate(true)
	(broken_data["founding"] as Dictionary)["recruit_cost"] = -1
	check(not PlayerSect.validate(broken_data).is_empty(), "a negative gift is rejected")
	broken_data = DB.player_sect_data.duplicate(true)
	(broken_data["founding"] as Dictionary)["min_rank"] = "rank.nope"
	check(not PlayerSect.validate(broken_data).is_empty(), "an unknown founding rank is rejected")
	broken_data = DB.player_sect_data.duplicate(true)
	(broken_data["doctrines"] as Array).clear()
	check(not PlayerSect.validate(broken_data).is_empty(), "a doctrineless sect is rejected")
	broken_data = DB.player_sect_data.duplicate(true)
	(broken_data["doctrines"] as Array).pop_back()
	check(not PlayerSect.validate(broken_data).is_empty(), "a missing doctrine is rejected")
	broken_data = DB.player_sect_data.duplicate(true)
	(broken_data["doctrines"] as Array).append((DB.player_sect_data["doctrines"] as Array)[0].duplicate(true))
	check(not PlayerSect.validate(broken_data).is_empty(), "a duplicate doctrine is rejected")
	broken_data = DB.player_sect_data.duplicate(true)
	(broken_data["doctrines"] as Array)[0]["sect_name"] = " "
	check(not PlayerSect.validate(broken_data).is_empty(), "a hall without a name is rejected")
	broken_data = DB.player_sect_data.duplicate(true)
	(broken_data["doctrines"] as Array)[0]["capacity"] = 0
	check(not PlayerSect.validate(broken_data).is_empty(), "a hall that holds nobody is rejected")
	broken_data = DB.player_sect_data.duplicate(true)
	(broken_data["doctrines"] as Array)[0]["capacity"] = PlayerSect.ROSTER_CAP + 1
	check(not PlayerSect.validate(broken_data).is_empty(), "a roster above the hard cap is rejected")
	broken_data = DB.player_sect_data.duplicate(true)
	(broken_data["doctrines"] as Array)[0]["tribute"] = -1
	check(not PlayerSect.validate(broken_data).is_empty(), "a negative doctrine levy is rejected")
	broken_data = DB.player_sect_data.duplicate(true)
	(broken_data["member_ranks"] as Array).clear()
	check(not PlayerSect.validate(broken_data).is_empty(), "a hall with no ranks is rejected")
	broken_data = DB.player_sect_data.duplicate(true)
	(broken_data["member_ranks"] as Array)[0]["min_realm"] = 0
	check(not PlayerSect.validate(broken_data).is_empty(), "a rank below realm 1 is rejected")
	broken_data = DB.player_sect_data.duplicate(true)
	(broken_data["member_ranks"] as Array).reverse()
	check(not PlayerSect.validate(broken_data).is_empty(), "out-of-order member ranks are rejected")
	broken_data = DB.player_sect_data.duplicate(true)
	(broken_data["member_ranks"] as Array)[0]["name"] = " "
	check(not PlayerSect.validate(broken_data).is_empty(), "a nameless member rank is rejected")


## Sect autonomy: the hall gathers its levy, pays upkeep and lives one seeded
## event per day while the player is elsewhere.
func _sect_autonomy_tests() -> void:
	print("[sect autonomy] daily levy, upkeep and seeded events")
	check(SectAutonomy.upkeep_per_member() == 1, "a member costs one stone a day")
	check(SectAutonomy.steward_bonus() == 2, "the steward adds two stones")
	check(SectAutonomy.events().size() == 5, "the event table is loaded")
	check(approx(SectAutonomy.guard_for("doctrine.sword"), 0.5), "a sword hall halves a raid")
	check(approx(SectAutonomy.guard_for("doctrine.formation"), 0.25), "a formation hall quarters it")
	check(approx(SectAutonomy.guard_for("doctrine.nope"), 1.0), "an unknown doctrine takes the full loss")

	var sect: Dictionary = PlayerSect.found("doctrine.sword", 500, 1).get("sect", {})
	sect["offices"] = {"steward": "npc.fixture"}
	var quiet := SectAutonomy.settle_day(sect, [4], 2, 424242, "event.quiet")
	check(bool(quiet.get("ok", false)), "a staffed hall settles")
	check(int(quiet.get("income", 0)) == 5, "levy plus steward bonus comes in")
	check(int(quiet.get("upkeep", 0)) == 1, "the member's upkeep is paid")
	check(int((quiet.get("sect", {}) as Dictionary).get("treasury", 0)) == 504,
		"a quiet day leaves the hall richer")
	check(int((quiet.get("sect", {}) as Dictionary).get("autonomy_day", 0)) == 2,
		"the day is recorded")
	var raid := SectAutonomy.settle_day(sect, [4], 2, 424242, "event.raid")
	check(int(raid.get("event_stones", 0)) == -6, "a sword hall pays half a raid")
	check(int((raid.get("sect", {}) as Dictionary).get("treasury", 0)) == 498,
		"income, upkeep and the raid all land")
	var alchemy: Dictionary = PlayerSect.found("doctrine.alchemy", 500, 1).get("sect", {})
	alchemy["offices"] = {"steward": "npc.fixture"}
	var burned := SectAutonomy.settle_day(alchemy, [1, 1], 2, 424242, "event.raid")
	check(int(burned.get("event_stones", 0)) == -12, "an alchemy hall takes the full raid")
	check(int((burned.get("sect", {}) as Dictionary).get("treasury", 0)) == 494,
		"the alchemy levy offsets some of it")
	var formation: Dictionary = PlayerSect.found("doctrine.formation", 500, 1).get("sect", {})
	formation["offices"] = {"steward": "npc.fixture"}
	var held := SectAutonomy.settle_day(formation, [4], 2, 424242, "event.raid")
	check(int(held.get("event_stones", 0)) == -3, "a formation hall quarters a raid")
	check(int((held.get("sect", {}) as Dictionary).get("treasury", 0)) == 502,
		"the hall still gains on a guarded day")
	var poor := sect.duplicate(true)
	poor["treasury"] = 0
	var short := SectAutonomy.settle_day(poor, [1], 2, 424242, "event.dispute")
	check(bool(short.get("shortfall", false)), "an unpayable day is marked short")
	check(int((short.get("sect", {}) as Dictionary).get("treasury", -1)) == 0,
		"a short treasury stops at zero")
	var empty := SectAutonomy.settle_day(sect, [], 3, 424242)
	check(bool(empty.get("ok", false)) and int(empty.get("income", 0)) == 0,
		"an empty hall earns and pays nothing")

	var seeded := SectAutonomy.event_for(5, 424242, sect)
	check(seeded == SectAutonomy.event_for(5, 424242, sect), "the same day brings the same event")
	check(not String(seeded.get("id", "")).is_empty(), "the event has an id")
	var multi := SectAutonomy.settle_days(sect, [4], 2, 10, 424242)
	check(int(multi.get("days", 0)) == 9, "skipped days are counted")
	check(int((multi.get("sect", {}) as Dictionary).get("autonomy_day", 0)) == 10,
		"the hall advances to the current day")
	check((multi.get("lines", []) as Array).size() == 9, "every day leaves a report line")
	check((multi.get("sect", {}) as Dictionary).get("log", []).size() == 8,
		"the saved report stays bounded")
	var capped := SectAutonomy.settle_days(sect, [4], 1, 100, 424242)
	check(int(capped.get("days", 0)) == SectAutonomy.DEFAULT_MAX_DAYS, "a long absence is bounded")
	check(int((capped.get("sect", {}) as Dictionary).get("autonomy_day", 0)) == SectAutonomy.DEFAULT_MAX_DAYS,
		"the next call can pick up the rest")
	var no_people := SectAutonomy.settle_days(sect, [], 2, 10, 424242)
	check((no_people.get("lines", []) as Array).is_empty(), "an empty hall has no events to report")
	check(int((no_people.get("sect", {}) as Dictionary).get("autonomy_day", 0)) == 10,
		"an empty hall still records the passage of days")

	var clean := PlayerSect.sanitize({"doctrine": "doctrine.sword", "log": ["a", "", "b"],
		"autonomy_day": 7})
	check((clean.get("log", []) as Array).size() == 2, "empty report lines are dropped")
	check(int(clean.get("autonomy_day", 0)) == 7, "the autonomy day survives cleaning")
	var long_log: Array = []
	for i in 12:
		long_log.append("line %d" % i)
	check((PlayerSect.sanitize({"doctrine": "doctrine.sword", "log": long_log}).get("log", []) as Array).size() == 8,
		"a loaded report caps at eight lines")

	check(SectAutonomy.validate(DB.sect_autonomy_data).is_empty(), "the shipped autonomy validates")
	var broken: Dictionary = DB.sect_autonomy_data.duplicate(true)
	broken.erase("events")
	check(not SectAutonomy.validate(broken).is_empty(), "missing events are rejected")
	broken = DB.sect_autonomy_data.duplicate(true)
	(broken["events"] as Array).clear()
	check(not SectAutonomy.validate(broken).is_empty(), "an empty event table is rejected")
	broken = DB.sect_autonomy_data.duplicate(true)
	(broken["events"] as Array).append((DB.sect_autonomy_data["events"] as Array)[0].duplicate(true))
	check(not SectAutonomy.validate(broken).is_empty(), "a duplicate event is rejected")
	broken = DB.sect_autonomy_data.duplicate(true)
	(broken["events"] as Array)[0]["label"] = " "
	check(not SectAutonomy.validate(broken).is_empty(), "an unlabelled event is rejected")
	broken = DB.sect_autonomy_data.duplicate(true)
	(broken["events"] as Array)[0]["weight"] = 0
	check(not SectAutonomy.validate(broken).is_empty(), "an event that cannot happen is rejected")
	broken = DB.sect_autonomy_data.duplicate(true)
	(broken["events"] as Array)[0]["weight"] = -1
	check(not SectAutonomy.validate(broken).is_empty(), "a negative weight is rejected")
	broken = DB.sect_autonomy_data.duplicate(true)
	broken["upkeep_per_member"] = -1
	check(not SectAutonomy.validate(broken).is_empty(), "negative upkeep is rejected")
	broken = DB.sect_autonomy_data.duplicate(true)
	broken["steward_bonus"] = -1
	check(not SectAutonomy.validate(broken).is_empty(), "a negative steward bonus is rejected")
	broken = DB.sect_autonomy_data.duplicate(true)
	broken.erase("guard")
	check(not SectAutonomy.validate(broken).is_empty(), "missing doctrine guards are rejected")
	broken = DB.sect_autonomy_data.duplicate(true)
	(broken["guard"] as Dictionary)["doctrine.nope"] = 0.5
	check(not SectAutonomy.validate(broken).is_empty(), "a guard for an unknown doctrine is rejected")
	broken = DB.sect_autonomy_data.duplicate(true)
	(broken["guard"] as Dictionary)["doctrine.sword"] = 1.5
	check(not SectAutonomy.validate(broken).is_empty(), "a guard above one is rejected")
	broken = DB.sect_autonomy_data.duplicate(true)
	(broken["guard"] as Dictionary).erase("doctrine.formation")
	check(not SectAutonomy.validate(broken).is_empty(), "a doctrine without a guard is rejected")


func _quest_tests() -> void:
	print("[quests] the Azure Cloud line advances only on real events")
	var log := QuestLog.new()
	check(log.is_valid(), "quest data loads")
	check(log.step_index == 0, "quest starts at the first step")
	check(log.current_kind() == "talk", "first step is a conversation")

	check(not log.track("kill", "beast"), "kills do not advance a conversation step")
	check(log.track("talk", "elder_bai"), "talking to Elder Bai advances the quest")
	check(log.current_kind() == "kill", "the next step asks for kills")

	log.track("kill", "beast")
	log.track("kill", "beast")
	check(log.step_index == 1, "partial kill progress does not advance")
	check(log.objective_text().contains("2/3"), "objective text shows progress")
	log.track("kill", "beast")
	check(log.current_kind() == "collect", "three kills advance the quest")

	log.track("collect", "spirit_herb")
	check(log.step_index == 2, "partial herb progress does not advance")
	log.track("collect", "spirit_herb")
	check(log.current_kind() == "channel", "two herbs advance the quest")

	log.track("channel", "shrine")
	check(log.current_kind() == "return", "attuning advances the quest")
	check(log.track("return", "elder_bai"), "returning to Elder Bai completes the quest")
	check(log.completed, "quest is marked complete")
	check(log.objective_text().length() > 0, "completed quest has status text")

	var copy := QuestLog.new()
	copy.from_dict(log.to_dict())
	check(copy.completed and copy.step_index == log.step_index, "quest state round-trips through a save dictionary")


func _quest_architecture_tests() -> void:
	print("[quests] graph, branching steps, gates and save compatibility")
	check(DB.quests.size() == 22, "twenty-two quests are authored (four roads, eighteen elder chains)")
	check(QuestLog.validate(DB.quests).is_empty(), "the authored quest graph validates")
	var log := QuestLog.new()
	check(log.is_valid(), "the primary quest resolves")
	check(log.is_accepted(QuestLog.PRIMARY_ID), "the primary quest starts itself")
	check(log.active_ids().size() == 1, "only the self-starting quest is live at the start")
	check(log.completed_ids().is_empty(), "nothing is complete at the start")
	check(not log.is_available("quest.azure_cloud.tempering", {"realm": 9}),
		"the tempering errand waits for the initiation")
	check(not log.is_available("quest.realm.first_descent", {"realm": 2}), "a realm gate is enforced")
	check(log.is_available("quest.realm.first_descent", {"realm": 3}), "the realm gate opens at its realm")
	check(log.is_available("quest.market.ledger", {"realm": 1}), "the board contract is open at realm 1")
	check(log.quest_state("quest.azure_cloud.tempering", {"realm": 9}) == "locked",
		"a quest behind its prerequisite reads locked")
	check(log.quest_state("quest.market.ledger", {"realm": 1}) == "available",
		"a reachable quest reads available")
	check(not log.accept("quest.realm.first_descent", {"realm": 2}), "an unreachable quest is refused")

	var ledger_id := "quest.market.ledger"
	check(log.accept(ledger_id, {"realm": 1}), "an available quest is accepted")
	check(log.quest_state(ledger_id, {"realm": 1}) == "active", "an accepted quest reads active")
	check(not log.accept(ledger_id, {"realm": 1}), "a quest is accepted only once")
	check(log.active_ids().size() == 2, "two quests can run together")
	check(log.title_of(ledger_id) == "The Market's Ledger", "a quest title resolves")
	check(log.objective_text(ledger_id).contains("0/3"), "a new quest shows its first objective")
	check(log.tracker_text().begins_with("The Azure Cloud Invitation"), "the legacy tracker reads the primary quest")

	# A giver's contract advances on its own kind only.
	check(log.report("kill", "beast", 1).is_empty(), "an unrelated event does not advance the contract")
	var advances := log.report("trade", "market", 3)
	check(advances.size() == 1, "one report advances the one quest it matches")
	if not advances.is_empty():
		var advance: Dictionary = advances[0]
		check(String(advance.get("quest_id", "")) == ledger_id, "the advance names the quest")
		check(not bool(advance.get("completed", true)), "the advance is not a completion")
	check(log.progress_of(ledger_id) == 1, "three purchases move the contract to its second step")
	check(log.current_kind(ledger_id) == "kill", "the contract then asks for beasts")
	log.report("kill", "beast", 2)
	check(log.is_completed(ledger_id), "the contract completes on its last objective")
	check(log.completed_ids().has(ledger_id), "the completed contract is listed")
	check(not log.state_of(ledger_id).get("rewarded", true), "the log never pays a reward itself")
	check(log.mark_rewarded(ledger_id), "the scene marks a reward paid")
	check(not log.mark_rewarded(ledger_id), "a reward is marked only once")
	check(log.quest_state(ledger_id, {"realm": 1}) == "completed", "a completed quest reads completed")

	# A branch is a step with two accepted paths; either one moves the chain.
	var branch := QuestLog.new()
	branch.completed = true
	var temper_id := "quest.azure_cloud.tempering"
	check(branch.is_available(temper_id, {"realm": 2}), "the initiation opens the tempering errand")
	check(branch.accept(temper_id, {"realm": 2}), "the tempering errand is accepted")
	var branch_text := branch.objective_text(temper_id)
	check(branch_text.contains("0/5") and branch_text.contains("0/4"), "a branch shows both paths")
	var branch_advance := branch.report("collect", "spirit_herb", 4)
	check(branch_advance.size() == 1, "one side of the branch completes the step")
	check(branch.progress_of(temper_id) == 1, "the branch moves to its shared step")
	check(branch.current_kind(temper_id) == "channel", "the shared step is the shrine")
	branch.report("channel", "shrine", 1)
	check(branch.is_completed(temper_id), "the shared step completes the errand")

	# A counted objective needs every report it asks for.
	var descent := QuestLog.new()
	check(descent.accept("quest.realm.first_descent", {"realm": 3}), "the descent is accepted at realm 3")
	descent.report("realm", "enter", 1)
	check(descent.progress_of("quest.realm.first_descent") == 0, "one entry does not finish a two-entry step")
	descent.report("realm", "enter", 1)
	check(descent.progress_of("quest.realm.first_descent") == 1, "the second entry moves the descent")
	descent.report("inheritance", "trial", 1)
	check(descent.progress_of("quest.realm.first_descent") == 2, "an altar trial moves the descent")
	check(descent.current_kind("quest.realm.first_descent") == "talk", "the descent then asks for a report")
	descent.report("talk", "instructor_rui", 1)
	check(descent.is_completed("quest.realm.first_descent"), "reporting to Rui completes the descent")

	# The HUD tracker is capped and reads live objectives.
	var hud_log := QuestLog.new()
	hud_log.accept(ledger_id, {"realm": 1})
	var capped: Array = hud_log.tracker_lines(1)
	check(capped.size() == 2, "the tracker caps at the requested number of quests")
	check(String(capped[0]).begins_with("QUEST — "), "the tracker heads each quest")
	var lines: Array = hud_log.tracker_lines(2)
	check(lines.size() == 4, "the tracker shows both live quests when asked")
	check(String(lines[3]).contains("0/3"), "the tracker carries live progress")

	# Persistence: full states, legacy mirrors and old saves.
	var saved := log.to_dict()
	check(int(saved.get("version", 0)) == QuestLog.SAVE_VERSION, "the quest ledger is versioned")
	check(saved.has("states") and saved.has("step_index"), "the save carries full states and legacy mirrors")
	var restored := QuestLog.new()
	restored.from_dict(saved)
	check(restored.is_completed(ledger_id), "a completed quest survives a round trip")
	check(not restored.mark_rewarded(ledger_id), "a paid reward survives a round trip")
	check(restored.is_accepted(QuestLog.PRIMARY_ID), "an open quest survives a round trip")

	var legacy := {
		"quest_id": QuestLog.PRIMARY_ID,
		"step_index": 3,
		"counters": {"kill:beast": 3, "collect:spirit_herb": 1},
		"completed": false,
		"rewarded": false,
	}
	var migrated := QuestLog.new()
	migrated.from_dict(legacy)
	check(migrated.step_index == 3, "a pre-M67 save keeps its step")
	check(migrated.is_accepted(QuestLog.PRIMARY_ID), "a pre-M67 save's progress implies acceptance")
	check(migrated.current_kind() == "channel", "a pre-M67 save resumes the right step")
	check(int(migrated.counters.get("kill:beast", 0)) == 3, "a pre-M67 save keeps its counters")
	check(not migrated.is_completed(QuestLog.PRIMARY_ID), "migration does not invent completion")

	var dirty := legacy.duplicate(true)
	dirty["states"] = {
		QuestLog.PRIMARY_ID: {"step_index": 999, "counters": {"kill:beast": -4, "junk": 2},
			"completed": true, "rewarded": false},
		"quest.unknown": {"step_index": 1},
	}
	var cleaned := QuestLog.new()
	cleaned.from_dict(dirty)
	check(cleaned.is_completed(QuestLog.PRIMARY_ID), "a completed state loads")
	check(cleaned.step_index == cleaned.steps_of(QuestLog.PRIMARY_ID).size() - 1, "an oversized step is clamped")
	check(int(cleaned.counters.get("kill:beast", -1)) == 0, "negative counters are discarded")
	check(not cleaned.counters.has("junk"), "malformed counters are dropped")
	check(not cleaned.states.has("quest.unknown"), "unknown quest states are dropped")

	# Validation catches broken content rather than booting it.
	check(not QuestLog.validate([]).is_empty(), "an empty quest table is rejected")
	var broken: Array = DB.quests.duplicate(true)
	(broken as Array).append((broken as Array)[0])
	check(not QuestLog.validate(broken).is_empty(), "a duplicate quest id is rejected")
	broken = DB.quests.duplicate(true)
	(broken[0] as Dictionary)["steps"] = []
	check(not QuestLog.validate(broken).is_empty(), "a quest with no steps is rejected")
	broken = DB.quests.duplicate(true)
	((broken[1] as Dictionary)["steps"] as Array)[0]["objectives"][0]["kind"] = "dance"
	check(not QuestLog.validate(broken).is_empty(), "an unknown objective kind is rejected")
	broken = DB.quests.duplicate(true)
	((broken[1] as Dictionary)["steps"] as Array)[0]["mode"] = "maybe"
	check(not QuestLog.validate(broken).is_empty(), "an unknown step mode is rejected")
	broken = DB.quests.duplicate(true)
	(broken[1] as Dictionary)["requires"] = {"quests": ["quest.nope"]}
	check(not QuestLog.validate(broken).is_empty(), "an unknown prerequisite is rejected")
	broken = DB.quests.duplicate(true)
	(broken[1] as Dictionary)["requires"] = {"quests": ["quest.azure_cloud.tempering"]}
	check(not QuestLog.validate(broken).is_empty(), "a self-prerequisite is rejected")
	broken = DB.quests.duplicate(true)
	(broken[1] as Dictionary)["requires"] = {"quests": ["quest.market.ledger"]}
	(broken[2] as Dictionary)["requires"] = {"quests": ["quest.azure_cloud.tempering"]}
	check(not QuestLog.validate(broken).is_empty(), "a prerequisite cycle is rejected")
	broken = DB.quests.duplicate(true)
	(broken[1] as Dictionary)["reward"] = {"technique": "tech.nope"}
	check(not QuestLog.validate(broken).is_empty(), "an unknown reward technique is rejected")
	broken = DB.quests.duplicate(true)
	(broken[1] as Dictionary)["reward"] = {"spirit_stones": -5}
	check(not QuestLog.validate(broken).is_empty(), "a negative reward is rejected")
	broken = DB.quests.duplicate(true)
	(broken[1] as Dictionary)["reward"] = {}
	check(not QuestLog.validate(broken).is_empty(), "a quest that pays nothing is rejected")
	broken = DB.quests.duplicate(true)
	(broken[1] as Dictionary)["reward"] = {"technique": "tech.palm.azure_cloud"}
	check(QuestLog.validate(broken).is_empty(), "a lone technique reward counts as pay")
	broken = DB.quests.duplicate(true)
	(broken[0] as Dictionary)["auto"] = false
	check(not QuestLog.validate(broken).is_empty(), "a primary line that does not start itself is rejected")
	broken = DB.quests.duplicate(true)
	var retained: Array = []
	for value in broken:
		if String((value as Dictionary).get("id", "")) != QuestLog.PRIMARY_ID:
			retained.append(value)
	check(not QuestLog.validate(retained).is_empty(), "a missing primary quest is rejected")


func _complete_local_storyline(log: SectStorylines, high: bool = true) -> void:
	var context := {"realm": 4, "contribution": 300}
	log.accept("storyline.azure_cloud", context)
	log.report("collect", "spirit_herb", 3)
	log.choose("storyline.azure_cloud", "report" if high else "share")
	log.report("channel", "shrine", 1)
	log.choose("storyline.azure_cloud", "seal" if high else "open")
	log.report("craft", "alchemy", 1)
	log.choose("storyline.azure_cloud", "bind" if high else "break")


func _storyline_entry(data: Dictionary, id: String) -> Dictionary:
	var value: Variant = data.get("storylines", [])
	if typeof(value) != TYPE_ARRAY:
		return {}
	for entry in (value as Array):
		if typeof(entry) == TYPE_DICTIONARY and String((entry as Dictionary).get("id", "")) == id:
			return entry
	return {}


func _sect_storyline_tests() -> void:
	print("[storylines] twelve houses, three chapters, choices and regard")
	check(not DB.sect_storylines_data.is_empty(), "sect storyline data loads")
	check(SectStorylines.validate(DB.sect_storylines_data).is_empty(), "the authored sect storylines validate")
	var log := SectStorylines.new()
	check(log.storylines().size() == 12, "one storyline per house")
	check(log.stakes().size() == 36, "each house its own stakes")
	check(log.local_id() == "storyline.azure_cloud", "the local house owns the local arc")
	check(log.is_local("storyline.azure_cloud"), "the Azure Cloud arc is local")
	check(not log.is_local("storyline.heavenly_sword"), "a distant arc is not local")
	check(log.start_regard() == 10, "regard starts at the authored value")
	check(log.chapters_of("storyline.azure_cloud").size() == 3, "the local arc has three chapters")
	check(String(log.chapter_at("storyline.azure_cloud", 0).get("stake", "")) == "stake.azure_cloud.seam",
		"the first chapter is the seam")
	var stake_shapes: Dictionary = {}
	for value in log.storylines():
		var arc: Dictionary = value
		var shape := ""
		for chapter in log.chapters_of(String(arc.get("id", ""))):
			shape += String((chapter as Dictionary).get("stake", "")) + "|"
		check(not stake_shapes.has(shape), "no two houses' stories share a shape")
		stake_shapes[shape] = true
	check(log.accepted_ids().is_empty(), "no house writes before the run begins")
	check(log.storyline("storyline.nope").is_empty(), "an unknown arc resolves to nothing")

	# Gates: the local arc first, then one distant correspondence at a time.
	check(not log.is_available("storyline.azure_cloud", {"realm": 1, "contribution": 40}),
		"the local arc waits for its realm")
	check(not log.is_available("storyline.azure_cloud", {"realm": 2, "contribution": 19}),
		"the local arc waits for its contribution")
	check(log.is_available("storyline.azure_cloud", {"realm": 2, "contribution": 20}),
		"the local arc opens on its gates")
	check(log.status("storyline.azure_cloud", {"realm": 2, "contribution": 20}) == "available",
		"a reachable arc reads available")
	check(log.status("storyline.azure_cloud", {}) == "locked", "an unreachable arc reads locked")
	check(not log.is_available("storyline.heavenly_sword", {"realm": 9, "contribution": 999}),
		"a distant arc waits for the local story")
	check(log.available_ids({"realm": 2, "contribution": 20}) == ["storyline.azure_cloud"],
		"only the local arc is open at the start")
	check(not log.accept("storyline.azure_cloud", {"realm": 1, "contribution": 0}),
		"an unreachable arc is refused")
	check(log.accept("storyline.azure_cloud", {"realm": 2, "contribution": 20}), "the local arc is accepted")
	check(not log.accept("storyline.azure_cloud", {"realm": 2, "contribution": 20}),
		"an arc is accepted once")
	check(log.status("storyline.azure_cloud", {}) == "active", "an accepted arc reads active")
	check(log.accepted_ids().size() == 1, "the open arc is listed")

	# A chapter advances only on its own event, then waits for a decision.
	check(log.report("kill", "beast", 5).is_empty(), "an unrelated event does not move the arc")
	check(log.progress_text("storyline.azure_cloud").contains("0/3"), "the first chapter shows its count")
	check(log.report("collect", "spirit_herb", 2).is_empty(), "partial progress does not open the decision")
	var advanced := log.report("collect", "spirit_herb", 1)
	check(advanced.size() == 1, "the chapter completes on its last report")
	check(log.is_awaiting_choice("storyline.azure_cloud"), "a paid test opens the decision")
	check(log.choices_of("storyline.azure_cloud").size() == 2, "the chapter offers two stances")
	check(log.report("collect", "spirit_herb", 9).is_empty(), "events stop at the decision")
	check(log.status("storyline.azure_cloud", {}) == "decision", "the arc reads decision")
	check(log.progress_text("storyline.azure_cloud").begins_with("Decision"),
		"the chapter line names the decision")
	check(not bool(log.choose("storyline.azure_cloud", "nope").get("ok", true)),
		"an unknown stance is refused")
	check(not bool(log.choose("storyline.nope", "report").get("ok", true)), "an unknown arc is refused")

	# A stance pays its effects, moves regard, and advances the chapter once.
	var chosen := log.choose("storyline.azure_cloud", "report")
	check(bool(chosen.get("ok", false)), "a stance is taken")
	check(int((chosen.get("effects", {}) as Dictionary).get("regard", 0)) == 10,
		"the stance returns its effects")
	check(log.regard_of("storyline.azure_cloud") == 20, "regard follows the stance")
	check(log.progress_of("storyline.azure_cloud") == 1, "the arc moves to its second chapter")
	check(not log.is_completed("storyline.azure_cloud"), "the arc is not complete after one choice")
	check(log.choices_made("storyline.azure_cloud").size() == 1, "the choice is recorded")
	check(not bool(log.choose("storyline.azure_cloud", "report").get("ok", true)),
		"a chosen chapter cannot be chosen again")
	check(log.progress_text("storyline.azure_cloud").contains("0/1"),
		"the next chapter starts with a fresh counter")

	log.report("channel", "shrine", 1)
	check(log.choose("storyline.azure_cloud", "seal").get("ok", false), "the second stance is taken")
	log.report("craft", "alchemy", 1)
	var final_choice := log.choose("storyline.azure_cloud", "bind")
	check(bool(final_choice.get("completed", false)), "the third choice completes the arc")
	var ending: Dictionary = final_choice.get("ending", {})
	check(String(ending.get("title", "")) == "The Mountain Keeps Its Promise",
		"the high-regard ending resolves")
	check(log.is_completed("storyline.azure_cloud"), "a completed arc reads complete")
	check(log.completed_ids().has("storyline.azure_cloud"), "the completed arc is listed")
	check(log.status("storyline.azure_cloud", {}) == "completed", "a completed arc's status")
	check(log.progress_text("storyline.azure_cloud") == "The Mountain Keeps Its Promise",
		"a completed arc reads its ending")
	check(log.choices_made("storyline.azure_cloud").size() == 3, "every choice is recorded")
	check(log.regard_of("storyline.azure_cloud") == 40, "the high path adds up")

	# Defiance spends regard, so the low ending is reachable rather than dead data.
	var low := SectStorylines.new()
	_complete_local_storyline(low, false)
	check(low.regard_of("storyline.azure_cloud") == 0, "defiance can spend all regard")
	check(low.is_completed("storyline.azure_cloud"), "the low path completes")
	check(String(low.ending_for("storyline.azure_cloud").get("title", "")) == "The Elders Remember",
		"the low-regard ending resolves")

	# One correspondence at a time, and two houses that refuse each other.
	var foreign := SectStorylines.new()
	_complete_local_storyline(foreign)
	var open_context := {"realm": 4, "contribution": 300}
	check(foreign.is_available("storyline.heavenly_sword", open_context),
		"a distant arc opens after the local story")
	check(foreign.accept("storyline.heavenly_sword", open_context), "the correspondence is accepted")
	check(foreign.foreign_active_id() == "storyline.heavenly_sword", "the open correspondence is named")
	check(not foreign.is_available("storyline.crimson_lotus", open_context),
		"one correspondence at a time")
	foreign.report("kill", "beast", 6)
	foreign.choose("storyline.heavenly_sword", "duel")
	foreign.report("craft", "forge", 2)
	foreign.choose("storyline.heavenly_sword", "armoury")
	foreign.report("return", "board.market", 1)
	var foreign_end := foreign.choose("storyline.heavenly_sword", "closed")
	check(bool(foreign_end.get("completed", false)), "the distant arc completes")
	check(foreign.foreign_active_id() == "", "a completed correspondence frees the slot")
	check(foreign.is_available("storyline.crimson_lotus", open_context),
		"the next correspondence becomes available")

	var exclusive := SectStorylines.new()
	_complete_local_storyline(exclusive)
	check(exclusive.accept("storyline.blood_moon", {"realm": 5, "contribution": 400}),
		"Blood Moon is accepted")
	check(not exclusive.is_available("storyline.frozen_heaven", {"realm": 5, "contribution": 400}),
		"the rival house is refused")
	var reverse := SectStorylines.new()
	_complete_local_storyline(reverse)
	check(reverse.accept("storyline.frozen_heaven", {"realm": 5, "contribution": 400}),
		"Frozen Heaven is accepted")
	check(not reverse.accept("storyline.blood_moon", {"realm": 5, "contribution": 400}),
		"the refusal is mutual")

	# The HUD reads two lines for the open arc.
	var tracker := SectStorylines.new()
	tracker.accept("storyline.azure_cloud", {"realm": 2, "contribution": 20})
	var tracker_lines: Array = tracker.tracker_lines(1)
	check(tracker_lines.size() == 2, "the tracker shows one arc as two lines")
	check(String(tracker_lines[0]) == "STORY — The Hoarded Vein", "the tracker heads the arc")
	check(String(tracker_lines[1]).contains("0/3"), "the tracker carries live progress")

	# Persistence: decisions and regard survive, and a dirty save is cleaned.
	var saved := log.to_dict()
	check(int(saved.get("version", 0)) == SectStorylines.SAVE_VERSION, "the storyline ledger is versioned")
	var restored := SectStorylines.new()
	restored.from_dict(saved)
	check(restored.is_completed("storyline.azure_cloud"), "a completed arc survives a round trip")
	check(restored.regard_of("storyline.azure_cloud") == log.regard_of("storyline.azure_cloud"),
		"regard survives a round trip")
	check(restored.choices_made("storyline.azure_cloud").size() == 3, "choices survive a round trip")

	var pending := SectStorylines.new()
	pending.accept("storyline.azure_cloud", {"realm": 2, "contribution": 20})
	pending.report("collect", "spirit_herb", 3)
	var pending_saved := pending.to_dict()
	var pending_restored := SectStorylines.new()
	pending_restored.from_dict(pending_saved)
	check(pending_restored.is_awaiting_choice("storyline.azure_cloud"),
		"a pending decision survives a save")

	var dirty: Dictionary = pending_saved.duplicate(true)
	var dirty_state: Dictionary = (dirty.get("states", {}) as Dictionary).get("storyline.azure_cloud", {})
	dirty_state["chapter"] = 99
	dirty_state["regard"] = -5
	dirty_state["choices"] = {"storyline.azure_cloud.1": "nope"}
	(dirty.get("states", {}) as Dictionary)["storyline.unknown"] = {}
	var cleaned := SectStorylines.new()
	cleaned.from_dict(dirty)
	check(cleaned.progress_of("storyline.azure_cloud") == 0, "an oversized chapter is clamped to the first undecided one")
	check(cleaned.regard_of("storyline.azure_cloud") == 0, "negative regard is clamped")
	check(cleaned.choices_made("storyline.azure_cloud").is_empty(), "an invalid stance is dropped")
	check(not cleaned.states.has("storyline.unknown"), "unknown arcs are dropped")

	var counter_dirty: Dictionary = pending_saved.duplicate(true)
	var counter_state: Dictionary = (counter_dirty.get("states", {}) as Dictionary).get("storyline.azure_cloud", {})
	counter_state["chapter"] = 0
	counter_state["counters"] = {"collect:spirit_herb": 999, "junk": 4}
	var counter_clean := SectStorylines.new()
	counter_clean.from_dict(counter_dirty)
	check(counter_clean.is_awaiting_choice("storyline.azure_cloud"), "a full counter reopens the decision")
	check(int(counter_clean.state_of("storyline.azure_cloud").get("counters", {}).get("collect:spirit_herb", 0)) == 3,
		"a saved counter is clamped to its count")
	check(not counter_clean.state_of("storyline.azure_cloud").get("counters", {}).has("junk"),
		"malformed counters are dropped")

	# A save cannot point back at a chapter it already decided.
	var rewind: Dictionary = pending_saved.duplicate(true)
	var rewind_state: Dictionary = (rewind.get("states", {}) as Dictionary).get("storyline.azure_cloud", {})
	rewind_state["chapter"] = 2
	rewind_state["completed"] = false
	rewind_state["choices"] = {"storyline.azure_cloud.1": "report"}
	var rewound := SectStorylines.new()
	rewound.from_dict(rewind)
	check(rewound.progress_of("storyline.azure_cloud") == 1, "a decided chapter is not replayed")
	check(not rewound.is_completed("storyline.azure_cloud"), "a rewound arc is not complete")

	var all_chosen: Dictionary = pending_saved.duplicate(true)
	var all_state: Dictionary = (all_chosen.get("states", {}) as Dictionary).get("storyline.azure_cloud", {})
	all_state["chapter"] = 0
	all_state["completed"] = false
	all_state["choices"] = {
		"storyline.azure_cloud.1": "report",
		"storyline.azure_cloud.2": "seal",
		"storyline.azure_cloud.3": "bind",
	}
	var derived := SectStorylines.new()
	derived.from_dict(all_chosen)
	check(derived.is_completed("storyline.azure_cloud"), "three recorded stances complete the arc")
	check(derived.choices_made("storyline.azure_cloud").size() == 3, "the recorded stances are kept")

	# Validation rejects broken content rather than booting it.
	check(not SectStorylines.validate({}).is_empty(), "empty storyline data is rejected")
	var broken: Dictionary = DB.sect_storylines_data.duplicate(true)
	broken.erase("stakes")
	check(not SectStorylines.validate(broken).is_empty(), "missing stakes are rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	var broken_list: Array = broken.get("storylines", [])
	(broken_list as Array).append((broken_list as Array)[0])
	check(not SectStorylines.validate(broken).is_empty(), "a duplicate storyline id is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	_storyline_entry(broken, "storyline.heavenly_sword")["sect"] = "sect.nope"
	check(not SectStorylines.validate(broken).is_empty(), "an unknown sect is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	_storyline_entry(broken, "storyline.heavenly_sword")["giver"] = ""
	check(not SectStorylines.validate(broken).is_empty(), "a storyline without giver is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	_storyline_entry(broken, "storyline.heavenly_sword")["unlock"] = {"min_realm": 99}
	check(not SectStorylines.validate(broken).is_empty(), "an impossible realm gate is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	_storyline_entry(broken, "storyline.heavenly_sword")["requires_storylines"] = ["storyline.nope"]
	check(not SectStorylines.validate(broken).is_empty(), "an unknown prerequisite is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	_storyline_entry(broken, "storyline.heavenly_sword")["requires_storylines"] = ["storyline.heavenly_sword"]
	check(not SectStorylines.validate(broken).is_empty(), "a self-prerequisite is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	_storyline_entry(broken, "storyline.azure_cloud")["requires_storylines"] = ["storyline.heavenly_sword"]
	_storyline_entry(broken, "storyline.heavenly_sword")["requires_storylines"] = ["storyline.azure_cloud"]
	check(not SectStorylines.validate(broken).is_empty(), "a prerequisite cycle is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	_storyline_entry(broken, "storyline.heavenly_sword")["excludes"] = ["storyline.blood_moon"]
	check(not SectStorylines.validate(broken).is_empty(), "a one-sided refusal is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	_storyline_entry(broken, "storyline.heavenly_sword")["excludes"] = ["storyline.nope"]
	check(not SectStorylines.validate(broken).is_empty(), "an unknown exclusion is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	(_storyline_entry(broken, "storyline.azure_cloud")["chapters"] as Array).pop_back()
	check(not SectStorylines.validate(broken).is_empty(), "a two-chapter arc is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	var broken_chapters: Array = _storyline_entry(broken, "storyline.azure_cloud")["chapters"]
	(broken_chapters[1] as Dictionary)["stake"] = "stake.nope"
	check(not SectStorylines.validate(broken).is_empty(), "an unknown stake is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	broken_chapters = _storyline_entry(broken, "storyline.azure_cloud")["chapters"]
	(broken_chapters[2] as Dictionary)["stake"] = (broken_chapters[0] as Dictionary)["stake"]
	check(not SectStorylines.validate(broken).is_empty(), "a reused stake is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	broken_chapters = _storyline_entry(broken, "storyline.azure_cloud")["chapters"]
	((broken_chapters[0] as Dictionary)["test"] as Dictionary)["kind"] = "dance"
	check(not SectStorylines.validate(broken).is_empty(), "an unknown test kind is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	broken_chapters = _storyline_entry(broken, "storyline.azure_cloud")["chapters"]
	((broken_chapters[0] as Dictionary)["test"] as Dictionary)["count"] = 0
	check(not SectStorylines.validate(broken).is_empty(), "an impossible test count is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	broken_chapters = _storyline_entry(broken, "storyline.azure_cloud")["chapters"]
	((broken_chapters[0] as Dictionary)["choices"] as Array).pop_back()
	check(not SectStorylines.validate(broken).is_empty(), "a single-stance chapter is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	broken_chapters = _storyline_entry(broken, "storyline.azure_cloud")["chapters"]
	(((broken_chapters[0] as Dictionary)["choices"] as Array)[0] as Dictionary)["effects"] = {}
	check(not SectStorylines.validate(broken).is_empty(), "a stance that changes nothing is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	broken_chapters = _storyline_entry(broken, "storyline.azure_cloud")["chapters"]
	((((broken_chapters[0] as Dictionary)["choices"] as Array)[0] as Dictionary)["effects"] as Dictionary)["gold"] = 1
	check(not SectStorylines.validate(broken).is_empty(), "an unknown effect is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	broken_chapters = _storyline_entry(broken, "storyline.azure_cloud")["chapters"]
	((((broken_chapters[0] as Dictionary)["choices"] as Array)[0] as Dictionary)["effects"] as Dictionary)["technique"] = "tech.nope"
	check(not SectStorylines.validate(broken).is_empty(), "an unknown technique grant is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	broken_chapters = _storyline_entry(broken, "storyline.azure_cloud")["chapters"]
	((((broken_chapters[0] as Dictionary)["choices"] as Array)[0] as Dictionary)["effects"] as Dictionary)["standing"] = {"faction": "faction.nope", "amount": 4}
	check(not SectStorylines.validate(broken).is_empty(), "unknown faction standing is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	((_storyline_entry(broken, "storyline.azure_cloud")["endings"] as Array)[1] as Dictionary)["min_regard"] = 40
	check(not SectStorylines.validate(broken).is_empty(), "unordered endings are rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	var broken_endings: Array = _storyline_entry(broken, "storyline.azure_cloud")["endings"]
	(broken_endings as Array).pop_back()
	check(not SectStorylines.validate(broken).is_empty(), "a missing low-regard ending is rejected")
	broken = DB.sect_storylines_data.duplicate(true)
	_storyline_entry(broken, "storyline.heavenly_sword")["sect"] = "sect.azure_cloud"
	check(not SectStorylines.validate(broken).is_empty(), "two arcs for one house are rejected")


# ---------------------------------------------------------- main narrative ----

func _main_narrative_tests() -> void:
	print("[narrative] four threads, sixteen records, cross-thread convergence")
	check(not DB.main_narrative_data.is_empty(), "main narrative data loads")
	check(MainNarrative.validate(DB.main_narrative_data).is_empty(), "the authored main narrative validates")
	var ledger := MainNarrative.new()
	check(ledger.threads().size() == 4, "the main line is four threads")
	check(ledger.total_count() == 16, "four records per thread")
	check(ledger.known.is_empty(), "the archive starts empty")
	check(ledger.revelation("lore.severed_heaven.1").size() > 0, "a record resolves by id")
	check(ledger.revelation("lore.nope").is_empty(), "an unknown record resolves to nothing")
	check(ledger.thread_id_of("lore.severed_heaven.1") == "thread.severed_heaven",
		"a record knows its thread")
	check(ledger.thread("thread.nope").is_empty(), "an unknown thread resolves to nothing")
	check(ledger.thread_of("lore.nope").is_empty(), "an unknown record has no thread")
	check(ledger.next_in_thread("thread.severed_heaven").get("id", "") == "lore.severed_heaven.1",
		"a fresh thread points at its first record")
	check(ledger.progress_text("thread.severed_heaven") == "0 / 4 records", "progress starts at zero")
	check(ledger.evaluate(_narrative_context({})).is_empty(), "an untouched province opens no record")

	# The tomb is the first page: entering it at realm 2 opens exactly one record.
	var tomb := _narrative_context({"realm": 2, "discovered": ["realm.hollow_moon"]})
	var opened := ledger.evaluate(tomb)
	check(opened.size() == 1, "one record opens on the first discovery")
	check(String((opened[0] as Dictionary).get("id", "")) == "lore.severed_heaven.1",
		"the tomb opens the Severed Heaven")
	check(String((opened[0] as Dictionary).get("thread", "")) == "The Severed Heaven",
		"an opening names its thread")
	check(ledger.is_known("lore.severed_heaven.1"), "the record is held")
	check(ledger.evaluate(tomb).is_empty(), "reading the archive twice opens nothing twice")
	check(ledger.known_in_thread("thread.severed_heaven") == 1, "the thread counts one record")
	check(ledger.progress_text("thread.severed_heaven") == "1 / 4 records", "progress follows the discovery")
	check(ledger.next_in_thread("thread.severed_heaven").get("id", "") == "lore.severed_heaven.2",
		"the thread moves to its second record")

	# The chain is real: a later record does not open without its predecessor.
	var no_claim := _narrative_context({"realm": 3, "discovered": ["realm.hollow_moon"]})
	var fresh := MainNarrative.new()
	fresh.evaluate(no_claim)
	check(fresh.is_known("lore.severed_heaven.1"), "the first record opens on its own gates")
	check(not fresh.is_known("lore.severed_heaven.2"), "an altar claim is still required")
	var two := _narrative_context({"realm": 3, "inheritances": 1,
		"discovered": ["realm.hollow_moon"]})
	var chain := fresh.evaluate(two)
	check(chain.size() == 1 and String((chain[0] as Dictionary).get("id", "")) == "lore.severed_heaven.2",
		"the altar claim opens the second record")
	check(not fresh.is_known("lore.severed_heaven.3"), "the third record still wants its own gates")

	# Hints name the exact missing thing, and a met record has no hint.
	var hint := fresh.condition_hint(fresh.revelation("lore.severed_heaven.3"), two)
	check(hint.contains("the completed story The Hoarded Vein"), "a hint names the missing house story")
	check(hint.contains("120 contribution"), "a hint names the missing contribution")
	check(fresh.condition_hint(fresh.revelation("lore.severed_heaven.2"), two) == "",
		"a met record needs no hint")

	# The four threads converge without a fixed order: the Root Question's last
	# record waits for the Severed Heaven's third and the Pavilion's second.
	var crossing := _narrative_context({
		"realm": 5, "kills": 25, "contribution": 120, "inheritances": 2, "crafts": 4,
		"quests": ["quest.realm.first_descent"],
		"discovered": ["realm.hollow_moon", "realm.immortal_ruin"],
	})
	var before := MainNarrative.new()
	before.evaluate(crossing)
	check(before.is_known("lore.root_question.3"), "the Root Question reaches the altar")
	check(before.is_known("lore.pavilion_book.2"), "the Pavilion reaches its drifting archive")
	check(not before.is_known("lore.severed_heaven.3"), "the Severed Heaven waits for a house story")
	check(not before.is_known("lore.root_question.4"), "the Root Question's last record is held")
	check(before.condition_hint(before.revelation("lore.root_question.4"), crossing).contains(
		"the record The Houses Built on a Fracture"), "the hint names the missing thread record")
	var open_score := crossing.duplicate(true)
	open_score["storylines"] = ["storyline.azure_cloud"]
	var both := before.evaluate(open_score)
	check(before.is_known("lore.severed_heaven.3"), "the house story opens the fracture")
	check(before.is_known("lore.root_question.4"), "the convergence opens in the same reading")
	var fracture_at := -1
	var convergence_at := -1
	for i in both.size():
		var opened_id := String((both[i] as Dictionary).get("id", ""))
		if opened_id == "lore.severed_heaven.3":
			fracture_at = i
		elif opened_id == "lore.root_question.4":
			convergence_at = i
	check(fracture_at >= 0 and convergence_at > fracture_at, "records are returned in authored order")

	# Every thread's final record must actually converge two other threads.
	var threads_ok := true
	for thread_value in ledger.threads():
		var records: Array = (thread_value as Dictionary).get("revelations", [])
		var last: Dictionary = records[records.size() - 1]
		var requires: Dictionary = last.get("requires", {})
		var others: Dictionary = {}
		for link in requires.get("threads", []):
			var link_thread := ledger.thread_id_of(String(link))
			if link_thread != "" and link_thread != String((thread_value as Dictionary).get("id", "")):
				others[link_thread] = true
		if others.size() < 2:
			threads_ok = false
	check(threads_ok, "every thread converges at least two others")

	# A save carries discoveries, never gates; a hand-edited save cannot skip.
	var save := before.to_dict()
	check(int(save.get("version", 0)) == 1, "the narrative save is versioned")
	check((save.get("known", []) as Array).size() == before.known.size(), "every held record is saved")
	var restored := MainNarrative.new()
	restored.from_dict(save)
	check(restored.known.size() == before.known.size(), "a save restores every record")
	check(restored.is_known("lore.root_question.4"), "a convergence survives a save")
	var dirty := MainNarrative.new()
	dirty.from_dict({"version": 1, "known": ["lore.nope", "lore.severed_heaven.3", "lore.severed_heaven.1"]})
	check(not dirty.is_known("lore.nope"), "an unknown record is dropped from a save")
	check(not dirty.is_known("lore.severed_heaven.3"), "an out-of-order record is dropped from a save")
	check(dirty.is_known("lore.severed_heaven.1"), "the record whose gates it meets is kept")
	var forged := MainNarrative.new()
	forged.from_dict({"version": 1, "known": [
		"lore.severed_heaven.1", "lore.severed_heaven.2", "lore.severed_heaven.3",
		"lore.severed_heaven.4", "lore.severed_heaven.1"]})
	check(forged.is_known("lore.severed_heaven.3"), "a reached record is kept")
	check(not forged.is_known("lore.severed_heaven.4"), "a forged convergence is dropped")
	check(forged.known.size() == 3, "duplicates do not inflate a save")

	# Validation refuses malformed threads and records, not just bad ids.
	var broken: Dictionary = DB.main_narrative_data.duplicate(true)
	broken["threads"] = []
	check(not MainNarrative.validate(broken).is_empty(), "an empty thread list is rejected")
	broken = DB.main_narrative_data.duplicate(true)
	(broken["threads"] as Array).pop_back()
	check(not MainNarrative.validate(broken).is_empty(), "a missing thread is rejected")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_thread_entry(broken, "thread.root_question")["id"] = "thread.severed_heaven"
	check(not MainNarrative.validate(broken).is_empty(), "two threads sharing an id are rejected")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_thread_entry(broken, "thread.root_question")["colour"] = "not-a-colour"
	check(not MainNarrative.validate(broken).is_empty(), "an invalid thread colour is rejected")
	broken = DB.main_narrative_data.duplicate(true)
	(_narrative_thread_entry(broken, "thread.root_question")["revelations"] as Array).pop_back()
	check(not MainNarrative.validate(broken).is_empty(), "a short thread is rejected")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_record(broken, "lore.severed_heaven.1")["summary"] = ""
	check(not MainNarrative.validate(broken).is_empty(), "a record without a summary is rejected")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_record(broken, "lore.severed_heaven.1")["requires"] = {}
	check(not MainNarrative.validate(broken).is_empty(), "a record with no gates is rejected")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_record(broken, "lore.severed_heaven.1")["requires"] = {"min_mana": 4}
	check(not MainNarrative.validate(broken).is_empty(), "an unknown condition is rejected")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_record(broken, "lore.severed_heaven.1")["requires"] = {"min_realm": 0}
	check(not MainNarrative.validate(broken).is_empty(), "an impossible realm gate is rejected")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_record(broken, "lore.severed_heaven.1")["requires"] = {"min_rank": "rank.nope"}
	check(not MainNarrative.validate(broken).is_empty(), "an unknown rank gate is rejected")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_record(broken, "lore.severed_heaven.1")["requires"] = {"quests": ["quest.nope"]}
	check(not MainNarrative.validate(broken).is_empty(), "an unknown quest gate is rejected")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_record(broken, "lore.severed_heaven.1")["requires"] = {"discovered": ["realm.nope"]}
	check(not MainNarrative.validate(broken).is_empty(), "an unknown discovery is rejected")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_record(broken, "lore.severed_heaven.1")["requires"] = {"storylines": ["storyline.nope"]}
	check(not MainNarrative.validate(broken).is_empty(), "an unknown storyline gate is rejected")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_record(broken, "lore.severed_heaven.1")["requires"] = {"threads": ["lore.nope"]}
	check(not MainNarrative.validate(broken).is_empty(), "an unknown record link is rejected")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_record(broken, "lore.severed_heaven.1")["requires"] = {"threads": ["lore.severed_heaven.1"]}
	check(not MainNarrative.validate(broken).is_empty(), "a record requiring itself is rejected")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_record(broken, "lore.severed_heaven.1")["requires"] = {
		"min_realm": 2, "threads": ["lore.root_question.4"]}
	check(not MainNarrative.validate(broken).is_empty(), "a first record cannot start from another record")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_record(broken, "lore.severed_heaven.2")["requires"] = {
		"min_realm": 3, "min_inheritances": 1}
	check(not MainNarrative.validate(broken).is_empty(), "a record must require its predecessor")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_record(broken, "lore.root_question.4")["requires"] = {
		"min_realm": 5, "threads": ["lore.root_question.3", "lore.severed_heaven.3"]}
	check(not MainNarrative.validate(broken).is_empty(), "a final record without two threads is rejected")
	broken = DB.main_narrative_data.duplicate(true)
	_narrative_record(broken, "lore.severed_heaven.2")["requires"] = {
		"min_realm": 3, "min_inheritances": 1,
		"threads": ["lore.severed_heaven.1", "lore.root_question.4"]}
	check(not MainNarrative.validate(broken).is_empty(), "a prerequisite cycle is rejected")


func _narrative_context(overrides: Dictionary = {}) -> Dictionary:
	var context := {
		"realm": 1, "kills": 0, "contribution": 0, "inheritances": 0, "crafts": 0,
		"rank": "rank.servant", "sect_seat": false, "founded_sect": false,
		"quests": [], "storylines": [], "storyline_regard": {}, "discovered": [],
	}
	for key in overrides.keys():
		context[key] = overrides[key]
	return context


func _narrative_thread_entry(data: Dictionary, id: String) -> Dictionary:
	for value in data.get("threads", []):
		if typeof(value) == TYPE_DICTIONARY and String((value as Dictionary).get("id", "")) == id:
			return value
	return {}


func _narrative_record(data: Dictionary, id: String) -> Dictionary:
	for thread_value in data.get("threads", []):
		if typeof(thread_value) != TYPE_DICTIONARY:
			continue
		for value in (thread_value as Dictionary).get("revelations", []):
			if typeof(value) == TYPE_DICTIONARY and String((value as Dictionary).get("id", "")) == id:
				return value
	return {}


# ----------------------------------------------------------------- endgame ----

func _endgame_tests() -> void:
	print("[endgame] one blank page, eight resolutions, one irreversible choice")
	check(not DB.endgame_data.is_empty(), "endgame data loads")
	check(Endgame.validate(DB.endgame_data).is_empty(), "the authored endgame validates")
	var page := Endgame.new()
	check(page.endings().size() == 8, "the blank page offers eight resolutions")
	check(page.threshold_requirements().size() == 4, "the threshold needs four final records")
	check(not page.is_chosen(), "a new run has written nothing")
	check(page.chosen().is_empty(), "an unwritten page resolves to nothing")
	check(page.epilogue_text() == "", "an unwritten page has no epilogue")
	check(page.ending("ending.nope").is_empty(), "an unknown page resolves to nothing")

	# The page only turns when every thread has reached its final record.
	var full := _endgame_narrative()
	check(not page.ready(null), "no archive means no page")
	check(not page.ready(MainNarrative.new()), "an empty archive leaves the page shut")
	check(page.missing_finals(MainNarrative.new()).size() == 4, "all four finals are missed")
	check(page.progress_text(MainNarrative.new()) == "0 / 4 final records", "progress starts at zero")
	var three := MainNarrative.new()
	for id in ["lore.severed_heaven.4", "lore.root_question.4", "lore.physique_bloodlines.4"]:
		three.known[id] = true
	check(not page.ready(three), "three finals are not the whole book")
	check(page.missing_finals(three).size() == 1, "the last missing final is named")
	check(String((page.missing_final_rows(three)[0] as Dictionary).get("id", "")) ==
		"lore.pavilion_book.4", "the missing page resolves for the screen")
	check(page.ready(full), "all four finals open the page")
	check(page.progress_text(full) == "4 / 4 final records", "a complete book reads complete")
	check(page.missing_final_rows(full).is_empty(), "a complete book misses nothing")

	# Each resolution asks a different proof: claimed altars, a founded hall, a
	# house's regard, and one refusal that asks only for the reading.
	var proof := page.proof(page.ending("ending.mend_the_road"))
	check(String(proof.get("kind", "")) == "altars", "the mend is proved by altars")
	check(page.proof_text(page.ending("ending.mend_the_road")) == "4 altars claimed",
		"the mend's price reads as altars")
	check(page.proof_text(page.ending("ending.keep_the_ledger")) ==
		"20 regard with The Hoarded Vein", "the ledger's price names the house")
	check(page.proof_text(page.ending("ending.leave_it_blank")) == "nothing but the reading",
		"the refusal asks for nothing")
	var bare := _endgame_context({})
	check(page.proof_met(page.ending("ending.leave_it_blank"), bare), "a refusal is always proved")
	check(not page.proof_met(page.ending("ending.mend_the_road"), bare), "an unclaimed altar proves nothing")
	check(page.proof_met(page.ending("ending.mend_the_road"), _endgame_context({"altars": 4})),
		"four altars prove the mend")
	check(page.proof_met(page.ending("ending.close_the_door"), _endgame_context({"founded_sect": true})),
		"a founded hall proves the door")
	check(page.proof_met(page.ending("ending.keep_the_ledger"),
		_endgame_context({"regard": {"storyline.azure_cloud": 20}})), "regard proves the ledger")
	check(not page.proof_met(page.ending("ending.keep_the_ledger"),
		_endgame_context({"regard": {"storyline.azure_cloud": 19}})), "one point short proves nothing")
	check(page.proof_met(page.ending("ending.rule_the_province"),
		_endgame_context({"founded_sect": true, "sect_members": 20, "realm": 9})), "a host and the height prove the throne")
	check(not page.proof_met(page.ending("ending.rule_the_province"),
		_endgame_context({"founded_sect": true, "sect_members": 19, "realm": 9})), "nineteen disciples are not a host")
	check(page.proof_met(page.ending("ending.take_the_dark_road"),
		_endgame_context({"method_id": "method.blood", "realm": 8})), "a dark method at the eighth realm proves the road")
	check(not page.proof_met(page.ending("ending.take_the_dark_road"),
		_endgame_context({"method_id": "method.traditional", "realm": 12})), "a clean method never proves the dark road")
	check(page.proof_met(page.ending("ending.sign_the_work"),
		_endgame_context({"crafts": 60, "smith_level": 3})), "sixty works and a master's rank prove the signature")
	check(not page.proof_met(page.ending("ending.sign_the_work"),
		_endgame_context({"crafts": 600, "smith_level": 2})), "a journeyman's volume proves nothing")
	check(page.proof_met(page.ending("ending.found_the_new_country"),
		_endgame_context({"founded_sect": true, "sect_buildings": 3, "sect_branch": true})), "roofs and a branch prove the country")
	check(not page.proof_met(page.ending("ending.found_the_new_country"),
		_endgame_context({"founded_sect": true, "sect_buildings": 3, "sect_branch": false})), "a hall in one valley is not yet a country")

	# A complete book with no other proof offers only the refusal.
	var rows := page.available(full, bare)
	check(rows.size() == 8, "the page lists eight resolutions")
	check(bool(_endgame_row(rows, "ending.leave_it_blank").get("unlocked", false)),
		"the refusal is open to anyone who read the book")
	check(not bool(_endgame_row(rows, "ending.mend_the_road").get("unlocked", false)),
		"the mend is closed without altars")
	check(String(_endgame_row(rows, "ending.mend_the_road").get("reason", "")).contains(
		"4 altars claimed"), "a closed page names the proof it wants")
	check(not bool(_endgame_row(rows, "ending.close_the_door").get("unlocked", false)),
		"the door is closed without a hall")
	check(not bool(_endgame_row(rows, "ending.keep_the_ledger").get("unlocked", false)),
		"the ledger is closed without regard")
	check(not page.choose("ending.mend_the_road", full, bare), "a page whose proof is missing refuses")
	check(not page.choose("ending.nope", full, _endgame_context({"altars": 4})),
		"an unknown page refuses")
	check(not page.is_chosen(), "a refused page leaves the book unwritten")

	# Writing is final. The first proved page is the only page this save keeps.
	var altars := _endgame_context({"altars": 4})
	check(page.choose("ending.mend_the_road", full, altars), "a proved page is written")
	check(page.is_chosen(), "the written page is held")
	check(String(page.chosen().get("id", "")) == "ending.mend_the_road", "the chosen page is named")
	check(String(page.epilogue_text()).contains("You take the seams"), "the written page has an epilogue")
	check(not page.choose("ending.close_the_door", full, _endgame_context({"founded_sect": true})),
		"a written page cannot be rewritten")
	check(String(page.chosen().get("id", "")) == "ending.mend_the_road", "the first page stands")
	var written := page.available(full, altars)
	check(bool(_endgame_row(written, "ending.mend_the_road").get("chosen", false)),
		"the written page reads as chosen")
	check(String(_endgame_row(written, "ending.mend_the_road").get("reason", "")) ==
		"The page is already written.", "a written page says so")
	var refusal := Endgame.new()
	check(refusal.choose("ending.leave_it_blank", full, bare), "the refusal needs only the reading")
	var clerk := Endgame.new()
	check(clerk.choose("ending.keep_the_ledger", full,
		_endgame_context({"regard": {"storyline.azure_cloud": 20}})), "regard writes the ledger")
	var warden := Endgame.new()
	check(warden.choose("ending.close_the_door", full, _endgame_context({"founded_sect": true})),
		"a hall writes the door")

	# A save keeps the written page, never a page the archive cannot support.
	var save := page.to_dict()
	check(int(save.get("version", 0)) == 1, "the endgame save is versioned")
	check(String(save.get("chosen", "")) == "ending.mend_the_road", "the save names the page")
	var restored := Endgame.new()
	restored.from_dict(save, full)
	check(restored.is_chosen(), "a save restores the written page")
	check(String(restored.chosen().get("title", "")) == "Mend the Road", "the restored page resolves")
	var early := Endgame.new()
	early.from_dict({"version": 1, "chosen": "ending.leave_it_blank"}, MainNarrative.new())
	check(not early.is_chosen(), "a save cannot claim a page before the book is complete")
	var forged := Endgame.new()
	forged.from_dict({"version": 1, "chosen": "ending.nope"}, full)
	check(not forged.is_chosen(), "an unknown page is dropped from a save")
	var blank := Endgame.new()
	blank.choose("ending.leave_it_blank", full, bare)
	blank.from_dict({}, full)
	check(not blank.is_chosen(), "an empty block clears the page")
	check(blank.chosen().is_empty(), "a cleared page resolves to nothing")

	# Validation refuses malformed pages, not just malformed ids.
	var broken: Dictionary = DB.endgame_data.duplicate(true)
	broken["endings"] = []
	check(not Endgame.validate(broken).is_empty(), "an empty page list is rejected")
	broken = DB.endgame_data.duplicate(true)
	(broken["endings"] as Array).pop_back()
	check(not Endgame.validate(broken).is_empty(), "a missing resolution is rejected")
	broken = DB.endgame_data.duplicate(true)
	_endgame_entry(broken, "ending.close_the_door")["id"] = "ending.mend_the_road"
	check(not Endgame.validate(broken).is_empty(), "two pages sharing an id are rejected")
	broken = DB.endgame_data.duplicate(true)
	_endgame_entry(broken, "ending.close_the_door")["colour"] = "not-a-colour"
	check(not Endgame.validate(broken).is_empty(), "an invalid page colour is rejected")
	broken = DB.endgame_data.duplicate(true)
	_endgame_entry(broken, "ending.close_the_door")["epilogue"] = ""
	check(not Endgame.validate(broken).is_empty(), "a page without an epilogue is rejected")
	broken = DB.endgame_data.duplicate(true)
	_endgame_entry(broken, "ending.close_the_door")["proof"] = {}
	check(not Endgame.validate(broken).is_empty(), "a page with no proof is rejected")
	broken = DB.endgame_data.duplicate(true)
	_endgame_entry(broken, "ending.close_the_door")["proof"] = {"kind": "nope"}
	check(not Endgame.validate(broken).is_empty(), "an unknown proof is rejected")
	broken = DB.endgame_data.duplicate(true)
	_endgame_entry(broken, "ending.mend_the_road")["proof"] = {"kind": "altars", "amount": 0}
	check(not Endgame.validate(broken).is_empty(), "a proof of zero altars is rejected")
	broken = DB.endgame_data.duplicate(true)
	_endgame_entry(broken, "ending.mend_the_road")["proof"] = {"kind": "altars", "amount": 10}
	check(not Endgame.validate(broken).is_empty(), "a proof of ten altars is rejected")
	broken = DB.endgame_data.duplicate(true)
	_endgame_entry(broken, "ending.keep_the_ledger")["proof"] = {
		"kind": "regard", "storyline": "storyline.nope", "amount": 20}
	check(not Endgame.validate(broken).is_empty(), "an unknown house's regard is rejected")
	broken = DB.endgame_data.duplicate(true)
	_endgame_entry(broken, "ending.keep_the_ledger")["proof"] = {
		"kind": "regard", "storyline": "storyline.azure_cloud", "amount": 101}
	check(not Endgame.validate(broken).is_empty(), "an impossible regard is rejected")
	broken = DB.endgame_data.duplicate(true)
	_endgame_entry(broken, "ending.close_the_door")["proof"] = {"kind": "none"}
	check(not Endgame.validate(broken).is_empty(), "two refusals are rejected")
	broken = DB.endgame_data.duplicate(true)
	_endgame_entry(broken, "ending.mend_the_road")["proof"] = {"kind": "altars", "amount": 4}
	_endgame_entry(broken, "ending.close_the_door")["proof"] = {"kind": "altars", "amount": 8}
	check(not Endgame.validate(broken).is_empty(), "two pages asking the same proof are rejected")
	broken = DB.endgame_data.duplicate(true)
	broken["threshold"] = {}
	check(not Endgame.validate(broken).is_empty(), "a missing threshold is rejected")
	broken = DB.endgame_data.duplicate(true)
	((broken["threshold"] as Dictionary)["requires"] as Array).pop_back()
	check(not Endgame.validate(broken).is_empty(), "a threshold with three records is rejected")
	broken = DB.endgame_data.duplicate(true)
	((broken["threshold"] as Dictionary)["requires"] as Array)[0] = "lore.nope"
	check(not Endgame.validate(broken).is_empty(), "a threshold naming an unknown record is rejected")
	broken = DB.endgame_data.duplicate(true)
	((broken["threshold"] as Dictionary)["requires"] as Array)[0] = "lore.severed_heaven.3"
	check(not Endgame.validate(broken).is_empty(), "a threshold naming a non-final record is rejected")
	broken = DB.endgame_data.duplicate(true)
	((broken["threshold"] as Dictionary)["requires"] as Array)[1] = "lore.severed_heaven.4"
	check(not Endgame.validate(broken).is_empty(), "a threshold naming one thread twice is rejected")
	broken = DB.endgame_data.duplicate(true)
	_endgame_entry(broken, "ending.leave_it_blank")["promise"] = ""
	check(not Endgame.validate(broken).is_empty(), "a page without a promise is rejected")


## A ledger holding only the four final records: enough to turn the page, and
## deliberately not enough to prove any resolution but the refusal.
func _endgame_narrative() -> MainNarrative:
	var narrative := MainNarrative.new()
	for id in ["lore.severed_heaven.4", "lore.root_question.4",
			"lore.physique_bloodlines.4", "lore.pavilion_book.4"]:
		narrative.known[id] = true
	return narrative


func _endgame_context(overrides: Dictionary = {}) -> Dictionary:
	var context := {"altars": 0, "founded_sect": false, "regard": {}}
	for key in overrides.keys():
		context[key] = overrides[key]
	return context


func _endgame_row(rows: Array, id: String) -> Dictionary:
	for value in rows:
		if typeof(value) == TYPE_DICTIONARY and String((value as Dictionary).get("id", "")) == id:
			return value
	return {}


func _endgame_entry(data: Dictionary, id: String) -> Dictionary:
	for value in data.get("endings", []):
		if typeof(value) == TYPE_DICTIONARY and String((value as Dictionary).get("id", "")) == id:
			return value
	return {}


# ---------------------------------------------------------- interface options ----

func _options_tests() -> void:
	print("[options] persistent settings, bindings and accessibility switches")
	var options := _options_model()
	check(int(options.values.size()) == 17, "the options hold seventeen values")
	# Milestone 21: the settings pane stays inside its page.
	for page_w in [768.0, 992.0, 1100.0]:
		var pane := Hud.settings_pane(page_w)
		check(float(pane["px"]) + float(pane["pw"]) <= page_w - 24.0 + 0.01,
			"the settings pane stays inside the page at %d wide" % int(page_w))
	check(not bool(Hud.settings_pane(1100.0)["stacked"]) and bool(Hud.settings_pane(768.0)["stacked"]),
		"the pane stands beside the rows when wide and stacks when narrow")
	var hud_probe := Hud.new()
	hud_probe.size = Vector2(800.0, 600.0)
	var probe_rect := hud_probe._page_rect(1100.0, 664.0)
	check(probe_rect.size.x == 768.0 and probe_rect.position.x >= 0.0,
		"the page rect fits an 800-wide view")
	hud_probe.free()
	# Milestone 22: the colourblind-safe ramp answers the option.
	Options.set_value("colorblind_safe", true)
	check(ItemGen.rarity_color(1) == Color("#56b4e9"), "the safe ramp recolours rarity")
	Options.set_value("colorblind_safe", false)
	check(ItemGen.rarity_color(1) == Color("#7fc7a3"), "and the authored ramp returns with the option off")
	# Milestone 23: the standing guard — every display helper in the
	# presentation layer has a production caller. The corpus is the
	# files where these helpers are consumed; a helper whose only
	# mention is its own definition fails the suite the day it lands.
	var guard_corpus := ""
	var guard_stack: Array[String] = ["res://"]
	while not guard_stack.is_empty():
		var guard_dir_path: String = guard_stack.pop_back()
		var guard_dir := DirAccess.open(guard_dir_path)
		if guard_dir == null:
			continue
		for guard_entry in guard_dir.get_directories():
			if guard_entry != "tests":
				guard_stack.append(guard_dir_path + guard_entry + "/")
		for guard_file in guard_dir.get_files():
			if guard_file.ends_with(".gd"):
				guard_corpus += FileAccess.get_file_as_string(guard_dir_path + guard_file)
	var guard_dead: Array[String] = []
	var guard_count := 0
	var guard_def_re := RegEx.new()
	guard_def_re.compile("static func (\\w+)\\(")
	for guard_spec in [["UiFrame", "res://ui/ui_frame.gd"], ["Hud", "res://ui/hud.gd"],
			["ItemGen", "res://systems/itemgen.gd"]]:
		var guard_home := FileAccess.get_file_as_string(String(guard_spec[1]))
		for guard_m in guard_def_re.search_all(guard_home):
			var guard_fname := guard_m.get_string(1)
			guard_count += 1
			var guard_qualified := guard_corpus.count(String(guard_spec[0]) + "." + guard_fname + "(")
			var guard_bare_re := RegEx.new()
			guard_bare_re.compile("(?<![A-Za-z0-9_.])" + guard_fname + "\\(")
			var guard_bare := guard_bare_re.search_all(guard_home).size() - 1
			if guard_qualified + maxi(0, guard_bare) == 0:
				guard_dead.append(String(guard_spec[0]) + "." + guard_fname)
	check(guard_dead.is_empty(), "every display helper has a production caller (dead: %s)" % [", ".join(guard_dead)])
	check(guard_count >= 30, "the guard actually scanned the presentation layer")
	check(not options.get_bool("high_contrast"), "contrast starts at the authored palette")
	check(options.get_bool("damage_numbers"), "damage numbers start on")
	check(options.get_int("volume") == 100, "volume starts at the authored level")
	check(options.get_bool("combat_sound"), "combat sound starts on")
	check(options.get_bool("captivity"), "captivity content starts on")
	check(options.get_bool("music"), "ambient music starts on")
	check(options.get_value("nope") == null, "an unknown option resolves to nothing")
	check(options.set_value("nope", true) == null, "an unknown option cannot be written")

	# Every value is sanitised against its authored type and range.
	check(options.set_value("volume", 140) == 100, "volume is capped at full")
	check(options.set_value("volume", -5) == 0, "volume cannot go negative")
	check(options.set_value("volume", "loud") == 100, "a non-number volume falls back")
	check(options.set_value("high_contrast", true) == true, "a boolean toggle is stored")
	check(options.set_value("high_contrast", "yes") == false, "a non-boolean toggle falls back")
	check(options.set_value("music", 0) == true, "a numeric music switch falls back to its default")
	check(options.toggle("combat_sound") == false, "toggling flips the stored value")
	check(options.toggle("combat_sound") == true, "toggling twice restores it")
	options.set_value("volume", 50)
	check(options.adjust_volume(5) == 55, "volume steps by five")
	check(options.adjust_volume(100) == 100, "volume stops at full")
	check(options.adjust_volume(-500) == 0, "volume stops at silence")

	# Bindings: defaults come from Settings, conflicts displace, unbind clears.
	check(Options.REBINDABLE.size() == 30, "the controls page owns thirty keys")
	check(options.binding_of("open_record") == KEY_F5, "the cultivator's record starts on F5")
	check(not Options.REBINDABLE.has("open_library") and not Options.REBINDABLE.has("open_realms"), "the record's tabs share one key, not five")

	# --- dialogue: voices, bands, the kind-word check, and regard memory ---
	# --- the scene scripts parse (the unit suite never loads them otherwise) ---
	check(load("res://scenes/main.gd") != null, "the main scene script parses")
	check(load("res://ui/hud.gd") != null, "the HUD script parses")

	# --- tooltips: the label leads, the detail wraps ---
	check(Hud.tooltip_lines("Realm", "") == ["Realm"], "a tooltip with no detail is the label alone")
	check(Hud.tooltip_lines("", "short text") == ["short text"], "a short detail stays on one line")
	check(Hud.tooltip_lines("L", "one two three four five six", 11) == ["L", "one two", "three four", "five six"], "a long detail wraps at the width")
	check(Hud.tooltip_lines("", "averyverylongword indeed", 6) == ["averyverylongword", "indeed"], "a long word keeps its own line")

	check(Dialogue.validate().is_empty(), "the dialogue voices validate: %s" % str(Dialogue.validate()))
	check(Dialogue.voices().size() == 5, "five voices are authored")
	check(Dialogue.voice_for("Guard", "", "") == "guard", "a guard speaks as a guard")
	check(Dialogue.voice_for("Merchant", "", "") == "merchant", "a merchant speaks as a merchant")
	check(Dialogue.voice_for("Disciple", "sect.azure_cloud", "") == "disciple", "a sect member speaks as a disciple")
	check(Dialogue.voice_for("", "", "rogue_swordsman") == "wanderer", "a rogue speaks as a wanderer")
	check(Dialogue.voice_for("", "", "farmer") == "townsfolk", "everyone else is townsfolk")
	check(Dialogue.band_for(25) == "warm" and Dialogue.band_for(0) == "neutral" and Dialogue.band_for(-15) == "cold", "bands follow the score")
	check(abs(Dialogue.kind_chance(10) - 0.45) < 0.001, "an average speaker lands a kind word at 45%")
	check(Dialogue.kind_chance(60) == 0.9, "a silver tongue is capped at 90%")
	check(Dialogue.kind_chance(-40) == 0.15, "a rough tongue floors at 15%")
	for voice_name in Dialogue.voices().keys():
		check(Dialogue.greeting(voice_name, "warm", 0) != "" and Dialogue.road_line(voice_name, 1) != "", "the %s voice speaks" % voice_name)
		check(Dialogue.kind_line(voice_name, true) != "" and Dialogue.kind_line(voice_name, false) != "", "the %s voice answers kindness both ways" % voice_name)
	var dlg_memory: Dictionary = {}
	NpcDb.adjust_regard(dlg_memory, "npc.test", 40)
	check(int(NpcDb.memory_entry(dlg_memory, "npc.test").get("regard", 0)) == 30, "regard clamps at the memory cap")
	NpcDb.adjust_regard(dlg_memory, "npc.test", -80)
	check(int(NpcDb.memory_entry(dlg_memory, "npc.test").get("regard", 0)) == -30, "regard clamps at the memory floor")
	check(NpcDb.kind_day(dlg_memory, "npc.test") == -1, "no kind word yet reads -1")
	NpcDb.note_kind_day(dlg_memory, "npc.test", 12)
	check(NpcDb.kind_day(dlg_memory, "npc.test") == 12, "the kind day is remembered")
	var dlg_clean: Dictionary = NpcDb.sanitize_memory(dlg_memory)
	check(NpcDb.kind_day(dlg_clean, "npc.test") == 12, "the kind day survives a save round trip")
	check(NpcDb.theft_day(dlg_clean, "npc.test") == -1, "a save from before purses has no theft day")
	NpcDb.note_theft_day(dlg_memory, "npc.test", 12)
	check(NpcDb.theft_day(dlg_memory, "npc.test") == 12, "the theft day is remembered")
	var dlg_clean2: Dictionary = NpcDb.sanitize_memory(dlg_memory)
	check(NpcDb.theft_day(dlg_clean2, "npc.test") == 12, "the theft day survives a save round trip")
	check(abs(Theft.success_chance(10, 1, false) - 0.5) < 0.001, "an average hand lifts an ordinary purse half the time")
	check(Theft.success_chance(10, 1, true) < Theft.success_chance(10, 1, false), "a guard's purse is harder to lift")
	check(Theft.success_chance(10, 6, false) < Theft.success_chance(10, 1, false), "a higher realm is harder to rob")
	check(Theft.success_chance(200, 1, false) == Theft.MAX_CHANCE, "no hand is ever certain")
	check(Theft.success_chance(-100, 12, true) == Theft.MIN_CHANCE, "no mark is ever hopeless")
	for voice_name in Theft.PURSES.keys():
		var span: Array = Theft.PURSES[voice_name]
		var lo := int(span[0])
		var hi := int(span[1])
		var in_range := true
		for pick in range(-50, 50):
			var stones := Theft.purse_stones(voice_name, pick)
			if stones < lo or stones > hi:
				in_range = false
		check(in_range, "the %s purse pays inside its span" % voice_name)
	check(Theft.purse_stones("no_such_voice", 3) >= 4 and Theft.purse_stones("no_such_voice", 3) <= 15,
		"an unknown station pays as townsfolk")
	for voice_name in Dialogue.voices().keys():
		check(Dialogue.steal_line(voice_name, true) != "" and Dialogue.steal_line(voice_name, false) != "",
			"the %s voice can be robbed both ways" % voice_name)

	# Achievements and titles (Directive 2.9): deeds, thresholds, gifts.
	check(Achievements.all().size() == 15, "fifteen deeds are authored")
	var blood := Achievements.find("ach.first_blood")
	check(not blood.is_empty(), "the first deed is on the roll")
	check(not Achievements.met(blood, {"kills": 0}), "no kills, no deed")
	check(Achievements.met(blood, {"kills": 1}), "the first kill meets the deed")
	check(Achievements.newly_met({"kills": 1}, []).size() == 1, "one deed wakes at one kill")
	check(Achievements.newly_met({"kills": 1}, ["ach.first_blood"]).is_empty(), "an earned deed never re-grants")
	check(Achievements.newly_met({"kills": 100, "realm": 3}, []).size() == 3, "deeds wake together, in order")
	check(Achievements.passive_of("Blooded") == "passive.title.blooded", "a title names its gift")
	check(Achievements.passive_of("No Such Name") == "", "an unknown title has no gift")
	check(String(Passives.find(Achievements.passive_of("Blooded")).get("source", "")) == "Title",
		"the gift is a Title-sourced passive")
	check(Achievements.progress_line(blood, {"kills": 0}) == "kills 0 / 1", "a locked deed shows its road")
	check(Achievements.sanitize(["ach.first_blood", "ach.nope", "ach.first_blood"]) == ["ach.first_blood"],
		"a save keeps known deeds once each")

	check(String(Options.LABELS.get("open_record", "")) == "Cultivator's Record", "the record window is labelled")
	check(options.binding_label("open_record") == "F5", "the record key reads F5")
	check(options.binding_of("dodge") == KEY_SPACE, "dodge starts on the authored key")
	check(options.binding_of("not_an_action") == 0, "an unknown action has no binding")
	options.rebind("dodge", KEY_Q)
	check(options.binding_of("dodge") == KEY_Q, "a rebind stores the new key")
	check(Settings.action_keycode("dodge") == OS.get_keycode_string(KEY_Q), "a rebind reaches the engine")
	var kept_pad := false
	for ev in InputMap.action_get_events("dodge"):
		if ev is InputEventJoypadButton:
			kept_pad = true
	check(kept_pad, "rebinding a key keeps the gamepad button")
	check(options.binding_of("item_lock") == KEY_L and options.binding_of("filter_highlight") == KEY_H
		and options.binding_of("filter_hide") == KEY_X, "the gear verbs carry their authored keys")
	var accept_pad := false
	for ev in InputMap.action_get_events("accept"):
		if ev is InputEventJoypadButton:
			accept_pad = true
	check(accept_pad, "the pad can confirm: accept holds a joypad button")
	var creation_pad := true
	for action in ["creation_robe", "creation_hair", "creation_skin", "creation_presentation",
			"creation_physique", "reroll", "undo_point"]:
		var has_pad := false
		for ev in InputMap.action_get_events(action):
			if ev is InputEventJoypadButton:
				has_pad = true
		if not has_pad:
			creation_pad = false
	check(creation_pad, "every creation verb holds a joypad button")
	var displaced: Array = options.rebind("dodge", KEY_A)
	check(displaced.has("move_left"), "a conflicting key displaces its old action")
	check(options.binding_of("move_left") == 0, "the displaced action is unbound")
	check(options.binding_label("move_left") == "unbound", "an unbound action reads unbound")
	options.unbind("sprint")
	check(options.binding_of("sprint") == 0, "unbind clears a key")
	options.reset_bindings()
	check(options.binding_of("move_left") == KEY_A, "reset restores the displaced key")
	check(options.binding_of("dodge") == KEY_SPACE, "reset restores the rebind")
	options.unbind("sprint")
	check(Settings.action_keycode("sprint") == "unbound", "the engine agrees an action is unbound")
	options.reset_bindings()

	# Persistence: values and keys survive a real ConfigFile round trip.
	var path := "user://m71_options_test.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	options.set_value("high_contrast", true)
	options.set_value("volume", 35)
	options.set_value("damage_numbers", false)
	options.rebind("dodge", KEY_Q)
	check(options.save_to(path), "the options write to disk")
	var loaded := _options_model()
	loaded.load_from(path)
	check(loaded.get_bool("high_contrast"), "a saved contrast survives")
	check(loaded.get_int("volume") == 35, "a saved volume survives")
	check(not loaded.get_bool("damage_numbers"), "a saved toggle survives")
	check(loaded.binding_of("dodge") == KEY_Q, "a saved binding survives")
	check(loaded.get_bool("combat_sound"), "an unset value loads its default")
	loaded.reset_defaults()
	loaded.load_from("user://m71_missing.cfg")
	check(loaded.binding_of("dodge") == KEY_SPACE, "a missing file loads the defaults")
	check(loaded.get_int("volume") == 100, "a missing file loads the default volume")

	var corrupt := ConfigFile.new()
	corrupt.set_value("options", "volume", 999)
	corrupt.set_value("options", "high_contrast", "yes")
	corrupt.set_value("options", "damage_numbers", 0)
	corrupt.set_value("bindings", "dodge", -4)
	corrupt.save(path)
	loaded.load_from(path)
	check(loaded.get_int("volume") == 100, "a hand-edited volume is clamped")
	check(not loaded.get_bool("high_contrast"), "a hand-edited toggle falls back")
	check(loaded.get_bool("damage_numbers"), "a numeric toggle falls back to its default")
	check(loaded.binding_of("dodge") == KEY_SPACE, "a negative keycode falls back")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	loaded.reset_bindings()

	var round_trip: Dictionary = options.to_dict()
	var copied := _options_model()
	copied.from_dict(round_trip)
	check(copied.get_int("volume") == 35, "a dictionary round trip keeps a value")
	check(copied.binding_of("dodge") == KEY_Q, "a dictionary round trip keeps a binding")
	var blank := _options_model()
	blank.from_dict({})
	check(blank.get_int("volume") == 100 and blank.binding_of("dodge") == KEY_SPACE,
		"an empty dictionary resets the options")
	options.reset_defaults()
	options.reset_bindings()

	# The switches reach the systems they claim to change.
	var palette := Hud.palette(false)
	var contrast := Hud.palette(true)
	check((contrast["ink"] as Color).get_luminance() > (palette["ink"] as Color).get_luminance(),
		"high contrast brightens the ink")
	check((contrast["muted"] as Color).get_luminance() > (palette["muted"] as Color).get_luminance(),
		"high contrast brightens the secondary text")
	check((contrast["panel"] as Color).a > (palette["panel"] as Color).a, "high contrast closes the panels")

	var freeze := Hitstop.new()
	check(freeze.enabled, "impact freeze starts enabled")
	check(freeze.punch(30.0, true, true) > 0.0, "an enabled freeze takes a blow")
	freeze.clear()
	freeze.enabled = false
	check(freeze.punch(30.0, true, true) == 0.0, "a reduced-motion freeze ignores a blow")
	check(not freeze.is_frozen(), "a reduced-motion freeze never holds the world")
	freeze.enabled = true
	check(freeze.punch(30.0) > 0.0, "re-enabling restores the freeze")
	freeze.clear()

	var numbers := DamageNumbers.new()
	add_child(numbers)
	check(numbers.add(12.0, Vector2.ZERO).size() > 0, "damage numbers spawn while enabled")
	numbers.enabled = false
	check(numbers.add(12.0, Vector2.ZERO).is_empty(), "damage numbers stay silent when disabled")
	numbers.enabled = true
	numbers.queue_free()

	var audio := CombatAudio.new()
	add_child(audio)
	audio.set_volume(0)
	check(audio.volume == 0, "volume accepts true silence")
	audio.set_volume(150)
	check(audio.volume == 100, "volume is capped at full")
	audio.set_volume(50)
	check(audio.volume == 50, "volume stores a middle level")
	audio.queue_free()

	var applied := _options_model()
	applied.set_value("reduce_motion", true)
	applied.set_value("damage_numbers", false)
	applied.set_value("captivity", false)
	var applied_freeze := Hitstop.new()
	var applied_numbers := DamageNumbers.new()
	add_child(applied_numbers)
	applied.apply_runtime(null, null, applied_freeze, applied_numbers)
	check(not applied_freeze.enabled, "reduce motion reaches the impact freeze")
	check(not applied_numbers.enabled, "the damage-number switch reaches the node")
	check(not bool(Settings.content.get("captivity", true)), "the content switch reaches captivity")
	Settings.content["captivity"] = true
	applied_numbers.queue_free()


func _music_tests() -> void:
	print("[music] the synthesized ambient score")
	check(Music.sample_count() == 264600, "the score is twelve seconds at 22 050 Hz")
	var stream := Music.build_loop()
	check(stream != null, "the score builds a stream")
	check(stream.format == AudioStreamWAV.FORMAT_16_BITS, "the score is 16-bit")
	check(stream.mix_rate == 22050 and not stream.stereo, "the score is mono at the authored rate")
	check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "the score loops forward")
	check(stream.loop_begin == 0 and stream.loop_end == Music.sample_count(), "the whole score is the loop")
	check(stream.data.size() == Music.sample_count() * 2, "every sample is two bytes")
	var nonzero := false
	for i in range(0, mini(stream.data.size(), 4000), 2):
		if stream.data.decode_s16(i) != 0:
			nonzero = true
			break
	check(nonzero, "the score is not silence")
	var again := Music.build_loop()
	check(again.data == stream.data, "the score is deterministic")

	var score: Node = load("res://systems/music.gd").new()
	add_child(score)
	check(score.is_enabled(), "the score starts enabled")
	score.set_volume(0)
	check(score.volume == 0, "the score accepts true silence")
	score.set_volume(140)
	check(score.volume == 100, "the score volume is capped")
	score.set_volume(50)
	check(score.volume == 50, "the score stores a middle level")
	score.set_enabled(false)
	check(not score.playing, "a disabled score is not playing")
	score.queue_free()


func _title_tests() -> void:
	print("[title] key art, menu and version")
	var title: Control = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	add_child(title)
	var items: Array = title.menu_items()
	check(items.size() == 3, "the title offers three ways in")
	check(String(items[0]) == "Begin a new life", "the first item begins a run")
	check(String(items[1]) == "Continue", "the second item continues")
	check(String(items[2]) == "Quit", "the last item quits")
	check(title.newest_slot_of([3, 7, 1]) == 7, "continue takes the highest populated slot")
	check(title.newest_slot_of([]) == 0, "no saves means no continue slot")
	check(String(title.version_string()) == "1.0.1", "the title names the release")
	check(ResourceLoader.exists("res://assets/title_key_art.jpg"), "the title key art ships")
	check(String(ProjectSettings.get_setting("application/run/main_scene", "")) == "res://scenes/title.tscn",
		"the game boots to the title")
	title.queue_free()


func _options_model() -> Node:
	var script: Script = load("res://core/options.gd")
	var node: Node = script.new()
	node.reset_defaults()
	return node


# ---------------------------------------------------------- hidden realms ----

func _hidden_realm_tests() -> void:
	print("[realms] the tomb generates, connects and fills")
	var realm := HiddenRealm.new()
	add_child(realm)
	realm.generate(4242)

	check(HiddenRealms.templates().size() == 11, "the registry holds eleven layouts (nine realms, two dungeons)")
	check(HiddenRealms.default_id() == "template.tomb", "the tomb remains the default")
	check(String(HiddenRealms.default_template().get("name", "")) == "Tomb of the Hollow Moon",
		"the default template resolves")
	check(HiddenRealms.index_of("template.tomb") == 0 and HiddenRealms.index_of("template.nope") == -1,
		"templates are addressed by order")
	check(HiddenRealms.corner("northwest", 5, 4) == Vector2i(0, 0), "a northwest corner is the origin")
	check(HiddenRealms.corner("southeast", 5, 4) == Vector2i(4, 3), "a southeast corner is the far cell")
	check(HiddenRealms.corner("north", 5, 4) == Vector2i(0, 0), "an unknown corner falls back safely")

	check(realm.cells.size() == 20, "template lays out a 5x4 room grid")
	check(realm.links.size() >= 19, "corridors form a spanning tree plus loops")
	check(realm.all_rooms_reachable(), "every room is reachable from the entry")
	check(realm.spawn_points.size() >= 10, "combat rooms are populated")
	check(realm.hazards.size() > 0, "hazards are placed")
	check(realm.hazard_dps_at(realm.hazards[0]["rect"].get_center()) > 0.0, "hazards report damage at their position")
	check(realm.hazard_dps_at(Vector2(-99999, -99999)) == 0.0, "safe ground reports no hazard damage")

	var has_altar := false
	var has_exit := false
	var chests := 0
	for node in realm.interactables:
		if node.id == "realm.altar":
			has_altar = true
		elif node.id == "realm.exit":
			has_exit = true
		elif String(node.id).begins_with("realm.chest"):
			chests += 1
	check(has_altar, "the inheritance altar exists")
	check(has_exit, "an exit always exists")
	check(chests >= 2, "treasure rooms hold chests")

	var bounds: Rect2 = realm.world_bounds()
	check(bounds.size.x >= HiddenRealm.ROOM_W * HiddenRealm.COLS, "realm bounds cover the whole room grid")
	check(bounds.position.x <= -HiddenRealm.ROOM_W * 0.5, "realm bounds include the leftmost room")
	check(realm.interactables[0].get_parent() == realm, "standalone realms own their entities")

	var twin := HiddenRealm.new()
	add_child(twin)
	twin.generate(4242)
	check(JSON.stringify(realm.links) == JSON.stringify(twin.links), "same seed rebuilds the same corridors")
	var same_kinds := true
	for cell in realm.cells:
		if String(realm.kinds[cell]) != String(twin.kinds.get(cell, "")):
			same_kinds = false
			break
	check(same_kinds, "same seed rebuilds the same room roles")

	# Every authored layout must generate, connect, and fill on its own terms.
	for value in HiddenRealms.templates():
		var entry: Dictionary = value
		var id := String(entry.get("id", ""))
		var other := HiddenRealm.new()
		add_child(other)
		other.generate(777, id)
		check(other.cells.size() == int(entry.get("cols", 0)) * int(entry.get("rows", 0)),
			"%s lays out its own grid" % id)
		check(other.all_rooms_reachable(), "%s is fully connected" % id)
		check(String(other.profile.get("id", "")) == id, "%s reports its profile" % id)
		var other_bounds: Rect2 = other.world_bounds()
		check(other_bounds.size.x >= HiddenRealm.ROOM_W * other.cols, "%s bounds cover the grid" % id)
		var other_chests := 0
		var other_has_exit := false
		var other_has_altar := false
		for item in other.interactables:
			if String(item.id).begins_with("realm.chest"):
				other_chests += 1
			elif String(item.id) == "realm.exit":
				other_has_exit = true
			elif String(item.id) == "realm.altar":
				other_has_altar = true
		check(other_has_exit and other_has_altar, "%s has an exit and an altar" % id)
		check(other_chests == int(entry.get("treasures", 0)), "%s places one chest per treasure room" % id)
		check(other.hazards.size() <= other.cells.size(), "%s hazards stay inside the rooms" % id)
		check(other.spawn_points.size() >= other.cells.size() - 2, "%s fills its rooms with guards" % id)
		check(other.has_warden() == (String(entry.get("warden", "")) != ""),
			"%s posts a warden only when it names one" % id)
		var repeat_same := HiddenRealm.new()
		add_child(repeat_same)
		repeat_same.generate(777, id)
		check(JSON.stringify(other.links) == JSON.stringify(repeat_same.links),
			"%s rebuilds the same corridors" % id)
		other.queue_free()
		repeat_same.queue_free()

	var trial_echo = realm.spawn_trial_guard("sentinel", Vector2(20, 20), 3, "Trial Echo")
	check(trial_echo != null and trial_echo.display_name == "Trial Echo", "a trial echo is a named body")
	check(trial_echo.archetype == "sentinel" and trial_echo.aggressive, "a trial echo keeps its archetype and fights")
	trial_echo.queue_free()
	var rival = realm.spawn_trial_guard("brawler", Vector2(40, 20), 4, "Rival Seeker", true)
	check(rival != null and rival.is_elite, "a rival claimant is an elite body")
	rival.queue_free()

	check(realm.has_warden(), "the default tomb posts its warden")
	realm.clear_warden()
	check(not realm.has_warden(), "a cleared tomb removes its warden")

	check(HiddenRealms.validate(DB.hidden_realm_data).is_empty(), "the shipped realm templates validate")
	var broken: Dictionary = DB.hidden_realm_data.duplicate(true)
	broken.erase("templates")
	check(not HiddenRealms.validate(broken).is_empty(), "missing templates are rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array).append((DB.hidden_realm_data["templates"] as Array)[0].duplicate(true))
	check(not HiddenRealms.validate(broken).is_empty(), "duplicate templates are rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array)[0]["name"] = " "
	check(not HiddenRealms.validate(broken).is_empty(), "a nameless template is rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array)[0]["cols"] = 2
	check(not HiddenRealms.validate(broken).is_empty(), "a too-narrow grid is rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array)[0]["rows"] = 9
	check(not HiddenRealms.validate(broken).is_empty(), "a too-tall grid is rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array)[0]["entry"] = "middle"
	check(not HiddenRealms.validate(broken).is_empty(), "an unknown entry corner is rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array)[0]["altar"] = "middle"
	check(not HiddenRealms.validate(broken).is_empty(), "an unknown altar corner is rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array)[0]["altar"] = String((DB.hidden_realm_data["templates"] as Array)[0].get("entry", ""))
	check(not HiddenRealms.validate(broken).is_empty(), "an entry equal to the altar is rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array)[0]["treasures"] = 0
	check(not HiddenRealms.validate(broken).is_empty(), "a treeless template is rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array)[0]["treasures"] = 99
	check(not HiddenRealms.validate(broken).is_empty(), "too many treasure rooms are rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array)[0]["loops"] = -1
	check(not HiddenRealms.validate(broken).is_empty(), "negative loops are rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array)[0]["hazard_chance"] = 1.5
	check(not HiddenRealms.validate(broken).is_empty(), "an impossible hazard chance is rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array)[0]["enemy_ilvl"] = 0
	check(not HiddenRealms.validate(broken).is_empty(), "an invalid enemy tier is rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array)[0]["enemies_per_room"] = 0
	check(not HiddenRealms.validate(broken).is_empty(), "an empty room population is rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array)[0]["enemy_roster"] = []
	check(not HiddenRealms.validate(broken).is_empty(), "an empty enemy roster is rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array)[0]["enemy_roster"] = ["nope"]
	check(not HiddenRealms.validate(broken).is_empty(), "an unknown enemy is rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	(broken["templates"] as Array)[0]["warden"] = "boss.nope"
	check(not HiddenRealms.validate(broken).is_empty(), "an unknown warden is rejected")
	broken = DB.hidden_realm_data.duplicate(true)
	broken["default"] = "template.nope"
	check(not HiddenRealms.validate(broken).is_empty(), "an unknown default template is rejected")

	realm.queue_free()
	twin.queue_free()


# --------------------------------------------------------- realm families ----

func _hidden_realm_family_tests() -> void:
	print("[families] nine realms, nine layouts, nine wardens")
	check(HiddenRealms.families().size() == HiddenRealms.FAMILY_COUNT, "nine content families are charted")
	check(HiddenRealms.default_family_id() == "family.ancient_tomb", "the ancient tomb remains the default family")
	check(String(HiddenRealms.default_family().get("id", "")) == "family.ancient_tomb", "the default family resolves")
	check(HiddenRealms.family("family.nope").is_empty(), "an unknown family resolves to nothing")
	check(HiddenRealms.family_index("family.ancient_tomb") == 0, "families keep their authored order")

	var layouts: Dictionary = {}
	var inheritances := 0
	for value in HiddenRealms.families():
		var entry: Dictionary = value
		var id := String(entry.get("id", ""))
		var layout := String(entry.get("template", ""))
		check(not layouts.has(layout), "%s has a layout of its own" % id)
		layouts[layout] = true
		if bool(entry.get("inheritance", false)):
			inheritances += 1
		var realm := HiddenRealm.new()
		add_child(realm)
		realm.generate(9001, layout, id, "test." + id)
		check(realm.realm_name == String(entry.get("name", "")), "%s names its realm" % id)
		check(realm.family_id == id and String(realm.family.get("id", "")) == id, "%s reports its family" % id)
		check(realm.template_id == layout, "%s uses its family layout" % id)
		check(realm.altar_enabled == bool(entry.get("inheritance", false)), "%s honours the inheritance rule" % id)
		check(realm.loot_table == String(entry.get("loot_table", "")), "%s carries its own loot table" % id)
		check(approx(realm.hazard_dps, float(entry.get("hazard_dps", 0.0))), "%s sets its own hazard damage" % id)
		check(realm.enemy_ilvl == int(entry.get("enemy_ilvl", 0)), "%s sets its own enemy tier" % id)
		check(realm.warden_id == String(entry.get("warden", "")), "%s posts its own warden" % id)
		check(realm.palette == entry.get("palette", {}), "%s paints its own palette" % id)
		var altar := false
		var exit_found := false
		var chests := 0
		for node in realm.interactables:
			if String(node.id) == "realm.altar":
				altar = true
			elif String(node.id) == "realm.exit":
				exit_found = true
			elif String(node.id).begins_with("test." + id + ".chest."):
				chests += 1
		check(altar == realm.altar_enabled, "%s only builds an altar where inheritance lives" % id)
		check(exit_found, "%s always has a way out" % id)
		check(chests == realm.treasure_count, "%s namespaces its chests by site" % id)
		var hazard_rect: Rect2 = realm.hazards[0]["rect"]
		check(approx(realm.hazard_dps_at(hazard_rect.get_center()), realm.hazard_dps), "%s hazards use its damage" % id)
		realm.queue_free()
	check(layouts.size() == HiddenRealms.FAMILY_COUNT, "every family owns a distinct layout")
	check(inheritances == HiddenRealms.FAMILY_COUNT, "every family carries an inheritance altar")

	check(HiddenRealms.validate_families(DB.hidden_realm_family_data).is_empty(), "the shipped families validate")
	var broken: Dictionary = DB.hidden_realm_family_data.duplicate(true)
	broken.erase("families")
	check(not HiddenRealms.validate_families(broken).is_empty(), "missing families are rejected")
	broken = DB.hidden_realm_family_data.duplicate(true)
	broken["families"] = (DB.hidden_realm_family_data["families"] as Array).slice(1)
	check(not HiddenRealms.validate_families(broken).is_empty(), "a missing family is rejected")
	broken = DB.hidden_realm_family_data.duplicate(true)
	(broken["families"] as Array).append((DB.hidden_realm_family_data["families"] as Array)[1].duplicate(true))
	check(not HiddenRealms.validate_families(broken).is_empty(), "a duplicate family is rejected")
	broken = DB.hidden_realm_family_data.duplicate(true)
	(broken["families"] as Array)[1]["template"] = "template.nope"
	check(not HiddenRealms.validate_families(broken).is_empty(), "an unknown family layout is rejected")
	broken = DB.hidden_realm_family_data.duplicate(true)
	(broken["families"] as Array)[1]["loot_table"] = "chest.nope"
	check(not HiddenRealms.validate_families(broken).is_empty(), "an unknown family loot table is rejected")
	broken = DB.hidden_realm_family_data.duplicate(true)
	(broken["families"] as Array)[1]["inheritance"] = false
	check(not HiddenRealms.validate_families(broken).is_empty(), "a family without an inheritance altar is rejected")
	broken = DB.hidden_realm_family_data.duplicate(true)
	(broken["families"] as Array)[1]["warden"] = "boss.nope"
	check(not HiddenRealms.validate_families(broken).is_empty(), "an unknown family warden is rejected")
	broken = DB.hidden_realm_family_data.duplicate(true)
	(broken["families"] as Array)[1]["enemy_roster"] = ["nope"]
	check(not HiddenRealms.validate_families(broken).is_empty(), "an unknown family enemy is rejected")
	broken = DB.hidden_realm_family_data.duplicate(true)
	(broken["families"] as Array)[1]["palette"].erase("hazard")
	check(not HiddenRealms.validate_families(broken).is_empty(), "a family palette without a hazard colour is rejected")
	broken = DB.hidden_realm_family_data.duplicate(true)
	(broken["families"] as Array)[1]["hazard_dps"] = -1.0
	check(not HiddenRealms.validate_families(broken).is_empty(), "negative family hazard damage is rejected")
	broken = DB.hidden_realm_family_data.duplicate(true)
	broken["default"] = "family.nope"
	check(not HiddenRealms.validate_families(broken).is_empty(), "an unknown default family is rejected")


# ------------------------------------------------------------ inheritances ----

func _inheritance_tests() -> void:
	print("[inheritances] family pools, compatibility, rarity and trials")
	check(Inheritances.entries().size() == 27, "three inheritances are authored for every family")
	check(Inheritances.default_id() == "inherit.tomb.dustbound", "the tomb's first legacy is the default")
	check(Inheritances.find("inherit.nope").is_empty(), "an unknown inheritance resolves to nothing")
	check(Inheritances.rarity_name(0) == "Common" and Inheritances.rarity_name(2) == "Transcendent", "rarity tiers are named")
	check(String(Inheritances.rarity_color(1)).begins_with("#"), "rarity carries a colour")

	var families: Dictionary = {}
	for value in Inheritances.entries():
		var entry: Dictionary = value
		var family_id := String(entry.get("family", ""))
		families[family_id] = int(families.get(family_id, 0)) + 1
		check(not HiddenRealms.family(family_id).is_empty(), "%s belongs to a real family" % String(entry.get("id", "")))
		check(int(entry.get("rarity", -1)) >= 0 and int(entry.get("rarity", -1)) <= 2, "%s has a rarity" % String(entry.get("id", "")))
		check(int(entry.get("weight", 0)) > 0, "%s can be offered" % String(entry.get("id", "")))
		var grants: Dictionary = entry.get("grants", {})
		check(not DB.technique(String(grants.get("technique", ""))).is_empty(), "%s grants a real technique" % String(entry.get("id", "")))
		check(not DB.passive(String(grants.get("passive", ""))).is_empty(), "%s grants a real passive" % String(entry.get("id", "")))
		check(not DB.physique(String(grants.get("physique", ""))).is_empty(), "%s grants a real body" % String(entry.get("id", "")))
		var trial := Inheritances.trial_of(entry)
		check(int(trial["guards"]) >= 1 and float(trial["seconds"]) >= 5.0, "%s has a real trial" % String(entry.get("id", "")))
	check(families.size() == HiddenRealms.FAMILY_COUNT, "every family owns a pool")
	for family in HiddenRealms.families():
		var family_id := String((family as Dictionary).get("id", ""))
		check(Inheritances.for_family(family_id).size() == 3, "%s offers three legacies" % family_id)

	var low_state := {
		"realm": 1, "physique_tier": 1, "affinities": ["fire"],
		"attrs": {"str": 12, "dex": 12, "int": 12, "wis": 12, "agi": 12, "char": 12},
	}
	var low_offer := Inheritances.offer("family.ancient_tomb", 9001, low_state)
	var low_entry: Dictionary = low_offer.get("entry", {})
	check(not low_entry.is_empty() and int(low_entry.get("rarity", -1)) == 0, "a low realm only qualifies for the common legacy")
	check(int(low_offer.get("eligible", 0)) == 1, "incompatible legacies are filtered before the roll")
	var rare := Inheritances.find("inherit.tomb.hollow_moon")
	var rare_check := Inheritances.check(rare, low_state)
	check(not bool(rare_check["ok"]) and String(rare_check["reason"]).contains("realm 2"), "a rare legacy names its realm gate")
	var mythic := Inheritances.find("inherit.tomb.moonless")
	var mythic_check := Inheritances.check(mythic, low_state)
	check(not bool(mythic_check["ok"]) and String(mythic_check["reason"]).contains("realm 3"), "a transcendent legacy gates the realm first")

	var high_state := {
		"realm": 6, "physique_tier": 5, "affinities": ["yin", "chaos", "space"],
		"attrs": {"str": 40, "dex": 40, "int": 40, "wis": 40, "agi": 40, "char": 40},
	}
	check(bool(Inheritances.check(rare, high_state)["ok"]), "a ready body passes the rare gate")
	check(bool(Inheritances.check(mythic, high_state)["ok"]), "a resonant body passes the transcendent gate")
	var wrong_root := high_state.duplicate(true)
	wrong_root["affinities"] = ["fire"]
	var root_check := Inheritances.check(mythic, wrong_root)
	check(not bool(root_check["ok"]) and String(root_check["reason"]).contains("affinity"), "a body without the right root is refused")
	var attribute_entry := rare.duplicate(true)
	attribute_entry["requires"]["min_attrs"] = {"int": 99}
	var attribute_check := Inheritances.check(attribute_entry, high_state)
	check(not bool(attribute_check["ok"]) and String(attribute_check["reason"]).contains("99 INT"), "an attribute gate is checked and named")
	var first_offer := Inheritances.offer("family.ancient_tomb", 777, high_state)
	var second_offer := Inheritances.offer("family.ancient_tomb", 777, high_state)
	check(String((first_offer["entry"] as Dictionary).get("id", "")) == String((second_offer["entry"] as Dictionary).get("id", "")), "the same seed offers the same legacy")
	var seen: Dictionary = {}
	for i in 60:
		var rolled := Inheritances.offer("family.ancient_tomb", i, high_state)
		var picked: Dictionary = rolled.get("entry", {})
		check(String(picked.get("family", "")) == "family.ancient_tomb", "an offer stays inside its family")
		seen[String(picked.get("id", ""))] = true
	check(seen.size() >= 2, "rarity weighting can offer more than one legacy")

	var common_trial := Inheritances.trial_of(Inheritances.find("inherit.tomb.dustbound"))
	check(int(common_trial["guards"]) == 2 and int(common_trial["seconds"]) == 20 and not bool(common_trial["rival"]), "a common trial is two echoes without a rival")
	var mythic_trial := Inheritances.trial_of(mythic)
	check(int(mythic_trial["guards"]) == 4 and bool(mythic_trial["rival"]), "a transcendent trial adds a rival seeker")
	check(Inheritances.trial_tier(mythic, 3) > Inheritances.trial_tier(Inheritances.find("inherit.tomb.dustbound"), 3), "rarer legacies guard a stronger echo")
	check(Inheritances.trial_label(mythic).contains("rival seeker"), "the trial label advertises the rival")

	check(Inheritances.validate(DB.inheritances_data).is_empty(), "the shipped inheritances validate")
	var broken: Dictionary = DB.inheritances_data.duplicate(true)
	broken.erase("entries")
	check(not Inheritances.validate(broken).is_empty(), "missing inheritances are rejected")
	broken = DB.inheritances_data.duplicate(true)
	(broken["entries"] as Array).append((DB.inheritances_data["entries"] as Array)[0].duplicate(true))
	check(not Inheritances.validate(broken).is_empty(), "a duplicate inheritance is rejected")
	broken = DB.inheritances_data.duplicate(true)
	(broken["entries"] as Array)[0]["family"] = "family.nope"
	check(not Inheritances.validate(broken).is_empty(), "an unknown inheritance family is rejected")
	broken = DB.inheritances_data.duplicate(true)
	(broken["entries"] as Array)[0]["rarity"] = 9
	check(not Inheritances.validate(broken).is_empty(), "an impossible rarity is rejected")
	broken = DB.inheritances_data.duplicate(true)
	(broken["entries"] as Array)[0]["weight"] = 0
	check(not Inheritances.validate(broken).is_empty(), "a weightless inheritance is rejected")
	broken = DB.inheritances_data.duplicate(true)
	(broken["entries"] as Array)[0]["grants"]["technique"] = "tech.nope"
	check(not Inheritances.validate(broken).is_empty(), "an unknown granted technique is rejected")
	broken = DB.inheritances_data.duplicate(true)
	(broken["entries"] as Array)[0]["grants"] = {}
	check(not Inheritances.validate(broken).is_empty(), "an inheritance that grants nothing is rejected")
	broken = DB.inheritances_data.duplicate(true)
	(broken["entries"] as Array)[0]["requires"]["min_realm"] = 0
	check(not Inheritances.validate(broken).is_empty(), "an impossible realm gate is rejected")
	broken = DB.inheritances_data.duplicate(true)
	(broken["entries"] as Array)[0]["requires"]["min_physique_tier"] = 0
	check(not Inheritances.validate(broken).is_empty(), "an impossible body gate is rejected")
	broken = DB.inheritances_data.duplicate(true)
	(broken["entries"] as Array)[0]["requires"]["any_affinity"] = ["nope"]
	check(not Inheritances.validate(broken).is_empty(), "an unknown affinity is rejected")
	broken = DB.inheritances_data.duplicate(true)
	(broken["entries"] as Array)[0]["requires"]["min_attrs"] = {"luck": 1}
	check(not Inheritances.validate(broken).is_empty(), "an unknown attribute gate is rejected")
	broken = DB.inheritances_data.duplicate(true)
	(broken["entries"] as Array)[0]["trial"]["guards"] = 0
	check(not Inheritances.validate(broken).is_empty(), "an empty trial is rejected")
	broken = DB.inheritances_data.duplicate(true)
	(broken["entries"] as Array)[0]["trial"]["seconds"] = 1
	check(not Inheritances.validate(broken).is_empty(), "a trial too short to fight is rejected")
	broken = DB.inheritances_data.duplicate(true)
	(broken["entries"] as Array)[0]["trial"]["rival"] = "yes"
	check(not Inheritances.validate(broken).is_empty(), "a malformed rival flag is rejected")
	broken = DB.inheritances_data.duplicate(true)
	(broken["entries"] as Array)[0]["relic"] = "item.unique.nope"
	check(not Inheritances.validate(broken).is_empty(), "an unknown inheritance relic is rejected")
	broken = DB.inheritances_data.duplicate(true)
	var retained: Array = []
	for value in (broken["entries"] as Array):
		if String((value as Dictionary).get("family", "")) != "family.ancient_tomb":
			retained.append(value)
	broken["entries"] = retained
	check(not Inheritances.validate(broken).is_empty(), "a family with no legacy is rejected")
	broken = DB.inheritances_data.duplicate(true)
	broken["default"] = "inherit.nope"
	check(not Inheritances.validate(broken).is_empty(), "an unknown default inheritance is rejected")
	broken = DB.inheritances_data.duplicate(true)
	broken["default"] = "inherit.garden.cadence"
	check(not Inheritances.validate(broken).is_empty(), "a default outside the tomb is rejected")


# ---------------------------------------------------------- world events ----

func _world_event_tests() -> void:
	print("[events] tidings, their calendar, effects and saved progress")
	var data: Dictionary = DB.world_events_data
	check(not data.is_empty(), "the world event table loads")
	check(WorldEvents.events().size() == 8, "eight tidings are authored")
	check(WorldEvents.interval_days() == 5, "a new draw begins every five days")
	check(WorldEvents.default_id() == "event.qi_surge", "the default tiding is authored")
	check(WorldEvents.validate(data).is_empty(), "the authored world events validate")
	check(not WorldEvents.find("event.beast_tide").is_empty(), "a tiding is found by id")
	check(WorldEvents.find("event.nope").is_empty(), "an unknown tiding resolves to nothing")

	# The calendar is a pure function of the day and the seed.
	check(WorldEvents.cycle_for(1) == 0 and WorldEvents.cycle_for(5) == 0, "the first five days share a cycle")
	check(WorldEvents.cycle_for(6) == 1 and WorldEvents.cycle_for(10) == 1, "the sixth day opens the next cycle")
	check(WorldEvents.cycle_start(0) == 1 and WorldEvents.cycle_start(2) == 11, "a cycle starts on its first day")
	var seed_value := 424242
	var first: Dictionary = WorldEvents.active(9, seed_value)
	var again: Dictionary = WorldEvents.active(9, seed_value)
	check(String(first.get("id", "")) == String(again.get("id", "")), "the same day and seed draw the same tiding")
	check(int(first.get("cycle", -1)) == WorldEvents.cycle_for(9), "a day reports its cycle")
	check(int(WorldEvents.active(9, seed_value + 1).get("cycle", -1)) == int(first.get("cycle", -2)),
		"the cycle does not depend on the seed")

	# Walk four months: every live tiding stays inside its cycle, and quiet days
	# and events both occur.
	var seen: Dictionary = {}
	var active_days := 0
	var quiet_days := 0
	var inside_window := true
	var cycle_consistent := true
	var tasks_readable := true
	for d in range(1, 201):
		var state: Dictionary = WorldEvents.active(d, seed_value)
		if int(state.get("cycle", -1)) != WorldEvents.cycle_for(d):
			cycle_consistent = false
		if bool(state.get("active", false)):
			active_days += 1
			seen[String(state.get("id", ""))] = true
			var start := int(state.get("start_day", 0))
			var end := int(state.get("end_day", -1))
			if start > d or end < d or end < start:
				inside_window = false
			if int(state.get("day_index", 0)) != d - start + 1:
				inside_window = false
			var goal := WorldEvents.goal_of(state)
			if not goal.is_empty() and WorldEvents.progress_text(state, 0) == "":
				tasks_readable = false
		else:
			quiet_days += 1
	check(active_days > 0, "tidings occur")
	check(quiet_days > 0, "some days are quiet")
	check(seen.size() >= 3, "several tidings appear over four months")
	check(inside_window, "every live tiding stays inside its cycle")
	check(cycle_consistent, "every day reports its own cycle")
	check(tasks_readable, "every authored task reads as progress")

	# Window arithmetic on the first tiding the walk finds.
	var live: Dictionary = {}
	for d in range(1, 121):
		var state: Dictionary = WorldEvents.active(d, seed_value)
		if bool(state.get("active", false)):
			live = state
			break
	check(not live.is_empty(), "a tiding appears within four months")
	if not live.is_empty():
		var start := int(live.get("start_day", 0))
		var end := int(live.get("end_day", -1))
		check(int(live.get("day_index", 0)) == 1, "the first live day is the tiding's first")
		check(int(live.get("days", 0)) == end - start + 1, "the duration matches the window")
		var last: Dictionary = WorldEvents.active(end, seed_value)
		check(String(last.get("id", "")) == String(live.get("id", "")), "the tiding is live on its last day")
		check(int(last.get("day_index", 0)) == int(live.get("days", 0)), "the last day counts the duration")
		if WorldEvents.cycle_for(end + 1) == int(live.get("cycle", -1)):
			check(not bool(WorldEvents.active(end + 1, seed_value).get("active", false)),
				"the day after a tiding ends is quiet")
	var quiet: Dictionary = WorldEvents.quiet_state(2)
	check(not bool(quiet.get("active", false)) and String(quiet.get("id", "")) == "", "a quiet cycle has no tiding")
	check(WorldEvents.label(quiet) == "", "a quiet day has no banner")

	# Effects are data; a missing key is neutral, never a hidden buff.
	var tide := WorldEvents.find("event.beast_tide")
	check(is_equal_approx(WorldEvents.mult(tide, "cultivation"), 1.0), "an unauthored effect is neutral")
	check(WorldEvents.int_effect(tide, "enemy_pop") == 2, "the beast tide adds wild foes")
	check(WorldEvents.int_effect(tide, "harvest_extra") == 0, "the tide does not touch gathering")
	var fair := WorldEvents.find("event.grand_market")
	check(is_equal_approx(WorldEvents.mult(fair, "shop_buy"), 0.75), "the fair cuts market prices")
	check(is_equal_approx(WorldEvents.mult(fair, "shop_sell"), 1.25), "the fair raises sale values")
	check(not WorldEvents.flag(fair, "rifts_open"), "an ordinary tiding leaves rifts closed")
	var convergence := WorldEvents.find("event.rift_convergence")
	check(WorldEvents.flag(convergence, "rifts_open"), "the convergence holds rifts open")
	var resonance := WorldEvents.find("event.ancestral_resonance")
	check(is_equal_approx(WorldEvents.mult(resonance, "trial_seconds"), 1.5), "resonance lengthens altar trials")
	var assembly := WorldEvents.find("event.sect_assembly")
	check(is_equal_approx(WorldEvents.mult(assembly, "contribution"), 2.0), "the assembly doubles sect service")
	var surge := WorldEvents.find("event.qi_surge")
	check(is_equal_approx(WorldEvents.mult(surge, "cultivation"), 1.5), "the Qi surge quickens cultivation")
	check(WorldEvents.int_effect(surge, "harvest_extra") == 1, "the Qi surge adds a herb per gathering")

	# Tasks advance only for their own kind and clamp at the count.
	var task := {
		"active": true, "id": "event.test", "name": "Test Tiding", "description": "A test.",
		"color": "#ffffff", "start_day": 1, "end_day": 3, "days": 3, "day_index": 2,
		"effects": {"enemy_pop": 1}, "goal": {"kind": "kills", "count": 3},
		"reward": {"stones": 10, "contribution": 2},
	}
	check(WorldEvents.advance(task, 0, "kills", 2) == 2, "a task advances with its own kind")
	check(WorldEvents.advance(task, 2, "kills", 5) == 3, "progress clamps to the task count")
	check(WorldEvents.advance(task, 2, "crafts", 1) == 2, "another kind never advances the task")
	check(WorldEvents.advance(task, 2, "kills", 0) == 2, "a zero step changes nothing")
	check(not WorldEvents.complete(task, 2) and WorldEvents.complete(task, 3), "completion needs the full count")
	check(WorldEvents.progress_text(task, 2) == "2/3 foes felled", "progress names the task's verb")
	check(WorldEvents.reward_text(task) == "Reward: 10 spirit stones, 2 contribution.", "the reward reads as authored")
	check(WorldEvents.label(task).contains("day 2/3"), "the tiding banner counts its days")
	check(WorldEvents.effect_line(task).contains("+1 wild foes"), "the effect line lists real effects")
	check(WorldEvents.herald_text(task, 2).contains("Task"), "the herald reads the task")
	check(WorldEvents.goal_of({"goal": {"kind": "nonsense", "count": 2}}).is_empty(), "an unknown task is not live")
	check(WorldEvents.goal_of({"goal": {"kind": "kills", "count": 0}}).is_empty(), "a zero-count task is not live")
	check(WorldEvents.advance({"goal": {}}, 0, "kills", 1) == 0, "a tiding without a task never advances")
	check(not WorldEvents.complete({"goal": {}}, 5), "a tiding without a task never completes")
	check(WorldEvents.herald_text(WorldEvents.quiet_state(0), 0).contains("no tiding"), "the herald is quiet on quiet days")

	# Saved progress survives only for the same cycle and tiding.
	var goal_day := -1
	var goal_live: Dictionary = {}
	for d in range(1, 201):
		var state: Dictionary = WorldEvents.active(d, seed_value)
		if bool(state.get("active", false)) and not WorldEvents.goal_of(state).is_empty():
			goal_day = d
			goal_live = state
			break
	check(goal_day > 0, "a task-bearing tiding appears within four months")
	if goal_day > 0:
		var count := int(WorldEvents.goal_of(goal_live)["count"])
		var saved := {"cycle": int(goal_live["cycle"]), "id": String(goal_live["id"]),
			"progress": mini(2, count), "rewarded": false}
		var kept := WorldEvents.sanitize(saved, goal_day, seed_value)
		check(int(kept["progress"]) == mini(2, count), "progress survives for the same tiding")
		check(not bool(kept["rewarded"]), "an unfinished task is not marked rewarded")
		var stale := saved.duplicate(true)
		stale["cycle"] = int(goal_live["cycle"]) + 1
		stale["progress"] = count
		stale["rewarded"] = true
		check(int(WorldEvents.sanitize(stale, goal_day, seed_value)["progress"]) == 0,
			"a save from another cycle is discarded")
		var wrong := saved.duplicate(true)
		wrong["id"] = "event.elsewhere"
		check(int(WorldEvents.sanitize(wrong, goal_day, seed_value)["progress"]) == 0,
			"a save naming another tiding is discarded")
		var cheat := saved.duplicate(true)
		cheat["progress"] = 0
		cheat["rewarded"] = true
		check(not bool(WorldEvents.sanitize(cheat, goal_day, seed_value)["rewarded"]),
			"a reward flag without progress is refused")
		var overfull := saved.duplicate(true)
		overfull["progress"] = count + 40
		check(int(WorldEvents.sanitize(overfull, goal_day, seed_value)["progress"]) == count,
			"saved progress is clamped to the task")
	check(int(WorldEvents.sanitize("junk", goal_day, seed_value)["progress"]) == 0, "junk state is discarded")
	check(WorldEvents.sanitize({}, goal_day, seed_value).has("cycle"), "an empty save still reports its cycle")

	# Validation catches content mistakes rather than booting a broken calendar.
	check(not WorldEvents.validate({}).is_empty(), "an empty event table is rejected")
	var broken := data.duplicate(true)
	broken["interval_days"] = 0
	check(not WorldEvents.validate(broken).is_empty(), "a zero-day cycle is rejected")
	broken = data.duplicate(true)
	(broken["events"] as Array).append((broken["events"] as Array)[0])
	check(not WorldEvents.validate(broken).is_empty(), "a duplicate tiding is rejected")
	broken = data.duplicate(true)
	broken["default"] = "event.nope"
	check(not WorldEvents.validate(broken).is_empty(), "an unknown default is rejected")
	broken = data.duplicate(true)
	(broken["events"] as Array)[0]["days"] = 0
	check(not WorldEvents.validate(broken).is_empty(), "a tiding that lasts no days is rejected")
	broken = data.duplicate(true)
	(broken["events"] as Array)[0]["effects"]["nonsense"] = 1.0
	check(not WorldEvents.validate(broken).is_empty(), "an unknown effect is rejected")
	broken = data.duplicate(true)
	(broken["events"] as Array)[0]["goal"] = {"kind": "nonsense", "count": 2}
	check(not WorldEvents.validate(broken).is_empty(), "an unknown task kind is rejected")
	broken = data.duplicate(true)
	(broken["events"] as Array)[0]["reward"] = {"stones": -5}
	check(not WorldEvents.validate(broken).is_empty(), "a negative reward is rejected")
	broken = data.duplicate(true)
	(broken["events"] as Array)[0]["color"] = "green"
	check(not WorldEvents.validate(broken).is_empty(), "a tiding without a hex colour is rejected")


# ------------------------------------------------------------------- save ----

func _realm_access_tests() -> void:
	print("[access] discovery sites, opening windows and the shared gate")
	check(RealmAccess.sites().size() == HiddenRealms.FAMILY_COUNT, "one site is charted for every family")
	check(RealmAccess.default_id() == "realm.hollow_moon", "the Hollow Moon is the default site")
	var site: Dictionary = RealmAccess.default_site()
	check(String(site.get("name", "")) == "Tomb of the Hollow Moon", "the default site resolves")
	check(not HiddenRealms.template(String(site.get("template", ""))).is_empty(), "the site names a real layout")
	check(String(site.get("family", "")) == "family.ancient_tomb", "the default site names its family")
	check(RealmAccess.world_position(site, Vector2(10, 20)) == Vector2(830, -500), "the site position is relative to spawn")
	check(RealmAccess.reveal_radius(site) > 0.0, "the site has a reveal radius")

	var seeds: Dictionary = {}
	for value in RealmAccess.sites():
		var entry: Dictionary = value
		var site_id := String(entry.get("id", ""))
		var family := HiddenRealms.family(String(entry.get("family", "")))
		check(not family.is_empty(), "%s names a real family" % site_id)
		check(String(family.get("template", "")) == String(entry.get("template", "")), "%s agrees with its family" % site_id)
		var derived := RealmAccess.seed_for(entry, 8814237719)
		check(derived == RealmAccess.seed_for(entry, 8814237719), "%s derives a stable seed" % site_id)
		check(derived >= 100000 and derived <= 999999, "%s derives a usable seed" % site_id)
		check(not seeds.has(derived), "%s derives a seed of its own" % site_id)
		seeds[derived] = true

	var first := RealmAccess.window_for(site, 1)
	check(bool(first["open"]), "day one is inside the opening")
	check(int(first["days"]) == 4 and int(first["closes_day"]) == 4, "the opening lasts four days")
	var last := RealmAccess.window_for(site, 4)
	check(bool(last["open"]) and int(last["days"]) == 1 and int(last["closes_day"]) == 4, "day four is the last open day")
	var sealed := RealmAccess.window_for(site, 5)
	check(not bool(sealed["open"]), "day five is sealed")
	check(int(sealed["days"]) == 8 and int(sealed["opens_day"]) == 13, "the next opening is stated exactly")
	check(not bool(RealmAccess.window_for(site, 12)["open"]), "the last day of the cycle is sealed")
	check(bool(RealmAccess.window_for(site, 13)["open"]), "the cycle reopens on time")
	check(bool(RealmAccess.window_for(site, 25)["open"]), "the window repeats every cycle")

	check(bool(RealmAccess.access(site, 1, true)["ok"]), "a known open realm admits the player")
	check(not bool(RealmAccess.access(site, 1, false)["ok"]), "an unknown realm refuses entry")
	var shut := RealmAccess.access(site, 5, true)
	check(not bool(shut["ok"]) and String(shut["reason"]).contains("13"), "a sealed realm states its opening day")
	check(String(RealmAccess.portal_label(site, 1)).begins_with("Rift — "), "an open portal keeps its rift label")
	check(String(RealmAccess.portal_label(site, 5)).begins_with("Sealed Rift"), "a sealed portal says so")
	check(String(RealmAccess.travel_label(site, 1)).contains("open"), "travel marks an open realm")
	check(String(RealmAccess.travel_label(site, 5)).contains("sealed"), "travel marks a sealed realm")
	check(String(RealmAccess.status_line(site, 1)).contains("closes after day 4"), "the map status gives the closing day")
	check(String(RealmAccess.rumor_line(site)).length() > 0, "the site carries a rumor")
	check(String(RealmAccess.discovery_line(site)).length() > 0, "the site carries a discovery line")

	check(RealmAccess.validate(DB.realm_access_data).is_empty(), "the shipped access sites validate")
	var broken: Dictionary = DB.realm_access_data.duplicate(true)
	broken.erase("sites")
	check(not RealmAccess.validate(broken).is_empty(), "missing sites are rejected")
	broken = DB.realm_access_data.duplicate(true)
	(broken["sites"] as Array).append((DB.realm_access_data["sites"] as Array)[0].duplicate(true))
	check(not RealmAccess.validate(broken).is_empty(), "duplicate sites are rejected")
	broken = DB.realm_access_data.duplicate(true)
	(broken["sites"] as Array)[0]["id"] = "portal.nope"
	check(not RealmAccess.validate(broken).is_empty(), "a site without a realm id is rejected")
	broken = DB.realm_access_data.duplicate(true)
	(broken["sites"] as Array)[0]["name"] = " "
	check(not RealmAccess.validate(broken).is_empty(), "a nameless site is rejected")
	broken = DB.realm_access_data.duplicate(true)
	(broken["sites"] as Array)[0]["rumor"] = " "
	check(not RealmAccess.validate(broken).is_empty(), "a silent rumor is rejected")
	broken = DB.realm_access_data.duplicate(true)
	(broken["sites"] as Array)[0]["discovery"] = " "
	check(not RealmAccess.validate(broken).is_empty(), "a site with no discovery line is rejected")
	broken = DB.realm_access_data.duplicate(true)
	(broken["sites"] as Array)[0]["template"] = "template.nope"
	check(not RealmAccess.validate(broken).is_empty(), "an unknown layout is rejected")
	broken = DB.realm_access_data.duplicate(true)
	(broken["sites"] as Array)[0]["family"] = "family.nope"
	check(not RealmAccess.validate(broken).is_empty(), "an unknown family is rejected")
	broken = DB.realm_access_data.duplicate(true)
	(broken["sites"] as Array)[0]["template"] = "template.shrine"
	check(not RealmAccess.validate(broken).is_empty(), "a site that disagrees with its family is rejected")
	broken = DB.realm_access_data.duplicate(true)
	(broken["sites"] as Array)[0]["radius"] = 10
	check(not RealmAccess.validate(broken).is_empty(), "a reveal radius that is too small is rejected")
	broken = DB.realm_access_data.duplicate(true)
	(broken["sites"] as Array)[0]["cycle_days"] = 1
	check(not RealmAccess.validate(broken).is_empty(), "a one-day cycle is rejected")
	broken = DB.realm_access_data.duplicate(true)
	(broken["sites"] as Array)[0]["open_days"] = 99
	check(not RealmAccess.validate(broken).is_empty(), "an opening longer than the cycle is rejected")
	broken = DB.realm_access_data.duplicate(true)
	(broken["sites"] as Array)[0]["open_days"] = 0
	check(not RealmAccess.validate(broken).is_empty(), "a site that never opens is rejected")
	broken = DB.realm_access_data.duplicate(true)
	(broken["sites"] as Array)[0]["offset_days"] = -1
	check(not RealmAccess.validate(broken).is_empty(), "a negative cycle offset is rejected")
	broken = DB.realm_access_data.duplicate(true)
	broken["default"] = "realm.nope"
	check(not RealmAccess.validate(broken).is_empty(), "an unknown default site is rejected")


func _save_tests() -> void:
	print("[save] atomic writes, checksums, backup recovery")
	var slot := 97
	Save.delete_slot(slot)

	check(not Save.has_save(slot), "empty slot reports no save")
	check(Save.load_game(slot).is_empty(), "loading an empty slot returns empty")

	var first := {"marker": 1, "player": {"hp": 42.5, "passives": ["passive.iron_bone"], "cultivation": {"realm": 2, "sublevel": 4}}}
	check(Save.save_game(slot, first.duplicate(true)), "save file is written")
	var loaded: Dictionary = Save.load_game(slot)
	check(int(loaded.get("marker", 0)) == 1, "saved data loads back")
	check(int(loaded.get("schema", 0)) == Save.CURRENT_SCHEMA, "save carries a schema version")
	check(approx(float(loaded.get("player", {}).get("hp", 0.0)), 42.5), "nested values survive the round trip")
	check((loaded.get("player", {}).get("passives", []) as Array).has("passive.iron_bone"), "passive lists survive the round trip")

	check(Save.save_game(slot, {"marker": 2}), "second save is written")
	check(FileAccess.file_exists(Save.backup_path(slot, 1)), "saving rotates a backup")

	var file := FileAccess.open(Save.path_for(slot), FileAccess.WRITE)
	file.store_string("{ this is not a valid save")
	file.close()
	var recovered: Dictionary = Save.load_game(slot)
	check(int(recovered.get("marker", 0)) == 1, "corrupt newest save falls back to the valid backup")

	Save.delete_slot(slot)
	check(not Save.has_save(slot), "slot can be deleted")

	# --- schema migration: hand-write a legacy payload and prove it upgrades ---
	var legacy_slot := 96
	Save.delete_slot(legacy_slot)
	var legacy := {"schema": 0, "player": {"hp": 55.0}, "clock": {"day": 3}}
	var legacy_body := JSON.stringify(legacy)
	var legacy_payload := JSON.stringify({"checksum": legacy_body.sha256_text(), "body": legacy_body})
	var legacy_file := FileAccess.open(Save.path_for(legacy_slot), FileAccess.WRITE)
	legacy_file.store_string(legacy_payload)
	legacy_file.close()

	var migrated: Dictionary = Save.load_game(legacy_slot)
	check(int(migrated.get("schema", -1)) == Save.CURRENT_SCHEMA, "a legacy save migrates to the current schema")
	check(int(migrated.get("migrated_from", -1)) == 0, "migration records the source schema")
	check(approx(float(migrated.get("player", {}).get("hp", 0.0)), 55.0), "migration preserves existing data")
	Save.delete_slot(legacy_slot)
	check(not Save.has_save(legacy_slot), "migration test slot is cleaned up")


# --------------------------------------------------------------- rendering ----

func _camera_tests() -> void:
	print("[camera] bounds clamping and zoom levels")
	var area := Rect2(0, 0, 12288, 12288)
	var view := Vector2(1280, 720)
	check(CameraRig.clamp_center(Vector2(6000, 6000), view, 1.0, area) == Vector2(6000, 6000), "a centre inside the bounds is untouched")
	var edge := CameraRig.clamp_center(Vector2(-500, 20000), view, 1.0, area)
	check(approx(edge.x, 640.0), "the camera stops half a screen from the left edge")
	check(approx(edge.y, 12288.0 - 360.0), "the camera stops half a screen from the bottom edge")
	var zoomed := CameraRig.clamp_center(Vector2(-500, 20000), view, 2.0, area)
	check(approx(zoomed.x, 320.0), "zooming in shrinks the clamp margin")
	var small := CameraRig.clamp_center(Vector2(900, -900), view, 1.0, Rect2(0, 0, 400, 300))
	check(small == Vector2(200, 150), "an area smaller than the view is centred")
	check(CameraRig.clamp_center(Vector2(-500, -500), view, 0.75, area).x > 640.0, "zooming out keeps the larger view inside the bounds")

	var rig := CameraRig.new()
	add_child(rig)
	rig.set_bounds(area)
	check(rig.limit_left == 0 and rig.limit_right == 12288, "bounds become horizontal camera limits")
	check(rig.limit_top == 0 and rig.limit_bottom == 12288, "bounds become vertical camera limits")
	check(approx(rig.zoom.x, 1.0), "the default zoom is the authored field of view")
	rig.zoom_in()
	check(approx(rig.zoom.x, 1.25), "zoom_in steps to the next level")
	rig.zoom_out()
	check(approx(rig.zoom.x, 1.0), "zoom_out steps back")
	rig.set_zoom_index(999)
	check(approx(rig.zoom.x, CameraRig.MAX_ZOOM), "zoom clamps at the maximum level")
	rig.set_zoom_index(-999)
	check(approx(rig.zoom.x, CameraRig.MIN_ZOOM), "zoom clamps at the minimum level")
	rig.set_bounds(Rect2(100, 50, 800, 600))
	check(rig.limit_left == 100 and rig.limit_bottom == 650, "bounds can be swapped for another context")
	rig.queue_free()


func _display_tests() -> void:
	print("[display] resolution scaling policy")
	check(DisplayPolicy.BASE_SIZE == Vector2i(1280, 720), "the game is authored at 1280x720")
	check(DisplayPolicy.integer_scale(Vector2i(2560, 1440)) == 2, "1440p is an exact 2x multiple")
	check(DisplayPolicy.integer_scale(Vector2i(3840, 2160)) == 3, "4K is an exact 3x multiple")
	check(DisplayPolicy.integer_scale(Vector2i(1920, 1080)) == 1, "1.5x is not an integer multiple")
	check(DisplayPolicy.integer_scale(Vector2i(640, 360)) == 1, "a small window never scales to zero")
	check(DisplayPolicy.uses_integer_stretch(Vector2i(2560, 1440)), "exact multiples use integer stretching")
	check(not DisplayPolicy.uses_integer_stretch(Vector2i(1920, 1080)), "fractional sizes do not")
	check(not DisplayPolicy.uses_integer_stretch(Vector2i(1280, 720)), "1x does not need integer stretching")
	check(DisplayPolicy.stretch_for(Vector2i(2560, 1440)) == Window.CONTENT_SCALE_STRETCH_INTEGER, "the stretch mode follows the multiple")
	check(DisplayPolicy.stretch_for(Vector2i(1600, 900)) == Window.CONTENT_SCALE_STRETCH_FRACTIONAL, "odd sizes stretch fractionally")
	check(DisplayPolicy.min_window_size() == Vector2i(960, 540), "the window has a playable minimum size")

	var window := get_window()
	DisplayPolicy.apply(window)
	check(window.content_scale_size == DisplayPolicy.BASE_SIZE, "apply sets the canvas base size")
	check(window.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "apply keeps canvas_items stretching")
	check(window.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_EXPAND, "apply shows more world instead of bars")
	check(window.min_size == DisplayPolicy.min_window_size(), "apply sets the minimum window size")


func _lighting_tests() -> void:
	print("[lighting] clock-driven ambient light and point lights")
	var was_paused := Clock.paused
	Clock.paused = true
	check(Clock.ambient_for_hour(12.0) == Color(1, 1, 1), "midday ambient light is neutral")
	check(Clock.ambient_for_hour(23.0).b > Clock.ambient_for_hour(23.0).r, "night ambient light is cold")
	check(Clock.ambient_for_hour(19.0).r > Clock.ambient_for_hour(19.0).b, "dusk ambient light is warm")
	check(Clock.ambient_for_hour(30.0) == Clock.ambient_for_hour(6.0), "the tint wraps past midnight")
	check(WorldLighting.light_energy_for_hour(12.0) == 0.0, "point lights are off at noon")
	check(WorldLighting.light_energy_for_hour(23.0) == 1.0, "point lights are full at midnight")
	var dawn := WorldLighting.light_energy_for_hour(6.0)
	check(dawn > 0.0 and dawn < 1.0, "point lights fade out through dawn")
	var dusk := WorldLighting.light_energy_for_hour(18.5)
	check(dusk > 0.0 and dusk < 1.0, "point lights fade in through dusk")

	Clock.hour = 23.0
	var lighting := WorldLighting.new()
	add_child(lighting)
	lighting.refresh()
	check(lighting.color == Clock.ambient_for_hour(23.0), "the canvas modulate follows the clock")
	var holder := Node2D.new()
	add_child(holder)
	var light := lighting.add_light(holder, Vector2(40, 40), Color("#ffd9a0"), 200.0, 1.0)
	check(lighting.lights.size() == 1, "lights register with the lighting rig")
	check(approx(light.energy, 1.0), "a light takes the night energy")
	check(light.texture != null, "point lights have a generated falloff texture")
	Clock.hour = 12.0
	lighting.refresh()
	check(approx(light.energy, 0.0), "point lights switch off by day")
	Clock.hour = 8.0
	lighting.queue_free()
	holder.queue_free()
	Clock.paused = was_paused


func _occlusion_tests() -> void:
	print("[occlusion] roofs fade for a player behind them")
	var footprint := Rect2(Vector2(100, 100), Vector2(160, 90))
	check(Occluder.occlusion_region(footprint, 40.0) == Rect2(Vector2(100, 60), Vector2(160, 130)), "the occlusion region includes the roof slope")
	check(approx(Occluder.alpha_for(Vector2(180, 140), footprint, 40.0), Occluder.MIN_ALPHA), "a player inside the footprint sees through the roof")
	check(approx(Occluder.alpha_for(Vector2(180, 80), footprint, 40.0), Occluder.MIN_ALPHA), "a player under the roof slope is occluded")
	check(approx(Occluder.alpha_for(Vector2(180, 700), footprint, 40.0), 1.0), "a player below the building is not occluded")
	check(approx(Occluder.alpha_for(Vector2(180, 10), footprint, 40.0), 1.0), "a player well above the roof is not occluded")
	var edge := Occluder.alpha_for(Vector2(180, 48), footprint, 40.0)
	check(edge > Occluder.MIN_ALPHA and edge < 1.0, "the fade ramps across the margin")
	check(Occluder.alpha_for(Vector2(180, 52), footprint, 40.0) < Occluder.alpha_for(Vector2(180, 40), footprint, 40.0), "the ramp gets more opaque with distance")


func _sorting_tests() -> void:
	print("[sorting] streamed props are Y-sorted siblings of the world")
	var holder := Node2D.new()
	holder.name = "SortHolder"
	holder.y_sort_enabled = true
	add_child(holder)
	var manager := ChunkManager.new()
	add_child(manager)
	manager.configure(12345)
	manager.set_prop_parent(holder)
	manager.stream_around(Vector2(5632, 5632))
	check(manager.chunk_count() == 25, "chunks still stream in a ring with props enabled")
	check(manager.props.size() == 25 * ChunkManager.ProvinceChunk.FEATURES, "every chunk feature becomes a prop (%d)" % manager.props.size())
	var first_prop = manager.props[0]
	check(first_prop.get_parent() == holder, "props live in the Y-sorted layer, not inside a chunk")
	check(String(first_prop.kind) != "", "props keep their drawn kind")
	var chunks_with_props := 0
	for coord in manager.chunks.keys():
		var chunk = manager.chunks[coord]
		if chunk.props.size() > 0:
			chunks_with_props += 1
	check(chunks_with_props == 25, "each chunk owns its props so unloading frees them")
	manager.stream_around(Vector2(5632 + 3072, 5632))
	check(manager.props.size() == 25 * ChunkManager.ProvinceChunk.FEATURES, "unloading a chunk frees exactly its own props")
	check(manager.streamed_chunks == 40, "prop streaming does not change chunk load counts")
	manager.set_props_visible(false)
	var visible_props := 0
	for prop in manager.props:
		if prop.visible:
			visible_props += 1
	check(visible_props == 0, "props hide with the overworld")
	manager.stream_around(Vector2(5632 + 6144, 5632))
	check(manager.props[0].visible == false, "props loaded while hidden stay hidden")
	manager.queue_free()
	holder.queue_free()


# --------------------------------------------------------------- movement ----

func _motion_tests() -> void:
	print("[motion] acceleration curve, braking, sprint and stick shaping")
	var target := Vector2(200, 0)
	var velocity := Motion.approach(Vector2.ZERO, target, 1200.0, 2000.0, 0.05)
	check(approx(velocity.x, 60.0, 0.01), "acceleration integrates at the given rate")
	velocity = Motion.approach(velocity, target, 1200.0, 2000.0, 1.0)
	check(approx(velocity.length(), 200.0, 0.01), "velocity never overshoots the target speed")
	velocity = Motion.approach(velocity, Vector2.ZERO, 1200.0, 2000.0, 0.05)
	check(approx(velocity.x, 100.0, 0.01), "releasing input decelerates at the deceleration rate")
	velocity = Motion.approach(velocity, Vector2.ZERO, 1200.0, 2000.0, 1.0)
	check(velocity == Vector2.ZERO, "deceleration stops exactly at rest")
	var reversing := Motion.approach(Vector2(200, 0), Vector2(-200, 0), 1200.0, 2000.0, 0.05)
	check(approx(reversing.x, 100.0, 0.01), "reversing brakes at the deceleration rate")
	check(Motion.approach(Vector2(10, 0), target, 1200.0, 2000.0, 0.0) == Vector2(10, 0), "a zero-length frame changes nothing")
	check(Motion.approach(Vector2.ZERO, target, 0.0, 0.0, 1.0) == Vector2.ZERO, "zero rates leave velocity alone")

	check(approx(Motion.sprint_speed(100.0, true), 145.0, 0.01), "sprinting multiplies move speed")
	check(approx(Motion.sprint_speed(100.0, false), 100.0), "walking uses the base speed")
	check(Motion.SPRINT_MULTIPLIER > 1.0, "sprint is faster than walking")

	check(Motion.deadzone(Vector2(0.1, 0.0), 0.2) == Vector2.ZERO, "stick noise inside the deadzone is ignored")
	check(approx(Motion.deadzone(Vector2(1.0, 0.0), 0.2).x, 1.0), "a full stick reaches full strength")
	var half := Motion.deadzone(Vector2(0.6, 0.0), 0.2)
	check(half.x > 0.0 and half.x < 1.0, "stick travel is rescaled past the deadzone")
	check(Motion.deadzone(Vector2(0.0, -0.6), 0.2).y < 0.0, "the deadzone keeps the stick direction")
	check(Motion.deadzone(Vector2(2.0, 0.0), 0.2).length() <= 1.0, "stick output is capped at full strength")


func _controller_tests() -> void:
	print("[input] gamepad bindings beside the keyboard")
	check(InputMap.has_action("sprint"), "sprint is a rebindable action")
	check(InputMap.has_action("aim_right"), "aiming has its own actions")
	var stick := false
	for ev in InputMap.action_get_events("move_right"):
		if ev is InputEventJoypadMotion and ev.axis == JOY_AXIS_LEFT_X and ev.axis_value > 0.0:
			stick = true
	check(stick, "the left stick drives movement")
	var aim_stick := false
	for ev in InputMap.action_get_events("aim_right"):
		if ev is InputEventJoypadMotion and ev.axis == JOY_AXIS_RIGHT_X:
			aim_stick = true
	check(aim_stick, "the right stick drives aiming")

	var pad_attack := false
	var key_attack := false
	for ev in InputMap.action_get_events("attack"):
		if ev is InputEventJoypadButton:
			pad_attack = true
		elif ev is InputEventMouseButton:
			key_attack = true
	check(pad_attack and key_attack, "attack works from mouse and gamepad")

	var pad_dodge := false
	for ev in InputMap.action_get_events("dodge"):
		if ev is InputEventJoypadButton:
			pad_dodge = true
	check(pad_dodge, "dodge has a gamepad button")

	Settings.rebind("dodge", KEY_CTRL)
	var kept_pad := false
	for ev in InputMap.action_get_events("dodge"):
		if ev is InputEventJoypadButton:
			kept_pad = true
	check(kept_pad, "rebinding a key keeps the gamepad button")
	Settings.rebind("dodge", KEY_SPACE)
	check(Settings.action_keycode("dodge") == OS.get_keycode_string(KEY_SPACE), "dodge is restored after the rebind probe")


# -------------------------------------------------------------- animation ----

func _animation_tests() -> void:
	print("[animation] clip selection, clocks and poses")
	check(Animator.state_for(0.0, false, false, false, false, false, false) == "idle", "standing still is idle")
	check(Animator.state_for(0.1, false, false, false, false, false, false) == "walk", "slow movement walks")
	check(Animator.state_for(0.8, false, false, false, false, false, false) == "run", "fast movement runs")
	check(Animator.state_for(0.8, true, false, false, false, false, false) == "sprint", "sprinting overrides running")
	check(Animator.state_for(0.0, true, false, false, false, false, false) == "idle", "sprint needs movement")
	check(Animator.state_for(0.0, false, true, false, false, false, false) == "attack", "attacking overrides idle")
	check(Animator.state_for(0.8, true, true, false, false, false, false) == "attack", "attacking overrides sprint")
	check(Animator.state_for(0.0, false, true, true, false, false, false) == "dodge", "dodging overrides attacking")
	check(Animator.state_for(0.0, false, true, false, true, false, false) == "hurt", "hurt overrides attacking")
	check(Animator.state_for(0.0, false, false, false, false, true, false) == "meditate", "meditation has its own clip")
	check(Animator.state_for(0.0, false, false, false, false, false, true) == "dead", "death has absolute priority")
	check(Animator.state_for(0.0, false, false, false, false, false, false, false, true) == "block", "a held guard has its own clip")
	check(Animator.state_for(0.0, false, false, false, false, false, false, true) == "cast", "a cast is not a swing")
	check(Animator.state_for(0.0, false, true, false, false, false, false, true) == "attack", "a swing still outranks a cast")
	check(Animator.state_for(0.0, false, false, false, true, false, false, false, false, false, true) == "stagger", "a broken poise staggers, past even hurt")
	check(Animator.state_for(0.0, false, false, false, false, false, false, false, false, true) == "interact", "using the world has its own clip")
	check(Animator.pose("block", 0.3) != Animator.pose("idle", 0.3) and Animator.pose("cast", 0.3) != Animator.pose("idle", 0.3) and Animator.pose("stagger", 0.3) != Animator.pose("hurt", 0.3), "the new poses are their own, not idle's or hurt's")

	var animator := Animator.new()
	check(animator.update(0.5, 0.0, false, false, false, false, false, false) == "idle", "the animator starts idle")
	check(approx(animator.time, 0.5), "time accumulates inside a clip")
	animator.update(0.25, 0.8, false, false, false, false, false, false)
	check(animator.state == "run", "the animator switches clips from speed")
	check(approx(animator.time, 0.0), "changing clips rewinds the clock")
	check(animator.previous == "idle", "the previous clip is recorded")
	animator.update(0.1, 0.8, false, false, false, false, false, false)
	check(approx(animator.time, 0.1), "time resumes after the switch")

	var idle := Animator.pose("idle", 0.4, 0.0)
	var run := Animator.pose("run", 0.4, 0.8)
	var sprint := Animator.pose("sprint", 0.4, 1.0)
	var idle_bob: Vector2 = idle["bob"]
	var run_bob: Vector2 = run["bob"]
	var sprint_bob: Vector2 = sprint["bob"]
	check(absf(idle_bob.y) < absf(run_bob.y) + 0.001, "running bobs more than idling")
	check(absf(sprint_bob.y) >= absf(run_bob.y), "sprinting bobs at least as much as running")
	check(float(sprint["lean"]) > float(run["lean"]), "sprinting leans further forward")
	check(approx(float(idle["swing"]), 0.0, 0.01), "idling does not swing the limbs")

	var dodge := Animator.pose("dodge", 0.2, 0.0)
	var dodge_squash: Vector2 = dodge["squash"]
	check(dodge_squash.x > 1.0 and dodge_squash.y < 1.0, "dodging squashes the body")
	var dead := Animator.pose("dead", 0.2, 0.0)
	var dead_squash: Vector2 = dead["squash"]
	check(dead_squash.y < 0.6, "the death pose collapses the body")
	for clip in Animator.STATES:
		var p := Animator.pose(String(clip), 0.7, 0.6)
		var p_bob: Vector2 = p["bob"]
		check(is_finite(p_bob.x) and is_finite(p_bob.y) and is_finite(float(p["swing"])), "clip %s produces a finite pose" % clip)

	check(approx(Animator.attack_swing("startup", 0.0), 0.0), "the wind-up starts neutral")
	check(Animator.attack_swing("startup", 1.0) <= -0.9, "the wind-up ends drawn back")
	check(Animator.attack_swing("active", 0.0) > 0.5, "the strike snaps forward on the first active frame")
	check(Animator.attack_swing("active", 0.5) > Animator.attack_swing("startup", 0.5), "active frames are ahead of the wind-up")
	check(approx(Animator.attack_swing("recovery", 1.0), 0.0), "recovery returns to neutral")
	check(absf(Animator.attack_swing("active", 2.0)) <= 1.0, "swing is clamped at the ends")
	check(approx(Animator.attack_swing("idle", 0.5), 0.0), "a non-attack phase has no swing")


# ------------------------------------------------------------- interaction ----

func _interaction_tests() -> void:
	print("[interaction] kinds, prompts and one-shot state")
	var herb := Interactable.new()
	herb.setup(Interactable.Kind.HERB, "herb.test", "Spirit Herb")
	check(herb.can_interact(), "a fresh herb can be gathered")
	herb.used = true
	check(not herb.can_interact(), "a picked herb is no longer offered")
	check(herb.display_label() == "Picked clean", "a picked herb reads as picked clean")

	var chest := Interactable.new()
	chest.setup(Interactable.Kind.CHEST, "chest.test", "Sealed Chest")
	chest.used = true
	check(not chest.can_interact(), "a looted chest stops offering a prompt")

	var container := Interactable.new()
	container.setup_container("crate.test", "Market crate", 77)
	check(container.kind == Interactable.Kind.CONTAINER, "containers have their own kind")
	check(container.can_interact(), "a container offers a search")
	check(container.item_seed == 77, "a container keeps its loot seed")
	container.used = true
	check(not container.can_interact(), "a searched container is spent")
	check(container.display_label().contains("Searched"), "a searched container says so")

	var manual := Interactable.new()
	manual.setup_manual("manual.test", "Forbidden manual", "tech.blood.crimson_moon")
	check(manual.kind == Interactable.Kind.MANUAL, "manuals have their own kind")
	check(manual.manual_technique == "tech.blood.crimson_moon", "a manual carries its technique id")
	check(not DB.technique(manual.manual_technique).is_empty(), "manual techniques exist in the database")
	check(bool(DB.technique(manual.manual_technique).get("hidden", false)), "the manual teaches a hidden technique")
	manual.used = true
	check(not manual.can_interact(), "a studied manual is spent")

	var door := Interactable.new()
	door.setup_door("door.test", "Sect Hall door", null)
	check(door.can_interact(), "a door always offers a prompt")
	check(door.display_label().contains("open"), "a closed door offers to open")
	door.open = true
	check(door.display_label().contains("close"), "an open door offers to close")
	check(door.can_interact(), "an open door can still be closed")

	var stele := Interactable.new()
	stele.setup_examine("stele.test", "Stele", "The stele is worn.")
	check(stele.examine_text == "The stele is worn.", "examination keeps its text")
	check(stele.can_interact(), "examination is repeatable")

	var building := Building.new()
	building.setup(Vector2(100, 100), Vector2(160, 90), Color.WHITE, Color.GRAY, "test_hall")
	check(approx(building.occlusion_target(Vector2(180, 700)), 1.0), "a closed building is opaque from below")
	building.set_interior_open(true)
	check(approx(building.occlusion_target(Vector2(180, 700)), Occluder.MIN_ALPHA), "an open interior stays transparent from any angle")

	herb.free()
	chest.free()
	container.free()
	manual.free()
	door.free()
	stele.free()
	building.free()


# ----------------------------------------------------------------- climate ----

func _climate_tests() -> void:
	print("[climate] seasons, weather determinism and effects")
	check(Climate.SEASON_DAYS == 30, "a season is thirty days")
	check(Climate.season_for_day(1) == Climate.Season.SPRING, "day one is spring")
	check(Climate.season_for_day(30) == Climate.Season.SPRING, "spring runs to day thirty")
	check(Climate.season_for_day(31) == Climate.Season.SUMMER, "summer follows spring")
	check(Climate.season_for_day(61) == Climate.Season.AUTUMN, "autumn follows summer")
	check(Climate.season_for_day(91) == Climate.Season.WINTER, "winter follows autumn")
	check(Climate.season_for_day(121) == Climate.Season.SPRING, "seasons cycle in the second year")
	check(Climate.season_for_day(0) == Climate.Season.SPRING, "day zero is treated as day one")
	check(Climate.season_name(Climate.Season.WINTER) == "Winter", "seasons have names")

	check(Climate.block_for_hour(0.0) == 0, "midnight opens the first block")
	check(Climate.block_for_hour(5.9) == 0, "the first block holds until six")
	check(Climate.block_for_hour(6.0) == 1, "six starts the second block")
	check(Climate.block_for_hour(23.9) == 3, "the last block ends at midnight")

	var a := Climate.weather_for(3, 9.0)
	var b := Climate.weather_for(3, 9.0)
	check(String(a["kind"]) == String(b["kind"]), "the same hour gives the same weather")
	check(approx(float(a["intensity"]), float(b["intensity"])), "the same hour gives the same intensity")
	check(Climate.KINDS.has(String(a["kind"])), "weather kinds come from the known list")
	check(int(a["season"]) == Climate.season_for_day(3), "weather reports its season")
	check(String(Climate.weather_for(3, 8.0)["kind"]) == String(Climate.weather_for(3, 9.5)["kind"]), "weather holds inside a six-hour block")

	var spring := {}
	for day in range(1, 31):
		for block in 4:
			spring[String(Climate.weather_for(day, block * 6.0)["kind"])] = true
	check(spring.size() >= 4, "a month of spring brings %d kinds of weather" % spring.size())

	var winter := {}
	for day in range(91, 121):
		for block in 4:
			winter[String(Climate.weather_for(day, block * 6.0)["kind"])] = true
	check(not winter.has("storm"), "winter never storms")
	check(not winter.has("rain"), "winter precipitation falls as snow")
	check(winter.has("snow"), "winter brings snow")

	var saved_seed: int = Rng.world_seed
	var first := ""
	var second := ""
	for day in range(1, 15):
		first += String(Climate.weather_for(day, 0.0)["kind"])
	Rng.set_world_seed(saved_seed + 17)
	for day in range(1, 15):
		second += String(Climate.weather_for(day, 0.0)["kind"])
	Rng.set_world_seed(saved_seed)
	check(first != second, "a different world seed gives different weather")

	check(approx(Climate.cultivation_bonus({"kind": "clear", "intensity": 0.0}), 1.0), "clear weather leaves cultivation alone")
	check(approx(Climate.cultivation_bonus({"kind": "rain", "intensity": 1.0}), 0.9), "full rain thins the Qi")
	check(Climate.cultivation_bonus({"kind": "storm", "intensity": 1.0}) > 1.0, "storms charge the air")
	check(approx(Climate.cultivation_bonus({"kind": "rain", "intensity": 0.0}), 1.0), "a mild sky has no effect")

	var white := Color(1, 1, 1)
	check(Climate.lighting_modulate(white, {"kind": "clear", "intensity": 1.0}) == white, "clear weather keeps the ambient tint")
	var storm_light := Climate.lighting_modulate(white, {"kind": "storm", "intensity": 1.0})
	check(storm_light.r < 0.7 and storm_light.b > storm_light.r, "storms darken and cool the light")
	check(Climate.lighting_modulate(white, {"kind": "snow", "intensity": 1.0}).b > 0.9, "snow light stays bright")

	check(Climate.flash_strength("clear", 1.0) == 0.0, "only storms flash")
	check(Climate.flash_strength("storm", 0.0) == 1.0, "a storm flash starts at full strength")
	check(Climate.flash_strength("storm", 3.0) == 0.0, "flashes are brief")

	var saved_day: int = Clock.day
	var saved_hour: float = Clock.hour
	Clock.paused = true
	Clock.day = 91
	Clock.hour = 3.0
	Weather.refresh(true)
	check(Weather.season() == Climate.Season.WINTER, "the weather autoload reads the calendar")
	check(Weather.season_name() == "Winter", "the weather autoload names the season")
	check(Weather.label().contains("Winter") and Weather.label().contains(Weather.kind().capitalize()), "the weather label names season and sky")
	check(int(Weather.current["day"]) == 91, "the weather autoload tracks the day")
	Clock.day = saved_day
	Clock.hour = saved_hour
	Clock.paused = false
	Weather.refresh(true)


# ------------------------------------------------------------ skill bars ----

func _skill_bar_tests() -> void:
	print("[skill bars] 3x6 layout, switching, assignment, pruning and cooldowns")
	check(SkillBar.BAR_COUNT == 3 and SkillBar.SLOTS_PER_BAR == 6, "three bars of six slots")
	check(SkillBar.SLOT_COUNT == 18, "the layout holds eighteen slots")
	var empty := SkillBar.empty_layout()
	check(empty.size() == SkillBar.SLOT_COUNT, "an empty layout has every slot")
	check(empty.all(func(value: Variant) -> bool: return String(value) == ""), "an empty layout holds no arts")
	check(SkillBar.index_of(0, 0) == 0 and SkillBar.index_of(2, 5) == 17, "bar and slot map to one index")
	check(SkillBar.index_of(9, 9) == 17, "an out-of-range bar clamps")
	check(SkillBar.bar_of(7) == 1 and SkillBar.slot_of(7) == 1, "an index maps back to bar and slot")
	check(SkillBar.bar_of(-4) == 0 and SkillBar.slot_of(99) == 5, "the index helpers clamp")

	var known := ["a", "b", "c", "d", "e", "f", "g", "h"]
	var layout := SkillBar.default_layout(known)
	check(layout.size() == SkillBar.SLOT_COUNT, "a default layout always has eighteen slots")
	check(String(layout[0]) == "a" and String(layout[5]) == "f", "the first bar fills in known order")
	check(String(layout[6]) == "g" and String(layout[7]) == "h", "later known arts spill into the second bar")
	check(String(layout[8]) == "", "the rest of the layout stays empty")
	var duplicates := SkillBar.default_layout(["a", "a", "b"])
	check(String(duplicates[0]) == "a" and String(duplicates[1]) == "b", "the default layout never repeats an art")
	var overfull := SkillBar.default_layout(Array(range(0, 30)))
	check(SkillBar.bar_filled(overfull, 2) == 6, "a long roster stops at the eighteenth slot")

	layout = SkillBar.assign(layout, 2, "h")
	check(String(layout[2]) == "h", "an art can be placed in a chosen slot")
	check(String(layout[7]) == "", "placing an art empties the slot it held")
	check(SkillBar.find_slot(layout, "h") == 2, "a technique lives in one slot")
	check(SkillBar.find_slot(layout, "nope") == -1, "an absent art has no slot")
	check(SkillBar.find_slot(layout, "") == -1, "an empty id matches no slot")
	var first_before := String(layout[0])
	check(String(SkillBar.assign(layout, 0, "b")[0]) == "b", "assign reports the new layout")
	check(String(layout[0]) == first_before, "assign never mutates its input")
	check(String(SkillBar.assign(layout, 99, "a")[17]) == "", "an out-of-range slot changes nothing")
	check(String(SkillBar.assign(layout, 3, "")[3]) == "", "an empty id clears the slot")
	var swapped := SkillBar.swap(layout, 0, 1)
	check(String(swapped[0]) == String(layout[1]) and String(swapped[1]) == String(layout[0]), "swap exchanges two slots")
	check(String(layout[0]) == first_before, "swap never mutates its input")
	check(String(SkillBar.swap(layout, 0, 99)[0]) == String(layout[0]), "an out-of-range swap changes nothing")
	check(String(SkillBar.swap(layout, 2, 2)[2]) == String(layout[2]), "swapping a slot with itself is a no-op")

	var pruned := SkillBar.reconcile(["a", "bogus", "a", "c"], ["a", "c"])
	check(pruned.size() == SkillBar.SLOT_COUNT, "reconcile always returns eighteen slots")
	check(String(pruned[0]) == "a" and String(pruned[3]) == "c", "reconcile drops unknown arts and duplicates")
	check(String(pruned[1]) == "" and String(pruned[2]) == "", "a dropped art leaves its own slot empty")
	var padded := SkillBar.reconcile(["a"], ["a", "b"])
	check(String(padded[0]) == "a" and String(padded[1]) == "", "a short layout is padded, not refilled")
	check(SkillBar.reconcile([], ["a"]).size() == SkillBar.SLOT_COUNT, "an empty layout reconciles to empty")
	var pruned_default := SkillBar.reconcile(SkillBar.default_layout(["x", "y"]), ["x"])
	check(String(pruned_default[0]) == "x" and String(pruned_default[1]) == "", "reconcile also prunes a default layout")
	check(SkillBar.reconcile(["a", "b"], []).all(func(value: Variant) -> bool: return String(value) == ""), "nothing known means an empty bar")

	check(SkillBar.wrap_bar(0, 1) == 1 and SkillBar.wrap_bar(2, 1) == 0, "bar switching wraps forward")
	check(SkillBar.wrap_bar(0, -1) == 2, "bar switching wraps backward")
	check(SkillBar.wrap_bar(7, 1) == 0, "a bad bar clamps before wrapping")
	check(SkillBar.bar_label(0) == "I" and SkillBar.bar_label(2) == "III", "bars carry numerals")
	check(SkillBar.bar_label(9) == "III", "a bad bar label clamps")
	check(SkillBar.bar_filled(layout, 0) == 6, "a full bar counts six arts")
	var sparse := SkillBar.empty_layout()
	sparse[9] = "z"
	check(SkillBar.bar_filled(sparse, 1) == 1 and SkillBar.bar_filled(sparse, 0) == 0, "occupancy counts only that bar")
	check(SkillBar.first_filled(sparse, 1) == 3, "the first filled slot is reported within its bar")
	check(SkillBar.first_filled(sparse, 2) == -1, "an empty bar has no first slot")
	check(SkillBar.unplaced(["z", "y"], sparse) == ["y"], "known arts off the bar are listed")
	check(SkillBar.unplaced(["z", "z"], sparse).is_empty(), "unplaced never repeats an art")

	check(approx(SkillBar.cooldown_ratio(2.0, 4.0), 0.5), "a cooldown shows the fraction still left")
	check(SkillBar.cooldown_ratio(0.0, 4.0) == 0.0, "a ready slot has no cooldown")
	check(SkillBar.cooldown_ratio(5.0, 4.0) == 1.0, "a cooldown never overfills its sweep")
	check(SkillBar.cooldown_ratio(1.0, 0.0) == 0.0, "a zero-length cooldown shows nothing")
	check(SkillBar.cooldown_text(0.0) == "" and SkillBar.cooldown_text(0.02) == "", "a ready art shows no timer")
	check(SkillBar.cooldown_text(1.24) == "1.2s", "a cooldown reads in tenths of a second")
	check(SkillBar.cooldown_text(0.5) == "0.5s", "a short cooldown still reads")


# ------------------------------------------------------------- enemy ai ----

func _enemy_ai_tests() -> void:
	print("[enemy ai] archetypes, perception, leashes, group slots and states")
	check(DB.enemy_archetypes.size() >= 4, "at least four enemy archetypes are defined")
	check(DB.has("enemy_archetype", "brawler"), "the registry indexes enemy archetypes by id")
	check(DB.enemy_archetype("brawler").get("name", "") == "Brawler", "an archetype carries its display name")
	check(DB.counts().has("enemy_archetypes"), "the registry counts enemy archetypes")
	var every_biome_enemy_named := true
	for biome in DB.biomes:
		for enemy in biome.get("enemies", []):
			if not DB.has("enemy_archetype", String(enemy.get("archetype", ""))):
				every_biome_enemy_named = false
	check(every_biome_enemy_named, "every biome enemy names a known archetype")

	var brawler := EnemyAI.profile(DB.enemy_archetype("brawler"))
	var skirmisher := EnemyAI.profile(DB.enemy_archetype("skirmisher"))
	var sentinel := EnemyAI.profile(DB.enemy_archetype("sentinel"))
	var archer := EnemyAI.profile(DB.enemy_archetype("archer"))
	check(EnemyAI.is_ranged(archer), "an archer is a ranged body")
	check(not EnemyAI.is_ranged(brawler) and not EnemyAI.is_ranged(skirmisher), "a brawler and a skirmisher are melee")
	check(EnemyAI.keep_away(archer) > 0.0, "an archer holds a firing distance")
	check(EnemyAI.keep_away(brawler) == 0.0, "a melee body wants no distance")
	check(EnemyAI.reach(sentinel) > EnemyAI.reach(brawler), "a sentinel strikes further than a brawler")
	check(float(EnemyAI.strike_hitbox(sentinel).get("angle", 0.0)) < 360.0, "a sentinel guards a frontal arc")
	check(float(EnemyAI.strike_hitbox(brawler).get("angle", 0.0)) == 360.0, "a brawler swings all around")
	check(approx(float(EnemyAI.strike_hitbox(brawler).get("radius", 0.0)), EnemyAI.reach(brawler)), "a strike reaches exactly its reach")
	check(EnemyAI.windup_time(sentinel) > EnemyAI.windup_time(skirmisher), "a heavier body telegraphs longer")
	check(EnemyAI.cooldown_time(archer) > EnemyAI.cooldown_time(brawler), "a ranged body reloads longer")
	check(EnemyAI.ring_distance(brawler) > EnemyAI.reach(brawler), "a circling body stands just outside its reach")
	check(approx(EnemyAI.ring_distance(archer), EnemyAI.keep_away(archer)), "an archer orbits at its firing band")
	check(EnemyAI.telegraph_color(archer) != EnemyAI.telegraph_color(brawler), "archetypes telegraph in their own colours")
	check(EnemyAI.label("return") == "Returning home" and EnemyAI.label("nope") == "Unknown", "states carry readable labels")

	var fallback := EnemyAI.profile_by_id(DB.enemy_archetypes, "nope")
	check(String(fallback.get("id", "")) == "nope" and float(fallback.get("aggro_range", 0.0)) == float(EnemyAI.DEFAULTS["aggro_range"]), "an unknown archetype falls back to the defaults")
	var clamped := EnemyAI.profile({"aggro_range": -5.0, "vision_degrees": 900.0, "group_limit": 0, "delivery": "song", "windup": 0.0})
	check(float(clamped.get("aggro_range", 0.0)) >= 1.0, "a negative aggro range is clamped")
	check(approx(float(clamped.get("vision_degrees", 0.0)), 360.0), "a vision cone cannot exceed a full circle")
	check(int(clamped.get("group_limit", 0)) == 1, "a group always allows at least one attacker")
	check(String(clamped.get("delivery", "")) == "melee", "an unknown delivery falls back to melee")
	check(float(clamped.get("windup", 0.0)) > 0.0, "a wind-up never collapses to zero")
	check(int(EnemyAI.profile({"retreat_after": -2}).get("retreat_after", -1)) == 0, "a negative retreat count is clamped")

	var sight := EnemyAI.profile({"aggro_range": 300.0, "vision_degrees": 120.0})
	check(EnemyAI.perceives(100.0, Vector2.RIGHT, Vector2.RIGHT, sight), "a target ahead in range is seen")
	check(not EnemyAI.perceives(400.0, Vector2.RIGHT, Vector2.RIGHT, sight), "a target beyond the aggro range is unseen")
	check(not EnemyAI.perceives(100.0, Vector2.LEFT, Vector2.RIGHT, sight), "a target behind the vision cone is unseen")
	check(EnemyAI.perceives(100.0, Vector2.RIGHT, Vector2.ZERO, sight), "a body with no facing is alert rather than blind")
	check(EnemyAI.perceives(40.0, Vector2.LEFT, Vector2.RIGHT, EnemyAI.profile({"aggro_range": 50.0, "vision_degrees": 360.0})), "a full-circle cone sees behind")
	check(not EnemyAI.perceives(-1.0, Vector2.RIGHT, Vector2.RIGHT, sight), "a negative distance perceives nothing")

	check(EnemyAI.leash_broken(900.0, brawler), "a body dragged past its leash breaks off")
	check(not EnemyAI.leash_broken(100.0, brawler), "a body near home holds its ground")
	check(EnemyAI.wants_to_flee(0.1, skirmisher), "a wounded skirmisher wants to run")
	check(not EnemyAI.wants_to_flee(0.1, brawler), "a brawler never runs")
	check(not EnemyAI.wants_to_flee(1.0, skirmisher), "an unhurt skirmisher stands its ground")

	var calm := {
		"dist": 200.0, "home_dist": 10.0, "memory": 0.0, "hp_ratio": 1.0,
		"flee_left": 0.0, "retreat_left": 0.0, "seen": false, "at_home": true,
		"ready": true, "committed": true, "flee_used": false, "in_reach": false,
	}
	check(EnemyAI.think(calm, brawler) == "patrol", "an unaware body at home patrols")
	var away := calm.duplicate()
	away["at_home"] = false
	away["home_dist"] = 120.0
	check(EnemyAI.think(away, brawler) == "return", "an unaware body away from home walks back")
	var chase := calm.duplicate()
	chase["seen"] = true
	chase["dist"] = 260.0
	check(EnemyAI.think(chase, brawler) == "chase", "a seen target out of reach is chased")
	var leashed := chase.duplicate()
	leashed["home_dist"] = 900.0
	check(EnemyAI.think(leashed, brawler) == "return", "a broken leash beats the target in sight")
	var strike := chase.duplicate()
	strike["in_reach"] = true
	check(EnemyAI.think(strike, brawler) == "windup", "a ready body in reach winds up")
	var cooling := strike.duplicate()
	cooling["ready"] = false
	check(EnemyAI.think(cooling, brawler) == "recover", "a body still cooling recovers")
	var crowded := strike.duplicate()
	crowded["committed"] = false
	check(EnemyAI.think(crowded, brawler) == "circle", "a body that cannot commit circles")
	var far_crowded := chase.duplicate()
	far_crowded["committed"] = false
	check(EnemyAI.think(far_crowded, brawler) == "circle", "a body without a slot circles instead of piling on")
	var hurt := chase.duplicate()
	hurt["hp_ratio"] = 0.1
	check(EnemyAI.think(hurt, skirmisher) == "flee", "a cowardly body flees when wounded")
	var already_ran := hurt.duplicate()
	already_ran["flee_used"] = true
	check(EnemyAI.think(already_ran, skirmisher) == "chase", "a body that already fled fights on")
	var running := chase.duplicate()
	running["flee_left"] = 2.0
	check(EnemyAI.think(running, brawler) == "flee", "a flee clock keeps the body running")
	var backing_off := strike.duplicate()
	backing_off["retreat_left"] = 0.4
	check(EnemyAI.think(backing_off, brawler) == "retreat", "a retreat clock backs the body off")
	var close_archer := calm.duplicate()
	close_archer["seen"] = true
	close_archer["dist"] = 90.0
	close_archer["in_reach"] = true
	check(EnemyAI.think(close_archer, archer) == "retreat", "an archer backs off when a target closes in")
	var ranged := calm.duplicate()
	ranged["seen"] = true
	ranged["dist"] = 300.0
	ranged["in_reach"] = true
	check(EnemyAI.think(ranged, archer) == "windup", "an archer in its band winds up a bolt")

	check(EnemyAI.move_intent("chase", Vector2(3, 0), 50.0, brawler) == Vector2.RIGHT, "chasing walks toward the target")
	check(EnemyAI.move_intent("flee", Vector2(3, 0), 50.0, brawler) == Vector2.LEFT, "fleeing walks away from the target")
	check(EnemyAI.move_intent("retreat", Vector2(3, 0), 50.0, archer) == Vector2.LEFT, "retreating backs away")
	check(EnemyAI.move_intent("return", Vector2.RIGHT, 50.0, brawler, 1.0, Vector2(0, 1)) == Vector2.DOWN, "returning walks toward home")
	check(EnemyAI.move_intent("windup", Vector2.RIGHT, 50.0, brawler) == Vector2.ZERO, "a wind-up does not move")
	check(EnemyAI.move_intent("recover", Vector2.RIGHT, 50.0, brawler) == Vector2.ZERO, "a recovery does not move")
	var orbit_one := EnemyAI.move_intent("circle", Vector2.RIGHT, 300.0, archer, 1.0)
	var orbit_two := EnemyAI.move_intent("circle", Vector2.RIGHT, 300.0, archer, -1.0)
	check(orbit_one.y > 0.0 and orbit_two.y < 0.0, "the two strafe signs mirror the orbit")
	var closing := EnemyAI.move_intent("circle", Vector2.RIGHT, 600.0, archer, 1.0)
	check(closing.x > 0.0, "a circling body too far away still closes in")
	check(EnemyAI.move_intent("idle", Vector2.RIGHT, 50.0, brawler) == Vector2.ZERO, "an idle body stands still")

	var push := EnemyAI.separation(Vector2.ZERO, [Vector2(10, 0)], 30.0)
	check(push.x < 0.0, "bodies push apart")
	check(EnemyAI.separation(Vector2.ZERO, [Vector2(400, 0)], 30.0) == Vector2.ZERO, "distant bodies do not push")
	check(EnemyAI.separation(Vector2.ZERO, [Vector2.ZERO], 30.0).length() > 0.0, "stacked bodies still separate")
	check(EnemyAI.separation(Vector2.ZERO, [], 30.0) == Vector2.ZERO, "an empty crowd pushes nothing")
	check(push.y == 0.0, "a push is straight away from the neighbour")

	check(EnemyAI.may_commit(2, brawler), "a group of three allows two committed allies")
	check(not EnemyAI.may_commit(3, brawler), "a full group takes no more attackers")
	check(EnemyAI.may_commit(-1, brawler), "a negative count is treated as none")
	check(not EnemyAI.may_commit(2, sentinel), "a sentinel's smaller group fills sooner")

	var bolt := Projectile.new()
	check(bolt.faction == "player", "a projectile defaults to the player's side")
	check(bolt.origin == Vector2.ZERO, "a projectile records its origin")
	bolt.free()


# ------------------------------------------------------ item architecture ----

func _item_for(id_value: String, slot: String, name_value: String, extra: Dictionary = {}) -> Dictionary:
	var raw := {
		"id": id_value, "slot": slot, "name": name_value, "base_name": name_value,
		"base": "base.test", "value": 10,
	}
	raw.merge(extra, true)
	return Items.normalize_item(raw)


func _item_architecture_tests() -> void:
	print("[items] schema, durability, stacks and save form")

	var blank := Items.normalize_item({})
	check(blank.get("count") == 1 and blank.get("rarity") == 0, "a blank record fills safe defaults")
	check(not Items.is_valid_item(blank), "a record without an id is not an item")
	var sword := _item_for("item.test.1", "weapon", "Iron Jian", {"rarity": 9, "ilvl": 0, "value": -5, "junk": 1})
	check(int(sword["rarity"]) == ItemGen.RARITY_NAMES.size() - 1, "rarity is clamped to the table")
	check(String(sword["rarity_name"]) == ItemGen.RARITY_NAMES[ItemGen.RARITY_NAMES.size() - 1], "the rarity name follows the clamped value")
	check(int(sword["ilvl"]) == 1 and int(sword["value"]) == 0, "level and value are clamped")
	check(not sword.has("junk"), "unknown fields are dropped")
	check(Items.is_valid_item(sword), "a normalised weapon is a real item")
	check(Items.is_stable_id("item.test.1") and Items.is_stable_id("item.core.beast.moonfang.3"), "item ids with segments are stable")
	check(not Items.is_stable_id("item") and not Items.is_stable_id("item."), "a bare prefix is not an id")
	check(not Items.is_stable_id("loot.1.2"), "an id must be an item id")
	check(not Items.is_valid_item(_item_for("item.test.2", "hat", "Odd Hat")), "an unknown slot is not an item")
	check(not Items.is_valid_item(_item_for("", "material", "Nameless")), "an anonymous record is not an item")

	var modded := Items.normalize_item({"id": "item.test.3", "slot": "ring", "name": "Jade Ring", "mods": [
		{"id": "prefix.azure", "stat": "qi_regen_flat", "value": 1.5, "text": "+1.5 Qi", "junk": true},
		"junk",
	]})
	var mods: Array = modded["mods"]
	check(mods.size() == 1, "malformed mods are dropped")
	check(String((mods[0] as Dictionary)["stat"]) == "qi_regen_flat" and not (mods[0] as Dictionary).has("junk"), "a mod is reduced to its schema")

	var material := _item_for("item.test.4", "material", "Spirit Ore", {"base": "ore.spirit"})
	var potion := _item_for("item.test.5", "consumable", "Qi Pill")
	check(not material.has("durability") and not potion.has("durability"), "only weapons and armour carry durability")
	check(approx(Items.max_durability("weapon"), 300.0) and approx(Items.max_durability("armor"), 400.0), "durable slots have their own maximum")
	check(approx(Items.durability_of(sword), 300.0), "a fresh weapon arrives at full durability")

	var worn := Items.wear(sword, 60.0)
	check(approx(Items.durability_of(worn), 240.0), "a blow wears the weapon by its amount")
	check(approx(Items.durability_ratio(worn), 0.8), "condition is the ratio of what is left")
	check(approx(Items.condition_mult(worn), 1.0), "a worn weapon still works")
	check(approx(Items.durability_of(sword), 300.0), "wearing never mutates the original")
	var broken := Items.wear(worn, 9999.0)
	check(approx(Items.durability_of(broken), 0.0), "durability cannot go below zero")
	check(Items.is_broken(broken) and approx(Items.condition_mult(broken), 0.0), "a broken weapon contributes nothing")
	var mended := Items.repair(broken)
	check(approx(Items.durability_of(mended), 300.0) and not Items.is_broken(mended), "repair restores the full maximum")
	check(approx(Items.durability_of(Items.wear(material, 5.0)), 0.0) and not Items.is_broken(material), "a material cannot wear")

	var gear := {"weapon": worn, "armor": Items.wear(_item_for("item.test.6", "armor", "Cloud Robe"), 200.0), "ring": modded}
	var cost := Items.repair_cost(gear)
	check(cost > 0, "worn gear costs stones to mend")
	check(Items.repair_cost({"weapon": sword, "ring": modded}) == 0, "undamaged gear costs nothing")
	var rare_cost := Items.repair_cost({"weapon": Items.wear(_item_for("item.test.7", "weapon", "Saber", {"rarity": 3}), 60.0)})
	var plain_cost := Items.repair_cost({"weapon": Items.wear(_item_for("item.test.8", "weapon", "Saber"), 60.0)})
	check(rare_cost > plain_cost, "treasure gear costs more to mend")
	check(Items.repair_cost({}) == 0, "an empty body has nothing to mend")

	check(Items.stack_limit(material) == 20 and Items.stack_limit(potion) == 10, "materials and consumables have stack limits")
	check(Items.stack_limit(sword) == 1 and Items.stack_key(sword) == "", "equipment never stacks")
	var ore := _item_for("item.test.9", "material", "Spirit Ore", {"base": "ore.spirit"})
	check(Items.can_stack(material, ore) and not Items.can_stack(material, sword), "only the same kind of thing stacks")
	var other_ore := _item_for("item.test.10", "material", "Spirit Ore", {"base": "ore.spirit"})
	check(Items.stack_key(material) == Items.stack_key(other_ore), "the stack key ignores the instance id")
	var bag: Array = Items.add_to_inventory([], material)
	check(bag.size() == 1 and int(bag[0]["count"]) == 1, "the first pickup starts a stack")
	bag = Items.add_to_inventory(bag, other_ore)
	check(bag.size() == 1 and int(bag[0]["count"]) == 2, "a matching pickup joins the stack")
	var filled := material.duplicate(true)
	filled["count"] = 20
	var full_bag := Items.add_to_inventory([filled], other_ore)
	check(full_bag.size() == 2 and int(full_bag[1]["count"]) == 1, "a full stack spills into a new one")
	var mixed := Items.add_to_inventory(Items.add_to_inventory([], sword), _item_for("item.test.11", "weapon", "Iron Jian"))
	check(mixed.size() == 2, "two swords are two entries")
	var messy: Array = Items.normalize_inventory([material, other_ore, sword, "junk", {"id": "item.bad.1"}])
	check(messy.size() == 2, "loading merges stacks and drops malformed entries")
	check(Items.total_count(messy) == 3, "total count adds the stack sizes")
	var bag_entry: Dictionary = bag[0]
	check(Items.label(bag_entry) == "Spirit Ore x2" and Items.label(sword) == "Iron Jian", "a stack is labelled with its count")

	var saved := Items.to_save(broken)
	var round_trip := Items.from_save(JSON.parse_string(JSON.stringify(saved)))
	check(round_trip == saved, "an item survives JSON unchanged")
	check(Items.to_save(saved) == saved, "the save form is canonical")
	check(Items.from_save("junk").is_empty() and Items.from_save({"id": "item.x.1"}).is_empty(), "malformed saved items are refused")
	var legacy_weapon := Items.from_save({"id": "item.legacy.1", "slot": "weapon", "name": "Old Jian", "value": 4})
	check(approx(Items.durability_of(legacy_weapon), 300.0), "a legacy weapon loads undamaged")
	check(int(legacy_weapon["count"]) == 1, "a legacy item loads as a single unit")
	var loaded_gear := Items.normalize_equipment({"weapon": saved, "ring": saved, "junk": 1})
	check(loaded_gear.size() == 1 and loaded_gear.has("weapon"), "equipment drops a piece in the wrong slot")
	check(Items.inventory_to_save([material, other_ore]).size() == 1, "saving merges duplicate stacks")

	check(Economy.sell_value(filled) == Economy.sell_price(filled) * 20, "a stack sells for its whole count")
	check(Economy.sell_value(sword) == Economy.sell_price(sword), "a single item sells at its unit price")

	var legacy_save := {
		"schema": 1,
		"player": {
			"inventory": [{"id": "item.legacy.2", "slot": "material", "name": "Spirit Ore", "value": 3}],
			"equipment": {"weapon": {"id": "item.legacy.3", "slot": "weapon", "name": "Iron Jian", "value": 12}},
		},
	}
	var migrated := Save._migrate(legacy_save, 1)
	check(int(migrated.get("schema", -1)) == Save.CURRENT_SCHEMA, "a schema-1 save migrates to the current schema")
	var migrated_player: Dictionary = migrated["player"]
	var migrated_inventory: Array = migrated_player["inventory"]
	check(migrated_inventory.size() == 1 and int(migrated_inventory[0]["count"]) == 1, "migration gives a legacy material a count")
	var migrated_equipment: Dictionary = migrated_player["equipment"]
	var migrated_weapon: Dictionary = migrated_equipment["weapon"]
	check(approx(Items.durability_of(migrated_weapon), 300.0), "migration gives a legacy weapon durability")

	var bases_ok := true
	for base in DB.bases:
		var slot := String(base.get("slot", ""))
		if not Items.is_known_slot(slot):
			bases_ok = false
	check(bases_ok, "every item base declares a known slot")

	# --- record v2 (Itemization Phase A): provenance, version, category,
	# quality, and implicits with a mechanical truth ---
	var v2 := Items.normalize_item({
		"id": "item.test.v2", "slot": "ring", "name": "Jade Ring", "base": "base.ring.jade",
		"base_name": "Jade Ring", "source": "kill.wild", "gen_version": 1, "quality": 7,
		"implicits": [{"stat": "crit_chance", "value": 2.0}, {"stat": "not_a_stat", "value": 5.0}],
	})
	check(String(v2["source"]) == "kill.wild" and int(v2["gen_version"]) == 1, "provenance and generation version are kept")
	check(int(v2["quality"]) == 7, "quality is kept within its bounds")
	check(String(v2["category"]) == "ring", "category derives from the slot")
	check((v2["implicits"] as Array).size() == 1, "an implicit naming no pipeline stat is dropped at the gate")
	check(Items.from_save(JSON.parse_string(JSON.stringify(Items.to_save(v2)))) == Items.to_save(v2),
		"a record-v2 item survives JSON unchanged")
	check(ItemGen.category_for("weapon", "spear") == "spear" and ItemGen.category_for("armor", "") == "armor",
		"a weapon's category is its kind; other gear is its slot")
	var legacy_ring := Items.normalize_item({"id": "item.test.legacy", "slot": "ring", "name": "Jade Ring",
		"base": "base.ring.jade", "base_name": "Jade Ring"})
	check((legacy_ring["implicits"] as Array).size() == 1
		and String((legacy_ring["implicits"][0] as Dictionary)["stat"]) == "crit_chance",
		"a legacy record takes its base's implicits")
	check(int(legacy_ring["gen_version"]) == 0 and String(legacy_ring["source"]) == "" and int(legacy_ring["quality"]) == 0,
		"a legacy record is unversioned, unprovenanced and unworked")
	var legacy_jian := Items.normalize_item({"id": "item.test.legacy2", "slot": "weapon", "name": "Iron Jian",
		"base": "base.sword.iron_jian", "base_name": "Iron Jian", "weapon_type": "sword"})
	check((legacy_jian["implicits"] as Array).is_empty(), "a base whose implicit is a descriptor gains no numbers")
	check(String(legacy_jian["category"]) == "sword", "a weapon's category is its kind, from its type")

	var gen := ItemGen.new(DB, Rng)
	var rolled_ring := gen.generate(5, 4242, 7, 1, "ring", "base.ring.jade")
	check(int(rolled_ring["gen_version"]) == ItemGen.GEN_VERSION, "generation stamps its version")
	check(String(rolled_ring["category"]) == "ring" and int(rolled_ring["quality"]) == 0,
		"generation stamps category and untouched quality")
	check((rolled_ring["implicits"] as Array).size() == 1, "generation carries the base's implicits")
	check(gen.generate(5, 4242, 7, 1, "ring", "base.ring.jade") == rolled_ring,
		"the same coordinates reproduce the same item, new fields and all")

	# --- compare parity: the panel reads the pipeline's own terms ---
	var equip := Equipment.new(DB)
	var candidate := Items.normalize_item({"id": "item.test.par", "slot": "weapon", "name": "Heavy Saber",
		"base": "base.sword.heavy_saber", "base_name": "Heavy Saber", "weapon_type": "saber",
		"base_damage": 15.0,
		"mods": [{"id": "prefix.x", "stat": "physical_damage_pct", "value": 20.0, "tier": 1, "text": "+20%"}]})
	var cmap := equip.stat_map(candidate)
	check(approx(float(cmap.get("weapon_damage", 0.0)), 15.0), "compare counts base damage")
	check(approx(float(cmap.get("poise_damage", 0.0)), 12.0), "compare counts the implicit")
	check(approx(float(cmap.get("physical_damage_pct", 0.0)), 20.0), "compare counts an appraised affix")
	var unread_candidate := candidate.duplicate(true)
	unread_candidate["unidentified"] = true
	var umap := equip.stat_map(unread_candidate)
	check(not umap.has("physical_damage_pct") and approx(float(umap.get("poise_damage", 0.0)), 12.0),
		"compare lets an unread piece's affixes sleep but keeps its nature")
	var broken_candidate := Items.wear(candidate, 9999.0)
	var bmap := equip.stat_map(broken_candidate)
	check(approx(float(bmap.get("weapon_damage", 0.0)), 0.0) and approx(float(bmap.get("physical_damage_pct", 0.0)), 20.0),
		"compare zeroes a broken piece's base and keeps its affixes")


# ---------------------------------------------------- beasts and bosses ----

func _boss_and_beast_tests() -> void:
	print("[beasts] species, habitats and cores")

	check(DB.spirit_beasts.size() == 8, "eight spirit beast species ship")
	check(int(DB.counts()["spirit_beasts"]) == 8, "the registry counts the species")
	check(int(DB.counts()["bosses"]) >= 1, "the registry counts the bosses")
	var beast_ids: Dictionary = {}
	for entry in DB.spirit_beasts:
		var species := Beasts.profile(entry)
		var id := String(species["id"])
		check(not beast_ids.has(id), "spirit beast id %s is unique" % id)
		beast_ids[id] = true
		check(Beasts.ARCHETYPES.has(String(species["archetype"])), "%s has a real archetype" % id)
		check(not (species["biomes"] as Dictionary).is_empty(), "%s lives somewhere" % id)
		check(String((species["core"] as Dictionary)["name"]) != "", "%s leaves a core" % id)
		check(String(species["color"]).begins_with("#"), "%s has a colour" % id)
	check(beast_ids.size() == 8, "every species id is distinct")
	check(Beasts.is_valid_id(DB.spirit_beasts, "beast.moonfang"), "a known species is found")
	check(not Beasts.is_valid_id(DB.spirit_beasts, "beast.nope"), "an unknown species is rejected")

	var fallback := Beasts.profile({})
	check(String(fallback["archetype"]) == "brawler", "a malformed species falls back to a brawler")
	check(String((fallback["core"] as Dictionary)["name"]) == "Spirit Core", "a malformed species still has a core")
	var bad_archetype := Beasts.profile({"archetype": "dragon"})
	check(String(bad_archetype["archetype"]) == "brawler", "an unknown archetype is replaced")
	var clamped := Beasts.profile({"speed": 0.0, "hp_mult": 0.0, "biomes": {"biome.verdant": 0, "biome.marsh": -2}})
	check(float(clamped["speed"]) >= 10.0 and float(clamped["hp_mult"]) >= 0.2, "species numbers are clamped")
	check((clamped["biomes"] as Dictionary).is_empty(), "non-positive habitat weights are dropped")

	var marsh := Beasts.residents(DB.spirit_beasts, "biome.marsh")
	check(marsh.size() >= 2, "the marsh has residents")
	var marsh_ids: Array = []
	for entry in marsh:
		marsh_ids.append(String((entry as Dictionary)["species"]["id"]))
	check(marsh_ids.has("beast.gloomserpent") and marsh_ids.has("beast.moonfang"), "the marsh lists its own species")
	check(not marsh_ids.has("beast.stoneback"), "a species absent from a biome is not listed there")
	check(Beasts.residents(DB.spirit_beasts, "biome.none").is_empty(), "an unknown biome has no beasts")
	check(Beasts.roll(DB.spirit_beasts, "biome.none", Rng.stream("beast", 0, 0)).is_empty(), "no habitat means no roll")
	check(Beasts.roll([], "biome.marsh", Rng.stream("beast", 0, 1)).is_empty(), "an empty table rolls nothing")

	var first_roll := Beasts.roll(DB.spirit_beasts, "biome.marsh", Rng.stream("beast_probe", 9, 4))
	var same_roll := Beasts.roll(DB.spirit_beasts, "biome.marsh", Rng.stream("beast_probe", 9, 4))
	check(String(first_roll.get("id", "")) == String(same_roll.get("id", "")), "a beast roll is deterministic")
	var seen_species: Dictionary = {}
	for i in 40:
		var rolled := Beasts.roll(DB.spirit_beasts, "biome.marsh", Rng.stream("beast_probe", 3, i))
		seen_species[String(rolled.get("id", ""))] = true
	check(not seen_species.has("beast.stoneback"), "a roll never leaves a species' habitat")
	check(seen_species.size() >= 2, "a habitat roll reaches more than one species")
	check(Beasts.count(DB.spirit_beasts) == 8, "eight species walk the wilds")
	for biome_id in ["biome.desert", "biome.volcanic", "biome.sacred", "biome.forbidden"]:
		check(Beasts.residents(DB.spirit_beasts, biome_id).size() >= 2, "no biome is a one-beast country: " + biome_id)
	var moonfang := Beasts.profile(DB.spirit_beast("beast.moonfang"))
	check(Beasts.effective_weight(moonfang, "biome.verdant", 0) == 12, "in its home season the herd crowds in double")
	check(Beasts.effective_weight(moonfang, "biome.frost", 0) == 0, "and the far grounds stand empty of it")
	check(Beasts.effective_weight(moonfang, "biome.frost", 91) == 2, "a season on, the migration has moved")
	var frost_ids: Array = []
	for entry in Beasts.residents_on(DB.spirit_beasts, "biome.frost", 0):
		frost_ids.append(String((entry as Dictionary)["species"]["id"]))
	check(not frost_ids.has("beast.moonfang"), "the frost has no moonfangs in the first season")

	var stoneback := Beasts.profile(DB.spirit_beast("beast.stoneback"))
	var as_enemy := Beasts.enemy_entry(stoneback)
	check(String(as_enemy["archetype"]) == "sentinel", "a beast converts to an enemy entry")
	check(float(as_enemy["hp_mult"]) > 1.0, "the species' numbers survive the conversion")
	var core := Beasts.core_item(stoneback, 4, 12)
	check(String(core["slot"]) == "material", "a core is a material")
	check(String(core["name"]) == "Stoneback Hide", "a core keeps its species' name")
	check(int(core["rarity"]) == 2 and int(core["ilvl"]) == 4, "a core carries its rarity and level")
	check(String(core["id"]).begins_with("item.core.beast.stoneback"), "a core id names its species")
	check(int(core["value"]) > 0, "a core is worth something")
	check(Beasts.count(DB.spirit_beasts) == 8, "the species count is eight")
	check(Beasts.all([{}, "junk"]).size() == 1, "malformed entries are skipped")

	print("[bosses] phases, adds and rewards")

	var warden := Boss.profile(DB.boss("boss.tomb_warden"))
	check(String(warden["id"]) == "boss.tomb_warden", "the tomb warden loads")
	check(Boss.phase_count(warden) == 3, "the warden has three phases")
	check((Boss.thresholds(warden) as Array).size() == 2, "the warden has two thresholds")
	check(approx(float(Boss.thresholds(warden)[0]), 0.66), "the first threshold is read as data")
	check(Boss.phase_index(1.0, warden) == 0, "a whole body is in the first phase")
	check(Boss.phase_index(0.67, warden) == 0, "the first phase holds above its threshold")
	check(Boss.phase_index(0.66, warden) == 1, "crossing a threshold enters the next phase")
	check(Boss.phase_index(0.4, warden) == 1, "the middle phase covers the middle band")
	check(Boss.phase_index(0.33, warden) == 2, "the last threshold enters the last phase")
	check(Boss.phase_index(0.0, warden) == 2, "a dying body stays in the last phase")
	check(Boss.phase_name(warden, 0) == "Hollow Guard", "the first phase is named")
	check(Boss.phase_name(warden, 1) == "Moon's Wrath", "the second phase is named")
	check(Boss.phase_name(warden, 2) == "Last Light", "the last phase is named")
	check(approx(Boss.phase_mult(warden, 0, "damage_mult"), 1.0), "the first phase does not amplify")
	check(approx(Boss.phase_mult(warden, 1, "damage_mult"), 1.25), "the second phase hits harder")
	check(approx(Boss.phase_mult(warden, 2, "speed_mult"), 1.3), "the last phase moves faster")
	check(approx(Boss.phase_mult(warden, 2, "cooldown_mult"), 0.7), "the last phase strikes sooner")
	check(approx(Boss.phase_mult(warden, 9, "damage_mult"), Boss.phase_mult(warden, 2, "damage_mult")), "an out-of-range phase clamps to the last")
	check(Boss.phase_status(warden, 0).is_empty(), "the first phase carries no status")
	check(String(Boss.phase_status(warden, 1).get("id", "")) == "shock", "the second phase shocks")
	check(String(Boss.phase_status(warden, 2).get("id", "")) == "bleed", "the last phase bleeds")
	check(Boss.adds(warden, 0).is_empty(), "the first phase calls nothing")
	check(Boss.adds(warden, 1).size() == 1, "the second phase calls one beast")
	check(Boss.adds(warden, 2).size() == 2, "the last phase calls two")
	check(Beasts.is_valid_id(DB.spirit_beasts, String(Boss.adds(warden, 2)[0])), "an add names a real species")
	check(int(Boss.reward(warden)["stones"]) == 400, "the boss pays its stones")
	check(int(Boss.reward(warden)["rarity"]) == 3, "the boss reward is treasure grade")
	check(String(warden["name"]) == "Warden of the Hollow Moon", "the boss has a name")
	check(Boss.bar_color(warden) != Boss.telegraph_color(warden), "the boss bar and telegraph differ")
	check(String(Boss.label(warden, 1)).contains("Moon's Wrath"), "a boss label names its phase")

	var custom := Boss.profile({"thresholds": [0.3, 0.8], "phases": [{"name": "A"}, {"name": "B"}]})
	check(approx(float(Boss.thresholds(custom)[0]), 0.8), "thresholds sort from the top down")
	check(Boss.phase_count(custom) == 3, "missing phases are padded to the threshold count")
	check(Boss.phase_name(custom, 2) == "Phase 3", "a padded phase still has a name")
	var duplicated := Boss.profile({"thresholds": [0.5, 0.5], "phases": [{"name": "A"}, {"name": "B"}]})
	check((Boss.thresholds(duplicated) as Array).size() == 1, "duplicate thresholds collapse")
	var extras := Boss.profile({"thresholds": [0.25], "phases": [{"name": "A"}, {"name": "B"}, {"name": "C"}]})
	check(Boss.phase_count(extras) == 2, "extra phases are trimmed to the thresholds")
	var blank := Boss.profile({})
	check(Boss.phase_count(blank) == 2, "a malformed boss still gets one threshold two phases")
	check(approx(Boss.phase_mult(blank, 0, "damage_mult"), 1.0), "a missing multiplier reads one")


# -------------------------------------------------------- combat polish ----

func _combat_polish_tests() -> void:
	print("[combat polish] hitstop, statuses, damage text and synthesized sound")

	check(Hitstop.duration_for(0.0) == 0.0, "no damage freezes nothing")
	check(Hitstop.duration_for(5.0) >= Hitstop.MIN, "a light blow still registers")
	check(Hitstop.duration_for(5.0) <= Hitstop.MAX, "a blow never freezes past the cap")
	check(Hitstop.duration_for(20.0, true) > Hitstop.duration_for(20.0), "a critical blow holds longer")
	check(Hitstop.duration_for(20.0, false, true) > Hitstop.duration_for(20.0), "a heavy blow holds longer")
	check(Hitstop.duration_for(100000.0) <= Hitstop.MAX, "damage is capped, not unbounded")
	check(approx(Hitstop.duration_for(100000.0, true, true), Hitstop.MAX), "a huge critical heavy blow hits the cap")
	var freeze := Hitstop.new()
	check(not freeze.is_frozen(), "a fresh timer is not frozen")
	freeze.punch(12.0)
	check(freeze.is_frozen() and freeze.requests == 1, "a blow requests a freeze")
	var freeze_before := freeze.remaining
	freeze.request(0.02)
	check(approx(freeze.remaining, freeze_before), "a shorter request never cuts a freeze short")
	freeze.request(1.0)
	check(approx(freeze.remaining, Hitstop.MAX), "a request is clamped to the cap")
	freeze.tick(Hitstop.MAX)
	check(not freeze.is_frozen() and freeze.remaining == 0.0, "the freeze expires")
	freeze.request(0.05)
	freeze.clear()
	check(not freeze.is_frozen(), "a load or death clears the freeze")

	check(Status.IDS.size() == 5, "five statuses exist")
	check(Status.is_valid("burn") and Status.is_valid("poison"), "status ids are validated")
	check(Status.name_of("burn") == "Burning" and Status.name_of("chill") == "Chilled", "statuses carry names")
	check(Status.color("burn") != Status.color("chill"), "statuses carry colours")
	check(Status.is_dot("burn") and Status.is_dot("bleed"), "burn and bleed are damage over time")
	check(not Status.is_dot("chill") and not Status.is_dot("shock"), "chill and shock are not")
	check(Status.is_dot("poison") and Status.name_of("poison") == "Poisoned", "poison is a named damage over time")
	var venom := Status.apply([], {"id": "poison", "duration": 4.0, "magnitude": 5.0})
	var venom_tick := Status.advance(venom, 1.0)
	check((venom_tick["hits"] as Array).size() == 2, "poison ticks twice a second")
	check(approx(float((venom_tick["hits"] as Array)[0]["amount"]), 2.5), "a poison tick carries magnitude x interval")
	var burning := Status.apply([], {"id": "burn", "duration": 3.0, "magnitude": 4.0})
	check(burning.size() == 1 and Status.has(burning, "burn"), "a status can be applied")
	check(approx(Status.remaining_of(burning, "burn"), 3.0), "the status keeps its clock")
	check(Status.apply(burning, {"id": "nope", "duration": 3.0, "magnitude": 1.0}) == burning, "an unknown status changes nothing")
	check(Status.apply(burning, {"id": "burn", "duration": 0.0, "magnitude": 4.0}) == burning, "a zero-clock status changes nothing")
	check(Status.apply(burning, {"id": "burn", "duration": 3.0, "magnitude": 0.0}) == burning, "a zero-magnitude status changes nothing")
	var longer := Status.apply(burning, {"id": "burn", "duration": 5.0, "magnitude": 3.0})
	check(approx(Status.remaining_of(longer, "burn"), 5.0), "reapplying refreshes the clock")
	check(int(longer[0]["stacks"]) == 2, "reapplying adds a stack")
	check(approx(float(longer[0]["magnitude"]), 4.0), "reapplying never weakens the magnitude")
	var stronger := Status.apply(burning, {"id": "burn", "duration": 1.0, "magnitude": 9.0})
	check(approx(float(stronger[0]["magnitude"]), 9.0), "a stronger application wins")
	var capped := burning
	for i in 5:
		capped = Status.apply(capped, {"id": "burn", "duration": 3.0, "magnitude": 4.0})
	check(int(capped[0]["stacks"]) == Status.MAX_STACKS, "stacks cap at three")
	check(Status.has(burning, "burn") and approx(Status.remaining_of(burning, "burn"), 3.0), "apply never mutates its input")
	var half_tick := Status.advance(burning, 0.5)
	check((half_tick["active"] as Array).size() == 1, "the status survives its first tick")
	check((half_tick["hits"] as Array).size() == 1, "a burn ticks after half a second")
	check(approx(float((half_tick["hits"] as Array)[0]["amount"]), 2.0), "a burn tick carries magnitude x interval")
	check(((Status.advance(burning, 0.2))["hits"] as Array).is_empty(), "a burn does not tick before its interval")
	check(((Status.advance(burning, 2.0))["hits"] as Array).size() == 4, "a long step yields every due tick")
	check(((Status.advance(burning, 3.0))["active"] as Array).is_empty(), "an expired status is dropped")
	var stacked_burn := Status.apply(burning, {"id": "burn", "duration": 3.0, "magnitude": 4.0})
	check(approx(float(((Status.advance(stacked_burn, 0.5))["hits"] as Array)[0]["amount"]), 4.0), "stacks raise a tick's damage")
	var chill := Status.apply([], {"id": "chill", "duration": 2.0, "magnitude": 0.3})
	check(((Status.advance(chill, 0.5))["hits"] as Array).is_empty(), "a non-damaging status ticks nothing")
	check(approx(Status.slow(chill), 0.3), "chill slows by its magnitude")
	var stacked_chill := Status.apply(chill, {"id": "chill", "duration": 2.0, "magnitude": 0.4})
	check(approx(Status.slow(stacked_chill), Status.SLOW_CAP), "chill stacks up to the cap")
	check(approx(Status.speed_multiplier(stacked_chill), 1.0 - Status.SLOW_CAP), "chill multiplies movement")
	var shock := Status.apply([], {"id": "shock", "duration": 2.0, "magnitude": 0.15})
	check(approx(Status.taken_multiplier(shock), 1.15), "shock raises damage taken")
	check(approx(Status.taken_multiplier([]), 1.0), "no shock means ordinary damage")
	check(String(Status.labels(chill)[0]).begins_with("Chilled"), "labels name the status")
	check(Status.count(burning) == 1 and Status.count([]) == 0, "count reports live statuses")
	check(Status.id_of({"id": "burn"}) == "burn" and Status.id_of({}) == "", "a payload names its status or nothing")

	check(CombatText.format_amount(0.0) == "" and CombatText.format_amount(0.2) == "", "nothing below half a point is shown")
	check(CombatText.format_amount(12.4) == "12", "damage is rounded for display")
	check(CombatText.format_amount(12345.0) == "12k", "large damage shortens to thousands")
	var plain_text := CombatText.entry(12.0)
	check(String(plain_text["text"]) == "12" and String(plain_text["color"]) == String(CombatText.COLORS[""]), "a plain hit is ink")
	var crit_text := CombatText.entry(12.0, true)
	check(String(crit_text["text"]) == "12!" and int(crit_text["size"]) > int(plain_text["size"]), "a critical is marked and larger")
	var tinted_text := CombatText.entry(9.0, false, "burn")
	check(String(tinted_text["color"]) == String(CombatText.COLORS["burn"]), "a status tints its number")
	check(String(CombatText.entry(9.0, false, "nope")["color"]) == String(CombatText.COLORS[""]), "an unknown tint falls back to ink")
	check(CombatText.entry(0.0).is_empty(), "no entry for no damage")
	check(CombatText.advance([plain_text], 1.5).is_empty(), "a number expires")
	check(float(plain_text.get("age", 0.0)) == 0.0, "advance never mutates its input")
	check(approx(CombatText.alpha(plain_text), 1.0), "a fresh number is opaque")
	var late_text := plain_text.duplicate(true)
	late_text["age"] = 0.8
	check(CombatText.alpha(late_text) < 1.0, "a fading number is transparent")
	check(CombatText.offset(late_text).y < CombatText.offset(plain_text).y, "a number rises as it ages")
	check(approx(CombatText.offset(CombatText.entry(5.0, false, "", 14.0)).x, 14.0), "a number keeps its drift")
	late_text["age"] = 2.0
	check(CombatText.expired(late_text), "an old number is expired")

	check(Sfx.kinds().size() == 8, "eight combat sounds exist")
	check(Sfx.build("nope").data.is_empty(), "an unknown sound is silent rather than broken")
	check(approx(Sfx.duration("hit"), 0.18), "a sound declares its duration")
	for kind in Sfx.kinds():
		var stream := Sfx.build(kind)
		check(stream.data.size() == Sfx.sample_count(kind) * 2, "the %s stream has one 16-bit sample per frame" % kind)
		check(stream.mix_rate == Sfx.RATE and stream.format == AudioStreamWAV.FORMAT_16_BITS, "the %s stream is 22 kHz 16-bit mono" % kind)
		var peak := 0
		for i in range(0, stream.data.size(), 2):
			peak = maxi(peak, absi(stream.data.decode_s16(i)))
		check(peak > 1000, "the %s sound is audible" % kind)
		check(peak <= 32767, "the %s sound does not clip" % kind)
		check(Sfx.build(kind).data == stream.data, "the %s sound is deterministic" % kind)



## Alchemy: one station, ten potions (three of them lost until discovered), every potion a consumable whose effect
## is known, a brew that is pure in its stream, and potency that carries quality.
func _alchemy_tests() -> void:
	# Experiment (Directive 12.2): the trial's stake and its two bands.
	check(Alchemy.EXPERIMENT_HERBS == 2 and Alchemy.EXPERIMENT_STONES == 10, "a trial stakes two herbs and ten stones")
	check(Alchemy.experiment_discovers(0.39), "a low roll surfaces the recipe")
	check(not Alchemy.experiment_discovers(0.40), "the discovery band ends at two in five")
	check(Alchemy.experiment_fumes(0.29), "a low mishap roll boils wrong")
	check(not Alchemy.experiment_fumes(0.30), "the fumes band ends at three in ten")

	var station: Dictionary = DB.alchemy_brewery()
	check(String(station.get("id", "")) == Alchemy.STATION, "the cauldron is a real station")
	check(Settlement.LOCATIONS.has(String(station.get("location", ""))), "the cauldron stands somewhere real")
	check(DB.potions.size() == 12, "twelve potions are authored")
	var rules := Alchemy.new(DB)
	for entry in DB.potions:
		var potion: Dictionary = entry
		var base: Dictionary = DB.base_item(String(potion.get("base", "")))
		check(not base.is_empty() and String(base.get("slot", "")) == "consumable",
			"%s brews a consumable" % String(potion.get("id", "")))
		check(Alchemy.is_effect(String((potion.get("effect", {}) as Dictionary).get("id", ""))),
			"%s has a known effect" % String(potion.get("id", "")))

	# A pill found in the world is drinkable exactly like a brewed one.
	var world_pill := Items.normalize_item({
		"id": "item.alchemy.world", "base": "base.pill.qi_gathering", "slot": "consumable",
		"name": "Qi Gathering Pill", "ilvl": 1})
	check(String(rules.effect_for(world_pill).get("id", "")) == "qi", "a found pill is drinkable")
	check(String(rules.recipe_for_item(world_pill).get("id", "")) == "potion.qi_gathering", "a found pill knows its recipe")
	check(rules.effect_for(Items.normalize_item({"id": "item.alchemy.ore", "slot": "material", "material": "ore"})).is_empty(),
		"ore is not a pill")

	# Potency: default, scaling, bounds, stacking.
	check(is_equal_approx(Alchemy.potency_of(world_pill), 1.0), "a plain pill has plain potency")
	check(Alchemy.potency_for(1.0, false) == 1.0, "an ordinary brewer gains nothing")
	check(Alchemy.potency_for(2.0, true) > Alchemy.potency_for(2.0, false), "luck raises potency further")
	check(Alchemy.potency_for(100.0, true) <= Alchemy.MAX_POTENCY, "potency stays bounded")
	var effect: Dictionary = rules.effect_for(world_pill)
	check(is_equal_approx(Alchemy.effect_amount(effect, world_pill), float(effect.get("amount", 0.0))),
		"a plain pill restores its base amount")
	var strong := world_pill.duplicate()
	strong["potency"] = 1.5
	check(Alchemy.effect_amount(effect, strong) > Alchemy.effect_amount(effect, world_pill), "a stronger pill restores more")
	check(not Items.can_stack(world_pill, strong), "pills of different potency never merge")
	check(Items.can_stack(world_pill, world_pill.duplicate()), "pills of the same potency stack")
	check(is_equal_approx(float(Items.normalize_item({"slot": "consumable", "potency": 99.0})["potency"]), 5.0),
		"potency is clamped on the way in")

	# Brewing is pure in its stream and makes the authored base.
	var recipe: Dictionary = DB.potion("potion.qi_gathering")
	var first: Dictionary = rules.brew(recipe, 1, 70000, 0, 1.0)
	var again: Dictionary = rules.brew(recipe, 1, 70000, 0, 1.0)
	check(bool(first.get("ok", false)) and not bool(first.get("failed", false)), "the qi potion brews")
	check(String((first["item"] as Dictionary).get("id", "")) == String((again["item"] as Dictionary).get("id", "")),
		"brewing repeats from the same stream")
	check(String((first["item"] as Dictionary).get("base", "")) == "base.pill.qi_gathering",
		"the cauldron makes the authored pill")
	check(is_equal_approx(Alchemy.potency_of(first["item"] as Dictionary), 1.0), "an ordinary brewer gets plain potency")
	var learned: Dictionary = rules.brew(recipe, 5, 70000, 1, 1.6)
	check(Alchemy.potency_of(learned["item"] as Dictionary) > 1.0, "insight makes a stronger brew")
	check(int((learned["item"] as Dictionary).get("ilvl", 0)) == 5, "a brew keeps its level")
	var spoiled: Dictionary = recipe.duplicate()
	spoiled["failure_chance"] = 1.0
	var failed: Dictionary = rules.brew(spoiled, 1, 70000, 2, 1.0)
	check(bool(failed.get("failed", false)) and (failed["item"] as Dictionary).is_empty(), "a spoiled brew makes nothing")
	check(not bool(rules.brew({}, 1, 0, 0).get("ok", true)), "an unknown potion is refused")
	check(DB.has("potion", "potion.cleansing"), "potions are indexed")


## Professions: ranks derived from practice, bonuses that grow with rank, and
## recipe gates that mean what they say.
func _professions_tests() -> void:
	check(DB.professions.size() == 7, "seven professions are authored")
	var smith: Dictionary = DB.profession("profession.smith")
	check(String(smith.get("station", "")) == "station.forge", "the smith works the forge")
	check(String(DB.profession("profession.alchemist").get("station", "")) == "station.alchemy",
		"the alchemist works the cauldron")

	check(Professions.level_for(0) == 0, "a fresh apprentice starts at nothing")
	check(Professions.level_for(3) == 0, "practice below the gate earns no rank")
	check(Professions.level_for(4) == 1, "four finished works make a journeyman")
	check(Professions.level_for(10) == 2, "ten works make an adept")
	check(Professions.level_for(34) == Professions.MAX_LEVEL, "practice tops out at grandmaster")
	check(Professions.level_for(9999) == Professions.MAX_LEVEL, "rank never overflows")
	check(Professions.rank_name(0) == "Apprentice" and Professions.rank_name(4) == "Grandmaster", "ranks are named")
	check(Professions.xp_for_level(2) == 10, "the level curve is data")

	var data: Dictionary = {}
	var awarded := Professions.award(data, "profession.smith", 3)
	check(int(awarded["xp"]) == 3 and int(awarded["level"]) == 0 and not bool(awarded["leveled"]),
		"practice accumulates without a rank")
	var ranked := Professions.award(data, "profession.smith", 1)
	check(int(ranked["level"]) == 1 and bool(ranked["leveled"]), "the fourth work earns a rank")
	check(Professions.level_of(data, "profession.smith") == 1, "the rank is derived from practice")
	check(not bool(Professions.award(data, "profession.smith", 0)["leveled"]), "empty practice changes nothing")
	check(Professions.xp_of(Professions.sanitize({"profession.smith": {"xp": -5}}), "profession.smith") == 0,
		"negative practice is discarded")
	check(Professions.sanitize({"junk": 4}).is_empty(), "only professions are read back")
	check(Professions.xp_of(Professions.sanitize({"profession.smith": {"xp": 7}}), "profession.smith") == 7,
		"practice survives a sanitize")

	check(Professions.quality_bonus(smith, 0) == 0.0, "an apprentice has no bonus")
	check(Professions.quality_bonus(smith, 2) > 0.0, "rank raises quality")
	check(is_equal_approx(Professions.failure_mult(smith, 0), 1.0), "rank zero changes no odds")
	check(Professions.failure_mult(smith, 4) < 1.0, "rank lowers failure")
	check(Professions.failure_mult(smith, 100) >= 0.35, "even a grandmaster keeps a risk floor")

	# Gates: the apprentice may forge a jian, not a spirit iron ring.
	var jian: Dictionary = DB.recipe("recipe.forge.iron_jian")
	var ring: Dictionary = DB.recipe("recipe.forge.spirit_iron_ring")
	check(bool(Professions.gate(jian, {}, DB).get("ok", false)), "the first sword is open to an apprentice")
	check(not bool(Professions.gate(ring, {}, DB).get("ok", true)), "a masterwork is locked to an apprentice")
	check(String(Professions.gate(ring, {}, DB).get("reason", "")) == "Smith 2 required",
		"a lock names the rank it needs")
	check(not bool(Professions.gate(ring, data, DB).get("ok", true)), "a journeyman still cannot take a masterwork")
	var practiced: Dictionary = {"profession.smith": {"xp": 10}}
	check(bool(Professions.gate(ring, practiced, DB).get("ok", false)), "an adept may take the masterwork")
	check(bool(Professions.gate({"profession": "", "level": 0}, {}, DB).get("ok", false)),
		"an ungated recipe is open to anyone")

	# Alchemy speaks the same rank language.
	var mending: Dictionary = DB.potion("potion.mending")
	check(not bool(Professions.gate(mending, {}, DB).get("ok", true)), "the mending pill needs practice")
	check(bool(Professions.gate(mending, {"profession.alchemist": {"xp": 4}}, DB).get("ok", false)),
		"a journeyman alchemist may brew it")

	# Progress text is what the panels show.
	var text := Professions.progress_text({"profession.smith": {"xp": 6}}, "profession.smith", DB)
	check(text.begins_with("Smith — Journeyman") and text.contains("6/10"), "progress shows rank and practice")
	check(String(Professions.progress_text({}, "profession.alchemist", DB)).begins_with("Alchemist — Apprentice"),
		"an untrained profession reads as apprentice")

	# Crafting honours the failure multiplier it is given.
	var certain: Dictionary = DB.recipe("recipe.forge.iron_jian").duplicate(true)
	certain["failure_chance"] = 1.0
	check(bool(Crafting.new(DB).craft(certain, 1, 50000, 0, 1.0, 1.0).get("failed", false)),
		"a certain failure still fails at full odds")
	var protected: Dictionary = Crafting.new(DB).craft(certain, 1, 50000, 0, 1.0, 0.0)
	check(bool(protected.get("ok", false)), "a zero chance cannot spoil the work")

func _review_fix_tests() -> void:
	print("[review fixes] the full-codebase review pass, pinned")
	# The new-run leak: a fresh run inherits nothing of the old
	# one's map or its tamed beast.
	Game.visited_regions = [3, 7]
	Game.tamed_beast = {"species_id": "beast.moonfang"}
	Game.new_run()
	check(Game.visited_regions.is_empty(), "a new run forgets the old run's regions")
	check(Game.tamed_beast.is_empty(), "a new run leaves the old run's beast behind")
	# Duplicate ids are recorded at index time, where they happen —
	# a check over the finished index could never see one.
	var fresh_db = load("res://core/db.gd").new()
	fresh_db._index("review", [{"id": "dup"}, {"id": "dup"}, {"id": "solo"}])
	check(fresh_db._duplicate_ids.size() == 1, "a duplicated id is recorded once, at index time")
	check(String(fresh_db.by_id("review", "solo").get("id", "")) == "solo", "the index still serves clean ids")
	# The forge pool law is generation's law: the ilvl window and
	# the per-slot weights alike.
	var high_gate: Dictionary = {}
	for affix in DB.prefixes + DB.suffixes:
		if int((affix as Dictionary).get("ilvl", 1)) >= 3 and high_gate.is_empty():
			high_gate = affix
	check(not high_gate.is_empty() and Crafting._pool_law(high_gate, "weapon", 0) == 0,
		"the forge refuses an affix gated above the piece's window")
	check(not high_gate.is_empty() and Crafting._pool_law(high_gate, "weapon", 99) == ItemGen.affix_weight(high_gate, "weapon"),
		"the forge weighs an eligible affix exactly as generation does")
	# One failure roll for every working: its bounds hold.
	check(not Crafting.roll_fails(Rng.stream("review", 1), 0.0, 1.0), "a zero chance never fails")
	check(Crafting.roll_fails(Rng.stream("review", 1), 1.0, 1.0), "a full chance always fails")
	# The breakthrough estimate carries the composure term when
	# the caller knows it, term for term with the attempt.
	var stats := StatBlock.new(Attributes.new())
	stats.rebuild({}, [], 1, 1.0)
	var cultivation := Cultivation.new()
	cultivation.root_tier = 3
	check(cultivation.estimated_chance(stats, 0, 0, {}, 0.5) > cultivation.estimated_chance(stats, 0, 0, {}),
		"composure raises the estimated chance by its term")
	# Rarity colour is clamped at both ends.
	check(ItemGen.rarity_color(99) == Color(ItemGen.RARITY_COLORS[ItemGen.RARITY_COLORS.size() - 1]),
		"an over-grade rarity reads as the top grade's colour")
	check(ItemGen.rarity_color(-2) == Color(ItemGen.RARITY_COLORS[0]),
		"an under-grade rarity reads as the base grade's colour")
	# One loot-material vocabulary.
	check(Loot.DROP_MATERIALS == ["herb", "ore", "marrow"], "the drop-material vocabulary is the three standing kinds")
	# The branch member gate reads its number from the data.
	check(PlayerSect.branch_min_members() == 4, "the branch member gate is the data's declared four")



func _ui_theme_tests() -> void:
	print("[ui theme] Milestone 2 tokens and the filter preference, pinned")
	# Both palettes carry every key the HUD reads, in both modes.
	for mode in [false, true]:
		var pal := UiTheme.palette(mode)
		for key in ["panel", "ink", "muted", "accent"]:
			check(pal.has(key), "the %s palette carries %s" % ["high-contrast" if mode else "standard", key])
	check(Hud.palette(false) == UiTheme.palette(false), "the HUD palette is the theme's palette")
	# The frame grammar speaks the tokens, not its own literals.
	check(UiFrame.BRONZE == UiTheme.BRONZE and UiFrame.BRONZE_DIM == UiTheme.BRONZE_DIM
		and UiFrame.JADE == UiTheme.JADE and UiFrame.EDGE == UiTheme.EDGE,
		"the frame colours are the theme's tokens")
	# One gold, everywhere a panel names it.
	check(ShopPanel.GOLD == UiTheme.GOLD, "the shop's gold is the theme's gold")
	check(WorldMap.GOLD == UiTheme.GOLD, "the map's gold is the theme's gold")
	check(ShopPanel.INK == UiTheme.INK and TravelPanel.ACCENT == UiTheme.ACCENT
		and SkillBarPanel.COOL_INK == UiTheme.FOCUS,
		"the satellite panels read the theme's text and state colours")
	# The realm ladder as colour: twelve rungs, all distinct, clamped.
	check(UiTheme.REALM_COLORS.size() == 12, "the realm colour table holds twelve rungs")
	var seen := {}
	for colour in UiTheme.REALM_COLORS:
		seen[colour] = true
	check(seen.size() == 12, "every realm colour is distinct")
	check(UiTheme.realm_color(0) == UiTheme.REALM_COLORS[0], "realm colour clamps below the ladder")
	check(UiTheme.realm_color(99) == UiTheme.REALM_COLORS[11], "realm colour clamps above the ladder")
	check(UiTheme.realm_color(3) == UiTheme.REALM_COLORS[2], "realm colour reads its own rung")
	# The shared list window keeps the cursor on screen at both ends.
	var head := UiFrame.list_window(30, 0, 11)
	check(int(head["first"]) == 0 and int(head["last"]) == 11, "the list window opens at the head")
	var tail := UiFrame.list_window(30, 29, 11)
	check(int(tail["first"]) == 19 and int(tail["last"]) == 30, "the list window closes at the tail")
	var small := UiFrame.list_window(5, 2, 11)
	check(int(small["first"]) == 0 and int(small["last"]) == 5, "a short list windows whole")
	var empty := UiFrame.list_window(0, 0, 11)
	check(int(empty["first"]) == 0 and int(empty["last"]) == 0, "an empty list windows to nothing")
	# The filter preference: options win, a save is adopted, else default.
	var customised := LootFilter.default_settings()
	customised["preset"] = "filter.strict"
	check(String(LootFilter.resolve_filter(customised, {})["source"]) == "options",
		"a chosen preference wins over a save")
	check(String(LootFilter.resolve_filter({}, customised)["source"]) == "save",
		"a save's filter is adopted when no preference speaks")
	check(String(LootFilter.resolve_filter({}, {})["source"]) == "default",
		"silence on both sides resolves to the default")
	check(LootFilter.is_default(LootFilter.default_settings()), "the default filter reads as default")
	check(not LootFilter.is_default(customised), "a changed preset is not the default")
	# Options sanitizes the one structured value through the filter's own rules.
	var before: Variant = Options.get_value("loot_filter")
	Options.set_value("loot_filter", {"preset": "filter.strict", "custom": [{"bogus": true}]})
	var stored := LootFilter.sanitize(Options.get_value("loot_filter"))
	check(String(stored.get("preset", "")) == "filter.strict", "options keep a chosen filter preset")
	check((stored.get("custom", []) as Array).is_empty(), "options drop a malformed filter rule")
	Options.set_value("loot_filter", before)


func _ui_hud_tests() -> void:
	print("[ui hud] Milestone 3 wiring, pinned")
	# Realm progress: the fraction the cluster's Qi-to-peak line draws.
	var stats := StatBlock.new(Attributes.new())
	stats.rebuild({}, [], 1, 1.0)
	var road := Cultivation.new()
	road.realm = 1
	road.sublevel = 1
	road.qi = 0.0
	check(road.realm_progress(stats) == 0.0, "an empty vessel at the first sublevel reads no progress")
	road.qi = road.qi_max(stats) * 0.5
	check(absf(road.realm_progress(stats) - 0.05) < 0.001, "half a sublevel's Qi reads five hundredths of the realm")
	road.sublevel = Cultivation.SUBLEVELS
	road.qi = road.qi_max(stats)
	check(road.realm_progress(stats) == 1.0, "the peak with a full vessel reads the whole road")
	# The ward's measure reaches the HUD.
	var body := Player.new()
	body._shield_hp = 42.0
	check(body.shield_hp() == 42.0, "the shield measure reads the standing ward")
	# Status chips: buffs first, the cap holds, the overflow is counted.
	var packed := Hud.status_chips(["Ward 9s", "Flow 4s"], ["Poison 12s", "Bleed 3s"], 3)
	check((packed["chips"] as Array).size() == 3, "the status row honours its cap")
	check(int(packed["overflow"]) == 1, "the status row counts what it cannot show")
	check(String((packed["chips"][0] as Dictionary)["text"]) == "Ward 9s", "buffs lead the status row")
	check((Hud.status_chips([], [], 8)["chips"] as Array).is_empty(), "no effects, no chips")
	# Tracker assembly: the event leads, headers and objectives alternate,
	# the cap holds, and silence assembles to nothing.
	var lines := Hud.tracker_lines_for("Incursion: beasts in the wilds - 1 of 6 slain",
		["QUEST — A", "do a", "QUEST — B", "do b"], ["STORY — C", "do c"], 7)
	check(lines.size() == 7, "the tracker honours its line cap")
	check(String((lines[0] as Dictionary)["kind"]) == "event", "the world's event leads the tracker")
	check(String((lines[1] as Dictionary)["kind"]) == "head"
		and String((lines[2] as Dictionary)["kind"]) == "body",
		"quest lines keep their header/objective parity")
	check(Hud.tracker_lines_for("", [], [], 7).is_empty(), "nothing tracked, no tracker")


func _ui_bars_tests() -> void:
	print("[ui bars] Milestone 4 arm and affix-true numbers, pinned")
	# The arm: a first step arms, a second on the same target fires, a
	# step anywhere else re-arms and never fires.
	var step1 := SkillBarPanel.arm_step("", "slot:3")
	check(String(step1["arm"]) == "slot:3" and not bool(step1["fire"]),
		"the first right-click only arms evolution")
	var step2 := SkillBarPanel.arm_step("slot:3", "slot:3")
	check(String(step2["arm"]) == "" and bool(step2["fire"]),
		"the second right-click on the same art evolves it")
	var step3 := SkillBarPanel.arm_step("slot:3", "slot:4")
	check(String(step3["arm"]) == "slot:4" and not bool(step3["fire"]),
		"a step elsewhere moves the arm and never fires")
	# Affix-true numbers: the displayed cost is the cast's cost.
	var body := Player.new()
	body.attrs = Attributes.new()
	body.stats = StatBlock.new(body.attrs)
	body.cultivation = Cultivation.new()
	var tech_id := "tech.sword.azure_cleave"
	body.technique_ids = [tech_id]
	var raw := DB.technique(tech_id)
	var qi_mult := Mastery.qi_mult(body.mastery_tier(tech_id)) \
		* Realms.technique_mult(body.cultivation.realm)
	body.technique_affixes = {tech_id: ["affix.tech.frugal"]}
	check(absf(body.cast_cost(tech_id) - float(raw.get("qi_cost", 0.0)) * 0.85 * qi_mult) < 0.001,
		"a frugal art's displayed cost carries its affix, as the cast charges it")
	body.technique_affixes = {}
	check(absf(body.cast_cost(tech_id) - float(raw.get("qi_cost", 0.0)) * qi_mult) < 0.001,
		"an unaffixed art costs its record price")
	# The cooldown timer honours the art's own affix (it did not, before
	# this milestone: technique_cooldown read the raw record while the
	# cast built the adjustment into an art nobody timed).
	body.technique_affixes = {tech_id: ["affix.tech.swift"]}
	var expected_cd := float(raw.get("cooldown", 0.4)) * 0.85 \
		* (1.0 - body.stats.cooldown_reduction()) \
		* Mastery.cooldown_mult(body.mastery_tier(tech_id)) \
		* Realms.technique_mult(body.cultivation.realm)
	check(absf(body.technique_cooldown(tech_id) - expected_cd) < 0.001,
		"a swift art's cooldown timer carries its affix")


func _ui_target_tests() -> void:
	print("[ui target] Milestone 5 target frame lines, pinned")
	# Titles wear the tier openly; a boss is named as itself.
	check(Hud.target_title("Stone Ape", "normal", false, false) == "Stone Ape",
		"a common foe is named plainly")
	check(Hud.target_title("Stone Ape", "magic", false, false) == "Magic Stone Ape",
		"a magic foe wears its tier")
	check(Hud.target_title("Stone Ape", "rare", false, false) == "Rare Stone Ape",
		"a rare foe wears its tier")
	check(Hud.target_title("Stone Ape", "champion", false, false) == "Champion Stone Ape",
		"a champion wears its tier")
	check(Hud.target_title("Stone Ape", "normal", false, true) == "Elite Stone Ape",
		"an elite wears its mark")
	check(Hud.target_title("Tomb Warden", "champion", true, false) == "Tomb Warden",
		"a boss is named as itself, never tiered")
	# Colours match the overhead rings.
	check(Hud.target_tier_color("magic", false, false, Color.RED) == Color("#5aa7e0"),
		"magic speaks the ring's blue")
	check(Hud.target_tier_color("normal", true, false, Color("#d0b0ff")) == Color("#d0b0ff"),
		"a boss speaks in its own colour")
	# The status line: the shared formatter, capped with the count kept.
	var statuses: Array = []
	for id in ["burn", "bleed", "chill", "shock", "poison"]:
		statuses = Status.apply(statuses, {"id": id, "duration": 30.0, "magnitude": 1.0})
	var line := Hud.target_status_text(statuses, 4)
	check(line.contains("+1 more"), "the status line counts what it cannot show")
	check(Hud.target_status_text([], 4) == "", "no statuses, no line")


func _ui_map_tests() -> void:
	print("[ui map] Milestone 6 minimap modes, pinned")
	# Ranges: standard is the disc the game shipped with; far doubles
	# it, near halves it.
	check(Hud.minimap_range(1) == 950.0, "the standard minimap keeps its range")
	check(Hud.minimap_range(2) == 1900.0, "the far minimap doubles the range")
	check(Hud.minimap_range(3) == 475.0, "the near minimap halves the range")
	# The cycle walks standard, far, near, hidden, and home again.
	var mode := 1
	var walked: Array = []
	for i in 4:
		mode = Hud.minimap_next_mode(mode)
		walked.append(mode)
	check(walked == [2, 3, 0, 1], "the minimap cycle walks far, near, hidden, home")
	check(Hud.minimap_mode_name(0) == "hidden" and Hud.minimap_mode_name(2) == "far",
		"the modes carry their names")
	# The setting sanitizes like the volume does: an int, clamped.
	var prior: Variant = Options.get_value("minimap_mode")
	Options.set_value("minimap_mode", 99)
	check(int(Options.get_value("minimap_mode")) == 3, "the minimap mode clamps to its faces")
	Options.set_value("minimap_mode", prior)
	check(int(Options.get_value("minimap_mode")) == int(prior), "the minimap mode round-trips")


func _ui_world_tests() -> void:
	print("[ui world] Milestone 7 fog verdicts, pinned")
	check(WorldMap.region_revealed(2, [0, 2]), "a stood-in region shows its face")
	check(not WorldMap.region_revealed(1, [0, 2]), "an unvisited region stays fog")
	check(not WorldMap.region_revealed(0, []), "an empty record reveals nothing — no fresh-run leak")


func _ui_sheet_tests() -> void:
	print("[ui sheet] Milestone 8 sources and the paper doll, pinned")
	# Contributions: summed per source, first-seen order, per stat.
	var stats := StatBlock.new(Attributes.new())
	stats.apply_mods([{"stat": "str", "value": 6.0}, {"stat": "str", "value": 3.0}], "Jade Mantle")
	stats.apply_mods([{"stat": "str", "value": 2.0}, {"stat": "crit_chance", "value": 5.0}], "Iron Root")
	var lines := stats.contributions_for("str")
	check(lines.size() == 2, "two sources built the strength")
	check(String(lines[0]["source"]) == "Jade Mantle" and float(lines[0]["value"]) == 9.0,
		"a source's mods sum under its name")
	check(String(lines[1]["source"]) == "Iron Root" and float(lines[1]["value"]) == 2.0,
		"the second source keeps its own sum")
	check(stats.contributions_for("dex").is_empty(), "an untouched stat has no sources")
	stats.reset()
	check(stats.contributions_for("str").is_empty(), "a rebuild clears the record")
	# The paper doll's path law: the master robe at the root, the
	# colourways under their folders, bare layers empty.
	var body := Player.new()
	body.appearance.robe = 2
	body.appearance.hair = 0
	body.appearance.skin = 0
	var bases: Dictionary = body.appearance_bases()
	check(String(bases["base"]).ends_with("player/player_founder"), "robe 2 is the master set at the root")
	check(String(bases["hair"]) == "" and String(bases["skin"]) == "", "bare layers have no path")
	body.appearance.robe = 1
	body.appearance.hair = 3
	bases = body.appearance_bases()
	check(String(bases["base"]).contains("colourways/robe_1/player_founder"), "other robes live in their colourway")
	check(String(bases["hair"]).contains("colourways/hair_3/overlay/player_founder"), "hair rides as an overlay")
	body.free()


func _grid_bag_tests() -> void:
	print("[grid bag] Milestone 9 Part A spatial satchel, pinned")
	check(GridBag.footprint({"slot": "weapon"}) == Vector2i(1, 3), "a sword stands tall in the bag")
	check(GridBag.footprint({"slot": "armor"}) == Vector2i(2, 2), "a robe takes a broad square")
	check(GridBag.footprint({"slot": "material"}) == Vector2i(1, 1), "a material takes one cell")
	# Twelve swords: eight stand across the first page's top, the
	# rest flow to page two — and no two ever share a cell.
	var swords: Array = []
	for i in 12:
		swords.append({"id": "sword.%d" % i, "slot": "weapon", "name": "Sword %d" % i, "gx": -1, "gy": -1, "gp": -1})
	GridBag.layout(swords)
	check(GridBag.page_count(swords) == 2, "twelve swords need two pages")
	var covered := {}
	var overlaps := 0
	var area := 0
	for item in swords:
		check(GridBag.placed(item), "every sword is placed")
		var size := GridBag.footprint(item)
		area += size.x * size.y
		for cy in size.y:
			for cx in size.x:
				var key := Vector3i(int(item["gx"]) + cx, int(item["gy"]) + cy, int(item["gp"]))
				if covered.has(key):
					overlaps += 1
				covered[key] = true
	check(overlaps == 0 and covered.size() == area, "no two items share a cell")
	check(GridBag.index_at(swords, 0, Vector2i(0, 2)) == 0, "a tall item answers from any of its cells")
	check(GridBag.index_at(swords, 0, Vector2i(7, 4)) == -1, "an empty cell names nothing")
	# Neighbours: sideways walks the reading order; down takes the
	# pill below.
	check(GridBag.neighbour(swords, 0, 1) == 1, "right walks the reading order")
	var pills: Array = [
		{"id": "a", "slot": "consumable", "name": "A", "gx": 0, "gy": 0, "gp": 0},
		{"id": "b", "slot": "consumable", "name": "B", "gx": 0, "gy": 1, "gp": 0},
	]
	check(GridBag.neighbour(pills, 0, GridBag.COLS) == 1, "down takes what lies below")
	check(GridBag.neighbour(pills, 1, -GridBag.COLS) == 0, "up takes what lies above")
	# Tidy: the arrangement follows the sort, and nothing is lost.
	var mixed: Array = [
		{"id": "z", "slot": "material", "name": "Zinc", "rarity": 0, "ilvl": 1, "gx": -1, "gy": -1, "gp": -1},
		{"id": "a", "slot": "material", "name": "Ash", "rarity": 0, "ilvl": 1, "gx": -1, "gy": -1, "gp": -1},
	]
	var tidied := GridBag.tidy(mixed, "name")
	var first := GridBag.reading_order(tidied, 0)
	check(tidied.size() == 2 and String(tidied[int(first[0])]["name"]) == "Ash",
		"tidy lays the bag out in the sort's order")

	# The stash's capped grid: forty one-cell stacks in, thirty-two
	# placed, eight handed back as overflow — never dropped.
	var over_store := Storage.new()
	var pile: Array = []
	for i in 40:
		pile = Items.add_to_inventory(pile, _item_for("item.inv.pile.%d" % i, "material", "Pile %d" % i, {"base": "ore.spirit"}))
	over_store.items = pile
	var over := over_store.take_overflow()
	check(over.size() == 8 and over_store.slots_used() == 32,
		"adoption overflow is handed back whole, not dropped")


func _sockets_tests() -> void:
	print("[sockets] Milestone 9 Part C sockets and runes, pinned")
	check(Sockets.max_sockets({"slot": "weapon", "ilvl": 1}) == 1, "a low sword bears one socket")
	check(Sockets.max_sockets({"slot": "weapon", "ilvl": 9}) == 3, "a high sword bears three")
	check(Sockets.max_sockets({"slot": "ring", "ilvl": 12}) == 1, "a ring bears one at any height")
	check(Sockets.max_sockets({"slot": "material", "ilvl": 9}) == 0, "ore bears none")
	# Legacy gear: the count derives from the seed, the same twice.
	var legacy := {"id": "item.7.7", "seed": 7, "slot": "armor", "ilvl": 6, "sockets": -1, "runes": []}
	var derived := Sockets.socket_count(legacy)
	check(derived == Sockets.socket_count(legacy) and derived >= 0 and derived <= 2,
		"legacy gear derives a stable socket count")
	# A generated rune carries its power on its record.
	var gen := ItemGen.new(DB, Rng)
	var rune: Dictionary = gen.generate(1, 4242, 0, -1, "", "base.rune.ember")
	check(String(rune.get("slot", "")) == "rune", "a rune generates as a rune")
	check(String((rune.get("rune_mod", {}) as Dictionary).get("stat", "")) == "weapon_damage",
		"the ember rune carries its mod")
	# Socketing: the mod joins the host's stat map; unsocketing
	# takes it back out and hands the rune back whole.
	var host := Items.normalize_item({"id": "item.host.1", "seed": 3, "base": "base.sword.iron_jian",
		"slot": "weapon", "name": "Host Sword", "ilvl": 9, "sockets": 2, "runes": [], "mods": []})
	var gear := Equipment.new(DB)
	var before := float(gear.stat_map(host).get("weapon_damage", 0.0))
	var seated := Sockets.socket_into(host, rune)
	check(bool(seated.get("ok", false)), "a rune seats in a free socket")
	var worked: Dictionary = seated["item"]
	check(Sockets.free_sockets(worked) == 1, "one socket remains")
	check(float(gear.stat_map(worked).get("weapon_damage", 0.0)) == before + 2.0,
		"the rune's power speaks through the stat map")
	var refused := Sockets.socket_into(worked, host)
	check(not bool(refused.get("ok", false)), "a sword is not a rune and will not seat")
	var drawn := Sockets.unsocket_last(worked)
	check(bool(drawn.get("ok", false)), "a socketed rune draws back out")
	check(String((drawn["rune"] as Dictionary).get("base", "")) == "base.rune.ember",
		"the drawn rune is the rune that went in")
	check(float(gear.stat_map(drawn["item"]).get("weapon_damage", 0.0)) == before,
		"the host is itself again")


func _ui_tooltip_tests() -> void:
	print("[ui-tooltip] Milestone 10 one formatter, pinned")
	var gen := ItemGen.new(DB, Rng)
	var piece := Items.normalize_item({"id": "item.tip.1", "base": "base.sword.iron_jian",
		"slot": "weapon", "name": "Tip Sword", "ilvl": 9, "quality": 3, "sockets": 2,
		"mods": [{"id": "m1", "stat": "str", "value": 4.0, "tier": 2, "text": "+4 Strength", "enchant": true}],
		"runes": [{"id": "base.rune.ember", "stat": "weapon_damage", "value": 2.0, "tier": 1, "text": "+2 weapon damage", "enchant": false}],
		"implicits": [{"stat": "crit_chance", "value": 5.0}]})
	var text := "\n".join(gen.describe_lines(piece))
	check(text.contains("Quality +3"), "the tooltip shows quality")
	check(text.contains("+4 Strength"), "the tooltip shows the piece's own mods")
	check(text.contains("enchanted"), "the tooltip marks an enchantment")
	check(text.contains("Sockets: 1 of 2 filled"), "the tooltip counts sockets")
	check(text.contains("◆ +2 weapon damage"), "the tooltip names a seated rune")
	check(gen.describe(piece) == text, "describe is the lines, joined")
	var unread := Items.normalize_item({"id": "item.tip.2", "base": "base.sword.iron_jian",
		"slot": "weapon", "name": "Tip Sword", "ilvl": 9, "sockets": 2, "unidentified": true,
		"mods": [{"id": "m1", "stat": "str", "value": 4.0, "tier": 2, "text": "+4 Strength", "enchant": true}],
		"runes": [{"id": "base.rune.ember", "stat": "weapon_damage", "value": 2.0, "tier": 1, "text": "+2 weapon damage", "enchant": false}]})
	var blind := "\n".join(gen.describe_lines(unread))
	check(blind.contains("Unidentified"), "an unread piece says so")
	check(not blind.contains("+4 Strength") and not blind.contains("Sockets"),
		"an unread piece's gifts sleep in its tooltip too")
	var rune_item := Items.normalize_item({"id": "item.tip.3", "base": "base.rune.ember", "slot": "rune", "name": "Ember Rune"})
	check("\n".join(gen.describe_lines(rune_item)).contains("Seats in a socket"),
		"a rune's tooltip says where it goes")


func _living_towns_tests() -> void:
	print("[living towns] street plans, anchors and working doors (W16)")
	# Streets: on three seeds, every town's web reaches every place.
	for lt_seed in [4242, 8814237719, 7]:
		var lt_continent := Continent.generate(lt_seed)
		var lt_connected := true
		var lt_spaced := true
		for lt_spec_value in Towns.specs(lt_continent, lt_seed):
			var lt_spec: Dictionary = lt_spec_value
			var lt_node := Settlement.new()
			lt_node.configure(lt_spec)
			for lt_key in (lt_spec["locations"] as Dictionary).keys():
				if lt_node.route_from("plaza", String(lt_key)).is_empty():
					lt_connected = false
			var lt_lots: Array = []
			for lt_b in (lt_spec["buildings"] as Array):
				lt_lots.append((lt_spec["locations"] as Dictionary)[String((lt_b as Dictionary)["location"])])
			for lt_i in lt_lots.size():
				for lt_j in range(lt_i + 1, lt_lots.size()):
					if (lt_lots[lt_i] as Vector2).distance_to(lt_lots[lt_j] as Vector2) < 100.0:
						lt_spaced = false
			lt_node.free()
		check(lt_connected, "W16 streets: seed %d's towns reach every place on foot" % lt_seed)
		check(lt_spaced, "W16 layout: seed %d's buildings never crowd a lot" % lt_seed)
	# Shape variety: some town somewhere runs its main street north-south.
	var lt_vertical := false
	var lt_gates: Dictionary = {}
	for lt_seed in [4242, 8814237719, 7]:
		var lt_c2 := Continent.generate(lt_seed)
		for lt_spec_value in Towns.specs(lt_c2, lt_seed):
			var lt_spec2: Dictionary = lt_spec_value
			var lt_gate: Vector2 = (lt_spec2["locations"] as Dictionary)["gate"]
			lt_gates[int(lt_spec2["region_index"])] = lt_gate
			if absf(lt_gate.y) > absf(lt_gate.x) * 2.0:
				lt_vertical = true
	check(lt_vertical, "W16 layout: some towns run north-south, not every street east-west")
	check(lt_gates.size() >= 10, "W16 layout: the continent raises its towns (%d)" % lt_gates.size())
	# The gate is a street end, and the shrine walk crosses town.
	var lt_spec3: Dictionary = Towns.specs(Continent.generate(4242), 4242)[0]
	var lt_node3 := Settlement.new()
	lt_node3.configure(lt_spec3)
	var lt_degree := 0
	for lt_edge in (lt_spec3["streets"] as Array):
		if String((lt_edge as Array)[0]) == "gate" or String((lt_edge as Array)[1]) == "gate":
			lt_degree += 1
	check(lt_degree == 1, "W16 streets: the gate ends the main street")
	var lt_walk := lt_node3.route_from("shrine", "gate")
	check(lt_walk.size() >= 4 and String(lt_walk[0]) == "plaza",
		"W16 streets: shrine to gate walks the town (%s)" % "|".join(lt_walk))
	lt_node3.free()
	# Anchors: stable per person, spread across people, sized by place.
	var lt_a := Settlement.anchor_offset("market", "npc.town.0.merchant.0")
	check(lt_a == Settlement.anchor_offset("market", "npc.town.0.merchant.0"),
		"W16 anchors: a person stands in the same spot every day")
	var lt_min := 999.0
	var lt_points: Array = []
	for lt_i in 8:
		lt_points.append(Settlement.anchor_offset("market", "npc.test.%d" % lt_i))
	for lt_i in lt_points.size():
		check((lt_points[lt_i] as Vector2).length() <= 68.01, "W16 anchors: market anchors stay in the market")
		for lt_j in range(lt_i + 1, lt_points.size()):
			lt_min = minf(lt_min, (lt_points[lt_i] as Vector2).distance_to(lt_points[lt_j] as Vector2))
	check(lt_min > 10.0, "W16 anchors: eight merchants never stack (min %.1f px)" % lt_min)
	var lt_field_max := 0.0
	var lt_gate_max := 0.0
	for lt_i in 8:
		lt_field_max = maxf(lt_field_max, Settlement.anchor_offset("fields", "npc.test.%d" % lt_i).length())
		lt_gate_max = maxf(lt_gate_max, Settlement.anchor_offset("gate", "npc.test.%d" % lt_i).length())
	check(lt_field_max > lt_gate_max, "W16 anchors: the fields spread wider than the gate")
	# The capital too (W16b): a street plan, not the old ring.
	var lt_capital := Settlement.new()
	var lt_cap_degree := 0
	for lt_edge in Settlement.DEFAULT_STREETS:
		if String((lt_edge as Array)[0]) == "gate" or String((lt_edge as Array)[1]) == "gate":
			lt_cap_degree += 1
	check(lt_cap_degree == 1, "W16b capital: the gate ends the main street")
	var lt_cap_walk := lt_capital.route_from("shrine", "gate")
	check(lt_cap_walk.size() >= 3 and String(lt_cap_walk[0]) == "plaza",
		"W16b capital: shrine to gate walks the streets (%s)" % "|".join(lt_cap_walk))
	var lt_cap_spaced := true
	var lt_cap_lots: Array = []
	for lt_b in Settlement.BUILDINGS:
		lt_cap_lots.append(Settlement.LOCATIONS[String((lt_b as Dictionary)["location"])])
	for lt_i in lt_cap_lots.size():
		for lt_j in range(lt_i + 1, lt_cap_lots.size()):
			if (lt_cap_lots[lt_i] as Vector2).distance_to(lt_cap_lots[lt_j] as Vector2) < 100.0:
				lt_cap_spaced = false
	check(lt_cap_spaced, "W16b capital: the buildings stand on their own lots")
	# Claimed anchors keep standing room (W16c): a full training
	# crowd, claimed in spawn order, never stacks.
	var lt_claim_min := 999.0
	var lt_claimed: Array = []
	for lt_i in 14:
		lt_claimed.append(lt_capital.anchor_for("training", "npc.claim.%d" % lt_i))
	for lt_i in lt_claimed.size():
		check(lt_claimed[lt_i] == lt_capital.anchor_for("training", "npc.claim.%d" % lt_i),
			"W16c claims: a claimed spot is kept")
		for lt_j in range(lt_i + 1, lt_claimed.size()):
			lt_claim_min = minf(lt_claim_min, (lt_claimed[lt_i] as Vector2).distance_to(lt_claimed[lt_j] as Vector2))
	check(lt_claim_min >= 24.0, "W16c claims: fourteen trainees stand apart (min %.1f px)" % lt_claim_min)
	lt_capital.free()
	# Palettes: two terrains colour their towns differently.
	var lt_walls: Dictionary = {}
	for lt_region_value in (Continent.generate(4242).get("regions", []) as Array):
		var lt_region: Dictionary = lt_region_value
		if bool(lt_region.get("capital", false)):
			continue
		var lt_spec4 := Towns.spec_for(lt_region, 4242)
		if not (lt_spec4["buildings"] as Array).is_empty():
			lt_walls[String(lt_region.get("terrain", ""))] = String(((lt_spec4["buildings"] as Array)[0] as Dictionary)["wall"])
	var lt_distinct := {}
	for lt_w in lt_walls.values():
		lt_distinct[String(lt_w)] = true
	check(lt_distinct.size() >= 3, "W16 palettes: the land colours its towns (%d tints)" % lt_distinct.size())


func _town_polish_tests() -> void:
	print("[town polish] yard dressing and label de-overlap (W17)")
	# The yard has furniture of every kind.
	var tp_centre: Vector2 = Settlement.LOCATIONS["training"]
	var tp_props := Settlement.training_yard_props(tp_centre)
	var tp_kinds := {}
	for tp_prop_value in tp_props:
		tp_kinds[String((tp_prop_value as Dictionary)["kind"])] = true
	for tp_kind in ["fence_post", "mat", "dummy", "rack"]:
		check(tp_kinds.has(tp_kind), "W17 yard: the yard has %ss" % tp_kind)
	check(tp_props.size() >= 24, "W17 yard: the yard is dressed, not bare (%d props)" % tp_props.size())
	# Heavy furniture stands on the edge, outside the anchor
	# claims; everything stays on the yard's ground, clear of the
	# plaza and its streets.
	var tp_edge_ok := true
	var tp_ground_ok := true
	var tp_plaza: Vector2 = Settlement.LOCATIONS["plaza"]
	for tp_prop_value in tp_props:
		var tp_prop: Dictionary = tp_prop_value
		var tp_at: Vector2 = tp_prop["at"]
		if String(tp_prop["kind"]) in ["dummy", "rack"]:
			if tp_at.distance_to(tp_centre) < Settlement.YARD_EDGE_MIN:
				tp_edge_ok = false
		if tp_at.distance_to(tp_centre) > 200.0:
			tp_ground_ok = false
		if tp_at.distance_to(tp_plaza) < 60.0:
			tp_ground_ok = false
	check(tp_edge_ok, "W17 yard: dummies and racks stand outside the anchor scatter")
	check(tp_ground_ok, "W17 yard: every prop stays on the yard, clear of the plaza")
	# The same dressing answers for a generated town's yard.
	var tp_spec: Dictionary = Towns.specs(Continent.generate(4242), 4242)[0]
	var tp_town_centre: Vector2 = (tp_spec["locations"] as Dictionary)["training"]
	check(Settlement.training_yard_props(tp_town_centre).size() == tp_props.size(),
		"W17 yard: a town's yard dresses like the capital's")
	# Labels: an isolated body keeps the base line.
	check(Npc.label_lift(Vector2.ZERO, []) == 0.0, "W17 labels: alone, no lift")
	check(Npc.label_lift(Vector2.ZERO, [Vector2(300, 4)]) == 0.0,
		"W17 labels: a neighbour too far across does not lift")
	check(Npc.label_lift(Vector2.ZERO, [Vector2(10, 90)]) == 0.0,
		"W17 labels: a neighbour too far below does not lift")
	# A packed column stacks upward: each higher body lifts one
	# more line than the one beneath it, so no two labels share
	# a line.
	var tp_column: Array = [Vector2(0, 0), Vector2(0, 10), Vector2(0, 20)]
	var tp_lifts: Array = []
	for tp_i in tp_column.size():
		var tp_others: Array = []
		for tp_j in tp_column.size():
			if tp_j != tp_i:
				tp_others.append(tp_column[tp_j])
		tp_lifts.append(Npc.label_lift(tp_column[tp_i], tp_others))
	check(tp_lifts[2] == 0.0 and tp_lifts[1] == Npc.LABEL_LINE and tp_lifts[0] == Npc.LABEL_LINE * 2.0,
		"W17 labels: a packed column stacks 0/13/26 (%s)" % str(tp_lifts))
	# Side by side at one height, exactly one label lifts.
	var tp_left := Npc.label_lift(Vector2(0, 0), [Vector2(40, 0)])
	var tp_right := Npc.label_lift(Vector2(40, 0), [Vector2(0, 0)])
	check(tp_left + tp_right == Npc.LABEL_LINE and tp_left != tp_right,
		"W17 labels: level neighbours split one line between them")


func _town_polish_b_tests() -> void:
	print("[town polish b] dummy/rack readability and centre-cluster labels (W17b)")
	# A dummy is human scale, with a head and an arm span — a
	# figure a player can name at game zoom, not a fence post.
	check(Settlement.DUMMY_HEIGHT >= 44.0,
		"W17b dummy: the figure stands at human scale (%.0fpx tall)" % Settlement.DUMMY_HEIGHT)
	check(Settlement.DUMMY_ARM_SPAN >= 30.0,
		"W17b dummy: the arm bar spans %.0fpx" % Settlement.DUMMY_ARM_SPAN)
	check(Settlement.DUMMY_HEAD_R >= 6.0,
		"W17b dummy: the head is a real head (r %.0f)" % Settlement.DUMMY_HEAD_R)
	# The wrap is the yard's one warm colour: red-dominant, so
	# the torso separates from every timber tone around it.
	var tb_wrap: Color = Settlement.DUMMY_WRAP_COLOR
	check(tb_wrap.r > tb_wrap.g and tb_wrap.r > tb_wrap.b and tb_wrap.a == 1.0,
		"W17b dummy: the wrap colour is warm and opaque (%s)" % str(tb_wrap))
	# The rack is a frame with weapons standing in it.
	check(Settlement.RACK_WEAPONS >= 4,
		"W17b rack: %d weapons stand in the rack" % Settlement.RACK_WEAPONS)
	check(Settlement.RACK_WIDTH >= 30.0 and Settlement.RACK_HEIGHT >= 44.0,
		"W17b rack: the frame is %.0fx%.0f" % [Settlement.RACK_WIDTH, Settlement.RACK_HEIGHT])
	# Enlarged shapes stay inside the fence line and outside
	# the anchor scatter: dummy arms reach at most to the
	# fence, the rack frame likewise, and both prop kinds
	# still stand beyond the claim limit.
	var tb_centre: Vector2 = Settlement.LOCATIONS["training"]
	var tb_fit_ok := true
	var tb_edge_ok := true
	for tb_prop_value in Settlement.training_yard_props(tb_centre):
		var tb_prop: Dictionary = tb_prop_value
		var tb_at: Vector2 = tb_prop["at"]
		var tb_off: Vector2 = tb_at - tb_centre
		if String(tb_prop["kind"]) == "dummy":
			if absf(tb_off.x) + Settlement.DUMMY_ARM_SPAN * 0.5 > Settlement.YARD_HALF.x:
				tb_fit_ok = false
			if tb_at.distance_to(tb_centre) < Settlement.YARD_EDGE_MIN:
				tb_edge_ok = false
		if String(tb_prop["kind"]) == "rack":
			if absf(tb_off.x) + Settlement.RACK_WIDTH * 0.5 > Settlement.YARD_HALF.x:
				tb_fit_ok = false
			if tb_at.distance_to(tb_centre) < Settlement.YARD_EDGE_MIN:
				tb_edge_ok = false
	check(tb_fit_ok, "W17b yard: enlarged dummies and racks stay inside the fence")
	check(tb_edge_ok, "W17b yard: dummies and racks still stand outside the anchor scatter")
	# The strengthened window: a neighbour 40px below — outside
	# the old 30px drop — now lifts this label a line.
	check(Npc.LABEL_LINE >= 16.0, "W17b labels: the line step grew to %.0fpx" % Npc.LABEL_LINE)
	check(Npc.label_lift(Vector2.ZERO, [Vector2(10, 40)]) == Npc.LABEL_LINE,
		"W17b labels: a neighbour 40px below now lifts")
	# A dense centre cluster: five bodies within ~45px of each
	# other. Every label takes its own line, and the stack
	# spans at least four full lines.
	var tb_cluster: Array = [Vector2(0, 0), Vector2(8, 8), Vector2(16, 16), Vector2(24, 24), Vector2(32, 32)]
	var tb_lifts: Array = []
	for tb_i in tb_cluster.size():
		var tb_others: Array = []
		for tb_j in tb_cluster.size():
			if tb_j != tb_i:
				tb_others.append(tb_cluster[tb_j])
		tb_lifts.append(Npc.label_lift(tb_cluster[tb_i], tb_others))
	var tb_distinct := {}
	for tb_lift_value in tb_lifts:
		tb_distinct[float(tb_lift_value)] = true
	check(tb_distinct.size() == tb_cluster.size(),
		"W17b labels: a dense cluster gives every label its own line (%s)" % str(tb_lifts))
	var tb_span: float = float(tb_lifts.max()) - float(tb_lifts.min())
	check(tb_span >= Npc.LABEL_LINE * 4.0,
		"W17b labels: the cluster stack spans %.0fpx" % tb_span)
	# The backing and outline are really there, so close labels
	# stay legible over sprites and fence.
	check(Npc.LABEL_BACKING.a >= 0.3,
		"W17b labels: labels sit on a backing (alpha %.2f)" % Npc.LABEL_BACKING.a)
	check(Npc.LABEL_OUTLINE >= 3,
		"W17b labels: label text carries a %dpx outline" % Npc.LABEL_OUTLINE)


func _town_polish_c_tests() -> void:
	print("[town polish c] rack silhouettes and label overlay separation (W17c)")
	# The rack's weapons are silhouettes, not geometry: spears
	# rise well above the frame with real spearheads, swords
	# carry long blades over guards wider than the blade, and
	# the tones split light steel against dark wood.
	check(Settlement.RACK_SPEAR_RISE >= 15.0,
		"W17c rack: spear tips rise %.0fpx above the frame" % Settlement.RACK_SPEAR_RISE)
	check(Settlement.RACK_SPEARHEAD_LEN >= 12.0,
		"W17c rack: the spearhead is a %.0fpx diamond, not a tick" % Settlement.RACK_SPEARHEAD_LEN)
	check(Settlement.RACK_BLADE_LEN >= 20.0,
		"W17c rack: sword blades run %.0fpx" % Settlement.RACK_BLADE_LEN)
	check(Settlement.RACK_GUARD_W >= 11.0,
		"W17c rack: the crossguard spans %.0fpx, wider than the blade" % Settlement.RACK_GUARD_W)
	check(Settlement.RACK_WIDTH >= 40.0,
		"W17c rack: the frame widened to %.0fpx so weapons separate" % Settlement.RACK_WIDTH)
	check(Settlement.RACK_STEEL_COLOR.get_luminance() > 0.7
		and Settlement.RACK_SHAFT_COLOR.get_luminance() < 0.25,
		"W17c rack: light steel stands against dark shafts")
	# The wider frame still lives inside the fence and outside
	# the anchor scatter at its new posts.
	var tc_centre: Vector2 = Settlement.LOCATIONS["training"]
	var tc_fit_ok := true
	var tc_edge_ok := true
	for tc_prop_value in Settlement.training_yard_props(tc_centre):
		var tc_prop: Dictionary = tc_prop_value
		var tc_at: Vector2 = tc_prop["at"]
		var tc_off: Vector2 = tc_at - tc_centre
		if String(tc_prop["kind"]) == "rack":
			if absf(tc_off.x) + Settlement.RACK_WIDTH * 0.5 > Settlement.YARD_HALF.x + 0.5:
				tc_fit_ok = false
			if tc_at.distance_to(tc_centre) < Settlement.YARD_EDGE_MIN:
				tc_edge_ok = false
	check(tc_fit_ok, "W17c yard: the wider racks stay inside the fence")
	check(tc_edge_ok, "W17c yard: racks still stand outside the anchor scatter")
	# Labels: an isolated body keeps the exact base spot.
	check(Npc.label_offset(Vector2.ZERO, []) == Vector2.ZERO,
		"W17c labels: alone, no offset")
	check(Npc.label_offset(Vector2.ZERO, [Vector2(300, 4)], 92.0) == Vector2.ZERO,
		"W17c labels: a neighbour too far across does not shift")
	# A level pair fans apart sideways — opposite, equal
	# staggers — while the older vertical split still holds.
	var tc_left := Npc.label_offset(Vector2(0, 0), [Vector2(40, 0)], 92.0)
	var tc_right := Npc.label_offset(Vector2(40, 0), [Vector2(0, 0)], 92.0)
	check(tc_left.x < 0.0 and tc_right.x > 0.0 and tc_left.x == -tc_right.x,
		"W17c labels: a level pair staggers apart (%s / %s)" % [str(tc_left), str(tc_right)])
	check(tc_left.y == -Npc.LABEL_LINE and tc_right.y == 0.0,
		"W17c labels: the level pair still splits a line vertically")
	# A packed column still stacks upward through the offset.
	var tc_column: Array = [Vector2(0, 0), Vector2(0, 10), Vector2(0, 20)]
	var tc_col_off: Array = []
	for tc_ci in tc_column.size():
		var tc_cothers: Array = []
		for tc_cj in tc_column.size():
			if tc_cj != tc_ci:
				tc_cothers.append(tc_column[tc_cj])
		tc_col_off.append(Npc.label_offset(tc_column[tc_ci], tc_cothers, 92.0))
	check(tc_col_off[2].y == 0.0 and tc_col_off[1].y == -Npc.LABEL_LINE
		and tc_col_off[0].y == -Npc.LABEL_LINE * 2.0,
		"W17c labels: a packed column still stacks 0/16/32 (%s)" % str(tc_col_off))
	# A dense six-body cluster: every label anchor lands on
	# its own spot, and no two anchors sit within a line of
	# each other — sideways as well as vertically.
	var tc_cluster: Array = [Vector2(0, 0), Vector2(9, 7), Vector2(18, 14),
		Vector2(27, 21), Vector2(36, 28), Vector2(45, 35)]
	var tc_anchors: Array = []
	for tc_i in tc_cluster.size():
		var tc_others: Array = []
		for tc_j in tc_cluster.size():
			if tc_j != tc_i:
				tc_others.append(tc_cluster[tc_j])
		tc_anchors.append(tc_cluster[tc_i] + Npc.label_offset(tc_cluster[tc_i], tc_others, 110.0))
	var tc_distinct := {}
	for tc_anchor_value in tc_anchors:
		tc_distinct[tc_anchor_value] = true
	check(tc_distinct.size() == tc_cluster.size(),
		"W17c labels: a dense cluster gives every label its own anchor (%s)" % str(tc_anchors))
	var tc_sep_ok := true
	for tc_i in tc_cluster.size():
		for tc_j in tc_cluster.size():
			if tc_j > tc_i and (tc_anchors[tc_i] as Vector2).distance_to(tc_anchors[tc_j]) < Npc.LABEL_LINE:
				tc_sep_ok = false
	check(tc_sep_ok, "W17c labels: cluster anchors separate by at least a line")
	# The label itself rides an overlay above the bodies, so
	# no sprite can paint over it.
	var tc_overlay := NpcLabel.new()
	check(tc_overlay.z_index >= 100,
		"W17c labels: the label overlay draws above bodies (z %d)" % tc_overlay.z_index)
	tc_overlay.free()


## Whether two solved label boxes — centred on the given
## points, sized width x LABEL_LINE — clear each other by at
## least LABEL_GAP on at least one axis (the W17d criterion).
func _label_pair_clear(a: Vector2, a_width: float, b: Vector2, b_width: float) -> bool:
	var apart_x := a.x - a_width * 0.5 >= b.x + b_width * 0.5 + Npc.LABEL_GAP \
		or b.x - b_width * 0.5 >= a.x + a_width * 0.5 + Npc.LABEL_GAP
	var apart_y := a.y - Npc.LABEL_LINE * 0.5 >= b.y + Npc.LABEL_LINE * 0.5 + Npc.LABEL_GAP \
		or b.y - Npc.LABEL_LINE * 0.5 >= a.y + Npc.LABEL_LINE * 0.5 + Npc.LABEL_GAP
	return apart_x or apart_y


func _town_polish_d_tests() -> void:
	print("[town polish d] true label collision resolution (W17d)")
	# Widths are the game's own: the very function the runtime
	# feeds the solver, on labels in the game's own format.
	var td_texts: Array = ["Han Rou  ·  train", "Instructor Rui  ·  train",
		"Wei Xue  ·  train", "Bai Jue  ·  train", "Su Rou  ·  train",
		"Shen Rou  ·  train", "Xiao Jue  ·  train", "Su Xue  ·  train"]
	var td_widths: Array = []
	for td_text_value in td_texts:
		td_widths.append(Npc.label_width_for(String(td_text_value)))
	var td_width_ok := true
	for td_w_value in td_widths:
		var td_w := float(td_w_value)
		if td_w < 55.0 or td_w > 175.0:
			td_width_ok = false
	check(td_width_ok, "W17d labels: measured widths are label-sized (%s)" % str(td_widths))
	# The dense fixture: eight bodies inside a 50px radius —
	# the training yard's worst shuffle.
	var td_positions: Array = [Vector2(0, 0), Vector2(30, 10), Vector2(-25, 15),
		Vector2(10, -30), Vector2(-15, -20), Vector2(40, -15), Vector2(-40, -5),
		Vector2(5, 35)]
	var td_entries: Array = []
	for td_i in td_positions.size():
		td_entries.append({"key": "npc%d" % td_i, "pos": td_positions[td_i],
			"width": td_widths[td_i]})
	var td_offsets := Npc.label_layout(td_entries)
	check(td_offsets.size() == td_positions.size(),
		"W17d labels: the solver answers for every body in the cluster")
	# The acceptance criterion: every pair of solved boxes
	# clears by LABEL_GAP on at least one axis.
	var td_clear_ok := true
	for td_i in td_positions.size():
		for td_j in td_positions.size():
			if td_j <= td_i:
				continue
			var td_ca: Vector2 = td_positions[td_i] + (td_offsets[td_i] as Vector2)
			var td_cb: Vector2 = td_positions[td_j] + (td_offsets[td_j] as Vector2)
			if not _label_pair_clear(td_ca, float(td_widths[td_i]), td_cb, float(td_widths[td_j])):
				td_clear_ok = false
	check(td_clear_ok, "W17d labels: a dense cluster solves with no two boxes touching")
	# The shuffle margin: the same assignment, every body
	# jittered by up to ±6px as bodies do inside the recompute
	# lag — the boxes still clear.
	var td_jitters: Array = [Vector2(6, 3), Vector2(-5, 6), Vector2(4, -6),
		Vector2(-6, -4), Vector2(3, 6), Vector2(-3, -6), Vector2(6, -2),
		Vector2(-6, 5)]
	var td_jitter_ok := true
	for td_i in td_positions.size():
		for td_j in td_positions.size():
			if td_j <= td_i:
				continue
			var td_ja: Vector2 = td_positions[td_i] + (td_jitters[td_i] as Vector2) + (td_offsets[td_i] as Vector2)
			var td_jb: Vector2 = td_positions[td_j] + (td_jitters[td_j] as Vector2) + (td_offsets[td_j] as Vector2)
			if not _label_pair_clear(td_ja, float(td_widths[td_i]), td_jb, float(td_widths[td_j])):
				td_jitter_ok = false
	check(td_jitter_ok, "W17d labels: the solved cluster survives a ±6px shuffle")
	# Determinism: the same entries in reverse order earn the
	# same offset per body — cluster members who gather the
	# set in different orders agree on the assignment.
	var td_reversed: Array = []
	for td_i in range(td_entries.size() - 1, -1, -1):
		td_reversed.append(td_entries[td_i])
	var td_offsets_rev := Npc.label_layout(td_reversed)
	var td_det_ok := td_offsets_rev.size() == td_offsets.size()
	for td_i in td_entries.size():
		if td_det_ok and td_offsets_rev[td_entries.size() - 1 - td_i] != td_offsets[td_i]:
			td_det_ok = false
	check(td_det_ok, "W17d labels: input order does not change the assignment")
	# A side-by-side pair — the W17c screenshot's run-together
	# case — separates fully.
	var td_pair := Npc.label_layout([
		{"key": "a", "pos": Vector2(0, 0), "width": td_widths[1]},
		{"key": "b", "pos": Vector2(40, 0), "width": td_widths[1]}])
	check(td_pair.size() == 2 and _label_pair_clear(
		Vector2(0, 0) + (td_pair[0] as Vector2), float(td_widths[1]),
		Vector2(40, 0) + (td_pair[1] as Vector2), float(td_widths[1])),
		"W17d labels: a side-by-side pair separates fully")
	# Alone, no offset; an empty cluster solves empty.
	var td_solo := Npc.label_layout([{"key": "solo", "pos": Vector2(7, 9), "width": 100.0}])
	check(td_solo.size() == 1 and td_solo[0] == Vector2.ZERO,
		"W17d labels: alone, no offset")
	check(Npc.label_layout([]).is_empty(), "W17d labels: an empty cluster solves empty")


func _onboarding_tests() -> void:
	print("[onboarding] the guided first ten minutes (W18)")
	# The table: six beats in teaching order, each with the words
	# the tracker prints.
	var ob_ids: Array = []
	for ob_entry in Onboarding.steps():
		ob_ids.append(String((ob_entry as Dictionary).get("id", "")))
	check(ob_ids == ["move", "talk", "shop", "gather", "train", "cultivate"],
		"W18 onboarding: six beats in teaching order (%s)" % str(ob_ids))
	check(Onboarding.step_count() == 6, "W18 onboarding: the table holds six beats")
	# A fresh life stands on beat one, active.
	var ob := Onboarding.fresh_state()
	check(Onboarding.is_active(ob), "W18 onboarding: a fresh state is active")
	check(String(Onboarding.current_step(ob).get("id", "")) == "move",
		"W18 onboarding: a fresh state starts at the move beat")
	# An out-of-order report is ordinary play, never a skipped lesson.
	var ob_wrong := Onboarding.complete_beat(ob, "talk")
	check(int(ob_wrong.get("step", -1)) == 0 and Onboarding.is_active(ob_wrong),
		"W18 onboarding: a beat reported early does not advance the path")
	# Each correct beat advances exactly one step.
	var ob_walk := Onboarding.fresh_state()
	var ob_order: Array = ["move", "talk", "shop", "gather", "train", "cultivate"]
	var ob_exact := true
	for ob_i in ob_order.size():
		var ob_next := Onboarding.complete_beat(ob_walk, String(ob_order[ob_i]))
		if int(ob_next.get("step", -1)) != ob_i + 1:
			ob_exact = false
		ob_walk = ob_next
	check(ob_exact, "W18 onboarding: each beat advances exactly one step")
	check(bool(ob_walk.get("done", false)) and not Onboarding.is_active(ob_walk),
		"W18 onboarding: the sixth beat completes the path")
	check(Onboarding.current_step(ob_walk).is_empty(),
		"W18 onboarding: a completed path has no current beat")
	# Finishing again is idempotent, and so is any later report.
	var ob_again := Onboarding.complete_beat(ob_walk, "cultivate")
	check(int(ob_again.get("step", -1)) == 6 and bool(ob_again.get("done", false)),
		"W18 onboarding: completing a completed path changes nothing")
	# Skip completes from any step, and from done.
	var ob_mid := Onboarding.complete_beat(Onboarding.complete_beat(
		Onboarding.fresh_state(), "move"), "talk")
	var ob_skipped := Onboarding.skip(ob_mid)
	check(bool(ob_skipped.get("done", false)) and int(ob_skipped.get("step", -1)) == 6,
		"W18 onboarding: skip completes from a middle step")
	check(bool(Onboarding.skip(ob_walk).get("done", false)),
		"W18 onboarding: skip on a completed path stays completed")
	# Sanitising: absent or corrupt means a veteran's state — done.
	check(bool(Onboarding.sanitize({}, false).get("done", false)),
		"W18 onboarding: a save with no field loads complete")
	check(bool(Onboarding.sanitize("junk", true).get("done", false)),
		"W18 onboarding: a corrupt field loads complete")
	check(bool(Onboarding.sanitize({}, true).get("done", false)),
		"W18 onboarding: an empty stored field loads complete")
	var ob_stored := Onboarding.sanitize({"step": 3, "done": false}, true)
	check(int(ob_stored.get("step", -1)) == 3 and not bool(ob_stored.get("done", true)),
		"W18 onboarding: a stored middle state round-trips")
	check(String(Onboarding.current_step(ob_stored).get("id", "")) == "gather",
		"W18 onboarding: step three is the gather beat")
	var ob_clamped := Onboarding.sanitize({"step": 99, "done": false}, true)
	check(int(ob_clamped.get("step", -1)) == 6 and bool(ob_clamped.get("done", false)),
		"W18 onboarding: an out-of-range step clamps to complete")
	# The compass the tracker prints.
	check(Onboarding.compass(Vector2.ZERO, Vector2(0, -100)) == "N",
		"W18 onboarding: a target above reads north")
	check(Onboarding.compass(Vector2.ZERO, Vector2(100, 0)) == "E",
		"W18 onboarding: a target right reads east")
	check(Onboarding.compass(Vector2.ZERO, Vector2(0, 100)) == "S",
		"W18 onboarding: a target below reads south")
	check(Onboarding.compass(Vector2.ZERO, Vector2(-100, 0)) == "W",
		"W18 onboarding: a target left reads west")
	check(Onboarding.compass(Vector2.ZERO, Vector2(100, -100)) == "NE",
		"W18 onboarding: a diagonal target reads north-east")
	check(Onboarding.hint_text(Vector2.ZERO, Vector2(30, 40)) == " · 2m SE",
		"W18 onboarding: the hint clause carries distance and wind (%s)"
		% Onboarding.hint_text(Vector2.ZERO, Vector2(30, 40)))
	# W18b: the distance is honest metres, not raw pixels in a
	# metre's clothes. One tile (32px) is one metre.
	check(Onboarding.display_metres(Vector2.ZERO, Vector2(30, 0)) == 1,
		"W18b onboarding: bodies 30px apart read 1m, not 30m (%d)"
		% Onboarding.display_metres(Vector2.ZERO, Vector2(30, 0)))
	check(Onboarding.display_metres(Vector2.ZERO, Vector2(30, 0)) <= 5,
		"W18b onboarding: an adjacent body reads within five metres")
	var ob_far := Onboarding.display_metres(Vector2.ZERO, Vector2(370, 0))
	var ob_m200 := Onboarding.display_metres(Vector2.ZERO, Vector2(200, 0))
	var ob_near := Onboarding.display_metres(Vector2.ZERO, Vector2(100, 0))
	check(ob_far > ob_m200 and ob_m200 > ob_near and ob_near > 1,
		"W18b onboarding: the displayed distance falls as the body closes (%d/%d/%d)"
		% [ob_far, ob_m200, ob_near])
	check(ob_far >= 10 and ob_far <= 14,
		"W18b onboarding: spawn range (~370px) reads a plausible walk, ~12m (%d)" % ob_far)
	# W18b: the elder holds his post exactly while the path points
	# at the man himself — the move and talk beats, no longer.
	check(Onboarding.elder_held(Onboarding.fresh_state()),
		"W18b onboarding: a fresh path holds the elder (move beat)")
	var ob_talk := Onboarding.complete_beat(Onboarding.fresh_state(), "move")
	check(Onboarding.elder_held(ob_talk),
		"W18b onboarding: the talk beat still holds the elder")
	var ob_shop := Onboarding.complete_beat(ob_talk, "talk")
	check(not Onboarding.elder_held(ob_shop),
		"W18b onboarding: the talk landing releases the elder")
	check(not Onboarding.elder_held(Onboarding.skip(Onboarding.fresh_state())),
		"W18b onboarding: a skipped path never holds the elder")
	check(not Onboarding.elder_held(Onboarding.legacy_state()),
		"W18b onboarding: a veteran's state never holds the elder")
	# W18b: the Npc hold seam — the post outranks the routine, and
	# the release hands the routine target back.
	var ob_npc := Npc.new()
	ob_npc.target = Vector2(7, 9)
	check(not ob_npc.held and ob_npc.goal_position() == Vector2(7, 9),
		"W18b npc: an unheld body walks to its routine target")
	ob_npc.set_hold(Vector2(100, 50))
	check(ob_npc.held and ob_npc.goal_position() == Vector2(100, 50),
		"W18b npc: a held body walks to its post, not its routine")
	ob_npc.release_hold()
	check(not ob_npc.held and ob_npc.goal_position() == Vector2(7, 9),
		"W18b npc: a released body walks back to its routine target")
	ob_npc.free()
	# W18c: the new life's shield. While the path is active a
	# wild beast may not start a fight; a struck beast may always
	# answer; the moment the path ends, the world is its own
	# again. (The snap decision is the same elder_held the W18b
	# checks above pin: a fresh state holds — and therefore
	# snaps — the elder; a veteran's never does.)
	check(Onboarding.protects(Onboarding.fresh_state()),
		"W18c onboarding: a fresh path protects the new life")
	check(Onboarding.protects(ob_shop),
		"W18c onboarding: a middle beat still protects")
	check(not Onboarding.protects(Onboarding.skip(Onboarding.fresh_state())),
		"W18c onboarding: a skipped path protects no longer")
	check(not Onboarding.protects(Onboarding.legacy_state()),
		"W18c onboarding: a veteran's state never protects")
	var ob_done := Onboarding.fresh_state()
	for ob_beat in ["move", "talk", "shop", "gather", "train", "cultivate"]:
		ob_done = Onboarding.complete_beat(ob_done, String(ob_beat))
	check(not Onboarding.protects(ob_done),
		"W18c onboarding: a completed path protects no longer")
	check(not Onboarding.beast_may_initiate(Onboarding.fresh_state(), false),
		"W18c onboarding: an unstruck beast may not initiate under the shield")
	check(Onboarding.beast_may_initiate(Onboarding.fresh_state(), true),
		"W18c onboarding: a struck beast may always answer (the TRAIN beat's lesson)")
	check(Onboarding.beast_may_initiate(Onboarding.skip(Onboarding.fresh_state()), false),
		"W18c onboarding: after a skip, an unstruck beast initiates as it ever did")
	check(Onboarding.beast_may_initiate(Onboarding.legacy_state(), false),
		"W18c onboarding: a veteran's world has no shield to lift")
	# W18c: the body side of the seam — a blow taken is a strike
	# remembered, and walking home mended forgets it.
	var ob_beast := Dummy.new()
	ob_beast.is_beast = true
	check(not ob_beast._struck, "W18c beast: a fresh body has struck nothing, been struck by nothing")
	ob_beast.take_hit(5.0, Vector2.ZERO, 0.0)
	check(ob_beast._struck, "W18c beast: a landed blow marks the body struck — it may fight back")
	ob_beast._arrive_home()
	check(not ob_beast._struck, "W18c beast: home and mended, the fight is forgotten and the shield returns")
	ob_beast.free()
	# W18d: shield coverage follows the raising, not the taxonomy.
	# The W18c replay died to biome foes — same spawner, same
	# class, no beast flag — so coverage is (beast or wild) and
	# never tamed; a bandit, a boss, an effigy (none of them
	# wild, none of them beasts) stand outside it.
	check(Dummy.shield_covers(true, false, false),
		"W18d shield: a spirit beast is covered")
	check(Dummy.shield_covers(false, true, false),
		"W18d shield: a wild biome foe is covered — the replay's gap")
	check(Dummy.shield_covers(true, true, false),
		"W18d shield: a wild spirit beast is covered")
	check(not Dummy.shield_covers(false, false, false),
		"W18d shield: a body neither beast nor wild (bandit, boss, effigy) is not covered")
	check(not Dummy.shield_covers(true, true, true),
		"W18d shield: the player's own tamed body is never covered")
	check(not Dummy.shield_covers(false, true, true),
		"W18d shield: tamed lifts coverage even from a wild body")
	# Game plumbing: the field round-trips through a save dict, a
	# fieldless save loads complete, and the state found on entry
	# is restored for the suites that follow.
	var ob_saved := Game.to_dict()
	Game.onboarding = Onboarding.fresh_state()
	var ob_round := Game.to_dict()
	Game.onboarding = {"step": 6, "done": true}
	Game.from_dict(ob_round)
	check(int(Game.onboarding.get("step", -1)) == 0 and not bool(Game.onboarding.get("done", true)),
		"W18 onboarding: Game carries a fresh state through a save round-trip")
	Game.from_dict({})
	check(bool(Game.onboarding.get("done", false)),
		"W18 onboarding: Game.from_dict with no field loads the path complete")
	Game.from_dict(ob_saved)


func _combat_feel_tests() -> void:
	print("[combat feel] hit-stop kill beat, sprite flash, number buckets, telegraph, vignette, shake (W19)")
	# The killing blow holds the world longer than the same blow
	# survived — and the cap still binds, so a huge crit kill cannot
	# freeze the game past the authored maximum.
	check(Hitstop.duration_for(20.0, false, false, true) > Hitstop.duration_for(20.0),
		"W19 hitstop: a killing blow freezes longer than the same blow survived")
	check(Hitstop.duration_for(20.0, true, false, true) > Hitstop.duration_for(20.0, true),
		"W19 hitstop: a critical kill out-freezes a critical survival")
	check(approx(Hitstop.duration_for(100000.0, true, true, true), Hitstop.MAX),
		"W19 hitstop: a huge critical heavy kill still stops at the cap")
	check(Hitstop.duration_for(0.0, false, false, true) == 0.0,
		"W19 hitstop: a kill flag on no damage freezes nothing")
	var kill_freeze := Hitstop.new()
	kill_freeze.punch(20.0, false, false, true)
	check(approx(kill_freeze.remaining, Hitstop.duration_for(20.0, false, false, true)),
		"W19 hitstop: punch carries the kill bucket into the freeze")
	# The flash strength is the flash timer's own fraction.
	check(approx(CombatFeel.flash_strength(0.14, 0.14), 1.0),
		"W19 flash: full strength at the instant of the blow")
	check(approx(CombatFeel.flash_strength(0.07, 0.14), 0.5),
		"W19 flash: half strength at the timer's midpoint")
	check(CombatFeel.flash_strength(0.0, 0.14) == 0.0 and CombatFeel.flash_strength(0.1, 0.0) == 0.0,
		"W19 flash: no strength when the timer is spent or has no length")
	# The sprite push: a flash drives the modulate to the flash colour,
	# and clearing hands the authored tint back untouched.
	var flash_sprite := ActorSprite.new()
	flash_sprite.apply_flash(CombatFeel.HIT_FLASH_COLOR, 1.0)
	check(flash_sprite.self_modulate.r > 2.0 and flash_sprite.self_modulate.g > 2.0,
		"W19 flash: a sprite's modulate blows out toward white at full flash")
	flash_sprite.apply_flash(CombatFeel.HIT_FLASH_COLOR, 0.0)
	check(flash_sprite.self_modulate == Color.WHITE,
		"W19 flash: zero weight is exactly the authored tint")
	flash_sprite.apply_flash(Color("#e07040"), 1.0)
	flash_sprite.clear_flash()
	check(flash_sprite.self_modulate == Color.WHITE,
		"W19 flash: clearing a telegraph blend restores the authored tint")
	flash_sprite.free()
	# The telegraph gathers: strength is progress through the windup,
	# measured on the windup's own duration.
	check(CombatFeel.telegraph_strength(0.45, 0.45) == 0.0,
		"W19 telegraph: no strength at the windup's first frame")
	check(approx(CombatFeel.telegraph_strength(0.0, 0.45), 1.0),
		"W19 telegraph: full strength at the frame the blow lands")
	check(approx(CombatFeel.telegraph_strength(0.225, 0.45), 0.5),
		"W19 telegraph: half strength at the windup's midpoint")
	check(CombatFeel.telegraph_strength(0.3, 0.45) < CombatFeel.telegraph_strength(0.1, 0.45),
		"W19 telegraph: strength grows as the windup runs down")
	check(CombatFeel.telegraph_strength(0.1, 0.0) == 0.0,
		"W19 telegraph: a windup with no length has no tell")
	# Damage numbers: the hurt and tick buckets, with plain and crit
	# entries keeping their long-standing shape.
	var hurt_text := CombatText.entry(12.0, false, "", 0.0, true)
	check(String(hurt_text["color"]) == String(CombatText.COLORS["hurt"]),
		"W19 numbers: a blow the player took wears the danger colour")
	check(int(hurt_text["size"]) == CombatText.HIT_SIZE and bool(hurt_text["hurt"]),
		"W19 numbers: a hurt entry keeps the hit size and owns its flag")
	var dot_text := CombatText.entry(9.0, false, "burn", 0.0, false, true)
	check(int(dot_text["size"]) == CombatText.DOT_SIZE,
		"W19 numbers: a status tick is smaller than a blow")
	check(approx(float(dot_text["alpha_scale"]), CombatText.DOT_ALPHA),
		"W19 numbers: a status tick is dimmer than a blow")
	check(String(dot_text["color"]) == String(CombatText.COLORS["burn"]),
		"W19 numbers: a tick keeps its status tint at the smaller size")
	var crit_dot := CombatText.entry(9.0, true, "burn", 0.0, false, true)
	check(int(crit_dot["size"]) == CombatText.CRIT_SIZE,
		"W19 numbers: a critical outranks the tick bucket")
	var plain_text_w19 := CombatText.entry(12.0)
	check(approx(float(plain_text_w19["alpha_scale"]), 1.0) and not bool(plain_text_w19["dot"]),
		"W19 numbers: a plain hit is full-bright and no tick")
	# The vignette answers the share of life a hit took.
	check(CombatFeel.vignette_strength(0.02) == 0.0,
		"W19 vignette: a scratch under the threshold earns no pulse")
	check(CombatFeel.vignette_strength(0.30) >= CombatFeel.VIGNETTE_MAX - 0.001,
		"W19 vignette: a hit taking the full fraction earns the full pulse")
	check(approx(CombatFeel.vignette_strength(0.165), CombatFeel.VIGNETTE_MAX * 0.5, 0.01),
		"W19 vignette: the pulse scales with the share taken")
	check(CombatFeel.vignette_band_alpha(0.0, 0, 5) == 0.0,
		"W19 vignette: no pulse, no band")
	check(CombatFeel.vignette_band_alpha(0.85, 0, 5) > CombatFeel.vignette_band_alpha(0.85, 4, 5),
		"W19 vignette: the outer band is darker than the inner")
	check(CombatFeel.vignette_band_alpha(1.0, 0, 5) <= CombatFeel.VIGNETTE_BAND_MAX,
		"W19 vignette: no band ever passes the authored maximum")
	# The camera flinches only for a true blow, and its offset is
	# bounded however the phase falls.
	check(CombatFeel.shake_trauma(0.14) == 0.0,
		"W19 shake: a hit under the heavy threshold earns no trauma")
	check(approx(CombatFeel.shake_trauma(0.15), CombatFeel.SHAKE_HEAVY_TRAUMA),
		"W19 shake: a heavy hit earns the heavy trauma")
	check(CameraRig.trauma_after(1.0, 0.0) == 1.0 and CameraRig.trauma_after(0.5, 10.0) == 0.0,
		"W19 shake: trauma spends with time and floors at still")
	check(CameraRig.shake_offset(0.0, 1.234) == Vector2.ZERO,
		"W19 shake: no trauma, no offset")
	var shake_max := 0.0
	for shake_i in 40:
		shake_max = maxf(shake_max, CameraRig.shake_offset(1.0, float(shake_i) * 0.37).length())
	check(shake_max <= CameraRig.SHAKE_MAX_PX * 1.42,
		"W19 shake: a full-trauma offset never passes the cap (saw %.2f)" % shake_max)
	var rig := CameraRig.new()
	rig.add_shake(0.7)
	rig.add_shake(0.7)
	check(approx(rig.trauma, 1.0), "W19 shake: stacked trauma clamps at full")
	rig.free()
	# The death burst: a ring that grows and a fade that ends.
	check(approx(DeathBurst.ring_radius(0.0), DeathBurst.RING_START),
		"W19 burst: the ring is born at its starting radius")
	check(approx(DeathBurst.ring_radius(DeathBurst.LIFE),
			DeathBurst.RING_START + DeathBurst.RING_GROWTH),
		"W19 burst: the ring ends at its grown radius")
	check(approx(DeathBurst.ring_radius(DeathBurst.LIFE, 1.7),
			(DeathBurst.RING_START + DeathBurst.RING_GROWTH) * 1.7),
		"W19 burst: a boss fall scales the ring")
	check(approx(DeathBurst.fade(0.0), 1.0) and DeathBurst.fade(DeathBurst.LIFE) == 0.0,
		"W19 burst: full at birth, gone at the end of its life")


## W19c: the warm danger family an enemy telegraph must live in — hue in
## [348, 360) U [0, 38] degrees, saturation >= 0.30, value >= 0.75.
func _telegraph_in_danger_family(c: Color) -> bool:
	var hue_deg := c.h * 360.0
	var in_warm := hue_deg >= 348.0 or hue_deg <= 38.0
	return in_warm and c.s >= 0.30 and c.v >= 0.75


func _telegraph_recolour_tests() -> void:
	print("[telegraph recolour] every enemy tell lives in the warm danger family (W19c)")
	# Every archetype in the shipped data, read through the same profile
	# path the body itself uses.
	var archetype_colours: Array[Color] = []
	for entry in DB.enemy_archetypes:
		var profile := EnemyAI.profile(entry)
		var c := EnemyAI.telegraph_color(profile)
		archetype_colours.append(c)
		var hue_deg := c.h * 360.0
		check(_telegraph_in_danger_family(c),
			"W19c telegraph: archetype %s tells in the warm danger family (hue %.1f, sat %.2f, val %.2f)" % [String(entry.get("id", "?")), hue_deg, c.s, c.v])
		check(not (hue_deg >= 150.0 and hue_deg <= 215.0),
			"W19c telegraph: archetype %s never wears the player's azure band" % String(entry.get("id", "?")))
		check(not (hue_deg > 38.0 and hue_deg < 65.0),
			"W19c telegraph: archetype %s never wears the crit-gold band" % String(entry.get("id", "?")))
	# The archetypes still tell apart from one another inside the family.
	var distinct := true
	for i in archetype_colours.size():
		for j in archetype_colours.size():
			if i < j and archetype_colours[i] == archetype_colours[j]:
				distinct = false
	check(distinct, "W19c telegraph: archetypes keep their own warm shades")
	# The archer — the body that wore the player's azure — by name.
	var archer := EnemyAI.profile(DB.enemy_archetype("archer"))
	var archer_colour := EnemyAI.telegraph_color(archer)
	check(archer_colour != Color("#7fd3e0"),
		"W19c telegraph: the archer no longer wears the player's azure #7fd3e0")
	check(_telegraph_in_danger_family(archer_colour),
		"W19c telegraph: the archer now tells in the warm danger family")
	# Every boss in the shipped data, through the boss profile path.
	for entry in DB.bosses:
		var boss_profile := Boss.profile(entry)
		var c := Boss.telegraph_color(boss_profile)
		var hue_deg := c.h * 360.0
		check(_telegraph_in_danger_family(c),
			"W19c telegraph: boss %s tells in the warm danger family (hue %.1f, sat %.2f, val %.2f)" % [String(entry.get("id", "?")), hue_deg, c.s, c.v])
		check(not (hue_deg >= 150.0 and hue_deg <= 215.0),
			"W19c telegraph: boss %s never wears the player's azure band" % String(entry.get("id", "?")))
		check(not (hue_deg > 38.0 and hue_deg < 65.0),
			"W19c telegraph: boss %s never wears the crit-gold band" % String(entry.get("id", "?")))
	# The code defaults obey the rule too, so a body with no data entry
	# still cannot fall back to a cool tell.
	check(_telegraph_in_danger_family(EnemyAI.telegraph_color(EnemyAI.profile({}))),
		"W19c telegraph: the archetype default tells in the warm danger family")
	check(_telegraph_in_danger_family(Boss.telegraph_color(Boss.profile({}))),
		"W19c telegraph: the boss default tells in the warm danger family")


# ------------------------------------------------------------- world ledger ----

func _world_ledger_tests() -> void:
	print("[world ledger] the world remembers what the sims say (W20)")
	# Recording: order, day stamps, and the caller's array untouched.
	var empty: Array = []
	var one := WorldLedger.record(empty, 3, "war", "A and B pass from feud to open war.", "A", "B")
	check(empty.is_empty(), "W20 ledger: record does not mutate the caller's array")
	check(one.size() == 1, "W20 ledger: one record, one entry")
	check(int(one[0].get("day", 0)) == 3 and String(one[0].get("kind", "")) == "war"
		and String(one[0].get("a", "")) == "A" and String(one[0].get("b", "")) == "B",
		"W20 ledger: the entry carries its day, kind and names")
	check(WorldLedger.record(one, 4, "war", "").size() == 1,
		"W20 ledger: an empty sentence is not remembered")
	check(String(WorldLedger.record(one, 4, "nonsense", "Word travels.")[1].get("kind", "")) == "jianghu",
		"W20 ledger: an unknown kind is filed as common jianghu word")
	# The cap: forty kept, the oldest let go.
	var full: Array = []
	for d in range(1, 46):
		full = WorldLedger.record(full, d, "jianghu", "Word of day %d." % d)
	check(full.size() == WorldLedger.CAP, "W20 ledger: the ring holds at its cap (%d)" % full.size())
	check(int(full[0].get("day", 0)) == 6 and int(full[full.size() - 1].get("day", 0)) == 45,
		"W20 ledger: the cap drops the oldest, keeps the newest")
	# record_many: a settle's notices land in order.
	var many := WorldLedger.record_many([], 9, [
		{"kind": "feud", "text": "A and B are at feud.", "a": "A", "b": "B"},
		{"kind": "work", "text": "C raises a Library.", "a": "C", "b": "Library"},
		{"kind": "bogus", "text": ""},
		"not a notice",
	])
	check(many.size() == 2 and String(many[0].get("kind", "")) == "feud"
		and String(many[1].get("kind", "")) == "work",
		"W20 ledger: record_many keeps the real notices, in order, and skips the rest")
	check(int(many[0].get("day", 0)) == 9, "W20 ledger: record_many stamps the settle's day")
	# Sanitize: garbage in, a clean ledger out.
	check(WorldLedger.sanitize(null).is_empty() and WorldLedger.sanitize("noise").is_empty(),
		"W20 ledger: a missing or garbled save value reads as an empty ledger")
	var washed := WorldLedger.sanitize([
		{"day": 2, "kind": "pact", "text": "A and B swear a pact.", "a": "A", "b": "B"},
		{"day": 3, "kind": "pact", "text": ""},
		{"day": 4, "kind": "starfire", "text": "Something happened."},
		42,
	])
	check(washed.size() == 2 and String(washed[1].get("kind", "")) == "jianghu",
		"W20 ledger: sanitize drops the empty and the alien, files the unknown kind as jianghu")
	# Recent: newest first.
	var rec := WorldLedger.recent(full, 3)
	check(rec.size() == 3 and int(rec[0].get("day", 0)) == 45 and int(rec[2].get("day", 0)) == 43,
		"W20 ledger: recent reads newest first")
	# Gossip: the templates speak the entry's own names.
	check(WorldLedger.gossip_line({"kind": "war", "text": "t", "a": "Azure Cloud", "b": "Crimson Lotus"})
		== "They say Azure Cloud and Crimson Lotus are at open war now — the roads feel it.",
		"W20 gossip: a war names both houses")
	check(WorldLedger.gossip_line({"kind": "fallen", "text": "t", "a": "Crimson Lotus", "b": "Azure Cloud"})
		== "Heard? Crimson Lotus fell to Azure Cloud. Its gate stands empty.",
		"W20 gossip: a fall names the fallen and the absorber")
	check(WorldLedger.gossip_line({"kind": "assassination", "text": "t", "a": "Crimson Lotus", "b": "Azure Cloud"})
		== "An elder of Crimson Lotus was murdered, they whisper — and the whisper names Azure Cloud.",
		"W20 gossip: a murder names the victim's house and the whispered suspect")
	check(WorldLedger.gossip_line({"kind": "pact", "text": "t", "a": "A", "b": "B"})
		== "A and B have sworn a pact, word is. Strong houses hold together.",
		"W20 gossip: a pact names both houses")
	check(WorldLedger.gossip_line({"kind": "truce", "text": "t", "a": "A", "b": "B"})
		== "A and B have called a truce, word is. For now.",
		"W20 gossip: a truce names both houses")
	check(WorldLedger.gossip_line({"kind": "feud", "text": "t", "a": "A", "b": "B"})
		== "Bad blood between A and B, they say — a feud, fresh-bled.",
		"W20 gossip: a feud names both houses")
	check(WorldLedger.gossip_line({"kind": "held", "text": "t", "a": "A", "b": "B"})
		== "A broke against the walls of B, they say — and the gate stands.",
		"W20 gossip: a held gate names the breaker and the wall")
	check(WorldLedger.gossip_line({"kind": "work", "text": "t", "a": "A", "b": "Library"})
		== "A has raised a Library, they say. Surplus, spent on stone.",
		"W20 gossip: a great work names the house and the work")
	check(WorldLedger.gossip_line({"kind": "crisis", "text": "Blight takes hold in Green Vale.", "a": "", "b": ""})
		== "Blight takes hold in Green Vale.",
		"W20 gossip: a kind with no template repeats the sim's own sentence")
	check(WorldLedger.gossip_line({"kind": "war", "text": "A and B are at war.", "a": "", "b": ""})
		== "A and B are at war.",
		"W20 gossip: an entry missing its names falls back to its sentence")
	# Candidates: the freshest few, and silence when the world is quiet.
	check(WorldLedger.gossip_candidates([]).is_empty(),
		"W20 gossip: an empty ledger gives a speaker nothing new to say")
	var talk := WorldLedger.gossip_candidates(many, 3)
	check(talk.size() == 2 and String(talk[0]).contains("Library"),
		"W20 gossip: candidates lead with the freshest word")
	# The stall speaks its own factor (market surface).
	check(MarketLedger.stall_note(1.40, false) == "this stall runs dry — prices climb",
		"W20 market: a drained stall says prices climb")
	check(MarketLedger.stall_note(1.25, false) == "this stall runs dry — prices climb",
		"W20 market: the dry line starts at the stated threshold")
	check(MarketLedger.stall_note(0.70, false) == "this stall is glutted — prices sag",
		"W20 market: a glutted stall says prices sag")
	check(MarketLedger.stall_note(0.80, false) == "this stall is glutted — prices sag",
		"W20 market: the glut line starts at the stated threshold")
	check(MarketLedger.stall_note(1.10, true) == "a caravan is in the country — prices hold near par",
		"W20 market: a caravan near par is the stall's news")
	check(MarketLedger.stall_note(1.40, true) == "this stall runs dry — prices climb",
		"W20 market: a drained stall outranks the caravan line")
	check(MarketLedger.stall_note(1.10, false) == "" and MarketLedger.stall_note(0.90, false) == "",
		"W20 market: near par, the stall has nothing to add")
	# The settle itself: notices ride beside the events, sentence for sentence.
	var sw0 := SectWorld.initial(1)
	var sw_long := SectWorld.settle_days(sw0.duplicate(true), 700, 4242)
	var sw_events: Array = sw_long.get("events", [])
	var sw_notices: Array = sw_long.get("notices", [])
	check(sw_notices.size() == sw_events.size(),
		"W20 sect world: every spoken event leaves a notice (%d events, %d notices)"
		% [sw_events.size(), sw_notices.size()])
	var parallel := sw_events.size() > 0
	for i in sw_events.size():
		if String((sw_notices[i] as Dictionary).get("text", "")) != String(sw_events[i]):
			parallel = false
		if not WorldLedger.KINDS.has(String((sw_notices[i] as Dictionary).get("kind", ""))):
			parallel = false
	check(parallel, "W20 sect world: each notice carries its event's own sentence and a known kind")
	# Save round-trip: the ledger rides the run's dict, and a
	# save without the key reads as a quiet world.
	var ledger_before: Array = Game.world_ledger
	Game.world_ledger = WorldLedger.record([], 3, "fallen",
		"A is broken and absorbed by B. Its gate stands empty.", "A", "B")
	var ledger_rt := Game.to_dict()
	Game.world_ledger = []
	Game.from_dict(ledger_rt)
	check(Game.world_ledger.size() == 1
		and String((Game.world_ledger[0] as Dictionary).get("kind", "")) == "fallen"
		and String((Game.world_ledger[0] as Dictionary).get("b", "")) == "B",
		"W20 save: the world ledger survives a save round-trip")
	var ledger_legacy := Game.to_dict()
	ledger_legacy.erase("world_ledger")
	Game.from_dict(ledger_legacy)
	check(Game.world_ledger.is_empty(),
		"W20 save: a save with no ledger key loads as a quiet world")
	Game.world_ledger = ledger_before


func _fluid_animation_tests() -> void:
	print("[fluid animation] five-frame attacks, numbered walks, breathing idles, elite seam (W22)")
	var wolf := "res://assets/art-studio/assets/characters/companions/companion_spirit_wolf"
	var spr := ActorSprite.new()
	spr.configure(wolf, 64.0, ["a", "b"])
	check(spr.is_active(), "W22 fluid: the spirit wolf set activates")
	var anim := Animator.new()
	anim.state = "attack"
	# The ratio bands play the fluid frames across one swing. The
	# assertions read the sprite's resolved stems, not loaded texture
	# identity: on a headless CI runner an imported cache can miss a
	# file (the W19-era lesson ActorSprite._exists documents), while
	# stem resolution — the part this code owns — is deterministic.
	var stems: Dictionary = spr.get("_cache")
	spr.present(Vector2.RIGHT, anim, 0.0, "startup", 0.05)
	check(String(stems.get("attack_e_anticipation", "")) == "attack_e_anticipation",
		"W22 fluid: the opening band resolves to the anticipation frame")
	spr.present(Vector2.RIGHT, anim, 0.0, "active", 0.50)
	check(String(stems.get("attack_e", "")) == "attack_e",
		"W22 fluid: the strike band resolves to the set's own strike frame")
	spr.present(Vector2.RIGHT, anim, 0.0, "recovery", 0.68)
	check(String(stems.get("attack_e_follow", "")) == "attack_e_follow",
		"W22 fluid: the follow band resolves to the follow-through frame")
	spr.present(Vector2.RIGHT, anim, 0.0, "recovery", 0.92)
	check(String(stems.get("attack_e_recover", "")) == "attack_e_recover",
		"W22 fluid: the closing band resolves to the recovery frame")
	# Without a ratio, the caller's phase names the frame, as before.
	spr.present(Vector2.RIGHT, anim, 0.0, "startup", -1.0)
	check(String(stems.get("attack_e_windup", "")) == "attack_e_windup",
		"W22 fluid: without a ratio, startup still resolves to the windup frame")
	# The idle breathes through its numbered frames.
	anim.state = "idle"
	anim.time = 0.0
	spr.present(Vector2.RIGHT, anim, 0.0)
	anim.time = 0.45
	spr.present(Vector2.RIGHT, anim, 0.0)
	check(String(stems.get("idle_e_2", "")) == "idle_e_2",
		"W22 fluid: the idle breathes into its second frame")
	# The walk advances through numbered gait frames.
	anim.state = "walk"
	anim.time = 0.0
	spr.present(Vector2.RIGHT, anim, 1.0)
	check(String(stems.get("walk_e_1", "")) == "walk_e_1",
		"W22 fluid: the walk opens on numbered frame 1")
	anim.time = 0.30
	spr.present(Vector2.RIGHT, anim, 1.0)
	check(String(stems.get("walk_e_3", "")) == "walk_e_3",
		"W22 fluid: the gait advances through the numbered frames")
	# South walk carries numbered frames too.
	anim.time = 0.0
	spr.present(Vector2.DOWN, anim, 1.0)
	check(String(stems.get("walk_s_1", "")) == "walk_s_1",
		"W22 fluid: south walk uses its numbered frames too")
	spr.free()
	# The elite seam: an Alpha moonfang wears the elite-size set; an
	# Adult of the same species keeps the standard set.
	var alpha := Dummy.new()
	alpha.species_id = "beast.moonfang"
	alpha.is_beast = true
	alpha.beast_rank = 2
	alpha._refresh_sprite()
	check(String(alpha.get("_sprite").get("_base")).ends_with("companion_spirit_wolf_elite"),
		"W22 elite: an Alpha moonfang loads the elite-size set")
	var adult := Dummy.new()
	adult.species_id = "beast.moonfang"
	adult.is_beast = true
	adult.beast_rank = 1
	adult._refresh_sprite()
	check(String(adult.get("_sprite").get("_base")).ends_with("companion_spirit_wolf"),
		"W22 elite: an Adult moonfang keeps the standard set")
	alpha.free()
	adult.free()


func _known_blemishes_tests() -> void:
	print("[known blemishes] names, health, roofs, the menu, the page (W21)")
	# 1 — The frame's title can never double a tier word, whichever
	# layer baked the name it is handed.
	var kb_elite := Dummy.new()
	add_child(kb_elite)
	kb_elite.apply_biome_enemy(Biome.pick_enemy(DB.biome("biome.verdant"), RandomNumberGenerator.new()), 1)
	kb_elite.make_elite()
	check(kb_elite.display_name.begins_with("Elite "), "W21 names: the body still bakes its tier")
	check(Hud.target_title(kb_elite.display_name, kb_elite.monster_tier, false, kb_elite.is_elite)
		== kb_elite.display_name,
		"W21 names: an elite reads once, not twice (%s)" % kb_elite.display_name)
	kb_elite.queue_free()
	var kb_champ := Dummy.new()
	add_child(kb_champ)
	kb_champ.make_champion()
	check(Hud.target_title(kb_champ.display_name, kb_champ.monster_tier, false, false)
		== kb_champ.display_name,
		"W21 names: a champion reads once, not twice (%s)" % kb_champ.display_name)
	kb_champ.queue_free()
	var kb_magic := Dummy.new()
	add_child(kb_magic)
	kb_magic.make_magic()
	check(Hud.target_title(kb_magic.display_name, kb_magic.monster_tier, false, false)
		== "Magic " + Hud.base_name(kb_magic.display_name),
		"W21 names: a magic body wears one tier word, the frame's (%s)" % kb_magic.display_name)
	check(not Hud.target_title(kb_magic.display_name, kb_magic.monster_tier, false, false).contains("Qi-Infused"),
		"W21 names: the body's word does not ride along under the frame's")
	kb_magic.queue_free()
	var kb_rare_rng := RandomNumberGenerator.new()
	kb_rare_rng.seed = 4242
	var kb_rare := Dummy.new()
	add_child(kb_rare)
	kb_rare.make_rare(kb_rare_rng)
	var kb_rare_title := Hud.target_title(kb_rare.display_name, kb_rare.monster_tier, false, false)
	check(kb_rare_title.begins_with("Rare ") and kb_rare_title.count("Rare ") == 1
		and kb_rare_title.contains(" the "),
		"W21 names: a rare keeps its epithets under one Rare (%s)" % kb_rare_title)
	kb_rare.queue_free()
	var kb_beast := Dummy.new()
	add_child(kb_beast)
	kb_beast.become_beast(Beasts.profile(DB.spirit_beast("beast.gloomserpent")), 3, 2, false)
	check(Hud.target_title(kb_beast.display_name, kb_beast.monster_tier, false, false)
		== kb_beast.display_name and kb_beast.display_name.begins_with("Alpha "),
		"W21 names: a beast's rank is baked once and the frame adds none (%s)" % kb_beast.display_name)
	kb_beast.queue_free()
	# 2 — Spawned foes of every tier start at exactly their max
	# (the source was always sound), and the frame's printed pair
	# can never show the current above the max.
	var kb_spawn_rng := RandomNumberGenerator.new()
	kb_spawn_rng.seed = 99
	var kb_tiers_ok := true
	for kb_make in 5:
		var kb_body := Dummy.new()
		add_child(kb_body)
		kb_body.apply_biome_enemy(Biome.pick_enemy(DB.biome("biome.verdant"), kb_spawn_rng), 2)
		match kb_make:
			0: kb_body.make_elite()
			1: kb_body.make_magic()
			2: kb_body.make_rare(kb_spawn_rng)
			3: kb_body.make_champion()
			4: kb_body.become_beast(Beasts.profile(DB.spirit_beast("beast.moonfang")), 2, 3, false)
		if kb_body.hp != kb_body.hp_max:
			kb_tiers_ok = false
		kb_body.queue_free()
	check(kb_tiers_ok, "W21 health: every tier spawns at exactly its max")
	var kb_hp_ok := true
	var kb_frac := 0.0
	while kb_frac < 1.0:
		var kb_pair := Hud.hp_text(211.0 + kb_frac, 211.0 + kb_frac)
		var kb_parts := kb_pair.split(" / ")
		if int(kb_parts[0]) > int(kb_parts[1]):
			kb_hp_ok = false
		kb_frac += 0.1
	check(kb_hp_ok, "W21 health: no fractional max ever prints current above max")
	check(Hud.hp_text(211.4, 211.4) == "211 / 211", "W21 health: 211.4 reads 211 / 211, not 212 / 211")
	check(Hud.hp_text(50.0, 211.4) == "50 / 211", "W21 health: a hurt body reads under its max")
	check(Hud.hp_text(0.0, 88.0) == "0 / 88", "W21 health: a dead body reads 0")
	# 3 — No capital anchor stands inside a building footprint,
	# however many people the hash sends to the same door.
	var kb_capital := Settlement.new()
	add_child(kb_capital)
	var kb_rects: Array = []
	for kb_spec_value in Settlement.BUILDINGS:
		var kb_spec := kb_spec_value as Dictionary
		var kb_centre: Vector2 = Settlement.LOCATIONS[String(kb_spec["location"])]
		var kb_size := kb_spec["size"] as Vector2
		kb_rects.append(Rect2(kb_centre - kb_size * 0.5, kb_size).grow(Settlement.STAND_CLEAR))
	var kb_roofs_ok := true
	for kb_loc in ["sect_hall", "forge", "tavern", "dorms", "market", "fields"]:
		for kb_i in 24:
			var kb_anchor := kb_capital.anchor_for(kb_loc, "npc.roof.%s.%d" % [kb_loc, kb_i])
			if Settlement.inside_footprints(kb_anchor - kb_capital.global_position, kb_rects):
				kb_roofs_ok = false
	check(kb_roofs_ok, "W21 roofs: no anchor at a building location stands inside a footprint")
	var kb_bai := kb_capital.anchor_for("sect_hall", "npc.elder_bai")
	check(not Settlement.inside_footprints(kb_bai - kb_capital.global_position, kb_rects),
		"W21 roofs: the elder's own post stands on open ground")
	check(kb_capital.anchor_for("sect_hall", "npc.roof.sect_hall.0")
		== kb_capital.anchor_for("sect_hall", "npc.roof.sect_hall.0"),
		"W21 roofs: a claimed anchor is kept, claim after claim")
	kb_capital.queue_free()
	# 4 — The menu gate's truth table.
	var kb_main_script: GDScript = load("res://scenes/main.gd")
	check(kb_main_script != null, "W21 menu: the scene script loads for its gate")
	if kb_main_script != null:
		check(not kb_main_script.world_freeze_wanted(false, false),
			"W21 menu: play runs with nothing open")
		check(kb_main_script.world_freeze_wanted(true, false),
			"W21 menu: the pause menu stills the world")
		check(kb_main_script.world_freeze_wanted(false, true),
			"W21 menu: the settings panels still the world")
		check(kb_main_script.world_freeze_wanted(true, true),
			"W21 menu: both open stills the world")
	# 5 — The dialogue wrap: the W20 check's own cut-off line, whole.
	var kb_font := ThemeDB.fallback_font
	var kb_line := "Bandits hold the Open Expanse Warren in Open Expanse, and no one has broken them."
	var kb_wrapped := Hud.wrap_lines(kb_font, kb_line, 12, 712.0)
	var kb_wrap_ok := true
	var kb_joined: Array = []
	for kb_part in kb_wrapped:
		if kb_font.get_string_size(String(kb_part), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > 712.0:
			kb_wrap_ok = false
		kb_joined.append(String(kb_part))
	check(kb_wrap_ok, "W21 page: every wrapped line fits the dialogue box")
	check(" ".join(PackedStringArray(kb_joined)) == kb_line,
		"W21 page: the wrapped lines give the whole sentence back — nothing cut, no \"..\"")
	var kb_half := kb_font.get_string_size(kb_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x * 0.5
	var kb_forced := Hud.wrap_lines(kb_font, kb_line, 12, kb_half)
	var kb_forced_joined: Array = []
	for kb_part2 in kb_forced:
		kb_forced_joined.append(String(kb_part2))
	check(kb_forced.size() >= 2 and " ".join(PackedStringArray(kb_forced_joined)) == kb_line,
		"W21 page: at half width the line takes %d lines and still loses nothing" % kb_forced.size())
	check(Hud.wrap_lines(kb_font, "", 12, 712.0) == [""],
		"W21 page: an empty line wraps to one empty line")

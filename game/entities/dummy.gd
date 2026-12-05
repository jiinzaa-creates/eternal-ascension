class_name Dummy
extends CharacterBody2D
## A hostile cultivator: the game's enemy body.
##
## It is not "dumb" any more. `EnemyAI` decides, from pure rules, whether this
## body is patrolling, chasing, circling for a turn, winding up, backing off,
## fleeing or walking home; this node owns the timers, the node and the blow.
## A body that is not `aggressive` (the training dummy every test uses, and the
## sparring partners in the settlement) keeps the old behaviour: it stands still
## and only strikes when something calls `_release_attack`.
##
## The blow itself is unchanged from M30: wind up, then one `Combat` hitbox
## resolved against the player with the same poise, stagger and knockback rules
## the player lives by. A parry still spoils the wind-up.

const RADIUS := 13.0
## How far a body looks for allies already committed to a blow.
const GROUP_RADIUS := 320.0
## Seconds a patrolling body pauses at each leg's end.
const PATROL_PAUSE := 1.6

var hp := 70.0
var hp_max := 70.0
## Shared guard meter: the same rules the player lives by.
var poise := Poise.new(40.0)
## Poise this body's blow carries, and how hard it throws the target.
var strike_poise := 10.0
var knockback := 150.0
var ilvl := 1
var speed := 60.0
var damage := 7.0
## Physical armour. Without it, penetration would have nothing to pierce.
var armor_value := 0.0
## False keeps a body inert: the training dummy, and every scenario test.
var aggressive := true
var display_name := "Cultivator Dummy"
var body_color := Color("#a85050")

## Behaviour archetype (`brawler`, `skirmisher`, `sentinel`, `archer`) and the
## complete profile derived from `data/enemy_archetypes.json`.
var archetype := "brawler"
var profile: Dictionary = {}
## True for a spirit beast. The species id names the core it leaves behind.
var is_beast := false
var species_id := ""
## True only for bodies the overworld's wild spawners raised (W5):
## their deaths press the region's population in the ecology.
var wild_body := false
## True for a boss: phases, a wider body and a reward paid once.
var is_boss := false
var boss_id := ""
var boss_entry: Dictionary = {}
var boss_phase := 0
## Boss multipliers are applied when the numbers are derived, never compounded
## into the live stats, so switching phase cannot stack.
var boss_hp_mult := 1.0
var boss_damage_mult := 1.0
var boss_poise_mult := 1.0
## An elite is a rank on a wild humanoid, not a species: a heavier body, a
## heavier blow, a gold ring and its own loot table. Multipliers are applied in
## `_recompute_stats()` like the boss ones, never compounded into live numbers.
var is_elite := false
var elite_hp_mult := 1.0
var elite_damage_mult := 1.0
var elite_poise_mult := 1.0
## The monster tier ladder (Itemization Phase D): normal, magic, elite,
## rare, champion — one tier per body, bosses above the ladder entirely.
## The tier multipliers apply in `_recompute_stats()` like the boss and
## elite ones, never compounded into live numbers.
var monster_tier := "normal"
var tier_hp_mult := 1.0
var tier_damage_mult := 1.0
var tier_poise_mult := 1.0
## Rolled monster affixes (the rare tier's modifiers). The data rows
## themselves: the recompute reads their armour and speed, the status
## tick their regeneration, the hit path their thorns and burst.
var monster_affixes: Array = []
## Where this body belongs. Patrolling, returning and healing all use it.
var home := Vector2.ZERO
## The current state reported to the world, for the HUD and for tests.
var state := "idle"
## Seconds of pursuit left after the target was last seen.
var memory := 0.0
var flee_left := 0.0
## A body only runs once; after that it fights to the end.
var flee_used := false
var retreat_left := 0.0
## Live combat statuses (burn, bleed, chill, shock). Transient by nature: a
## spawned body starts clean and nothing about them is saved.
var statuses: Array = []

var animator := Animator.new()
var _sprite: ActorSprite = null

var _entry: Dictionary = {}
var _facing := Vector2.DOWN
var _last_seen := Vector2.ZERO
var _flash := 0.0
var _knock := Vector2.ZERO
var _windup := 0.0
var _cooldown := 0.8
var _dead := false
## A beaten humanoid is not necessarily dead. It goes down, cannot act, and
## stays bindable for a short window before the wounds finish what the fight
## started. Captivity is a status, so nothing here registers a kill or a drop.
var beast_rank := 1
var bloodline := false
var rank_hp_mult := 1.0
var rank_damage_mult := 1.0
var tamed := false
var tame_attempts := 0
var subdued := false
var _subdued_left := 0.0
var _strikes := 0
var _alert := 0.0
var _provoked := false
## Struck, at some point in the current fight (W18c). While a
## new life walks the guided path, an unstruck wild beast may
## not start a fight with it — but a struck beast may always
## answer. Set where a blow lands (`take_hit`, `tame_enrage`),
## forgotten when the body walks home and mends (`_arrive_home`),
## which is also where the fight itself is forgotten.
var _struck := false
var _strafe := 1.0
var _circle_time := 0.0
var _patrol_target := Vector2.ZERO
var _patrol_wait := 0.0
var _patrol_phase := 0.0


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 1
	collision_mask = 1
	home = global_position
	profile = EnemyAI.profile(DB.enemy_archetype(archetype))
	_recompute_stats()


## Every number this body fights with, derived once from `ilvl`, its biome entry
## and its archetype. Recomputed rather than multiplied, so setting an archetype
## twice cannot stack its multipliers.
func _recompute_stats() -> void:
	var hp_mult := float(_entry.get("hp_mult", 1.0))
	var dmg_mult := float(_entry.get("damage_mult", 1.0))
	var spawn_speed := float(_entry.get("speed", 60.0))
	hp_max = (70.0 + ilvl * 18.0) * hp_mult * float(profile.get("hp_mult", 1.0)) * boss_hp_mult * elite_hp_mult * rank_hp_mult * tier_hp_mult
	hp = hp_max
	poise.set_maximum(
		(40.0 + ilvl * 6.0) * float(_entry.get("poise_mult", 1.0)) * float(profile.get("poise_mult", 1.0)) \
		* boss_poise_mult * elite_poise_mult * tier_poise_mult,
		true)
	damage = (6.0 + ilvl * 2.0) * dmg_mult * float(profile.get("damage_mult", 1.0)) * boss_damage_mult * elite_damage_mult * rank_damage_mult * tier_damage_mult
	strike_poise = (8.0 + float(ilvl) * 2.0) * dmg_mult * float(profile.get("poise_mult", 1.0))
	knockback = 140.0 + float(ilvl) * 10.0
	armor_value = 8.0 + float(ilvl) * 5.0 + _affix_armor()
	speed = maxf(1.0, spawn_speed * float(profile.get("speed_mult", 1.0)) * _affix_mult("speed_mult"))


## A monster affix field summed over the body's affixes (armour, regen,
## thorns, burst). Zero when the body carries none.
func _affix_float(field: String) -> float:
	var total := 0.0
	for entry in monster_affixes:
		total += float((entry as Dictionary).get(field, 0.0))
	return total


## A monster affix multiplier field multiplied over the body's affixes.
func _affix_mult(field: String) -> float:
	var total := 1.0
	for entry in monster_affixes:
		var value := float((entry as Dictionary).get(field, 1.0))
		if value > 0.0:
			total *= value
	return total


func _affix_armor() -> float:
	var total := 0.0
	for entry in monster_affixes:
		total += float((entry as Dictionary).get("armor_flat", 0.0)) \
			+ float((entry as Dictionary).get("armor_per_ilvl", 0.0)) * float(ilvl)
	return total


## Applies a biome enemy definition. Called after `_ready`, because `_ready`
## derives the base stats from `ilvl` first.
## The species this body's death is recorded against (Itemization
## Phase F): a boss by its id, a beast by its species, a wild foe by
## its biome entry. An effigy is a memory of a boss, not the boss —
## it records nothing. A body with no entry records nothing either.
func species_key() -> String:
	if is_boss:
		return "" if boss_id.begins_with("boss.effigy.") else boss_id
	if is_beast:
		return species_id
	var foe := String(_entry.get("id", ""))
	return "foe." + foe if foe != "" else ""


func apply_biome_enemy(entry: Dictionary, realm: int) -> void:
	_entry = entry
	if entry.is_empty():
		_recompute_stats()
		return
	display_name = String(entry.get("name", display_name))
	ilvl = maxi(1, realm + int(entry.get("ilvl_bonus", 0)))
	body_color = Color(String(entry.get("color", "#a85050")))
	set_archetype(String(entry.get("archetype", "brawler")))


## Turns this body into a spirit beast of a species from
## `data/spirit_beasts.json`. The species supplies its numbers and habitat; the
## behaviour still comes from its archetype, so a wolf circles and a boar holds.
func become_beast(species: Dictionary, realm: int, rank: int = 1, awakened: bool = false) -> void:
	var normalised := Beasts.profile(species)
	is_beast = true
	species_id = String(normalised.get("id", ""))
	beast_rank = clampi(rank, 0, Beasts.rank_count() - 1)
	bloodline = awakened
	var rdata := Beasts.rank_of(beast_rank)
	rank_hp_mult = float(rdata.get("hp_mult", 1.0)) * (Beasts.BLOODLINE_HP_MULT if bloodline else 1.0)
	rank_damage_mult = float(rdata.get("damage_mult", 1.0)) * (Beasts.BLOODLINE_DAMAGE_MULT if bloodline else 1.0)
	apply_biome_enemy(Beasts.enemy_entry(normalised), realm)
	if bloodline:
		display_name = "Bloodline-Awakened " + display_name
	elif beast_rank != 1:
		display_name = Beasts.rank_name(beast_rank) + " " + display_name
	queue_redraw()


## Promotes a wild humanoid to elite rank. Bosses and beasts are already ranked
## bodies, so they refuse: an elite always reports through `elite_died` alone.
func make_elite(hp_mult: float = 2.4, damage_mult: float = 1.35, poise_mult: float = 1.5) -> void:
	if is_boss or is_beast or monster_tier != "normal":
		return
	is_elite = true
	monster_tier = "elite"
	elite_hp_mult = maxf(1.0, hp_mult)
	elite_damage_mult = maxf(1.0, damage_mult)
	elite_poise_mult = maxf(1.0, poise_mult)
	display_name = "Elite " + display_name
	body_color = body_color.lightened(0.18)
	add_to_group("elite")
	_recompute_stats()
	queue_redraw()


## Promotes a wild humanoid to the magic tier: a lighter blessing than
## elite, and far more common. Bosses, beasts and already-ranked bodies
## refuse — one tier per body.
func make_magic() -> void:
	if is_boss or is_beast or monster_tier != "normal":
		return
	monster_tier = "magic"
	tier_hp_mult = 1.6
	tier_damage_mult = 1.15
	tier_poise_mult = 1.25
	display_name = "Qi-Infused " + display_name
	body_color = body_color.lightened(0.10)
	add_to_group("magic")
	_recompute_stats()
	queue_redraw()


## Promotes a wild humanoid to the rare tier: heavier than an elite and
## carrying one or two rolled monster affixes, whose epithets become
## the body's title. The caller's stream decides the affixes, so a
## spawn stays reproducible from its seed.
func make_rare(rng: RandomNumberGenerator) -> void:
	if is_boss or is_beast or monster_tier != "normal":
		return
	monster_tier = "rare"
	tier_hp_mult = 2.8
	tier_damage_mult = 1.45
	tier_poise_mult = 1.7
	var pool: Array = DB.monster_affixes
	var picks: Array = []
	var want := 2 if rng.randf() < 0.45 else 1
	var guard := 0
	while picks.size() < want and guard < 12 and not pool.is_empty():
		guard += 1
		var entry: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
		if not picks.has(entry):
			picks.append(entry)
	monster_affixes = picks
	var epithets: Array = []
	for entry in picks:
		tier_hp_mult *= float(entry.get("hp_mult", 1.0))
		tier_damage_mult *= float(entry.get("damage_mult", 1.0))
		tier_poise_mult *= float(entry.get("poise_mult", 1.0))
		epithets.append(String(entry.get("epithet", "")))
	if not epithets.is_empty():
		display_name = display_name + " the " + ", the ".join(PackedStringArray(epithets))
	body_color = body_color.lightened(0.12)
	add_to_group("rare")
	_recompute_stats()
	queue_redraw()


## Promotes a wild humanoid to champion: the authored mini-boss class
## between elite and boss. A heavier body under a double ring, but no
## phases and no boss reward — the champion's own table pays it.
func make_champion() -> void:
	if is_boss or is_beast or monster_tier != "normal":
		return
	monster_tier = "champion"
	tier_hp_mult = 6.0
	tier_damage_mult = 1.6
	tier_poise_mult = 2.2
	display_name = "Champion " + display_name
	body_color = body_color.lightened(0.22)
	add_to_group("champion")
	_recompute_stats()
	queue_redraw()


## Turns this body into a boss: a longer bar, a phase table and a reward. The
## body only announces phase changes; the scene root is what spawns adds and
## pays the kill, so a boss in a test never needs a scene.
func become_boss(entry: Dictionary, realm: int) -> void:
	boss_entry = Boss.profile(entry)
	if boss_entry.is_empty():
		return
	is_boss = true
	boss_id = String(boss_entry.get("id", ""))
	boss_phase = 0
	boss_hp_mult = float(boss_entry.get("hp_mult", 1.0))
	boss_damage_mult = float(boss_entry.get("damage_mult", 1.0))
	boss_poise_mult = float(boss_entry.get("poise_mult", 1.0))
	ilvl = maxi(1, realm + int(boss_entry.get("ilvl_bonus", 0)))
	display_name = String(boss_entry.get("name", display_name))
	body_color = Color(String(boss_entry.get("color", "#b08ae0")))
	set_archetype(String(boss_entry.get("archetype", "sentinel")))
	add_to_group("boss")
	queue_redraw()


## The current phase's multiplier. A non-boss, or a boss with no table yet,
## reads 1.0 so every call site can stay unconditional.
func _phase_mult(key: String) -> float:
	if not is_boss or boss_entry.is_empty():
		return 1.0
	return Boss.phase_mult(boss_entry, boss_phase, key)


## A boss' later phases carry their own status on the blow; everything else
## keeps its archetype payload.
## Whether the body is dead — the public read, so the target frame and
## other readers never reach for the private flag.
func is_dead() -> bool:
	return _dead


## Whether a strike is winding up — the telegraph's state, readable by
## the target frame (the arc itself is drawn in the world below).
func is_winding_up() -> bool:
	return _windup > 0.0


func _strike_status() -> Dictionary:
	if is_boss and not boss_entry.is_empty():
		var phase_status := Boss.phase_status(boss_entry, boss_phase)
		if not phase_status.is_empty():
			return phase_status
	return profile.get("status", {})


## Called after each status tick. A phase is entered once, announced once, and
## only ever moves forward with lost health.
func _update_boss_phase() -> void:
	if not is_boss or boss_entry.is_empty() or _dead:
		return
	var index := Boss.phase_index(hp / maxf(1.0, hp_max), boss_entry)
	if index == boss_phase:
		return
	boss_phase = index
	_flash = 0.35
	Bus.boss_phase_changed.emit(self, index, Boss.phase_name(boss_entry, index))
	queue_redraw()


## Switches the behaviour profile and rebuilds every derived number.
func set_archetype(id: String) -> void:
	archetype = id if id != "" else "brawler"
	profile = EnemyAI.profile(DB.enemy_archetype(archetype))
	_recompute_stats()
	queue_redraw()


## Presentation runs at render rate, not physics rate: the pose and
## stride follow the eye while the body's logic keeps the physics
## clock (the player has always presented this way). Bodies that hold
## a pose today - the dead, the subdued, the hitstop-frozen - hold
## it here too.
func _process(delta: float) -> void:
	if _dead or subdued or Game.hitstop.is_frozen():
		return
	animator.update(delta, velocity.length() / maxf(1.0, speed), false,
		_windup > 0.0, false, false, false, false,
		false, false, false, poise.is_staggered())
	_refresh_sprite()
	# A winding-up body feeds its swing progress to the sprite (W22):
	# the fluid attack frames play across the same windup the AI owns,
	# so the tell and the blow stay on one clock.
	var phase := ""
	var ratio := -1.0
	if _windup > 0.0:
		phase = "startup"
		var total := EnemyAI.windup_time(profile)
		if total > 0.0:
			ratio = clampf(1.0 - _windup / total, 0.0, 1.0)
	_sprite.present(_facing, animator, velocity.length() / maxf(1.0, speed), phase, ratio)
	_sync_sprite_flash()


## Pushes the flash and telegraph beat into the textured body (W19).
## The code-drawn body has always repainted itself from `_flash` and
## `_windup`; a sprite cannot repaint, so the same state is pushed into
## its modulate — without this, a hit on a textured body showed nothing
## and a winding-up sprite gave no body tell at all. Called wherever the
## state changes and once per presentation, so the hitstop-frozen frame
## (which skips presentation) still lands the flash the moment it is set.
func _sync_sprite_flash() -> void:
	if _sprite == null or not _sprite.is_active():
		return
	if _flash > 0.0:
		_sprite.apply_flash(CombatFeel.HIT_FLASH_COLOR,
			CombatFeel.flash_strength(_flash, CombatFeel.HIT_FLASH_SECONDS))
	elif _windup > 0.0:
		_sprite.apply_flash(EnemyAI.telegraph_color(profile),
			0.25 + 0.5 * CombatFeel.telegraph_strength(_windup,
				EnemyAI.windup_time(profile)))
	else:
		_sprite.clear_flash()


## Whether the new life's shield covers this body (W18d). The
## shield was written for spirit beasts, but the wild spawner
## raises biome foes on the same ground and the same class —
## in the W18c replay a Wild Cultivator's bolts and a Ridge
## Boar's teeth found the gap, because a foe is not flagged a
## beast. Coverage follows the raising, not the taxonomy:
## every wild body stands under it, beast or foe. A bandit at
## his stronghold, a boss, an effigy — none of them wild —
## stand outside it, and so does the player's own tamed body.
static func shield_covers(is_beast_flag: bool, wild_flag: bool, tamed_flag: bool) -> bool:
	return (is_beast_flag or wild_flag) and not tamed_flag


func _physics_process(delta: float) -> void:
	if _dead:
		return
	if subdued:
		_tick_subdued(delta)
		return
	# A landed blow freezes both sides of a fight while the freeze timer, which
	# ticks in real time, counts down.
	if Game.hitstop.is_frozen():
		velocity = Vector2.ZERO
		return
	_flash = maxf(0.0, _flash - delta)
	_tick_statuses(delta)
	if _dead:
		return
	if is_boss:
		_update_boss_phase()
	_alert = maxf(0.0, _alert - delta)
	poise.tick(delta)
	_cooldown = maxf(0.0, _cooldown - delta)

	_knock = _knock.move_toward(Vector2.ZERO, 900.0 * delta)

	# A stagger owns the body: the wind-up is cancelled in `stagger()` and
	# nothing else may act until the meter recovers.
	if poise.is_staggered():
		state = "recover"
		velocity = _knock
		move_and_slide()
		queue_redraw()
		return

	if not aggressive:
		velocity = _knock
		move_and_slide()
		queue_redraw()
		return

	if tamed:
		var tamer := Game.player as Node2D
		if tamer != null and is_instance_valid(tamer):
			home = tamer.global_position
	var target := _combat_target()
	if target == null:
		velocity = _knock
		move_and_slide()
		queue_redraw()
		return

	# The new life's shield (W18c): while the guided path is
	# active, an unstruck wild body does not see a fight here —
	# no memory, no windup, no chase. The decision is
	# Onboarding's (pure); this body only obeys it, and reads the
	# live state each frame, so a player who dies mid-path wakes
	# still shielded and cannot be camped. A tamed body fights
	# for its tamer, never against the player, and stands outside
	# the shield entirely.
	var shielded := shield_covers(is_beast, wild_body, tamed) \
		and not Onboarding.beast_may_initiate(Game.onboarding, _struck)
	if shielded:
		memory = 0.0
		_windup = 0.0

	flee_left = maxf(0.0, flee_left - delta)
	retreat_left = maxf(0.0, retreat_left - delta)
	_patrol_wait = maxf(0.0, _patrol_wait - delta)
	_circle_time += delta
	_circle_time = minf(_circle_time, 999.0)

	# A blow that has started cannot be re-decided: the telegraph is committed.
	if _windup > 0.0:
		_windup = maxf(0.0, _windup - delta)
		state = "windup"
		if _windup <= 0.0:
			_release_attack(target)
			state = "recover"
		velocity = _knock
		move_and_slide()
		queue_redraw()
		return

	var to_target := target.global_position - global_position
	var dist := to_target.length()
	var seen := not shielded and (_provoked or EnemyAI.perceives(dist, to_target, _facing, profile))
	_provoked = false
	if seen:
		if memory <= 0.0:
			_alert = 0.6
		memory = maxf(memory, float(profile.get("memory", 0.0)))
		_last_seen = target.global_position
	else:
		memory = maxf(0.0, memory - delta)

	# Chasing a memory means walking to where the target was, not to where it is.
	var focus := target.global_position if seen else _last_seen
	if not seen and memory > 0.0 and global_position.distance_to(_last_seen) < 10.0:
		memory = 0.0
	var to_focus := focus - global_position
	var home_dist := global_position.distance_to(home)
	var in_reach := seen and dist <= EnemyAI.reach(profile) + 16.0
	# Arriving is checked before the next decision: at home the brain would
	# choose `patrol`, and a body that flipped to patrol one step short would
	# never actually finish walking home or mend.
	if state == "return" and home_dist <= EnemyAI.AT_HOME:
		_arrive_home()
		velocity = _knock
		move_and_slide()
		queue_redraw()
		return
	var facts := {
		"dist": dist,
		"home_dist": home_dist,
		"memory": memory,
		"hp_ratio": hp / maxf(1.0, hp_max),
		"flee_left": flee_left,
		"retreat_left": retreat_left,
		"seen": seen,
		"at_home": home_dist <= EnemyAI.AT_HOME,
		"ready": _cooldown <= 0.0,
		"committed": EnemyAI.may_commit(_allies_committed(target.global_position), profile),
		"flee_used": flee_used,
		"in_reach": in_reach,
	}
	var next := EnemyAI.think(facts, profile)
	if next == "flee" and flee_left <= 0.0:
		flee_left = float(profile.get("flee_time", 0.0))
		flee_used = true
	if next == "retreat" and retreat_left <= 0.0:
		retreat_left = float(profile.get("retreat_time", 0.0))

	if next == "windup":
		state = "windup"
		_windup = EnemyAI.windup_time(profile)
		# Facing is locked at the start of the telegraph, so stepping out of the
		# arc really dodges the blow.
		if to_target.length_squared() > 0.0001:
			_facing = to_target.normalized()
		velocity = _knock
		move_and_slide()
		queue_redraw()
		return

	# A circling body changes direction now and then, so a patient player can
	# read the orbit instead of being pinned to one side forever.
	if next == "circle":
		if _circle_time >= 2.4:
			_strafe = -_strafe
			_circle_time = 0.0
	else:
		_circle_time = 0.0

	state = next
	var intent := EnemyAI.move_intent(state, to_focus, dist if seen else to_focus.length(),
		profile, _strafe, home - global_position)
	if state == "patrol":
		intent = _patrol_step()
	if intent.length_squared() > 0.0001 and state != "recover":
		if state == "circle":
			_facing = _facing.lerp(intent.normalized(), 0.2).normalized()
		else:
			_facing = intent.normalized()

	var move_speed := speed * Status.speed_multiplier(statuses) * _phase_mult("speed_mult")
	if tamed and home_dist > 300.0:
		move_speed *= 1.5
	var steer := intent.normalized() * move_speed if intent.length_squared() > 0.0001 else Vector2.ZERO
	steer += EnemyAI.separation(global_position, _ally_positions(), EnemyAI.SEPARATION_RADIUS) * speed * 0.8
	velocity = steer + _knock
	if state == "circle" and is_on_wall() and _circle_time > 0.3:
		_strafe = -_strafe
		_circle_time = 0.0
	move_and_slide()
	queue_redraw()


## A tamed beast fights what threatens its tamer: the nearest
## hostile body within reach of the player's side.
func _tamed_target() -> Node2D:
	var anchor := Game.player as Node2D
	if anchor == null or not is_instance_valid(anchor):
		return null
	var best: Node2D = null
	var best_dist := 700.0
	for value in get_tree().get_nodes_in_group("enemy"):
		var body := value as Dummy
		if body == null or body == self or body.tamed or body._dead:
			continue
		var dist := body.global_position.distance_to(anchor.global_position)
		if dist < best_dist:
			best_dist = dist
			best = body
	return best


## A patrolling body walks one leg of a deterministic circuit around its home.
func _patrol_step() -> Vector2:
	var radius := float(profile.get("patrol_radius", 0.0))
	if radius <= 0.0 or _patrol_wait > 0.0:
		return Vector2.ZERO
	if _patrol_target == Vector2.ZERO or global_position.distance_to(_patrol_target) < 8.0:
		_patrol_phase += 0.9
		var offset := float(absi(hash(home)) % 360) * 0.01745
		var angle := _patrol_phase + offset
		_patrol_target = home + Vector2(cos(angle), sin(angle)) * radius
		_patrol_wait = PATROL_PAUSE
		return Vector2.ZERO
	return global_position.direction_to(_patrol_target)


## Back at its post a body loses interest, forgets its courage and mends.
func _arrive_home() -> void:
	state = "idle"
	memory = 0.0
	# Home and mended, the fight is forgotten whole (W18c): the
	# new life's shield covers this body again.
	_struck = false
	flee_left = 0.0
	retreat_left = 0.0
	flee_used = false
	_patrol_target = Vector2.ZERO
	if hp < hp_max:
		hp = hp_max
	queue_redraw()


## The body nearest to this enemy, player or companion. With an empty party this
## is the player, unchanged; with companions the closest one draws the fight,
## which is what makes a follower a target rather than a decoration.
func _combat_target() -> Node2D:
	if tamed:
		return _tamed_target()
	var best: Node2D = Game.player as Node2D
	var best_dist := INF
	if best != null and is_instance_valid(best):
		best_dist = best.global_position.distance_to(global_position)
	for value in get_tree().get_nodes_in_group("party_member"):
		var ally := value as Node2D
		if ally == null or not is_instance_valid(ally):
			continue
		if not bool(ally.get("in_party")):
			continue
		var dist := ally.global_position.distance_to(global_position)
		if dist < best_dist:
			best_dist = dist
			best = ally
	return best


func _allies_committed(at: Vector2) -> int:
	var count := 0
	for body in get_tree().get_nodes_in_group("enemy"):
		if body == self or not is_instance_valid(body):
			continue
		var other := body as Node2D
		if other == null or other.global_position.distance_to(at) > GROUP_RADIUS:
			continue
		var other_state: Variant = other.get("state")
		if other_state is String and String(other_state) == "windup":
			count += 1
	return count


func _ally_positions() -> Array:
	var out: Array = []
	for body in get_tree().get_nodes_in_group("enemy"):
		if body == self or not is_instance_valid(body):
			continue
		var other := body as Node2D
		if other != null:
			out.append(other.global_position)
	return out


func _release_attack(target: Node2D) -> void:
	_cooldown = EnemyAI.cooldown_time(profile) * _phase_mult("cooldown_mult")
	_strikes += 1
	var status_payload := _strike_status()
	# The same floor every player-side delivery gets from
	# Damage.resolve: no blow in the game lands for less than the
	# minimum before mitigation speaks.
	var outgoing := Damage.resolve(damage * _phase_mult("damage_mult"))
	if target != null:
		if EnemyAI.is_ranged(profile):
			_fire_bolt(target, outgoing)
		else:
			var box := EnemyAI.strike_hitbox(profile)
			if Combat.in_hitbox(global_position, _facing, box, target.global_position, 18.0):
				var dealt := 0.0
				if target is Dummy:
					# A body striking a body speaks the body's own
					# take_hit dialect: knock as a vector, no evasion roll.
					var foe := target as Dummy
					dealt = foe.take_hit(outgoing,
						(foe.global_position - global_position).normalized() * knockback,
						strike_poise, 0.0, status_payload)
				elif target.has_method("take_hit"):
					dealt = float(target.take_hit(outgoing, global_position, true, strike_poise,
						knockback, self, status_payload))
				# Both dialects report the same way: a beast fighting
				# a beast is still a landed hit the world should feel.
				if dealt > 0.0:
					Bus.hit_landed.emit(target, dealt, false, Status.id_of(status_payload))
					Game.hitstop.punch(dealt, false, outgoing >= 10.0)
	var after := int(profile.get("retreat_after", 0))
	if after > 0 and _strikes >= after:
		retreat_left = float(profile.get("retreat_time", 0.0))
		_strikes = 0
	queue_redraw()


## A Qi bolt shares `Projectile` with the player's arts, but belongs to the other
## side: it scans the `player` group and lands through the player's own
## `take_hit`, so a raised guard or a parry meets it exactly like a melee blow.
func _fire_bolt(target: Node2D, amount: float) -> void:
	var spec: Dictionary = (profile.get("projectile", {}) as Dictionary).duplicate(true)
	var dir := global_position.direction_to(target.global_position)
	if dir.length_squared() < 0.0001:
		dir = _facing
	var strike := {
		"amount": amount, "power": 1.0, "poise": strike_poise, "knock": knockback,
		"critical": false, "heavy": amount >= 10.0, "status": _strike_status(),
	}
	var bolt := Projectile.new()
	bolt.faction = "enemy"
	bolt.origin = global_position
	bolt.setup(dir, spec, strike, EnemyAI.telegraph_color(profile))
	var parent := get_parent()
	if parent == null:
		return
	parent.add_child(bolt)
	bolt.global_position = global_position + dir * (RADIUS + 6.0)


## A parry turns the blow back on its source. The wind-up is spoiled and the
## guard meter takes the reflected force, so a parry is a real opening.
func stagger(poise_damage: float) -> void:
	if _dead:
		return
	poise.apply(maxf(0.0, poise_damage))
	_windup = 0.0
	state = "recover"
	_cooldown = maxf(_cooldown, 0.35)
	queue_redraw()


## `penetration` is the attacker's fraction of ignored armour. The
## stat itself caps at 0.6 (StatBlock.PENETRATION_CAP); a delivery
## effect — the lightning share — may name up to 0.9, and the clamp
## below honours the wider bound.
## Returns the damage actually dealt (0.0 for a body that is already dead), so
## an attacker can show and sound a hit only when one landed.
func take_hit(amount: float, knock: Vector2, poise_damage: float, penetration: float = 0.0,
		status_payload: Dictionary = {}) -> float:
	if _dead:
		return 0.0
	# Striking a subdued body is a decision: it finishes what the fight started,
	# with the ordinary death, kill count and loot.
	if subdued:
		subdued = false
		hp = 0.0
		_die()
		return amount
	var effective_armor := armor_value * (1.0 - clampf(penetration, 0.0, 0.9))
	var final := Damage.mitigate_armor(amount * Status.taken_multiplier(statuses), effective_armor)
	hp -= final
	# Thornback: the barbs answer the striker in kind, but only the
	# cultivator the body is actually fighting — a companion's blow
	# never rebounds onto the player.
	var thorn := _affix_float("thorn_pct")
	if thorn > 0.0 and final > 0.0 and Game.player != null and _combat_target() == Game.player:
		Game.player.take_hit(final * thorn, global_position, false)
	_knock += Combat.knock_impulse(knock, knock.length())
	_flash = 0.14
	_sync_sprite_flash()
	# Being hit is its own alarm: a shot from behind turns the body around.
	_provoked = true
	# A struck beast may always answer (W18c): the blow itself
	# lifts the new life's shield from this one body.
	_struck = true
	memory = maxf(memory, float(profile.get("memory", 0.0)))
	_last_seen = Game.player.global_position if Game.player != null else _last_seen
	if poise.apply(poise_damage):
		_knock += Combat.knock_impulse(knock, knock.length(), true)
		_windup = 0.0
		state = "recover"
	if not status_payload.is_empty():
		statuses = Status.apply(statuses, status_payload)
	if hp <= 0.0:
		_die()
	queue_redraw()
	return final


## Status ticks on an enemy are the player's doing, so a kill earned by burn or
## bleeding still registers through the ordinary death path.
func _tick_statuses(delta: float) -> void:
	# Regenerating affix: the body's own qi knits it, status or none.
	var regen := _affix_float("regen_pct")
	if regen > 0.0 and not _dead and hp > 0.0 and hp < hp_max:
		hp = minf(hp_max, hp + hp_max * regen * delta)
	if statuses.is_empty():
		return
	var result := Status.advance(statuses, delta)
	statuses = result["active"]
	for hit in result["hits"]:
		if _dead or hp <= 0.0:
			break
		var amount := float(hit["amount"])
		if amount <= 0.0:
			continue
		hp = maxf(0.0, hp - amount)
		Bus.status_ticked.emit(self, String(hit["id"]), amount)
		if hp <= 0.0:
			_die()


## Beaten enough to be taken, but still standing. This is the only door into
## captivity: a healthy enemy must be fought down first, and an ordinary kill
## still kills, so loot, kill counts and every earlier fight are untouched.
## Beasts have no terms to offer, bosses are a story that ends here, and a
## training dummy is furniture.
func weakened() -> bool:
	if _dead or subdued or not Captivity.enabled():
		return false
	if not aggressive or is_beast or is_boss or hp <= 0.0:
		return false
	return hp <= hp_max * Captivity.weakened_ratio()


## A beast's own beaten window: hurt past fighting well, not yet
## dead. Captivity is for people - this is the tamer's door, and it
## closes for good after three refusals.
func beast_weakened() -> bool:
	if _dead or not is_beast or is_boss or tamed:
		return false
	if tame_attempts >= Beasts.TAME_MAX_ATTEMPTS:
		return false
	return hp > 0.0 and hp <= hp_max * Beasts.TAME_WEAKENED_RATIO


## A refused tame is answered with everything the beast has left:
## it mends a measure, re-engages, and remembers the insult.
func tame_enrage() -> void:
	tame_attempts += 1
	hp = minf(hp_max, hp + hp_max * 0.4)
	aggressive = true
	_provoked = true
	_struck = true


## Down, not dead: the body drops its guard and waits to be bound or finished.
## There is no kill here, so no kill count, no loot and no death channel — a
## person who is taken is still alive.
func subdue() -> bool:
	if not weakened():
		return false
	subdued = true
	_dead = false
	# A beaten body is done fighting, and a body that has already been spared
	# once cannot be subdued again when its window closes.
	aggressive = false
	hp = maxf(1.0, hp)
	state = "subdued"
	statuses.clear()
	_windup = 0.0
	_cooldown = 0.0
	_knock = Vector2.ZERO
	velocity = Vector2.ZERO
	_subdued_left = Captivity.subdue_seconds()
	queue_redraw()
	return true


## The clock on a beaten body. The window is the player's chance to decide
## whether this one lives as a captive or dies as an enemy.
func _tick_subdued(delta: float) -> void:
	_subdued_left = maxf(0.0, _subdued_left - delta)
	if _subdued_left <= 0.0:
		subdued = false
		_die()


## True while the body is on the ground and can still be bound.
func can_be_bound() -> bool:
	return subdued and not _dead


func _die() -> void:
	if _dead:
		return
	_dead = true
	state = "dead"
	statuses.clear()
	# The fall is shown, not just registered (W19): a brief burst where
	# the body stood, in the body's own colour. The kill count, the loot
	# channels and every death signal below are untouched — this is only
	# the visible beat that used to be a bare `queue_free()`.
	var burst_parent := get_parent()
	if burst_parent != null:
		var burst := DeathBurst.new()
		burst_parent.add_child(burst)
		burst.setup(global_position, body_color, 1.7 if is_boss else 1.0)
	# Volatile affix: the stored qi goes off with the body. Whoever
	# stands in the burst takes the body's own damage, twice over.
	var burst := _affix_float("burst_mult")
	if burst > 0.0 and Game.player != null \
			and global_position.distance_to(Game.player.global_position) <= 90.0:
		Game.player.take_hit(damage * burst, global_position, false)
	if tamed:
		Bus.beast_companion_died.emit(species_id)
		queue_free()
		return
	if is_boss and boss_id != "":
		Bus.boss_defeated.emit(boss_id, global_position)
	elif is_beast and species_id != "":
		Bus.beast_slain.emit(global_position, species_id, ilvl, beast_rank, bloodline)
	Game.register_kill()
	# The first fall of a species pays its own guarantee (Phase F):
	# recorded here, where the body knows what it was; the scene pays.
	var key := species_key()
	if key != "" and Game.record_species_kill(key):
		Bus.first_kill.emit(global_position, ilvl, key, display_name)
	if wild_body and key != "":
		Game.record_ecology_kill(Ecology.region_at(global_position, Game.world_seed), key)
	# Exactly one generic channel pays for the fall, chosen by tier: the
	# scene pays that tier's table and never the wild one as well, so
	# rank can never roll twice. A beast's channel is chosen by the
	# rank its body earned — an Alpha's spoils are magic-tier, an
	# Ancient's or a bloodline's are rare-tier.
	var channel := monster_tier
	if is_beast:
		channel = "rare" if (bloodline or beast_rank >= 3) else ("magic" if beast_rank == 2 else "normal")
	match channel:
		"champion":
			Bus.champion_died.emit(global_position, ilvl)
		"rare":
			Bus.rare_died.emit(global_position, ilvl)
		"elite":
			Bus.elite_died.emit(global_position, ilvl)
		"magic":
			Bus.magic_died.emit(global_position, ilvl)
		_:
			Bus.enemy_died.emit(global_position, ilvl)
	queue_free()


## Resolves the Art Studio set for the body this Dummy currently is:
## a spirit beast by species, a boss by archetype at boss scale with a
## colour tint, a biome human by name variant or archetype. A body with
## no identity applied (the plain training dummy) keeps its shapes.
func _refresh_sprite() -> void:
	if _sprite == null:
		_sprite = ActorSprite.new()
		add_child(_sprite)
	var root := "res://assets/art-studio/assets/"
	var beast_scale := float(Beasts.rank_of(beast_rank).get("scale", 1.0)) if is_beast else 1.0
	var beast_tint := Color("#ffb36b") if bloodline else Color.WHITE
	match species_id:
		"beast.moonfang":
			var wolf := root + "characters/companions/companion_spirit_wolf"
			var wolf_elite := _elite_base(wolf)
			if wolf_elite != "":
				_sprite.configure(wolf_elite, 128.0, ["a", "b"], 1.0, beast_tint)
			else:
				_sprite.configure(wolf, 64.0, ["a", "b"], beast_scale, beast_tint)
			return
		"beast.stoneback":
			_sprite.configure(root + "enemies/beasts/enemy_iron_tusk_boar", 64.0, ["a", "b"], beast_scale, beast_tint)
			return
		"beast.thundercrane":
			_sprite.configure(root + "enemies/beasts/enemy_storm_crane", 64.0, ["left", "right"], beast_scale, beast_tint)
			return
		"beast.gloomserpent":
			_sprite.configure(root + "enemies/beasts/enemy_gloom_serpent", 64.0, ["a", "b"], beast_scale, beast_tint, true)
			return
		"beast.voidmantis":
			_sprite.configure(root + "enemies/beasts/enemy_spirit_mantis", 64.0, ["a", "b"], beast_scale, beast_tint)
			return
	if is_boss:
		var boss_base := _human_base(root)
		var boss_elite := _elite_base(boss_base)
		if boss_elite != "":
			_sprite.configure(boss_elite, 128.0, ["left", "right"], 1.0,
				Color.WHITE.lerp(body_color, 0.30))
		else:
			_sprite.configure(boss_base, 64.0, ["left", "right"], 1.7,
				Color.WHITE.lerp(body_color, 0.30))
		return
	if monster_tier == "champion":
		var champ_base := _human_base(root)
		var champ_elite := _elite_base(champ_base)
		if champ_elite != "":
			_sprite.configure(champ_elite, 128.0, ["left", "right"], 1.0,
				Color.WHITE.lerp(body_color, 0.20))
		else:
			_sprite.configure(champ_base, 64.0, ["left", "right"], 1.35,
				Color.WHITE.lerp(body_color, 0.20))
		return
	if not _entry.is_empty() or display_name != "Cultivator Dummy":
		var foe_base := _human_base(root)
		var foe_elite := _elite_base(foe_base)
		if foe_elite != "":
			_sprite.configure(foe_elite, 128.0, ["left", "right"], 1.0)
		else:
			_sprite.configure(foe_base)
		return
	_sprite.configure("")


## The elite-size set for a body, or "" when this body does not rate
## one or the set was never drawn (W22). Elite bodies are the ones the
## world already marks: bosses, elite-flagged and elite / rare /
## champion tier foes, and Alpha / Ancient beasts. The elite canvas
## is 128px with the actor drawn at ~1.7x, so the caller configures
## frame_size 128 at scale 1.0 — the size lives in the art, and the
## standard path's tier scale multipliers must not stack on top.
func _elite_base(base: String) -> String:
	var qualified := is_boss or is_elite \
		or monster_tier in ["elite", "rare", "champion"] \
		or (is_beast and Beasts.rank_name(beast_rank) in ["Alpha", "Ancient"])
	if not qualified:
		return ""
	var elite := base + "_elite"
	return elite if ResourceLoader.exists(elite + "_idle_s.png") else ""


func _human_base(root: String) -> String:
	var stem := "enemy_qi_archer" if archetype == "archer" else "enemy_" + archetype
	var slug := display_name.to_snake_case()
	var variant := root + "enemies/humans/variants/" + slug + "/enemy_" + slug
	if ResourceLoader.exists(variant + "_idle_s.png"):
		return variant
	return root + "enemies/humans/" + stem


func _draw() -> void:
	if _sprite != null:
		_sprite.visible = _sprite.is_active() and not _dead
	var radius := RADIUS * (1.7 if is_boss else (1.35 if monster_tier == "champion" else 1.0))
	draw_circle(Vector2(0, 6), radius * 0.9, Color(0, 0, 0, 0.28))
	if is_elite and not is_boss:
		draw_arc(Vector2(0, 4), radius + 6.0, 0.0, TAU, 24, Color("#e0b24d", 0.55), 2.0)
	if monster_tier == "magic":
		draw_arc(Vector2(0, 4), radius + 6.0, 0.0, TAU, 24, Color("#5aa7e0", 0.55), 2.0)
	if monster_tier == "rare":
		draw_arc(Vector2(0, 4), radius + 6.0, 0.0, TAU, 24, Color("#9a6ae0", 0.6), 2.0)
	if monster_tier == "champion":
		draw_arc(Vector2(0, 4), radius + 6.0, 0.0, TAU, 24, Color("#e0b24d", 0.6), 2.0)
		draw_arc(Vector2(0, 4), radius + 11.0, 0.0, TAU, 24, Color("#e0b24d", 0.3), 3.0)
	if is_boss:
		var ring := Boss.bar_color(boss_entry)
		draw_arc(Vector2.ZERO, radius + 9.0, 0.0, TAU, 32, Color(ring, 0.45), 2.0)
		draw_arc(Vector2.ZERO, radius + 15.0, 0.0, TAU, 32, Color(ring, 0.18), 5.0)
	var body := body_color
	if subdued:
		body = body.darkened(0.45)
	if _flash > 0.0:
		body = Color("#ffffff")
	if poise.is_staggered():
		body = Color("#c8a050")
	if _windup > 0.0:
		body = Color("#e07040")

	var pose := Animator.pose(animator.state, animator.time, 0.0)
	draw_set_transform(pose["bob"], float(pose["lean"]), pose["squash"])
	if _sprite == null or not _sprite.is_active():
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, -radius), Vector2(radius, 0), Vector2(0, radius), Vector2(-radius, 0),
		]), body)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color("#2a1c1c"), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# A beaten body wears a cold ring and a short trickle of sand: the window in
	# which it can still be bound, and nothing about a corpse.
	if subdued:
		draw_arc(Vector2.ZERO, radius + 9.0, 0.0, TAU, 28, Color("#7fd3e0", 0.65), 2.0)
		var left := clampf(_subdued_left / maxf(0.01, Captivity.subdue_seconds()), 0.0, 1.0)
		draw_rect(Rect2(-18.0, radius + 14.0, 36.0, 3.0), Color("#102024"))
		draw_rect(Rect2(-18.0, radius + 14.0, 36.0 * left, 3.0), Color("#7fd3e0"))

	if _windup > 0.0:
		var tint := EnemyAI.telegraph_color(profile)
		var half := deg_to_rad(float(EnemyAI.strike_hitbox(profile).get("angle", 360.0))) * 0.5
		var reach := EnemyAI.reach(profile)
		# The tell gathers as the blow gathers (W19): the arc is faintest
		# at the windup's first frame and full at the frame the blow
		# lands. The windup's length is the AI's own — only its showing
		# changes.
		var strength := CombatFeel.telegraph_strength(_windup, EnemyAI.windup_time(profile))
		if half >= PI - 0.001:
			draw_arc(Vector2.ZERO, reach, 0.0, TAU, 32, Color(tint, 0.3 + 0.45 * strength), 2.0)
		else:
			draw_arc(Vector2.ZERO, reach, _facing.angle() - half, _facing.angle() + half,
				20, Color(tint, 0.35 + 0.5 * strength), 2.5)
		if EnemyAI.is_ranged(profile):
			draw_line(Vector2.ZERO, _facing * reach, Color(tint, 0.45), 2.0)

	# A patrolling body is awake but unaware; a fresh aggro flashes a marker.
	if _alert > 0.0:
		draw_circle(Vector2(0, -RADIUS - 20), 2.5, Color("#ffd070"))

	var ratio := clampf(hp / hp_max, 0.0, 1.0)
	var bar_w := 56.0 if is_boss else 36.0
	var bar_y := -RADIUS - (24.0 if is_boss else 12.0)
	draw_rect(Rect2(-bar_w * 0.5, bar_y, bar_w, 4), Color("#241a1a"))
	draw_rect(Rect2(-bar_w * 0.5, bar_y, bar_w * ratio, 4), Color("#d05050"))
	if is_boss:
		for threshold in Boss.thresholds(boss_entry):
			var mark_x := -bar_w * 0.5 + bar_w * (1.0 - float(threshold))
			draw_line(Vector2(mark_x, bar_y - 2.0), Vector2(mark_x, bar_y + 6.0), Color("#f0e0ff", 0.7), 1.0)
	# Live statuses read at a glance as coloured marks above the bar.
	var dot_x := -18.0
	for entry in statuses:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var status_id := String((entry as Dictionary).get("id", ""))
		if not Status.is_valid(status_id):
			continue
		draw_circle(Vector2(dot_x + 3.0, bar_y - 6.0), 2.5, Status.color(status_id))
		dot_x += 9.0

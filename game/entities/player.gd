class_name Player
extends CharacterBody2D
## The player character.
##
## Combat is frame-based (60 Hz) and data-driven: every attack reads startup,
## active and recovery frames from its technique, so animation timing and combat
## timing are the same data. Stats never bypass the frame windows — they scale
## damage, speed and recovery, not the rules.
##
## Every derived number comes from StatBlock, which aggregates attributes,
## equipment affixes, passives and the realm multiplier in a fixed order.

const RADIUS := 14.0
const BASE_HP := 80.0
const DODGE_SPEED := 520.0
## World units per second squared. The character reaches full speed in about a
## tenth of a second and stops in less, which keeps turns responsive without
## the instant velocity snap the first build shipped.
const ACCELERATION := 2400.0
const DECELERATION := 3000.0
const AIM_DEADZONE := 0.25
## A raised ward is walked behind, not run behind.
const GUARD_MOVE_MULT := 0.45

var display_name := "Wanderer"
## Code-drawn looks: robe, hair and skin palettes plus a presentation line.
var appearance := Appearance.new()
## Innate body. Its mods enter the stat pipeline like equipment or a passive.
var physique_id := Physiques.DEFAULT_ID
var physique_stage := 0
## Attribute points (R2): granted by major breakthroughs, spent
## from the character sheet with the same 1-6 keys creation used.
var attr_points := 0

## Dao paths (M28): insight points per walked road, and the road the
## meditator has chosen to walk ("" = the method's own road).
var dao_progress: Dictionary = {}
var dao_focus := ""
var attrs: Attributes
var stats: StatBlock
var cultivation: Cultivation

var passives: Array = []
## Permanent insights. Each one adds its mods to the one pipeline.
var enlightenments: Array = []
var inventory: Array = []
## The satchel's current order. `recent` means "as stored": every other mode
## rewrites the array itself when it is chosen.
var inventory_sort := "recent"
var equipment: Dictionary = {}
var technique_ids: Array = []
var selected_technique: int = 0
## Three bars of six slots. A layout, never a curriculum: it can only hold arts
## the body knows, so a slot never promises a technique that cannot be cast.
var bars: Array = []
var active_bar: int = 0
## Technique id -> seconds left of its own cooldown. Transient, never saved.
var tech_cooldowns: Dictionary = {}
## Technique id -> mastery xp. Everything else about mastery is derived.
var technique_xp: Dictionary = {}
var technique_affixes: Dictionary = {}
## Technique id -> times watched for observation-based learning.
var observed: Dictionary = {}
## Live body-art buffs: [{id, name, duration, remaining, mods}]. Their mods enter
## the one stat pipeline while they last. Transient, so never saved.
var active_buffs: Array = []
var active_heals: Array = []
var _shield_hp := 0.0
var _shield_timer := 0.0
## The interact pose's moment: set by the host when a use lands.
var _interact_timer := 0.0

var hp: float = 100.0
var hp_max: float = 100.0
## The Worldwright's Ledger's mercy: while set, no blow lands. A debug
## instrument only - never saved, never set by play.
var god_mode := false
var spawn_point := Vector2.ZERO

var animator := Animator.new()
var _sprite: ActorSprite = null
var _sprite_key := ""

var _attack_state := "idle"  # idle | startup | active | recovery
var _attack_timer := 0.0
var _attack_phase_total := 0.0
## The attack the frame machine is running. Techniques and weapon strikes produce
## the same payload shape, so phase timing, hitboxes and poise stay one path.
var _current_attack: Dictionary = {}
## Weapon chain cursor: -1 opens a fresh chain, and the timer measures how long
## ago the last strike began so a late press restarts the sequence.
var _combo_index := -1
var _combo_elapsed := 100.0
var _cooldown := 0.0
var _dodge_timer := 0.0
var _dodge_cooldown := 0.0
var _iframes := 0.0
## Guard stance: held means the ward is up, guard_time feeds the parry window,
## and guard_broken counts down the seconds before it can be raised again.
var _guard_held := false
var _guard_time := 0.0
var _guard_broken := 0.0
var _parry_flash := 0.0
var _step_flash := 0.0
var _meditating := false
## Seconds of "recent combat" left; the Sword Heart method feeds on it.
var _combat_timer := 0.0
var _still_seconds := 0.0
var _facing := Vector2.RIGHT
var _arc_flash := 0.0
var _arc_radius := 70.0
var _arc_angle := TAU
var _hurt_flash := 0.0
## The screen-space hurt pulse (W19): set by a landed hit in proportion
## to the life it took, spent by time. The HUD reads it for the edge
## vignette; the body flash above is its world-space twin.
var _hurt_pulse := 0.0
var _hud_timer := 0.0
var _peak_notified := false
var _attack_counter := 0
var _evade_counter := 0
var _sprinting := false
## The sprint latch for the toggle option (Milestone 22).
var _sprint_latched := false


## The sprint law, kept in one small verb so it can be driven
## directly: a hold by default; under the toggle option a press
## latches the sprint until the next press.
func _update_sprint(input_dir: Vector2) -> void:
	_apply_sprint(input_dir, Input.is_action_just_pressed("sprint"),
		Input.is_action_pressed("sprint"))


func _apply_sprint(input_dir: Vector2, pressed_edge: bool, held: bool) -> void:
	if Options.get_bool("sprint_toggle"):
		if pressed_edge:
			_sprint_latched = not _sprint_latched
		_sprinting = _sprint_latched and input_dir != Vector2.ZERO \
			and _attack_state == "idle" and not is_guarding()
	else:
		_sprint_latched = false
		_sprinting = held and input_dir != Vector2.ZERO \
			and _attack_state == "idle" and not is_guarding()
## Flight (Spirit Transformation+): momentary, never saved — a run always
## starts on the ground.
var flying := false
## Domain projection (Mahayana+): true while the domain is manifested.
var domain_active := false
var _domain_accum := 0.0
## Last passive-condition state, so a threshold crossing rebuilds once rather
## than every frame.
var _was_wounded := false
var _last_karma := 0
## Guard meter shared with every enemy; a break staggers the body.
var poise := Poise.new(40.0)
## Live combat statuses (burn, bleed, chill, shock). Transient, never saved.
var statuses: Array = []
## The venom currently worked into the weapon's edge: {strikes, dps,
## duration}. A coat is spent a strike at a time by landed swings and
## is gone when the strikes are. It is a combat state, not saved —
## the same standing as a buff.
var poison_coat: Dictionary = {}
var _knock := Vector2.ZERO


## Works a venom into the edge. A fresh coat replaces the old one
## whole — venoms do not mix. The brew's potency is its strength:
## effect_amount has already folded it into the damage per second.
func coat_weapon(effect: Dictionary, item: Dictionary) -> void:
	poison_coat = {
		"strikes": maxi(1, int(effect.get("strikes", 6))),
		"dps": Alchemy.effect_amount(effect, item),
		"duration": maxf(0.5, float(effect.get("duration", 4.0))),
		"name": String(item.get("name", "venom")),
	}


## The status payload a landed blow carries while the edge is wet.
## A coat is the stronger claim and is spent strike by strike; a
## venom relic (Itemization Phase J) needs no coat and is never
## spent — its edge is simply always wet.
func poison_payload() -> Dictionary:
	if not poison_coat.is_empty():
		return {"id": "poison", "duration": float(poison_coat.get("duration", 4.0)),
			"magnitude": float(poison_coat.get("dps", 0.0))}
	var venom := Uniques.worn_amount(equipment, DB, "venom")
	if venom > 0.0:
		return {"id": "poison", "duration": 4.0, "magnitude": venom}
	return {}


## Spends one strike of the coat after a swing that landed. Returns
## true when that was the last of the venom.
func spend_poison_strike() -> bool:
	if poison_coat.is_empty():
		return false
	var left := int(poison_coat.get("strikes", 0)) - 1
	if left <= 0:
		poison_coat = {}
		return true
	poison_coat["strikes"] = left
	return false


func _ready() -> void:
	attrs = Attributes.new()
	stats = StatBlock.new(attrs)
	cultivation = Cultivation.new()
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	Game.player = self
	for tech in DB.techniques:
		if not bool(tech.get("hidden", false)):
			technique_ids.append(String(tech.get("id", "")))
	bars = SkillBar.default_layout(technique_ids)
	spawn_point = global_position
	rebuild_stats()
	hp = hp_max


## Snapshot the passive rules read. Cheap on purpose: resolve() runs on every
## rebuild and on every condition threshold crossing.
func passive_state() -> Dictionary:
	return {
		"hp_ratio": hp / maxf(1.0, hp_max),
		"karma": Game.karma,
		"attrs": attrs,
		"realm": cultivation.realm,
		"physique_tier": Physiques.tier_of(physique_id),
		"affinities": cultivation.root_data().get("affinities", []),
	}


func active_passives() -> Array:
	# A title's gift (Directive 3: titles as passive sources) is owned from
	# the day its deed is done, but it rides the pipeline only while its
	# title is the one borne. Every other source applies as it always has.
	var borne_passive := Achievements.passive_of(Game.borne_title)
	var ids: Array = []
	for id in passives:
		var entry := Passives.find(String(id))
		if String(entry.get("source", "")) == "Title" and String(id) != borne_passive:
			continue
		ids.append(id)
	return Passives.resolve(ids, passive_state())


func dormant_passives() -> Array:
	return Passives.issues(passives, passive_state())


## The known passive arts whose mods ride the stat pipeline.
func _passive_techs() -> Array:
	var out: Array = []
	for id in technique_ids:
		var tech := DB.technique(String(id))
		if TechniqueCombat.kind_of(tech) == "passive":
			out.append(tech)
	return out


## The immortal body (True Immortal+) does not decay: past realm 10
## the calendar still turns, but it takes nothing from the flesh.
func _aging_decline() -> float:
	if Realms.is_immortal_body(cultivation.realm):
		return 0.0
	return Aging.decline(Game.age_years(), _lifespan_years())


func rebuild_stats() -> void:
	stats.rebuild(equipment, active_passives(), cultivation.realm, cultivation.attr_mult(), physique_id,
		Meridians.bonus_mods(cultivation.meridians), Realms.ability_mods(cultivation.realm),
		Enlightenments.mods(enlightenments), _aging_decline(),
		TechniqueCombat.buff_mods(active_buffs) + TechniqueCombat.passive_mods(_passive_techs())
		+ ([{"stat": "lifespan", "value": Game.lifespan_years_bonus}] if Game.lifespan_years_bonus > 0 else [])
		+ ([{"stat": "qi_max_pct", "value": -5.0 * float(Game.death_wounds)}] if Game.death_wounds > 0 else [])
		+ Daos.mods(dao_progress, cultivation.realm) + Uniques.set_mods(equipment, DB), physique_stage)
	# Condition is applied after the pipeline has summed every source, so a
	# rebuild can never compound it: a broken piece simply contributes nothing.
	for slot in Items.DURABLE_SLOTS:
		var worn_value: Variant = equipment.get(slot, {})
		if typeof(worn_value) != TYPE_DICTIONARY:
			continue
		var worn: Dictionary = worn_value
		if worn.is_empty() or not Items.is_broken(worn):
			continue
		if slot == "weapon":
			stats.flat_stats["weapon_damage"] = float(stats.flat_stats.get("weapon_damage", 0.0)) * Items.BROKEN_MULT
		else:
			# Per piece, never the whole sheet: several armour pieces are
			# worn now, and one broken piece must not strip the sound
			# ones. The broken piece's own base contribution is scaled
			# to the broken rate; nothing else moves.
			var own := float(worn.get("armor", 0.0))
			stats.flat_stats["armor"] = float(stats.flat_stats.get("armor", 0.0)) - own * (1.0 - Items.BROKEN_MULT)
	poise.set_maximum(Combat.poise_capacity(cultivation.realm, stats.get_attr("str")))
	_recalc_vitals()


## Lifespan this body will have once rebuilt. WIS is never reduced by aging, so
## the decline cannot feed back into its own lifespan.
## One lifespan path (Milestone 12): the StatBlock's computation
## is the only one — its realm is synced inside rebuild(), so
## this delegation cannot drift from the HUD's age line, the
## aging checks, or death itself.
func _lifespan_years() -> int:
	return stats.lifespan_years()


## Replaces the body only with a strictly better one; ties keep what you have.
func inherit_physique(id: String) -> bool:
	if Physiques.find(id).is_empty():
		return false
	if Physiques.tier_of(id) <= Physiques.tier_of(physique_id):
		return false
	physique_id = id
	physique_stage = 0
	rebuild_stats()
	Bus.player_stats_changed.emit()
	return true


## Ownership, not activation: quests and inheritances can grant a passive the
## body cannot use yet. It is kept and wakes when requirements are met.
func add_passive(id: String) -> bool:
	if id == "" or DB.passive(id).is_empty() or passives.has(id):
		return false
	passives.append(id)
	rebuild_stats()
	return true


## Cultivating by a method for the first time leaves its mark: the passive
## the method teaches (Directive 3 names methods as a passive source).
## Returns the passive id when one was newly granted, else "".
func practice_method(method_id: String) -> String:
	var passive_id := String(DB.by_id("method", method_id).get("passive", ""))
	if passive_id != "" and add_passive(passive_id):
		return passive_id
	return ""


## Voluntary learning (manuals, teachers): refuses what the body cannot use yet.
func try_learn_passive(id: String) -> Dictionary:
	if id == "" or Passives.find(id).is_empty():
		return {"ok": false, "reason": "unknown passive"}
	if passives.has(id):
		return {"ok": false, "reason": "already known"}
	var requirement := Passives.meets_requirements(Passives.find(id), passive_state())
	if not bool(requirement["ok"]):
		return {"ok": false, "reason": String(requirement["reason"])}
	passives.append(id)
	rebuild_stats()
	Bus.player_stats_changed.emit()
	return {"ok": true, "reason": ""}


## What an epiphany roll reads: realm, practised method, attributes.
func enlightenment_state() -> Dictionary:
	return {"realm": cultivation.realm, "method": cultivation.method_id, "attrs": attrs,
		"dao_stages": Daos.stage_map(dao_progress)}


## Every source of understanding funnels here so one place decides when an
## insight is due. Returns true only when an insight was actually learned.
## The state comprehension routing reads: the chosen focus, the road
## the method walks, the school of the weapon in hand, the land underfoot.
func dao_state() -> Dictionary:
	return {"focus": dao_focus, "method_id": cultivation.method_id,
		"weapon_school": String(weapon_type().get("school", "")),
		"biome": Game.current_biome}


func gain_comprehension(amount: float, channel: String = "") -> bool:
	# Dao comprehension (Primordial Dao): every source of understanding
	# arrives twice as deep.
	if Realms.dao_deepens(cultivation.realm):
		amount *= 2.0
	# A channeled gain also walks its road (M28): the insight accrues to
	# the path the channel belongs to, and crossing a stage threshold is
	# announced and rebuilt like any other growth.
	if channel != "" and amount > 0.0:
		var road := Daos.route(channel, dao_state())
		if road != "":
			var before := Daos.stage_for(float(dao_progress.get(road, 0.0)))
			dao_progress[road] = float(dao_progress.get(road, 0.0)) + amount
			var after := Daos.stage_for(float(dao_progress[road]))
			if after > before:
				Bus.toast.emit("Your %s deepens — %s." % [Daos.name_of(road), Daos.stage_name(after)])
				rebuild_stats()
				Bus.player_stats_changed.emit()
	if not cultivation.add_comprehension(amount):
		return false
	if not cultivation.is_enlightenment_ready():
		return false
	var generator: RandomNumberGenerator = Rng.stream("enlightenment", cultivation.realm, cultivation.enlightenment_attempts)
	var id := Enlightenments.pick(generator, enlightenment_state(), enlightenments)
	if id == "":
		# Nothing is in reach yet; keep the full meter for when it is.
		return false
	cultivation.enlightenment_attempts += 1
	cultivation.take_enlightenment()
	return add_enlightenment(id)


func add_enlightenment(id: String) -> bool:
	if not Enlightenments.learn(enlightenments, id):
		return false
	rebuild_stats()
	var entry := Enlightenments.find(id)
	Bus.toast.emit("Enlightenment: %s. %s" % [String(entry.get("name", id)), String(entry.get("desc", ""))])
	Bus.enlightenment_gained.emit(id)
	Bus.player_stats_changed.emit()
	return true


## Grant path (starting kit, manuals, inheritances, quest rewards): no checks,
## because a reward must never be lost to a requirement.
func learn_technique(id: String) -> bool:
	if id == "" or DB.technique(id).is_empty() or technique_ids.has(id):
		return false
	technique_ids.append(id)
	return true


func technique_state() -> Dictionary:
	return {"realm": cultivation.realm, "attrs": attrs}


## Voluntary path (teachers, observation): refuses what the body cannot use yet.
func try_learn_technique(id: String) -> Dictionary:
	if id == "" or DB.technique(id).is_empty():
		return {"ok": false, "reason": "unknown technique"}
	if technique_ids.has(id):
		return {"ok": false, "reason": "already known"}
	var check := Techniques.can_learn(id, technique_state())
	if not bool(check["ok"]):
		return check
	technique_ids.append(id)
	Bus.cultivation_changed.emit()
	return {"ok": true, "reason": ""}


func mastery_xp(id: String) -> int:
	return int(technique_xp.get(id, 0))


func mastery_tier(id: String) -> int:
	return Mastery.tier_for(mastery_xp(id))


func mastery_label(id: String) -> String:
	return Mastery.label(mastery_tier(id))


## The stronger variation mastery unlocks, or "" when the art has none.
func evolution_target(id: String) -> String:
	return String(DB.technique(id).get("evolves_to", ""))


## Evolution is mastery's reward (Directive s.4: stronger variations through
## mastery): a Perfected art whose variation exists and is not already known.
func can_evolve(id: String) -> bool:
	if not technique_ids.has(id):
		return false
	var target := evolution_target(id)
	if target == "" or DB.technique(target).is_empty() or technique_ids.has(target):
		return false
	return mastery_tier(id) >= Mastery.MAX_TIER


func evolve_technique(id: String) -> Dictionary:
	if not can_evolve(id):
		return {"ok": false, "reason": "not ready"}
	var target := evolution_target(id)
	var old_name := String(DB.technique(id).get("name", id))
	technique_ids[technique_ids.find(id)] = target
	for slot in bars.size():
		if String(bars[slot]) == id:
			bars[slot] = target
	# The new art is no stranger: it opens at Adept, carrying the old art's
	# discipline rather than its full perfection.
	technique_xp[target] = Mastery.total_xp(2)
	technique_xp.erase(id)
	# The evolved art keeps its root's character: affixes transfer.
	if technique_affixes.has(id):
		technique_affixes[target] = technique_affixes[id]
		technique_affixes.erase(id)
	tech_cooldowns.erase(id)
	rebuild_stats()
	Bus.toast.emit("%s evolves into %s." % [old_name, String(DB.technique(target).get("name", target))])
	Bus.cultivation_changed.emit()
	Bus.player_stats_changed.emit()
	return {"ok": true, "reason": "", "target": target}


func add_technique_xp(id: String, amount: int) -> void:
	if amount <= 0 or DB.technique(id).is_empty():
		return
	var before := mastery_tier(id)
	var after_xp := Mastery.clamp_xp(mastery_xp(id) + amount)
	if after_xp == mastery_xp(id):
		return
	technique_xp[id] = after_xp
	if mastery_tier(id) != before:
		var tech := DB.technique(id)
		Bus.toast.emit("%s — %s (%d)." % [String(tech.get("name", id)), mastery_label(id), mastery_tier(id)])
		_maybe_roll_affix(id, before, mastery_tier(id))


## Affix slots open as mastery deepens (tiers 3 and 5): the art takes a
## character of its own, rolled once from what its kind, school and tags
## allow, and kept. Passive and cultivation arts never cast, so they
## never take affixes.
func _maybe_roll_affix(id: String, before: int, after: int) -> void:
	var tech := DB.technique(id)
	if not TechniqueCombat.is_castable(TechniqueCombat.kind_of(tech)):
		return
	for tier in [3, 5]:
		if before < tier and after >= tier:
			var owned: Array = technique_affixes.get(id, [])
			var rolled := Affixes.roll_technique(tech, owned, int(hash("%s|%d|%d" % [id, tier, Game.kills])))
			if rolled != "":
				technique_affixes[id] = owned + [rolled]
				Bus.toast.emit("%s takes an affix: %s." % [String(tech.get("name", id)), Affixes.technique_name(rolled)])


func technique_affix_names(id: String) -> Array:
	var out: Array = []
	for affix_id in technique_affixes.get(id, []):
		out.append(Affixes.technique_name(String(affix_id)))
	return out


## Watch a technique being performed. Returns {ok, reason, progress, learned}.
## Progress persists, so watching across sessions still finishes the lesson.
func observe_technique(id: String) -> Dictionary:
	if id == "" or DB.technique(id).is_empty():
		return {"ok": false, "reason": "unknown technique", "progress": 0.0, "learned": false}
	if technique_ids.has(id):
		return {"ok": false, "reason": "already known", "progress": 1.0, "learned": false}
	var check := Techniques.can_learn(id, technique_state())
	if not bool(check["ok"]):
		return {"ok": false, "reason": String(check["reason"]), "progress": 0.0, "learned": false}
	var count := int(observed.get(id, 0)) + 1
	observed[id] = count
	if count < Techniques.OBSERVE_REQUIRED:
		return {"ok": true, "reason": "", "progress": Techniques.observation_progress(count), "learned": false}
	var learned := try_learn_technique(id)
	if bool(learned["ok"]):
		observed.erase(id)
		return {"ok": true, "reason": "", "progress": 1.0, "learned": true}
	return {"ok": false, "reason": String(learned["reason"]), "progress": 0.0, "learned": false}


func _process(delta: float) -> void:
	_arc_flash = maxf(0.0, _arc_flash - delta)
	_step_flash = maxf(0.0, _step_flash - delta)
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	_hurt_pulse = maxf(0.0, _hurt_pulse - CombatFeel.VIGNETTE_DECAY * delta)
	if _iframes > 0.0 and int(Time.get_ticks_msec() / 60.0) % 2 == 0:
		modulate.a = 0.55
	else:
		modulate.a = 1.0
	regenerate(delta)
	_refresh_passive_conditions()
	_sync_animation(delta)
	queue_redraw()


## Situational passives (wounded, karma) only change at thresholds, so the stat
## pipeline is rebuilt on the crossing and not per frame.
func _refresh_passive_conditions() -> void:
	var wounded := hp / maxf(1.0, hp_max) < Passives.WOUNDED_RATIO
	if wounded != _was_wounded or Game.karma != _last_karma:
		_was_wounded = wounded
		_last_karma = Game.karma
		rebuild_stats()


## Out-of-combat health regeneration. Attacking or having just been hit stops it,
## so a fight is never a healing race against the player's own stats.
func regenerate(delta: float) -> void:
	if hp <= 0.0 or hp >= hp_max:
		return
	if _attack_state != "idle" or _hurt_flash > 0.0:
		return
	var amount := stats.health_regen() * delta
	if amount <= 0.0:
		return
	hp = minf(hp_max, hp + amount)
	Bus.player_stats_changed.emit()


func _move_ratio() -> float:
	return velocity.length() / maxf(1.0, stats.move_speed())


## The host notes a landed use of the world; the body shows it briefly.
func note_interact() -> void:
	_interact_timer = 0.35


## Animation reads the same state the combat machine uses, so a strike pose
## cannot be shown on a frame that cannot hit. A technique that works at a
## distance or on the spirit is a cast, not a swing: the frame machine runs
## both, and the kind tells them apart.
func _sync_animation(delta: float) -> void:
	var casting := false
	if _attack_state != "idle":
		var kind := TechniqueCombat.kind_of(current_technique())
		casting = kind == "spell" or kind == "projectile" or kind == "summon" \
			or kind == "ward" or kind == "heal" or kind == "transformation"
	animator.update(delta, _move_ratio(), _sprinting, _attack_state != "idle" and not casting,
		_dodge_timer > 0.0, _hurt_flash > 0.0, _meditating, false,
		casting, is_guarding(), _interact_timer > 0.0, false)
	_present_sprite()


## The appearance's layer bases — the one path law for how a stored
## appearance becomes art. The world sprite is fed from here, and the
## character sheet's paper doll reads the same bases, so if how
## character models are stored ever changes, both move together.
func appearance_bases() -> Dictionary:
	var root := "res://assets/art-studio/assets/characters/player/"
	var base := root + "player_founder" if appearance.robe == 2 \
		else root + "colourways/robe_%d/player_founder" % appearance.robe
	var hair_base := "" if appearance.hair == 0 else \
		root + "colourways/hair_%d/overlay/player_founder" % appearance.hair
	var skin_base := "" if appearance.skin == 0 else \
		root + "colourways/skin_%d/overlay/player_founder" % appearance.skin
	return {"base": base, "hair": hair_base, "skin": skin_base}


## The composed layer stack for this appearance and equipment (W23):
## the one path law for how a stored appearance becomes art. The world
## sprite is fed from here, and the creator preview, the character
## sheet's paper doll and the Record portrait read the same layers, so
## every surface shows the same person.
func appearance_layers() -> Array:
	return Wardrobe.layers_for(appearance, equipment, Game.origin_id, DB)


## A cheap signature of everything that can change the composed look:
## identity fields, the origin kit, the worn bases in the visual slots
## and the cosmetic overrides.
func _appearance_key() -> String:
	var worn: Array = []
	for slot in ["weapon", "armor", "helmet"]:
		var inst: Variant = equipment.get(slot, {})
		worn.append(String(inst.get("base", "")) if typeof(inst) == TYPE_DICTIONARY else "")
	return "%d|%d|%s|%d|%d|%s|%s|%s|%s|%s" % [
		appearance.body, appearance.skin_tone, appearance.hair_style,
		appearance.hair_color, appearance.eyes, Game.origin_id,
		worn[0], worn[1], worn[2], str(appearance.cosmetic)]


## The cosmetic looks a category offers this player: the worn look,
## the visuals of owned items, and the wardrobe's open cosmetics.
func cosmetic_options(category: String) -> Array:
	var owned: Array = []
	var held: Array = []
	held.append_array(inventory)
	held.append_array(equipment.values())
	for inst in held:
		if typeof(inst) != TYPE_DICTIONARY:
			continue
		var base := DB.by_id("base", String(inst.get("base", "")))
		var visual := String(base.get("visual", ""))
		if visual == "" and category == "weapon":
			visual = String(Wardrobe.WEAPON_TYPE_VISUALS.get(
				String(base.get("weapon_type", "")), ""))
		if visual != "":
			owned.append(visual)
	return Wardrobe.cosmetic_options(category, owned, DB)


## Cycles the cosmetic override in one category; returns the new
## look's display name for the toast. Stats never move — only the
## visual id the resolver returns.
func cycle_cosmetic(category: String, direction: int) -> String:
	var options := cosmetic_options(category)
	if options.is_empty():
		return "Worn item"
	var idx := options.find(String(appearance.cosmetic.get(category, "")))
	idx = wrapi(idx + direction, 0, options.size())
	appearance.cosmetic[category] = String(options[idx])
	return Wardrobe.visual_name(String(options[idx]), DB)


## Feeds the Art Studio sprite the same state the pose Animator just
## took. Since W23 the player is composed from the wardrobe stack:
## equipping a robe, helm or weapon changes the sprite the moment
## the equipment dict changes, because the signature above does.
func _present_sprite() -> void:
	if _sprite == null:
		_sprite = ActorSprite.new()
		add_child(_sprite)
	var key := _appearance_key()
	if key != _sprite_key:
		_sprite_key = key
		_sprite.configure_layers(appearance_layers())
	_sprite.present(_facing, animator, _move_ratio(), _attack_state, _attack_overall_ratio())
	# The hurt flash reaches the textured body too (W19): the drawn
	# body's red repaint never touched the sprite, so a hit on a
	# textured player showed only in the HP bar.
	if _hurt_flash > 0.0:
		_sprite.apply_flash(CombatFeel.HURT_FLASH_COLOR,
			CombatFeel.flash_strength(_hurt_flash, 0.18))
	else:
		_sprite.clear_flash()


## The current hurt pulse, for the HUD's edge vignette (W19).
func hurt_pulse() -> float:
	return _hurt_pulse


## Flinches the eye (W19). The camera is the player's own child; a body
## with no camera (a test double) simply does not shake.
func _shake_camera(amount: float) -> void:
	if amount <= 0.0:
		return
	var rig := get_node_or_null("Camera") as CameraRig
	if rig != null:
		rig.add_shake(amount)


func _attack_swing() -> float:
	if _attack_state == "idle":
		return 0.0
	var ratio := 1.0 - clampf(_attack_timer / maxf(0.001, _attack_phase_total), 0.0, 1.0)
	return Animator.attack_swing(_attack_state, ratio)


## Progress through the whole swing, 0..1 across startup / active /
## recovery (W22): the sprite's fluid attack frames key off this, so
## anticipation plays during startup, the strike frame owns the
## active phase, and follow-through / recovery close it out. The
## phase windows are presentation bands only — hit resolution still
## runs on Combat's own phase timing, untouched.
func _attack_overall_ratio() -> float:
	if _attack_state == "idle":
		return -1.0
	var frac := clampf(1.0 - _attack_timer / maxf(0.001, _attack_phase_total), 0.0, 1.0)
	match _attack_state:
		"startup":
			return lerpf(0.0, 0.35, frac)
		"active":
			return lerpf(0.35, 0.60, frac)
		"recovery":
			return lerpf(0.60, 1.0, frac)
	return -1.0


func _physics_process(delta: float) -> void:
	# A landed blow freezes the fight for a few hundredths of a second. The timer
	# is ticked by the run in real time, so no engine clock is involved and the
	# body simply stands still.
	if Game.hitstop.is_frozen():
		velocity = Vector2.ZERO
		return
	_tick_timers(delta)

	# A broken guard overrides input: the body is carried by the blow until it
	# recovers, which is what makes poise a real combat resource.
	if poise.is_staggered():
		_sprinting = false
		velocity = _knock
		move_and_slide()
		return

	# Cultivating ends the moment the cultivator chooses: the meditate
	# key again, a step in any direction, a dodge or an interaction.
	# These are read here, before the tick, because the early return
	# below used to swallow every one of them — short of swinging a
	# technique or taking a hit, there was no way out.
	var rose_from_cultivation := false
	if _meditating:
		if Input.is_action_just_pressed("meditate"):
			toggle_meditation()
			rose_from_cultivation = true
		elif Input.get_vector("move_left", "move_right", "move_up", "move_down") != Vector2.ZERO \
				or Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("interact"):
			toggle_meditation()
	if _meditating:
		velocity = Vector2.ZERO
		var gained := meditate_tick(delta)
		if gained > 0.0:
			cultivation_changed()
			if cultivation.is_full(stats):
				if cultivation.is_peak():
					if not _peak_notified:
						_peak_notified = true
						Bus.toast.emit("Peak of %s. Press G to face your tribulation." % cultivation.realm_name())
				else:
					if cultivation.advance_sublevel(stats):
						_grow_from_sublevel()
					_peak_notified = false
					Bus.toast.emit("Advanced to %s." % cultivation.stage_label())
		move_and_slide()
		return

	# Passive Qi regeneration: slow recovery between fights.
	if cultivation.regenerate(stats, delta) > 0.0:
		cultivation_changed()

	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")

	if Input.is_action_just_pressed("attack"):
		try_attack()
	if Input.is_action_just_pressed("light_attack"):
		try_light_attack()
	# The ward is a hold, not a press: it rises on the first held frame and drops
	# the moment the key is released, so the stance never sticks.
	var wants_guard := Input.is_action_pressed("block")
	if wants_guard and not _guard_held and _attack_state == "idle":
		set_guard(true)
	elif not wants_guard:
		set_guard(false)
	if Input.is_action_just_pressed("dodge"):
		try_dodge(input_dir)
	if Input.is_action_just_pressed("meditate") and not rose_from_cultivation:
		toggle_meditation()
	if Input.is_action_just_pressed("toggle_flight"):
		toggle_flight()
	if Input.is_action_just_pressed("cycle_dao_focus"):
		cycle_dao_focus()

	if _dodge_timer > 0.0:
		move_and_slide()
		return

	# Chill is a movement rule, not a stat: the stat pipeline is untouched and
	# the slow ends with the status.
	var speed := stats.move_speed() * Status.speed_multiplier(statuses)
	if flying:
		speed *= Realms.FLIGHT_SPEED_MULT
	_update_sprint(input_dir)
	speed = Motion.sprint_speed(speed, _sprinting)
	if _attack_state != "idle":
		speed *= 0.45
	if is_guarding():
		speed *= GUARD_MOVE_MULT
	var desired := input_dir.normalized() * speed
	velocity = Motion.approach(velocity, desired, ACCELERATION, DECELERATION, delta)
	if input_dir != Vector2.ZERO:
		_facing = _aim_dir()
	move_and_slide()


## Aims with the right stick when one is pushed, otherwise with the mouse.
func _aim_dir() -> Vector2:
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if stick.length() > AIM_DEADZONE:
		return stick.normalized()
	var to_mouse := get_global_mouse_position() - global_position
	if to_mouse.length() < 4.0:
		return _facing
	return to_mouse.normalized()


func _tick_timers(delta: float) -> void:
	_combat_timer = maxf(0.0, _combat_timer - delta)
	# The sky is paid for by the second; an empty dantian ends the flight
	# wherever the body happens to be.
	if flying:
		cultivation.qi = maxf(0.0, cultivation.qi - Realms.FLIGHT_QI_PER_SEC * delta)
		if cultivation.qi <= 0.0:
			flying = false
			Bus.toast.emit("Your qi gives out; you drop from the sky.")
	# The domain (Mahayana+) manifests in combat and presses on every
	# foe within reach — burn and chill through the status machinery —
	# for a qi tithe. An empty dantian collapses it like the flight.
	domain_active = Realms.can_project_domain(cultivation.realm) \
		and _combat_timer > 0.0 and cultivation.qi > 0.0 and is_inside_tree()
	if domain_active:
		cultivation.qi = maxf(0.0, cultivation.qi - Realms.DOMAIN_QI_PER_SEC * delta)
		_domain_accum += delta
		if _domain_accum >= Realms.DOMAIN_TICK:
			_domain_accum = 0.0
			for node in get_tree().get_nodes_in_group("enemy"):
				var body := node as Dummy
				if body == null or body.state == "dead":
					continue
				if global_position.distance_to(body.global_position) > Realms.DOMAIN_RADIUS:
					continue
				for payload in Realms.domain_payloads(cultivation.realm):
					body.statuses = Status.apply(body.statuses, payload)
	# Stillness is the formation method's fuel: unbroken quiet, out of combat
	# and at rest, accrues; any movement or fight breaks the array.
	if velocity.length() > 8.0 or _combat_timer > 0.0 or _attack_state != "idle":
		_still_seconds = 0.0
	else:
		_still_seconds += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	# Each art gathers on its own clock, so a bar can show one slot recovering
	# while the next is ready.
	if not tech_cooldowns.is_empty():
		var expired: Array = []
		for id in tech_cooldowns.keys():
			var left := maxf(0.0, float(tech_cooldowns[id]) - delta)
			if left <= 0.0:
				expired.append(id)
			else:
				tech_cooldowns[id] = left
		for id in expired:
			tech_cooldowns.erase(id)
	_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)
	_dodge_timer = maxf(0.0, _dodge_timer - delta)
	_iframes = maxf(0.0, _iframes - delta)
	_guard_broken = maxf(0.0, _guard_broken - delta)
	_parry_flash = maxf(0.0, _parry_flash - delta)
	# A body art expires exactly like a stance: the clock runs, the pipeline is
	# rebuilt once at the end, and nothing about it is written to a save.
	if not active_buffs.is_empty():
		var living := TechniqueCombat.tick_buffs(active_buffs, delta)
		if living.size() != active_buffs.size():
			active_buffs = living
			rebuild_stats()
			Bus.toast.emit("Your body art fades.")
			Bus.player_stats_changed.emit()
		else:
			active_buffs = living
		_sync_form_visual()
	if not active_heals.is_empty():
		var ticked := TechniqueCombat.tick_heals(active_heals, delta)
		active_heals = ticked["entries"]
		for pulse in ticked["pulses"]:
			if hp > 0.0:
				heal(float(pulse))
	if _shield_timer > 0.0:
		_shield_timer -= delta
		if _shield_timer <= 0.0:
			_shield_hp = 0.0
	_interact_timer = maxf(0.0, _interact_timer - delta)
	_tick_statuses(delta)
	if _guard_held:
		_guard_time += delta
	poise.tick(delta)
	_knock = _knock.move_toward(Vector2.ZERO, 900.0 * delta)
	_combo_elapsed += delta
	_tick_attack(delta)


func _tick_attack(delta: float) -> void:
	if _attack_state == "idle":
		return
	_attack_timer -= delta
	if _attack_timer > 0.0:
		return
	var frames: Dictionary = _current_attack.get("frames", {})
	var speed := _attack_speed()
	_attack_state = Combat.next_phase(_attack_state)
	match _attack_state:
		"active":
			_attack_timer = Combat.phase_seconds(frames, "active", speed)
			_attack_phase_total = _attack_timer
			_strike()
		"recovery":
			_attack_timer = Combat.phase_seconds(frames, "recovery", speed,
				stats.recovery_reduction())
			_attack_phase_total = _attack_timer
			if bool(_current_attack.get("light", false)):
				# A weapon chain is free, so its only gate is the short swing pause.
				_cooldown = float(_current_attack.get("cooldown", 0.06))
			else:
				var tech_id := String(_current_attack.get("id", ""))
				# A short shared pause keeps two techniques from blurring into one
				# press; the art's own cooldown is tracked per technique.
				_cooldown = SkillBar.SWING_PAUSE
				_start_technique_cooldown(tech_id)


## Phase speed for the running attack. A weapon category's own speed multiplier
## stacks with attack speed, so a saber winds up slower and a fist faster.
func _attack_speed() -> float:
	return stats.attack_speed() * maxf(0.1, float(_current_attack.get("speed_mult", 1.0)))


func current_technique() -> Dictionary:
	if technique_ids.is_empty():
		return {}
	var index := clampi(selected_technique, 0, technique_ids.size() - 1)
	return DB.technique(String(technique_ids[index]))


func current_technique_kind() -> String:
	return TechniqueCombat.kind_of(current_technique())


## The art as a cast would throw it: the record with this art's own
## affixes applied — the very dictionary the cast path builds, shared
## so no display can price a different art than the body throws.
func effective_technique(tech_id: String) -> Dictionary:
	return Affixes.effective(DB.technique(tech_id), technique_affixes.get(tech_id, []))


## What a cast of this art would actually cost: the effective cost
## under mastery and realm weave — the cast's own formula, in one place.
func cast_cost(tech_id: String) -> float:
	var tech := effective_technique(tech_id)
	if tech.is_empty():
		return 0.0
	return float(tech.get("qi_cost", 0.0)) * Mastery.qi_mult(mastery_tier(tech_id)) \
		* Realms.technique_mult(cultivation.realm)


## A technique's own cooldown after affixes, mastery, gear and realm weave.
## The gate and the HUD both read this one function, so a slot can never
## show a timer the body does not honour — and an art's cooldown affix
## counts here, as the cast's effective art always said it should.
func technique_cooldown(tech_id: String) -> float:
	var tech := effective_technique(tech_id)
	if tech.is_empty():
		return 0.0
	return float(tech.get("cooldown", 0.4)) * (1.0 - stats.cooldown_reduction()) \
		* Mastery.cooldown_mult(mastery_tier(tech_id)) * Realms.technique_mult(cultivation.realm)


func cooldown_left(tech_id: String) -> float:
	return maxf(0.0, float(tech_cooldowns.get(tech_id, 0.0)))


func _start_technique_cooldown(tech_id: String) -> void:
	if tech_id == "" or DB.technique(tech_id).is_empty():
		return
	var full := technique_cooldown(tech_id)
	if full > 0.0:
		tech_cooldowns[tech_id] = full


func slot_cooldown_left(index: int) -> float:
	var tech_id := bar_slot(index)
	return 0.0 if tech_id == "" else cooldown_left(tech_id)


func slot_cooldown_ratio(index: int) -> float:
	var tech_id := bar_slot(index)
	if tech_id == "":
		return 0.0
	return SkillBar.cooldown_ratio(cooldown_left(tech_id), technique_cooldown(tech_id))


## Keep the saved layout honest: drop arts the body no longer knows and close
## duplicates. Empty slots stay empty, because they are an arrangement.
func reconcile_bars() -> void:
	bars = SkillBar.reconcile(bars, technique_ids)
	active_bar = clampi(active_bar, 0, SkillBar.BAR_COUNT - 1)
	selected_technique = clampi(selected_technique, 0, maxi(0, technique_ids.size() - 1))


func bar_slot(index: int) -> String:
	return SkillBar.slot_tech(bars, index)


func active_bar_slots() -> Array:
	var slots: Array = []
	for i in SkillBar.SLOTS_PER_BAR:
		slots.append(bar_slot(SkillBar.index_of(active_bar, i)))
	return slots


func set_active_bar(bar: int) -> int:
	active_bar = clampi(bar, 0, SkillBar.BAR_COUNT - 1)
	return active_bar


func cycle_bar(step: int) -> int:
	active_bar = SkillBar.wrap_bar(active_bar, step)
	return active_bar


## 1-6 within the active bar. Returns false when the slot holds nothing.
func select_slot(index: int) -> bool:
	var tech_id := bar_slot(index)
	if tech_id == "" or not technique_ids.has(tech_id):
		return false
	selected_technique = technique_ids.find(tech_id)
	return true


func select_bar_slot(slot: int) -> bool:
	return select_slot(SkillBar.index_of(active_bar, slot))


## Place a known art, moving it out of any slot it already held.
func assign_slot(index: int, tech_id: String) -> bool:
	if index < 0 or index >= SkillBar.SLOT_COUNT:
		return false
	if tech_id != "" and not technique_ids.has(tech_id):
		return false
	bars = SkillBar.assign(bars, index, tech_id)
	return true


func move_slot(from_index: int, to_index: int) -> bool:
	if from_index < 0 or to_index < 0 or from_index >= SkillBar.SLOT_COUNT or to_index >= SkillBar.SLOT_COUNT:
		return false
	if bar_slot(from_index) == "":
		return false
	bars = SkillBar.swap(bars, from_index, to_index)
	return true


func clear_slot(index: int) -> bool:
	if index < 0 or index >= SkillBar.SLOT_COUNT or bar_slot(index) == "":
		return false
	bars = SkillBar.assign(bars, index, "")
	return true


func slot_for(tech_id: String) -> int:
	return SkillBar.find_slot(bars, tech_id)


## Known arts sitting on no bar; the HUD and the arrangement panel list them.
func known_off_bar() -> Array:
	# The roster feeds the loadout's slots, so it lists castable arts only:
	# passive and cultivation arts are always on and never take a slot.
	var out: Array = []
	for id in SkillBar.unplaced(technique_ids, bars):
		if TechniqueCombat.is_castable(TechniqueCombat.kind_of(DB.technique(String(id)))):
			out.append(id)
	return out


## Q brings the next known technique to hand. The bars hold eighteen slots, so
## cycling is how an art that sits on no bar, or was learned after every slot
## was full, stays reachable.
func cycle_technique() -> String:
	if technique_ids.is_empty():
		return ""
	# Only castable arts come to hand; passive and cultivation arts are
	# always on and are skipped over.
	for step in technique_ids.size():
		selected_technique = (clampi(selected_technique, 0, technique_ids.size() - 1) + 1) % technique_ids.size()
		if TechniqueCombat.is_castable(current_technique_kind()):
			break
	# Follow the art across bars, so the HUD shows the bar it actually sits on.
	var slot := slot_for(String(current_technique().get("id", "")))
	if slot >= 0:
		active_bar = SkillBar.bar_of(slot)
	return String(current_technique().get("name", ""))


func active_buff_labels() -> Array:
	return TechniqueCombat.buff_labels(active_buffs)


## The equipped weapon's category. Unarmed is a real moveset, not a fallback.
func weapon_type_id() -> String:
	return Weapons.type_id_for(equipment.get("weapon", {}))


func weapon_type() -> Dictionary:
	return Weapons.find(weapon_type_id())


func weapon_type_name() -> String:
	return String(weapon_type().get("name", "Unarmed"))


## The chain step the next light strike would take, for the HUD.
func next_combo_step() -> int:
	var type := weapon_type()
	var list: Array = type.get("moves", [])
	if list.is_empty():
		return 0
	var window := float(type.get("combo_window", 0.75))
	return Weapons.next_combo(_combo_index, _combo_elapsed, window, list.size())


## Name of the strike the next press would perform, including the live chain
## window, so the HUD never promises a step a late press would not take.
func next_move_name() -> String:
	var type := weapon_type()
	var list: Array = type.get("moves", [])
	if list.is_empty():
		return ""
	var index := next_combo_step()
	var entry: Variant = list[clampi(index, 0, list.size() - 1)]
	return String((entry as Dictionary).get("name", "")) if typeof(entry) == TYPE_DICTIONARY else ""


func try_attack() -> void:
	if _attack_state != "idle" or _cooldown > 0.0 or is_guarding():
		return
	if _meditating:
		toggle_meditation()
		return
	var tech := current_technique()
	if tech.is_empty():
		return
	if not TechniqueCombat.is_castable(TechniqueCombat.kind_of(tech)):
		return
	var tech_id := String(tech.get("id", ""))
	# Affixes ride the cast: the effective art carries their adjustments to
	# cost, cooldown, damage, healing and status alike.
	tech = effective_technique(tech_id)
	if cooldown_left(tech_id) > 0.0:
		return
	var cost := float(tech.get("qi_cost", 0.0)) * Mastery.qi_mult(mastery_tier(tech_id)) \
		* Realms.technique_mult(cultivation.realm)
	if cultivation.qi < cost:
		Bus.toast.emit("Not enough Qi.")
		return
	cultivation.qi -= cost
	_current_attack = tech
	# A technique ends a weapon chain: the two attacks never blur together.
	_combo_index = -1
	_combo_elapsed = 100.0
	_attack_state = "startup"
	var frames: Dictionary = tech.get("frames", {})
	_attack_timer = Combat.phase_seconds(frames, "startup", stats.attack_speed())
	_attack_phase_total = _attack_timer
	_facing = _aim_dir()
	cultivation_changed()
	Bus.technique_cast.emit(tech_id, TechniqueCombat.kind_of(tech))
	Bus.swing_made.emit(true)


## The equipped weapon's own strike: free, chained and available at any realm.
## Light strikes and techniques share the frame machine but never the same press,
## so a weapon is a real alternative to spending Qi.
func try_light_attack() -> bool:
	if _attack_state != "idle" or _cooldown > 0.0 or _dodge_timer > 0.0 or is_guarding():
		return false
	if _meditating:
		toggle_meditation()
		return false
	var type := weapon_type()
	var list: Array = type.get("moves", [])
	if list.is_empty():
		return false
	var window := float(type.get("combo_window", 0.75))
	_combo_index = Weapons.next_combo(_combo_index, _combo_elapsed, window, list.size())
	_combo_elapsed = 0.0
	_current_attack = Weapons.attack_payload(type, _combo_index)
	if _current_attack.is_empty():
		return false
	_attack_state = "startup"
	var frames: Dictionary = _current_attack.get("frames", {})
	_attack_timer = Combat.phase_seconds(frames, "startup", _attack_speed())
	_attack_phase_total = _attack_timer
	_facing = _aim_dir()
	Bus.swing_made.emit(false)
	return true


## Resolve the blow first, then hand it to the technique's delivery. Every kind
## carries the same numbers, so a spell or a summon cannot quietly skip crit,
## poise, penetration or lifesteal.
func _resolve_strike(attack: Dictionary) -> Dictionary:
	_attack_counter += 1
	var is_light := bool(attack.get("light", false))
	var crit_roll := float(Rng.roll_float("crit", Game.kills * 1000 + _attack_counter, cultivation.realm))
	var is_crit := crit_roll < stats.crit_chance()
	var tech_id := String(attack.get("id", ""))
	var raw := 0.0
	if is_light and bool(attack.get("spiritual", false)):
		raw = Damage.spirit_strike(attack, stats, stats.weapon_damage())
	elif is_light:
		raw = Damage.weapon_strike(attack, stats, stats.weapon_damage())
	else:
		raw = Damage.technique_damage(attack, stats, stats.weapon_damage(),
			Mastery.damage_mult(mastery_tier(tech_id)))
	if is_crit:
		raw *= stats.crit_multiplier()
	var split := Damage.convert_split(raw, stats.pct("lightning_damage_pct"), cultivation.realm)
	if is_light and bool(attack.get("spiritual", false)):
		split = Damage.spirit_split(raw, stats.pct("lightning_damage_pct"))
	return {
		"amount": float(split["physical"]),
		"lightning": float(split["lightning"]),
		"crit": is_crit,
		"power": float(cultivation.realm),
		"poise": Damage.poise_damage(attack, stats),
		"knock": Damage.knockback(attack, stats),
		"penetration": stats.penetration_fraction(),
		"lifesteal": float(attack.get("lifesteal", 0.0)) + stats.lifesteal(),
		# Carried by every delivery so a projectile or a spell lands the same
		# critical flag, status payload and weight as a melee blow.
		"critical": is_crit,
		"heavy": not is_light,
		"status": attack.get("status", {}),
	}


func _strike() -> void:
	var attack := _current_attack
	if attack.is_empty():
		return
	var kind := TechniqueCombat.kind_of(attack)
	var is_light := bool(attack.get("light", false))
	var tech_id := String(attack.get("id", ""))
	var strike := _resolve_strike(attack)
	if kind != "buff" and kind != "movement" and kind != "heal" \
			and kind != "transformation" and kind != "ward":
		_wear("weapon", Items.WEAR_PER_STRIKE)
	if not is_light:
		add_technique_xp(tech_id, Mastery.XP_PER_HIT)
	var box: Dictionary = attack.get("hitbox", {})
	_combat_timer = 6.0
	_arc_flash = 0.13
	_arc_radius = float(box.get("radius", 70.0))
	_arc_angle = deg_to_rad(float(box.get("angle", 120.0)))
	var tint := Color(String(attack.get("color", "#7fd3e0")))
	if is_light and String(attack.get("delivery", "")) == "projectile":
		var arrow := Projectile.new()
		arrow.setup(_facing, TechniqueCombat.projectile_of(attack), strike, tint)
		_spawn_effect(arrow, global_position)
		return
	match kind:
		"projectile":
			var bolt_spec := TechniqueCombat.projectile_of(attack)
			var bolt := Projectile.new()
			bolt.setup(_facing, bolt_spec, strike, tint)
			_spawn_effect(bolt, global_position)
		"spell":
			var zone_spec := TechniqueCombat.spell_of(attack)
			var zone := SpellZone.new()
			zone.setup(zone_spec, strike, tint)
			_spawn_effect(zone, TechniqueCombat.spell_center(global_position, _facing, zone_spec))
		"summon":
			var pack_spec := TechniqueCombat.summon_of(attack)
			for offset in TechniqueCombat.summon_offsets(int(pack_spec["count"])):
				var beast := Summon.new()
				beast.setup(pack_spec, strike, tint, String(attack.get("name", "Spirit Beast")))
				_spawn_effect(beast, global_position + (offset as Vector2))
		"buff":
			_apply_buff(attack)
			_arc_radius = RADIUS + 20.0
			_arc_angle = TAU
			_arc_flash = 0.3
		"movement":
			_slide_step(attack)
			_arc_flash = 0.0
		"heal":
			_apply_heal(attack)
			_arc_radius = RADIUS + 30.0
			_arc_angle = TAU
			_arc_flash = 0.3
		"transformation":
			_apply_form(attack)
			_arc_radius = RADIUS + 24.0
			_arc_angle = TAU
			_arc_flash = 0.3
		"ward":
			_apply_ward(attack)
			_arc_radius = RADIUS + 24.0
			_arc_angle = TAU
			_arc_flash = 0.3
		_:
			_resolve_melee(attack, strike)


func _resolve_melee(attack: Dictionary, strike: Dictionary) -> void:
	var box: Dictionary = attack.get("hitbox", {})
	var lifesteal := float(strike.get("lifesteal", 0.0))
	var critical := bool(strike.get("critical", false))
	var heavy := bool(strike.get("heavy", false))
	var status_payload: Dictionary = strike.get("status", {})
	## Lifesteal heals once per swing, from the first blow that lands — the
	## spell zone's `leeched` rule. It must never end the swing early: an arc
	## that stops at its first body is not an arc.
	var leeched := false
	## The Hungry Flame's tithe (Itemization Phase J): Qi for a
	## landed swing, once per swing, on the same shape as lifesteal.
	var ember_qi := Uniques.worn_amount(equipment, DB, "qi_on_hit")
	var embered := false
	## A poisoned edge spends one strike per swing that lands, however
	## many bodies the swing cuts — the same once-per-swing shape.
	var coated := false
	for enemy in Combat.targets(global_position, _facing, box, get_tree().get_nodes_in_group("enemy"), RADIUS):
		var final := Damage.resolve(float(strike["amount"]), 0.0, float(strike["power"]))
		var dealt := 0.0
		if enemy.has_method("take_hit"):
			dealt = float(enemy.take_hit(final, _facing.normalized() * float(strike["knock"]),
				float(strike["poise"]), float(strike["penetration"]), status_payload))
			# The converted share lands as lightning: no knock, no poise,
			# and nine-tenths of the armour simply is not there for it.
			var bolt := float(strike.get("lightning", 0.0))
			if bolt > 0.0:
				dealt += float(enemy.take_hit(Damage.resolve(bolt, 0.0, float(strike["power"])),
					Vector2.ZERO, 0.0, 0.9, {}))
		if dealt <= 0.0:
			continue
		Bus.hit_landed.emit(enemy, dealt, critical, Status.id_of(status_payload))
		Bus.player_landed_hit.emit(enemy)
		# A killing blow earns the longer freeze (W19), and a critical
		# kill thumps the camera — feedback only; the blow was settled
		# by the take_hit above.
		var killed: bool = enemy.has_method("is_dead") and bool(enemy.is_dead())
		Game.hitstop.punch(dealt, critical, heavy, killed)
		if killed and critical:
			_shake_camera(CombatFeel.SHAKE_CRIT_KILL_TRAUMA)
		if lifesteal > 0.0 and not leeched:
			heal(dealt * lifesteal)
			leeched = true
		if ember_qi > 0.0 and not embered:
			cultivation.qi = minf(cultivation.qi_max(stats), cultivation.qi + ember_qi)
			embered = true
		var payload := poison_payload()
		if not payload.is_empty() and enemy is Dummy:
			var body := enemy as Dummy
			body.statuses = Status.apply(body.statuses, payload)
			coated = true
	if coated and spend_poison_strike():
		Bus.toast.emit("The venom on your edge is spent.")


## Effects join the World layer so they Y-sort and are freed with it. Position is
## written after parenting so it is a world coordinate even if the parent moves.
func _spawn_effect(node: Node2D, at: Vector2) -> void:
	var parent := get_parent()
	if parent == null:
		node.queue_free()
		return
	parent.add_child(node)
	node.global_position = at


## A body art: its mods enter the stat pipeline for its duration. Recasting
## refreshes the clock; a buff can never be stacked into a permanent stat.
func _apply_buff(attack: Dictionary) -> void:
	var entry := TechniqueCombat.buff_entry(attack)
	if entry.is_empty():
		return
	active_buffs = TechniqueCombat.apply_buff(active_buffs, attack)
	rebuild_stats()
	Bus.toast.emit("%s holds for %ds." % [String(entry["name"]), int(round(float(entry["duration"])))])
	Bus.player_stats_changed.emit()


func _apply_heal(attack: Dictionary) -> void:
	var tech_id := String(attack.get("id", ""))
	var spec := TechniqueCombat.heal_of(attack)
	var amount := TechniqueCombat.heal_amount(attack, stats, Mastery.damage_mult(mastery_tier(tech_id)))
	if hp > 0.0:
		heal(amount)
	var radius := float(spec["radius"])
	if radius > 0.0:
		for npc in get_tree().get_nodes_in_group("npc"):
			var node := npc as Node2D
			if node == null or not Game.party_ids.has(String(node.get("npc_id"))):
				continue
			if node.global_position.distance_to(global_position) <= radius:
				if node.has_method("heal"):
					node.call("heal", amount)
				elif node.get("hp") != null and node.get("hp_max") != null:
					node.set("hp", minf(float(node.get("hp_max")), float(node.get("hp")) + amount))
	var entry := TechniqueCombat.heal_entry(attack, amount)
	if not entry.is_empty():
		active_heals.append(entry)
	if bool(spec.get("cleanse", false)) and not statuses.is_empty():
		statuses = []
		Bus.toast.emit("The phoenix fire burns your afflictions away.")
	Bus.toast.emit("%s restores %d." % [String(attack.get("name", "Art")), int(round(amount))])
	Bus.player_stats_changed.emit()


func _apply_form(attack: Dictionary) -> void:
	var entry := TechniqueCombat.form_entry(attack)
	if entry.is_empty():
		return
	active_buffs = TechniqueCombat.apply_form(active_buffs, attack)
	rebuild_stats()
	_sync_form_visual()
	Bus.toast.emit("%s takes hold for %ds." % [String(entry["name"]), int(round(float(entry["duration"])))])
	Bus.player_stats_changed.emit()


## The body's colour follows its form: while a form entry lives in the buff
## list the sprite wears its tint; when the entry expires the tint clears.
func _sync_form_visual() -> void:
	if _sprite == null:
		return
	var tint := Color.WHITE
	for entry in active_buffs:
		if typeof(entry) == TYPE_DICTIONARY and (entry as Dictionary).has("form"):
			tint = Color(String((entry as Dictionary)["form"].get("tint", "#ffffff")))
			break
	_sprite.modulate = tint


func _apply_ward(attack: Dictionary) -> void:
	var spec := TechniqueCombat.ward_of(attack)
	_shield_hp = maxf(_shield_hp, float(spec["shield"]))
	_shield_timer = float(spec["duration"])
	Bus.toast.emit("A ward rises (%d)." % int(round(_shield_hp)))
	Bus.player_stats_changed.emit()


## A movement art: the body is carried along the aim with its own i-frames.
func _slide_step(attack: Dictionary) -> void:
	var spec := TechniqueCombat.movement_of(attack)
	var dir := _aim_dir()
	_facing = dir
	global_position = TechniqueCombat.step_destination(global_position, dir, spec)
	_iframes = maxf(_iframes, float(spec.get("iframes", 0.0)))
	_knock = Vector2.ZERO
	_step_flash = 0.28


## The direction the body is facing, for anything that stands behind it. Party
## formation is the caller: a follower lines up behind the player's aim.
func facing_direction() -> Vector2:
	return _facing.normalized() if _facing.length_squared() > 0.0001 else Vector2.DOWN


func weapon_damage() -> float:
	return stats.weapon_damage()


func armor() -> float:
	return stats.armor()


## `poise_damage` and `knock_force` come from the attacker's blow, so a heavy
## strike can stagger and throw the body while a light one cannot. `attacker` is
## optional and only used by a parry, which throws the blow back at its source.
## Returns the damage actually dealt (0.0 when the blow was dodged, parried or
## the body was invulnerable), so the attacker can show and sound a real hit
## instead of a swing that never connected.
func take_hit(amount: float, from: Vector2 = Vector2.ZERO, can_evade: bool = true,
		poise_damage: float = 0.0, knock_force: float = 0.0, attacker: Node = null,
		status_payload: Dictionary = {}) -> float:
	if god_mode:
		return 0.0
	if _iframes > 0.0 or hp <= 0.0:
		return 0.0
	_combat_timer = 6.0
	_meditating = false
	if can_evade and stats.evasion_chance() > 0.0:
		_evade_counter += 1
		var roll := float(Rng.roll_float("evade", Game.kills * 977 + _evade_counter, cultivation.realm))
		if stats.evades(roll):
			Bus.toast.emit("You slip aside.")
			return 0.0

	# Guarding only meets real blows head-on: a hazard with no poise behind it, or
	# anything arriving from behind the ward, goes through untouched.
	var state := guard_state()
	# The ward is measured against where the blow comes FROM, not where it is
	# travelling: a player facing right is covered by an attacker on his right.
	var facing_blow := poise_damage > 0.0 and Defense.covers(_facing, global_position.direction_to(from))
	if facing_blow and state == "parry":
		_parry_flash = 0.25
		Bus.toast.emit("Parried.")
		Bus.guard_met.emit("parry")
		if attacker != null and is_instance_valid(attacker) and attacker.has_method("stagger"):
			attacker.stagger(Defense.reflected_poise(stats))
		Bus.player_stats_changed.emit()
		return 0.0

	var absorbed := false
	var guard_broke := false
	var amount_mult := 1.0
	if facing_blow and state == "block":
		if Defense.can_pay(cultivation.qi, amount):
			absorbed = true
			cultivation.qi = maxf(0.0, cultivation.qi - Defense.qi_cost(amount, state))
			amount_mult = Defense.damage_multiplier("block")
			Bus.guard_met.emit("block")
			Bus.cultivation_changed.emit()
		else:
			# The ward cannot pay, so it fails. The blow lands with interest and
			# the body is staggered whatever poise it had left.
			guard_broke = true
			_guard_broken = Defense.BREAK_RECOVERY
			_guard_held = false
			_guard_time = 0.0
			cultivation.qi = 0.0
			amount_mult = Defense.damage_multiplier("broken")
			knock_force *= Defense.GUARD_BREAK_MULT
			Bus.toast.emit("Your guard breaks.")
			Bus.guard_met.emit("broken")
			Bus.cultivation_changed.emit()
	elif facing_blow and state == "broken":
		amount_mult = Defense.damage_multiplier("broken")

	# Shock multiplies the blow before the ward and the armour, so a shocked body
	# takes more of everything, not just of unblockable damage.
	amount *= Status.taken_multiplier(statuses)
	var raw := Damage.mitigate_armor(amount * amount_mult, stats.armor())
	var final := Damage.resolve(raw, stats.physical_resist() * 100.0, 1.0)
	# A standing ward drinks the blow before the body does.
	if _shield_hp > 0.0 and final > 0.0:
		var soaked := minf(_shield_hp, final)
		_shield_hp -= soaked
		final -= soaked
		if _shield_hp <= 0.0:
			Bus.toast.emit("Your ward shatters.")
	hp = maxf(0.0, hp - final)
	_hurt_flash = 0.18
	if final > 0.0:
		# The screen answers a real wound (W19): the vignette pulse and,
		# for a blow that takes a true share of the body's life, a camera
		# flinch. Both are sized by the share taken — the damage itself
		# was settled above and is not revisited here.
		var hurt_fraction := final / maxf(1.0, hp_max)
		_hurt_pulse = maxf(_hurt_pulse, CombatFeel.vignette_strength(hurt_fraction))
		_shake_camera(CombatFeel.shake_trauma(hurt_fraction))
		_wear("armor", Items.WEAR_PER_HIT)
	if guard_broke:
		poise.break_guard(poise_damage * Defense.GUARD_BREAK_MULT)
		_knock += Combat.knock_impulse(from.direction_to(global_position), knock_force, true)
	elif not absorbed and poise_damage > 0.0:
		var broke := poise.apply(poise_damage)
		_knock += Combat.knock_impulse(from.direction_to(global_position), knock_force, broke)
		if broke and Combat.interrupts(_attack_state):
			_attack_state = "idle"
			_attack_timer = 0.0
			_attack_phase_total = 0.0
			_current_attack = {}
	if not status_payload.is_empty():
		statuses = Status.apply(statuses, status_payload)
	Bus.player_stats_changed.emit()
	if hp <= 0.0:
		_die()
	return final


## DoT ticks are deliberately unblockable: armour, evasion and a raised guard
## are for blows, not for fire already in the blood. Each tick reports through
## its own signal so it shows a number without sounding like a fresh hit.
func _tick_statuses(delta: float) -> void:
	if statuses.is_empty():
		return
	var result := Status.advance(statuses, delta)
	statuses = result["active"]
	for hit in result["hits"]:
		if hp <= 0.0:
			break
		var amount := float(hit["amount"])
		if amount <= 0.0:
			continue
		hp = maxf(0.0, hp - amount)
		Bus.status_ticked.emit(self, String(hit["id"]), amount)
		Bus.player_stats_changed.emit()
	if hp <= 0.0:
		_die()


## Labels the HUD shows for live statuses.
func status_labels() -> Array:
	return Status.labels(statuses)


## The standing ward's strength, for the HUD's shield arc. The ward
## itself is spent in take_hit; this is only its measure.
func shield_hp() -> float:
	return _shield_hp


func heal(amount: float) -> void:
	hp = minf(hp_max, hp + amount)
	Bus.player_stats_changed.emit()


## Consumes one carried item by base id (a stacked pill counts once).
func _consume_carried(base_id: String) -> bool:
	for i in inventory.size():
		var entry: Dictionary = inventory[i]
		if String(entry.get("base", "")) != base_id:
			continue
		var left := int(entry.get("count", 1)) - 1
		if left <= 0:
			inventory.remove_at(i)
		else:
			entry["count"] = left
			inventory[i] = entry
		return true
	return false


func _has_carried(base_id: String) -> bool:
	for entry in inventory:
		if String((entry as Dictionary).get("base", "")) == base_id:
			return true
	return false


## The soul's way out, when a vessel was prepared (D5 fills this in).
## The soul vessel's answer to a killing blow: possession. The prepared
## body takes the soul in — realm and self kept, but the body is younger
## (its age is set mid-span for the realm) and the deed is the kind the
## jianghu remembers: notoriety +25. No death is recorded.
func _soul_escape_death() -> bool:
	if not _consume_carried("base.soul_vessel"):
		return false
	var span := float(Realms.lifespan(cultivation.realm))
	if span > 0.0:
		var new_age := maxf(span * 0.45, float(Aging.START_AGE) + 1.0)
		Game.born_day = Clock.day - int((new_age - float(Aging.START_AGE)) * Aging.DAYS_PER_YEAR)
	Game.notoriety += 25
	rebuild_stats()
	statuses.clear()
	Game.hitstop.clear()
	active_buffs.clear()
	cultivation.qi = cultivation.qi_max(stats) * 0.5
	hp = hp_max
	_iframes = 3.0
	poise.reset()
	_knock = Vector2.ZERO
	_attack_state = "idle"
	Bus.toast.emit("Your soul tears free and takes the prepared vessel. The jianghu will remember this. (+25 notoriety)")
	Bus.cultivation_changed.emit()
	Bus.player_stats_changed.emit()
	return true


func _die() -> void:
	# A carried Phoenix Rebirth Pill burns in the body's place: the death
	# simply does not happen, and you rise where you fell.
	if _consume_carried("base.pill.phoenix"):
		statuses.clear()
		Game.hitstop.clear()
		active_buffs.clear()
		cultivation.qi = cultivation.qi_max(stats) * 0.5
		hp = hp_max
		_iframes = 3.0
		poise.reset()
		_knock = Vector2.ZERO
		_attack_state = "idle"
		Bus.toast.emit("The Phoenix Rebirth Pill burns in your place. You rise where you fell, whole.")
		Bus.cultivation_changed.emit()
		Bus.player_stats_changed.emit()
		return
	if _soul_escape_death():
		return
	var record := Game.note_death()
	Bus.toast.emit("Your body fails. You wake at the edge of the clearing, weaker — death wound %d, and %d stones scattered where you fell." % [
		int(record.get("wounds", 1)), int(record.get("stones_lost", 0))])
	statuses.clear()
	Game.hitstop.clear()
	if not active_buffs.is_empty():
		active_buffs.clear()
		rebuild_stats()
	cultivation.qi = 0.0
	hp = hp_max * 0.5
	global_position = spawn_point
	reset_physics_interpolation()
	_iframes = 2.0
	poise.reset()
	_knock = Vector2.ZERO
	_attack_state = "idle"
	Bus.cultivation_changed.emit()
	Bus.player_stats_changed.emit()


## What an altar reads before it offers a legacy: realm, body, root affinities
## and attributes. Pure data, so compatibility can be unit-tested without a scene.
func inheritance_state() -> Dictionary:
	var values: Dictionary = {}
	for key in Attributes.KEYS:
		values[key] = int(attrs.get_attr(key))
	return {
		"realm": cultivation.realm,
		"physique_tier": Physiques.tier_of(physique_id),
		"affinities": cultivation.root_data().get("affinities", []),
		"attrs": values,
		"method_id": cultivation.method_id,
	}


## What the method rules read right now. Pure data, no side effects.
func method_state() -> Dictionary:
	var partner := false
	var sacrifice_boon := Game.sacrifice_boon
	if is_inside_tree():
		for npc in get_tree().get_nodes_in_group("npc"):
			var node := npc as Node2D
			if node != null and node.global_position.distance_to(global_position) < 110.0:
				partner = true
				break
	var allies := 0
	var potions := 0
	if is_inside_tree():
		allies += get_tree().get_nodes_in_group("summon").size()
		for npc in get_tree().get_nodes_in_group("npc"):
			var node := npc as Node2D
			if node != null and Game.party_ids.has(String(node.get("npc_id"))) \
					and node.global_position.distance_to(global_position) < 200.0:
				allies += 1
	for entry in inventory:
		var item := Items.normalize_item(entry)
		if String(item.get("slot", "")) == "consumable":
			potions += maxi(0, int(item.get("count", 0)))
	return {
		"attrs": attrs,
		"realm": cultivation.realm,
		"kills": Game.kills,
		"physique_tier": Physiques.tier_of(physique_id),
		"recent_combat": _combat_timer > 0.0,
		"blood_charge": cultivation.blood_charge,
		"partner": partner,
		"night": Clock.is_night(),
		"allies": allies,
		"potions": potions,
		"biome": Game.current_biome,
		"still_seconds": _still_seconds,
		"contamination": cultivation.contamination,
		"contamination_max": Meridians.MAX_CONTAMINATION,
		"sacrifice_boon": sacrifice_boon,
		# The Open Gate's aid (Itemization Phase J), as a chance
		# fraction; read by the attempt and the estimate alike.
		"relic_aid": Uniques.worn_amount(equipment, DB, "breakthrough_aid") / 100.0,
	}


## One meditation step: Qi, method insight, and the blood method's fuel.
func meditate_tick(delta: float) -> float:
	var state := method_state()
	var factor := Methods.combined_meditation(cultivation.method_id, cultivation.secondary_method_id, state)
	# Known cultivation arts deepen every sitting (TechniqueCombat caps the
	# stack, so the arts season the method rather than replacing it).
	var cult_arts: Array = []
	for id in technique_ids:
		var known := DB.technique(String(id))
		if TechniqueCombat.kind_of(known) == "cultivation":
			cult_arts.append(known)
	factor *= TechniqueCombat.cultivation_factor(cult_arts, Clock.is_night())
	factor *= Affixes.method_meditation_factor(cultivation.method_affix())
	factor *= Affixes.method_meditation_factor(cultivation.pair_affix())
	# The Crown of Cinders deepens the sitting (Itemization Phase J).
	factor *= 1.0 + Uniques.worn_amount(equipment, DB, "meditation_flow") / 100.0
	var gained := cultivation.cultivate(stats, delta, environment_bonus(), factor)
	cultivation.add_method_insight(cultivation.method_id, delta * clampf(factor, 0.0, 2.0))
	_claim_insight_growth()
	# Sitting with a method is the slow, reliable road to understanding.
	gain_comprehension(delta * clampf(factor, 0.0, 2.0), "meditation")
	if cultivation.method_id == "method.blood":
		cultivation.consume_blood_charge(delta * 2.0)
		cultivation.add_contamination(delta * Meridians.BLOOD_CONTAMINATION_PER_SECOND)
	if cultivation.method_id == "method.forbidden":
		# The scripture eats taint: sitting with it burns contamination as
		# fuel, which is also the only way the path cleans its own meridians.
		cultivation.cleanse(delta * 1.2)
	return gained


## Kills feed the blood method; other methods ignore them. Worn relics can also
## return health or Qi per kill, and a broken relic returns nothing.
func on_kill(ilvl: int = 1) -> void:
	if cultivation.method_id == "method.blood":
		cultivation.add_blood_charge(3.0 + float(maxi(1, ilvl)) * 2.0)
	# Every death is a lesson, whether or not the character wanted it.
	gain_comprehension(2.0, "combat")
	var relic := Uniques.kill_effects(equipment, DB)
	var healed := float(relic.get("hp", 0.0))
	if healed > 0.0 and hp > 0.0:
		hp = minf(hp_max, hp + healed)
	var qi_gain := float(relic.get("qi", 0.0))
	if qi_gain > 0.0 and cultivation.qi < cultivation.qi_max(stats):
		cultivation.qi = minf(cultivation.qi_max(stats), cultivation.qi + qi_gain)
		Bus.cultivation_changed.emit()


func toggle_meditation() -> void:
	if _attack_state != "idle" or is_guarding():
		return
	_meditating = not _meditating
	if _meditating:
		flying = false
		_peak_notified = false
	Bus.meditation_toggled.emit(_meditating)


## Flight is a realm art, not a vehicle: below Spirit Transformation the
## body simply has no answer for the sky.
## Walk the roads in turn: no focus (the method's own road), then each
## of the ten, then back to none. The choice is saved with the body.
func cycle_dao_focus() -> void:
	var ring: Array[String] = [""]
	for entry in Daos.all():
		ring.append(String(entry.get("id", "")))
	var index := ring.find(dao_focus)
	dao_focus = ring[(index + 1) % ring.size()]
	if dao_focus == "":
		Bus.toast.emit("Your meditation follows your method's road.")
	else:
		Bus.toast.emit("Your meditation turns to the %s." % Daos.name_of(dao_focus))
	Bus.cultivation_changed.emit()


func toggle_flight() -> void:
	if flying:
		flying = false
		return
	if not Realms.can_fly(cultivation.realm):
		Bus.toast.emit("Your realm cannot yet leave the ground.")
		return
	if _meditating:
		toggle_meditation()
	flying = true
	Bus.toast.emit("You rise into the sky.")


func is_meditating() -> bool:
	return _meditating


func is_sprinting() -> bool:
	return _sprinting


func try_dodge(dir: Vector2) -> void:
	if _dodge_cooldown > 0.0 or _dodge_timer > 0.0:
		return
	# A roll abandons the ward: movement is not a shield.
	_guard_held = false
	_guard_time = 0.0
	# Dash cancel is a Foundation Establishment unlock: before it, a committed
	# swing cannot be abandoned. The spent Qi is never refunded either way.
	if _attack_state != "idle":
		if not Realms.can_dash_cancel(cultivation.realm):
			return
		_attack_state = "idle"
		_attack_timer = 0.0
		_current_attack = {}
	if _meditating:
		toggle_meditation()
	var dash_dir := dir.normalized()
	if dash_dir == Vector2.ZERO:
		dash_dir = _facing
	# Relics that ride the dash (Itemization Phase J): the Second
	# Breath returns Qi for the step, and the Ashwalker leaves its
	# double standing where the step began — a telegraphed burst on
	# the spell zone's standing shape.
	var breath := Uniques.worn_amount(equipment, DB, "qi_on_dodge")
	if breath > 0.0:
		cultivation.qi = minf(cultivation.qi_max(stats), cultivation.qi + breath)
		Bus.cultivation_changed.emit()
	var afterimage := Uniques.worn_amount(equipment, DB, "afterimage")
	if afterimage > 0.0:
		var shade := SpellZone.new()
		shade.setup({"radius": 70.0, "delay": 0.25},
			{"amount": afterimage, "power": 1.0}, Color("#e08a4a"))
		_spawn_effect(shade, global_position)
	velocity = dash_dir * DODGE_SPEED
	_dodge_timer = 0.18
	_dodge_cooldown = 1.2
	_iframes = 0.16 + float(stats.dodge_bonus_frames()) / 60.0


## The live guard stance: none, parry, block or broken.
func guard_state() -> String:
	return Defense.state_for(_guard_held, _guard_time, _guard_broken)


func is_guarding() -> bool:
	return Defense.is_guarding(guard_state())


func is_guard_broken() -> bool:
	return _guard_broken > 0.0


## Raises or lowers the ward. A broken guard, a swing, a dodge, meditation, a
## stagger or an empty body all refuse to raise it. Returns whether it is held.
func set_guard(held: bool) -> bool:
	if not held:
		_guard_held = false
		_guard_time = 0.0
		return false
	if _guard_held:
		return true
	if _guard_broken > 0.0 or _meditating or _dodge_timer > 0.0 or poise.is_staggered() \
			or _attack_state != "idle" or hp <= 0.0:
		return false
	_guard_held = true
	_guard_time = 0.0
	return true


## Attempts the realm breakthrough. Returns the result dictionary for the HUD.
## A sublevel is a small remaking (R1): the method being practised
## grows its two attributes by one each, and a drawn method affix
## bends the second growth toward its own character. This is the
## "small attribute growth" the cultivation design always promised.
## Spend one banked attribute point (R2). The sheet drives this
## with the creation screen's own skill_1..skill_6 actions.
## Sitting itself reshapes the body, slowly (R3): method insight
## is capped at 100 per method, and each 25-point tier converts -
## once - into +1 of the method's primary attribute; tiers two and
## four add +1 more, bent by a drawn affix or the method's own
## secondary. At most six points per method across a whole life.
func _claim_insight_growth() -> void:
	var method := cultivation.method_id
	var tiers := clampi(cultivation.method_insight_points(method) / 25, 0, 4)
	var claimed := int(cultivation.insight_growth_claimed.get(method, 0))
	if tiers <= claimed:
		return
	var pair := Methods.growth_pair(method)
	var primary := String(pair[0])
	var bent := Affixes.growth_attr(cultivation.method_affix())
	var secondary := bent if bent != "" else String(pair[1])
	var gained: Array[String] = []
	for tier in range(claimed + 1, tiers + 1):
		attrs.add(primary, 1)
		gained.append(Attributes.LABELS.get(primary, primary))
		if tier == 2 or tier == 4:
			attrs.add(secondary, 1)
			gained.append(Attributes.LABELS.get(secondary, secondary))
	cultivation.insight_growth_claimed[method] = tiers
	rebuild_stats()
	Bus.player_stats_changed.emit()
	var parts: Array[String] = []
	var seen: Dictionary = {}
	for label in gained:
		seen[label] = int(seen.get(label, 0)) + 1
	for label in seen.keys():
		parts.append("%s +%d" % [label, int(seen[label])])
	Bus.toast.emit("Long sitting reshapes you - %s." % ", ".join(parts))


func spend_attr_point(index: int) -> bool:
	if attr_points <= 0 or index < 0 or index >= Attributes.KEYS.size():
		return false
	attr_points -= 1
	attrs.add(Attributes.KEYS[index], 1)
	rebuild_stats()
	Bus.player_stats_changed.emit()
	return true


func _grow_from_sublevel() -> void:
	var pair := Methods.growth_pair(cultivation.method_id)
	var primary := String(pair[0])
	var secondary := String(pair[1])
	var bent := Affixes.growth_attr(cultivation.method_affix())
	if bent != "":
		secondary = bent
	attrs.add(primary, 1)
	attrs.add(secondary, 1)
	rebuild_stats()
	Bus.player_stats_changed.emit()
	Bus.toast.emit("The sitting settles into the body — %s +1, %s +1." % [
		Attributes.LABELS.get(primary, primary), Attributes.LABELS.get(secondary, secondary)])


func attempt_breakthrough(composure: float = 0.0) -> Dictionary:
	var r: RandomNumberGenerator = Rng.stream("breakthrough", cultivation.realm, cultivation.breakthrough_attempts)
	var had_boon := Game.sacrifice_boon
	var result := cultivation.attempt_breakthrough(stats, r, Game.kills, Game.karma, method_state(), composure)
	if had_boon and String(result.get("reason", "")) == "":
		Game.sacrifice_boon = false
	if result.get("reason", "") != "":
		var reason := String(result["reason"])
		if reason == "not_at_peak":
			Bus.toast.emit("You have not reached the peak of this realm.")
		elif reason == "qi_not_full":
			Bus.toast.emit("Your Qi is not full.")
		elif reason == "apex":
			Bus.toast.emit("The peak of the ladder. There is no realm above this one.")
		return result
	rebuild_stats()
	var prep_used := int(result.get("preparation", 0))
	var note := String(result.get("method_note", ""))
	if bool(result.get("success", false)):
		hp = maxf(1.0, hp - hp_max * float(result.get("hp_cost_ratio", 0.0)))
		Bus.toast.emit("Breakthrough! You are now %s." % cultivation.stage_label())
		for key in Attributes.KEYS:
			attrs.add(key, 2)
		attr_points += 6
		Bus.toast.emit("The breakthrough reforges the body - every attribute +2. Six points await your choosing on the character sheet.")
		var ability_name := String(result.get("ability", ""))
		if ability_name != "":
			Bus.toast.emit("Realm art awakened: %s." % ability_name)
		# A realm change is the largest single dose of understanding in the game.
		gain_comprehension(30.0, "practice")
		var developed := develop_physique()
		if String(developed.get("kind", "")) == "awakened":
			Bus.toast.emit("Your physique awakens — %s: %s." % [Physiques.name_of(physique_id), String(developed.get("stage_name", ""))])
			if String(developed.get("passive", "")) != "":
				Bus.toast.emit("The awakening leaves its mark — %s." % String(DB.by_id("passive", String(developed["passive"])).get("name", "a new passive")))
		elif String(developed.get("kind", "")) == "evolved":
			Bus.toast.emit("Your body transcends its form — %s." % Physiques.name_of(physique_id))
		elif String(developed.get("kind", "")) == "forged":
			match String(developed.get("via", "")):
				"training":
					Bus.toast.emit("A lifetime of training takes its shape — %s." % Physiques.name_of(physique_id))
				"environment":
					Bus.toast.emit("The land marks your body — %s." % Physiques.name_of(physique_id))
				_:
					Bus.toast.emit("Beneath the tribulation, a latent body wakes — %s." % Physiques.name_of(physique_id))
	else:
		hp = maxf(1.0, hp - hp_max * float(result.get("hp_cost_ratio", 0.0)))
		Bus.toast.emit("The tribulation breaks you. Qi deviation. (%s)" % note)
	if prep_used > 0:
		Bus.toast.emit("%d preparation%s spent themselves in the attempt." % [prep_used, "" if prep_used == 1 else "s"])
	rebuild_stats()
	Bus.player_stats_changed.emit()
	return result


## One development step for the body, judged when a breakthrough remakes it.
## Returns what happened ({"kind": "awakened", ...}) or {} for nothing.
## Directive 5's forging paths, judged for a Mortal Frame on a breakthrough:
## the training that shaped the body, the land it broke through in, and the
## tribulation itself. Charisma forges nothing — presence is not a body.
const TRAINING_BODIES := {"str": "physique.iron_bone", "agi": "physique.wind_stepping",
	"int": "physique.nine_yin", "wis": "physique.verdant_meridian", "dex": "physique.sword_bone"}
const BIOME_BODIES := {"biome.volcanic": "physique.pure_yang", "biome.frost": "physique.nine_yin",
	"biome.snow": "physique.nine_yin", "biome.forest": "physique.verdant_meridian",
	"biome.corrupted": "physique.chaotic_embryo", "biome.forbidden": "physique.chaotic_embryo"}


func develop_physique() -> Dictionary:
	if physique_id == Physiques.DEFAULT_ID:
		return _forge_physique()
	# A perfected body at its realm gate stops deepening and changes form:
	# evolution is a breakthrough's other harvest.
	var target := Physiques.evolves_to(physique_id)
	if target != "" and Physiques.next_stage_realm(physique_id, physique_stage) < 0 \
			and cultivation.realm >= Physiques.evolve_realm(physique_id):
		var from := physique_id
		physique_id = target
		physique_stage = 0
		return {"kind": "evolved", "from": from, "to": target}
	var gate := Physiques.next_stage_realm(physique_id, physique_stage)
	if gate >= 0 and cultivation.realm >= gate:
		physique_stage += 1
		var result := {"kind": "awakened", "stage": physique_stage,
			"stage_name": Physiques.stage_name(physique_id, physique_stage)}
		# The first awakening leaves a permanent mark: the body's own passive.
		if physique_stage == 1:
			var passive_id := Physiques.passive_of(physique_id)
			if passive_id != "" and add_passive(passive_id):
				result["passive"] = passive_id
		return result
	return {}


## One body per cultivator: forging is judged only for the Mortal Frame,
## in order — what you trained, where you stand, what the lightning writes.
func _forge_physique() -> Dictionary:
	for attr in TRAINING_BODIES:
		if attrs.get_attr(attr) >= 60:
			return _take_body(String(TRAINING_BODIES[attr]), "training")
	var kindred := String(BIOME_BODIES.get(Game.current_biome, ""))
	if kindred != "":
		var land_rng: RandomNumberGenerator = Rng.stream("physique_forge", cultivation.realm, Clock.day)
		if land_rng.randf() < 0.5:
			return _take_body(kindred, "environment")
	var chance := 0.10 + 0.02 * float(cultivation.realm)
	var storm_rng: RandomNumberGenerator = Rng.stream("physique_forge", cultivation.realm, Clock.day + 7919)
	if storm_rng.randf() < chance:
		var latent := Physiques.latent_roll(cultivation.realm * 31 + Clock.day)
		if latent != "":
			return _take_body(latent, "tribulation")
	return {}


func _take_body(id: String, via: String) -> Dictionary:
	physique_id = id
	physique_stage = 0
	return {"kind": "forged", "to": id, "via": via}


## The tribulation encounter was lost: real wounds, real corruption, no roll.
func fail_breakthrough() -> Dictionary:
	var r: RandomNumberGenerator = Rng.stream("tribulation_break", cultivation.realm, cultivation.failures)
	var result := cultivation.break_through_failure(r, Game.kills, Game.karma, method_state())
	hp = maxf(1.0, hp - hp_max * float(result.get("hp_cost_ratio", 0.0)))
	rebuild_stats()
	Bus.announce.emit("The tribulation breaks you. Qi deviation. (%s)" % String(result.get("method_note", "")), "warning")
	Bus.toast.emit("You crawl out of the circle. Prepare before you invite heaven again.")
	Bus.player_stats_changed.emit()
	return result


## Heaven's bolts are not physical attacks: no armour, no evasion and no death
## respawn. The arena owns the "broken" outcome, so this only reports it.
func take_tribulation_damage(amount: float, _from: Vector2 = Vector2.ZERO) -> bool:
	if hp <= 0.0:
		return true
	if _iframes > 0.0:
		return false
	hp = maxf(0.0, hp - maxf(0.0, amount))
	_hurt_flash = 0.18
	Bus.player_stats_changed.emit()
	return hp <= 0.0


## The chance the HUD shows at the peak. Zero below the peak, where no attempt
## is possible; otherwise the attempt's own formula, minus the composure
## term — composure is earned inside the tribulation, so no honest
## estimate can include it before the storm.
func breakthrough_chance_estimate() -> float:
	if not cultivation.is_peak() or cultivation.realm >= Realms.count():
		return 0.0
	return cultivation.estimated_chance(stats, Game.kills, Game.karma, method_state())


func _recalc_vitals() -> void:
	hp_max = BASE_HP + float(cultivation.realm) * 20.0 \
		+ Attributes.soft(float(stats.get_attr("str")), 20.0) \
		+ Attributes.soft(cultivation.attr_mult() * 10.0, 12.0)
	if Game.death_wounds > 0:
		hp_max *= 1.0 - 0.05 * float(Game.death_wounds)
	hp = minf(hp, hp_max)


func cultivation_changed() -> void:
	_hud_timer += get_physics_process_delta_time()
	if _hud_timer >= 0.2:
		_hud_timer = 0.0
		Bus.cultivation_changed.emit()


func environment_bonus() -> float:
	# Weather and regional Qi density multiply: a storm in the ashen scrub is
	# still a poor place to sit. A province tiding stacks on top, derived from
	# the same day and seed as the rest of the calendar, so it is never saved.
	var tiding := WorldEvents.active(Clock.day, Game.world_seed)
	# A spirit vein underfoot (W4) deepens the sitting on top of the
	# ground's own density, by the same derived-field discipline.
	return Climate.cultivation_bonus(Weather.current) * maxf(0.0, Game.biome_density) \
		* WorldEvents.mult(tiding, "cultivation") * Game.vein_factor


## The one voluntary equip route: requirements are read from the body as it is
## now and cross-slot conflicts from what is worn. Returns the refusal reason so
## the gear panel can say why and auto-equip can simply leave the piece bagged.
func equip(item: Dictionary) -> Dictionary:
	var normalised := Items.normalize_item(item)
	var slot := String(normalised.get("slot", ""))
	if not Items.is_equipment(slot) or not Items.is_valid_item(normalised):
		return {"ok": false, "reason": "cannot be worn"}
	var kit := Equipment.new(DB)
	var key := kit.equip_key_for(normalised, equipment)
	var check := kit.can_equip(normalised, equipment, attrs, cultivation.realm, key)
	if not bool(check["ok"]):
		return check
	equipment[key] = normalised
	if slot == "weapon":
		# A new weapon opens its own chain; the old one's cursor is meaningless.
		_combo_index = -1
		_combo_elapsed = 100.0
		# A category teaches by being held: the first weapon of a kind
		# grants its training passive, the way a practiced method does.
		var type_passive := String(weapon_type().get("passive", ""))
		if type_passive != "" and add_passive(type_passive):
			Bus.toast.emit("The %s leaves its mark — %s." % [
				weapon_type_name(), String(DB.passive(type_passive).get("name", "a new art"))])
	var worn_set := String(normalised.get("set", ""))
	if worn_set != "":
		var set_count := Uniques.set_count(equipment, worn_set)
		if set_count >= 2:
			Bus.toast.emit("The %s walks together — %d pieces worn." % [
				String(DB.by_id("set", worn_set).get("name", "set")), set_count])
	rebuild_stats()
	Bus.player_stats_changed.emit()
	return {"ok": true, "reason": ""}


## Every item enters through the schema: malformed items are refused rather
## than stored, stackables merge into an existing stack, and equipment is
## auto-worn only when it is at least as good as the slot and the body passes
## the same rules a manual equip would.
func pick_up(item: Dictionary) -> void:
	var normalised := Items.normalize_item(item)
	if not Items.is_valid_item(normalised):
		return
	inventory = Items.add_to_inventory(inventory, normalised)
	var slot := String(normalised.get("slot", ""))
	if Items.is_equipment(slot):
		var key := Equipment.new(DB).equip_key_for(normalised, equipment)
		var current: Dictionary = equipment.get(key, {})
		if current.is_empty() or int(normalised.get("ilvl", 1)) >= int(current.get("ilvl", 1)):
			equip(normalised)
	Bus.item_picked.emit(normalised)
	Bus.player_stats_changed.emit()


## Reorders the satchel in place, so the HUD, the shop and the grid always agree
## about what index 4 is. Returns the mode actually applied.
func sort_inventory(mode: String) -> String:
	inventory_sort = mode if Inventory.is_sort_mode(mode) else "recent"
	# The grid is the layout now (GridBag): arranging repacks the
	# cells in the chosen order instead of rewriting what index
	# means underneath the player's cursor.
	inventory = GridBag.tidy(inventory, inventory_sort)
	Bus.player_stats_changed.emit()
	return inventory_sort


## Wears one equipped piece and keeps the copy in the satchel in step. The stat
## pipeline is rebuilt only when the piece actually breaks, so a swing does not
## pay for a full recalculation.
func _wear(slot: String, amount: float) -> void:
	var worn_value: Variant = equipment.get(slot, {})
	if typeof(worn_value) != TYPE_DICTIONARY:
		return
	var worn: Dictionary = worn_value
	if worn.is_empty() or not Items.has_durability(worn):
		return
	var was_broken := Items.is_broken(worn)
	var updated := Items.wear(worn, amount)
	equipment[slot] = updated
	for i in inventory.size():
		var entry: Dictionary = inventory[i]
		if String(entry.get("id", "")) == String(updated.get("id", "")) and String(entry.get("slot", "")) == slot:
			inventory[i] = updated
	if not was_broken and Items.is_broken(updated):
		rebuild_stats()
		Bus.toast.emit("Your %s breaks." % String(updated.get("name", slot)))


## Condition of an equipped slot, 1.0 when nothing durable is worn there.
func gear_condition(slot: String) -> float:
	var worn_value: Variant = equipment.get(slot, {})
	if typeof(worn_value) != TYPE_DICTIONARY:
		return 1.0
	var worn: Dictionary = worn_value
	if worn.is_empty() or not Items.has_durability(worn):
		return 1.0
	return Items.durability_ratio(worn)


## Mends every worn piece. Returns the stones spent, so the caller decides what
## it can afford before calling.
func repair_gear() -> int:
	var cost := Items.repair_cost(equipment)
	for slot in Items.DURABLE_SLOTS:
		var worn_value: Variant = equipment.get(slot, {})
		if typeof(worn_value) != TYPE_DICTIONARY:
			continue
		var worn: Dictionary = worn_value
		if worn.is_empty() or not Items.has_durability(worn):
			continue
		equipment[slot] = Items.repair(worn)
	rebuild_stats()
	Bus.player_stats_changed.emit()
	return cost


func _draw() -> void:
	# Ground shadow and rings stay in world space: animation must not tilt them.
	draw_circle(Vector2(0, 7), RADIUS * 0.95, Color(0, 0, 0, 0.3))

	var qi_ratio := clampf(cultivation.qi / maxf(1.0, cultivation.qi_max(stats)), 0.0, 1.0)
	if qi_ratio > 0.01:
		draw_arc(Vector2.ZERO, RADIUS + 5.0, -PI * 0.5, -PI * 0.5 + TAU * qi_ratio, 32, Color("#7fd3e0", 0.85), 2.0)

	if _meditating:
		for i in 3:
			var alpha := 0.3 - float(i) * 0.08
			draw_arc(Vector2.ZERO, RADIUS + 10.0 + float(i) * 9.0, 0.0, TAU, 32, Color("#9fe0c0", alpha), 1.5)

	var body := appearance.robe_color()
	if _hurt_flash > 0.0:
		body = Color("#ff8080")
	elif _iframes > 0.0:
		body = Color("#9fd0ff")

	var pose := Animator.pose(animator.state, animator.time, _move_ratio())
	var bob: Vector2 = pose["bob"]
	var squash: Vector2 = pose["squash"]
	var swing := float(pose["swing"])
	var lean := float(pose["lean"]) * (1.0 if _facing.x >= 0.0 else -1.0)
	var attack := _attack_swing()

	if _sprite == null or not _sprite.is_active():
		# Limbs and torso share one transform so bob, lean and squash stay coherent.
		draw_set_transform(bob, lean, squash)
		var limb := Color("#3a454c")
		draw_line(Vector2(-5, 2), Vector2(-5.0 + swing * 5.0, 12.0), limb, 3.0)
		draw_line(Vector2(5, 2), Vector2(5.0 - swing * 5.0, 12.0), limb, 3.0)
		draw_line(Vector2(-4, -3), Vector2(-4.0 - swing * 3.0, -9.0), limb, 2.5)
		draw_line(Vector2(4, -3), Vector2(4.0 + swing * 3.0 + attack * 5.0, -9.0 - attack * 6.0), limb, 2.5)
		draw_circle(Vector2.ZERO, RADIUS, body)
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 28, Color("#232b31"), 2.0)
		# Head and hair sit inside the silhouette, so appearance reads from above.
		draw_circle(Vector2(0, -3), 6.0, appearance.skin_color())
		draw_arc(Vector2(0, -3), 6.5, PI, TAU, 16, appearance.hair_color_tint(), 3.0)
		draw_line(Vector2.ZERO, _facing * (RADIUS + 7.0 + attack * 6.0), Color("#7fd3e0"), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _arc_flash > 0.0:
		var base := _facing.angle()
		var half := _arc_angle * 0.5
		draw_arc(Vector2.ZERO, _arc_radius, base - half, base + half, 28, Color("#ffffff", 0.8), 6.0)

	# The ward is drawn where it actually covers: a frontal arc, never a bubble.
	var stance := guard_state()
	if stance != "none":
		var guard_base := _facing.angle()
		var guard_half := deg_to_rad(Defense.GUARD_ARC) * 0.5
		var guard_color := Color("#9fd0ff", 0.55)
		if stance == "parry":
			guard_color = Color("#ffe08a", 0.85)
		elif stance == "broken":
			guard_color = Color("#e06060", 0.7)
		draw_arc(Vector2.ZERO, RADIUS + 15.0, guard_base - guard_half, guard_base + guard_half, 24, guard_color, 3.0)
	if _parry_flash > 0.0:
		draw_arc(Vector2.ZERO, RADIUS + 21.0, 0.0, TAU, 32, Color("#fff3c0", 0.8), 2.0)
	if _step_flash > 0.0:
		draw_arc(Vector2.ZERO, RADIUS + 8.0, 0.0, TAU, 24, Color("#b8e8ff", 0.6), 2.0)


func to_dict() -> Dictionary:
	return {
		"display_name": display_name,
		"appearance": appearance.to_dict(),
		"physique": physique_id,
		"physique_stage": physique_stage,
		"attr_points": attr_points,
		"position": [global_position.x, global_position.y],
		"hp": hp,
		"hp_max": hp_max,
		"attrs": attrs.to_dict(),
		"cultivation": cultivation.to_dict(),
		"passives": passives.duplicate(),
		"enlightenments": enlightenments.duplicate(),
		"dao_progress": dao_progress.duplicate(),
		"dao_focus": dao_focus,
		"inventory": Items.inventory_to_save(inventory),
		"inventory_sort": inventory_sort,
		"equipment": Items.equipment_to_save(equipment),
		"technique_ids": technique_ids,
		"selected_technique": selected_technique,
		"bars": bars.duplicate(),
		"active_bar": active_bar,
		"technique_xp": technique_xp.duplicate(),
		"technique_affixes": technique_affixes.duplicate(true),
		"observed": observed.duplicate(),
	}


func from_dict(data: Dictionary) -> void:
	display_name = String(data.get("display_name", display_name))
	appearance.from_dict(data.get("appearance", {}))
	physique_id = String(data.get("physique", Physiques.DEFAULT_ID))
	if Physiques.find(physique_id).is_empty():
		physique_id = Physiques.DEFAULT_ID
	physique_stage = clampi(int(data.get("physique_stage", 0)), 0, maxi(0, Physiques.stage_count(physique_id) - 1))
	attr_points = maxi(0, int(data.get("attr_points", 0)))
	var pos: Array = data.get("position", [global_position.x, global_position.y])
	global_position = Vector2(float(pos[0]), float(pos[1]))
	attrs.from_dict(data.get("attrs", {}))
	cultivation.from_dict(data.get("cultivation", {}))
	passives = data.get("passives", []).duplicate()
	# Saves only reference IDs; an unknown or duplicated insight is dropped rather
	# than allowed to add phantom mods.
	dao_progress = {}
	for dao_id in data.get("dao_progress", {}):
		if not Daos.find(String(dao_id)).is_empty():
			dao_progress[dao_id] = maxf(0.0, float(data["dao_progress"][dao_id]))
	dao_focus = String(data.get("dao_focus", ""))
	if Daos.find(dao_focus).is_empty():
		dao_focus = ""
	enlightenments = []
	for id_value in data.get("enlightenments", []):
		var insight_id := String(id_value)
		if not Enlightenments.find(insight_id).is_empty() and not enlightenments.has(insight_id):
			enlightenments.append(insight_id)
	# Saves written by an older build have neither stacks nor durability; the
	# canonical pass fills both and drops anything that is not a real item.
	inventory = Items.normalize_inventory(data.get("inventory", []))
	var saved_sort := String(data.get("inventory_sort", "recent"))
	inventory_sort = saved_sort if Inventory.is_sort_mode(saved_sort) else "recent"
	equipment = Items.normalize_equipment(data.get("equipment", {}))
	var ids: Array = data.get("technique_ids", [])
	if not ids.is_empty():
		technique_ids = ids.duplicate()
	selected_technique = clampi(int(data.get("selected_technique", 0)), 0, maxi(0, technique_ids.size() - 1))
	technique_xp = data.get("technique_xp", {}).duplicate()
	technique_affixes = data.get("technique_affixes", {}).duplicate(true)
	observed = data.get("observed", {}).duplicate()
	# A pre-M34 save has no layout: derive one from the known kit. A corrupt
	# layout is pruned to known, unique arts rather than trusted.
	var saved_bars: Array = data.get("bars", [])
	if saved_bars.is_empty():
		bars = SkillBar.default_layout(technique_ids)
	else:
		bars = SkillBar.reconcile(saved_bars, technique_ids)
	active_bar = clampi(int(data.get("active_bar", 0)), 0, SkillBar.BAR_COUNT - 1)
	tech_cooldowns.clear()
	statuses.clear()
	Game.hitstop.clear()
	rebuild_stats()
	hp = float(data.get("hp", hp_max))
	spawn_point = global_position
	Bus.player_stats_changed.emit()
	Bus.cultivation_changed.emit()

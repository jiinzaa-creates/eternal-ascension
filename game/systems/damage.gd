class_name Damage
extends RefCounted
## Damage resolution shared by player, NPCs and monsters.
##
## Resistance uses a diminishing formula that stays meaningful across 12 realms:
## a flat 40% resist does not mean the same thing against a Qi Condensation
## disciple and a Nascent Soul cultivator.

const MIN_HIT := 1.0


static func effective_resist(resist: float, attacker_power: float) -> float:
	return clampf(resist / maxf(resist + 100.0 + 4.0 * attacker_power, 1.0), 0.0, 0.9)


static func resolve(raw: float, resist: float = 0.0, attacker_power: float = 0.0) -> float:
	return maxf(MIN_HIT, raw * (1.0 - effective_resist(resist, attacker_power)))


## Elemental conversion (Core Formation+): split a strike's raw force
## into its physical remainder and its lightning share. The lightning
## share is scaled by the attacker's lightning_damage_pct, so with no
## lightning built the split conserves the total exactly, and every
## point of lightning investment is pure gain on the converted share.
static func convert_split(raw: float, lightning_pct: float, realm: int) -> Dictionary:
	if not Realms.can_convert(realm) or raw <= 0.0:
		return {"physical": raw, "lightning": 0.0}
	var share := raw * Realms.CONVERSION_SHARE
	return {"physical": raw - share,
		"lightning": share * (1.0 + maxf(0.0, lightning_pct) / 100.0)}


## Attribute + technique scaling, before resistances. Matches the combat spec.
static func technique_damage(technique: Dictionary, stats: StatBlock, weapon_damage: float = 0.0,
		mastery_mult: float = 1.0) -> float:
	var base := float(technique.get("base_damage", 0.0))
	var scaling: Dictionary = technique.get("scaling", {})
	var scaled := 0.0
	for key in scaling.keys():
		scaled += float(stats.get_attr(String(key))) * float(scaling[key])
	var raw := (base + scaled + weapon_damage) * stats.physical_mult()
	return raw * maxf(0.0, mastery_mult)


## A weapon's light strike. The weapon supplies the body of the blow, the move's
## multiplier makes each chain step distinct, and physical_mult (STR, affixes,
## realm) applies once, exactly as it does to a technique.
static func weapon_strike(move: Dictionary, stats: StatBlock, weapon_damage: float = 0.0) -> float:
	var base := maxf(0.0, weapon_damage) + maxf(0.0, float(move.get("base_damage", 0.0)))
	return base * stats.physical_mult() * maxf(0.0, float(move.get("damage_mult", 1.0)))


## A spiritual weapon is swung by understanding, not muscle: the
## INT comprehension curve where a mundane blade uses physical_mult,
## over the same realm scalar both paths share.
static func spirit_strike(move: Dictionary, stats: StatBlock, weapon_damage: float = 0.0) -> float:
	var base := maxf(0.0, weapon_damage) + maxf(0.0, float(move.get("base_damage", 0.0)))
	return base * stats.comprehension_mult() * maxf(0.0, stats.realm_mult) * maxf(0.0, float(move.get("damage_mult", 1.0)))


## Half of a spiritual strike was never physical: it lands as
## lightning at any realm, because that is the weapon's nature,
## not a realm art. Total is conserved at 0% lightning bonus.
static func spirit_split(raw: float, lightning_pct: float) -> Dictionary:
	if raw <= 0.0:
		return {"physical": 0.0, "lightning": 0.0}
	var lightning := raw * 0.5 * (1.0 + maxf(0.0, lightning_pct) / 100.0)
	return {"physical": raw * 0.5, "lightning": lightning}


static func poise_damage(technique: Dictionary, stats: StatBlock) -> float:
	var base := float(technique.get("poise_damage", 10.0))
	# A heavy base's nature adds its own weight after the body's curve:
	# the flat is the implicit the saber, maul and hammer always promised.
	return base * (0.7 + Attributes.soft(float(stats.get_attr("str")), 22.0) / 30.0) \
		+ stats.flat("poise_damage")


static func knockback(technique: Dictionary, stats: StatBlock) -> float:
	var base := float(technique.get("knockback", 160.0))
	return base * (0.75 + Attributes.soft(float(stats.get_attr("str")), 25.0) / 40.0)


## Armour reduces incoming physical damage before the resistance curve. Negative
## armour is treated as none: the raw fraction would otherwise turn a cursed item
## into 75% mitigation (armor = -60 gives -60/1 -> clamped 0.75).
static func mitigate_armor(raw: float, armor: float) -> float:
	var effective := maxf(0.0, armor)
	return raw * (1.0 - clampf(effective / maxf(effective + 60.0, 1.0), 0.0, 0.75))

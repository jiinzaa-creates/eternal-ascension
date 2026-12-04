class_name CombatFeel
extends RefCounted
## The combat feedback layer's parameters and decidable rules (W19).
##
## Everything here is presentation: how long a flash lasts, how strong a
## vignette a given hit earns, when the camera may shake. No number in this
## file changes what a blow deals, when it lands, or how a body decides —
## it only decides how a blow that already landed is *shown*. The rules are
## pure statics so the whole layer can be checked headlessly, in the same
## idiom as `Hitstop.duration_for` and `CombatText.entry`.

## The colour a struck sprite is driven toward at the peak of its flash.
## Components above 1.0 are deliberate: a canvas modulate above unity is
## what blows a textured sprite out toward white — a plain white modulate
## would be the identity and show nothing.
const HIT_FLASH_COLOR := Color(2.4, 2.4, 2.4)
## The player's own hurt flash, on the sprite: a hot red, not white — the
## player reads his own pain in a different colour from an enemy's.
const HURT_FLASH_COLOR := Color(2.2, 0.75, 0.7)
## How long the Dummy's hit flash lives (mirrors the long-standing `_flash`
## assignment in `Dummy.take_hit`; named here so the sprite sync and the
## tests read the same number).
const HIT_FLASH_SECONDS := 0.14

## The vignette answers "how much of your life did that one hit take?"
## Below VIGNETTE_MIN_FRACTION a hit is a scratch the HP bar already tells;
## at VIGNETTE_FULL_FRACTION the pulse is at its cap.
const VIGNETTE_MIN_FRACTION := 0.03
const VIGNETTE_FULL_FRACTION := 0.30
## The strongest the pulse itself ever gets (the band alphas scale from it).
const VIGNETTE_MAX := 0.85
## How fast the pulse fades, per second.
const VIGNETTE_DECAY := 2.2
## The deepest red the edge bands ever reach at full pulse.
const VIGNETTE_BAND_MAX := 0.34

## The camera only shakes for a blow that truly lands: one hit taking at
## least this share of the player's life, or a critical killing blow.
const SHAKE_MIN_FRACTION := 0.15
## Trauma a qualifying heavy hit on the player adds.
const SHAKE_HEAVY_TRAUMA := 0.6
## Trauma a player crit-kill adds — a kill should thump, not rattle.
const SHAKE_CRIT_KILL_TRAUMA := 0.5


## The flash strength for a body whose flash timer has `left` of its
## `total` seconds remaining: 1 at the instant of the blow, 0 at its end.
static func flash_strength(left: float, total: float) -> float:
	if total <= 0.0 or left <= 0.0:
		return 0.0
	return clampf(left / total, 0.0, 1.0)


## How far through its windup a telegraphing body is: 0 at the first frame
## of the windup, 1 at the frame the blow lands. The windup's duration is
## the AI's own — this only measures it.
static func telegraph_strength(windup_left: float, windup_total: float) -> float:
	if windup_total <= 0.0:
		return 0.0
	return clampf(1.0 - windup_left / windup_total, 0.0, 1.0)


## The hurt pulse a single landed hit earns, from the share of the
## victim's maximum life it removed.
static func vignette_strength(damage_fraction: float) -> float:
	if damage_fraction < VIGNETTE_MIN_FRACTION:
		return 0.0
	var t := clampf((damage_fraction - VIGNETTE_MIN_FRACTION)
		/ (VIGNETTE_FULL_FRACTION - VIGNETTE_MIN_FRACTION), 0.0, 1.0)
	return t * VIGNETTE_MAX


## One vignette band's alpha. Bands step inward from the screen edge:
## step 0 is the outermost and darkest; each step in is fainter, so the
## edge reads as a gradient rather than a frame.
static func vignette_band_alpha(pulse: float, step: int, steps: int) -> float:
	if pulse <= 0.0 or steps <= 0:
		return 0.0
	var inward := 1.0 - clampf(float(step) / float(steps), 0.0, 1.0)
	return pulse * VIGNETTE_BAND_MAX * inward * inward


## The camera trauma a single hit on the player earns: nothing under the
## heavy threshold, the flat heavy dose at or above it. Whether a blow was
## heavy is a presentation question here — the damage itself is unchanged.
static func shake_trauma(damage_fraction: float) -> float:
	if damage_fraction < SHAKE_MIN_FRACTION:
		return 0.0
	return SHAKE_HEAVY_TRAUMA

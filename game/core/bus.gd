extends Node
## Typed signal hub. Systems communicate through these signals instead of holding
## references to each other, which is what keeps 20+ subsystems decoupled.

signal toast(text: String)
## A toast with a kind (Milestone 18): "reward", "progression"
## or "warning" — styled, longer-lived, and harder to displace
## than the routine channel above.
signal announce(text: String, kind: String)

signal player_stats_changed
signal cultivation_changed
signal meditation_toggled(active: bool)
signal realm_advanced(realm: int, sublevel: int)
signal breakthrough_resolved(result: Dictionary)

signal tribulation_started(type_id: String)
signal tribulation_finished(result: Dictionary)

signal enlightenment_gained(id: String)

signal enemy_died(at: Vector2, ilvl: int)
## A magic-tier body fell. It reports here *instead of* `enemy_died`, so the
## wild table never rolls on top of the magic one.
signal first_kill(at: Vector2, ilvl: int, species_key: String, display_name: String)
signal magic_died(at: Vector2, ilvl: int)
## An elite fell. It reports here *instead of* `enemy_died`, so the wild table
## never rolls on top of the elite one; the death sound listens to both.
signal elite_died(at: Vector2, ilvl: int)
## A rare body fell: the tier that carries rolled monster affixes. Its own
## channel, for the same reason as the elite's.
signal rare_died(at: Vector2, ilvl: int)
## A champion fell: the authored mini-boss class between elite and boss.
signal champion_died(at: Vector2, ilvl: int)
## A spirit beast fell. The scene root pays its core; the ordinary loot path
## runs through the tier channel its rank earns (wild, magic or rare).
signal beast_slain(at: Vector2, species_id: String, ilvl: int, rank: int, bloodline: bool)
signal beast_companion_died(species_id: String)
## A boss moved into a new health phase. The body announces, the scene decides.
signal boss_phase_changed(boss: Node, index: int, phase_name: String)
## A boss was killed, once. Rewards are paid here, keyed by a stable id so a
## save can remember which wardens are already gone.
signal boss_defeated(id: String, at: Vector2)
## A blow that actually connected. `tint` is the status it applied, "" if none.
## Every damage path reports this, so numbers and sound need no combat code.
signal hit_landed(target: Node, amount: float, critical: bool, tint: String)
## The player's own blow connected (W18). hit_landed is reported by every
## damage path — NPCs, projectiles, summons — so the guided path's first-blow
## beat listens here, where only the player's resolved strikes speak.
signal player_landed_hit(target: Node)
## One damage-over-time tick. Numbers only: a burning body is not hit again.
signal status_ticked(target: Node, id: String, amount: float)
## A body committed to a swing. `heavy` distinguishes an art from a weapon.
signal swing_made(heavy: bool)
signal technique_cast(id: String, kind: String)
## The player's ward met a blow: "parry", "block" or "broken".
signal guard_met(kind: String)
signal item_dropped(item: Dictionary, at: Vector2)
signal item_picked(item: Dictionary)

signal game_saved(slot: int)
signal game_loaded(slot: int)
signal help_toggled(visible: bool)

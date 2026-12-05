# Fluid Animation + Elite Sizes — Production Tracker

Spec: `FLUID_ANIMATION_SPEC_2026-12-04.md`. Status key: ✅ done+QC pass ·
🔨 in progress · ⬜ not started · ❌ QC fail (regenerate, never file).

Key colour: MAGENTA #FF00FF unless noted per actor.
Pipeline: strip generation on the key → `process_strip.py` (chroma key,
mass-quantile split, shared scale, feet-pivot) → `cleanup_frames.py`
(cross-frame bleed removal) → filed into the library. Tooling lives in
`~/workspace/sprite-fluidity/`; raw strips + QC sheets in its scratch/.

## Stage 1 — Pilot (run of 2026-12-04, W22)

| Actor | Stem | Idle 4f | Walk | Attack 5f | Elite set | QC |
|---|---|---|---|---|---|---|
| Spirit Wolf | characters/companions/companion_spirit_wolf | 🔨 S ✅, E ✅; W/N/SE/SW/NE/NW ⬜ | 🔨 4-frame cycles: S ✅, E ✅, W ✅; N/NE/NW/SE/SW ⬜ | ✅ all 8 dirs | 🔨 S: attack 5f ✅ + idle 4f ✅; other dirs ⬜ | PASS WITH NOTES (below) |
| Sword Cultivator | characters/npcs/npc_sword_cultivator | ⬜ | ⬜ | 🔨 S ✅, E ✅, W ✅ (note), N ✅; SE/SW/NE/NW ⬜ | ⬜ (no elite set drawn; seam is generic) | PASS WITH NOTES |

### Pilot QC verdicts (2026-12-04)

- **Spirit Wolf attack (8 dirs × 5f): PASS WITH NOTES.** Sequence reads in
  every direction; keying clean; feet pivot holds. Notes: (1) the new
  frames render brighter / more saturated cyan than the legacy painterly
  frames — consistent within the new sets, a visible step against
  not-yet-regenerated actors; (2) N set is a composite (frames 1–3 from
  the v2 strip, follow/recovery from v1) because no single strip passed
  all five rear views; (3) W strike carries a spirit-flame burst at the
  muzzle from the source art; (4) NE/NW rear diagonals are the weakest
  directions (head profile dominates at 64px); (5) strike frames are the
  generated frame 3 — the legacy strike PNGs were replaced for sequence
  continuity (originals preserved in git history at 6aac73d and in the
  untouched `*_8dir_sheet.png` archives).
- **Spirit Wolf walk: 4-frame cycles PASS (S/E/W).** The generator
  produces turntables, not gaits, at 8 frames — three attempts (S, E ×2)
  all failed QC as turntables and were never filed. The working recipe:
  4-frame strips, side-scroller phrasing, idle sheet as the only
  reference. Deviation from spec: walk cycles delivered at 4 frames
  where they exist; the engine cycles however many numbered frames a
  set carries, so an 8-frame set drops in unchanged when drawn.
- **Spirit Wolf idle (S/E): PASS.** Breathing loop with ear/wisp motion
  and a blink; mane reads slightly greener than the legacy frame.
- **Elite Spirit Wolf (S): PASS.** Bronze-and-gold tier collar with jade
  pendant in every frame, heavier build, ~1.7× presence at 128px canvas.
- **Sword Cultivator attack (S/E/W/N): PASS WITH NOTES.** Identity,
  robe and palette hold; E is the strongest (ink-streak blade arcs).
  W anticipation/windup turn through front/back three-quarter poses
  before the leftward slash — reads as a turning draw, kept. S strike
  blade is oversized-dramatic, kept.

## Stage 2 — Rollout (attack → walk → idle)

| Actor | Stem | Attack 5f | Walk 8f | Idle 4f |
|---|---|---|---|---|
| Founder (player) | characters/player/player_founder | ⬜ (has windup/recover; add anticipation+follow) | ⬜ (has pass; numbered set) | ⬜ |
| Elder | characters/npcs/npc_elder | ⬜ | ⬜ | ⬜ |
| Farmer | characters/npcs/npc_farmer | ⬜ | ⬜ | ⬜ |
| Merchant | characters/npcs/npc_merchant | ⬜ | ⬜ | ⬜ |
| Iron Tusk Boar | enemies/beasts/enemy_iron_tusk_boar | ⬜ | ⬜ | ⬜ |
| Storm Crane | enemies/beasts/enemy_storm_crane | ⬜ | ⬜ | ⬜ |
| Abyss Jade Carp | enemies/beasts/enemy_abyss_jade_carp | ⬜ | ⬜ | ⬜ |
| Gloom Serpent | enemies/beasts/enemy_gloom_serpent | ⬜ | ⬜ | ⬜ |
| Spirit Mantis | enemies/beasts/enemy_spirit_mantis | ⬜ | ⬜ | ⬜ |
| Corrupted Spirit Wolf | enemies/demons/enemy_corrupted_spirit_wolf | ⬜ | ⬜ | ⬜ |
| Ember Spirit | enemies/demons/enemy_ember_spirit | ⬜ | ⬜ | ⬜ |
| Hungry Corpse | enemies/demons/enemy_hungry_corpse | ⬜ | ⬜ | ⬜ |
| Brawler | enemies/humans/enemy_brawler | ⬜ | ⬜ | ⬜ |
| Skirmisher | enemies/humans/enemy_skirmisher | ⬜ | ⬜ | ⬜ |
| Sentinel | enemies/humans/enemy_sentinel | ⬜ | ⬜ | ⬜ |
| Qi Archer | enemies/humans/enemy_qi_archer | ⬜ | ⬜ | ⬜ |
| Ancient Stone Guardian (boss) | enemies/bosses/boss_ancient_stone_guardian | ⬜ | ⬜ | ⬜ |
| Named variants (8) | enemies/humans/variants/* | ⬜ | ⬜ | ⬜ |

## Stage 3 — Elite variants (foe roster)

| Actor | Elite set | QC |
|---|---|---|
| Spirit Wolf (moonfang foes) | 🔨 S attack+idle ✅; E/W/N/diagonals + walk ⬜ | PASS (S) |
| Sword Cultivator archetype (humanoid proof) | ⬜ | — |
| Iron Tusk Boar | ⬜ | — |
| Storm Crane | ⬜ | — |
| Abyss Jade Carp | ⬜ | — |
| Gloom Serpent | ⬜ | — |
| Spirit Mantis | ⬜ | — |
| Corrupted Spirit Wolf | ⬜ | — |
| Ember Spirit | ⬜ | — |
| Hungry Corpse | ⬜ | — |
| Brawler | ⬜ | — |
| Skirmisher | ⬜ | — |
| Sentinel | ⬜ | — |
| Qi Archer | ⬜ | — |
| Ancient Stone Guardian (boss) | ⬜ | — |
| Named variants (8) | ⬜ | — |

## Stage 4 — Engine wiring (W22)

✅ Shipped 2026-12-04 as W22: final HEAD `43044eb`, CI `47495756375`
SUCCESS (unit 6774/0 local; integration green on CI), web export live,
pck md5 `01aed24bb0404226cd2e7252d6cc3655` verified. Implemented on top
of HEAD 6aac73d (W21 landed first, as required):
`systems/actor_sprite.gd` — `present()` gains `attack_ratio`; five-frame
attack bands (anticipation <0.18, windup <0.42, strike <0.58, follow
<0.80, recovery), each band degrading toward the strike frame when a set
lacks the richer frame; numbered walk cycles (however many `_1.._N`
frames exist) at the existing gait rates; idle breathing cycle at
2.5 fps through `_2.._N`. `entities/player.gd` — `_attack_overall_ratio()`
maps startup/active/recovery onto 0..1 (presentation bands only; hit
timing untouched). `entities/dummy.gd` — windup progress feeds the same
ratio; `_elite_base()` seam in `_refresh_sprite()` (boss / is_elite /
tier elite·rare·champion / beast rank Alpha·Ancient → `{stem}_elite` at
frame_size 128, scale 1.0 when the set exists). Unit tests:
`_fluid_animation_tests()` in tests/run_tests.gd.
Pipeline status: see the W22 section of the Compliance Addendum.

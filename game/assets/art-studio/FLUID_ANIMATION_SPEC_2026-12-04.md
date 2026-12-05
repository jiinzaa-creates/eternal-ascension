# Fluid Animation + Elite Sizes — Production Spec (2026-12-04)

Ordered by Jawanza, 2026-12-04: *"Create more sprites to give current characters
more fluid animation, give elite sizes especially for combat."*

## Stage 0 audit — what exists today

- **Library layout.** Per actor, one stem under
  `game/assets/art-studio/assets/{characters,enemies}/…`, e.g.
  `characters/companions/companion_spirit_wolf`, `characters/npcs/npc_sword_cultivator`,
  `enemies/beasts/enemy_iron_tusk_boar`, `enemies/humans/enemy_qi_archer`,
  `enemies/bosses/boss_ancient_stone_guardian`, `characters/player/player_founder`
  (+ robe/hair/skin colourways of the founder).
- **Frame files.** The engine loads *individual* 64×64 RGBA PNGs, never the
  archive sheets: `{stem}_idle_{dir}.png`, `{stem}_walk_{dir}_{left|right|a|b}.png`
  (+ optional `_pass`), `{stem}_attack_{dir}.png` (+ optional `_windup`,
  `_recover` — today only the founder ships those). Directions are the 8
  compass points `e se s sw w nw n ne`, each drawn individually, never mirrored.
  Archive sheets (`*_8dir_sheet.png`, `*_walk_sheet.png`) are documentation only.
- **Current counts (the choppiness Jawanza flagged):** idle 1 frame/dir,
  walk 2 frames/dir, attack 1 frame/dir (founder: walk 3, attack 3).
- **Feet pivot.** Alpha bbox bottom sits at y=64 (canvas bottom), subject
  roughly centred horizontally. `ActorSprite` centres the texture and offsets
  it −frame_size/2, so the canvas bottom is the ground line.
- **Playback** (`game/systems/actor_sprite.gd`, `present()`): idle = the single
  frame; walk picks left/right/pass by `sin(time × rate)` (rates walk 7 /
  run 10 / sprint 13 rad/s); attack picks windup/strike/recover from the
  caller's combat phase string (only `Player` passes a phase today; `Dummy`
  and `Npc` pass none, so foes show the strike frame throughout).
  `Animator.time` is time-in-state and resets on state change.
- **Tier seam (elite selection).** `Dummy._refresh_sprite()` in
  `game/entities/dummy.gd` resolves every foe's sprite set: beasts by
  `species_id` (with `Beasts.rank_of(beast_rank).scale` — Young .9 / Adult 1 /
  Alpha 1.18 / Ancient 1.38), bosses at scale 1.7, champions 1.35, humanoid
  tiers from `monster_tier` (normal/magic/elite/rare/champion, set by
  `make_elite` / `make_rare` / `make_champion` / tier cascade at spawn).
  Today elites get *no* distinct art — only a drawn ring.

## Target frame counts (all 8 directions, individually drawn)

| Action | Frames/dir | Stems (dir = e/se/s/sw/w/nw/n/ne) |
|---|---|---|
| Idle | 4 | `{stem}_idle_{dir}.png` (frame 1 = existing), `_idle_{dir}_2`, `_3`, `_4` |
| Walk | 8 | `{stem}_walk_{dir}_1` … `_8` (numbered; legacy left/right/a/b/pass kept as fallback) |
| Attack | 5 | anticipation `{stem}_attack_{dir}_anticipation`, windup `_windup` (exists in vocabulary), strike `{stem}_attack_{dir}.png` (frame 3), follow-through `_follow`, recovery `_recover` |

Attack is the priority (Jawanza: "especially for combat"): anticipation →
wind-up → strike → follow-through → recovery, one continuous motion per
direction, same weapon, same costume, same palette as the existing strike
frame, which remains frame 3 of the new sequence (the existing attack PNG is
reused verbatim as the strike frame — hit resolution timing cannot drift).

## Playback wiring (Stage 4, presentation only)

- Idle: cycle the existing numbered frames at 2.5 fps from `Animator.time`
  (breathing loop), using only frames that exist on disk.
- Walk: gait phase = `time × rate / 2π`; frame = phase × 8 over the numbered
  frames when present, else today's left/pass/right behaviour, unchanged.
- Attack: caller's phase string + phase ratio select the 5 frames —
  startup: anticipation (ratio < .5) → windup; active: strike;
  recovery: follow (ratio < .5) → recover. `Player` already computes the
  ratio (`_attack_swing`); `Dummy` will pass its own phase (windup state =
  startup; the release frame = active; post-release cooldown = recovery).
  **No gameplay timing changes**: phases, durations and the damage frame are
  exactly as today; only which texture shows inside an existing phase moves.
- Fallback law (unchanged): any missing frame falls back to the set's idle
  frame for that direction, then idle south, then the code-drawn body.

## Elite sizes

- **Canvas 128×128**, same naming with an `_elite` stem suffix:
  `{stem}_elite_idle_{dir}.png`, `{stem}_elite_walk_{dir}_1..8`,
  `{stem}_elite_attack_{dir}…` (same 4/8/5 counts — elites are the combat
  showcase). Subject drawn at ~1.7× the standard subject's pixel height,
  feet on the canvas bottom (y=128), centred. Heavier silhouette and tier
  ornament in the bible's existing rarity language (deeper ink, bronze/gold
  trim accents already used by the tier rings) — **no new colour families**,
  same face/hair/fur/robe colours as the standard set.
- **Selection seam:** `Dummy._refresh_sprite()` — when the body is a boss,
  `monster_tier` ∈ {elite, rare, champion}, or a beast of rank Alpha/Ancient,
  prefer `{stem}_elite` (frame_size 128, scale 1.0 × the rank scale for
  beasts) when its `_elite_idle_s.png` exists; otherwise today's standard
  path, byte-for-byte. NPCs and the player never take elite sets.
- Collision, stats, spawn rates: untouched. Elite size is presentation only.

## Production method

- Generate per-direction animation strips with the media tool, using the
  actor's existing sheets as reference images on every call. Strip =
  one direction × all frames of one action, on a flat solid key background
  (magenta #FF00FF default; pure green #00FF00 for magenta/pink subjects —
  recorded per actor in the tracker).
- Process with PIL: slice strip into equal cells, chroma-key the background
  (edge-connected flood + despill), downscale to 64×64 (128×128 elite),
  normalise so the alpha bbox bottom = canvas bottom and the subject is
  horizontally centred, save under the library stem.
- QC per sheet (verdicts in the tracker): style match vs the existing set
  side-by-side, identity continuity (face/hair/fur/robe/weapon), feet pivot
  alignment across frames, all 8 directions present and not mirrored,
  no text/gibberish, no stray artefacts, no background residue. Failures are
  regenerated, never filed; rejected material lives in scratch only
  (`~/workspace/sprite-fluidity/scratch/`).

## Order of work

Stage 1 pilot: Spirit Wolf + Sword Cultivator (fluid sets + elite variants).
Stage 2 rollout: (a) attack sets for all remaining actors, (b) walk cycles,
(c) idle cycles. Stage 3: elite variants for the full foe roster.
Stage 4: engine wiring + full pipeline (import/unit/integration/CI/export).

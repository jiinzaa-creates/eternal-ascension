# AQW Depiction — Production Tracker

Spec: `AQW_DEPICTION_SPEC_2026-12-05.md`. Plan:
`~/workspace/audits/Open_World_W23_AQW_Depiction_Plan_2026-12-05.md`.
Status key: ✅ done+QC pass · 🔨 in progress · ⬜ not started ·
❌ QC fail (regenerate, never file) · ⛔ blocked (evidence recorded).

Pipeline: per-direction strips on magenta key #FF00FF with reference
images → `~/workspace/sprite-fluidity/process_strip.py` (chroma key,
mass-quantile split, shared scale, feet-pivot) → `cleanup_frames.py` →
filed under `assets/wardrobe/…`. Skin/face layers extracted from the
processed body frames by palette classification (bible §77 method).
Hair/headgear layers via invisible-mannequin edits on body frames.
QC is on rendered composites (8 dirs × idle/walk/attack samples) —
proof sheets: `~/workspace/audits/W23_proof_sheet1_two_characters.png`,
`~/workspace/audits/W23_proof_sheet2_gear_changes_look.png`.

Post-filing QC passes (2026-12-05): strip edge-bleed components
scrubbed from hair/head/outfit/back/weapon layers (largest component
always kept); jade circlet normalized to a uniform small ring seated
on the head top (source frames varied from a small ring to a full
halo by pose); sect cap re-anchored per frame (S-facing frames sat
+8px right of the head); walk frames synthesized for hair/head
layers from body head-anchor deltas (the generator sets carried
idle+attack only; without them the layers fell back to idle frames
mid-stride). Known minor artifacts, visible in the proof sheets:
a detached sleeve fragment in outfit_azure walk_n_2; flowing-F
walk-N crown coverage is thin; body garment differs across
animations under the outfit layer (covered by design — all pilot
outfits are long robes).

## Stage 1 — Pilot art

### Bodies (full pose set: idle 4f · walk 4f · attack 5f, 8 dirs)

| Body | Stem | Idle | Walk | Attack | Skin layer | Face layer | QC |
|---|---|---|---|---|---|---|---|
| Masculine | wardrobe/bodies/body_m | ✅ 31* | ✅ 32 | ✅ 24* | ✅ 57 | ✅ 57 | ✅ composites |
| Feminine | wardrobe/bodies/body_f | ✅ 32 | ✅ 32 | ✅ 25 | ✅ 60 | ✅ 60 | ✅ composites |

*M idle_e keeps frames 1+4 only (2–3 tilted the head + a breath
puff); M attack_s has no anticipation frame (source frame was a
different character) — the band resolver degrades to windup.

### Hair (tint colours; full pose set per style)

| Style | Stem | Poses | QC |
|---|---|---|---|
| Topknot | wardrobe/hair/hair_topknot (+_f) | ✅ 57 M / 60 F (extracted from body frames) | ✅ |
| Flowing | wardrobe/hair/hair_flowing (+_f) | ✅ idle+attack native, walk synthesized | ✅ |
| Short crop | wardrobe/hair/hair_short (+_f) | ✅ idle+attack native, walk synthesized | ✅ |
| Twin tails / bun | wardrobe/hair/hair_bun | ⬜ deferred to Stage 2 | — |

### Outfits (full pose set)

| Set | Stem | Poses | Back stem | QC |
|---|---|---|---|---|
| Starter travelling robe | wardrobe/outfits/outfit_starter | ✅ 57 | — | ✅ |
| Azure Cloud sect kit | wardrobe/outfits/outfit_azure | ✅ 57 | — | ✅ |
| Crimson Lotus kit | wardrobe/outfits/outfit_crimson | ✅ 57 | — | ✅ |

Outfits are tailored on the masculine frame and shared by both
frames in the pilot (loose robes; feminine-tailored sets are
Stage 2).

### Head / Back / Weapons

| Piece | Stem | Poses | QC |
|---|---|---|---|
| Sect cloth cap | wardrobe/head/head_sect_cap (+_f) | ✅ idle+attack native, walk synthesized | ✅ re-anchored |
| Jade circlet | wardrobe/head/head_circlet (+_f) | ✅ idle+attack native, walk synthesized | ✅ normalized |
| Traveller's cloak | wardrobe/back/back_cloak | ✅ 57 | ✅ |
| Sword | wardrobe/weapons/weapon_sword | ✅ attack 23 (hidden at rest) | ✅ |
| Spear | wardrobe/weapons/weapon_spear | ✅ attack 23 | ✅ |
| Staff | wardrobe/weapons/weapon_staff | ✅ attack 23 | ✅ |

Filed total: 1,233 frames under `assets/wardrobe/`.

## Stage 1 — Code

| Piece | Status |
|---|---|
| Appearance record v2 (fields + legacy derivation + round-trip) | ✅ |
| `data/wardrobe.json` + DB `visual` kind + item `visual` fields (18 bases) | ✅ |
| `Wardrobe.layers_for` resolver (cosmetic → equipped → default) | ✅ |
| `ActorSprite.configure_layers` (N layers, per-layer tint/fallback, z table, flash) | ✅ |
| Creator: Frame/Hair-style/Eyes fields + live composed preview | ✅ |
| Player: composed `_present_sprite` from equipment + appearance | ✅ |
| Character sheet: full-stack paper doll + cosmetic wardrobe bar | ✅ |
| Record (F5): composed portrait in header | ✅ |
| NPC proof: composed Outer Disciples (seeded) | ✅ |
| Unit + integration tests | ✅ unit 6805/0 (+31), integration 1655/0 (+4) |

Pipeline (2026-12-05): code commit `aa4efb8`; CI `47510334426`
SUCCESS attempt 1; web export gh-pages `5249ab9`, live pck md5
`4eeb0fd11533874333017233bd7373a2` verified equal to the local export.

## Stage 2 — Follow-up (not this run)

- NPC world rollout: every townsfolk archetype composed; signature NPCs
  (Elder Bai, named story characters) mapped to authored layer sets.
- Full wardrobe: per-base visuals for all 68 item bases (18 tagged in
  the pilot; weapon families whip/bow/fan/spirit/heavy unmapped);
  bun hairstyle; feminine-tailored outfit sets; sect kits for the
  other 11 sects; beast tint/marking variants.
- Native walk sets for flowing/short hair and headgear (the pilot
  synthesizes them from idle frames + body anchor deltas).
- Eye/face variants beyond tint (baked face variants per body).
- W22 remainder (wolf/cultivator fluid directions) — independent track.

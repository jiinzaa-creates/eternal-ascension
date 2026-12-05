# AQW-Style Depiction — Layer Composition Spec (2026-12-05)

Ordered by Jawanza, 2026-12-05: *"Create the depiction overhaul like the
game AQW"* — AdventureQuest Worlds' law translated to this engine:
**gear is appearance · sect is silhouette · rarity is visible · cosmetic
look is a free choice separate from stats.** Plan:
`~/workspace/audits/Open_World_W23_AQW_Depiction_Plan_2026-12-05.md`.
Tracker: `AQW_DEPICTION_PRODUCTION_TRACKER.md` beside this file.

## 1. Frame grammar (unchanged from the W22 spec)

Layers are individual 64×64 RGBA PNGs under
`game/assets/art-studio/assets/wardrobe/<group>/<stem>_<frame>.png`, using
the exact frame vocabulary `ActorSprite` already resolves:

| Action | Frames per direction |
|---|---|
| Idle | `{stem}_idle_{dir}` + `_idle_{dir}_2`, `_3`, `_4` (4-frame breathing cycle) |
| Walk | `{stem}_walk_{dir}_1` … `_4` (numbered; engine cycles what exists) |
| Attack | `{stem}_attack_{dir}` (strike, frame 3) + `_anticipation`, `_windup`, `_follow`, `_recover` |

Directions `e se s sw w nw n ne`, each drawn individually, never mirrored.
Feet pivot: subject's alpha-bbox bottom on the canvas bottom (y=64),
subject centred horizontally — identical to every existing set, so layers
composite pixel-true when every layer is produced from the same pose
templates (see §5).

## 2. The layer stack

Slots in stack order (bottom → top). A slot may be empty (no layer).

| # | Slot | Content | Tint |
|---|---|---|---|
| 1 | `back` | cloak/cape | none |
| 2 | `body` | body frame in neutral under-robe | none |
| 3 | `skin` | exposed skin (head, neck, hands) | skin tone |
| 4 | `outfit` | robe/armor set (incl. its own belt/sash/trim) | none |
| 5 | `face` | eyes/brows/mouth detail | eye colour |
| 6 | `hair` | hairstyle | hair colour |
| 7 | `head` | hat/helm/circlet | none |
| 8 | `weapon` | held weapon | none |

### Per-direction draw order (z, body = 0)

- **Front (s, se, sw)** and **profile (e, w)**: back −2 · body 0 · skin +1 ·
  outfit +2 · face +3 · hair +4 · head +5 · weapon +6. (The cape hangs
  behind the body; the held weapon reads over the silhouette.)
- **Back (n, ne, nw)**: body 0 · skin +1 · outfit +2 · face +3 (its frames
  are near-empty from behind — the extraction yields no face pixels) ·
  hair +4 · back +5 · weapon +6 · head +7. (From behind, the cape is the
  outermost garment; the hat still crowns the head above the cape's
  shoulder line; the weapon stays readable at the side.)

`ActorSprite` sets each layer sprite's `z_index` from this table on every
`present()` (relative z, so the stack moves as one Y-sorted unit, exactly
like today's two overlays).

## 3. Appearance record v2 (`systems/appearance.gd`)

Legacy fields are retained and keep their saved meaning: `robe`, `hair`,
`skin`, `presentation`. New fields (all additive in the same dict):

| Field | Type | Meaning |
|---|---|---|
| `body` | int | 0 = masculine frame, 1 = feminine frame |
| `skin_tone` | int | index into `SKINS` (the tone palette) |
| `hair_style` | String | wardrobe visual id of the hairstyle (`"topknot"`…) |
| `hair_color` | int | index into `HAIRS` (the tint palette) |
| `eyes` | int | index into `EYES` (name + hex) |
| `cosmetic` | Dictionary | `{"armor","helmet","back","weapon"}` → visual id or `""` |

**Legacy derivation** (a save with no v2 keys): body 0 · skin_tone = legacy
`skin` · hair_color = legacy `hair` · hair_style `"topknot"` (the Founder's
hairstyle, which the legacy overlays drew) · eyes 0 · cosmetics empty. The
legacy `robe` index no longer drives the world look once v2 resolves (the
worn outfit does); it stays in the record untouched for the code-drawn
fallback body, which still reads robe/hair/skin colours exactly as before.

**Tints.** The skin layer art is produced in the lightest tone
(`SKINS[0] #e6c9a8`); a tone's layer tint is the per-channel ratio
target/base (≤ 1 per channel), so tone 0 is exactly white. Hair layer art
is produced in a pale silver-white; the hair tint is the palette hex at
reduced value so shading survives (tint = hex colour, art drawn bright).
The face layer's eye pixels are produced in pure white; the eye tint is
the chosen eye hex; brow/mouth pixels are near-black and stay near-black
under any tint.

## 4. Wardrobe data (`data/wardrobe.json` → DB kind `"visual"`)

```json
{"visuals": [
  {"id": "outfit.starter", "name": "Travelling Robe", "category": "armor",
   "stem": "wardrobe/outfits/outfit_starter"},
  {"id": "back.cloak", "name": "Traveller's Cloak", "category": "back",
   "stem": "wardrobe/back/back_cloak", "cosmetic": true}
]}
```

- `stem` is relative to `res://assets/art-studio/assets/`; the frame files
  append `_<frame>.png` per §1.
- An outfit def may carry `back_stem`: a cape that is part of the set,
  used when no separate back layer resolves.
- `cosmetic: true` marks a wardrobe entry selectable as a cosmetic
  override without owning an item (the starter wardrobe: sect cap,
  traveller's cloak).
- Item bases in `data/items.json` gain `"visual": "<visual id>"` for the
  pilot categories. Weapons without a mapped base fall back by
  `weapon_type`: sword/saber/greatsword/dagger → `weapon.sword`,
  spear/polearm → `weapon.spear`, staff → `weapon.staff`; other types
  resolve no weapon layer in the pilot.

**Resolution order** (per category, `Wardrobe.layers_for`):
cosmetic override (if it names a visual of that category) → equipped
item's visual → category default:
- armor → origin kit: `origin.sect_orphan` ⇒ `outfit.azure_cloud`,
  anything else ⇒ `outfit.starter`; if the resolved outfit def carries a
  `back_stem` and no back layer resolved, the set's cape fills `back`.
- helmet / back / weapon → none.
Stats always come from the equipped item; the cosmetic override changes
only which visual id the resolver returns. Unequipping the stat item
keeps the cosmetic look (AQW's rule: the look is a choice, not the gear).

## 5. Production standard (layers)

- **One pose template per body frame.** The body strips are generated
  first (magenta key #FF00FF, the actor's concept + Founder set as
  reference) and processed with the W22 pipeline (shared scale from the
  neutral frame, feet pivot, centred). Every worn layer for that body is
  produced against the SAME processed body frames.
- **Worn layers** are generated as *invisible-mannequin edits*: the
  processed body strip is the reference image; the ask is the same poses
  with only the garment/hair/weapon present, everything else flat
  magenta. Processed with the identical scale/pivot parameters as the
  body strip it was edited from, so composites align.
- **Fallback method** (§77 classification extraction): if an edit cannot
  hold the poses, generate the full dressed character and extract the
  layer by palette classification + connected-component grow, validated
  against a ground-truth diff (the §77 method, measured 0.84–0.89
  precision / 0.97–1.00 recall on this engine's art).
- **Skin and face layers are extracted, never generated**: skin = the
  body frames' skin-palette pixels (head/neck/hands) classified per §77;
  face = the eye/brow/mouth pixel clusters inside the head region, with
  iris pixels repainted pure white for the eye tint.
- **Grade**: all new layer art is produced in one programme at the W22
  pilot grade (brighter, more saturated than the legacy painterly
  frames) — consistent *within the stack*, which is what a composite
  needs. The legacy authored sets are untouched.
- **QC is on composites**: for every body × outfit × hair combination
  shipped, render the full stack in all 8 directions across idle frame 1,
  walk frame 2 and the attack strike, and inspect alignment (feet line,
  head anchor, hand/weapon contact). A layer that misaligns is
  regenerated or the category ships absent — never filed misaligned.

## 6. Surfaces

- **Creator** (creation stage 1): rows for Origin (TAB), Frame (F), Hair
  style (G), Hair colour (X), Skin tone (C), Eyes (H), Presentation (N),
  Physique (P). A live preview panel at the right renders the composed
  stack at 2× (128px) from the same `appearance_layers()` the world uses,
  cycling idle → walk → attack facing south on a ~6s loop.
- **Character sheet**: the paper doll draws the full resolved stack
  (idle-south) — "as the road sees you" now includes gear and cosmetics.
  A wardrobe bar along the sheet's foot cycles cosmetic overrides:
  ↑/↓ choose the category (Outfit / Head / Back / Weapon), ←/→ cycle the
  look among *worn item* + owned items' visuals in that category +
  cosmetic wardrobe entries.
- **The Cultivator's Record (F5)**: the composed portrait (idle-south
  stack) at 96px in the page header, every tab.
- **NPC proof (pilot)**: Outer Disciples compose from the wardrobe —
  body, skin tone, hair style/colour seeded deterministically from the
  NPC's id, Azure Cloud kit as the outfit. All other NPCs keep their
  authored sets in the pilot.

## 7. What the pilot is not

No new equipment slot (cape rides outfit defs + cosmetics), no stat or
timing change, no beast changes (authored sheets + W22 elites stand), no
signature-NPC remapping, no audio. Full wardrobe breadth, per-base
visuals for every item, and NPC world rollout are Stage 2.

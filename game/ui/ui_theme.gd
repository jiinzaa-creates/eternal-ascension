class_name UiTheme
extends RefCounted
## The design tokens for the whole interface (UI Directive, Part 2;
## Milestone 2). One owner for every colour, size, spacing and duration
## the UI speaks, so a panel cannot drift from the family by re-declaring
## a near-miss literal — the GOLD split between the world map (#d8b25c)
## and the shop (#d8c070) is the drift this file exists to end.
##
## The grammar stays the Art Studio lock: ink panels, bronze rules, jade
## hairlines (VISUAL_BIBLE §§15/20). UiFrame draws with these tokens;
## screens read them; nobody re-declares them.

# ---------------------------------------------------------------- chrome
const INK := Color("#e6eef2")          ## Primary text.
const MUTED := Color("#8fa2ab")        ## Secondary text.
const FAINT := Color("#5d6d75")        ## Tertiary text, hints.
const ACCENT := Color("#9fe0c0")       ## Jade-mint accent: selection, success.
const GOLD := Color("#d8c070")         ## The one gold (shop value won).
const BRONZE := Color("#b08b3d")
const BRONZE_DIM := Color("#6a5638")
const JADE := Color("#3d8a68")
const EDGE := Color("#2b343a")
const PANEL_DEEP := Color("#0b0f12")   ## Satellite panel ground (alpha at use).
const GROUND_LOW := Color("#0e1418")   ## Empty slots, recessed ground.
const PANEL_HUD := Color("#0d1216")    ## Ambient HUD ground (alpha at use).
const RAISED := Color("#141d23")       ## Rows, slots, cards above the ground.
const RAISED_ACTIVE := Color("#17272e")
const VEIL := Color("#070b0d")         ## Cooldown veils (alpha at use).
const DIM := Color("#05080a")          ## Page dim behind modals (alpha at use).
const RIFT := Color("#d0b0ff")         ## Hidden-realm violet.

# ---------------------------------------------------------------- states
const DISABLED := Color("#6f7f88")
const WARNING := Color("#d8a24f")
const ERROR := Color("#e0684f")
const SUCCESS := ACCENT
const FOCUS := Color("#ffd07f")
const HOVER_WASH := Color(1, 1, 1, 0.06)
const SELECT_WASH := Color(1, 1, 1, 0.10)

# ----------------------------------------------------------------- sizes
const FONT_TITLE := 20
const FONT_BODY := 13
const FONT_SMALL := 11
const FONT_TINY := 9
const PAD := 16.0
const ROW_HEIGHT := 26.0
const ICON_CELL := 34.0

# ------------------------------------------------------------- durations
const FADE_SECONDS := 0.15
## The cursor pulse period (Milestone 24).
const PULSE_SECONDS := 1.6
const TOAST_SECONDS := 6.0

# ------------------------------------------------------- realm colours
## The cultivation ladder as colour (Directive Part 2: "distinctive
## cultivation realm colors"), authored as a progression: ash jade at the
## mortal root, the golden core, soul cyan, void violet, the tribulation
## ember, and the warm white of the Primordial Dao. Keyed by realm index
## 1–12 (data/realms.json order); out-of-range indices clamp.
const REALM_COLORS: Array[Color] = [
	Color("#9fb4a4"),  # 1  Qi Condensation — ash jade
	Color("#6fa287"),  # 2  Foundation Establishment — true jade
	Color("#c9a86a"),  # 3  Core Formation — core bronze-gold
	Color("#7fd4c9"),  # 4  Nascent Soul — soul cyan
	Color("#5fb8dd"),  # 5  Spirit Transformation — spirit azure
	Color("#8a7fd4"),  # 6  Void Refinement — void violet
	Color("#b48ae0"),  # 7  Body Integration — bright violet
	Color("#e08ab4"),  # 8  Mahayana — great-vehicle rose
	Color("#f0764f"),  # 9  Tribulation Transcendence — tribulation ember
	Color("#dfe9ff"),  # 10 True Immortal — ice white
	Color("#ffd98a"),  # 11 Mystic Sovereign — sovereign gold
	Color("#fff3c4"),  # 12 Primordial Dao — warm white-gold
]


static func realm_color(realm: int) -> Color:
	return REALM_COLORS[clampi(realm, 1, REALM_COLORS.size()) - 1]


## The two HUD palettes as pure data (standard / high contrast), so the
## accessibility swap stays testable without a rendered frame. Every key
## the HUD reads must exist in both — the token test pins it.
static func palette(high_contrast: bool) -> Dictionary:
	if high_contrast:
		return {
			"panel": Color("#000000", 0.93),
			"ink": Color("#ffffff"),
			"muted": Color("#dce6ec"),
			"accent": Color("#ffe066"),
		}
	return {
		"panel": Color(PANEL_HUD, 0.74),
		"ink": INK,
		"muted": MUTED,
		"accent": ACCENT,
	}

class_name Appearance
extends RefCounted
## How a cultivator looks.
##
## Legacy fields are palette indices (robe, hair, skin, presentation) and
## are what the code-drawn fallback body and the founder colourways read.
## The W23 fields drive the composed wardrobe body (see the AQW depiction
## spec): a body frame, a skin tone and hair colour applied as tints over
## extracted layers, a hairstyle and eye colour chosen from the wardrobe,
## and per-category cosmetic overrides. Indices are what get saved, so
## reordering a palette would change an existing character — append to
## them instead. New fields are additive in the same dict: a save written
## before W23 derives them from its legacy indices (see from_dict), so
## the schema version does not move.

const ROBES := ["#3f6fa8", "#7d4a9c", "#3d8a68", "#a8563f", "#4c5560", "#b08b3d"]
const HAIRS := ["#1d1f22", "#3a2a1e", "#6b4a2c", "#c9b48a", "#8b1f1f", "#dcdcdc"]
const SKINS := ["#e6c9a8", "#d6ab84", "#b9865e", "#8d5a3b", "#6a452e"]
const PRESENTATIONS := ["she/her", "he/him", "they/them"]
## Eye colours for the composed face layer: the layer's iris pixels are
## authored white, so the tint IS the colour the road sees.
const EYES := ["#2a2320", "#5a3a22", "#3f5a36", "#33506e", "#6e3333", "#7a6a2f"]
const EYE_NAMES := ["Ink", "Umber", "Moss", "River", "Ember", "Brass"]
## Hairstyles the wardrobe carries, in creator order. The ids are
## wardrobe visual ids minus their category prefix: "topknot" is
## hair.topknot in data/wardrobe.json.
const HAIR_STYLES := ["topknot", "flowing", "short"]
const HAIR_STYLE_NAMES := ["Topknot", "Flowing", "Short Crop"]
## Cosmetic override categories, in wardrobe-bar order.
const COSMETIC_CATEGORIES := ["armor", "helmet", "back", "weapon"]

var robe := 0
var hair := 0
var skin := 0
var presentation := 0
## W23 composed-body fields.
var body := 0 # 0 = masculine frame, 1 = feminine frame
var skin_tone := 0 # index into SKINS; the tint over the skin layer
var hair_style := "topknot"
var hair_color := 0 # index into HAIRS; the tint over the hair layer
var eyes := 0 # index into EYES
var cosmetic := {"armor": "", "helmet": "", "back": "", "weapon": ""}


func cycle(field: String, direction: int = 1) -> void:
	match field:
		"robe":
			robe = wrapi(robe + direction, 0, ROBES.size())
		"hair":
			hair = wrapi(hair + direction, 0, HAIRS.size())
			hair_color = hair
		"skin":
			skin = wrapi(skin + direction, 0, SKINS.size())
			skin_tone = skin
		"presentation":
			presentation = wrapi(presentation + direction, 0, PRESENTATIONS.size())
		"body", "frame":
			body = wrapi(body + direction, 0, 2)
		"eyes":
			eyes = wrapi(eyes + direction, 0, EYES.size())
		"hair_style":
			var idx := HAIR_STYLES.find(hair_style)
			idx = wrapi(idx + direction, 0, HAIR_STYLES.size())
			hair_style = String(HAIR_STYLES[idx])


func robe_color() -> Color:
	return Color(ROBES[clampi(robe, 0, ROBES.size() - 1)])


func hair_color_tint() -> Color:
	return Color(HAIRS[clampi(hair_color, 0, HAIRS.size() - 1)])


## The flat skin tone colour, for the code-drawn body (legacy API).
func skin_color() -> Color:
	return Color(SKINS[clampi(skin_tone, 0, SKINS.size() - 1)])


## The skin layer art is produced in the lightest tone, so a tone's
## layer tint is the per-channel ratio target/base (never above 1).
func skin_tint() -> Color:
	var base := Color(SKINS[0])
	var target := Color(SKINS[clampi(skin_tone, 0, SKINS.size() - 1)])
	return Color(target.r / base.r, target.g / base.g, target.b / base.b)


func eye_color() -> Color:
	return Color(EYES[clampi(eyes, 0, EYES.size() - 1)])


func eye_name() -> String:
	return String(EYE_NAMES[clampi(eyes, 0, EYE_NAMES.size() - 1)])


func hair_style_name() -> String:
	var idx := HAIR_STYLES.find(hair_style)
	return String(HAIR_STYLE_NAMES[idx]) if idx >= 0 else hair_style


func pronouns() -> String:
	return String(PRESENTATIONS[clampi(presentation, 0, PRESENTATIONS.size() - 1)])


func label() -> String:
	return "%s · %s · %s · %s" % [
		ROBES[clampi(robe, 0, ROBES.size() - 1)],
		HAIRS[clampi(hair, 0, HAIRS.size() - 1)],
		SKINS[clampi(skin, 0, SKINS.size() - 1)],
		pronouns(),
	]


func to_dict() -> Dictionary:
	return {
		"robe": robe, "hair": hair, "skin": skin, "presentation": presentation,
		"body": body, "skin_tone": skin_tone, "hair_style": hair_style,
		"hair_color": hair_color, "eyes": eyes, "cosmetic": cosmetic.duplicate(),
	}


## Out-of-range indices are clamped rather than trusted: a hand-edited save should
## never crash a draw call. A dict without the W23 keys is a legacy save:
## its composed look derives from the legacy indices (the topknot is the
## hairstyle the founder overlays always drew), so an old character
## keeps a coherent face under the new renderer.
func from_dict(data: Dictionary) -> void:
	robe = clampi(int(data.get("robe", 0)), 0, ROBES.size() - 1)
	hair = clampi(int(data.get("hair", 0)), 0, HAIRS.size() - 1)
	skin = clampi(int(data.get("skin", 0)), 0, SKINS.size() - 1)
	presentation = clampi(int(data.get("presentation", 0)), 0, PRESENTATIONS.size() - 1)
	body = clampi(int(data.get("body", 0)), 0, 1)
	skin_tone = clampi(int(data.get("skin_tone", skin)), 0, SKINS.size() - 1)
	hair_color = clampi(int(data.get("hair_color", hair)), 0, HAIRS.size() - 1)
	var style: String = data.get("hair_style", "topknot")
	hair_style = style if HAIR_STYLES.has(style) else "topknot"
	eyes = clampi(int(data.get("eyes", 0)), 0, EYES.size() - 1)
	cosmetic = {"armor": "", "helmet": "", "back": "", "weapon": ""}
	var saved_cosmetic: Variant = data.get("cosmetic", {})
	if typeof(saved_cosmetic) == TYPE_DICTIONARY:
		for category in COSMETIC_CATEGORIES:
			var raw_v: Variant = saved_cosmetic.get(category, "")
			cosmetic[category] = raw_v if typeof(raw_v) == TYPE_STRING else ""

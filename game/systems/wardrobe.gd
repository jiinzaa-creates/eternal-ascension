class_name Wardrobe
extends RefCounted
## The W23 depiction resolver: turns an Appearance record plus the worn
## equipment into the ordered layer stack an ActorSprite draws (see the
## AQW depiction spec in assets/art-studio). AQW's law, as data:
## gear is appearance (the worn item's visual), sect is silhouette (the
## origin kit is the default outfit), rarity is visible (a finer item
## carries a finer visual), and the cosmetic look is a free choice
## separate from stats (the override wins over the worn item, and the
## worn item's stats never move).
##
## Layer dicts are {"slot", "base", "tint"}: slot is one of back, body,
## skin, outfit, face, hair, head, weapon; base is the full frame stem;
## tint is the layer's authored modulate. Resolution per category:
## cosmetic override -> equipped item's visual -> category default.

const ROOT := "res://assets/art-studio/assets/"
const CATEGORY_SLOTS := {"armor": "armor", "helmet": "helmet", "weapon": "weapon"}
const WEAPON_TYPE_VISUALS := {
	"sword": "weapon.sword", "saber": "weapon.sword",
	"greatsword": "weapon.sword", "dagger": "weapon.sword",
	"spear": "weapon.spear", "polearm": "weapon.spear",
	"staff": "weapon.staff",
}


static func visual_def(id: String, db: Object) -> Dictionary:
	return db.by_id("visual", id)


static func stem_for(def: Dictionary, body: int) -> String:
	if body == 1 and String(def.get("stem_f", "")) != "":
		return String(def["stem_f"])
	return String(def.get("stem", ""))


static func _layer(slot: String, def: Dictionary, body: int, tint: Color) -> Dictionary:
	return {"slot": slot, "base": ROOT + stem_for(def, body), "tint": tint}


## The visual id a category shows, before it becomes a layer. Exposed
## for the character sheet's wardrobe bar and for tests.
static func resolve_category(category: String, appearance: Appearance,
		equipment: Dictionary, origin_id: String, db: Object) -> String:
	var override := String(appearance.cosmetic.get(category, ""))
	if override != "":
		var odef := visual_def(override, db)
		if not odef.is_empty() and String(odef.get("category", "")) == category:
			return override
	var slot := String(CATEGORY_SLOTS.get(category, ""))
	if slot != "":
		var instance: Variant = equipment.get(slot, {})
		if typeof(instance) == TYPE_DICTIONARY and not instance.is_empty():
			var base: Dictionary = db.by_id("base", String(instance.get("base", "")))
			var visual := String(base.get("visual", ""))
			if visual != "":
				var vdef := visual_def(visual, db)
				if not vdef.is_empty() and String(vdef.get("category", "")) == category:
					return visual
			if category == "weapon":
				var by_type := String(WEAPON_TYPE_VISUALS.get(
					String(base.get("weapon_type", "")), ""))
				if by_type != "":
					return by_type
	if category == "armor":
		return "outfit.azure_cloud" if origin_id in ["sect_orphan", "origin.sect_orphan"] \
			else "outfit.starter"
	return ""


## The full ordered stack for one actor. `body` selects the frame every
## layer was authored against; hair and headgear carry a feminine stem
## variant (stem_f) picked here when the frame is feminine.
static func layers_for(appearance: Appearance, equipment: Dictionary,
		origin_id: String, db: Object) -> Array:
	var body := appearance.body
	var frame := "feminine" if body == 1 else "masculine"
	var layers: Array = []
	var outfit_id := resolve_category("armor", appearance, equipment, origin_id, db)
	var outfit_def := visual_def(outfit_id, db)
	var back_id := resolve_category("back", appearance, equipment, origin_id, db)
	var back_def := visual_def(back_id, db)
	if back_def.is_empty() and not outfit_def.is_empty() \
			and String(outfit_def.get("back_stem", "")) != "":
		layers.append({"slot": "back",
			"base": ROOT + String(outfit_def["back_stem"]), "tint": Color.WHITE})
	elif not back_def.is_empty():
		layers.append(_layer("back", back_def, body, Color.WHITE))
	layers.append(_layer("body", visual_def("body." + frame, db), body, Color.WHITE))
	layers.append(_layer("skin", visual_def("skin." + frame, db), body, appearance.skin_tint()))
	if not outfit_def.is_empty():
		layers.append(_layer("outfit", outfit_def, body, Color.WHITE))
	layers.append(_layer("face", visual_def("face." + frame, db), body, appearance.eye_color()))
	var hair_def := visual_def("hair." + appearance.hair_style, db)
	if not hair_def.is_empty():
		layers.append(_layer("hair", hair_def, body, appearance.hair_color_tint()))
	var head_id := resolve_category("helmet", appearance, equipment, origin_id, db)
	if head_id != "":
		layers.append(_layer("head", visual_def(head_id, db), body, Color.WHITE))
	var weapon_id := resolve_category("weapon", appearance, equipment, origin_id, db)
	if weapon_id != "":
		layers.append(_layer("weapon", visual_def(weapon_id, db), body, Color.WHITE))
	return layers


## The cosmetic choices a category offers: the worn look ("") plus the
## visuals of every owned item in the category plus wardrobe entries
## flagged cosmetic. Owned ids arrive from the caller (inventory +
## equipment), so this stays a pure function of data.
static func cosmetic_options(category: String, owned_visual_ids: Array,
		db: Object) -> Array:
	var options: Array = [""]
	for id in owned_visual_ids:
		var def := visual_def(String(id), db)
		if not def.is_empty() and String(def.get("category", "")) == category \
				and not options.has(String(id)):
			options.append(String(id))
	for def in db.visuals:
		if typeof(def) == TYPE_DICTIONARY and bool(def.get("cosmetic", false)) \
				and String(def.get("category", "")) == category \
				and not options.has(String(def.get("id", ""))):
			options.append(String(def["id"]))
	return options


static func visual_name(id: String, db: Object) -> String:
	if id == "":
		return "Worn item"
	var def := visual_def(id, db)
	return String(def.get("name", id)) if not def.is_empty() else id


## A deterministic appearance for a composed NPC, seeded from a stable
## hash of its id: the same townsfolk wears the same face on every
## visit, and no save field is spent on it.
static func seeded_appearance(seed_value: int) -> Appearance:
	var a := Appearance.new()
	var h := seed_value
	if h < 0:
		h = -h
	a.body = h % 2
	a.skin_tone = (h / 4) % Appearance.SKINS.size()
	a.skin = a.skin_tone
	a.hair_color = (h / 16) % Appearance.HAIRS.size()
	a.hair = a.hair_color
	a.hair_style = String(Appearance.HAIR_STYLES[(h / 64) % Appearance.HAIR_STYLES.size()])
	a.eyes = (h / 256) % Appearance.EYES.size()
	return a

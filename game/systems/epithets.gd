class_name Epithets
extends RefCounted
## Bynames for the notable (W14).
##
## Most people are "Name - Role" and that is enough. The
## ones a region would name get an epithet, derived from
## what they are: a master from their sect, an elder from
## their country, a merchant from their town. A pure
## table — the scene composes the title.

static func for_npc(archetype_id: String, sect_name: String, terrain: String, town_name: String) -> String:
	match archetype_id:
		"sect_master":
			return "Master of %s" % sect_name if sect_name != "" else ""
		"elder":
			return "Elder of the %s" % terrain.capitalize() if terrain != "" else ""
		"innkeeper":
			return "Keeper of the Hearth"
		"merchant":
			return "Factor of %s" % town_name if town_name != "" else ""
	return ""

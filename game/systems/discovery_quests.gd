class_name DiscoveryQuests
extends RefCounted
## Finding a place is the beginning of its story (W11).
##
## When the walker's journal gains a vein, a den or a
## stronghold, the daily tick can shape the discovery into
## work: return to the vein and guard its quiet, thin the
## den's pack, break the palisade for good. The entries are
## ordinary dynamic quests — the log, the rewards and the
## save wash treat them like bounties — and each is offered
## once per site, ever.


static func quest_id_for(site_id: String) -> String:
	return "quest.discovery." + site_id


static func for_vein(site: Dictionary, day: int) -> Dictionary:
	var site_id := String(site.get("id", ""))
	return {
		"id": quest_id_for(site_id),
		"title": "Communion at the Vein",
		"summary": "A spirit vein breathes in %s. Return to it, and keep its quiet." % String(site.get("region_name", "the wilds")),
		"giver": "",
		"auto": false,
		"requires": {},
		"expires_day": day + 30,
		"completion": "The vein's qi settles around you like held breath.",
		"steps": [
			{"kind": "visit", "target": site_id, "text": "Return to the spirit vein"},
			{"kind": "kill", "target": "beast", "count": 2, "text": "Drive off 2 beasts troubling the vein"},
		],
		"reward": {"spirit_stones": 60, "contribution": 10},
	}


static func for_den(site: Dictionary, day: int) -> Dictionary:
	var site_id := String(site.get("id", ""))
	var species_name := String(site.get("species_name", "beasts"))
	return {
		"id": quest_id_for(site_id),
		"title": "The Den",
		"summary": "%s ground in %s. The pack grows bold; answer it." % [species_name, String(site.get("region_name", "the wilds"))],
		"giver": "",
		"auto": false,
		"requires": {},
		"expires_day": day + 30,
		"completion": "The den's ground is quieter for your passing.",
		"steps": [
			{"kind": "kill", "target": String(site.get("species_id", "")), "count": 3,
				"text": "Slay 3 %s of the den" % species_name},
		],
		"reward": {"spirit_stones": 70, "contribution": 10},
	}


static func for_stronghold(site: Dictionary, day: int) -> Dictionary:
	var site_id := String(site.get("id", ""))
	return {
		"id": quest_id_for(site_id),
		"title": "Break the Palisade",
		"summary": "The %s stands in %s, and its raiders tax every road. Break it." % [
			String(site.get("name", "stronghold")), String(site.get("region_name", "the wilds"))],
		"giver": "",
		"auto": false,
		"requires": {},
		"expires_day": day + 30,
		"completion": "The palisade stands broken. The roads breathe again.",
		"steps": [
			{"kind": "clear", "target": site_id, "text": "Clear the %s" % String(site.get("name", "stronghold"))},
		],
		"reward": {"spirit_stones": 120, "contribution": 15},
	}

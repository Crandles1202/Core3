-- fb_mos_espa_outfitter.lua — Final Boss: Mos Espa shops. The screenplay is screenplays/tasks/tatooine/fb_city_shops.lua.
fb_mos_espa_outfitter = Creature:new {
	customName = "Rusk Adair (Outfitter)",
	socialGroup = "townsperson",
	mobType = MOB_NPC,
	chanceHit = 0.25,
	damageMin = 1,
	damageMax = 5,
	baseXp = 0,
	baseHAM = 100,
	baseHAMmax = 100,
	armor = 0,
	faction = "",
	level = 1,
	fireBreathChance = 0,
	ferocity = 0,
	pvpBitmask = NONE,
	creatureBitmask = NONE,
	optionsBitmask = INVULNERABLE + CONVERSABLE,
	diet = HERBIVORE,
	templates = {"object/mobile/dressed_commoner_artisan_trandoshan_male_01.iff"},
	lootGroups = {},
	weapons = {},
	conversationTemplate = "fb_mos_espa_outfitterConvoTemplate",
	attacks = {}
}
CreatureTemplates:addCreatureTemplate(fb_mos_espa_outfitter, "fb_mos_espa_outfitter")

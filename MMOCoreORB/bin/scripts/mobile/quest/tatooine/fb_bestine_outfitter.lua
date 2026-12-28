-- fb_bestine_outfitter.lua — Final Boss: Bestine shops. The screenplay is screenplays/tasks/tatooine/fb_city_shops.lua.
fb_bestine_outfitter = Creature:new {
	customName = "Harl Obrin (Outfitter)",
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
	templates = {"object/mobile/dressed_businessman_human_male_01.iff"},
	lootGroups = {},
	weapons = {},
	conversationTemplate = "fb_bestine_outfitterConvoTemplate",
	attacks = {}
}
CreatureTemplates:addCreatureTemplate(fb_bestine_outfitter, "fb_bestine_outfitter")

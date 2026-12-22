-- fb_coronet_outfitter.lua — Final Boss: Coronet shops. The screenplay is screenplays/tasks/tatooine/fb_city_shops.lua.
fb_coronet_outfitter = Creature:new {
	customName = "Dace Harrol (Outfitter)",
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
	templates = {"object/mobile/dressed_mercenary_commander_hum_m.iff"},
	lootGroups = {},
	weapons = {},
	conversationTemplate = "fb_coronet_outfitterConvoTemplate",
	attacks = {}
}
CreatureTemplates:addCreatureTemplate(fb_coronet_outfitter, "fb_coronet_outfitter")

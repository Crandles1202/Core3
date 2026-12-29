-- fb_mos_espa_galley.lua — Final Boss: Mos Espa shops. The screenplay is screenplays/tasks/tatooine/fb_city_shops.lua.
fb_mos_espa_galley = Creature:new {
	customName = "Zeda Quorl (Galley)",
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
	templates = {"object/mobile/dressed_chef_trainer_human_female_01.iff"},
	lootGroups = {},
	weapons = {},
	conversationTemplate = "fb_mos_espa_galleyConvoTemplate",
	attacks = {}
}
CreatureTemplates:addCreatureTemplate(fb_mos_espa_galley, "fb_mos_espa_galley")

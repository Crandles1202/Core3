-- fb_theed_apothecary.lua — Final Boss: Theed shops. The screenplay is screenplays/tasks/tatooine/fb_city_shops.lua.
fb_theed_apothecary = Creature:new {
	customName = "Ibbi Sarn (Apothecary)",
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
	templates = {"object/mobile/dressed_doctor_trainer_moncal_female_01.iff"},
	lootGroups = {},
	weapons = {},
	conversationTemplate = "fb_theed_apothecaryConvoTemplate",
	attacks = {}
}
CreatureTemplates:addCreatureTemplate(fb_theed_apothecary, "fb_theed_apothecary")

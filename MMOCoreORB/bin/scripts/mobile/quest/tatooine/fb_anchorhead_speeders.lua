-- fb_anchorhead_speeders.lua — Final Boss: Anchorhead shops. The screenplay is screenplays/tasks/tatooine/fb_city_shops.lua.
fb_anchorhead_speeders = Creature:new {
	customName = "Tavi Vessik (Speeder Yard)",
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
	templates = {"object/mobile/dressed_brigade_technician_human_female_01.iff"},
	lootGroups = {},
	weapons = {},
	conversationTemplate = "fb_anchorhead_speedersConvoTemplate",
	attacks = {}
}
CreatureTemplates:addCreatureTemplate(fb_anchorhead_speeders, "fb_anchorhead_speeders")

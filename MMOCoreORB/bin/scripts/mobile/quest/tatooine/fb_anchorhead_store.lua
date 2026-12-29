-- fb_anchorhead_store.lua — Final Boss: Anchorhead shops. The screenplay is screenplays/tasks/tatooine/fb_city_shops.lua.
fb_anchorhead_store = Creature:new {
	customName = "Jonas Rell (General Store)",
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
	templates = {"object/mobile/dressed_commoner_fat_human_male_02.iff"},
	lootGroups = {},
	weapons = {},
	conversationTemplate = "fb_anchorhead_storeConvoTemplate",
	attacks = {}
}
CreatureTemplates:addCreatureTemplate(fb_anchorhead_store, "fb_anchorhead_store")

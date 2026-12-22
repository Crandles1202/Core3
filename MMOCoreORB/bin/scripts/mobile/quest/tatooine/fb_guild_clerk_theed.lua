-- fb_guild_clerk_theed.lua — Final Boss 2.18: Crafters' Guild clerk.
fb_guild_clerk_theed = Creature:new {
	customName = "Aldous Fenn (Crafters' Guild)",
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
	templates = {"object/mobile/dressed_commoner_naboo_human_male_01.iff"},
	lootGroups = {},
	weapons = {},
	conversationTemplate = "fbGuildConvoTemplate",
	attacks = {}
}
CreatureTemplates:addCreatureTemplate(fb_guild_clerk_theed, "fb_guild_clerk_theed")

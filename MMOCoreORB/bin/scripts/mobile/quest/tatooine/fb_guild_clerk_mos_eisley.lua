-- fb_guild_clerk_mos_eisley.lua — Final Boss 2.18: Crafters' Guild clerk.
fb_guild_clerk_mos_eisley = Creature:new {
	customName = "Bessa Korrin (Crafters' Guild)",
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
	templates = {"object/mobile/dressed_commoner_fat_human_female_01.iff"},
	lootGroups = {},
	weapons = {},
	conversationTemplate = "fbGuildConvoTemplate",
	attacks = {}
}
CreatureTemplates:addCreatureTemplate(fb_guild_clerk_mos_eisley, "fb_guild_clerk_mos_eisley")

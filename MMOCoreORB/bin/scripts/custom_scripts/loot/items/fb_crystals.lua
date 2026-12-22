-- fb_crystals.lua — one loot item per lightsaber crystal colour (Phase 4a.0). The stock force_color_crystal rolls a
-- random colour 0–11; these pin it (craftingValues color N..N) so FbCrystals can draw the colour by rarity.
-- Colour codes are the client's @jedi_spam:saber_color_N: 0 Red, 1 Dark Red, 2 Light Green, 3 Dark Green, 4 Blue,
-- 5 Dark Blue, 6 Yellow, 7 Dark Yellow, 8 Light Purple, 9 Dark Purple, 10 Orange, 11 Brown.

fb_crystal_c0 = {
	minimumLevel = 0,
	maximumLevel = -1,
	customObjectName = "",
	directObjectTemplate = "object/tangible/component/weapon/lightsaber/lightsaber_module_force_crystal.iff",
	craftingValues = {
		{"color",0,0,0},
	},
	customizationStringNames = {},
	customizationValues = {}
}
addLootItemTemplate("fb_crystal_c0", fb_crystal_c0)

fb_crystal_c1 = {
	minimumLevel = 0,
	maximumLevel = -1,
	customObjectName = "",
	directObjectTemplate = "object/tangible/component/weapon/lightsaber/lightsaber_module_force_crystal.iff",
	craftingValues = {
		{"color",1,1,0},
	},
	customizationStringNames = {},
	customizationValues = {}
}
addLootItemTemplate("fb_crystal_c1", fb_crystal_c1)

fb_crystal_c2 = {
	minimumLevel = 0,
	maximumLevel = -1,
	customObjectName = "",
	directObjectTemplate = "object/tangible/component/weapon/lightsaber/lightsaber_module_force_crystal.iff",
	craftingValues = {
		{"color",2,2,0},
	},
	customizationStringNames = {},
	customizationValues = {}
}
addLootItemTemplate("fb_crystal_c2", fb_crystal_c2)

fb_crystal_c3 = {
	minimumLevel = 0,
	maximumLevel = -1,
	customObjectName = "",
	directObjectTemplate = "object/tangible/component/weapon/lightsaber/lightsaber_module_force_crystal.iff",
	craftingValues = {
		{"color",3,3,0},
	},
	customizationStringNames = {},
	customizationValues = {}
}
addLootItemTemplate("fb_crystal_c3", fb_crystal_c3)

fb_crystal_c4 = {
	minimumLevel = 0,
	maximumLevel = -1,
	customObjectName = "",
	directObjectTemplate = "object/tangible/component/weapon/lightsaber/lightsaber_module_force_crystal.iff",
	craftingValues = {
		{"color",4,4,0},
	},
	customizationStringNames = {},
	customizationValues = {}
}
addLootItemTemplate("fb_crystal_c4", fb_crystal_c4)

fb_crystal_c5 = {
	minimumLevel = 0,
	maximumLevel = -1,
	customObjectName = "",
	directObjectTemplate = "object/tangible/component/weapon/lightsaber/lightsaber_module_force_crystal.iff",
	craftingValues = {
		{"color",5,5,0},
	},
	customizationStringNames = {},
	customizationValues = {}
}
addLootItemTemplate("fb_crystal_c5", fb_crystal_c5)

fb_crystal_c6 = {
	minimumLevel = 0,
	maximumLevel = -1,
	customObjectName = "",
	directObjectTemplate = "object/tangible/component/weapon/lightsaber/lightsaber_module_force_crystal.iff",
	craftingValues = {
		{"color",6,6,0},
	},
	customizationStringNames = {},
	customizationValues = {}
}
addLootItemTemplate("fb_crystal_c6", fb_crystal_c6)

fb_crystal_c7 = {
	minimumLevel = 0,
	maximumLevel = -1,
	customObjectName = "",
	directObjectTemplate = "object/tangible/component/weapon/lightsaber/lightsaber_module_force_crystal.iff",
	craftingValues = {
		{"color",7,7,0},
	},
	customizationStringNames = {},
	customizationValues = {}
}
addLootItemTemplate("fb_crystal_c7", fb_crystal_c7)

fb_crystal_c8 = {
	minimumLevel = 0,
	maximumLevel = -1,
	customObjectName = "",
	directObjectTemplate = "object/tangible/component/weapon/lightsaber/lightsaber_module_force_crystal.iff",
	craftingValues = {
		{"color",8,8,0},
	},
	customizationStringNames = {},
	customizationValues = {}
}
addLootItemTemplate("fb_crystal_c8", fb_crystal_c8)

fb_crystal_c9 = {
	minimumLevel = 0,
	maximumLevel = -1,
	customObjectName = "",
	directObjectTemplate = "object/tangible/component/weapon/lightsaber/lightsaber_module_force_crystal.iff",
	craftingValues = {
		{"color",9,9,0},
	},
	customizationStringNames = {},
	customizationValues = {}
}
addLootItemTemplate("fb_crystal_c9", fb_crystal_c9)

fb_crystal_c10 = {
	minimumLevel = 0,
	maximumLevel = -1,
	customObjectName = "",
	directObjectTemplate = "object/tangible/component/weapon/lightsaber/lightsaber_module_force_crystal.iff",
	craftingValues = {
		{"color",10,10,0},
	},
	customizationStringNames = {},
	customizationValues = {}
}
addLootItemTemplate("fb_crystal_c10", fb_crystal_c10)

fb_crystal_c11 = {
	minimumLevel = 0,
	maximumLevel = -1,
	customObjectName = "",
	directObjectTemplate = "object/tangible/component/weapon/lightsaber/lightsaber_module_force_crystal.iff",
	craftingValues = {
		{"color",11,11,0},
	},
	customizationStringNames = {},
	customizationValues = {}
}
addLootItemTemplate("fb_crystal_c11", fb_crystal_c11)

-- the component depot's colour crystal (tools/components_gen.py): any colour but the two reds, which grow only on Dathomir
fb_depot_color_crystal = {
	minimumLevel = 0,
	maximumLevel = -1,
	customObjectName = "",
	directObjectTemplate = "object/tangible/component/weapon/lightsaber/lightsaber_module_force_crystal.iff",
	craftingValues = {
		{"color",2,11,0},
	},
	customizationStringNames = {},
	customizationValues = {}
}
addLootItemTemplate("fb_depot_color_crystal", fb_depot_color_crystal)

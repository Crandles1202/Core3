-- fb_city_shops.lua — Final Boss: small shops near arrival in Theed, Coronet, Bestine, Mos Espa and Anchorhead.
--
-- One table per shop: where the keeper stands and what is on the shelf. Starter goods at the Mos Eisley prices.
-- `kind` (outfitter, apothecary, gallery, speeders, galley) says which rules checkCityShops holds the shelf to.
-- Two kinds have no list of their own on purpose: a speeder yard sells FbVehicleDealer.items (Rook Valdane's deeds),
-- a galley sells named rows of the chef's catalogue (same numbers and price, so never better than Oola's).
-- Both files must be included before this one is used.
-- purchase(pPlayer, shop, idx | name) is public for the lab; `shop` is the key below (the keeper is fb_<key>).
FbCityShops = ScreenPlay:new {
	screenplayName = "FbCityShops",
	order = { "theed_outfitter", "theed_apothecary", "theed_gallery", "coronet_outfitter", "coronet_speeders", "coronet_galley",
		"bestine_outfitter", "bestine_apothecary", "bestine_galley", "mos_espa_outfitter", "mos_espa_speeders", "mos_espa_galley",
		"anchorhead_store", "anchorhead_speeders" },
}

local P = "object/tangible/painting/painting_"
local W = "object/tangible/wearables/"
local PADDED = W .. "armor/padded/armor_padded_s01_"
local BONE = W .. "armor/bone/armor_bone_s01_"
-- the only stimpack sold: usable with no medical training (custom_scripts/.../fb_stimpack_field.lua)
local FIELD_STIMPACK = { name = "Field Stimpack", template = "object/tangible/medicine/fb_stimpack_field.iff", price = 50, customName = "Field Stimpack" }
local CDEF_PISTOL = { name = "CDEF Pistol", template = "object/weapon/ranged/pistol/pistol_cdef.iff", price = 600 }
local CDEF_CARBINE = { name = "CDEF Carbine", template = "object/weapon/ranged/carbine/carbine_cdef.iff", price = 1200 }
local CDEF_RIFLE = { name = "CDEF Rifle", template = "object/weapon/ranged/rifle/rifle_cdef.iff", price = 1500 }
local WOUND_HEALTH = { name = "Wound Pack: Health A (trained medics)", template = "object/tangible/medicine/crafted/medpack_wound_health_a.iff", price = 150 }
local WOUND_ACTION = { name = "Wound Pack: Action A (trained medics)", template = "object/tangible/medicine/crafted/medpack_wound_action_a.iff", price = 150 }

-- one armour set's pieces at the shop prices; `small` leaves out the four arm pieces
local function armorSet(label, path, small)
	local rows = {}
	local pieces = { { "Chest Plate", "chest_plate", 750 }, { "Leggings", "leggings", 600 }, { "Helmet", "helmet", 500 },
		{ "Boots", "boots", 400 }, { "Gloves", "gloves", 300 } }
	if not small then
		for _, p in ipairs({ { "Bicep, left", "bicep_l", 350 }, { "Bicep, right", "bicep_r", 350 },
			{ "Bracer, left", "bracer_l", 350 }, { "Bracer, right", "bracer_r", 350 } }) do pieces[#pieces + 1] = p end
	end
	for _, p in ipairs(pieces) do rows[#rows + 1] = { name = label .. " " .. p[1], template = path .. p[2] .. ".iff", price = p[3] } end
	return rows
end
local function with(rows, ...)
	for _, it in ipairs({ ... }) do rows[#rows + 1] = it end
	return rows
end
local function deeds() return FbVehicleDealer ~= nil and FbVehicleDealer.items or {} end

-- { name, template, price } rows; cell 0 = outdoors (height from the terrain)
FbCityShops.shops = {
	-- Theed Hotel, the lobby (building 1697373, room r4)
	theed_outfitter = {
		kind = "outfitter", planet = "naboo", x = 0.0, z = 1.0, y = 8.0, dir = 0, cell = 1697377,
		title = "Tovan Merrik, Outfitter", prompt = "Padding, pistols and rifles. Cash only.",
		items = {
			{ name = "Padded Chest Plate", template = PADDED .. "chest_plate.iff", price = 750 },
			{ name = "Padded Leggings", template = PADDED .. "leggings.iff", price = 600 },
			{ name = "Padded Helmet", template = PADDED .. "helmet.iff", price = 500 },
			{ name = "Padded Boots", template = PADDED .. "boots.iff", price = 400 },
			{ name = "Padded Gloves", template = PADDED .. "gloves.iff", price = 300 },
			{ name = "Padded Bicep, left", template = PADDED .. "bicep_l.iff", price = 350 },
			{ name = "Padded Bicep, right", template = PADDED .. "bicep_r.iff", price = 350 },
			{ name = "Padded Bracer, left", template = PADDED .. "bracer_l.iff", price = 350 },
			{ name = "Padded Bracer, right", template = PADDED .. "bracer_r.iff", price = 350 },
			CDEF_PISTOL,
			CDEF_RIFLE,
		},
	},
	-- Theed medcenter (building 1697358, the west ward)
	theed_apothecary = {
		kind = "apothecary", planet = "naboo", x = -4.0, z = 0.25, y = -4.0, dir = 90, cell = 1697364,
		title = "Ibbi Sarn, Apothecary", prompt = "Cash only.",
		items = {
			FIELD_STIMPACK,
			WOUND_HEALTH,
			WOUND_ACTION,
		},
	},
	-- the tent beside the image designer's salon
	theed_gallery = {
		kind = "gallery", planet = "naboo", x = -5124.5, y = 4237.0, dir = 90, cell = 0,
		title = "Corinne Vahl, Gallery", prompt = "Theed pieces. Cash only.",
		items = {
			{ name = "Painting: Waterfall", template = P .. "waterfall.iff", price = 2300 },
			{ name = "Painting: Valley View", template = P .. "valley_view.iff", price = 2300 },
			{ name = "Painting: Nebula Flower", template = P .. "nebula_flower.iff", price = 2200 },
			{ name = "Painting: Trees", template = P .. "trees_s01.iff", price = 2000 },
			{ name = "Painting: Kite Plant", template = P .. "kite_plant.iff", price = 2000 },
			{ name = "Painting: Skyscraper", template = P .. "skyscraper.iff", price = 2400 },
			{ name = "Necklace: Opulent Cameo", template = W .. "necklace/necklace_opulent_cameo.iff", price = 3500 },
			{ name = "Necklace: Rosy Pearl", template = W .. "necklace/necklace_rosy_pearl.iff", price = 3200 },
			{ name = "Necklace: Sparkling Bijou", template = W .. "necklace/necklace_sparkling_bijou.iff", price = 2600 },
			{ name = "Earrings II", template = W .. "earring/earring_s02.iff", price = 1500 },
			{ name = "Ring III", template = W .. "ring/ring_s03.iff", price = 1800 },
			{ name = "Hat IV", template = W .. "hat/hat_s04.iff", price = 1400 },
			{ name = "Hat XII", template = W .. "hat/hat_s12.iff", price = 1400 },
			{ name = "Hat XIV", template = W .. "hat/hat_s14.iff", price = 1400 },
			{ name = "Twi'lek Wrap", template = W .. "hat/hat_twilek_s02.iff", price = 1600 },
		},
	},
	-- Coronet Starport foyer (building 1855671, room foyer4)
	coronet_outfitter = {
		kind = "outfitter", stim = true, planet = "corellia", x = 12.0, z = 0.64, y = 66.0, dir = 270, cell = 1855675,
		title = "Dace Harrol, Outfitter", prompt = "Cash only. No, I don't need to see your papers.",
		items = {
			{ name = "Bone Chest Plate", template = BONE .. "chest_plate.iff", price = 750 },
			{ name = "Bone Leggings", template = BONE .. "leggings.iff", price = 600 },
			{ name = "Bone Helmet", template = BONE .. "helmet.iff", price = 500 },
			{ name = "Bone Boots", template = BONE .. "boots.iff", price = 400 },
			{ name = "Bone Gloves", template = BONE .. "gloves.iff", price = 300 },
			{ name = "Bone Bicep, left", template = BONE .. "bicep_l.iff", price = 350 },
			{ name = "Bone Bicep, right", template = BONE .. "bicep_r.iff", price = 350 },
			{ name = "Bone Bracer, left", template = BONE .. "bracer_l.iff", price = 350 },
			{ name = "Bone Bracer, right", template = BONE .. "bracer_r.iff", price = 350 },
			{ name = "Padded Chest Plate", template = PADDED .. "chest_plate.iff", price = 750 },
			CDEF_PISTOL,
			CDEF_CARBINE,
			FIELD_STIMPACK,
		},
	},
	-- outside the Coronet garage (building 1855498)
	coronet_speeders = {
		kind = "speeders", planet = "corellia", x = -263.0, y = -4771.0, dir = 0, cell = 0,
		title = "Milo Tannick, Speeder Yard", prompt = "A deed and it's yours. Cash only.",
		items = deeds,
	},
	-- Coronet cantina, main room by the entrance (cell 8105496)
	coronet_galley = {
		kind = "galley", planet = "corellia", x = 21.0, z = -0.9, y = 0.0, dir = 90, cell = 8105496,
		title = "Bram Oste, Galley", prompt = "What's hot and what's cold. Cash only.",
		chefRows = { "Travel Biscuits", "Synthsteak", "Teltier Noodles", "Caf", "Spiced Tea", "Corellian Ale", "Corellian Brandy" },
	},
	-- Bestine Starport foyer (building 1026824, room foyer4)
	bestine_outfitter = {
		kind = "outfitter", planet = "tatooine", x = 12.0, z = 0.64, y = 66.0, dir = 270, cell = 1026828,
		title = "Harl Obrin, Outfitter", prompt = "Licensed stock. Cash only, and no loitering.",
		items = with(armorSet("Padded", PADDED), CDEF_PISTOL, CDEF_RIFLE),
	},
	-- Bestine medcenter (building 4005381, the main room, across from the medic trainer)
	bestine_apothecary = {
		kind = "apothecary", planet = "tatooine", x = 8.0, z = 0.18, y = 0.0, dir = 270, cell = 4005383,
		title = "Sefa Lorn, Apothecary", prompt = "Cash only. Put it away before you turn round.",
		items = { FIELD_STIMPACK, WOUND_HEALTH, WOUND_ACTION },
	},
	-- the large cantina west of the Bestine starport (building 1028644), main room by the entrance
	bestine_galley = {
		kind = "galley", planet = "tatooine", x = 21.0, z = -0.9, y = 0.0, dir = 90, cell = 1028647,
		title = "Garvin Teel, Galley", prompt = "Mess portions. Cash only, and eat quietly.",
		chefRows = { "K-18 Rations", "Exo-Protein Wafers", "Veghash", "Bivoli Tempari", "Gralinyn Juice", "Bespin Port", "Vasarian Brandy" },
	},
	-- Mos Espa Starport foyer (building 1261651, room foyer4)
	mos_espa_outfitter = {
		kind = "outfitter", stim = true, planet = "tatooine", x = 12.0, z = 0.64, y = 66.0, dir = 270, cell = 1261655,
		title = "Rusk Adair, Outfitter", prompt = "Fresh off the shuttle? Cash talks, the Hutts listen.",
		items = with(armorSet("Bone", BONE), CDEF_PISTOL, CDEF_CARBINE, FIELD_STIMPACK),
	},
	-- outdoors by the Mos Espa arrival plaza
	mos_espa_speeders = {
		kind = "speeders", planet = "tatooine", x = -2846.0, y = 2110.0, dir = 90, cell = 0,
		title = "Pell Ondry, Speeder Yard", prompt = "Fast deeds, no questions, cash before the engine.",
		items = deeds,
	},
	-- Mos Espa cantina (building 1256055), main room by the entrance
	mos_espa_galley = {
		kind = "galley", planet = "tatooine", x = 21.0, z = -0.9, y = 0.0, dir = 90, cell = 1256058,
		title = "Zeda Quorl, Galley", prompt = "Hot, spiced and paid for up front.",
		chefRows = { "Gruuvan Shaal", "Karkan Ribenes", "Scrimpi", "Dustcrepe", "Jawa Beer", "Durindfire", "Mandalorian Wine" },
	},
	-- Anchorhead: the living room of the house east of the shuttle (building 1213343)
	anchorhead_store = {
		kind = "outfitter", stim = true, planet = "tatooine", x = 2.0, z = 0.41, y = -6.0, dir = 0, cell = 1213345,
		title = "Jonas Rell, General Store", prompt = "Cash. Mind the rug, the wife's watching.",
		items = with(armorSet("Padded", PADDED, true), CDEF_PISTOL, CDEF_CARBINE, FIELD_STIMPACK),
	},
	-- outdoors by the Anchorhead shuttleport
	anchorhead_speeders = {
		kind = "speeders", planet = "tatooine", x = 57.0, y = -5338.0, dir = 270, cell = 0,
		title = "Tavi Vessik, Speeder Yard", prompt = "They start. Cash only.",
		items = deeds,
	},
}

registerScreenPlay("FbCityShops", true)

function FbCityShops:start()
	for _, key in ipairs(self.order) do
		local shop = self.shops[key]
		if isZoneEnabled(shop.planet) then
			local z = shop.z or getTerrainHeightAt(shop.planet, shop.x, shop.y)
			local pNpc = spawnMobile(shop.planet, "fb_" .. key, 0, shop.x, z, shop.y, shop.dir, shop.cell)
			if pNpc == nil then
				printf("FbCityShops: could not spawn the %s keeper\n", key)
			else
				AiAgent(pNpc):addObjectFlag(AI_STATIC)
				CreatureObject(pNpc):clearOptionBit(AIENABLED)
			end
		end
	end
end

-- the shelf of a shop, as { name, template, price, … } rows
function FbCityShops:items(key)
	local shop = self.shops[key]
	if shop == nil then return {} end
	if shop.chefRows ~= nil then
		local rows = {}
		for _, name in ipairs(shop.chefRows) do
			for _, shelf in ipairs(FbFoodVendor ~= nil and FbFoodVendor:shelves() or {}) do
				for _, it in ipairs(shelf.items) do
					if it.name == name and it.nutrition ~= nil then rows[#rows + 1] = it end
				end
			end
		end
		return rows
	end
	if type(shop.items) == "function" then return shop.items() end
	return shop.items
end

function FbCityShops:shopOf(pNpc)
	if pNpc == nil then return nil end
	return (tostring(AiAgent(pNpc):getCreatureTemplateName()):gsub("^fb_", ""))
end

-- row number, exact name, or part of a name
function FbCityShops:find(key, what)
	local items = self:items(key)
	local idx = tonumber(what)
	if idx ~= nil then return items[idx] end
	what = string.lower(tostring(what or ""))
	if what == "" then return nil end
	for _, it in ipairs(items) do if string.lower(it.name) == what then return it end end
	for _, it in ipairs(items) do if string.find(string.lower(it.name), what, 1, true) then return it end end
	return nil
end

-- purchase(pPlayer, shop, what) -> "ok" | "no_credits" | "inventory_full" | "bad_item" | "failed"
function FbCityShops:purchase(pPlayer, key, what)
	if pPlayer == nil then return "failed" end
	local item = self:find(key, what)
	if item == nil then return "bad_item" end
	local creature = CreatureObject(pPlayer)
	if creature:getCashCredits() < item.price then
		creature:sendSystemMessage("Not enough cash for " .. item.name .. ". Need " .. item.price .. " cr.")
		return "no_credits"
	end
	local pInventory = creature:getSlottedObject("inventory")
	if pInventory == nil or SceneObject(pInventory):isContainerFullRecursive() then
		creature:sendSystemMessage("Your inventory is full.")
		return "inventory_full"
	end
	local pItem = giveItem(pInventory, item.template, -1)
	if pItem == nil then
		creature:sendSystemMessage("Sorry, " .. item.name .. " is out.")
		return "failed"
	end
	self._lastUses = -1
	if item.nutrition ~= nil then
		self._lastUses = setConsumableValues(pItem, item.nutrition, item.duration, item.quantity, item.filling) or -1
	end
	if item.customName ~= nil then SceneObject(pItem):setCustomObjectName(item.customName) end
	creature:subtractCashCredits(item.price)
	creature:sendSystemMessage("Purchased " .. item.name .. " for " .. item.price .. " credits.")
	self._last = pItem
	return "ok"
end

function FbCityShops:rowText(it)
	if it.nutrition ~= nil and FbFoodVendor ~= nil then return FbFoodVendor:rowText(it) end
	return "[" .. it.price .. " cr] " .. it.name
end

function FbCityShops:showList(pPlayer, key)
	local shop = self.shops[key]
	if pPlayer == nil or shop == nil then return end
	local pSui = SuiListBox.new("FbCityShops", "onPicked_" .. key)   -- the shop rides in the callback name: no state
	pSui.setTitle(shop.title)
	pSui.setPrompt(shop.prompt)
	for _, it in ipairs(self:items(key)) do
		pSui.add(self:rowText(it), "")
	end
	pSui.sendTo(pPlayer)
end

for _, shopKey in ipairs(FbCityShops.order) do
	local key = shopKey
	FbCityShops["onPicked_" .. key] = function(self, pPlayer, pSui, eventIndex, args)
		if pPlayer == nil or eventIndex == 1 then return end
		local idx = tonumber(args)
		if idx == nil then return end
		self:purchase(pPlayer, key, idx + 1)
	end
end

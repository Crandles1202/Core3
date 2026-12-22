-- fb_guild.lua — Final Boss 2.18: the Crafters' Guild (Chuck, 2026-12-21). Work orders, standing, a members' shelf.
--
-- Three desks, each with a named clerk: the Mos Eisley Trade Hall (a tenant of the site file) and the commerce
-- guild halls of Theed and Coronet (spawned here). A member picks a line, gets one order, and hands the goods to
-- the clerk of *another* city, who has the next one. No timers.
--   * Only items the player crafted by hand, one at a time, count: the crafting session stamps them
--     ("fbHandMade" = the crafter's oid, CraftingSessionImplementation::createPrototype). Factory copies and shop
--     goods carry no stamp.
--   * Orders only name items whose skill box the player holds (tools/guild_gen.py writes the list and checks that
--     every component is on a shelf somewhere).
--   * XP is a final amount (no multipliers). What would not fit under the XP cap is held and paid at a later visit;
--     while the guild owes XP of a type it gives no new order of that type.
-- State on the character (screenplay data "FbGuild"): member, standing, order ("id|desk"), last, held_<xpType>.
-- Public for the lab: join, offer, deliver, abandon, settle, buy, status.
FbGuild = ScreenPlay:new {
	screenplayName = "FbGuild",
	structureRate = 1.6,   -- structure orders pay more: an Architect's boxes cost about that much more
}

FbGuild.deskOrder = { "mos_eisley", "theed", "coronet" }
FbGuild.desks = {
	mos_eisley = { planet = "tatooine", clerk = "Bessa Korrin", place = "the Mos Eisley Trade Hall", mx = 3580.6, my = -4645.0,
		customers = { "a moisture farmer out past Anchorhead", "the port master", "a caravan boss" } },   -- clerk placed by sites/mos_eisley_trade_hall.lua
	theed = { planet = "naboo", clerk = "Aldous Fenn", place = "the Theed commerce guild", mx = -5369.5, my = 4122.2,
		x = 0.0, z = 1.13, y = -3.0, dir = 0, cell = 1692080,
		customers = { "a household near the palace", "the hotel steward", "a lake country outfitter" } },
	coronet = { planet = "corellia", clerk = "Sela Vantor", place = "the Coronet commerce guild", mx = -160.0, my = -4390.0,
		x = 0.0, z = 1.13, y = -3.0, dir = 0, cell = 1855513,
		customers = { "a freighter captain", "the dockworkers' canteen", "a CorSec quartermaster" } },
}

FbGuild.ranks = { { at = 0, name = "Member" }, { at = 50, name = "Journeyman" }, { at = 200, name = "Artisan" }, { at = 500, name = "Master" } }

FbGuild.tiers = {
	{ items = 2, xp = 2000,  credits = 300,  standing = 10, at = 0 },
	{ items = 4, xp = 15000, credits = 1000, standing = 20, at = 50 },
	{ items = 6, xp = 30000, credits = 2000, standing = 35, at = 200 },
}

FbGuild.lines = {
	{ key = "general", name = "General goods" }, { key = "weapons", name = "Weapons" }, { key = "armor", name = "Armour" },
	{ key = "clothing", name = "Clothing" }, { key = "food", name = "Food" }, { key = "medicine", name = "Medicine" },
	{ key = "droids", name = "Droids" }, { key = "structures", name = "Furnishings" },
}

-- the members' shelf: shop quality, never what a crafter's best is. `rank` is the row of FbGuild.ranks that opens it.
FbGuild.shelf = {
	{ name = "Generic Crafting Tool",              price = 800,   rank = 1, template = "object/tangible/crafting/station/generic_tool.iff" },
	{ name = "Weapon and Droid Crafting Tool",     price = 1500,  rank = 1, template = "object/tangible/crafting/station/weapon_tool.iff" },
	{ name = "Clothing and Armor Crafting Tool",   price = 1500,  rank = 1, template = "object/tangible/crafting/station/clothing_tool.iff" },
	{ name = "Food and Chemical Crafting Tool",    price = 1500,  rank = 1, template = "object/tangible/crafting/station/food_tool.iff" },
	{ name = "Poster of Turret Schematic",         price = 2500,  rank = 2, template = "object/tangible/painting/painting_schematic_weapon.iff" },
	{ name = "Poster of Mouse Droid Schematic",    price = 4000,  rank = 3, template = "object/tangible/painting/painting_schematic_droid.iff" },
	{ name = "Starmap Painting",                   price = 4000,  rank = 3, template = "object/tangible/painting/painting_starmap.iff" },
	-- the one rare piece: a decor schematic nobody else sells (Dannik Vosa does not), taught rather than handed over
	{ name = "Schematic: Krayt Skeleton Painting", price = 25000, rank = 4, schematic = "object/draft_schematic/furniture/bestine/painting_bestine_krayt_skeleton.iff" },
}

registerScreenPlay("FbGuild", true)

function FbGuild:start()
	for _, key in ipairs(self.deskOrder) do
		local d = self.desks[key]
		if d.cell ~= nil and isZoneEnabled(d.planet) then
			local pNpc = spawnMobile(d.planet, "fb_guild_clerk_" .. key, 0, d.x, d.z, d.y, d.dir, d.cell)
			if pNpc == nil then
				printf("FbGuild: could not spawn the %s clerk\n", key)
			else
				AiAgent(pNpc):addObjectFlag(AI_STATIC)
				CreatureObject(pNpc):clearOptionBit(AIENABLED)
			end
		end
	end
end

-- ---- state ------------------------------------------------------------------------------------

function FbGuild:get(pPlayer, key) return readScreenPlayData(pPlayer, "FbGuild", key) or "" end
function FbGuild:set(pPlayer, key, value) writeScreenPlayData(pPlayer, "FbGuild", key, tostring(value)) end

function FbGuild:isMember(pPlayer) return self:get(pPlayer, "member") == "1" end
function FbGuild:standing(pPlayer) return tonumber(self:get(pPlayer, "standing")) or 0 end

function FbGuild:rankOf(standing)
	local n = 1
	for i, r in ipairs(self.ranks) do if standing >= r.at then n = i end end
	return n
end
function FbGuild:rank(pPlayer) return self:rankOf(self:standing(pPlayer)) end

function FbGuild:entry(id)
	for _, e in ipairs(FbGuildCatalogue or {}) do if e.id == id then return e end end
	return nil
end

-- the open order: entry, the desk key it is owed to
function FbGuild:order(pPlayer)
	local id, desk = self:get(pPlayer, "order"):match("^([^|]+)|(.+)$")
	if id == nil then return nil end
	local e = self:entry(id)
	if e == nil or self.desks[desk] == nil then return nil end
	return e, desk
end

function FbGuild:say(pPlayer, desk, text)
	CreatureObject(pPlayer):sendSystemMessage((desk and (self.desks[desk].clerk .. ": ") or "") .. text)
end

-- join(pPlayer) -> "ok" | "already" | "no_skill"
function FbGuild:join(pPlayer)
	if pPlayer == nil then return "failed" end
	if self:isMember(pPlayer) then return "already" end
	if not CreatureObject(pPlayer):hasSkill("crafting_artisan_novice") then return "no_skill" end
	self:set(pPlayer, "member", 1)
	self:set(pPlayer, "standing", 0)
	return "ok"
end

-- ---- experience ---------------------------------------------------------------------------------

function FbGuild:held(pPlayer, xpType) return tonumber(self:get(pPlayer, "held_" .. xpType)) or 0 end

-- pay what fits under the cap, keep the rest; returns what was paid. awardExperience with three arguments pays the
-- bare amount: no crafting rate on top.
function FbGuild:pay(pPlayer, xpType, amount)
	local pGhost = CreatureObject(pPlayer):getPlayerObject()
	if pGhost == nil or amount <= 0 then return 0 end
	local cap = PlayerObject(pGhost):getExperienceCap(xpType)
	if cap == nil or cap <= 0 then cap = 2000 end   -- PlayerObject::addExperience's own fallback
	local room = math.max(0, cap - PlayerObject(pGhost):getExperience(xpType))
	local paid = math.min(room, amount)
	self:set(pPlayer, "held_" .. xpType, amount - paid)
	if paid > 0 then CreatureObject(pPlayer):awardExperience(xpType, paid, true) end
	return paid
end

-- hand over whatever the guild still owes and now fits; returns the total paid
function FbGuild:settle(pPlayer)
	local total, seen = 0, {}
	for _, e in ipairs(FbGuildCatalogue or {}) do
		if not seen[e.xpType] then
			seen[e.xpType] = true
			local owed = self:held(pPlayer, e.xpType)
			if owed > 0 then total = total + self:pay(pPlayer, e.xpType, owed) end
		end
	end
	return total
end

-- ---- orders -------------------------------------------------------------------------------------

-- the highest tier of a line this character can be asked for, and its entries
function FbGuild:choices(pPlayer, line)
	local standing, best, list = self:standing(pPlayer), 0, {}
	for _, e in ipairs(FbGuildCatalogue or {}) do
		if e.line == line and standing >= self.tiers[e.tier].at and CreatureObject(pPlayer):hasSkill(e.box) then
			if e.tier > best then best, list = e.tier, {} end
			if e.tier == best then list[#list + 1] = e end
		end
	end
	return list, best
end

function FbGuild:reward(e)
	local t = self.tiers[e.tier]
	local xp = t.xp
	if e.line == "structures" then xp = math.floor(xp * self.structureRate + 0.5) end
	return t.items, xp, t.credits, t.standing
end

-- offer(pPlayer, desk, line [, id]) -> "ok" | "not_member" | "busy" | "nothing" | "owed"
-- `id` picks the item (lab); a player gets one at random, never the same twice running.
function FbGuild:offer(pPlayer, desk, line, id)
	if pPlayer == nil or self.desks[desk] == nil then return "failed" end
	if not self:isMember(pPlayer) then return "not_member" end
	if self:order(pPlayer) ~= nil then return "busy" end
	self:settle(pPlayer)
	local list = self:choices(pPlayer, line)
	if id ~= nil then
		local only = {}
		for _, e in ipairs(list) do if e.id == id then only[1] = e end end
		list = only
	end
	if #list == 0 then
		self:say(pPlayer, desk, "Nothing on the books for you there yet.")
		return "nothing"
	end
	local last, pool = self:get(pPlayer, "last"), {}
	for _, e in ipairs(list) do if e.id ~= last then pool[#pool + 1] = e end end
	if #pool == 0 then pool = list end
	local e = pool[getRandomNumber(1, #pool)]
	if self:held(pPlayer, e.xpType) > 0 then
		self:say(pPlayer, desk, "We still owe you for the last job of that kind. Learn what you're ready to learn, then come and see me.")
		return "owed"
	end
	local others = {}
	for _, k in ipairs(self.deskOrder) do if k ~= desk then others[#others + 1] = k end end
	local dest = others[getRandomNumber(1, #others)]
	self:set(pPlayer, "order", e.id .. "|" .. dest)
	self:set(pPlayer, "last", e.id)
	local customers = self.desks[dest].customers
	self:say(pPlayer, desk, string.format("%d of these: %s. Make them yourself. They're for %s; give them to %s at %s.",
		self.tiers[e.tier].items, e.name, customers[getRandomNumber(1, #customers)], self.desks[dest].clerk, self.desks[dest].place))
	self:waypoint(pPlayer)
	return "ok"
end

function FbGuild:waypoint(pPlayer)
	local e, desk = self:order(pPlayer)
	local pGhost = CreatureObject(pPlayer):getPlayerObject()
	if e == nil or pGhost == nil then return end
	local d = self.desks[desk]
	PlayerObject(pGhost):addWaypoint(d.planet, "Guild order: " .. self.tiers[e.tier].items .. " x " .. e.name, "", d.mx, 0, d.my, 1, true, true, 0)
	CreatureObject(pPlayer):sendSystemMessage(string.format("Order: %d x %s, to %s at %s.", self.tiers[e.tier].items, e.name, d.clerk, d.place))
end

-- the hand-made pieces of a template in the top level of the inventory
function FbGuild:matches(pPlayer, template)
	local out = {}
	local pInventory = CreatureObject(pPlayer):getSlottedObject("inventory")
	if pInventory == nil then return out end
	local me = tostring(SceneObject(pPlayer):getObjectID())
	for i = 0, SceneObject(pInventory):getContainerObjectsSize() - 1 do
		local pItem = SceneObject(pInventory):getContainerObject(i)
		-- an item that still holds something stays with its owner (a travel pack with things in it)
		if pItem ~= nil and SceneObject(pItem):getTemplateObjectPath() == template and SceneObject(pItem):getContainerObjectsSize() == 0
			and TangibleObject(pItem):getLuaStringData("fbHandMade") == me then
			out[#out + 1] = pItem
		end
	end
	return out
end

-- deliver(pPlayer, desk) -> "ok" | "no_order" | "wrong_desk" | "short"
function FbGuild:deliver(pPlayer, desk)
	if pPlayer == nil then return "failed" end
	local e, dest = self:order(pPlayer)
	if e == nil then return "no_order" end
	if desk ~= dest then
		self:waypoint(pPlayer)
		return "wrong_desk"
	end
	local count, xp, credits, standing = self:reward(e)
	local have = self:matches(pPlayer, e.template)
	if #have < count then
		CreatureObject(pPlayer):sendSystemMessage(string.format("You have %d of %d x %s that you made by hand, loose in your inventory.", #have, count, e.name))
		return "short"
	end
	self:set(pPlayer, "order", "")   -- first: the goods can only be paid for once
	for i = 1, count do
		SceneObject(have[i]):destroyObjectFromWorld()
		SceneObject(have[i]):destroyObjectFromDatabase()
	end
	local before = self:rank(pPlayer)
	self:set(pPlayer, "standing", self:standing(pPlayer) + standing)
	CreatureObject(pPlayer):addCashCredits(credits, true)
	self:pay(pPlayer, e.xpType, self:held(pPlayer, e.xpType) + xp)
	CreatureObject(pPlayer):sendSystemMessage("The guild pays " .. credits .. " credits.")
	if self:held(pPlayer, e.xpType) > 0 then
		CreatureObject(pPlayer):sendSystemMessage(self:held(pPlayer, e.xpType) .. " experience does not fit yet; the guild holds it until you train.")
	end
	if self:rank(pPlayer) > before then
		CreatureObject(pPlayer):sendSystemMessage("The guild now counts you as " .. self.ranks[self:rank(pPlayer)].name .. ".")
	end
	return "ok"
end

-- abandon(pPlayer) -> "ok" | "no_order"
function FbGuild:abandon(pPlayer)
	if self:order(pPlayer) == nil then return "no_order" end
	self:set(pPlayer, "order", "")
	return "ok"
end

-- ---- the members' shelf -------------------------------------------------------------------------

function FbGuild:shelfFind(key)
	local idx = tonumber(key)
	if idx ~= nil then return self.shelf[idx] end
	for _, it in ipairs(self.shelf) do
		if string.find(string.lower(it.name), string.lower(tostring(key)), 1, true) then return it end
	end
	return nil
end

-- buy(pPlayer, idx | name) -> "ok" | "not_member" | "rank" | "no_credits" | "inventory_full" | "known" | "bad_item" | "failed"
function FbGuild:buy(pPlayer, key)
	if pPlayer == nil then return "failed" end
	local it = self:shelfFind(key)
	if it == nil then return "bad_item" end
	if not self:isMember(pPlayer) then return "not_member" end
	if self:rank(pPlayer) < it.rank then return "rank" end
	local creature = CreatureObject(pPlayer)
	if creature:getCashCredits() < it.price then
		creature:sendSystemMessage("Not enough cash. Need " .. it.price .. " cr.")
		return "no_credits"
	end
	if it.schematic ~= nil then
		local pGhost = creature:getPlayerObject()
		if pGhost == nil then return "failed" end
		if PlayerObject(pGhost):hasSchematic(it.schematic) then return "known" end
		if not PlayerObject(pGhost):addRewardedSchematic(it.schematic, 2, -1, true) then return "failed" end
	else
		local pInventory = creature:getSlottedObject("inventory")
		if pInventory == nil or SceneObject(pInventory):isContainerFullRecursive() then
			creature:sendSystemMessage("Your inventory is full.")
			return "inventory_full"
		end
		if giveItem(pInventory, it.template, -1) == nil then return "failed" end
	end
	creature:subtractCashCredits(it.price)
	creature:sendSystemMessage("Purchased " .. it.name .. " for " .. it.price .. " credits.")
	return "ok"
end

-- ---- windows ------------------------------------------------------------------------------------

function FbGuild:showLines(pPlayer, desk)
	local pSui = SuiListBox.new("FbGuild", "onLine_" .. desk)
	pSui.setTitle("Crafters' Guild: the order book")
	pSui.setPrompt("Which kind of work?")
	for _, l in ipairs(self.lines) do
		if #self:choices(pPlayer, l.key) > 0 then pSui.add(l.name, l.key) end
	end
	pSui.sendTo(pPlayer)
end

function FbGuild:openLines(pPlayer)
	local out = {}
	for _, l in ipairs(self.lines) do if #self:choices(pPlayer, l.key) > 0 then out[#out + 1] = l end end
	return out
end

function FbGuild:showShelf(pPlayer)
	local pSui = SuiListBox.new("FbGuild", "onShelf")
	pSui.setTitle("Members' shelf")
	pSui.setPrompt("Cash only.")
	local rank = self:rank(pPlayer)
	for _, it in ipairs(self.shelf) do
		if rank >= it.rank then pSui.add("[" .. it.price .. " cr] " .. it.name, "") end   -- shelf is sorted by rank: row = index
	end
	pSui.sendTo(pPlayer)
end

function FbGuild:onShelf(pPlayer, pSui, eventIndex, args)
	if pPlayer == nil or eventIndex == 1 then return end
	local idx = tonumber(args)
	if idx == nil or idx < 0 then return end
	if self:buy(pPlayer, idx + 1) == "known" then CreatureObject(pPlayer):sendSystemMessage("You already know that one.") end
end

for _, deskKey in ipairs(FbGuild.deskOrder) do
	local desk = deskKey
	FbGuild["onLine_" .. desk] = function(self, pPlayer, pSui, eventIndex, args)
		if pPlayer == nil or eventIndex == 1 then return end
		local idx = tonumber(args)
		if idx == nil then return end
		local l = self:openLines(pPlayer)[idx + 1]
		if l ~= nil then self:offer(pPlayer, desk, l.key) end
	end
end

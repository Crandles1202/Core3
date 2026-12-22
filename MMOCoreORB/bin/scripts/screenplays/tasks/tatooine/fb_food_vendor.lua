-- fb_food_vendor.lua — Final Boss 2.16: the chef (Oola Prenn, Mos Eisley Trade Hall, meeting room A).
--
-- Sells the crafted dishes, desserts and drinks that do something, four ingredients and the cantina's drinks; never spice.
-- A crafted food is given from its template and set to good numbers (tools/foods_gen.py: QUALITY of the way up the
-- template's experimentation bands; setConsumableValues writes nutrition, duration, uses and filling), short of a
-- player chef's best. A row without numbers is given as the game makes it.
-- The NPC is a Trade Hall tenant; purchase(pPlayer, name | "shelf:idx") is public for the lab.
FbFoodVendor = ScreenPlay:new {
	screenplayName = "FbFoodVendor",
}

function FbFoodVendor:start() end

function FbFoodVendor:shelves() return FbFoodVendorCatalogue or {} end

function FbFoodVendor:find(key)
	key = tostring(key or "")
	local c, i = key:match("^(%d+)[:/](%d+)$")   -- "shelf:row", or "shelf/row" through the console (it splits on colons)
	if c ~= nil then
		local shelf = self:shelves()[tonumber(c)]
		return shelf and shelf.items[tonumber(i)]
	end
	for _, shelf in ipairs(self:shelves()) do
		for _, it in ipairs(shelf.items) do if it.name == key then return it end end
	end
	for _, shelf in ipairs(self:shelves()) do
		for _, it in ipairs(shelf.items) do
			if string.find(string.lower(it.name), string.lower(key), 1, true) then return it end
		end
	end
	return nil
end

-- purchase(pPlayer, key) -> "ok" | "no_credits" | "inventory_full" | "bad_item" | "failed"
function FbFoodVendor:purchase(pPlayer, key)
	if pPlayer == nil then return "failed" end
	local item = self:find(key)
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
		creature:sendSystemMessage("Oola looks in the oven and finds no " .. item.name .. ".")
		return "failed"
	end
	self._lastUses = -1
	if item.nutrition ~= nil then
		self._lastUses = setConsumableValues(pItem, item.nutrition, item.duration, item.quantity, item.filling) or -1
	end
	creature:subtractCashCredits(item.price)
	creature:sendSystemMessage("Purchased " .. item.name .. " for " .. item.price .. " credits.")
	self._last = pItem
	return "ok"
end

function FbFoodVendor:showList(pPlayer, pNpc)
	if pPlayer == nil then return end
	local pSui = SuiListBox.new("FbFoodVendor", "onShelfPicked")
	pSui.setTitle("Oola Prenn, Chef")
	pSui.setPrompt("Good honest food, and the cantina's drinks. Cash only.")
	for _, shelf in ipairs(self:shelves()) do
		pSui.add(shelf.name .. "  (" .. #shelf.items .. ")", "")
	end
	pSui.sendTo(pPlayer)
end

-- effectType (Consumable.idl) whose duration is a time in seconds: attribute, duration and skill buffs. The rest count
-- charges there (delayed buffs), a strength or nothing (instant and healing foods), so their rows show only the uses.
FbFoodVendor.timedEffects = { [1] = true, [2] = true, [4] = true }

function FbFoodVendor:rowText(it)
	if it.nutrition == nil then return "[" .. it.price .. " cr] " .. it.name end
	local text = string.format("[%d cr] %s — %d uses", it.price, it.name, it.quantity)
	if not self.timedEffects[it.effect] then return text end
	return text .. ", " .. math.floor(it.duration / 60 + 0.5) .. " min"
end

function FbFoodVendor:onShelfPicked(pPlayer, pSui, eventIndex, args)
	if pPlayer == nil or eventIndex == 1 then return end
	local idx = tonumber(args)
	if idx == nil then return end
	idx = idx + 1
	local shelf = self:shelves()[idx]
	if shelf == nil then return end
	local pInner = SuiListBox.new("FbFoodVendor", "onItemPickedShelf" .. idx)
	pInner.setTitle(shelf.name)
	pInner.setPrompt(shelf.name == "Cantina drinks" and "As the bartender pours them." or "Cooked this morning. Cash only.")
	for _, it in ipairs(shelf.items) do
		pInner.add(self:rowText(it), "")
	end
	pInner.sendTo(pPlayer)
end

for i = 1, 8 do
	local shelfIdx = i
	FbFoodVendor["onItemPickedShelf" .. shelfIdx] = function(self, pPlayer, pSui, eventIndex, args)
		if pPlayer == nil or eventIndex == 1 then return end
		local idx = tonumber(args)
		if idx == nil then return end
		self:purchase(pPlayer, shelfIdx .. ":" .. (idx + 1))
	end
end

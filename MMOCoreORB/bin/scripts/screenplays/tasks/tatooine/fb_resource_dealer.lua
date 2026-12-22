-- fb_resource_dealer.lua — Final Boss 2.14 / 2.14c: raw resource dealer (Mehra Tulk, Mos Eisley Trade Hall, foyer).
--
-- Sells every leaf type of the resource tree (titanium aluminum, duralloy steel, … ~ every class the game knows), grouped
-- by family, as "Tulk house stock": one spawn of her own per type, each stat qualityPercent of the way from the type's
-- lowest to its highest (createStockResourceSpawn: on no planet, never surveyed or harvested). It is made at the first
-- purchase and its name kept in quest status, so later stacks are the same resource and stack together. The stack is a
-- real resource container (givePlayerResourceNamed), so it crafts like a hopper's.
-- A window keeps its choices in quest status (SUI callbacks run on whichever thread handles them).
-- purchase(pPlayer, typeOrClass, units) is public for the lab.
FbResourceDealer = ScreenPlay:new {
	screenplayName = "FbResourceDealer",
}

FbResourceDealer.qualityPercent = 60       -- how good the house stock is: 0 the type's worst, 100 its best
FbResourceDealer.amounts = { 1000, 5000, 20000, 100000 }
FbResourceDealer.pricePerUnit = 1          -- credits a unit (a harvester gives a few hundred an hour for free; this is convenience)

function FbResourceDealer:start() end

-- catalogue() -> { { name = family, items = { { type, class, family, classes, zone }, … } }, … }
function FbResourceDealer:catalogue()
	if self._cat ~= nil then return self._cat end
	local families, index = {}, {}
	for _, t in ipairs(getResourceTypes() or {}) do
		local e = { type = t.type, class = t.finalClass, family = t.family, classes = t.classes, zone = t.zone }
		local f = index[e.family]
		if f == nil then f = { name = e.family, items = {} }; index[e.family] = f; table.insert(families, f) end
		table.insert(f.items, e)
	end
	table.sort(families, function(a, b) return a.name < b.name end)
	for _, f in ipairs(families) do table.sort(f.items, function(a, b) return a.class < b.class end) end
	self._cat = families
	return families
end

function FbResourceDealer:family(name)
	for _, f in ipairs(self:catalogue()) do if f.name == name then return f end end
	return nil
end

-- entry(key) -> the catalogue row for a type name or a class name
function FbResourceDealer:entry(key)
	for _, f in ipairs(self:catalogue()) do
		for _, e in ipairs(f.items) do
			if e.type == key or e.class == key then return e end
		end
	end
	return nil
end

-- stockName(type) -> the house stock's spawn name, made if there is none yet (the percent is part of the key, so a
-- changed qualityPercent makes new stock)
function FbResourceDealer:stockName(type)
	local k = "FbResourceDealer.stock." .. self.qualityPercent .. "." .. type
	local name = getQuestStatus(k)
	if name ~= nil and name ~= "" and getResourceSpawnInfo(name) ~= nil then return name end
	name = createStockResourceSpawn(type, self.qualityPercent)
	if name ~= nil then setQuestStatus(k, name) end
	return name
end

-- purchase(pPlayer, key, units) -> "ok" | "no_credits" | "inventory_full" | "bad_item" | "failed"; key = type or class
function FbResourceDealer:purchase(pPlayer, key, units)
	if pPlayer == nil then return "failed" end
	units = tonumber(units) or 0
	local e = self:entry(key)
	if e == nil or units <= 0 then return "bad_item" end
	local price = math.ceil(units * self.pricePerUnit)
	local creature = CreatureObject(pPlayer)
	if creature:getCashCredits() < price then
		creature:sendSystemMessage("Not enough cash for " .. units .. " units of " .. e.class .. ". Need " .. price .. " cr.")
		return "no_credits"
	end
	local pInventory = creature:getSlottedObject("inventory")
	if pInventory == nil or SceneObject(pInventory):isContainerFullRecursive() then
		creature:sendSystemMessage("Your inventory is full.")
		return "inventory_full"
	end
	local name = self:stockName(e.type)
	if name == nil or not givePlayerResourceNamed(pPlayer, name, units) then
		creature:sendSystemMessage("Mehra checks her ledger and shakes her head: no " .. e.class .. " today.")
		return "failed"
	end
	creature:subtractCashCredits(price)
	creature:sendSystemMessage("Purchased " .. units .. " units of " .. name .. " (" .. e.class .. ") for " .. price .. " credits.")
	self._lastName = name
	return "ok"
end

-- ---- windows: family -> type -> amount; the choices ride in quest status keyed by the player oid --------------
local function key(pPlayer, what) return "FbResourceDealer." .. SceneObject(pPlayer):getObjectID() .. "." .. what end

function FbResourceDealer:showList(pPlayer, pNpc)
	if pPlayer == nil then return end
	local families = self:catalogue()
	local pSui = SuiListBox.new("FbResourceDealer", "onFamilyPicked")
	pSui.setTitle("Resource Dealer")
	pSui.setPrompt("Tulk house stock, by family. " .. self.pricePerUnit .. " cr a unit, cash only.")
	for _, f in ipairs(families) do
		pSui.add(f.name .. "  (" .. #f.items .. " kinds)", "")
	end
	pSui.sendTo(pPlayer)
end

function FbResourceDealer:onFamilyPicked(pPlayer, pSui, eventIndex, args)
	if pPlayer == nil or eventIndex == 1 then return end
	local idx = tonumber(args)
	if idx == nil then return end
	local f = self:catalogue()[idx + 1]
	if f == nil then return end
	setQuestStatus(key(pPlayer, "family"), f.name)
	local pInner = SuiListBox.new("FbResourceDealer", "onTypePicked")
	pInner.setTitle(f.name)
	pInner.setPrompt("Tulk house stock. Sound goods, crated and ready.")
	for _, e in ipairs(f.items) do
		pInner.add(e.class, "")
	end
	pInner.sendTo(pPlayer)
end

function FbResourceDealer:onTypePicked(pPlayer, pSui, eventIndex, args)
	if pPlayer == nil or eventIndex == 1 then return end
	local idx = tonumber(args)
	if idx == nil then return end
	local f = self:family(getQuestStatus(key(pPlayer, "family")) or "")
	local e = f and f.items[idx + 1]
	if e == nil then return end
	setQuestStatus(key(pPlayer, "type"), e.type)
	local pAmt = SuiListBox.new("FbResourceDealer", "onAmountPicked")
	pAmt.setTitle(e.class)
	pAmt.setPrompt(e.class .. ", Tulk house stock. How many units?")
	for _, n in ipairs(self.amounts) do
		pAmt.add("[" .. math.ceil(n * self.pricePerUnit) .. " cr] " .. n .. " units", "")
	end
	pAmt.sendTo(pPlayer)
end

function FbResourceDealer:onAmountPicked(pPlayer, pSui, eventIndex, args)
	if pPlayer == nil or eventIndex == 1 then return end
	local idx = tonumber(args)
	local n = idx and self.amounts[idx + 1]
	if n == nil then return end
	self:purchase(pPlayer, getQuestStatus(key(pPlayer, "type")) or "", n)
end

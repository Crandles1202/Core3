-- fb_crystal_calling.lua — the calling crystal: how a Jedi earns a power crystal.
--
-- A Padawan (or higher) who sits in one of the four crystal caves (FbCrystals.caves; any of them) hears a crystal
-- calling from a hidden spot deep inside (fb_crystal_calling_spots.lua, generated). Each time they walk on and sit
-- again a line says whether the call is nearer or farther; never a number. Within `found` metres a formation grows
-- there and Sith Shadows close in. With the shadows down the formation gives one power crystal, whose level follows
-- the Jedi's rank. The next call comes after `every` more Jedi experience has been EARNED (not the balance, which is
-- spent on skills): the count is screenplay data FbJediEarned/xp, written by PlayerManager::awardExperience.
--
-- State (screenplay data "FbCalling", per character): cave, spot, last (distance at the last sit), node, shadows,
-- mark (experience earned when the last crystal was taken), said (the last line's key), hinted. Server-wide quest
-- status: FbCalling.node.<oid> = owner, FbCalling.shadow.<oid> = owner (FbAlignment ignores those kills).
-- Lab: calling, callingSpots, callingReset; scenario `calling-crystal`.

FbCalling = {
	DATA = "FbCalling",
	every = 25000,           -- Jedi experience earned between callings
	found = 6,               -- m from the spot
	stays = 10 * 60,         -- s before an untaken formation and its shadows fade (the call stays)
	-- by rank, highest first: the crystal's level (its item level) and who comes
	tiers = {
		{ level = 290, shadows = { "sith_shadow_pirate", "sith_shadow_pirate", "sith_shadow_thug", "sith_shadow_thug" } },   -- Knight
		{ level = 230, shadows = { "sith_shadow_pirate", "sith_shadow_pirate", "sith_shadow_thug" } },                        -- rank 2
		{ level = 180, shadows = { "sith_shadow_outlaw", "sith_shadow_pirate", "sith_shadow_pirate" } },                      -- rank 1
		{ level = 130, shadows = { "sith_shadow_outlaw", "sith_shadow_outlaw" } },                                            -- Padawan
	},
	lines = {
		silent = "The crystals are silent.",
		far = "Far off in the dark, something is calling to you.",
		here = "Somewhere in this cave, a crystal is calling to you.",
		close = "A crystal is calling to you. It is very close.",
		nearer = "The call is nearer than before.",
		farther = "The call is farther than before.",
		same = "The call sounds no different.",
		found = "The call stops. Something has grown out of the rock beside you.",
		company = "You were not the only one listening.",
		waiting = "What called you is already here.",
		guarded = "The shadows will not let you.",
		taken = "The crystal comes away in your hand.",
	},
	hints = {
		light = "When your mind is quiet, go down where the crystals grow, and sit. Not all of them are silent.",
		dark = "The crystals under the rock have voices. Sit in their dark until one of them wants you.",
	},
}

-- ---------------------------------------------------------------- storage

function FbCalling:get(pPlayer, key)
	local v = readScreenPlayData(pPlayer, self.DATA, key)
	if v == nil or v == "" then return nil end
	return v
end
function FbCalling:set(pPlayer, key, v) writeScreenPlayData(pPlayer, self.DATA, key, tostring(v)) end
function FbCalling:clear(pPlayer, key) deleteScreenPlayData(pPlayer, self.DATA, key) end

function FbCalling:say(pPlayer, key)
	self:set(pPlayer, "said", key)
	CreatureObject(pPlayer):sendSystemMessage(self.lines[key])
end

-- ---------------------------------------------------------------- who, and when

function FbCalling:earned(pPlayer) return tonumber(readScreenPlayData(pPlayer, "FbJediEarned", "xp") or "") or 0 end

-- a Jedi at all (anyone else hears nothing)
function FbCalling:isJedi(pPlayer) return CreatureObject(pPlayer):hasSkill("force_title_jedi_novice") end
-- an Initiate has no Force to tune with and a training saber's one socket takes the colour crystal: Padawan and up
function FbCalling:isPadawan(pPlayer) return CreatureObject(pPlayer):hasSkill("force_title_jedi_rank_02") end

function FbCalling:ready(pPlayer)
	if not self:isPadawan(pPlayer) then return false end
	local mark = tonumber(self:get(pPlayer, "mark") or "")
	return mark == nil or self:earned(pPlayer) - mark >= self.every
end

function FbCalling:tier(pPlayer)
	if CreatureObject(pPlayer):hasSkill("force_title_jedi_rank_03") then return self.tiers[1] end
	local pGhost = CreatureObject(pPlayer):getPlayerObject()
	local rank = pGhost ~= nil and PlayerObject(pGhost):getFrsRank() or 0
	if rank >= 2 then return self.tiers[2] end
	if rank == 1 then return self.tiers[3] end
	return self.tiers[4]
end

-- ---------------------------------------------------------------- where

-- the crystal cave the character is inside, or nil
function FbCalling:caveAt(pPlayer)
	local parent = SceneObject(pPlayer):getParentID()
	if parent == 0 then return nil end
	local pCell = getSceneObject(parent)
	if pCell == nil then return nil end
	local building = SceneObject(pCell):getParentID()
	for _, cave in ipairs(FbCrystals.caves) do
		if cave.buildingOid == building then return cave end
	end
	return nil
end

function FbCalling:spot(cave, i) return FbCrystalCallingSpots[cave.key][i] end

-- metres from the character (cell-local coordinates are the building's own) to a spot
function FbCalling:distance(pPlayer, s)
	local so = SceneObject(pPlayer)
	local dx, dy, dz = so:getPositionX() - s.x, so:getPositionY() - s.y, so:getPositionZ() - s.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- ---------------------------------------------------------------- listening

function FbCalling:onPosture(pPlayer, pNil, posture)
	if pPlayer ~= nil and posture == 8 and self:isJedi(pPlayer) and self:caveAt(pPlayer) ~= nil then
		createEvent(1000, "FbCalling", "listen", pPlayer, "")
	end
	return 0
end

function FbCalling:listen(pPlayer)
	if pPlayer == nil or CreatureObject(pPlayer):getPosture() ~= 8 then return end
	local cave = self:caveAt(pPlayer)
	if cave == nil or not self:isJedi(pPlayer) then return end
	if not self:ready(pPlayer) then self:say(pPlayer, "silent"); return end
	if self:nodeStands(pPlayer) then self:say(pPlayer, "waiting"); return end

	local i = tonumber(self:get(pPlayer, "spot") or "")
	if i == nil or self:get(pPlayer, "cave") ~= cave.key then
		-- a new call in this cave: a hidden spot that is not under the listener
		local far = {}
		for n, s in ipairs(FbCrystalCallingSpots[cave.key]) do
			if self:distance(pPlayer, s) > 25 then far[#far + 1] = n end
		end
		i = far[getRandomNumber(#far)]
		self:set(pPlayer, "cave", cave.key); self:set(pPlayer, "spot", i); self:clear(pPlayer, "last")
	end

	local d = self:distance(pPlayer, self:spot(cave, i))
	local last = tonumber(self:get(pPlayer, "last") or "")
	self:set(pPlayer, "last", math.floor(d))
	if d <= self.found then self:appear(pPlayer, cave, self:spot(cave, i))
	elseif last == nil then self:say(pPlayer, d > 80 and "far" or (d > 30 and "here" or "close"))
	elseif d < last - 3 then self:say(pPlayer, "nearer")
	elseif d > last + 3 then self:say(pPlayer, "farther")
	else self:say(pPlayer, "same") end
end

-- ---------------------------------------------------------------- the formation and the shadows

function FbCalling:nodeStands(pPlayer)
	local p = getSceneObject(tonumber(self:get(pPlayer, "node") or "") or 0)
	return p ~= nil and SceneObject(p):getZoneName() ~= ""
end

function FbCalling:shadowOids(pPlayer)
	local list = {}
	for oid in tostring(self:get(pPlayer, "shadows") or ""):gmatch("%d+") do list[#list + 1] = tonumber(oid) end
	return list
end

function FbCalling:shadowsAlive(pPlayer)
	local n = 0
	for _, oid in ipairs(self:shadowOids(pPlayer)) do
		local p = getSceneObject(oid)
		if p ~= nil and SceneObject(p):getZoneName() ~= "" and not CreatureObject(p):isDead() then n = n + 1 end
	end
	return n
end

function FbCalling:appear(pPlayer, cave, s)
	local pBuilding = getSceneObject(cave.buildingOid)
	if pBuilding == nil then return end
	local pCell = BuildingObject(pBuilding):getNamedCell(s.room)
	if pCell == nil then printf("FbCalling: no room %s in %s\n", s.room, cave.label); return end
	local cell = SceneObject(pCell):getObjectID()
	local pNode = spawnSceneObject(cave.zone, FbCrystals.template, s.x, s.z, s.y, cell, 1, 0, 0, 0)
	if pNode == nil then return end
	self:cleanup(pPlayer)   -- whatever an earlier visit left
	local playerOid = tostring(SceneObject(pPlayer):getObjectID())
	local nodeOid = SceneObject(pNode):getObjectID()
	self:set(pPlayer, "node", nodeOid)
	setQuestStatus("FbCalling.node." .. nodeOid, playerOid)
	self:say(pPlayer, "found")

	local oids = {}
	for n, template in ipairs(self:tier(pPlayer).shadows) do
		local at = s.shadows[n]
		local pShadow = spawnMobile(cave.zone, template, 0, at.x, at.z, at.y, getRandomNumber(0, 360), cell)
		if pShadow ~= nil then
			local oid = SceneObject(pShadow):getObjectID()
			oids[#oids + 1] = oid
			setQuestStatus("FbCalling.shadow." .. oid, playerOid)
			AiAgent(pShadow):addDefender(pPlayer)
		end
	end
	self:set(pPlayer, "shadows", table.concat(oids, ","))
	CreatureObject(pPlayer):sendSystemMessage(self.lines.company)
	createEvent(self.stays * 1000, "FbCalling", "expire", pPlayer, tostring(nodeOid))
	printf("FbCalling: %s found the call in %s (%s), %d shadow(s)\n", CreatureObject(pPlayer):getFirstName(), cave.label, s.room, #oids)
end

-- the formation and the shadows go; the call (cave, spot) stays
function FbCalling:cleanup(pPlayer)
	for _, oid in ipairs(self:shadowOids(pPlayer)) do
		local p = getSceneObject(oid)
		if p ~= nil and SceneObject(p):getZoneName() ~= "" and not CreatureObject(p):isDead() then SceneObject(p):destroyObjectFromWorld() end
		removeQuestStatus("FbCalling.shadow." .. oid)
	end
	self:clear(pPlayer, "shadows")
	local node = tonumber(self:get(pPlayer, "node") or "")
	if node ~= nil then
		local p = getSceneObject(node)
		-- the oid may have been reused since a restart: only our own formation is removed
		if p ~= nil and getQuestStatus("FbCalling.node." .. node) == tostring(SceneObject(pPlayer):getObjectID()) then SceneObject(p):destroyObjectFromWorld() end
		removeQuestStatus("FbCalling.node." .. node)
		self:clear(pPlayer, "node")
	end
end

function FbCalling:expire(pPlayer, nodeOid)
	if pPlayer ~= nil and self:get(pPlayer, "node") == nodeOid then self:cleanup(pPlayer) end
end

-- the radial on a calling formation (FbCrystals:harvest hands it over)
function FbCalling:isCallingNode(pNode) return (getQuestStatus("FbCalling.node." .. SceneObject(pNode):getObjectID()) or "") ~= "" end

function FbCalling:take(pPlayer, pNode)
	local oid = SceneObject(pNode):getObjectID()
	if getQuestStatus("FbCalling.node." .. oid) ~= tostring(SceneObject(pPlayer):getObjectID()) then
		self:say(pPlayer, "silent")
		return false
	end
	if self:shadowsAlive(pPlayer) > 0 then self:say(pPlayer, "guarded"); return false end
	local pInventory = SceneObject(pPlayer):getSlottedObject("inventory")
	if pInventory == nil or SceneObject(pInventory):isContainerFullRecursive() then
		CreatureObject(pPlayer):sendSystemMessage("@fb_force:crystal_bag_full")
		return false
	end
	local level = self:tier(pPlayer).level
	local made = createLoot(pInventory, "force_power_crystal", level, false)
	if made == nil or made == 0 then return false end
	self:set(pPlayer, "mark", self:earned(pPlayer))
	self:cleanup(pPlayer)
	self:clear(pPlayer, "cave"); self:clear(pPlayer, "spot"); self:clear(pPlayer, "last")
	self:say(pPlayer, "taken")
	if FbAttunement ~= nil and FbAttunement.scanItems ~= nil then FbAttunement:scanItems(pPlayer) end
	printf("FbCalling: %s takes a level %d power crystal\n", CreatureObject(pPlayer):getFirstName(), level)
	return true
end

-- the shadows of a calling do not move alignment
function FbCalling:isShadow(pVictim) return (getQuestStatus("FbCalling.shadow." .. SceneObject(pVictim):getObjectID()) or "") ~= "" end

-- ---------------------------------------------------------------- the Masters' hint, login, falling

function FbCalling:hint(pPlayer, pNpc, side)
	if pPlayer == nil or pNpc == nil or not self:isPadawan(pPlayer) then return end
	if os.time() - (tonumber(self:get(pPlayer, "hinted") or "") or 0) < 30 * 60 then return end
	self:set(pPlayer, "hinted", os.time())
	spatialChat(pNpc, self.hints[side])
end

function FbCalling:onLogin(pPlayer)
	self:cleanup(pPlayer)
	dropObserver(POSTURECHANGED, "FbCalling", "onPosture", pPlayer)
	createObserver(POSTURECHANGED, "FbCalling", "onPosture", pPlayer)
end

-- incapacitated or killed: the shadows leave (a moment later, outside the damage call)
function FbCalling:onIncap(pPlayer)
	if self:get(pPlayer, "node") ~= nil then createEvent(3000, "FbCalling", "clearEvent", pPlayer, "") end
end
function FbCalling:clearEvent(pPlayer) if pPlayer ~= nil then self:cleanup(pPlayer) end end

function FbCalling:status(pPlayer)
	local mark = self:get(pPlayer, "mark")
	return string.format("jedi=%s padawan=%s ready=%s earned=%d mark=%s level=%d cave=%s spot=%s said=%s node=%s shadows=%s alive=%d",
		tostring(self:isJedi(pPlayer)), tostring(self:isPadawan(pPlayer)), tostring(self:ready(pPlayer)), self:earned(pPlayer), mark or "-",
		self:tier(pPlayer).level, self:get(pPlayer, "cave") or "-", self:get(pPlayer, "spot") or "-", self:get(pPlayer, "said") or "-",
		self:get(pPlayer, "node") or "-", self:get(pPlayer, "shadows") or "-", self:shadowsAlive(pPlayer))
end

function FbCalling:reset(pPlayer)
	self:cleanup(pPlayer)
	for _, k in ipairs({ "cave", "spot", "last", "mark", "said", "hinted" }) do self:clear(pPlayer, k) end
end

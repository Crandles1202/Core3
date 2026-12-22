-- fb_guild_conv_handler.lua — Final Boss 2.18: the guild clerks (one conversation for all three desks).
-- The greeting depends on membership, rank and whether an order is open; the effects live in FbGuild.

fbGuildConvoHandler = conv_handler:new {}

local function deskOf(pNpc)
	return (tostring(AiAgent(pNpc):getCreatureTemplateName()):gsub("^fb_guild_clerk_", ""))
end

function fbGuildConvoHandler:getInitialScreen(pPlayer, pNpc, pConvTemplate)
	local convo = LuaConversationTemplate(pConvTemplate)
	if FbGuild == nil or not FbGuild:isMember(pPlayer) then return convo:getScreen("stranger") end
	FbGuild:settle(pPlayer)
	local state = FbGuild:order(pPlayer) ~= nil and "busy_" or "member_"
	return convo:getScreen(state .. FbGuild:rank(pPlayer))
end

function fbGuildConvoHandler:runScreenHandlers(pConvTemplate, pPlayer, pNpc, selectedOption, pConvScreen)
	local id = LuaConversationScreen(pConvScreen):getScreenID()
	if FbGuild == nil then return pConvScreen end
	local convo = LuaConversationTemplate(pConvTemplate)
	local desk = deskOf(pNpc)
	if id == "join" then
		if FbGuild:join(pPlayer) == "no_skill" then return convo:getScreen("not_yet") end
	elseif id == "work" then
		FbGuild:showLines(pPlayer, desk)
	elseif id == "shelf" then
		FbGuild:showShelf(pPlayer)
	elseif id == "where" then
		FbGuild:waypoint(pPlayer)
	elseif id == "abandon" then
		FbGuild:abandon(pPlayer)
	elseif id == "hand_over" then
		local result = FbGuild:deliver(pPlayer, desk)
		if result == "ok" then return convo:getScreen("thanks_" .. FbGuild:rank(pPlayer)) end
		if result == "short" then return convo:getScreen("short") end
		if result == "wrong_desk" then return convo:getScreen("wrong_desk") end
		return convo:getScreen("no_order")
	end
	return pConvScreen
end

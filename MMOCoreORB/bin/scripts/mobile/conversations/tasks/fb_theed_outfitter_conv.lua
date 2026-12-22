-- fb_theed_outfitter_conv.lua — Final Boss: Tovan Merrik (Outfitter). intro -> "Let me see the kit." -> do_list.
fb_theed_outfitterConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbCityShopConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "Tovan Merrik. The hotel lets me keep a corner of the lobby as long as nothing goes off in it. Padding, pistols and a rifle or two, for people who mean to leave town.",
	stopConversation = "false",
	options = {
		{"Let me see the kit.", "do_list"},
		{"Why sell from a hotel?", "do_talk"},
		{"Maybe later.", "do_decline"},
	}
}
fb_theed_outfitterConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "Here's the rack. Try the fit before you try your luck.",
	stopConversation = "true",
	options = {}
}
fb_theed_outfitterConvoTemplate:addScreen(do_list)
do_talk = ConvoScreen:new {
	id = "do_talk",
	customDialogText = "Because travellers sleep here the night before they do something foolish. I would rather they did it dressed for it.",
	stopConversation = "false",
	options = {
		{"Let me see the kit.", "do_list"},
		{"Maybe later.", "do_decline"},
	}
}
fb_theed_outfitterConvoTemplate:addScreen(do_talk)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "Sleep well, then. I am here in the morning.",
	stopConversation = "true",
	options = {}
}
fb_theed_outfitterConvoTemplate:addScreen(do_decline)
addConversationTemplate("fb_theed_outfitterConvoTemplate", fb_theed_outfitterConvoTemplate)

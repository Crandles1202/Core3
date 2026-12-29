-- fb_mos_espa_outfitter_conv.lua — Final Boss: Rusk Adair (Outfitter). intro -> "Show me the goods." -> do_list.
fb_mos_espa_outfitterConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbCityShopConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "Rusk Adair! First shop off the shuttle, best price before the next one. Bone plate, barely argued over.",
	stopConversation = "false",
	options = {
		{"Show me the goods.", "do_list"},
		{"Where do you get your stock?", "do_talk"},
		{"Just looking.", "do_decline"},
	}
}
fb_mos_espa_outfitterConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "Feast your eyes. Cash in the hand, kit on your back.",
	stopConversation = "true",
	options = {}
}
fb_mos_espa_outfitterConvoTemplate:addScreen(do_list)
do_talk = ConvoScreen:new {
	id = "do_talk",
	customDialogText = "A Hutt's cousin owes me a favour. I owe the Hutt's other cousin money. It balances.",
	stopConversation = "false",
	options = {
		{"Show me the goods.", "do_list"},
		{"Just looking.", "do_decline"},
	}
}
fb_mos_espa_outfitterConvoTemplate:addScreen(do_talk)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "Looking's free today. Don't tell the Hutts I said free.",
	stopConversation = "true",
	options = {}
}
fb_mos_espa_outfitterConvoTemplate:addScreen(do_decline)
addConversationTemplate("fb_mos_espa_outfitterConvoTemplate", fb_mos_espa_outfitterConvoTemplate)

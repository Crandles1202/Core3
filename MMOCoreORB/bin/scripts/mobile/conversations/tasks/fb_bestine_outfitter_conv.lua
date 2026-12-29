-- fb_bestine_outfitter_conv.lua — Final Boss: Harl Obrin (Outfitter). intro -> "Show me what you carry." -> do_list.
fb_bestine_outfitterConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbCityShopConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "Harl Obrin. Licensed to sell, and I keep the licence where a trooper can see it. Keep your voice down and your hands open.",
	stopConversation = "false",
	options = {
		{"Show me what you carry.", "do_list"},
		{"Are the troopers a problem?", "do_talk"},
		{"Not today.", "do_decline"},
	}
}
fb_bestine_outfitterConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "Look quickly. A queue at my counter gets written down.",
	stopConversation = "true",
	options = {}
}
fb_bestine_outfitterConvoTemplate:addScreen(do_list)
do_talk = ConvoScreen:new {
	id = "do_talk",
	customDialogText = "They inspect the stock every tenth day. They count the rifles twice and the boots not at all.",
	stopConversation = "false",
	options = {
		{"Show me what you carry.", "do_list"},
		{"Not today.", "do_decline"},
	}
}
fb_bestine_outfitterConvoTemplate:addScreen(do_talk)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "Then move along. Standing about is noticed.",
	stopConversation = "true",
	options = {}
}
fb_bestine_outfitterConvoTemplate:addScreen(do_decline)
addConversationTemplate("fb_bestine_outfitterConvoTemplate", fb_bestine_outfitterConvoTemplate)

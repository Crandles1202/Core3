-- fb_theed_apothecary_conv.lua — Final Boss: Ibbi Sarn (Apothecary). intro -> "What do you have?" -> do_list.
fb_theed_apothecaryConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbCityShopConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "I am Ibbi Sarn. The medcenter patches you up; I send you out with something in your pocket for next time.",
	stopConversation = "false",
	options = {
		{"What do you have?", "do_list"},
		{"Is there much call for it?", "do_talk"},
		{"Nothing today.", "do_decline"},
	}
}
fb_theed_apothecaryConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "Look along the case. Take what you hope you won't need.",
	stopConversation = "true",
	options = {}
}
fb_theed_apothecaryConvoTemplate:addScreen(do_list)
do_talk = ConvoScreen:new {
	id = "do_talk",
	customDialogText = "In Theed? Everyone says the streets are safe. Then they come in holding their ribs and saying they slipped by the fountain.",
	stopConversation = "false",
	options = {
		{"What do you have?", "do_list"},
		{"Nothing today.", "do_decline"},
	}
}
fb_theed_apothecaryConvoTemplate:addScreen(do_talk)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "Good. Stay that way.",
	stopConversation = "true",
	options = {}
}
fb_theed_apothecaryConvoTemplate:addScreen(do_decline)
addConversationTemplate("fb_theed_apothecaryConvoTemplate", fb_theed_apothecaryConvoTemplate)

-- fb_bestine_galley_conv.lua — Final Boss: Garvin Teel (Galley). intro -> "What's on?" -> do_list.
fb_bestine_galleyConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbCityShopConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "Garvin Teel. I fed an Imperial mess for six years and left with the ladle. Sit, eat, don't discuss the water tax.",
	stopConversation = "false",
	options = {
		{"What's on?", "do_list"},
		{"How was the mess?", "do_talk"},
		{"I'm not hungry.", "do_decline"},
	}
}
fb_bestine_galleyConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "Board's there. Ration hour fills this end fast.",
	stopConversation = "true",
	options = {}
}
fb_bestine_galleyConvoTemplate:addScreen(do_list)
do_talk = ConvoScreen:new {
	id = "do_talk",
	customDialogText = "Three hundred troopers, one pot, and an officer who tasted it first and complained anyway.",
	stopConversation = "false",
	options = {
		{"What's on?", "do_list"},
		{"I'm not hungry.", "do_decline"},
	}
}
fb_bestine_galleyConvoTemplate:addScreen(do_talk)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "Suit yourself. Curfew doesn't care if you're fed.",
	stopConversation = "true",
	options = {}
}
fb_bestine_galleyConvoTemplate:addScreen(do_decline)
addConversationTemplate("fb_bestine_galleyConvoTemplate", fb_bestine_galleyConvoTemplate)

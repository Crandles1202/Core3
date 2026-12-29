-- fb_mos_espa_speeders_conv.lua — Final Boss: Pell Ondry (Speeder Yard). intro -> "Show me the deeds." -> do_list.
fb_mos_espa_speedersConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbCityShopConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "Pell Ondry, speeders. Why walk past a pod arena on your own feet? Seven deeds, no waiting.",
	stopConversation = "false",
	options = {
		{"Show me the deeds.", "do_list"},
		{"Ever race them?", "do_talk"},
		{"I'll walk.", "do_decline"},
	}
}
fb_mos_espa_speedersConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "Pick a fast one. Slow ones get raced against anyway.",
	stopConversation = "true",
	options = {}
}
fb_mos_espa_speedersConvoTemplate:addScreen(do_list)
do_talk = ConvoScreen:new {
	id = "do_talk",
	customDialogText = "Once. I came second to a man who had bet on me. He took it badly.",
	stopConversation = "false",
	options = {
		{"Show me the deeds.", "do_list"},
		{"I'll walk.", "do_decline"},
	}
}
fb_mos_espa_speedersConvoTemplate:addScreen(do_talk)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "Walk quickly, then. The sand gets hotter by the step.",
	stopConversation = "true",
	options = {}
}
fb_mos_espa_speedersConvoTemplate:addScreen(do_decline)
addConversationTemplate("fb_mos_espa_speedersConvoTemplate", fb_mos_espa_speedersConvoTemplate)

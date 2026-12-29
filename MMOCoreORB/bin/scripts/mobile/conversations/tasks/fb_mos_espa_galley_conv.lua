-- fb_mos_espa_galley_conv.lua — Final Boss: Zeda Quorl (Galley). intro -> "What's cooking?" -> do_list.
fb_mos_espa_galleyConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbCityShopConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "Zeda Quorl. A Hutt's kitchen threw me out for under-salting. Their loss, your lunch. What'll it be?",
	stopConversation = "false",
	options = {
		{"What's cooking?", "do_list"},
		{"What's it like cooking for a Hutt?", "do_talk"},
		{"Maybe later.", "do_decline"},
	}
}
fb_mos_espa_galleyConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "It's all on the board. Pay first; this crowd runs.",
	stopConversation = "true",
	options = {}
}
fb_mos_espa_galleyConvoTemplate:addScreen(do_list)
do_talk = ConvoScreen:new {
	id = "do_talk",
	customDialogText = "Forty courses, and he sends back the thirty-ninth. Nobody stays to hear about the fortieth.",
	stopConversation = "false",
	options = {
		{"What's cooking?", "do_list"},
		{"Maybe later.", "do_decline"},
	}
}
fb_mos_espa_galleyConvoTemplate:addScreen(do_talk)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "Later it's colder and costs the same.",
	stopConversation = "true",
	options = {}
}
fb_mos_espa_galleyConvoTemplate:addScreen(do_decline)
addConversationTemplate("fb_mos_espa_galleyConvoTemplate", fb_mos_espa_galleyConvoTemplate)

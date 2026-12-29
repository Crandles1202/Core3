-- fb_bestine_apothecary_conv.lua — Final Boss: Sefa Lorn (Apothecary). intro -> "What do you have?" -> do_list.
fb_bestine_apothecaryConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbCityShopConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "Sefa Lorn. I sell what the medcenter won't write your name down for. Are you hurt, or planning to be?",
	stopConversation = "false",
	options = {
		{"What do you have?", "do_list"},
		{"Why keep your voice so low?", "do_talk"},
		{"Nothing today.", "do_decline"},
	}
}
fb_bestine_apothecaryConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "Choose, pay, put it away before you turn round.",
	stopConversation = "true",
	options = {}
}
fb_bestine_apothecaryConvoTemplate:addScreen(do_list)
do_talk = ConvoScreen:new {
	id = "do_talk",
	customDialogText = "Last month a man bought four packs. The garrison asked him who was bleeding. I never heard his answer.",
	stopConversation = "false",
	options = {
		{"What do you have?", "do_list"},
		{"Nothing today.", "do_decline"},
	}
}
fb_bestine_apothecaryConvoTemplate:addScreen(do_talk)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "Good. Stay out of the plaza when the boots are loud.",
	stopConversation = "true",
	options = {}
}
fb_bestine_apothecaryConvoTemplate:addScreen(do_decline)
addConversationTemplate("fb_bestine_apothecaryConvoTemplate", fb_bestine_apothecaryConvoTemplate)

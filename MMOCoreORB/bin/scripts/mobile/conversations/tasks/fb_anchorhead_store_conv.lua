-- fb_anchorhead_store_conv.lua — Final Boss: Jonas Rell (General Store). intro -> "What are you selling?" -> do_list.
fb_anchorhead_storeConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbCityShopConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "Jonas Rell. Wipe your boots, this is the front room. The wife says the crates go when the harvest comes in. It hasn't.",
	stopConversation = "false",
	options = {
		{"What are you selling?", "do_list"},
		{"You run a shop out of your house?", "do_talk"},
		{"Nothing, thanks.", "do_decline"},
	}
}
fb_anchorhead_storeConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "It's all behind the couch and under it. Have a look.",
	stopConversation = "true",
	options = {}
}
fb_anchorhead_storeConvoTemplate:addScreen(do_list)
do_talk = ConvoScreen:new {
	id = "do_talk",
	customDialogText = "Vaporators quit paying. A man's got a front room and a door, he's got a store.",
	stopConversation = "false",
	options = {
		{"What are you selling?", "do_list"},
		{"Nothing, thanks.", "do_decline"},
	}
}
fb_anchorhead_storeConvoTemplate:addScreen(do_talk)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "All right. Shut the door behind you, the sand gets in.",
	stopConversation = "true",
	options = {}
}
fb_anchorhead_storeConvoTemplate:addScreen(do_decline)
addConversationTemplate("fb_anchorhead_storeConvoTemplate", fb_anchorhead_storeConvoTemplate)

-- fb_theed_gallery_conv.lua — Final Boss: Corinne Vahl (Gallery). intro -> "Show me the pieces." -> do_list.
fb_theed_galleryConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbCityShopConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "Corinne Vahl. No marble, no doorman, only a tent. The work is Theed's own, and it is good.",
	stopConversation = "false",
	options = {
		{"Show me the pieces.", "do_list"},
		{"Why a tent?", "do_talk"},
		{"I am only looking.", "do_decline"},
	}
}
fb_theed_galleryConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "Take your time with them. They were not painted in a hurry.",
	stopConversation = "true",
	options = {}
}
fb_theed_galleryConvoTemplate:addScreen(do_list)
do_talk = ConvoScreen:new {
	id = "do_talk",
	customDialogText = "The halls hang what the Governor likes. Out here I hang what I like, and I can fold it up quickly.",
	stopConversation = "false",
	options = {
		{"Show me the pieces.", "do_list"},
		{"I am only looking.", "do_decline"},
	}
}
fb_theed_galleryConvoTemplate:addScreen(do_talk)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "Looking is welcome. It is more than most do now.",
	stopConversation = "true",
	options = {}
}
fb_theed_galleryConvoTemplate:addScreen(do_decline)
addConversationTemplate("fb_theed_galleryConvoTemplate", fb_theed_galleryConvoTemplate)

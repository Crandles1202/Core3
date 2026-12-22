-- fb_coronet_speeders_conv.lua — Final Boss: Milo Tannick (Speeder Yard). intro -> "What's on the lot?" -> do_list.
fb_coronet_speedersConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbCityShopConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "Milo Tannick. Garage is full, so the yard is out here. Everything you see runs. Most of it runs well.",
	stopConversation = "false",
	options = {
		{"What's on the lot?", "do_list"},
		{"Been at this long?", "do_talk"},
		{"Just looking.", "do_decline"},
	}
}
fb_coronet_speedersConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "Walk the line with me. Pick the one that winks at you.",
	stopConversation = "true",
	options = {}
}
fb_coronet_speedersConvoTemplate:addScreen(do_list)
do_talk = ConvoScreen:new {
	id = "do_talk",
	customDialogText = "Since before they put the arch up. Sold a swoop to a man who came back for another three times. Never asked what happened to them.",
	stopConversation = "false",
	options = {
		{"What's on the lot?", "do_list"},
		{"Just looking.", "do_decline"},
	}
}
fb_coronet_speedersConvoTemplate:addScreen(do_talk)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "Look all you like. They don't bite when they're parked.",
	stopConversation = "true",
	options = {}
}
fb_coronet_speedersConvoTemplate:addScreen(do_decline)
addConversationTemplate("fb_coronet_speedersConvoTemplate", fb_coronet_speedersConvoTemplate)

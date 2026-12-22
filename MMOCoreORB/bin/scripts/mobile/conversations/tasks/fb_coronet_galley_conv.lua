-- fb_coronet_galley_conv.lua — Final Boss: Bram Oste (Galley). intro -> "What's in the galley?" -> do_list.
fb_coronet_galleyConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbCityShopConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "Bram Oste. I cooked in freighter galleys for twenty years. Now the room stays put and the customers move. Hungry?",
	stopConversation = "false",
	options = {
		{"What's in the galley?", "do_list"},
		{"Which ship was the worst?", "do_talk"},
		{"I've eaten.", "do_decline"},
	}
}
fb_coronet_galleyConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "Board's up. Order before the good pot runs out.",
	stopConversation = "true",
	options = {}
}
fb_coronet_galleyConvoTemplate:addScreen(do_list)
do_talk = ConvoScreen:new {
	id = "do_talk",
	customDialogText = "The Lady Vesh. One burner, a cracked water tank and a captain who liked his stew. I still dream about the smell.",
	stopConversation = "false",
	options = {
		{"What's in the galley?", "do_list"},
		{"I've eaten.", "do_decline"},
	}
}
fb_coronet_galleyConvoTemplate:addScreen(do_talk)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "Then drink something before you go.",
	stopConversation = "true",
	options = {}
}
fb_coronet_galleyConvoTemplate:addScreen(do_decline)
addConversationTemplate("fb_coronet_galleyConvoTemplate", fb_coronet_galleyConvoTemplate)

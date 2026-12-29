-- fb_anchorhead_speeders_conv.lua — Final Boss: Tavi Vessik (Speeder Yard). intro -> "What have you got?" -> do_list.
fb_anchorhead_speedersConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbCityShopConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "Tavi Vessik. I fix vaporators, and when there's no vaporator to fix I sell speeders. Lot of speeders lately.",
	stopConversation = "false",
	options = {
		{"What have you got?", "do_list"},
		{"Who buys out here?", "do_talk"},
		{"Not today.", "do_decline"},
	}
}
fb_anchorhead_speedersConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "Seven deeds. All of them start, which is more than the pump out back does.",
	stopConversation = "true",
	options = {}
}
fb_anchorhead_speedersConvoTemplate:addScreen(do_list)
do_talk = ConvoScreen:new {
	id = "do_talk",
	customDialogText = "Farm kids who want off the farm. Some folks who'd rather the garrison didn't see them go.",
	stopConversation = "false",
	options = {
		{"What have you got?", "do_list"},
		{"Not today.", "do_decline"},
	}
}
fb_anchorhead_speedersConvoTemplate:addScreen(do_talk)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "Suit yourself. It's a long walk to anywhere.",
	stopConversation = "true",
	options = {}
}
fb_anchorhead_speedersConvoTemplate:addScreen(do_decline)
addConversationTemplate("fb_anchorhead_speedersConvoTemplate", fb_anchorhead_speedersConvoTemplate)

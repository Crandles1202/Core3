-- fb_food_vendor_conv.lua — Final Boss 2.16: Oola Prenn, the chef. intro -> "What is cooking?" -> do_list.
fbFoodVendorConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbFoodVendorConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "Oola Prenn, and yes, I cooked all of it. Good honest food, and the cantina's own drinks. Nothing from the back room: I do not sell spice.",
	stopConversation = "false",
	options = {
		{"What is cooking?", "do_list"},
		{"How good is it?", "do_explain"},
		{"Just the smell, thanks.", "do_decline"},
	}
}
fbFoodVendorConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "Pick a shelf. Cash only, and no, you cannot have the recipes.",
	stopConversation = "true",
	options = {}
}
fbFoodVendorConvoTemplate:addScreen(do_list)
do_explain = ConvoScreen:new {
	id = "do_explain",
	customDialogText = "Better than anything you'll burn over a campfire. A chef who gives their life to it would put me to shame. Don't tell them I said so.",
	stopConversation = "false",
	options = {
		{"What is cooking?", "do_list"},
		{"Just the smell, thanks.", "do_decline"},
	}
}
fbFoodVendorConvoTemplate:addScreen(do_explain)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "The smell is free. The rest is not.",
	stopConversation = "true",
	options = {}
}
fbFoodVendorConvoTemplate:addScreen(do_decline)
addConversationTemplate("fbFoodVendorConvoTemplate", fbFoodVendorConvoTemplate)

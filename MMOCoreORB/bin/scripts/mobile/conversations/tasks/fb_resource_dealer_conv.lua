-- fb_resource_dealer_conv.lua — Final Boss 2.14c: Mehra Tulk, raw resource dealer. intro -> "Show me the resources." -> do_list (opens the window).
fbResourceDealerConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbResourceDealerConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "Mehra Tulk, raw materials. Whatever you're building, there are crates of it in the back under my own mark: Tulk house stock. Sound goods, and they won't let you down. Pick a family.",
	stopConversation = "false",
	options = {
		{"Show me the resources.", "do_list"},
		{"Where does it come from?", "do_explain"},
		{"Just looking, thanks.", "do_decline"},
	}
}
fbResourceDealerConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "Here's the ledger. House stock, every line of it.",
	stopConversation = "true",
	options = {}
}
fbResourceDealerConvoTemplate:addScreen(do_list)
do_explain = ConvoScreen:new {
	id = "do_explain",
	customDialogText = "I buy off haulers and survey crews passing through, sort it, and crate it under my mark. What I sell you today is what I'll sell you next month, so you know what you're building with. Nobody ever wrote songs about it.",
	stopConversation = "false",
	options = {
		{"Show me the resources.", "do_list"},
		{"Just looking, thanks.", "do_decline"},
	}
}
fbResourceDealerConvoTemplate:addScreen(do_explain)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "Come back when you're running short.",
	stopConversation = "true",
	options = {}
}
fbResourceDealerConvoTemplate:addScreen(do_decline)
addConversationTemplate("fbResourceDealerConvoTemplate", fbResourceDealerConvoTemplate)

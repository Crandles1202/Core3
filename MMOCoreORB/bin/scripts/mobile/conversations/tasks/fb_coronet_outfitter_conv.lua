-- fb_coronet_outfitter_conv.lua — Final Boss: Dace Harrol (Outfitter). intro -> "Show me what you've got." -> do_list.
fb_coronet_outfitterConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbCityShopConvoHandler",
	screens = {}
}
intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "Harrol. Fourteen years CorSec, now I sell to the people I used to stop. Armour, pistols, carbines and a stimpack for afterwards, nothing that needs a permit I'd have to check.",
	stopConversation = "false",
	options = {
		{"Show me what you've got.", "do_list"},
		{"Why did you leave CorSec?", "do_talk"},
		{"Not today.", "do_decline"},
	}
}
fb_coronet_outfitterConvoTemplate:addScreen(intro)
do_list = ConvoScreen:new {
	id = "do_list",
	customDialogText = "On the crates. Point, pay, and I never saw you.",
	stopConversation = "true",
	options = {}
}
fb_coronet_outfitterConvoTemplate:addScreen(do_list)
do_talk = ConvoScreen:new {
	id = "do_talk",
	customDialogText = "Came a week when they asked me to look the other way. I looked for the door instead.",
	stopConversation = "false",
	options = {
		{"Show me what you've got.", "do_list"},
		{"Not today.", "do_decline"},
	}
}
fb_coronet_outfitterConvoTemplate:addScreen(do_talk)
do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "Mind the docks.",
	stopConversation = "true",
	options = {}
}
fb_coronet_outfitterConvoTemplate:addScreen(do_decline)
addConversationTemplate("fb_coronet_outfitterConvoTemplate", fb_coronet_outfitterConvoTemplate)

-- fb_cantina_musician_conv.lua

fbCantinaMusicianConvoTemplate = ConvoTemplate:new {
	initialScreen = "intro",
	templateType = "Lua",
	luaClassHandler = "fbCantinaMusicianConvoHandler",
	screens = {}
}

intro = ConvoScreen:new {
	id = "intro",
	customDialogText = "*tuning a kloo horn* Got a request? A full set runs 500 credits: clears the battle fog, sharpens the focus, the works. If it's only the fog, I'll play you something short for nothing.",
	stopConversation = "false",
	options = {
		{"Listen to the set. (500 credits)", "do_listen"},
		{"Just clear my Battle Fatigue.",                                              "do_clear_bf"},
		{"Not right now.",                                                             "do_decline"},
	}
}
fbCantinaMusicianConvoTemplate:addScreen(intro)

do_listen = ConvoScreen:new {
	id = "do_listen",
	customDialogText = "*plays a slow, soothing tune* There. Mind clear, body humming. Come back when it wears thin.",
	stopConversation = "true",
	options = {}
}
fbCantinaMusicianConvoTemplate:addScreen(do_listen)

do_listen_no_credits = ConvoScreen:new {
	id = "do_listen_no_credits",
	customDialogText = "*lowers the horn* A set is 500 credits, friend, and you aren't carrying it. A bank terminal will help with that. I've played the fog out of your head, no charge.",
	stopConversation = "true",
	options = {}
}
fbCantinaMusicianConvoTemplate:addScreen(do_listen_no_credits)

do_clear_bf = ConvoScreen:new {
	id = "do_clear_bf",
	customDialogText = "A quick lullaby, then. Better?",
	stopConversation = "true",
	options = {}
}
fbCantinaMusicianConvoTemplate:addScreen(do_clear_bf)

do_decline = ConvoScreen:new {
	id = "do_decline",
	customDialogText = "Suit yourself. I'll be here.",
	stopConversation = "true",
	options = {}
}
fbCantinaMusicianConvoTemplate:addScreen(do_decline)

do_in_combat = ConvoScreen:new {
	id = "do_in_combat",
	customDialogText = "Take your fight outside, friend. The band only plays for peaceful patrons.",
	stopConversation = "true",
	options = {}
}
fbCantinaMusicianConvoTemplate:addScreen(do_in_combat)

addConversationTemplate("fbCantinaMusicianConvoTemplate", fbCantinaMusicianConvoTemplate)

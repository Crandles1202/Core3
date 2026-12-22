-- fb_guild_conv.lua — Final Boss 2.18: the Crafters' Guild clerks. They speak of trust and rank, never of numbers.
-- Screen ids member_<rank>, busy_<rank>, thanks_<rank> are picked by fbGuildConvoHandler.
fbGuildConvoTemplate = ConvoTemplate:new {
	initialScreen = "stranger",
	templateType = "Lua",
	luaClassHandler = "fbGuildConvoHandler",
	screens = {}
}

local function screen(id, text, options, stop)
	fbGuildConvoTemplate:addScreen(ConvoScreen:new {
		id = id,
		customDialogText = text,
		stopConversation = (stop or #options == 0) and "true" or "false",
		options = options,
	})
end

screen("stranger", "This is the Crafters' Guild. People send us their needs, and we send them to someone with good hands. Is that you?",
	{ { "I'd like to join.", "join" }, { "Just passing.", "bye" } })
screen("join", "Then your name goes in the book. Nobody trusts a new name much; that is what the work is for. Speak to me again when you want work.", {})
screen("not_yet", "Not yet. Learn the artisan's first lessons, then come back and we'll talk.", {})
screen("bye", "The book stays open.", {})

local greetings = {
	{ "Back again. Most trade work goes to journeymen. Show us your hands first.", "a new hand" },
	{ "Journeyman. Your name has been coming up, and kindly.", "Journeyman" },
	{ "Artisan. Some customers ask for your work by name now.", "Artisan" },
	{ "Master. It is an honour to have your name in our book.", "Master" },
}
local thanks = {
	"All in order. I'll pass them on, and I'll remember who made them.",
	"Good, clean work, Journeyman. They'll be pleased.",
	"As fine as I expected, Artisan.",
	"Master, I hardly need to look. Thank you.",
}

for rank, g in ipairs(greetings) do
	screen("member_" .. rank, g[1], {
		{ "What work is there?", "work" },
		{ "I have goods for you.", "hand_over" },
		{ "Show me the members' shelf.", "shelf" },
		{ "Nothing today.", "bye" },
	})
	screen("busy_" .. rank, g[1] .. " You still have a job open.", {
		{ "I have the goods.", "hand_over" },
		{ "Where was that headed?", "where" },
		{ "I can't fill that order.", "abandon" },
		{ "Show me the members' shelf.", "shelf" },
		{ "I'll be back.", "bye" },
	})
	screen("thanks_" .. rank, thanks[rank], { { "What else is there?", "work" }, { "Until next time.", "bye" } })
end

screen("work", "Here's the book. Pick your trade.", {}, true)
screen("shelf", "For members. Look, but mind the glass.", {}, true)
screen("where", "I've marked it for you.", {}, true)
screen("abandon", "It happens. Better said than left waiting.", {}, true)
screen("short", "That isn't the whole order, or not all of it is your own work. Bring me the lot, made by your hand.", {}, true)
screen("wrong_desk", "Those aren't owed here. I've marked the right desk for you.", {}, true)
screen("no_order", "You have nothing owing to us. Ask, and you will.", {}, true)

addConversationTemplate("fbGuildConvoTemplate", fbGuildConvoTemplate)

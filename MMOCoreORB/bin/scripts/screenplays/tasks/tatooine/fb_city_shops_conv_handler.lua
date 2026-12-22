-- fb_city_shops_conv_handler.lua — Final Boss: one handler for the Theed and Coronet keepers.
local ObjectManager = require("managers.object.object_manager")
fbCityShopConvoHandler = conv_handler:new {}
function fbCityShopConvoHandler:runScreenHandlers(pConvTemplate, pPlayer, pNpc, selectedOption, pConvScreen)
	local screen = LuaConversationScreen(pConvScreen)
	if screen:getScreenID() == "do_list" then
		FbCityShops:showList(pPlayer, FbCityShops:shopOf(pNpc))
	end
	return pConvScreen
end

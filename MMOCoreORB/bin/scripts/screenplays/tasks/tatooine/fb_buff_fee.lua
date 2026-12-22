-- fb_buff_fee.lua
-- The full buff package costs FB_BUFF_FEE cash, at the FB-21 medical droids and from the cantina dancer and musician
-- (their conversation handlers call fbPayForBuffs). Wound care, battle fatigue and droid travel stay free.
-- The price is also written out in the three conversation templates: change both.

FB_BUFF_FEE = 500

-- takes the fee from cash (never the bank) and returns true, or takes nothing and returns false
function fbPayForBuffs(pPlayer)
	if pPlayer == nil then return false end
	local creature = CreatureObject(pPlayer)
	if creature:getCashCredits() < FB_BUFF_FEE then return false end
	creature:subtractCashCredits(FB_BUFF_FEE)
	return true
end

#!/usr/bin/env bash
# The three Theed shops near arrival: outfitter in the hotel lobby, apothecary at the medcenter, gallery at the tent
# by the salon. Each keeper is spawned, placed and talks; the oracle buys through purchase(), the bot buys once
# through the real window, and a character with no medical training heals with the apothecary's Field Stimpack.
# covers: fb_city_shops fb_theed fb_stimpack_field naboo_theed
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib/city-shops.sh"

keeper theed_outfitter; OUT=$KEEPER
keeper theed_apothecary; APO=$KEEPER
keeper theed_gallery; GAL=$KEEPER
[ -n "$OUT" ] && [ -n "$APO" ] && [ -n "$GAL" ] || die "a Theed keeper is missing"
clear_of_furniture outfitter object/building/naboo/shared_hotel_naboo_theed.iff r4,0.0,8.0
clear_of_furniture apothecary object/building/naboo/shared_hospital_naboo.iff rooma,-4.0,-4.0

talk theed_outfitter "$OUT" "Tovan Merrik" "do something foolish"
talk theed_apothecary "$APO" "Ibbi Sarn" "holding their ribs"
talk theed_gallery "$GAL" "Corinne Vahl" "Governor likes"

# --- the oracle buys ----------------------------------------------------------------------------
bot_bg --wait 40
wait_online || die "$CHAR never came online"
lab "cashSet:$CHAR:100000" >/dev/null
buy theed_outfitter Padded_Chest_Plate 750; ARMOR=$BOUGHT
check_eq "outfitter_armour_is_shop_rung" "$(sed -n 's/.* kinetic=\([0-9]*\).*/\1/p' <<<"$ARMOR")" "15" "$ARMOR"
buy theed_gallery Waterfall 2300
buy theed_apothecary Field_Stimpack 50
check_ge "stimpack_in_inventory" "$(lab "inventory:$CHAR" | grep -c 'medicine/fb_stimpack_field')" 1
check_eq "not_on_the_shelf" "$(lab_kv "buyCity:$CHAR:theed_apothecary:Stimpack_E" result)" "bad_item"
lab "cashSet:$CHAR:10" >/dev/null
check_eq "refused_without_cash" "$(lab_kv "buyCity:$CHAR:theed_gallery:Necklace" result)" "no_credits"
lab "cashSet:$CHAR:100000" >/dev/null
wait "$BOT_PID"

window theed_outfitter "$OUT" "Tovan Merrik" "CDEF Pistol" 600 "try your luck"

# --- a non-medic uses the Field Stimpack ----------------------------------------------------------
bot_bg --wait 20
wait_online || die "$CHAR never came online"
lab "skillDrop:$CHAR:science_medic_novice" >/dev/null
check_eq "no_medical_training" "$(lab_kv "skillmod:$CHAR:healing_ability" healing_ability)" "0"
for p in health action mind; do lab "heal:$CHAR:$p:100000" >/dev/null; done
# take most of the pool, whatever it holds: a reused character may carry the medical droid's eight-hour buffs, and its
# regeneration then fills a small wound before the pack is used
MAX=$(lab "ham:$CHAR" 8 | sed -n 's/.* health=[0-9-]*\/\([0-9]*\).*/\1/p' | head -n1)
lab "inflict:$CHAR:health:$(( ${MAX:-600} * 7 / 10 ))" >/dev/null
wait "$BOT_PID"
bot --wait 2 --radial "$(lab_kv "findItem:$CHAR:fb_stimpack_field" oid)" 20 --wait 2
check "heal_message" "$(grep -aq 'You heal' "$BOTLOG" && echo 1 || echo 0)"
# the amount the server says the pack healed: a rise in the pool alone could be regeneration
HEALED=$(sed -n 's/.*You heal [^.]* for \([0-9]*\) health.*/\1/p' "$BOTLOG" | tail -n1)
check_ge "health_healed" "${HEALED:-0}" 80 "heal message says ${HEALED:-nothing}"

back_home
finish

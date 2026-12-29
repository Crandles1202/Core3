#!/usr/bin/env bash
# The three Mos Espa shops near arrival: outfitter in the starport foyer, speeder yard by the arrival plaza, galley in
# the cantina. Each keeper is spawned, placed and talks; the oracle buys through purchase(), the bot buys once through
# the real window.
# covers: fb_city_shops fb_mos_espa tatooine_mos_espa fb_vehicle_dealer fb_food_vendor
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib/city-shops.sh"

keeper mos_espa_outfitter; OUT=$KEEPER
keeper mos_espa_speeders; SPD=$KEEPER
keeper mos_espa_galley; GLY=$KEEPER
[ -n "$OUT" ] && [ -n "$SPD" ] && [ -n "$GLY" ] || die "a Mos Espa keeper is missing"
clear_of_furniture outfitter object/building/tatooine/shared_starport_tatooine.iff foyer4,12.0,66.0
clear_of_furniture galley object/building/tatooine/shared_cantina_tatooine.iff cantina,21.0,0.0

talk mos_espa_outfitter "$OUT" "Rusk Adair" "other cousin"
talk mos_espa_speeders "$SPD" "Pell Ondry" "came second"
talk mos_espa_galley "$GLY" "Zeda Quorl" "Forty courses"

bot_bg --wait 40
wait_online || die "$CHAR never came online"
lab "cashSet:$CHAR:100000" >/dev/null
buy mos_espa_outfitter Bone_Chest_Plate 750; ARMOR=$BOUGHT
check_eq "outfitter_armour_is_shop_rung" "$(sed -n 's/.* energy=\([0-9]*\).*/\1/p' <<<"$ARMOR")" "20" "$ARMOR"
buy mos_espa_outfitter CDEF_Carbine 1200
buy mos_espa_outfitter Field_Stimpack 50
buy mos_espa_speeders Speederbike 6000
check_ge "speeder_deed_in_inventory" "$(lab "inventory:$CHAR" | grep -c 'vehicle_deed/speederbike_deed')" 1
buy mos_espa_galley Scrimpi 500; MEAL=$BOUGHT
USES=$(sed -n 's/.*[[:space:]]uses=\([-0-9]*\).*/\1/p' <<<"$MEAL"); WANT=$(sed -n 's/.*[[:space:]]wanted=\([-0-9]*\).*/\1/p' <<<"$MEAL")
check_eq "meal_has_the_chefs_helpings" "${USES:-x}" "${WANT:-y}" "$MEAL"
wait "$BOT_PID"

window mos_espa_galley "$GLY" "Zeda Quorl" "Jawa Beer" 300 "this crowd runs"

back_home
finish

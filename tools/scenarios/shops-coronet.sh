#!/usr/bin/env bash
# The three Coronet shops near arrival: outfitter in the starport foyer, speeder yard outside the garage, galley in
# the cantina. Each keeper is spawned, placed and talks; the oracle buys through purchase() (the speeder yard sells
# Rook Valdane's deeds, the galley the chef's own numbers) and the bot buys once through the real window.
# covers: fb_city_shops fb_coronet corellia_coronet fb_vehicle_dealer fb_food_vendor
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib/city-shops.sh"

keeper coronet_outfitter; OUT=$KEEPER
keeper coronet_speeders; SPD=$KEEPER
keeper coronet_galley; GLY=$KEEPER
[ -n "$OUT" ] && [ -n "$SPD" ] && [ -n "$GLY" ] || die "a Coronet keeper is missing"
clear_of_furniture outfitter object/building/corellia/shared_starport_corellia.iff foyer4,12.0,66.0
clear_of_furniture galley object/building/corellia/shared_cantina_corellia.iff cantina,21.0,0.0

talk coronet_outfitter "$OUT" "Harrol" "looked for the door"
talk coronet_speeders "$SPD" "Milo Tannick" "put the arch up"
talk coronet_galley "$GLY" "Bram Oste" "Lady Vesh"

bot_bg --wait 40
wait_online || die "$CHAR never came online"
lab "cashSet:$CHAR:100000" >/dev/null
buy coronet_outfitter Bone_Chest_Plate 750; ARMOR=$BOUGHT
check_eq "outfitter_armour_is_shop_rung" "$(sed -n 's/.* energy=\([0-9]*\).*/\1/p' <<<"$ARMOR")" "20" "$ARMOR"
buy coronet_outfitter Field_Stimpack 50
check_ge "stimpack_in_inventory" "$(lab "inventory:$CHAR" | grep -c 'medicine/fb_stimpack_field')" 1
buy coronet_speeders Speederbike 6000
check_ge "speeder_deed_in_inventory" "$(lab "inventory:$CHAR" | grep -c 'vehicle_deed/speederbike_deed')" 1
buy coronet_galley Synthsteak 500; MEAL=$BOUGHT
USES=$(sed -n 's/.*[[:space:]]uses=\([-0-9]*\).*/\1/p' <<<"$MEAL"); WANT=$(sed -n 's/.*[[:space:]]wanted=\([-0-9]*\).*/\1/p' <<<"$MEAL")
check_eq "meal_has_the_chefs_helpings" "${USES:-x}" "${WANT:-y}" "$MEAL"
check_eq "not_in_the_galley" "$(lab_kv "buyCity:$CHAR:coronet_galley:Ahrisa" result)" "bad_item"
wait "$BOT_PID"

window coronet_galley "$GLY" "Bram Oste" "Caf" 300 "good pot"

back_home
finish

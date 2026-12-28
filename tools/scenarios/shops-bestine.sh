#!/usr/bin/env bash
# The three Bestine shops near arrival: outfitter in the starport foyer, apothecary in the medcenter, galley in the
# large cantina. Each keeper is spawned, placed and talks; the oracle buys through purchase(), the bot buys once through
# the real window. The living-world cantina (patrons and news droid) sits in the same room.
# covers: fb_city_shops fb_bestine tatooine_bestine fb_food_vendor
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib/city-shops.sh"

keeper bestine_outfitter; OUT=$KEEPER
keeper bestine_apothecary; APO=$KEEPER
keeper bestine_galley; GLY=$KEEPER
[ -n "$OUT" ] && [ -n "$APO" ] && [ -n "$GLY" ] || die "a Bestine keeper is missing"
clear_of_furniture outfitter object/building/tatooine/shared_starport_tatooine.iff foyer4,12.0,66.0
clear_of_furniture apothecary object/building/tatooine/shared_hospital_tatooine_s02.iff mainroom,8.0,0.0
clear_of_furniture galley object/building/tatooine/shared_cantina_tatooine.iff cantina,21.0,0.0

talk bestine_outfitter "$OUT" "Harl Obrin" "count the rifles twice"
talk bestine_apothecary "$APO" "Sefa Lorn" "who was bleeding"
talk bestine_galley "$GLY" "Garvin Teel" "one pot"

bot_bg --wait 40
wait_online || die "$CHAR never came online"
lab "cashSet:$CHAR:100000" >/dev/null
buy bestine_outfitter Padded_Chest_Plate 750; ARMOR=$BOUGHT
check_eq "outfitter_armour_is_shop_rung" "$(sed -n 's/.* kinetic=\([0-9]*\).*/\1/p' <<<"$ARMOR")" "15" "$ARMOR"
buy bestine_outfitter CDEF_Rifle 1500
buy bestine_apothecary Field_Stimpack 50
check_ge "stimpack_in_inventory" "$(lab "inventory:$CHAR" | grep -c 'medicine/fb_stimpack_field')" 1
buy bestine_apothecary Health_A 150
buy bestine_galley Veghash 500; MEAL=$BOUGHT
USES=$(sed -n 's/.*[[:space:]]uses=\([-0-9]*\).*/\1/p' <<<"$MEAL"); WANT=$(sed -n 's/.*[[:space:]]wanted=\([-0-9]*\).*/\1/p' <<<"$MEAL")
check_eq "meal_has_the_chefs_helpings" "${USES:-x}" "${WANT:-y}" "$MEAL"
check_eq "not_in_the_galley" "$(lab_kv "buyCity:$CHAR:bestine_galley:Ahrisa" result)" "bad_item"
wait "$BOT_PID"

window bestine_galley "$GLY" "Garvin Teel" "Gralinyn Juice" 300 "Ration hour"

back_home
finish

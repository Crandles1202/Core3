#!/usr/bin/env bash
# The two Anchorhead shops: the general store in a house living room and the speeder yard by the shuttle. Each keeper
# is spawned, placed and talks; the oracle buys through purchase(), the bot buys once through the real window.
# covers: fb_city_shops fb_anchorhead tatooine_anchorhead fb_vehicle_dealer
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib/city-shops.sh"

keeper anchorhead_store; OUT=$KEEPER
keeper anchorhead_speeders; SPD=$KEEPER
[ -n "$OUT" ] && [ -n "$SPD" ] || die "an Anchorhead keeper is missing"

talk anchorhead_store "$OUT" "Jonas Rell" "Vaporators quit paying"
talk anchorhead_speeders "$SPD" "Tavi Vessik" "want off the farm"

bot_bg --wait 40
wait_online || die "$CHAR never came online"
lab "cashSet:$CHAR:100000" >/dev/null
buy anchorhead_store Padded_Chest_Plate 750; ARMOR=$BOUGHT
check_eq "outfitter_armour_is_shop_rung" "$(sed -n 's/.* kinetic=\([0-9]*\).*/\1/p' <<<"$ARMOR")" "15" "$ARMOR"
check_eq "no_arm_pieces" "$(lab_kv "buyCity:$CHAR:anchorhead_store:Bicep" result)" "bad_item"
buy anchorhead_store CDEF_Carbine 1200
buy anchorhead_store Field_Stimpack 50
buy anchorhead_speeders Speederbike 6000
check_ge "speeder_deed_in_inventory" "$(lab "inventory:$CHAR" | grep -c 'vehicle_deed/speederbike_deed')" 1
wait "$BOT_PID"

window anchorhead_store "$OUT" "Jonas Rell" "CDEF Pistol" 600 "behind the couch"

back_home
finish

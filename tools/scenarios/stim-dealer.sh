#!/usr/bin/env bash
# Vex Renn (Mos Eisley Trade Hall) sells the Field Stimpack: the bot buys one through the real conversation and the two
# server windows; the oracle reads the cash and the inventory.
# covers: fb_stim_dealer fb_stimpack_field
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

OID=$(lab "findNpc:fb_stim_dealer" | grep -a '^INFO npc ' | head -1 | sed -n 's/.*[[:space:]]oid=\([0-9]*\).*/\1/p')
check "vex_spawned" "$( [ -n "$OID" ] && echo 1 || echo 0 )" "oid=$OID"
[ -n "$OID" ] || die "no stim dealer"

bot_bg --wait 15
wait_online || die "$CHAR never came online"
lab "gotoNpc:$CHAR:$OID" >/dev/null
lab "cashSet:$CHAR:1000" >/dev/null
CASH0=$(lab_kv "cash:$CHAR" cash)
BEFORE=$(lab "inventory:$CHAR" | grep -c 'medicine/fb_stimpack_field')
wait "$BOT_PID"

bot --wait 10 --converse "$OID" --options 0 --wait 1 \
    --sui "Stimpacks" --sui-match "Medical Supply" \
    --sui "Field Stimpack" --sui-match "Stimpacks" --wait 2
check_eq "windows_answered" "$(bot_action_count sui ok)" "2" "$(bot_action_count sui failed) sui actions failed"
check_eq "price_deducted" "$(( CASH0 - $(lab_kv "cash:$CHAR" cash) ))" "50"
check_eq "stimpack_in_inventory" "$(( $(lab "inventory:$CHAR" | grep -c 'medicine/fb_stimpack_field') - BEFORE ))" "1"
finish

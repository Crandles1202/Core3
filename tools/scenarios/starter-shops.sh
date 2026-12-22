#!/usr/bin/env bash
# FB-72 / FB-44 stock: a server without Core3.FullShopStock sells starter gear only; the test servers sell everything.
# The setting is read at run time, so both lists are driven here by the lab (buyDroid walks the same purchase path as the
# window, with the row the window would send). Not covered: the window itself in starter mode (needs a server with the
# setting off). Also: Major Tarkus (Imperial Armorer) stands only on a full-stock server and nothing points players to him;
# the old food seller Klee is gone.
# covers: fb_armory_droid fb_armor_droid fb_imperial_armorer fb_cantina_manager fb_cantina_dancer DirectorManager
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

W=$(lab "shopStock:armory:starter" 20)
check_eq "test_server_reads_full" "$(sed -n 's/.* server=\([a-z]*\).*/\1/p' <<<"$W" | head -n1)" "full"
check_eq "starter_weapons_listed" "$(grep -c '^INFO shopItem' <<<"$W")" "7"
check_eq "starter_weapons_no_lightsaber" "$(grep -c 'lightsaber\|/heavy/' <<<"$W")" "0"
A=$(lab "shopStock:armor:starter" 20)
check_eq "starter_armor_listed" "$(grep -c '^INFO shopItem' <<<"$A")" "19"
check_eq "starter_armor_only_padded_and_bone" "$(grep '^INFO shopItem' <<<"$A" | grep -vc '/armor/padded/\|/armor/bone/')" "0"
F=$(lab "shopStock:armory:full" 30)
check_ge "full_list_keeps_lightsabers" "$(grep -c 'lightsaber' <<<"$F")" 16

check_eq "armorer_nowhere_without_full_stock" "$(lab_kv "armorerSpawns:starter" count)" "0"
check_eq "armorer_on_the_test_server" "$(lab "npc:fb_imperial_armorer" | grep -c '^INFO npc ')" "1"
# nobody sends players to him: no line outside his own files names him (the lab's own files aside)
check_eq "nothing_points_to_the_armorer" "$(grep -rliE 'tarkus|imperial armorer' "$REPO/MMOCoreORB/bin/scripts/screenplays" "$REPO/MMOCoreORB/bin/scripts/mobile/conversations" "$REPO/MMOCoreORB/bin/scripts/custom_scripts" "$REPO/tre-src" | grep -vc 'fb_imperial_armorer\|fb_lab_')" "0"
check_eq "klee_not_spawned" "$(lab "npc:fb_cantina_manager" | grep -c '^INFO npc ')" "0"

bot_bg --wait 25
wait_online || die "$CHAR never came online"
lab "cashSet:$CHAR:100000" >/dev/null
CASH0=$(lab_kv "cash:$CHAR" cash)
KNIVES0=$(lab "inventory:$CHAR" | grep -c 'knife_stone\.iff')
SABERS0=$(lab "inventory:$CHAR" | grep -c 'lightsaber')
# starter window: row 0 is the first item (the stone knife), not "buy one of each"
lab "buyDroid:$CHAR:armory:starter:1:0" >/dev/null
check_eq "starter_row0_is_one_knife" "$(( $(lab "inventory:$CHAR" | grep -c 'knife_stone\.iff') - KNIVES0 ))" "1"
CASH1=$(lab_kv "cash:$CHAR" cash)
check_eq "starter_knife_price" "$(( CASH0 - CASH1 ))" "500" "cash $CASH0 -> $CASH1"
# rows past the starter rack buy nothing (a forged row must not reach the full list)
lab "buyDroid:$CHAR:armory:starter:1:5" >/dev/null
lab "buyDroid:$CHAR:armory:starter:9:0" >/dev/null
lab "buyDroid:$CHAR:armor:starter:3:1" >/dev/null
check_eq "forged_rows_cost_nothing" "$(lab_kv "cash:$CHAR" cash)" "$CASH1"
check_eq "no_lightsaber_appeared" "$(lab "inventory:$CHAR" | grep -c 'lightsaber')" "$SABERS0"
wait "$BOT_PID"
finish

#!/usr/bin/env bash
# Final Boss 2.13 / 2.14: the vehicle dealer and the raw resource dealer in the Trade Hall. The bot talks to each;
# the oracle buys a speederbike deed and stacks of the dealer's house stock (stats, no planet, same stock twice) through the public purchase()
# (SUI cannot be driven by the bot) and checks the cash and the inventory.
# covers: fb_vehicle_dealer fb_resource_dealer mos_eisley_trade_hall givePlayerResourceNamed createStockResourceSpawn ResourceSpawner
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

npc_oid() { lab "npc:$1" | grep '^INFO npc ' | head -1 | sed -n 's/.*[[:space:]]oid=\([0-9]*\).*/\1/p'; }
VOID=$(npc_oid fb_vehicle_dealer); ROID=$(npc_oid fb_resource_dealer)
check "vehicle_dealer_spawned" "$( [ -n "$VOID" ] && echo 1 || echo 0 )" "oid=$VOID"
check "resource_dealer_spawned" "$( [ -n "$ROID" ] && echo 1 || echo 0 )" "oid=$ROID"
[ -n "$VOID" ] && [ -n "$ROID" ] || die "a dealer is missing"

CAT=$(lab "resourceDealer" 60)
FAMILIES=$(printf '%s\n' "$CAT" | sed -n 's/.*families=\([0-9]*\).*/\1/p' | head -n1)
TYPES=$(printf '%s\n' "$CAT" | sed -n 's/.*resourceDealer families=[0-9]* types=\([0-9]*\).*/\1/p' | head -n1)
FIRST=$(printf '%s\n' "$CAT" | grep '^INFO resourceFamily' | head -n1 | sed -n 's/.*name=\([^ ]*\) types=.*/\1/p')   # underscores: a console argument carries no spaces
SECOND=$(printf '%s\n' "$CAT" | grep '^INFO resourceFamily' | tail -n1 | sed -n 's/.* first=\([^ ]*\).*/\1/p')      # a type name
QUALITY=$(printf '%s\n' "$CAT" | sed -n 's/.* quality=\([0-9]*\).*/\1/p' | head -n1)
check_eq "house_stock_quality" "${QUALITY:-x}" "60"
check_ge "catalogue_has_families" "${FAMILIES:-0}" 5 "$FAMILIES families, first '$FIRST'"
check_ge "catalogue_has_every_kind" "${TYPES:-0}" 300 "$TYPES kinds of resource"

bot_bg --wait 15
wait_online || die "$CHAR never came online"
lab "gotoNpc:$CHAR:$VOID" >/dev/null
wait "$BOT_PID"
bot --wait 2 --converse "$VOID" --options 1 --wait 1     # option 1 = "What should I ride?"
check_eq "vehicle_converse_exit_0" "$?" "0"
check "vehicle_greeting" "$(grep -aqi 'Rook Valdane' "$BOTLOG" && echo 1 || echo 0)"
check "vehicle_explain_reached" "$(grep -aqi 'family landspeeder' "$BOTLOG" && echo 1 || echo 0)"

bot_bg --wait 15
wait_online || die "$CHAR never came back online"
lab "gotoNpc:$CHAR:$ROID" >/dev/null
wait "$BOT_PID"
bot --wait 2 --converse "$ROID" --options 1 --wait 1     # option 1 = "How does this work?"
check_eq "resource_converse_exit_0" "$?" "0"
check "resource_greeting" "$(grep -aqi 'Mehra Tulk' "$BOTLOG" && echo 1 || echo 0)"
check "resource_explain_reached" "$(grep -aqi 'survey crews' "$BOTLOG" && echo 1 || echo 0)"

bot_bg --wait 25
wait_online || die "$CHAR never came back online"
lab "cashSet:$CHAR:200000" >/dev/null   # a reused lab character may carry an earlier run's pocket money
CASH0=$(lab_kv "cash:$CHAR" cash)
check_eq "speederbike_bought" "$(lab_kv "buyVehicle:$CHAR:Speederbike" result)" "ok"
check_ge "speederbike_deed_in_inventory" "$(lab "inventory:$CHAR" | grep -c 'vehicle_deed/speederbike_deed')" 1
CASH1=$(lab_kv "cash:$CHAR" cash)
check_eq "vehicle_price_deducted" "$(( CASH0 - CASH1 ))" "6000" "cash $CASH0 -> $CASH1"
check_eq "jetpack_refused_without_cash" "$(lab "cashSet:$CHAR:1000" >/dev/null; lab_kv "buyVehicle:$CHAR:Jetpack" result)" "no_credits"
lab "cashSet:$CHAR:$CASH1" >/dev/null
name_of() { sed -n 's/.*INFO buyResource result=ok name=\([^ ]*\).*/\1/p' <<<"$1" | head -n1; }
stock_is_house() {   # <label> <spawn>: every stat at the house quality, on no planet, out of shift
	local s; s=$(lab "resourceStock:$2" | grep '^INFO resourceStock' | head -n1)
	check_eq "$1_stats_wrong" "$(sed -n 's/.* wrong=\([0-9]*\).*/\1/p' <<<"$s")" "0" "$s"
	check_ge "$1_has_stats" "$(sed -n 's/.* stats=\([0-9]*\).*/\1/p' <<<"$s")" 1
	check_eq "$1_on_no_planet" "$(sed -n 's/.* planets=\([0-9]*\).*/\1/p' <<<"$s")" "0" "$s"
	check_eq "$1_out_of_shift" "$(sed -n 's/.* inShift=\([01]\).*/\1/p' <<<"$s")" "0"
}
B=$(lab "buyResource:$CHAR:$FIRST:5000" 60)
SPAWN=$(name_of "$B")
check_eq "resource_bought" "$(sed -n 's/.*result=\([a-z_]*\).*/\1/p' <<<"$B" | head -n1)" "ok" "$B"
check_ge "resource_stack_in_inventory" "$(lab "inventory:$CHAR" | grep -c -F "${SPAWN:-none}")" 1 "stack of $SPAWN"
stock_is_house first "$SPAWN"
CASH2=$(lab_kv "cash:$CHAR" cash)
check_eq "resource_price_deducted" "$(( CASH1 - CASH2 ))" "5000" "cash $CASH1 -> $CASH2"
check_eq "same_stock_next_time" "$(name_of "$(lab "buyResource:$CHAR:$FIRST:1000" 60)")" "$SPAWN"
C=$(lab "buyResource:$CHAR:$SECOND:1000" 60)
SPAWN2=$(name_of "$C")
check_eq "second_kind_bought" "$(sed -n 's/.*result=\([a-z_]*\).*/\1/p' <<<"$C" | head -n1)" "ok" "$C"
stock_is_house second "$SPAWN2"
check_eq "unknown_resource_refused" "$(lab_kv "buyResource:$CHAR:no_such_spawn_xyz:1000" result)" "bad_item"
wait "$BOT_PID"
finish

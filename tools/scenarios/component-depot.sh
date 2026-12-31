#!/usr/bin/env bash
# Final Boss 2.15: the component depot sells every crafting component. The bot talks to BX-4; the oracle reads the
# generated catalogue, buys a rolled part (real stats through createLoot) and a raw one (the bare template) and checks
# the cash and the inventory. No shelf sells a way to a red crystal (red grows only on Dathomir).
# covers: fb_component_depot components_gen fb_crystals mos_eisley_trade_hall
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

OID=$(lab "npc:fb_component_depot" | grep '^INFO npc ' | head -1 | sed -n 's/.*[[:space:]]oid=\([0-9]*\).*/\1/p')
check "depot_spawned" "$( [ -n "$OID" ] && echo 1 || echo 0 )" "oid=$OID"
[ -n "$OID" ] || die "no depot keeper"
CAT=$(lab "componentDepot" 30)
ROWS=$(sed -n 's/.*INFO componentDepot categories=[0-9]* rows=\([0-9]*\).*/\1/p' <<<"$CAT" | head -n1)
ROLLED=$(sed -n 's/.*rolled=\([0-9]*\) raw=.*/\1/p' <<<"$CAT" | head -n1)
check_ge "catalogue_rows" "${ROWS:-0}" 400 "$ROWS rows, $ROLLED rolled"
check_ge "catalogue_rolled_parts" "${ROLLED:-0}" 120

bot_bg --wait 15
wait_online || die "$CHAR never came online"
GOTO=$(lab "gotoNpc:$CHAR:$OID")   # a talk from out of sight is refused silently: say which it was
check "keeper_in_sight" "$(grep -q ' los=true ' <<<"$GOTO" && echo 1 || echo 0)" "$GOTO"
wait "$BOT_PID"
bot --wait 2 --converse "$OID" --options 1 --wait 1     # option 1 = rolled vs raw
check_eq "converse_exit_0" "$?" "0"
check "greeting" "$(grep -aqi 'component depot' "$BOTLOG" && echo 1 || echo 0)"
check "explain_reached" "$(grep -aqi 'bare component' "$BOTLOG" && echo 1 || echo 0)"

bot_bg --wait 45
wait_online || die "$CHAR never came back online"
lab "cashSet:$CHAR:200000" >/dev/null
CASH0=$(lab_kv "cash:$CHAR" cash)
R=$(lab "buyComponent:$CHAR:Projectile Pistol Barrel")   # an exact game name (the shelves use the string tables)
check_eq "rolled_part_bought" "$(sed -n 's/.*result=\([a-z_]*\).*/\1/p' <<<"$R" | head -n1)" "ok" "$R"
check_eq "rolled_part_is_rolled" "$(sed -n 's/.*kind=\([a-z]*\).*/\1/p' <<<"$R" | head -n1)" "rolled"
check_ge "rolled_part_in_inventory" "$(lab "inventory:$CHAR" | grep -c 'component/weapon/projectile_pistol_barrel')" 1
R=$(lab "buyComponent:$CHAR:Droid parts (raw):1")
[ -n "$R" ] || true
RAWKEY=$(lab "componentDepot" 30 | grep '^INFO depotCategory name=Droid_parts_(raw)' | sed -n 's/.*first=\([^ ]*\).*/\1/p' | tr '_' ' ')
R=$(lab "buyComponent:$CHAR:$RAWKEY")
check_eq "raw_part_bought" "$(sed -n 's/.*result=\([a-z_]*\).*/\1/p' <<<"$R" | head -n1)" "ok" "$R"
check_eq "raw_part_is_raw" "$(sed -n 's/.*kind=\([a-z]*\).*/\1/p' <<<"$R" | head -n1)" "raw"
check_ge "raw_part_in_inventory" "$(lab "inventory:$CHAR" | grep -c 'component/droid/')" 1
CASH1=$(lab_kv "cash:$CHAR" cash)
check_eq "prices_deducted" "$(( CASH0 - CASH1 ))" "$(( 2000 + 500 ))" "cash $CASH0 -> $CASH1"
check_eq "unknown_part_refused" "$(lab_kv "buyComponent:$CHAR:no_such_part_xyz" result)" "bad_item"
# red grows only on Dathomir: no bare saber module on the shelves, and the colour crystal is the depot's own, capped to 2..11
CATLUA="$REPO/MMOCoreORB/bin/scripts/screenplays/tasks/tatooine/fb_component_depot_catalogue.lua"
ITEMLUA="$REPO/MMOCoreORB/bin/scripts/custom_scripts/loot/items/fb_crystals.lua"
check_eq "no_bare_saber_modules" "$(grep -cE 'lightsaber_(lance_)?module_[a-z_]*\.iff", price' "$CATLUA")" "0"
check_eq "no_stock_colour_crystal" "$(grep -c 'loot = "force_color_crystal"' "$CATLUA")" "0"
check_eq "colour_crystal_has_no_red" "$(sed -n '/^fb_depot_color_crystal = {/,/^}/p' "$ITEMLUA" | grep -c '{"color",2,11,0}')" "1"
check_eq "crystal_pack_still_sold" "$(grep -c 'lightsaber_refined_crystal_pack.iff' "$CATLUA")" "1"
check_eq "bare_module_refused" "$(lab_kv "buyComponent:$CHAR:Force Crystal" result)" "bad_item"
R=$(lab "buyComponent:$CHAR:Force Color Crystal")   # proves the server knows the depot's item
check_eq "colour_crystal_bought" "$(sed -n 's/.*result=\([a-z_]*\).*/\1/p' <<<"$R" | head -n1)" "ok" "$R"
lab "takeItems:$CHAR:lightsaber_module" >/dev/null       # a crystal in the bag counts for attunement in later scenarios
wait "$BOT_PID"
finish

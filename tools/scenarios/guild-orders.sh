#!/usr/bin/env bash
# Final Boss 2.18: the Crafters' Guild. Three clerks stand at their desks; a member takes an order, hands it in at
# another desk and is paid once; shop goods and the wrong desk are refused; experience is a final amount and what
# does not fit under the cap is held; the shelf opens by rank. The bot cannot craft: guildMake stands in for the
# crafting session's "hand made" stamp (the real stamp needs a play-test).
# covers: fb_guild guild_gen mos_eisley_trade_hall CraftingSessionImplementation
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

kv() { sed -n "s/.*[[:space:]]$2=\([^[:space:]]*\).*/\1/p" <<<"$1" | head -n1; }

check "clerk_never_says_deed" "$(grep -q 'name = "Deed for' "$REPO/MMOCoreORB/bin/scripts/screenplays/tasks/tatooine/fb_guild_catalogue.lua" && echo 0 || echo 1)"
check "order_list_up_to_date" "$(PYTHONDONTWRITEBYTECODE=1 "$REPO/tools/guild_gen.py" --check >/dev/null 2>&1 && echo 1 || echo 0)"
for k in mos_eisley theed coronet; do
	check_ge "clerk_${k}_spawned" "$(lab "npc:fb_guild_clerk_$k" | grep -ac '^INFO npc ')" 1
done
for planet in tatooine naboo corellia; do
	FURN=$("$REPO/tools/lotsurvey" check "object/building/$planet/shared_guild_commerce_${planet}_style_01.iff" --spot mainroom,0,-3 2>&1)
	check_eq "clerk_spot_clear_$planet" "$(sed -n 's/.*summary spots=1 fail=\([0-9]*\).*/\1/p' <<<"$FURN")" "0"
done

bot_bg --wait 120
wait_online || die "$CHAR never came online"
lab "guildReset:$CHAR" >/dev/null
lab "skillDrop:$CHAR:crafting_artisan_novice" >/dev/null
if [ "$(lab_kv "hasSkill:$CHAR:crafting_artisan_novice" has)" != "true" ]; then
	check_eq "join_needs_artisan" "$(lab_kv "guildJoin:$CHAR" result)" "no_skill"
fi
lab "skill:$CHAR:crafting_artisan_novice" >/dev/null
check_eq "join" "$(lab_kv "guildJoin:$CHAR" result)" "ok"
lab "xpSet:$CHAR:crafting_general:0" >/dev/null

OFFER=$(lab "guildOffer:$CHAR:mos_eisley:general:knife_survival")
check_eq "order_taken" "$(kv "$OFFER" result)" "ok" "$OFFER"
DEST=$(kv "$OFFER" dest)
check "delivery_is_elsewhere" "$( [ "$DEST" = theed ] || [ "$DEST" = coronet ] && echo 1 || echo 0 )" "dest=$DEST"
check_eq "one_order_at_a_time" "$(lab_kv "guildOffer:$CHAR:mos_eisley:general" result)" "busy"
check_eq "wrong_desk_refused" "$(lab_kv "guildDeliver:$CHAR:mos_eisley" result)" "wrong_desk"
lab "guildMake:$CHAR:2:shop" >/dev/null
check_eq "shop_goods_refused" "$(lab_kv "guildDeliver:$CHAR:$DEST" result)" "short"

CASH0=$(lab_kv "cash:$CHAR" cash)
lab "guildMake:$CHAR:2" >/dev/null
DONE=$(lab "guildDeliver:$CHAR:$DEST")
check_eq "delivered" "$(kv "$DONE" result)" "ok" "$DONE"
check_eq "standing_10" "$(kv "$DONE" standing)" "10"
XP=$(lab_kv "xp:$CHAR:crafting_general" amount); HELD=$(kv "$DONE" held_general)
check_eq "xp_is_a_final_amount" "$(( XP + HELD ))" "2000" "paid $XP + held $HELD (no crafting rate on top)"
check_eq "credits_300" "$(( $(lab_kv "cash:$CHAR" cash) - CASH0 ))" "300"
check_eq "paid_once" "$(lab_kv "guildDeliver:$CHAR:$DEST" result)" "no_order"

# a large award against the cap: nothing is lost, and no new order of that kind until it is paid
lab "skill:$CHAR:crafting_artisan_engineering_01" >/dev/null
lab "skill:$CHAR:crafting_artisan_engineering_02" >/dev/null
lab "guildReset:$CHAR" >/dev/null; lab "guildJoin:$CHAR" >/dev/null; lab "guildStanding:$CHAR:50" >/dev/null
lab "xpSet:$CHAR:crafting_general:0" >/dev/null
check_eq "journeyman_order" "$(lab_kv "guildOffer:$CHAR:theed:general:staff_reinforced" result)" "ok"
DEST=$(lab_kv "guild:$CHAR" dest)
lab "guildMake:$CHAR:4" >/dev/null
DONE=$(lab "guildDeliver:$CHAR:$DEST")
check_eq "journeyman_delivered" "$(kv "$DONE" result)" "ok" "$DONE"
XP=$(lab_kv "xp:$CHAR:crafting_general" amount); HELD=$(kv "$DONE" held_general)
check_eq "large_award_not_lost" "$(( XP + HELD ))" "15000" "paid $XP + held $HELD"
check_gt "some_is_held" "$HELD" 0
check_eq "no_new_order_while_owed" "$(lab_kv "guildOffer:$CHAR:$DEST:general" result)" "owed"
lab "xpSet:$CHAR:crafting_general:0" >/dev/null
SETTLE=$(lab "guildSettle:$CHAR")
check_eq "held_paid_later" "$(( $(lab_kv "xp:$CHAR:crafting_general" amount) + $(kv "$SETTLE" held_general) ))" "$HELD"

# the shelf
lab "cashSet:$CHAR:100000" >/dev/null
lab "guildStanding:$CHAR:0" >/dev/null
check_eq "shelf_locked_by_rank" "$(lab_kv "guildBuy:$CHAR:Krayt" result)" "rank"
check_eq "member_buys_a_tool" "$(lab_kv "guildBuy:$CHAR:Generic" result)" "ok"
lab "guildStanding:$CHAR:50" >/dev/null
check_eq "journeyman_buys_a_poster" "$(lab_kv "guildBuy:$CHAR:Turret" result)" "ok"
lab "guildStanding:$CHAR:500" >/dev/null
BUY=$(lab_kv "guildBuy:$CHAR:Krayt" result)
check "master_learns_the_schematic" "$( [ "$BUY" = ok ] || [ "$BUY" = known ] && echo 1 || echo 0 )" "$BUY"
check_eq "schematic_known" "$(lab_kv "hasSchematic:$CHAR:object/draft_schematic/furniture/bestine/painting_bestine_krayt_skeleton.iff" has)" "1"

lab "guildStanding:$CHAR:0" >/dev/null
CLERK=$(lab "npc:fb_guild_clerk_mos_eisley" | grep '^INFO npc ' | head -1 | sed -n 's/.*[[:space:]]oid=\([0-9]*\).*/\1/p')
lab "gotoNpc:$CHAR:$CLERK" >/dev/null
wait "$BOT_PID"
bot --wait 2 --converse "$CLERK" --options 3 --wait 1     # option 3 = "Nothing today."
check_eq "clerk_converse_exit_0" "$?" "0"
check "clerk_greets_a_member" "$(grep -aqi 'Show us your hands first' "$BOTLOG" && echo 1 || echo 0)"

bot_bg --wait 20
wait_online || die "$CHAR never came back online"
lab "guildReset:$CHAR" >/dev/null
for s in engineering_02 engineering_01 novice; do lab "skillDrop:$CHAR:crafting_artisan_$s" >/dev/null; done
wait "$BOT_PID"
finish

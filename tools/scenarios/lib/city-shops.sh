# Shared steps of shops-theed / shops-coronet (sourced after lib.sh).

# keeper <shop> → sets KEEPER to its oid (also checks it spawned, is placed sanely, and — indoors — stands clear of furniture)
keeper() {
	local shop=$1 line oid pl
	line=$(lab "findNpc:fb_$shop" | grep -a '^INFO npc ' | head -1)
	oid=$(sed -n 's/.*[[:space:]]oid=\([0-9]*\).*/\1/p' <<<"$line")
	check "${shop}_spawned" "$( [ -n "$oid" ] && echo 1 || echo 0 )" "$line"
	pl=$(lab "placement:fb_$shop" | grep -a 'INFO placement summary')
	check_eq "${shop}_placement_clean" "$(sed -n 's/.*fail=\([0-9]*\) warn=.*/\1/p' <<<"$pl")" "0" "$pl"
	KEEPER=$oid
}

# clear_of_furniture <name> <building template> <room,x,y>   (furniture is client-only: the server cannot see it)
clear_of_furniture() {
	local out; out=$("$REPO/tools/lotsurvey" check "$2" --spot "$3" 2>&1)
	check_eq "$1_not_in_the_furniture" "$(sed -n 's/.*summary spots=1 fail=\([0-9]*\).*/\1/p' <<<"$out")" "0" "$(tr '\n' ' ' <<<"$out")"
}

# talk <shop> <oid> <greeting word> <answer word>  : log in beside the keeper, ask the question
talk() {
	bot_bg --wait 15
	wait_online || die "$CHAR never came online"
	lab "gotoNpc:$CHAR:$2" >/dev/null
	wait "$BOT_PID"
	bot --wait 10 --converse "$2" --options 1 --wait 1
	check_eq "$1_converse_ok" "$(bot_action_status converse)" "ok" "status: $(bot_action_status converse)"
	check "$1_greets_by_name" "$(grep -aq "$3" "$BOTLOG" && echo 1 || echo 0)"
	check "$1_answers" "$(grep -aq "$4" "$BOTLOG" && echo 1 || echo 0)"
}

# tidy_bag : the shared test character keeps what every earlier run bought and its bag holds 100, after which every
# purchase answers inventory_full. Destroy all but one of each kind of shop goods (one stays: the starter pistol).
tidy_bag() {
	local oid n=0
	for oid in $(lab "inventory:$CHAR" 20 | sed -n 's/^.*INFO item oid=\([0-9]*\) path=\([^ ]*\).*/\1 \2/p' |
			awk '$2 ~ /armor\/(padded|bone)\/|_cdef\.iff|fb_stimpack_field|medpack_wound_|painting\/|vehicle_deed\/|food\/crafted\/|drink/ { if (seen[$2]++) print $1 }'); do
		lab "destroyObject:$oid" >/dev/null; n=$((n + 1))
	done
	say "   INFO tidy_bag: removed $n spare shop goods"
}

# buy <shop> <row> <price> : the public purchase, price deducted (the bot must be online); the reply is in BOUGHT.
# keeper and buy set variables instead of printing: a check inside $( ) would lose its pass/fail count.
buy() {
	local c0 c1 out
	[ -n "${TIDIED:-}" ] || { tidy_bag; TIDIED=1; }
	c0=$(lab_kv "cash:$CHAR" cash)
	out=$(lab "buyCity:$CHAR:$1:$2")
	check_eq "$1_sells_$2" "$(sed -n 's/.*result=\([a-z_]*\).*/\1/p' <<<"$out" | head -n1)" "ok" "$out"
	c1=$(lab_kv "cash:$CHAR" cash)
	check_eq "$1_price_of_$2" "$(( c0 - c1 ))" "$3" "cash $c0 -> $c1"
	BOUGHT=$out
}

# window <shop> <oid> <window title word> <row text> <price> <purchase line word> : buy through the real conversation and server window
window() {
	local c0 c1
	bot_bg --wait 15
	wait_online || die "$CHAR never came online"
	lab "gotoNpc:$CHAR:$2" >/dev/null
	tidy_bag
	c0=$(lab_kv "cash:$CHAR" cash)
	wait "$BOT_PID"
	bot --wait 10 --converse "$2" --options 0 --wait 1 --sui "$4" --sui-match "$3" --wait 2
	check_eq "$1_window_answered" "$(bot_action_count sui ok)" "1" "$(bot_action_count sui failed) sui actions failed"
	check "$1_own_purchase_line" "$(grep -aq "$6" "$BOTLOG" && echo 1 || echo 0)"
	c1=$(lab_kv "cash:$CHAR" cash)
	check_eq "$1_window_charged" "$(( c0 - c1 ))" "$5" "cash $c0 -> $c1"
}

# back_home : leave the shared test character in Mos Eisley, where the other scenarios expect to find it
back_home() {
	bot_bg --wait 10
	wait_online && lab "travel:$CHAR:tatooine:3528:-4804" >/dev/null
	wait "$BOT_PID"
}

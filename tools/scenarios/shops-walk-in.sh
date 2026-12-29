#!/usr/bin/env bash
# Every indoor city shopkeeper can be reached on foot: a seat starts outside the building and walks in with real
# movement packets, which the server refuses at a door that does not admit the character (gotoNpc teleports past it).
# The control round shuts one keeper's door: the same walk must then be turned back.
# covers: fb_city_shops
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

SEAT="$REPO/tools/seat"
NAME="labshops-$$"
[ -n "$CHAR" ] || die "no Lab* character on account $BOT_USER (run: swg test bot)"
cleanup() { [ -n "${CELL:-}" ] && lab "lockCell:$CELL:off" >/dev/null; "$SEAT" stop "$NAME" >/dev/null 2>&1 || true; }
trap cleanup EXIT

field() { sed -n "s/.*[[:space:]]$1=\(-\{0,1\}[0-9.]*\).*/\1/p" <<<"$2"; }

OUT=$("$SEAT" start "$BOT_USER" "$CHAR" --name "$NAME" --timeout 900 2>&1); RC=$?
check_eq "seat_started" "$RC" "0" "$(tail -n1 <<<"$OUT")"
[ "$RC" = 0 ] || die "seat did not start"

# moves : how many times the server has moved the character (teleports and bounce-backs)
moves() { "$SEAT" vars "$NAME" /Teleport 2>&1 | sed -n 's/.*"count": *\([0-9]*\).*/\1/p' | head -n1; }
# walk_at <planet> <from x> <from y> <cell> <x> <y> : walks; sets POS (where the server has the character) and BOUNCED
walk_at() {
	lab "travel:$CHAR:$1:$2:$3" >/dev/null
	sleep 6
	"$SEAT" cmd "$NAME" stand --nowait >/dev/null 2>&1 || true
	local before; before=$(moves)
	WALK=$("$SEAT" walk "$NAME" "$5" "$6" --cell "$4" 2>&1)
	sleep 2
	BOUNCED=$(( $(moves) - before ))
	POS=$(lab "where:$CHAR" 8 | grep -a '^INFO where' | head -n1)
}

for shop in theed_outfitter theed_apothecary coronet_outfitter coronet_galley bestine_outfitter bestine_apothecary \
		bestine_galley mos_espa_outfitter mos_espa_galley anchorhead_store; do
	R=$(lab "shopWalk:$shop" 20 | grep -a '^INFO shopWalk' | head -n1)
	if [ -z "$R" ]; then check "${shop}_has_a_way_in" 0 "the pathfinder found none"; continue; fi
	walk_at "$(sed -n 's/.* planet=\([a-z0-9_]*\).*/\1/p' <<<"$R")" "$(field fx "$R")" "$(field fy "$R")" "$(field cell "$R")" "$(field x "$R")" "$(field y "$R")"
	DIST=$(awk -v a="$(field lx "$POS")" -v b="$(field ly "$POS")" -v x="$(field x "$R")" -v y="$(field y "$R")" 'BEGIN{printf "%.1f", sqrt((a-x)^2+(b-y)^2)}')
	OK=0; [ "$(field cell "$POS")" = "$(field cell "$R")" ] && OK=$(awk "BEGIN{print ($DIST < 4) ? 1 : 0}")
	check "${shop}_walked_in" "$OK" "cell $(field cell "$POS") want $(field cell "$R"), $DIST m from the keeper"
done

# control: shut the last keeper's door; the same walk must now be turned back, and pass again once it is given back
R=$(lab "shopWalk:anchorhead_store" 20 | grep -a '^INFO shopWalk' | head -n1)
CELL=$(field cell "$R")
again() { walk_at tatooine "$(field fx "$R")" "$(field fy "$R")" "$CELL" "$(field x "$R")" "$(field y "$R")"; }
lab "lockCell:$CELL:on" >/dev/null
again
lab "lockCell:$CELL:off" >/dev/null
# a walk that never started would also leave him outside: require a route indoors and the server's bounce
check "control_route_goes_indoors" "$(grep -q 'ends indoors' <<<"$WALK" && echo 1 || echo 0)" "$(grep -a '^path' <<<"$WALK" | head -n1)"
check_ge "shut_door_bounces_him" "$BOUNCED" 1 "server moves during the walk: $BOUNCED"
check "shut_door_turns_him_back" "$([ -n "$POS" ] && [ "$(field cell "$POS")" != "$CELL" ] && echo 1 || echo 0)" "cell $(field cell "$POS"), refused cell $CELL"
again
check_eq "door_open_again" "$(field cell "$POS")" "$CELL"

lab "travel:$CHAR:tatooine:3528:-4804" >/dev/null
sleep 6
"$SEAT" stop "$NAME" >/dev/null 2>&1
trap - EXIT
finish

#!/usr/bin/env bash
# The full buff package costs 500 cash at the FB-21 medical droid and from the Mos Eisley cantina dancer and musician
# (fb_buff_fee.lua). A seat talks to each over real conversation packets: paid, refused (nothing taken, clock not reset,
# the refusal line), and what stays free (wounds, battle fatigue). droid-buffs covers the eight-hour clock itself.
# covers: medical_droid cantina_dancer cantina_musician cantina_entertainers fb_buff_fee
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

SEAT="$REPO/tools/seat"
NAME="labfee-$$"
HEALTH_BUFF=0x98321369   # medical_enhance_health
CASH_WAS=""
[ -n "$CHAR" ] || die "no Lab* character on account $BOT_USER (run: swg test bot)"

cleanup() {
	for p in health action mind; do lab "wound:$CHAR:$p:0" >/dev/null 2>&1; done
	lab "shock:$CHAR:0" >/dev/null 2>&1
	[ -z "$CASH_WAS" ] || lab "cashSet:$CHAR:$CASH_WAS" >/dev/null 2>&1
	"$SEAT" stop "$NAME" >/dev/null 2>&1 || true
}
trap cleanup EXIT

cash() { lab_kv "cash:$CHAR" cash; }
bank() { lab_kv "cash:$CHAR" bank; }
left() { local l; l=$(lab_kv "buffLeft:$CHAR:$HEALTH_BUFF" left); echo "${l:--1}"; }
hamline() { lab "ham:$CHAR" 8 | grep -a '^INFO ham' | head -n1; }
hurt() { lab "wound:$CHAR:health:300" >/dev/null; lab "wound:$CHAR:action:200" >/dev/null; lab "wound:$CHAR:mind:100" >/dev/null; }

# talk <npcOid> <option>  → one conversation; $SAID holds what both sides said
talk() {
	local r
	r=$("$SEAT" do "$NAME" converse "npc=$1" "options=[$2]" 2>&1)
	SAID=$("$SEAT" vars "$NAME" /Conversation/transcript 2>&1 | tr '\n' ' ')
	grep -q '"ok": *true' <<<"$r" || say "INFO converse failed: $(tr '\n' ' ' <<<"$r" | cut -c1-200)"
	sleep 1
}
said() { grep -qF "$1" <<<"$SAID" && echo 1 || echo 0; }

# paid <name> <npcOid> <option> <cash> : pays exactly 500 from cash, bank untouched, the buff clock is fresh
paid() {
	local b0; lab "cashSet:$CHAR:$4" >/dev/null; b0=$(bank)
	talk "$2" "$3"
	check_eq "$1.price_taken" "$(cash)" "$(( $4 - 500 ))" "cash $4 -> $(cash)"
	check_eq "$1.bank_untouched" "$(bank)" "$b0"
	local l; l=$(left)
	check "$1.buffed" "$( [ "$l" -ge 28700 ] && echo 1 || echo 0 )" "health buff $l s left"
	sleep 5
}

# refused <name> <npcOid> <option> <line> : 100 cash buys nothing, takes nothing, and the NPC says why
refused() {
	local b0 l0 l1; lab "cashSet:$CHAR:100" >/dev/null; b0=$(bank); l0=$(left)
	talk "$2" "$3"
	l1=$(left)
	check_eq "$1.nothing_taken" "$(cash)/$(bank)" "100/$b0"
	check "$1.no_buff" "$( [ "$l1" -lt "$l0" ] || [ "$l1" = -1 ] && echo 1 || echo 0 )" "health buff $l0 -> $l1 s"
	check "$1.says_why" "$(said "$4")" "$(cut -c1-300 <<<"$SAID")"
}

OUT=$("$SEAT" start "$BOT_USER" "$CHAR" --name "$NAME" --timeout 600 2>&1); RC=$?
check_eq "seat_started" "$RC" "0" "$(tail -n1 <<<"$OUT")"
[ "$RC" = 0 ] || die "seat did not start"
wait_online || die "$CHAR never came online"
CASH_WAS=$(cash)
"$SEAT" cmd "$NAME" stand --nowait >/dev/null 2>&1 || true

# --- FB-21 (Mos Eisley medcenter): 0 buff, 1 wounds, 2 both -----------------------------------
DROID=$(lab "clinic:tatooine:3515:-4780" 30 | sed -n 's/^INFO clinic oid=\([0-9]*\).*/\1/p' | head -n1)
[ -n "$DROID" ] || die "no FB-21 in Mos Eisley"
lab "gotoNpc:$CHAR:$DROID" >/dev/null; sleep 3

paid droid_buff "$DROID" 0 1000
check "droid_greets_with_the_fee" "$(said 'carry a fee of 500 credits')" "$(cut -c1-300 <<<"$SAID")"
refused droid_buff_broke "$DROID" 0 "you are not carrying enough. A bank terminal can release funds to you."

hurt
refused droid_both_broke "$DROID" 2 "I have treated your wounds; there is no fee for that."
H=$(hamline)
check "droid_both_broke.wounds_still_treated" "$( grep -q ' wounds=0/0/0 ' <<<"$H" && echo 1 || echo 0 )" "$H"

hurt; lab "cashSet:$CHAR:100" >/dev/null
talk "$DROID" 1
H=$(hamline)
check "droid_wounds_free" "$( grep -q ' wounds=0/0/0 ' <<<"$H" && [ "$(cash)" = 100 ] && echo 1 || echo 0 )" "cash $(cash), $H"

hurt
paid droid_both "$DROID" 2 500   # exactly the price
H=$(hamline)
check "droid_both.wounds_treated" "$( grep -q ' wounds=0/0/0 ' <<<"$H" && echo 1 || echo 0 )" "$H"

# --- the cantina: dancer and musician: 0 the show, 1 battle fatigue only ----------------------
for who in dancer musician; do
	[ "$who" = dancer ] && LINE="your pockets are light" || LINE="A bank terminal will help with that"
	OID=$(lab "npc:fb_cantina_$who:$CHAR" | sed -n 's/.*oid=\([0-9]*\).*/\1/p' | head -n1)
	check "${who}_spawned" "$( [ -n "$OID" ] && echo 1 || echo 0 )" "oid=$OID"
	[ -n "$OID" ] || continue
	lab "gotoNpc:$CHAR:$OID" >/dev/null; sleep 3

	lab "shock:$CHAR:200" >/dev/null
	refused "${who}_broke" "$OID" 0 "$LINE"
	H=$(hamline)
	check "${who}_broke.fatigue_still_cleared" "$( grep -q ' shock=0' <<<"$H" && echo 1 || echo 0 )" "$H"

	lab "shock:$CHAR:200" >/dev/null; lab "cashSet:$CHAR:100" >/dev/null
	talk "$OID" 1
	H=$(hamline)
	check "${who}_fatigue_free" "$( grep -q ' shock=0' <<<"$H" && [ "$(cash)" = 100 ] && echo 1 || echo 0 )" "cash $(cash), $H"

	paid "$who" "$OID" 0 1000
done

cleanup
trap - EXIT
finish

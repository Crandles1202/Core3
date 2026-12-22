#!/usr/bin/env bash
# QoL (2026-11-04): /invite on your own pet groups it. The stock invite command refused every non-player target, so the group
# manager's pet path (an owner's pet joins after a quarter second) never ran from the command; a group of the character and
# its pet pays the x1.25 group bonus on every kill like any group. On a seat (one login: a logout stores the pet and an
# ownerless pet is refused): a hireling pet beside the character, the real invite packet, the group read from the server;
# the pet stored, the group gone.
# Then (QA) the case Chuck asked for, a droid made from its own deed: a non-pet is refused; the same kill pays x1.25 once
# the droid is grouped; the Padawan duel does not count with the droid grouped, and is offered again (and counts) once the
# droid is put away.
# covers: InviteCommand GroupManager pet group fb_trials
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

SEAT="$REPO/tools/seat"
NAME="labpet-$$"
[ -n "$CHAR" ] || die "no Lab* character on account $BOT_USER (run: swg test bot)"
DEVICE=""; RATS=""
cleanup() { [ -n "$DEVICE" ] && lab "petStore:$CHAR:$DEVICE" >/dev/null 2>&1; for r in $RATS; do lab "destroyObject:$r" >/dev/null 2>&1; done; DEVICE=""; RATS=""; "$SEAT" stop "$NAME" >/dev/null 2>&1 || true; }
trap cleanup EXIT

OUT=$("$SEAT" start "$BOT_USER" "$CHAR" --name "$NAME" --timeout 900 2>&1); RC=$?
check_eq "seat_started" "$RC" "0" "$(tail -n1 <<<"$OUT")"
[ "$RC" = 0 ] || { "$SEAT" log "$NAME" 30 | sed 's/^/   client: /'; die "seat did not start"; }
lab "revive:$CHAR" >/dev/null                         # a seat login does not revive the shared lab character (the bot helpers do)
lab "travel:$CHAR:tatooine:5264:113" >/dev/null     # open ground, a no-spawn region
sleep 3
P=$(lab "petGive:$CHAR" | grep -a '^INFO petGive' | head -n1)
PET=$(sed -n 's/.*[[:space:]]pet=\([0-9]*\).*/\1/p' <<<"$P"); DEVICE=$(sed -n 's/.*[[:space:]]device=\([0-9]*\).*/\1/p' <<<"$P")
[ -n "$PET" ] && [ "$PET" != "0" ] || die "no pet given: $P"
sleep 7                                              # a pet call lands after the stock five seconds
check_eq "not_grouped_before" "$(lab_kv "group:$CHAR" grouped)" "false"
"$SEAT" cmd "$NAME" invite --target "$PET" --nowait >/dev/null 2>&1 || true
sleep 4
G=$(lab "group:$CHAR" | head -n1)
check "invite_grouped_the_pet" "$(grep -q 'grouped=true size=2' <<<"$G" && echo 1 || echo 0)" "$G"
lab "petStore:$CHAR:$DEVICE" >/dev/null; DEVICE=""
sleep 3
check_eq "group_gone_with_the_pet_stored" "$(lab_kv "group:$CHAR" grouped)" "false"

# ------------------------------------------------------------------ a droid: deed, call, solo kill, grouped kill
X0=5264; Y0=113   # the trials' own ground: open country, where the trigger will send a visitor
XPT=combat_rangedspecialize_rifle
xp_now() { lab "xp:$CHAR:$XPT" | sed -n 's/.*amount=\([0-9]*\).*/\1/p' | head -n1; }
lab "skill:$CHAR:combat_marksman_master" >/dev/null
RIFLE=$(lab "give:$CHAR:object/weapon/ranged/rifle/rifle_cdef.iff" | sed -n 's/.*oid=\([0-9]*\).*/\1/p' | head -n1)
lab "equip:$CHAR:$RIFLE" >/dev/null
lab "attunementReset:$CHAR" >/dev/null
lab "travel:$CHAR:tatooine:$X0:$Y0" >/dev/null
sleep 3
lab "clearWild:tatooine:$X0:$Y0:150" >/dev/null
"$SEAT" cmd "$NAME" stand --nowait >/dev/null 2>&1 || true
DEED=$(lab "give:$CHAR:object/tangible/deed/pet_deed/deed_r2_basic.iff" | sed -n 's/.*oid=\([0-9]*\).*/\1/p' | head -n1)
"$SEAT" do "$NAME" radial target="$DEED" radialId=20 >/dev/null 2>&1 || true
sleep 9
F=$(lab "petFind:$CHAR:r2" | grep -a '^INFO petFind' | head -n1)
PET=$(sed -n 's/.*[[:space:]]pet=\([0-9]*\).*/\1/p' <<<"$F"); DEVICE=$(sed -n 's/.*[[:space:]]device=\([0-9]*\).*/\1/p' <<<"$F")
[ -n "$PET" ] && [ "$PET" != 0 ] || die "no droid from the deed: $F"
check_eq "droid_not_grouped_by_itself" "$(lab_kv "group:$CHAR" grouped)" "false"

kill_rat() {  # → the rifle experience one kreetle paid (RAT_XP)
	local rat before after
	lab "heal:$CHAR:health:2000" >/dev/null; lab "heal:$CHAR:action:2000" >/dev/null; lab "heal:$CHAR:mind:2000" >/dev/null
	rat=$(lab "spawnNpcAt:kreetle:tatooine:$((X0 + 15)):$Y0:0" | sed -n 's/.*oid=\([0-9]*\).*/\1/p' | head -n1)
	RATS="$RATS $rat"; sleep 2
	[ "${1:-}" = invite ] && { "$SEAT" cmd "$NAME" invite --target "$rat" --nowait >/dev/null 2>&1; sleep 3; check_eq "a_non_pet_is_not_grouped" "$(lab_kv "group:$CHAR" grouped)" "$2"; }
	before=$(xp_now)
	"$SEAT" fight "$NAME" "$rat" --max 90 --reach 20 >/dev/null 2>&1
	sleep 3
	after=$(xp_now)
	RAT_XP=$(( ${after:-0} - ${before:-0} ))
}
kill_rat invite false
SOLO=$RAT_XP
check_gt "solo_kill_paid" "$SOLO" 0 "rifle experience $SOLO with the droid out, not grouped"
"$SEAT" cmd "$NAME" invite --target "$PET" --nowait >/dev/null 2>&1 || true
sleep 4
G=$(lab "group:$CHAR" | head -n1)
check "invite_grouped_the_droid" "$(grep -q 'grouped=true size=2' <<<"$G" && echo 1 || echo 0)" "$G"
kill_rat
TEAM=$RAT_XP
D=$(( TEAM * 4 - SOLO * 5 )); D=${D#-}
check "grouped_kill_pays_x1_25" "$( [ "$SOLO" -gt 0 ] && [ "$D" -le 12 ] && echo 1 || echo 0 )" "solo $SOLO, with the droid grouped $TEAM"

# ------------------------------------------------------------------ the Padawan duel with the droid grouped
lab "attunementReset:$CHAR" >/dev/null
lab "attunementSet:$CHAR:100" >/dev/null
lab "attunementAccept:$CHAR" >/dev/null
lab "trialsUnlock:$CHAR" >/dev/null
lab "trialSetDone:$CHAR:stillness,restraint,strength,mercy,farwalk,insight,sacrifice" >/dev/null
hunter() { lab "findNpc:sith_shadow" | sed -n 's/.*oid=\([0-9]*\).*/\1/p' | sort -n | tail -n1; }
send_hunter() {  # ticks the trigger until a hunter is sent (one visitor per 3 minutes); SENT_AFTER = seconds waited
	local t0=$(date +%s) t
	while :; do
		t=$(lab "trialTick:$CHAR")
		SENT_AFTER=$(( $(date +%s) - t0 ))
		grep -q 'sent=true' <<<"$t" && ! grep -q 'trialTickWhy' <<<"$t" && return 0
		[ "$SENT_AFTER" -ge 240 ] && return 1
		sleep 10
	done
}
T=$(lab "trialTick:$CHAR")
check "word_duel" "$(grep -q 'current=duel' <<<"$T" && echo 1 || echo 0)" "$T"
send_hunter; RC=$?
check_eq "hunter_sent" "$RC" 0 "after ${SENT_AFTER}s"
sleep 6
H1=$(hunter)
check_eq "still_grouped_at_the_duel" "$(lab_kv "group:$CHAR" grouped)" "true"
# the hunter shoots a fresh lab character down in seconds, and a kill while down does not count either way: back on its
# feet first, so the only thing that differs between the two kills is the group (the game's own words say which rule spoke)
standing() { lab "revive:$CHAR" >/dev/null; lab "where:$CHAR" | grep -q 'incap=false dead=false' && echo 1 || echo 0; }
check_eq "standing_for_the_first_kill" "$(standing)" "1"
lab "killNpc:$CHAR:$H1" >/dev/null
sleep 4
T=$(lab "trials:$CHAR")
check "duel_with_the_droid_grouped_does_not_count" "$(grep -q 'count=7' <<<"$T" && grep -q 'current=duel' <<<"$T" && echo 1 || echo 0)" "$T"
lab "petStore:$CHAR:$DEVICE" >/dev/null; DEVICE=""
sleep 12
check_eq "not_grouped_with_the_droid_put_away" "$(lab_kv "group:$CHAR" grouped)" "false"
send_hunter; RC=$?
check_eq "duel_offered_again" "$RC" 0 "a new hunter after ${SENT_AFTER}s"
sleep 6
H2=$(hunter)
check "a_new_hunter_stands" "$( [ -n "$H2" ] && [ "$H2" != "$H1" ] && echo 1 || echo 0 )" "first $H1, second ${H2:-none}"
check_eq "standing_for_the_second_kill" "$(standing)" "1"
lab "killNpc:$CHAR:$H2" >/dev/null
sleep 6
T=$(lab "trials:$CHAR")
check "duel_alone_counts" "$(grep -q 'count=8' <<<"$T" && echo 1 || echo 0)" "$T"
lab "attunementReset:$CHAR" >/dev/null
cleanup
# the client writes its log in blocks: the first kill's words are on disk once the seat has stopped
check "told_why_it_did_not_count" "$(grep -aq 'fb_force:trial_duel_grouped' "$LABDIR/seats/$NAME/client.log" && echo 1 || echo 0)" "trial_duel_grouped on the client"
finish

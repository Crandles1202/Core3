#!/usr/bin/env bash
# Phase 4b.1: the Jedi Master. A dark Padawan is turned away at the Light Enclave; a light one is taken as
# Master Venn's student (council light, the novice rank box, the first task); the stillness task is done by
# sitting in her training room, the shadows task through the kill hook; each report pays Jedi experience; after
# both she has nothing more yet.
# covers: fb_masters fb_jedi_master
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

MASTER=$(lab "findNpc:fb_jedi_master" | sed -n 's/.*oid=\([0-9]*\).*/\1/p' | sort -n | tail -n1)
check "master_stands" "$( [ -n "$MASTER" ] && echo 1 || echo 0 )" "$(lab "findNpc:fb_jedi_master" | head -n1 | cut -c1-160)"
[ -n "$MASTER" ] || die "no Master in the enclave"
CELL=$(lab "objectPos:$MASTER" | sed -n 's/.*cell=\([0-9]*\).*/\1/p' | head -n1)

# --- A: the dark Padawan is sent to the other door -------------------------------------------------------------
bot_bg --wait 70
wait_online || die "$CHAR never came online"
lab "attunementSit:$CHAR:stand" >/dev/null
sleep 4
lab "attunementReset:$CHAR" >/dev/null
lab "xpSet:$CHAR:jedi_general:0" >/dev/null       # a reused character may sit at the stock cap, where a reward adds nothing
lab "attunementFlag:$CHAR:padawan:1" >/dev/null
lab "skillDrop:$CHAR:force_title_jedi_novice" >/dev/null; lab "councilSet:$CHAR:0" >/dev/null   # a reused lab character may carry the box and a council seat from an earlier scenario
E0=$(lab "enclaveCells:$CHAR" 30); CELLS=$(sed -n 's/.*cells=\([0-9]*\).*/\1/p' <<<"$E0" | head -n1); OPEN0=$(sed -n 's/.*open=\([0-9]*\).*/\1/p' <<<"$E0" | head -n1)
printf '   %s\n' "stranger: $OPEN0 of $CELLS rooms open (a fresh character is shut out; a reused lab character keeps an earlier promotion's rank groups, so no assertion)"
lab "skill:$CHAR:force_title_jedi_novice" >/dev/null       # the Padawan box itself: the enclave's cells admit it, a flag alone is ejected at the door
E1=$(lab "enclaveCells:$CHAR" 30); OPEN1=$(sed -n 's/.*open=\([0-9]*\).*/\1/p' <<<"$E1" | head -n1)
check_eq "every_room_open_to_a_padawan" "${OPEN1:-0}" "${CELLS:-x}" "$OPEN1 of $CELLS rooms open with the box (the rooms are set up at boot even with the ranking system off)"
lab "attunementFlag:$CHAR:alignment:dark" >/dev/null
check_eq "dark_padawan_screen" "$(lab "jediMaster:$CHAR" | sed -n 's/.*screen=\([a-z_]*\).*/\1/p')" "otherdoor" "$(lab "jediMaster:$CHAR" | tail -n1)"
# --- B: the light Padawan is taken: council, novice box, first task ----------------------------------------------
lab "attunementFlag:$CHAR:alignment:light" >/dev/null
check_eq "light_padawan_screen" "$(lab "jediMaster:$CHAR" | sed -n 's/.*screen=\([a-z_]*\).*/\1/p')" "offer"
lab "gotoNpc:$CHAR:fb_jedi_master" >/dev/null
sleep 6
wait "$BOT_PID"
# the wrong side at her door, for real (the screen above is only the decision): turned away, with a waypoint to the
# Dark Enclave. Talked to twice, to see whether a second talk adds a second waypoint.
lab "attunementFlag:$CHAR:alignment:dark" >/dev/null
lab "takeWaypoints:$CHAR:yavin4:5068:310" >/dev/null
talk_twice() {
	bot_bg --wait 14 --converse "$MASTER" --wait 3 --converse "$MASTER" --wait 3
	wait_online || die "$CHAR never came back online"
	lab "gotoNpc:$CHAR:fb_jedi_master" >/dev/null
	wait "$BOT_PID"
}
talk_twice
check_eq "wrong_side_screen_arrives" "$(bot_action_count converse ok)" "2" "$(grep -a 'Converse' "$BOTLOG" | cut -c1-120 | tr '\n' ' ' | cut -c1-300)"
W=$(lab "takeWaypoints:$CHAR:yavin4:5068:310" | head -n1); N=$(sed -n 's/.*count=\([0-9]*\).*/\1/p' <<<"$W")
check_eq "wrong_side_waypoint_to_dark_enclave" "${N:-0}" "1" "$W"
# the player deletes the Master's marker (the take above did) and talks again: one new one
talk_twice
W=$(lab "takeWaypoints:$CHAR:yavin4:5068:310" | head -n1); N=$(sed -n 's/.*count=\([0-9]*\).*/\1/p' <<<"$W")
check_eq "one_marker_again_after_player_deleted_it" "${N:-0}" "1" "$W"
# the player's own marker on that entrance, set before the Master's: it stays, and hers is still only one, also after
# the player has logged out and come back (the id of hers is remembered)
lab "plantWaypoint:$CHAR:yavin4:5068:310:MyOwnMark" >/dev/null
talk_twice
OFF=0
for i in $(seq 1 60); do lab "isOnline:$CHAR" 5 | grep -aq "^INFO offline" && { OFF=1; break; }; sleep 2; done
check "logged_out_between" "$OFF"
talk_twice
W=$(lab "takeWaypoints:$CHAR:yavin4:5068:310" | head -n1); NAMES=$(sed -n 's/.*names=//p' <<<"$W")
check_eq "own_marker_survives" "$(tr '|' '\n' <<<"$NAMES" | grep -cx 'MyOwnMark')" "1" "$W"
check_eq "one_master_marker_beside_own" "$(tr '|' '\n' <<<"$NAMES" | grep -cx 'The Dark Enclave')" "1" "$W"
lab "attunementFlag:$CHAR:alignment:light" >/dev/null

# the talking session: in beside her, then the offer accepted and the first task given
bot_bg --wait 14 --converse "$MASTER" --options 0 --wait 3 --converse "$MASTER" --options 0 --wait 3
wait_online || die "$CHAR never came back online"
lab "gotoNpc:$CHAR:fb_jedi_master" >/dev/null
wait "$BOT_PID"
check_eq "offer_accepted" "$(bot_action_count converse ok)" "2" "$(grep -ao '=> #[0-9]* {"action":"converse"[^}]*}' "$BOTLOG" | tr '\n' ' ' | cut -c1-300)"
M=$(lab "jediMaster:$CHAR" | head -n1)
check "taken_as_student" "$(grep -q 'student=true' <<<"$M" && echo 1 || echo 0)" "$M"
check "novice_rank_and_council" "$(grep -q 'rank=true' <<<"$M" && grep -q 'council=1' <<<"$M" && echo 1 || echo 0)" "$M"
check "initiate_title_on_enrolment" "$(lab "hasSkill:$CHAR:force_title_jedi_rank_01" | grep -q 'has=true' && echo 1 || echo 0)" "the Force Progression tree keeps pace: Jedi Initiate"
check "stillness_given" "$(grep -q 'current=stillness told=true' <<<"$M" && echo 1 || echo 0)" "$M"
check "client_got_taken" "$(grep -aq 'fb_force:master_taken' "$BOTLOG" && echo 1 || echo 0)" "$(grep -a 'master_' "$BOTLOG" | cut -c1-90 | tr '\n' ' ')"

# --- C: stillness — sit in her room; the poll credits five seconds at a time ----------------------------------
XP0=$(lab "xp:$CHAR:jedi_general" | sed -n 's/.*amount=\([0-9-]*\).*/\1/p' | head -n1)
sleep 8
bot_bg --wait 2 --command sitServer --command-nowait --wait 80
wait_online || die "$CHAR never came back online"
lab "gotoNpc:$CHAR:fb_jedi_master" >/dev/null
sleep 10
OID=$(lab_kv "where:$CHAR" oid)
check "talk_arms_the_sit_poll" "$( [ "$(lab_kv "questStatus:FbJediMaster.sit.$OID" value)" != "nil" ] && echo 1 || echo 0 )" "the wait screen (re)arms the count"
for i in $(seq 1 13); do lab "trainingTick:$CHAR" >/dev/null; sleep 1; done
M=$(lab "jediMaster:$CHAR" | head -n1)
check "stillness_credited" "$(grep -q 'current=stillness told=true ready=true' <<<"$M" && echo 1 || echo 0)" "$M"
wait "$BOT_PID"
check "client_told_stillness_done" "$(grep -aq 'fb_force:master_stillness_done' "$BOTLOG" && echo 1 || echo 0)" "$(grep -a 'stillness_done' "$BOTLOG" | cut -c1-90 | tail -n1)"
# report it: experience, the shadows task given
lab "attunementSit:$CHAR:stand" >/dev/null
lab "takeWaypoints:$CHAR:yavin4:-5150:4900" >/dev/null   # the Sith Shadow camp nearest her enclave
bot_bg --wait 14 --converse "$MASTER" --options 0 --wait 3 --converse "$MASTER" --options 0 --wait 3
wait_online || die "$CHAR never came back online"
lab "gotoNpc:$CHAR:fb_jedi_master" >/dev/null
wait "$BOT_PID"
XP1=$(lab "xp:$CHAR:jedi_general" | sed -n 's/.*amount=\([0-9-]*\).*/\1/p' | head -n1)
check_eq "stillness_paid" "$(( ${XP1:-0} - ${XP0:-0} ))" "5000" "jedi_general $XP0 -> $XP1"
M=$(lab "jediMaster:$CHAR" | head -n1)
check "shadows_given" "$(grep -q 'current=shadows told=true' <<<"$M" && echo 1 || echo 0)" "$M"
W=$(lab "takeWaypoints:$CHAR:yavin4:-5150:4900" | head -n1); N=$(sed -n 's/.*count=\([0-9]*\).*/\1/p' <<<"$W")
check_eq "shadows_waypoint_to_the_camp" "${N:-0}" "1" "$W"

# --- D: shadows through the kill hook; the report; nothing more yet -------------------------------------------
sleep 8
bot_bg --wait 40
wait_online || die "$CHAR never came back online"
for i in 1 2 3 4 5; do lab "attunementKill:$CHAR:sith_shadow_outlaw" >/dev/null; done
M=$(lab "jediMaster:$CHAR" | head -n1)
check "shadows_credited" "$(grep -q 'current=shadows told=true ready=true' <<<"$M" && echo 1 || echo 0)" "$M"
wait "$BOT_PID"
check "client_counted_shadows" "$(grep -aq 'master_shadows_progress\|master_shadows_done' "$BOTLOG" && echo 1 || echo 0)" "$(grep -a 'shadows' "$BOTLOG" | cut -c1-90 | tail -n1)"
bot_bg --wait 14 --converse "$MASTER" --options 0 --wait 3 --converse "$MASTER" --wait 3
wait_online || die "$CHAR never came back online"
lab "gotoNpc:$CHAR:fb_jedi_master" >/dev/null
wait "$BOT_PID"
XP2=$(lab "xp:$CHAR:jedi_general" | sed -n 's/.*amount=\([0-9-]*\).*/\1/p' | head -n1)
check_eq "shadows_paid" "$(( ${XP2:-0} - ${XP1:-0} ))" "5000" "jedi_general $XP1 -> $XP2"
M=$(lab "jediMaster:$CHAR" | head -n1)
check "training_complete" "$(grep -q 'done=stillness,shadows' <<<"$M" && grep -q 'current=rank1' <<<"$M" && echo 1 || echo 0)" "$M"
check "padawan_title_when_trained" "$(lab "hasSkill:$CHAR:force_title_jedi_rank_02" | grep -q 'has=true' && echo 1 || echo 0)" "Jedi Padawan"
check_ge "padawan_jedi_state" "$(lab_kv "jediState:$CHAR" state)" 2 "the client lists the discipline trees from state 2 (a reused lab character may already be a Knight, 4 or 8)"
check_eq "ladder_offers_rank1" "$(lab "jediMaster:$CHAR" | sed -n 's/.*screen=\([a-z_0-9]*\).*/\1/p')" "train_rank1"   # 10000 Jedi XP from the two tasks clears the 5000 of rank 1
check "client_was_offered_rank1" "$(grep -aq 'option\[0\] I will\.' "$BOTLOG" && echo 1 || echo 0)" "$(grep -a 'option\[' "$BOTLOG" | tail -n2 | cut -c1-80 | tr '\n' ' ')"   # the second talk shows the rank task's screen (its text is a StringId the client does not decode)
lab "attunementReset:$CHAR" >/dev/null
finish

#!/usr/bin/env bash
# The calling crystal: a Jedi Padawan sits in a crystal cave, is told nearer or farther (never a number), finds the
# formation, the Sith Shadows come (killing them moves no alignment), takes one power crystal; the next call needs
# 25,000 more Jedi experience EARNED. A non-Jedi hears nothing, an Initiate "The crystals are silent".
# covers: fb_crystal_calling calling_spots fb_crystals fb_alignment fb_attunement master_conv_handler PlayerManager DirectorManager
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

st() { lab "calling:$CHAR" | sed -n "s/.*[[:space:]]$1=\([^[:space:]]*\).*/\1/p" | head -n1; }
declare -A AT DIST
spots() { local line i; AT=(); DIST=(); while read -r line; do
	i=$(sed -n 's/.* i=\([0-9]*\).*/\1/p' <<<"$line"); [ -n "$i" ] || continue
	AT[$i]=$(sed -n 's/.*zone=\([a-z0-9]*\) cell=\([0-9]*\) lx=\([-0-9.]*\) lz=\([-0-9.]*\) ly=\([-0-9.]*\).*/\1:\3:\4:\5:\2/p' <<<"$line")
	DIST[$i]=$(sed -n 's/.* d=\([0-9]*\).*/\1/p' <<<"$line")
done <<<"$(lab "callingSpots:dantooine:$1" 20)"; }
healup() { local p; for p in health action mind; do lab "heal:$CHAR:$p:5000" >/dev/null; done; }
sit_at() {   # stand, move to spot $1, sit, give the listen event time
	lab "attunementSit:$CHAR:stand" >/dev/null; lab "travelCell:$CHAR:${AT[$1]}" >/dev/null; sleep 2
	healup; lab "attunementSit:$CHAR" >/dev/null; sleep 3
}

LINES=$(sed -n '/^	lines = {/,/^	},/p;/^	hints = {/,/^	},/p' "$REPO/MMOCoreORB/bin/scripts/custom_scripts/screenplays/fb_crystal_calling.lua")
check "no_line_shows_a_number" "$( [ -n "$LINES" ] && ! grep -q '[0-9]' <<<"$LINES" && echo 1 || echo 0 )"
spots 1
check_eq "six_spots" "${#AT[@]}" "6"

bot_bg --wait 240
wait_online || die "$CHAR never came online"
lab "attunementSit:$CHAR:stand" >/dev/null
sleep 4
# The cave's own people (crystal hunters, crypt crawlers, dark side wielders) chase the sitting lab character from room
# to room and have killed it, or the shadows, mid-check. They are not what is tested: take them out (back at a restart).
CAVE_MOBS=$(lab "objectsNear:dantooine:-6319:7547:260" 25 | grep -a 'building=8535482' | grep -aE 'crystal_hunter|crypt_crawler|wielder_of_the_dark' | sed -n 's/.*INFO object oid=\([0-9]*\) .*/\1/p' | sort -u)
for o in $CAVE_MOBS; do lab "destroyObject:$o" >/dev/null; done
say "INFO cleared $(wc -w <<<"$CAVE_MOBS") stock cave creatures"
lab "attunementReset:$CHAR" >/dev/null
lab "callingReset:$CHAR" >/dev/null
# (the server refuses to surrender Jedi titles once the Force state is set: checks A need a character that is not yet a
# Padawan, which the gate's character is at this point of the alphabet)
for s in rank_03 rank_02 rank_01 novice; do lab "skillDrop:$CHAR:force_title_jedi_$s" >/dev/null; done

# --- A: a non-Jedi hears nothing; an Initiate hears silence -----------------------------------------------------------
sit_at 1
check_eq "non_jedi_hears_nothing" "$(st said)" "-" "$(lab "calling:$CHAR")"
lab "skill:$CHAR:force_title_jedi_novice" >/dev/null
sit_at 1
check_eq "initiate_hears_silence" "$(st said)" "silent" "$(lab "calling:$CHAR")"

# --- B: a Padawan hears the call, farther and nearer -------------------------------------------------------------------
lab "attunementFlag:$CHAR:padawan:1" >/dev/null
lab "attunementFlag:$CHAR:alignment:light" >/dev/null
lab "jediMasterTake:$CHAR" >/dev/null
E0=$(st earned)
lab "trainingSet:$CHAR:stillness:done" >/dev/null
lab "trainingSet:$CHAR:shadows:done" >/dev/null
check_eq "task_rewards_count_as_earned" "$(( $(st earned) - E0 ))" "10000"
check_eq "padawan_ready" "$(st ready)" "true" "$(lab "calling:$CHAR")"
sit_at 1
case "$(st said)" in far|here|close) ok=1 ;; *) ok=0 ;; esac
check "first_call" "$ok" "$(lab "calling:$CHAR")"
T=$(st spot)
[[ "$T" =~ ^[1-6]$ ]] || die "no spot was chosen: $(lab "calling:$CHAR")"
spots "$T"
FAR=""; NEAR=""
for i in "${!DIST[@]}"; do
	[ "$i" = "$T" ] && continue
	{ [ -z "$FAR" ] || [ "${DIST[$i]}" -gt "${DIST[$FAR]}" ]; } && FAR=$i
	{ [ -z "$NEAR" ] || [ "${DIST[$i]}" -lt "${DIST[$NEAR]}" ]; } && NEAR=$i
done
sit_at "$NEAR"; sit_at "$FAR"
check_eq "farther" "$(st said)" "farther" "spot $T: near $NEAR (${DIST[$NEAR]} m) then far $FAR (${DIST[$FAR]} m)"
sit_at "$NEAR"
check_eq "nearer" "$(st said)" "nearer"

# --- C: found: the formation, the shadows, no alignment, one crystal ------------------------------------------------
sit_at "$T"
NODE=$(st node)
check "formation_appears" "$( [[ "$NODE" =~ ^[0-9]+$ ]] && echo 1 || echo 0 )" "$(lab "calling:$CHAR")"
check_eq "two_shadows_for_a_padawan" "$(st alive)" "2"
check_eq "padawan_level" "$(st level)" "130"
IFS=, read -r -a SHADOWS <<<"$(st shadows)"
healup
H=$(lab "crystalHarvest:$CHAR:$NODE")
check "guarded_while_shadows_live" "$(grep -q 'ok=false' <<<"$H" && [ "$(st said)" = guarded ] && echo 1 || echo 0)" "$H"
K=$(lab "callingKill:$CHAR:${SHADOWS[0]}")
check "calling_shadow_moves_no_alignment" "$(grep -q 'before=\(-*[0-9]*\) after=\1$' <<<"$K" && echo 1 || echo 0)" "$K"
for s in "${SHADOWS[@]}"; do healup; lab "killNpc:$CHAR:$s" >/dev/null; done
BEFORE=$(lab "findItem:$CHAR:lightsaber_module_force_crystal" | grep -c 'INFO item')
H=$(lab "crystalHarvest:$CHAR:$NODE")
check "crystal_taken" "$(grep -q 'ok=true' <<<"$H" && echo 1 || echo 0)" "$H"
AFTER=$(lab "findItem:$CHAR:lightsaber_module_force_crystal" | grep -c 'INFO item')
check_eq "one_power_crystal" "$(( AFTER - BEFORE ))" "1"
check_eq "mark_set" "$(st mark)" "$(st earned)"
check_eq "formation_gone" "$(st node)" "-"

# --- D: the next call needs 25,000 more earned -------------------------------------------------------------------------
sit_at "$NEAR"
check_eq "silent_after_taking" "$(st said)" "silent"
E1=$(st earned)
lab "xpAward:$CHAR:jedi_general:24999:raw" >/dev/null
check_eq "earned_counts_awards" "$(( $(st earned) - E1 ))" "24999"
check_eq "one_short_not_ready" "$(st ready)" "false"
lab "xpSet:$CHAR:jedi_general:0" >/dev/null                     # the balance spent: the count stays
lab "xpAward:$CHAR:jedi_general:1:raw" >/dev/null
check_eq "ready_at_25000_earned" "$(st ready)" "true" "$(lab "calling:$CHAR")"
lab "attunementSit:$CHAR:stand" >/dev/null
wait "$BOT_PID"

# --- E: the Master's vague word ----------------------------------------------------------------------------------------
MASTER=$(lab "findNpc:fb_jedi_master" | sed -n 's/.*oid=\([0-9]*\).*/\1/p' | sort -n | tail -n1)
bot_bg --wait 14 --converse "$MASTER" --wait 3
wait_online || die "$CHAR never came back online"
lab "gotoNpc:$CHAR:fb_jedi_master" >/dev/null
wait "$BOT_PID"
check "master_hints_at_the_caves" "$(grep -aq 'where the crystals grow' "$BOTLOG" && echo 1 || echo 0)" "$(grep -a 'crystals' "$BOTLOG" | cut -c1-120 | tail -n1)"
lab "callingReset:$CHAR" >/dev/null
lab "takeItems:$CHAR:lightsaber_module" >/dev/null
lab "attunementReset:$CHAR" >/dev/null
finish

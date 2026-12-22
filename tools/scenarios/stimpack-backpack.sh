#!/usr/bin/env bash
# The Field Stimpack's Use for a character with no medical training works from a backpack and never from the bank
# (fbCarriedFieldStimPack). The server's own "You heal" line is the verdict, so regeneration cannot pass it.
# covers: FbFieldStimPack HealDamageCommand
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# hurt: most of the health pool, whatever it holds (a reused character may carry the medical droid's buffs)
hurt() {
	local max; lab "heal:$CHAR:health:100000" >/dev/null
	max=$(lab "ham:$CHAR" 8 | sed -n 's/.* health=[0-9-]*\/\([0-9]*\).*/\1/p' | head -n1)
	lab "inflict:$CHAR:health:$(( ${max:-600} * 7 / 10 ))" >/dev/null
}
healed() { sed -n 's/.*You heal [^.]* for \([0-9]*\) health.*/\1/p' "$BOTLOG" | tail -n1; }

# use_from <where>: move the pack there, wound, then press Use in a fresh session
use_from() {
	bot_bg --wait 25
	wait_online || die "$CHAR never came online"
	lab "skillDrop:$CHAR:science_medic_novice" >/dev/null
	check_eq "no_medical_training_$1" "$(lab_kv "skillmod:$CHAR:healing_ability" healing_ability)" "0"
	local dest=$BAG; [ "$1" = bank ] && dest=bank
	check_eq "pack_moved_to_$1" "$(lab_kv "stash:$CHAR:$PACK:$dest" moved)" "true"
	hurt
	wait "$BOT_PID"
	bot --wait 2 --radial "$PACK" 20 --wait 2
}

bot_bg --wait 20
wait_online || die "$CHAR never came online"
BAG=$(lab "give:$CHAR:object/tangible/wearables/backpack/backpack_s01.iff" | sed -n 's/.*INFO item oid=\([0-9]*\).*/\1/p' | head -n1)
PACK=$(lab "give:$CHAR:object/tangible/medicine/fb_stimpack_field.iff" | sed -n 's/.*INFO item oid=\([0-9]*\).*/\1/p' | head -n1)
wait "$BOT_PID"
[ -n "$BAG" ] && [ -n "$PACK" ] || die "no backpack or stimpack"

use_from backpack
check_ge "heals_from_backpack" "$(H=$(healed); echo "${H:-0}")" 80 "heal message says '$(healed)'"

use_from bank
check_eq "nothing_from_the_bank" "$(healed)" "" "heal message says '$(healed)'"

finish

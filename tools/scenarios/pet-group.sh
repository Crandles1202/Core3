#!/usr/bin/env bash
# QoL (2026-11-04): /invite on your own pet groups it. The stock invite command refused every non-player target, so the group
# manager's pet path (an owner's pet joins after a quarter second) never ran from the command; a group of the character and
# its pet pays the x1.25 group bonus on every kill like any group. Here the character gets a hireling pet beside it, invites
# it over the real command packet, and the oracle reads the group; then the pet is stored and the group is gone.
# covers: InviteCommand GroupManager pet group
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

bot_bg --wait 20
wait_online || die "$CHAR never came online"
lab "travel:$CHAR:tatooine:5264:113" >/dev/null     # open ground, a no-spawn region
sleep 3
PET=$(lab_kv "petGive:$CHAR" pet); DEVICE=$(lab_kv "petGive:$CHAR" device)
[ -n "$PET" ] && [ "$PET" != "0" ] || die "no pet given"
sleep 7                                              # a pet call lands after the stock five seconds
check_eq "not_grouped_before" "$(lab_kv "group:$CHAR" grouped)" "false"
wait "$BOT_PID"
bot_bg --wait 10 --command invite --target "$PET" --wait 8
wait_online || die "$CHAR never came back online"
sleep 14
G=$(lab "group:$CHAR" | head -n1)
check "invite_grouped_the_pet" "$(grep -q 'grouped=true size=2' <<<"$G" && echo 1 || echo 0)" "$G"
wait "$BOT_PID"
check_eq "invite_accepted" "$(bot_action_status command)" "ok" "$(grep -ao '=> #[0-9]* {"action":"command"[^}]*}' "$BOTLOG" | tail -n1 | cut -c1-160)"
lab "petStore:$CHAR:$DEVICE" >/dev/null
sleep 3
check_eq "group_gone_with_the_pet_stored" "$(lab_kv "group:$CHAR" grouped)" "false"
finish

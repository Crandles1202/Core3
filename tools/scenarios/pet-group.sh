#!/usr/bin/env bash
# QoL (2026-11-04): /invite on your own pet groups it. The stock invite command refused every non-player target, so the group
# manager's pet path (an owner's pet joins after a quarter second) never ran from the command; a group of the character and
# its pet pays the x1.25 group bonus on every kill like any group. On a seat (one login: a logout stores the pet and an
# ownerless pet is refused): a hireling pet beside the character, the real invite packet, the group read from the server;
# the pet stored, the group gone.
# covers: InviteCommand GroupManager pet group
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

SEAT="$REPO/tools/seat"
NAME="labpet-$$"
[ -n "$CHAR" ] || die "no Lab* character on account $BOT_USER (run: swg test bot)"
DEVICE=""
cleanup() { [ -n "$DEVICE" ] && lab "petStore:$CHAR:$DEVICE" >/dev/null 2>&1; "$SEAT" stop "$NAME" >/dev/null 2>&1 || true; }
trap cleanup EXIT

OUT=$("$SEAT" start "$BOT_USER" "$CHAR" --name "$NAME" --timeout 300 2>&1); RC=$?
check_eq "seat_started" "$RC" "0" "$(tail -n1 <<<"$OUT")"
[ "$RC" = 0 ] || { "$SEAT" log "$NAME" 30 | sed 's/^/   client: /'; die "seat did not start"; }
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
cleanup
finish

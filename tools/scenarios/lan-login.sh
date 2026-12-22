#!/usr/bin/env bash
# QoL (2026-11-04): a client on another machine logs in through the host's network address. The galaxy row says 127.0.0.1
# (the desktop client can reach WSL only there), so the login server answers a non-loopback client with the host's own
# address (Core3.Login.LanAddress = auto). Here the bot connects to the login server at the host's LAN address, which makes
# its source address non-loopback, is told the LAN address for the galaxy, and zones in through it.
# covers: LoginServerImplementation AccountManager LoginServer.idl config.lua lan
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

LAN=$(hostname -I 2>/dev/null | awk '{print $1}')
[ -n "$LAN" ] || die "no LAN address on this host"
printf '   %s\n' "host address $LAN"
# the other half: a client on the host itself (loopback) must still be told the row's 127.0.0.1 (the desktop client can
# reach WSL only there, so handing it the LAN address would lock it out)
bot --wait 5
HOME_TOLD=$(grep -a "Galaxy\[" "$BOTLOG" | tail -n1)
check "loopback_client_keeps_127" "$( grep -aq 'address: 127\.0\.0\.1,' <<<"$HOME_TOLD" && echo 1 || echo 0 )" "$HOME_TOLD"
sleep 8
SWG_LOGIN_HOST="$LAN" bot_bg --wait 20
if wait_online 40; then ONLINE=1; else ONLINE=0; fi
check "zoned_in_through_the_lan_address" "$ONLINE" "$CHAR online after a login at $LAN"
wait "$BOT_PID"
TOLD=$(grep -a "Galaxy\[" "$BOTLOG" | grep -a "$LAN" | tail -n1)
check "told_the_lan_address_for_the_galaxy" "$( [ -n "$TOLD" ] && echo 1 || echo 0 )" "${TOLD:-$(grep -a "Galaxy\[" "$BOTLOG" | tail -n1)}"
finish

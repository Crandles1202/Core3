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
SWG_LOGIN_HOST="$LAN" bot_bg --wait 20
if wait_online 40; then ONLINE=1; else ONLINE=0; fi
check "zoned_in_through_the_lan_address" "$ONLINE" "$CHAR online after a login at $LAN"
ANN=$(grep -a "announced at $LAN" "$SWG_ROOT/MMOCoreORB/bin/screenlog.0" 2>/dev/null | tail -n1)
check "login_server_announced_the_lan_address" "$( [ -n "$ANN" ] && echo 1 || echo 0 )" "${ANN:-no announce line in the console}"
wait "$BOT_PID"
finish

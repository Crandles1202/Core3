#!/usr/bin/env bash
# The colour ability and command icons (tools/uipatch, tre-src/ui/fb_icons.json) and the game folder switch: the patched
# ui_styles.inc is checked against the stock one, then `swg live client` and `tre install` run against a
# THROWAWAY game folder, archive and lab directory. Needs no server.
# covers: tre-src/ui tools/uipatch tools/tre tools/swg
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

out=$(python3 "$REPO/tools/uipatch" check 2>&1); rc=$?
printf '%s\n' "$out"
check_eq "offline_check_passes" "$rc" "0"

T=$(mktemp -d) || die "no temporary folder"
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/lab" "$T/client" "$T/live/tre" "$T/server" "$T/assets"
printf '%s\n' "$T/client" > "$T/lab/client-dir"
printf '[ClientGame]\r\nloginServerPort0=44453\r\n' > "$T/client/swgemu_login.cfg"
printf 'bench-build' > "$T/built.tre"; printf 'bench-archive' > "$T/bench.tre"; printf 'live-archive' > "$T/live/tre/finalboss.tre"

sandbox() { env -u SWG_INSTANCE SWG_LABDIR="$T/lab" SWG_LIVE_ROOT="$T/live" SWG_BENCH_ARCHIVE="$T/bench.tre" "$@"; }
client() { cat "$T/client/finalboss.tre" 2>/dev/null; }
port() { sed -n 's/^loginServerPort0=\([0-9]*\).*/\1/p' "$T/client/swgemu_login.cfg"; }
# tre install reads the server's login port from the bench's config: two stand-in benches, so the checks hold whichever
# bench runs the gate (swg exports SWG_BENCH for the second one)
for b in 44453 46453; do mkdir -p "$T/b$b/MMOCoreORB/bin/conf"; printf 'Core3.LoginPort = %s\n' "$b" > "$T/b$b/MMOCoreORB/bin/conf/config-local.lua"; done
install() { sandbox env SWG_BENCH="$T/b44453" "$REPO/tools/tre" install --out "$T/built.tre" --tre-dir "$T/server" "$@"; }
install2() { sandbox env SWG_BENCH="$T/b46453" "$REPO/tools/tre" install --out "$T/built2.tre" --tre-dir "$T/server2" "$@"; }
mkdir -p "$T/server2"; printf 'bench2-build' > "$T/built2.tre"

install >/dev/null
check_eq "install_reaches_a_bench_client" "$(client)" "bench-build"
# the second bench installs for its own server and leaves a game folder that talks to the main bench alone
out=$(install2 2>&1); rc=$?
check_eq "bench2_install_leaves_a_main_bench_client" "$rc|$(client)|$(cat "$T/server2/finalboss.tre")" "0|bench-build|bench2-build" "$(tail -1 <<<"$out" | cut -c1-200)"
check "bench2_install_says_it_skipped_and_why" "$(grep -q 'GAME FOLDER SKIPPED' <<<"$out" && grep -q '44453' <<<"$out" && grep -q '46453' <<<"$out" && echo 1 || echo 0)" "$(tail -1 <<<"$out" | cut -c1-200)"
live_cfg_before=$(cat "$T/client/swgemu_live.cfg" 2>/dev/null)
sed -i 's/^loginServerPort0=.*/loginServerPort0=46453/' "$T/client/swgemu_login.cfg"
out=$(install 2>&1)
check "main_bench_install_leaves_a_bench2_client" "$(grep -q 'GAME FOLDER SKIPPED' <<<"$out" && [ "$(client)" = bench-build ] && echo 1 || echo 0)" "$(tail -1 <<<"$out" | cut -c1-200)"
install2 >/dev/null 2>&1
check_eq "bench2_install_reaches_a_bench2_client" "$(client)" "bench2-build"
sed -i 's/^loginServerPort0=.*/loginServerPort0=12345/' "$T/client/swgemu_login.cfg"
install >/dev/null 2>&1; install2 >/dev/null 2>&1
check_eq "a_client_on_an_unknown_port_is_left_alone_by_both" "$(client)" "bench2-build"
mv "$T/client/swgemu_login.cfg" "$T/client/swgemu_login.cfg.away"
out=$(install 2>&1)
check "a_client_without_a_login_cfg_is_left_alone" "$(grep -q 'GAME FOLDER SKIPPED' <<<"$out" && [ "$(client)" = bench2-build ] && echo 1 || echo 0)"
mv "$T/client/swgemu_login.cfg.away" "$T/client/swgemu_login.cfg"
out=$(install --client "$T/client" 2>&1)
check_eq "install_by_hand_with_client_ignores_the_port" "$(client)|$(cat "$T/lab/client-dir")" "bench-build|$T/client" "$(tail -1 <<<"$out" | cut -c1-200)"
sed -i 's/^loginServerPort0=.*/loginServerPort0=44453/' "$T/client/swgemu_login.cfg"
check "status_names_the_ports" "$(sandbox env SWG_BENCH="$T/b46453" "$REPO/tools/tre" status --out "$T/built2.tre" 2>&1 | grep -q 'client port: 44453 (this server: 46453).*skips' && echo 1 || echo 0)"
install >/dev/null 2>&1
check_eq "install_reaches_a_bench_client_again" "$(client)" "bench-build"
# the server's port as the configs really write it: bare, or in quotes (the main bench's config-local.lua says
# LoginPort = "44453"), config-local over config.lua, the last assignment in a file
cfgport() {   # <config-local.lua text or -> <config.lua text or -> → what tre login-port reads
	local d="$T/cfg/MMOCoreORB/bin/conf"; rm -rf "$T/cfg"; mkdir -p "$d"
	[ "$1" = - ] || printf '%b' "$1" > "$d/config-local.lua"
	[ "$2" = - ] || printf '%b' "$2" > "$d/config.lua"
	sandbox env SWG_BENCH="$T/cfg" "$REPO/tools/tre" login-port 2>&1
}
MAIN='Core3 = {\n\tLoginPort = 44453,\n\tPingPort = 44462,\n}\n'
check_eq "port_unquoted"                      "$(cfgport 'Core3.LoginPort = 46453\n' -)" "46453"
check_eq "port_double_quoted"                 "$(cfgport 'Core3.LoginPort = "46453"\n' -)" "46453"
check_eq "port_single_quoted"                 "$(cfgport "Core3.LoginPort = '46453'\n" -)" "46453"
check_eq "port_quoted_with_spaces_and_crlf"   "$(cfgport '  Core3.LoginPort\t=  " 46453 "  -- second bench\r\n' -)" "46453"
check_eq "port_from_config_lua_table_entry"   "$(cfgport - "$MAIN")" "44453"
check_eq "port_quoted_in_config_lua"          "$(cfgport - 'Core3 = {\n\tLoginPort = "46453",\n}\n')" "46453"
check_eq "quoted_override_wins_over_config"   "$(cfgport 'Core3.LoginPort = "46453"\n' "$MAIN")" "46453"
check_eq "unquoted_override_wins_over_config" "$(cfgport 'Core3.LoginPort = 46453\n' "$MAIN")" "46453"
check_eq "last_assignment_in_a_file_wins"     "$(cfgport 'Core3.LoginPort = "45453"\nCore3.LoginPort = "46453"\n' "$MAIN")" "46453"
check_eq "commented_out_override_is_not_read" "$(cfgport '-- Core3.LoginPort = "46453"\n' "$MAIN")" "44453"
check_eq "local_without_a_port_falls_to_config" "$(cfgport 'Core3.DBSecret = "x"\n' "$MAIN")" "44453"
# QA's case end to end: a bench whose quoted override says 46453 over a 44453 config.lua must not write a 44453 folder
cfgport 'Core3.LoginPort = "46453"\n' "$MAIN" >/dev/null
out=$(sandbox env SWG_BENCH="$T/cfg" "$REPO/tools/tre" install --out "$T/built2.tre" --tre-dir "$T/server2" 2>&1)
check "quoted_override_bench_leaves_a_44453_client" "$(grep -q 'GAME FOLDER SKIPPED.*port 44453.*port 46453' <<<"$out" && [ "$(client)" = bench-build ] && echo 1 || echo 0)" "$(tail -1 <<<"$out" | cut -c1-200)"
# two loginServerPort0 lines: agreeing ones are one port; disagreeing ones are an unknown port for every bench (never
# "the first wins"), and the SKIPPED line says so
printf '[ClientGame]\r\nloginServerPort0=44453\r\nloginServerPort0=44453\r\n' > "$T/client/swgemu_login.cfg"
printf 'other' > "$T/client/finalboss.tre"; install >/dev/null 2>&1
check_eq "two_agreeing_port_lines_are_one_port" "$(client)" "bench-build"
for order in '44453 46453' '46453 44453'; do
	set -- $order; printf '[ClientGame]\r\nloginServerPort0=%s\r\nloginServerPort0=%s\r\n' "$1" "$2" > "$T/client/swgemu_login.cfg"
	printf 'other' > "$T/client/finalboss.tre"
	out=$(install 2>&1); out2=$(install2 2>&1)
	check "disagreeing_port_lines_${1}_first_skip_both_benches" "$([ "$(client)" = other ] && grep -q "GAME FOLDER SKIPPED.*login port unknown.*disagree: $1, $2" <<<"$out" && grep -q "GAME FOLDER SKIPPED.*disagree: $1, $2" <<<"$out2" && echo 1 || echo 0)" "$(tail -1 <<<"$out" | cut -c1-200)"
done
check "status_says_the_port_is_unknown_and_why" "$(sandbox env SWG_BENCH="$T/b44453" "$REPO/tools/tre" status --out "$T/built.tre" 2>&1 | grep -q 'client port: unknown (.*disagree.*skips' && echo 1 || echo 0)"
# the live guard is the stricter one: any line naming the production port keeps even a by-hand install out
printf '[ClientGame]\r\nloginServerPort0=44453\r\nloginServerPort0=45453\r\n' > "$T/client/swgemu_login.cfg"
out=$(install --client "$T/client" 2>&1)
check "a_live_line_among_disagreeing_ones_counts_as_live" "$(grep -q 'LIVE server' <<<"$out" && [ "$(client)" = other ] && echo 1 || echo 0)" "$(tail -1 <<<"$out" | cut -c1-200)"
printf '[ClientGame]\r\nloginServerPort0=44453\r\n' > "$T/client/swgemu_login.cfg"
install >/dev/null 2>&1
check_eq "one_port_line_again_and_the_install_reaches_it" "$(client)" "bench-build"
sandbox "$SWG" live client >/dev/null
check_eq "live_client_gets_the_live_archive" "$(client)|$(port)" "live-archive|45453"
check "install_says_it_left_the_client" "$(install | grep -q 'LIVE server' && echo 1 || echo 0)"
check_eq "bench_install_cannot_overwrite_a_live_client" "$(client)" "live-archive"
check_eq "server_archive_still_installed" "$(cat "$T/server/finalboss.tre")" "bench-build"
sandbox "$SWG" live client --bench >/dev/null
check_eq "bench_client_gets_the_bench_archive" "$(client)|$(port)" "bench-archive|44453"
rm "$T/live/tre/finalboss.tre"
sandbox "$SWG" live client >/dev/null 2>&1
check_eq "no_live_archive_no_switch" "$(client)|$(port)" "bench-archive|44453"

# each step of the switch failing: it must say so, and never leave port and archive apart
printf 'live-archive' > "$T/live/tre/finalboss.tre"
chmod a-w "$T/client"
out=$(sandbox "$SWG" live client 2>&1); rc=$?
chmod u+w "$T/client"
check "unwritable_login_cfg_fails_and_changes_nothing" "$( (( rc != 0 )) && ! grep -q 'loginServerPort0=45453 (' <<<"$out" && [ "$(client)|$(port)" = "bench-archive|44453" ] && echo 1 || echo 0)"
mkdir "$T/client/finalboss.tre.tmp"
sandbox "$SWG" live client >/dev/null 2>&1; rc=$?
rmdir "$T/client/finalboss.tre.tmp"
check "failed_copy_puts_the_port_back" "$( (( rc != 0 )) && [ "$(client)|$(port)" = "bench-archive|44453" ] && echo 1 || echo 0)"
rm -f "$T/client/swgemu_live.cfg"; mkdir "$T/client/swgemu_live.cfg"
out=$(sandbox "$SWG" live client 2>&1); rc=$?
rmdir "$T/client/swgemu_live.cfg"
check "failed_cfg_patch_is_reported_as_switched" "$( (( rc != 0 )) && grep -q 'are switched, but' <<<"$out" && [ "$(client)|$(port)" = "live-archive|45453" ] && echo 1 || echo 0)"

# "is the game running" before the game's saved options file is rewritten: a stubbed tasklist that says yes, says no,
# fails, is missing, or lists thousands of processes first. Only "no" may touch the file; "cannot tell" must fail.
mkdir -p "$T/stub"
mopt="$T/client/swgemu_machineoptions.iff"
ids() { python3 -c 'import struct,sys; d=open(sys.argv[1],"rb").read(); i=d.find(b"drawNetworkIds"); print(struct.unpack("<i", d[i-24:i-20])[0])' "$mopt"; }
fresh() { python3 -c 'import struct,sys; k=b"ClientUserInterface\0drawNetworkIds\0"; open(sys.argv[1],"wb").write(b"FORM\0\0\0\0OPTN"+b"INT "+struct.pack(">I",4+len(k))+struct.pack("<i",int(sys.argv[2]))+k)' "$mopt" "$1"; }
stub() { printf '#!/bin/sh\n%s\n' "$2" > "$T/stub/$1"; chmod +x "$T/stub/$1"; }
stub no      "printf 'Image Name   PID\\r\\nSystem   4\\r\\nexplorer.exe   812\\r\\n'"
stub yes     "printf 'Image Name   PID\\r\\nexplorer.exe   812\\r\\nSWGEmu.exe   4242\\r\\n'"
stub yesbig  "printf 'Image Name   PID\\r\\nswgemu.EXE   4242\\r\\n'; i=0; while [ \$i -lt 20000 ]; do echo \"svchost.exe   \$i Services 0 12,345 K\"; i=\$((i+1)); done"
stub fails   "echo 'ERROR: access denied' >&2; exit 1"
stub empty   "exit 0"
stub garbage "echo 'wsl: interop is disabled'"
rm -rf "$T/client/swgemu_live.cfg"; sandbox "$SWG" live client --bench >/dev/null 2>&1   # a clean bench-pointed folder to start from
tasklist_case() {   # <check name> <stub> <want: ids after | rc 0 or fail>
	fresh 1
	local out rc=0; out=$(sandbox env SWG_TASKLIST="$T/stub/$2" "$SWG" live client 2>&1) || rc=$?
	check_eq "$1" "$(ids)|$( (( rc == 0 )) && echo ok || echo fail )" "$3" "$(grep -i 'running\|floating' <<<"$out" | head -1 | cut -c1-160)"
	sandbox env SWG_TASKLIST="$T/stub/no" "$SWG" live client --bench >/dev/null 2>&1
}
tasklist_case "game_closed_switches_the_ids"           no      "0|ok"
tasklist_case "game_running_leaves_the_file"           yes     "1|ok"
tasklist_case "game_running_in_a_long_list_is_seen"    yesbig  "1|ok"
tasklist_case "tasklist_failing_is_cannot_tell"        fails   "1|fail"
tasklist_case "tasklist_missing_is_cannot_tell"        nowhere "1|fail"
tasklist_case "tasklist_silent_is_cannot_tell"         empty   "1|fail"
tasklist_case "tasklist_garbage_is_cannot_tell"        garbage "1|fail"
rm -f "$mopt"; sandbox "$SWG" live client >/dev/null 2>&1   # back to the live-pointed folder the next block expects

# the deploy side (swg live sync runs the same step as deploy), in a throwaway copy of the tools with a fake bench, so
# nothing real is read or written
F="$T/repo"; mkdir -p "$F/tools" "$F/MMOCoreORB/bin/scripts" "$F/MMOCoreORB/bin/conf" "$F/MMOCoreORB/bin/tre" "$T/live/bin" "$T/home"
# the lock reads ui/ui_styles.inc by its bytes: the fake bench has the tools and lists that rebuild it, and the file
# packed below is the colour-icon file of this checkout
fake_ui_tools "$F"; ui_styles_kinds "$T"; printf 'x' > "$F/MMOCoreORB/bin/core3"
fake() { sandbox env -u SWG_ICONS_APPROVED -u SWG_LAYOUT_APPROVED -u SWG_PALETTES_APPROVED HOME="$T/home" "$@"; }
printf 'deployed-archive-not-a-tre' > "$F/MMOCoreORB/bin/tre/finalboss.tre"
pack() { python3 - "$F/tools/tre" "$F/MMOCoreORB/bin/tre/finalboss.tre" "$1" "${2:-}" <<'PY'
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True
ld = importlib.machinery.SourceFileLoader("tre", sys.argv[1]); tre = importlib.util.module_from_spec(importlib.util.spec_from_loader("tre", ld)); ld.exec_module(tre)
open(sys.argv[2], "wb").write(tre.tre_write({sys.argv[3]: open(sys.argv[4], "rb").read() if sys.argv[4] else b"x" * 64}))
PY
}
pack string/fb_probe.stf
fake "$F/tools/swg" live sync >/dev/null 2>&1
check "deploy_updates_a_live_pointed_client" "$(cmp -s "$F/MMOCoreORB/bin/tre/finalboss.tre" "$T/client/finalboss.tre" && echo 1 || echo 0)"
pack ui/ui_styles.inc "$T/styles.icons"
out=$(fake "$F/tools/swg" live sync 2>&1); rc=$?
check "deploy_refuses_unapproved_ui" "$( (( rc != 0 )) && grep -q 'not approved' <<<"$out" && ! cmp -s "$F/MMOCoreORB/bin/tre/finalboss.tre" "$T/live/tre/finalboss.tre" && echo 1 || echo 0)"
fake env SWG_ICONS_APPROVED=1 "$F/tools/swg" live sync >/dev/null 2>&1
check "approved_ui_deploys" "$(cmp -s "$F/MMOCoreORB/bin/tre/finalboss.tre" "$T/live/tre/finalboss.tre" && echo 1 || echo 0)"
# the yes is for the icons, not for the file name: a ui_styles.inc that is not the icon file stays out even with it
pack ui/ui_styles.inc; rm -f "$T/live/tre/finalboss.tre"
out=$(fake env SWG_ICONS_APPROVED=1 "$F/tools/swg" live sync 2>&1); rc=$?
check "icons_yes_does_not_cover_another_styles_file" "$( (( rc != 0 )) && grep -q 'judged by what it holds' <<<"$out" && [ ! -e "$T/live/tre/finalboss.tre" ] && echo 1 || echo 0)"

# a build without the icon sheets fails and writes no archive
msg=$(SWG_UI_ASSETS="$T/assets" "$REPO/tools/tre" build --out "$T/none.tre" 2>&1); rc=$?
check "build_without_sheets_fails_loudly" "$( (( rc != 0 )) && grep -q 'ICON SHEETS NOT USABLE' <<<"$msg" && echo 1 || echo 0)"
check "and_writes_no_archive" "$([ ! -e "$T/none.tre" ] && echo 1 || echo 0)"
finish

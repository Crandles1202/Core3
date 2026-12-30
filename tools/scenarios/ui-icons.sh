#!/usr/bin/env bash
# The colour ability icons (tools/uipatch, tre-src/ui/fb_icons.json) and the game folder switch: the patched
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
install() { sandbox "$REPO/tools/tre" install --out "$T/built.tre" --tre-dir "$T/server"; }

install >/dev/null
check_eq "install_reaches_a_bench_client" "$(client)" "bench-build"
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

# a build without the icon sheets fails and writes no archive
msg=$(SWG_UI_ASSETS="$T/assets" "$REPO/tools/tre" build --out "$T/none.tre" 2>&1); rc=$?
check "build_without_sheets_fails_loudly" "$( (( rc != 0 )) && grep -q 'ICON SHEETS NOT USABLE' <<<"$msg" && echo 1 || echo 0)"
check "and_writes_no_archive" "$([ ! -e "$T/none.tre" ] && echo 1 || echo 0)"
finish

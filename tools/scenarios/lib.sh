#!/usr/bin/env bash
#
# lib.sh — helpers for tools/scenarios/*.sh (sourced, not executed).
#
# A scenario drives the game with two hands:
#   bot  …   core3client as $BOT_USER / $CHAR  (acts: commands, radials, conversations, waits)
#   lab  …   runLuaFunction FbLabTests:<fn>:<args> on the server console (observes / sets up state)
# and reports with check/finish, printing PASS/FAIL lines that tools/swg understands.
#
# Env: SWG_BOT_USER (claude-player), SWG_BOT_CHAR (newest Lab* character of that account),
#      SWG_LABDIR (~/.swg-lab), SWG_LOGIN_HOST/PORT.

set -uo pipefail

SCENARIO_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
SWG=${SWG:-$SCENARIO_DIR/../swg}
REPO=$(cd "$SCENARIO_DIR/../.." && pwd)
BENCH=${SWG_BENCH:-$(git -C "$REPO" worktree list --porcelain 2>/dev/null | head -n1 | sed 's/^worktree //')}; [ -n "$BENCH" ] || BENCH=$REPO   # swg exports SWG_BENCH for the instance it runs (bench2 is a clone of its own)
BIN=${SWG_BIN:-$BENCH/MMOCoreORB/bin}   # the server and its client live in the bench, not in an agent's worktree (swg exports SWG_BIN for the instance it runs)
LABDIR=${SWG_LABDIR:-$HOME/.swg-lab}
BOT_USER=${SWG_BOT_USER:-claude-player}
PASSFILE="$LABDIR/$BOT_USER.pass"
SCENARIO=${SCENARIO:-$(basename "${BASH_SOURCE[1]:-scenario}" .sh)}
BOTLOG="$LABDIR/scenario-$SCENARIO.bot.log"

# db_name → the instance's MySQL database: SWG_DBNAME, else by SWG_INSTANCE (bench swgemu, live swgemu_live, bench2 swgemu_bench2).
# bench2 is a copy of the main database, so a character created on the main bench since does not exist there: asking
# the main database for the newest Lab character made every scenario of a bench2 gate log in as a ghost (2026-10-26).
db_name() {
	if [ -n "${SWG_DBNAME:-}" ]; then echo "$SWG_DBNAME"; return; fi
	case "${SWG_INSTANCE:-bench}" in
		bench|"") echo swgemu ;;
		live) echo swgemu_live ;;
		bench2) echo swgemu_bench2 ;;
		*) echo "lib.sh: unknown SWG_INSTANCE '$SWG_INSTANCE'" >&2; exit 2 ;;
	esac
}
CHAR=${SWG_BOT_CHAR:-$(mysql -N "$(db_name)" -e "SELECT c.firstname FROM characters c JOIN accounts a ON a.account_id = c.account_id WHERE a.username = '$BOT_USER' AND c.firstname LIKE 'Lab%' ORDER BY c.character_oid DESC LIMIT 1" 2>/dev/null)}

_pass=0; _fail=0
# A Lua error inside a handler does not fail any check by itself (the state writes before it have already happened), so
# finish() also reads the console log lines written while the scenario ran.
SERVER_LOG="$BIN/screenlog.0"
_log_start=$(wc -l 2>/dev/null <"$SERVER_LOG" || echo 0)

say()  { printf '%s\n' "$*"; }
die()  { printf 'FAIL %s — %s\n' "$SCENARIO.aborted" "$*"; _fail=$((_fail + 1)); finish; }   # an abort is a failure, or a gate passes it

# check <name> <0|1> [detail]
check() {
	local name=$1 ok=$2 detail=${3:-}
	if [ "$ok" = 1 ] || [ "$ok" = 0 -a -z "$ok" ]; then :; fi
	if [ "$ok" = 1 ]; then
		say "PASS $SCENARIO.$name${detail:+ — $detail}"; _pass=$((_pass + 1))
	else
		say "FAIL $SCENARIO.$name${detail:+ — $detail}"; _fail=$((_fail + 1))
	fi
}

# check_gt <name> <a> <b> [detail] : a > b
check_gt() { check "$1" "$( [ "${2:-0}" -gt "${3:-0}" ] && echo 1 || echo 0 )" "${4:-$2 > $3}"; }
check_ge() { check "$1" "$( [ "${2:-0}" -ge "${3:-0}" ] && echo 1 || echo 0 )" "${4:-$2 >= $3}"; }
check_eq() { check "$1" "$( [ "${2:-}" = "${3:-}" ] && echo 1 || echo 0 )" "${4:-$2 == $3}"; }

# new_lua_errors → the "[LuaFunction] ERROR" lines the console got since the scenario started
new_lua_errors() {
	[ -r "$SERVER_LOG" ] || return 0
	local from=$_log_start
	[ "$(wc -l <"$SERVER_LOG")" -ge "$from" ] || from=0   # rotated: the server restarted under us
	tail -n +"$((from + 1))" "$SERVER_LOG" | grep -a 'LuaFunction\] ERROR'
}

finish() {
	local errs; errs=$(new_lua_errors)
	[ -z "$errs" ] || check "no_lua_errors" 0 "$(wc -l <<<"$errs") new: $(head -n3 <<<"$errs" | cut -c1-260 | tr '\n' ' ')"
	say "INFO summary: $SCENARIO $_pass passed, $_fail failed"
	[ "$_fail" = 0 ] && exit 0 || exit 1
}

# lab <fn[:args]> [timeout]  → prints the INFO/ERROR lines the Lua helper produced
lab() {
	# the console runs commands on the main thread; during a delta save or a busy world the output can
	# arrive after the capture window closes — in that case ask once more
	local raw try
	for try in 1 2; do
		raw=$("$SWG" cmd "runLuaFunction FbLabTests:$1" --timeout "${2:-8}")
		grep -aq 'runLuaFunction FbLabTests:[A-Za-z]*: result=' <<<"$raw" && break   # the function ran to the end
		sleep 2
	done
	printf '%s\n' "$raw" | grep -aE '^(INFO|ERROR) ' | grep -av '^INFO FbLabTests start' || true
}

# lab_kv <fn[:args]> <key>  → value of key=… from the helper's INFO line
lab_kv() { lab "$1" | sed -n "s/.*[[:space:]]$2=\([^[:space:]]*\).*/\1/p" | head -n1; }

# ham <pool>  → current value of health|action|mind for $CHAR
ham() { lab "ham:$CHAR" | sed -n "s/.*[[:space:]]$1=\([0-9]*\)\/.*/\1/p" | head -n1; }

# login_port → the bot's login port: SWG_LOGIN_PORT, else by SWG_INSTANCE (bench 44453, live 45453, bench2 46453)
login_port() {
	if [ -n "${SWG_LOGIN_PORT:-}" ]; then echo "$SWG_LOGIN_PORT"; return; fi
	case "${SWG_INSTANCE:-bench}" in
		bench|"") echo 44453 ;;
		live) echo 45453 ;;
		bench2) echo 46453 ;;
		*) die "unknown SWG_INSTANCE '$SWG_INSTANCE'" ;;
	esac
}

# bot <core3client action flags…>  (foreground; log in $BOTLOG). Returns the client's exit code.
bot() {
	[ -r "$PASSFILE" ] || die "no credentials at $PASSFILE"
	[ -n "$CHAR" ] || die "no Lab* character on account $BOT_USER (run: swg test bot)"
	( cd "$BIN" && CORE3_CLIENT_PASSWORD="$(cat "$PASSFILE")" ./core3client \
		--username "$BOT_USER" --login-host "${SWG_LOGIN_HOST:-127.0.0.1}" --login-port "$(login_port)" \
		--character-firstname "$CHAR" "$@" >"$BOTLOG" 2>&1 )
}

# bot_bg <flags…>  → background client, pid in $BOT_PID
bot_bg() { bot "$@" & BOT_PID=$!; }

# wait_online [seconds]  → 0 once the server reports $CHAR online
_revived=0
wait_online() {
	local i
	for i in $(seq 1 "${1:-40}"); do
		if lab "isOnline:$CHAR" 5 | grep -aq "^INFO online"; then
			# the character is shared by every scenario of a gate: one left dead by an earlier one (the Knight trial's
			# enemy, 2026-10-22) failed everything after it, so the first login of a scenario puts it back on its feet
			lab "revive:$CHAR" 5 >/dev/null 2>&1   # every login: a wandering raider can kill a parked character between sessions
			return 0
		fi
		sleep 1
	done
	return 1
}

# bot_action_status <actionName>  → "ok" / "failed" / "skipped" for that action in the last client log
# status of the last action of a kind, from the client's end-of-run "=> #N {...}" results (falls
# back to any JSON line for older client builds, which only dumped the pre-run plan)
bot_action_status() {
	local line
	line=$(grep -ao "=> #[0-9]* {\"action\":\"$1\"[^}]*}" "$BOTLOG" | tail -n1)
	[ -n "$line" ] || line=$(grep -ao "{\"action\":\"$1\"[^}]*}" "$BOTLOG" | tail -n1)
	printf '%s\n' "$line" | sed -n 's/.*"status":"\([a-z]*\)".*/\1/p'
}
# count end-of-run results of a kind with a given status (ok|failed|skipped)
bot_action_count() { grep -ao "=> #[0-9]* {\"action\":\"$1\"[^}]*\"status\":\"$2\"" "$BOTLOG" | wc -l; }

bot_errors() { grep -a "ERROR" "$BOTLOG" | sed 's/^/   bot: /'; }

# A throwaway copy of the tools that judge an archive's UI files (the production lock reads ui/ui_styles.inc by its
# bytes, which takes tools/uipatch, the lists under tre-src/ui and the game's own archives), for a scenario that runs
# `swg live sync` against a fake bench: fake_ui_tools <dir>. And the ui_styles.inc this checkout builds, one file per
# kind: ui_styles_kinds <dir> writes <dir>/styles.{stock,icons,palettes,both} and, with the custom shapes' list there,
# each of them again with the shapes: styles.{shapes,icons+shapes,palettes+shapes,icons+palettes+shapes}.
fake_ui_tools() {
	mkdir -p "$1/tools" "$1/tre-src/ui" "$1/MMOCoreORB/bin/conf"
	cp "$REPO/tools/swg" "$REPO/tools/tre" "$REPO/tools/uipatch" "$REPO/tools/worldedit" "$REPO/tools/lotsurvey" "$1/tools/"
	cp "$REPO"/tre-src/ui/fb_*.json "$1/tre-src/ui/"
	[ -d "$REPO/tre-src/ui-art" ] && cp -r "$REPO/tre-src/ui-art" "$1/tre-src/"
	cp "$REPO/MMOCoreORB/bin/conf/config.lua" "$1/MMOCoreORB/bin/conf/"
	printf 'TrePath = "%s"\n' "$(dirname "$("$REPO/tools/tre" bench-archive)")" > "$1/MMOCoreORB/bin/conf/config-local.lua"
}
# The custom shapes' master switch in this checkout's list (on | off; off without a list), and a styles kind as the
# normal build makes it in that state: ui_kind icons+palettes -> icons+palettes, or icons+palettes+shapes when on.
# ui_styles_file <dir> <kind> -> the file ui_styles_kinds wrote for that kind. UI_SHAPES_YES is the approval the
# normal archive needs on top of the others in that state (empty while the shapes are off).
ui_shapes_master() { python3 -c 'import json,sys
try: print(json.load(open(sys.argv[1]))["shapes"])
except OSError: print("off")' "$REPO/tre-src/ui/fb_shapes.json"; }
ui_kind() { if [ "$(ui_shapes_master)" = on ]; then [ "$1" = stock ] && echo shapes || echo "$1+shapes"; else echo "$1"; fi; }
ui_styles_file() { [ "$2" = icons+palettes ] && echo "$1/styles.both" || echo "$1/styles.$2"; }
ui_shapes_yes() { [ "$(ui_shapes_master)" = on ] && echo SWG_SHAPES_APPROVED=1 || echo SWG_UNUSED=1; }
ui_styles_kinds() {
	python3 - "$REPO/tools/uipatch" "$1" <<'PY'
import importlib.machinery, importlib.util, os, sys
sys.dont_write_bytecode = True
ld = importlib.machinery.SourceFileLoader("uipatch", sys.argv[1]); up = importlib.util.module_from_spec(importlib.util.spec_from_loader("uipatch", ld)); ld.exec_module(up)
for kind, text in up.styles_variants(os.path.join(up.REPO, "tre-src")).items():
    open(os.path.join(sys.argv[2], "styles." + {"icons+palettes": "both"}.get(kind, kind)), "wb").write(text.encode("latin-1"))
PY
}

# Clear skies before every scenario (the sandstorm scenario sets its own afterwards): a natural Tatooine storm sends
# Tusken raiders to the outskirts where scenarios park their characters, and a dead character fails everything.
# SWG_OFFLINE=1 (a scenario that needs no server, run by hand while someone else holds the bench): no console call at all.
if [ "${SCENARIO:-}" != "sandstorm" ] && [ -z "${SWG_OFFLINE:-}" ]; then lab "weatherSet:tatooine:0" 8 >/dev/null 2>&1 || true; fi

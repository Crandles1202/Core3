#!/usr/bin/env bash
# The HUD layout (tools/uipatch, tre-src/ui/fb_layout.json): the patched ground HUD files are checked against the stock
# ones and the screen arithmetic is done at three sizes, the real archive is built into a throwaway file and read back,
# and the production lock is tried with every mix of UI files and approvals against a fake bench and live folder
# (also: thousands of files, upper-case paths, UI art under texture/).
# Needs no server and touches no game folder. What it cannot see: the game client drawing any of it.
# covers: tre-src/ui tools/uipatch tools/tre tools/swg
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

out=$(python3 "$REPO/tools/uipatch" check-layout 2>&1); rc=$?
printf '%s\n' "$out"
check_eq "offline_check_passes" "$rc" "0"
check "offline_check_ran" "$(( $(grep -c '^PASS ui-layout\.' <<<"$out") >= 40 ))"

T=$(mktemp -d) || die "no temporary folder"
trap 'rm -rf "$T"' EXIT

# the archive as swg start would build it, into a throwaway file
msg=$("$REPO/tools/tre" build --out "$T/built.tre" 2>&1); rc=$?
check_eq "archive_builds" "$rc" "0" "$(tail -1 <<<"$msg")"
list=$("$REPO/tools/tre" list "$T/built.tre" 2>/dev/null)
check_eq "archive_has_the_eight_hud_files" "$(grep -c '^ui/ui_\(ground_hud\|pda\)' <<<"$list")" "8"
check_eq "and_the_icon_file" "$(grep -c '^ui/ui_styles\.inc ' <<<"$list")" "1"
check_eq "and_no_other_ui_file" "$(grep -c '^ui/' <<<"$list")" "9"
check_eq "the_lists_are_not_packed" "$(grep -c 'fb_layout\|fb_icons' <<<"$list")" "0"
"$REPO/tools/tre" extract "$T/built.tre" ui/ui_ground_hud_toolbar.inc --out "$T/toolbar.inc" >/dev/null 2>&1
check "toolbar_sits_bottom_centre_in_the_archive" "$(grep -q "PackLocation='cfc,fff'" "$T/toolbar.inc" && grep -q "CellSize='48,48'" "$T/toolbar.inc" && echo 1 || echo 0)"

# another chat is one entry in the list: each choice builds, and an unknown one stops the build
mkdir -p "$T/src/ui"
for chat in collapsed fade stock nonsense; do
	python3 - "$REPO/tre-src/ui/fb_layout.json" "$T/src/ui/fb_layout.json" "$chat" <<'PY'
import json, sys
d = json.load(open(sys.argv[1])); d["chat"] = sys.argv[3]; json.dump(d, open(sys.argv[2], "w"))
PY
	got=$(python3 - "$REPO/tools/uipatch" "$T/src" <<'PY' 2>&1
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True
ld = importlib.machinery.SourceFileLoader("uipatch", sys.argv[1]); up = importlib.util.module_from_spec(importlib.util.spec_from_loader("uipatch", ld)); ld.exec_module(up)
text = up.layout_apply(sys.argv[2], {})["ui/ui_ground_hud_chat_window.inc"].decode("latin-1")
els = up.tree(text)[1]
print("collapsing=%s fade=%s" % (els["ChatWindow.collapsing"].attrs.get("Visible", "true"), els["ChatWindow"].attrs["OnDisableEffector"]))
PY
)
	case $chat in
		collapsed) check_eq "chat_collapsed_hides_the_scrollback" "$got" "collapsing=false fade=/effectors.fadethreequarter" ;;
		fade)      check_eq "chat_fade_fades_the_whole_window" "$got" "collapsing=true fade=/effectors.fadeout" ;;
		stock)     check_eq "chat_stock_is_the_games_own" "$got" "collapsing=true fade=/effectors.fadethreequarter" ;;
		nonsense)  check "unknown_chat_choice_stops_the_build" "$(grep -q 'NOT BUILT' <<<"$got" && echo 1 || echo 0)" ;;
	esac
done

# the production lock (swg live sync runs the same step as deploy), in a throwaway copy of the tools with a fake bench
F="$T/repo"; mkdir -p "$F/tools" "$F/MMOCoreORB/bin/scripts" "$F/MMOCoreORB/bin/conf" "$F/MMOCoreORB/bin/tre" "$T/live/bin" "$T/live/tre" "$T/home" "$T/lab" "$T/client"
cp "$REPO/tools/swg" "$REPO/tools/tre" "$F/tools/"; printf 'x' > "$F/MMOCoreORB/bin/core3"
printf '%s\n' "$T/client" > "$T/lab/client-dir"
printf '[ClientGame]\r\nloginServerPort0=44453\r\n' > "$T/client/swgemu_login.cfg"
SRC="$F/MMOCoreORB/bin/tre/finalboss.tre"; DST="$T/live/tre/finalboss.tre"
pack() { python3 - "$F/tools/tre" "$SRC" "$@" <<'PY'
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True
ld = importlib.machinery.SourceFileLoader("tre", sys.argv[1]); tre = importlib.util.module_from_spec(importlib.util.spec_from_loader("tre", ld)); ld.exec_module(tre)
open(sys.argv[2], "wb").write(tre.tre_write({n: (n * 8).encode() for n in sys.argv[3:]}))
PY
}
sync() { env -u SWG_INSTANCE -u SWG_ICONS_APPROVED -u SWG_LAYOUT_APPROVED SWG_LABDIR="$T/lab" SWG_LIVE_ROOT="$T/live" HOME="$T/home" "$@" "$F/tools/swg" live sync 2>&1; }
went() { cmp -s "$SRC" "$DST" && echo 1 || echo 0; }
# try <name> <expect went 0|1> <env...> -- <files...>
try() {
	local name=$1 want=$2; shift 2
	local envs=(env)
	while [ "$1" != -- ]; do envs+=("$1"); shift; done; shift
	pack "$@"; rm -f "$DST"
	local out; out=$(sync "${envs[@]}")
	check_eq "lock.$name" "$(went)" "$want" "$(tail -1 <<<"$out" | cut -c1-200)"
	LAST=$out
}
try no_ui_deploys                1 -- string/fb_probe.stf
try layout_alone_is_refused      0 -- string/fb_probe.stf ui/ui_ground_hud_toolbar.inc
check "lock.refusal_names_the_layout" "$(grep -q 'HUD layout' <<<"$LAST" && grep -q 'layout-approved' <<<"$LAST" && echo 1 || echo 0)"
try icons_yes_does_not_cover_it  0 SWG_ICONS_APPROVED=1 -- ui/ui_ground_hud_toolbar.inc
try layout_yes_deploys_it        1 SWG_LAYOUT_APPROVED=1 -- ui/ui_ground_hud_toolbar.inc
try any_other_ui_file_is_refused 0 -- ui/ui_options.inc
try pda_file_is_refused          0 SWG_ICONS_APPROVED=1 -- ui/ui_pda.inc
try icons_alone_still_refused    0 -- ui/ui_styles.inc
try layout_yes_does_not_cover_icons 0 SWG_LAYOUT_APPROVED=1 -- ui/ui_styles.inc
try icons_yes_deploys_icons      1 SWG_ICONS_APPROVED=1 -- ui/ui_styles.inc
try both_need_both__none         0 -- ui/ui_styles.inc ui/ui_ground_hud.inc
check "lock.refusal_names_both" "$(grep -q 'colour icons' <<<"$LAST" && grep -q 'HUD layout' <<<"$LAST" && echo 1 || echo 0)"
try both_need_both__icons_only   0 SWG_ICONS_APPROVED=1 -- ui/ui_styles.inc ui/ui_ground_hud.inc
try both_need_both__layout_only  0 SWG_LAYOUT_APPROVED=1 -- ui/ui_styles.inc ui/ui_ground_hud.inc
try both_yes_deploys_both        1 SWG_ICONS_APPROVED=1 SWG_LAYOUT_APPROVED=1 -- ui/ui_styles.inc ui/ui_ground_hud.inc
# many files: the old check piped grep into grep -q, which under pipefail read a long list as "nothing found"
many=(); for i in $(seq 1 2000); do many+=("ui/fb_filler_$i.inc"); done
try two_thousand_ui_files_are_refused 0 -- "${many[@]}"
try two_thousand_with_icons_yes_still_refused 0 SWG_ICONS_APPROVED=1 -- ui/ui_styles.inc "${many[@]}"
try two_thousand_with_layout_yes_deploy 1 SWG_LAYOUT_APPROVED=1 -- "${many[@]}"
# the game looks paths up without regard to case
try uppercase_folder_is_refused       0 -- UI/ui_ground_hud_toolbar.inc
try mixed_case_folder_is_refused      0 SWG_ICONS_APPROVED=1 -- Ui/Ui_Options.INC
try uppercase_icon_file_is_icons      0 SWG_LAYOUT_APPROVED=1 -- UI/UI_STYLES.INC
try uppercase_icon_file_with_icons_yes 1 SWG_ICONS_APPROVED=1 -- UI/UI_STYLES.INC
try backslash_path_is_refused         0 -- 'ui\ui_ground_hud.inc'
# UI art outside ui/: the icon sheets go with the icons, any other UI texture with the layout, other textures are free
try icon_sheet_alone_is_refused       0 -- texture/ui_new_icons_temp.dds
try icon_sheet_is_not_layout          0 SWG_LAYOUT_APPROVED=1 -- texture/ui_new_icons_temp.dds
try icon_sheet_with_icons_yes         1 SWG_ICONS_APPROVED=1 -- texture/ui_new_icons_temp.dds ui/ui_styles.inc
try other_ui_art_is_refused           0 SWG_ICONS_APPROVED=1 -- texture/ui_rebel_final.dds
try other_ui_art_any_case_is_refused  0 -- Texture/UI_Rebel_Final.DDS
try other_ui_art_with_layout_yes      1 SWG_LAYOUT_APPROVED=1 -- texture/ui_rebel_final.dds
try a_texture_that_is_not_ui_deploys  1 -- texture/fb_poster.dds string/fb_probe.stf
printf 'not-a-tre' > "$SRC"; rm -f "$DST"; sync env >/dev/null
check_eq "lock.unreadable_archive_is_refused" "$(went)" "0"
# the real archive of this branch: refused until both are approved
cp "$T/built.tre" "$SRC"; rm -f "$DST"; sync env SWG_ICONS_APPROVED=1 >/dev/null
check_eq "lock.this_branchs_archive_is_refused_with_icons_only" "$(went)" "0"
finish

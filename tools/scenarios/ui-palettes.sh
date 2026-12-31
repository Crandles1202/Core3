#!/usr/bin/env bash
# The three theme palettes (tools/uipatch, tre-src/ui/fb_palettes.json): Imperial and Rebel recoloured in place and
# Pirate added to the game's own ui/ui_styles.inc, ground and space. The palettes are checked against the stock file
# (every key filled, the bars' colours kept, the other thirteen palettes and the rest of the file untouched, the review's
# colour rules), the real archive is built into a throwaway file and read back, the production lock is tried with every
# mix of the icons, the palettes and their approvals against a fake bench and live folder, and the default-theme line of
# user.cfg is switched on and off in a THROWAWAY game folder.
# Needs no server and touches no game folder. What it cannot see: the game client drawing any of it.
# covers: tre-src/ui tools/uipatch tools/tre tools/swg
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# Chuck's real game folder is only ever looked at here, to prove nothing below wrote to it
REAL=$(cat "${SWG_LABDIR:-$HOME/.swg-lab}/client-dir" 2>/dev/null)
real_state() { [ -n "$REAL" ] && [ -d "$REAL" ] && (cd "$REAL" && sha256sum user.cfg finalboss.tre swgemu_login.cfg 2>/dev/null | sha256sum | cut -c1-16) || echo none; }
real_before=$(real_state)

out=$(python3 "$REPO/tools/uipatch" check-palettes 2>&1); rc=$?
printf '%s\n' "$out"
check_eq "offline_check_passes" "$rc" "0"
check "offline_check_ran" "$(( $(grep -c '^PASS ui-palettes\.' <<<"$out") >= 90 ))"
# every rule has a check of its own (a renamed or dropped check must not pass unseen)
for name in list_is_what_the_generator_writes three_themes imperial_and_rebel_replace_the_stock_ones_and_pirate_is_new \
	the_rest_of_the_file_is_untouched ground.the_other_13_stock_palettes_are_byte_identical space.the_other_13_stock_palettes_are_byte_identical \
	ground.sixteen_palettes_with_pirate_last space.sixteen_palettes_with_pirate_last without_the_list_the_file_is_the_icons_one \
	the_built_file_is_known_as_icons_and_palettes a_changed_file_is_not_known \
	pirate.edges_are_the_darker_brass pirate.highlight_stands_out_from_the_edges pirate.pale_gold_is_kept_off_everything_but_text \
	pirate.stays_dusky rebel.small_text_sits_on_the_dark_base themes_are_looks_only; do
	check_eq "offline.$name" "$(grep -c "^PASS ui-palettes\.$name\( \|\$\)" <<<"$out")" "1"
done
for theme in imperial rebel pirate; do
	for ns in ground space; do
		for name in every_key_is_filled every_colour_is_a_colour health_is_red_action_green_mind_blue kept_keys_are_the_stock_values \
			what_every_stock_palette_agrees_on_is_kept \
			focus_keys_take_the_highlight owned_keys_take_the_light_neutral owned_is_never_the_highlight text_on_an_owned_box_is_readable \
			text_is_the_theme_text disabled_text_is_a_mid_tone small_text_is_readable_on_its_grounds buttons_and_list_lines_are_not_text \
			bar_trough_is_near_black; do
			check_eq "offline.$theme.$ns.$name" "$(grep -c "^PASS ui-palettes\.$theme\.$ns\.$name\( \|\$\)" <<<"$out")" "1"
		done
	done
	check_eq "offline.$theme.space.no_key_is_left_at_the_template_colour" "$(grep -c "^PASS ui-palettes\.$theme\.space\.no_key_is_left_at_the_template_colour" <<<"$out")" "1"
done

T=$(mktemp -d) || die "no temporary folder"
trap 'rm -rf "$T"' EXIT
ui_styles_kinds "$T"
kind() { python3 "$REPO/tools/uipatch" styles-kind "$1" 2>/dev/null; }

# the archive as swg start would build it, into a throwaway file, and the packed files read back
msg=$("$REPO/tools/tre" build --out "$T/built.tre" 2>&1); rc=$?
check_eq "archive_builds" "$rc" "0" "$(tail -1 <<<"$msg")"
list=$("$REPO/tools/tre" list "$T/built.tre" 2>/dev/null)
check_eq "the_list_is_not_packed" "$(grep -c 'fb_palettes' <<<"$list")" "0"
check_eq "one_styles_file" "$(grep -c '^ui/ui_styles\.inc ' <<<"$list")" "1"
"$REPO/tools/tre" extract "$T/built.tre" ui/ui_styles.inc --out "$T/packed.inc" >/dev/null 2>&1
# (with the custom shapes switched on in fb_shapes.json the normal archive carries them too: ui_kind adds them)
BOTH=$(ui_kind icons+palettes)
check "packed_file_is_the_icons_and_the_palettes" "$(cmp -s "$T/packed.inc" "$(ui_styles_file "$T" "$BOTH")" && echo 1 || echo 0)" "$BOTH"
check_eq "packed_file_is_known_as_both" "$(kind "$T/built.tre")" "$BOTH"
mkdir -p "$T/packed/ui"
for f in $(grep -o '^ui/ui_\(ground_hud\|pda\)[a-z_]*\.inc' <<<"$list"); do
	"$REPO/tools/tre" extract "$T/built.tre" "$f" --out "$T/packed/$f" >/dev/null 2>&1
done
got=$(python3 - "$REPO/tools/uipatch" "$T" <<'PY' 2>&1
import importlib.machinery, importlib.util, os, sys
sys.dont_write_bytecode = True
ld = importlib.machinery.SourceFileLoader("uipatch", sys.argv[1]); up = importlib.util.module_from_spec(importlib.util.spec_from_loader("uipatch", ld)); ld.exec_module(up)
T = sys.argv[2]
packed = up.palette_elements(open(T + "/packed.inc", "rb").read().decode("latin-1"))
stock = up.palette_elements(open(T + "/styles.stock", "rb").read().decode("latin-1"))
for ns in ("ground", "space"):
    print("%s.names=%s" % (ns, ",".join(n for n in packed[ns] if n in ("Imperial", "Rebel", "Pirate"))))
    print("%s.count=%d" % (ns, len(packed[ns])))
    for t in ("Imperial", "Rebel", "Pirate"):
        a = {k.lower(): v for k, v in packed[ns][t].attrs.items()}
        print("%s.%s=%s/%s/%s/%s/%s/%s" % (ns, t, a["text1"], a["highlight"], a["iconactivated"], a["accentdark"], a["textdisabled"],
                                          "".join(a[k][1:3] + a[k][3:5] + a[k][5:7] for k in ("health", "stamina", "mind"))))
    print("%s.imperial_was=%s" % (ns, stock[ns]["Imperial"].attrs["text1"]))
# the layout part of the archive is what the layout alone builds: the palettes ride beside it, not through it
src = os.path.join(up.REPO, "tre-src")
layout = up.layout_apply(src, {})
shapes = up.shapes_load(src)
if shapes is not None and shapes["shapes"] == "on":      # ... and the switched-on shapes pieces, when the list has them on
    layout = {p: up.shapes_hud_patch(b.decode("latin-1"), shapes, p, up.shapes_on(shapes)).encode("latin-1") for p, b in layout.items()}
same = [p for p in sorted(layout) if open(os.path.join(T, "packed", p), "rb").read() == layout[p]]
print("layout=%d/%d" % (len(same), len(layout)))
PY
)
line() { grep "^$1=" <<<"$got" | cut -d= -f2-; }
for ns in ground space; do
	check_eq "packed.$ns.three_themes_sixteen_palettes" "$(line $ns.names)|$(line $ns.count)" "Imperial,Rebel,Pirate|16"
	check_eq "packed.$ns.imperial" "$(line $ns.Imperial)" "#EEF4F6/#EE3D33/#AAB3B8/#0A0E10/#8A949A/FF000000FA000000FA"
	check_eq "packed.$ns.rebel"    "$(line $ns.Rebel)"    "#F7EEDA/#F58A34/#B9B58F/#14140C/#9D9A85/FF000000FA000000FA"
	check_eq "packed.$ns.pirate"   "$(line $ns.Pirate)"   "#F8E6BD/#FFC83D/#C7A794/#1D0D15/#9C8377/FF000000FA000000FA"
done
check "packed.imperial_is_no_longer_the_stock_navy" "$([ "$(line ground.imperial_was)" != "#EEF4F6" ] && echo 1 || echo 0)" "stock text1 $(line ground.imperial_was)"
check_eq "packed.the_hud_layout_files_are_what_the_layout_alone_builds" "$(line layout)" "9/9"

# without the list there are no palettes: the same build is the colour-icon file again
mkdir -p "$T/src"; cp -r "$REPO/tre-src/." "$T/src/"; rm -f "$T/src/ui/fb_palettes.json"
msg=$("$REPO/tools/tre" build --src "$T/src" --out "$T/nopal.tre" 2>&1); rc=$?
check_eq "build_without_the_list" "$rc|$(kind "$T/nopal.tre")" "0|$(ui_kind icons)" "$(tail -1 <<<"$msg")"
# a list written for another game file stops the build
python3 - "$REPO/tre-src/ui/fb_palettes.json" "$T/src/ui/fb_palettes.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1])); d["themes"]["Pirate"]["mode"] = "replace"; json.dump(d, open(sys.argv[2], "w"))
PY
msg=$("$REPO/tools/tre" build --src "$T/src" --out "$T/bad.tre" 2>&1); rc=$?
check "a_list_that_does_not_fit_the_game_file_stops_the_build" "$( (( rc != 0 )) && grep -q 'NOT BUILT' <<<"$msg" && [ ! -e "$T/bad.tre" ] && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-160)"

# the production lock (swg live sync runs the same step as deploy), in a throwaway copy of the tools with a fake bench.
# The icons and the palettes share one file, so the lock reads that file's bytes: each needs its own yes.
F="$T/repo"; mkdir -p "$F/MMOCoreORB/bin/scripts" "$F/MMOCoreORB/bin/tre" "$T/live/bin" "$T/live/tre" "$T/home" "$T/lab" "$T/client"
fake_ui_tools "$F"; printf 'x' > "$F/MMOCoreORB/bin/core3"
printf '%s\n' "$T/client" > "$T/lab/client-dir"
printf '[ClientGame]\r\nloginServerPort0=44453\r\n' > "$T/client/swgemu_login.cfg"
SRC="$F/MMOCoreORB/bin/tre/finalboss.tre"; DST="$T/live/tre/finalboss.tre"
# pack <styles file or -> <other paths...>: an archive with that ui/ui_styles.inc (none for -) and stand-in other files
pack() { python3 - "$F/tools/tre" "$SRC" "$@" <<'PY'
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True
ld = importlib.machinery.SourceFileLoader("tre", sys.argv[1]); tre = importlib.util.module_from_spec(importlib.util.spec_from_loader("tre", ld)); ld.exec_module(tre)
files = {n: (n * 8).encode() for n in sys.argv[4:]}
if sys.argv[3] != "-":
    files["ui/ui_styles.inc"] = open(sys.argv[3], "rb").read()
open(sys.argv[2], "wb").write(tre.tre_write(files))
PY
}
sync() { env -u SWG_INSTANCE -u SWG_ICONS_APPROVED -u SWG_LAYOUT_APPROVED -u SWG_PALETTES_APPROVED -u SWG_SHAPES_APPROVED SWG_LABDIR="$T/lab" SWG_LIVE_ROOT="$T/live" HOME="$T/home" "$@" "$F/tools/swg" live sync 2>&1; }
went() { cmp -s "$SRC" "$DST" && echo 1 || echo 0; }
# try <name> <expect went 0|1> <env...> -- <styles file or -> <other paths...>
try() {
	local name=$1 want=$2; shift 2
	local envs=(env)
	while [ "$1" != -- ]; do envs+=("$1"); shift; done; shift
	pack "$@"; rm -f "$DST"
	LAST=$(sync "${envs[@]}")
	check_eq "lock.$name" "$(went)" "$want" "$(tail -1 <<<"$LAST" | cut -c1-200)"
}
names() { echo "$(grep -c 'colour icons (' <<<"$LAST")$(grep -c 'theme palettes (' <<<"$LAST")$(grep -c 'HUD layout (' <<<"$LAST")"; }
I=SWG_ICONS_APPROVED=1; P=SWG_PALETTES_APPROVED=1; L=SWG_LAYOUT_APPROVED=1
try no_styles_file_deploys                  1 -- - string/fb_probe.stf
try stock_styles_file_needs_no_yes          1 -- "$T/styles.stock"
try icons_alone_are_refused                 0 -- "$T/styles.icons"
check_eq "lock.icons_refusal_names_only_the_icons" "$(names)" "100"
try icons_with_the_icons_yes_deploy         1 $I -- "$T/styles.icons"
try icons_with_the_palettes_yes_do_not      0 $P -- "$T/styles.icons"
try palettes_alone_are_refused              0 -- "$T/styles.palettes"
check_eq "lock.palettes_refusal_names_only_the_palettes" "$(names)" "010"
try palettes_with_the_icons_yes_do_not      0 $I -- "$T/styles.palettes"
try palettes_with_the_palettes_yes_deploy   1 $P -- "$T/styles.palettes"
try both_without_a_yes_are_refused          0 -- "$T/styles.both"
check_eq "lock.both_refusal_names_both" "$(names)" "110"
try both_with_the_icons_yes_only_are_refused 0 $I -- "$T/styles.both"
check_eq "lock.icons_yes_leaves_the_palettes_named" "$(names)" "010"
check "lock.the_refusal_says_how" "$(grep -q -- '--palettes-approved' <<<"$LAST" && echo 1 || echo 0)"
try both_with_the_palettes_yes_only_are_refused 0 $P -- "$T/styles.both"
check_eq "lock.palettes_yes_leaves_the_icons_named" "$(names)" "100"
try both_with_the_layout_yes_only_are_refused 0 $L -- "$T/styles.both"
try both_with_both_yes_deploy               1 $I $P -- "$T/styles.both"
try icon_sheets_still_need_the_icons_yes    0 $P -- "$T/styles.palettes" texture/ui_new_icons_temp.dds
try all_three_kinds_need_all_three__two     0 $I $P -- "$T/styles.both" ui/ui_ground_hud.inc
check_eq "lock.two_of_three_leaves_the_layout_named" "$(names)" "001"
try all_three_kinds_need_all_three__other_two 0 $I $L -- "$T/styles.both" ui/ui_ground_hud.inc
try all_three_kinds_with_all_three_deploy   1 $I $P $L -- "$T/styles.both" ui/ui_ground_hud.inc
# a styles file that is none of the four this checkout builds: no flag covers it
python3 - "$T/styles.both" "$T/styles.tampered" "$T/styles.extra" <<'PY'
import sys
d = open(sys.argv[1], "rb").read()
assert d.count(b"#EE3D33") > 1
open(sys.argv[2], "wb").write(d.replace(b"#EE3D33", b"#EE3D34", 1))                               # one colour, one digit
open(sys.argv[3], "wb").write(d.replace(b"Name='Pirate'", b"Name='Pirate'\r\n\t\t\t\tfbExtra='#123456'", 1))    # one more key
PY
printf 'not a ui file' > "$T/styles.junk"
for odd in tampered extra junk; do
	try "a_${odd}_styles_file_is_refused_whatever_the_yes" 0 $I $P $L -- "$T/styles.$odd"
	check "lock.${odd}_refusal_says_no_approval_covers_it" "$(grep -q 'no approval covers it' <<<"$LAST" && echo 1 || echo 0)"
done
# a bench that has no palette list cannot name the palettes: an archive that carries them is refused there
mv "$F/tre-src/ui/fb_palettes.json" "$T/held.json"
try a_bench_without_the_list_refuses_the_palettes 0 $I $P $L -- "$T/styles.both"
try a_bench_without_the_list_still_knows_the_icons 1 $I -- "$T/styles.icons"
mv "$T/held.json" "$F/tre-src/ui/fb_palettes.json"
# the tool that reads the file missing or broken: refused, not waved through
mv "$F/tools/uipatch" "$T/uipatch.held"
try no_reader_no_deploy                     0 $I $P $L -- "$T/styles.both"
printf '#!/usr/bin/env python3\nprint("icons")\nraise SystemExit(1)\n' > "$F/tools/uipatch"
try a_reader_that_fails_is_not_believed     0 $I $P $L -- "$T/styles.both"
mv "$T/uipatch.held" "$F/tools/uipatch"
# the real archive of this branch: icons, palettes and layout, so three yeses
# (and the shapes' yes when fb_shapes.json has the shapes switched on: ui_shapes_yes is that approval, or nothing)
S=$(ui_shapes_yes)
cp "$T/built.tre" "$SRC"; rm -f "$DST"; LAST=$(sync env $I $L $S)
check_eq "lock.this_branchs_archive_is_refused_with_the_icons_and_layout_yes" "$(went)|$(names)" "0|010"
rm -f "$DST"; LAST=$(sync env $I $P $L $S)
check_eq "lock.this_branchs_archive_deploys_with_all_three" "$(went)" "1" "$(tail -1 <<<"$LAST" | cut -c1-200)"
usage=$(env -u SWG_INSTANCE SWG_LABDIR="$T/lab" SWG_LIVE_ROOT="$T/live" HOME="$T/home" "$F/tools/swg" live deploy --no-such-flag 2>&1)
check "deploy_takes_the_palettes_flag" "$(grep -q -- '--palettes-approved' <<<"$usage" && grep -q -- '--palettes-approved) export SWG_PALETTES_APPROVED=1' "$REPO/tools/swg" && echo 1 || echo 0)"

# the default theme: `swg live client --bench` writes paletteName = Imperial into the game folder's user.cfg, `swg live
# client` takes it out again. A THROWAWAY folder; a tasklist stand-in says the game is closed.
printf 'bench-archive' > "$T/bench.tre"; printf 'live-archive' > "$T/live/tre/finalboss.tre"
printf '#!/bin/sh\nprintf "Image Name   PID\\r\\nexplorer.exe   812\\r\\n"\n' > "$T/tasklist"; chmod +x "$T/tasklist"
sandbox() { env -u SWG_INSTANCE SWG_LABDIR="$T/lab" SWG_LIVE_ROOT="$T/live" SWG_BENCH_ARCHIVE="$T/bench.tre" SWG_TASKLIST="$T/tasklist" HOME="$T/home" "$@"; }
U="$T/client/user.cfg"
pal() { tr -d '\r' < "$U" | grep -c '^paletteName *= *Imperial$'; }
mark() { grep -c 'test-server default theme' "$U"; }
section_of() { tr -d '\r' < "$U" | awk '/^\[/ { s = $0 } /^paletteName/ { print s }'; }
check_eq "the_sandbox_points_at_the_throwaway_folder" "$(sandbox "$REPO/tools/tre" client-target >/dev/null 2>&1; cat "$T/lab/client-dir")" "$T/client"
# a user.cfg with no interface section, Windows line ends
printf '[ClientGame]\r\n# 0fd345d9 = true\r\nallowMultipleInstances = true\r\n\r\n[SharedFoundation]\r\nskipIntro = true\r\n' > "$U"
sandbox "$SWG" live client >/dev/null 2>&1; cp "$U" "$T/user.live"       # production-pointed: the state to come back to
check_eq "production_folder_has_no_default_theme" "$(pal)|$(mark)" "0|0"
sandbox "$SWG" live client --bench >/dev/null 2>&1
check_eq "bench_switch_writes_the_default_theme" "$(pal)|$(mark)|$(section_of)" "1|1|[ClientUserInterface]"
check_eq "and_keeps_windows_line_ends" "$(grep -c $'\r$' "$U")" "$(wc -l < "$U")"
sandbox "$SWG" live client --bench >/dev/null 2>&1
check_eq "a_second_bench_switch_writes_it_once" "$(pal)|$(mark)|$(grep -c 'ClientUserInterface' "$U")" "1|1|1"
out=$(sandbox "$SWG" live client 2>&1)
check_eq "production_switch_takes_it_out" "$(pal)|$(mark)" "0|0" "$(grep 'theme' <<<"$out" | head -1 | cut -c1-160)"
check "and_the_key_is_gone_whatever_the_case" "$(grep -qi 'palettename' "$U" && echo 0 || echo 1)"
# the empty section header it leaves is the only difference from the file before the bench switch
check_eq "production_file_differs_only_by_the_empty_section" "$(diff <(tr -d '\r' < "$T/user.live") <(tr -d '\r' < "$U") | grep '^[<>]' | grep -v '^> *$' | tr -d '\n')" "> [ClientUserInterface]"
# a section that is already there: the line goes into it
printf '[ClientGame]\nallowMultipleInstances = true\n[ClientUserInterface]\ndebugExamine = 0\n[SharedFoundation]\nskipIntro = true\n' > "$U"
sandbox "$SWG" live client --bench >/dev/null 2>&1
check_eq "the_line_goes_into_the_existing_section" "$(pal)|$(section_of)|$(grep -c 'ClientUserInterface' "$U")|$(grep -c 'debugExamine = 0' "$U")" "1|[ClientUserInterface]|1|1"
sandbox "$SWG" live client >/dev/null 2>&1
check_eq "and_comes_out_of_it_again" "$(cat "$U")" "$(printf '[ClientGame]\nallowMultipleInstances = true\n[ClientUserInterface]\ndebugExamine = 0\n[SharedFoundation]\nskipIntro = true\n')"
# a paletteName the player wrote is theirs: never added to, never removed
printf '[ClientGame]\nallowMultipleInstances = true\n[ClientUserInterface]\npaletteName = Hutt\n' > "$U"; cp "$U" "$T/user.own"
sandbox "$SWG" live client --bench >/dev/null 2>&1
check "the_players_own_palette_line_is_left_alone_on_the_bench" "$(cmp -s "$U" "$T/user.own" && echo 1 || echo 0)"
sandbox "$SWG" live client >/dev/null 2>&1
check "and_on_production" "$(cmp -s "$U" "$T/user.own" && echo 1 || echo 0)"
# no user.cfg, none made
rm -f "$U"; sandbox "$SWG" live client --bench >/dev/null 2>&1
check "no_user_cfg_none_made" "$([ ! -e "$U" ] && echo 1 || echo 0)"

check_eq "the_real_game_folder_was_not_written" "$(real_state)" "$real_before"
finish

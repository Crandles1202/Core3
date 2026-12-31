#!/usr/bin/env bash
# The HUD layout (tools/uipatch, tre-src/ui/fb_layout.json): the patched ground HUD files are checked against the stock
# ones and the screen arithmetic is done at three sizes, the real archive is built into a throwaway file and read back,
# and the production lock is tried with every mix of UI files and approvals against a fake bench and live folder
# (also: thousands of files, upper-case paths, backslash paths through a stand-in list, UI art under texture/).
# Needs no server and touches no game folder. What it cannot see: the game client drawing any of it.
# covers: tre-src/ui tools/uipatch tools/tre tools/swg
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

out=$(python3 "$REPO/tools/uipatch" check-layout 2>&1); rc=$?
printf '%s\n' "$out"
check_eq "offline_check_passes" "$rc" "0"
check "offline_check_ran" "$(( $(grep -c '^PASS ui-layout\.' <<<"$out") >= 60 ))"
# the stage 1 fixes each have a check of their own (a renamed or dropped check must not pass unseen)
for name in toolbar_rows_are_ten_with_no_gaps toolbar_shows_two_rows toolbar_buttons_are_big key_names_sit_over_the_first_row \
	player_bars_are_wider target_bars_are_wider 2560x1440.toolbar_and_player_bars_are_centred 2560x1440.target_bars_are_beside_them \
	modifiers_draw_nothing_when_empty 2560x1440.modifiers_sit_right_of_the_toolbar waypoint_list_draws_nothing_when_empty \
	a_waypoint_row_keeps_its_frame enter.typing_line_follows_the_chat_being_active chat_default_is_enter grid_rule_matches_the_stock_toolbar \
	enter.hides_only_what_it_may collapsed.hides_only_what_it_may fade.hides_only_what_it_may stock.hides_only_what_it_may \
	enter.nothing_shrinks_to_nothing player_bars_show health_bar_shows action_bar_shows mind_bar_shows target_window_shows \
	system_messages_show toolbar_window_shows toolbar_grid_shows radar_shows combat_queue_shows group_window_shows chat_window_shows \
	modifier_icons_show waypoint_rows_show experience_monitor_shows; do
	check_eq "offline.$name" "$(grep -c "^PASS ui-layout\.$name\( \|\$\)" <<<"$out")" "1"
done

T=$(mktemp -d) || die "no temporary folder"
trap 'rm -rf "$T"' EXIT

# the archive as swg start would build it, into a throwaway file
msg=$("$REPO/tools/tre" build --out "$T/built.tre" 2>&1); rc=$?
check_eq "archive_builds" "$rc" "0" "$(tail -1 <<<"$msg")"
list=$("$REPO/tools/tre" list "$T/built.tre" 2>/dev/null)
check_eq "archive_has_the_nine_hud_files" "$(grep -c '^ui/ui_\(ground_hud\|pda\)' <<<"$list")" "9"
check_eq "and_the_icon_file" "$(grep -c '^ui/ui_styles\.inc ' <<<"$list")" "1"
check_eq "and_no_other_ui_file" "$(grep -c '^ui/' <<<"$list")" "10"
check_eq "the_lists_are_not_packed" "$(grep -c 'fb_layout\|fb_icons\|fb_palettes' <<<"$list")" "0"
"$REPO/tools/tre" extract "$T/built.tre" ui/ui_ground_hud_toolbar.inc --out "$T/toolbar.inc" >/dev/null 2>&1
check "toolbar_sits_bottom_centre_in_the_archive" "$(grep -q "PackLocation='cfc,fff'" "$T/toolbar.inc" && grep -q "CellSize='56,56'" "$T/toolbar.inc" && echo 1 || echo 0)"
# the packed files themselves, read back: what the game will be given
for f in ground_hud ground_hud_attribmod ground_hud_chat_window pda; do
	"$REPO/tools/tre" extract "$T/built.tre" "ui/ui_$f.inc" --out "$T/$f.inc" >/dev/null 2>&1
done
got=$(python3 - "$REPO/tools/uipatch" "$T" <<'PY' 2>&1
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True
ld = importlib.machinery.SourceFileLoader("uipatch", sys.argv[1]); up = importlib.util.module_from_spec(importlib.util.spec_from_loader("uipatch", ld)); ld.exec_module(up)
def els(name):
    return up.tree(open("%s/%s.inc" % (sys.argv[2], name), "rb").read().decode("latin-1"))[1]
def hidden(e):
    return e.attrs.get("Visible", "true") == "false"
tb, hud, mods, chat, pda = (els(n) for n in ("toolbar", "ground_hud", "ground_hud_attribmod", "ground_hud_chat_window", "pda"))
grid = [e for k, e in tb.items() if e.path.startswith("Toolbar.volume.")]
shown = [e for e in grid if not hidden(e)]
rows = {}
for e, (c, r) in zip(shown, up.grid_cells(int(tb["Toolbar.volume"].attrs["Size"].split(",")[0]), 56, 2, len(shown))):
    rows.setdefault(r, []).append(e.attrs["Name"])
print("row0=%s" % ",".join(rows[0]))
print("row1=%s" % ",".join(rows[1]))
print("separators_hidden=%d" % sum(hidden(e) for e in grid if e.attrs["Name"] == "sampleSeparatorWidget"))
print("bars=%s/%s" % (hud["GroundHUD.MFDStatus.composite.ham"].attrs["Size"], hud["GroundHUD.Target.status.composite.ham"].attrs["Size"]))
print("bar_windows=%s|%s" % (hud["GroundHUD.MFDStatus"].attrs["PackLocation"], hud["GroundHUD.Target"].attrs["PackLocation"]))
print("mods_hidden=%s" % ",".join(n for n in ("back", "Scroll", "mmc") if hidden(mods["AttribMod." + n])))
print("mods_place=%s" % mods["AttribMod"].attrs["PackLocation"])
wp = pda["PDA.waypointMon"].attrs
print("waypoints=%s/%s/%s" % (wp.get("RStyleDefault", "none"), wp["BackgroundOpacity"], pda["PDA.waypointMon.mmc"].attrs.get("Visible")))
cw = chat["ChatWindow"].attrs
print("chat=%s|%s|%s" % (cw["OnEnable"].split("\r\r")[-1], cw["OnDisable"].split("\r\r")[-1], chat["ChatWindow.persistent"].attrs.get("Visible", "unset")))
PY
)
line() { grep "^$1=" <<<"$got" | cut -d= -f2-; }
# every HUD file of the archive against the stock one: nothing a player needs is hidden, dimmed or shrunk to nothing
mkdir -p "$T/packed/ui"
for f in $(grep -o '^ui/ui_\(ground_hud\|pda\)[a-z_]*\.inc' <<<"$list"); do
	"$REPO/tools/tre" extract "$T/built.tre" "$f" --out "$T/packed/$f" >/dev/null 2>&1
done
shows=$(python3 - "$REPO/tools/uipatch" "$T/packed" <<'PY' 2>&1
import importlib.machinery, importlib.util, os, sys
sys.dont_write_bytecode = True
ld = importlib.machinery.SourceFileLoader("uipatch", sys.argv[1]); up = importlib.util.module_from_spec(importlib.util.spec_from_loader("uipatch", ld)); ld.exec_module(up)
spec, vfs = up.layout_load(os.path.join(up.REPO, "tre-src")), up.stock_vfs()
built = {p: open(os.path.join(sys.argv[2], p), "rb").read().decode("latin-1") for p in sorted(spec["files"])}
# the layout's own list of what may be hidden or restyled, plus (when the custom shapes are switched on and so are in
# this archive) what the shapes may restyle or add
extra, may_add = up.shapes_allowances(os.path.join(up.REPO, "tre-src"))
probs, used = up.shown_problems({p: vfs.read(p).decode("latin-1") for p in built}, built, spec["chat"],
                                {**up.MAY_CHANGE, **up.MAY_CHANGE_CHAT[spec["chat"]], **extra}, may_add)
bad = sorted(n for n, v in probs.items() if v)
print("files=%d checks=%d bad=%s allowed=%d" % (len(built), len(probs), ",".join(bad) or "none", len(used)))
for n in bad:
    print("  %s: %s" % (n, "; ".join(probs[n][:3])))
PY
)
check_eq "packed.every_piece_a_player_needs_shows" "$(head -1 <<<"$shows" | sed 's/ allowed=.*//')" "files=9 checks=17 bad=none" "$(tr '\n' ' ' <<<"$shows" | cut -c1-300)"
check_eq "packed.first_row_is_slots_1_to_10" "$(line row0)" "0,1,2,3,4,5,6,7,8,9"
check_eq "packed.second_row_is_slots_11_to_20" "$(line row1)" "10,11,12,13,14,15,16,17,18,19"
check_eq "packed.no_gaps_between_groups" "$(line separators_hidden)" "4"
check_eq "packed.bars_are_200_wide_for_both" "$(line bars)" "200,25/200,20"
check_eq "packed.bars_anchor_to_the_screen_centre" "$(line bar_windows)" "cfc,fff|cfc,fff"
check_eq "packed.modifiers_have_no_frame" "$(line mods_hidden)" "back,Scroll,mmc"
check_eq "packed.modifiers_anchor_bottom_centre" "$(line mods_place)" "cfc,fff"
check_eq "packed.waypoint_list_has_no_frame" "$(line waypoints)" "none/0.00/false"
check_eq "packed.typing_line_shows_while_chat_is_active" "$(line chat)" "persistent.visible=true|persistent.visible=false|unset"

# another chat is one entry in the list: each choice builds, and an unknown one stops the build
mkdir -p "$T/src/ui"
for chat in enter collapsed fade stock nonsense; do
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
print("collapsing=%s fade=%s line=%s" % (els["ChatWindow.collapsing"].attrs.get("Visible", "true"), els["ChatWindow"].attrs["OnDisableEffector"],
                                         "active" if "persistent.visible=false" in els["ChatWindow"].attrs["OnDisable"] else "always"))
PY
)
	case $chat in
		enter)     check_eq "chat_enter_shows_the_typing_line_while_active" "$got" "collapsing=false fade=/effectors.fadethreequarter line=active" ;;
		collapsed) check_eq "chat_collapsed_hides_the_scrollback" "$got" "collapsing=false fade=/effectors.fadethreequarter line=always" ;;
		fade)      check_eq "chat_fade_fades_the_whole_window" "$got" "collapsing=true fade=/effectors.fadeout line=always" ;;
		stock)     check_eq "chat_stock_is_the_games_own" "$got" "collapsing=true fade=/effectors.fadethreequarter line=always" ;;
		nonsense)  check "unknown_chat_choice_stops_the_build" "$(grep -q 'NOT BUILT' <<<"$got" && echo 1 || echo 0)" ;;
	esac
done

# the production lock (swg live sync runs the same step as deploy), in a throwaway copy of the tools with a fake bench
F="$T/repo"; mkdir -p "$F/tools" "$F/MMOCoreORB/bin/scripts" "$F/MMOCoreORB/bin/conf" "$F/MMOCoreORB/bin/tre" "$T/live/bin" "$T/live/tre" "$T/home" "$T/lab" "$T/client"
# the lock judges ui/ui_styles.inc by its bytes, so the fake bench has the tools and lists that rebuild it, and a
# ui/ui_styles.inc packed here IS the colour-icon file of this checkout (the palettes have their own cases in ui-palettes)
fake_ui_tools "$F"; ui_styles_kinds "$T"; printf 'x' > "$F/MMOCoreORB/bin/core3"
printf '%s\n' "$T/client" > "$T/lab/client-dir"
printf '[ClientGame]\r\nloginServerPort0=44453\r\n' > "$T/client/swgemu_login.cfg"
SRC="$F/MMOCoreORB/bin/tre/finalboss.tre"; DST="$T/live/tre/finalboss.tre"
pack() { python3 - "$T/tre.real" "$SRC" "$T/styles.icons" "$@" <<'PY'
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True
ld = importlib.machinery.SourceFileLoader("tre", sys.argv[1]); tre = importlib.util.module_from_spec(importlib.util.spec_from_loader("tre", ld)); ld.exec_module(tre)
styles = open(sys.argv[3], "rb").read()
open(sys.argv[2], "wb").write(tre.tre_write({n: styles if n.lower() == "ui/ui_styles.inc" else (n * 8).encode() for n in sys.argv[4:]}))
PY
}
cp "$F/tools/tre" "$T/tre.real"
sync() { env -u SWG_INSTANCE -u SWG_ICONS_APPROVED -u SWG_LAYOUT_APPROVED -u SWG_PALETTES_APPROVED SWG_LABDIR="$T/lab" SWG_LIVE_ROOT="$T/live" HOME="$T/home" "$@" "$F/tools/swg" live sync 2>&1; }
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
try palettes_yes_does_not_cover_icons 0 SWG_PALETTES_APPROVED=1 -- ui/ui_styles.inc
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
# backslashes: tools/tre cannot pack such a path (tre_write refuses it, and the broken archive that leaves is turned
# away as unreadable whatever the lock does with slashes), so these go through a stand-in `tre list` that prints the
# paths as an archive made elsewhere would list them. With the folding taken out of the lock, each "refused" here deploys.
# (the stand-in is the real tool with another `list`: tools/uipatch loads tools/tre as a module to read the archive itself)
cat > "$T/tre.stub" <<EOF
#!/usr/bin/env python3
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True
_ld = importlib.machinery.SourceFileLoader("tre_real", "$T/tre.real")
_m = importlib.util.module_from_spec(importlib.util.spec_from_loader("tre_real", _ld)); _ld.exec_module(_m)
globals().update({k: v for k, v in vars(_m).items() if not k.startswith("__")})
if __name__ == "__main__":
    if sys.argv[1:2] == ["list"]:
        paths = [l.rstrip("\n") for l in open("$T/stub-list")]
        print("%d of %d records" % (len(paths), len(paths)))
        for p in paths:
            print("%-60s %8d zlib crc=00000000" % (p, 64))
        sys.exit(0)
    sys.exit(_m.main(sys.argv[1:]))
EOF
chmod +x "$T/tre.stub"
# trylist <name> <expect went 0|1> <env...> -- <paths as the list prints them...>
trylist() {
	local name=$1 want=$2; shift 2
	local envs=(env)
	while [ "$1" != -- ]; do envs+=("$1"); shift; done; shift
	pack string/fb_probe.stf; rm -f "$DST"; printf '%s\n' "$@" > "$T/stub-list"
	cp "$T/tre.stub" "$F/tools/tre"
	local out; out=$(sync "${envs[@]}")
	cp "$T/tre.real" "$F/tools/tre"
	check_eq "lock.$name" "$(went)" "$want" "$(tail -1 <<<"$out" | cut -c1-200)"
	LAST=$out
}
trylist listed_without_ui_deploys          1 -- 'string\fb_probe.stf' texture/fb_poster.dds
trylist backslash_path_is_refused          0 -- 'ui\ui_ground_hud.inc'
check "lock.backslash_refusal_names_the_layout" "$(grep -q 'HUD layout' <<<"$LAST" && ! grep -q 'cannot be read' <<<"$LAST" && echo 1 || echo 0)"
trylist backslash_any_case_is_refused      0 SWG_ICONS_APPROVED=1 -- 'UI\Ui_Options.INC'
trylist backslash_dot_folder_is_refused    0 -- '.\ui\ui_ground_hud_toolbar.inc'
trylist backslash_with_layout_yes_deploys  1 SWG_LAYOUT_APPROVED=1 -- 'ui\ui_ground_hud.inc'
trylist backslash_icon_file_is_icons       0 SWG_LAYOUT_APPROVED=1 -- 'ui\ui_styles.inc'
check "lock.backslash_refusal_names_the_icons" "$(grep -q 'colour icons' <<<"$LAST" && echo 1 || echo 0)"
# a listed ui_styles.inc whose bytes cannot be read (the stand-in list names a file the archive does not hold) is not
# "the icons": nothing can say what it is, so no approval lets it through
trylist backslash_icon_file_nobody_can_read_is_refused 0 SWG_ICONS_APPROVED=1 SWG_PALETTES_APPROVED=1 SWG_LAYOUT_APPROVED=1 -- 'UI\UI_STYLES.INC'
trylist backslash_ui_art_is_refused        0 SWG_ICONS_APPROVED=1 -- 'Texture\UI_Rebel_Final.DDS'
trylist backslash_icon_sheet_is_refused    0 SWG_LAYOUT_APPROVED=1 -- 'texture\ui_new_icons_temp.dds'
trylist backslash_other_texture_deploys    1 -- 'texture\fb_poster.dds'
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
rm -f "$DST"; out=$(sync env SWG_ICONS_APPROVED=1 SWG_PALETTES_APPROVED=1)
check_eq "lock.this_branchs_archive_is_refused_without_the_layout_yes" "$(went)|$(grep -c 'HUD layout' <<<"$out")" "0|1" "$(tail -1 <<<"$out" | cut -c1-200)"
finish

#!/usr/bin/env bash
# The custom HUD shapes (tools/uipatch, tre-src/ui/fb_shapes.json, tre-src/ui-art/ui_fb_hud.png): our own greyscale
# sheet packed as texture/ui_fb_hud.dds and the game's styles pointed at it. While the list says shapes off (and it
# must, as long as the art is the placeholder) the archive is the one built without any of it, byte for byte; that is
# proven here against a copy of the sources with the list and the art removed. Then a throwaway archive is built with
# the shapes on and read back, the art refusals are tried through the real build, and the production lock is tried with
# every mix of the four kinds (icons, palettes, shapes, layout) and their approvals against a fake bench and live folder.
# It holds in BOTH states of the checkout: shapes off with the placeholder art (today), and shapes on with real art
# (after the art drop). Every experiment runs on copies of the sources whose art and switch are set here: "ph" has the
# placeholder, "rl" has real art (this checkout's when it has any, else a stand-in drawn by uipatch shapes-standin).
# Needs no server and touches no game folder. What it cannot see: the game client drawing any of it.
# covers: tre-src/ui tre-src/ui-art tools/uipatch tools/tre tools/swg
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# Chuck's real game folder is only ever looked at here, to prove nothing below wrote to it
REAL=$(cat "${SWG_LABDIR:-$HOME/.swg-lab}/client-dir" 2>/dev/null)
real_state() { [ -n "$REAL" ] && [ -d "$REAL" ] && (cd "$REAL" && sha256sum user.cfg finalboss.tre swgemu_login.cfg 2>/dev/null | sha256sum | cut -c1-16) || echo none; }
real_before=$(real_state)
DEFAULT_ARCHIVE="$REPO/MMOCoreORB/bin/tre/finalboss.tre"
default_state() { [ -f "$DEFAULT_ARCHIVE" ] && sha256sum "$DEFAULT_ARCHIVE" | cut -c1-16 || echo none; }
default_before=$(default_state)

out=$(python3 "$REPO/tools/uipatch" check-shapes 2>&1); rc=$?
printf '%s\n' "$out"
check_eq "offline_check_passes" "$rc" "0"
check "offline_check_ran" "$(( $(grep -c '^PASS ui-shapes\.' <<<"$out") >= 100 ))"
# every rule has a check of its own (a renamed or dropped check must not pass unseen)
for name in list_is_what_the_generator_writes pieces_behind_a_switch_are_the_listed_ones a_piece_that_is_on_needs_no_client_look \
	dds_writer_reproduces_stock_sheets_byte_for_byte png_reader_reads_what_the_writer_wrote png_reader_undoes_every_row_filter \
	refuses.not_a_power_of_two refuses.not_square refuses.oversize refuses.wrong_mode refuses.not_a_png accepts_a_good_sheet \
	sprites_are_where_the_art_spec_puts_them sprites_are_inside_the_sheet_and_2px_apart slices_follow_the_art_specs_guides \
	the_placeholder_mark_is_outside_every_sprite art.is_a_512x512_rgba_png art.every_piece_is_drawn art.nothing_is_drawn_between_the_pieces \
	art.slice_bands_are_identical art.radar_inside_is_clear art.tinted_pieces_are_greyscale art.transparent_edges_carry_their_neighbours_grey \
	art.packs_to_the_same_pixels a_placeholder_is_never_switched_on the_placeholder_generator_holds_to_its_own_rules \
	on.archive_gains_the_sheet_only on.sheet_is_the_art on.only_the_styles_and_the_radar_file_change no_art_or_list_is_packed \
	on.nine_slices_are_the_guides_and_the_second_of_a_pair_is_mirrored on.toolbar_buttons_take_their_own_drawing \
	on.toolbar_frames_keep_their_palette_key on.bars_draw_the_middle_column_in_every_slot all.states_and_caps_take_their_drawings \
	all.new_style_fb_bar_frame_is_whole all.new_style_fb_tag_frame_is_whole the_build_is_the_listed_pieces_and_no_more \
	a_piece_cannot_be_built_without_what_it_needs an_unknown_piece_stops_the_build hud.only_ground_hud_files \
	hud.every_piece_that_touches_the_hud_is_on_the_may_change_list on.radar_ring_is_our_drawing_twice \
	all.bar_frame_sits_behind_the_bars_and_around_them stock_draws_the_first_child_on_top all.tag_frame_rides_on_the_tag_the_code_copies \
	every_kind_has_a_shapes_twin a_changed_file_is_not_known a_build_with_a_switched_off_piece_is_not_known \
		refuses.a_damaged_png_cleanly refuses.a_declared_size_before_reading_the_pixels refuses.pixel_data_larger_than_the_picture \
		on.mirrored_slices_are_the_expected_rectangles all.turned_corners_are_the_expected_rectangles \
		an_archive_without_shapes_holds_none the_listed_build_with_real_art_is_approvable the_placeholder_sheet_is_never_approvable \
		another_or_changed_sheet_is_not_known a_changed_hud_file_beside_the_shapes_is_not_known \
		a_shapes_piece_in_a_hud_file_without_the_sheet_is_not_known archive_paths_are_read_as_the_game_reads_them \
		a_sheet_under_another_spelling_is_not_known; do
	check_eq "offline.$name" "$(grep -c "^PASS ui-shapes\.$name\( \|\$\)" <<<"$out")" "1"
done
for cfg in on all; do
	for name in styles.only_listed_attributes_differ styles.only_listed_styles_are_added styles.rest_of_the_file_untouched styles.palettes_untouched \
		styles.every_rectangle_lies_in_one_drawing styles.no_stock_sheet_is_changed_or_shadowed styles.shapes_and_icons_touch_different_styles \
		hud.restyles_and_adds_only_what_it_may hud.nothing_shrinks_to_nothing hud.rest_of_the_files_untouched \
		hud.player_bars_show hud.health_bar_shows hud.action_bar_shows hud.mind_bar_shows hud.target_window_shows hud.radar_shows hud.modifier_icons_show; do
		check_eq "offline.$cfg.$name" "$(grep -c "^PASS ui-shapes\.$cfg\.$name\( \|\$\)" <<<"$out")" "1"
	done
done
for piece in toolbar_slots panels small_boxes thin_boxes bars radar_ring; do
	check_eq "offline.piece.$piece.is_on" "$(grep -c "^PASS ui-shapes\.piece\.$piece\.is_on_and_changes_only_its_own_files" <<<"$out")" "1"
done
for piece in toolbar_hover toolbar_pressed bar_caps bar_frame tag_frame trough_tint corners; do
	check_eq "offline.piece.$piece.is_off" "$(grep -c "^PASS ui-shapes\.piece\.$piece\.is_off_and_nothing_of_it_is_built" <<<"$out")" "1"
	check_eq "offline.piece.$piece.switches_on_alone" "$(grep -c "^PASS ui-shapes\.piece\.$piece\.switched_on_changes_only_its_own_files" <<<"$out")" "1"
	check_eq "offline.piece.$piece.is_never_approvable" "$(grep -c "^PASS ui-shapes\.piece\.$piece\.a_look_archive_with_it_is_never_approvable" <<<"$out")" "1"
done
# while the art is the placeholder the master switch must be off, and off means the archive of before
placeholder=$(grep -c '^INFO ui-shapes\.art_is the PLACEHOLDER' <<<"$out")
master=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["shapes"])' "$REPO/tre-src/ui/fb_shapes.json")
check "the_master_switch_is_off_while_the_art_is_the_placeholder" "$([ "$placeholder" = 0 ] || [ "$master" = off ] && echo 1 || echo 0)" "shapes $master, placeholder $placeholder"

T=$(mktemp -d) || die "no temporary folder"
trap 'rm -rf "$T"' EXIT
ui_styles_kinds "$T"
kind() { python3 "$REPO/tools/uipatch" styles-kind "$1" 2>/dev/null; }
tre() { "$REPO/tools/tre" "$@"; }
before_kind=icons+palettes; [ -f "$T/styles.both" ] || before_kind=$(ls "$T" | sed -n 's/^styles\.\(icons\|palettes\|stock\)$/\1/p' | grep -v stock | head -1)
[ -n "$before_kind" ] || before_kind=stock
with_kind=$([ "$before_kind" = stock ] && echo shapes || echo "$before_kind+shapes")
UP="$REPO/tools/uipatch"
# the two copies of the sources: placeholder art / real art; switch <dir> on|off sets the list's master switch there
switch() { python3 -c 'import collections, json, sys
d = json.load(open(sys.argv[1]), object_pairs_hook=collections.OrderedDict); d["shapes"] = sys.argv[2]; json.dump(d, open(sys.argv[1], "w"), indent=1)' "$1/ui/fb_shapes.json" "$2"; }
mkdir -p "$T/ph" "$T/rl"; cp -r "$REPO/tre-src/." "$T/ph/"; cp -r "$REPO/tre-src/." "$T/rl/"
python3 "$UP" shapes-standin --placeholder "$T/ph/ui-art/ui_fb_hud.png"
[ "$placeholder" = 0 ] || python3 "$UP" shapes-standin "$T/rl/ui-art/ui_fb_hud.png"
switch "$T/ph" off; switch "$T/rl" off
python3 "$UP" png2dds "$T/ph/ui-art/ui_fb_hud.png" "$T/ph_sheet.dds"; python3 "$UP" png2dds "$T/rl/ui-art/ui_fb_hud.png" "$T/rl_sheet.dds"
check "the_two_art_copies_are_the_placeholder_and_real_art" "$([ -s "$T/ph_sheet.dds" ] && [ -s "$T/rl_sheet.dds" ] && ! cmp -s "$T/ph_sheet.dds" "$T/rl_sheet.dds" && echo 1 || echo 0)"

# ---- the archive as swg start builds it
msg=$(tre build --out "$T/built.tre" 2>&1); rc=$?
check_eq "archive_builds" "$rc" "0" "$(tail -1 <<<"$msg")"
list=$(tre list "$T/built.tre" 2>/dev/null)
check_eq "neither_the_list_nor_the_png_is_packed" "$(grep -ci 'fb_shapes\|\.png\|ui-art' <<<"$list")" "0"
mkdir -p "$T/src"; cp -r "$REPO/tre-src/." "$T/src/"; rm -rf "$T/src/ui/fb_shapes.json" "$T/src/ui-art"
msg=$(tre build --src "$T/src" --out "$T/without.tre" 2>&1); rc=$?
check_eq "the_sources_without_the_shapes_build" "$rc" "0" "$(tail -1 <<<"$msg")"
if [ "$master" = off ]; then
	check "off__the_archive_is_the_one_built_without_the_shapes_byte_for_byte" "$(cmp -s "$T/built.tre" "$T/without.tre" && echo 1 || echo 0)" "sha256 $(sha256sum "$T/built.tre" | cut -c1-12)"
	check_eq "off__no_sheet_of_ours_is_packed" "$(grep -c '^texture/ui_fb_' <<<"$list")" "0"
	check_eq "off__the_styles_file_is_known_without_shapes" "$(kind "$T/built.tre")" "$before_kind"
else
	check_eq "on__the_sheet_is_packed" "$(grep -c '^texture/ui_fb_hud\.dds ' <<<"$list")" "1"
	check_eq "on__the_styles_file_is_known_with_shapes" "$(kind "$T/built.tre")" "$with_kind"
fi

# ---- the throwaway build with the shapes on: only ever into a file named on the command line
msg=$(tre build --shapes on 2>&1); rc=$?
check "shapes_build_without_an_out_file_is_refused" "$( (( rc != 0 )) && grep -q -- '--out' <<<"$msg" && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-140)"
msg=$(tre build --shapes on --out "$T/finalboss.tre" 2>&1); rc=$?
check "shapes_build_into_a_file_called_finalboss_is_refused" "$( (( rc != 0 )) && [ ! -e "$T/finalboss.tre" ] && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-140)"
msg=$(tre build --shapes on --out "$DEFAULT_ARCHIVE" 2>&1); rc=$?
check "shapes_build_into_the_default_archive_is_refused" "$( (( rc != 0 )) && echo 1 || echo 0)"
msg=$(tre build --shapes yes --out "$T/x.tre" 2>&1); rc=$?
check "shapes_takes_on_only" "$( (( rc != 0 )) && [ ! -e "$T/x.tre" ] && echo 1 || echo 0)"
msg=$(tre build --shapes on,no_such_piece --out "$T/x.tre" 2>&1); rc=$?
check "an_unknown_piece_stops_the_build" "$( (( rc != 0 )) && grep -q 'NOT BUILT' <<<"$msg" && [ ! -e "$T/x.tre" ] && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-140)"
msg=$(tre build --shapes on,bar_caps --src "$T/src" --out "$T/x.tre" 2>&1); rc=$?
check "shapes_build_without_a_list_is_refused" "$( (( rc != 0 )) && [ ! -e "$T/x.tre" ] && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-140)"
check_eq "the_default_archive_was_not_written" "$(default_state)" "$default_before"

# (D5) nor through a link to an archive the server or the game loads, nor onto a folder: refused in plain words, the target untouched
mkdir -p "$T/links/dir"; printf 'installed' > "$T/links/finalboss.tre"; printf 'other' > "$T/links/other.tre"
ln -s "$T/links/finalboss.tre" "$T/links/sym.tre"; ln "$T/links/finalboss.tre" "$T/links/hard.tre"; ln -s "$T/links/other.tre" "$T/links/sym2.tre"
ln -s "$T/links/nowhere.tre" "$T/links/dangling.tre"
for o in "sym.tre:called" "hard.tre:hard link" "sym2.tre:is a link" "dangling.tre:is a link" "dir:folder" "dir/:folder" "newdir/:folder"; do
	msg=$(tre build --shapes on --src "$T/rl" --out "$T/links/${o%%:*}" 2>&1); rc=$?
	n=$(tr -c 'a-z0-9\n' '_' <<<"${o%%:*}")
	check "shapes_build_out_${n}_is_refused" "$( (( rc != 0 )) && grep -q -- "${o#*:}" <<<"$msg" && ! grep -q Traceback <<<"$msg" && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-150)"
done
check_eq "the_link_targets_were_not_written" "$(cat "$T/links/finalboss.tre")|$(cat "$T/links/other.tre")|$(ls "$T/links" | tr '\n' ' ')" "installed|other|dangling.tre dir finalboss.tre hard.tre other.tre sym.tre sym2.tre "
msg=$(tre build --src "$T/rl" --out "$T/links/dir/" 2>&1); rc=$?
check "a_plain_build_onto_a_folder_is_refused_in_plain_words" "$( (( rc != 0 )) && grep -q folder <<<"$msg" && ! grep -q Traceback <<<"$msg" && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-150)"
(cd "$T/links" && "$REPO/tools/tre" build --shapes on --src "$T/rl" --out bare.tre >/dev/null 2>&1); rc=$?
check_eq "a_bare_file_name_is_a_fine_out_file" "$rc|$([ -s "$T/links/bare.tre" ] && echo 1)" "0|1"

# the look archive, from the copy with real art; "without.tre" is the archive with no shapes at all
msg=$(tre build --shapes on --src "$T/rl" --out "$T/on.tre" 2>&1); rc=$?
check_eq "shapes_archive_builds" "$rc" "0" "$(tail -1 <<<"$msg")"
onlist=$(tre list "$T/on.tre" 2>/dev/null)
nolist=$(tre list "$T/without.tre" 2>/dev/null)
check_eq "on.one_sheet_of_ours" "$(grep -c '^texture/ui_fb_' <<<"$onlist")|$(grep '^texture/ui_fb_hud\.dds ' <<<"$onlist" | awk '{print $2}')" "1|1048704"
check_eq "on.no_list_no_png" "$(grep -ci 'fb_shapes\|\.png\|ui-art' <<<"$onlist")" "0"
check_eq "on.one_styles_file" "$(grep -c '^ui/ui_styles\.inc ' <<<"$onlist")" "1"
check_eq "on.the_archive_gains_exactly_the_sheet" "$(diff <(awk '{print $1}' <<<"$nolist" | sort) <(awk '{print $1}' <<<"$onlist" | sort) | grep -c '^[<>]')|$(diff <(awk '{print $1}' <<<"$nolist" | sort) <(awk '{print $1}' <<<"$onlist" | sort) | grep '^>' | tr -d '> ')" "1|texture/ui_fb_hud.dds"
tre extract "$T/on.tre" texture/ui_fb_hud.dds --out "$T/packed.dds" >/dev/null 2>&1
check "on.packed_sheet_is_the_png_as_an_uncompressed_dds" "$(cmp -s "$T/packed.dds" "$T/rl_sheet.dds" && [ "$(head -c 4 "$T/packed.dds")" = "DDS " ] && echo 1 || echo 0)"
tre extract "$T/on.tre" ui/ui_styles.inc --out "$T/packed.inc" >/dev/null 2>&1
check "on.packed_styles_are_this_checkouts_shapes_file" "$(cmp -s "$T/packed.inc" "$T/styles.$with_kind" && echo 1 || echo 0)" "$with_kind"
check_eq "on.packed_styles_are_known_by_their_bytes" "$(kind "$T/on.tre")" "$with_kind"
check "on.styles_point_at_our_sheet" "$(( $(grep -c "Source='ui_fb_hud'" "$T/packed.inc") >= 80 ))" "$(grep -c "Source='ui_fb_hud'" "$T/packed.inc") rectangles"
same=0; total=0
for f in $(grep -o '^ui/ui_\(ground_hud\|pda\)[a-z_]*\.inc' <<<"$onlist"); do
	tre extract "$T/on.tre" "$f" --out "$T/a.inc" >/dev/null 2>&1; tre extract "$T/without.tre" "$f" --out "$T/b.inc" >/dev/null 2>&1
	total=$((total + 1))
	if [ "$f" = ui/ui_ground_hud_radar.inc ]; then
		cp "$T/a.inc" "$T/on_radar.inc"; cp "$T/b.inc" "$T/layout_radar.inc"
		check_eq "on.the_radar_file_names_our_sheet_twice" "$(grep -c "SourceResource='ui_fb_hud'" "$T/a.inc")|$(grep -c "SourceRect='2,254,258,510'" "$T/a.inc")|$(grep -c "ui_radar_2" "$T/a.inc")" "2|2|0"
	else
		cmp -s "$T/a.inc" "$T/b.inc" && same=$((same + 1))
	fi
done
check_eq "on.every_other_hud_file_is_the_layouts" "$same" "$((total - 1))"
check_eq "on.the_archive_is_judged_as_the_listed_shapes" "$(python3 "$UP" shapes-kind "$T/on.tre" "$T/rl" 2>/dev/null)" "listed"
check_eq "the_archive_without_shapes_is_judged_as_none" "$(python3 "$UP" shapes-kind "$T/without.tre" "$T/rl" 2>/dev/null)" "none"
# the same look with the placeholder art: it builds (a look is what it is for), and is known as the placeholder
msg=$(tre build --shapes on --src "$T/ph" --out "$T/phon.tre" 2>&1); rc=$?
check_eq "a_look_archive_with_the_placeholder_builds_and_is_known_as_one" "$rc|$(python3 "$UP" shapes-kind "$T/phon.tre" "$T/ph" 2>/dev/null)|$(python3 "$UP" shapes-kind "$T/phon.tre" "$T/rl" 2>/dev/null)" "0|placeholder|placeholder" "$(tail -1 <<<"$msg")"
# with two switched-off pieces: built, but nothing this checkout's list stands behind
msg=$(tre build --shapes on,bar_frame,tag_frame --src "$T/rl" --out "$T/exp.tre" 2>&1); rc=$?
check_eq "a_look_archive_with_switched_off_pieces_builds" "$rc" "0" "$(tail -1 <<<"$msg")"
tre extract "$T/exp.tre" ui/ui_ground_hud.inc --out "$T/exp_hud.inc" >/dev/null 2>&1
tre extract "$T/exp.tre" ui/ui_styles.inc --out "$T/styles.experimental" >/dev/null 2>&1
check_eq "look.the_frame_elements_and_styles_are_there" "$(grep -c "Name='fbBarFrame'" "$T/exp_hud.inc")|$(grep -c "Name='fb_bar_frame'" "$T/styles.experimental")|$(grep -c "Name='fb_tag_frame'" "$T/styles.experimental")" "2|1|1"
check_eq "look.its_styles_file_is_not_known" "$(kind "$T/exp.tre")" "unknown"
# every switched-off piece by itself (with what it needs): a look archive nobody stands behind, whichever file it changes
OFF_PIECES="toolbar_hover toolbar_pressed bar_caps bar_frame tag_frame trough_tint corners"
check_eq "the_switched_off_pieces_are_these_seven" "$(python3 -c 'import json,sys; print(" ".join(p["name"] for p in json.load(open(sys.argv[1]))["pieces"] if not p["on"]))' "$REPO/tre-src/ui/fb_shapes.json")" "$OFF_PIECES"
for piece in $OFF_PIECES; do
	with=$(python3 -c 'import json,sys; print(",".join([q for p in json.load(open(sys.argv[1]))["pieces"] if p["name"] == sys.argv[2] for q in p.get("needs", [])] + [sys.argv[2]]))' "$REPO/tre-src/ui/fb_shapes.json" "$piece")
	msg=$(tre build --shapes "on,$with" --src "$T/rl" --out "$T/look-$piece.tre" 2>&1); rc=$?
	check_eq "look.$piece.builds_and_is_judged_unknown" "$rc|$([ "$(kind "$T/look-$piece.tre")" = unknown ] || [ "$(python3 "$UP" shapes-kind "$T/look-$piece.tre" "$T/rl" 2>/dev/null)" = unknown ] && echo unknown)" "0|unknown" "$(tail -1 <<<"$msg" | cut -c1-120)"
done

# ---- the master switch and the art, through the real build (a copy of the sources)
src_copy() { rm -rf "$T/s"; mkdir -p "$T/s"; cp -r "$REPO/tre-src/." "$T/s/"; switch "$T/s" off; }
switch_on() { switch "$T/s" on; }
# art <what>: writes a variant of the sheet into the copy
art() { python3 - "$REPO/tools/uipatch" "$T/s/ui-art/ui_fb_hud.png" "$1" <<'PY'
import importlib.machinery, importlib.util, struct, sys, zlib
sys.dont_write_bytecode = True
ld = importlib.machinery.SourceFileLoader("uipatch", sys.argv[1]); up = importlib.util.module_from_spec(importlib.util.spec_from_loader("uipatch", ld)); ld.exec_module(up)
what, n = sys.argv[3], up.SHEET_SIZE
chunk = lambda k, b: struct.pack(">I", len(b)) + k + b + struct.pack(">I", zlib.crc32(k + b) & 0xFFFFFFFF)
def rgb(w, h):
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress((b"\0" + bytes(w * 3)) * h)) + chunk(b"IEND", b""))
if what == "real":            # stand-in real art: no longer the placeholder
    blob = up.png_write(n, n, up.standin_pixels())
elif what == "placeholder":
    blob = up.png_write(n, n, up.placeholder_pixels())
elif what == "cut":           # a good file that ends inside its last checksum
    blob = up.png_write(n, n, up.standin_pixels())[:-2]
elif what == "shorthead":     # a header chunk of the wrong length
    blob = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBB", n, n, 8, 6, 0)) + chunk(b"IEND", b"")
elif what == "huge":          # says it is two thousand million pixels wide; nothing of it may be read
    blob = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 2147483648, 0, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(bytes(1 << 20))) + chunk(b"IEND", b""))
elif what == "bomb":          # a 512x512 header over pixel data that inflates to a gigabyte
    blob = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", n, n, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(bytes(1 << 30), 1)) + chunk(b"IEND", b""))
elif what == "500":
    blob = up.png_write(500, 500, bytes(500 * 500 * 4))
elif what == "256":
    blob = up.png_write(256, 256, bytes(256 * 256 * 4))
elif what == "1024":
    blob = up.png_write(1024, 1024, bytes(1024 * 1024 * 4))
elif what == "wide":
    blob = up.png_write(512, 256, bytes(512 * 256 * 4))
elif what == "rgb":
    blob = rgb(512, 512)
elif what == "junk":
    blob = b"not a picture"
open(sys.argv[2], "wb").write(blob)
PY
}
src_copy; art placeholder; switch_on
msg=$(tre build --src "$T/s" --out "$T/ph.tre" 2>&1); rc=$?
check "switched_on_with_the_placeholder_art_stops_the_build" "$( (( rc != 0 )) && grep -q 'placeholder' <<<"$msg" && grep -q 'NOT BUILT' <<<"$msg" && [ ! -e "$T/ph.tre" ] && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-160)"
art real
msg=$(tre build --src "$T/s" --out "$T/real.tre" 2>&1); rc=$?
check_eq "switched_on_with_real_art_builds_the_shapes" "$rc|$(tre list "$T/real.tre" 2>/dev/null | grep -c '^texture/ui_fb_hud\.dds ')|$(python3 "$REPO/tools/uipatch" styles-kind "$T/real.tre" "$T/s" 2>/dev/null)" "0|1|$with_kind" "$(tail -1 <<<"$msg" | cut -c1-160)"
tre extract "$T/real.tre" texture/ui_fb_hud.dds --out "$T/real.dds" >/dev/null 2>&1
check "real_art_is_what_is_packed_not_the_placeholder" "$(cmp -s "$T/real.dds" "$T/ph_sheet.dds" && echo 0 || echo 1)"
# a bad sheet stops the build with a sentence, never a traceback, and at once (a file may claim any size)
for bad in "500:power of two" "256:512x512" "1024:oversize" "wide:not square" "rgb:wrong mode" "junk:not a PNG" \
	"cut:damaged" "shorthead:damaged" "huge:oversize" "bomb:damaged"; do
	art "${bad%%:*}"; rm -f "$T/bad.tre"
	t0=$(date +%s)
	msg=$(tre build --src "$T/s" --out "$T/bad.tre" 2>&1); rc=$?
	check "art_${bad%%:*}_stops_the_build" "$( (( rc != 0 )) && grep -q "${bad#*:}" <<<"$msg" && grep -q 'NOT BUILT' <<<"$msg" && ! grep -q Traceback <<<"$msg" && [ ! -e "$T/bad.tre" ] && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-170)"
	msg=$(python3 "$UP" png2dds "$T/s/ui-art/ui_fb_hud.png" "$T/bad.dds" 2>&1); rc=$?
	if [ "${bad%%:*}" != 256 ]; then check "png2dds_refuses_${bad%%:*}" "$( (( rc != 0 )) && ! grep -q Traceback <<<"$msg" && [ ! -e "$T/bad.dds" ] && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-120)"; fi
	case "${bad%%:*}" in huge|bomb) check "art_${bad%%:*}_is_refused_at_once" "$(( $(date +%s) - t0 <= 6 ))" "$(( $(date +%s) - t0 )) s for the build and the conversion";; esac
	rm -f "$T/bad.dds"
done
rm -f "$T/s/ui-art/ui_fb_hud.png"
msg=$(tre build --src "$T/s" --out "$T/bad.tre" 2>&1); rc=$?
check "missing_art_stops_the_build" "$( (( rc != 0 )) && grep -q 'NOT BUILT' <<<"$msg" && [ ! -e "$T/bad.tre" ] && echo 1 || echo 0)"
# switched off, the art is not even read: broken art cannot stop the normal build
src_copy; art junk
msg=$(tre build --src "$T/s" --out "$T/offjunk.tre" 2>&1); rc=$?
check "switched_off_the_art_is_not_read" "$( (( rc == 0 )) && cmp -s "$T/offjunk.tre" "$T/without.tre" && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-140)"
# a list written for another game file stops the build
src_copy; art real; switch_on
python3 - "$T/s/ui/fb_shapes.json" <<'PY'
import collections, json, sys
d = json.load(open(sys.argv[1]), object_pairs_hook=collections.OrderedDict)
d["pieces"][0]["styles"]["set"]["Styles.Icon.no_such_style.c"] = {"Source": "ui_fb_hud"}; json.dump(d, open(sys.argv[1], "w"))
PY
msg=$(tre build --src "$T/s" --out "$T/bad.tre" 2>&1); rc=$?
check "a_list_that_does_not_fit_the_game_file_stops_the_build" "$( (( rc != 0 )) && grep -q 'NOT BUILT' <<<"$msg" && [ ! -e "$T/bad.tre" ] && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-160)"

# ---- the production lock (swg live sync runs the same step as deploy), in a throwaway copy of the tools with a fake
# bench. Four kinds, four approvals; the shapes' styles are known by their bytes, and so are their sheet and the HUD
# files a piece can change (uipatch shapes-kind). The fake bench has real art (the "rl" copy's), or it could approve nothing.
F="$T/repo"; mkdir -p "$F/MMOCoreORB/bin/scripts" "$F/MMOCoreORB/bin/tre" "$T/live/bin" "$T/live/tre" "$T/home" "$T/lab" "$T/client"
fake_ui_tools "$F"; printf 'x' > "$F/MMOCoreORB/bin/core3"
cp "$T/rl/ui-art/ui_fb_hud.png" "$F/tre-src/ui-art/ui_fb_hud.png"
printf '%s\n' "$T/client" > "$T/lab/client-dir"
printf '[ClientGame]\r\nloginServerPort0=44453\r\n' > "$T/client/swgemu_login.cfg"
SRC="$F/MMOCoreORB/bin/tre/finalboss.tre"; DST="$T/live/tre/finalboss.tre"
pack() { python3 - "$F/tools/tre" "$SRC" "$@" <<'PY'
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True
ld = importlib.machinery.SourceFileLoader("tre", sys.argv[1]); tre = importlib.util.module_from_spec(importlib.util.spec_from_loader("tre", ld)); ld.exec_module(tre)
files = {}
for a in sys.argv[4:]:           # a path gets stand-in content; path=file gets that file's bytes
    n, _, f = a.partition("=")
    files[n] = open(f, "rb").read() if f else (n * 8).encode()
if sys.argv[3] != "-":
    files["ui/ui_styles.inc"] = open(sys.argv[3], "rb").read()
open(sys.argv[2], "wb").write(tre.tre_write(files))
PY
}
sync() { env -u SWG_INSTANCE -u SWG_ICONS_APPROVED -u SWG_LAYOUT_APPROVED -u SWG_PALETTES_APPROVED -u SWG_SHAPES_APPROVED SWG_LABDIR="$T/lab" SWG_LIVE_ROOT="$T/live" HOME="$T/home" "$@" "$F/tools/swg" live sync 2>&1; }
went() { cmp -s "$SRC" "$DST" && echo 1 || echo 0; }
try() {
	local name=$1 want=$2; shift 2
	local envs=(env)
	while [ "$1" != -- ]; do envs+=("$1"); shift; done; shift
	pack "$@"; rm -f "$DST"
	LAST=$(sync "${envs[@]}")
	check_eq "lock.$name" "$(went)" "$want" "$(tail -1 <<<"$LAST" | cut -c1-200)"
}
# which kinds the refusal names: icons, palettes, shapes, layout
names() { echo "$(grep -c 'colour icons (' <<<"$LAST")$(grep -c 'theme palettes (' <<<"$LAST")$(grep -c 'custom shapes (' <<<"$LAST")$(grep -c 'HUD layout (' <<<"$LAST")"; }
I=SWG_ICONS_APPROVED=1; P=SWG_PALETTES_APPROVED=1; S=SWG_SHAPES_APPROVED=1; L=SWG_LAYOUT_APPROVED=1
SHEET="texture/ui_fb_hud.dds=$T/rl_sheet.dds"; RADAR="ui/ui_ground_hud_radar.inc=$T/on_radar.inc"
covers_nothing() { grep -q 'no approval covers it' <<<"$LAST" && echo 1 || echo 0; }
check "the_four_shapes_kinds_were_written" "$([ -f "$T/styles.shapes" ] && [ -f "$T/styles.$with_kind" ] && echo 1 || echo 0)" "$(ls "$T" | grep -c '^styles\.') kinds"
try shapes_alone_are_refused                 0 -- "$T/styles.shapes" "$SHEET"
check_eq "lock.shapes_refusal_names_only_the_shapes" "$(names)" "0010"
check "lock.the_refusal_says_how" "$(grep -q -- '--shapes-approved' <<<"$LAST" && echo 1 || echo 0)"
try shapes_with_the_shapes_yes_deploy        1 $S -- "$T/styles.shapes" "$SHEET"
try shapes_with_the_icons_yes_do_not         0 $I -- "$T/styles.shapes" "$SHEET"
try shapes_with_the_palettes_yes_do_not      0 $P -- "$T/styles.shapes" "$SHEET"
try shapes_with_the_layout_yes_do_not        0 $L -- "$T/styles.shapes" "$SHEET"
try shapes_with_the_other_three_do_not       0 $I $P $L -- "$T/styles.shapes" "$SHEET"
check_eq "lock.three_other_yeses_leave_the_shapes_named" "$(names)" "0010"
try the_styles_alone_need_the_shapes_yes     0 $I $P $L -- "$T/styles.shapes"
try the_sheet_alone_needs_the_shapes_yes     0 $I $P $L -- "$T/styles.stock" "$SHEET"
check_eq "lock.a_sheet_of_ours_is_shapes_not_layout" "$(names)" "0010"
try the_sheet_alone_with_the_shapes_yes_deploys 1 $S -- "$T/styles.stock" "$SHEET"
try the_sheet_without_any_styles_file        0 $I $P $L -- - "$SHEET"
try the_sheet_in_capitals                    0 $I $P $L -- - "TEXTURE/UI_FB_HUD.DDS=$T/rl_sheet.dds"
# (only the name the bench writes is the bench's: any other spelling is refused whatever was approved)
try the_sheet_in_capitals_with_every_yes     0 $I $P $S $L -- - "TEXTURE/UI_FB_HUD.DDS=$T/rl_sheet.dds"
# the sheet and the HUD files are judged by what they hold. The placeholder drawing never deploys, whatever was approved
try the_placeholder_sheet_never_deploys      0 $I $P $S $L -- "$T/styles.shapes" "texture/ui_fb_hud.dds=$T/ph_sheet.dds"
check "lock.the_placeholder_refusal_says_so" "$(grep -q 'PLACEHOLDER' <<<"$LAST" && covers_nothing || echo 0)"
try the_placeholder_sheet_alone_never_deploys 0 $I $P $S $L -- - "texture/ui_fb_hud.dds=$T/ph_sheet.dds"
try the_placeholder_under_another_name_never_deploys 0 $I $P $S $L -- - "texture/sub/ui_fb_other.dds=$T/ph_sheet.dds"
# a sheet that is not the bench's art, or not where the bench puts it: nothing this bench can stand behind
python3 -c 'import sys; d = bytearray(open(sys.argv[1], "rb").read()); d[5000] ^= 1; open(sys.argv[2], "wb").write(d)' "$T/rl_sheet.dds" "$T/changed_sheet.dds"
try a_changed_sheet_never_deploys            0 $I $P $S $L -- "$T/styles.shapes" "texture/ui_fb_hud.dds=$T/changed_sheet.dds"
check "lock.a_changed_sheet_refusal_says_no_approval_covers_it" "$(covers_nothing)"
try a_sheet_that_is_no_picture_never_deploys 0 $I $P $S $L -- - texture/ui_fb_hud.dds
try another_sheet_of_ours                    0 $I $P $S $L -- - "texture/ui_fb_radar.dds=$T/rl_sheet.dds"
check "lock.another_sheet_refusal_says_no_approval_covers_it" "$(covers_nothing)"
# ... wherever it lies: a file named ui_fb_* is shapes in any folder, and never slips by as "not UI"
for odd in texture/sub/ui_fb_hud.dds other/ui_fb_hud.dds texture//ui_fb_hud.dds ./texture/ui_fb_hud.dds Texture/Deep/Er/UI_FB_x.dds ui_fb_top.dds; do
	n=$(tr -c 'a-zA-Z0-9\n' '_' <<<"$odd")
	try "a_sheet_at_${n}_is_refused_without_a_yes"      0 -- - "$odd=$T/rl_sheet.dds"
	try "a_sheet_at_${n}_is_refused_without_the_shapes_yes" 0 $I $P $L -- - "$odd=$T/rl_sheet.dds"
	try "a_sheet_at_${n}_is_refused_with_every_yes"     0 $I $P $S $L -- - "$odd=$T/rl_sheet.dds"
done
try a_sheet_packed_twice_under_two_spellings 0 $I $P $S $L -- - "$SHEET" "./texture/ui_fb_hud.dds=$T/rl_sheet.dds"
# any other UI texture in a folder below texture/ is UI art too (the layout's yes)
try a_ui_texture_in_a_subfolder_is_layout    0 $I $P $S -- - texture/sub/ui_rebel_final.dds
check_eq "lock.a_ui_texture_in_a_subfolder_names_the_layout" "$(names)" "0001"
try a_texture_that_is_not_ui_is_free         1 -- - texture/sub/fb_poster.dds
# the HUD files beside the shapes: the radar file with the ring is the bench's, any other radar file is not
try the_radar_ring_file_with_the_sheet_deploys 1 $I $P $S $L -- "$T/styles.shapes" "$SHEET" "$RADAR"
try the_radar_ring_file_needs_the_layout_yes 0 $I $P $S -- "$T/styles.shapes" "$SHEET" "$RADAR"
try the_layouts_radar_file_beside_the_sheet_is_not_the_benchs 0 $I $P $S $L -- "$T/styles.shapes" "$SHEET" "ui/ui_ground_hud_radar.inc=$T/layout_radar.inc"
try a_radar_ring_without_the_sheet_never_deploys 0 $I $P $S $L -- "$T/styles.shapes" "$RADAR"
try a_stand_in_radar_file_beside_the_sheet_never_deploys 0 $I $P $S $L -- "$T/styles.shapes" "$SHEET" ui/ui_ground_hud_radar.inc
try a_sheet_that_is_not_ours_is_still_layout 0 $I $P $S -- - texture/ui_rebel_final.dds
check_eq "lock.a_stock_sheet_names_the_layout" "$(names)" "0001"
if [ -f "$T/styles.icons+palettes+shapes" ]; then
	ALL="$T/styles.icons+palettes+shapes"
	try all_four_without_a_yes_are_refused       0 -- "$ALL" "$SHEET" "$RADAR" texture/ui_new_icons_temp.dds
	check_eq "lock.all_four_are_named" "$(names)" "1111"
	try all_four__no_icons_yes                   0 $P $S $L -- "$ALL" "$SHEET" "$RADAR"
	check_eq "lock.no_icons_yes_names_the_icons" "$(names)" "1000"
	try all_four__no_palettes_yes                0 $I $S $L -- "$ALL" "$SHEET" "$RADAR"
	check_eq "lock.no_palettes_yes_names_the_palettes" "$(names)" "0100"
	try all_four__no_shapes_yes                  0 $I $P $L -- "$ALL" "$SHEET" "$RADAR"
	check_eq "lock.no_shapes_yes_names_the_shapes" "$(names)" "0010"
	try all_four__no_layout_yes                  0 $I $P $S -- "$ALL" "$SHEET" "$RADAR"
	check_eq "lock.no_layout_yes_names_the_layout" "$(names)" "0001"
	try all_four_with_all_four_deploy            1 $I $P $S $L -- "$ALL" "$SHEET" "$RADAR"
	try icons_and_shapes_need_both__icons_only   0 $I -- "$T/styles.icons+shapes" "$SHEET"
	check_eq "lock.icons_yes_leaves_the_shapes_named" "$(names)" "0010"
	try icons_and_shapes_with_both_deploy        1 $I $S -- "$T/styles.icons+shapes" "$SHEET"
	try palettes_and_shapes_need_both__shapes_only 0 $S -- "$T/styles.palettes+shapes" "$SHEET"
	check_eq "lock.shapes_yes_leaves_the_palettes_named" "$(names)" "0100"
	# the kinds of before are judged as before
	try icons_and_palettes_still_deploy_without_the_shapes_yes 1 $I $P -- "$T/styles.both"
	try the_shapes_yes_does_not_cover_the_palettes 0 $I $S -- "$T/styles.both"
fi
# a styles file that is none of the eight this checkout builds: no flag covers it
python3 - "$T/styles.$with_kind" "$T/styles.tampered" "$T/styles.moved" <<'PY'
import sys
d = open(sys.argv[1], "rb").read()
assert d.count(b"SourceRect='2,2,58,58'") > 1 and d.count(b"Source='ui_fb_hud'") > 1
open(sys.argv[2], "wb").write(d.replace(b"SourceRect='2,2,58,58'", b"SourceRect='2,2,58,59'", 1))     # one rectangle, one pixel
open(sys.argv[3], "wb").write(d.replace(b"Source='ui_fb_hud'", b"Source='ui_fb_hug'", 1))               # one style on another sheet
PY
for odd in tampered moved experimental; do
	try "a_${odd}_styles_file_is_refused_whatever_the_yes" 0 $I $P $S $L -- "$T/styles.$odd" "$SHEET"
	check "lock.${odd}_refusal_says_no_approval_covers_it" "$(grep -q 'no approval covers it' <<<"$LAST" && echo 1 || echo 0)"
done
# ... nor under a doubled slash, where a lock that did not fold the path would take it for a layout file
try a_tampered_styles_file_under_a_doubled_slash_is_refused 0 $I $P $S $L -- - "ui//ui_styles.inc=$T/styles.tampered"
# a bench that has no shapes list cannot name the shapes: an archive that carries them is refused there
mv "$F/tre-src/ui/fb_shapes.json" "$T/held.json"
try a_bench_without_the_list_refuses_the_shapes 0 $I $P $S $L -- "$T/styles.$with_kind" "$SHEET"
[ -f "$T/styles.both" ] && try a_bench_without_the_list_still_knows_the_rest 1 $I $P -- "$T/styles.both"
mv "$T/held.json" "$F/tre-src/ui/fb_shapes.json"
# the tool that reads the file missing or broken: refused, not waved through
mv "$F/tools/uipatch" "$T/uipatch.held"
try no_reader_no_deploy                      0 $I $P $S $L -- "$T/styles.$with_kind" "$SHEET"
printf '#!/usr/bin/env python3\nprint("shapes")\nraise SystemExit(1)\n' > "$F/tools/uipatch"
try a_reader_that_fails_is_not_believed      0 $I $P $S $L -- "$T/styles.$with_kind" "$SHEET"
mv "$T/uipatch.held" "$F/tools/uipatch"
# the real archives. This checkout's own (the shapes' yes too when its list has the shapes on), ...
Y=$(ui_shapes_yes)
cp "$T/built.tre" "$SRC"; rm -f "$DST"; LAST=$(sync env $I $P $L $Y)
check_eq "lock.todays_archive_deploys_with_the_yeses_it_needs" "$(went)" "1" "$(tail -1 <<<"$LAST" | cut -c1-200)"
if [ "$master" = on ]; then
	rm -f "$DST"; LAST=$(sync env $I $P $L)
	check_eq "lock.todays_archive_with_shapes_is_refused_without_the_shapes_yes" "$(went)|$(names)" "0|0010"
fi
# ... the look archive with real art and only switched-on pieces (the archive the switch would build), ...
cp "$T/on.tre" "$SRC"; rm -f "$DST"; LAST=$(sync env $I $P $L)
check_eq "lock.the_shapes_archive_is_refused_without_the_shapes_yes" "$(went)|$(names)" "0|0010"
rm -f "$DST"; LAST=$(sync env $I $P $S)
check_eq "lock.the_shapes_archive_needs_the_layout_yes_too" "$(went)|$(names)" "0|0001"
rm -f "$DST"; LAST=$(sync env $I $P $S $L)
check_eq "lock.the_shapes_archive_deploys_with_all_four" "$(went)" "1" "$(tail -1 <<<"$LAST" | cut -c1-200)"
# ... the same look with the placeholder art: never, ...
cp "$T/phon.tre" "$SRC"; rm -f "$DST"; LAST=$(sync env $I $P $S $L)
check_eq "lock.a_look_archive_with_the_placeholder_never_deploys" "$(went)|$(grep -c PLACEHOLDER <<<"$LAST")" "0|1" "$(tail -1 <<<"$LAST" | cut -c1-200)"
# ... and a look archive with a switched-off piece: never, piece by piece, whichever file the piece changes
cp "$T/exp.tre" "$SRC"; rm -f "$DST"; LAST=$(sync env $I $P $S $L)
check_eq "lock.a_look_archive_with_switched_off_pieces_never_deploys" "$(went)" "0" "$(tail -1 <<<"$LAST" | cut -c1-200)"
for piece in $OFF_PIECES; do
	cp "$T/look-$piece.tre" "$SRC"; rm -f "$DST"; LAST=$(sync env $I $P $S $L)
	check_eq "lock.a_look_archive_with_${piece}_never_deploys" "$(went)|$(covers_nothing)" "0|1" "$(tail -1 <<<"$LAST" | cut -c1-200)"
done
# the reader of the sheet and HUD files broken: refused, not waved through (styles-kind still answers)
cp "$F/tools/uipatch" "$T/uipatch.held"
python3 -c 'import sys
t = open(sys.argv[1]).read()
a = "if len(argv) in (2, 3) and argv[0] == \"shapes-kind\":"
assert t.count(a) == 1
open(sys.argv[1], "w").write(t.replace(a, a + "\n        print(\"listed\"); return 1\n    if False:"))' "$F/tools/uipatch"
cp "$T/on.tre" "$SRC"; rm -f "$DST"; LAST=$(sync env $I $P $S $L)
check_eq "lock.a_shapes_reader_that_fails_is_not_believed" "$(went)" "0" "$(tail -1 <<<"$LAST" | cut -c1-200)"
cp "$T/uipatch.held" "$F/tools/uipatch"

# ---- tre install: a look archive is not put where the server and the game load it, unless --look says so
mkdir -p "$T/inst/lab" "$T/inst/client" "$T/inst/server"; printf '%s\n' "$T/inst/client" > "$T/inst/lab/client-dir"
# a throwaway game folder that points at the server of the bench running this (tre install reads LoginPort from the
# bench's config and leaves a folder on any other port alone; the shapes are judged against the real bench, so no stand-in)
printf '[ClientGame]\r\nloginServerPort0=%s\r\n' "$("$REPO/tools/tre" login-port)" > "$T/inst/client/swgemu_login.cfg"
inst() { env -u SWG_INSTANCE SWG_LABDIR="$T/inst/lab" SWG_LIVE_ROOT="$T/live" SWG_BENCH_ARCHIVE="$T/inst/bench.tre" "$REPO/tools/tre" install --tre-dir "$T/inst/server" "$@" 2>&1; }
landed() { ls "$T/inst/server" "$T/inst/client" 2>/dev/null | grep -c 'finalboss\.tre'; }
msg=$(inst --out "$T/phon.tre"); rc=$?
check "install_refuses_a_look_archive_with_the_placeholder" "$( (( rc != 0 )) && grep -q 'look archive' <<<"$msg" && grep -q 'NOT INSTALLED' <<<"$msg" && [ "$(landed)" = 0 ] && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-160)"
msg=$(inst --out "$T/look-trough_tint.tre"); rc=$?
check "install_refuses_a_look_archive_with_a_switched_off_piece" "$( (( rc != 0 )) && grep -q 'NOT INSTALLED' <<<"$msg" && [ "$(landed)" = 0 ] && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-160)"
if [ "$master" = off ]; then
	msg=$(inst --out "$T/on.tre"); rc=$?
	check "install_refuses_the_shapes_while_the_list_has_them_off" "$( (( rc != 0 )) && grep -q 'NOT INSTALLED' <<<"$msg" && [ "$(landed)" = 0 ] && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-160)"
fi
msg=$(inst --out "$T/built.tre"); rc=$?
check_eq "install_takes_this_checkouts_own_archive" "$rc|$(cmp -s "$T/built.tre" "$T/inst/server/finalboss.tre" && echo same)" "0|same" "$(tail -1 <<<"$msg" | cut -c1-160)"
msg=$(inst --out "$T/phon.tre" --look); rc=$?
check_eq "install_with_look_installs_it_and_says_so" "$rc|$(cmp -s "$T/phon.tre" "$T/inst/server/finalboss.tre" && echo same)|$(grep -c 'LOOK ARCHIVE' <<<"$msg")" "0|same|1" "$(tail -1 <<<"$msg" | cut -c1-160)"
# the look in the game folder outlives automatic installs (a restart, a gate), loudly, until replaced on purpose
check_eq "the_look_reached_the_game_folder" "$(cmp -s "$T/phon.tre" "$T/inst/client/finalboss.tre" && echo same)" "same"
msg=$(inst --out "$T/built.tre"); rc=$?
check_eq "an_automatic_install_leaves_the_look_in_the_game_folder" "$rc|$(cmp -s "$T/phon.tre" "$T/inst/client/finalboss.tre" && echo look)|$(cmp -s "$T/built.tre" "$T/inst/server/finalboss.tre" && echo server)" "0|look|server" "$(tail -1 <<<"$msg" | cut -c1-200)"
check "and_says_so_every_time" "$(grep -q 'GAME FOLDER SKIPPED' <<<"$msg" && grep -q 'LOOK archive' <<<"$msg" && inst --out "$T/built.tre" | grep -q 'GAME FOLDER SKIPPED' && echo 1 || echo 0)" "$(tail -1 <<<"$msg" | cut -c1-200)"
check "status_says_the_game_folder_holds_a_look" "$(env -u SWG_INSTANCE SWG_LABDIR="$T/inst/lab" "$REPO/tools/tre" status --out "$T/built.tre" 2>&1 | grep -q 'client look:' && echo 1 || echo 0)"
msg=$(inst --out "$T/built.tre" --client "$T/inst/client"); rc=$?
check_eq "install_with_client_ends_the_look" "$rc|$(cmp -s "$T/built.tre" "$T/inst/client/finalboss.tre" && echo same)|$([ -e "$T/inst/lab/client-look.sha" ] && echo mark)" "0|same|" "$(tail -1 <<<"$msg" | cut -c1-200)"
inst --out "$T/phon.tre" --look >/dev/null; cp "$T/on.tre" "$T/inst/client/finalboss.tre"
msg=$(inst --out "$T/built.tre")
check_eq "a_look_replaced_by_other_means_is_not_protected" "$(cmp -s "$T/built.tre" "$T/inst/client/finalboss.tre" && echo same)|$([ -e "$T/inst/lab/client-look.sha" ] && echo mark)" "same|" "$(tail -1 <<<"$msg" | cut -c1-200)"
help=$("$REPO/tools/tre" --help 2>&1)
check "the_help_does_not_promise_what_the_lock_does_not_do" "$(! grep -q 'production refuses it$' <<<"$help" && grep -q 'placeholder' <<<"$help" && grep -q -- '--look' <<<"$help" && echo 1 || echo 0)"
usage=$(env -u SWG_INSTANCE SWG_LABDIR="$T/lab" SWG_LIVE_ROOT="$T/live" HOME="$T/home" "$F/tools/swg" live deploy --no-such-flag 2>&1)
check "deploy_takes_the_shapes_flag" "$(grep -q -- '--shapes-approved' <<<"$usage" && grep -q -- '--shapes-approved) export SWG_SHAPES_APPROVED=1' "$REPO/tools/swg" && echo 1 || echo 0)"

check_eq "the_default_archive_was_not_written_at_all" "$(default_state)" "$default_before"
check_eq "the_real_game_folder_was_not_written" "$(real_state)" "$real_before"
finish

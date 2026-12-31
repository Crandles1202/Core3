# tre-src — sources of `finalboss.tre`

Everything under this folder is packed into `MMOCoreORB/bin/tre/finalboss.tre` by `tools/tre build`
(`tools/swg tre build`). Paths mirror the archive: `string/en/fb_jedi.stf.txt` here becomes
`string/en/fb_jedi.stf` in the archive, which the client and server read as `@fb_jedi:<key>`.

- `*.stf.txt` under `string/<lang>/` are compiled into `.stf` string tables. One `key = text` per line,
  `#` starts a comment, `\n` inside the text is a line break. Keys: letters, digits, `_ . -`.
- Any other file is packed as-is (an `.iff` object template, a `.stf` you built elsewhere, …).
- `ui/fb_icons.json` is not packed: `tools/uipatch` applies it to the game's own `ui/ui_styles.inc` (colour ability
  icons) and adds the icon sheets it lists. The sheets are third-party art and stay out of git, in
  `~/.swg-lab/ui-assets/cu-icons/` (the pack's zip is beside it; neither is in the nightly backup). Without them
  the build fails. Regenerate the list with `tools/uipatch gen <extracted pack>`; verify with `tools/uipatch check`.
- `ui/fb_layout.json` is not packed either: the HUD layout, a list of attribute changes `tools/uipatch` makes to the
  game's own ground HUD files (toolbar, bars, radar, chat, ...). It is generated: change `LAYOUT_PLAN` in
  `tools/uipatch`, run `tools/uipatch layout-gen`, verify with `tools/uipatch check-layout`. The one hand edit that is
  meant: `"chat"` (`enter` | `collapsed` | `fade` | `stock`).
- `ui/fb_palettes.json` is not packed either: the three theme palettes (Imperial and Rebel recolour the stock palettes
  of those names, Pirate is new; ground and space) that `tools/uipatch` writes into the same `ui/ui_styles.inc`, after
  the icons. It is generated: change `PALETTE_PLAN` in `tools/uipatch` (a theme's ramp and its named colours, the
  `focus` / `owned` / `dim_text` / `trough` key groups), run `tools/uipatch palette-gen`, verify with `tools/uipatch
  check-palettes`; `tools/uipatch palette-table` prints the colour of every key by group. Themes are looks only:
  nothing reads or sets a character's faction.
- `ui/fb_shapes.json` and `ui-art/` are not packed either: our own HUD shapes (see **Art drop** below). Off until
  real art exists; while off the archive is the same bytes as without them.
- Keep file names `fb_*` so they never shadow a stock file by accident. A path that exists in a stock
  tre **replaces** it everywhere (the server and the client both take the first archive that has it).

The built archive is not committed. The server reads it from its `TrePath` (`/tre/finalboss.tre`,
installed by `tools/swg tre install`, which `swg start` runs for you); the client needs the same file
in its folder plus a `searchTree_00_N=finalboss.tre` line at the top of its `swgemu_live.cfg`
(`tools/swg tre install --client '<client folder>'` does both once it knows the folder).

The server caches string tables in its object database: after a string change it must be started with
the `reloadstrings` argument. `swg start` does that automatically whenever the installed archive differs
from the one the previous start saw.

## Art drop: the HUD shapes sheet

One file: **`tre-src/ui-art/ui_fb_hud.png`**. Since 2026-12-31 it is real art (cut-corner plates, a ticked radar
ring), drawn by a script: `python3 tools/hudart_gen.py OUT.png` writes the same bytes (standard library, a few seconds;
change the look there, write the sheet again, then the steps below). The master switch is still off, so the art is
not in the normal archive yet. Before that it was a placeholder (plain outlines, the word PLACEHOLDER in the empty
part; `uipatch shapes-placeholder --force` draws it again). A new drop needs no changes to the tools or the tests: the
four UI scenarios read the switch and are green with it off or on.

- **Canvas:** 512x512, PNG, 8-bit RGBA, straight alpha, not interlaced. Greyscale (R = G = B) wherever a pixel is not
  fully transparent: the theme's colour is multiplied over it. The bar trough may be drawn in its final colour.
- **Where each drawing goes** (x,y of its top-left corner, then its size). `tools/uipatch shapes-table` prints this
  list with every slice. Keep 2 fully transparent pixels around each drawing and draw nothing anywhere else.

  | drawing | at | size | what |
  |---|---|---|---|
  | `slot` | 2,2 | 56x56 | toolbar slot, empty (also under item buttons) |
  | `combat1` `combat2` `combat3` `social` `ui` | 62,2 / 122,2 / 182,2 / 242,2 / 302,2 | 56x56 | toolbar button frame per kind |
  | `hover` `pressed` | 362,2 / 422,2 | 56x56 | button states (switched off until seen in the game) |
  | `panel` | 2,62 | 35x35 | status panel, 9-slice, corners 16x16 |
  | `box` | 42,62 | 23x23 | small box, 9-slice, corners 10x10 |
  | `thin` | 70,62 | 15x15 | thin box, 9-slice, corners 6x6 |
  | `bar_fill` `bar_trough` `bar_past` | 90,62 / 106,62 / 122,62 | 11x6 | bar strips: caps 4 px, middle column 5 |
  | `bar_frame` | 138,62 | 15x15 | frame around the three bars, 9-slice, corners 6x6 (switched off) |
  | `tag_frame` | 158,62 | 24x24 | frame behind a buff tag (switched off) |
  | `ring` | 2,254 | 256x256 | radar ring; fully transparent inside radius 100 of its centre; north up |
  | `corner` | 262,254 | 35x35 | corner ornament, drawn as a top-left corner, 9-slice, corners 16x16 (switched off) |

- **Slices.** A 9-slice of size 2c+3 has c x c corners and, between them, a band 3 px wide whose three columns (or
  rows) are identical; the game stretches the middle one. So an edge cannot change along its length and the centre is
  one flat value. A bar strip is the same sideways: columns 4, 5 and 6 identical.
- **Edges of transparency:** a transparent pixel next to a drawn one carries that pixel's grey, not black.

Steps:

1. Save the art over `tre-src/ui-art/ui_fb_hud.png`.
2. `tools/uipatch check-shapes` — every `art.*` line must pass (size and mode, every drawing present, nothing between
   drawings, bands identical, ring clear inside, greyscale, transparent edges). It also says `art_is real art`.
3. A look before anything is switched on: `tools/tre build --shapes on --out /tmp/look.tre` builds a throwaway archive
   with the shapes (add switched-off pieces by name: `--shapes on,bar_frame,tag_frame`). Getting that file in front of
   the game client is a bench step (ask the lead): `tools/tre install` refuses a look archive unless `--look` is
   given. Production refuses it for good while the sheet is the placeholder or it has a switched-off piece.
4. To make it part of the normal build: in `tools/uipatch` set `SHAPES_PLAN["shapes"]` to `"on"`, run
   `tools/uipatch shapes-gen`, then `tools/uipatch check-shapes` and `SWG_OFFLINE=1 bash tools/scenarios/ui-shapes.sh`.
   From then on every archive carries the shapes and production needs `--shapes-approved` (beside the icons',
   palettes' and layout's approvals).
5. A switched-off piece that the game turned out to draw well: flip it in `SHAPES_PLAN["pieces"]`, take it off
   `SHAPES_OFF`, `shapes-gen`, `check-shapes`.

If a drawing needs another size or place, that is a change to `SPRITES` in `tools/uipatch` (and to the art), not to
the PNG alone: the check holds the sheet to the table.

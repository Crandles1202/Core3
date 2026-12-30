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
- Keep file names `fb_*` so they never shadow a stock file by accident. A path that exists in a stock
  tre **replaces** it everywhere (the server and the client both take the first archive that has it).

The built archive is not committed. The server reads it from its `TrePath` (`/tre/finalboss.tre`,
installed by `tools/swg tre install`, which `swg start` runs for you); the client needs the same file
in its folder plus a `searchTree_00_N=finalboss.tre` line at the top of its `swgemu_live.cfg`
(`tools/swg tre install --client '<client folder>'` does both once it knows the folder).

The server caches string tables in its object database: after a string change it must be started with
the `reloadstrings` argument. `swg start` does that automatically whenever the installed archive differs
from the one the previous start saw.

# System map: change one place, check the others

One entry per system. **Needs** = what it depends on. **Used by** = what breaks or must change with it. **State** = what is
saved and ties them. **Test** = the scenario (`tools/scenarios/`) or lab check (`fb_lab_tests.lua`) that protects it.
Details are in CLAUDE.md. Paths are under `MMOCoreORB/bin/scripts/` unless they start with `tools/`, `src/`, `tre-src/`, `conf/`.
Built from a read of the code on 2026-12-21; add the connection when you find one that is missing.

## Before any change

- **Which Lua state?** Screenplay edits reload, but `start()` does not re-run. Mobile, conversation, manager and object files need a restart.
- **Text lives apart from behaviour.** A price or quality change also touches the conversation template, the window prompt, comments, and the scenario that greps them.
- **Saved data outlives code.** Screenplay data (on the character), quest status (server-wide), skill boxes, items with server templates, datapad devices, bazaar listings. Renaming or removing any of these strands existing characters. Migrations go in `FBLogin.onLogin`.
- **Three servers.** Live gets `bin/scripts`, `bin/conf` (not `config-local.lua`) and the binaries from the bench (`tools/swg live_sync_runtime`). A script value is the same everywhere; a per-server value must be a config key.
- **Scenario coverage** comes from the `# covers:` line. No match means the quick gate does not test your file.
- **Citizens are parked**, but `tools/citizens/pilot.py`, `tools/seat` and `seat-*` scenarios still use lab oracles, the clinic, travel, resources and the bazaar.

## Money

### Starting credits
- `managers/player_creation_manager.lua`: `startingCash` and `startingBank`, 100000 each. Read once at boot by `src/.../player/creation/PlayerCreationManager.cpp` and applied at character creation only. Existing characters keep what they have.
- **Test:** lab `starter_gear.starting_cash_100k` asserts both values exactly. `trade-hall`, `schematic-broker`, `parts-dealer` and `traveling-merchant` spend whatever cash the character has (others set it with lab `cashSet`).
- **Per server:** `Core3.PlayerCreationManager.StartingCash` / `StartingBank` override the script. `tools/swg live_config_local` writes 10000 / 0 into live's `config-local.lua` (only `live init` and `live config` run it); `swg live deploy` refuses while the keys are missing. The boot log prints the values in force. The lab check reads the script only, not the override.
- **A new production character has an empty bank.** Bank only (deposit at a bank terminal first): bazaar and player-vendor bids, buys and listing fees, vehicle repair, wired `/tip`, structure un-condemn and automatic weekly maintenance, city income tax. Cash or both: clone insurance, the clone location fee, travel tickets, trainers, image designers, in-person tips, FB vendors.

### Who spends and pays
- **Cash only** (bank is not looked at): every FB vendor, the fixer (price x 1.5, `fb_bounty.lua`), the trial *sacrifice* (10 000, `fb_trials.lua`), the companion betrayal loss (a quarter of the cash).
- **Pays in:** convoy crate 750 (`fb_convoys.lua`), invasion win 1000 (`fb_invasions.lua`), stock missions, bazaar sales (bank).
- **Price range:** vendors 50 to 200 000 (property agent); vehicle deeds 6 000 to 120 000; component depot up to 6 000.

## Shops

### FB vendor (the pattern; a new one touches all of these)
- Mobile `mobile/quest/tatooine/fb_X.lua` (included in `mobile/quest/serverobjects.lua`; needs combat stats or unit tests fail)
- Conversation `mobile/conversations/tasks/fb_X_conv.lua` (included in `mobile/conversations.lua`)
- Screenplay + handler `screenplays/tasks/tatooine/fb_X*.lua` (included in `screenplays/screenplays.lua`)
- Place: a tenant line in `screenplays/tasks/sites/*.lua`, or a `spawns` list in the screenplay
- Lab: a `buyX` oracle in `fb_lab_tests.lua` (it discovers mobiles by file name and audits each spawn's placement) and a scenario
- Cash, inventory-full check, `sendSystemMessage`; window choices in quest status keyed by player

### What FB-72 and FB-44 sell (per server)
- `Core3.FullShopStock` (bool, default **false**) read by the Lua global `isFullShopStockEnabled()` (`DirectorManager.cpp`). False: FB-72 sells the seven weapons every species can wield at creation (`FbArmoryDroid.starterTemplates`), FB-44 padded and bone only. True: the full test lists, FB-72 with "buy one of each".
- **Who writes it:** `tools/swg start` appends `true` to a bench's / bench2's `config-local.lua` when it has no line (so a server started another way sells starter gear). `live_config_local` copies the bench's file and appends `false` after it; `swg live deploy` refuses if the last line is anything else.
- **Also:** both droids' conversation text describes the starter rack; a new weapon or armour line is test-only until added to `starterTemplates` / `starterLines`.
- **Also switched by it:** Major Tarkus (`fb_imperial_armorer.lua`: stormtrooper armour 30 %, Imperial rifles) only spawns when true (`spawnList`). Nothing else names him; keep it that way or gate the mention too.
- **Not covered by it:** the component depot (lightsaber parts) sells the same everywhere.
- **Test:** `starter-shops`, lab `checkShopStock`.

### Sites (server-placed buildings)
- **Needs:** `tasks/fb_sites.lua`, one data file per site, `custom_scripts/fb_world_data.lua` (rooms), `tools/lotsurvey`, `tools/siteplanner`, Lab Remote site builder.
- **Used by:** Mos Eisley Trade Hall (16 tenants + doorman). `fb_trade_hall.lua` and its handler keep the old names; the doorman lists tenant `label`s; `fb_galaxy_chatter.lua` mentions the hall. Cells are found by room name each boot; never store cell ids.
- **Test:** `trade-hall`, `site-builder`, `site-preview`, `npc-placement`.

### Where vendors stand today
- Hall: weapons (FB-72), armour, stims, chef (the only food seller), pet medicine, parts, schematics, odds and ends, combat supply, pets, property, droids, vehicles, raw resources, components.
- Outside the hall, from their own `spawns` lists (all Mos Eisley): FB-72 again (2 weapon shops), droid dispenser again, imperial armorer (full stock only), speeder dealer (also sells vehicles, apart from Rook Valdane), cantina entertainers.
- Outside Mos Eisley: fourteen city shops in Theed, Coronet, Bestine, Mos Espa and Anchorhead (below).
- Traveling merchant: 9 stops, its own event (`FbMerchantMove`); chatter and HoloNet name where it is.
- **A second copy of a template** is not free: lab `npc:<template>` and `findNpc` return the first match, and scenarios take it (`head -1`), so they may talk to the far one. SUI and quest-status keys are per screenplay and player, so two copies share them.
- **City data has no shop field.** A shop in another city is a new site file, a `spawns` entry or a row in `fb_city_shops.lua`; check lot, no-build zone, furniture and placement. `tasks/cities/` has each city's starport, plaza and cantina cell for positions.

### City shops (Theed, Coronet, Bestine, Mos Espa, Anchorhead)
- `tasks/tatooine/fb_city_shops.lua` (one table: `kind`, spot, cell, rows) + one handler; fourteen keepers, each with its own mobile and conversation file. Theed: hotel lobby (outfitter, stock cell 1697377), medcenter west ward (apothecary, 1697364), tent by the salon (gallery, outdoors). Coronet: starport foyer (outfitter, 1855675), outside the garage (speeder yard), cantina (galley, 8105496). Bestine: starport foyer (1026828), medcenter main room (4005383), large cantina (galley, 1028647). Mos Espa: starport foyer (1261655), speeder yard outdoors by the pad, cantina (galley, 1256058). Anchorhead: living room of the house east of the shuttle (general store, 1213345, shared with stock drinkers and quest NPCs), speeder yard outdoors by the shuttle. Stock cell ids: a world edit that moves or removes those buildings strands the keepers.
- **Borrows lists:** the speeder yard sells `FbVehicleDealer.items`; a galley names rows of the chef's catalogue (renaming a dish drops it from that galley; `checkCityShops` catches that).
- **Rules the check enforces, by `kind`:** outfitter armour is padded/bone (at most 20), CDEF guns only (those marked `stim` also sell the Field Stimpack); apothecary sells the Field Stimpack and labels wound packs "(trained medics)"; gallery pieces are not in the merchant's pool.
- **Saved data:** `object/tangible/medicine/fb_stimpack_field.iff` (medicineUse 0; keep the path). Vex Renn (`fb_stim_dealer.lua`, Trade Hall) sells it too (test `stim-dealer`). A non-medic uses it by its radial Use only, on itself: `healdamage` is a medic ability, so `StimPack.idl` runs it server-side for this template (from a backpack too: `FbFieldStimPack.h`; all other medicine must lie directly in the inventory, as stock) and `ObjectControllerImplementation.cpp` (`fbUsesFieldStimPack`) lets exactly that past the ability check (renaming the template breaks both). It is also the new character's starter stim (`commonStartingItems`, given by C++ at creation; its name is on the template); existing characters keep their old pack. The other stims, including foraged stimpack loot, still need healing_ability 5. Lab `findItem:<char>:stimpack` matches both (`stimpack-heals` uses it).
- **Also mentions them:** three cantina lines each in `tasks/cities/naboo_theed.lua` and `tatooine_mos_espa.lua` (both written by `tools/citygen`: change its `chatter` too), `corellia_coronet.lua` and `tatooine_bestine.lua`; one Mos Eisley cantina line about Jonas Rell (Anchorhead has no ambient speaker of its own). Move or rename a shop and change those.
- **Bestine cantina:** the living-world patrons and the HoloNet relay are in the large cantina (1028647, the Mos Eisley seat preset), beside the galley; the stock house tavern (1528397) keeps its own stock drinkers and quest NPCs.
- **Test:** `shops-theed`, `shops-coronet`, `shops-bestine`, `shops-mos-espa`, `shops-anchorhead` (shared steps in `tools/scenarios/lib/city-shops.sh`), lab `cityShops`, `buyCity`.

### Raw resource dealer
- `fb_resource_dealer.lua`: ~400 types as "Tulk house stock": one spawn per type, each stat `qualityPercent` (60) of the way from the type's min to max. `createStockResourceSpawn` (`ResourceSpawner`) makes it on no planet and out of shift, so it is never surveyed or harvested. 1 cr a unit.
- **State:** spawn objects in the `resourcespawns` ODB; names in quest status `FbResourceDealer.stock.<percent>.<type>`. They also show in resource-deed pickers (every spawn of a class). Stacks sold before 2.14c keep their old stats.
- **Lines:** `fb_resource_dealer_conv.lua` and window prompts; the scenario greps "survey crews".
- **Shared with:** harvesters, survey, crafting, factories; lab `resources`, `resourceStock`; citizens' pilot (`getResourceSpawns`). Bindings in `src/.../director/DirectorManager.cpp`.
- **Test:** `trade-vendors`.

### Chef
- `tools/foods_gen.py` writes `fb_food_vendor_catalogue.lua`: nutrition, duration, uses and filling `QUALITY` (0.75) of the way from the template's worst to best. `duration` is seconds only for `effect` 1, 2, 4 (else charges, a percentage or nothing: `rowText` hides it). Change the generator, then regenerate (`--check` verifies the file and runs `rowText` on every row); it imports `tools/components_gen.py` and reads the game archives.
- Applied by `setConsumableValues` (`Consumable.idl` `fbSetValues`). Cantina drinks are stock templates, untouched. Items already bought keep their values.
- Empty templates (no numbers) are not sold. Four are recipe ingredients and are sold bare, labelled: Protato, Soypro, Alcohol, Sweet Cake Mix (`draft_schematic/food/*` asks for them by shared template).
- **NPC lines:** `fb_food_vendor_conv.lua` and window prompts; the scenario greps "campfire". **Test:** `food-vendor` (also prices).

### Component depot, schematic broker, parts dealer, loot kits
- Depot: `tools/components_gen.py` writes its catalogue. Rolled parts and schematic/parts stock come from loot templates, so loot changes change shop goods.
- Loot kits: `tools/lootkits_gen.py` writes `custom_scripts/{loot,object}` files and strings; drops run from `FbAttunement:onKill`; C++ `LootkitObject`. Quality ladder is set against shop and crafted gear. **Test:** `loot-kits`.

### Vehicles, pets, droids
- Deeds and devices; call time and vehicle/pet behaviour in `*ControlDeviceImplementation.cpp`. **Test:** `trade-vendors` (vehicle refusal for lack of cash).

### Bazaar and player vendors
- `AuctionManagerImplementation.cpp` (limits, `Core3.Auction.*`, 5% maintenance skim). Used by pilot `sell`, `seat-sell`, `bazaar-listings`.

### Crafters' Guild (work orders, standing, members' shelf)
- `screenplays/tasks/tatooine/fb_guild.lua` + handler, one conversation (`fb_guild_conv.lua`) for three clerk mobiles (`fb_guild_clerk_*`): Bessa Korrin (Trade Hall site file), Aldous Fenn (Theed commerce guild, cell 1692080), Sela Vantor (Coronet commerce guild, cell 1855513). Stock cell ids.
- **Order list:** `tools/guild_gen.py` writes `fb_guild_catalogue.lua`. It reads draft schematics, the archives' skill and schematic-group tables, and the **component depot's catalogue** (every required component must be on that shelf). Renaming a draft, moving it to another skill box or thinning the depot changes what can be ordered; rerun it (`--check` in the scenario). Taking crystals off the depot is checked here too.
- **Hand-made stamp:** `CraftingSessionImplementation::createPrototype` puts LuaStringData `fbHandMade` = crafter oid on an item made one at a time. Factory runs use `createManufactureSchematic`, so copies have none. Items crafted before the stamp existed never count.
- **XP:** three-argument `awardExperience` (no multipliers), cut to the cap from `getExperienceCap`; the rest is held and paid on a later visit, and no new order of that XP type is given while anything is held.
- **State:** screenplay data `FbGuild` (`member`, `standing`, `order` = `id|desk`, `last`, `held_<xpType>`). A renamed catalogue id drops an open order.
- **Shelf:** stock items plus one taught schematic (`addRewardedSchematic`, Krayt skeleton painting; Dannik Vosa must not sell it, and the finished painting stays out of Ozlo's pool). Check the merchant pool, the city shops and loot before adding a shelf piece.
- **Test:** `guild-orders`, lab `guild`, `guildOffer`, `guildMake` (stands in for crafting), `checkGuild`.

## Care

### FB-21 medical droid
- Spawns: `fb_mos_eisley_medical_droid.lua` (22 spots, mostly medcenters; fixed cell ids). Menu: `..._conv.lua` + `..._conv_handler.lua`. One conversation offers **buffs, wound clear, both, and free travel** to any other droid; admins get extra options.
- **Fee:** the full package costs 500 cash at the droid and at the Mos Eisley cantina dancer and musician (`tasks/tatooine/fb_buff_fee.lua`, `fbPayForBuffs`); the price is also written in the three conversation templates. Wounds, battle fatigue and travel are free. Anything else that calls `enhanceCharacter()` gives it away: blue frog (off), `buffTerminalMenuComponent` (event terminals), GM revive. **Test:** `buff-fee`.
- Buffs: handler -> `enhanceCharacter()` -> `PlayerManagerImplementation::enhanceCharacter` (medical **and** performance buffs; replaces existing ones). Amounts and 8 h duration in `managers/player_manager.lua`. The same call serves the blue frog (off) and GM revive, so so the charge is in the Lua handlers, after the combat check.
- The pilot's `clinic` tool comes here to clear wounds.
- **Test:** `droid-buffs` (lab `enhance` skips the conversation, so it will not see a charge), `seat-clinic` (the pilot's `clinic` picks the wound option by its row, 1: do not reorder the droid's intro), lab `clinic`. Travel coordinates are duplicated in the handler.

### Entertainers, stims, weather
- No-grind entertainer XP (C++). Player stimpacks heal mind (`custom_scripts/object/.../fb_stimpack_mind.lua`). Sandstorms: `managers/weather_manager.lua` + `fb_weather_events.lua`; they also kill idle test characters.

## Living world

### City data
- `tasks/fb_cities.lua` + `tasks/cities/*.lua` (33; most written by `tools/citygen`, which overwrites hand edits). Loaded before everything below.
- **Used by:** territory, patrols, HoloNet, ambient cantinas, convoys, invasions, scenes, checkpoints, arrivals. **Test:** `rollout-<planet>`.

### Territory and news
- `FbTerritory` (quest status `FbTerritory.<city>`): shifted by invasions and convoys; read by patrols, checkpoints, HoloNet, chatter.
- `FbGalaxyChatter.addNews` is the shared news pool: fed by territory, convoys, invasions, story ticker, weather; read by ambient patrons and HoloNet.
- Arrivals walk the convoy routes. Scenes are files in `tasks/scenes/`. **Test:** one scenario per system.
- Server events (saved): `FbInvasionTick`, `FbStoryTick`, `FbMerchantMove`.

## Jedi and Sith

- **Hub:** `fb_attunement.lua`. Its login hook and kill/incap/badge observers drive trials, visions, Masters, companion, bounty, alignment and loot kits. A new "on kill" or "on login" effect goes there.
- **State:** screenplay data `FbAttunement` flags (`task`, `alignment`, `master`, `padawan`, `knight`, `formerMaster`, ...) read by all the others; also `FbCompanion`, `FbKnight`, `FbTrials`, `FbVisions`, the Masters'. Skill boxes `force_title_jedi_*`, `force_rank_*`; jedi state; FRS council and rank.
- **C++:** `EnclaveContainerComponent` (doors need the Padawan box), `FrsManager` + `JediManager` load `custom_scripts/managers/jedi/fb_*_hooks.lua`; village/FRS behaviour is overridden there. `/checkForceStatus` is wrapped.
- **Around it:** bounty (stock visibility; fixer), companion (datapad device pointing at `fb_companion_*` mobiles), crystals (four caves), Sith Shadow camps (the Masters' kill task needs them).
- **Text:** `tre-src/string/en/fb_force.stf.txt`. **Test:** one scenario per step (`attunement` ... `companion`, `bounty`, `crystals`).

### Calling crystal (the earned power crystal)
- **Needs:** `fb_crystals.lua` (caves, node template, radial), `tools/calling_spots.py` -> `fb_crystal_calling_spots.lua` (spots from the cave floor meshes), `POSTURECHANGED` in `DirectorManager.cpp`, the earned count `FbJediEarned/xp` written by `PlayerManagerImplementation::awardExperience` (every `jedi_general` award, not the balance).
- **Used by / touches:** attunement login and incapacitation hooks, `FbAlignment:onKill` (its shadows are skipped), both Master conversation handlers (the hint). Padawan and up (`force_title_jedi_rank_02`); crystal level by Knight title, else FRS rank.
- **State:** screenplay data `FbCalling`; quest status `FbCalling.node.<oid>`, `FbCalling.shadow.<oid>`. Formations and shadows are not saved. **Test:** `calling-crystal`.

## Character and world basics

| What | Where | Also touches | Test |
|---|---|---|---|
| Starter items | `player_creation_manager.lua` | lab `checkStarterGear` | lab |
| XP, group XP, buffs | `managers/player_manager.lua` | Jedi/crafting own rates; lab `checkQol` exact values | `crafting-xp` |
| Level, inventory, lab remote | `fb_player_login.lua` (login hook) | existing characters | `level-login`, `inventory-100` |
| Missions | `MissionManagerImplementation.cpp`, `MissionTerminalImplementation.cpp` | screenplay data `FbMissionDir`; `Core3.Mission.MaxActive` | `mission-hints`, `mission-direction` |
| Server switches | `conf/config.lua` `Core3.*` | factory speed, practice XP, frogs off, helper droid; `ConfigManagerTest` asserts some | unit |
| Travel | `managers/planet/planet_manager.lua` | lab `travelPoints`, checkpoints, arrivals, convoys, seats | lab `checkShuttles`, `seat-travel` |

## Client files and tools

- `tre-src/` -> `tools/tre` -> `finalboss.tre`: server **and** every player's client need it (`swg tre install`, live deploy copies the server's). Strings and world edits (`tre-src/world/` + `tools/worldedit` -> `custom_scripts/fb_world_edits.lua`); a moved stock building does not move NPCs or `spawns` cell ids.
- Ability icons: `tools/uipatch` applies `tre-src/ui/fb_icons.json` to the stock `ui/ui_styles.inc` during `tre build` (plus 20 sheets from `~/.swg-lab/ui-assets/`, not in git; a build without them fails, so `swg start` and `test unit` do too). Takes the tint off five ability button styles, so any outline icon added to those namespaces needs `Color='#70E9FE'` (the tool does it). Another whole `ui_styles.inc` in `tre-src/` is patched, not replaced. Test: `uipatch check`, scenario `ui-icons`.
- Theme palettes (test only): `tools/uipatch` applies `tre-src/ui/fb_palettes.json` (written by `uipatch palette-gen` from `PALETTE_PLAN`; edit the plan, not the list) to the Palette elements of `ui/ui_styles.inc`, ground (`Styles.palette`) and space (`Styles.space.palette`): the stock `Imperial` and `Rebel` palettes are recoloured in place, `Pirate` is written after `Alpha_Blue` (the game fills its Options list from the palettes in the file, in file order). Looks only: no server file knows them and nothing reads a faction. Depends on: the stock file's checksum, the icons patch (same file, same hook `apply_all`: icons, then palettes, then layout; with the list gone the file is the icons' again, byte for byte). Client facts it leans on (read from the client binary, dev-notes): the palette a widget follows is named by `Pal*` attributes and only some element types have any (widgets, RectangleStyle, ButtonStyle, text / list / table styles; **not ImageStyle**, so the outline ability icons the icon patch tints `#70E9FE` cannot follow a palette); the choice is saved per character (`.opt`), the default for a character that never chose is the config key `[ClientUserInterface] paletteName`. Depended on by: the production lock (`live_ui_unapproved` in `tools/swg`: the icons and the palettes share one file, so `uipatch styles-kind <archive> <bench tre-src>` rebuilds it and names what it holds; the palettes need `--palettes-approved` / `SWG_PALETTES_APPROVED=1` of their own, and a `ui_styles.inc` that is none of stock / icons / palettes / both is refused whatever the flags — so **any other change to `ui_styles.inc` must be taught to `styles_variants` first**), `swg live client --bench` (writes `paletteName = Imperial` under a marker comment into the game folder's `user.cfg`; `swg live client` removes those two lines; a `paletteName` the player wrote is never touched), the scenarios' fake benches (`fake_ui_tools` in `lib.sh` copies the tools and lists the lock needs). Test: `uipatch check-palettes`, scenario `ui-palettes`.
- HUD layout (test only): `tools/uipatch` applies `tre-src/ui/fb_layout.json` (written by `uipatch layout-gen` from `LAYOUT_PLAN`; edit the plan, not the list) to nine stock files, `ui/ui_ground_hud{,_toolbar,_chat_window,_radar,_group,_combat_queue,_attribmod}.inc`, `ui_pda.inc`, `ui_pda_exp_mon.inc`. Client rules it leans on (read from the client binary, dev-notes): a button grid places only its visible children, in file order, wrapping by its width; a toolbar slot is its Name (`0`..`23`) and its place among the children that take input, so the order of the slots must not change; the chat window is enabled when chat input starts and disabled when it ends (its `OnEnable` / `OnDisable` scripts show and hide the typing line). Depends on: the stock files' checksums, the icons patch (same hook `apply_all`, `ui_styles.inc` must stay byte-identical). Depended on by: the production lock in `tools/swg` (`live_ui_unapproved`: any `ui/` file and any UI art `texture/ui_*` in the archive is refused, paths compared without case; `ui_styles.inc` is judged by its bytes (icons, palettes or both: see Theme palettes), `texture/ui_new_icons*` are the icons, everything else is "layout", each with its own approval flag — so a later stage's new frames or sheets are locked without further work, and a new icon sheet must keep the `ui_new_icons` name or it needs the layout approval), `tre build` (so `swg start`, `test unit`). The client keeps window positions per character (`profiles/<account>/<galaxy>/<oid>.uis`): the list only sets defaults, `/ui hudReset` applies them to an existing character. The server never reads these files. **Hiding, dimming or restyling anything** (every difference from stock that is not a move or resize) must be listed in `MAY_CHANGE` / `MAY_CHANGE_CHAT` in `tools/uipatch`, value included, and an unused entry fails too; the pieces a player cannot lose are `NEEDED` (one named check each, also run on the packed archive by the scenario). The lock's backslash cases run through a stand-in `tre list` (`tools/tre` cannot pack a backslash path). Test: `uipatch check-layout`, scenario `ui-layout`.
- Custom shapes (test only, **off**; real art in since 2026-12-31, drawn by `tools/hudart_gen.py`, which carries its own copy of the `SPRITES` table: a moved sprite means both): `tools/uipatch` applies `tre-src/ui/fb_shapes.json` (written by `uipatch shapes-gen` from `SHAPES_PLAN`; edit the plan, not the list) only when the list says `"shapes": "on"`: `tre-src/ui-art/ui_fb_hud.png` is packed as `texture/ui_fb_hud.dds` (never the PNG or the list), stock styles in `ui/ui_styles.inc` are pointed at it and the radar ring in `ui_ground_hud_radar.inc`. Depends on: the stock files' checksums; the icons, palettes and layout before it in `apply_all` (it patches their output: the bar frame is placed by the layout's bar positions, so a `LAYOUT_PLAN` change means `shapes-gen` again, and `check-shapes` says so); the sprite positions in `SPRITES` (the art is drawn to them). Shared styles: `Styles.window.mfd.*`, `Styles.New.tool.tool_TL_in`, `Styles.Icon.button.*` frame other windows too, not only the main screen. What tints the art: palette key `back1` on the slot, the button frames, the panel and the small box (the same key colours 113 styles in `ui_styles.inc` and 88 elements in 28 other stock files, and is one of the palettes' `grounds` that small text sits on: a brighter `back1` is a change to every window), `radar` on the ring, the bar's own colour on the fill; the thin box's styles carry no key. Depended on by: `tools/tre` (`collect_sources` skips the list and `ui-art/`; `build --shapes on[,piece] --out FILE` for a throwaway look: a plain file of its own, never `finalboss.tre`, a link or an installed archive; `install` refuses a look archive without `--look`, asking `uipatch look_archive_reason`), the production lock (`--shapes-approved` / `SWG_SHAPES_APPROVED=1`: `styles_variants` knows each kind of `ui_styles.inc` with and without shapes; `uipatch shapes-kind` judges the sheet and every HUD file a piece can change by content against the bench's art and switched-on pieces — the placeholder sheet, a switched-off piece, a changed or differently placed `ui_fb_*` file are refused whatever is approved; the HUD-file part needs the layout approval too), the older UI scenarios (`ui-layout` allows the switched-on pieces through `shapes_allowances`; `ui-palettes` / `ui-icons` read the master switch through `ui_kind` / `ui_shapes_yes` in `lib.sh`, so they hold with shapes on or off), the scenarios' fake benches (`fake_ui_tools` copies `ui-art/`; `ui-layout`'s stand-in `tre list` must stay loadable as a module, `uipatch` reads archives through `tools/tre`). Pieces behind their own switch until seen in the client: `SHAPES_OFF` in `tools/uipatch`. What the shapes may restyle or add in a HUD file: `SHAPES_MAY_CHANGE` / `SHAPES_MAY_ADD` (the layout's `NEEDED` pieces are checked again on the shapes build). Test: `uipatch check-shapes`, scenario `ui-shapes`.
- One game folder (`~/.swg-lab/client-dir`, shared by all three servers) serves test and production: `swg live client [--bench]` swaps its `finalboss.tre` with the login port, live deploy refreshes it. `tre install` without `--client` (every automatic install: `swg start`, `test unit`, `bench use`, the gates) touches it only when its `loginServerPort0` equals the `LoginPort` of the bench whose config names the TrePath (`tre login-port`: 44453 main bench, 46453 second bench; production's port is never installed into), and not while it holds a look archive put there with `tre install --look` (marker `~/.swg-lab/client-look.sha` = that file's sha256; any other replacement of the file ends it). A skipped folder prints `GAME FOLDER SKIPPED: …`. `tre install --client DIR` ignores port and marker. Depended on by: `tre_prepare` in `tools/swg`, scenarios `ui-icons` (port rule), `ui-shapes` (look rule). Only checkouts that have this code respect it.
- Lab (`fb_lab_tests.lua`, `fb_lab_remote.lua`): every system's test oracle. A renamed public function (`purchase`, `tick`, ...) breaks lab, remote and scenarios together. The placement audit runs beside the ambient churn, scenes and arrivals (other threads remove spawns mid-audit): `placement` and `checkPlacement` share `auditSpawn`, a vanished spawn is a SKIP (test: lab `placementRace`, `npc-placement`).
- Bot client (`src/client/`) + `tools/seat`: what scenarios act with.

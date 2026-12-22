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
- **Per server:** no setting exists today. It needs a `Core3.*` key read in C++, set in live's `config-local.lua` **and** appended by `tools/swg live_config_local`, which rewrites that file from the bench's (`live init`, `live config`).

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

### Sites (server-placed buildings)
- **Needs:** `tasks/fb_sites.lua`, one data file per site, `custom_scripts/fb_world_data.lua` (rooms), `tools/lotsurvey`, `tools/siteplanner`, Lab Remote site builder.
- **Used by:** Mos Eisley Trade Hall (16 tenants + doorman). `fb_trade_hall.lua` and its handler keep the old names; the doorman lists tenant `label`s; `fb_galaxy_chatter.lua` mentions the hall. Cells are found by room name each boot; never store cell ids.
- **Test:** `trade-hall`, `site-builder`, `site-preview`, `npc-placement`.

### Where vendors stand today
- Hall: weapons (FB-72), armour, stims, chef, pet medicine, parts, schematics, odds and ends, combat supply, pets, property, droids, vehicles, raw resources, components.
- Outside the hall, from their own `spawns` lists (all Mos Eisley): FB-72 again (2 weapon shops), droid dispenser again, cantina manager, imperial armorer, speeder dealer (also sells vehicles, apart from Rook Valdane), cantina entertainers.
- Traveling merchant: 9 stops, its own event (`FbMerchantMove`); chatter and HoloNet name where it is.
- **A second copy of a template** is not free: lab `npc:<template>` and `findNpc` return the first match, and scenarios take it (`head -1`), so they may talk to the far one. SUI and quest-status keys are per screenplay and player, so two copies share them.
- **City data has no shop field.** A shop in another city is a new site file or a new `spawns` entry; check lot, no-build zone, furniture and placement. Theed and Coronet exist in `tasks/cities/` (starport, plaza, cantina cell) for positions.

### Raw resource dealer
- `fb_resource_dealer.lua`: for each of ~400 types, the **highest mean-quality** spawn ever known (`getResourceSpawnsAll`; ties go to in-shift), else `spawnResourceOfType` makes one (random stats, enters the world, harvestable). The stack is that real spawn (`givePlayerResourceNamed`), so its stats cannot be edited per sale. 1 cr a unit; catalogue cached 5 min.
- **Also says "best":** file header, window prompts, `fb_resource_dealer_conv.lua`, lab `resourceDealer`.
- **Shared with:** harvesters, survey, crafting, factories; lab `resources`; citizens' pilot (`getResourceSpawns`). Bindings in `src/.../director/DirectorManager.cpp`.
- **Test:** `trade-vendors`.

### Chef
- `tools/foods_gen.py` writes `fb_food_vendor_catalogue.lua`: nutrition, duration, uses at the template's **max**, filling at **min**. Change the generator, then regenerate; it imports `tools/components_gen.py` and reads the game archives.
- Applied by `setConsumableValues` (`Consumable.idl` `fbSetValues`). Cantina drinks are stock templates, untouched. Items already bought keep their values.
- A template without those fields gets 0 nutrition and duration (e.g. Braised Canron, Fire Stew).
- **Also says "master":** `fb_food_vendor_conv.lua`, window prompts; the scenario greps "master chef". **Test:** `food-vendor` (also prices 500 + 150).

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
- Buffs: handler -> `enhanceCharacter()` -> `PlayerManagerImplementation::enhanceCharacter` (medical **and** performance buffs; replaces existing ones). Amounts and 8 h duration in `managers/player_manager.lua`. The same call serves the blue frog (off) and GM revive, so **charge in the Lua handler**, covering `do_buff` and `do_both` (runs after the combat check).
- The pilot's `clinic` tool comes here to clear wounds.
- **Test:** `droid-buffs` (lab `enhance` skips the conversation, so it will not see a charge), `seat-clinic` (picks the wound option by its text), lab `clinic`. Travel coordinates are duplicated in the handler.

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
- Lab (`fb_lab_tests.lua`, `fb_lab_remote.lua`): every system's test oracle. A renamed public function (`purchase`, `tick`, ...) breaks lab, remote and scenarios together.
- Bot client (`src/client/`) + `tools/seat`: what scenarios act with.

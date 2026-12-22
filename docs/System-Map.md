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
- **Used by:** Mos Eisley Trade Hall (15 tenants + doorman). `fb_trade_hall.lua` and its handler keep the old names; the doorman lists tenant `label`s; `fb_galaxy_chatter.lua` mentions the hall. Cells are found by room name each boot; never store cell ids.
- **Test:** `trade-hall`, `site-builder`, `site-preview`, `npc-placement`.

### Where vendors stand today
- Hall: weapons (FB-72), armour, stims, chef, pet medicine, parts, schematics, odds and ends, combat supply, pets, property, droids, vehicles, raw resources, components.
- Outside the hall, from their own `spawns` lists (all Mos Eisley): FB-72 again (2 weapon shops), droid dispenser again, cantina manager, imperial armorer, speeder dealer (also sells vehicles, apart from Rook Valdane), cantina entertainers.
- Outside Mos Eisley: the six city shops in Theed and Coronet (below).
- Traveling merchant: 9 stops, its own event (`FbMerchantMove`); chatter and HoloNet name where it is.
- **A second copy of a template** is not free: lab `npc:<template>` and `findNpc` return the first match, and scenarios take it (`head -1`), so they may talk to the far one. SUI and quest-status keys are per screenplay and player, so two copies share them.
- **City data has no shop field.** A shop in another city is a new site file, a `spawns` entry or a row in `fb_city_shops.lua`; check lot, no-build zone, furniture and placement. Theed and Coronet exist in `tasks/cities/` (starport, plaza, cantina cell) for positions.

### City shops (Theed, Coronet)
- `tasks/tatooine/fb_city_shops.lua` (one table: spot, cell, rows) + one handler; six keepers, each with its own mobile and conversation file. Theed: hotel lobby (outfitter, stock cell 1697377), medcenter west ward (apothecary, 1697364), tent by the salon (gallery, outdoors). Coronet: starport foyer (outfitter, 1855675), outside the garage (speeder yard), cantina (galley, 8105496). Stock cell ids: a world edit that moves or removes those buildings strands the keepers.
- **Borrows lists:** the speeder yard sells `FbVehicleDealer.items`; the galley names rows of the chef's catalogue (renaming a dish drops it from the galley; `checkCityShops` catches that).
- **Rules the check enforces:** outfitter armour is padded/bone (at most 20), CDEF guns only (the Coronet one also sells the Field Stimpack); gallery pieces are not in the merchant's pool.
- **Saved data:** `object/tangible/medicine/fb_stimpack_field.iff` (medicineUse 0; keep the path). Vex Renn (`fb_stim_dealer.lua`, Trade Hall) sells it too (test `stim-dealer`). A non-medic uses it by its radial Use only, on itself: `healdamage` is a medic ability, so `StimPack.idl` runs it server-side for this template (from a backpack too: `FbFieldStimPack.h`; all other medicine must lie directly in the inventory, as stock) and `ObjectControllerImplementation.cpp` (`fbUsesFieldStimPack`) lets exactly that past the ability check (renaming the template breaks both). It is also the new character's starter stim (`commonStartingItems`, given by C++ at creation; its name is on the template); existing characters keep their old pack. The other stims, including foraged stimpack loot, still need healing_ability 5. Lab `findItem:<char>:stimpack` matches both (`stimpack-heals` uses it).
- **Also mentions them:** three cantina lines each in `tasks/cities/naboo_theed.lua` (and `tools/citygen`, which writes that file) and `corellia_coronet.lua`. Move or rename a shop and change those.
- **Test:** `shops-theed`, `shops-coronet` (shared steps in `tools/scenarios/lib/city-shops.sh`), lab `cityShops`, `buyCity`.

### Raw resource dealer
- `fb_resource_dealer.lua`: for each of ~400 types, the **highest mean-quality** spawn ever known (`getResourceSpawnsAll`; ties go to in-shift), else `spawnResourceOfType` makes one (random stats, enters the world, harvestable). The stack is that real spawn (`givePlayerResourceNamed`), so its stats cannot be edited per sale. 1 cr a unit; catalogue cached 5 min.
- **Also says "best":** file header, window prompts, `fb_resource_dealer_conv.lua`, lab `resourceDealer`.
- **Shared with:** harvesters, survey, crafting, factories; lab `resources`; citizens' pilot (`getResourceSpawns`). Bindings in `src/.../director/DirectorManager.cpp`.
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

# Board — who is doing what (read this before you start, update it when you start and when you finish)

The repo is shared by several agents and by Chuck. One game server exists: **the bench**, the main checkout at
`~/workspace/Core3`, running from its `MMOCoreORB/bin/`. Everyone else works in a **worktree** of their own
(`~/workspace/Core3-<name>`, branch `feature/<name>`) and borrows the bench to test. `tools/swg` enforces the
borrowing with a lock; this file carries the intent.

## Lanes

| Agent | Branch | Task (roadmap item) | Status | Bench | Updated |
|---|---|---|---|---|---|
| chuck | — | play-testing, design calls, merges by request | ongoing | as needed | 2026-10-20 |
| alice | `feature/alice` | Phase 7 Citizens: batches merged 2026-10-21 (421d50e15d) and 2026-10-22 (f1c39d871f); third batch 2026-10-23 (the citizens' first day read back: condition/clone, server-named creatures, land-only and buildable resource spots, shuttle routing, the hunt and harvester loops verified live — Teyla kills worrts, Wex runs an ore harvester near Kor Vella) gating, then Chuck's `bench merge feature/alice`; next: the live-world server (Chuck's call), grouping/follow | gate | yes | 2026-10-23 + the threat scan (lab `threats`, hunt guards, escape walk; Teyla's ground moved south after the story camp killed her twice), merged 2026-10-23; 7.5 training (lab `trainable`/`trainers`, pilot `train` through the stock trainer conversation, indoor paths on the floor, the snapshot-NPC crash in `getCreatureTemplateName`) + scouts harvest corpses (seat `fight --harvest`, the hunt) gated `f4f623846f` 2026-10-23 night (two flakes on the way: the broker converse, unexplained; the server's 1-in-51 concentrated-sample window, now answered by `tools/seat sample`), merged by Chuck 2026-10-24 (723eefc64e); the bazaar batch on `feature/alice-bazaar` (Lua `getInventoryItems`, lab `bazaarNear`, seat `sell`/`retrieve`, pilot `sell`, scenario `seat-sell`, the converse double-ask and the loot verdict from the loot's own messages) gated `2b3e1a7be8` 2026-10-24 (47/47, no flakes); waits for `feature/companion` to land, then merges `unstable` in, re-gates, and goes to Chuck |
| claude | `feature/client` | `live tag` picks the next free name; `live client` patches the client's saved floating-ids option; docs | coding | — | 2026-10-28 |
| claude | `feature/vendors` | vehicle dealer + raw resource dealer in the Trade Hall; several game windows at once | coding | — | 2026-10-29 |
| claude | `feature/depot` | the component depot: every crafting component, rolled or raw, generated catalogue | coding | — | 2026-10-30 |
| claude | `feature/enclave` | the enclave cells admit the Padawan box (the door did, the cells did not) | coding | — | 2026-10-31 |
| claude | `feature/ladder` | the Masters' sit poll (SITTING was nil), Initiate/Padawan titles on the ladder | coding | — | 2026-10-31 |
| claude | `feature/sitpoll` | the Masters' sit poll survives login and is re-armed by the talk | coding | — | 2026-10-31 |
| claude | `feature/shadows` | Sith Shadow camps for the Masters' kill tasks (stock has none in the world) | coding | — | 2026-10-31 |
| claude | `feature/padawan` | the Padawan title sets Jedi state 2 (discipline trees); titles caught up at login; quick gate on unstable vs the newest tag | coding | — | 2026-11-01 |
| claude | `feature/craftxp` | crafting experience x5 (own rate beside the global x3) | coding | — | 2026-11-01 |
| claude | `feature/practice` | crafting practice mode pays x5 the schematic experience (config key) | coding | — | 2026-11-02 |
| claude | `feature/frogs` | the blue frog terminals off (config) | coding | — | 2026-11-02 |
| claude | `feature/resfactory` | the resource dealer sells every kind (best ever seen, or a vein found); factories an item a second | coding | — | 2026-11-02 |
| claude | `feature/depotnames` | the component depot's shelves carry the game's own names (string tables) | coding | — | 2026-11-02 |
| claude | `feature/foodvendor` | the chef: every crafted food and drink at a master's numbers, the cantina drinks, no spice | coding | — | 2026-11-02 |
| claude | `feature/enclave2` | the enclave rooms set up at boot with the ranking system off (the inner doors were shut) | coding | — | 2026-11-03 |
| claude | `feature/jedixp` | Jedi experience x5 (own rate beside crafting) | coding | — | 2026-11-03 |
| claude | `feature/buffs` | the medical droid's buffs refresh on a second visit and last eight hours | coding | — | 2026-11-03 |
| architect | `feature/hudlayout` | the new game screen, stage 1 of 5: the stock HUD pieces moved to the Center stage layout (test only; production lock widened to any ui file); second pass after Chuck's look: rows of ten, wider centred bars, the two empty boxes, typing line after Enter; then the three theme palettes (Imperial, Rebel, Pirate) with their own production approval | built, offline checks only; not on a bench, not seen in the client | — | 2026-12-30 |
| hudshapes | `feature/hudshapes` | the new game screen, custom shapes: tooling only (PNG to DDS, the shapes list with per-piece switches, placeholder sheet, a fourth production approval, scenario `ui-shapes`); shapes OFF, archive byte-identical to before; waits for real art and a client look | built, offline checks only; not on a bench, not seen in the client | — | 2026-12-31 |
| claude | `feature/lanlogin` | a laptop on the network can play: the login server announces the host's LAN address to a remote client | coding | — | 2026-11-04 |
| sysmap | `feature/sysmap` | docs/System-Map.md: how the systems connect (docs only) | ready to merge | — | 2026-12-21 |
| claude | `feature/petgroup` | /invite on your own pet groups it (group XP with a droid) | coding | — | 2026-11-04 |
| chef | `feature/chef` | the chef sells good food (0.75), dead rows gone, ingredients labelled; waits for QA | ready for QA | — | 2026-12-21 |
| dealer | `feature/dealer` | the resource dealer sells house stock (60% up each type's range); C++, needs a build; waits for QA | ready for QA | — | 2026-12-21 |
| claude | `feature/shops` | FB-72 / FB-44 sell starter gear unless the server's config says full stock; Imperial Armorer on full-stock servers only; Klee removed (on `feature/startmoney`) | ready for QA | — | 2026-12-21 |
| claude | `feature/redcrystal` | the component depot sells no red saber crystal | ready for QA | — | 2026-12-21 |
| claude | `feature/callcrystal` | the calling crystal (on `redcrystal` + `sysmap`) | committed, untested; for QA | — | 2026-12-21 |
| guild | `feature/guild` (on `feature/sysmap`) | 2.18 the Crafters' Guild: work orders, standing, members' shelf | built, not run on a server | — | 2026-12-21 |
| cityshops | `feature/cityshops` (on `feature/chef`) | three small shops near arrival in Theed and in Coronet, cantina gossip; scenarios `shops-theed`, `shops-coronet` not yet run | ready for QA | — | 2026-12-21 |
| combined | `feature/combined` | sysmap, petgroup, chef, dealer, startmoney, droidfee, shops, redcrystal, callcrystal, guild, cityshops merged into one branch for one gate (C++; needs a build) | ready for QA | — | 2026-12-22 |
| claude | `feature/waypoint` | the Masters' waypoints (Sith Shadow camp, the other enclave) raised a nil-function error | ready for QA | — | 2026-12-22 |
| townshops | `feature/townshops` | eight small shops in Bestine, Mos Espa and Anchorhead; Bestine living-world cantina moved to the large cantina; five shop scenarios and the picked set green on bench2 | ready for QA | — | 2026-12-28 |
| test-fixes | `feature/test-fixes` | planner selftest tenant count; `gotoNpc` heading units and `los=`, checked by `component-depot` (not yet run on a server with the new Lua) | ready for QA | — | 2026-12-29 |
| cuicons | `feature/cuicons` | colour ability icons, test only: patched ui_styles, icon sheets outside git, `live client` swaps the archive | merged into unstable; not for production before Chuck says yes | — | 2026-12-29 |
| cuicons2 | `feature/cuicons2` | colour icons for the 51 everyday commands too, test only | built and checked offline; for QA | — | 2026-12-29 |
| _(add a row with `swg agent new <name>`)_ | | | | | |

Status words: `planning`, `coding`, `testing` (holds the bench), `gate` (running `swg test all`), `ready to merge`,
`merged`, `blocked: <why>`. Keep one row per agent; retire the row with the agent.

## Rules

1. **Never edit files in the bench checkout.** It is the deployment target, not a workspace; `swg bench use` moves
   its checkout around and will refuse a dirty tree. Work in your worktree; commit there.
2. **One branch per agent, one roadmap item per branch.** Branch from `unstable`, name it `feature/<agent>` or
   `feature/<agent>-<item>`. Commit messages `Phase X.Y: <what>`.
3. **Testing means the bench, and the bench is locked.** `swg bench use <your-branch>` takes the lock for you
   (90 min, renew with `swg lock`), deploys your commit (build / restart / reload as needed), then `swg test …`.
   Every `swg` command that touches the server refuses to run while another agent holds the lock; `SWG_WAIT=1`
   queues you. Read-only looks (`swg status`, `swg logs`, `swg cmd --shared …`) never need it.
4. **Release the bench when you stop testing** (`swg bench release`): it goes back to `unstable` and the lock
   opens. A hold expires on its own; an abandoned lock may be broken with `swg unlock --force` after checking the
   board.
5. **Merge only through a gate.** `swg test quick` (unit, Lua, bot, the scenarios covering your changed paths; ~10 min)
   records a pass for a branch without C++ changes; a branch that changes C++ needs `swg test all` (~80 min).
   `swg bench merge <branch>` refuses without a pass for that exact commit, then merges `--no-ff` into `unstable` and pushes.
   A production tag (`swg live tag`) needs a full `swg test all` on the `unstable` tip. Give every new scenario a
   `# covers:` line naming the files it protects, or the quick gate will not run it for them.
   After that, `git -C <your worktree> rebase unstable` or retire the worktree (`swg agent done <name>`).
6. **Shared state that is not code:** the test accounts (`claude-admin`, `claude-player`, ten-character cap),
   quest-status registries, world edits in `tre-src/world/`, sites in `tasks/sites/`, the ODB. Scenarios may
   use the lab accounts freely *while holding the lock*. Do not load snapshots or write to other accounts
   without Chuck.
7. **Write it down the same session:** `docs/dev-notes.md` for what you learned, `CLAUDE.md` for anything the next
   agent needs before touching the code, the roadmap tick when an item ships, this board when your status
   changes. Commit docs with the work they describe.
8. **Ask Chuck** before: pushing anything but `unstable` through the gate, merging into `unstable` by hand,
   loading a snapshot, DB writes outside the lab accounts, changing `.claude/settings.json`.
9. **The live instance is production.** Nothing tests there (`swg --live` refuses gates, builds and bots; seats run only
   finished citizen behaviour). It runs the newest `chuck-stable-*` tag, deployed by `swg live deploy` after a snapshot;
   the tag is cut by Chuck's say-so (`swg live tag`) once he has played the content on the bench. Tell Chuck and alice
   before any live restart.

## How a session goes

```
cd ~/workspace/Core3-<name> && claude          # your worktree; CLAUDE.md and this board load with it
tools/swg whoami                                # "<name>" — the lock will carry this
# … code, commit on feature/<name> …
tools/swg bench use feature/<name>              # lock + deploy (reload for Lua, restart for mobiles, build for C++)
tools/swg test scenario <yours>                 # iterate: edit in the worktree, commit, bench use again
tools/swg test all                              # the gate, ~30 min, records a pass for this commit
tools/swg bench merge feature/<name>            # --no-ff into unstable + push (needs the pass)
tools/swg bench release                         # bench back on unstable, lock open (before agent done)
tools/swg agent done <name>                     # retire the worktree; releases the bench if you still hold it
```

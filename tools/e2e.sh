#!/usr/bin/env bash
# In-game check for MineColonies slices 1–4: a town hall founds a colony, a citizen joins it and
# farms, a lumberjack fells whole trees and replants them, a miner sinks a 1x1 shaft, each worker's
# trade tool is a request the colony's chest fulfils, and the colony survives a quit and relaunch.
#
# Every mod command is typed with `ctl chat "/cmd"` because `ctl command` runs the console path
# and bypasses the native `perform_command` hook.
#
# The scratch home goes under `E2E_TMP` when the launcher's env block exports one (the campaign's
# `/tmp` is a 7.5 GB tmpfs that has filled before).
#
# The End, in the void at x=2000 (away from the central island, its dragon egg and the ambient
# item entities of a generated level), on a stone floor laid before anything is placed.
#
# Default run (the launcher-built game carrying the flat SDK package):
#  A  placing the town hall founds a colony: the default "<owner>'s Colony", a 64-block radius
#     (4 chunks), owner set, saved in the block entity;
#  B  `/minecolonies colony rename Riverside` renames it and the next read shows the new name;
#  C  a second town hall 120 blocks away is REFUSED (under the 128-block distance,
#     `ColonyManager.java:313-320`), the block never appears and the chat says why;
#  D  a town hall 120 blocks across and 200 blocks up is refused too: the distance is
#     horizontal (upstream's 3D check would allow it — the defect this port fixes);
#  E  a town hall 200 blocks away is refused because the player already owns a colony;
#  F  the farmer's hut, two mature crops, and the colony's chest holding one scythe — the
#     farmer's trade tool;
#  G  `/minecolonies citizen hire Ada` summons the citizen and the roster shows it;
#  H  `/minecolonies job assign Ada farmer` is accepted (the hut is standing), the citizen
#     holds NO tool, `/minecolonies requests` reads `1 request: Ada needs minecolonies:scythe`,
#     the scythe is taken from the chest into its main hand, the request clears and `job info`
#     reads "holding minecolonies:scythe";
#  I  the job TICKS: the near crop is harvested (age 7 -> 0), the colony counts it, and the
#     citizen walks toward the far one (its position moves east);
#  J  a citizen with NO colony tag, beside its own mature crop far outside the colony, does
#     nothing: the crop stays mature and the citizen does not move (the differential);
#  K  the colony survives `quit` and a relaunch: name, roster, radius and harvested count are
#     the same, the farmer still HOLDS its scythe (the hand survived the save), and the job
#     ticks again on a fresh crop;
#  L  a LUMBERJACK: a four-log oak tree with a leaves cap; while the hired citizen is still
#     unemployed the tree stays whole (the counterfactual), then `job assign … lumberjack`
#     fells all four logs, leaves the leaves, puts 4 oak_log in the colony's chest and replants
#     a sapling on the stump's soil because the chest held one; a second tree with no sapling in
#     the chest is felled the same way and its soil is left bare;
# L1  the lumberjack's HUT is its building (slice 3): with none in the colony the assignment is
#     REFUSED by name, and the citizen beside the whole tree leaves it whole over 200 ticks;
# L2  the hut is placed: `/job info` reads "lumberjack's hut present" and the assignment is
#     accepted; the chest is EMPTY, so the citizen holds nothing, `/minecolonies requests` reads
#     `1 request: Bo needs minecraft:iron_axe` and the tree stays WHOLE over 200 ticks (the
#     unarmed counterfactual); one iron axe in the chest is taken into the hand, the request
#     clears, `job info` reads "holding minecraft:iron_axe", and the tree then falls;
# L3  the hut is BROKEN: the block is air and the same command reads "lumberjack's hut missing",
#     so the marker went with the block;
#  M  a MINER: while the hired citizen is still unemployed an eight-block stone column over
#     bedrock stays whole (the counterfactual), then `job assign … miner` with no pickaxe in the
#     colony leaves it whole and reads `1 request: Cass needs minecraft:iron_pickaxe`; one
#     pickaxe in the chest is taken into the hand, the request clears, and the miner digs the
#     shaft 1x1 down to the bedrock, leaves the bedrock and the four neighbouring floor blocks
#     untouched, and puts 8 cobblestone in the colony's chest;
# M1  the MINE is the miner's building: placed inside the colony, `/job info` reads "mine present"
#     before the assignment is accepted;
#  O  a HUNGRY worker asks the colony for food: with the chest empty and a whole tree inside the
#     colony but outside the lumberjack's search, `/job info` reads the saturation every work tick
#     until it reaches 0, the tree stays whole, and `/minecolonies requests` reads
#     `1 request: Bo needs minecraft:bread`; one bread in the chest is eaten, the saturation reads
#     full again, the request clears and the fed lumberjack walks to the tree and fells it;
#  P  the SCYTHE's own use: in survival, right-clicking an immature crop leaves it at age 3 and
#     wears nothing; a mature crop is harvested and left replanted (age 0) and the scythe reads
#     damage 1; a second use on the replanted crop wears nothing; a mature crop 6 blocks away is
#     beyond the 4.5-block reach and stays age 7, unworn;
#  Q  a GUARD: a hostile mob is summoned beside a citizen; with no guard tower the guard
#     assignment is REFUSED by name and the mob is untouched; the tower placed, the assignment is
#     accepted, `job info` reads "guard tower present, holding nothing", the colony requests a
#     sword, and the unarmed guard leaves the mob standing; one sword from the chest reaches the
#     guard's hand, the request clears, and the guard kills the mob (`job info` reads
#     "1 mobs killed");
#  R  a COOK: the colony's chest holds three wheat and no dining hall stands, so the assignment is
#     REFUSED by name and the wheat stays over 200 ticks; the dining hall placed, the cook is
#     assigned and three wheat become one bread in the chest (`job info` reads "1 meals baked");
#     an emptied store then waits: no bread appears and the request line is unchanged;
#  S  a SAWMILL (the crafter family): the colony's chest holds one oak log and no sawmill stands,
#     so the assignment is REFUSED by name and the log stays over 200 ticks; the sawmill placed,
#     the carpenter is assigned and one log becomes four planks in the chest (`job info` reads
#     "1 items crafted"); an emptied store then waits: no planks appear and the request line is
#     unchanged;
#  T  a STONEMASON (the crafter family's second hut, the first two-input recipe): the chest holds
#     one cobblestone and one sand and no stonemason's hut stands, so the assignment is REFUSED by
#     name and both inputs stay over 200 ticks; the hut placed, the stonemason is assigned and the
#     pair becomes one sandstone in the chest (`job info` counts the craft); an emptied store then
#     waits: no sandstone appears and the request line is unchanged;
#  T2 the stonemason's MULTI-COUNT recipe (the jar's `end_stone.json`): seven sandstone and one
#     ender pearl are one short, so they wait with the store unchanged; one more sandstone and the
#     mason turns eight sandstone plus the pearl into EIGHT end stone (`job info` counts a second
#     craft);
#  T3 the stonemason's REMAINING jar recipes (prismarine, prismarine bricks, red sandstone): a lone
#     shard waits unchanged, then cobblestone plus the shard become one prismarine, stone bricks
#     plus a shard one prismarine bricks, and cobblestone plus red sand one red sandstone (`job
#     info` counts each craft);
#  U  a starving citizen costs the colony one happiness, and its meal gives it back;
#  V  a hut's claim grows the colony from 64 to 80 blocks, and a hut twenty chunks out stops
#     at the 320-block maximum (a SELFTEST=radius leg expects the unchanged size);
#  W  a BUILDER raises a standing hut: with an empty colony chest the hut reads
#     `0/8 built, level 1` and its ring stays empty; four wall blocks build the ring's first
#     half (`4/8 built, level 1`), four more complete it (`8/8 built, level 2`), the chest is
#     empty and the eight blocks around the hut read the hut's own id; the colony's claim
#     follows the new level (the guard tower's range 2 -> 3, 96 -> 112 blocks);
#     BUILDER_SELFTEST=1 expects the unbuilt read, so a builder that never built passes the
#     inverted leg and fails the normal one;
#  N  the twelve carried recipes (the eleven huts and the scythe) are crafted in a real
#     crafting table, each
#     asserting its id, its count,
#     an emptied grid and a consumed ingredient, with wrong-ingredient controls that must craft
#     nothing; the scythe is read back from the inventory and an unknown minecolonies id is refused;
#  X  a RAID: the owner's command starts it (no raid before it), three raiders stand and the colony
#     reads `raid 1/3`; the guard kills one raider and the colony's kill counter rises by one; each
#     cleared wave brings the next (`raid 2/3`, `raid 3/3`), the last raider ends it (`no raid`) and
#     costs the colony exactly one happiness; RAID_SELFTEST=1 expects `raid 3/3` after that last
#     raider, so a port that never ran the raid passes the inverted leg and fails the normal one
#     (`SELFTEST=raid` sets it).
#  Y  the request GUI: Bo takes the farmer's job with no scythe in hand and an empty colony chest,
#     so `/minecolonies requests` reads `1 request: Bo needs minecolonies:scythe`; `requests open`
#     opens a menu whose title reads `Requests` with one row holding the scythe; a click on that
#     row cancels the request (the row empties and `/minecolonies requests` reads `requests: none`);
#     with no requests the same command opens the same titled menu with no request rows.
#     REQUESTS_SELFTEST=1 expects the row to still hold the scythe after the click, so a port that
#     never handled it passes the inverted leg and fails the normal one (`SELFTEST=requests`).
# AA  the citizen's own request window: with Bo the farmer holding no scythe (and none in the
#     colony's chest) `/minecolonies citizen open Bo` opens a menu titled `Requests` whose one
#     row holds the scythe; a click on that row cancels the request (the row empties and
#     `/minecolonies requests` reads `requests: none`); the same command for that citizen with
#     no request opens the titled menu with no rows. CITIZEN_SELFTEST=1 expects the row to still
#     hold the scythe after the click, so a port whose click did nothing passes the inverted leg
#     and fails the normal one (`SELFTEST=citizen`).
# AB  the crafting request: Bo the farmer holds no scythe and the colony's chest holds the
#     scythe's carried recipe one ingredient short, so `/minecolonies requests` reads
#     `1 request: Bo needs minecolonies:scythe`; the sawmill works but makes no scythe; with the
#     last ingredient added the sawmill crafts the scythe into the chest, the courier puts it in
#     Bo's hand, `job info` reads `holding minecolonies:scythe` and the request clears.
#     CRAFTING_SELFTEST=1 expects Bo to still hold nothing after the sawmill had the
#     ingredients, so a port that never crafted passes the inverted leg and fails the normal one
#     (`SELFTEST=crafting`).
#  Z  the pickup family: a dropped ingot inside the colony becomes `1 request: pickup
#     minecraft:iron_ingot` (read while its vanilla pickup delay holds the courier); once the
#     delay is cleared the courier takes it into the colony's chest and the request clears; an
#     ingot dropped outside the colony stays on the ground and opens no request (the
#     differential). PICKUP_SELFTEST=1 expects the chest still empty, so a courier that never
#     took it passes the inverted leg and fails the normal one (`SELFTEST=pickup`).
# AC  the delivery family: Bo the farmer stands 24 blocks from the colony's chest (outside its
#     16-block store search) which holds one scythe, so Bo cannot take it itself and the colony
#     records the delivery request (`1 request: Bo needs minecolonies:scythe`); with no courier
#     employed the scythe stays in the chest and the request stays open (the counterfactual);
#     the Courier's Hut is the courier's building, so the assignment is refused by name until
#     the hut stands (`needs courier's hut in the colony`), and `job info` reads
#     `courier's hut present` once Eli holds the job; Eli walks from the chest to Bo and the
#     scythe lands in Bo's hand (`job info` reads `holding minecolonies:scythe`) and the request
#     clears; breaking the hut drops its item and the same readout turns to
#     `courier's hut missing`. DELIVERY_SELFTEST=1 expects the scythe still in the chest and the
#     request still open after the courier had the time to walk, so a port that never delivered
#     passes the inverted leg and fails the normal one (`SELFTEST=delivery` sets it).
# AD  the Warehouse is the courier's second source: the colony's chest is empty and the Warehouse
#     holds one scythe; Bo the farmer stands 24 blocks from the chest with no scythe, so its
#     request is a delivery `/minecolonies requests` reads as `1 request: Bo needs
#     minecolonies:scythe`; the courier takes the scythe from the Warehouse and Bo reads
#     `holding minecolonies:scythe` with the request cleared; with the Warehouse emptied (its
#     scythe in Bo's hand) and no chest copy, the same request stays open over 400 ticks, and
#     `job info Eli` reads `courier's hut present` throughout. WAREHOUSE_SELFTEST=1 expects the
#     scythe still in the Warehouse after the courier had the time to walk, so a port that never
#     takes from the Warehouse passes the inverted leg and fails the normal one
#     (`SELFTEST=warehouse` sets it).
# AE  the Eat branch of the delivery family: Bo the farmer holds its scythe, is driven to
#     saturation 0 and stands 24 blocks from the colony's chest, which holds bread, so its meal
#     request is a delivery Bo cannot serve itself (`1 request: Bo needs minecraft:bread`); with
#     no courier employed the bread stays in the chest, Bo stays `saturation 0/60 (hungry)` and
#     the request stays open over 400 ticks (the counterfactual); the courier is employed and
#     walks to Bo, and Bo reads a non-zero saturation with `requests: none` (the delivered meal
#     was eaten, not handed: a bread in the hand would leave it hungry). EAT_SELFTEST=1 expects
#     Bo still `saturation 0/60 (hungry)` and the request open after the courier had the time to
#     walk, so a port that never eats a delivered meal passes the inverted leg and fails the
#     normal one (`SELFTEST=eat` sets it).
#
# CONTROL=1 first launches the **unmodified** Nightly (`CONTROL_GAME`, the launcher's control
# export): every mod id must then be unknown, which is what proves the package supplied them.
#
# SELFTEST=1 sets both inversions below (the tool hand and the miner's depth), so the run must
# fail: a port whose hand write silently did nothing, or whose miner stopped one block short,
# cannot pass it. TOOL_SELFTEST=1 inverts only the "held" read: after the axe is taken from the
# chest the citizen must read "holding nothing" although it holds the axe — a port that never
# wrote the hand passes the inverted leg and fails the normal one. MINER_SELFTEST=1 inverts only
# M's expected depth (9 blocks above the bedrock instead of 8).
# FOUNDING_SELFTEST=1 flips C's expectation instead (the second town hall must have been
# refused), the slice-1 leg. HUT_SELFTEST=1 flips L3 (a broken hut must still read "present"), so
# a port whose marker outlived its block passes that leg and fails the normal one: the break
# assertion can fail. SATIETY_SELFTEST=1 flips O's "fed" read: after the bread the citizen must
# still read `saturation 0/60 (hungry)`, so a port whose meal was never applied passes the
# inverted leg and fails the normal one. SCYTHE_SELFTEST=1 flips P's harvest read (the mature
# crop must still read age 7), so a port whose use hook never ran passes it and fails the normal
# one; `SELFTEST=scythe` sets it (the workflow's inverted leg with selftest_name=scythe).
# GUARD_SELFTEST=1 flips Q's kill read (the mob must still stand although the guard holds its
# sword), so a guard that never struck passes it and fails the normal leg; `SELFTEST=guard` sets it.
# COOK_SELFTEST=1 flips R's bake read (the chest must still hold three wheat and no bread after the
# cook worked), so a cook that never baked passes it and fails the normal leg; `SELFTEST=cook` sets it.
# SAWMILL_SELFTEST=1 flips S's craft read (the chest must still hold one oak log and no planks after
# the carpenter worked), so a sawmill that never crafted passes it and fails the normal leg;
# `SELFTEST=sawmill` sets it. STONEMASON_SELFTEST=1 flips T's craft read (the chest must still hold
# the cobblestone and the sand and no sandstone after the stonemason worked), so a stonemason that
# never crafted passes it and fails the normal leg; `SELFTEST=stonemason` sets it.
# HAPPINESS_SELFTEST=1 flips U's starving read (the colony must still read the same happiness
# although its citizen is starving), so a port that never updates happiness passes it and fails
# the normal leg; `SELFTEST=happiness` sets it.
# LEVEL_SELFTEST=1 flips V's level read: after a hut is upgraded to level 4 the colony must still
# read its old size, so a port that never re-derives the claim from the level passes the inverted
# leg and fails the normal one; `SELFTEST=level` sets it.
# GUARDLEVEL_SELFTEST=1 flips V's guard-tower read: after the guard tower is upgraded to level 2
# the colony must still read the 96 blocks of its level-1 claim, so a port that never widens the
# guard's range from 2 to 3 passes the inverted leg and fails the normal one; `SELFTEST=guardlevel`
# sets it.
# BUILDER_SELFTEST=1 flips W's build read: after the builder worked the hut must still read
# `0/8 built, level 1`, so a builder that never built passes the inverted leg and fails the normal
# one; `SELFTEST=builder` sets it. BUILDER_HUT_SELFTEST=1 flips W's building read: after the
# Builder's Hut stands, `job info Hana` must still read `builder's hut missing`; `SELFTEST=builder_hut`
# sets it. BUILDER_TOOL_SELFTEST=1 flips W2's held read: after the courier delivered the hammer,
# `job info Hana` must still read `holding nothing`; `SELFTEST=builder_tool` sets it.
# RAID_SELFTEST=1 flips X's cleared read: after the last raider
# the colony must still read `raid 3/3`, so a port that never ran the raid passes the inverted leg
# and fails the normal one; `SELFTEST=raid` sets it.
# REQUESTS_SELFTEST=1 flips Y's cancel read: after a click on the request GUI's row it must still
# hold the scythe, so a port whose click did nothing passes the inverted leg and fails the normal
# one; `SELFTEST=requests` sets it.
# PICKUP_SELFTEST=1 flips Z's take read: after the dropped ingot's pickup delay is cleared the
# colony chest must still be empty, so a courier that never took it passes the inverted leg and
# fails the normal one; `SELFTEST=pickup` sets it.
# DELIVERY_SELFTEST=1 flips AC's delivered read: after the courier had the time to walk to Bo the
# scythe must still be in the chest and the request still open, so a port that never delivered
# passes the inverted leg and fails the normal one; `SELFTEST=delivery` sets it.
# WAREHOUSE_SELFTEST=1 flips AD's warehouse read: after the courier had the time to walk the
# scythe must still be in the Warehouse and the request open, so a port that never takes from
# the Warehouse passes the inverted leg and fails the normal one; `SELFTEST=warehouse` sets it.
# EAT_SELFTEST=1 flips AE's fed read: after the courier had the time to walk, Bo must still read
# `saturation 0/60 (hungry)` and the request still be open, so a port that never eats a
# delivered meal passes the inverted leg and fails the normal one; `SELFTEST=eat` sets it.
# AF  the courier's own hunger: Bo takes deliveryman and is driven to saturation 0 with bread in
#     the colony's chest; `/minecolonies requests` reads `1 request: Bo needs minecraft:bread`,
#     and with no second courier Bo stays `saturation 0/60 (hungry)` and the request stays open
#     over 400 ticks (the counterfactual: a courier never serves itself). Eli takes deliveryman
#     too, walks to Bo, and Bo reads a non-zero saturation with `requests: none`. OWN_SELFTEST=1
#     expects Bo still hungry and the request open after the other courier had the time to walk,
#     so a port that never delivers to a courier passes the inverted leg and fails the normal
#     one (`SELFTEST=own` sets it).
# AG  the Warehouse's own menu: right-clicking `minecolonies:blockhutwarehouse` opens its
#     storage window, titled Warehouse with the racks' 27 slots; one bread moved from the
#     inventory into rack slot 300 is asserted through the block's container, survives
#     closing and re-opening the window (the re-opened window shows it), and moves back out
#     (the container empty again). `job info Eli` reads `courier's hut present` throughout.
#     WAREHOUSE_MENU_SELFTEST=1 expects the container to still read empty after the click, so
#     a port whose menu never moves an item passes the inverted leg and fails the normal one
#     (`SELFTEST=warehouse_menu` sets it).
# AH  the cook serves the colony's hungry (the Waiter's other half): Bo the farmer holds its
#     scythe, is driven to saturation 0 and stands 24 blocks from the colony's chest, which
#     holds bread, so `/minecolonies requests` reads `1 request: Bo needs minecraft:bread`.
#     With no cook employed the bread stays, Bo stays `saturation 0/60 (hungry)` and the
#     request stays open over 400 ticks (the counterfactual); a cook employed in the dining
#     hall serves the bread, Bo reads a non-zero saturation and the request clears.
#     `job info Eli` still reads `courier's hut present` at the end. COOK_SERVE_SELFTEST=1
#     expects Bo still hungry and the request open after the cook had the time to serve, so a
#     port whose cook never serves passes the inverted leg and fails the normal one
#     (`SELFTEST=cook_serve` sets it).
# AI  the cook walks to the citizen it serves: Bo is driven to saturation 0 with bread in the
#     pantry and stands 24 blocks from the cook, which starts by the hall. Over the first 200
#     ticks Bo stays `saturation 0/60 (hungry)` and the bread stays in the chest (a
#     serve-at-any-distance port would already have fed it); `ctl entities` then reads the cook
#     closing within 2.5 blocks of Bo, and only then Bo reads a non-zero saturation with
#     `requests: none`. COOK_WALK_SELFTEST=1 expects Bo still hungry after the walk window, so a
#     port whose cook serves without walking fails it and one that never serves fails the normal
#     leg (`SELFTEST=cook_walk` sets it).
#
# The game must be a build of `horizon-mod.toml`'s `[native]` pin: a native `.hmod`'s Rust is
# compiled by the launcher against exactly that build, so a game built at another pin is not
# this mod's. `GAME` names it; nothing here builds one.
set -Eeuo pipefail
export LC_ALL=C
[ -z "${MC_DEBUG:-}" ] || set -x

CONTROL=${CONTROL:-0}
SELFTEST=${SELFTEST:-0}
TOOL_SELFTEST=${TOOL_SELFTEST:-$SELFTEST}
MINER_SELFTEST=${MINER_SELFTEST:-$SELFTEST}
FOUNDING_SELFTEST=${FOUNDING_SELFTEST:-0}
HUT_SELFTEST=${HUT_SELFTEST:-0}
SATIETY_SELFTEST=${SATIETY_SELFTEST:-0}
SCYTHE_SELFTEST=${SCYTHE_SELFTEST:-0}
GUARD_SELFTEST=${GUARD_SELFTEST:-0}
COOK_SELFTEST=${COOK_SELFTEST:-0}
COOK_SERVE_SELFTEST=${COOK_SERVE_SELFTEST:-0}
COOK_WALK_SELFTEST=${COOK_WALK_SELFTEST:-0}
SAWMILL_SELFTEST=${SAWMILL_SELFTEST:-0}
STONEMASON_SELFTEST=${STONEMASON_SELFTEST:-0}
HAPPINESS_SELFTEST=${HAPPINESS_SELFTEST:-0}
RADIUS_SELFTEST=${RADIUS_SELFTEST:-0}
LEVEL_SELFTEST=${LEVEL_SELFTEST:-0}
GUARDLEVEL_SELFTEST=${GUARDLEVEL_SELFTEST:-0}
BUILDER_SELFTEST=${BUILDER_SELFTEST:-0}
BUILDER_HUT_SELFTEST=${BUILDER_HUT_SELFTEST:-0}
BUILDER_TOOL_SELFTEST=${BUILDER_TOOL_SELFTEST:-0}
RAID_SELFTEST=${RAID_SELFTEST:-0}
REQUESTS_SELFTEST=${REQUESTS_SELFTEST:-0}
CITIZEN_SELFTEST=${CITIZEN_SELFTEST:-0}
PICKUP_SELFTEST=${PICKUP_SELFTEST:-0}
CRAFTING_SELFTEST=${CRAFTING_SELFTEST:-0}
DELIVERY_SELFTEST=${DELIVERY_SELFTEST:-0}
WAREHOUSE_SELFTEST=${WAREHOUSE_SELFTEST:-0}
EAT_SELFTEST=${EAT_SELFTEST:-0}
OWN_SELFTEST=${OWN_SELFTEST:-0}
WAREHOUSE_MENU_SELFTEST=${WAREHOUSE_MENU_SELFTEST:-0}
# `SELFTEST=scythe` runs the scythe phase's own inversion (the workflow's inverted leg passes
# SELFTEST_NAME as SELFTEST).
[ "$SELFTEST" != scythe ] || SCYTHE_SELFTEST=1
[ "$SELFTEST" != guard ] || GUARD_SELFTEST=1
[ "$SELFTEST" != cook ] || COOK_SELFTEST=1
[ "$SELFTEST" != cook_serve ] || COOK_SERVE_SELFTEST=1
[ "$SELFTEST" != cook_walk ] || COOK_WALK_SELFTEST=1
[ "$SELFTEST" != sawmill ] || SAWMILL_SELFTEST=1
[ "$SELFTEST" != stonemason ] || STONEMASON_SELFTEST=1
[ "$SELFTEST" != happiness ] || HAPPINESS_SELFTEST=1
[ "$SELFTEST" != radius ] || RADIUS_SELFTEST=1
[ "$SELFTEST" != level ] || LEVEL_SELFTEST=1
[ "$SELFTEST" != guardlevel ] || GUARDLEVEL_SELFTEST=1
[ "$SELFTEST" != builder ] || BUILDER_SELFTEST=1
[ "$SELFTEST" != builder_hut ] || BUILDER_HUT_SELFTEST=1
[ "$SELFTEST" != builder_tool ] || BUILDER_TOOL_SELFTEST=1
[ "$SELFTEST" != raid ] || RAID_SELFTEST=1
[ "$SELFTEST" != requests ] || REQUESTS_SELFTEST=1
[ "$SELFTEST" != citizen ] || CITIZEN_SELFTEST=1
[ "$SELFTEST" != pickup ] || PICKUP_SELFTEST=1
[ "$SELFTEST" != crafting ] || CRAFTING_SELFTEST=1
[ "$SELFTEST" != delivery ] || DELIVERY_SELFTEST=1
[ "$SELFTEST" != warehouse ] || WAREHOUSE_SELFTEST=1
[ "$SELFTEST" != eat ] || EAT_SELFTEST=1
[ "$SELFTEST" != own ] || OWN_SELFTEST=1
[ "$SELFTEST" != warehouse_menu ] || WAREHOUSE_MENU_SELFTEST=1

# The port root is always one directory above this script, in the campaign tree
# (`ports/<mod>/tools`) and on the hosted test branch (the port is the repo root).
PORT=${PORT:-$(cd "$(dirname "$0")/.." && pwd)}
# The campaign root is two above the port there; on the hosted branch it is unused
# (CTL/GAME/RES come from the workflow's env block).
CLONE=${CLONE:-$(cd "$PORT/../.." && pwd)}
# A control client from this port's own pin when its pair has been published; the
# shared folders hold whichever pin they were built at (`horizon-ee172b7` is the
# campaign pin's pair today). The ctl protocol is additive, so an older pair still
# drives a newer game, but the game is always built here at `compatibility.json`'s pin.
PIN=${PIN:-$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["horizon_revision"][:8])' \
    "$PORT/compatibility.json" 2>/dev/null || echo ee172b7)}
PIN_BIN=$CLONE/ports/_shared/bin/horizon-$PIN
[ -d "$PIN_BIN" ] || PIN_BIN=$CLONE/ports/_shared/bin/horizon-ee172b7
CTL=${CTL:-$PIN_BIN/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.4.1}}
SOCK=${SOCK:-/tmp/opencode/minecolonies-e2e.sock}
KEEP=${KEEP:-0}
WORLD=MineColoniesE2E
CONTROL_WORLD=MineColoniesControl
# The arena: a stone floor at y=100 from x=1990 to x=2220, so the refused halls at 2120 and
# 2200 stand on ground and a chunk stays loaded between them.
X0=2000
FLOOR=100
SECOND=$((X0 + 120))
FAR=$((X0 + 200))
CONTROL_X=$((X0 + 100))
# Slice 2: the colony's chest stands east of the hall; the two trees are north of it, their
# trunks two and four blocks from where the second citizen is hired; the miner's column is the
# one under the third citizen's own hire position (the miner digs straight down from its feet).
CHEST_X=$((X0 + 10)); CHEST_Y=$((FLOOR + 1)); CHEST_Z=0
# Slice 19: the raid's supply chest stands beside the guard's post, west of the hall.
RAID_CHEST_X=$((X0 - 4)); RAID_CHEST_Y=$((FLOOR + 1)); RAID_CHEST_Z=1
TREE1_X=$((X0 + 4)); TREE1_Z=-1
TREE2_X=$((X0 + 6)); TREE2_Z=-1
TREE_BASE=$((FLOOR + 1))
TREE_TOP=$((FLOOR + 5))
# The miner digs straight down from the third hire's own feet (y = FLOOR + 1), so its shaft is the
# arena's floor block at FLOOR and the seven under it, with bedrock eight blocks below.
SHAFT_X=$((X0 + 4)); SHAFT_Z=0
# Slice 3: each job's building stands inside the colony, away from the trees, the crops and the
# shaft the citizens work.
LHUT_X=$((X0 + 2)); LHUT_Y=$((FLOOR + 1)); LHUT_Z=-4
MINE_X=$((X0 + 6)); MINE_Y=$((FLOOR + 1)); MINE_Z=4
# Slice 8: the guard tower stands east of the hall, and the hostile mob is summoned two blocks
# from where the guard is put, both inside the colony.
GTOWER_X=$((X0 + 16)); GTOWER_Z=-6
GUARD_X=$((X0 + 20)); GUARD_Z=0
# Slice 9: the dining hall stands north-west of the chest, inside the colony like the other huts.
COOK_X=$((X0 + 8)); COOK_Y=$((FLOOR + 1)); COOK_Z=-10
# Slice 10: the sawmill stands north-east of the chest, inside the colony.
SAWMILL_X=$((X0 + 12)); SAWMILL_Y=$((FLOOR + 1)); SAWMILL_Z=-10
# Slice 11: the stonemason's hut stands east of the sawmill, inside the colony.
STONEMASON_X=$((X0 + 18)); STONEMASON_Y=$((FLOOR + 1)); STONEMASON_Z=-10
# Slice 24: the Courier's Hut stands south-east of the hall, inside the colony.
COURIER_X=$((X0 + 14)); COURIER_Y=$((FLOOR + 1)); COURIER_Z=-13
# Slice 31: the Builder's Hut stands north-east of the hall, inside the colony.
BUILDER_X=$((X0 + 24)); BUILDER_Y=$((FLOOR + 1)); BUILDER_Z=-10
# Slice 25: the Warehouse stands west of the hall, inside the colony and inside the courier's
# 16-block store search from the hall (the second source a delivery is taken from).
WAREHOUSE_X=$((X0 - 8)); WAREHOUSE_Y=$((FLOOR + 1)); WAREHOUSE_Z=-8
SHAFT_TOP=$FLOOR
SHAFT_BOTTOM=$((FLOOR - 8))
EXPECT_DEPTH=${EXPECT_DEPTH:-8}
# A citizen's full saturation (`ICitizenData.MAX_SATURATION`): the readout is `N/60`.
FULL_SATURATION=60
# A colony's full happiness (`HappinessConstants.MAX_HAPPINESS`): the readout is `happiness N/10`.
MAX_HAPPINESS=10
# `ServerConfiguration.maxColonySize` default: a building's claim never reaches past it.
MAX_COLONY_CHUNKS=20
if [ "$MINER_SELFTEST" = 1 ]; then
    # The counterfactual: a miner one block short must fail the depth assertion.
    EXPECT_DEPTH=$((EXPECT_DEPTH + 1))
fi

command -v jq >/dev/null || { echo "missing jq (every assertion parses a ctl reply)" >&2; exit 1; }
[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }

SCRATCH=$(mktemp -d "${E2E_TMP:-/tmp/opencode}"/minecolonies-home.XXXXXX)
export HORIZON_HOME=$SCRATCH/game
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1
mkdir -p "$(dirname "$SOCK")" "$XDG_CONFIG_HOME"
rm -f "$SOCK"

ctl() { "$CTL" --socket "$SOCK" "$@"; }
say() { ctl chat "/$1" >/dev/null; }
# The inversion marker the hosted workflow greps for to accept a non-zero inverted
# run: the generic inversion (SELFTEST=1) reads "(selftest, must fail)", a family
# inversion (TOOL_/MINER_/HUT_/FOUNDING_/SATIETY_SELFTEST=1) "(selftest: must fail)".
selftest_marker() {
    if [ "$SELFTEST" = 1 ]; then printf '%s' '(selftest, must fail)'; else printf '%s' '(selftest: must fail)'; fi
}
fail() { echo "FAIL: $*" >&2; ctl logs --lines 60 >&2 || true; exit 1; }
on_error() { echo "FAIL: line $1: '$2' exited $?" >&2; ctl logs --lines 40 >&2 || true; }
trap 'on_error "$LINENO" "$BASH_COMMAND"' ERR

cleanup() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    if [ "$KEEP" = 1 ]; then
        echo "kept scratch: $SCRATCH" >&2
    else
        rm -rf "$SCRATCH" 2>/dev/null || true
    fi
    # Last line of every run: `check-e2e-logs.py` reads it as the verdict.
    echo "EXIT:$status"
}
trap cleanup EXIT

launch() { # launch [WORLD] [GAME]
    local world=${1:-$WORLD} game=${2:-$GAME}
    rm -f "$SOCK"
    cd "$SCRATCH"
    # No `--dev-mod`: the launcher-built game carries the package's code, assets and data.
    # `--offscreen`, not `--headless`: phase N opens a crafting table's menu and clicks its slots,
    # and a menu needs a screen (`horizon/docs/horizon-ctl-commands.md`; modularrouters' craft check
    # measured the same requirement).
    local args=(--game "$game" --world "$world" --seed 20261105 --creative --offscreen
                --wait --resources "$RES")
    # The control leg quits a game on this same socket and the relaunch of K happens seconds after
    # a quit: give the old process time to let go, then retry rather than fail on a bound socket.
    local attempt
    for attempt in 1 2 3 4 5; do
        if "$CTL" --socket "$SOCK" launch "${args[@]}" >/dev/null 2>&1; then
            break
        fi
        [ "$attempt" = 5 ] && fail "the game did not launch on $SOCK"
        sleep 3
        rm -f "$SOCK"
    done
    ctl wait-ready 120
    # An offscreen relaunch loads terrain more slowly than `wait-ready` promises, and a chat
    # command typed while the server is still finishing is dropped: wait a little longer here, and
    # `info` (and `line`, which every assertion goes through) re-sends rather than giving up on the
    # first silent read.
    ctl wait 60
}

# The newest chat line containing TEXT that arrived after the last line this script consumed,
# waiting up to ~100 ticks for it: a system line can reach the client's chat a tick or two after
# the action that made it, and an older reply must never be mistaken for the new one (`events`
# carries a sequence number, `messages` does not).
# The sequence is kept in a file: `line` runs in a command substitution, so a variable it set
# would not reach this shell.
CHAT_SEQ_FILE=$SCRATCH/chat.seq
: > "$CHAT_SEQ_FILE"
chat_seq() { cat "$CHAT_SEQ_FILE" 2>/dev/null || echo 0; }
line() { # line TEXT
    local text=$1 reply found last
    for _ in $(seq 1 25); do
        reply=$(ctl events --since "$(chat_seq)")
        found=$(jq -r --arg text "$text" '.events[] | select(.event == "chat") | .text | select(contains($text))' <<<"$reply" | head -1)
        last=$(jq -r '.last // 0' <<<"$reply")
        printf '%s' "$last" > "$CHAT_SEQ_FILE"
        if [ -n "$found" ]; then
            printf '%s\n' "$found"
            return 0
        fi
        ctl wait 4 >/dev/null
    done
    return 1
}

block_name() { ctl block "$1" "$2" "$3" | jq -r '.name // .block // empty'; }
block_state() { ctl block "$1" "$2" "$3" | jq -r '.state // empty'; }
crop_age() { ctl block "$1" "$2" "$3" | jq -r '.state // empty' | sed -n 's/.*age=\([0-9]*\).*/\1/p'; }

# `/minecolonies job info NAME`: its line, which carries the hut's `level N` clause when the
# job's building stands. `job_level` reads N back.
job_info() { # job_info NAME
    say "minecolonies job info $1"
    line "$1: job" || fail "no /job info line for $1"
}
job_level() { # job_level LINE
    sed -n 's/.*, level \([0-9]\{1,\}\).*/\1/p' <<<"$1"
}

# The End's void at X0: a stone floor, clear air above it, no leftover mobs. The player is
# teleported first so the chunks the fills touch are loaded.
arena() {
    ctl command "execute in minecraft:the_end run tp @s $X0.5 $((FLOOR + 1)) 0.5" >/dev/null
    local loaded=false
    for _ in $(seq 1 120); do
        ctl wait 5 >/dev/null
        if [ "$(ctl block "$X0" $FLOOR 0 | jq -r '.loaded // false')" = true ]; then
            loaded=true
            break
        fi
    done
    [ "$loaded" = true ] || fail "the End arena chunk never loaded"
    # `/fill` takes at most 32,768 blocks, so the floor and the air above it go in slices.
    local from=$((X0 - 10)) to slice
    while [ "$from" -le $((FAR + 20)) ]; do
        slice=$((from + 57))
        [ "$slice" -le $((FAR + 20)) ] || slice=$((FAR + 20))
        ctl command "execute in minecraft:the_end run fill $from $FLOOR -14 $slice $FLOOR 14 minecraft:stone" >/dev/null
        ctl command "execute in minecraft:the_end run fill $from $((FLOOR + 1)) -14 $slice $((FLOOR + 4)) 14 minecraft:air" >/dev/null
        from=$((slice + 1))
    done
    ctl wait 20 >/dev/null
    ctl command "execute in minecraft:the_end run kill @e[type=!player]" >/dev/null
    ctl command "execute in minecraft:the_end run tp @s $X0.5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl wait 20 >/dev/null
    [ "$(block_name "$X0" $FLOOR 0)" = "minecraft:stone" ] || fail "the arena floor is not stone"
    [ "$(block_name "$X0" $((FLOOR + 1)) 0)" = "minecraft:air" ] || fail "the arena air above the floor is not air"
}

# Hold `item` in the first hotbar slot and select it (`give` may fill a main-inventory slot that
# `select ITEM` cannot reach).
hold() { # hold ITEM [COUNT]
    local count=${2:-1}
    ctl command "item replace entity @s hotbar.0 with $1 $count" >/dev/null
    ctl wait 4 >/dev/null
    ctl select 1 >/dev/null
    ctl wait 2 >/dev/null
}

# Place `item` at X Y Z from the held stack, standing two blocks west and aiming at the top face
# of the floor under the target. `ctl place` clicks that face, so the game's own placement (and
# the native use hook) runs. The aim is a rotation the server has to hear before the click, and a
# click can be lost while the server works (measured 2026-12-19: the dining hall click left no
# block with the item in hand), so the block is verified and the click retried rather than
# failing the port on one lost click. This is the `must_setblock` rule for placements.
place() { # place X Y Z ITEM [FLOOR_Y]
    local x=$1 y=$2 z=$3 item=$4 under
    under=${5:-$((y - 1))}
    ctl command "execute in minecraft:the_end run tp @s $((x - 2)).5 $y $z.5" >/dev/null
    ctl wait 6 >/dev/null
    # A citizen standing in the cell refuses the placement ("blocked by an entity"): step any
    # citizen beside it out of the way, to the hall's side (the jobs teleport their workers
    # where they need them after the building stands). The box selector is the proven form.
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,x=$((x - 1)),y=$((y - 1)),z=$((z - 1)),dx=3,dy=3,dz=3] $((X0 + 2)).5 $((FLOOR + 1)) 2.5" >/dev/null || true
    ctl wait 2 >/dev/null
    hold "$item" 64
    ctl look-at-block "$x" "$under" "$z" up >/dev/null || fail "cannot aim at the floor under $x,$y,$z"
    ctl wait 2 >/dev/null
    local attempt reply bare
    bare=${item%%[*}
    for attempt in 1 2 3; do
        reply=$(ctl place "$x" "$y" "$z" --item "$item" 2>&1) || true
        ctl wait 4 >/dev/null
        block_is "$x" "$y" "$z" "$bare" && break
        [ "$attempt" = 3 ] && fail "ctl place of $item at $x,$y,$z failed (reply: $reply)"
        hold "$item" 64
        ctl look-at-block "$x" "$under" "$z" up >/dev/null || true
        ctl wait 2 >/dev/null
    done
    ctl wait 6 >/dev/null
}

# `/minecolonies colony info`: the new reply, in COLONY_LINE (the harvest counter tells it apart
# from the founding notice, which also starts with "Colony").
info() {
    # A chat command typed while the server is still finishing a relaunch is dropped, and the
    # reply then never comes: send it again rather than mistake a slow world for a silent mod.
    local attempt
    for attempt in 1 2 3 4 5 6 7 8; do
        say "minecolonies colony info"
        if COLONY_LINE=$(line 'crops harvested'); then
            echo "  $COLONY_LINE" >&2
            return 0
        fi
        ctl wait 40 >/dev/null 2>&1 || true
    done
    fail "no /minecolonies colony info reply"
}
harvested() { sed -n 's/.*citizens, \([0-9]\{1,\}\) crops harvested.*/\1/p' <<<"$COLONY_LINE"; }
expect_line() { # expect_line PATTERN
    grep -q -- "$1" <<<"$COLONY_LINE" || fail "the colony line lacks '$1': $COLONY_LINE"
}

# A placement that must be refused: the block stays air and the chat explains why.
expect_refused() { # expect_refused X Y Z PATTERN
    local x=$1 y=$2 z=$3 why=$4 name line
    name=$(block_name "$x" "$y" "$z")
    [ "$name" = "minecraft:air" ] || fail "a refused town hall was placed at $x,$y,$z (got '$name')"
    local refusal
    refusal=$(line 'No colony here') || fail "no refusal line after the town hall at $x,$y,$z"
    line=$refusal
    echo "  refusal: $line" >&2
    grep -q -- "$why" <<<"$line" || fail "the refusal at $x,$y,$z does not say '$why': $line"
}

# `ctl entities` reports every mob with `kind: "mob"`; the type id is in `type`, and the
# position in `pos` (AGENTS.md, and `agent.rs::entities_value`).
citizens() { ctl entities 64 minecolonies:citizen | jq '[.entities[] | select(.type == "minecolonies:citizen")] | length'; }
citizen_pos() { ctl entities 64 minecolonies:citizen | jq -r '[.entities[] | select(.type == "minecolonies:citizen")][0].pos[0]' 2>/dev/null || true; }

# The colony's counters, parsed from `/minecolonies colony info` (`info` sets COLONY_LINE).
felled() { sed -n 's/.*, \([0-9]\{1,\}\) logs felled.*/\1/p' <<<"$COLONY_LINE"; }
dug() { sed -n 's/.*, \([0-9]\{1,\}\) blocks mined.*/\1/p' <<<"$COLONY_LINE"; }
crafted() { sed -n 's/.*, \([0-9]\{1,\}\) items crafted,.*/\1/p' <<<"$COLONY_LINE"; }
# The colony's guard kills (`colony info` prints `N mobs killed`; `info` sets COLONY_LINE).
mobs_killed() { sed -n 's/.*, \([0-9]\{1,\}\) mobs killed.*/\1/p' <<<"$COLONY_LINE"; }
# The colony's raid readout (`colony info` prints `raid 1/3` or `no raid`).
raid_of() { grep -o 'raid [0-9]\{1,\}/[0-9]\{1,\}\|no raid' <<<"$COLONY_LINE" | head -n 1; }
raid_is() { info >/dev/null 2>&1; [ "$(raid_of)" = "$1" ]; }
# The raid advanced past WAVE, or ended: a wave can clear the tick after it spawns (its raiders
# read as gone before they resolve), so the exact wave read is not stable while the raid's end
# and its cost are. The final `no raid` and the happiness delta stay exact.
raid_moved_on() { # raid_moved_on WAVE
    info >/dev/null 2>&1 || return 1
    [ "$(raid_of)" = "no raid" ] && return 0
    local wave
    wave=$(sed -n 's/.*raid \([0-9]\{1,\}\)\/[0-9]\{1,\}.*/\1/p' <<<"$COLONY_LINE")
    [ -n "$wave" ] && [ "$wave" -gt "$1" ]
}
zombies_are() { [ "$(zombies)" = "$1" ]; }
# The colony's happiness (`colony info` prints `happiness 9/10`; `info` sets COLONY_LINE).
happiness_of() { sed -n 's/.*happiness \([0-9]\{1,\}\)\/[0-9]\{1,\}.*/\1/p' <<<"$COLONY_LINE"; }
# The colony's size in chunks (`colony info` prints `64 blocks (4 chunks)`; `info` sets
# COLONY_LINE).
size_chunks() { sed -n 's/.* \([0-9]\{1,\}\) blocks (\([0-9]\{1,\}\) chunks).*/\2/p' <<<"$COLONY_LINE"; }
# A quiet read for the wait loops (no echo of the whole colony line on every attempt).
happiness_read() {
    say "minecolonies colony info"
    COLONY_LINE=$(line 'crops harvested') || return 1
    happiness_of
}
happiness_is_max() { [ "$(happiness_read)" = "$MAX_HAPPINESS" ]; }

# `/minecolonies requests`: `requests: none`, or `1 request: Bo needs minecraft:iron_axe`.
requests_readout() {
    say "minecolonies requests"
    local reading
    reading=$(line 'request') || return 1
    printf '%s\n' "$reading"
}
# The same line without the pickup family's rows: a dropped item inside the colony opens and
# settles a pickup on the courier's own round, which is not what a job phase's "the request is
# unchanged" asserts (a citizen's request appearing or vanishing still fails it).
job_requests_readout() {
    local reading rows count
    reading=$(requests_readout) || return 1
    rows=$(sed -e 's/^[0-9]\{1,\} requests\?: //' <<<"$reading" \
        | tr ';' '\n' | sed -e 's/^ //' -e '/^pickup /d' -e '/^$/d' | paste -sd';' -)
    count=$(tr ';' '\n' <<<"$rows" | grep -c .)
    if [ "$count" = 0 ]; then
        echo "requests: none"
    elif [ "$count" = 1 ]; then
        echo "1 request: $rows"
    else
        echo "$count requests: $rows"
    fi
}

# The colony has no open tool request.
requests_none() {
    local reading
    reading=$(requests_readout) || return 1
    grep -q 'requests: none' <<<"$reading"
}

# The readout names this request (the parsed reply, not the absence of an error).
expect_request() { # expect_request NEEDLE
    local reading
    reading=$(requests_readout) || fail "no /minecolonies requests reply"
    echo "  $reading" >&2
    grep -q -- "$1" <<<"$reading" || fail "the request line lacks '$1': $reading"
}

# `/minecolonies requests` names a pickup of the dropped ingot.
pickup_requested() {
    local reading
    reading=$(requests_readout) || return 1
    grep -q 'pickup minecraft:iron_ingot' <<<"$reading"
}

# The colony's chest holds the one ingot the courier carried in.
chest_has_ingot() { [ "$(chest_count minecraft:iron_ingot)" = 1 ]; }

# The request GUI's screen as `ctl screen` reports it, once a menu titled TITLE (Requests by
# default) is open: the title's spans and the menu's slots. Waits for the screen to open.
requests_menu() { # requests_menu [TITLE]
    local want=${1:-Requests} reply title
    for _ in $(seq 1 40); do
        reply=$(ctl screen 2>/dev/null) || reply=""
        title=$(jq -r '[.title[]?.text] | join("")' <<<"$reply" 2>/dev/null || true)
        if [ "$title" = "$want" ]; then
            printf '%s' "$reply"
            return 0
        fi
        ctl wait 2 >/dev/null
    done
    echo "  last screen (wanted '$want'): ${reply:-<no reply>}" >&2
    return 1
}

# One slot of a `ctl screen` reply: the item id it holds, or empty.
menu_item() { # menu_item JSON SLOT
    jq -r --argjson slot "$2" '[.slots[] | select(.slot == $slot)][0].item // empty' <<<"$1"
}

# How many rows of the request menu (the container slots, 300+) hold an item.
menu_rows() { # menu_rows JSON
    jq '[.slots[] | select(.slot >= 300 and .item != null)] | length' <<<"$1"
}

# `/minecolonies job info NAME` reports ITEM in the citizen's hand. Under TOOL_SELFTEST=1 the
# expectation is inverted (it must read "holding nothing"): a port that never wrote the hand
# fails here, and a port that did fails the normal leg, so the assertion can fail.
expect_holding() { # expect_holding NAME ITEM
    local name=$1 item=$2 job_line
    say "minecolonies job info $name"
    job_line=$(line "$name: job") || fail "no /job info line for $name"
    echo "  $job_line" >&2
    if [ "$TOOL_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) $name must read 'holding nothing' although it holds $item"
        grep -q "holding nothing" <<<"$job_line" \
            || fail "selftest: $name holds $item, so the hand was written"
    else
        grep -q "holding $item" <<<"$job_line" || fail "$name does not hold $item: $job_line"
    fi
}

# `/minecolonies job info NAME` reports the citizen at FULL saturation after its meal. Under
# SATIETY_SELFTEST=1 the expectation is inverted (it must still read hungry): a port that never
# applied the meal passes the inverted leg and fails the normal one.
expect_satiated() { # expect_satiated NAME
    local name=$1 job_line fed
    say "minecolonies job info $name"
    job_line=$(line "$name: job") || fail "no /job info line for $name"
    echo "  $job_line" >&2
    if [ "$SATIETY_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) $name must still read 'saturation 0/$FULL_SATURATION (hungry)' although it ate"
        grep -q "saturation 0/$FULL_SATURATION (hungry)" <<<"$job_line" \
            || fail "selftest: $name reads full saturation, so the meal was applied"
        return 0
    fi
    # The meal fills the citizen; a work tick after it spends a point, so the read is "nearly
    # full", not exactly full. The falling read is the ceiling a fed citizen has.
    if grep -q "saturation 0/$FULL_SATURATION (hungry)" <<<"$job_line"; then
        fail "$name still reads hungry after its meal: $job_line"
    fi
    fed=$(saturation_of "$job_line")
    [ -n "$fed" ] || fail "job info does not report $name's saturation: $job_line"
    [ "$fed" -ge $((FULL_SATURATION - 10)) ] \
        || fail "$name reads only $fed/$FULL_SATURATION after its meal: $job_line"
}

# The saturation a `/job info` line reports (`saturation 37/60` -> `37`).
saturation_of() { sed -n 's/.*saturation \([0-9]\{1,\}\)\/[0-9]\{1,\}.*/\1/p' <<<"$1"; }

# Bo's saturation as `/minecolonies job info Bo` reads it (a chat round trip).
bo_saturation() {
    say "minecolonies job info Bo"
    local job_line
    job_line=$(line "Bo: job") || return 1
    saturation_of "$job_line"
}

# Any citizen's saturation as `/minecolonies job info NAME` reads it.
job_saturation() { # job_saturation NAME
    say "minecolonies job info $1"
    local job_line
    job_line=$(line "$1: job") || return 1
    saturation_of "$job_line"
}

# NAME's saturation is at least MIN (a non-empty parsed read).
satiated() { # satiated NAME MIN
    local sat
    sat=$(job_saturation "$1") || return 1
    [ -n "$sat" ] && [ "$sat" -ge "$2" ]
}

# Feeds a citizen that cannot feed itself: a courier's own request is another courier's
# delivery, so a courier that must keep working is topped up the way any worker eats - a
# tool-free job (the cook) beside the colony's chest, from the colony's store - and is left
# unemployed for the caller's next assignment. The chest must hold food when it is called.
store_feed() { # store_feed NAME
    local name=$1
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=$name] $((CHEST_X + 8)).5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl wait 20 >/dev/null
    say "minecolonies job assign $name cook"
    ctl wait 12 >/dev/null
    line "$name is now" >/dev/null || fail "no assignment line for $name as cook"
    if ! await_ticks 3400 40 satiated "$name" 40; then
        fail "$name did not eat from the colony's store (last read '$(job_saturation "$name")')"
    fi
    say "minecolonies job assign $name unemployed"
    ctl wait 12 >/dev/null
}

# Bo is at zero saturation: the work tick's predicate.
bo_hungry() {
    [ "$(bo_saturation)" = 0 ]
}

# Bo has eaten: a non-empty saturation read that is not zero (the meal the courier delivered).
bo_fed() {
    local sat
    sat=$(bo_saturation)
    [ -n "$sat" ] && [ "$sat" != 0 ]
}

# Bo holds the scythe the sawmill crafted for it: the crafting request's delivery predicate.
bo_holds_scythe() {
    say "minecolonies job info Bo"
    local job_line
    job_line=$(line "Bo: job") || return 1
    grep -q "holding minecolonies:scythe" <<<"$job_line"
}

# Bo has enough saturation that its next 20 work ticks cannot starve it.
bo_has_room() {
    local sat
    sat=$(bo_saturation)
    [ -n "$sat" ] && [ "$sat" -ge 20 ]
}

# The colony's roster as the chat drew it: `/minecolonies citizen list` prints one line per
# citizen ("1. Ada — Farmer") and `ctl messages` keeps every drawn line, unlike `line`.
roster_names() {
    say "minecolonies citizen list"
    ctl wait 4 >/dev/null
    ctl messages 40 | jq -r '.chat[]' \
        | sed -n 's/^[0-9]\{1,\}\. \([^ ]\{1,\}\) .*/\1/p' | sort -u
}

# A block's id at a position, without its state properties (`minecraft:oak_leaves[distance=7,…]`
# is `minecraft:oak_leaves`).
block_id() { block_name "$1" "$2" "$3" | sed 's/\[.*//'; }

# A block at a position is exactly ID.
block_is() { [ "$(block_id "$1" "$2" "$3")" = "$4" ]; }

# A `/setblock` that must land. The chat path can lose one while the server is still finishing a
# world load, and a tree whose soil silently stayed air only fails much later (measured
# 2026-11-22 in the hut-selftest leg), so the setup verifies what it wrote and retries once.
must_setblock() { # must_setblock X Y Z BLOCK
    local x=$1 y=$2 z=$3 block=$4 i bare
    bare=${block%%[*}
    for i in 1 2 3; do
        ctl command "execute in minecraft:the_end run setblock $x $y $z $block" >/dev/null || true
        ctl wait 2 >/dev/null
        block_is "$x" "$y" "$z" "$bare" && return 0
    done
    fail "setblock $block at $x,$y,$z did not land (got '$(block_name "$x" "$y" "$z")')"
}

# How many of ITEM the chest at the colony's store holds (`ctl container` lists its slots).
chest_count() { # chest_count ITEM
    chest_count_at "$CHEST_X" "$CHEST_Y" "$CHEST_Z" "$1"
}

# The same read for a chest anywhere (the builder's store stands beside its hut).
chest_count_at() { # chest_count_at X Y Z ITEM
    ctl container "$1" "$2" "$3" \
        | jq -r --arg item "$4" '[.slots[]? | select(. != null and .item == $item) | .count] | add // 0'
}

# How many of ITEM the Warehouse holds: it is a container on its block entity.
warehouse_count() { # warehouse_count ITEM
    ctl container "$WAREHOUSE_X" "$WAREHOUSE_Y" "$WAREHOUSE_Z" \
        | jq -r --arg item "$1" '[.slots[]? | select(. != null and .item == $item) | .count] | add // 0'
}
# The Warehouse's own container as the menu's moved stack is asserted: a bread in, a bread out.
rack_has_bread() { [ "$(warehouse_count minecraft:bread)" = 1 ]; }
rack_empty() { [ "$(warehouse_count minecraft:bread)" = 0 ]; }

# Wait up to MAX ticks in STEP-tick slices for a predicate to hold; then evaluate it once more so
# the caller's `||` reports the real state. A bounded wait, never a poll loop around a build.
await_ticks() { # await_ticks MAX STEP PREDICATE...
    local max=$1 step=$2 waited=0
    shift 2
    while [ "$waited" -lt "$max" ]; do
        if "$@" >/dev/null 2>&1; then return 0; fi
        ctl wait "$step" >/dev/null
        waited=$((waited + step))
    done
    "$@"
}

# The control: the same game with no `--dev-mod`, so every mod id must be unknown. A scenario
# that cannot fail is not evidence, and this leg is what proves the ids came from the package.
control_leg() {
    echo "== control: the same Nightly without the package =="
    [ -n "${CONTROL_GAME:-}" ] || fail "CONTROL=1 needs CONTROL_GAME (the unmodified Nightly: hosted workflow env (gh-slice.sh) <mod>)"
    launch "$CONTROL_WORLD" "$CONTROL_GAME"
    arena
    ctl command "item replace entity @s hotbar.0 with minecolonies:blockhuttownhall 1" >/dev/null || true
    ctl wait 4 >/dev/null
    ctl inventory | jq -e '[.hotbar[], .main[] | select(.item == "minecolonies:blockhuttownhall")] | length == 0' >/dev/null \
        || fail "the control game has the town hall item, so the content did not come from the package"
    ctl command "execute in minecraft:the_end run setblock $((X0 + 6)) $((FLOOR + 1)) 0 minecolonies:blockhuttownhall" >/dev/null || true
    ctl wait 4 >/dev/null
    local name
    name=$(block_name "$((X0 + 6))" $((FLOOR + 1)) 0)
    [ "$name" = "minecraft:air" ] || fail "the control game holds $name, so the block id was known"
    echo "  without the package: no town hall item, the block stayed $name"
    ctl quit >/dev/null 2>&1 || true
    sleep 3
}

# The scenario's core, used by every leg.
founding_and_first_room() {
    echo "== A: the town hall founds a colony =="
    place "$X0" $((FLOOR + 1)) 0 minecolonies:blockhuttownhall
    [ "$(block_name "$X0" $((FLOOR + 1)) 0)" = "minecolonies:blockhuttownhall" ] || fail "the town hall did not place"
    local founded
    founded=$(line 'founded:') || fail "no founding line after placing the town hall"
    echo "  $founded" >&2
    grep -q "blocks around the town hall, owner " <<<"$founded" || fail "the founding line lacks the radius or the owner: $founded"
    info
    expect_line " 0 citizens"
    expect_line " 64 blocks (4 chunks)"
    expect_line " 0 crops harvested"

    echo "== B: the colony is renamed =="
    say "minecolonies colony rename Riverside"
    ctl wait 12 >/dev/null
    info
    expect_line "Colony Riverside (id "
    expect_line " 64 blocks (4 chunks)"

    echo "== C: a second town hall 120 blocks away is refused =="
    place_attempt "$SECOND" $((FLOOR + 1)) 0
    if [ "$FOUNDING_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the second town hall must have been placed"
        [ "$(block_name "$SECOND" $((FLOOR + 1)) 0)" = "minecolonies:blockhuttownhall" ] \
            || fail "selftest: the second town hall was refused, as it should be"
    else
        expect_refused "$SECOND" $((FLOOR + 1)) 0 "too close to Riverside"
    fi

    echo "== D: 120 blocks across and 120 up is refused too (the distance is horizontal) =="
    # 120 across and 120 up is 170 blocks in 3D (upstream's `BlockPosUtil.getDistance`), so
    # upstream allows this site; the colony is a 2D claim and the port refuses it.
    raised_attempt "$SECOND" $((FLOOR + 120)) 0
    if [ "$FOUNDING_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the raised town hall must have been placed"
        [ "$(block_name "$SECOND" $((FLOOR + 201)) 0)" = "minecolonies:blockhuttownhall" ] \
            || fail "selftest: the raised town hall was refused, as it should be"
    else
        expect_refused "$SECOND" $((FLOOR + 201)) 0 "too close to Riverside"
    fi

    echo "== E: a town hall 200 blocks away is refused: the player already owns a colony =="
    place_attempt "$FAR" $((FLOOR + 1)) 0
    if [ "$FOUNDING_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the far town hall must have been placed"
        [ "$(block_name "$FAR" $((FLOOR + 1)) 0)" = "minecolonies:blockhuttownhall" ] \
            || fail "selftest: the far town hall was refused, as it should be"
    else
        expect_refused "$FAR" $((FLOOR + 1)) 0 "you already own Riverside"
    fi
}

# A town hall attempt well above the colony: a block under the site to click and one under the
# player to stand on, so the placement is the game's own (a face is visible) and the native use
# hook runs.
raised_attempt() { # raised_attempt X Y Z
    local x=$1 y=$2 z=$3
    ctl command "execute in minecraft:the_end run setblock $((x - 2)) $((y - 1)) $z minecraft:stone" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $x $((y - 1)) $z minecraft:stone" >/dev/null
    ctl wait 6 >/dev/null
    [ "$(block_name $((x - 2)) $((y - 1)) $z)" = "minecraft:stone" ] || fail "the raised platform did not stand at $x,$y,$z"
    [ "$(block_name "$x" $((y - 1)) "$z")" = "minecraft:stone" ] || fail "the raised support did not stand under $x,$y,$z"
    place_attempt "$x" "$y" "$z" $((y - 1))
}

# A placement that is *expected* to be refused: after it, the caller asserts.
place_attempt() { # place_attempt X Y Z [AIM_Y [FACE]]
    local x=$1 y=$2 z=$3 aim face
    aim=${4:-$((y - 1))}
    face=${5:-up}
    # Teleport first: it loads the chunks, which a far `/fill` slice may have missed.
    ctl command "execute in minecraft:the_end run tp @s $((x - 2)).5 $y $z.5" >/dev/null
    ctl wait 12 >/dev/null
    # Then give the player a stand and the target a support, and stand on it.
    ctl command "execute in minecraft:the_end run setblock $((x - 2)) $((y - 1)) $z minecraft:stone" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $x $((y - 1)) $z minecraft:stone" >/dev/null
    ctl wait 6 >/dev/null
    ctl command "execute in minecraft:the_end run tp @s $((x - 2)).5 $y $z.5" >/dev/null
    ctl wait 6 >/dev/null
    hold minecolonies:blockhuttownhall 64
    if [ "$aim" = "$y" ]; then
        ctl look-at-block $((x - 1)) "$aim" "$z" "$face" >/dev/null 2>&1 || true
    else
        ctl look-at-block "$x" "$aim" "$z" "$face" >/dev/null 2>&1 || true
    fi
    ctl place "$x" "$y" "$z" --item minecolonies:blockhuttownhall >/dev/null 2>&1 || true
    ctl wait 6 >/dev/null
}

farm_setup() {
    echo "== F: a farmer's hut and two mature crops inside the colony =="
    place $((X0 + 3)) $((FLOOR + 1)) 3 minecolonies:blockhutfarmer
    [ "$(block_name $((X0 + 3)) $((FLOOR + 1)) 3)" = "minecolonies:blockhutfarmer" ] \
        || fail "the farmer's hut did not place"
    ctl command "execute in minecraft:the_end run setblock $((X0 + 8)) $((FLOOR + 1)) 0 minecraft:water" >/dev/null
    ctl command "execute in minecraft:the_end run fill $((X0 + 4)) $((FLOOR + 1)) -2 $((X0 + 7)) $((FLOOR + 1)) 2 minecraft:farmland[moisture=7]" >/dev/null
    ctl wait 6 >/dev/null
    ctl command "execute in minecraft:the_end run setblock $((X0 + 4)) $((FLOOR + 2)) 0 minecraft:wheat[age=7]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $((X0 + 7)) $((FLOOR + 2)) 1 minecraft:wheat[age=7]" >/dev/null
    ctl wait 6 >/dev/null
    [ "$(crop_age $((X0 + 4)) $((FLOOR + 2)) 0)" = 7 ] || fail "the near crop is not mature"
    [ "$(crop_age $((X0 + 7)) $((FLOOR + 2)) 1)" = 7 ] || fail "the far crop is not mature"
    # The colony's store: a worker's trade tool comes from here (the farmer's is the scythe).
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    [ "$(chest_count minecolonies:scythe)" = 0 ] || fail "the colony's chest is not empty"
}

citizen_and_job() {
    echo "== G: a citizen joins the colony =="
    say "minecolonies citizen hire Ada"
    ctl wait 20 >/dev/null
    local hiring
    hiring=$(line 'joined') || fail "no 'joined' line after hiring"
    echo "  $hiring" >&2
    [ "$(citizens)" = 1 ] || fail "expected one minecolonies:citizen, found $(citizens)"
    info
    expect_line " 1 citizens"
    local listing
    say "minecolonies citizen list"
    listing=$(line 'Ada — Unemployed') || fail "no citizen list line showing Ada unemployed"
    echo "  $listing" >&2

    echo "== H: the job's tool is a request, then it is taken from the colony's chest =="
    # An unemployed citizen has no building and no trade tool; the hut placed in F is what the
    # assigned job's rule reads, and the scythe in the chest is the tool it asks for.
    say "minecolonies job info Ada"
    local job_line
    job_line=$(line "Ada: job") || fail "no /job info line"
    echo "  $job_line" >&2
    grep -q "Ada: job Unemployed" <<<"$job_line" || fail "Ada is not unemployed before the job: $job_line"
    grep -q ", no building, no tool\." <<<"$job_line" \
        || fail "an unemployed citizen claims a building or a tool: $job_line"
    say "minecolonies job assign Ada farmer"
    local assigned
    assigned=$(line 'is now the colony') || fail "no assignment line"
    echo "  $assigned" >&2
    grep -q "farmer" <<<"$assigned" || fail "the assignment line is not a farmer: $assigned"
    say "minecolonies job info Ada"
    job_line=$(line "Ada: job") || fail "no /job info line after the assignment"
    echo "  $job_line" >&2
    grep -q "farmer's hut present" <<<"$job_line" || fail "the job line does not see the hut: $job_line"
    grep -q "holding nothing" <<<"$job_line" || fail "Ada claims a tool before taking one: $job_line"
    expect_request "1 request: Ada needs minecolonies:scythe"
    # The unarmed counterfactual: with the request open and no scythe in the colony, the mature
    # crop beside the farmer is left alone.
    ctl wait 200 >/dev/null
    [ "$(crop_age $((X0 + 4)) $((FLOOR + 2)) 0)" = 7 ] \
        || fail "the unarmed farmer harvested the mature crop beside it"
    echo "  the unarmed farmer left the mature crop at age 7 and the request open" >&2
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecolonies:scythe 1 >/dev/null
    ctl wait 4 >/dev/null
    if ! await_ticks 200 40 requests_none; then
        info
        fail "Ada's scythe request never cleared although the chest held a scythe"
    fi
    expect_holding Ada minecolonies:scythe
    [ "$(chest_count minecolonies:scythe)" = 0 ] \
        || fail "the scythe is in the chest and in Ada's hand at once"
    echo "  the scythe left the chest for Ada's hand and the request cleared" >&2
    say "minecolonies citizen list"
    listing=$(line 'Ada — Farmer') || fail "the roster does not show Ada as the farmer"
    echo "  $listing" >&2
}

job_ticks() {
    echo "== I: the farmer works: the near crop is harvested and it walks to the far one =="
    info
    local before_harvest before_pos
    before_harvest=$(harvested)
    before_pos=$(citizen_pos)
    # The farmer may already have worked between the assignment and this read, so what is
    # asserted is that the near crop is harvested and counted, not that the count grew here;
    # the growth is asserted after the relaunch on a crop placed for the purpose.
    ctl wait 160 >/dev/null
    info
    local after_harvest near_age
    ctl chat "/data get entity @e[type=minecolonies:citizen,limit=1]" >/dev/null; ctl wait 3 >/dev/null
    ctl chat "/data get block $X0 $((FLOOR + 1)) 0" >/dev/null; ctl wait 3 >/dev/null
    after_harvest=$(harvested)
    near_age=$(crop_age $((X0 + 4)) $((FLOOR + 2)) 0)
    [ "$near_age" = 0 ] || fail "the near crop is still age $near_age, not replanted at 0"
    [ "${after_harvest:-0}" -ge 1 ] || fail "the colony counted no harvest (${before_harvest:-0} -> ${after_harvest:-0})"
    echo "  harvested ${before_harvest:-0} -> $after_harvest, near crop age 7 -> $near_age" >&2
    ctl wait 400 >/dev/null
    local after_pos far_age far_harvest
    after_pos=$(citizen_pos)
    far_age=$(crop_age $((X0 + 7)) $((FLOOR + 2)) 1)
    info
    far_harvest=$(harvested)
    # The far crop is harvested (age 0) and wheat grows again on its own, so the assertion is
    # that it is no longer mature *and* that the colony counted a second harvest. A farmer that
    # never reached it leaves both at 7 and 1.
    [ "${far_age:-7}" -lt 7 ] || fail "the far crop is still age $far_age: the farmer never reached it"
    [ "${far_harvest:-0}" -ge 2 ] \
        || fail "the colony counted ${far_harvest:-0} harvest(s), so the far crop was not harvested"
    echo "  citizen $before_pos -> $after_pos, far crop age 7 -> $far_age, harvested $after_harvest -> $far_harvest" >&2
    [ "$before_pos" != "$after_pos" ] || fail "the citizen never moved: $before_pos"
    echo "  the job ticks in the world: a crop changed and the citizen walked"
}

# The control citizen's type as `ctl entities` reports it (empty while the spawn is not in the
# world yet, or when the client never tracks it).
control_citizen_kind() {
    ctl entities 32 minecolonies:citizen | jq -r '[.entities[] | select(.pos[0] > '"$CONTROL_X"')][0].type // empty'
}
# The control citizen's x, from the same client read.
control_citizen_x() {
    ctl entities 32 minecolonies:citizen | jq -r '[.entities[] | select(.pos[0] > '"$CONTROL_X"')][0].pos[0] // empty'
}
# Whether the integrated server itself has the control citizen: a `say` from every match in its
# box, found in the chat events. The spawn proof is the server's, not the client's tracked list:
# a client does not necessarily track an entity the player is not shown (measured on run
# 51347826305, phase J, where the server ticked the citizen while `ctl entities` never listed it).
control_citizen_server_present() {
    ctl command "execute as @e[type=minecolonies:citizen,x=$CONTROL_X,y=$((FLOOR - 1)),z=-8,dx=8,dy=8,dz=16] run say CONTROL_CITIZEN_PRESENT" >/dev/null
    line CONTROL_CITIZEN_PRESENT >/dev/null 2>&1
}

no_colony_control() {
    echo "== J: a citizen with no colony does nothing =="
    # Far outside the colony (its radius is 64 blocks), with its own mature crop beside it. The
    # player goes there so `ctl entities` sees the citizen (its radius is around the player).
    ctl command "execute in minecraft:the_end run tp @s $((CONTROL_X - 4)).5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl wait 20 >/dev/null
    ctl command "execute in minecraft:the_end run setblock $((CONTROL_X + 4)) $((FLOOR + 1)) 0 minecraft:water" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $((CONTROL_X + 2)) $((FLOOR + 1)) 0 minecraft:farmland[moisture=7]" >/dev/null
    ctl wait 4 >/dev/null
    ctl command "execute in minecraft:the_end run setblock $((CONTROL_X + 2)) $((FLOOR + 2)) 0 minecraft:wheat[age=7]" >/dev/null
    # `NoAI` keeps the vanilla villager from wandering: what is measured is the port's job, not
    # the template's stroll.
    ctl command "execute in minecraft:the_end run summon minecolonies:citizen $CONTROL_X.5 $((FLOOR + 1)) 0.5 {NoAI:1b,PersistenceRequired:1b}" >/dev/null
    local position age moved
    control_citizen_server_present \
        || fail "the control citizen did not spawn (the server finds none; client type '$(control_citizen_kind)')"
    position=$(control_citizen_x)
    ctl wait 200 >/dev/null
    age=$(crop_age $((CONTROL_X + 2)) $((FLOOR + 2)) 0)
    [ "$age" = 7 ] || fail "the citizen without a colony harvested: the crop is age $age"
    control_citizen_server_present || fail "the control citizen left the world"
    moved=$(control_citizen_x)
    if [ -n "$position" ] && [ -n "$moved" ]; then
        [ "$moved" = "$position" ] || fail "the citizen without a colony moved ($position -> $moved)"
        echo "  the citizen with no colony left the crop at age $age and stayed at x=$moved" >&2
    else
        echo "  the citizen with no colony left the crop at age $age (the client did not track it; the server has it)" >&2
    fi
}

persistence() {
    echo "== K: the colony survives quit and relaunch =="
    info
    local name_line before
    name_line=$COLONY_LINE
    before=$(harvested)
    ctl quit >/dev/null
    sleep 3
    launch "$WORLD"
    info
    expect_line " 1 citizens"
    expect_line "Colony Riverside (id "
    [ "$(harvested)" = "$before" ] || fail "the harvested count changed across the relaunch: $before -> $(harvested)"
    say "minecolonies citizen list"
    local listing
    listing=$(line 'Ada — Farmer') || fail "the roster lost Ada's job across the relaunch"
    echo "  $listing" >&2
    [ "$(citizens)" = 1 ] || fail "the citizen entity did not survive the relaunch ($(citizens))"
    # The tool is equipment: it saves with the entity, so the farmer still holds its scythe and
    # the colony has nothing to request after the relaunch.
    expect_holding Ada minecolonies:scythe
    if ! requests_none; then
        fail "the colony opened a request after the relaunch although Ada holds the scythe"
    fi
    # A fresh crop, and the job works again.
    ctl command "execute in minecraft:the_end run setblock $((X0 + 5)) $((FLOOR + 2)) -1 minecraft:wheat[age=7]" >/dev/null
    ctl wait 6 >/dev/null
    ctl wait 200 >/dev/null
    info
    [ "$(harvested)" -gt "$before" ] || fail "the job did not resume after the relaunch ($before -> $(harvested))"
    echo "  after the relaunch: $before -> $(harvested) harvested, roster intact" >&2
}

# A tree from the mod's own world data: a four-high oak trunk standing on dirt with a leaves cap
# (the brief's own shape). `tree_stands X Z` is the predicate the counterfactual waits on.
plant_tree() { # plant_tree X Z
    local x=$1 z=$2 y
    must_setblock "$x" "$TREE_BASE" "$z" minecraft:dirt
    for y in $((TREE_BASE + 1)) $((TREE_BASE + 2)) $((TREE_BASE + 3)) $TREE_TOP; do
        must_setblock "$x" "$y" "$z" minecraft:oak_log
    done
    # `persistent=true`: a leaf that decays on its own would make "the leaves are still there"
    # unprovable; a persistent cap only vanishes if something breaks it.
    must_setblock "$x" $((TREE_TOP + 1)) "$z" "minecraft:oak_leaves[persistent=true]"
    local log
    block_is "$x" "$TREE_BASE" "$z" minecraft:dirt || fail "the tree at $x,$z has no soil"
    for log in $((TREE_BASE + 1)) $((TREE_BASE + 2)) $((TREE_BASE + 3)) $TREE_TOP; do
        block_is "$x" "$log" "$z" minecraft:oak_log || fail "the tree at $x,$z has no log at y=$log"
    done
    block_is "$x" $((TREE_TOP + 1)) "$z" minecraft:oak_leaves || fail "the tree at $x,$z has no leaves cap"
}

# The whole tree still stands (the unemployed counterfactual, and the tree after it was felled).
tree_stands() { # tree_stands X Z
    local x=$1 z=$2 y
    for y in $((TREE_BASE + 1)) $((TREE_BASE + 2)) $((TREE_BASE + 3)) $TREE_TOP; do
        block_is "$x" "$y" "$z" minecraft:oak_log || return 1
    done
    block_is "$x" $((TREE_TOP + 1)) "$z" minecraft:oak_leaves
}

tree_gone() { # tree_gone X Z — every log cell air, the leaves cap standing
    local x=$1 z=$2 y
    for y in $((TREE_BASE + 1)) $((TREE_BASE + 2)) $((TREE_BASE + 3)) $TREE_TOP; do
        block_is "$x" "$y" "$z" minecraft:air || return 1
    done
    block_is "$x" $((TREE_TOP + 1)) "$z" minecraft:oak_leaves
}

# The tree dropped: the logs above the stump are air, the stump's own cell is air or the sapling
# replanted in it, and the leaves cap still stands (a lumberjack is not a leaf-breaker).
tree_felled() { # tree_felled X Z
    local x=$1 z=$2 y stump
    for y in $((TREE_BASE + 2)) $((TREE_BASE + 3)) $TREE_TOP; do
        block_is "$x" "$y" "$z" minecraft:air || return 1
    done
    stump=$(block_id "$x" $((TREE_BASE + 1)) "$z")
    case "$stump" in
        minecraft:air | minecraft:oak_sapling) ;;
        *) return 1 ;;
    esac
    block_is "$x" $((TREE_TOP + 1)) "$z" minecraft:oak_leaves
}

# A citizen hired into the colony; its position is the hall's spawn pattern, so the phase's tree
# and column are placed where its own hire position puts it. The roster count is the colony's own
# saved record (`colony info`); the live mobs are counted by the caller when the player stands
# beside the hall, because `ctl entities`' radius is measured from the player.
hire() { # hire NAME EXPECTED_ROSTER
    say "minecolonies citizen hire $1"
    ctl wait 20 >/dev/null
    local joined
    joined=$(line 'joined') || fail "no 'joined' line after hiring $1"
    echo "  $joined" >&2
    info
    expect_line " $2 citizens"
}

# Stand the player by the hall so the client tracks its citizens within `ctl entities`' radius.
stand_by_the_hall() {
    ctl command "execute in minecraft:the_end run tp @s $((X0 + 2)).5 $((FLOOR + 1)) -3.5" >/dev/null
    ctl wait 20 >/dev/null
}

assign_job() { # assign_job NAME JOB NEEDLE
    say "minecolonies job assign $1 $2"
    ctl wait 12 >/dev/null
    local line
    line=$(line "$3") || fail "no assignment line for $1 as $2"
    echo "  $line" >&2
    grep -q "$2" <<<"$line" || fail "the assignment line is not a $2: $line"
}

lumberjack_job() {
    echo "== L: a lumberjack fells whole trees, leaves the leaves, and replants from the chest =="
    stand_by_the_hall
    # The farmer's run is over (I, J and K proved it), so its job is parked: an employed citizen
    # spends saturation every work tick and would ask for food during these long waits, making a
    # one-request readout ambiguous. The colony's request readouts below name one worker at a time.
    say "minecolonies job assign Ada unemployed"
    ctl wait 12 >/dev/null
    # The chest starts EMPTY: the tool request must begin from a colony with no axe at all.
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    [ "$(chest_count minecraft:iron_axe)" = 0 ] || fail "the colony's chest is not empty"
    plant_tree "$TREE1_X" "$TREE1_Z"
    info
    local felled_before dug_before
    felled_before=$(felled); dug_before=$(dug)
    [ -n "$felled_before" ] || fail "the colony line has no felled counter: $COLONY_LINE"

    # Bo is hired but NOT employed: the tree must stay whole (the counterfactual).
    hire Bo 2
    [ "$(citizens)" = 2 ] || fail "expected 2 live citizens after hiring Bo, found $(citizens)"
    ctl wait 200 >/dev/null
    tree_stands "$TREE1_X" "$TREE1_Z" || fail "an unemployed citizen felled the tree at $TREE1_X,$TREE1_Z"
    echo "  the unemployed citizen left the tree whole (4 logs and the leaves stand)" >&2

    echo "== L1: the lumberjack's hut is its building: without it the assignment is refused =="
    say "minecolonies job assign Bo lumberjack"
    ctl wait 12 >/dev/null
    local without
    without=$(line "needs lumberjack's hut in the colony") \
        || fail "Bo was made a lumberjack with no lumberjack's hut in the colony"
    echo "  without its hut: $without" >&2
    # The counterfactual the case needs: a citizen beside a whole tree with the hut absent leaves
    # it whole, so the fell after the hut is placed is the hut's doing and not the assignment's.
    ctl wait 200 >/dev/null
    tree_stands "$TREE1_X" "$TREE1_Z" \
        || fail "a citizen beside a whole tree felled it with no lumberjack's hut in the colony"

    echo "== L2: the hut is placed, the tool is requested, then taken, and the tree falls =="
    place "$LHUT_X" "$LHUT_Y" "$LHUT_Z" minecolonies:blockhutlumberjack
    block_is "$LHUT_X" "$LHUT_Y" "$LHUT_Z" minecolonies:blockhutlumberjack \
        || fail "the lumberjack's hut did not place"
    # The assignment is accepted now that the hut stands; `job info` then reports *Bo's own*
    # job's building and hand — the same command that read "no building" while Bo was unemployed.
    assign_job Bo lumberjack lumberjack
    local job_line
    say "minecolonies job info Bo"
    job_line=$(line "Bo: job") || fail "no /job info line for Bo"
    echo "  $job_line" >&2
    grep -q "lumberjack's hut present" <<<"$job_line" \
        || fail "job info does not see the lumberjack's hut: $job_line"
    grep -q "holding nothing" <<<"$job_line" || fail "Bo claims a tool before taking one: $job_line"
    # The brief's own case: an EMPTY colony chest is a tool request, and an unarmed lumberjack
    # leaves the four-log tree whole over 200 ticks.
    expect_request "1 request: Bo needs minecraft:iron_axe"
    ctl wait 200 >/dev/null
    tree_stands "$TREE1_X" "$TREE1_Z" \
        || fail "the lumberjack felled a tree with no axe in its hand"
    echo "  without an axe the tree is whole and Bo's request is open" >&2
    # One axe in the chest: the citizen takes it into its main hand, the request settles, and
    # the tree falls. The sapling goes in too, for the replant the last log owes the stump.
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:iron_axe 1 >/dev/null
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:oak_sapling 1 >/dev/null
    ctl wait 4 >/dev/null
    if ! await_ticks 200 40 requests_none; then
        info
        fail "Bo's axe request never cleared although the chest held an axe"
    fi
    expect_holding Bo minecraft:iron_axe
    [ "$(chest_count minecraft:iron_axe)" = 0 ] \
        || fail "the axe is in the chest and in Bo's hand at once"
    [ "$(chest_count minecraft:oak_sapling)" = 1 ] \
        || fail "the sapling left the chest before the tree fell"
    echo "  the axe left the chest for Bo's hand and the request cleared" >&2
    # Four logs, one per work step, and the walk that may precede them.
    if ! await_ticks 600 40 tree_felled "$TREE1_X" "$TREE1_Z"; then
        info
        fail "the lumberjack did not fell the tree at $TREE1_X,$TREE1_Z"
    fi
    local y
    for y in $((TREE_BASE + 2)) $((TREE_BASE + 3)) $TREE_TOP; do
        [ "$(block_id "$TREE1_X" "$y" "$TREE1_Z")" = "minecraft:air" ] \
            || fail "log $TREE1_X,$y,$TREE1_Z is not air after the fell"
    done
    block_is "$TREE1_X" $((TREE_TOP + 1)) "$TREE1_Z" minecraft:oak_leaves \
        || fail "the lumberjack broke the leaves cap at $TREE1_X,$((TREE_TOP + 1)),$TREE1_Z"
    echo "  after the fell: soil at $TREE1_X,$TREE_BASE,$TREE1_Z is '$(block_name "$TREE1_X" "$TREE_BASE" "$TREE1_Z")', stump is '$(block_name "$TREE1_X" $((TREE_BASE + 1)) "$TREE1_Z")', chest $(ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" | jq -c '[.slots[]? | select(. != null)]')" >&2
    block_is "$TREE1_X" "$TREE_BASE" "$TREE1_Z" minecraft:dirt \
        || fail "the stump's soil is '$(block_name "$TREE1_X" "$TREE_BASE" "$TREE1_Z")', not dirt"
    block_is "$TREE1_X" $((TREE_BASE + 1)) "$TREE1_Z" minecraft:oak_sapling \
        || fail "no sapling on the stump's soil although the chest held one: '$(block_name "$TREE1_X" $((TREE_BASE + 1)) "$TREE1_Z")'"
    [ "$(chest_count minecraft:oak_log)" = 4 ] \
        || fail "the colony's chest holds $(chest_count minecraft:oak_log) oak_log, not 4"
    [ "$(chest_count minecraft:oak_sapling)" = 0 ] || fail "the replanted sapling was not taken from the chest"
    info
    [ "$(felled)" = "$((felled_before + 4))" ] \
        || fail "the colony counted $(felled) logs felled, not $((felled_before + 4))"
    echo "  4 logs air, leaves intact, 4 oak_log in the chest, a sapling on the stump's soil" >&2

    # The second tree, with no sapling in the chest: felled the same way, its soil left bare.
    plant_tree "$TREE2_X" "$TREE2_Z"
    if ! await_ticks 600 40 tree_gone "$TREE2_X" "$TREE2_Z"; then
        info
        fail "the lumberjack did not fell the second tree at $TREE2_X,$TREE2_Z"
    fi
    block_is "$TREE2_X" $((TREE_BASE + 1)) "$TREE2_Z" minecraft:air \
        || fail "a sapling appeared without one in the chest"
    [ "$(chest_count minecraft:oak_log)" = 8 ] \
        || fail "the colony's chest holds $(chest_count minecraft:oak_log) oak_log after two trees, not 8"
    info
    [ "$(felled)" = "$((felled_before + 8))" ] || fail "the colony counted $(felled) logs felled, not $((felled_before + 8))"
    [ "$(dug)" = "$dug_before" ] || fail "the lumberjack changed the dug counter"
    echo "  the second tree fell too, its soil bare (no sapling in the chest), 8 logs in all" >&2

    echo "== L3: breaking the hut takes the building with it =="
    # A **survival** break with an axe: a creative break drops nothing in vanilla, so the hut's own
    # loot table would never run. The block is in `minecraft:mineable/axe`, which is what makes the
    # break a couple of seconds; the marker's rule is the same moment in either mode.
    ctl command "gamemode survival" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:iron_axe 1" >/dev/null
    ctl wait 4 >/dev/null
    ctl select 1 >/dev/null
    ctl wait 2 >/dev/null
    local broken
    broken=$(ctl break "$LHUT_X" "$LHUT_Y" "$LHUT_Z" --timeout 40) \
        || fail "the lumberjack's hut could not be broken"
    ctl command "gamemode creative" >/dev/null
    ctl wait 10 >/dev/null
    block_is "$LHUT_X" "$LHUT_Y" "$LHUT_Z" minecraft:air \
        || fail "the lumberjack's hut still stands after the break"
    # The hut's own loot table: the broken block drops the item a player can place again.
    echo "  the break dropped $(jq -c '.drops' <<<"$broken")" >&2
    jq -e '.drops["minecolonies:blockhutlumberjack"] == 1' <<<"$broken" >/dev/null \
        || fail "the broken hut did not drop its own item (loot table): $(jq -c '.drops' <<<"$broken")"
    say "minecolonies job info Bo"
    job_line=$(line "Bo: job") || fail "no /job info line for Bo after the break"
    echo "  after the break: $job_line" >&2
    if [ "$HUT_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the broken hut must still read present"
        grep -q "lumberjack's hut present" <<<"$job_line" \
            || fail "selftest: the broken hut reads missing, so the marker went with the block"
    else
        grep -q "lumberjack's hut missing" <<<"$job_line" \
            || fail "job info still sees a broken hut: $job_line"
        echo "  the broken hut reads missing, so the marker went with the block" >&2
    fi
}

# The miner's column: eight stone over bedrock, under the third citizen's own hire position.
miner_column() {
    must_setblock "$SHAFT_X" "$SHAFT_BOTTOM" "$SHAFT_Z" minecraft:bedrock
    ctl command "execute in minecraft:the_end run fill $SHAFT_X $((SHAFT_BOTTOM + 1)) $SHAFT_Z $SHAFT_X $SHAFT_TOP $SHAFT_Z minecraft:stone" >/dev/null
    ctl wait 6 >/dev/null
    block_is "$SHAFT_X" "$SHAFT_BOTTOM" "$SHAFT_Z" minecraft:bedrock || fail "the shaft's bedrock did not place"
    block_is "$SHAFT_X" "$SHAFT_TOP" "$SHAFT_Z" minecraft:stone || fail "the shaft's top block did not place"
}

column_whole() { # column_whole DEPTH — the DEPTH blocks above the bedrock are stone
    local depth=$1 i
    for i in $(seq 0 $((depth - 1))); do
        block_is "$SHAFT_X" $((SHAFT_TOP - i)) "$SHAFT_Z" minecraft:stone || return 1
    done
}

column_air() { # column_air DEPTH — the DEPTH blocks above the bedrock read air
    local depth=$1 i
    for i in $(seq 0 $((depth - 1))); do
        block_is "$SHAFT_X" $((SHAFT_TOP - i)) "$SHAFT_Z" minecraft:air || return 1
    done
}

miner_job() {
    echo "== M: a miner sinks a 1x1 shaft to the bedrock and collects every drop =="
    miner_column
    # The third hire stands over the column (`spawn_point` puts it at the hall's x+4.5).
    stand_by_the_hall
    hire Cass 3
    [ "$(citizens)" = 3 ] || fail "expected 3 live citizens after hiring Cass, found $(citizens)"
    ctl wait 200 >/dev/null
    column_whole 8 || fail "an unemployed citizen dug the column at $SHAFT_X,$SHAFT_Z"
    echo "  the unemployed citizen left the 8-block column whole" >&2

    echo "== M1: the mine is the miner's building, and the pickaxe is its tool =="
    place "$MINE_X" "$MINE_Y" "$MINE_Z" minecolonies:blockhutminer
    block_is "$MINE_X" "$MINE_Y" "$MINE_Z" minecolonies:blockhutminer || fail "the mine did not place"
    assign_job Cass miner miner
    local job_line
    say "minecolonies job info Cass"
    job_line=$(line "Cass: job") || fail "no /job info line for Cass"
    echo "  $job_line" >&2
    grep -q "mine present" <<<"$job_line" || fail "job info does not see the mine: $job_line"
    grep -q "holding nothing" <<<"$job_line" || fail "Cass claims a tool before taking one: $job_line"
    # The same rule for the miner: no pickaxe in the colony is a request, and an unarmed miner
    # leaves the column whole.
    expect_request "1 request: Cass needs minecraft:iron_pickaxe"
    ctl wait 200 >/dev/null
    column_whole 8 || fail "the miner dug the column with no pickaxe in its hand"
    echo "  without a pickaxe the column is whole and Cass's request is open" >&2
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:iron_pickaxe 1 >/dev/null
    ctl wait 4 >/dev/null
    if ! await_ticks 200 40 requests_none; then
        info
        fail "Cass's pickaxe request never cleared although the chest held a pickaxe"
    fi
    expect_holding Cass minecraft:iron_pickaxe
    [ "$(chest_count minecraft:iron_pickaxe)" = 0 ] \
        || fail "the pickaxe is in the chest and in Cass's hand at once"
    echo "  the pickaxe left the chest for Cass's hand and the request cleared" >&2
    local depth=${EXPECT_DEPTH:-8}
    [ "$MINER_SELFTEST" != 1 ] || echo "$(selftest_marker) the miner must dig $depth blocks above the bedrock" >&2
    if ! await_ticks 900 40 column_air "$depth"; then
        info
        fail "the miner did not dig $depth blocks above the bedrock at $SHAFT_X,$SHAFT_Z"
    fi
    column_air "$depth" || fail "the shaft is not $depth blocks of air"
    block_is "$SHAFT_X" "$SHAFT_BOTTOM" "$SHAFT_Z" minecraft:bedrock || fail "the miner broke the bedrock"
    # 1x1: the four blocks beside the shaft at its top are still the arena's stone floor.
    block_is $((SHAFT_X - 1)) "$SHAFT_TOP" "$SHAFT_Z" minecraft:stone || fail "the shaft is not 1x1 (west)"
    block_is $((SHAFT_X + 1)) "$SHAFT_TOP" "$SHAFT_Z" minecraft:stone || fail "the shaft is not 1x1 (east)"
    block_is "$SHAFT_X" "$SHAFT_TOP" $((SHAFT_Z - 1)) minecraft:stone || fail "the shaft is not 1x1 (north)"
    block_is "$SHAFT_X" "$SHAFT_TOP" $((SHAFT_Z + 1)) minecraft:stone || fail "the shaft is not 1x1 (south)"
    [ "$(chest_count minecraft:cobblestone)" = 8 ] \
        || fail "the colony's chest holds $(chest_count minecraft:cobblestone) cobblestone, not 8"
    info
    [ "$(dug)" = 8 ] || fail "the colony counted $(dug) blocks mined, not 8"
    echo "  the shaft is 1x1 and $depth deep, the bedrock untouched, 8 cobblestone in the chest" >&2
}

food_request_job() {
    echo "== O: a hungry worker asks the colony for food, and one bread feeds it =="
    stand_by_the_hall
    # The miner's run is over too (M, M1): its job is parked so Bo is the only employed citizen
    # in this phase and the request readout is the colony's one open request.
    say "minecolonies job assign Cass unemployed"
    ctl wait 12 >/dev/null
    # The lumberjack's hut was broken in L3: put it back, so the job's own rule can run again.
    place "$LHUT_X" "$LHUT_Y" "$LHUT_Z" minecolonies:blockhutlumberjack
    block_is "$LHUT_X" "$LHUT_Y" "$LHUT_Z" minecolonies:blockhutlumberjack \
        || fail "the lumberjack's hut did not place again"
    # The colony's chest starts EMPTY: the food request must begin with no meal in the colony.
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    [ "$(chest_count minecraft:bread)" = 0 ] || fail "the colony's chest is not empty"
    # A whole four-log tree inside the colony but farther than the lumberjack's 16-block search
    # (the counterfactual: it must stand while the saturation falls), and it is the tree the fed
    # lumberjack fells afterwards.
    local tree_x=$((X0 + 22)) tree_z=-8 start falling job_line
    plant_tree "$tree_x" "$tree_z"
    say "minecolonies job info Bo"
    job_line=$(line "Bo: job") || fail "no /job info line for Bo"
    echo "  $job_line" >&2
    grep -q "lumberjack's hut present" <<<"$job_line" \
        || fail "job info does not see the lumberjack's hut: $job_line"
    grep -q "holding minecraft:iron_axe" <<<"$job_line" \
        || fail "Bo lost its axe between the fell and the food phase: $job_line"
    start=$(saturation_of "$job_line")
    [ -n "$start" ] || fail "job info does not report Bo's saturation: $job_line"
    echo "  Bo starts at saturation $start/$FULL_SATURATION" >&2
    # One point per work tick: the read falls, and the whole tree stays where it is.
    ctl wait 200 >/dev/null
    say "minecolonies job info Bo"
    job_line=$(line "Bo: job") || fail "no /job info line for Bo"
    falling=$(saturation_of "$job_line")
    [ -n "$falling" ] || fail "job info does not report Bo's saturation: $job_line"
    [ "$falling" -lt "$start" ] \
        || fail "the saturation did not fall over 200 ticks ($start -> $falling)"
    tree_stands "$tree_x" "$tree_z" || fail "the tree fell while the saturation was still falling"
    echo "  saturation $start -> $falling over 200 ticks, the whole tree still stands" >&2
    # Down to zero, where the work stops and the colony is asked for food.
    if ! await_ticks 2800 40 bo_hungry; then
        info
        fail "Bo's saturation never reached 0 (last read '$(bo_saturation)')"
    fi
    say "minecolonies job info Bo"
    job_line=$(line "Bo: job") || fail "no /job info line for Bo at zero saturation"
    echo "  $job_line" >&2
    grep -q "saturation 0/$FULL_SATURATION (hungry)" <<<"$job_line" \
        || fail "Bo is not reported hungry at zero: $job_line"
    expect_request "1 request: Bo needs minecraft:bread"
    tree_stands "$tree_x" "$tree_z" || fail "a hungry lumberjack felled the tree anyway"
    echo "  at zero saturation the tree is whole and the colony owes Bo a bread" >&2
    # One bread in the chest: the citizen eats it, reads full again and the request clears.
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:bread 1 >/dev/null
    ctl wait 4 >/dev/null
    if ! await_ticks 400 40 requests_none; then
        info
        fail "Bo's bread request never cleared although the chest held a bread"
    fi
    [ "$(chest_count minecraft:bread)" = 0 ] \
        || fail "the bread is in the chest and eaten at the same time"
    expect_satiated Bo
    echo "  the bread left the chest, Bo reads fed and the request cleared" >&2
    # The job runs again: Bo is moved beside the tree (it was outside the search) and fells it.
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Bo] $((tree_x - 3)).5 $((FLOOR + 1)) $tree_z.5" >/dev/null
    ctl wait 20 >/dev/null
    if ! await_ticks 1200 40 tree_felled "$tree_x" "$tree_z"; then
        info
        fail "the fed lumberjack did not fell the tree at $tree_x,$tree_z"
    fi
    echo "  the fed lumberjack felled the tree at $tree_x,$tree_z" >&2
}

# The damage on the stack in the main hand (`ctl inventory`'s held stack; absent = 0).
held_damage() { ctl inventory | jq -r '.held.damage // 0'; }

# The scythe's own use (slice 7): a mature crop the player points at is harvested and left
# replanted, and the tool wears one point; an immature crop is left alone and wears nothing, a
# replanted one wears nothing on a second use, and one beyond the 4.5-block reach is untouched.
# SCYTHE_SELFTEST=1 inverts the mature read, so a port whose use hook never ran passes it and
# fails the normal leg.
scythe_use() {
    echo "== P: the scythe harvests on use and wears one point =="
    local x=$((X0 + 30)) z=6 y=$((FLOOR + 2)) far=$((X0 + 36))
    ctl command "execute in minecraft:the_end run tp @s $((x)).5 $((FLOOR + 1)) $((z + 2)).5" >/dev/null
    ctl wait 10 >/dev/null
    must_setblock "$x" $((y - 1)) "$z" minecraft:farmland
    must_setblock "$x" "$y" "$z" "minecraft:wheat[age=3]"
    # No random tick while the immature read is taken: a wheat on farmland can grow a stage
    # between the placement and the use (measured 2026-12-20: age 3 read as 4), and that growth
    # is not what this leg asserts. Restored before the phase ends.
    ctl command "gamerule random_tick_speed 0" >/dev/null
    hold minecolonies:scythe
    # A survival use: creative players' tools take no wear (`ItemPart::damage_item`'s contract),
    # so the wear assertion needs survival, as L3's loot-table break does.
    ctl command "gamemode survival" >/dev/null
    ctl wait 4 >/dev/null
    ctl look-at "$((x)).5" "$((y)).5" "$((z)).5" >/dev/null
    ctl wait 4 >/dev/null
    ctl use-item >/dev/null
    ctl wait 6 >/dev/null
    [ "$(crop_age "$x" "$y" "$z")" = 3 ] \
        || fail "an immature crop was cut (age $(crop_age "$x" "$y" "$z"))"
    [ "$(held_damage)" = 0 ] || fail "the scythe wore on an immature crop ($(held_damage))"
    echo "  the immature crop is left at age 3 and the scythe unworn" >&2
    must_setblock "$x" "$y" "$z" "minecraft:wheat[age=7]"
    ctl use-item >/dev/null
    ctl wait 6 >/dev/null
    if [ "$SCYTHE_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the mature crop must still read age 7 although the scythe cut it"
        [ "$(crop_age "$x" "$y" "$z")" = 7 ] || fail "selftest: the crop was harvested, so the scythe worked"
    else
        [ "$(crop_age "$x" "$y" "$z")" = 0 ] \
            || fail "the mature crop was not harvested and replanted (age $(crop_age "$x" "$y" "$z"))"
        [ "$(held_damage)" = 1 ] || fail "the scythe took $(held_damage) points of wear, not 1"
        echo "  the mature crop reads age 0 (harvested, replanted) and the scythe damage is 1" >&2
        ctl use-item >/dev/null
        ctl wait 6 >/dev/null
        [ "$(held_damage)" = 1 ] || fail "a second use on the replanted crop wore the scythe again"
        echo "  a second use on the replanted crop wears nothing" >&2
        must_setblock "$far" "$y" "$z" "minecraft:wheat[age=7]"
        ctl look-at "$((far)).5" "$((y)).5" "$((z)).5" >/dev/null
        ctl wait 4 >/dev/null
        ctl use-item >/dev/null
        ctl wait 6 >/dev/null
        [ "$(crop_age "$far" "$y" "$z")" = 7 ] \
            || fail "a crop $((far - x)) blocks away was harvested (beyond the 4.5-block reach)"
        [ "$(held_damage)" = 1 ] || fail "the scythe wore on a crop beyond its reach"
        echo "  a mature crop 6 blocks away is beyond the reach: untouched, no wear" >&2
    fi
    ctl command "gamerule random_tick_speed 3" >/dev/null
    ctl command "gamemode creative" >/dev/null
    ctl wait 6 >/dev/null
}

# The hostile mob the guard fights: a summoned zombie, `NoAI` so the scenario measures the
# guard and not a mob's own wandering.
zombies() { ctl entities 64 minecraft:zombie | jq '[.entities[] | select(.type == "minecraft:zombie")] | length'; }
zombie_gone() { [ "$(zombies)" = 0 ]; }
# The raid's guard stands ready: it holds the sword the colony gave it and is not hungry.
guard_ready() {
    say "minecolonies job info Hana"
    local job_line
    job_line=$(line "Hana: job") || return 1
    grep -q "holding minecraft:iron_sword" <<<"$job_line" && ! grep -q '(hungry)' <<<"$job_line"
}

# The guard (slice 8), the first job that acts on an entity: its tower is its building, its sword
# its tool, and a hostile mob inside the colony is struck while it can be reached. The
# counterfactual runs before the tower stands (the assignment is refused by name), and the
# unarmed wait runs before the sword arrives; GUARD_SELFTEST=1 inverts the kill read.
guard_job() {
    echo "== Q: the guard tower is its building, the sword its tool, and the guard kills a hostile mob =="
    stand_by_the_hall
    # The lumberjack's run is over: park it, so an idle worker's falling saturation cannot open a
    # second request while this phase reads the colony's one.
    say "minecolonies job assign Bo unemployed"
    ctl wait 12 >/dev/null
    # A fourth citizen: a new citizen starts at full saturation, so the guard's own ticks are
    # the only drain this phase sees.
    hire Dee 4
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Dee] $GUARD_X.5 $((FLOOR + 1)) $GUARD_Z.5" >/dev/null
    ctl wait 20 >/dev/null
    ctl command "execute in minecraft:the_end run summon minecraft:zombie $((GUARD_X + 2)).5 $((FLOOR + 1)) $GUARD_Z.5 {NoAI:1b,PersistenceRequired:1b}" >/dev/null
    ctl wait 10 >/dev/null
    [ "$(zombies)" = 1 ] || fail "the hostile mob did not spawn (found $(zombies))"
    echo "  one hostile mob stands beside Dee" >&2
    # The counterfactual: no guard tower, so the assignment is refused by name and the mob is
    # untouched over the same wait a working guard would have taken to kill it.
    say "minecolonies job assign Dee guard"
    ctl wait 12 >/dev/null
    local without
    without=$(line "needs guard tower in the colony") \
        || fail "Dee was made a guard with no guard tower in the colony"
    echo "  without its tower: $without" >&2
    ctl wait 200 >/dev/null
    [ "$(zombies)" = 1 ] || fail "the hostile mob died with no guard tower in the colony"
    place "$GTOWER_X" $((FLOOR + 1)) "$GTOWER_Z" minecolonies:blockhutguardtower
    block_is "$GTOWER_X" $((FLOOR + 1)) "$GTOWER_Z" minecolonies:blockhutguardtower \
        || fail "the guard tower did not place"
    assign_job Dee guard guard
    local job_line
    say "minecolonies job info Dee"
    job_line=$(line "Dee: job") || fail "no /job info line for Dee"
    echo "  $job_line" >&2
    grep -q "guard tower present" <<<"$job_line" || fail "job info does not see the guard tower: $job_line"
    grep -q "holding nothing" <<<"$job_line" || fail "Dee claims a sword before taking one: $job_line"
    # The tool rule applies to the guard too: no sword in the colony is a request, and an
    # unarmed guard leaves the mob standing.
    expect_request "1 request: Dee needs minecraft:iron_sword"
    ctl wait 200 >/dev/null
    [ "$(zombies)" = 1 ] || fail "the unarmed guard killed the hostile mob"
    echo "  without a sword the mob is untouched and Dee's request is open" >&2
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:iron_sword 1 >/dev/null
    ctl wait 4 >/dev/null
    if ! await_ticks 200 40 requests_none; then
        info
        fail "Dee's sword request never cleared although the chest held a sword"
    fi
    expect_holding Dee minecraft:iron_sword
    echo "  the sword left the chest for Dee's hand and the request cleared" >&2
    if [ "$GUARD_SELFTEST" = 1 ]; then
        # The inversion: a working guard kills the mob, so "the mob must still stand" fails;
        # a guard that never struck passes it and fails the normal leg.
        echo "$(selftest_marker) the hostile mob must still stand although the guard holds its sword"
        ctl wait 400 >/dev/null
        [ "$(zombies)" = 1 ] || fail "selftest: the guard killed the mob, so the guard worked"
        echo "  selftest: the mob still stands" >&2
        return 0
    fi
    if ! await_ticks 1200 40 zombie_gone; then
        info
        fail "the guard did not kill the hostile mob"
    fi
    say "minecolonies job info Dee"
    job_line=$(line "Dee: job") || fail "no /job info line for Dee after the kill"
    echo "  $job_line" >&2
    grep -q "1 mobs killed" <<<"$job_line" || fail "job info does not count the kill: $job_line"
    echo "  the guard killed the hostile mob: job info reads 1 mobs killed" >&2
}

# The cook baked: the chest's three wheat became one bread.
bread_baked() { [ "$(chest_count minecraft:wheat)" = 0 ] && [ "$(chest_count minecraft:bread)" = 1 ]; }

# The cook (slice 9): the dining hall is its building and the colony's chest is its pantry, so
# three wheat bake one bread, counted on the colony. The counterfactual runs before the hall
# stands (the assignment is refused by name and the wheat stays), and the emptied store proves a
# pantry with nothing to bake changes nothing. COOK_SELFTEST=1 inverts the bake read.
cook_job() {
    echo "== R: the dining hall's cook bakes bread from the colony's wheat =="
    stand_by_the_hall
    # The guard's run is over (Q): park it, so an idle worker's falling saturation cannot open a
    # second request while this phase reads the colony's one.
    say "minecolonies job assign Dee unemployed"
    ctl wait 12 >/dev/null
    hire Eli 5
    # The chest holds three wheat and no dining hall stands: the assignment is refused by name
    # and no work tick runs, so the wheat stays and no bread appears.
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:wheat 3 >/dev/null
    [ "$(chest_count minecraft:wheat)" = 3 ] || fail "the chest does not hold three wheat"
    say "minecolonies job assign Eli cook"
    ctl wait 12 >/dev/null
    local without
    without=$(line "needs dining hall in the colony") \
        || fail "Eli was made a cook with no dining hall in the colony"
    echo "  without its hall: $without" >&2
    ctl wait 200 >/dev/null
    [ "$(chest_count minecraft:wheat)" = 3 ] || fail "the wheat was consumed with no dining hall"
    [ "$(chest_count minecraft:bread)" = 0 ] || fail "bread appeared with no dining hall"
    echo "  without the hall the three wheat stay and no bread appears" >&2

    echo "== R1: with the dining hall the cook turns three wheat into one bread =="
    place "$COOK_X" "$COOK_Y" "$COOK_Z" minecolonies:blockhutcook
    block_is "$COOK_X" "$COOK_Y" "$COOK_Z" minecolonies:blockhutcook \
        || fail "the dining hall did not place"
    assign_job Eli cook cook
    local job_line
    say "minecolonies job info Eli"
    job_line=$(line "Eli: job") || fail "no /job info line for Eli"
    echo "  $job_line" >&2
    grep -q "dining hall present" <<<"$job_line" \
        || fail "job info does not see the dining hall: $job_line"
    if [ "$COOK_SELFTEST" = 1 ]; then
        # The inversion: a working cook bakes the bread, so "the wheat must still be there"
        # fails; a cook that never baked passes it and fails the normal leg.
        echo "$(selftest_marker) the chest must still hold 3 wheat and no bread although the cook worked"
        ctl wait 200 >/dev/null
        { [ "$(chest_count minecraft:wheat)" = 3 ] && [ "$(chest_count minecraft:bread)" = 0 ]; } \
            || fail "selftest: the cook baked the bread, so the cook worked"
        echo "  selftest: the wheat is untouched" >&2
        return 0
    fi
    if ! await_ticks 600 40 bread_baked; then
        info
        fail "the cook did not bake: chest wheat $(chest_count minecraft:wheat), bread $(chest_count minecraft:bread)"
    fi
    [ "$(chest_count minecraft:wheat)" = 0 ] || fail "the wheat is still in the chest after the bake"
    [ "$(chest_count minecraft:bread)" = 1 ] || fail "the chest does not hold the baked bread"
    say "minecolonies job info Eli"
    job_line=$(line "Eli: job") || fail "no /job info line for Eli after the bake"
    echo "  $job_line" >&2
    grep -q "1 meals baked" <<<"$job_line" || fail "job info does not count the meal: $job_line"
    echo "  three wheat left the chest and one bread came back: job info reads 1 meals baked" >&2
    # The emptied pantry waits: with no wheat there is nothing to bake, so no bread appears and
    # the request line is exactly what it was.
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    local before after
    before=$(job_requests_readout) || fail "no /minecolonies requests reply before the empty wait"
    ctl wait 200 >/dev/null
    [ "$(chest_count minecraft:bread)" = 0 ] || fail "bread appeared from an empty store"
    [ "$(chest_count minecraft:wheat)" = 0 ] || fail "wheat appeared in the empty store"
    after=$(job_requests_readout) || fail "no /minecolonies requests reply after the empty wait"
    [ "$before" = "$after" ] || fail "the request changed with an empty store: '$before' -> '$after'"
    echo "  an empty store waits: no bread, the request unchanged ($after)" >&2
}

# The carpenter crafted: the chest's one oak log became four oak planks.
planks_crafted() { [ "$(chest_count minecraft:oak_log)" = 0 ] && [ "$(chest_count minecraft:oak_planks)" = 4 ]; }

# The sawmill (slice 10), the crafter family's representative: upstream has no single
# `crafter` hut (AbstractJobCrafter is the base of the sawmill, the stonemason, …), so the first
# crafter the game's tutorial builds carries the family. The sawmill is its building and the
# colony's chest its workbench: one oak log becomes four oak planks, counted on the colony. The
# counterfactual runs before the hut stands (the assignment is refused by name and the log stays),
# and the emptied store proves a workbench with nothing to craft changes nothing.
# SAWMILL_SELFTEST=1 inverts the craft read.
sawmill_job() {
    echo "== S: the sawmill's carpenter turns the colony's log into planks =="
    stand_by_the_hall
    # The cook's run is over (R): park it, so an idle worker's falling saturation cannot open a
    # second request while this phase reads the colony's one.
    say "minecolonies job assign Eli unemployed"
    ctl wait 12 >/dev/null
    hire Fay 6
    # The chest holds one oak log and no sawmill stands: the assignment is refused by name and
    # no work tick runs, so the log stays and no planks appear.
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:oak_log 1 >/dev/null
    [ "$(chest_count minecraft:oak_log)" = 1 ] || fail "the chest does not hold one oak log"
    say "minecolonies job assign Fay sawmill"
    ctl wait 12 >/dev/null
    local without
    without=$(line "needs sawmill in the colony") \
        || fail "Fay was made the sawmill's carpenter with no sawmill in the colony"
    echo "  without its hut: $without" >&2
    ctl wait 200 >/dev/null
    [ "$(chest_count minecraft:oak_log)" = 1 ] || fail "the log was consumed with no sawmill"
    [ "$(chest_count minecraft:oak_planks)" = 0 ] || fail "planks appeared with no sawmill"
    echo "  without the hut the log stays and no planks appear" >&2

    echo "== S1: with the sawmill the carpenter turns one log into four planks =="
    place "$SAWMILL_X" "$SAWMILL_Y" "$SAWMILL_Z" minecolonies:blockhutsawmill
    block_is "$SAWMILL_X" "$SAWMILL_Y" "$SAWMILL_Z" minecolonies:blockhutsawmill \
        || fail "the sawmill did not place"
    say "minecolonies job assign Fay sawmill"
    ctl wait 12 >/dev/null
    local assigned
    assigned=$(line 'is now the colony') || fail "no assignment line for Fay as sawmill"
    echo "  $assigned" >&2
    grep -q "carpenter" <<<"$assigned" \
        || fail "the assignment line is not the sawmill's carpenter: $assigned"
    local job_line
    say "minecolonies job info Fay"
    job_line=$(line "Fay: job") || fail "no /job info line for Fay"
    echo "  $job_line" >&2
    grep -q "sawmill present" <<<"$job_line" \
        || fail "job info does not see the sawmill: $job_line"
    if [ "$SAWMILL_SELFTEST" = 1 ]; then
        # The inversion: a working carpenter crafts the planks, so "the log must still be there"
        # fails; a sawmill that never crafted passes it and fails the normal leg.
        echo "$(selftest_marker) the chest must still hold 1 oak_log and no planks although the carpenter worked"
        ctl wait 200 >/dev/null
        { [ "$(chest_count minecraft:oak_log)" = 1 ] && [ "$(chest_count minecraft:oak_planks)" = 0 ]; } \
            || fail "selftest: the carpenter crafted the planks, so it worked"
        echo "  selftest: the log is untouched" >&2
        return 0
    fi
    if ! await_ticks 600 40 planks_crafted; then
        info
        fail "the carpenter did not craft: chest log $(chest_count minecraft:oak_log), planks $(chest_count minecraft:oak_planks)"
    fi
    [ "$(chest_count minecraft:oak_log)" = 0 ] || fail "the log is still in the chest after the craft"
    [ "$(chest_count minecraft:oak_planks)" = 4 ] || fail "the chest does not hold the four planks"
    say "minecolonies job info Fay"
    job_line=$(line "Fay: job") || fail "no /job info line for Fay after the craft"
    echo "  $job_line" >&2
    grep -q "1 items crafted" <<<"$job_line" || fail "job info does not count the craft: $job_line"
    echo "  one log left the chest and four planks came back: job info reads 1 items crafted" >&2
    # The emptied workbench waits: with no log there is nothing to craft, so no planks appear and
    # the request line is exactly what it was.
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    local before after
    before=$(job_requests_readout) || fail "no /minecolonies requests reply before the empty wait"
    ctl wait 200 >/dev/null
    [ "$(chest_count minecraft:oak_planks)" = 0 ] || fail "planks appeared from an empty store"
    [ "$(chest_count minecraft:oak_log)" = 0 ] || fail "a log appeared in the empty store"
    after=$(job_requests_readout) || fail "no /minecolonies requests reply after the empty wait"
    [ "$before" = "$after" ] || fail "the request changed with an empty store: '$before' -> '$after'"
    echo "  an empty store waits: no planks, the request unchanged ($after)" >&2
}

# The stonemason crafted: the chest's cobblestone and sand became one sandstone.
sandstone_carved() {
    [ "$(chest_count minecraft:cobblestone)" = 0 ] \
        && [ "$(chest_count minecraft:sand)" = 0 ] \
        && [ "$(chest_count minecraft:sandstone)" = 1 ]
}

# The stonemason crafted the multi-count recipe: eight sandstone and one ender pearl became
# eight end stone.
end_stone_made() {
    [ "$(chest_count minecraft:sandstone)" = 0 ] \
        && [ "$(chest_count minecraft:ender_pearl)" = 0 ] \
        && [ "$(chest_count minecraft:end_stone)" = 8 ]
}

# The stonemason crafted the prismarine: the chest's cobblestone and prismarine shard became
# one prismarine.
prismarine_made() {
    [ "$(chest_count minecraft:cobblestone)" = 0 ] \
        && [ "$(chest_count minecraft:prismarine_shard)" = 0 ] \
        && [ "$(chest_count minecraft:prismarine)" = 1 ]
}

# The stonemason crafted the prismarine bricks: one stone bricks and one shard became one.
prismarine_bricks_made() {
    [ "$(chest_count minecraft:stone_bricks)" = 0 ] \
        && [ "$(chest_count minecraft:prismarine_shard)" = 0 ] \
        && [ "$(chest_count minecraft:prismarine_bricks)" = 1 ]
}

# The stonemason crafted the red sandstone: one cobblestone and one red sand became one.
red_sandstone_made() {
    [ "$(chest_count minecraft:cobblestone)" = 0 ] \
        && [ "$(chest_count minecraft:red_sand)" = 0 ] \
        && [ "$(chest_count minecraft:red_sandstone)" = 1 ]
}

# The stonemason (slice 11), the crafter family's second hut and the first two-input recipe: the
# sawmill proved the loop with one input, the stonemason's own jar recipe takes a pair (one
# cobblestone + one sand -> one sandstone). Its hut is its building and the colony's chest its
# workbench. The counterfactual runs before the hut stands (the assignment is refused by name and
# both inputs stay), and the emptied store proves a workbench with nothing to craft changes
# nothing. STONEMASON_SELFTEST=1 inverts the craft read.
stonemason_job() {
    echo "== T: the stonemason's hut is its building, and one cobblestone plus one sand make one sandstone =="
    stand_by_the_hall
    # The sawmill's run is over (S): park it, so an idle worker's falling saturation cannot open a
    # second request while this phase reads the colony's one.
    say "minecolonies job assign Fay unemployed"
    ctl wait 12 >/dev/null
    hire Gus 7
    # The colony's crafted counter before the stonemason works: the sawmill already counted one,
    # and the counter is colony-wide, so the assertion below is the +1, not a literal 1.
    info
    local crafted_before
    crafted_before=$(crafted)
    [ -n "$crafted_before" ] || fail "the colony line has no crafted counter: $COLONY_LINE"
    # The chest holds one cobblestone and one sand, and no stonemason's hut stands: the
    # assignment is refused by name and no work tick runs, so both inputs stay.
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:cobblestone 1 >/dev/null
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:sand 1 >/dev/null
    [ "$(chest_count minecraft:cobblestone)" = 1 ] || fail "the chest does not hold one cobblestone"
    [ "$(chest_count minecraft:sand)" = 1 ] || fail "the chest does not hold one sand"
    say "minecolonies job assign Gus stonemason"
    ctl wait 12 >/dev/null
    local without
    without=$(line "needs stonemason's hut in the colony") \
        || fail "Gus was made the stonemason with no stonemason's hut in the colony"
    echo "  without its hut: $without" >&2
    ctl wait 200 >/dev/null
    [ "$(chest_count minecraft:cobblestone)" = 1 ] || fail "the cobblestone was consumed with no stonemason's hut"
    [ "$(chest_count minecraft:sand)" = 1 ] || fail "the sand was consumed with no stonemason's hut"
    [ "$(chest_count minecraft:sandstone)" = 0 ] || fail "sandstone appeared with no stonemason's hut"
    echo "  without the hut the cobblestone and the sand stay and no sandstone appears" >&2

    echo "== T1: with the stonemason's hut the mason turns cobblestone and sand into sandstone =="
    place "$STONEMASON_X" "$STONEMASON_Y" "$STONEMASON_Z" minecolonies:blockhutstonemason
    block_is "$STONEMASON_X" "$STONEMASON_Y" "$STONEMASON_Z" minecolonies:blockhutstonemason \
        || fail "the stonemason's hut did not place"
    say "minecolonies job assign Gus stonemason"
    ctl wait 12 >/dev/null
    local assigned
    assigned=$(line 'is now the colony') || fail "no assignment line for Gus as stonemason"
    echo "  $assigned" >&2
    grep -q "stonemason" <<<"$assigned" || fail "the assignment line is not the stonemason: $assigned"
    local job_line
    say "minecolonies job info Gus"
    job_line=$(line "Gus: job") || fail "no /job info line for Gus"
    echo "  $job_line" >&2
    grep -q "stonemason's hut present" <<<"$job_line" \
        || fail "job info does not see the stonemason's hut: $job_line"
    if [ "$STONEMASON_SELFTEST" = 1 ]; then
        # The inversion: a working stonemason crafts the sandstone, so "the pair must still be
        # there" fails; a stonemason that never crafted passes it and fails the normal leg.
        echo "$(selftest_marker) the chest must still hold 1 cobblestone and 1 sand and no sandstone although the stonemason worked"
        ctl wait 200 >/dev/null
        { [ "$(chest_count minecraft:cobblestone)" = 1 ] && [ "$(chest_count minecraft:sand)" = 1 ] \
            && [ "$(chest_count minecraft:sandstone)" = 0 ]; } \
            || fail "selftest: the stonemason crafted the sandstone, so it worked"
        echo "  selftest: the pair is untouched" >&2
        return 0
    fi
    if ! await_ticks 600 40 sandstone_carved; then
        info
        fail "the stonemason did not craft: cobblestone $(chest_count minecraft:cobblestone), sand $(chest_count minecraft:sand), sandstone $(chest_count minecraft:sandstone)"
    fi
    [ "$(chest_count minecraft:cobblestone)" = 0 ] || fail "the cobblestone is still in the chest after the craft"
    [ "$(chest_count minecraft:sand)" = 0 ] || fail "the sand is still in the chest after the craft"
    [ "$(chest_count minecraft:sandstone)" = 1 ] || fail "the chest does not hold the crafted sandstone"
    say "minecolonies job info Gus"
    job_line=$(line "Gus: job") || fail "no /job info line for Gus after the craft"
    echo "  $job_line" >&2
    # The counter is the colony's shared crafter counter (`Crafted`): the sawmill already counted
    # one craft, so this slice asserts the +1, not a per-family counter invented for the test.
    grep -q "$((crafted_before + 1)) items crafted" <<<"$job_line" \
        || fail "job info does not count the craft: $job_line"
    echo "  one cobblestone and one sand left the chest and one sandstone came back: job info reads $((crafted_before + 1)) items crafted" >&2
    # The emptied workbench waits: with no inputs there is nothing to craft, so no sandstone appears
    # and the request line is exactly what it was.
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    local before after
    before=$(job_requests_readout) || fail "no /minecolonies requests reply before the empty wait"
    ctl wait 200 >/dev/null
    [ "$(chest_count minecraft:sandstone)" = 0 ] || fail "sandstone appeared from an empty store"
    [ "$(chest_count minecraft:cobblestone)" = 0 ] || fail "cobblestone appeared in the empty store"
    [ "$(chest_count minecraft:sand)" = 0 ] || fail "sand appeared in the empty store"
    after=$(job_requests_readout) || fail "no /minecolonies requests reply after the empty wait"
    [ "$before" = "$after" ] || fail "the request changed with an empty store: '$before' -> '$after'"
    echo "  an empty store waits: no sandstone, the request unchanged ($after)" >&2

    echo "== T2: the multi-count recipe: eight sandstone and one ender pearl make eight end stone =="
    # One short of the count: the jar's end_stone recipe takes eight sandstone, so seven and a
    # pearl must wait with the store unchanged (a rule that took any amount would already craft).
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:sandstone 7 >/dev/null
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:ender_pearl 1 >/dev/null
    [ "$(chest_count minecraft:sandstone)" = 7 ] || fail "the chest does not hold seven sandstone"
    ctl wait 200 >/dev/null
    [ "$(chest_count minecraft:sandstone)" = 7 ] \
        || fail "the short pair was consumed: $(chest_count minecraft:sandstone) sandstone left"
    [ "$(chest_count minecraft:ender_pearl)" = 1 ] || fail "the ender pearl was consumed"
    [ "$(chest_count minecraft:end_stone)" = 0 ] || fail "end stone appeared from seven sandstone"
    echo "  seven sandstone is one short of the eight the recipe takes: the store is unchanged" >&2
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:sandstone 1 >/dev/null
    if ! await_ticks 600 40 end_stone_made; then
        info
        fail "the stonemason did not craft the end stone: sandstone $(chest_count minecraft:sandstone), ender pearl $(chest_count minecraft:ender_pearl), end stone $(chest_count minecraft:end_stone)"
    fi
    [ "$(chest_count minecraft:sandstone)" = 0 ] || fail "the sandstone is still in the chest after the craft"
    [ "$(chest_count minecraft:ender_pearl)" = 0 ] || fail "the ender pearl is still in the chest after the craft"
    [ "$(chest_count minecraft:end_stone)" = 8 ] \
        || fail "the chest does not hold eight end stone: $(chest_count minecraft:end_stone)"
    say "minecolonies job info Gus"
    job_line=$(line "Gus: job") || fail "no /job info line for Gus after the end_stone craft"
    echo "  $job_line" >&2
    grep -q "$((crafted_before + 2)) items crafted" <<<"$job_line" \
        || fail "job info does not count the end_stone craft: $job_line"
    echo "  eight sandstone and one ender pearl left the chest and eight end stone came back: job info reads $((crafted_before + 2)) items crafted" >&2

    echo "== T3: the jar's remaining recipes: prismarine, prismarine bricks and red sandstone =="
    # A fresh workbench: T2 left eight end stone in the chest.
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    say "minecolonies job assign Gus stonemason"
    ctl wait 12 >/dev/null
    # One of a pair is not the pair: a lone shard waits unchanged (a rule that took any input
    # would already have crafted).
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:prismarine_shard 1 >/dev/null
    [ "$(chest_count minecraft:prismarine_shard)" = 1 ] || fail "the chest does not hold one prismarine shard"
    ctl wait 200 >/dev/null
    [ "$(chest_count minecraft:prismarine_shard)" = 1 ] || fail "the shard was consumed with no cobblestone"
    [ "$(chest_count minecraft:prismarine)" = 0 ] || fail "prismarine appeared from a shard alone"
    echo "  one shard alone is not a recipe: the shard waits unchanged" >&2
    # The jar's `prismarine.json`: one cobblestone and the shard are one prismarine.
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:cobblestone 1 >/dev/null
    if ! await_ticks 600 40 prismarine_made; then
        info
        fail "the stonemason did not craft the prismarine: cobblestone $(chest_count minecraft:cobblestone), shard $(chest_count minecraft:prismarine_shard), prismarine $(chest_count minecraft:prismarine)"
    fi
    say "minecolonies job info Gus"
    job_line=$(line "Gus: job") || fail "no /job info line for Gus after the prismarine craft"
    echo "  $job_line" >&2
    grep -q "$((crafted_before + 3)) items crafted" <<<"$job_line" \
        || fail "job info does not count the prismarine craft: $job_line"
    echo "  cobblestone and a shard became one prismarine: job info reads $((crafted_before + 3)) items crafted" >&2
    # The jar's `prismarine_bricks.json`: one stone bricks and one shard are one prismarine bricks.
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:stone_bricks 1 >/dev/null
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:prismarine_shard 1 >/dev/null
    if ! await_ticks 600 40 prismarine_bricks_made; then
        info
        fail "the stonemason did not craft the prismarine bricks: stone bricks $(chest_count minecraft:stone_bricks), shard $(chest_count minecraft:prismarine_shard), prismarine bricks $(chest_count minecraft:prismarine_bricks)"
    fi
    say "minecolonies job info Gus"
    job_line=$(line "Gus: job") || fail "no /job info line for Gus after the prismarine bricks craft"
    echo "  $job_line" >&2
    grep -q "$((crafted_before + 4)) items crafted" <<<"$job_line" \
        || fail "job info does not count the prismarine bricks craft: $job_line"
    echo "  stone bricks and a shard became one prismarine bricks: job info reads $((crafted_before + 4)) items crafted" >&2
    # The jar's `red_sandstone.json`: one cobblestone and one red sand are one red sandstone.
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:cobblestone 1 >/dev/null
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:red_sand 1 >/dev/null
    if ! await_ticks 600 40 red_sandstone_made; then
        info
        fail "the stonemason did not craft the red sandstone: cobblestone $(chest_count minecraft:cobblestone), red sand $(chest_count minecraft:red_sand), red sandstone $(chest_count minecraft:red_sandstone)"
    fi
    say "minecolonies job info Gus"
    job_line=$(line "Gus: job") || fail "no /job info line for Gus after the red sandstone craft"
    echo "  $job_line" >&2
    grep -q "$((crafted_before + 5)) items crafted" <<<"$job_line" \
        || fail "job info does not count the red sandstone craft: $job_line"
    echo "  cobblestone and red sand became one red sandstone: job info reads $((crafted_before + 5)) items crafted" >&2
}

# The colony's happiness (slice 13): the colony keeps one saved mood, 0..=10 (upstream's
# `HappinessConstants.MAX_HAPPINESS`), that a starving citizen costs one point of and a fed
# citizen's work (or its meal) gives one back. The phase asserts the exact delta on
# `/minecolonies colony info`: full -> one less after 200 ticks of a starving citizen -> full
# again after its meal. HAPPINESS_SELFTEST=1 inverts the starving read, so a port that never
# updates the value passes the inverted leg and fails the normal one.
happiness_rule() {
    echo "== U: a starving citizen costs the colony one happiness, and its meal gives it back =="
    stand_by_the_hall
    # Every other job is parked: the readout is the colony's one mood, so another citizen
    # starving in the same window would move the same value and the exact delta would be
    # ambiguous. The roster is read from the drawn chat, not guessed: `/minecolonies citizen
    # list` prints one line per citizen and `ctl messages` keeps every drawn line (`line`
    # keeps only the first).
    local roster name before hungry after job_line
    roster=$(roster_names)
    grep -qx Bo <<<"$roster" || fail "citizen list did not name Bo: '$(tr '\n' ' ' <<<"$roster")'"
    for name in $roster; do
        [ "$name" = Bo ] || say "minecolonies job assign $name unemployed"
    done
    # Bo works this phase: the guard's setup parked it (Q), so it takes its lumberjack job
    # back. The hut stands (O re-placed it) and the axe is in its hand; both are read, so a
    # later failure is the happiness rule's and not a setup miss.
    say "minecolonies job assign Bo lumberjack"
    ctl wait 12 >/dev/null
    say "minecolonies job info Bo"
    job_line=$(line 'Bo: job') || fail "no /job info line for Bo"
    echo "  $job_line" >&2
    grep -q "job Lumberjack" <<<"$job_line" || fail "Bo did not take the lumberjack job back: $job_line"
    grep -q "lumberjack's hut present" <<<"$job_line" || fail "the lumberjack's hut is not standing: $job_line"
    grep -q "holding minecraft:iron_axe" <<<"$job_line" || fail "Bo has no axe: $job_line"
    ctl wait 12 >/dev/null
    # Bo starts fed with room to work: one bread in the colony's chest is eaten on its next
    # hungry work tick (a fed Bo leaves it), and the wait ends once Bo reads at least 20, so the
    # recovery wait below cannot starve it. The chest is then emptied again, so no leftover
    # bread can rescue Bo during the starving leg and hide the lost point.
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:bread 1 >/dev/null
    if ! await_ticks 600 40 bo_has_room; then
        info
        fail "Bo could not be brought to a workable saturation (reads '$(bo_saturation)')"
    fi
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    # A fed work tick gives one point back, so the mood recovers to its maximum while Bo works:
    # the phase starts from a known value whatever the earlier phases cost it.
    if ! await_ticks 800 40 happiness_is_max; then
        info
        fail "the colony's happiness did not recover to $MAX_HAPPINESS while Bo worked fed (reads '$(happiness_of)')"
    fi
    info
    before=$(happiness_of)
    [ "$before" = "$MAX_HAPPINESS" ] || fail "the colony does not read full happiness: $COLONY_LINE"
    echo "  the colony reads happiness $before/$MAX_HAPPINESS with Bo fed and working" >&2
    # Down to zero: the work ticks spend the saturation, and the tick that takes the last point
    # costs the colony one happiness and opens Bo's food request.
    if ! await_ticks 3200 40 bo_hungry; then
        info
        fail "Bo's saturation never reached 0 in the happiness phase (last read '$(bo_saturation)')"
    fi
    # Left starving (its request open) for 200 ticks: exactly one point, not one per work tick.
    ctl wait 200 >/dev/null
    info
    hungry=$(happiness_of)
    [ -n "$hungry" ] || fail "colony info does not report happiness: $COLONY_LINE"
    if [ "$HAPPINESS_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the colony must still read happiness $before/$MAX_HAPPINESS although Bo is starving"
        [ "$hungry" = "$before" ] \
            || fail "selftest: the colony lost happiness ($before -> $hungry), so the rule ran"
    else
        [ "$hungry" = "$((before - 1))" ] \
            || fail "200 ticks of a starving citizen did not cost exactly one happiness ($before -> $hungry)"
    fi
    echo "  happiness $before -> $hungry over 200 ticks with Bo starving: one point, not one per work tick" >&2
    # The meal: one bread from the colony's chest fills Bo and gives the point back.
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:bread 1 >/dev/null
    if ! await_ticks 400 40 requests_none; then
        info
        fail "Bo's bread request never cleared although the chest held a bread"
    fi
    info
    after=$(happiness_of)
    [ -n "$after" ] || fail "colony info does not report happiness: $COLONY_LINE"
    [ "$after" = "$before" ] || fail "the meal did not give the point back ($hungry -> $after, expected $before)"
    echo "  the bread left the chest and the colony reads happiness $after/$MAX_HAPPINESS again" >&2
}

# A hut's claim grows its colony (`ChunkDataHelper.buildingClaimInRange`): the hut's chunk ±
# its range square, every chunk farther than `maxColonySize` from the colony centre skipped.
# A hut's level is saved on its marker and the claim follows the level's radius
# (`AbstractBuilding.getClaimRadius`): levels 2-3 keep the generic range 1, level 4 widens it to 2.
# The guard tower's own table is the one override: range 2 at level 1, 3 from level 2 on
# (`BuildingGuardTower.java:52`), proved in game after the farmer's generic table.
# RADIUS_SELFTEST=1 expects the unchanged initial size after a hut's claim, so a port that never
# grows the claim passes the inverted leg and fails the normal one. LEVEL_SELFTEST=1 expects the
# unchanged size at level 4, so a port that never re-derives the claim from the level passes the
# inverted leg and fails the normal one. GUARDLEVEL_SELFTEST=1 expects the unchanged 96 after the
# guard tower's upgrade to level 2, so a port that never widens the guard's range passes the
# inverted leg and fails the normal one.
colony_claim_growth() {
    echo "== V: a hut's claim grows the colony, and never past the maximum =="
    stand_by_the_hall
    info
    local before
    before=$(size_chunks)
    [ "$before" = 4 ] || fail "the colony is not at its initial size: $COLONY_LINE"
    # A hut at the eastern edge of the 64-block claim: its chunk is four chunks from the hall's,
    # so its claim square reaches chunk five.
    place "$((X0 + 64))" $((FLOOR + 1)) 0 minecolonies:blockhutfarmer
    local change
    change=$(line 'has been claimed') || fail "no size-change line after the hut was placed"
    echo "  $change" >&2
    grep -q "within 1 chunks of farmer's hut" <<<"$change" \
        || fail "the size-change line does not name the building and its range: $change"
    ctl wait 20 >/dev/null
    info
    local grown
    grown=$(size_chunks)
    if [ "$RADIUS_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the colony must still read $before chunks after the hut's claim"
        [ "$grown" = "$before" ] || fail "selftest: the colony grew ($before -> $grown), so the claim ran"
        return 0
    fi
    [ "$grown" = 5 ] || fail "the hut's claim did not grow the colony to 5 chunks: $COLONY_LINE"
    echo "  the hut four chunks out grew the colony from $before to $grown chunks ($((grown * 16)) blocks)" >&2
    # Building levels: the level is saved on the hut marker and the claim is re-derived from it.
    # The generic radius is 1 at levels 1-3 and 2 at 4-5 (AbstractBuilding.java:654-666), so the
    # first two upgrades must change the level readout and NOT the colony size, and the third one
    # (level 4) must widen the claim to six chunks (96 blocks).
    say "minecolonies job assign Ada farmer"
    ctl wait 12 >/dev/null
    local level_line level want change4
    level_line=$(job_info Ada)
    level=$(job_level "$level_line")
    [ "$level" = 1 ] || fail "a fresh hut is not level 1: $level_line"
    for want in 2 3; do
        say "minecolonies building upgrade farmer"
        ctl wait 12 >/dev/null
        level_line=$(job_info Ada)
        level=$(job_level "$level_line")
        [ "$level" = "$want" ] || fail "the upgrade did not reach level $want: $level_line"
        info
        [ "$(size_chunks)" = "$grown" ] \
            || fail "a level-$want hut widened the claim, but the generic radius is 1 until level 4: $COLONY_LINE"
    done
    say "minecolonies building upgrade farmer"
    ctl wait 12 >/dev/null
    if [ "$LEVEL_SELFTEST" != 1 ]; then
        # The size-change line names the level-4 range; read it before any other chat read takes it.
        change4=$(line 'has been claimed') || fail "no size-change line after the level-4 upgrade"
        grep -q "within 2 chunks of farmer's hut" <<<"$change4" \
            || fail "the level-4 size-change line does not carry range 2: $change4"
    fi
    level_line=$(job_info Ada)
    level=$(job_level "$level_line")
    [ "$level" = 4 ] || fail "the upgrade did not reach level 4: $level_line"
    info
    local levelled
    levelled=$(size_chunks)
    if [ "$LEVEL_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the colony must still read $grown chunks at level 4"
        [ "$levelled" = "$grown" ] \
            || fail "selftest: level 4 widened the claim ($grown -> $levelled chunks), so the radius follows the level"
    else
        [ "$levelled" = 6 ] || fail "the level-4 hut did not widen the claim to 6 chunks: $COLONY_LINE"
        echo "  the level-4 hut reads $levelled chunks ($((levelled * 16)) blocks): $change4" >&2
    fi
    say "minecolonies job assign Ada unemployed"
    ctl wait 12 >/dev/null
    # The guard tower's own level table in game (`BuildingGuardTower.java:52`): range 2 at level
    # 1, 3 from level 2 on, where the generic hut reads 1 until level 4. The colony is put back to
    # its initial size first, so the level-1 read is the guard's claim alone (another building's
    # upgrade never re-derives the farmer's level-4 hut).
    say "minecolonies colony radius $before"
    ctl wait 12 >/dev/null
    info
    [ "$(size_chunks)" = "$before" ] || fail "the colony radius was not reset to $before chunks: $COLONY_LINE"
    place "$((X0 + 64))" $((FLOOR + 1)) 4 minecolonies:blockhutguardtower
    local guard_change guard_grown guard_change2 guard_levelled
    guard_change=$(line 'has been claimed') || fail "no size-change line after the guard tower was placed"
    echo "  $guard_change" >&2
    grep -q "within 2 chunks of guard tower" <<<"$guard_change" \
        || fail "the level-1 guard tower's size-change line does not carry range 2: $guard_change"
    ctl wait 20 >/dev/null
    info
    guard_grown=$(size_chunks)
    [ "$guard_grown" = 6 ] \
        || fail "the guard tower four chunks out did not claim to 6 chunks (96 blocks): $COLONY_LINE"
    echo "  the level-1 guard tower reads $guard_grown chunks ($((guard_grown * 16)) blocks)" >&2
    say "minecolonies building upgrade guardtower"
    ctl wait 12 >/dev/null
    # The claim line is read before any other chat read: `line` consumes every event it has
    # seen, so a later read would never find it (the level-4 farmer leg has the same order).
    guard_change2=$(line 'has been claimed') || fail "no size-change line after the guard tower's upgrade"
    echo "  $guard_change2" >&2
    grep -q "within 3 chunks of guard tower" <<<"$guard_change2" \
        || fail "the level-2 guard tower's size-change line does not carry range 3: $guard_change2"
    info
    guard_levelled=$(size_chunks)
    if [ "$GUARDLEVEL_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the colony must still read $guard_grown chunks at guard level 2"
        [ "$guard_levelled" = "$guard_grown" ] \
            || fail "selftest: guard level 2 widened the claim ($guard_grown -> $guard_levelled chunks), so the radius follows the level"
    else
        [ "$guard_levelled" = 7 ] \
            || fail "the level-2 guard tower did not widen the claim to 7 chunks (112 blocks): $COLONY_LINE"
        echo "  the level-2 guard tower reads $guard_levelled chunks ($((guard_levelled * 16)) blocks)" >&2
    fi
    # The maximum: the hall's chunk is force-loaded (the player has to stand at the hut, twenty
    # chunks away) and a hut twenty chunks out reaches chunk 21, which the claim skips: the
    # reading is exactly 320 blocks, never more. A rule without the cap would read 21 chunks.
    local far=$((X0 + 320))
    ctl command "execute in minecraft:the_end run forceload add $X0 0" >/dev/null
    ctl command "execute in minecraft:the_end run forceload add $((far - 3)) -2 $((far + 2)) 2" >/dev/null
    ctl wait 4 >/dev/null
    ctl command "execute in minecraft:the_end run fill $((far - 3)) $FLOOR -2 $((far + 2)) $FLOOR 2 minecraft:stone" >/dev/null
    # The block read follows the player's streamed chunks (as every `ctl block` in this harness
    # does), so the player moves onto the platform before it is verified.
    ctl command "execute in minecraft:the_end run tp @s $((far - 2)).5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl wait 20 >/dev/null
    [ "$(block_name $((far - 2)) $FLOOR 0)" = "minecraft:stone" ] \
        || fail "the far platform did not stand (got '$(block_name $((far - 2)) $FLOOR 0)')"
    place "$far" $((FLOOR + 1)) 0 minecolonies:blockhutfarmer
    ctl wait 20 >/dev/null
    info
    local capped
    capped=$(size_chunks)
    [ -n "$capped" ] || fail "colony info does not report the size: $COLONY_LINE"
    [ "$capped" -le "$MAX_COLONY_CHUNKS" ] \
        || fail "the colony passed the maximum ($capped chunks): $COLONY_LINE"
    [ "$capped" = "$MAX_COLONY_CHUNKS" ] \
        || fail "the far hut's claim did not stop at the maximum ($capped chunks): $COLONY_LINE"
    echo "  a hut twenty chunks out reads $capped chunks ($((capped * 16)) blocks): never past the maximum" >&2
    ctl command "execute in minecraft:the_end run forceload remove all" >/dev/null
    # Back to the hall: the next phase's crafting-table setup writes blocks near it, and a
    # write in a chunk the player left behind is refused ("That position is not loaded").
    stand_by_the_hall
}

# The builder's ring: the hut's eight horizontal neighbours, in the runtime's own order
# (`BUILD_RING`), so a cell read here is the cell the build step fills.
RING_OFFSETS="1,0 1,1 0,1 -1,1 -1,0 -1,-1 0,-1 1,-1"

# Every ring cell around the hut reads BLOCK.
ring_is() { # ring_is HUT_X HUT_Y HUT_Z BLOCK
    local x=$1 y=$2 z=$3 id=$4 offset dx dz got
    for offset in $RING_OFFSETS; do
        dx=${offset%,*}; dz=${offset#*,}
        got=$(block_id $((x + dx)) "$y" $((z + dz)))
        [ "$got" = "$id" ] \
            || { echo "  ring cell $((x + dx)),$y,$((z + dz)) is '$got', not $id" >&2; return 1; }
    done
}

# Every ring cell around the hut is air.
ring_absent() { # ring_absent HUT_X HUT_Y HUT_Z
    local x=$1 y=$2 z=$3 offset dx dz got
    for offset in $RING_OFFSETS; do
        dx=${offset%,*}; dz=${offset#*,}
        got=$(block_id $((x + dx)) "$y" $((z + dz)))
        [ "$got" = minecraft:air ] \
            || { echo "  ring cell $((x + dx)),$y,$((z + dz)) is '$got', not air" >&2; return 1; }
    done
}

# The ring progress and the hut level as `/minecolonies job info Hana` reads them. A quiet
# read for the wait loops (no `fail`, which a predicate must never call).
builder_progress() {
    say "minecolonies job info Hana"
    local job_line
    job_line=$(line "Hana: job") || return 1
    sed -n 's/.* \([0-9]\{1,\}\)\/8 built.*/\1/p' <<<"$job_line"
}
builder_level() {
    say "minecolonies job info Hana"
    local job_line
    job_line=$(line "Hana: job") || return 1
    sed -n 's/.*built, level \([0-9]\{1,\}\).*/\1/p' <<<"$job_line"
}
builder_reads_4() { [ "$(builder_progress)" = 4 ]; }
builder_done() { [ "$(builder_progress)" = 8 ] && [ "$(builder_level)" = 2 ]; }
hana_holds_hammer() {
    say "minecolonies job info Hana"
    local job_line
    job_line=$(line "Hana: job") || return 1
    grep -q "holding minecolonies:builder_hammer" <<<"$job_line"
}

# The builder (slice 18; its own Builder's Hut carried in slice 31): the builder raises the
# colony's standing huts from its own Builder's Hut, like every other working job. One work step takes one wall block
# of the hut's own id from the colony's chest and places it in the ring around the hut; the
# eighth block raises the hut's level, and the colony's claim follows the new level's radius
# (the guard tower: 2 chunks at level 1, 3 at level 2).
# The counterfactual runs first (an empty chest builds nothing), the half-way read is stable
# because the chest is empty again at four, and BUILDER_SELFTEST=1 expects the unbuilt read, so
# a builder that never built passes the inverted leg and fails the normal one.
builder_job() {
    echo "== W: the builder raises a hut by building its ring from the colony's chest =="
    stand_by_the_hall
    # Every other job is parked: their falling saturation could open requests during the long
    # waits, and this phase reads the builder's own lines.
    local roster name
    roster=$(roster_names)
    for name in $roster; do
        say "minecolonies job assign $name unemployed"
    done
    ctl wait 12 >/dev/null
    hire Hana 8
    # A fresh guard tower four chunks east on the arena floor is the build site: its own table
    # is the one level-1 hut whose next level widens the claim (2 -> 3 chunks).
    say "minecolonies colony radius 4"
    ctl wait 12 >/dev/null
    info
    [ "$(size_chunks)" = 4 ] || fail "the colony is not at four chunks before the build: $COLONY_LINE"
    local hut_x=$((X0 + 64)) hut_y=$((FLOOR + 1)) hut_z=10 chest_x=$((X0 + 60))
    place "$hut_x" "$hut_y" "$hut_z" minecolonies:blockhutguardtower
    block_is "$hut_x" "$hut_y" "$hut_z" minecolonies:blockhutguardtower \
        || fail "the build site did not place"
    ctl wait 20 >/dev/null
    info
    [ "$(size_chunks)" = 6 ] \
        || fail "the level-1 guard tower did not claim six chunks (96 blocks): $COLONY_LINE"
    echo "  the level-1 tower at $hut_x,$hut_z claimed $(size_chunks) chunks ($(($(size_chunks) * 16)) blocks)" >&2
    # The builder's store stands beside the site (a worker's chest search is 16 blocks; the
    # colony's first chest is 50 blocks away).
    must_setblock "$chest_x" "$hut_y" "$hut_z" minecraft:chest
    [ "$(chest_count_at "$chest_x" "$hut_y" "$hut_z" minecolonies:blockhutguardtower)" = 0 ] \
        || fail "the build site's chest is not empty"
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Hana] $((hut_x + 2)).5 $hut_y $hut_z.5" >/dev/null
    ctl wait 20 >/dev/null
    # The Builder's Hut is the builder's building (upstream's `blockhutbuilder`, *Builder's
    # Hut*): with none standing the assignment is refused by name.
    say "minecolonies job assign Hana builder"
    ctl wait 12 >/dev/null
    local without assigned job_line
    without=$(line "needs builder's hut in the colony") \
        || fail "Hana was made the builder with no Builder's Hut in the colony"
    echo "  without its hut: $without" >&2
    place "$BUILDER_X" "$BUILDER_Y" "$BUILDER_Z" minecolonies:blockhutbuilder
    block_is "$BUILDER_X" "$BUILDER_Y" "$BUILDER_Z" minecolonies:blockhutbuilder \
        || fail "the Builder's Hut did not place"
    say "minecolonies job assign Hana builder"
    ctl wait 12 >/dev/null
    assigned=$(line 'is now the colony') || fail "no assignment line for Hana as builder"
    echo "  $assigned" >&2
    grep -q "builder" <<<"$assigned" || fail "the assignment line is not the builder: $assigned"
    job_line=$(job_info Hana)
    echo "  $job_line" >&2
    grep -q "builder's hut present" <<<"$job_line" \
        || fail "job info does not see the Builder's Hut: $job_line"
    if [ "$BUILDER_HUT_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the Builder's Hut must still read missing although it stands"
        ctl wait 120 >/dev/null
        job_line=$(job_info Hana)
        grep -q "builder's hut missing" <<<"$job_line" \
            || fail "selftest: job info saw the Builder's Hut, so the inverted leg did not fail"
        echo "  selftest: the Builder's Hut reads missing" >&2
        return 0
    fi
    grep -q "0/8 built, level 1" <<<"$job_line" \
        || fail "the builder does not read 0/8 built at level 1: $job_line"
    # At Builder's Hut level 1 the builder asks for its own stone-tier hammer (the jar's
    # `com.minecolonies.coremod.info.builder.1` tool-tier table).
    expect_request "Hana needs minecolonies:builder_hammer"
    # The counterfactual: an EMPTY chest cannot build, so the ring stays empty and the level 1.
    ctl wait 200 >/dev/null
    job_line=$(job_info Hana)
    grep -q "0/8 built, level 1" <<<"$job_line" \
        || fail "the builder built with an empty chest: $job_line"
    ring_absent "$hut_x" "$hut_y" "$hut_z" || fail "a wall block appeared with an empty chest"
    echo "  with an empty chest the hut reads 0/8 built, level 1, and its ring is empty" >&2
    # The builder takes its hammer from the store beside the site before it can build.
    ctl container "$chest_x" "$hut_y" "$hut_z" minecolonies:builder_hammer 1 >/dev/null
    if ! await_ticks 600 40 hana_holds_hammer; then
        info
        fail "the builder never took its hammer from the store"
    fi
    echo "  the builder holds minecolonies:builder_hammer and can build" >&2
    # Four wall blocks: the ring's first half; the chest is empty again after them, so the
    # half-way read cannot race the fifth block.
    ctl container "$chest_x" "$hut_y" "$hut_z" minecolonies:blockhutguardtower 4 >/dev/null
    if [ "$BUILDER_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the hut must still read 0/8 built, level 1 although the builder worked"
        ctl wait 400 >/dev/null
        job_line=$(job_info Hana)
        grep -q "0/8 built, level 1" <<<"$job_line" || fail "selftest: the builder built, so it worked"
        echo "  selftest: the hut is unbuilt" >&2
        return 0
    fi
    if ! await_ticks 600 40 builder_reads_4; then
        info
        fail "the builder did not reach 4/8 built (reads '$(builder_progress)' built at level '$(builder_level)')"
    fi
    job_line=$(job_info Hana)
    echo "  $job_line" >&2
    grep -q "4/8 built, level 1" <<<"$job_line" \
        || fail "the half-built ring does not read 4/8 built at level 1: $job_line"
    echo "  half-way: job info reads 4/8 built, level 1" >&2
    # The other four: the ring completes, the level rises and the claim widens.
    ctl container "$chest_x" "$hut_y" "$hut_z" minecolonies:blockhutguardtower 4 >/dev/null
    if ! await_ticks 600 40 builder_done; then
        info
        fail "the builder did not finish the ring (reads '$(builder_progress)' built at level '$(builder_level)')"
    fi
    job_line=$(job_info Hana)
    echo "  $job_line" >&2
    grep -q "8/8 built, level 2" <<<"$job_line" \
        || fail "the finished ring does not read 8/8 built at level 2: $job_line"
    [ "$(chest_count_at "$chest_x" "$hut_y" "$hut_z" minecolonies:blockhutguardtower)" = 0 ] \
        || fail "the wall blocks are in the chest and in the ring at once"
    ring_is "$hut_x" "$hut_y" "$hut_z" minecolonies:blockhutguardtower \
        || fail "the ring is not the hut's own wall blocks"
    echo "  the eight wall blocks left the chest and the ring stands around the hut" >&2
    info
    [ "$(size_chunks)" = 7 ] \
        || fail "the level-2 guard tower did not widen the colony to seven chunks (112 blocks): $COLONY_LINE"
    echo "  the level-2 hut reads $(size_chunks) chunks ($(($(size_chunks) * 16)) blocks)" >&2
    # A rendered frame of the standing Builder's Hut in the same default e2e leg.
    if [ -n "${SHOT_DIR:-}" ]; then
        mkdir -p "$SHOT_DIR"
        ctl command "execute in minecraft:the_end run tp @s $((BUILDER_X - 6)).5 $((FLOOR + 4)) $((BUILDER_Z + 6)).5 135 25" >/dev/null
        ctl wait 10 >/dev/null
        ctl screenshot "$SHOT_DIR/minecolonies-builder-hut.png" >/dev/null \
            && echo "  screenshot: $SHOT_DIR/minecolonies-builder-hut.png" >&2 \
            || echo "  screenshot refused; no frame captured" >&2
    fi
    # Breaking the Builder's Hut takes the building with it and drops its own item (loot table).
    ctl command "execute in minecraft:the_end run tp @s $((BUILDER_X - 2)).5 $BUILDER_Y $((BUILDER_Z)).5" >/dev/null
    ctl command "gamemode survival" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:iron_axe 1" >/dev/null
    ctl wait 4 >/dev/null
    ctl select 1 >/dev/null
    ctl wait 2 >/dev/null
    local builder_broken
    builder_broken=$(ctl break "$BUILDER_X" "$BUILDER_Y" "$BUILDER_Z" --timeout 40) \
        || fail "the Builder's Hut could not be broken"
    ctl command "gamemode creative" >/dev/null
    ctl wait 10 >/dev/null
    block_is "$BUILDER_X" "$BUILDER_Y" "$BUILDER_Z" minecraft:air \
        || fail "the Builder's Hut still stands after the break"
    echo "  the Builder's Hut break dropped $(jq -c '.drops' <<<"$builder_broken")" >&2
    jq -e '.drops["minecolonies:blockhutbuilder"] == 1' <<<"$builder_broken" >/dev/null \
        || fail "the broken Builder's Hut did not drop its own item: $(jq -c '.drops' <<<"$builder_broken")"
    job_line=$(job_info Hana)
    echo "  after the break: $job_line" >&2
    grep -q "builder's hut missing" <<<"$job_line" \
        || fail "job info still sees a broken Builder's Hut: $job_line"
    echo "  the broken Builder's Hut reads missing, so the marker went with the block" >&2
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
}

# The raid (slice 19): the colony's own raider waves. The owner's command starts it; a wave is
# three raiders; each wave's fall moves the colony's record to the next, and the last wave's
# fall ends it and costs one happiness. The guard fights raiders as it fights any hostile.
# RAID_SELFTEST=1 inverts the cleared read: after the last raider the colony must still read
# `raid 3/3`, so a port that never ran the raid passes the inverted leg and fails the normal one.
# The guard's kill counter, read from `/job info Hana`, is above BEFORE: the phase's assertion
# is the counter the colony saves, not the client's view of the zombies (a raider out of the
# player's 64-block view or a stale chat line would read as a kill that never happened).
guard_counted() { # guard_counted BEFORE
    say "minecolonies job info Hana"
    local job_line count
    job_line=$(line "Hana: job") || return 1
    count=$(sed -n 's/.* \([0-9]\{1,\}\) mobs killed.*/\1/p' <<<"$job_line")
    [ -n "$count" ] && [ "$count" -gt "$1" ]
}

raid_job() {
    echo "== X: a raid marches on the colony in three waves, and its last raider costs one happiness =="
    stand_by_the_hall
    # Park every worker: an idle worker's work tick moves the same happiness the raid's end
    # moves, and the exact delta would be ambiguous. The roster is read from the drawn chat.
    local roster name before after started job_line killed
    roster=$(roster_names)
    for name in $roster; do
        say "minecolonies job assign $name unemployed" || true
    done
    ctl wait 20 >/dev/null
    info
    [ "$(raid_of)" = "no raid" ] || fail "a raid runs before the raid phase: $COLONY_LINE"
    echo "  no raid before the command: $(raid_of)" >&2
    # The raiders hit citizens as any hostile does; the scenario gives them resistance so a
    # lost citizen cannot fail this phase's later reads (an arrangement, not a port rule).
    ctl command "execute in minecraft:the_end run effect give @e[type=minecolonies:citizen] minecraft:resistance 6000 255 true" >/dev/null || true
    # Hana (the builder) takes the guard's job. Its supply chest stands beside it, not at the
    # colony's usual store: a worker takes its request from a chest within 16 blocks of itself,
    # and a guard that chases a raider out of that range would starve with its request open and
    # stop fighting. One sword and plenty of bread.
    grep -qx Hana <<<"$roster" || fail "citizen list did not name Hana: '$(tr '\n' ' ' <<<"$roster")'"
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Hana] $((X0 - 4)).5 $((FLOOR + 1)) 2.5" >/dev/null
    ctl wait 6 >/dev/null
    must_setblock "$RAID_CHEST_X" "$RAID_CHEST_Y" "$RAID_CHEST_Z" minecraft:chest
    ctl container "$RAID_CHEST_X" "$RAID_CHEST_Y" "$RAID_CHEST_Z" minecraft:iron_sword 1 >/dev/null
    ctl container "$RAID_CHEST_X" "$RAID_CHEST_Y" "$RAID_CHEST_Z" minecraft:bread 16 >/dev/null
    assign_job Hana guard guard
    if ! await_ticks 1600 40 guard_ready; then
        say "minecolonies job info Hana"
        fail "Hana never took the guard's sword from the colony's chest"
    fi
    echo "  Hana is the guard, sword in hand" >&2
    # The counterfactual: no raid runs before the command, so it is the only raider source.
    say "minecolonies colony raid"
    ctl wait 10 >/dev/null
    started=$(line 'Raid started') || fail "no raid start line"
    echo "  $started" >&2
    [ "$(zombies)" = 3 ] || fail "the raid did not spawn three raiders (found $(zombies))"
    info
    [ "$(raid_of)" = "raid 1/3" ] || fail "the raid does not read 1/3: $COLONY_LINE"
    echo "  three raiders stand and the colony reads $(raid_of)" >&2
    # One raider beside the guard: the kill is the guard's, and the colony counts it.
    info
    killed=$(mobs_killed)
    [ -n "$killed" ] || fail "colony info does not report the guard kills: $COLONY_LINE"
    ctl command "execute in minecraft:the_end run tp @e[type=minecraft:zombie,limit=1,sort=nearest] $((X0 - 4)).5 $((FLOOR + 1)) 3.5" >/dev/null
    # The guard picks the nearest hostile: the End's wandering endermen are targets too, so
    # they are removed before the exchange (an arrangement, not a port rule).
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:enderman]" >/dev/null || true
    # The guard strikes once per 40-tick work tick and walks toward its target; the raider
    # walks too. Each round puts the nearest raider on the guard's live position until one
    # falls (bounded - a guard that never strikes still fails below). No harness damage: the
    # guard has resistance this phase, so it cannot die first, and only the guard's own blow
    # is the kill the colony counts (a /damage blow would kill without a count).
    local attempt
    for attempt in $(seq 1 30); do
        await_ticks 80 20 guard_counted "$killed" && break
        # Put one raider on the guard's own position, resolved by the server. The old read took
        # the client's first citizen, which is not always the guard (measured red on run
        # 50985255047: a wounded raider stood by Hana while the read fought elsewhere).
        ctl command "execute in minecraft:the_end as @e[type=minecolonies:citizen,name=Hana] at @s run tp @e[type=minecraft:zombie,limit=1,sort=nearest] ~ ~ ~" >/dev/null || true
    done
    ctl wait 10 >/dev/null
    if ! await_ticks 200 20 guard_counted "$killed"; then
        info
        say "minecolonies job info Hana"
        echo "  Hana: $(line 'Hana: job' || true)" >&2
        echo "  zombies: $(ctl entities 64 minecraft:zombie)" >&2
        echo "  raid: $(raid_of)" >&2
        fail "the guard did not kill a raider, or the colony did not count it"
    fi
    say "minecolonies job info Hana"
    job_line=$(line "Hana: job") || fail "no /job info line for Hana"
    echo "  $job_line" >&2
    echo "  the guard killed a raider: $((killed + 1)) mobs killed" >&2
    # Park the guard too: its fed work ticks would give the happiness point back while the
    # raid's end is read.
    say "minecolonies job assign Hana unemployed"
    # The store goes too, so no queued meal can feed a parked citizen after the read (a meal
    # gives a happiness point back and would hide the raid's own).
    ctl command "execute in minecraft:the_end run setblock $RAID_CHEST_X $RAID_CHEST_Y $RAID_CHEST_Z minecraft:air" >/dev/null
    ctl wait 40 >/dev/null
    info
    before=$(happiness_of)
    [ -n "$before" ] || fail "colony info does not report happiness: $COLONY_LINE"
    # The rest of the raid: each wave cleared, the next read, and the last one ends it.
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:zombie]" >/dev/null
    if ! await_ticks 400 20 raid_moved_on 1; then
        info
        fail "the second wave did not come (reads '$(raid_of)', $(zombies) raiders)"
    fi
    # The killed raiders stay listed through their death animation; the wave's own three are
    # counted once the corpses are gone, and a wave that already cleared is not counted again.
    ctl wait 40 >/dev/null
    if ! raid_is "no raid"; then
        zombies_are 3 || fail "the second wave is not three raiders (found $(zombies))"
        echo "  the second wave: $(raid_of), three raiders" >&2
    fi
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:zombie]" >/dev/null
    if ! await_ticks 400 20 raid_moved_on 2; then
        info
        fail "the third wave did not come (reads '$(raid_of)', $(zombies) raiders)"
    fi
    ctl wait 40 >/dev/null
    if ! raid_is "no raid"; then
        zombies_are 3 || fail "the third wave is not three raiders (found $(zombies))"
        echo "  the third wave: $(raid_of), three raiders" >&2
    fi
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:zombie]" >/dev/null
    if ! await_ticks 400 20 raid_is "no raid"; then
        info
        fail "the last raider did not end the raid (reads '$(raid_of)')"
    fi
    info
    after=$(happiness_of)
    [ -n "$after" ] || fail "colony info does not report happiness: $COLONY_LINE"
    if [ "$RAID_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the colony must still read raid 3/3 although the last raider fell"
        [ "$(raid_of)" = "raid 3/3" ] || fail "selftest: the raid cleared, so it ran"
        return 0
    fi
    [ "$after" = "$((before - 1))" ] \
        || fail "the raid's end did not cost exactly one happiness ($before -> $after)"
    echo "  the raid is over and happiness fell $before -> $after: one point" >&2
}

# The request GUI (the client half of the request system): one open request is listed in a menu,
# a click on its row cancels it, and the empty menu opens with no rows.
requests_gui() {
    echo "== Y: the request GUI lists the colony's requests, and a click on a row cancels it =="
    stand_by_the_hall
    # The raid's dead raiders left loot in the colony, and the courier's pickups of it would
    # show in the readout below: the loot is cleared and its requests settle on a courier round.
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
    if ! await_ticks 400 20 requests_none; then
        fail "the colony reads a request before the GUI phase: $(requests_readout || true)"
    fi
    # Every worker is parked after the raid. Bo takes the farmer's job with no scythe in its hand
    # and none in the colony's chest: one open tool request (the rule H already proved).
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    ctl command "execute in minecraft:the_end run item replace entity @e[type=minecolonies:citizen,name=Bo] weapon.mainhand with minecraft:air" >/dev/null
    ctl wait 4 >/dev/null
    assign_job Bo farmer "Bo is now"
    expect_request "Bo needs minecolonies:scythe"
    # The GUI: the same readout's data laid out in a menu.
    say "minecolonies requests open"
    local menu title slot left after rows
    menu=$(requests_menu) || fail "the requests menu did not open"
    title=$(jq -r '[.title[]?.text] | join("")' <<<"$menu")
    [ "$title" = "Requests" ] || fail "the requests menu's title reads '$title': $menu"
    echo "  the menu title reads Requests" >&2
    slot=$(jq -r '[.slots[] | select(.slot >= 300 and .item == "minecolonies:scythe")][0].slot // empty' <<<"$menu")
    [ -n "$slot" ] || fail "the requests menu shows no scythe row: $menu"
    echo "  slot $slot holds minecolonies:scythe" >&2
    if [ -n "${SHOT_DIR:-}" ]; then
        mkdir -p "$SHOT_DIR"
        ctl screenshot "$SHOT_DIR/minecolonies-requests-menu.png" >/dev/null \
            && echo "  screenshot: $SHOT_DIR/minecolonies-requests-menu.png" >&2 \
            || echo "  screenshot refused; no frame captured" >&2
    fi
    # One click on the row cancels that request.
    ctl click-slot "$slot"
    ctl wait 10 >/dev/null
    menu=$(ctl screen) || fail "the menu closed before the click's read"
    left=$(menu_item "$menu" "$slot")
    if [ "$REQUESTS_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the row must still hold minecolonies:scythe although it was clicked"
        [ "$left" = "minecolonies:scythe" ] || fail "selftest: the row left the menu, so the click was handled"
        return 0
    fi
    [ -z "$left" ] || fail "the clicked row still holds $left: the request was not cancelled"
    after=$(requests_readout) || fail "no /minecolonies requests reply after the click"
    echo "  after the click: $after" >&2
    grep -q 'requests: none' <<<"$after" || fail "the cancelled request is still open: $after"
    # With no requests the same command opens the same menu, with no request rows.
    say "minecolonies requests open"
    menu=$(requests_menu) || fail "the empty requests menu did not open"
    title=$(jq -r '[.title[]?.text] | join("")' <<<"$menu")
    [ "$title" = "Requests" ] || fail "the empty menu's title reads '$title': $menu"
    rows=$(menu_rows "$menu")
    [ "$rows" = 0 ] || fail "the empty requests menu shows $rows request rows: $menu"
    echo "  with no requests the menu opens with no request rows" >&2
    ctl close >/dev/null 2>&1 || true
    ctl wait 4 >/dev/null
}

# The citizen's own request window: the colony's request record filtered to one citizen, and a
# click on its row cancels it. Y already proved the colony window and left Bo's request
# cancelled; re-assigning Bo's job is the port's own "the cause is gone" path that forgets the
# cancellation (`Colony::settle`), so the scythe request reopens.
citizen_request_window() {
    echo "== AA: the citizen's own request window lists that citizen's request, and a click cancels it =="
    stand_by_the_hall
    # Raid loot would be pickup rows in the record; clear it before the one-request read.
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
    ctl wait 10 >/dev/null
    assign_job Bo farmer "Bo is now the colony's farmer"
    expect_request "Bo needs minecolonies:scythe"
    # The citizen's window: the same menu surface, opened for one citizen.
    say "minecolonies citizen open Bo"
    local menu title slot left rows after attempt
    # The client switches to the container screen a tick or two before the contents arrive, so
    # the row is read with a short retry; a window that never fills still fails below.
    for attempt in $(seq 1 20); do
        menu=$(requests_menu) || fail "the citizen's request window did not open"
        title=$(jq -r '[.title[]?.text] | join("")' <<<"$menu")
        [ "$title" = "Requests" ] || fail "the citizen window's title reads '$title': $menu"
        slot=$(jq -r '[.slots[] | select(.slot >= 300 and .item == "minecolonies:scythe")][0].slot // empty' <<<"$menu")
        [ -n "$slot" ] && break
        ctl wait 2 >/dev/null
    done
    if [ -z "$slot" ]; then
        # The mod's own feedback (a refusal, an unknown citizen) is in the chat: keep it in the log.
        ctl messages 40 | jq -r '.chat[]' >&2 || true
        fail "the citizen window shows no scythe row: $menu"
    fi
    echo "  the citizen window's title reads Requests" >&2
    rows=$(menu_rows "$menu")
    [ "$rows" = 1 ] || fail "the citizen window shows $rows request rows, not one: $menu"
    echo "  slot $slot holds minecolonies:scythe" >&2
    if [ -n "${SHOT_DIR:-}" ]; then
        mkdir -p "$SHOT_DIR"
        ctl screenshot "$SHOT_DIR/minecolonies-citizen-requests.png" >/dev/null \
            && echo "  screenshot: $SHOT_DIR/minecolonies-citizen-requests.png" >&2 \
            || echo "  screenshot refused; no frame captured" >&2
    fi
    ctl click-slot "$slot"
    ctl wait 10 >/dev/null
    menu=$(ctl screen) || fail "the citizen window closed before the click's read"
    left=$(menu_item "$menu" "$slot")
    if [ "$CITIZEN_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the row must still hold minecolonies:scythe although it was clicked"
        [ "$left" = "minecolonies:scythe" ] || fail "selftest: the row left the window, so the click was handled"
        return 0
    fi
    [ -z "$left" ] || fail "the clicked row still holds $left: the request was not cancelled"
    after=$(requests_readout) || fail "no /minecolonies requests reply after the click"
    echo "  after the click: $after" >&2
    grep -q 'requests: none' <<<"$after" || fail "the cancelled request is still open: $after"
    # The same citizen with no request: the same command opens the same titled menu, no rows.
    say "minecolonies citizen open Bo"
    menu=$(requests_menu) || fail "the empty citizen window did not open"
    title=$(jq -r '[.title[]?.text] | join("")' <<<"$menu")
    [ "$title" = "Requests" ] || fail "the empty citizen window's title reads '$title': $menu"
    rows=$(menu_rows "$menu")
    [ "$rows" = 0 ] || fail "the empty citizen window shows $rows request rows: $menu"
    echo "  with no request the citizen window opens with no request rows" >&2
    ctl close >/dev/null 2>&1 || true
    ctl wait 4 >/dev/null
}

# The crafting request (slice 22): a tool the colony cannot hand out becomes a request its
# crafter fills from the store's ingredients, and the courier delivers the made tool to the
# citizen's hand. CRAFTING_SELFTEST=1 inverts the final read (the request must still be open
# although the sawmill had the ingredients), so a port that never crafted passes the inverted
# leg and fails the normal one.
crafting_request() {
    echo "== AB: a missing tool becomes a crafting request the sawmill fills from the store =="
    stand_by_the_hall
    # Raid loot would be pickup rows in the record; clear it before the one-request reads.
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
    ctl wait 10 >/dev/null
    # The colony's chest is emptied, then holds the scythe's carried recipe ONE INGREDIENT
    # SHORT: two sticks and one iron ingot (`data/minecolonies/recipe/scythe.json` takes two of
    # each), plus bread so a working carpenter cannot starve mid-phase.
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:stick 2 >/dev/null
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:iron_ingot 1 >/dev/null
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:bread 4 >/dev/null
    # Bo takes the farmer's job with an empty hand: the colony records the request.
    ctl command "execute in minecraft:the_end run item replace entity @e[type=minecolonies:citizen,name=Bo] weapon.mainhand with minecraft:air" >/dev/null
    ctl wait 4 >/dev/null
    assign_job Bo farmer "Bo is now"
    expect_request "Bo needs minecolonies:scythe"
    # The sawmill's carpenter is the resolver. With the store one ingredient short it works but
    # cannot make the scythe, so the request stays and no scythe appears (the differential).
    say "minecolonies job assign Fay sawmill"
    ctl wait 12 >/dev/null
    line "is now the colony" >/dev/null || fail "Fay was not made the sawmill's carpenter"
    ctl wait 200 >/dev/null
    [ "$(chest_count minecolonies:scythe)" = 0 ] || fail "a scythe was made from a store one ingredient short"
    [ "$(chest_count minecraft:iron_ingot)" = 1 ] || fail "the short store's ingot was consumed"
    expect_request "Bo needs minecolonies:scythe"
    echo "  one ingredient short: the request stays and no scythe appears" >&2
    # The frame: the citizen's window while the crafting request is pending (same default leg).
    say "minecolonies citizen open Bo"
    local menu
    menu=$(requests_menu) || fail "the citizen window did not open for the crafting request"
    if [ -n "${SHOT_DIR:-}" ]; then
        mkdir -p "$SHOT_DIR"
        ctl screenshot "$SHOT_DIR/minecolonies-crafting-request.png" >/dev/null \
            && echo "  screenshot: $SHOT_DIR/minecolonies-crafting-request.png" >&2 \
            || echo "  screenshot refused; no frame captured" >&2
    fi
    ctl close >/dev/null 2>&1 || true
    ctl wait 4 >/dev/null
    # The second ingot: the carpenter can now run the scythe's carried recipe.
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:iron_ingot 1 >/dev/null
    if [ "$CRAFTING_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) Bo must still hold nothing and the request must stay although the sawmill has the ingredients"
        ctl wait 200 >/dev/null
        say "minecolonies job info Bo"
        local job_line
        job_line=$(line "Bo: job") || fail "no /job info line for Bo"
        grep -q "holding nothing" <<<"$job_line" || fail "selftest: Bo holds the scythe, so the crafting request was resolved"
        expect_request "Bo needs minecolonies:scythe"
        return 0
    fi
    if ! await_ticks 600 40 bo_holds_scythe; then
        info
        say "minecolonies job info Bo"
        ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" | jq -c '[.slots[]? | select(. != null)]' >&2 || true
        fail "the sawmill never put the crafted scythe in Bo's hand"
    fi
    echo "  the sawmill crafted the scythe from the store, and the courier put it in Bo's hand" >&2
    expect_holding Bo minecolonies:scythe
    # The ingredients were consumed by the craft, and the request is gone.
    [ "$(chest_count minecraft:iron_ingot)" = 0 ] || fail "the scythe's ingots were not consumed"
    [ "$(chest_count minecraft:stick)" = 0 ] || fail "the scythe's sticks were not consumed"
    # Park the carpenter so its falling saturation cannot add a food row to the final read.
    say "minecolonies job assign Fay unemployed"
    ctl wait 12 >/dev/null
    local after
    after=$(requests_readout) || fail "no /minecolonies requests reply after the delivery"
    echo "  after the delivery: $after" >&2
    grep -q 'requests: none' <<<"$after" || fail "the request did not clear after the delivery: $after"
}

# The pickup family: a dropped item inside the colony is a pickup request, and the colony's
# courier takes it into the colony's chest; one dropped outside the colony is left on the ground
# and opens no request (the differential).
pickup_job() {
    echo "== Z: a dropped item inside the colony is a pickup request the courier fills =="
    stand_by_the_hall
    # Earlier phases can leave dropped items in the colony (the raid's killed raiders drop
    # their loot): they would be pickups too, so the arena is cleared before the phase's own.
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
    ctl wait 20 >/dev/null
    # Every worker is parked and the record reconciled, so the one request the phase reads is the
    # pickup's and no citizen's tool or meal request can hide in the count.
    local roster name
    roster=$(roster_names)
    for name in $roster; do
        say "minecolonies job assign $name unemployed" || true
    done
    ctl wait 20 >/dev/null
    if ! await_ticks 200 20 requests_none; then
        fail "the colony has a request before the pickup: $(requests_readout || true)"
    fi
    # The colony's store, emptied: the courier's destination starts empty, so the ingot it
    # carries is the only one it can hold.
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    # The old store's contents drop where it stood (the raid's loot can include an apple):
    # the courier would turn them into pickup requests. Clear them before the fresh chest,
    # and let one courier round settle any row the gap may have opened.
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    ctl wait 40 >/dev/null
    if ! await_ticks 200 20 requests_none; then
        fail "the colony has a request before the pickup: $(requests_readout || true)"
    fi
    ctl wait 4 >/dev/null
    [ "$(chest_count minecraft:iron_ingot)" = 0 ] || fail "the colony chest holds an ingot before the pickup"
    # A dropped ingot inside the colony, away from the player (who would pick it up). Its
    # pickup delay is vanilla's, and is what lets the request be read while the courier waits;
    # the phase clears it when the take is asserted.
    local PX=$((X0 + 6)) PY=$((FLOOR + 1)) PZ=4
    ctl command "execute in minecraft:the_end run summon minecraft:item $PX.5 $PY $PZ.5 {Item:{id:\"minecraft:iron_ingot\",count:1},PickupDelay:200s}" >/dev/null
    ctl wait 4 >/dev/null
    if ! await_ticks 400 10 pickup_requested; then
        local reading
        reading=$(requests_readout || true)
        fail "no pickup request was opened for the dropped ingot (reads '$reading')"
    fi
    echo "  1 request: pickup minecraft:iron_ingot" >&2
    # The pickup delay is over: the courier may take it.
    ctl command "execute in minecraft:the_end run data modify entity @e[type=minecraft:item,nbt={Item:{id:\"minecraft:iron_ingot\"}},limit=1,sort=nearest] PickupDelay set value 0s" >/dev/null
    if [ "$PICKUP_SELFTEST" = 1 ]; then
        ctl wait 120 >/dev/null
        echo "$(selftest_marker) the chest must still be empty although the courier could take the ingot"
        [ "$(chest_count minecraft:iron_ingot)" = 0 ] \
            || fail "selftest: the colony chest holds the ingot, so the courier took it"
        return 0
    fi
    if ! await_ticks 400 20 chest_has_ingot; then
        fail "the courier never carried the dropped ingot into the colony chest"
    fi
    echo "  the courier carried it into the colony chest" >&2
    # The take is flushed at the level's end and its row is settled on the next courier round
    # (40 ticks), so the read waits one round out rather than racing the boundary; a request
    # that never clears still fails here.
    if ! await_ticks 400 20 requests_none; then
        fail "the pickup request is still open after the chest took the ingot: $(requests_readout || true)"
    fi
    # The differential: an ingot dropped outside the colony opens no request and stays.
    ctl command "execute in minecraft:the_end run summon minecraft:item $FAR.5 $PY $PZ.5 {Item:{id:\"minecraft:iron_ingot\",count:1},PickupDelay:0s}" >/dev/null
    ctl wait 120 >/dev/null
    requests_none || fail "an item dropped outside the colony opened a request"
    # `ctl entities` is the client's view and does not track an entity 200 blocks away, so the
    # ground is read by the server's own selector.
    ctl command "execute in minecraft:the_end if entity @e[type=minecraft:item,x=$((FAR - 10)),y=$((FLOOR - 10)),z=-10,dx=40,dy=30,dz=30] run say the far ingot stands" >/dev/null
    line 'the far ingot stands' >/dev/null || fail "the ingot outside the colony was not left on the ground"
    echo "  the ingot outside the colony is still on the ground and opened no request" >&2
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
    ctl wait 4 >/dev/null
}

# The Courier's Hut (slice 24): breaking it takes the building with it, so the same `job info`
# command that read "present" reads "missing", and the block drops its own item (loot table).
courier_hut_gone() {
    ctl command "execute in minecraft:the_end run tp @s $((COURIER_X - 2)).5 $((FLOOR + 1)) $((COURIER_Z)).5" >/dev/null
    ctl command "gamemode survival" >/dev/null
    ctl command "item replace entity @s hotbar.0 with minecraft:iron_axe 1" >/dev/null
    ctl wait 4 >/dev/null
    ctl select 1 >/dev/null
    ctl wait 2 >/dev/null
    local broken
    broken=$(ctl break "$COURIER_X" "$COURIER_Y" "$COURIER_Z" --timeout 40) \
        || fail "the Courier's Hut could not be broken"
    ctl command "gamemode creative" >/dev/null
    ctl wait 10 >/dev/null
    block_is "$COURIER_X" "$COURIER_Y" "$COURIER_Z" minecraft:air \
        || fail "the Courier's Hut still stands after the break"
    echo "  the break dropped $(jq -c '.drops' <<<"$broken")" >&2
    jq -e '.drops["minecolonies:blockhutdeliveryman"] == 1' <<<"$broken" >/dev/null \
        || fail "the broken Courier's Hut did not drop its own item (loot table): $(jq -c '.drops' <<<"$broken")"
    say "minecolonies job info Eli"
    local job_line
    job_line=$(line "Eli: job") || fail "no /job info line for Eli after the break"
    echo "  after the break: $job_line" >&2
    grep -q "courier's hut missing" <<<"$job_line" \
        || fail "job info still sees a broken Courier's Hut: $job_line"
    echo "  the broken Courier's Hut reads missing, so the marker went with the block" >&2
    # The dropped item would be a pickup request on the next courier round: the drop is already
    # recorded above, so clear it instead of leaving a stray request.
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
}

# The delivery family (slice 23): a worker whose colony chest stands outside its own 16-block
# search cannot fetch its tool, so its request is a delivery the colony's courier
# (deliveryman) carries from the chest to the citizen. DELIVERY_SELFTEST=1 inverts the final
# read (after the courier had the time to walk, the scythe must still be in the chest and the
# request still open), so a port that never delivered passes the inverted leg and fails the
# normal one.
delivery_job() {
    echo "== AC: a request outside the worker's reach is carried to it by the colony's courier =="
    stand_by_the_hall
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
    ctl wait 20 >/dev/null
    # Every worker is parked and the record reconciled, so the one request the phase reads is
    # Bo's delivery and no citizen's tool or meal request can hide in the count.
    local roster name
    roster=$(roster_names)
    for name in $roster; do
        say "minecolonies job assign $name unemployed" || true
    done
    ctl wait 20 >/dev/null
    if ! await_ticks 200 20 requests_none; then
        fail "the colony has a request before the delivery: $(requests_readout || true)"
    fi
    # One scythe in the colony's chest, and Bo 24 blocks from it: farther than a worker's
    # 16-block store search, so Bo cannot take it itself. The bread is the phase's margin: a
    # citizen that starves while the delivery is pending eats instead of opening a food row
    # that would muddy the one-request reads.
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecolonies:scythe 1 >/dev/null
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:bread 8 >/dev/null
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Bo] $((CHEST_X + 24)).5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl command "execute in minecraft:the_end run item replace entity @e[type=minecolonies:citizen,name=Bo] weapon.mainhand with minecraft:air" >/dev/null
    ctl wait 20 >/dev/null
    assign_job Bo farmer "Bo is now"
    expect_request "Bo needs minecolonies:scythe"
    # The counterfactual: no courier is employed, so nothing carries the scythe and the
    # request stays open (a port that delivered without one fails here).
    ctl wait 400 >/dev/null
    [ "$(chest_count minecolonies:scythe)" = 1 ] \
        || fail "the scythe left the chest with no courier employed"
    expect_request "Bo needs minecolonies:scythe"
    echo "  with no courier the scythe stays in the chest and the request stays open" >&2
    # The Courier's Hut is the courier's building (upstream's JobDeliveryman has its
    # BuildingDeliveryman): with none in the colony the assignment is refused by name.
    say "minecolonies job assign Eli deliveryman"
    ctl wait 12 >/dev/null
    local without
    without=$(line "needs courier's hut in the colony") \
        || fail "Eli was made the courier with no Courier's Hut in the colony"
    echo "  without its hut: $without" >&2
    place "$COURIER_X" "$COURIER_Y" "$COURIER_Z" minecolonies:blockhutdeliveryman
    block_is "$COURIER_X" "$COURIER_Y" "$COURIER_Z" minecolonies:blockhutdeliveryman \
        || fail "the Courier's Hut did not place"
    # The courier: an existing citizen takes the deliveryman job now that its hut stands, and is
    # put within its own store search of the chest; Bo is 16 blocks from it there. The line says
    # "courier" (the job's label), so it is read directly, not via `assign_job`.
    say "minecolonies job assign Eli deliveryman"
    ctl wait 12 >/dev/null
    line "Eli is now the colony's courier" >/dev/null || fail "Eli was not made the courier"
    local job_line
    say "minecolonies job info Eli"
    job_line=$(line "Eli: job") || fail "no /job info line for Eli"
    echo "  $job_line" >&2
    grep -q "courier's hut present" <<<"$job_line" \
        || fail "job info does not see the Courier's Hut: $job_line"
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Eli] $((CHEST_X + 8)).5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl wait 20 >/dev/null
    if [ "$DELIVERY_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) Bo must still hold nothing and the scythe must still be in the chest although the courier stands by it"
        ctl wait 2400 >/dev/null
        [ "$(chest_count minecolonies:scythe)" = 1 ] \
            || fail "selftest: the courier delivered the scythe"
        expect_request "Bo needs minecolonies:scythe"
        courier_hut_gone
        return 0
    fi
    if ! await_ticks 3000 40 bo_holds_scythe; then
        info
        say "minecolonies job info Bo"
        ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" | jq -c '[.slots[]? | select(. != null)]' >&2 || true
        fail "the courier never carried the scythe to Bo"
    fi
    expect_holding Bo minecolonies:scythe
    [ "$(chest_count minecolonies:scythe)" = 0 ] \
        || fail "the scythe is in Bo's hand and in the chest at the same time"
    if ! await_ticks 1200 40 requests_none; then
        fail "the delivery request is still open after the scythe arrived: $(requests_readout || true)"
    fi
    echo "  the courier carried the scythe from the chest to Bo's hand and the request cleared" >&2
    courier_hut_gone
}

# The Warehouse as the courier's second source (slice 25): with the colony's chest empty and the
# Warehouse holding one scythe, Bo's delivery request is served from the Warehouse; with the
# Warehouse empty too the request stays open. WAREHOUSE_SELFTEST=1 inverts the take (after the
# courier had the time to walk, the scythe must still be in the Warehouse and the request open),
# so a port that never takes from the Warehouse passes the inverted leg and fails the normal one.
warehouse_job() {
    echo "== AD: the Warehouse is the courier's second source =="
    stand_by_the_hall
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
    ctl wait 20 >/dev/null
    # Every worker is parked and the record reconciled (AC's arrangement), so the one request this
    # phase reads is Bo's delivery.
    local roster name job_line reading
    roster=$(roster_names)
    for name in $roster; do
        say "minecolonies job assign $name unemployed" || true
    done
    ctl wait 20 >/dev/null
    if ! await_ticks 200 20 requests_none; then
        fail "the colony has a request before the warehouse phase: $(requests_readout || true)"
    fi
    # The two buildings: the Courier's Hut again (AC broke it) and the Warehouse, both inside the
    # colony.
    place "$COURIER_X" "$COURIER_Y" "$COURIER_Z" minecolonies:blockhutdeliveryman
    place "$WAREHOUSE_X" "$WAREHOUSE_Y" "$WAREHOUSE_Z" minecolonies:blockhutwarehouse
    block_is "$WAREHOUSE_X" "$WAREHOUSE_Y" "$WAREHOUSE_Z" minecolonies:blockhutwarehouse \
        || fail "the Warehouse did not place"
    say "minecolonies job assign Eli deliveryman"
    ctl wait 12 >/dev/null
    line "Eli is now the colony's courier" >/dev/null || fail "Eli was not made the courier"
    job_line=$(job_info Eli)
    grep -q "courier's hut present" <<<"$job_line" \
        || fail "job info does not see the Courier's Hut: $job_line"
    echo "  $job_line" >&2
    # Eli's margin: a courier spends one saturation per work tick and can no longer eat from
    # the store by itself (its own request is another courier's delivery), so it is topped up
    # as a worker. Bread sits in the chest until its meal has landed, then the chest is
    # emptied: the Warehouse is the only source this phase asserts.
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:bread 8 >/dev/null
    store_feed Eli
    say "minecolonies job assign Eli deliveryman"
    ctl wait 12 >/dev/null
    line "Eli is now the colony's courier" >/dev/null || fail "Eli was not made the courier again"
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    ctl wait 4 >/dev/null
    [ "$(chest_count minecraft:bread)" = 0 ] || fail "the colony's chest is not empty"
    # Bo: the farmer 24 blocks from the chest (outside its own 16-block store search) with no
    # scythe in hand, so its need is a delivery the courier carries. Eli is put by the chest, 16
    # blocks from Bo: it delivered to Bo in AC and stood beside it, and a courier already in reach
    # would take the scythe the moment it appears, before the reads below.
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Bo] $((CHEST_X + 24)).5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Eli] $((CHEST_X + 8)).5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl command "execute in minecraft:the_end run item replace entity @e[type=minecolonies:citizen,name=Bo] weapon.mainhand with minecraft:air" >/dev/null
    ctl wait 20 >/dev/null
    assign_job Bo farmer "Bo is now"
    ctl wait 60 >/dev/null
    expect_request "Bo needs minecolonies:scythe"
    # The Warehouse holds one scythe and the chest none: the request is served from there.
    # `/item` writes the slot: a mod container's slots grow to its container's count when first
    # used, and `ctl container` only reads them (a fresh mod block entity has no slots yet).
    ctl command "execute in minecraft:the_end run item replace block $WAREHOUSE_X $WAREHOUSE_Y $WAREHOUSE_Z container.0 with minecolonies:scythe 1" >/dev/null
    ctl wait 4 >/dev/null
    [ "$(warehouse_count minecolonies:scythe)" = 1 ] || fail "the Warehouse did not take the scythe"
    reading=$(requests_readout) || fail "no /minecolonies requests reply"
    echo "  $reading" >&2
    [ "$reading" = "1 request: Bo needs minecolonies:scythe" ] \
        || fail "the colony's one request is not Bo's scythe delivery: $reading"
    if [ "$WAREHOUSE_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the scythe must still be in the Warehouse and Bo's request open although the courier had the time to walk"
        ctl wait 2400 >/dev/null
        [ "$(warehouse_count minecolonies:scythe)" = 1 ] \
            || fail "selftest: the courier took the scythe from the Warehouse"
        expect_request "Bo needs minecolonies:scythe"
        return 0
    fi
    if ! await_ticks 3000 40 bo_holds_scythe; then
        info
        say "minecolonies job info Bo"
        ctl container "$WAREHOUSE_X" "$WAREHOUSE_Y" "$WAREHOUSE_Z" | jq -c '[.slots[]? | select(. != null)]' >&2 || true
        fail "the courier never took the scythe from the Warehouse"
    fi
    expect_holding Bo minecolonies:scythe
    [ "$(warehouse_count minecolonies:scythe)" = 0 ] \
        || fail "the scythe is in Bo's hand and in the Warehouse at the same time"
    if ! await_ticks 1200 40 requests_none; then
        fail "the delivery request is still open after the scythe arrived: $(requests_readout || true)"
    fi
    echo "  the courier took the scythe from the Warehouse and the request cleared" >&2
    # The counterfactual: the Warehouse is empty again (its scythe is in Bo's hand) and the chest
    # holds none, so the courier has nothing to carry and the same request stays open.
    ctl command "execute in minecraft:the_end run item replace entity @e[type=minecolonies:citizen,name=Bo] weapon.mainhand with minecraft:air" >/dev/null
    ctl wait 60 >/dev/null
    [ "$(warehouse_count minecolonies:scythe)" = 0 ] || fail "the Warehouse still holds a scythe"
    expect_request "Bo needs minecolonies:scythe"
    ctl wait 400 >/dev/null
    expect_request "Bo needs minecolonies:scythe"
    if bo_holds_scythe; then
        fail "Bo holds a scythe that no store had"
    fi
    job_line=$(job_info Eli)
    grep -q "courier's hut present" <<<"$job_line" \
        || fail "the Courier's Hut went missing during the phase: $job_line"
    echo "  with the Warehouse emptied the request stays open over 400 ticks" >&2
}

# The Eat branch of the delivery family (slice 26): a hungry worker's meal request is a
# delivery the courier carries, and the citizen EATS it (its saturation is restored) instead of
# being handed it. Bo the farmer holds its scythe, is driven to saturation 0 and stands 24 blocks
# from the colony's chest, which holds bread: `/minecolonies requests` reads
# `1 request: Bo needs minecraft:bread`. With no courier employed the bread stays and Bo stays
# hungry; with the courier employed Bo reads a non-zero saturation and no request. EAT_SELFTEST=1
# inverts the fed read (after the courier had the time to walk, Bo must still read
# `saturation 0/60 (hungry)` and the request stay open), so a port that never eats a delivered
# meal passes the inverted leg and fails the normal one.
eat_job() {
    echo "== AE: the courier delivers a meal and the citizen eats it =="
    stand_by_the_hall
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
    ctl wait 20 >/dev/null
    # Every worker is parked and the record reconciled (AC's arrangement), so the one request
    # this phase reads is Bo's meal delivery.
    local roster name reading job_line sat
    roster=$(roster_names)
    for name in $roster; do
        say "minecolonies job assign $name unemployed" || true
    done
    ctl wait 20 >/dev/null
    if ! await_ticks 200 20 requests_none; then
        fail "the colony has a request before the meal phase: $(requests_readout || true)"
    fi
    # Four bread in the colony's chest: Bo's meal and the courier's own margin (a hungry courier
    # would open a second row). Bo is 24 blocks from it, farther than a worker's 16-block store
    # search, so the bread is a delivery Bo cannot serve itself.
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:bread 4 >/dev/null
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Bo] $((CHEST_X + 24)).5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl command "execute in minecraft:the_end run item replace entity @e[type=minecolonies:citizen,name=Bo] weapon.mainhand with minecolonies:scythe 1" >/dev/null
    ctl wait 20 >/dev/null
    assign_job Bo farmer "Bo is now"
    # Down to zero, where the work stops and the colony is asked for food.
    if ! await_ticks 3400 40 bo_hungry; then
        info
        fail "Bo's saturation never reached 0 (last read '$(bo_saturation)')"
    fi
    reading=$(requests_readout) || fail "no /minecolonies requests reply"
    echo "  $reading" >&2
    [ "$reading" = "1 request: Bo needs minecraft:bread" ] \
        || fail "the colony's one request is not Bo's bread delivery: $reading"
    # The counterfactual: no courier employed, so nothing carries the bread and the hungry
    # citizen stays hungry (a port that fed it without one fails here).
    ctl wait 400 >/dev/null
    [ "$(chest_count minecraft:bread)" -ge 1 ] || fail "the bread left the chest with no courier employed"
    sat=$(bo_saturation)
    [ "$sat" = 0 ] || fail "Bo reads saturation $sat with no courier employed, not 0/$FULL_SATURATION (hungry)"
    expect_request "Bo needs minecraft:bread"
    echo "  with no courier the bread stays in the chest, Bo stays hungry and the request stays open" >&2
    # The courier: an existing citizen takes the deliveryman job (the Courier's Hut stands from
    # AD). It is topped up first: a courier no longer eats from the store by itself, and a
    # hungry Eli would never walk.
    store_feed Eli
    say "minecolonies job assign Eli deliveryman"
    ctl wait 12 >/dev/null
    line "Eli is now the colony's courier" >/dev/null || fail "Eli was not made the courier"
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Eli] $((CHEST_X + 8)).5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl wait 20 >/dev/null
    if [ "$EAT_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) Bo must still read 'saturation 0/$FULL_SATURATION (hungry)' and the request stay open although the courier had the time to walk"
        ctl wait 2400 >/dev/null
        job_line=$(job_info Bo)
        grep -q "saturation 0/$FULL_SATURATION (hungry)" <<<"$job_line" \
            || fail "selftest: Bo was fed by the delivered meal"
        expect_request "Bo needs minecraft:bread"
        return 0
    fi
    if ! await_ticks 3000 40 bo_fed; then
        info
        say "minecolonies job info Bo"
        ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" | jq -c '[.slots[]? | select(. != null)]' >&2 || true
        fail "the courier never fed Bo the delivered bread"
    fi
    expect_satiated Bo
    if ! await_ticks 1200 40 requests_none; then
        fail "Bo's meal request is still open after the bread arrived: $(requests_readout || true)"
    fi
    echo "  the courier carried the bread to Bo, Bo ate it and the request cleared" >&2
}

# The courier's own hunger (slice 27): a courier can never serve itself (`delivery_request`
# skips its own row), so its meal request is a delivery only the colony's OTHER courier carries.
# Bo takes the deliveryman job and is driven to saturation 0 with bread in the colony's chest;
# with no second courier the request stays open; Eli takes deliveryman too and feeds Bo.
# OWN_SELFTEST=1 inverts the fed read (after Eli had the time to walk, Bo must still be hungry).
own_hunger_job() {
    echo "== AF: the courier's own hunger is served by the colony's other courier =="
    stand_by_the_hall
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
    ctl wait 20 >/dev/null
    # Every worker is parked and the record reconciled (AC's arrangement), so the one request
    # this phase reads is Bo's own meal.
    local roster name reading job_line sat
    roster=$(roster_names)
    for name in $roster; do
        say "minecolonies job assign $name unemployed" || true
    done
    ctl wait 20 >/dev/null
    if ! await_ticks 200 20 requests_none; then
        fail "the colony has a request before the courier's own hunger phase: $(requests_readout || true)"
    fi
    # Eight bread in the colony's chest: Bo's meal, Eli's top-up and the margin.
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:bread 8 >/dev/null
    # Eli is topped up BEFORE it takes the courier job: a courier no longer serves itself, so a
    # hungry Eli could never eat and would never walk to Bo.
    store_feed Eli
    # Bo: the courier, 24 blocks from the chest and empty-handed, driven to zero.
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Bo] $((CHEST_X + 24)).5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl command "execute in minecraft:the_end run item replace entity @e[type=minecolonies:citizen,name=Bo] weapon.mainhand with minecraft:air" >/dev/null
    ctl wait 20 >/dev/null
    say "minecolonies job assign Bo deliveryman"
    ctl wait 12 >/dev/null
    line "Bo is now the colony's courier" >/dev/null || fail "Bo was not made the courier"
    if ! await_ticks 3400 40 bo_hungry; then
        info
        fail "Bo's saturation never reached 0 as the courier (last read '$(bo_saturation)')"
    fi
    reading=$(requests_readout) || fail "no /minecolonies requests reply"
    echo "  $reading" >&2
    [ "$reading" = "1 request: Bo needs minecraft:bread" ] \
        || fail "the colony's one request is not Bo's bread delivery: $reading"
    # The counterfactual: no second courier, so nobody carries Bo's meal and Bo stays hungry.
    ctl wait 400 >/dev/null
    [ "$(chest_count minecraft:bread)" -ge 1 ] || fail "the bread left the chest with no second courier"
    sat=$(bo_saturation)
    [ "$sat" = 0 ] || fail "Bo reads saturation $sat with no second courier, not 0/$FULL_SATURATION (hungry)"
    expect_request "Bo needs minecraft:bread"
    echo "  with no second courier Bo stays hungry and the request stays open" >&2
    # The other courier: Eli takes deliveryman (the Courier's Hut stands) and is put by the chest,
    # so its walk to Bo is part of the leg.
    say "minecolonies job assign Eli deliveryman"
    ctl wait 12 >/dev/null
    line "Eli is now the colony's courier" >/dev/null || fail "Eli was not made the courier"
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Eli] $((CHEST_X + 8)).5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl wait 20 >/dev/null
    job_line=$(job_info Eli)
    grep -q "courier's hut present" <<<"$job_line" \
        || fail "job info does not see the Courier's Hut: $job_line"
    if [ "$OWN_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) Bo must still read 'saturation 0/$FULL_SATURATION (hungry)' and the request stay open although the other courier had the time to walk"
        ctl wait 2400 >/dev/null
        job_line=$(job_info Bo)
        grep -q "saturation 0/$FULL_SATURATION (hungry)" <<<"$job_line" \
            || fail "selftest: Bo was fed by the other courier"
        expect_request "Bo needs minecraft:bread"
        return 0
    fi
    if ! await_ticks 3000 40 bo_fed; then
        info
        say "minecolonies job info Bo"
        ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" | jq -c '[.slots[]? | select(. != null)]' >&2 || true
        fail "the other courier never fed Bo"
    fi
    expect_satiated Bo
    if ! await_ticks 1200 40 requests_none; then
        fail "Bo's meal request is still open after the bread arrived: $(requests_readout || true)"
    fi
    job_line=$(job_info Bo)
    grep -q "courier's hut present" <<<"$job_line" \
        || fail "Bo's Courier's Hut went missing during the phase: $job_line"
    echo "  the other courier carried the bread to Bo, Bo ate it and the request cleared" >&2
}

# The Warehouse's own menu (slice 28): a player's right click on the block opens its 27-slot
# storage window; a bread moved from the inventory into the first rack slot is asserted through
# the block's container, survives closing and re-opening the window, and moves back out. The
# courier's hut reads present throughout. WAREHOUSE_MENU_SELFTEST=1 inverts the post-click
# container read (it must still be empty), so a port whose menu never moves an item passes the
# inverted leg and fails the normal one.
warehouse_menu_job() {
    echo "== AG: the Warehouse opens its own 27-slot menu, and a rack slot holds what a player moves into it =="
    stand_by_the_hall
    ctl close >/dev/null 2>&1 || true
    ctl command "execute in minecraft:the_end run tp @s $((WAREHOUSE_X + 2)).5 $WAREHOUSE_Y $WAREHOUSE_Z.5" >/dev/null
    ctl wait 10 >/dev/null
    # A fresh Warehouse, so the racks read empty: the block's own block entity is made again.
    if block_is "$WAREHOUSE_X" "$WAREHOUSE_Y" "$WAREHOUSE_Z" minecolonies:blockhutwarehouse; then
        ctl break "$WAREHOUSE_X" "$WAREHOUSE_Y" "$WAREHOUSE_Z" >/dev/null
        ctl wait 4 >/dev/null
    fi
    place "$WAREHOUSE_X" "$WAREHOUSE_Y" "$WAREHOUSE_Z" minecolonies:blockhutwarehouse
    ctl wait 6 >/dev/null
    ctl command "clear @s" >/dev/null
    ctl command "give @s minecraft:bread 1" >/dev/null
    ctl wait 4 >/dev/null
    # The right click is the block's own use: the menu it names in its container opens.
    ctl interact "$WAREHOUSE_X" "$WAREHOUSE_Y" "$WAREHOUSE_Z" >/dev/null
    local menu title racks bread_slot held job_line
    menu=$(requests_menu Warehouse) || fail "the Warehouse menu did not open"
    title=$(jq -r '[.title[]?.text] | join("")' <<<"$menu")
    [ "$title" = "Warehouse" ] || fail "the Warehouse menu's title reads '$title': $menu"
    racks=$(jq '[.slots[] | select(.slot >= 300 and .slot < 327)] | length' <<<"$menu")
    [ "$racks" = 27 ] || fail "the Warehouse menu shows $racks of its 27 rack slots: $menu"
    echo "  the menu title reads Warehouse, with 27 rack slots" >&2
    bread_slot=$(jq -r '[.slots[] | select(.slot < 300 and .item == "minecraft:bread")][0].slot // empty' <<<"$menu")
    [ -n "$bread_slot" ] || fail "the bread stands in no inventory slot: $menu"
    # Into the first rack slot: pick the bread up, put it down. The moved stack is asserted
    # through the block's own container (`ctl container`, the store the courier uses): the
    # client's copy of a server-opened block menu parks the window under an unnamed container
    # key, so its slot contents are not a reliable read of the move (measured on run
    # 51352578969, where the click's own menu read was empty while the window was right).
    ctl click-slot "$bread_slot"
    ctl wait 2 >/dev/null
    ctl click-slot 300
    if [ "$WAREHOUSE_MENU_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) the rack must still read empty although it was clicked"
        if await_ticks 40 10 rack_has_bread; then
            fail "selftest: the click moved the bread into the Warehouse"
        fi
        return 0
    fi
    await_ticks 40 10 rack_has_bread \
        || fail "the click did not move the bread into the Warehouse (container holds $(warehouse_count minecraft:bread))"
    echo "  the bread moved into rack slot 300: the Warehouse container holds it" >&2
    # The window is a view of the block's container, not a copy: close it, open it again, and
    # the re-opened window shows what the store holds.
    ctl close >/dev/null 2>&1 || true
    ctl wait 4 >/dev/null
    ctl interact "$WAREHOUSE_X" "$WAREHOUSE_Y" "$WAREHOUSE_Z" >/dev/null
    menu=$(requests_menu Warehouse) || fail "the Warehouse menu did not re-open"
    racks=$(jq '[.slots[] | select(.slot >= 300 and .slot < 327)] | length' <<<"$menu")
    [ "$racks" = 27 ] || fail "the re-opened menu shows $racks of its 27 rack slots: $menu"
    held=$(menu_item "$menu" 300)
    [ "$held" = "minecraft:bread" ] || fail "after re-opening the rack slot reads '$held': $menu"
    echo "  re-opened: the same 27 slots, the bread still in rack slot 300" >&2
    if [ -n "${SHOT_DIR:-}" ]; then
        mkdir -p "$SHOT_DIR"
        ctl screenshot "$SHOT_DIR/minecolonies-warehouse-menu.png" >/dev/null \
            && echo "  screenshot: $SHOT_DIR/minecolonies-warehouse-menu.png" >&2 \
            || echo "  screenshot refused; no frame captured" >&2
    fi
    # Back out: the bread leaves the rack for the inventory slot it came from.
    ctl click-slot 300
    ctl wait 2 >/dev/null
    ctl click-slot "$bread_slot"
    await_ticks 40 10 rack_empty || fail "the Warehouse still holds the bread"
    ctl close >/dev/null 2>&1 || true
    ctl wait 4 >/dev/null
    echo "  the bread left the rack: the container reads empty again" >&2
    # The Warehouse's window leaves the courier's hut alone: Eli takes its job again (the
    # earlier phases parked it) and its building is still standing after the window phase.
    say "minecolonies job assign Eli deliveryman"
    ctl wait 12 >/dev/null
    line "Eli is now the colony's courier" >/dev/null || fail "Eli was not made the courier"
    job_line=$(job_info Eli)
    grep -q "courier's hut present" <<<"$job_line" \
        || fail "the Courier's Hut went missing during the phase: $job_line"
    echo "  $job_line" >&2
}

# The cook's other half (slice 29): the Waiter SERVES the colony's hungry, it does not only bake.
# Bo the farmer holds its scythe, is driven to saturation 0 and stands 24 blocks from the colony's
# chest (outside its own store search), which holds bread: `/minecolonies requests` reads
# `1 request: Bo needs minecraft:bread`. With no cook employed the bread stays and Bo stays hungry
# over 400 ticks; with a cook in the dining hall Bo reads a non-zero saturation and no request.
# COOK_SERVE_SELFTEST=1 inverts the fed read (after the cook had the time to serve, Bo must still
# read `saturation 0/60 (hungry)` and the request stay open), so a port whose cook never serves
# passes the inverted leg and fails the normal one.
cook_serve_job() {
    echo "== AH: the dining hall's cook serves the colony's hungry citizen =="
    stand_by_the_hall
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
    ctl wait 20 >/dev/null
    # Every worker is parked (the courier too: it would carry the meal itself) and the record
    # reconciled, so the one request this phase reads is Bo's meal.
    local roster name reading job_line sat
    roster=$(roster_names)
    for name in $roster; do
        say "minecolonies job assign $name unemployed" || true
    done
    ctl wait 20 >/dev/null
    if ! await_ticks 200 20 requests_none; then
        fail "the colony has a request before the cook-serve phase: $(requests_readout || true)"
    fi
    # Bread in the colony's chest: the meal the cook serves. Bo stands 24 blocks from it, farther
    # than a worker's 16-block store search, so it cannot serve itself.
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:bread 4 >/dev/null
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Bo] $((CHEST_X + 24)).5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl command "execute in minecraft:the_end run item replace entity @e[type=minecolonies:citizen,name=Bo] weapon.mainhand with minecolonies:scythe 1" >/dev/null
    ctl wait 20 >/dev/null
    assign_job Bo farmer "Bo is now"
    if ! await_ticks 3400 40 bo_hungry; then
        info
        fail "Bo's saturation never reached 0 (last read '$(bo_saturation)')"
    fi
    reading=$(requests_readout) || fail "no /minecolonies requests reply"
    echo "  $reading" >&2
    [ "$reading" = "1 request: Bo needs minecraft:bread" ] \
        || fail "the colony's one request is not Bo's bread: $reading"
    # The counterfactual: no cook employed, so nothing serves the bread and the hungry citizen
    # stays hungry (a port that fed it without one fails here).
    ctl wait 400 >/dev/null
    [ "$(chest_count minecraft:bread)" -ge 1 ] || fail "the bread left the chest with no cook employed"
    sat=$(bo_saturation)
    [ "$sat" = 0 ] || fail "Bo reads saturation $sat with no cook employed, not 0/$FULL_SATURATION (hungry)"
    expect_request "Bo needs minecraft:bread"
    echo "  with no cook the bread stays in the chest, Bo stays hungry and the request stays open" >&2
    # The cook: a fresh citizen (full saturation) takes the job; the dining hall stands from R.
    hire Ivy 9
    assign_job Ivy cook cook
    if [ "$COOK_SERVE_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) Bo must still read 'saturation 0/$FULL_SATURATION (hungry)' and the request stay open although the cook had the time to serve"
        ctl wait 2400 >/dev/null
        job_line=$(job_info Bo)
        grep -q "saturation 0/$FULL_SATURATION (hungry)" <<<"$job_line" \
            || fail "selftest: Bo was fed by the cook"
        expect_request "Bo needs minecraft:bread"
        return 0
    fi
    if ! await_ticks 2400 40 bo_fed; then
        info
        say "minecolonies job info Bo"
        ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" | jq -c '[.slots[]? | select(. != null)]' >&2 || true
        fail "the cook never served Bo the bread"
    fi
    expect_satiated Bo
    if ! await_ticks 1200 40 requests_none; then
        fail "Bo's meal request is still open after the cook served it: $(requests_readout || true)"
    fi
    echo "  the cook served the bread, Bo ate it and the request cleared" >&2
    # The cook's work leaves the courier's family alone: Eli takes its job again and its building
    # still stands.
    say "minecolonies job assign Eli deliveryman"
    ctl wait 12 >/dev/null
    job_line=$(job_info Eli)
    grep -q "courier's hut present" <<<"$job_line" \
        || fail "the Courier's Hut went missing during the cook's phase: $job_line"
    echo "  $job_line" >&2
    if [ -n "${SHOT_DIR:-}" ]; then
        mkdir -p "$SHOT_DIR"
        ctl command "execute in minecraft:the_end run tp @s $((CHEST_X + 20)).5 $((FLOOR + 3)) 4.5 135 25" >/dev/null
        ctl wait 20 >/dev/null
        ctl screenshot "$SHOT_DIR/minecolonies-cook-serve.png" >/dev/null \
            && echo "  screenshot: $SHOT_DIR/minecolonies-cook-serve.png" >&2 \
            || echo "  screenshot refused; no frame captured" >&2
    fi
}

# The cook has closed to within reach (2.5 blocks) of Bo. Two reads of the one fact: the server's
# own selector (exact identities: Jo stands within 2.5 of Bo) and the client's entity list (the
# player is put at Bo, so `ctl entities` ranks the citizens by distance from Bo and the second
# nearest is the cook; every other citizen is parked by the hall, more than 20 blocks away). The
# player's own x is read back, so a lost teleport cannot measure from the hall instead.
cook_within_reach() {
    ctl command "execute as @e[type=minecolonies:citizen,name=Jo] at @s if entity @e[type=minecolonies:citizen,name=Bo,distance=..2.5] run say COOK_REACHED_BO" >/dev/null
    line COOK_REACHED_BO >/dev/null 2>&1 || return 1
    ctl command "execute at @e[type=minecolonies:citizen,name=Bo] run tp @s ~ ~ ~" >/dev/null
    ctl wait 4 >/dev/null
    local px
    px=$(ctl state | jq -r '.player.position[0] // empty' 2>/dev/null || true)
    [ -n "$px" ] && [ "${px%.*}" -gt $((CHEST_X + 20)) ] || return 1
    ctl entities 8 minecolonies:citizen | jq -e '
        [.entities[] | select(.type == "minecolonies:citizen")] as $c
        | ($c | length) >= 2 and $c[1].distance <= 2.5
    ' >/dev/null
}

# The cook walks to the citizen it serves (slice 30): the hungry citizen 24 blocks away is not
# served from where the cook stands. Over the first 200 ticks it stays hungry and the bread stays
# in the pantry (a serve-at-any-distance port would already have fed it), `ctl entities` reads the
# cook closing within 2.5 blocks, and only then the citizen reads a non-zero saturation with no
# request. COOK_WALK_SELFTEST=1 expects the citizen still hungry after the walk window, so a port
# whose cook serves without walking fails it and one that never serves fails the normal leg.
cook_walk_job() {
    echo "== AI: the cook walks to the citizen it serves, and serves at reach =="
    stand_by_the_hall
    # A fresh pantry (a setblock over the old chest would spill its contents, so the reset runs
    # before the item sweep) and no stray items: a dropped stack inside the colony is a pickup
    # row the strict one-request reads below would see.
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:bread 4 >/dev/null
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
    ctl wait 20 >/dev/null
    local roster name reading bread_before
    roster=$(roster_names)
    for name in $roster; do
        say "minecolonies job assign $name unemployed" || true
    done
    ctl wait 20 >/dev/null
    if ! await_ticks 200 20 requests_none; then
        fail "the colony has a request before the cook-walk phase: $(requests_readout || true)"
    fi
    # Bo is the hungry citizen: 26 blocks from the pantry (outside its own 16-block store
    # search) and 24 from the cook, which starts beside the hall's pantry.
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Bo] $((CHEST_X + 26)).5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl command "execute in minecraft:the_end run item replace entity @e[type=minecolonies:citizen,name=Bo] weapon.mainhand with minecolonies:scythe 1" >/dev/null
    ctl wait 20 >/dev/null
    assign_job Bo farmer "Bo is now"
    if ! await_ticks 3400 40 bo_hungry; then
        info
        fail "Bo's saturation never reached 0 (last read '$(bo_saturation)')"
    fi
    reading=$(requests_readout) || fail "no /minecolonies requests reply"
    echo "  $reading" >&2
    [ "$reading" = "1 request: Bo needs minecraft:bread" ] \
        || fail "the colony's one request is not Bo's bread: $reading"
    # The cook: hired fresh (full saturation) and put beside the pantry, exactly 24 blocks from
    # Bo.
    hire Jo 10
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Jo] $((CHEST_X + 2)).5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl wait 20 >/dev/null
    assign_job Jo cook cook
    bread_before=$(chest_count minecraft:bread)
    # The distance window: five work ticks walk at most three blocks, so a cook that only serves
    # at reach cannot have fed Bo yet - while a serve-at-any-distance port feeds it here.
    ctl wait 200 >/dev/null
    bo_hungry || fail "Bo was fed within 200 ticks: the cook served without walking"
    [ "$(chest_count minecraft:bread)" = "$bread_before" ] \
        || fail "the bread left the chest before the cook reached Bo"
    echo "  over 200 ticks Bo stayed hungry and the bread stayed: the cook walked at most three blocks" >&2
    if [ "$COOK_WALK_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) Bo must still read 'saturation 0/$FULL_SATURATION (hungry)' and the request stay open although the cook had the time to walk"
        # The fed read is watched over the whole window, not only at its end: a served
        # citizen works again and is hungry once more by the end of the window, so the
        # end alone would let a working cook pass.
        if await_ticks 4000 40 bo_fed; then
            fail "selftest: Bo was fed by the walking cook"
        fi
        expect_request "Bo needs minecraft:bread"
        return 0
    fi
    if ! await_ticks 4000 40 cook_within_reach; then
        fail "the cook never closed within 2.5 blocks of Bo"
    fi
    echo "  ctl entities reads the cook within 2.5 blocks of Bo" >&2
    if ! await_ticks 2400 40 bo_fed; then
        info
        say "minecolonies job info Bo"
        fail "the cook reached Bo but Bo was never fed"
    fi
    # The cook has served: park it before the record is read again (an employed cook spends
    # saturation every work tick and could open its own meal request inside this window).
    say "minecolonies job assign Jo unemployed"
    ctl wait 12 >/dev/null
    expect_satiated Bo
    if ! await_ticks 1200 40 requests_none; then
        fail "Bo's meal request is still open after the cook served it: $(requests_readout || true)"
    fi
    [ "$(chest_count minecraft:bread)" -lt "$bread_before" ] \
        || fail "the bread was not taken from the pantry"
    echo "  the cook walked to Bo, served the bread, Bo ate it and the request cleared" >&2
    if [ -n "${SHOT_DIR:-}" ]; then
        mkdir -p "$SHOT_DIR"
        ctl screenshot "$SHOT_DIR/minecolonies-cook-walk.png" >/dev/null \
            && echo "  screenshot: $SHOT_DIR/minecolonies-cook-walk.png" >&2 \
            || echo "  screenshot refused; no frame captured" >&2
    fi
}

# The builder's own request, tool tier and courier delivery (slice 32, from the jar's
# `com.minecolonies.coremod.info.builder.1` and `BuildingBuilder`): the tool tier follows the
# Builder's Hut level (0 wood/gold, 1 stone = minecolonies:builder_hammer, 2 iron = iron_axe,
# 3 diamond, 4-5 enchanted/netherite). With a level-1 hut and an empty store, Hana asks for
# minecolonies:builder_hammer; with no courier the request stays open over 400 ticks; once the
# hammer is in the colony chest and a courier walks it over, `job info Hana` reads the hammer
# held and `requests: none`. Raising the Builder's Hut to level 2 changes the tier to iron.
# BUILDER_TOOL_SELFTEST=1 inverts the held read so a port that never requested it fails normal.
builder_tool_job() {
    echo "== W2: the builder's hut-level-gated tool request and its courier delivery =="
    stand_by_the_hall
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
    # Park everyone so the one request this phase reads is Hana's builder tool.
    local roster name job_line
    roster=$(roster_names)
    for name in $roster; do
        say "minecolonies job assign $name unemployed" || true
    done
    ctl wait 20 >/dev/null
    # Drain the parked assignments' replies (each reads "<name> is now the colony's unemployed."),
    # so the first `line 'Hana is now'` below reads the new builder assignment, not a stale park.
    line "the colony's unemployed" >/dev/null || true
    # A fresh level-1 Builder's Hut (phase W broke it in survival) and an empty colony chest.
    place "$BUILDER_X" "$BUILDER_Y" "$BUILDER_Z" minecolonies:blockhutbuilder
    block_is "$BUILDER_X" "$BUILDER_Y" "$BUILDER_Z" minecolonies:blockhutbuilder \
        || fail "the Builder's Hut did not place for the tool phase"
    ctl command "execute in minecraft:the_end run setblock $CHEST_X $CHEST_Y $CHEST_Z minecraft:air" >/dev/null
    ctl wait 2 >/dev/null
    ctl command "execute in minecraft:the_end run kill @e[type=minecraft:item]" >/dev/null || true
    must_setblock "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:chest
    # Hana stands beside its own hut, 19 blocks from the colony chest (past the 16-block worker
    # store search), so only a courier can carry the tool over.
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Hana] $((BUILDER_X + 1)).5 $BUILDER_Y $((BUILDER_Z)).5" >/dev/null
    ctl command "execute in minecraft:the_end run item replace entity @e[type=minecolonies:citizen,name=Hana] weapon.mainhand with minecraft:air" >/dev/null
    ctl wait 20 >/dev/null
    assign_job Hana builder "Hana is now"
    job_line=$(job_info Hana)
    echo "  $job_line" >&2
    grep -q "builder's hut present, level 1" <<<"$job_line" \
        || fail "the Builder's Hut does not read level 1: $job_line"
    grep -q "holding nothing" <<<"$job_line" \
        || fail "Hana claims a hammer before taking one: $job_line"
    expect_request "Hana needs minecolonies:builder_hammer"
    echo "  at Builder's Hut level 1 with an empty store the builder requests its stone-tier hammer" >&2
    # Counterfactual: 400 ticks with no hammer and no courier, the request stays open and the hand empty.
    ctl wait 400 >/dev/null
    expect_request "Hana needs minecolonies:builder_hammer"
    job_line=$(job_info Hana)
    grep -q "holding nothing" <<<"$job_line" \
        || fail "Hana held a hammer with an empty store: $job_line"
    echo "  over 400 ticks with no courier the request stays open and Hana holds nothing" >&2
    # The hammer arrives in the colony chest, still out of Hana's 16-block reach: no courier,
    # nothing moves (the counterfactual that the request cannot settle itself).
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecolonies:builder_hammer 1 >/dev/null
    ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" minecraft:bread 8 >/dev/null
    ctl wait 200 >/dev/null
    [ "$(chest_count minecolonies:builder_hammer)" = 1 ] \
        || fail "the hammer left the chest with no courier employed"
    expect_request "Hana needs minecolonies:builder_hammer"
    echo "  with no courier the hammer stays in the colony chest and the request stays open" >&2
    # The courier's hut stands from phase AD; top Eli up first (a courier no longer serves its own
    # meal), then hire Eli as the courier and place it by the chest.
    store_feed Eli
    say "minecolonies job assign Eli deliveryman"
    ctl wait 12 >/dev/null
    line "Eli is now the colony's courier" >/dev/null || fail "Eli was not made the courier"
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Eli] $((CHEST_X + 4)).5 $((FLOOR + 1)) 0.5" >/dev/null
    ctl wait 20 >/dev/null
    if [ "$BUILDER_TOOL_SELFTEST" = 1 ]; then
        echo "$(selftest_marker) Hana must still hold nothing although the courier delivers the hammer"
        ctl wait 2400 >/dev/null
        [ "$(chest_count minecolonies:builder_hammer)" = 0 ] \
            || fail "selftest: the courier never took the hammer from the chest"
        say "minecolonies job info Hana"
        job_line=$(line "Hana: job") || fail "selftest: no /job info line for Hana"
        grep -q "holding nothing" <<<"$job_line" \
            || fail "selftest: Hana holds the hammer, so the hand was written"
        echo "  selftest: Hana reads holding nothing" >&2
        return 0
    fi
    if ! await_ticks 3000 40 hana_holds_hammer; then
        info
        say "minecolonies job info Hana"
        ctl container "$CHEST_X" "$CHEST_Y" "$CHEST_Z" | jq -c '[.slots[]? | select(. != null)]' >&2 || true
        fail "the courier never carried the hammer to Hana"
    fi
    job_line=$(job_info Hana)
    echo "  $job_line" >&2
    [ "$(chest_count minecolonies:builder_hammer)" = 0 ] \
        || fail "the hammer is in Hana's hand and in the chest at the same time"
    if ! await_ticks 1200 40 requests_none; then
        fail "Hana's hammer request is still open after delivery: $(requests_readout || true)"
    fi
    echo "  the courier delivered the hammer, Hana holds it and /minecolonies requests reads requests: none" >&2
    # The hut-level-gated skill tier: raise the Builder's Hut itself from level 1 to level 2 by
    # giving Hana eight of its own wall blocks in a chest beside it (the delivered hammer is in
    # her hand). Upstream's table unlocks iron tools at hut level 2, so the request then becomes
    # minecraft:iron_axe — the delivered stone hammer no longer satisfies the tier.
    local builder_chest_x=$((BUILDER_X + 2)) builder_chest_z=$((BUILDER_Z + 1))
    must_setblock "$builder_chest_x" "$BUILDER_Y" "$builder_chest_z" minecraft:chest
    ctl container "$builder_chest_x" "$BUILDER_Y" "$builder_chest_z" minecolonies:blockhutbuilder 8 >/dev/null
    ctl command "execute in minecraft:the_end run tp @e[type=minecolonies:citizen,name=Hana] $((BUILDER_X + 1)).5 $BUILDER_Y $((BUILDER_Z)).5" >/dev/null
    if ! await_ticks 1200 40 builder_done; then
        info
        fail "the builder never raised its own hut to level 2"
    fi
    ring_is "$BUILDER_X" "$BUILDER_Y" "$BUILDER_Z" minecolonies:blockhutbuilder \
        || fail "the Builder's Hut ring is not its own wall blocks"
    job_line=$(job_info Hana)
    echo "  $job_line" >&2
    grep -q "builder's hut present, level 2" <<<"$job_line" \
        || fail "the Builder's Hut does not read level 2: $job_line"
    expect_request "Hana needs minecraft:iron_axe"
    echo "  at Builder's Hut level 2 the tier-gated request is minecraft:iron_axe" >&2
    say "minecolonies job assign Hana unemployed"
    ctl wait 12 >/dev/null
    say "minecolonies job assign Eli unemployed"
    ctl wait 12 >/dev/null
}

# Every carried recipe, crafted the way it declares; every carried item read back; an unknown id
# refused. The old `data/` was never exercised: a recipe that is never crafted is dead data.
craft_and_items() {    echo "== N: the carried recipes craft, and the carried items are real ids =="
    python3 "$PORT/tools/craft_check.py" "$SOCK" "$CTL" $((X0 + 14)) $((FLOOR + 1)) 0 \
        || fail "a carried recipe did not craft its declared id and count"
    ctl command "clear @s" >/dev/null
    ctl wait 4 >/dev/null
    ctl command "give @s minecolonies:scythe 1" >/dev/null
    ctl wait 6 >/dev/null
    local held
    held=$(ctl inventory | jq '[.hotbar[], .main[] | select(.item == "minecolonies:scythe")] | length')
    [ "$held" = 1 ] || fail "the scythe is not an item the game knows ($held in the inventory)"
    ctl command "give @s minecolonies:no_such_item 1" >/dev/null
    local refused
    refused=$(line 'Unknown item') || fail "an unknown minecolonies id was not refused"
    echo "  the scythe is real, an unknown id is refused: $refused" >&2
    echo "  every carried recipe crafted its id and count in a real table" >&2
}

echo "== launch (The End arena) =="
if [ "$CONTROL" = 1 ]; then control_leg; fi
launch
arena
founding_and_first_room
farm_setup
citizen_and_job
job_ticks
no_colony_control
persistence
lumberjack_job
miner_job
food_request_job
scythe_use
guard_job
cook_job
sawmill_job
stonemason_job
happiness_rule
colony_claim_growth
builder_job
craft_and_items
raid_job
requests_gui
citizen_request_window
crafting_request
pickup_job
delivery_job
warehouse_job
eat_job
own_hunger_job
warehouse_menu_job
cook_serve_job
cook_walk_job
builder_tool_job

# The finished colony as one rendered frame, in the same run and after every
# assertion above: the town hall, the three huts and the mine from above the
# arena floor. The hosted workflow uploads SHOT_DIR as e2e-shots-<runid>; the
# agent read-opens it against these parsed assertions, then deletes the PNG.
if [ -n "${SHOT_DIR:-}" ]; then
    mkdir -p "$SHOT_DIR"
    ctl close >/dev/null 2>&1 || true
    ctl command "execute in minecraft:the_end run tp @s $((X0 + 10)).5 $((FLOOR + 6)) 10.5 135 25" >/dev/null
    ctl wait 20 >/dev/null
    ctl screenshot "$SHOT_DIR/minecolonies-colony.png" >/dev/null \
        && echo "  screenshot: $SHOT_DIR/minecolonies-colony.png" >&2 \
        || echo "  screenshot refused; no frame captured" >&2
fi

echo "PASS: the town hall founded a persisted colony (name, owner, 64-block radius), a second hall was refused when too close (including 120 blocks across and 120 up) and when the owner had one already, a citizen joined, took the farmer's job, REQUESTED its scythe, took it from the colony's chest into its hand and harvested a mature crop and walked to the next, a citizen with no colony did nothing, the colony and its job survived quit and relaunch (the held scythe still in hand), a lumberjack with no axe in the colony requested one and left the whole tree standing until it was given one, then felled two whole four-log trees (leaves untouched, 4 logs in the colony's chest each, a sapling replanted only when the chest held one) while an unemployed citizen left its tree whole, and a miner with no pickaxe requested one and left the column whole until it was given one, then sank a 1x1 8-block shaft to the bedrock (bedrock and its neighbours untouched, 8 cobblestone in the chest) while an unemployed citizen left its column whole, both job buildings are the jobs' own (the lumberjack's hut refused, then seen, then missing once broken; the mine seen before the miner works), a hungry lumberjack asked the colony for a bread while its whole tree stood outside its reach, one bread from the colony's chest fed it, cleared the request and let it fell the tree, a guard with no tower was refused and, unarmed, left the hostile mob standing, then killed it with the sword from the colony's chest (job info counted the kill), a cook with no dining hall was refused while the wheat stayed, then with the hall baked three wheat into one bread (job info counted the meal) and an emptied store waited with no bread and the same request, a sawmill with no hut was refused while the log stayed, then with the sawmill placed turned one log into four planks (job info counted the craft) with an emptied store waiting and no planks and the same request, a stonemason with no hut was refused while the cobblestone and the sand stayed, then with the stonemason's hut placed turned the pair into one sandstone (job info counted the craft) and turned eight sandstone and an ender pearl into eight end stone (a seventh sandstone waited), then waited on a lone shard and turned cobblestone and a shard into prismarine, stone bricks and a shard into prismarine bricks and cobblestone and red sand into red sandstone (job info counted each), with an emptied store waiting and no sandstone and the same request, the colony's happiness fell by exactly one for a starving citizen and came back with its meal, a hut's claim grew the colony from 64 to 80 blocks and a hut twenty chunks out stopped at the 320-block maximum, a hut's level was saved on its marker and its claim re-derived from it (levels 2 and 3 kept the 80-block claim, level 4 widened it to 96, the guard tower's own table claimed 96 blocks at level 1 and 112 at level 2), a builder with an empty chest left a hut at 0/8 built and level 1, then placed the eight wall blocks of its ring from the colony's chest (job info read 4/8 built half-way and 8/8 built, level 2 at the end; the colony widened from 96 to 112 blocks), and all twelve carried recipes crafted their id and count in a real table with wrong-ingredient controls that crafted nothing, and a raid marched on the colony in three waves: three raiders stood while the colony read raid 1/3, the guard killed one and the colony counted it, each cleared wave brought the next (2/3, 3/3) and the last raider ended it with one happiness point less, and the request GUI listed Bo's open scythe request in a menu (title Requests, one row holding minecolonies:scythe), a click on that row cancelled it (the row emptied and /minecolonies requests read requests: none), and with no requests the same command opened the titled menu with no request rows, and the citizen's own request window listed Bo's scythe request in the titled menu, cancelled it on a click (the row emptied and the colony read no request), and opened with no rows once Bo had no request, and a crafting request made the sawmill turn the store's ingredients into Bo's missing scythe (the courier put it in Bo's hand, job info read it held and the request cleared) while one ingredient short left the request open and made nothing, and a dropped item inside the colony became a pickup request the courier took into the colony chest (the request read while its pickup delay held it, then cleared), while an ingot dropped outside the colony was left on the ground with no request, and a farmer whose colony chest stood outside its own 16-block search could not take its scythe itself (with no courier the scythe stayed in the chest and the request stayed open), until the colony's courier walked from the chest to it and put the scythe in its hand (the request cleared), and with the colony's chest empty the Warehouse served the courier instead: the scythe was taken from it and the request cleared, while an emptied Warehouse left the same request open over 400 ticks, and a hungry farmer 24 blocks from the colony's bread could not serve itself (with no courier the bread stayed, it read 0/60 hungry and its request stayed open), until the courier delivered the meal and it ate it (a non-zero saturation and no request left), and a courier driven to hunger could not serve itself (no second courier: the bread stayed, it read 0/60 hungry and its request stayed open over 400 ticks), until the colony's other courier delivered the meal and it ate it (a non-zero saturation and no request left), and the Warehouse's own storage window opened on a right click (titled Warehouse with its 27 rack slots), a bread moved from the inventory into rack slot 300 was asserted through the block's container, survived closing and re-opening the window (the re-opened window showing it), and moved back out (the container empty again) while the courier's hut read present, and the dining hall's cook served a hungry citizen from the colony's store: with no cook the bread stayed and the request stayed open over 400 ticks, then the cook fed it (a non-zero saturation) and the request cleared, while the courier's hut still read present, and the dining hall's cook walked 24 blocks to the hungry citizen it serves: over 200 ticks the citizen stayed hungry and the bread stayed in the pantry, then ctl entities read the cook within 2.5 blocks of it, the cook served the bread, the citizen ate it and the request cleared, and the Builder's Hut is the builder's own building: the assignment was refused by name with none standing, placing it let Hana take the builder job with `builder's hut present`, the ring build still raised the guard tower with the Builder's Hut standing, and a survival break dropped its own item and left `builder's hut missing`, and the builder's own hut-level-gated tool request: at Builder's Hut level 1 `/minecolonies requests` read `1 request: Hana needs minecolonies:builder_hammer`, the request stayed open over 400 ticks with no courier and over 200 more ticks with the hammer in the colony chest but no courier, then the courier carried the hammer into Hana's hand with `requests: none`, and raising the Builder's Hut to level 2 changed the request to `minecraft:iron_axe`"

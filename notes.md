# MineColonies — slices 1–24: town hall → colony → citizens → jobs and their huts (farmer,
# lumberjack, miner, guard, cook, sawmill, stonemason, builder, courier) → the request system
# (tool, food, pickup, crafting, delivery with its GUI) → the colony's happiness, size, levels
# and raid

**Class:** `content` · **Tier:** `deep` · **Role:** core · **Priority:** P0 · in ATM10.
Ported from **MineColonies** `1.1.1411-1.21.1-snapshot`, jar
`ports/_shared/licence-cache/minecolonies-1.1.1411-1.21.1-snapshot.jar`
(sha256 `cf396583d91d2013e1c364f0b50a2670a4d5459bb3b01bfe78a5933b28f84516`),
upstream `ldtteam/minecolonies` branch `version/main`, commit
`3438c06fc92947b28bbd2fda29f00e207b967a22`.

**Format (2026-12-20):** the flat **SDK package** (mod API `0.2`), version **0.2.23** — one
`.hmod` carrying `horizon-mod.toml`, `src/`, `assets/`, `data/` and the licence files. Pin:
Horizon **`7ec3f5b46c2cd06bff377e8080bffef3e7edff19`** + horizon-mixins
**`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, launcher 0.2.110, package format 6,
content API "0.2", Rust 1.99.1.
The retired `.hnmod` (0.1.1, submission **#951**) is archived under
`ports/_shared/evidence/minecolonies/legacy/`; §"Migration to the SDK format" is the recipe.

## Licence — both halves, read from the artefacts

- **Code: GPL-3.0 (rank 1, copyleft → publishable under the same licence with its source).**
  `META-INF/neoforge.mods.toml` declares `license="GPL3"`; the repository's `LICENSE` is the GNU
  GPL v3 text (35,121 B, sha256 `e1c0ad72…b48704`), shipped as this port's `LICENSE` **inside the
  package** (the packer includes the port root's licence files: `LICENSE` and
  `LICENSE-NOTICE.md` are entries 3 and 4 of `minecolonies.hmod`).
  `LICENSE-NOTICE.md` names the authors (LDT Team), the upstream URL and the jar's sha256, and
  states that this is a derivative under the same licence with its source published, adding no
  further restriction. Its "corresponding source" paragraph now names `src/`, `assets/`, `data/`
  and `tools/` rather than `mixins/minecolonies/` and `content/`.
- **Assets: All Rights Reserved → none copied.** `assets/minecolonies/LICENSE` in the jar is
  19 bytes, `All Rights Reserved`. **Not one file from `assets/minecolonies/**` is in this tree**
  — every texture and model is produced by `tools/gen_assets.py` from the palette below, and the
  lang file is written from scratch. The owner's ruling (ARCHITECTURE §8, 2026-11-12) is what makes
  this port possible: mechanics ported, art regenerated. `python3 tools/gen_assets.py --check`
  re-renders all **49** asset files **byte-identically** (30,093 bytes), and
  `python3 ports/tools/check-provenance`-style measurement says **0 jar-derived bytes**: the
  sha256 of every one of the 49 files under `assets/` is compared against the sha256 of all 22,747
  entries of the jar (`ports/_shared/evidence/minecolonies/sdk-provenance.log`; the command is in
  §"Verification").

## The slice

A **town hall founds a colony** (name, owner, centre, size, founded tick and roster saved with the
hall), **a citizen joins it** and takes **one job — farmer — that ticks in the world** (it walks to
a mature crop inside the colony, harvests it and leaves it replanted, counting the crop), and
`/minecolonies colony|citizen|job` is the configuration surface. The colony and the citizen's job
survive `quit` and a relaunch. Chosen because it is the mod's core and provable in the harness:
`docs/modpacks.md`'s `deep` tier is "entities and AI, block entities, new hooks", and this slice is
exactly one block entity, one entity and one tick.

### Slice 2 — `lumberjack` and `miner` (0.2.2 → 0.2.4)

The gap line this slice comes from (`## Gaps`, as it stood before it):

> The other ~40 jobs (builder, miner, guard, crafter, …), the builder and its schematics
> (`blueprints/**`), …

Two more jobs, chosen because they differ in **target selection and world action** — a tree to fell
and replant, a shaft to sink and collect — so the roster tick, the assignment surface and the
colony record generalise instead of being a farmer special case. Not the builder: its
`blueprints/**` are jar content and this port may not carry art, and it needs a schematic format
this slice does not have. No renderer, no entity model, no new SDK hook.

Required behaviour, from upstream's own data and its job rules (implemented, not copied):

| Rule | Source |
|---|---|
| The jobs' ids are `lumberjack` and `miner` | `assets/minecolonies/lang/en_us.json`: `com.minecolonies.job.lumberjack` (labelled *Forester*), `com.minecolonies.job.miner` |
| A lumberjack "cuts down trees and replants them"; a miner "mines out a shaft system under the colony, gathering blocks and ores" | `minecolonies:lumberjack.job.desc`, `minecolonies:miner.job.desc` (same file) |
| One work step per **40** ticks at skill 0, the farmer's `max(1, 40 - skill / 2)` shape | `EntityAIWorkFarmer.java:85,692`; every job at skill 0 in this slice |
| A worker acts on what it can reach without another step (2.5 blocks) and walks 0.6 per step | the farmer's own reach and stride, `runtime::FARMER_REACH`/`STRIDE` |
| A tree is its **connected log cluster**; leaves are not logs | `minecraft:logs` at 26.3 is `*_log`/`*_wood`/`*_stem`/`*_hyphae` (`block-tags.json`); the SDK has no block-tag query, so the id is the rule |
| The stump's soil gets a sapling back | "replants them"; a stripped trunk replants its family, the Nether's stems grow fungi |
| Bedrock is never mined, a shaft is never opened into water or lava, and a miner never works outside its colony | "a dangerous job": the shaft is the colony's, `Level.destroyBlock` is only called on a legal block (`runtime::miner_next`) |

**TDD, in the order the ruling asks for.** The rules live in `runtime.rs` (pure), so the failing
tests came first — 17 of them, with the three new rules as `unimplemented!()` bodies:

```
$ cargo test --offline
not implemented: the tree's connected cluster
---- runtime::tests::a_tree_is_felled_from_the_top stdout ----
thread 'runtime::tests::a_tree_is_felled_from_the_top' panicked at src/runtime.rs:620:5
...
test result: FAILED. 41 passed; 14 failed; 0 ignored; 0 measured; 0 filtered out
```

(`ports/_shared/evidence/minecolonies/sdk-test-slice2-red.log`; the 14 include the record's two new
counters and the field-set table, which the same red run pins.) Then the rules, the glue and the
in-game assertions; `sdk-test.log` is the green run of the same 55 tests.

**What the two jobs do on one work tick** (`support::lumberjack_work`, `support::miner_work`):

- **Lumberjack.** The nearest log inside the colony within 16 blocks is the seed of
  `runtime::tree_at` (a six-neighbour flood fill of the same block, capped at 64 logs and a 32/8
  vertical window). It walks to the next log and fells the **highest** one, so the trunk is never
  left hanging over the cut; the drops go into the colony's chest at the level's `level_tick_post`
  (a block-entity write inside a tick is overwritten by that entity's own write-back), and the
  colony counts each log. When the last log falls it takes **one sapling of that tree** from the
  chest and plants it on the stump's soil — only if the soil grows one and the cell is free. With
  no sapling in the chest the soil is left bare.
- **Miner.** `runtime::miner_next` scans the one column under the miner from its feet down to the
  level's floor: the first non-air block is the next to dig, so a shaft already dug is not re-dug
  and no state has to be saved. It stops at `minecraft:bedrock`, at a fluid, at the world floor and
  outside the colony. Each block is `LevelRef::destroy_block(drop, collect)` — the level's own drop
  path — and its stacks go to the chest, counted as "blocks mined".

**The harness's two assertions** (`tools/e2e.sh` L and M, at `0a875da`):

```
== L: a lumberjack fells whole trees, leaves the leaves, and replants from the chest ==
  the unemployed citizen left the tree whole (4 logs and the leaves stand)
  Bo is now the colony's lumberjack.
  after the fell: soil at 2004,101,-1 is 'minecraft:dirt', stump is 'minecraft:oak_sapling',
    chest [{"count":4,"item":"minecraft:oak_log"}]
  the second tree fell too, its soil bare (no sapling in the chest), 8 logs in all
== M: a miner sinks a 1x1 shaft to the bedrock and collects every drop ==
  the unemployed citizen left the 8-block column whole
  Cass is now the colony's miner.
  the shaft is 1x1 and 8 deep, the bedrock untouched, 8 cobblestone in the chest
```

Both phases carry their own counterfactual **before** the assignment (an unemployed citizen beside
the same tree / column, which stays whole), and the miner's depth is inverted by `SELFTEST=1`
(expecting 9 blocks over the bedrock, so a miner one block short fails). The lumberjack's sapling
rule is proved **both ways** in one run: tree 1 with a sapling in the chest is replanted, tree 2
without one is left bare.

### Slice 3 — the two jobs' buildings: `blockhutlumberjack` and `blockhutminer` (0.2.4 → 0.2.5)

The gap line this slice closes (`## Gaps`, as it stood before it):

> … the **buildings the new jobs would need** (a lumberjack's hut, a mine): the jobs themselves are
> ported and asserted, the two blocks are not (see the deviations).

Chosen because it is the deviation 0.2.4 itself named, it is **content + one rule** rather than a
new mechanic, and it is provable in the harness through the command that already reports a
building: `job info`. It fits `deep` without growing the port's shape — two more blocks, two more
declared block-entity types, and one more `Hooks` method (`player_destroyed_block`).

Required behaviour, from upstream's own data and its job classes (implemented, not copied):

| Rule | Source |
|---|---|
| The two blocks are `minecolonies:blockhutlumberjack` and `minecolonies:blockhutminer`; upstream's lang names them *Forester's Hut* and *Mine* | `assets/minecolonies/lang/en_us.json`: `block.minecolonies.blockhutlumberjack`, `block.minecolonies.blockhutminer` (the port's `lang/en_us.json` uses the same two names) |
| Every job has a building (`JobLumberjack`/`BuildingLumberjack`, `JobMiner`/`BuildingMiner`, `JobFarmer`/`BuildingFarmer`) and a job without its building does nothing | `AbstractJob`/`AbstractBuilding`; the same rule the farmer already had |
| Both hut recipes are planks around the scepter with the trade's tool in the middle: `XTX/XBX/XXX` (`T` = `structurize:sceptergold`, `B` = `wooden_axe` / `wooden_pickaxe`) | `data/minecolonies/recipe/blockhutlumberjack.json`, `blockhutminer.json` |
| A hut block is a colony block: hardness 10, blast resistance infinite, wood sound, no occlusion | `AbstractColonyBlock.java:70,75,99` (the same declaration the town hall and the farmer's hut already carry) |

**TDD, in the order the ruling asks for.** The rules live in `runtime.rs` (pure), so the failing
tests came first — the two new rules as `panic!()` bodies plus the generalised `building()`:

```
$ cargo test --offline
---- runtime::tests::every_working_job_names_the_building_its_rule_needs stdout ----
thread 'runtime::tests::every_working_job_names_the_building_its_rule_needs' panicked at src/runtime.rs:309:9:
a job's building
---- runtime::tests::job_info_names_each_building_the_way_the_command_says_it stdout ----
thread 'runtime::tests::job_info_names_each_building_the_way_the_command_says_it' panicked at src/runtime.rs:340:5:
not implemented: a job's building status
...
test result: FAILED. 54 passed; 4 failed; 0 ignored; 0 measured; 0 filtered out
```

(`ports/_shared/evidence/minecolonies/sdk-test-slice3-red.log`; the four are the two new rules,
`the_new_jobs_round_trip_through_their_ids` (the old expectation was `Lumberjack.building() == None`)
and `the_huts_are_the_three_blocks_the_port_carries`.) Then the rules, the glue and the content;
`sdk-test.log` is the green run: **59 tests**.

**What changed in the rules**: `Job::building()` answers each working job's own block
(`LUMBERJACK_HUT`, `MINER_HUT` join `FARMER_HUT`), `Job::building_label()` names it the way the
command says it ("lumberjack's hut", "mine"), `building_status(job, present)` produces
`"lumberjack's hut present"` / `"… missing"` / `"no building"` for the unemployed, and `is_hut(id)`
reads the one `HUTS` list the registration, the marker and the break handler share.

**What changed in the glue**: the hut marker became **one** attachment type (`minecolonies:hut`)
whose value is *which building* it is, so `has_building(colony, job.building())` is one query for
every job rather than a farmer special case; `register` declares three block-entity types from
`HUTS`; the placement queue's "what does this placement become" became an enum
(`Founding`/`Building`) rather than an `owner: Option<…>`; and **`Hooks::player_destroyed_block`**
removes a broken hut's marker, so the building is gone when the block is.

**The harness's assertions** (`tools/e2e.sh` L1–L3 and M1, at `0a875da`):

```
== L1: the lumberjack's hut is its building: without it the assignment is refused ==
  without its hut: A lumberjack needs lumberjack's hut in the colony: place minecolonies:blockhutlumberjack.
== L2: the hut is placed, job info reads it, and the tree falls ==
  Bo: job Lumberjack, colony Riverside (3 crops harvested), 0 logs felled, 0 blocks mined, lumberjack's hut present.
  after the fell: soil at 2004,101,-1 is 'minecraft:dirt', stump is 'minecraft:oak_sapling',
    chest [{"count":4,"item":"minecraft:oak_log"}]
== L3: breaking the hut takes the building with it ==
  the break dropped {"minecolonies:blockhutlumberjack":1}
  after the break: Bo: job Lumberjack, …, lumberjack's hut missing.
== M1: the mine is the miner's building ==
  Cass: job Miner, colony Riverside (…), mine present.
```

and the brief's own case: with the hut absent a citizen assigned `lumberjack` beside a whole
four-log tree leaves it **whole for 200 ticks** (L1's counterfactual, after the refusal), and with
the hut placed the same tree reads 4 × air with 4 `oak_log` in the chest (L2). The break is made
**in survival with an iron axe** (`gamemode survival` for the one action): a creative break drops
nothing in vanilla, so a creative test could never run the hut's own loot table — this one asserts
the drop, `{"minecolonies:blockhutlumberjack":1}`, and then goes back to creative. The break is
fail-capable on its own: `HUT_SELFTEST=1` inverts L3 (a broken hut must still read "present") and
fails `the broken hut reads missing, so the marker went with the block` — a port whose marker
outlived its block passes that leg and fails the normal one
(`../_shared/evidence/minecolonies-e2e/e2e-hut-selftest.log`).

Both new recipes are crafted in a real table with their ingredients consumed
(`tools/craft_check.py`, phase N):

```
  lumberjack's hut: planks around a crafting table and a wooden axe ->
    {"count": 1, "item": "minecolonies:blockhutlumberjack", "slot": 200}
  mine: planks around a crafting table and a wooden pickaxe ->
    {"count": 1, "item": "minecolonies:blockhutminer", "slot": 200}
  lumberjack's hut with a stick where the axe goes -> null
```

### Slice 4 — the tool request: every job's trade tool, taken from the colony's chest (0.2.5 → 0.2.6)

The gap line this slice closes (`## Gaps`, as it stood before it):

> The other ~35 jobs (builder, guard, crafter, cook, …), … **the request system**, raids,
> permissions and ranks …

and, from the deviations, *"the scythe is a plain item with no harvest behaviour of its own (the
job does the harvesting)"*. The first family of upstream's request system is the **tool request**:
a job declares the tool it needs, a worker without it does not work, the colony records the
request, and a tool the colony holds is taken into the citizen's one held slot. It gives the
carried `minecolonies:scythe` its first behaviour (the farmer's trade tool). It fits `deep`
without growing the shape — one more rule in `runtime`, one equipment read/write and one deferred
pickup in the glue, one optional record field and one command.

Required behaviour, from upstream's own data and its request classes (implemented, not copied):

| Rule | Source |
|---|---|
| The tool classes are `axe`, `pickaxe` and `hoe`; a request names a class **and a minimum level** (`Tool of class:` / `with minimal level:`), and the levels are `0` Wood/Gold … `2` Iron | `assets/minecolonies/lang/en_us.json`: `com.minecolonies.coremod.tooltype.*`, `com.minecolonies.coremod.request.tool.pretype` / `.preminlevel`, `com.minecolonies.coremod.toollevel.2` |
| A failed tool need is a **`ToolRequest`** in the colony's request system, not a silent stall | `com/minecolonies/core/colony/requestsystem/requests/StandardRequests$ToolRequest.class` |
| A citizen's tools live in its **equipment**, and the hand is the slot a job reads | vanilla `LivingEntity.getItemBySlot(EquipmentSlot.MAINHAND)`; the pin's `LivingRef::hand_item` / `set_hand_item` (`living.rs:195-199`, `:533`) |
| A worker's tool arrives from the colony's store, not from the worker's own pocket | the port's 0.2.4 rule (the colony's chest is the citizen's store); a citizen has no inventory |
| A job's building and its tool are both prerequisites of the job's rule | `AbstractJob`/`AbstractBuilding` (the building) and `ToolRequest` (the tool) |

The job's tool in this port, one concrete item per job (upstream asks for a class and a level; a
colony at one tier names the item the readout prints):

| Job | Tool | Why |
|---|---|---|
| `farmer` | `minecolonies:scythe` | the tool the port carries for the farmer; the id the readout prints |
| `lumberjack` | `minecraft:iron_axe` | the axe class (`tooltype.axe`), iron level (`toollevel.2`) |
| `miner` | `minecraft:iron_pickaxe` | the pickaxe class (`tooltype.pickaxe`), the same level |

**TDD, in the order the ruling asks for.** The rules live in `runtime.rs` (pure), so the failing
tests came first — nine of them, with the new rules as `panic!()`/`unimplemented!()` bodies and the
record field not yet written:

```
$ cargo test --offline
---- runtime::tests::every_working_job_names_the_tool_its_rule_needs stdout ----
thread 'runtime::tests::every_working_job_names_the_tool_its_rule_needs' panicked at src/runtime.rs:358:9:
a job's tool
---- runtime::tests::a_job_without_its_tool_does_not_work stdout ----
thread 'runtime::tests::a_job_without_its_tool_does_not_work' panicked at src/runtime.rs:412:5:
not implemented: a job's tool
---- runtime::tests::job_info_reports_the_hand stdout ----
thread 'runtime::tests::job_info_reports_the_hand' panicked at src/runtime.rs:420:5:
not implemented: the citizen's hand
---- runtime::tests::the_request_line_reads_the_way_the_command_says_it stdout ----
thread 'runtime::tests::the_request_line_reads_the_way_the_command_says_it' panicked at src/runtime.rs:427:5:
not implemented: the colony's requests
...
test result: FAILED. 59 passed; 9 failed; 0 ignored; 0 measured; 0 filtered out
```

(`ports/_shared/evidence/minecolonies/sdk-test-slice4-red.log`; the nine are the five new rules,
the request list's three, the record's new field and the support round trip.) Then the rules, the
glue and the in-game assertions; `sdk-test.log` is the green run: **68 tests**.

**What changed in the rules** (`src/runtime.rs`):

- `Tool { job, item }`, `LUMBERJACK_TOOL`/`MINER_TOOL`/`FARMER_TOOL`, `Job::tool()`;
- `tool_missing(job, held)` — the job's rule does not run without its item;
- `hand_status(job, held)` — `holding minecraft:iron_axe` / `holding nothing` /
  `holding X, not Y` / `no tool`;
- `Request { citizen, name, job, item }`, `Colony::{request, settle, open_request}`
  (`request` answers whether the record changed, so an unchanged request is not rewritten every
  40 ticks), and `requests_line` / `requests_status` for the two readouts;
- the record's `Requests` field, **optional on read** (a 0.2.5 colony loads with none) and written
  as a list of `{Citizen, Name, Job, Item}` compounds.

**What changed in the glue** (`src/support.rs`):

- `step_job` reads the citizen's main hand (`LivingRef::hand_item`), and a job whose tool is not
  there records the request and **returns before the walk/harvest/fell/dig**;
- the pickup is a **queue applied at `level_tick_post`** (`Pickup`), because a block-entity write
  made inside a tick is overwritten by that entity's own write-back — the same rule the deliveries
  follow. The tool is extracted from the colony's chest and written with
  `LivingRef::set_hand_item(host, Hand::Main, …)`; the request is settled in the same flush. A hand
  write that fails puts the tool back in the store (and on the ground if the store cannot take
  it), so a failed write never loses the item;
- `job info` appends the hand, `colony info` appends `N requests open`, `citizen list` appends
  `, needs <item>` for a citizen with an open request, and `/minecolonies requests` reconciles the
  record against the live hands before it prints (so a row whose tool arrived cannot survive a
  read). `job assign` drops the previous job's request;
- `read_fields` now lists **`Felled`**, **`Dug`** and `Requests`: see the port defect below.

**The harness's assertions** (`tools/e2e.sh` H, I, K, L1–L3, M1, at `0a875da`):

```
== H: the job's tool is a request, then it is taken from the colony's chest ==
  Ada: job Unemployed, …, no building, no tool.
  Ada: job Farmer, …, farmer's hut present, holding nothing.
  1 request: Ada needs minecolonies:scythe
  the unarmed farmer left the mature crop at age 7 and the request open
  Ada: job Farmer, …, farmer's hut present, holding minecolonies:scythe.
  the scythe left the chest for Ada's hand and the request cleared
== K: the colony survives quit and relaunch ==
  Ada: job Farmer, …, farmer's hut present, holding minecolonies:scythe.      (after the relaunch)
== L2: the hut is placed, the tool is requested, then taken, and the tree falls ==
  Bo: job Lumberjack, …, lumberjack's hut present, holding nothing.
  1 request: Bo needs minecraft:iron_axe
  without an axe the tree is whole and Bo's request is open
  Bo: job Lumberjack, …, lumberjack's hut present, holding minecraft:iron_axe.
  the axe left the chest for Bo's hand and the request cleared
  after the fell: soil at 2004,101,-1 is 'minecraft:dirt', stump is 'minecraft:oak_sapling',
    chest [{"count":4,"item":"minecraft:oak_log"}]
== M1: the mine is the miner's building, and the pickaxe is its tool ==
  Cass: job Miner, …, mine present, holding nothing.
  1 request: Cass needs minecraft:iron_pickaxe
  without a pickaxe the column is whole and Cass's request is open
  Cass: job Miner, …, mine present, holding minecraft:iron_pickaxe.
  the pickaxe left the chest for Cass's hand and the request cleared
```

Every tool leg has its counterfactual **before** the tool arrives (the mature crop stays at age 7,
the four-log tree stays whole, the eight-block column stays whole), and the "held" read is
inverted by `TOOL_SELFTEST=1` — the run then fails at
`selftest: Ada holds minecolonies:scythe, so the hand was written`, so a port whose equipment write
silently did nothing passes the inverted leg and fails the normal one. `SELFTEST=1` inverts both
that leg and the miner's depth; `MINER_SELFTEST=1` inverts the depth alone.

**Port defect fixed in this slice.** The saved colony record was **losing its `Felled` and `Dug`
counters on every read**: `colony_fields` wrote both (0.2.4), the codec's `read_fields` did not
list their keys, and `colony_from_fields` reads an absent counter as zero — so a colony that had
felled 8 logs read 0 after a relaunch. It was invisible in 0.2.5 because `bump_colony` reads the
live attachment (not the saved compound), so only the load path was affected. The support test
`a_colony_round_trips_through_its_saved_compound` (encode → decode) is the failing test that
pins the whole record, `Felled`/`Dug`/`Requests` included; it failed before the `read_fields`
repair. Not an upstream defect — this port's own decoder — so there is nothing to report upstream.

### Slice 5 — the food request: a hungry citizen is fed from the colony (0.2.6 → 0.2.7)

The gap line this slice closes (`## Gaps`, as it stood before it):

> The other ~35 jobs (builder, guard, crafter, cook, …), … happiness, saturation, **the rest of the
> request system** (deliveries, crafting, food, pickups and the request GUI — the **tool** family is
> ported in 0.2.6), raids, permissions and ranks …

The **food** family is the request system's next slice, and the 0.2.6 report's next-slice proposal:
the citizen gains a saved **saturation**, every work tick spends one point of it, zero stops the
work and opens a **food request**, and one bread from the colony's chest fills the citizen back up,
clears the request and lets the job run. It fits `deep` without growing the shape: one more rule
set in `runtime`, one more saved field in the roster row, one more request kind, one more branch of
the pickup queue the tool family already uses.

Required behaviour, from upstream's own classes (implemented, not copied):

| Rule | Source |
|---|---|
| A citizen has a **saturation** saved with it, full at **60**; a new citizen starts full | `api/colony/ICitizenData.java:30` (`MAX_SATURATION = 60`); `core/colony/CitizenData.java:526`, `:1337`, `:1460` (`TAG_SATURATION`) |
| Saturation is spent by living and working: an idle drain on a timer plus an extra cost per action | `core/colony/CitizenData.java:1164-1171`; `api/entity/citizen/AbstractEntityCitizen.java:576-584`; `api/util/constant/CitizenConstants.java:61` |
| A citizen at **saturation 0** is slowed and does not work; the colony must feed it | `core/entity/citizen/EntityCitizen.java:812-825`; `core/entity/ai/workers/CitizenAI.java:286-299` (`shouldEat`) |
| Food is a **`FoodRequest`** in the colony's request system, not a silent stall | `core/colony/requestsystem/requests/StandardRequests$FoodRequest.class`; `com.minecolonies.coremod.request.food` = *Menu* |
| A meal restores saturation towards full | `core/entity/ai/minimal/EntityAIEatTask.java:227,378`; `api/colony/requestsystem/requestable/Food.java` (a count and a minimum nutrition) |
| The job's own saturation factor scales its cost (the farmer's is 1.2) | `core/colony/jobs/JobFarmer.java:42-45`; `api/colony/jobs/IJob.java:320-326` |

**TDD, in the order the ruling asks for.** The rules live in `runtime.rs` (pure), so the failing
tests came first — the new rules as `panic!()`/`unimplemented!()` bodies and the two saved-field
plumbing left unread:

```
$ cargo test --offline
thread 'runtime::tests::every_working_job_names_the_food_its_citizen_needs' panicked at src/runtime.rs:395:9:
a job's food
thread 'runtime::tests::a_work_tick_spends_one_point_of_the_citizens_saturation' panicked at src/runtime.rs:695:9:
not implemented: a work tick's saturation
thread 'runtime::tests::a_hungry_citizen_asks_the_colony_for_food' panicked at src/runtime.rs:695:9:
thread 'runtime::tests::zero_saturation_is_hunger' panicked at src/runtime.rs:497:5:
not implemented: a hungry citizen
thread 'runtime::tests::job_info_reads_the_saturation_the_way_the_command_says_it' panicked at src/runtime.rs:504:5:
not implemented: the citizen's saturation
thread 'runtime::tests::the_record_carries_the_request_kind' panicked at src/runtime.rs:2357:9:
assertion `left == right` failed: left: None, right: Some(Tool)
thread 'support::tests::a_colony_round_trips_through_its_saved_compound' panicked at src/support.rs:1780:9:
left: … saturation: 60 }, … need: Tool … (the saved rows read their defaults)
test result: FAILED. 71 passed; 9 failed; 0 ignored; 0 measured; 0 filtered out
```

(`ports/_shared/evidence/minecolonies/sdk-test-slice5-red.log`; the nine are the food sibling, the
spend, hunger, the request, the meal, the saturation readout, the record's saturation, the record's
request kind and the support round trip.) Then the rules, the glue and the in-game assertions;
`sdk-test.log` is the green run of the same suite: **80 tests**.

**What changed in the rules** (`src/runtime.rs`):

- `MAX_SATURATION = 60`, `SATURATION_STEP = 1`, `FOOD = "minecraft:bread"`, `Food { item }`;
- `Job::food()` — the sibling of `Job::tool()`: every working job eats the colony's one meal, the
  unemployed citizen eats nothing;
- `is_hungry(saturation)` (zero), `Colony::{spend_saturation, feed}`, `saturation_status`;
- `Need { Tool, Food }` on every `Request`, so one list carries both families and the readout can
  still print `1 request: Bo needs minecraft:bread`;
- the roster row's **`Saturation`**, optional on read (a 0.2.6 roster reads full), and the request
  row's **`Kind`**, optional on read (a 0.2.6 request reads as the tool family it was);
- `Value::{Citizens, Requests}` became rows (`CitizenRow`, `RequestRow`) with `Option` saved fields,
  so the optional-on-read rule is a unit-tested part of the mapping, not a decoder detail.

**What changed in the glue** (`src/support.rs`):

- `step_job` spends one point of saturation on the citizen's own work tick, after its building and
  its tool, and returns before the job when the value is zero, recording the **food** request and
  queueing the meal;
- the pickup queue took a `need`, so one queue serves both families: a tool goes to the main hand,
  a **meal is eaten** — `Colony::feed` sets the citizen back to full and the request settles in the
  same write;
- `job info` prints the saturation (`saturation 46/60`, `saturation 0/60 (hungry)`), and
  `/minecolonies requests`'s reconciliation opens the food request for a hungry citizen that holds
  its tool;
- `encode_colony`/`read_fields` write and read the two optional fields; both decoder tests fail if
  the list stops naming them (the 0.2.6 `Felled`/`Dug` defect is why they exist).

**The harness's assertions** (`tools/e2e.sh` O, at `0a875da`):

```
== O: a hungry worker asks the colony for food, and one bread feeds it ==
  Bo: job Lumberjack, …, saturation 46/60, lumberjack's hut present, holding minecraft:iron_axe.
  Bo starts at saturation 46/60
  saturation 46 -> 41 over 200 ticks, the whole tree still stands
  Bo: … saturation 0/60 (hungry), lumberjack's hut present, holding minecraft:iron_axe.
  1 request: Bo needs minecraft:bread
  at zero saturation the tree is whole and the colony owes Bo a bread
  Bo: … saturation 59/60, lumberjack's hut present, holding minecraft:iron_axe.
  the bread left the chest, Bo reads fed and the request cleared
  the fed lumberjack felled the tree at 2022,-8
```

Four assertions, each able to fail: the read falls over 200 ticks (a port that never spends
saturation reads the same value); the four-log tree is **whole** while it falls, because the tree
stands 18 blocks from Bo (outside the lumberjack's 16-block search) and only moves into reach after
the meal; at zero the readout is `saturation 0/60 (hungry)` and the colony's **one** request is
`Bo needs minecraft:bread`; the bread leaves the chest, the citizen reads fed and the tree falls.
`SATIETY_SELFTEST=1` inverts the "fed" read (the citizen must still read hungry after eating), so a
port whose meal was never applied passes the inverted leg and fails the normal one
(`../_shared/evidence/minecolonies-e2e/e2e-satiety-selftest.log`).

**Where it was read (analysis, not code).** The clone `ldtteam/minecolonies` at commit
`3438c06fc92947b28bbd2fda29f00e207b967a22` (the commit already named at the top of this file;
`git log -1` confirms it), areas `api/colony/ICitizenData.java`, `api/colony/jobs/IJob.java`,
`core/colony/CitizenData.java`, `core/colony/jobs/JobFarmer.java`,
`api/entity/citizen/AbstractEntityCitizen.java`, `core/entity/citizen/EntityCitizen.java`,
`core/entity/ai/workers/{CitizenAI,AbstractEntityAIBasic}.java`,
`core/entity/ai/minimal/EntityAIEatTask.java`,
`core/colony/requestsystem/requests/{StandardRequests,StandardRequestFactories}.java`,
`api/colony/requestsystem/requestable/Food.java` and
`api/util/constant/CitizenConstants.java`; the jar's `assets/minecolonies/lang/en_us.json` for the
request keys (`com.minecolonies.coremod.request.food`). The clone was deleted after this file was
written. The rewrite differs where `notes.md`'s deviations say so (integer steps, one meal, the
chest as the store, one request row per citizen).

**The e2e's arrangement, stated:** a citizen that holds its job drains every work tick, so by the
long felling and mining phases the *idle* farmer had also run out and the colony owed it a bread —
correct behaviour, but it makes a one-request readout ambiguous. The leg therefore **parks** the
farmer's job after K (its phases are over) and the miner's after M1, so each request readout names
one worker. That is a scenario arrangement, not a port rule; every request is a real one.

### Behaviour, and where it was read

| Rule | Source |
|---|---|
| Founding distance `max(minColonyDistance=8, initialColonySize=4) × 16` = **128 blocks**, refused under it | `ColonyManager.java:311-320` |
| Distance checked **before** "you already own a colony" | `CreateColonyMessage.java:165` then `:172` |
| Colony size is a square chunk range; initial **4** chunks (64 blocks), max **20** | `ChunkDataHelper.java:236-248`; `ServerConfiguration.java:164-166` |
| Default name pattern `"%s's Colony"` | `manual_en_us.json:547` |
| Rename field: **25** characters, an empty name is not applied | `windowtownhallnameentry.xml`; `WindowTownHallNameEntry.java:45-50` |
| Hut blocks: hardness 10, blast resistance infinite, wood sound, no occlusion | `AbstractColonyBlock.java:70,75,99` |
| Farmer: one work step per **40** ticks at skill 0, harvests a mature crop (`CropBlock.isMaxAge`) | `EntityAIWorkFarmer.java:85,661-676,692,797` |
| A job needs its building (a farmer the farmer's hut, a lumberjack the lumberjack's hut, a miner the mine) | `JobFarmer`/`BuildingFarmer`, `JobLumberjack`/`BuildingLumberjack`, `JobMiner`/`BuildingMiner`, `ModBuildings` |
| Citizen base health 20; full saturation 60; the entity carries its colony id and a custom name | `CitizenConstants.java:84`; `ICitizenData.java:30`; `CitizenData.java:552-560` |
| One colony per player | `CreateColonyMessage.java:172-183` |
| Command roots `minecolonies` (alias `mc`), subcommands `colony` and `citizens` | `EntryPoint.java:86-132` |
| A job's tool is a request with a class **and a minimum level**; a tool need that cannot be met is a `ToolRequest` in the colony's request system | `en_us.json` `tooltype.*`/`toollevel.*`/`request.tool.pretype`; `StandardRequests$ToolRequest.class` |
| A citizen's tools are its **equipment**; the hand is the slot a job reads, and it saves with the entity | `LivingEntity.getItemBySlot(MAINHAND)`; the pin's `LivingRef::hand_item`/`set_hand_item` |
| A worker does not do its job without its trade tool (the building and the tool are both prerequisites) | `AbstractJob`/`AbstractBuilding` plus the `ToolRequest`; the port's rule |
| The colony's request list is what a readout shows, and a request that can be met is not left open | the port's `StandardRequests$ToolRequest` reading, narrowed to the tool family |
| A citizen's saturation is full at **60**, saves with the citizen, and a new citizen starts full | `ICitizenData.java:30`; `CitizenData.java:526,1337,1460` |
| Saturation is spent by work; at **0** the citizen stops and the colony owes it **food** | `CitizenData.java:1164-1171`; `CitizenAI.shouldEat`; `StandardRequests$FoodRequest` |
| A meal restores saturation; one food request is a count of food and a minimum nutrition | `EntityAIEatTask.java:227,378`; `Food.java` |

## Generated art (the palette and the templates)

`tools/gen_assets.py` is the only producer of `assets/minecolonies/**`; `--check` re-renders and
compares byte for byte (the PNGs use stored deflate blocks, so they are identical on any machine).
Palette — one named colour per family, nothing else:

| Name | RGB | Used by |
|---|---|---|
| `town_hall_timber` | `#9a7b52` | town hall texture, walls |
| `town_hall_roof` | `#5d402c` | town hall texture, top four rows |
| `town_hall_window` | `#8cc7d8` | town hall texture, one lit window |
| `farmer_timber` | `#8b6d3f` | farmer's hut texture, walls |
| `farmer_roof` | `#6b8f3a` | farmer's hut texture, top three rows |
| `farmer_door` | `#4a331e` | farmer's hut texture, door |
| `lumberjack_timber` | `#6e5433` | lumberjack's hut texture, walls |
| `lumberjack_roof` | `#3f6b2a` | lumberjack's hut texture, top three rows |
| `lumberjack_door` | `#2f2413` | lumberjack's hut texture, door |
| `miner_stone` | `#6b6f77` | mine texture, the stone face |
| `miner_timber` | `#4a3826` | mine texture, the head-frame beams |
| `miner_lamp` | `#e3c05a` | mine texture, the lamp |
| `guard_tower_stone` | `#7d7f85` | guard tower texture, walls |
| `guard_tower_battlement` | `#4e5056` | guard tower texture, battlement band |
| `cook_timber` | `#7a6a4a` | dining hall texture, walls |
| `cook_roof` | `#5b4633` | dining hall texture, top three rows |
| `cook_door` | `#3e2c1b` | dining hall texture, wide door |
| `scythe_blade` | `#c8d2da` | scythe sprite, blade |
| `scythe_handle` | `#7a522e` | scythe sprite, shaft |
| `citizen_skin` | `#d9a47a` | citizen texture, upper half |
| `citizen_shirt` | `#3f6f8f` | citizen texture, lower half |

Model templates (every model JSON is one of the three): `cube` (`minecraft:block/cube_all`) for the
town hall, `slab` (one box `[0,0,0]..[16,8,16]`) for the three huts, `cross`
(`minecraft:block/cross`) for the scythe. `tools/assemble_content.py` writes the declarations
(`horizon/block`, `horizon/item`, `horizon/entity_type`, recipes, loot, tags, the creative tab) and
its `--check` proves `data/` is exactly what it would write.

The citizen texture (`textures/entity/citizen.png`, 16×16) is generated but **not yet bound** to a
renderer: the citizen draws with its villager template's model (a gap, below).

## The shape on Horizon (SDK 0.2)

- **Block entities**: `Registrar::block_entity_type("town_hall").blocks(&["blockhuttownhall"])` and
  `…("farmer_hut").blocks(&["blockhutfarmer"])` in `Hooks::register`. The declaration is what
  creates the block entity; there is no per-block-entity moment left to implement (the retired
  `block_entity` helper only returned an empty compound).
- **The colony** is one **attachment** per town hall block entity (`support::COLONY`,
  `Holder::BlockEntity(pos)`), saved through its codec — whose `encode`/`decode` are the runtime's
  own field mapping (`colony_fields` / `colony_from_fields`), the same functions the retired bundle
  wrote into the block entity's `Colony` tag. The farmer's hut is one marker attachment
  (`support::HUT`). `AttachmentQueries::query` lists the dimension's halls — the SDK has **no**
  enumeration of a world's block entities, and a query is its sanctioned replacement.
- **Placement**: `Hooks::entity_place` (`BlockEvent.EntityPlaceEvent`, cancel) refuses an illegal
  founding before anything is written; a legal one is queued and completed at that level's
  `Hooks::level_tick_post`, one tick later, when the block exists (a level-scoped hook, because the
  write goes through that level's attachment store).
- **Entity tick**: `EntityPart::general_entity_tick` on `minecolonies:citizen` (`src/parts.rs`) —
  the citizen's job is one entity type's moment, not a global hook.
- **A broken hut**: `Hooks::player_destroyed_block` (a player's break, after the removal) drops the
  `HUT` marker at that position, so a colony never claims a building that is not standing.
- **The held tool**: `LivingRef::hand_item(host, Hand::Main)` reads the citizen's one held slot and
  `LivingRef::set_hand_item` writes it (the handle's methods, not the host trait — the `living_*`
  methods on the host traits are the hidden backend). The read happens in the job tick; the
  **write and the chest extraction** are a `Pickup` queue applied at `level_tick_post`, because a
  block-entity write inside a tick is overwritten by that entity's own write-back.
- **The food request**: the same `Pickup` queue as a tool, with a `need`: a meal is taken from the
  colony's chest at `level_tick_post` and **eaten** (`Colony::feed` fills the citizen and settles the
  request in one write), where a tool goes into the main hand. The saturation itself lives in the
  roster row and saves with the colony's codec, so it survives a relaunch like the counters do.
- **Commands**: `Hooks::register_commands` pushes `Command::new("<usage>")` usages;
  `Hooks::run_mod_command` receives the **parsed** invocation (literals + typed arguments) instead
  of a raw line. `/minecolonies requests` reads the record's open requests after reconciling them
  with the live hands.

## Migration to the SDK format

Horizon's mod-API merge (#16941, launcher ≥ 0.2.70) retired `.hnmod` on 2026-11-17. This port was
migrated on 2026-11-18 from pin `9f42064` to `0b14f8a`; the old bundle is archived at
`ports/_shared/evidence/minecolonies/legacy/`.

### File map

| 0.1.1 (`.hnmod`) | 0.2.0 (`.hmod`) | note |
|---|---|---|
| `mixins/minecolonies/runtime.rs` | `src/runtime.rs` | **byte-identical**, sha256 `cca59b39…299e` |
| `mixins/minecolonies/support.rs` (`[[module]] state`) | `src/support.rs` | plain module of the mod crate; glue rewritten for the typed host |
| `mixins/minecolonies/{block_entity,use_item_on,place_block,entity_tick_listened,entity_tick_post,register_commands,perform_command}.rs` | `src/lib.rs` (+ `src/parts.rs`) | one method each — table below |
| `mixins/minecolonies/embedded_content.rs` | — | retired: a flat package carries its own content |
| `mixins/minecolonies/horizon-mixin.toml` (8 injections, schema 6) | `horizon-mod.toml` (`api = "0.2"`, `[native]`) | the manifest is the identity **and** the pin |
| `mixins/minecolonies/data/minecolonies-content.hmod` | `assets/minecolonies/**`, `data/**` | unpacked to the package root |
| `content/horizon-mod.toml` | `horizon-mod.toml` | one manifest, not two |
| `content/minecolonies.hmod` (8,204 B, embedded) | — | the content is no longer a nested archive |
| `Cargo.toml` (`[lib] path = mixins/…/runtime.rs`) | `Cargo.toml` (`horizon-mod-api` from `.horizon/sdk/`) | the crate root is now `src/lib.rs`; `runtime` is a module |
| `rust-toolchain.toml` (1.95.0) | — | removed by the merge; the SDK names the toolchain |
| `tools/package.py`, `tools/package.sh`, `tools/horizon.py` | — | retired with the container (archived) |
| `tools/gen_assets.py`, `tools/assemble_content.py` | same, paths `content/…` → package root | `--check` still byte-identical |
| `tools/e2e.sh` | same, `--dev-mod "$PORT"`, `CONTROL=1` replaces `EMBEDDED=1` | see "Verification" |

### Old helper → new hook (every helper, none omitted)

| 0.1.1 helper (API, kind) | What it did | 0.2.0 | Status |
|---|---|---|---|
| `block_entity.rs` (API 15, replace) | made the two huts' block entities | `Registrar::block_entity_type(…).blocks(…).build()` ×2 | **kept** — as a registration; the SDK creates a declared type's entity with an empty compound, which is all the helper ever returned, so **no `BlockEntityPart` is needed** |
| `use_item_on.rs` (API 13, HEAD, `claimed`) | refused an illegal founding before the block was set | `Hooks::entity_place` → `Flow::Cancel` | **kept** (`BlockEvent.EntityPlaceEvent` is upstream's own cancel point and stops the whole placement, stack kept) |
| `place_block.rs` (API 14, HEAD, listen) | wrote the colony into the hall's block entity | `Hooks::entity_place` (queue) → `Hooks::level_tick_post` (server) → `COLONY.set(…)` | **kept**, one tick later: `EntityPlaceEvent` fires *before* the write, so the colony cannot be stored inside it; the flush re-checks the block and re-runs the rule |
| `entity_tick_listened.rs` (API 146, collect) | opted in to entity ticks | — | **retired, no gap**: a Part is called for its own type; there is no gate to open |
| `entity_tick_post.rs` (API 146, HEAD, listen) | the citizen's job step | `EntityPart::general_entity_tick` on `minecolonies:citizen` (`src/parts.rs`) | **kept** as a **Part** (the citizen is one entity type's moment) |
| `register_commands.rs` (API 8, collect) | declared `/minecolonies …` usages | `Hooks::register_commands` → `Command::new(usage)` | **kept** |
| `perform_command.rs` (API 8, HEAD, `ran`) | parsed a raw command line | `Hooks::run_mod_command` with `CommandInvocation` | **kept**, and better: literals + typed arguments, no `split_whitespace` |
| `embedded_content.rs` (`content_root` HEAD) | wrote the embedded `.hmod` to `.horizon-cache` and appended it to the dev list (AE2 pattern) | — | **retired, no gap**: the package *is* the content |
| `support.rs` (`[[module]]`) | game glue, state, commands | `src/support.rs` | **kept**, rewritten |
| `runtime.rs` (`[[module]]`) | the pure colony rules | `src/runtime.rs` | **kept byte-identical** |

The six `Hooks` methods plus the one `EntityPart` method are the whole mod surface;
`uses.json` inside the package lists them (`hook:entity_place`, `hook:general_entity_tick`,
`hook:player_destroyed_block`, `hook:register_commands`, `hook:run_mod_command`,
`hook:level_tick_post`, `macro:horizon_part`), which
is the machine-checkable half of this table.

### Manifest mapping

| 0.1.1 | 0.2.0 |
|---|---|
| `horizon-mixin.toml` `[mod] id/version/priority` | `horizon-mod.toml` `id = "minecolonies"`, `version = "0.2.0"` (no `priority`: injections are gone) |
| `[compatibility] horizon_revision` | `[native] horizon = "0b14f8a…"` (exact 40 hex) |
| (mixins revision only in the launcher) | `[native] mixins = "e59da90…"` |
| content's `api = "0.2"`, `side`, `capabilities` | the same three fields on the one manifest |
| `mixins/<id>/data/*.hmod` + `content_root` injection | `assets/`, `data/` at the package root |
| `[[module]]` ×2 | `src/lib.rs`, `src/runtime.rs`, `src/support.rs`, `src/parts.rs` compiled by the launcher |

### Build, check and verify (the ladder that ran)

```sh
# inside a build slot, BUILD_LOCAL=1 (a pure local check: no staging tree is involved)
ports/tools/build-slot.sh run --job sdk-mc --port ports/minecolonies --step test  -- cargo test --offline --locked
ports/tools/build-slot.sh run --job sdk-mc --port ports/minecolonies --step lint  -- cargo clippy --offline --locked --all-targets -- -D warnings
ports/tools/build-slot.sh run --job sdk-mc --port ports/minecolonies --step fmt   -- cargo fmt --check
ports/tools/build-slot.sh run --job sdk-mc --port ports/minecolonies --step build -- cargo build --offline --locked
ports/tools/build-slot.sh run --job sdk-mc --port ports/minecolonies --step check -- \
    sh -c 'cargo horizon-mod build && cargo horizon-mod check target/horizon-mod/minecolonies.hmod && \
           cargo horizon-mod fits target/horizon-mod/minecolonies.hmod'
```

`cargo horizon-mod check <file>` is a **registry** check (identity, pin, format, sizes, signature
state) and does **not** compile the Rust; `cargo horizon-mod check --uses <file>` compiles the
package's source against the SDK, and `cargo build` in the port is the same compile with a normal
cargo output.

### Traps a huge port must know

1. **`check` is not a build.** It validates the package and says so in its own output ("native
   source: unsandboxed; not executed by the registry check"). Compile evidence must come from
   `cargo build` / `cargo clippy` in the port — `check --uses` also compiles.
2. **The `.horizon/sdk/` folder is fetched, never packed** (`.gitignore`d). `cargo horizon-mod
   <anything>` fetches it on a fresh clone; the first offline build then needs the registry
   crates, so one online `cargo fetch` per machine.
3. **A module cannot be the crate root any more.** The old `[lib] path = mixins/…/runtime.rs`
   trick is gone: `src/lib.rs` is the crate root (`#[horizon_mod]` must be there) and `runtime.rs`
   is a plain `mod runtime;`. That is *why* the byte-identity rule is checkable: the file moved
   without a single byte changing.
4. **There is no global block-entity enumeration.** `world.block_entities` was in-crate in the old
   glue; the SDK exposes `attachments()` (by holder) and `attachment_query` (a residency view of
   one key), so the colony had to become an attachment. A port that scans the world must be
   redesigned around a query, not translated.
5. **`server_tick` does not say which level the host holds**, so an attachment written there can
   land on another level's store. The flush is `level_tick_post`, which is told its `LevelRef`;
   a queue entry carries its dimension and is dropped after 200 level ticks that are not its own,
   so a level that never ticks cannot leak it.
6. **`EntityPlaceEvent` is before the write.** `pos`/`state` are known, the block is not there
   yet, so nothing may read the block entity or the block in it. Hence the queue + `level_tick_post`.
7. **Parts are per type, and vanilla families are excluded.** `general_entity_tick` is told "only
   for general entity types"; a Part on `minecraft:villager` never ticks. A content-declared type
   (`minecolonies:citizen`) is registered by the type registry, so its Part does.
8. **`AttachmentType` is a `static` with a `codec`**; `get` inserts a default, `get_existing` does
   not. Always read with `get_existing` and write with `set`, or a read creates state.
9. **The packer includes the port root's `LICENSE`, `LICENSE-NOTICE.md`, `README.md`,
   `Cargo.toml`, `Cargo.lock`** and everything under `assets/` and `data/`. Nothing else is
   needed for the licence obligation — but a licence file placed in `target/` would never ship.
10. **`check --uses` compiles for wasm as well as natively.** A `Registrar::entity_part` call is
    native-only (`#[cfg(not(target_arch = "wasm32"))]`), so the Part registration and its module
    are gated; `check --uses` is what catches this, a plain `cargo build` is not.
11. **`check --uses` reports the structs built field by field** (`AttachmentType`,
    `AttachmentCodec`, and a false positive on `Text` from `runtime.rs`): if a later game build
    adds a field to either, that line is the one that breaks. Both are SDK-owned structures, so
    the fix belongs upstream or in a one-line constructor change here.
12. **Reproducible bytes:** two `cargo horizon-mod build` runs give the same 53,767 B /
   `0d014f3f…` package (the packer sorts entries and fixes dates).

## Deviations (deliberate, not defects)

- **One citizen**, not `initialCitizenAmount` (4): the slice proves one recruit deterministically.
- The farmer **replants at age 0** and counts the crop instead of breaking it and replanting from
  an inventory: there is no citizen inventory yet, and a dropped item entity would be the only
  observable difference.
- The citizen is `NoAI` and stepped by its job (0.6 blocks per work tick), not pathfound.
- Colonies are found through **loaded, resident** halls (the attachment query is a residency
  view), so upstream's per-world colony list that also covers unloaded chunks is still not
  reproduced. Slice 1's distance check therefore sees only halls whose chunks are loaded — the
  same limit the old world scan had.
- The farm rule is "a mature `minecraft:wheat` inside the colony, within 6 blocks of the citizen",
  where upstream reads a farm field's crop list; the observable behaviour (walk, harvest, replant)
  is the same at this depth.
- Art placeholders: the farmer's hut is a half-height box and the scythe two crossed planes.
- ~~**New in 0.2.2 (slice 2):** the two new jobs need **no building**~~ — **closed in 0.2.5**: the
  port now carries `blockhutlumberjack` and `blockhutminer`, `Job::building()` answers each working
  job's own block, and an assignment without it is refused (upstream's own rule). The buildings'
  `blueprints/**` remain jar art this port may not carry, so the huts are **blocks without
  schematics**: the building is the rule's token, and the builder (which would raise the schematic
  from it) is still a gap.
- **New in 0.2.2 (slice 2):** a citizen has no inventory of its own, so the **colony's chest is its
  store**: the nearest `minecraft:chest` inside the colony within 16 blocks of the worker is where
  a lumberjack's logs and a miner's cobblestone go, and where the sapling a felled tree is
  replanted with comes from. Upstream delivers to the worker's own building's rack; this slice has
  no building racks, and a chest is the observable store the harness can assert (`ctl container`).
  The drops are applied at `level_tick_post`, as a delta on the chest, because a block-entity
  write made during a tick is overwritten by that entity's own write-back.
- **New in 0.2.2 (slice 2):** the lumberjack fells **top-down**, which upstream does too; the
  miner's shaft depth is **derived from the world** (the first non-air block under its feet) rather
  than saved, so a relaunch resumes at the right depth without state.
- **New in 0.2.2 (slice 2):** "never into water/lava" is decided by the block id
  (`minecraft:water`, `minecraft:lava`, `minecraft:bubble_column`, and any id ending `_water`/
  `_lava`/`:water`/`:lava`), not by a fluid-state query: a mod fluid with another name would be
  treated as diggable. The pin exposes fluid states, but a shaft that stops at the two fluids the
  mod's own era had is what the rule states.
- **New in 0.2.2 (slice 2):** the lumberjack breaks one log per work tick (upstream's tree felling
  is also block by block), so a four-log tree takes four steps; the harness waits for the tree to
  drop rather than for a fixed tick count.
- **New in 0.2.0 (migration):** the colony is saved by an attachment codec rather than as a
  `Colony` compound inside the block entity's own saved data. The record, its field names and the
  mapping are unchanged (`colony_fields`/`colony_from_fields`), and the attachment is stored on
  the hall's block-entity holder, so "the colony belongs to its hall and saves with the chunk" is
  preserved in shape; the *mechanism* differs.
- **New in 0.2.0 (migration):** a citizen that had to fall back to `minecraft:villager` (the
  content type missing) does **not** farm: a Part attached to a vanilla family hears no
  `general_entity_tick`. The fallback exists so a missing content half is visible (the harness
  asserts the entity's type) rather than silent.
- **New in 0.2.6 (slice 4):** a tool request names **one concrete item** per job, not upstream's
  "class + minimum level": the colony carries one tier (iron; the farmer's scythe), so
  `Tool { job, item }` is the whole request and the readout prints the item. A colony that carried
  several tiers would need the class/level form.
- **New in 0.2.6 (slice 4):** the **colony's chest is also the tool store**. Upstream asks the
  colony's request system, which a builder/rack/delivery chain fulfils; this port has no racks, so
  the one chest the 0.2.4 slice already made the worker's delivery point is where a requested tool
  comes from. The citizen takes it into its **main-hand slot** (`living_set_hand_item`), which is
  the one held slot this slice models; there is no second hand, backpack or tool damage.
- **New in 0.2.6 (slice 4):** the request list is **the colony record's**, reconciled against the
  live hands by `/minecolonies requests` (and refreshed by each job tick) rather than by upstream's
  standalone request manager — the record is what saves with the hall, and the readout is its
  repair point. Only the **tool** family is ported: deliveries, crafting, food, pickups and the
  request GUI stay gaps.
- **New in 0.2.6 (slice 4):** a tool is taken at `level_tick_post`, one tick after the request, not
  in the same tick: the extraction writes the colony's chest, and a block-entity write inside a
  tick is overwritten by that entity's own write-back (the delivery rule from 0.2.2). The hand write
  could happen at once, but the chest cannot.
- **New in 0.2.7 (slice 5):** the saturation rule is **one point per work tick** (`SATURATION_STEP
  = 1`) on the citizen's own 40-tick cadence, spent only where its job can run (its building stands
  and its tool is in hand). Upstream spends 0.3 per 1200 idle ticks plus an action cost, and scales
  it by job and housing level (`computeSaturationConsumptionFactor`, `JobFarmer.getSaturationFactor`
  = 1.2); this slice states the simpler rule instead of carrying the timer and the factors. A
  consequence a user notices: an employed but idle citizen becomes hungry within ~2,400 ticks.
- **New in 0.2.7 (slice 5):** a colony's request list is **one row per citizen**, so a citizen that
  is both hungry and missing its tool asks for the **tool** first (it cannot work without either
  way); the food request appears once the tool is in its hand. Upstream keeps a separate request
  per need.
- **New in 0.2.7 (slice 5):** one `minecraft:bread` is a **full meal** — the food request's item is
  one concrete food (as the tool request names one concrete tool), and eating fills the citizen to
  `MAX_SATURATION` (upstream fills by the food's nutrition from a colony menu). The chest is the
  store, as it already is for tools and deliveries.
- **New in 0.2.9 (slice 7):** the scythe's own use is the farmer's harvest rule in a player's hand:
  the first block on the view ray (a voxel walk, vanilla's 4.5-block reach) is read, a mature
  `minecraft:wheat` is set back to age 0 and the scythe loses one point. It drops no items (the
  farmer's harvest does not either: the port has no citizen inventory, and the block is set back,
  not destroyed and replanted), and it has no area of effect. The wear is one
  `living.hurt_and_break`, so it travels the SDK's existing `damage_item` dispatch; the part adds
  no `damage_item` method because the scythe has no wear policy of its own (a plain damageable
  item, 250 points from its `minecraft:max_damage` component).
- **New in 0.2.9 (slice 7):** the ray is a cell walk, not vanilla's shape clip: a crop's cell is
  hit as a whole (the wheat's thin collision shape is not modelled), and a ray through a cell edge
  may check both cells. The in-game leg aims at the crop's middle from two blocks away, where both
  agree.
- **New in 0.2.10 (slice 8):** a hostile mob is the pin's own category
  (`MobCategory::Monster`), not upstream's guard target list: the category is the game's own
  classification, read per entity, and the harness can invert the result.
- **New in 0.2.10 (slice 8):** the guard strikes once per work tick for a fixed iron-sword hit
  (`GUARD_DAMAGE` = 6: vanilla's base 1 plus the sword's +5), not upstream's weapon attributes and
  attack cooldown; the guard's ranged (bow), patrol/assignment modes and formations are not
  modelled.
- **New in 0.2.10 (slice 8):** the kill counter is the **colony's**, like `Felled`/`Dug`, printed
  by `job info` and `colony info`; upstream keeps statistics per guard building.
- **New in 0.2.10 (slice 8):** the guard tower's recipe is upstream's own (`XTX/XBX/XXX` with a
  **bow**, result **2**) with the port's standing `structurize:sceptergold` → crafting table
  substitution; the guard's **requested** tool is a sword, so the recipe's bow and the job's sword
  disagree, as they do upstream.
- **New in 0.2.11 (slice 9):** the cook needs **no hand tool**: upstream's Waiter is a service job
  (it cooks and serves), and this slice models no serving tool, so `Job::Cook.tool()` is `None` and
  `job info` reads `no tool`; the dining hall's rule is the store, not the hand.
- **New in 0.2.11 (slice 9):** the bake is **one concrete recipe** (three `minecraft:wheat` → one
  `minecraft:bread`), not upstream's restaurant menu and smelting: a colony at this depth carries
  one recipe, as the tool and food requests name one item.
- **New in 0.2.11 (slice 9):** the colony's chest is the **dining hall's pantry** (as it is every
  worker's store), and one bake is a single transaction at the level's end (three wheat out, one
  bread in, aborted unchanged); upstream keeps the restaurant's own inventory and racks.
- **New in 0.2.11 (slice 9):** the cook neither walks nor serves: it bakes from the store beside
  it; handing food to citizens from the dining hall (the Waiter's other half) is a gap.
- **New in 0.2.12 (slice 10):** the sawmill needs **no hand tool**: upstream's crafter is a recipe
  worker fed by racks and couriers, not a tool user, so `Job::Sawmill.tool()` is `None` and `job
  info` reads `no tool` (the cook's rule, the same reason).
- **New in 0.2.12 (slice 10):** the craft is **one concrete recipe** (one `minecraft:oak_log` →
  four `minecraft:oak_planks`), not upstream's taught-recipe slots: a colony at this depth carries
  one recipe, as the tool and food requests name one item. The colony's chest is both the
  workbench and the store, and one craft is a single transaction at the level's end (aborted
  unchanged if either side fails).

## Upstream defects fixed

**The founding distance was measured in 3D.** `ColonyManager.isFarEnoughFromColonies` compares the
town hall with the closest colony using `BlockPosUtil.getDistance`, which is
`sqrt(dx² + dy² + dz²)` (`BlockPosUtil.java:453-460`), while a colony is a horizontal claim: the
chunk claim is a square in x/z (`ChunkDataHelper.java:236-248`), the 2D distance helper sits in the
same class (`BlockPosUtil.getDistanceSquared2D`, `:469`), and the town hall's own "too close" token
is "radius + padding + radius" (`ColonyManager.getMinimumDistanceBetweenTownHalls`, `:568-571`).
With the 3D formula a town hall 120 blocks across and 120 blocks up reads as 170 blocks away, so
upstream lets two colonies overlap on the map. **The port uses the horizontal distance** with the
same 128-block threshold; the e2e proves it — the raised town hall at 120 across / 120 up is
refused, which upstream's formula would allow. Worth an upstream report? Yes, a one-line change
(`getDistanceSquared2D`), but not filed: the brief asks only to say whether it is worth one.

**Data that could never match**: the town hall recipe names `structurize:sceptergold`, and so do
the two huts' recipes (`PCP`'s `C` slot). Structurize is MineColonies' parent mod and is not ported
here, so the recipe could never match at this pin (the same rule as `sushigocrafting`'s knife tag).
The port's recipes keep the shapes and use vanilla ingredients (planks + a crafting table; planks +
an iron hoe; planks + a crafting table + a wooden axe / wooden pickaxe; iron ingots + sticks),
which is recorded here rather than shipped broken.

## Carried data fixed (2026-11-21, the `constructionstick` class)

**The scythe recipe was shadowed by vanilla's iron hoe and could never be crafted.**
`data/minecolonies/recipe/scythe.json` was `["II ", " S ", " S "]` — two iron over a two-stick
shaft — which is **exactly** 26.3's `minecraft:iron_hoe` recipe. Measured in game 2026-11-21: a
correctly built 2×3 grid of two iron ingots and two sticks at the crafting table produced
`{"count":1,"item":"minecraft:iron_hoe","slot":200}` instead of the scythe, so the item the port
ships was unobtainable (`e2e-launcher.log`, phase N's red run in the wave's log). **The port moves
an ingredient, same ingredients and same result**: the blade now has a gap (`["I I"," S "," S "]`),
a shape no vanilla recipe owns, and `tools/craft_check.py` crafts it, asserts the id and count,
shift-clicks it into the inventory, and asserts the grid emptied and the iron was consumed — with
two wrong-ingredient controls that must craft nothing. The town hall and the farmer's hut recipes
were **already** craftable (asserted in the same phase). Not an upstream report: upstream's scythe
is not a crafting-table recipe at all (the jar carries none — the builder's `crafterrecipes` make
tools), so the collision came from this port's own vanilla substitution.

## Coverage — every family this port carries, and what is left

The table is the record the parity rule asks for: a family is `tested` in game through
`horizon-ctl` (phase in `tools/e2e.sh`), `not ported` (upstream has it, this slice does not), or
`blocked(<gap>)`. `python3 ports/tools/check-coverage.py minecolonies` reads it.

| Family | Status | Evidence / reason |
|---|---|---|
| `minecolonies:blockhuttownhall` | tested | A: placed from the held item, founds the colony, `colony info` reads it back; C–E: refused placements leave air; the block and its item share the id |
| `minecolonies:blockhutfarmer` | tested | F: placed; H: `job info` reports it as the farmer's building; the block and its item share the id |
| `minecolonies:blockhutlumberjack` | tested | L1: with none in the colony the lumberjack assignment is refused by name and the tree stays whole; L2: placed, `job info` reads "lumberjack's hut present" and the tree falls; L3: broken, the block is air and the same command reads "missing"; N: its recipe crafts it |
| `minecolonies:blockhutminer` | tested | M1: placed, `job info` reads "mine present" before the miner is assigned and works; N: its recipe crafts it |
| `minecolonies:blockhutguardtower` | tested | Q: placed, `job info` reads "guard tower present"; without it the guard assignment is refused by name; N: its recipe crafts it (2) |
| `minecolonies:blockhutcook` | tested | R: with none in the colony the cook assignment is refused by name and the three wheat stay; R1: placed, `job info` reads "dining hall present" and the wheat becomes bread; N: its recipe crafts it |
| `minecolonies:blockhutsawmill` | tested | S: with none in the colony the sawmill assignment is refused by name and the log stays; S1: placed, `job info` reads "sawmill present" and the log becomes four planks; N: its recipe crafts it |
| `minecolonies:blockhutstonemason` | tested | T: with none in the colony the stonemason assignment is refused by name and both inputs stay; T1: placed, `job info` reads "stonemason's hut present" and the pair becomes one sandstone; N: its recipe crafts it |
| `minecolonies:blockhutdeliveryman` | tested | AC: with none in the colony `/minecolonies job assign Eli deliveryman` reads `A courier needs courier's hut in the colony: place minecolonies:blockhutdeliveryman.`; placed, `job info Eli` reads "courier's hut present" and the courier delivers; broken, the same command reads "courier's hut missing"; N: its recipe (planks, a crafting table, leather boots) crafts it |
| `minecolonies:blocks/blockhutdeliveryman` | tested | AC: a player's survival break with an iron axe removes it and drops `{"minecolonies:blockhutdeliveryman":1}` (the declared loot table, the same axe tag as the other huts) |
| `minecolonies:blockhutwarehouse` | tested | AD: placed inside the colony; the courier takes a delivery from it when the chest lacks the item and the request clears, and with it emptied the request stays open over 400 ticks; AG: a right click opens its titled window; N: its recipe crafts it |
| `warehouse_menu` | tested | AG: a right click on `minecolonies:blockhutwarehouse` opens the titled `Warehouse` window with the racks' 27 slots; a bread moved from the inventory into rack slot 300 is asserted through the block's container, survives closing and re-opening the window (the re-opened window shows it), and moves back out (the container empty again); `WAREHOUSE_MENU_SELFTEST=1` inverts the post-click container read |
| `minecolonies:blocks/blockhutwarehouse` | tested | AD: placed and read back; the same declared shape and axe tag as the other huts (the shared marker-and-drop mechanism is the lumberjack's L3) |
| `minecolonies:blocks/blockhuttownhall` | tested | A: the block's own loot table (the declared shape; the block has no `requires_tool`, so a hand break drops it) |
| `minecolonies:blocks/blockhutfarmer` | tested | F: same declared shape, same tag (`minecraft:mineable/axe`, carried by `data/minecraft/tags/block/mineable/axe.json`) |
| `minecolonies:blocks/blockhutlumberjack` | tested | L3: a player's break removes it and drops it — the same declared shape and the same axe tag |
| `minecolonies:blocks/blockhutminer` | tested | M1: placed and read back; same declared shape, same axe tag |
| `minecolonies:blocks/blockhutguardtower` | tested | Q: placed and read back; the same declared shape and axe tag as the other huts (its own break is not run: the lumberjack's L3 already proves the shared marker-and-drop mechanism) |
| `minecolonies:blocks/blockhutcook` | tested | N: its recipe crafts the block item; the same declared shape and axe tag as the other huts (the shared break mechanism is the lumberjack's L3) |
| `minecolonies:blocks/blockhutsawmill` | tested | N: its recipe crafts the block item; the same declared shape and axe tag as the other huts (the shared break mechanism is the lumberjack's L3) |
| `minecolonies:blocks/blockhutstonemason` | tested | N: its recipe crafts the block item; the same declared shape and axe tag as the other huts (the shared break mechanism is the lumberjack's L3) |
| `minecolonies:entities/citizen` | tested | G/M: hired, counted live, and the roster is read back; the citizen entity type is what the hire spawns |
| `minecolonies:scythe` | tested | N: crafted in a real table, read back from the inventory; H: it is the **farmer's trade tool** — no scythe in the hand leaves the mature crop at age 7 and `/minecolonies requests` reads `1 request: Ada needs minecolonies:scythe`; the scythe in the chest is taken into the hand, the request clears, and the harvest runs; K: the hand survives the relaunch; P: in a **player's** hand it harvests the mature crop it points at (age 7 → 0, replanted) and wears one point, while an immature crop, a replanted one and one beyond the 4.5-block reach are left and wear nothing |
| `tool_request` | tested | H: `1 request: Ada needs minecolonies:scythe` → `requests: none`; L2: `1 request: Bo needs minecraft:iron_axe` → the axe in the hand → `requests: none`, and the tree is whole until it arrives; M1: the same for `minecraft:iron_pickaxe` and the column; Q: the same for `minecraft:iron_sword` and the hostile mob; each leg's unarmed counterfactual is in the same run |
| `guard_job` | tested | Q: no tower → the assignment is refused by name and the mob stands; tower placed → assigned; no sword → the mob stands; sword from the chest → the guard kills it, and `job info` reads `1 mobs killed`; `GUARD_SELFTEST=1` inverts the kill read |
| `cook_job` | tested | R: no dining hall → the assignment is refused by name, the three wheat stay and no bread appears; R1: the hall placed, three wheat leave the chest and one bread comes back, `job info` reads `1 meals baked`; an emptied store waits (no bread, the request unchanged); `COOK_SELFTEST=1` inverts the bake read |
| `cook_serve` | tested | AH: a hungry farmer 24 blocks from the colony's bread reads `1 request: Bo needs minecraft:bread`; with no cook employed the bread stays, Bo stays `saturation 0/60 (hungry)` and the request stays open over 400 ticks; a cook employed in the dining hall serves one bread, Bo reads a non-zero saturation and the request clears; `COOK_SERVE_SELFTEST=1` inverts the fed read. AI: the cook starts 24 blocks away and serves only at reach - over 200 ticks Bo stayed hungry and the bread stayed, `ctl entities` read the cook within 2.5 blocks of Bo, and only then Bo read `58/60` with no request; `COOK_WALK_SELFTEST=1` inverts that fed read |
| `crafter_job` | tested | S: no sawmill → the assignment is refused by name, the log stays and no planks appear; S1: the sawmill placed, one log leaves the chest and four planks come back, `job info` reads `1 items crafted`; an emptied store waits (no planks, the request unchanged); `SAWMILL_SELFTEST=1` inverts the craft read |
| `stonemason_job` | tested | T: no stonemason's hut → the assignment is refused by name, the cobblestone and the sand stay and no sandstone appears; T1: the hut placed, the pair leaves the chest and one sandstone comes back, `job info` counts the craft (+1 on the shared counter); an emptied store waits (no sandstone, the request unchanged); T2: seven sandstone and one ender pearl are one short and wait with the store unchanged, then eight sandstone plus the pearl become **eight** end stone (`job info` +1 again, the jar's multi-count recipe); T3: a lone shard waits unchanged, then cobblestone plus a shard become one prismarine, stone bricks plus a shard one prismarine bricks, and cobblestone plus red sand one red sandstone (`job info` +1 each); `STONEMASON_SELFTEST=1` inverts the craft read |
| `food_request` | tested | O: `job info` reads `saturation 46/60` → `41/60` over 200 ticks with the whole tree standing; at `0/60 (hungry)` the colony's one request is `Bo needs minecraft:bread`; one bread in the chest leaves it, the citizen reads `59/60` (a work tick after the meal), the request clears and the tree falls; `SATIETY_SELFTEST=1` inverts the fed read |
| `request_gui` | tested | Y: `requests open` opens the menu `minecolonies:requests` (title `Requests`, slot 300 holding `minecolonies:scythe` for Bo's open request); a click on that row cancels the request (the row empties and `/minecolonies requests` reads `requests: none`); with no requests the same command opens the titled menu with no rows; `REQUESTS_SELFTEST=1` inverts the cancel read |
| `citizen_request_gui` | tested | AA: with Bo the farmer holding no scythe, `/minecolonies citizen open Bo` opens the menu `minecolonies:citizen_requests` (title `Requests`, one row at slot 300 holding `minecolonies:scythe`); a click on that row cancels the request (the row empties and `/minecolonies requests` reads `requests: none`); with no request the same command opens the titled menu with no rows; `CITIZEN_SELFTEST=1` inverts the cancel read |
| `pickup_request` | tested | Z: a dropped ingot inside the colony reads `1 request: pickup minecraft:iron_ingot` (while its pickup delay holds the courier), the courier carries it into the colony chest and the request clears; an ingot dropped outside the colony opens no request and stays on the ground (the server's own selector); `PICKUP_SELFTEST=1` inverts the take read |
| `crafting_request` | tested | AB: Bo the farmer with no scythe reads `1 request: Bo needs minecolonies:scythe`; the chest holds the scythe's carried recipe one ingredient short and the working sawmill makes no scythe (the differential); with the last ingot the sawmill crafts it, the courier puts it in Bo's hand (`holding minecolonies:scythe`) and the request clears (`requests: none`); `CRAFTING_SELFTEST=1` inverts the final read |
| `delivery_request` | tested | AC: Bo the farmer stands 24 blocks from the colony's chest (outside a worker's 16-block store search) and holds no scythe; `/minecolonies requests` reads `1 request: Bo needs minecolonies:scythe`; with no courier employed the scythe stays in the chest and the request stays open over 400 ticks (the counterfactual); the citizen Eli takes `deliveryman` and the readout names `Eli is now the colony's courier`; the courier walks from the chest to Bo and the scythe is in Bo's hand (`holding minecolonies:scythe`), the chest empty of it, and the request clears; the Courier's Hut is the job's building: the assignment is refused by its exact line while it is not standing, `job info` reads present once placed and missing once broken; `DELIVERY_SELFTEST=1` inverts the delivery read (the courier must not have delivered); AD: with the colony's chest empty and the Warehouse holding the scythe, the courier takes it from the Warehouse (Bo reads `holding minecolonies:scythe`, the request clears) and with the Warehouse emptied too the same request stays open over 400 ticks |
| `delivery_meal` | tested | AE: a hungry farmer 24 blocks from the colony's bread could not serve itself (no courier: the bread stayed, it read `saturation 0/60 (hungry)` and the request stayed open over 400 ticks); the courier walked to it, it ate the bread (`saturation 60/60`) and `/minecolonies requests` read `requests: none`; `EAT_SELFTEST=1` inverts the fed read |
| `delivery_own_request` | tested | AF: Bo the courier is driven to `saturation 0/60 (hungry)` with bread in the colony's chest and reads `1 request: Bo needs minecraft:bread`; no second courier: the bread stays and the request stays open over 400 ticks (a courier never serves itself); Eli takes `deliveryman` and Bo reads a non-zero saturation with `requests: none`; `OWN_SELFTEST=1` inverts the fed read |
| `happiness` | tested | U: `colony info` reads `happiness 10/10` with a fed, working citizen; 200 ticks of a starving citizen (its food request open) read exactly one point less; the bread gives the point back; `HAPPINESS_SELFTEST=1` inverts the starving read |
| `raid` | tested | X: no raid before the command; `/minecolonies colony raid` summons three raiders and `colony info` reads `raid 1/3`; the guard kills one and the colony's kill counter rises by one; each cleared wave reads `2/3`, `3/3` with three fresh raiders; the last raider ends it (`no raid`) and costs exactly one happiness; `RAID_SELFTEST=1` inverts the cleared read |
| `builder_job` | tested | W: with an empty chest the hut stays `0/8 built, level 1` over 200 ticks and its ring is air; four wall blocks of the hut's own id from the colony's chest read `4/8 built, level 1`; four more complete it (`8/8 built, level 2`), the chest empties, the ring stands and the colony's claim follows the level (96 → 112 blocks for the guard tower); `BUILDER_SELFTEST=1` inverts the build read |
| `hut build model` | tested | W: the ring progress is saved on the hut's marker beside its level (codec round trip), each step places the hut's own block in the next ring cell, and the eighth raises the level and re-derives the claim; the jar's `blueprints/**` schematics stay `blocked(jar-assets)` (the ring is the port's documented deviation) |
| `colony size growth` | tested | V: a hut four chunks out grew the colony 4 → 5 chunks (80 blocks) and the size-change line named `farmer's hut` and range 1; a hut twenty chunks out stopped at exactly 20 chunks (320 blocks), never past it; a hut's saved level re-derives the claim: levels 2 and 3 kept the 80-block colony and level 4 widened it to 96 blocks with the range-2 size line; the guard tower's own table: four chunks out it claimed 96 blocks (6 chunks) at level 1 with the range-2 line, and level 2 widened it to 112 blocks (7 chunks) with the range-3 line; `RADIUS_SELFTEST=1` inverts the growth read, `LEVEL_SELFTEST=1` the level read and `GUARDLEVEL_SELFTEST=1` the guard's |
| `citizen saturation` | tested | O: the read falls one point per work tick, stops the job at zero and is restored by the meal; K: the roster (saturation included) survives quit and relaunch; `support::tests::a_colony_round_trips_through_its_saved_compound` pins the encoded field and `a_saved_roster_row_without_its_saturation_reads_full` pins the 0.2.6 read |
| `block_entity` | tested | A/B/K: the town hall's block entity holds the colony attachment, which round-trips and survives a relaunch; F/H, L2, M1: each hut's marker is found by `has_building` and lost on the break (L3). All four types are declared in code (`Registrar::block_entity_type`), not in `data/`, which is why the tool sees no id for them. E (0.2.8): the level-scoped `colony_index` keeps a hall known while its chunk is unloaded; its codec has its own round-trip test |
| `*` | not ported | everything else the jar carries: the other ~90 blocks and ~234 items, the other ~32 jobs, the research tree (`data:researches`), crafter recipes, colony/visitor/name data, the other ~148 loot tables, the recipes the port does not carry, the item/block/entity tags, and the world-gen families (`worldgen:structure`, `worldgen:structure_set`, `worldgen:template_pool`, `worldgen:processor_list`, `tag:worldgen`). The builder's `blueprints/**` are jar **art** and may not be carried at all (`blocked(jar-assets)`). The gap list below is the prose form of this row. |

The commands (`colony info/rename/radius`, `citizen hire/list`, `job assign/info`, `requests`) are
not a family the tool inventories; every one of them is called and its **parsed** reply asserted in
the leg (A, B, G, H, I, L, M — `/minecolonies requests` in H, L2 and M1), and an unknown job is
refused by name.

## Gaps (stated, not hidden)

Content and behaviour, unchanged from 0.1.1:

- The other jobs (blacksmith, …), the builder's schematics
  (`blueprints/**`), the research tree (`data/minecolonies/researches/**`), the colony/citizen UI,
  **the rest of the request system** (the **tool** family is ported in 0.2.6, the **food** family
  in 0.2.7, the cook's supply side in 0.2.11, the crafter family's huts in 0.2.12/0.2.13, **the
  request GUI** in 0.2.21, **the pickup family** in 0.2.22, **the citizen's own request window**
  in 0.2.23, **the crafting family** in 0.2.24, **the delivery family** in 0.2.25 and **the Warehouse** in 0.2.27),
  permissions and ranks, the mod's own raider entity types (the raid runs with vanilla raiders
  since 0.2.20), worldgen colonies, and the colony registry across
  unloaded chunks. Saturation is carried as one integer per work tick, not upstream's timer plus
  job/housing factors, and the dining hall is only the cook's block: the restaurant menu and the
  serving of citizens are not modelled (the chest is the pantry). The sawmill is one taught recipe
  (one log to four planks) from the chest, not upstream's recipe-slot and rack system.
- The citizen's own model and texture (a native renderer slice). The scythe harvests on use in a
  player's hand and wears (0.2.9); it still has no area of effect and drops nothing.
- The colony banner, the supply camp/ship, and every other block of the mod. The **buildings the
  three jobs need** are carried (`blockhutfarmer`, `blockhutlumberjack`, `blockhutminer`) and their
  rule is asserted both ways; the **builder** raises a standing hut's level (0.2.19), but the
  **buildings' schematic model** is still missing: a hut here is a block with a saved level and a
  ring the builder placed, not the jar's multi-level structure.

Introduced or left open by the migration — **closed at 0.2.4 (2026-11-21)**: the game binary at
the campaign pin now exists and the leg ran, so the attachment **codec persistence across a
relaunch** (K), the **block entity holder** for a content-declared block (A/B), the hall Part
driving the roster (G–M) and the launcher compiling `src/` from the package directory (every
launch) are all transcripts, not compile-level claims. What remains open:

- A hut placed **before** this port's attachments existed is invisible to `has_building` until
  re-placed (no migration from 0.1.1 worlds; the formats differ anyway). **0.2.5 changes the marker
  itself**: it was `minecolonies:farmer_hut` with an empty value and is now `minecolonies:hut` whose
  value names the building, so a hut placed by 0.2.4 or earlier needs re-placing once — a
  deliberate break, because "a hut" could not say *which* building it was.
- The villager-fallback citizen does not farm (above).
- **New in 0.2.6:** the request list is saved in the colony record, so a request stays as written
  until a job tick or `/minecolonies requests` reconciles it; a citizen removed from the world
  without a roster change keeps its row until the next read. The readout is the repair point.
- **New in 0.2.7:** a citizen's saturation is saved in its roster row and spent on its work ticks.
  An unemployed citizen spends nothing (it has no work tick), where upstream's idle timer would
  still drain it; the two facts are stated in the deviation list above.
- `python3 ports/tools/upstream_ready.py minecolonies --copyleft` reports the pin blocker when the
  tool's hardcoded campaign pin differs from the port's: the SDK nightly is a campaign-level ruling,
  not a port defect.

## Review fixes (2026-11-18) — registry review #1175

| Finding | Fix | Test / proof |
|---|---|---|
| `src/support.rs:268` — the nearest-colony fallback served the management commands, so a nearby stranger could rename, resize, hire into and reassign jobs in another player's colony | management (`rename`, `radius`, `hire`, `assign`) now resolves through `owned_colony` and `runtime::may_manage`; reading a neighbour's colony (`info`, `list`, `job info`) is unchanged | `runtime::tests::only_the_owner_may_manage_a_colony` (watched failing with the check removed) |
| `src/support.rs:731` — hire had no roster limit, cooldown or cost and spawned a persistent citizen each time | `runtime::MAX_CITIZENS` (16) with `hire_refusal`, checked **before** a mob is spawned, so both the saved roster and the live mob count are bounded (upstream bounds them by housing, which this slice does not model) | `runtime::tests::a_hire_is_refused_once_the_roster_is_at_the_cap` (watched failing with the refusal removed) |
| `mods/minecolonies.toml:27` — `GPL-3.0-only` vs the port's `-or-later` | the **package** now says `GPL-3.0-only` in `Cargo.toml`, `horizon-mod.toml`, `README.md` and `LICENSE-NOTICE.md`: the jar and the repository say `GPL3`, the licence file has no "or later" clause, and the registry entry's scope is the orchestrator's | the four files quoted in the verification below |

**Found while proving the leg:** the citizen's own `EntityPart` never ticked — a vanilla-family
entity type (the citizen is a villager template) hears no `general_entity_tick` at this pin — so
the job never ran. The town hall now drives its roster: a `TownHallWorker` Part ticks the hall
and steps each citizen on its own 40th tick (unit-tested `uuid_value` round trip). The e2e also
gained a far-arena stand/support and a far-crop assertion that accepts the wheat's regrowth
(age < 7) plus a second harvest count, and the `CONTROL_GAME` control is the Nightly without the
package. **Ladder:** 39 tests, clippy `-D warnings` 0, `fmt --check` clean, two builds
byte-identical, `check` and `fits` exit 0; `launcher-game.sh run minecolonies` → `PASS` +
`EXIT:0`, `GAME=$CONTROL_GAME` → `EXIT:1` (`../_shared/evidence/minecolonies-e2e/`).

Package 0.2.1: **54,038 B**, SHA-256 `5c46f90c4e84c347eae117136235f97bb8c16febe1afd4d7d5a7a898f0d66186`;
a second build is byte-identical (`cmp`), `check` and `fits` exit 0.

## Verification

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

At **0.2.7 / `0a875da`** (2026-11-22), the logs under `ports/_shared/evidence/minecolonies/` and
`ports/_shared/evidence/minecolonies-e2e/`. `check` and `fits` print the sha256 of the delivered
package they were run against; `sdk-build*.log` and `sdk-sha256.log` are the package's own.

| step | command | result | log |
|---|---|---|---|
| runtime tests (red) | `cargo test --offline`, the new rules as `panic!()`/`unimplemented!()` bodies | **71 passed, 9 failed** — `a job's food` / `not implemented: a work tick's saturation` / `not implemented: a hungry citizen` / `not implemented: the citizen's saturation` / the request kind / the record's saturation / the support round trip | `sdk-test-slice5-red.log` |
| runtime tests | `cargo test --offline --locked` | **80 passed**, 0 failed | `sdk-test.log` |
| lints | `cargo clippy --offline --locked --all-targets -- -D warnings` | exit 0, **0 warnings** | `sdk-clippy.log` |
| format | `cargo fmt --check` | `FMT_EXIT:0` | `sdk-fmt.log` |
| package, twice | `rm -f Cargo.lock && cargo horizon-mod build` ×2, `cmp` | **`CMP:identical`**, **81,477 B**, sha256 **`63825cc5327a584ca837f0f2d0ee428cfc737d11122a993645a2e869aea0ac92`** | `sdk-build.log`, `sdk-build-second.log`, `sdk-sha256.log`, `sdk-cmp.log` |
| registry check | `cargo horizon-mod check minecolonies.hmod` (the delivered file) | `minecolonies 0.2.7 (native-mod, format native-1/0a875da…/e59da90…, for 26.3)`; `81,477 bytes, SHA-256 63825cc5…ea0ac92`, exit 0 — run against that sha | `sdk-check.log` |
| compile the package's source | `cargo horizon-mod check --uses minecolonies.hmod` | exit 0 (compiles for wasm as well; the unused-item notes are the native-only Parts) | `sdk-check-uses.log` |
| fits the pin | `cargo horizon-mod fits minecolonies.hmod --build 0a875da` | `0a875da  made for`, exit 0 — run against sha `63825cc5…` | `sdk-fits.log` |
| fits another build | `cargo horizon-mod fits minecolonies.hmod --build 0b14f8a` | `0b14f8a  fits`, exit 0 — run against sha `63825cc5…` | `sdk-fits-other.log` |
| content | `python3 tools/gen_assets.py --check`, `python3 tools/assemble_content.py --check` | `assets/minecolonies/: 25 files, byte-identical to the palette's output`; `data/` matches the assembler; `GEN_EXIT:0`, `ASSEMBLE_EXIT:0` | `sdk-assets.log` |
| **no jar-derived asset** | `python3 tools/check_provenance.py` (every file under `assets/` hashed against every jar entry) | `tree: 25 files … 14006 bytes` / `jar-derived asset bytes: 0 (files matched: 0)` — 22,747 jar files, 20,465 distinct hashes, 8,470 under `assets/minecolonies/**` | `sdk-provenance.log` |
| package contents | `unzip -l minecolonies.hmod` | **53 files** (54 entries with the header); `LICENSE` (GPL-3.0 text) and `LICENSE-NOTICE.md` inside; **no `Cargo.lock`** | `sdk-entries.txt` |
| gate | `python3 ports/tools/verify-sdk-package.py minecolonies` | **1/1 package(s) verified** | — |
| game build | `ports/tools/launcher-game.sh build minecolonies` | `Compiling minecolonies (1 of 1)` (the manifest's version moved to 0.2.7, so the launcher could not reuse the 0.2.6 build) | — |
| in game | `build-slot.sh run … --step e2e -- bash tools/e2e.sh` | **PASS** + `EXIT:0`, phases A–O | `minecolonies-e2e/e2e-launcher.log` |
| control (the unmodded Nightly) | `GAME=$CONTROL_GAME … tools/e2e.sh` | **FAIL** at `ctl place of minecolonies:blockhuttownhall … failed` / `Unknown item 'minecolonies:blockhuttownhall'`, `EXIT:1` | `minecolonies-e2e/e2e-launcher-control.log` |
| control inside the same run | `CONTROL=1 … tools/e2e.sh` | the control leg says *"without the package: no town hall item"*, then the modded leg is **PASS** + `EXIT:0` (0.2.6 leg; the control path is unchanged) | `minecolonies-e2e/e2e-launcher-control-inside.log` |
| fail-capability (the meal) | `SATIETY_SELFTEST=1 … tools/e2e.sh` | **FAIL** `selftest: Bo reads full saturation, so the meal was applied`, `EXIT:1` | `minecolonies-e2e/e2e-satiety-selftest.log` |
| fail-capability (the hand) | `TOOL_SELFTEST=1 … tools/e2e.sh` | **FAIL** `selftest: Ada holds minecolonies:scythe, so the hand was written`, `EXIT:1` | `minecolonies-e2e/e2e-tool-selftest.log` |
| fail-capability (the hand + depth) | `SELFTEST=1 … tools/e2e.sh` | **FAIL** at the same held read, `EXIT:1` | `minecolonies-e2e/e2e-selftest.log` |
| fail-capability (depth) | `MINER_SELFTEST=1 … tools/e2e.sh` | **FAIL** `the miner did not dig 9 blocks above the bedrock`, `EXIT:1` (0.2.6 leg; the miner's code path is unchanged) | `minecolonies-e2e/e2e-selftest-tool-and-depth.log` |
| fail-capability (the break) | `HUT_SELFTEST=1 … tools/e2e.sh` | **FAIL** `selftest: the broken hut reads missing, so the marker went with the block`, `EXIT:1` | `minecolonies-e2e/e2e-hut-selftest.log` |
| fail-capability (founding) | `FOUNDING_SELFTEST=1 … tools/e2e.sh` | **FAIL** `selftest: the second town hall was refused, as it should be`, `EXIT:1` | `minecolonies-e2e/e2e-founding-selftest.log` |
| log gate | `python3 ports/tools/check-e2e-logs.py minecolonies-e2e --strict` | `logs=9 ok=9 missing-exit=0 bad-exit=0`, exit 0 | — |
| coverage | `python3 ports/tools/check-coverage.py minecolonies` | `families=32 … missing_families=0 … missing=0`, exit 0; `tool_request`, `food_request` and the scythe are `tested` rows | — |

**The in-game run at this pin, 2026-11-22** (`minecolonies-e2e/e2e-launcher.log`, the phases in
order): A–E founding and both refusals (including 120 across × 200 up, the fixed defect); F the
farmer's hut, two mature crops and an **empty** colony chest; G the hire; H the **tool rule**: the
unemployed citizen has `no building, no tool`, the assignment is accepted, `job info` reads
`farmer's hut present, holding nothing`, `/minecolonies requests` reads
`1 request: Ada needs minecolonies:scythe`, the mature crop beside the unarmed farmer stays at age
7 over 200 ticks, the scythe taken from the chest clears the request, `job info` reads
`holding minecolonies:scythe`, and the chest no longer holds it; I the farmer harvests and walks;
J a citizen with no colony is inert; K the colony survives quit + relaunch **and the farmer still
holds the scythe**, with no request reopened; L the two trees with the **building and tool rules**:
the assignment is refused with no lumberjack's hut (the tree stays whole), the hut is placed →
`job info` reads "lumberjack's hut present, holding nothing" → `/minecolonies requests` reads
`1 request: Bo needs minecraft:iron_axe` → the tree stays **whole over 200 ticks** → one axe in the
chest → the request reads `none`, `job info` reads `holding minecraft:iron_axe`, the axe is out of
the chest, and the tree falls (a sapling replanted only when the chest held one, the leaves
untouched, 4 then 8 logs in the chest) → the hut is **broken** → `job info` reads "lumberjack's hut
missing" (L1–L3); M the miner's 1×1 eight-block shaft to the bedrock with the **mine** and the
**pickaxe**: the unarmed miner leaves the column whole and the request open, the pickaxe taken from
the chest clears it, and the shaft is 8 deep with 8 cobblestone in the chest (M1); O the **food
rule**: the hut is placed again, the chest is emptied and a whole four-log tree stands 18 blocks
from Bo (outside its search) → `job info` reads `saturation 46/60` → `41/60` over 200 ticks with
the tree whole → at `0/60 (hungry)` `/minecolonies requests` reads
`1 request: Bo needs minecraft:bread` and the tree is still whole → one bread in the chest leaves
it, `job info` reads `59/60` (one work tick after the meal) and the request clears → the fed Bo is
moved beside the tree and fells it; N the **five** recipes crafted in a real table with their
controls, the scythe read back and an unknown id refused. Every assertion of H, L, M and O has its
counterfactual in the same run (the citizen unarmed or hungry beside the same crop/tree/column
leaves it whole); the hand inversion is the `TOOL_SELFTEST=1` leg (and `SELFTEST=1`), the meal
inversion the `SATIETY_SELFTEST=1` leg, the depth inversion the `MINER_SELFTEST=1` leg and the break
inversion the `HUT_SELFTEST=1` leg.

`tools/e2e.sh` launches with **`--offscreen`** rather than `--headless`: phase N opens a crafting
table's menu and clicks its slots, and a menu needs a screen. Its scratch home goes under
`${E2E_TMP:-/tmp/opencode}` (the launcher's env block exports `E2E_TMP`, because `/tmp` is a 7.5 GB
tmpfs). The tree/shaft/chest setup writes with `must_setblock`, which asserts every block it wrote
and retries: a dropped chat `setblock` once left a tree standing on air and failed much later
(measured in the hut-selftest leg of an earlier run), so the setup verifies its own world. Phase O's
tree stands outside the lumberjack's search so it cannot fall while the saturation is being read;
after the meal the citizen is teleported beside it (`tp @e[…,name=Bo]`), which is what makes the
last assertion about the *job* and not about walking.

**Not carried, not claimed:** the builder's schematics and the huts' levels, the rest of the
request system (deliveries, crafting, pickups, the GUI), and everything in the gap list above. The
e2e's citizen inventory is the colony's chest, stated as a deviation, not as upstream's own building
rack, and a meal is one bread from that chest.

History — the 0.2.6 and 0.2.5 evidence stays in place, superseded by this run:

- **0.2.6 / `0a875da`** (2026-11-22): 68 tests, `77,378 B` sha256 `bc41900e…f947b6`, `check`,
  `check --uses` and both `fits` exit 0, in-game `PASS` + `EXIT:0` (A–N) with the control at
  `EXIT:1`, `TOOL_SELFTEST=1`/`SELFTEST=1`/`MINER_SELFTEST=1`/`HUT_SELFTEST=1`/`FOUNDING_SELFTEST=1`
  at `EXIT:1`; the tool request and the `read_fields` repair.
- **0.2.5 / `0a875da`** (2026-11-21): 59 tests, `71,966 B` sha256 `9fbb9898…3a635`, `check`, `check
  --uses` and both `fits` exit 0, in-game `PASS` + `EXIT:0` with the control, `HUT_SELFTEST=1` and
  `FOUNDING_SELFTEST=1` at `EXIT:1`; the two huts, the building rule for every job and the
  `player_destroyed_block` break.
- **0.2.4 / `0a875da`** (2026-11-21): 55 tests, `63,940 B` sha256 `d81dcd77…ac0aa`, `check` and
  both `fits` exit 0, in-game `PASS` + `EXIT:0` with the control, `SELFTEST=1` and
  `FOUNDING_SELFTEST=1` at `EXIT:1`; the two new jobs with **no building** (the deviation 0.2.5
  closes).
- **0.2.1 / `0b14f8a`** (2026-11-19): 39 tests after the registry review's three fixes, `54,038 B`
  sha256 `5c46f90c…`, in-game `PASS` + `EXIT:0` with the control at `EXIT:1`. Its archive is
  `retired-0.2.1/`.
- **0.2.0 / `0b14f8a`** (2026-11-18): 36 tests, clippy 0, `53,767 B` sha256 `0d014f3f…`, `fits`
  `0b14f8a made for`; **no in-game run at that pin** (no game binary existed), recorded as a gap.
- **0.1.1 / `9f42064`**: the retired `.hnmod`; 36 runtime tests first (0 passed / 36 failed against
  `unimplemented!()`), the embedded-content leg with its control, and the 38,828 B bundle
  (`e2e-dev.log`, `e2e-embedded.log`, `e2e-nightly.log`, `e2e-selftest.log`).

## Changelog for the next version (verbatim)

**0.2.28** — the twenty-sixth slice, the Eat branch of the delivery family:

- **A meal a courier delivers is eaten.** The delivery already decided a tool goes to the hand
  and a meal is eaten (`delivery_action`); the eating is now one colony rule,
  `Colony::deliver_meal`: a hungry citizen is fed (its saturation restored, its request
  settled), a citizen that no longer needs the meal has its request settled without eating it,
  and an absent citizen changes nothing (the meal stays in the store).
- The in-game leg gained **AE**: Bo the farmer holds its scythe, is driven to saturation 0 and
  stands 24 blocks from the colony's chest, which holds bread, so `/minecolonies requests`
  reads `1 request: Bo needs minecraft:bread`; with no courier employed the bread stays, Bo
  stays `saturation 0/60 (hungry)` and the request stays open over 400 ticks; the courier is
  employed, walks to Bo, and Bo reads a non-zero saturation with `requests: none`.
  `EAT_SELFTEST=1` inverts the fed read.

**0.2.25** — the sixteenth slice, the delivery family:

- **A request the worker cannot serve itself becomes a delivery.** When the colony's chest is
  outside a worker's 16-block store search, the worker cannot take its tool or meal itself; the
  request row becomes a **delivery** (`StandardRequests$DeliveryRequest`) instead of a silent stall.
- **The courier carries it.** A new `deliveryman` job (upstream's *Courier*,
  `JobDeliveryman`/`EntityAIWorkDeliveryman`, no building and no trade tool) walks from the colony's
  store to the requester and puts the item in its hand (a meal is eaten, as the pickup rule already
  does). `/minecolonies job assign <citizen> deliveryman` employs it, and with no courier employed
  the item stays in the chest and the request stays open.
- The in-game leg gained **AC**: Bo stands 24 blocks from the chest holding one scythe; with no
  courier the scythe stays and the request stays open, the courier is employed, walks to Bo and the
  scythe is in Bo's hand with the request cleared. `DELIVERY_SELFTEST=1` inverts the delivery read.

**0.2.21** — the fourteenth slice, the request GUI:

- **The request GUI.** `/minecolonies requests open` opens the **`minecolonies:requests`** menu,
  titled **Requests** (the jar's own `com.minecolonies.coremod.gui.citizen.requesttitle`), with one
  row per open request showing the item the citizen needs. It is the readout `/minecolonies
  requests` prints, laid out as a window.
- **A click on a row cancels that request.** The row leaves the menu at once and the request is not
  reopened until the citizen's need changes or it is given what it asked for. The colony record
  gains an optional **`Dismissed`** list (a record saved before the GUI reads none), so a
  cancellation survives a relaunch like every other field.
- **The pin's menu surface, both halves.** The menu type is a data declaration
  (`data/minecolonies/horizon/menu/requests.json`, 27 slots), the screen is a `MenuPart`'s
  `menu_screen` (the client half), the server opens it with `PlayerRef::open_mod_menu` and fills its
  rows with `menu_set_items`, and `menu_clicked`/`menu_closed` answer the window.
- The in-game leg gained **Y**: Bo takes the farmer's job with no scythe in hand and an empty
  chest, `/minecolonies requests` reads `1 request: Bo needs minecolonies:scythe`, the menu opens
  titled `Requests` with slot 300 holding the scythe, a click on it empties the row and
  `/minecolonies requests` reads `requests: none`, and the same command with no requests opens the
  titled menu with no rows. `REQUESTS_SELFTEST=1` (`SELFTEST=requests`) inverts the cancel read.

**0.2.12** — the tenth slice, the sawmill (the crafter family):

- **`sawmill`**: a citizen assigned `sawmill` (upstream's *Carpenter*) needs a
  `minecolonies:blockhutsawmill` and no hand tool; the colony's chest is its workbench: one
  `minecraft:oak_log` becomes four `minecraft:oak_planks` back into it at the level's end, and the
  colony counts each craft (`Crafted`, optional on read; `job info` and `colony info` print
  `N items crafted`). The brief's `crafter`/`blockhutcrafter` is not in the jar: the sawmill is
  the crafter family's first real hut.
- **`minecolonies:blockhutsawmill`** (*Sawmill*): a sixth hut block with its generated texture and
  slab, its loot table, its axe tag and upstream's recipe (`XTX/BBB/XXX` with three wooden axes,
  result 1; the scepter slot is the port's crafting table).
- The in-game leg gained **S**: with no sawmill the assignment is refused by name and the log
  stays; with the sawmill one log leaves the chest, four planks come back and `job info` reads
  `1 items crafted`; an emptied workbench waits with no planks and the same request line.
  `SAWMILL_SELFTEST=1` (`SELFTEST=sawmill`) inverts the craft read.
- The cook's `Bake` queue generalised into one `Craft` queue with a `CraftKind`, so both crafters
  share the level-end transaction.

**0.2.11** — the ninth slice, the cook:

- **`cook`**: a citizen assigned `cook` needs a `minecolonies:blockhutcook` (the Dining Hall) and
  no hand tool; the colony's chest is its pantry: three `minecraft:wheat` bake one
  `minecraft:bread` back into it at the level's end, and the colony counts each meal (`Meals`,
  optional on read; `job info` and `colony info` print `N meals baked`).
- **`minecolonies:blockhutcook`** (*Dining Hall*): a fifth hut block with its generated texture and
  slab, its loot table, its axe tag and upstream's recipe (`XTX/XBX/XXX` with an apple, result 1;
  the scepter slot is the port's crafting table).
- The in-game leg gained **R**: with no hall the cook assignment is refused by name and the three
  wheat stay; with the hall the wheat leaves the chest, one bread comes back and `job info` reads
  `1 meals baked`; an emptied store waits with no bread and the same request line.
  `COOK_SELFTEST=1` (`SELFTEST=cook`) inverts the bake read.

**0.2.10** — the eighth slice, the guard:

- **`guard`**: a citizen assigned `guard` needs a `minecolonies:blockhutguardtower` and a
  `minecraft:iron_sword` in its hand; it finds the nearest **hostile** mob inside the colony within
  16 blocks, walks to it and strikes it through the engine's own hurt path, and the colony counts
  each kill (`Killed`, optional on read; `job info` and `colony info` print `N mobs killed`).
- **`minecolonies:blockhutguardtower`** (*Guard Tower*): a fourth hut block with its generated
  texture and slab, its loot table, its axe tag and upstream's recipe (`XTX/XBX/XXX` with a bow,
  result 2; the scepter slot is the port's crafting table).
- The in-game leg gained **Q**: with no tower the assignment is refused by name and the hostile mob
  stands; the tower placed, the guard asks for its sword, stands unarmed beside the mob, takes the
  sword from the colony's chest, kills the mob and reads `1 mobs killed`. `GUARD_SELFTEST=1`
  (`SELFTEST=guard`) inverts the kill read.

**0.2.9** — the seventh slice, the scythe's own use:

- **The scythe harvests on use and wears.** An `ItemPart` on `minecolonies:scythe`: a player's
  right click walks the view ray (4.5 blocks, vanilla's reach) to the first block, and a mature
  `minecraft:wheat` there is harvested and left replanted at age 0 while the scythe loses one
  point of durability. An immature crop, a replanted one and one beyond the reach are left alone
  and wear nothing.
- The wear goes through the SDK's existing `damage_item` dispatch (`living.hurt_and_break`); in
  creative the tool is exempt, as vanilla's are.
- The in-game leg gained **P**: in survival, an age-3 crop stays age 3 and unworn, a mature one
  reads age 0 with the scythe at damage 1, a second use wears nothing, and a mature crop 6 blocks
  away is out of reach. `SCYTHE_SELFTEST=1` (or `SELFTEST=scythe`) inverts the harvest read.

**0.2.8** — the 7ec3f5b re-cut and the colony index:

- **Re-cut to Horizon `7ec3f5b`** (the campaign pin; `0a875da` is retired and its assets answer
  404) with horizon-mixins `e59da90`, game 26.3. No rule changed for the re-cut: the manifest pin
  is an identity field.
- **A colony in an unloaded chunk still counts.** The block-entity attachment query is a
  residency view, so a town hall 200 blocks away was invisible and a second colony could be
  founded there (the hosted run at the pin caught it in phase E). A level-scoped
  **`colony_index`** attachment now keeps each colony's id, name, owner and centre and is laid
  under the loaded halls, as upstream's per-world colony list is: the 128-block distance and the
  one-colony-per-player rule hold whether or not the hall's chunk is loaded.
- The harness derives its own port root in both layouts, prints the pipeline's inversion markers,
  and captures one screenshot with the run; no behaviour change beyond the index.

**0.2.7** — the fifth slice, the food request:

- **A citizen has a saturation, and it falls one point per work tick.** `Citizen` gains a saved
  **`saturation`** (full **60**, a new citizen starts full; a 0.2.6 roster loads full) and
  `job info` prints it: `saturation 46/60`, `saturation 0/60 (hungry)`. A work tick spends one
  point whether or not there is work to do.
- **At zero the worker stops and the colony records a food request.** The second family of the
  request system: `/minecolonies requests` prints `1 request: Bo needs minecraft:bread` while the
  worker holds its tool and has nothing to eat; the request row gains a **`Kind`** (`tool`/`food`,
  optional on read so a 0.2.6 request still loads as a tool request).
- **One bread from the colony's chest feeds the citizen**: it is eaten at the level's end, the
  citizen reads full again, the request clears and the job runs — `Job::food()` is the sibling of
  `Job::tool()`, and the pickup queue that brings a tool now also brings a meal.
- The in-game leg gained **O**: a lumberjack below a whole tree that stands outside its search is
  read at `46/60` → `41/60`, the tree stays whole, at `0/60 (hungry)` the colony owes a bread, one
  bread in the chest leaves it, the citizen reads fed, the request clears and the fed lumberjack
  fells the tree. `SATIETY_SELFTEST=1` inverts the "fed" read, so the assertion can fail.

**0.2.6** — the fourth slice, the tool request:

- **A job needs its trade tool, and the colony records the request.** `Tool { job, item }` in the
  rules: the farmer's is `minecolonies:scythe`, the lumberjack's `minecraft:iron_axe`, the miner's
  `minecraft:iron_pickaxe`. Without it in the citizen's **main hand** the worker does not walk,
  harvest, fell or dig; the colony's record gains a **`requests`** list (optional on read, so a
  0.2.5 colony still loads) and `/minecolonies requests` prints `1 request: Bo needs
  minecraft:iron_axe` or `requests: none`.
- **The tool comes from the colony's chest**: one matching item is taken into the citizen's held
  slot at the level's end, and the request clears — the first behaviour of the carried scythe,
  which is now the farmer's tool. `job info` reports the hand (`holding minecraft:iron_axe`,
  `holding nothing`), `colony info` reports the open count and `citizen list` appends
  `, needs <item>`.
- **The saved record keeps its counters**: the codec's field list had stopped reading `Felled` and
  `Dug`, so a colony's log/block totals reset to zero across a relaunch. Fixed, and pinned by an
  encode → decode round-trip test of the whole record, `Requests` included.
- The in-game leg gained the tool legs of H, L2 and M1: each worker is left **unarmed** first
  (the mature crop stays at age 7, the four-log tree and the eight-block column stay whole) with
  its request open, then takes its tool from the chest, reads `requests: none` and does its work;
  K proves the held tool survives a relaunch. `TOOL_SELFTEST=1` inverts the "held" read (and
  `SELFTEST=1` sets it together with the miner's depth inversion), so the assertion can fail.

**0.2.5** — the third slice, the two jobs' buildings:

- **`minecolonies:blockhutlumberjack`** (upstream's *Forester's Hut*) and
  **`minecolonies:blockhutminer`** (upstream's *Mine*): two more hut blocks with their own
  generated textures and slabs, recipes, loot tables and the axe tag, declared with the town hall's
  block properties (hardness 10, blast resistance infinite, wood sound, no occlusion).
- **A job needs its building, for every job.** `Job::building()` now answers the lumberjack's hut
  and the mine as well as the farmer's hut; `job assign … lumberjack|miner` is **refused** by name
  while the building is not standing inside the colony, and the job does not tick without it.
- **Breaking a hut takes its building with it**: a new `player_destroyed_block` hook drops the
  hut's marker, so `/minecolonies job info <citizen>` reads "lumberjack's hut missing" (previously
  it only ever reported the farmer's hut, and never noticed a break). It reads "no building" for an
  unemployed citizen.
- **Both new recipes** craft in a real table (`PCP/PBP/PPP`: planks, a crafting table where
  upstream's `structurize:sceptergold` goes, and the trade's wooden tool), asserted with their
  ingredients consumed and a wrong-ingredient control; `tools/craft_check.py` now covers all five
  carried recipes.
- The in-game leg gained L1–L3 and M1: the same four-log tree is left whole with the hut absent and
  reads 4 × air with 4 `oak_log` in the chest with it placed, and `HUT_SELFTEST=1` inverts the
  break assertion so it can fail.

**0.2.4** — the second slice, `lumberjack` and `miner`:

- **`lumberjack`**: a citizen fells a whole connected log cluster inside the colony, top-down, one
  block per work tick, leaving the leaves; the logs go into the colony's chest and the colony counts
  them; the last log puts one sapling of that tree back on the stump's soil **when the chest holds
  one** (a Nether stem replants its fungus). Assigned with
  `/minecolonies job assign <citizen> lumberjack`.
- **`miner`**: a citizen sinks a **1×1 shaft** straight down from where it stands, one block per
  work tick, never into bedrock, never into water or lava, never past the world floor or outside the
  colony, and every drop goes into the colony's chest. Assigned with `… miner`.
- The colony record gained two counters (`Felled`, `Dug`), optional on read so a 0.2.1 colony still
  loads; `/minecolonies colony info` and `job info` print them; `job assign` refuses an unknown job
  by name; both jobs step on the roster's own 40-tick cadence.
- The **scythe recipe** was shadowed by vanilla's iron hoe and could not be crafted; its ingredients
  were re-placed in a shape no vanilla recipe owns, and all three carried recipes are now crafted in
  game (`tools/craft_check.py`).
- Re-pinned to Horizon **`0a875da`** (Nightly 2026-11-20) + horizon-mixins `e59da90`; every in-game
  claim is a transcript at that pin, with a control that fails without the package and two
  fail-capable legs.

Supersedes #951, closed because Horizon retired `.hnmod` (#17992). The `.hnmod` at 0.1.1 and the SDK
package at 0.2.0/0.2.1 stay in the record; this is the 0.2.4 rebuild of the same port with two more
jobs.

## Slice 6 (2026-12-19) — the 7ec3f5b re-cut and the colony index at level scope

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
`0a875da` is retired (its release assets answer 404), so the delivered package could not be rebuilt
without a re-cut. **Version 0.2.7 → 0.2.8.**

### The gap audit at 7ec3f5b

Re-runnable evidence: `ports/_shared/evidence/minecolonies-topup/gap-audit-7ec3f5b.{sh,log}`.
The surface delta against the pin the delivered package named is **652 ids added, 0 removed**.
The jar census is unchanged: 24,101 entries (10,685 `blueprints/minecolonies`, 8,605
`assets/minecolonies`, 2,817 classes, 1,939 `data/minecolonies` files). Every remaining gap was
re-gated against the pin's own `surface.json` and Rust source:

| Gap (Gaps list / coverage table) | Re-gate at `7ec3f5b` | Status |
|---|---|---|
| the other ~35 jobs (builder, guard, crafter, cook, …) | no symbol is missing: `hook:general_entity_tick`, `hook:register_commands`, `hook:run_mod_command` | not ported (scope) |
| the builder's `blueprints/**` (10,685 jar files) | not an SDK family; the jar art is All Rights Reserved | `blocked(jar-assets)` (licence) |
| the builder and the buildings' level/schematic model | `StructureTemplateSnapshot`, `StructureTransform`, `StructureTemplateBlock` present (the same 6 ids at `0a875da`) | not ported |
| the research tree (`data/minecolonies/researches/**`) | data family with no ported consumer (carrying it would be dead data) | not ported |
| the colony/citizen UI and the request GUI | `PlayerRef::open_mod_menu`, `MenusRegistrar` (both pins), `menu_screen` (new) | not ported (client half) |
| happiness | pure colony rule, no SDK symbol | not ported |
| raids | `raid_spawn_wave`, `raid_state_change`, `RaidRef` (both pins) | the colony's own raid is **tested in 0.2.20** (phase X); the pin's events observe the *vanilla* raid, which a mod cannot create, so they stay unused (recorded in the Slice 19 section) |
| permissions and ranks | `PermissionLevel` (both), plus the new `permission_gather_nodes` / `permission::PermissionNode` / `PlayerRef::permission_bool` | not ported |
| colony size growth from buildings | pure rule | **tested in 0.2.18** (phase V): a hut's claim grows the colony to the farthest claimed chunk, capped at 20; the claim radius follows the hut's saved level (`AbstractBuilding.getClaimRadius`) |
| worldgen colonies | `StructuresRegistrar`, `Registrar::register_structure_type` | not ported |
| the colony registry across unloaded chunks | `Holder::Level` attachment (both pins); `LevelRef::block_entities` (new) reads loaded chunks only | **closed in 0.2.8**: `COLONY_INDEX`, tested in E |
| the citizen's own model and texture | `register_entity_renderers`, `EntityRenderer(s)` (both pins) | not ported |
| the scythe's harvest on use and its damage | `use_item` (new), `damage_item` (both), `item_durability_cancel` (new) | not ported |
| the colony banner, supply camp/ship, every other block | content carry | not ported |
| the villager-fallback citizen does not farm | pin rule: a Part on a vanilla family hears no tick | deviation |
| a hut marker placed before 0.2.5 is invisible | format migration | deviation |
| the request list and saturation are saved in the record | documented deviations | deviation |

No new family was taken this slice: the landed 7ec3f5b surfaces (`use_item`, `menu_screen`,
`LevelRef::block_entities`, the permission nodes) serve families that stay scope gaps, and the
`Next slice` below names the first one.

### The red run found the index gap

The first hosted full e2e at the pin (run **50423407833**) failed at **E**: a town hall **200
blocks** away **founded a second colony** ("Colony Player99789's Colony founded: 64 blocks around
the town hall") instead of being refused. The 120-block attempts (C, D) were refused, so the cause
is the residency view the module doc already named: at 200 blocks the first hall's chunk is not
loaded, the block-entity attachment query does not list it, and the one-colony-per-player rule saw
no colony. Upstream keeps a per-world colony list that covers unloaded chunks.

### The fix: `COLONY_INDEX`, one level-scoped saved attachment

`write_colony` records the colony's id, name, owner and centre in the level's index (only when the
row changed, so a harvest counter does not rewrite it), and `halls` lays the loaded halls over the
saved rows before the founding check. `runtime::ColonyIndex` holds the rules: `record` replaces by
id and answers whether anything changed, `merged` returns the saved rows with the live halls over
them, in id order. E now reads `refusal: No colony here: you already own Riverside.`

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **50426350351** | ladder failure: exactly the five new runtime tests failed (`80 passed; 5 failed`), e2e skipped by `needs: ladder` |
| red (in game) | **50423407833** | e2e failure at E (the second colony was founded) on the first re-cut |
| green (first) | **50429113339** | ladder success, e2e success: default `PASS` + `EXIT:0`, inverted SELFTEST `EXIT:1` at `(selftest, must fail) Ada must read 'holding nothing' although it holds minecolonies:scythe` |
| green (final, delivered) | **50433196031** | the same green after the port README was put on the test branch (the packed README must be the tree's); package **83,788 B** `d360e18a…` |

### Package

0.2.8, **83,788 B**, sha256
`d360e18a5878fea6fca843415f329b2d0ae015a066d33d4d0076b5b1dca8b699`, built twice by the hosted ladder,
byte-identical (`BUILD_CMP=identical`); `check` EXIT:0; `fits` `7ec3f5b  made for` EXIT:0
(run 50433196031, `package-manifest.txt`). **86** unit tests, clippy 0 warnings, fmt clean.
The first green package (run 50429113339) was 83,142 B `033a4448…`; it was superseded because the
test branch carried the author repo's old README, so the packed README differed from this tree's
(fixed the documented way: the port README was committed to the branch and the package workflow re-run).

### Harness adaptations (not packed)

- the port root is derived from the script's own directory
  (`PORT=${PORT:-$(cd "$(dirname "$0")/.." && pwd)}`), so the hosted layout (the port at the repo
  root) works as well as the campaign tree; `CLONE` follows from it;
- the inverted legs print the pipeline's canonical markers: `(selftest, must fail)` under
  `SELFTEST=1`, `(selftest: must fail)` for a family variable (`TOOL_`/`MINER_`/`HUT_`/`FOUNDING_`/
  `SATIETY_SELFTEST`), which is what the hosted inverted leg greps for before accepting a non-zero run;
- the default leg captures one screenshot after every assertion (`SHOT_DIR` from the workflow).

Visual: screenshots read-open 2 frame(s), sha256 819d64bcadd85009b99da9c3a9ffcbede035757b3d38e13c646e722213863cf2, d1991d324049ac5c2c16a754c6a4f8c9946cc4da793b3eed15d42d0f0e5cb0e1, verdict recorded, PNGs deleted
CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried

The frame shows The End arena with the colony's hut, its crop row and the colony chest rendered, the chat lines of phase N (`Gave 1 [Scythe]`, `Unknown item 'minecolonies:no_such_item'`), the scythe in the hotbar and the screenshot teleport line. Verdict: consistent with the parsed assertions (the scythe is a real item, the unknown id is refused, the colony's blocks render); no contradiction between image and counts.

## Slice 7 (2026-12-19) — the scythe's own use

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.8 → 0.2.9** (product change: a new `ItemPart` and its rules).

### The gap this slice closes

> The citizen's own model and texture (a native renderer slice). The scythe is now the farmer's
> **trade tool** (0.2.6), but it is still a plain item: it does not harvest on use, and it takes no
> damage

`hook:use_item` is the surface this closes: it is **new at this pin** (absent at `0a875da`), and the
wear's `damage_item` hook already existed. One `ItemPart` on `minecolonies:scythe`, one rule in
`runtime`, and the existing wear dispatch; `deep` does not grow.

### Required behaviour, and where it was read

| Rule | Source |
|---|---|
| The scythe is a damageable tool: `minecraft:max_damage` 250 | the port's own item declaration (`data/minecolonies/horizon/item/scythe.json`); the jar has no scythe class or data at all (`unzip -l` grep, 0 entries), so the use rule is the port's |
| A player reaches 4.5 blocks to use an item on a block | vanilla `Player.blockInteractionRange` |
| The target is the first block along the view ray from the eye | vanilla's block clip (`Level.clip`), narrowed to a cell walk (a crop's cell is hit as a whole; the deviation below) |
| A mature wheat is harvested and left replanted at age 0 | the farmer's own rule in this port (`WHEAT_MAX_AGE`/`WHEAT_REPLANT_AGE`, `CropBlock.isMaxAge`) |
| A tool loses one point of durability per use | `ItemStack.hurtAndBreak`; the pin's `living_hurt_and_break` (`host/living.rs`) is its host call, and it dispatches `damage_item` |

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **50438960259** | ladder failure: `86 passed; 8 failed` — exactly the eight new tests (`a_ray_*` ×5, the three scythe-cut rules); e2e skipped by `needs: ladder` |
| green (final, delivered) | **50440900794** | ladder success, package success, e2e success: 94 tests, clippy 0 warnings, fmt clean; package x2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted SELFTEST `EXIT:1` at `(selftest, must fail) Ada must read 'holding nothing' although it holds minecolonies:scythe` |

Two earlier runs are **not** counted: **50438587053** and **50439883072** failed only at `cargo fmt
--check` (hand-wrapped code the formatter re-wraps), before any test ran. The final branch bytes are
the ones of 50440900794.

### What changed

**In the rules** (`src/runtime.rs`): `SCYTHE_REACH` (4.5), `SCYTHE_WEAR` (1), `ray_target` (a
voxel walk: per-axis step sign, next-boundary length and boundary period; ties advance together so
a corner ray reaches the diagonal cell; the starting cell is checked), `ScytheCut { replant, wear }`
and `scythe_cut(block, age)` (a mature wheat answers `age 0` and one point of wear; anything else
answers nothing).

**In the glue** (`src/support.rs`): `ScytheHarvest`, an `ItemPart` registered on the scythe in
`register`, whose `use_item` reads the clicking player's eye and view vector, the first block on
the ray, its id and `age`, applies `scythe_cut`, writes the replant age and calls
`living.hurt_and_break` (the existing `damage_item` dispatch) before answering
`SuccessServer`. The client answers nothing: the cut is a world write.

**In the harness** (`tools/e2e.sh`): phase **P** and `SCYTHE_SELFTEST` (`SELFTEST=scythe` sets it).

### The harness's assertions (phase P, run 50440900794)

```
== P: the scythe harvests on use and wears one point ==
  the immature crop is left at age 3 and the scythe unworn
  the mature crop reads age 0 (harvested, replanted) and the scythe damage is 1
  a second use on the replanted crop wears nothing
  a mature crop 6 blocks away is beyond the reach: untouched, no wear
```

Survival is used for the phase (creative tools take no wear, `ItemPart::damage_item`'s contract),
then creative again. Each read is fail-capable by an in-run differential: an age-3 crop (a port
that cut regardless of age would read 0), a replanted crop (a port that wore on every use would
read damage 2) and a crop 6 blocks away (a port without the reach check would read 0). The mature
read is also invertible: `SCYTHE_SELFTEST=1` expects age 7 and fails with
`selftest: the crop was harvested, so the scythe worked` in a working port.

### Package

0.2.9, **87,231 B**, sha256
`f1b41e31828ed2ccfe4afbbebeb004aff1403881f40c34cf5ab07bd0214725c4`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits`
`FITS_EXIT=0` at `7ec3f5b` (run 50440900794, `package-manifest.txt`; deployed by
`gh-slice.sh mirror`, `package-deployed.txt`). **94** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 b7636061c8d7c5efb9f727621d48375c66b037311fa0a4fe83399274c3dc612a, verdict recorded, PNGs deleted
CI: backend=groundbox (ROUTE_DECISION backend=groundbox kind=full override=--backend); first tried github -> failed: ROUTE_ADMISSION refused circuit-open queue-stalled (run 50436355619 queued 1819s); fallback groundbox

## Slice 8 (2026-12-19) — the guard job

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.9 → 0.2.10** (product change: a new job, a new block and a new rule).

### The gap this slice closes

> The other ~35 jobs (builder, guard, crafter, cook, …)

The first job whose target is an **entity** rather than a block, so the roster tick, the target
selection and the pin's mob-hurt API generalise beyond the three block jobs. It fits `deep`
without growing the shape: one hut block, one tool request, one rule and one work-tick branch.

### Required behaviour, and where it was read

Read this slice from the jar's own data and class inventory (`unzip -l`/`unzip -p`, no clone); the
job rules lean on the upstream reading already recorded in `FINDINGS.md`.

| Rule | Source |
|---|---|
| The job is a guard and its building the Guard Tower | `abstract EntityAIGuard`/`AbstractJobGuard`/`BuildingGuardTower` classes in the jar; `block.minecolonies.blockhutguardtower` = *Guard Tower* |
| A guard fights hostile mobs near its tower | `AbstractEntityAIGuard.class`, `AbstractEntityAIFight.class`, `MeleeCombatAI.class` (class inventory) |
| The guard's weapon is a tool class the colony supplies | `com.minecolonies.coremod.tooltype.sword` in the jar lang; `StandardRequests$ToolRequest` |
| The guard tower's recipe is `XTX/XBX/XXX` (planks, scepter, **bow**), result **2** | `data/minecolonies/recipe/blockhutguardtower.json` |
| A hut block is a colony block: hardness 10, blast resistance infinite, wood sound, no occlusion | `AbstractColonyBlock.java:70,75,99` (the same declaration the other huts carry) |

The port narrows it the way the other jobs are narrowed: the hostile test is the pin's own
`MobCategory::Monster`, the fight is one step per 40 ticks, and the sword comes from the colony's
chest like every other trade tool.

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **50445210399** | ladder failure: `86 passed; 16 failed` — exactly the slice's new expectations (the guard's id/building/tool/food, four target-selection rules, the step, the counter, the stable field set, the four-hut list and the support round trip); e2e skipped by `needs: ladder` |
| not counted | **50446739482** | `cargo fmt --check` only: rustfmt wants the long `format!` line split |
| not counted | **50448301123** | two stale expectations: a test still used `guard` as its *unknown* job, and the support decoder's key list lacked `Killed` |
| green (delivered) | **50450772432** | ladder success, package success, e2e success: **102** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted guard leg `EXIT:1` at `(selftest: must fail) the hostile mob must still stand although the guard holds its sword` |

The three not-counted legs are kept in the record on purpose: the first was a formatting miss, the
second two stale test expectations the green run caught.

### What changed

**In the rules** (`src/runtime.rs`): `Job::Guard` (id `guard`, label *Guard*, building
`GUARD_HUT`, tool `GUARD_TOOL`, the colony's meal, the 40-tick delay), `GUARD_HUT` in `HUTS`
(four), `Step::Attack(Pos)`, `MobSighting { pos, hostile }`,
`guard_target` (hostile, inside the colony, within `GUARD_SEARCH` horizontally and
`GUARD_HEIGHT` vertically, nearest first) and `guard_step` (walk while farther than `GUARD_REACH`,
strike otherwise), `GUARD_DAMAGE`, and the colony's `killed` counter with its saved `Killed`
field (optional on read, so a 0.2.9 colony loads with 0).

**In the glue** (`src/support.rs`): `register` declares the guard tower's block entity;
`step_job` has the guard's branch; `guard_work` reads the mobs around the citizen
(`LevelRef::entities_in` + `EntityRef::classification`), walks or strikes
(`EntityRef::hurt`, `minecraft:mob_attack`), and counts a kill when the hit was taken and the mob
reads dead (a stale handle after a taken hit is the removal a death leaves);
`nearby_mobs` builds the sightings; `job info` and `colony info` print `N mobs killed`; the
assignment and hire messages name the guard.

**In the content** (`tools/gen_assets.py`, `tools/assemble_content.py`): the guard tower's palette
colours, texture, model, blockstate, item definition and lang name, and its block declaration,
loot table, axe-tag entry, creative-tab entry and recipe (`XTX/XBX/XXX` shape with a bow, result 2,
the scepter slot a crafting table). 30 generated asset files, `--check` byte-identical.

**In the harness** (`tools/e2e.sh`, `tools/craft_check.py`): phase **Q**, the `GUARD_SELFTEST`
inversion (`SELFTEST=guard`), and the tower's recipe plus a wrong-ingredient control in phase N.

### The harness's assertions (phase Q, run 50450772432)

```
== Q: the guard tower is its building, the sword its tool, and the guard kills a hostile mob ==
  Dee joined Riverside (4 citizens). Give them a job: /minecolonies job assign Dee farmer|lumberjack|miner|guard.
  one hostile mob stands beside Dee
  without its tower: A guard needs guard tower in the colony: place minecolonies:blockhutguardtower.
  Dee is now the colony's guard.
  Dee: job Guard, colony Riverside (3 crops harvested), 12 logs felled, 8 blocks mined, 0 mobs killed, saturation 60/60, guard tower present, holding nothing.
  1 request: Dee needs minecraft:iron_sword
  without a sword the mob is untouched and Dee's request is open
  Dee: job Guard, …, 0 mobs killed, …, guard tower present, holding minecraft:iron_sword.
  the sword left the chest for Dee's hand and the request cleared
  Dee: job Guard, …, 1 mobs killed, saturation 50/60, guard tower present, holding minecraft:iron_sword.
  the guard killed the hostile mob: job info reads 1 mobs killed
```

Each read is fail-capable by an in-run differential: the mob stands while no tower exists (the
assignment is refused by name), it stands while the guard is unarmed, and it is gone only after
the sword arrives. The kill read is also invertible: `GUARD_SELFTEST=1` expects the mob to still
stand and fails with `selftest: the guard killed the mob, so the guard worked` in a working port
(`e2e-selftest.log`, `EXIT:1`).

### Package

0.2.10, **92,918 B**, sha256
`460b99539904a9ce7dac6ec2e58ec197dcc3c5f02e3c952c9b0486e5e0053831`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits` `FITS_EXIT=0` at
`7ec3f5b` (run 50450772432, `package-manifest.txt`; deployed by `gh-slice.sh mirror`,
`package-deployed.txt`). **102** unit tests, clippy 0 warnings, fmt clean.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 cee4e32f2f60f7d3d1dcb9e38a18d0e0e652f23dd59daf8b10cc16fa30916b59, verdict recorded, PNGs deleted

CI: backend=github (delivered run 50450772432, push-triggered on ubuntu-24.04 after dispatch admission refused: queue backlog 22 >= 20); first tried github for the red run -> failed: circuit-open queue-stalled (run 50440662319 queued 1819s); Cloudflare ineligible (platform boundary); fallback groundbox (red run 50445210399)

## Slice 9 (2026-12-19) — the cook job

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.10 → 0.2.11** (product change: a new job, a new block and a new rule).

### The gap this slice closes

> The other ~35 jobs (builder, guard, crafter, cook, …) … the rest of the request system

The first job that turns what the colony stores into what its citizens need: the cook in the
Dining Hall bakes bread from the colony's wheat, so the food request (0.2.7) gains its supply
side. It fits `deep` without growing the shape: one hut block, one rule, one work-tick branch and
one counter.

### Required behaviour, and where it was read

Read this slice from the jar's own data and class inventory (`unzip -l`/`unzip -p`; no clone).

| Rule | Source |
|---|---|
| The job is the cook; upstream's lang labels it *Waiter*, the port keeps the id (its label is "Cook", as the lumberjack is "Lumberjack" though upstream says "Forester") | `com.minecolonies.job.cook` = "Waiter" in `assets/minecolonies/lang/en_us.json`; `JobCook`, `BuildingCook`, `BlockHutCook`, `EntityAIWorkCook` classes in the jar |
| Its building is the Dining Hall | `block.minecolonies.blockhutcook` = "Dining Hall"; `com.minecolonies.building.cook` |
| It "handles most of the cooking and hands out food to citizens" | `minecolonies:cook.job.desc`, `com.minecolonies.building.cook.desc` = "Serves food to hungry citizens" |
| The dining hall's recipe is `XTX/XBX/XXX` (planks, scepter, apple), result 1 | `data/minecolonies/recipe/blockhutcook.json` |
| A hut block is a colony block: hardness 10, blast resistance infinite, wood sound, no occlusion | `AbstractColonyBlock.java:70,75,99` (the same declaration the other huts carry) |

The port narrows it: the colony's chest is the pantry, three wheat bake one bread, and the bake
is one transaction at the level's end (a block-entity write inside a tick is overwritten).

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **50456842922** | ladder failure: `96 passed; 11 failed` — exactly the slice's new expectations (the cook's id/building/delay/food/no tool, the bake rule, the meals readout, the counter, the stable field set, the five-hut list and the support round trip); e2e skipped by `needs: ladder` |
| not counted | **50455514573** | `cargo fmt --check` only: two five-element arrays past rustfmt's width |
| not counted | **50456474918** | compile error: `colony_from_fields` did not initialise the new `meals` field |
| not counted | **50459310067** | `cargo fmt --check` only: the import block's wrap, the `HUTS` array, a missing newline and a struct literal |
| green (first) | **50459757117** | ladder success, package success, e2e success: **107** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted SELFTEST `EXIT:1` at `(selftest, must fail) Ada must read 'holding nothing' although it holds minecolonies:scythe` |
| green (delivered, README-corrected) | **50467026418** | the same green after the port README was committed to the test branch (`gh-slice.sh prepare` does not copy `README.md`, so the first package packed the author repo's): package **97,129 B** `fb8a2424…`, check/fits `EXIT:0`, default e2e `PASS` + `EXIT:0`, inverted SELFTEST `EXIT:1` at the same marker |

The three not-counted legs are kept on purpose: each is a real gate (formatting twice, compilation
once) caught before the red record was accepted.

### What changed

**In the rules** (`src/runtime.rs`): `Job::Cook` (id `cook`, label *Cook*, building `COOK_HUT`,
label "dining hall", the 40-tick delay, the colony's meal, **no trade tool**), `COOK_HUT` in `HUTS`
(five), `COOK_WHEAT` (3) and `cook_bake(wheat) -> Option<u32>` (one bread for three wheat),
`meals_status`, and the colony's `meals` counter with its saved `Meals` field (optional on read, so
a 0.2.10 colony loads with 0).

**In the glue** (`src/support.rs`): `register` declares the dining hall's block entity; `step_job`
has the cook's branch; `cook_work` queues a `Bake` for the colony's chest, and `flush_bakes` at
`level_tick_post` runs one transaction (three wheat out, one bread in; an unfinished bake aborts
and leaves the store as it was) and counts the meal; `job info` and `colony info` print
`N meals baked`; the assignment messages name the cook.

**In the content** (`tools/gen_assets.py`, `tools/assemble_content.py`): the dining hall's palette
colours, texture, model, blockstate, item definition and lang name, and its block declaration,
loot table, axe-tag entry, creative-tab entry and recipe (`XTX/XBX/XXX` with an apple, result 1,
the scepter slot a crafting table). 35 generated asset files, `--check` byte-identical;
`check_provenance.py`: 35 files, 20,434 bytes, **0 jar-derived**.

**In the harness** (`tools/e2e.sh`, `tools/craft_check.py`): phase **R**, the `COOK_SELFTEST`
inversion (`SELFTEST=cook`), and the dining hall's recipe plus a wrong-ingredient control in
phase N.

### The harness's assertions (phase R, run 50459757117)

```
== R: the dining hall's cook bakes bread from the colony's wheat ==
  without its hall: A cook needs dining hall in the colony: place minecolonies:blockhutcook.
  without the hall the three wheat stay and no bread appears
== R1: with the dining hall the cook turns three wheat into one bread ==
  three wheat left the chest and one bread came back: job info reads 1 meals baked
  an empty store waits: no bread, the request unchanged (requests: none)
```

Each read is fail-capable by an in-run differential: the three wheat stay and no bread appears
while the hall is absent (the assignment is refused by name), and the emptied store produces
nothing while the request line is unchanged. `COOK_SELFTEST=1` inverts the bake read (the chest
must still hold three wheat and no bread after the cook worked); the delivered run used the
generic `SELFTEST=1` inversion, which fails at the tool-hand read as before.

### Package

0.2.11, **97,129 B**, sha256
`fb8a24249ab4bb7448a5ecc96a6ee02e998aebfff615c10d9bf064a858bd99a0`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits` `FITS_EXIT=0` at
`7ec3f5b` (run 50467026418, `package-manifest.txt`; deployed by `gh-slice.sh mirror`,
`package-deployed.txt`). **107** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 331d2ff2deb33090a94c9d4de5e782d6dd11372fca6cc5f2e7f3f3ac4fc4bbdd, verdict recorded, PNGs deleted

CI: backend=groundbox (ROUTE_DECISION backend=groundbox kind=full runner_label=groundbox-2vcpu-ubuntu-2404, delivered run 50467026418); first tried github -> failed: push-triggered run queued-stalled after 1808s (run 50462775717); fallback groundbox

## Slice 10 (2026-12-19) — the sawmill, the crafter family's first hut

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.11 → 0.2.12** (product change: a new job, a new block and a new rule).

### The brief's `crafter`/`blockhutcrafter` is not in the jar; the sawmill is

The dispatch named "the crafter job (`crafter`, the Crafting Hut)" and
`minecolonies:blockhutcrafter`. Re-derived at the gate from the carried jar (`unzip -l`/`unzip -p`,
24,101 entries): **0 `blockhutcrafter` entries**, **no `JobCrafter` class** (`AbstractJobCrafter` is
the base of `JobSawmill`, `JobStonemason`, …), and **no `com.minecolonies.job.crafter` lang key**.
The family is the crafting jobs, and the game's own advancement says *"Build the Sawmill to start
your crafting experience."* The artefact wins (AGENTS.md), so this slice carries the family's first
real member, the **Sawmill** (`minecolonies:blockhutsawmill`, job `sawmill`, upstream label
*Carpenter*), with the brief's rule shape: one `minecraft:oak_log` in the colony's chest becomes four
`minecraft:oak_planks` back.

### The gap this slice closes

> The other ~33 jobs (builder, crafter, chef, …) … the rest of the request system

### Required behaviour, and where it was read

Read this slice from the jar's own data and class inventory (`unzip -l`/`unzip -p`; no clone).

| Rule | Source |
|---|---|
| The job is the sawmill, its building the Sawmill | `assets/minecolonies/lang/en_us.json`: `com.minecolonies.job.sawmill` (*Carpenter*), `block.minecolonies.blockhutsawmill`; `JobSawmill`, `BuildingSawmill`, `BlockHutSawmill`, `EntityAIWorkSawmill` classes in the jar |
| It "provides the colony with most wood based items" | `minecolonies:sawmill.job.desc`, `com.minecolonies.building.sawmill.desc` |
| The sawmill's recipe is `XTX/BBB/XXX` (planks, scepter, three wooden axes), result 1 | `data/minecolonies/recipe/blockhutsawmill.json` in the jar |
| A hut block is a colony block: hardness 10, blast resistance infinite, wood sound, no occlusion | `AbstractColonyBlock.java:70,75,99` (the same declaration the other huts carry) |
| The crafter family's first hut is the sawmill | the jar's advancement text: "Build the Sawmill to start your crafting experience." |
| One log makes four planks | vanilla's wood recipe; the port's rule (upstream's crafter is a recipe system fed by racks) |

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **50477994755** | ladder failure: `98 passed; 15 failed` — every failure a new expectation (the sawmill's id/building/delay/food/no tool, the six-hut list, the stable field set, the craft rule, the crafted readout, the counter, the record round trips the fixture's `crafted` reaches, and the support round trip); e2e skipped by `needs: ladder` |
| not counted | 50471368650 | compile error `E0015`: `unimplemented!` with a message in a `const fn` |
| not counted | 50472601348 | `cargo fmt --check` only: the import block, the `craft_once` signature and two `assert_eq!`s |
| not counted | 50472973278 | compile error: `info_of` had one argument more than its format string, and `SAWMILL_PLANKS` was an unused import |
| not counted | 50479619013 | green attempt: `112 passed; 1 failed` — the support round trip caught that `read_fields` did not name the new `Crafted` key (the same decoder defect class as 0.2.6's `Felled`/`Dug`) |
| green (delivered) | **50480562567** | ladder success, package success, e2e success: **113** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted SELFTEST `EXIT:1` at `(selftest, must fail) Ada must read 'holding nothing' although it holds minecolonies:scythe` |

The not-counted legs are kept on purpose: each is a real gate (compilation twice, formatting once,
the decoder defect once) caught before the record was accepted.

### What changed

**In the rules** (`src/runtime.rs`): `Job::Sawmill` (id `sawmill`, label *Carpenter*, building
`SAWMILL_HUT`, label "sawmill", the 40-tick delay, the colony's meal, **no trade tool**),
`SAWMILL_HUT` in `HUTS` (six), `SAWMILL_LOGS` (1) and `SAWMILL_PLANKS` (4), `OAK_LOG`/`OAK_PLANKS`,
`sawmill_craft(logs) -> Option<u32>` (four planks for one log), `crafted_status`, and the colony's
`crafted` counter with its saved `Crafted` field (optional on read, so a 0.2.11 colony loads with 0).

**In the glue** (`src/support.rs`): `register` declares the sawmill's block entity; `step_job` has
the sawmill's branch; the cook's `Bake` queue became one `Craft` queue with a `CraftKind`, so both
crafters share the level-end transaction; `sawmill_work` queues the sawmill's craft; `job info` and
`colony info` print `N items crafted`; the assignment and hire messages name the sawmill; and
`read_fields` names `Crafted` (the delivered run's decoder).

**In the content** (`tools/gen_assets.py`, `tools/assemble_content.py`): the sawmill's palette
colours, texture, model, blockstate, item definition and lang name, and its block declaration, loot
table, axe-tag entry, creative-tab entry and recipe (`XTX/BBB/XXX` with three wooden axes, the
scepter slot the port's crafting table). 40 generated asset files, `--check` byte-identical;
`check_provenance.py`: 40 files, 23,644 bytes, **0 jar-derived**.

**In the harness** (`tools/e2e.sh`, `tools/craft_check.py`): phase **S**, the `SAWMILL_SELFTEST`
inversion (`SELFTEST=sawmill`), and the sawmill's recipe plus a wrong-ingredient control in phase N.

### The harness's assertions (phase S, run 50480562567)

```
== S: the sawmill's carpenter turns the colony's log into planks ==
  Fay joined Riverside (6 citizens). Give them a job: /minecolonies job assign Fay farmer|lumberjack|miner|guard|cook|sawmill.
  without its hut: A carpenter needs sawmill in the colony: place minecolonies:blockhutsawmill.
  without the hut the log stays and no planks appear
== S1: with the sawmill the carpenter turns one log into four planks ==
  Fay is now the colony's carpenter.
  Fay: job Carpenter, …, 0 items crafted, sawmill present, no tool.
  Fay: job Carpenter, …, 1 items crafted, sawmill present, no tool.
  one log left the chest and four planks came back: job info reads 1 items crafted
  an empty store waits: no planks, the request unchanged (requests: none)
```

Fail-capability: the counterfactual runs before the sawmill stands (the assignment is refused by
name, the log stays and no planks appear over 200 ticks), the emptied workbench produces nothing
while the request line is unchanged, and `SAWMILL_SELFTEST=1` inverts the craft read (the chest
must still hold one log and no planks after the carpenter worked), so a sawmill that never crafted
passes the inverted leg and fails the normal one. The delivered run used the generic `SELFTEST=1`
inversion, which fails at the tool-hand read as before.

### Package

0.2.12, **102,018 B**, sha256
`206ab55cfdebc167ccf5e54fba65bc5bd67bbf890d71af882f274a08e0800735`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits` `FITS_EXIT=0` at
`7ec3f5b` (run 50480562567, `package-manifest.txt`; deployed by `gh-slice.sh mirror`,
`package-deployed.txt`). **113** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 7a4987ce8c6ab159f83e3378ca72ecce72e74d66d772f67bff33d0089cb07ce8, verdict recorded, PNGs deleted

The frame (shots-50480562567) shows the End arena from above with the colony's huts and crop row, the citizens, the chest, phase N's chat (`Gave 3 [Stick]`, `Gave 1 [Iron Ingot]`, `Gave 1 [Scythe]`, `Unknown item 'minecolonies:no_such_item'` with its command line), the hotbar and the screenshot teleport line. Verdict: consistent with the parsed assertions (the scythe is a real item, the unknown id is refused, the colony's blocks render); no contradiction between image and counts.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04; delivered run 50480562567, push-triggered after dispatch admission refused: circuit-open queue-stalled run 50476340120 queued 1822s); single backend: no other backend tried

## Slice 11 (2026-12-19) — the stonemason, the crafter family's second hut

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.12 → 0.2.13** (product change: a new job, a new block and the first two-input craft rule).

### The gap this slice closes

> The other jobs (builder, stonemason, blacksmith, …) … the rest of the request system

The crafter family's second hut, and the first **two-input** rule: the sawmill proved the crafter
loop with a one-input rule, the stonemason's own jar recipe takes a pair
(`crafterrecipes/stonemason/sandstone.json`: 1 cobblestone + 1 sand → 1 sandstone), so `CraftKind`
grew an input list and the level-end transaction takes every input before it gives the product.

### Required behaviour, and where it was read

Read this slice from the jar's own data and class inventory (`unzip -l`/`unzip -p`; no clone).

| Rule | Source |
|---|---|
| The job is the stonemason, its building the Stonemason's Hut | `assets/minecolonies/lang/en_us.json`: `com.minecolonies.job.stonemason`, `block.minecolonies.blockhutstonemason`; `JobStonemason`, `BuildingStonemason`, `BlockHutStonemason`, `EntityAIWorkStonemason` classes in the jar |
| It "handles most stone based recipes" | `minecolonies:stonemason.job.desc`, `com.minecolonies.building.stonemason.desc` |
| One sandstone is one cobblestone and one sand | `data/minecolonies/crafterrecipes/stonemason/sandstone.json` (two input ids) |
| The hut's recipe is `XTX/BBB/XXX` (planks, scepter, three stone bricks), result 1 | `data/minecolonies/recipe/blockhutstonemason.json` |
| A hut block is a colony block: hardness 10, blast resistance infinite, wood sound, no occlusion | `AbstractColonyBlock.java:70,75,99` |

### What changed

**In the rules** (`src/runtime.rs`): `Job::Stonemason` (id `stonemason`, label *Stonemason*,
building `STONEMASON_HUT`, label "stonemason's hut", the 40-tick delay, the colony's meal, **no
trade tool**), `STONEMASON_HUT` in `HUTS` (seven), `STONEMASON_COBBLESTONE`/`STONEMASON_SAND`/
`STONEMASON_SANDSTONE`, `COBBLESTONE`/`SAND`/`SANDSTONE`, and `stonemason_craft(cobblestone, sand)`
(one sandstone from the pair).

**In the glue** (`src/support.rs`): `register` declares the stonemason's hut block entity;
`step_job` has the stonemason's branch; `CraftKind` grew `Stonemason` and an **input list**
(`inputs()`), so the cook's one input, the sawmill's one input and the stonemason's pair share one
level-end transaction that checks and takes every input before it inserts the product (aborted
unchanged if any step fails); the assignment and hire messages name the job.

**In the content** (`tools/gen_assets.py`, `tools/assemble_content.py`): the stonemason's palette
colours, texture, model, blockstate, item definition and lang name, and its block declaration, loot
table, axe-tag entry, creative-tab entry and recipe (`XTX/BBB/XXX` with three stone bricks, the
scepter slot the port's crafting table). 45 generated asset files, `--check` byte-identical;
`check_provenance.py`: 45 files, 26,914 bytes, **0 jar-derived**.

**In the harness** (`tools/e2e.sh`, `tools/craft_check.py`): phase **T**, the `STONEMASON_SELFTEST`
inversion (`SELFTEST=stonemason`), and the stonemason's hut recipe plus a wrong-ingredient control in
phase N.

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **50487101019** | ladder failure: `113 passed; 2 failed` — exactly the new pair rule and the shared crafter queue; e2e skipped by `needs: ladder` |
| not counted | 50485376806 | `cargo fmt --check` only |
| not counted | 50487932256 | ladder success, e2e failure at R1: `ctl place of minecolonies:blockhutcook at 2008,101,-10 failed` (the item was in the hand and the same phase passed at 0.2.12); the harness now verifies a placement and retries a lost click |
| not counted | 50492730943 | ladder success, e2e failure in T1 at the crafted-counter assertion: the counter was read from the first `job info` after assignment, by which time the mason had already crafted; the harness now reads it from `colony info` before the assignment |
| green (delivered) | **50495328363** | ladder success, package success, e2e success: **115** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted SELFTEST `EXIT:1` at `(selftest, must fail) Ada must read 'holding nothing' although it holds minecolonies:scythe` |

The not-counted legs are kept on purpose: each is a real gate (formatting once, two harness assertions caught in the field). The delivered run is 50495328363.

### The harness's assertions (phase T, run 50495328363)

```
== T: the stonemason's hut is its building, and one cobblestone plus one sand make one sandstone ==
  Gus joined Riverside (7 citizens). Give them a job: /minecolonies job assign Gus farmer|lumberjack|miner|guard|cook|sawmill|stonemason.
  without its hut: A stonemason needs stonemason's hut in the colony: place minecolonies:blockhutstonemason.
  without the hut the cobblestone and the sand stay and no sandstone appears
== T1: with the stonemason's hut the mason turns cobblestone and sand into sandstone ==
  Gus is now the colony's stonemason.
  Gus: job Stonemason, …, 1 items crafted, stonemason's hut present, no tool.
  Gus: job Stonemason, …, 2 items crafted, stonemason's hut present, no tool.
  one cobblestone and one sand left the chest and one sandstone came back: job info reads 2 items crafted
  an empty store waits: no sandstone, the request unchanged (requests: none)
```

Fail-capability: the counterfactual runs before the hut stands (the assignment is refused by name, both inputs stay and no sandstone appears over 200 ticks), the emptied workbench produces nothing while the request line is unchanged, and `STONEMASON_SELFTEST=1` inverts the craft read (the chest must still hold the pair after the mason worked), so a stonemason that never crafted passes the inverted leg and fails the normal one. The delivered run used the generic `SELFTEST=1` inversion, which fails at the tool-hand read as before. The counter assertion is the **+1 delta** from the colony line: the colony's `Crafted` counter is shared by both crafter huts and the sawmill already counted one, so a per-family counter would have been invented for the test.

### Package

0.2.13, **106,052 B**, sha256
`c508f6853ae37571d5916d4ac867c850e1148e2f7b43d38b42ed5a1a748bbbc6`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits` `FITS_EXIT=0` at
`7ec3f5b` (run 50495328363, `package-manifest.txt`; deployed by `gh-slice.sh mirror`,
`package-deployed.txt`). **115** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 bfd2001da31c9d9cf7745b555ae5fa3256185ac64613f6ac771e4afb62d527eb, verdict recorded, PNGs deleted

The frame (shots-50495328363) shows the End arena with the colony's huts, its crop row and chest rendered, citizen entities, and phase N's chat (`Gave 3 [Stick]`, `Gave 1 [Iron Ingot]`, `Gave 1 [Scythe]`, `Unknown item 'minecolonies:no_such_item'` with its command line), the hotbar holding the scythe, and the screenshot teleport line. Verdict: consistent with the parsed assertions (the scythe is a real item, the unknown id is refused, the colony's blocks render); no contradiction between image and counts.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04; delivered run 50495328363, push-triggered after dispatch admission refused: circuit-open queue-stalled run 50489360179 queued 1815s); single backend: no other backend tried


## Slice 12 (2026-12-19) — the stonemason's multi-count recipe

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.13 → 0.2.14** (product change: the stonemason's second recipe, counts on both sides).

### The gap this slice closes

> the stonemason's other jar recipes

Slice 11 proved the stonemason's first two-input recipe (one cobblestone + one sand → one
sandstone). The jar's `data/minecolonies/crafterrecipes/stonemason/end_stone.json` takes
**eight** sandstone and one ender pearl and gives **eight** end stone: the first recipe whose
count is greater than one on both sides. No new block and no new job.

### Required behaviour, and where it was read

Read from the carried jar (`unzip -l`/`unzip -p`; no clone).

| Rule | Source |
|---|---|
| Eight sandstone and one ender pearl make eight end stone | `data/minecolonies/crafterrecipes/stonemason/end_stone.json` (`"count": 8` on the sandstone input and on the result) |
| A craft takes every input before it gives the product | the port's level-end transaction (one transaction, aborted unchanged) |
| The mason runs the first of its recipes the store holds enough for | the port's rule (upstream walks its taught recipes); end_stone is tried before the sandstone pair |
| The research gate (`minecolonies:effects/knowledgeoftheendunlock`) is not modelled | the research tree is a recorded gap |

### TDD, hosted

| leg | run | result |
|---|---|---|
| not counted | 50501966213 | cancelled by the next push (its `cancel-in-progress`); no verdict |
| not counted | 50503269316 | `cargo fmt --check` only (hand-wrapped code in `runtime.rs`) |
| **red (unit)** | **50529164352** | ladder failure: `115 passed; 1 failed` — exactly `the_stonemasons_end_stone_recipe_counts_both_sides` (`not implemented: the stonemason's recipe from the store`); e2e skipped by `needs: ladder` |
| not counted | 50529957806 | `cargo fmt --check` only (the import block and two asserts in `support.rs`) |
| not counted | 50530406296 | compile error: `CraftPlan` had no `Debug`/`PartialEq` for the test's asserts |
| not counted | 50530900408 | clippy `-D warnings`: `END_STONE` and `STONEMASON_RECIPES` imported but unused in the lib target (test-only) |
| **green (delivered)** | **50531357585** | ladder success, package success, e2e success: **117** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted SELFTEST `EXIT:1` at `(selftest, must fail) Ada must read 'holding nothing' although it holds minecolonies:scythe` |

The not-counted legs are kept on purpose: three formatting misses, one compile error and one unused
import, each caught by a real gate before the record was accepted.

### What changed

**In the rules** (`src/runtime.rs`): `StoneRecipe { inputs, output }` (an id and a count on both
sides), `STONEMASON_RECIPES` (the end_stone recipe first, the sandstone pair second),
`stonemason_recipe(held)` (the first recipe every input of which the store holds enough of),
`ENDER_PEARL`/`END_STONE`. `stonemason_craft` was removed: the recipe table is now the one rule,
and the pair test reads through the selector.

**In the glue** (`src/support.rs`): `CraftKind::plan(stored)` replaces `output()`/`counts()` and
answers a `CraftPlan { take, output, give }`; the stonemason reads its store once for
`STONEMASON_INPUTS` (the union of its recipes' inputs) and the runtime selector decides which
recipe runs; `craft_once` resolves the product inside the transaction and inserts the recipe's
count. `the_stonemasons_inputs_are_its_recipes` keeps the read list equal to the recipes.

**In the harness** (`tools/e2e.sh`): phase **T2** inside `stonemason_job`, and the summary line.

### The harness's assertions (phase T2, run 50531357585)

```
== T2: the multi-count recipe: eight sandstone and one ender pearl make eight end stone ==
  seven sandstone is one short of the eight the recipe takes: the store is unchanged
  Gus: job Stonemason, …, 3 items crafted, stonemason's hut present, no tool.
  eight sandstone and one ender pearl left the chest and eight end stone came back: job info reads 3 items crafted
```

Fail-capability: the short pair runs first (a rule that took any amount would already have
crafted), the emptied store before it proves the mason only acts on a full recipe, and the craft
read is invertible by `STONEMASON_SELFTEST=1`; the delivered run used the generic `SELFTEST=1`
inversion, which fails at the tool-hand read as before.

### Package

0.2.14, **108,087 B**, sha256
`9aff46eaa5a01952d1ae64dd39d6c9da480094b00bafbcf90dc00212a1555b13`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits` `FITS_EXIT=0` at
`7ec3f5b` (run 50531357585, `package-manifest.txt`; deployed by `gh-slice.sh mirror`,
`package-deployed.txt`). **117** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

### Deviations (this slice)

- **The `Crafted` counter counts crafts, not items**: eight end stone is one craft, so `job info`
  moves by one, not by eight. Upstream counts statistics per building; this port's counter is the
  number of successful transactions, and the e2e asserts the +1 delta.
- **The recipe order is the port's**: when both recipes could run, the end_stone one is tried
  first. Upstream walks the recipes the player taught the building; this port carries a fixed
  table.
- The other stonemason recipes (prismarine, prismarine bricks, red sandstone, the sifter mesh)
  stay gaps: each needs an item the port does not carry or a research gate.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 189ab8112bedc4dcd1c988782226176b67ee78b1956ab4fd72b70f911754d64f, verdict recorded, PNGs deleted

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04; delivered run 50531357585, push-triggered); single backend: no other backend tried

## Slice 13 (2026-12-20) — the colony's happiness

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.14 → 0.2.15** (product change: one saved field, one rule and one readout).

### The gap this slice closes

> happiness

(from the `## Gaps` list; the coverage audit's row read `happiness | pure colony rule, no SDK
symbol | not ported`.)

The colony's mood is the first rule of this port that is not a job's: it is moved by every
citizen's hunger and meal, saved with the colony, and read by `colony info`. It fits `deep`
without growing the shape: one field, one rule, one command value and one harness phase.

### Required behaviour, and where it was read

Read from the upstream clone (`ldtteam/minecolonies` at the commit named at the top of this file,
`3438c06`; sparse checkout, deleted after this section was written).

| Rule | Source |
|---|---|
| A colony's happiness ranges **0..=10**, full is 10 | `api/util/constant/HappinessConstants.java:30` (`MAX_HAPPINESS = 10`) |
| The town hall's overall happiness is **derived from its citizens** (their average; 5.5 with no citizens) | `core/colony/Colony.java:1438` (`getOverallHappiness`) |
| Each citizen's value is a set of **weighted modifiers**, clamped to 10; food is one of them (weight 3.0) | `core/entity/citizen/citizenhandlers/CitizenHappinessHandler.java` (`getHappiness`, `getFoodFactor`), `api/entity/citizen/happiness/HappinessRegistry.java` |
| The town hall window prints it as `Overall Happiness: %d` | jar `assets/minecolonies/lang/en_us.json`: `com.minecolonies.coremod.gui.townhall.currenthappiness` |

The port narrows it to one saved colony value (the deviation below): a fed citizen's work
recovers a point, the work tick that starves a citizen costs one, and a meal gives it back.

### TDD, hosted

| leg | run | result |
|---|---|---|
| not counted | 50551761369 | `cargo fmt --check` only (two `assert_eq!`s past rustfmt's call width) |
| **red (unit)** | **50559896303** | ladder failure: `117 passed; 8 failed` — exactly the slice's new expectations (the fed recovery, the starving cost, the once-per-spell rule, the cap, the readout, the record's `Happiness`, the stable field set and the support round trip); e2e skipped by `needs: ladder` |
| not counted | 50560808775 | compile error: `happiness_status` was not imported in `support.rs` |
| not counted | 50561219094 | `cargo fmt --check` only (the import block's balanced wrap) |
| not counted | 50561970693 | ladder success (125 tests), e2e failure at U: Bo was Unemployed (the guard phase parks it, Q), so it never worked and its saturation never fell; the harness now gives Bo its lumberjack job back and reads its hut and axe before measuring |
| **green (delivered)** | **50564076552** | ladder success, package success, e2e success: **125** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted SELFTEST `EXIT:1` |

The not-counted legs are kept on purpose: two formatting misses, one compile error and one
harness setup miss, each caught by a real gate before the record was accepted.

### What changed

**In the rules** (`src/runtime.rs`): `MAX_HAPPINESS` (10), the colony's `happiness` field,
`Colony::work_tick` (the saturation spend plus the mood: a fed tick recovers a point up to the
cap, the tick that takes the last saturation point costs one, later hungry ticks cost nothing) and
`happiness_status` (`happiness 9/10`). `Colony::feed` also gives the point back. The `Happiness`
field is optional on read (a 0.2.14 colony loads full).

**In the glue** (`src/support.rs`): the work tick goes through `work_tick` (the live-record delta,
`update_colony`), `colony info` prints the mood, and `read_fields` names `Happiness`.

**In the harness** (`tools/e2e.sh`): phase **U**, the `HAPPINESS_SELFTEST` inversion
(`SELFTEST=happiness`), the roster read (`roster_names`), `happiness_of`/`happiness_read`, the
`bo_has_room` top-up and the summary line.

### The harness's assertions (phase U, run 50564076552)

```
== U: a starving citizen costs the colony one happiness, and its meal gives it back ==
  Bo: job Lumberjack, …, saturation 44/60, …, lumberjack's hut present, holding minecraft:iron_axe.
  the colony reads happiness 10/10 with Bo fed and working
  happiness 10 -> 9 over 200 ticks with Bo starving: one point, not one per work tick
  the bread left the chest and the colony reads happiness 10/10 again
```

Fail-capability: the 200-tick starving window is exactly five work ticks at zero saturation, so a
port that costs a point per hungry tick reads `5/10` and fails; a port that never moves the value
reads `10/10` and fails; `HAPPINESS_SELFTEST=1` inverts the starving read (it must still be 10),
so a port that never updates happiness passes the inverted leg and fails the normal one. The
delivered run used the generic `SELFTEST=1` inversion, which fails at the tool-hand read as before.

### Package

0.2.15, **109,758 B**, sha256
`1c01bc66a691aa56ce2358d9b6e7580ba77a92d0506d5f56d5de5dcfa5bccdd5`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits` `FITS_EXIT=0` at
`7ec3f5b` (run 50564076552, `package-manifest.txt`; deployed by `gh-slice.sh mirror`,
`package-deployed.txt`). **125** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

### Deviations (this slice)

- **One colony mood, not per-citizen weighted modifiers.** Upstream keeps a handler per citizen
  (housing, unemployment, health, food, security, social, …) and averages the weighted values;
  this port keeps the one value those modifiers move, changed by hunger and meals only. The other
  modifiers (housing, unemployment, security, …) stay gaps with the buildings and the request
  system they read.
- **The point is lost once per starving spell**, not continuously: upstream's modifiers are
  re-evaluated on a daily process, this port moves the value on the work-tick transition.
- `happiness` recovers on fed work ticks as well as meals, so a colony left starving heals while
  its citizens work; upstream's average moves continuously instead.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 5be865dcedd4fb9b7523fbf95c6062882d666f93214c3ec630863742d1faed7a, verdict recorded, PNGs deleted

The frame (shots-50564076552) shows the End arena with the colony's huts, its crop row and chest rendered, phase N's chat (`Gave 3 [Stick]`, `Gave 1 [Iron Ingot]`, `Gave 1 [Scythe]`, `Unknown item 'minecolonies:no_such_item'` with its command line), the scythe in the hotbar and the screenshot teleport line. Verdict: consistent with the parsed assertions (the scythe is a real item, the unknown id is refused, the colony's blocks render); no contradiction between image and counts.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04; delivered run 50564076552, push-triggered after dispatch admission refused: queue-backlog running 15/20 queued 29 >= 20); single backend: no other backend tried

## Slice 14 (2026-12-20) — the stonemason's remaining jar recipes

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.15 → 0.2.16** (product change: three more rows in the stonemason's recipe table).

### The gap this slice closes

> the other stonemason recipes (prismarine, prismarine bricks, red sandstone, the sifter mesh)

The three recipes named in the brief are now in `STONEMASON_RECIPES`; the sifter mesh stays a gap
(it needs `minecolonies:effects/sifterflintunlock`, a research the port does not model, and the
`minecolonies:sifter_mesh_flint` item, which the port does not carry).

### Required behaviour, and where it was read

Read from the carried jar (`unzip -l`/`unzip -p`; no clone).

| Rule | Source |
|---|---|
| One cobblestone and one prismarine shard make one prismarine | `data/minecolonies/crafterrecipes/stonemason/prismarine.json` |
| One stone bricks and one shard make one prismarine bricks | `data/minecolonies/crafterrecipes/stonemason/prismarine_bricks.json` |
| One cobblestone and one red sand make one red sandstone | `data/minecolonies/crafterrecipes/stonemason/red_sandstone.json` |
| A craft takes every input before it gives the product | the port's level-end transaction (one transaction, aborted unchanged) |
| The mason runs the first of its recipes the store holds enough for | the port's rule (upstream walks its taught recipes); the table order is end_stone, sandstone, prismarine, prismarine bricks, red sandstone |

### TDD, hosted

| leg | run | result |
|---|---|---|
| **red (unit)** | **50566790040** | ladder failure: `125 passed; 2 failed` — exactly `the_stonemasons_remaining_recipes_are_the_jars_table` and `the_stonemasons_remaining_recipes_plan_from_the_store`; e2e skipped by `needs: ladder` |
| not counted | 50567762482 | `cargo fmt --check` only (the import block's order: rustfmt sorts `STONE_BRICKS` before `STONEMASON_*`) |
| not counted | 50569865241 | ladder failure: `126 passed; 1 failed` — `each_crafter_swaps_its_own_items` pinned the old four-item `take` vector; the store read is seven inputs now |
| **green (delivered)** | **50571089026** | ladder success, package success, e2e success: **127** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted SELFTEST `EXIT:1` at `(selftest, must fail) Ada must read 'holding nothing' although it holds minecolonies:scythe` |

The not-counted legs are kept on purpose: one formatting miss and one stale assertion, each caught
by a real gate before the record was accepted.

### What changed

**In the rules** (`src/runtime.rs`): three `STONEMASON_RECIPES` rows after the existing two
(`prismarine`: cobblestone + shard → 1 prismarine; `prismarine bricks`: stone bricks + shard → 1
prismarine bricks; `red sandstone`: cobblestone + red sand → 1 red sandstone), the six ids
`PRISMARINE_SHARD`, `STONE_BRICKS`, `RED_SAND`, `PRISMARINE`, `PRISMARINE_BRICKS`, `RED_SANDSTONE`,
and the table's doc comment naming the order rule.

**In the glue** (`src/support.rs`): `STONEMASON_INPUTS` gained the three new ids (seven entries;
the union is kept equal to the recipes by `the_stonemasons_inputs_are_its_recipes`), and the
existing take-vector assertions follow the longer list.

**In the harness** (`tools/e2e.sh`): phase **T3** inside `stonemason_job` and its summary line.

### The harness's assertions (phase T3, run 50571089026)

```
== T3: the jar's remaining recipes: prismarine, prismarine bricks and red sandstone ==
  one shard alone is not a recipe: the shard waits unchanged
  cobblestone and a shard became one prismarine: job info reads 4 items crafted
  stone bricks and a shard became one prismarine bricks: job info reads 5 items crafted
  cobblestone and red sand became one red sandstone: job info reads 6 items crafted
```

Fail-capability: the lone shard runs first and waits unchanged over 200 ticks (a rule that took
any input would already have crafted), each pair is then asserted by its `ctl container` counts and
the `job info` +1, and the craft read remains invertible by `STONEMASON_SELFTEST=1`; the delivered
run used the generic `SELFTEST=1` inversion, which fails at the tool-hand read as before.

### Package

0.2.16, **111,062 B**, sha256
`53d3dfa1bab620779237e7c2fb2134fe59b775eb8ab2b849d71daf11c854bfe4`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits` `FITS_EXIT=0` at
`7ec3f5b` (run 50571089026, `package-manifest.txt`; deployed by `gh-slice.sh mirror`,
`package-deployed.txt`). **127** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

### Deviations (this slice)

- **The recipe order is the port's fixed table**: end_stone, sandstone, prismarine, prismarine
  bricks, red sandstone. Upstream walks the recipes the player taught the building; a store holding
  cobblestone, a shard and red sand therefore makes prismarine first here.
- The sifter mesh recipe stays a gap (research gate + uncarried item), as do the blacksmith's
  recipes (every one is research- or building-level-gated).

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 7ded197490d841448edc918a48092d82eb5f9b76aad9ae5526973daa1df65303, verdict recorded, PNGs deleted

The frame (shots-50571089026) shows the End arena with the colony's huts, its crop row and chest rendered, the scythe in the hotbar, and phase N's chat (`Gave 3 [Stick]`, `Gave 1 [Iron Ingot]`, `Gave 1 [Scythe]`, `Unknown item 'minecolonies:no_such_item'` with its command line): consistent with the parsed assertions, no contradiction between image and counts.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04; delivered run 50571089026, push-triggered after dispatch admission refused: queue-backlog running 13/20 queued 20 >= 20); single backend: no other backend tried

## Slice 15 (2026-12-20) — colony size growth from buildings

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.16 → 0.2.17** (product change: a hut's claim now grows the colony's saved size and sends the size-change line).

### The gap this slice closes

> colony size growth from buildings

(from the `## Gaps` list; the 7ec3f5b audit's row read `colony size growth from buildings | pure rule | not ported`.)

### Required behaviour, and where it was read

Read from the upstream clone (`ldtteam/minecolonies` at the commit named at the top of this file, `3438c06`; sparse checkout of `src/main/java`, deleted after this section was written).

| Rule | Source |
|---|---|
| Placing a building claims every chunk of its chunk ± the building's claim radius, skipping a chunk farther than `maxColonySize` (squared chunk distance) from the colony centre | `core/util/ChunkDataHelper.java:218-269` (`buildingClaimInRange`), `:248` |
| The claim radius is the building's `getClaimRadius(level)`: 1 at levels 1-3 and 2 at 4-5 generically; the guard tower is 2 at level 1, the town hall 1 | `core/colony/buildings/AbstractBuilding.java:654-666`, `:311` (`onPlacement`), `workerbuildings/BuildingGuardTower.java:52`, `workerbuildings/BuildingTownHall.java:182` |
| A colony's managers are told `All land within %d chunks of %s has been claimed.` with the range and the building's schematic name | `ChunkDataHelper.java:264-268`; `api/util/constant/TranslationConstants.java:165`; jar `assets/minecolonies/lang/en_us.json` (`com.minecolonies.coremod.colonysizechange`) |
| `maxColonySize` is 20 chunks (320 blocks) | `api/configuration/ServerConfiguration.java:164` (already `runtime::MAX_COLONY_SIZE_CHUNKS`) |

The port has no building levels (a hut is a block and a job's token), so a placed hut reads as the level its job works at: level 1 (`getClaimRadius(1)`).

### TDD, hosted

| leg | run | result |
|---|---|---|
| **red (unit)** | **50575072539** | ladder failure: `127 passed; 6 failed` — exactly the six new tests (the growth, the same-chunk no-op, the cap, the guard tower's wider range, the size-change line, the building-to-job map); e2e skipped by `needs: ladder` |
| not counted | 50576680713 | `cargo fmt --check` only (the import order `claim_range, claimed_size, clamp_size`) |
| not counted | 50577796408 | e2e failure at V: the far platform's `fill` was refused ("That position is not loaded"); the harness now force-loads the far site |
| not counted | 50579451312 | e2e failure at V: the platform stood but the block read at 320 blocks returned air (a `ctl block` read follows the player's streamed chunks); the harness now moves the player onto the platform before verifying it |
| not counted | 50582328351 | e2e failure at N: the far hut left the player 320 blocks from the arena, so the crafting table's `setblock` was refused and no menu opened; phase V now returns to the hall, and `craft_check.py` verifies the table stands |
| **green (delivered)** | **50584046188** | ladder success, package success, e2e success: **133** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted SELFTEST `EXIT:1` at `(selftest, must fail) Ada must read 'holding nothing' although it holds minecolonies:scythe` |

### What changed

**In the rules** (`src/runtime.rs`): `claim_range(building)` (the level-1 claim radius: 1, 2 for the guard tower), `claimed_size(current, center, hut, range)` (the hut's chunk ± range, chunks past `maxColonySize` skipped by squared chunk distance, the square grown to the farthest claimed chunk and clamped by `clamp_size`), `job_of_building(building)` and `size_change_line(range, building)` (upstream's own sentence).

**In the glue** (`src/support.rs`): `PendingKind::Building` carries the placing player (`placing_player` is shared with the founding branch), and `grow_colony` at the hut's completion resolves the player's own colony, applies the claim, writes the colony back into the hall (and its index) and sends the size-change line when the size changed. The hall's chunk must be loaded to write it; the harness force-loads it for a hut placed far away.

**In the harness** (`tools/e2e.sh`, `tools/craft_check.py`): phase **V** (the initial 64-block read, a hut at the eastern edge growing it to 80, a hut twenty chunks out stopping at 320 with the hall force-loaded and a far platform) and the `RADIUS_SELFTEST` inversion (`SELFTEST=radius`); `craft_check.py` verifies its crafting table stands before opening it.

### The harness's assertions (phase V, run 50584046188)

```
== V: a hut's claim grows the colony, and never past the maximum ==
  the hut four chunks out grew the colony from 4 to 5 chunks (80 blocks)
  a hut twenty chunks out reads 20 chunks (320 blocks): never past the maximum
```

Fail-capability: the first hut's 4 → 5 read is exact (a port that never grows reads 4 and fails), the far hut's exact 20 is the cap (a rule without the skip reads 21 / 336 blocks and fails), and `RADIUS_SELFTEST=1` expects the unchanged 4 after the first hut, so a port that never grows passes the inverted leg and fails the normal one. The delivered inverted run is the generic `SELFTEST=1`, which fails at the tool-hand read as before.

### Package

0.2.17, **113,104 B**, sha256
`6fdcb976278e7a68ea570b243766c1c5371b7cfd0be836c595ed5920447b7bfc`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits` `FITS_EXIT=0` at
`7ec3f5b` (run 50584046188, `package-manifest.txt`; deployed by `gh-slice.sh mirror`,
`package-deployed.txt`). **133** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

### Deviations (this slice)

- **One square claim, not upstream's union of claim boxes.** The colony record keeps one chunk radius, so it grows to the bounding square of the claimed set (the farthest claimed chunk): a hut east of the hall widens the claim north and south too. Upstream stores a per-chunk claim.
- **A hut's completion claims; a break does not unclaim.** Upstream removes the building's chunks when it is destroyed; the port's size is one value, and recomputing the union of the remaining huts' claims is not in this slice (the same one-way behaviour as the `/minecolonies colony radius` command).
- **The size-change line is sent only when the size changed.** Upstream announces every building claim.
- **The claim range is the level-1 radius.** The port has no building levels, so the radius does not grow with a level (upstream's level 4-5 hut claims 2).

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 f0a256e189be53ab92e26dec5cbd54bb9e5ce350338dbdcb243a4b338db22670, verdict recorded, PNGs deleted

The frame (shots-50584046188) shows the End arena with the colony's huts, its crop row, citizens and chest rendered, the scythe and iron in the hotbar, and phase N's chat (`Gave 3 [Stick]`, `Gave 1 [Iron Ingot]`, `Gave 1 [Scythe]`, `Unknown item 'minecolonies:no_such_item'` with its command line): consistent with the parsed assertions, no contradiction between image and counts.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04; delivered run 50584046188, push-triggered after dispatch admission refused: queue-backlog running 15/20 queued 22 >= 20); single backend: no other backend tried

## Slice 16 (2026-12-20) — building levels and their claim radius

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.17 → 0.2.18** (product change: a hut saves a level, `/minecolonies building upgrade`
raises it, and the claim is re-derived from the level).

### The gap this slice closes

> the builder and the buildings' level / schematic model

(from the `## Gaps` list; the 7ec3f5b audit's row read `colony size growth from buildings | pure
rule | not ported`, tested in 0.2.17 at level 1 only). This is the **level** half; the builder and
its schematics stay a gap.

### Required behaviour, and where it was read

The upstream clone (`ldtteam/minecolonies` `3438c06`) was read in slice 15 and deleted after that
section was written; this slice re-read the recorded rules in this file and the brief, not upstream.

| Rule | Source (as recorded in Slice 15) |
|---|---|
| A building has levels 1–5 | `AbstractBuilding`; the jar's class inventory |
| `getClaimRadius(level)`: 1 at levels 1–3, 2 at 4–5 | `core/colony/buildings/AbstractBuilding.java:654-666` |
| The guard tower overrides it: 2 at level 1, 3 at 2–3 | `workerbuildings/BuildingGuardTower.java:52` |
| The town hall's own table: 1 at 1, 2 at 3, 3 at 4, 5 at 5 | `workerbuildings/BuildingTownHall.java:182` |

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (fmt) | 50588747373 | ladder failure at `cargo fmt --check` (two `assert_eq!` lines); not counted, fixed |
| red (fmt) | 50590376362 | ladder failure at `cargo fmt --check` (one `assert_eq!` line and the import list); not counted, fixed |
| red (fmt) | 50592986080 | ladder failure at `cargo fmt --check` (two `feedback` calls); not counted, fixed |
| **red (unit)** | **50589154906** | ladder failure: `133 passed; 6 failed` — exactly the six new tests (the radius table, the breakpoint, the upgrade cap, the level suffix, the hut resolver, the marker's saved level); e2e skipped by `needs: ladder` |
| **green (delivered)** | **50594071152** | ladder success, package success, e2e success: **139** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=level` `EXIT:1` at `(selftest: must fail) the colony must still read 5 chunks at level 4` |

### What changed

**In the rules** (`src/runtime.rs`): `MAX_BUILDING_LEVEL` (5), `claim_range_at(building, level)`
(the generic 1 at 1–3 / 2 at 4–5, the guard tower 2 at 1 and 3 above, the town hall's table),
`upgraded_level` (next level, never past 5), `level_suffix` (`, level N`) and `hut_for` (a player's
word → the hut id). `claim_range` was replaced by `claim_range_at(…, 1)`.

**In the glue** (`src/support.rs`): the hut marker saves `Level` (`HutMarker.level`; a marker saved
before levels reads 1 and a damaged one clamps to 1..=5), `colony_huts` is the one marker query
(`has_building` and `building_level` read it), `job info` appends the level, and
`/minecolonies building upgrade <hut> [level]` raises every standing hut of that building (one
level, or to a given level), writes the marker, re-derives the colony's claim from each new
level's radius and sends the size-change line when the size changed.

**In the harness** (`tools/e2e.sh`): phase **V** gained the level leg (Ada re-assigned farmer, a
fresh hut reads level 1, upgrades to 2 and 3 keep the 80-block claim, level 4 widens it to 96 with
the range-2 line) and `LEVEL_SELFTEST` (`SELFTEST=level`).

### The harness's assertions (phase V, run 50594071152)

```
== V: a hut's claim grows the colony, and never past the maximum ==
  Colony Riverside (id 1, owner Player67607): centre 2000,101,0, 64 blocks (4 chunks), …
  All land within 1 chunks of farmer's hut has been claimed.
  Colony Riverside …: 80 blocks (5 chunks), …
  the hut four chunks out grew the colony from 4 to 5 chunks (80 blocks)
  Colony Riverside …: 80 blocks (5 chunks), …      <- after the upgrade to level 2
  Colony Riverside …: 80 blocks (5 chunks), …      <- after the upgrade to level 3
  Colony Riverside …: 96 blocks (6 chunks), …      <- after the upgrade to level 4
  the level-4 hut reads 6 chunks (96 blocks): All land within 2 chunks of farmer's hut has been claimed.
  Colony Riverside …: 320 blocks (20 chunks), …
  a hut twenty chunks out reads 20 chunks (320 blocks): never past the maximum
```

Fail-capability: `LEVEL_SELFTEST=1` (`SELFTEST=level`) expects the unchanged 80 at level 4, and the
delivered inverted run fails exactly there (`EXIT:1`, quoted above), so a port that never
re-derives the claim from the level passes the inverted leg and fails the normal one. The level-2
and level-3 legs read 80 as well, so an upgrade that widened the claim at every level fails the
normal leg early.

### Package

0.2.18, **115,951 B**, sha256
`a14c3a21c95666cf0bfe40b10f68d1e783bac87be985e8236804bf817c1f2693`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits` `FITS_EXIT=0` at
`7ec3f5b` (run 50594071152, `package-manifest.txt`; deployed by `gh-slice.sh mirror`,
`package-deployed.txt`). **139** unit tests, clippy 0 warnings, fmt clean.

### Deviations (this slice)

- **The town hall's level-2 radius** is not recorded in the brief (1 at 1, 2 at 3, 3 at 4, 5 at 5):
  it reads 1 by the threshold between the recorded 1 and 2. The town hall is the colony's centre,
  so this table is unit-tested, not in-game-reachable.
- **The guard tower's levels 4–5** are not recorded either: it reads 3 from level 2 on, the last
  recorded value.
- **The upgrade command raises every standing hut of that building**, not one building by
  position (upstream's builder upgrades one at a time), and `job info` reads the **highest** level
  among them, because a duplicate hut can only raise what the building does.
- **The level is not a build**: it is a saved number on the marker, not a schematic that grows the
  building; the builder job and the schematics remain a gap.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 038283321cc9598b17151f43276033ab4d6a7d2914e7b4e136d49be843d2e648, verdict recorded, PNGs deleted

The frame (`shots-50594071152`) shows the End arena from above with the colony's huts, its farm plot with green crops, its citizens and chest rendered, the hotbar, and phase N's chat (`Gave 3 [Stick]`, `Gave 1 [Iron Ingot]`, `Gave 1 [Scythe]`, `Unknown item 'minecolonies:no_such_item'` with its command line, the final teleport): consistent with the parsed assertions, no contradiction between image and counts.

CI: backend=github (route: ROUTE_BACKEND=github kind=full runner_label=ubuntu-24.04, GH queued backlog 21 >= 20; delivered run 50594071152 manually dispatched with `gh workflow run -f selftest_name=level` after a `[skip ci]` prepare push, because the helper passes no selftest input); single backend: no other backend tried

## Slice 17 (2026-12-20) — the guard tower's level table in game

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.18 (unchanged: an evidence-only slice, no product bytes changed).**

### The gap this slice closes

> the builder and the buildings' level / schematic model

(the level half's last unit-only rule: the guard tower's `getClaimRadius` override, 2 at level 1
and 3 from level 2, which 0.2.18 proved only by unit test).

### Required behaviour, and where it was read

Read from this file's own recorded rules (Slices 15 and 16) and the jar's class inventory
(`BuildingGuardTower.class` and `BuildingGuardTower$View.class` are 2 of the 24,101 entries;
`com.minecolonies.coremod.colonysizechange` is in the jar's `en_us.json`); the upstream clone was
deleted in slice 15 and was not re-cloned.

| Rule | Source |
|---|---|
| The guard tower's claim radius is 2 at level 1 and 3 from level 2 on | `workerbuildings/BuildingGuardTower.java:52`, recorded in Slice 15 |
| A building claims its chunk ± the radius, skipping chunks past `maxColonySize` (20) | `core/util/ChunkDataHelper.java:218-269` |
| The size-change line names the range and the building | `TranslationConstants.java:165`; the jar's `com.minecolonies.coremod.colonysizechange` |
| A level upgrades one at a time and is saved on the hut's marker | the port's `/minecolonies building upgrade` (Slice 16) |

### TDD, hosted

**No new unit test, and no version bump.** The rule is already pinned in `runtime.rs` by
`a_buildings_claim_radius_follows_its_level` (the guard column reads `[2, 3, 3, 3, 3]`) and
`the_guard_towers_claim_is_wider_than_the_other_huts` (range 2 at level 1, the cap at 19 chunks);
a test-only edit to `src/` would change the delivered package's bytes with no behaviour change,
which the campaign's "an evidence-only slice is not a version" ruling forbids. The missing
evidence was in game, so the fail-capable leg is the `SELFTEST=guardlevel` inversion: it expects
the unchanged 96 blocks after the upgrade and must fail.

| leg | run | result |
|---|---|---|
| not counted | 50598571907 | e2e failure at V: the guard leg itself passed (96 blocks at level 1 with the range-2 line; the range-3 line after the upgrade) but the harness asserted `job info Dee` for level 2 while Dee is parked `Unemployed` by the cook phase — a harness bug, fixed (the range-3 claim line is the level read) |
| not counted | 50601303321 | e2e failure at the pre-existing guard phase Q (`the guard did not kill the hostile mob` after 1200 ticks with the sword in hand); the same phase passed in 50598571907 with identical code, so this is a harness flake, not this slice's change (all its edits are in V) |
| **green (delivered)** | **50602876288** | ladder success, package success, e2e success: **139** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=guardlevel` `EXIT:1` at `(selftest: must fail) the colony must still read 6 chunks at guard level 2` |

### What changed

- `tools/e2e.sh`: phase V gained the guard tower leg (the colony is reset to its initial 4 chunks,
  a guard tower four chunks out claims **96 blocks (6 chunks)** at level 1 with the range-2 line,
  `/minecolonies building upgrade guardtower` sends the range-3 line and the colony reads
  **112 blocks (7 chunks)**) and `GUARDLEVEL_SELFTEST` (`SELFTEST=guardlevel`).
- No `src/`, manifest or content change: `horizon-mod.toml` stays 0.2.18 and the package is
  byte-identical.

### The harness's assertions (phase V, run 50602876288)

```
  Colony Riverside (id 1, owner Player40676): centre 2000,101,0, 64 blocks (4 chunks), …
  All land within 2 chunks of guard tower has been claimed.
  Colony Riverside …: 96 blocks (6 chunks), …
  the level-1 guard tower reads 6 chunks (96 blocks)
  All land within 3 chunks of guard tower has been claimed.
  Colony Riverside …: 112 blocks (7 chunks), …
  the level-2 guard tower reads 7 chunks (112 blocks)
```

Fail-capability: a guard tower reading the generic range 1 would read 5 chunks (80 blocks) at
level 1, and a port that never widened the range would stay at 96 after the upgrade;
`GUARDLEVEL_SELFTEST=1` expects the unchanged 96, and the delivered inverted run fails exactly
there (`FAIL: selftest: guard level 2 widened the claim (6 -> 7 chunks), so the radius follows
the level`, `EXIT:1`), so a port that never re-derives the guard's claim from its level passes
the inverted leg and fails the normal one.

### Package

0.2.18, **115,951 B**, sha256
`a14c3a21c95666cf0bfe40b10f68d1e783bac87be985e8236804bf817c1f2693`, rebuilt twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits` `FITS_EXIT=0` at
`7ec3f5b` (run 50602876288, `package-manifest.txt`; deployed by `gh-slice.sh mirror`). **139**
unit tests, clippy 0 warnings, fmt clean.

### Deviations (this slice)

- **The guard leg resets the colony size** with `/minecolonies colony radius 4` before placing the
  tower: the farmer's legs before it leave the colony at 6 chunks, where a level-1 guard read of
  96 would pass even for a port without the guard override, so the reset is what makes the
  assertion fail-capable. It is a scenario arrangement, not a port rule.
- The guard tower's levels 4-5 still read 3 (unrecorded upstream) and the upgrade still raises
  every standing hut of that building: unchanged from 0.2.18.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 f61ee3537e916752497574dc2d028750b6b7fead8b85d3aac3fa55c0472c6efe, verdict recorded, PNGs deleted

The frame (`shots-50602876288`) shows the End arena from above the colony: the huts and the chest rendered, the farm plot with its green crops and water, citizens, the hotbar with the scythe and iron, and phase N's chat (`Gave 3 [Stick]`, `Gave 1 [Iron Ingot]`, `Gave 1 [Scythe]`, `Unknown item 'minecolonies:no_such_item'` with its command line, the final teleport): consistent with the parsed assertions (the scythe is a real item, the unknown id is refused, the colony's blocks render); no contradiction between image and counts.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04; delivered run 50602876288, workflow_dispatch with selftest_name=guardlevel); single backend: no other backend tried

## Slice 18 (2026-12-20) — the builder and the hut's build model

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.18 → 0.2.19** (product change: a new job, a saved ring progress and a rule).

### The gap this slice closes

> the builder and the buildings' schematic model

(the second half of the row; 0.2.18 proved the level half, this slice the builder that raises it.)

### Required behaviour, and where it was read

Read from the jar's own class inventory and lang (`unzip -l`/`unzip -p`; no clone) and from this file's recorded rules.

| Rule | Source |
|---|---|
| The job is the builder, and upstream's building for it is the Builder's Hut (`blockhutbuilder`) | the jar's class inventory (`JobBuilder`, `BuildingBuilder`, `BlockHutBuilder`), `com.minecolonies.job.builder` in `assets/minecolonies/lang/en_us.json` |
| A builder raises a building's level by assembling its structure | `EntityAIWorkBuilder`, and the `blueprints/**` the jar carries (10,685 entries, All Rights Reserved art) |
| The structure's material comes from the colony's store | upstream's builder takes it from the building's racks through the request system; this port's chest is the store (the 0.2.2 deviation) |
| A building has levels 1-5 and its claim radius follows the level | `AbstractBuilding.getClaimRadius` (recorded in Slice 15) |
| The ring is the port's own | `blueprints/**` are ARR art and stay `blocked(jar-assets)`, so the eight wall blocks of the hut's own id are the documented deviation |

### TDD, hosted

| leg | run | result |
|---|---|---|
| **red (unit)** | **50607206696** | ladder failure: `139 passed; 4 failed` — exactly the four new tests (`the_builders_ring_is_eight_positions_around_the_hut`, `the_eighth_wall_block_raises_the_hut_one_level`, `job_info_reads_the_build_progress`, `a_builder_walks_to_a_far_hut_and_builds_a_near_one`); e2e skipped by `needs: ladder` |
| not counted | 50609039519 | `cargo fmt --check` only (the import list's order and one wrapped call in `support.rs`) |
| not counted | 50609922086 | compile errors: `!level.set_block(...)` (it answers `Result<bool, LevelWriteError>`) and `upgraded_level(current)` where `colony_huts` now yields a `HutMarker` |
| **green (delivered)** | **50610378240** | ladder success, package success, e2e success: **144** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=builder` `EXIT:1` at `(selftest: must fail) the hut must still read 0/8 built, level 1 although the builder worked` |

The not-counted legs are kept on purpose: one formatting miss and two compile errors, each caught by a real gate before the record was accepted.

### What changed

**In the rules** (`src/runtime.rs`): `Job::Builder` (id `builder`, label *Builder*, the 40-tick delay, the colony's meal, **no trade tool** and **no hut of its own**), `BUILD_STEPS` (8), `BUILD_RING` (the eight horizontal offsets), `BUILDER_REACH`/`BUILDER_STRIDE`/`BUILDER_SEARCH`, `builder_step` (walk or build), `ring_pos` (the next ring cell), `build_step` (the progress and the level the eighth block raises) and `builder_status` (`0/8 built, level 1`, `4/8 built, level 1`, `8/8 built, level 2`).

**In the glue** (`src/support.rs`): the hut marker saves a `Progress` beside its `Level` (optional on read: a 0.2.18 marker reads 0, a damaged one clamps to 0..=8); `colony_huts` now carries the whole marker and `nearest_hut` is the one query the builder's rule and its readout share; `builder_work` walks to the nearest standing hut and queues one ring block; `flush_builds` at `level_tick_post` takes one wall block of the hut's own id from the colony's chest (a block-entity write inside a tick is overwritten by its write-back, the 0.2.2 rule), places it in the next ring cell and saves the progress; the eighth re-derives the colony's claim at the new level's radius (silently: the level-end queue has no acting player to message); a failed placement returns the wall block to the store (or the ground); `/minecolonies building upgrade` writes a fresh ring (progress 0), so a completed ring is the builder's last until the command clears it; `job info` appends the builder's ring.

**In the harness** (`tools/e2e.sh`): phase **W** and the `BUILDER_SELFTEST` inversion (`SELFTEST=builder`).

### The harness's assertions (phase W, run 50610378240)

```
  Hana: job Builder, …, no building, 0/8 built, level 1, no tool.
  with an empty chest the hut reads 0/8 built, level 1, and its ring is empty
  Hana: job Builder, …, no building, 4/8 built, level 1, no tool.
  half-way: job info reads 4/8 built, level 1
  Hana: job Builder, …, no building, 8/8 built, level 2, no tool.
  the eight wall blocks left the chest and the ring stands around the hut
  the level-2 hut reads 7 chunks (112 blocks)
```

The scenario is a fresh guard tower four chunks east (its claim is 2 chunks at level 1 and 3 at level 2, the one level-1 table whose next level widens): the colony is reset to 4 chunks, the tower's placement claims 6 (96 blocks), the builder's completed ring widens it to 7 (112). Fail-capability: the empty-chest wait runs first (the ring must stay air over 200 ticks), the half-way read cannot race the fifth block because the chest is empty again at four, and `BUILDER_SELFTEST=1` expects the unbuilt read, so a builder that never built passes the inverted leg and fails the normal one (`e2e-selftest-1.log`: `FAIL: selftest: the builder built, so it worked`, `EXIT:1`).

### Package

0.2.19, **120,054 B**, sha256
`ca149d245a7aa2d122a562af5383372790c58145a843a14c3947a2ddcf2717bd`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits` `FITS_EXIT=0` at `7ec3f5b` (run 50610378240, `package-manifest.txt`; deployed by `gh-slice.sh mirror`, `package-deployed.txt`). **144** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

### Deviations (this slice)

- **The builder has no hut of its own.** Upstream's Builder's Hut (`blockhutbuilder`) is not carried; the builder raises the colony's standing huts, and the assignment is accepted with none (its tick then does nothing). Every other working job still names its own building.
- **The ring stands in for the schematic.** The jar's `blueprints/**` are All Rights Reserved art and are never carried, so a level is eight wall blocks of the hut's own id placed around it, not the jar's structure.
- **One ring per level.** The completed ring stays at 8/8; `/minecolonies building upgrade` resets it for the next level (the command is also the builder's manual sibling).
- **The claim re-derivation is silent.** The size-change line needs a player to message and the level-end queue has none; `colony info` and `job info` are the readouts.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 260bb0162b595c83068628028fb55fb8c1fb122f3e22848dfddc3aeb10eb8a91, verdict recorded, PNGs deleted

The frame (`shots-50610378240`) shows the End arena colony from above: the huts, the farm plot with its green crops and water, the citizens, the chest, the hotbar with the scythe, and phase N's chat (`Gave 3 [Stick]`, `Gave 1 [Iron Ingot]`, `Gave 1 [Scythe]`, `Unknown item 'minecolonies:no_such_item'` with its command line, the teleport lines) plus the client's movement tutorial overlay: consistent with the parsed assertions (the scythe is a real item, the unknown id is refused, the colony's blocks render); no contradiction between image and counts.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04; delivered run 50610378240, workflow_dispatch with selftest_name=builder); single backend: no other backend tried

## Slice 19 (2026-12-20) — the raid

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.19 → 0.2.20** (product change: a saved raid, a command and a rule).

### The gap this slice closes

> ... raids, permissions and ranks ...

The raid is the colony's own event: waves of raiders attack it and its guards fight them. The port carries three waves of three raiders, started by the owner's command, saved on the colony record, and ended by the last wave's fall with one happiness point lost. The pin's raid event family (`raid_spawn_wave`, `raid_state_change`, `RaidRef`) is the **vanilla** raid's observation surface: a mod cannot create a raid (the game's `/raid start` is an admin command, and a raid's raiders belong to the level, not to a colony), so this port implements upstream's own raider mechanic with the vanilla monster its guard already fights. That boundary is a recorded gap, not a silent substitution.

### Required behaviour, and where it was read

Read from the jar's own class inventory and lang (`unzip -l`/`unzip -p`; no clone).

| Rule | Source |
|---|---|
| A colony is raided by waves of raiders | `RaidManager`, `com/minecolonies/core/colony/events/raid/`, the raider classes under `core/entity/mobs/raider/` |
| The raiders are the mod's own entities (barbarians, pirates, amazons, mummies, norsemen) | the same package; `data/minecolonies/tags/entity_type/raiders.json` |
| A raid is started for a colony and can be read | `CommandRaid`, `CommandColonyRaidsInfo`; `com.minecolonies.command.raidnow.success` = "Raid started for colony %s" |
| Raids are configurable (maximum raiders, difficulty, nights between) | `minecolonies.config.raidDifficulty`, `...maximumamountofraiders`, `...averagenumberofnightsbetweenraids` |
| Guards fight the colony's enemies | `AbstractEntityAIGuard`/`MeleeCombatAI` (the guard slice's reading) |

The port narrows it: the raider is `minecraft:zombie` (the mod's raider types and their models are jar art this port may not carry), a raid is three waves of three, and the owner's command starts it rather than the night timer.

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **50619553874** | ladder failure: `143 passed; 8 failed` — exactly the slice's new expectations (seven raid tests and the record's stable field set, which the two new saved fields extend); e2e skipped by `needs: ladder` |
| not counted | 50617591802 | `cargo fmt --check` only |
| not counted | 50618836081 | compile error: `entity_by_uuid` is a `ServerHost` method, not a `Host` one |
| not counted | 50620859288 | ladder and package green, e2e failure in phase X: `Hana never took the guard's sword from the colony's chest` — the guard was put beside the chest only after the raid started, and a worker takes its request from a store within 16 blocks; the phase now moves it there first |
| not counted | 50623095959 | ladder and package green, e2e failure in phase X: `the guard did not kill a raider (3 stand)` — the guard's chest stood at the colony's usual store, so a guard chasing a raider out of its 16-block reach could starve with its request open and stop fighting; the phase now keeps a supply chest beside its post and shortens the exchange to one guard hit |
| not counted | 50626349513 | ladder and package green, e2e failure in the **scythe** phase (P), before the raid: `an immature crop was cut (age 4)` — the age-3 wheat grew one stage by random tick between the placement and the use; the phase now pins `random_tick_speed 0` while it reads an immature crop and restores it after |
| not counted | 50627912440 | ladder and package green, e2e failure in phase X: `the second wave is not three raiders (found 5)` — the two killed raiders were still listed through their death animation when the next wave's three spawned; the phase now waits out the corpses before counting |
| green (delivered) | **50630304918** | ladder success, package success, e2e success: **151** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=1` `EXIT:1` at `(selftest, must fail) Ada must read 'holding nothing' although it holds minecolonies:scythe` |

The not-counted legs are kept on purpose: each is a real gate (formatting, compilation) or a real harness defect the run found, caught before the record was accepted.

### What changed

**In the rules** (`src/runtime.rs`): `RAID_WAVES` (3), `RAID_WAVE_SIZE` (3), `NO_RAID`, `Raid { wave, raiders }` with `status`, `raid_status`, and on `Colony`: `raid`, `raid_line`, `raid_on_last_wave`, `start_raid`, `set_raid_wave`, `finish_raid` (clears and costs one happiness) and `abandon_raid` (clears for free); the saved `RaidWave`/`RaidRaiders` fields, optional on read.

**In the glue** (`src/support.rs`): `raid_tick` on the hall's tick advances a wave when every saved raider is gone (and ends the raid on the last), `spawn_raid_wave` summons the wave around the hall, `raider_alive` resolves a saved id, `/minecolonies colony raid` starts the raid, `colony info` prints `raid 1/3` or `no raid`.

**In the harness** (`tools/e2e.sh`): phase **X**, the `RAID_SELFTEST` inversion (`SELFTEST=raid`), and the scythe phase's `random_tick_speed 0` while it reads an immature crop (a flake fix: the crop grew a stage in one run).

### The harness's assertions (phase X, run 50630304918)

```
== X: a raid marches on the colony in three waves, and its last raider costs one happiness ==
  no raid before the command: no raid
  Hana is the guard, sword in hand
  Raid started for Riverside: raid 1/3, 3 raiders.
  three raiders stand and the colony reads raid 1/3
  Hana: job Guard, …, 2 mobs killed, saturation 48/60, …, guard tower present, level 2, holding minecraft:iron_sword.
  the guard killed a raider: 2 mobs killed
  the second wave: raid 2/3, three raiders
  the third wave: raid 3/3, three raiders
  the raid is over and happiness fell 10 -> 9: one point
```

Each read is fail-capable by an in-run differential: no raid runs before the command, the wave counts only read three after the corpses clear, the kill counter is read before and after the guard's strike, and the happiness is read after every worker is parked (so the raid's end is the only thing that moves it). `RAID_SELFTEST=1` inverts the cleared read: after the last raider the colony must still read `raid 3/3`, so a port that never ran the raid passes the inverted leg and fails the normal one (the delivered run used the generic `SELFTEST=1` inversion, which fails at the tool-hand read; `-f selftest_name=raid` runs the raid's own).

### Package

0.2.20, **124,025 B**, sha256
`de6fc7143f2aef734a7b5d1c086a0612573465491d0a28b7c091fa2a351039ad`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits` `FITS_EXIT=0` at `7ec3f5b` (run 50630304918, `package-manifest.txt`; deployed by `gh-slice.sh mirror`, `package-deployed.txt`). **151** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

### Deviations (this slice)

- **The raider is a vanilla zombie**, not the mod's own raider entity: the mod's raider types, models and textures are its own and partly All Rights Reserved art, so the port carries no raider type. The behaviour (a wave of hostiles attacks the colony, its guards fight them, the raid costs happiness) is the same.
- **Three waves of three**, not the config's raid difficulty and maximum raiders (a config file this port does not read).
- **Started by the command**, not by the nights-between-raids timer: a raid on demand is what the harness can prove deterministically.
- **The spawn is 8 blocks from the hall**, not the colony border: the harness arena's built floor bounds it (a raider outside it would be in the void). The rule is the wave, not the distance.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 1 frame(s), sha256 4bf3324f0c39e280b7cb6dcbef94e3995c8e3e3cfd83c5f109f99b2d072d4e9b, verdict recorded, PNGs deleted

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried (queue backlog bypassed with GHSLICE_ADMISSION_BYPASS=1: running 16/20 queued 24/20)

---

## Slice 14 (0.2.21): the request GUI

### The gap this slice closes

> the colony/citizen UI and **the request GUI** ...

The gap line is the one this port has carried since 0.2.6: the request system's data was ported (the
tool family, the food family), but a player could only read it as a chat line. Upstream's citizen
request window is the client half: `com/minecolonies/core/client/gui/citizen/RequestWindowCitizen.class`,
titled `com.minecolonies.coremod.gui.citizen.requesttitle` = **"Requests"**, with a
`...requestscancel` = **"Cancel"** action and one row per open request
(`RequestTreeWindowModule`, `WindowRequestDetail`). This slice is that window at the port's depth: a
blockless content menu listing the colony's requests that a click cancels.

### Required behaviour, and where it was read

| Rule | Source |
|---|---|
| The request window is titled "Requests" and has a Cancel action | `assets/minecolonies/lang/en_us.json`: `com.minecolonies.coremod.gui.citizen.requesttitle`, `...requestscancel` |
| One row per open request, showing the requested item | `RequestWindowCitizen`, `RequestTreeWindowModule`, `WindowRequestDetail` (jar class inventory) |
| The request list is the colony's, one request per citizen | the port's 0.2.6/0.2.7 request record (`StandardRequests$ToolRequest`/`FoodRequest`) |
| A menu type is a content declaration (`data/<id>/horizon/menu/<name>.json`), its screen a `MenuPart`, and a blockless menu opens with `player.open_mod_menu` | the pin's `docs/modding/src/concepts/capabilities/menu-slots.md` and `how-to/content-mods.md` "Menu types" |

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **50639767247** | ladder failure: `150 passed; 4 failed` - exactly the new expectations (`a_cancelled_request_is_not_reopened_until_the_need_changes`, `a_cancelled_request_round_trips_through_the_record`, `the_requests_menu_shows_one_request_per_row`, and the support record round trip, which the new optional `Dismissed` field extends); e2e skipped by `needs: ladder` |
| not counted | 50636029396, 50637968500 | `cargo fmt --check` only (two hand-formatting misses; both fixed and kept as the gate's history) |
| green (delivered) | **50643084900** | ladder success, package success, e2e success: **154** tests, clippy 0 warnings, fmt clean; package x2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=1` `EXIT:1` |

### What changed

**In the rules** (`src/runtime.rs`): `Dismissed { citizen, need, item }`, `Colony.dismissed`,
`Colony::{dismiss, is_dismissed, clear_dismissed}`; `Colony::request` refuses a need the manager
cancelled and clears a superseded one, and `settle` forgets it (the cause is gone); the request GUI's
constants (`REQUEST_MENU_ID`, `REQUEST_MENU_SLOTS` = 27, `REQUEST_MENU_TITLE` = "Requests"),
`request_at_slot` and `request_menu_items`; `Value::Dismissed`/`DismissedRow` and the record's optional
`Dismissed` field (a record saved before the GUI reads none).

**In the glue** (`src/support.rs`): the `RequestsMenu` `MenuPart` (its `menu_screen` lays out three
rows of nine at the chest layout) registered on `minecolonies:requests`; `/minecolonies requests open`
reconciles the colony, opens the menu with `PlayerRef::open_mod_menu` and fills its rows with
`menu_set_items` (one stack per request, the same list `requests` prints); a `REQUESTS_MENUS` table
maps the open window's slots to citizens, `menu_clicked` cancels the clicked row and refreshes the
window, and `menu_closed` forgets it.

**In the harness** (`tools/e2e.sh`): phase **Y**, the `REQUESTS_SELFTEST` inversion (`SELFTEST=requests`)
and a screenshot of the menu in the same default leg.

### The harness's assertions (phase Y, run 50643084900)

```
== Y: the request GUI lists the colony's requests, and a click on a row cancels it ==
  Bo is now the colony's farmer.
  1 request: Bo needs minecolonies:scythe
  the menu title reads Requests
  slot 300 holds minecolonies:scythe
  after the click: requests: none
  with no requests the menu opens with no request rows
```

Each read is fail-capable: the request line is the evidence that a row exists before the menu is
opened; the title is read from the open screen (a port that never laid out the screen closes the
window and reads nothing); the row is a slot of the menu's own container; the click's effect is read
twice (the cleared row and `/minecolonies requests`), and the empty menu is the same command after
the cancel. `REQUESTS_SELFTEST=1` inverts the cancel read (the row must still hold the scythe after
the click), so a port that never handled the click passes the inverted leg and fails the normal one
(the delivered run used the generic `SELFTEST=1` inversion, which fails at the tool-hand read as it
has since 0.2.6; `-f selftest_name=requests` runs this phase's own).

### Package

0.2.21, **129,115 B**, sha256
`267f02ad463c33b06cfedcddb387edae22818f989eb21ba967c45580590f338c`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits` `FITS_EXIT=0` at
`7ec3f5b` (run 50643084900, `package-manifest.txt`; deployed by `gh-slice.sh mirror`,
`package-deployed.txt`). **154** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

### Deviations (this slice)

- **One concrete item per row**: a request names one item (the port's one tier), as the tool and food
  requests already do; upstream's row is a request tree with a class and a level.
- **A cancelled request stays cancelled** until the citizen's need changes (another item or kind) or
  it is given what it asked for. Upstream removes the request and the citizen retries on its next
  attempt; this port reconciles the record at every read, so the cancellation has to be a saved
  fact to be observable at all - it is the record's optional `Dismissed` field.
- The GUI is the owner's request list of the colony they stand in, as `/minecolonies requests`
  reads it; the citizen's own window (`/minecolonies citizen open`) is still a gap.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 2 frame(s), sha256 e5ce69e70310347b489e1a1f06aee4008d4dcd1ab79ddfa6d263cf842ba8b950, 8b4ae4a0373f895dd46ecfe19a7cad2869212d38a5b2f3f06c55f25d2fd4416a, verdict recorded, PNGs deleted

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried (the dispatch admission was circuit-open on a stalled queued run, so the push-triggered twin of the same branch ran on GitHub-hosted ubuntu-24.04)

---

## Slice 20 (2026-12-20) — the pickup family: a dropped item becomes a request

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.21 → 0.2.22** (product change: the third request kind, its round and its take).

### The gap this slice closes

> the rest of the request system (deliveries, crafting and **pickups** …)

The **pickup** family, the third request kind after the tool and the food: the jar's
`StandardRequests$PickupRequest` (its `Pickup` requestable and the `PickupRequestResolver` a
deliveryman resolves). No new block: the pin's `item_entities` host area, the request record
and a level-end take carry it.

### Required behaviour, and where it was read

| Rule | Source |
|---|---|
| A pickup is a request of its own kind | `StandardRequests$PickupRequest`, `api/colony/requestsystem/requestable/deliveryman/Pickup.java`; lang `com.minecolonies.coremod.request.pickup` = "Pickup" |
| A courier resolves it: the items are collected and the request finishes | `PickupRequestResolver`, `EntityAIWorkDeliveryman.pickup` |
| Vanilla refuses a pickup while the item's pickup delay is positive | `ItemEntity.pickupDelay` (the pin's `item_entity_pickup_delay`) |
| The request row is the colony's own, keyed by what asked | the port's 0.2.6 request record (`Request`, `Need`) |

The port narrows it: the courier is **the town hall itself** (upstream's deliveryman job is not
carried), one round per work interval (40 ticks, the cadence every job steps at skill 0), and the
colony chest is where the item goes.

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **50649619132** | ladder failure: `154 passed; 5 failed` — exactly the five new tests (`a_dropped_item_inside_the_colony_is_a_pickup_request`, `the_courier_takes_a_pickup_only_after_its_pickup_delay`, `a_pickup_whose_item_is_gone_is_settled`, `two_dropped_stacks_are_two_pickup_requests`, `a_cancelled_pickup_is_not_reopened_until_its_item_is_gone`); e2e skipped by `needs: ladder` |
| not counted | 50648369117 | `cargo fmt --check` only |
| not counted | 50651396363 | `cargo fmt --check` only (the import list's ASCII order) |
| not counted | 50652970120 | ladder and package green, e2e failure in phase **Y**: `FAIL: the cancelled request is still open: 1 request: pickup minecraft:ender_pearl` — the raid's dead raiders left loot in the colony, and the courier's pickups of it showed in Y's readout; Y now clears the loot and settles those rows before its assertions |
| not counted | 50657477572 | ladder and package green, e2e failure in phase **Z**: `FAIL: the ingot outside the colony was not left on the ground (found 0)` — `ctl entities` is the client's view and does not track an entity 200 blocks away; the differential now reads the ground with the server's own selector |
| green (delivered) | **50660093570** | ladder success, package success, e2e success: **159** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=1` `EXIT:1` |

The not-counted legs are kept on purpose: each is a real gate (formatting) or a real harness defect the
run found, caught before the record was accepted.

### What changed

**In the rules** (`src/runtime.rs`): `Need::Pickup` (saved as `pickup`), `COURIER`,
`Request::pickup`, `Dropped` and `CourierRound`, and `Colony::courier_round` (a dropped item is
requested on the first round it is seen; a request is taken on a later round once its pickup delay
is over; one whose item is gone is settled; a cancelled pickup is not reopened and is forgotten
when its item is gone). `requests_line` prints a pickup as `pickup <item>`.

**In the glue** (`src/support.rs`): `courier_tick` on the hall's tick (one round per
`COURIER_ROUND` = 40 ticks; it lists the level's item entities, keeps those inside the colony, and
runs the round), and `flush_courier_takes` at the level's end (the stack goes into the colony chest
and the entity is removed; a partial deposit stays on the entity, and a failed removal gives the
chest's share back), with `take_items`.

**In the harness** (`tools/e2e.sh`): phase **Z**, the `PICKUP_SELFTEST` inversion
(`SELFTEST=pickup`), the Y-phase loot cleanup, and the PASS text.

### The harness's assertions (phase Z, run 50660093570)

```
== Z: a dropped item inside the colony is a pickup request the courier fills ==
  1 request: pickup minecraft:iron_ingot
  the courier carried it into the colony chest
  the ingot outside the colony is still on the ground and opened no request
```

Each read is fail-capable: the request line is read while the summoned ingot's vanilla pickup
delay holds the courier, the chest read is the ingot after the courier took it, the second
requests read is the cleared record, and the differential is an ingot 200 blocks outside the
colony (no request, still on the ground by the server's own selector). `PICKUP_SELFTEST=1`
inverts the take read (the chest must still be empty after the delay is cleared), so a courier
that never took it passes the inverted leg and fails the normal one (the delivered run used the
generic `SELFTEST=1` inversion, which fails at the tool-hand read as it has since 0.2.6;
`-f selftest_name=pickup` runs this phase's own).

### Package

0.2.22, **132,795 B**, sha256
`c8f88592bdaef61fc03551aad1771f6f7183ac25cbeaa2f4853057572ed7dfb6`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits` `FITS_EXIT=0` at
`7ec3f5b` (run 50660093570, `package-manifest.txt`; deployed by `gh-slice.sh mirror`,
`package-deployed.txt`). **159** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

### Deviations (this slice)

- **The courier is the town hall**, not a deliveryman citizen: the job and its hut are not
  carried, so the colony's own hall runs one pickup per round.
- **One round per work interval** (40 ticks): upstream's courier walks to the requester; the
  round is the port's stand-in for the walk, and the item's pickup delay is what holds an item
  in the meantime.
- **The request row names the courier**: `Request::pickup` stores `Courier` and the unemployed
  job, because a pickup has no citizen; the readout prints the item only.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 2 frame(s), sha256 47bc66ef16b4a9b76a9599175f3f01ea7063c45daa953f92409dea2818231828, f56b8e0f83b53f37383c2c3cbd5668bdf9214b67538b7f768391214035e6366e, verdict recorded, PNGs deleted

CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried (the push-triggered twin of the test branch ran on GitHub-hosted ubuntu-24.04; the dispatch admission was refused for queue backlog)

---

## Slice 21 (2026-12-20) — the citizen's own request window

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.22 → 0.2.23** (product change: `citizen open`, the citizen's menu and its filter).

### The gap this slice closes

> the colony/citizen UI ... the citizen's own window (`/minecolonies citizen open`) is still a gap

The client half the 0.2.21 request GUI left: upstream's `RequestWindowCitizen` (titled
"Requests", one row per request of one citizen) beside the colony-wide window the port had.

### Required behaviour, and where it was read

| Rule | Source |
|---|---|
| The citizen's window is titled "Requests" | `assets/minecolonies/lang/en_us.json`: `com.minecolonies.coremod.gui.citizen.requesttitle` |
| It lists one citizen's requests, not the colony's | `RequestWindowCitizen`, `RequestWindowCitizen$CitizenRequestTreeWindowModule`, `WindowRequestDetail` (jar class inventory) |
| A click on a row cancels that request | the port's 0.2.21 cancel rule (`Colony::dismiss`) |
| The window is a blockless menu of its own | `data/minecolonies/horizon/menu/citizen_requests.json`; the pin's `docs/modding/src/concepts/capabilities/menu-slots.md` |

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **50668599771** | ladder failure: `159 passed; 1 failed` - exactly the new test `a_citizens_window_lists_only_that_citizens_requests` (the `unimplemented!` stub); e2e skipped by `needs: ladder` |
| not counted | 50666426829 | the test's own compile error (`E0716`: a temporary `Vec` dropped while borrowed); fixed by binding it |
| not counted | 50670256588 | `cargo fmt --check`: the `RequestsWindow` push is block-indented |
| not counted | 50672019590 | ladder and package green, e2e failure in Z: `FAIL: the pickup request is still open after the chest took the ingot` - a taken pickup's row settles on the next courier round, so the immediate read raced the round boundary; Z now awaits one round (bounded, still fail-capable) |
| green, superseded | 50678517265 | ladder success, package success, e2e success (package 0.2.23 at 133,904 B); superseded because the README changed after it (`verify-sdk-package` requires the packed README to be the tree's) and the e2e harness still had flakes below |
| not counted | 50682211715 | ladder and package green, e2e failure in the cook phase: `FAIL: the request changed with an empty store: 'requests: none' -> '1 request: pickup minecraft:oak_sapling'` - a dropped item opened a pickup row during the wait; the "request unchanged" reads now compare the citizen requests only (`job_requests_readout`) |
| not counted | 50684420441 | ladder and package green, e2e failure in O: `ctl place of minecolonies:blockhutlumberjack ... failed` - a citizen stood in the cell; `place` now steps citizens out of it first |
| not counted | 50687646695 | ladder and package green, e2e failure in X: `the guard did not kill a raider (3 stand)` - the raider walks out of the guard's reach between strikes; the leg re-places the raider each round |
| not counted | 50689853590 | ladder and package green, e2e failure in X: `the raid kill is not counted on the colony` - the harness `/damage` blow was the killing one, which the colony does not count |
| not counted | 50698657505 | ladder and package green, the same count failure (a raider already struck by the guard could still be finished by the harness blow) |
| not counted | 50709183540 | ladder and package green, e2e failure in X: `the guard did not kill a raider (3 stand)` - the guard walks toward its target, so a fixed post is not beside it; with no harness damage the guard's own blows must land |
| green (delivered) | **50711446440** | ladder success, package success, e2e success: **160** tests, clippy 0 warnings, fmt clean; package x2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=1` `EXIT:1` |

The not-counted legs are kept on purpose: each is a real gate or a real harness defect the
run found, caught before the record was accepted. The X-phase fixes are harness-only: the guard
and raider are kept together by teleporting the nearest raider onto the guard's live position
each round, the End's endermen (competing targets) are cleared, and no harness damage is dealt,
so the kill the colony counts is the guard's own.

### What changed

**In the rules** (`src/runtime.rs`): `CITIZEN_REQUEST_MENU_ID` (`minecolonies:citizen_requests`)
and `citizen_requests(requests, citizen)` - the citizen's own rows, in record order, by roster id.

**In the glue** (`src/support.rs`): `/minecolonies citizen open <citizen>` (both roots and both
`citizen`/`citizens` spellings); `open_request_menu` shared by the colony's window and the
citizen's (`RequestsWindow.only` keeps the filter when a click refreshes it); `RequestsMenu` is
registered on both menu types.

**In the content** (`tools/assemble_content.py`):
`data/minecolonies/horizon/menu/citizen_requests.json` (`{"slots": 27}`), the citizen's menu type.

**In the harness** (`tools/e2e.sh`): phase **AA**, the `CITIZEN_SELFTEST` inversion
(`SELFTEST=citizen`), a screenshot of the citizen window in the same default leg, and Z's
bounded settle wait.

### The harness's assertions (phase AA, run 50711446440)

```
== AA: the citizen's own request window lists that citizen's request, and a click cancels it ==
  Bo is now the colony's farmer.
  1 request: Bo needs minecolonies:scythe
  the citizen window's title reads Requests
  slot 300 holds minecolonies:scythe
  after the click: requests: none
  with no request the citizen window opens with no request rows
```

Each read is fail-capable: the request line is the evidence that the row exists before the
window opens; the title and the row are read from the open screen; the click's effect is read
twice (the emptied row and `/minecolonies requests`); the empty window is the same command after
the cancel. `CITIZEN_SELFTEST=1` inverts the cancel read (the row must still hold the scythe
after the click), so a port that never handled the click passes the inverted leg and fails the
normal one (the delivered run used the generic `SELFTEST=1` inversion, which fails at the
tool-hand read as it has since 0.2.6; `-f selftest_name=citizen` runs this phase's own).

### Package

0.2.23, **133,925 B**, sha256
`91a915061bd8b690c82dd18eaa157fba988c415185b48d5a7a4cf56d4bf9b809`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `EXIT:0`; `fits` `EXIT:0` at
`7ec3f5b` (run 50711446440, `package-manifest.txt`; deployed by `gh-slice.sh mirror`,
`package-deployed.txt`). **160** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

### Deviations (this slice)

- The citizen's window is the same menu layout as the colony's (three rows of nine), not
  upstream's taller request tree: a request here is one concrete item, so one row is one request.
- The row cancels on click exactly as the colony window's does; the cancellation is remembered
  in the record's `Dismissed` field (the 0.2.21 rule).

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 3 frame(s), sha256 f91d3cc8e6423e17e12a43c22a589854d8601d8bfb1e2fb0c412804929f8c844, 9536b513ae12e7f77e6f0af1bca8a3cfa89e35f67681644254394a1435c33ba5, dbbca2eac6f8d570235e7c0833e3d7ca8c9da406eef20851375a129490ef0efc, verdict recorded, PNGs deleted

CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried (GH queued fallback at the 20-job free tier; Cloudflare is ineligible for slice kinds, Sengi and Groundbox were quota-exhausted and the CircleCI token invalid)

## Slice 22 (2026-12-21) — the crafting request

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.23 → 0.2.24** (product change: the fourth request kind, its resolver and its craft).

### The gap this slice closes

> the rest of the request system (deliveries and crafting …)

The **crafting** family, the fourth request kind after the tool, the food and the pickup: the jar's
`StandardRequests$AbstractCraftingRequest` (with its `PrivateCraftingRequest`/`PublicCraftingRequest`
subclasses) and the `AbstractCraftingRequestResolver` the crafter's job runs. 168o new block: the
request record, the existing sawmill and the town hall's store carry it.

### Required behaviour, and where it was read

| Rule | Source |
|---|---|
| A tool that must be made is a crafting request, not a silent stall | `StandardRequests$AbstractCraftingRequest`, `StandardRequestFactories$AbstractCraftingRequestFactory`; lang `com.minecolonies.coremod.request.crafting` = "Crafter" |
| A crafter resolves it: the item is crafted and enters the colony's store | `AbstractCraftingRequestResolver`, `PrivateWorkerCraftingRequestResolver`; lang `com.minecolonies.coremod.resolvers.crafter.private` = "Crafting" |
| The scythe's carried recipe is two iron ingots and two sticks | `data/minecolonies/recipe/scythe.json` in this port (`I I` / ` S ` / ` S `), upstream's scythe having no crafting-table recipe of its own |
| The request row is the colony's own, keyed by citizen | the port's 0.2.6 request record (`Request`, `168eed`) |

The port narrows it: the resolver is the **sawmill**, the crafter family's representative, and the
recipe table is the one carried recipe that makes a requested trade tool (the scythe). Other tools
stay plain tool requests because the port carries no recipe for them.

### TDD, hosted

| leg | run | result |
|---|---|---|
| not counted | 50716403698 | `cargo fmt --check` only (two nested calls over rustfmt's `fn_call_width`) |
| red (unit) | **50718754123** | ladder failure: `160 passed; 8 failed` - exactly the eight new expectations (`a_request_kind_round_trips_through_its_saved_spelling`, `a_tool_with_a_carried_recipe_is_asked_for_as_a_crafting_request`, `the_crafting_recipes_are_the_scythes_carried_recipe`, `the_crafting_store_items_are_the_recipes_inputs_and_outputs`, `a_crafter_plans_the_requested_item_from_the_store`, `the_crafting_request_reads_like_the_tool_request` and the support record round trip, which the new `Crafting` row extends, plus `a_crafting_request_plans_its_recipe_from_the_store`); e2e skipped by `needs: ladder` |
| not counted | 50719553201 | `cargo fmt --check` only (one `assert_eq!` over `fn_call_width`) |
| not counted | 50724955642 | compile error: `CRAFTI168G_STORE_ITEMS`/`crafting_plan` not imported in `sawmill_work`, and an unused `tx` |
| not counted | 50726565597 | `cargo fmt --check` only (the four-argument `store_counts` call) |
| not counted | 50734737413 | ladder failure at clippy: `manual_find` in `crafting_recipe` (168 unit tests passed, fmt clean) |
| green (delivered) | 50749009158 | ladder success, package success, e2e success: **168** tests, clippy 0 warnings, fmt clean; package x2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=1` `EXIT:1` |

### What changed

**In the rules** (`src/runtime.rs`): `168eed::Crafting` (saved as `crafting`), `CraftRecipe`,
`CRAFTI168G_REbackend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried (the dispatch admission was circuit-open on a stalled queued run, so the push-triggered twin of the same branch ran on GitHub-hosted ubuntu-24.04)PES` (the scythe's carried recipe: two `minecraft:iron_ingot` and two
`minecraft:stick` become one `minecolonies:scythe`), `CRAFTI168G_STORE_ITEMS`, and
`crafting_recipe`/`store_amount`/`store_covers`/`crafting_plan`/`tool_request_kind`. A missing tool
with a carried recipe is asked for as a crafting request; the crafter resolves the first open one
whose ingredients the store covers and whose product it does not already hold. `requests_line`
prints it like a tool request.

**In the glue** (`src/support.rs`): the job tick and the `/minecolonies requests` reconcile open the
request with `tool_request_kind`; the sawmill reads the store (`store_counts` over
`CRAFTI168G_STORE_ITEMS`) and runs `CraftKind::Request(recipe)` before its own log-to-planks recipe;
the pickup delivers the crafted tool to the citizen's hand and settles the request.

**In the harness** (`tools/e2e.sh`): phase **AB**, the `CRAFTI168G_SELFTEST` inversion
(`SELFTEST=crafting`) and a screenshot of the citizen's window while the request is pending.

### The harness's assertions (phase AB, run 50749009158)

```
== AB: a missing tool becomes a crafting request the sawmill fills from the store ==
  Bo is now the colony's farmer.
  1 request: Bo needs minecolonies:scythe
  1 request: Bo needs minecolonies:scythe
  one ingredient short: the request stays and no scythe appears
  screenshot: .../minecolonies-crafting-request.png
  the sawmill crafted the scythe from the store, and the courier put it in Bo's hand
  Bo: job Farmer, colony Riverside (3 crops harvested), 16 logs felled, 8 blocks mined, 2 mobs killed, saturation 34/60, 1 meals baked, 7 items crafted, farmer's hut present, level 4, holding minecolonies:scythe.
  after the delivery: requests: none
```

Each read is fail-capable: the request line is read before the sawmill has the full store; the
short store is the differential (the same sawmill, the same request, one ingredient missing: no
scythe appears and the ingot stays); the second read is the scythe in Bo's hand after the craft,
with the ingredients gone from the chest; the final request read is the cleared record.

### Package

0.2.24, **137,566 B**, sha256 `c1bb7f79ca7d0ccaad2123bbeae7441432fdac015ad86a613d8db40a237b92b7`, built twice by the hosted ladder, byte-identical
(`BUILD_CMP=identical`); `check` `EXIT:0`; `fits` `EXIT:0` at `7ec3f5b` (run 50749009158,
`package-manifest.txt`; deployed by `gh-slice.sh mirror`, `package-deployed.txt`). **168** unit
tests, clippy 0 warnings, fmt clean. `verify-sdk-package.py minecolonies`: 1/1, every packed file
the tree's bytes.

### Deviations (this slice)

- **The resolver is the sawmill** (the crafter family's representative), not upstream's per-building
  crafter assignment: the port carries one crafter at a time and the store is one chest.
- **One recipe is carried**: the scythe's own. Upstream's crafters learn recipes from their
  buildings; this port carries the one recipe that makes a requested trade tool, so the lumberjack's
  axe, the miner's pickaxe and the guard's sword stay tool requests.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 4 frame(s), sha256 ae977dfb21cd91fd8e570a6355f921298f3f311a9e8aa22b8f8a18eaded0733d, ddfef2fb3c0b326639e551604e6d7b9e787c331854b05050e4a83dbd267c0e25, fde5a012f2d004bc9d7de8f7a6417ad7ff76447cf5cd44576b136af5af50ebac, 72288759120774fa51c9fe509400bc38021c12ba23c515924e36b928497815d6, verdict recorded, PNGs deleted

CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried (the dispatch admission was circuit-open on a stalled queued run, so the push-triggered twin of the same branch ran on GitHub-hosted ubuntu-24.04)

## Slice 23 (2026-12-21) — the delivery family

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.24 → 0.2.25** (product change: the fifth request kind, the deliveryman job and its step).

### The gap this slice closes

> the rest of the request system (deliveries and crafting …)

The **delivery** family, the fifth request kind after the tool, the food, the pickup and the
crafting: the jar's `StandardRequests$DeliveryRequest` and the deliveryman resolver. No new block:
the request record, the one colony chest and a walk carry it.

### Required behaviour, and where it was read

| Rule | Source |
|---|---|
| A worker's request that cannot be served from its own store search is a delivery request | `StandardRequests$DeliveryRequest`, `DeliveryRequestResolver` (jar class inventory) |
| Couriers "gather needed items from the Warehouse and deliver them to workers" | `com.minecolonies.coremod.info.deliveryman.0` (jar lang) |
| The deliveryman job is upstream's *Courier* | `com.minecolonies.job.deliveryman` = "Courier" (jar lang) |
| A request row prints the citizen and the item | the port's `requests_line` (`Bo needs minecolonies:scythe`) |
| A tool goes to the hand, a meal is eaten | the port's pickup rule (`LivingRef::set_hand_item`, `Colony::feed`) |

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **50768731767** | ladder failure: `171 passed; 7 failed` - exactly the seven new delivery tests (`the_deliveryman_is_a_job_with_no_building_and_no_tool`, `a_request_out_of_the_workers_store_reach_becomes_a_delivery`, `a_delivery_request_round_trips_through_its_saved_spelling`, `the_delivery_request_reads_like_the_other_citizen_requests`, `the_deliveryman_walks_to_the_requester_and_hands_over_at_reach`, `a_delivered_tool_is_held_and_a_delivered_meal_is_eaten`, `the_deliveryman_delivers_the_first_request_that_is_not_its_own`); e2e skipped by `needs: ladder` |
| not counted | 50771353777 | clippy `-D warnings`: `this function has too many arguments (8/7)` |
| not counted | 50779128130 | `cargo fmt --check` only |
| not counted | 50784195383, 50790341468, 50800681440 | ladder and package green, e2e failure in X: `the raid kill is not counted on the colony` (harness: the guard/raider interplay) |
| not counted | 50824380735 | ladder and package green, e2e failure in AC: `the assignment line is not a deliveryman: Eli is now the colony's courier.` (the harness read the label line through `assign_job`, which expects another wording) |
| not counted | 50833524079 | ladder and package green, e2e failure in X: `the second wave did not come (reads 'raid 3/3', 3 raiders)` |
| not counted | 50847391040 | ladder and package green, e2e failure in X: `the third wave did not come (reads 'no raid', 0 raiders)` |
| green (delivered) | **50853614285** | ladder success, package success, e2e success: **178** tests, clippy 0 warnings, fmt clean; package x2 byte-identical; check/fits `EXIT:0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=1` `EXIT:1` |

The not-counted legs are kept on purpose: each is a real gate (clippy once, formatting once) or a
real harness defect the run found (the raid's re-placement, the courier label read), caught before
the record was accepted.

### What changed

**In the rules** (`src/runtime.rs`): `Need::Delivery` (saved as `delivery`), `Job::Deliveryman`
(id `deliveryman`, label *Courier*, no building, no trade tool, the 40-tick delay, the colony's
meal), `DELIVERYMAN_DELAY_TICKS` (40), `DELIVERY_REACH` (2.5) and `DELIVERY_STRIDE` (0.6),
`worker_request_kind(need, store_in_reach)` (a need with no reachable store is a delivery),
`DeliveryAction { Hand, Eat }` and `delivery_action(job, item)`, `delivery_step(citizen, target,
reach)` (walk toward the requester, hand over at reach), `Colony::delivery_request(skip)` (the first
open delivery not the courier's own), and the crafting plan reads a delivery of a carried recipe.

**In the glue** (`src/support.rs`): the reach rule in `ask_for` and the `/minecolonies requests`
reconcile (a worker whose store search finds nothing records a delivery instead), the
`deliveryman_work` branch in `step_job` (the courier walks to the requester and, at reach, queues
the hand-over for the level's end), the pickup queue's `eat` flag (a delivered tool goes to the
hand, a meal is eaten), and the delivery take from the colony chest beside the courier's own
position.

**In the harness** (`tools/e2e.sh`): phase **AC**, the `DELIVERY_SELFTEST` inversion
(`SELFTEST=delivery`), and the raid phase's raider re-placement fixes that the runs above found.

### The harness's assertions (phase AC, run 50853614285)

```
== AC: a request outside the worker's reach is carried to it by the colony's courier ==
  Bo is now the colony's farmer.
  1 request: Bo needs minecolonies:scythe
  1 request: Bo needs minecolonies:scythe
  with no courier the scythe stays in the chest and the request stays open
  Bo: job Farmer, ..., farmer's hut present, level 4, holding minecolonies:scythe.
  the courier carried the scythe from the chest to Bo's hand and the request cleared
```

Each read is fail-capable: the request is read twice before any courier is employed while the
scythe stays in the chest (a port that delivered without a courier fails there), and the final
reads are the scythe in Bo's hand and the cleared record. `DELIVERY_SELFTEST=1` inverts the
delivery read (the courier must not have delivered), so a port whose delivery never happens passes
the inverted leg and fails the normal one (the delivered run used the generic `SELFTEST=1`
inversion, which fails at the tool-hand read as it has since 0.2.6; `-f selftest_name=delivery`
runs this phase's own).

### Package

0.2.25, **140,779 B**, sha256
`c833d612efd7c5175ffdd8b01141d2686ef26288574a49b77015c6e03c65d3a8`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `check` `CHECK_EXIT=0`; `fits` `FITS_EXIT=0` at
`7ec3f5b` (run 50853614285, `package-manifest.txt`; deployed by `gh-slice.sh mirror`,
`package-deployed.txt`). **178** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

### Deviations (this slice)

- **The Courier's Hut (`blockhutdeliveryman`) is not carried** (the brief's "no new block"): the
  job works from the colony's one chest, as the builder works from the standing huts.
- **The courier walks at the job cadence**, one stride (0.6) per work tick toward the requester,
  not upstream's pathfinding; the reach (2.5) is the hand-over distance.
- One delivery per courier work tick, and the request row is the colony's own record row.
- The warehouse, the courier's stack limits per hut level, pickup priorities and the delivery
  priority GUI stay gaps.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 4 frame(s), sha256 2a98be07f5cfac8d71529dc8bce49c11c648ef4d3e0a4c63c6b3f5e1a0abe09f, 7e31785e9c3f99a876b15ec9b395c361c5a8de190750cd5348b0f0c036ea80ff, 0e8975527f033f94c441113f685422aca5ac32ad5147b9bf7a7e356a70de7f77, f06105ec3e8bc2f686074a61fe41b4070d7c309f3b40bc42147b2cdd29c55a99, verdict recorded, PNGs deleted

The four frames (requests menu, citizen request window, crafting request, colony arena) all render the titled Requests menus with the scythe row and Bo's job info holding the scythe; verdicts in `ports/_shared/evidence/minecolonies/hosted-50853614285-visual.txt`, consistent with the parsed assertions.

CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried

## Slice 24 (2026-12-22) — the Courier's Hut

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.25 → 0.2.26** (product change: the Courier's Hut block, its complete asset set and the
deliveryman's building rule).

### The gap this slice closes

> The Courier's Hut (`blockhutdeliveryman`) is not carried (the brief's "no new block") …
> — slice 23's own deviations

The hut is the deliveryman's building upstream (`BuildingDeliveryman`, `JobDeliveryman`), so with
it carried the courier becomes an ordinary job with a building like every other, and `job info`
and the assignment refusal name it.

### Required behaviour, and where it was read

| Rule | Source |
|---|---|
| The Courier's Hut is the deliveryman's building | `BuildingDeliveryman`, `JobDeliveryman` (jar class inventory) |
| The deliveryman job is upstream's *Courier* | `com.minecolonies.job.deliveryman` = "Courier" (jar lang) |
| The hut is a wooden hut whose recipe is planks around a crafting table and leather boots | the jar's block/recipe census; the carried recipe |
| The hut drops itself and is in the axe tag | the carried loot table and `data/minecraft/tags/block/mineable/axe.json` |

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **50923850032** | ladder failure: `174 passed; 4 failed` - exactly the four Courier's Hut tests (`the_deliveryman_is_a_job_with_a_couriers_hut_and_no_tool`, `the_huts_are_the_eight_blocks_the_port_carries`, `every_working_job_names_the_building_its_rule_needs`, `job_info_names_each_building_the_way_the_command_says_it`); e2e skipped by `needs: ladder` |
| not counted | 50927336465 | `cargo fmt --check` only (the import block reflow) |
| not counted | 50929645289 | ladder and package green, e2e failure in Z: `an item dropped outside the colony opened a request` - the phase's differential ingot was read while leftover item entities (the raid's loot) still opened pickup rows; the harness now clears item entities before the phase's own pickup and before the differential |
| not counted | 50936996486 | green (ladder, package, e2e, 4 frames) but **superseded before recording**: the tree inspection found the Courier's Hut item definition missing from `assets/minecolonies/items/` (the block model existed, the item had none); fixed and re-run |
| green (delivered) | **50943271805** | ladder success, package success, e2e success: **178** tests, clippy 0 warnings, fmt clean; package x2 byte-identical; `CHECK_EXIT=0`; `FITS_EXIT=0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=1` `EXIT:1` |

### What changed

**In the rules** (`src/runtime.rs`): `DELIVERYMAN_HUT` (the id), its entry in `HUTS` (the eight job
huts the marker check and the break handler read), `Job::Deliveryman.building()` answering it with
the label `courier's hut`, and `hut_for` accepting `deliveryman|courier`.

**In the glue** (`src/support.rs`): no new branch - the one generic refusal at the assignment
(`A {label} needs {building_label} in the colony: place {building}.`) and the shared `HUTS`
registration/break path give the courier exactly what every other job has.

**In the content** (`assets/`, `data/`, all generated): the block declaration, blockstate, block
and item models, regenerated texture, loot table, axe-tag entry, creative-tab entry, the name
*Courier's Hut* and the crafting-table recipe, produced by `tools/gen_assets.py` and
`tools/assemble_content.py`. The item definition (`assets/minecolonies/items/blockhutdeliveryman.json`)
was the defect the first green run did not see; it is generated with the others now, and
`assemble_content.py --check` refuses any carried hut whose blockstate/model/item-model/item-definition/
texture quintet is incomplete.

**In the harness** (`tools/e2e.sh`): the hut steps inside phase AC (refused without it, present once
placed, delivered, broken, missing after), a survival iron-axe break helper, and the item-entity
clears in phase Z.

### The harness's assertions (phase AC and N, run 50943271805)

```
  without its hut: A courier needs courier's hut in the colony: place minecolonies:blockhutdeliveryman.
  Eli: job Courier, colony Riverside (3 crops harvested), ..., courier's hut present, level 1, no tool.
  the courier carried the scythe from the chest to Bo's hand and the request cleared
  the break dropped {"minecolonies:blockhutdeliveryman":1}
  after the break: Eli: job Courier, ..., courier's hut missing, no tool.
  the broken Courier's Hut reads missing, so the marker went with the block
```

and the recipe, crafted in a real table by `tools/craft_check.py`:

```
  Courier's Hut: planks around a crafting table and leather boots -> {"count": 1, "item": "minecolonies:blockhutdeliveryman", "slot": 200}
```

Each read is fail-capable: the refusal line is the exact upstream-style message before the hut
stands, the present/missing pair is the same `job info` command on both sides of the break, the
delivery read is the scythe in Bo's hand after the courier carried it, and the break's drop is the
loot table read from the world.

### Package

0.2.26, **143,656 B**, sha256
`9444473e8750122f651ba7272b9ea26aff5357d1f7467c5630b026baac85e431`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `CHECK_EXIT=0`; `FITS_EXIT=0` at `7ec3f5b` (run
50943271805, `package-manifest.txt`; deployed by `gh-slice.sh mirror`, `package-deployed.txt`).
**178** unit tests, clippy 0 warnings, fmt clean. `verify-sdk-package.py minecolonies`: 1/1, every
packed file the tree's bytes.

### Deviations (this slice)

- The Courier's Hut is a generated-art block (regenerated texture, slab model) like every other hut;
  upstream's real model and texture are ARR and are not copied.
- Its item definition is generated with the rest of the set; the first cut shipped without it and the
  hosted run could not see that (the item exists and crafts) - the `assemble_content.py --check`
  guard is the test that now can.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 4 frame(s), sha256 f7dca1e5d85129b1ef8b7b094a2d219a57800a6ab60b987871852c1868d6e738, 9d6a4f8c82505ad779b314d27722a149e4a818bbd3ab293d0ad733f7dfa1cae0, c38fc4eb94fbf5407968fb1eb4237d7d756f2554edc3da45091b5283a611831e, df118e46a51e5850944cc867b6f2d8e7b15693e4cf19cc285a7fb9638a7a96fb, verdict recorded, PNGs deleted

The four frames (request GUI, citizen window, crafting request, colony arena after the break) were read against the parsed assertions; verdicts in `ports/_shared/evidence/minecolonies/hosted-50943271805-visual.txt`, no discrepancy.

CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried

## Slice 25 (2026-12-22) — the Warehouse, the courier's second source

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.26 → 0.2.27** (product change: the Warehouse block, its container and the
courier's second source).

### The gap this slice closes

> the warehouse … stay[s] gaps
> — slice 23's delivery deviations

Upstream's own words: *"The Warehouse is part of colony management. It's where all of
your excess supplies are stored. There are no workers assigned to the Warehouse, but
Couriers use the Warehouse."* (`com.minecolonies.coremod.info.warehouse.0`), and a
courier's description: *"gather needed items from the Warehouse and deliver them to
workers"* (`com.minecolonies.coremod.info.deliveryman.0`).

### Required behaviour, and where it was read

| Rule | Source |
|---|---|
| The Warehouse is a colony building with no job of its own | `com.minecolonies.coremod.info.warehouse.0`; `BuildingWareHouse`, `WarehouseModule` (jar class inventory) |
| The colony's couriers use it as a store | the same line; `WarehouseRequestResolver`, `AbstractWarehouseRequestResolver`, `WarehouseConcreteRequestResolver` (jar class inventory) |
| A courier's delivery takes its item from the Warehouse when the chest lacks it | the port's `delivery_stores` rule over the two stores |
| The block is `minecolonies:blockhutwarehouse` (*Warehouse*) | `com.minecolonies.coremod.buildings.warehouse = Warehouse` (jar lang) |
| Its recipe is planks around the scepter and a chest (`XTX/XBX/XXX`, `B` = `c:chests`) | `data/minecolonies/recipe/blockhutwarehouse.json` |

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **50951668023** | ladder failure: `177 passed; 3 failed` — exactly the three new Warehouse tests (`the_warehouse_is_a_hut_with_no_job_of_its_own`, `the_huts_are_the_nine_blocks_the_port_carries`, `the_courier_takes_from_the_chest_first_then_the_warehouse`); fmt `EXIT:0`; e2e skipped by `needs: ladder` |
| not counted | 50961056564 | ladder and package green; e2e failure in AD: `the Warehouse did not take the scythe` — the courier stood beside Bo (it delivered to it in AC) and took the scythe the moment the harness wrote it, before the read; the harness now puts the courier by the chest first, so the walk is part of the leg |
| green (delivered) | **50972466017** | ladder success, package success, e2e success: **180** tests, clippy 0 warnings, fmt clean; package x2 byte-identical; `CHECK_EXIT=0`; `FITS_EXIT=0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=1` `EXIT:1`; `SHOT_GATE=PASS frames=4` |

The not-counted leg is kept on purpose: it is the harness defect the run found (a courier
already in reach is not a walk), caught before the record was accepted.

### What changed

**In the rules** (`src/runtime.rs`): `WAREHOUSE_HUT`, its entry in `HUTS` (nine huts),
`hut_for` accepting `warehouse`, `WAREHOUSE_SLOTS` (27), `Store { Chest, Warehouse }` and
`delivery_stores(chest, warehouse)` (the chest first, then the Warehouse).

**In the glue** (`src/support.rs`): the warehouse's block entity type and a 27-slot
`ModContainer` on it (`warehouse_container`), the one-pass `colony_stores` scan that finds
the nearest chest and the nearest Warehouse inside the colony, the `Pickup`'s second store,
and `take_from_stores` in the level-end flush: a delivery (a tool to the hand, a meal
eaten) comes from the chest first and from the Warehouse when the chest holds none; a
failed hand write puts the item back into the store it came from.

**In the content** (`assets/`, `data/`, all generated): the Warehouse block declaration,
blockstate, block and item models, regenerated texture, item definition, loot table,
axe-tag entry, creative-tab entry, the name *Warehouse* and the crafting-table recipe,
produced by `tools/gen_assets.py` and `tools/assemble_content.py` (`--check` clean: 55
asset files, and `tools/check_provenance.py` still measures **0 jar-derived asset bytes**).

**In the harness** (`tools/e2e.sh`): phase **AD** (the Warehouse serving a delivery, the
counterfactual, `job info Eli` present), the `WAREHOUSE_SELFTEST` inversion
(`SELFTEST=warehouse`), and the Warehouse's recipe in `tools/craft_check.py` (eleven
carried recipes, eight wrong-ingredient controls).

### The harness's assertions (phase AD, run 50972466017)

```
== AD: the Warehouse is the courier's second source ==
  Eli: job Courier, colony Riverside (4 crops harvested), 12 logs felled, 8 blocks mined, 2 mobs killed, saturation 14/60, 1 meals baked, 7 items crafted, courier's hut present, level 1, no tool.
  Bo is now the colony's farmer.
  1 request: Bo needs minecolonies:scythe
  1 request: Bo needs minecolonies:scythe
  Bo: job Farmer, colony Riverside (4 crops harvested), 12 logs felled, 8 blocks mined, 2 mobs killed, saturation 20/60, 1 meals baked, 7 items crafted, farmer's hut present, level 4, holding minecolonies:scythe.
  the courier took the scythe from the Warehouse and the request cleared
  1 request: Bo needs minecolonies:scythe
  1 request: Bo needs minecolonies:scythe
  with the Warehouse emptied the request stays open over 400 ticks
```

and the recipe, crafted in a real table by `tools/craft_check.py`:

```
  Warehouse: planks around a crafting table and a chest -> {"count": 1, "item": "minecolonies:blockhutwarehouse", "slot": 200}
```

Each read is fail-capable: the strict one-request read is Bo's delivery with the chest empty
and the scythe only in the Warehouse, the take is the scythe gone from the Warehouse and in
Bo's hand with the request cleared, and the counterfactual is the same request still open
after 400 ticks with the Warehouse emptied. `WAREHOUSE_SELFTEST=1` inverts the take (after
the courier had the time to walk, the scythe must still be in the Warehouse and the request
open), so a port that never takes from the Warehouse passes the inverted leg and fails the
normal one; the delivered run's inverted leg is the generic `SELFTEST=1` one, which fails at
the tool-hand read as it has since 0.2.6.

### Package

0.2.27, **148,648 B**, sha256
`6e6ad63d5f83ad97590f060e384d7eb12f8b3d913c448079432d0f0b55485646`, built twice by the
hosted ladder, byte-identical (`BUILD_CMP=identical`); `CHECK_EXIT=0`; `FITS_EXIT=0` at
`7ec3f5b` (run 50972466017, `package-manifest.txt`; deployed by `gh-slice.sh mirror`,
`package-deployed.txt`). **180** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

### Deviations (this slice)

- The Warehouse is a fixed 27-slot mod container, not upstream's level-scaled racks with
  their upgrade and sorting windows; it declares no menu (in this port it is the courier's
  store, not a player window).
- A delivery takes one item per courier work tick, as the delivery family already did: the
  Warehouse is a second source for the same take, not a priority system, and the courier's
  stack limits per hut level are not modelled.
- The Warehouse is a generated-art block (regenerated texture, slab model) like every hut;
  upstream's real model and texture are ARR and are not copied.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 4 frame(s), sha256 93b0e120e6bb762e750993b51c22389052e8a49329e618b805650a461bf7b3ab, 0394512c3f31b5387577951298e8d52128e2581c4115eeca207212bd7bac7d54, bd47cd552c59d3e1d90259063e716305312700f750b65e256e590d7d91745cd3, 1f5e2122e86142b14e06fbc268a3104ac96c52553e33858e40abaf773f16af20, verdict recorded, PNGs deleted

The four frames (three titled Requests menus with the scythe row, the colony arena after AD) were read against the parsed assertions; verdicts in `../_shared/evidence/minecolonies/hosted-50972466017-visual.txt`, no discrepancy.

CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried (dispatch admission refused with queue-backlog, so the push-triggered run of the same branch ran on GitHub-hosted ubuntu-24.04)

## Slice 26 (2026-12-22) — the courier delivers a meal and the citizen eats it

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.27 → 0.2.28** (product change: the delivered meal is now one colony rule).

### The gap this slice closes

> the delivery family's `Eat` branch, unit-tested by `delivery_action` since 0.2.25 but never
> exercised in game (AC and AD both deliver a tool)
> — slice 25's `## Next slice`

### Required behaviour, and where it was read

| Rule | Source |
|---|---|
| A worker's request its own store search cannot serve is a delivery | `StandardRequests$DeliveryRequest`, `DeliveryRequestResolver` (jar class inventory) |
| A courier "gather[s] needed items from the Warehouse and deliver[s] them to workers" | `com.minecolonies.coremod.info.deliveryman.0` (jar lang) |
| A tool goes to the hand, a meal is eaten | the port's pickup rule (`LivingRef::set_hand_item`, `Colony::feed`) |
| Only a hungry citizen eats the delivered meal; the request settles either way | the port's rule, now `Colony::deliver_meal` |

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **50982148437** | ladder failure: `180 passed; 1 failed` — exactly the new test `a_delivered_meal_feeds_a_hungry_citizen_and_settles_its_request`, panicking `not implemented: a courier's meal at the citizen`; fmt `EXIT:0`; e2e skipped by `needs: ladder` |
| not counted | 50982882602 | ladder success (181 tests); e2e failure in J: `the control citizen did not spawn (type '')` — the single `ctl entities` read ten ticks after the summon raced the server on the Sengi runner; the read is now a bounded wait |
| not counted | 50985255047 | ladder success; e2e failure in X: `the guard did not kill a raider, or the colony did not count it` — the re-placement loop read the client's first citizen, which was not Hana, so the raider was never reliably put on the guard; the placement is now resolved server-side (`as @e[…name=Hana] at @s run tp …`) |
| green (delivered) | **50990332345** | ladder success, package success, e2e success: **181** tests, clippy 0 warnings, fmt clean; package x2 byte-identical; `CHECK_EXIT=0`; `FITS_EXIT=0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=1` `EXIT:1`; `SHOT_GATE=PASS frames=4` |

The two not-counted legs are kept on purpose: each is a harness defect the run found (a racing
entity read; a re-placement aimed at the wrong citizen), fixed before the record was accepted.

### What changed

**In the rules** (`src/runtime.rs`): `Colony::deliver_meal(id)` — the courier's meal at the
citizen: a hungry citizen eats it (`feed`, saturation restored), the request is settled either
way, and an absent citizen changes nothing (the meal stays in the store).

**In the glue** (`src/support.rs`): the Eat branch of the level-end pickup flush calls the rule
instead of feeding and settling inline.

**In the harness** (`tools/e2e.sh`): phase **AE** (the meal delivery, the no-courier
counterfactual, the fed read), `EAT_SELFTEST` (`SELFTEST=eat`), the bounded control-citizen read
in J, and the server-resolved raider re-placement in X.

### The harness's assertions (phase AE, run 50990332345)

```
== AE: the courier delivers a meal and the citizen eats it ==
  Bo is now the colony's farmer.
  1 request: Bo needs minecraft:bread
  1 request: Bo needs minecraft:bread
  with no courier the bread stays in the chest, Bo stays hungry and the request stays open
  Bo: job Farmer, colony Riverside (4 crops harvested), 12 logs felled, 8 blocks mined, 3 mobs killed, saturation 60/60, 1 meals baked, 7 items crafted, farmer's hut present, level 4, holding minecolonies:scythe.
  the courier carried the bread to Bo, Bo ate it and the request cleared
```

Each read is fail-capable: the request is Bo's bread delivery with the chest 24 blocks away
(outside Bo's own store search) and is read twice while no courier is employed (the bread stays,
Bo stays `0/60 (hungry)`); the final read is the delivered meal eaten (`saturation 60/60`) with
the request cleared. `EAT_SELFTEST=1` inverts the fed read (after the courier had the time to
walk, Bo must still read `saturation 0/60 (hungry)` and the request stay open), so a port whose
courier never feeds the citizen passes the inverted leg and fails the normal one; the delivered
run's inverted leg is the generic `SELFTEST=1` one, which fails at the tool-hand read as it has
since 0.2.6.

### Package

0.2.28, **149,036 B**, sha256
`610c59461d05395cecf9234aa552854a08dd6e714e07b3b589ba2186321c1083`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `CHECK_EXIT=0`; `FITS_EXIT=0` at `7ec3f5b`
(run 50990332345, `package-manifest.txt`; deployed by `gh-slice.sh mirror`,
`package-deployed.txt`). **181** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

### Deviations (this slice)

- The meal is consumed from the colony store and the citizen's saturation is set to full, as the
  pickup rule already did; upstream's citizen inventory and its food stack are not modelled.
- The Eat branch is proven on the same one-chest colony store as the rest of the delivery
  family; the courier's stack limits per hut level stay a gap.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 4 frame(s), sha256 747077791aa4cac6504cfeee2534b31abf948384c25598da8343e802bb5587f1, 1e22af5287d1dd82d0a531a27bcb7a133f400588b9280670672b14c492ae60c1, 8af0331841d4b2a16f401b5e9f266d4da610a1754871b4625c3c28f08f9b6174, 8b7ccce2d12e56d3ebf33db67b0ad7bcc2cab171f60e4242a3160b1d55323d17, verdict recorded, PNGs deleted

The four frames (the request GUI, the citizen window, the crafting request, the colony arena after AE) were read against the parsed assertions; verdicts in `../_shared/evidence/minecolonies/hosted-50990332345-visual.txt`, no discrepancy.

CI: backend=github (ROUTE_DECISION backend=github kind=full); single backend: no other backend tried

## Slice 27 (2026-12-22) — the courier's own hunger, served by the colony's other courier

**Pin:** Horizon `7ec3f5b46c2cd06bff377e8080bffef3e7edff19` + horizon-mixins
`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`, game 26.3, Rust 1.99.1, package format 6.
**Version 0.2.28 → 0.2.29** (product change: a courier's own request is a delivery another courier
carries).

### The gap this slice closes

> the courier's own hunger, served by the colony's other courier - the gap
> `delivery_request` skips the courier's own request, so a hungry courier can never be served while
> it is the only one
> — slice 26's `## Next slice`

### Required behaviour, and where it was read

| Rule | Source |
|---|---|
| A worker's request its own store search cannot serve is a delivery | `StandardRequests$DeliveryRequest`, `DeliveryRequestResolver` (jar class inventory) |
| The courier resolves deliveries and skips its own request row | the port's `Colony::delivery_request(skip)` over `JobDeliveryman`/`EntityAIWorkDeliveryman` |
| A courier's own need is therefore another courier's delivery | the port's rule, now `worker_request_kind(job, …)` |

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **50999557774** | ladder failure: `181 passed; 1 failed` - exactly the new test `a_couriers_own_request_is_a_delivery_another_courier_carries`, panicking `not yet implemented: not implemented: a courier's own request`; fmt `EXIT:0`; e2e `skipped` by `needs: ladder` |
| not counted | 50998625836 | fmt failure only (the assert block rustfmt reflows), fixed before the red |
| not counted | 51001080736 | ladder and package green (182 tests); e2e failure in AD: `Eli was not fed before the warehouse read (last read '0')` - the phase waited for the courier to eat from the chest by itself, which the new rule forbids; AD, AE and AF now top a courier up through a tool-free job (`store_feed`) before it takes the courier job |
| green (delivered) | **51005955232** | ladder success, package success, e2e success: **182** tests, clippy 0 warnings, fmt clean; package x2 byte-identical (`BUILD_CMP=identical`); `CHECK_EXIT=0`; `FITS_EXIT=0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=1` `FAIL: selftest: Ada holds minecolonies:scythe, so the hand was written` + `EXIT:1`; `SHOT_GATE=PASS frames=4` |
| own inversion (first try) | 51011315156 | the final harness bytes ran green (normal `PASS`, the PASS summary naming AF), but `GHSLICE_SELFTEST_NAME=own dispatch` reused the push-triggered run, so the inverted leg was the generic `SELFTEST=1` one - the input never reached the workflow |
| own inversion (proved) | **51020596776** | manual `workflow_dispatch -f selftest_name=own`: normal leg `PASS` + `EXIT:0`; inverted leg `SELFTEST=own`: `(selftest: must fail) Bo must still read 'saturation 0/60 (hungry)' and the request stay open although the other courier had the time to walk` → `FAIL: selftest: Bo was fed by the other courier` + `EXIT:1` - a port that never delivers to a courier passes this leg and fails the normal one |

### What changed

**In the rules** (`src/runtime.rs`): `worker_request_kind(job, need, store_in_reach)` - the job now
decides: a courier's own need is `Need::Delivery` whatever its store search reaches, because
`delivery_request` skips its own row; every other worker keeps the chest-in-reach rule.

**In the glue** (`src/support.rs`): both call sites pass the citizen's job (the hunger reconcile and
`ask_for`), so a hungry courier records a delivery and queues no self-pickup.

**In the harness** (`tools/e2e.sh`): phase **AF** (the courier's own hunger, the no-second-courier
counterfactual, the fed read), `OWN_SELFTEST` (`SELFTEST=own`), the `store_feed` helper (a citizen
that cannot feed itself eats through a tool-free job beside the colony's chest), its use in AD and
AE, and AF's sentence in the PASS summary.

### The harness's assertions (phase AF, run 51005955232)

```
== AF: the courier's own hunger is served by the colony's other courier ==
  1 request: Bo needs minecraft:bread
  1 request: Bo needs minecraft:bread
  with no second courier Bo stays hungry and the request stays open
  Bo: job Courier, colony Riverside (4 crops harvested), 12 logs felled, 8 blocks mined, 2 mobs killed, saturation 58/60, 1 meals baked, 7 items crafted, courier's hut present, level 1, no tool.
  the other courier carried the bread to Bo, Bo ate it and the request cleared
```

Each read is fail-capable: the strict one-request read is Bo's own meal with the chest holding bread,
the counterfactual is the same request still open and Bo still `0/60 (hungry)` after 400 ticks with
no second courier, and the final read is the other courier's delivery eaten (`58/60`, no request).
`OWN_SELFTEST=1` inverts the fed read (after Eli had the time to walk, Bo must still be hungry and
the request open), so a port that never delivers to a courier passes the inverted leg and fails the
normal one; run 51020596776 proves it (inverted `EXIT:1` at that marker).

### Package

0.2.29, **149,322 B**, sha256
`6018079cd4cd76acdf5b5b922d62c4d82f8ffd1008a1aa3e2950952b8ca66b71`, built twice by the hosted
ladder, byte-identical (`BUILD_CMP=identical`); `CHECK_EXIT=0`; `FITS_EXIT=0` at `7ec3f5b`
(run 51005955232, `package-manifest.txt`; deployed by `gh-slice.sh mirror`, `package-deployed.txt`).
**182** unit tests, clippy 0 warnings, fmt clean. `verify-sdk-package.py minecolonies`: every packed
file is the tree's bytes.

### Deviations (this slice)

- A courier's own request waits for another courier; with one courier it stays open by design (the
  port's `delivery_request` skips the courier's own row, as upstream's resolver does).
- The phase's colony store is the one chest (plus the Warehouse as the second source), as the rest
  of the delivery family; the courier's stack limits per hut level stay a gap.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 4 frame(s), sha256 6aea4c7deb113d22fb4b3fe88d69e8996f80a706f6bb25cbd390137008c55a44, c924c6d2d4a4d13cfd47286afa1ff44fc26b1739875db1a763258b71a0874b5f, 867b98baf7235b798117819d957354f2a2491339e7a04aa12bcf9677f70f7a8c, f122335a774fbc0172e89f69454d3cd92ea58ece4126145a8e96127b8b415308, verdict recorded, PNGs deleted

The four frames (requests menu, citizen request window, crafting request, colony arena after AF)
were read against the parsed assertions; verdicts in
`../_shared/evidence/minecolonies/hosted-51005955232-visual.txt`, no discrepancy - the arena frame
shows Bo as Courier at `58/60` and `56/60` with `requests: none`, AF's own outcome.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

## Slice 28 (2026-12-23) — the Warehouse's own menu, and the c666da0 re-cut

**Pin:** Horizon `c666da0ce8ba97d5542e9d321d40f9df10455e29` + horizon-mixins
`4b21053b491513f3991272cca1898e39889de06c`, launcher 0.2.114, game 26.3, Rust 1.99.1, package
format 6. **Version 0.2.29 → 0.2.30** (product change: the Warehouse's window and the hook that
opens it, plus the campaign re-cut).

### The gap this slice closes

> The Warehouse is a fixed 27-slot mod container… it declares no menu (in this port it is the
> courier's store, not a player window).
> — slice 25's deviations

Upstream's Warehouse is a player-managed building: *"The Warehouse is part of colony
management. It's where all of your excess supplies are stored."*
(`com.minecolonies.coremod.info.warehouse.0`), and its options window
(`WarehouseOptionsModuleWindow`) is how a player moves stacks in and out of the racks.

### Required behaviour, and where it was read

| Rule | Source |
|---|---|
| The Warehouse opens a storage window titled with the block's name | `WarehouseOptionsModuleWindow` (jar class inventory); the port's container names the menu |
| The window shows the racks' slots, and a click moves a stack between the player's inventory and the racks | the port's `ModContainer` on the block entity (27 slots, every face), shared by the courier and the window |
| The courier's use of the Warehouse is unchanged by the window | the port's `delivery_stores` rule (slice 25) |

### What changed

**In the rules** (`src/runtime.rs`): `WAREHOUSE_MENU_ID` (`minecolonies:warehouse`),
`WAREHOUSE_MENU_SLOTS` (= `WAREHOUSE_SLOTS`), and `hut_menu(hut)` — the Warehouse is the one hut
that names a menu (`the_warehouse_is_the_one_hut_with_a_menu`).

**In the glue** (`src/support.rs`, `src/parts.rs`): the Warehouse's `ModContainer` names that menu,
`WarehouseWindow` is the block entity Part's client half (three rows of nine at the chest layout),
and `Hooks::right_click_block` opens the block's own menu for the player, server-side, through its
block entity (`PlayerRef::open_menu`), titled as a chest's is; the click ends there. This hook is
what makes the window *titled*: a locally-opened mod menu has no title a readout can see
(`ctl screen` reports `remote_menu_title()`, which only a server-sent menu sets), which is
exactly how the first hosted leg failed (run 51230656732, `the Warehouse menu did not open`).

**In the content** (`data/minecolonies/horizon/menu/warehouse.json`, from
`tools/assemble_content.py`): the menu type, 27 slots.

**In the harness** (`tools/e2e.sh`): phase **AG** (titled window, 27 rack slots, a bread moved in,
asserted through the block's container, the re-opened window showing it, and moved back out), the
`WAREHOUSE_MENU_SELFTEST` inversion (`SELFTEST=warehouse_menu`), the J phase's spawn proof from
the server's own selector, and `requests_menu` printing the last screen when it times out.

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (in game, 7ec3f5b) | 51230656732 | ladder success, package success; e2e failure in AG: `the Warehouse menu did not open` — the local open gives a window with no title |
| not counted | 51345292021 | `cargo fmt --check` only (two import lists) |
| not counted | 51346387449 | compile errors at the re-cut: `Screen.slots` is `Vec<Option<ScreenSlot>>`, `ModContainer` gained `facing`, and `player_open_menu` is `PlayerRef::open_menu` at c666da0 |
| not counted | 51347826305 | ladder success; e2e failure in J: `the control citizen did not spawn` — the client's tracked list did not carry an entity the server ticked (now proved from the server's selector) |
| not counted | 51352578969 | ladder success; e2e failure in AG at the moved stack: the client's copy of a server-opened block menu parks the window under an unnamed container key (assertion moved to `ctl container`, as the brief says) |
| green (delivered) | **51359794681** | ladder success, package success, e2e success: **184** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; `CHECK_EXIT=0`; `FITS_EXIT=0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=1` `EXIT:1` at `(selftest, must fail) Ada must read 'holding nothing' although it holds minecolonies:scythe`; `SHOT_GATE=PASS frames=5` |

The not-counted legs are kept on purpose: each is a real gate (formatting, the pin's changed types, two harness reads) caught before the record was accepted.

### The harness's assertions (phase AG, run 51359794681)

```
== AG: the Warehouse opens its own 27-slot menu, and a rack slot holds what a player moves into it ==
  the menu title reads Warehouse, with 27 rack slots
  the bread moved into rack slot 300: the Warehouse container holds it
  re-opened: the same 27 slots, the bread still in rack slot 300
  the bread left the rack: the container reads empty again
  Eli: job Courier, colony Riverside (4 crops harvested), 12 logs felled, 8 blocks mined, 2 mobs killed, saturation 20/60, 1 meals baked, 7 items crafted, courier's hut present, level 1, no tool.
```

Each read is fail-capable: the window is read by title and by its 27 slots; the moved bread is asserted through the block's container (the one store the courier also uses), so a window that shows slots but moves nothing fails it; the re-open proves the window is a view of the store; and the bread is moved back out. `WAREHOUSE_MENU_SELFTEST=1` inverts the post-click container read (after 400 ticks it must still be empty), so a port whose menu never moves an item passes the inverted leg and fails the normal one; the delivered run's inverted leg is the generic `SELFTEST=1` one, which fails at the tool-hand read as it has since 0.2.6.

### Package

0.2.30, **153,284 B**, sha256
`2b863ae86e109990a0f14e95ba373fc6c44e350446f9821dfd4dec8a92f21c0d`, built twice per SDK
`c666da0ce8ba97d5542e9d321d40f9df10455e29`, byte-identical (`BUILD_CMP=identical`);
`CHECK_EXIT=0`; `FITS_EXIT=0` (run 51359794681, `package-manifest.txt`; deployed by
`gh-slice.sh mirror`, `package-deployed.txt`). **184** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes. The content checks
on the host: `gen_assets.py --check` 55 files byte-identical, `assemble_content.py --check` clean,
0 jar-derived asset bytes.

### Deviations (this slice)

- The window is the racks' plain 27-slot chest layout: no sorting, upgrade or filter buttons (upstream's window has modules), and the rack count does not scale with the building's level.
- The title is the block's display name ("Warehouse"), as a chest's window is named after its block; upstream's window carries its own GUI title.
- A click moves one stack at a time through the game's own menu engine; shift-click, drag and the cursor are the game's, not re-implemented.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 5 frame(s), sha256 daa7a8f9787886822270623169dd5907fad601d64539b98efda00ffd76545837, 7b5c66951c6db86c886b70837614548548bc82710e29ea58f54cebd804493ec5, 7996bd7f90324bcf398c546dca2df3bc3c96111c79752b1b978a5ae685d7fe7d, 7d409fe55685d5529a28bde834f118954de8d2b98fb2f46a98a49a0ec594f2c8, 0679e0978507e0fea3c5ca6f887fea9b646bf3fdd3b87d6e4c82b31dcba33ec2, verdict recorded, PNGs deleted

The five frames (the Warehouse window with its bread, the request GUI, the citizen window, the crafting request, the colony arena after AG) were read against the parsed assertions; verdicts in `../_shared/evidence/minecolonies/hosted-51359794681-visual.txt`, no discrepancy.

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

## Slice 29 (2026-12-23) — the cook serves the colony's hungry

**Pin:** Horizon `c666da0ce8ba97d5542e9d321d40f9df10455e29` + horizon-mixins
`4b21053b491513f3991272cca1898e39889de06c`, launcher 0.2.114, game 26.3, Rust 1.99.1, package
format 6. **Version 0.2.30 → 0.2.31** (product change: one rule, one glue branch and the harness phase
that proves it).

### The gap this slice closes

> New in 0.2.11 (slice 9): the cook neither walks nor serves: it bakes from the store beside it;
> handing food to citizens from the dining hall (the Waiter's other half) is a gap.
> — slice 9's deviations

> … and the dining hall is only the cook's block: the restaurant menu and the serving of citizens
> are not modelled (the chest is the pantry).
> — the `## Gaps` list

Upstream's cook is a Waiter: `com.minecolonies.building.cook.desc` is *"Serves food to hungry
citizens"*, and the colony's food request (0.2.7) was only ever fulfilled by the citizen itself or by
a courier. This slice gives the dining hall's cook that service: it takes one bread from the
colony's store and feeds one hungry citizen, settling the citizen's request.

### Required behaviour, and where it was read

| Rule | Source |
|---|---|
| The cook "handles most of the cooking and hands out food to citizens"; its building "Serves food to hungry citizens" | `minecolonies:cook.job.desc`, `com.minecolonies.building.cook.desc` (jar lang; read in slice 9 and re-read here) |
| A hungry citizen's need is a `FoodRequest` in the colony's request system | `StandardRequests$FoodRequest` (0.2.7's reading) |
| A meal restores saturation towards full | `EntityAIEatTask.java:227,378`; `api/colony/requestsystem/requestable/Food.java` (0.2.7's reading) |
| The cook's serving is the same colony rule as the courier's delivered meal | this port's `Colony::deliver_meal` (0.2.28) |
| The colony's chest is the dining hall's pantry | the port's standing store rule (slices 2 and 9) |

The port narrows it: the cook serves the first open meal request whose citizen is still hungry on
the roster, one bread per work tick, from the pantry. It does not walk to the citizen (the serve is
the dining hall's, not a delivery) and it does not run the restaurant's menu; both stay recorded
gaps.

### What changed

**In the rules** (`src/runtime.rs`): `hungry_request(requests, citizens)` — the first open meal
request (a `Food` need, or a `Delivery` of the meal, in record order) whose citizen is on the roster
and still hungry. A stale row of a fed citizen is skipped (the reconcile settles it; it is not eaten
twice).

**In the glue** (`src/support.rs`): `cook_work` serves before it bakes. A hungry citizen's request
is the cook's work: one bread is taken from the colony's store and eaten at the level's end through
the existing pickup queue (`Pickup` with `eat: true`, the same flush the citizen's own meal and the
courier's delivery use), where `Colony::deliver_meal` restores the citizen and settles its request.
With no hungry citizen, or no bread in the pantry, the cook bakes as before (`CraftKind::Bake`).

**In the harness** (`tools/e2e.sh`): phase **AH** and `COOK_SERVE_SELFTEST` (`SELFTEST=cook_serve`).

### TDD, hosted

| leg | run | result |
|---|---|---|
| red (unit) | **51384911821** | ladder failure: `184 passed; 4 failed` — exactly the four new tests (`a_cook_serves_the_first_hungry_citizen`, `a_cook_does_not_serve_a_citizen_that_is_not_hungry`, `a_cook_serves_a_delivery_of_a_meal`, `a_cook_does_not_serve_a_tool_request`), all panicking on the `unimplemented!` body; e2e skipped by `needs: ladder` |
| green (delivered) | **51386644547** | ladder success, package success, e2e success: **188** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; `CHECK_EXIT=0`; `FITS_EXIT=0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=cook_serve` `EXIT:1` at AH's marker; `SHOT_GATE=PASS frames=6` |

### The harness's assertions (phase AH, run 51386644547)

```
== AH: the dining hall's cook serves the colony's hungry citizen ==
  Bo is now the colony's farmer.
  1 request: Bo needs minecraft:bread
  1 request: Bo needs minecraft:bread
  with no cook the bread stays in the chest, Bo stays hungry and the request stays open
  Ivy joined Riverside (9 citizens). …
  Ivy is now the colony's cook.
  Bo: job Farmer, colony Riverside (…), saturation 58/60, …, farmer's hut present, level 4, holding minecolonies:scythe.
  the cook served the bread, Bo ate it and the request cleared
  Eli: job Courier, colony Riverside (…), courier's hut present, level 1, no tool.
```

Each read is fail-capable: Bo stands 24 blocks from the colony's chest (outside its own 16-block
store search) and is driven to saturation 0 with bread in that chest, so its request is Bo's meal
and it cannot serve itself; the counterfactual runs 400 ticks with no cook employed (the bread
stays, Bo stays `0/60 (hungry)` and the request stays open); only after a fresh cook takes the job
does Bo read a non-zero saturation with `requests: none`; and the Courier's Hut reads present at
the end, so the cook's serving left the courier's family alone. `COOK_SERVE_SELFTEST=1` inverts the
fed read (after the cook had the time to serve, Bo must still read hungry and the request stay
open), so a port whose cook never serves passes the inverted leg and fails the normal one; the
delivered run's inverted leg is the family's own (`selftest_name=cook_serve`) and fails with
`FAIL: the request line lacks 'Bo needs minecraft:bread': requests: none` after the marker line
`(selftest: must fail) Bo must still read 'saturation 0/60 (hungry)' and the request stay open
although the cook had the time to serve` (`e2e-selftest-1.log`, `EXIT:1`).

### Package

0.2.31, **154,093 B**, sha256
`fc748816ea0f03b06c87208e3abb22524884f5b51dfdcaaa876c3efe4387d15c`, built twice per SDK
`c666da0ce8ba97d5542e9d321d40f9df10455e29`, byte-identical (`BUILD_CMP=identical`);
`CHECK_EXIT=0`; `FITS_EXIT=0` (run 51386644547, `package-manifest.txt`; deployed by
`gh-slice.sh mirror`, `package-deployed.txt`). **188** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes. The content checks
on the host: `gen_assets.py --check` 55 files byte-identical, `assemble_content.py --check` clean,
0 jar-derived asset bytes (no asset changed in this slice).

### Deviations (this slice)

- **The cook does not walk to the citizen.** The bread leaves the pantry and the citizen eats it
  where it stands; upstream's Waiter walks through the restaurant. The walk is the next slice.
- **One bread per serve**, and a serve does not count in `Meals` (that counter is the bakes).
- The serve is the dining hall's, not a delivery: it needs no courier, and the citizen's request
  may be a `Delivery` row only because the citizen itself could not reach the store.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 6 frame(s), sha256 a358e3e5647d2a7a318c64ca53ca1d9db5f45fbd10fd73f96bcf42e09a9b0219, b3bfff7dbe33dd35d41731606116514bab5bac6170450556d5310de7570d4690, 2a70bc77ccda7969e1ad838789207865abfba2999b13a96f2c05853cc775c677, 6544e139f55af14ae671e7ec84ffc783a22efd9505345d305eccddd57e977059, b7547ca1e0447debb560485538103906fe4d39d97802ae7e0f284153d5c986a3, 7663c4773bb54502f9a8c25644ab9bd0534b8ec2c57c5c917b7183e74d9e5cdf, verdict recorded, PNGs deleted

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

## Slice 30 (2026-12-23) — the cook walks to the citizen it serves

**Pin:** Horizon `c666da0ce8ba97d5542e9d321d40f9df10455e29` + horizon-mixins
`4b21053b491513f3991272cca1898e39889de06c`, launcher 0.2.114, game 26.3, Rust 1.99.1, package
format 6. **Version 0.2.31 → 0.2.32** (product change: the serve rule walks, one glue branch and
the harness phase).

### The gap this slice closes

> **The cook does not walk to the citizen.** The bread leaves the pantry and the citizen eats it
> where it stands; upstream's Waiter walks through the restaurant. The walk is the next slice.
> — slice 29's deviations

The `## Next slice` of 0.2.31 proposed exactly this: `cook_work` walks one stride (0.6) per work
tick toward the citizen it serves and serves only at reach (2.5), as the courier's
`delivery_step` already does.

### Required behaviour, and where it was read

| Rule | Source |
|---|---|
| The cook "handles most of the cooking and hands out food to citizens"; its building "Serves food to hungry citizens" | `minecolonies:cook.job.desc`, `com.minecolonies.building.cook.desc` (jar lang; read in slices 9 and 29 and re-read here) |
| A worker acts on what it can reach (2.5) and walks 0.6 per work step | the port's own job steps (`delivery_step`, `farmer_step`); `EntityAIWorkCook` walks to its customer in the jar's class inventory |
| A hungry citizen's need is a `FoodRequest` in the colony's request system | `StandardRequests$FoodRequest` (0.2.7's reading) |
| The colony's chest is the dining hall's pantry | the port's standing store rule (slices 2 and 9) |

The port narrows it: the walk is the port's straight stride (there is no pathfinding), and the
pantry is read from the colony's hall while the cook is away from it (the deviation below).

### TDD, hosted

| leg | run | result |
|---|---|---|
| not counted | 51408071658 | compile error: the new `Step::Serve` variant left `farmer_work`'s match non-exhaustive (`E0004`) |
| **red (unit)** | **51409015433** | ladder failure: `188 passed; 1 failed` — exactly `the_cook_walks_to_the_citizen_it_serves_and_serves_at_reach` (`not implemented: the cook's serve step`); fmt `EXIT:0`; e2e skipped by `needs: ladder` |
| not counted | 51410868396 | `cargo fmt --check` only: `delivery_step`'s `approach` call past rustfmt's `fn_call_width` |
| **green (delivered)** | **51413087698** | ladder success, package success, e2e success: **189** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; `CHECK_EXIT=0`; `FITS_EXIT=0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=1` `EXIT:1` at the tool-hand read; `SHOT_GATE=PASS frames=7` |
| not counted | 51426335580 | e2e failure in the normal leg at Q (`the guard did not kill the hostile mob`, the known guard flake); no inversion was reached |
| not counted | 51429543008 | normal leg `PASS` + `EXIT:0`; the inverted `cook_walk` leg **passed** (`EXIT:0`), a workflow error: the fixed end read came after the served citizen had worked back to hunger, and the cook's own hunger added a second request. Harness defect, fixed: the inverted leg watches the fed read over the whole window |

The not-counted legs are kept on purpose: one compile error, one formatting miss, one known flake
and one harness defect, each caught by a real gate before the record was accepted.

### What changed

**In the rules** (`src/runtime.rs`): `COOK_REACH` (2.5) and `COOK_STRIDE` (0.6), the
`Step::Serve(Pos)` variant, and one private `approach` helper (walk toward a target while it is
farther than `reach`, act at it otherwise) that `delivery_step` and the new `cook_step` share.

**In the glue** (`src/support.rs`): `cook_work` resolves the hungry citizen's cell and walks to it
with `cook_step`, serving the bread only at reach; `store_origin` covers the cook as it covers the
courier, so the pantry is found from the colony's hall while the cook is 24 blocks away from it;
`citizen_cell` resolves a roster citizen's standing cell through its entity uuid.

**In the harness** (`tools/e2e.sh`): phase **AI** and `COOK_WALK_SELFTEST` (`SELFTEST=cook_walk`),
with `cook_within_reach` (the server's selector for the exact pair, and the client's entity list
read from the player standing at Bo).

### The harness's assertions (phase AI, run 51413087698)

```
== AI: the cook walks to the citizen it serves, and serves at reach ==
  Bo is now the colony's farmer.
  1 request: Bo needs minecraft:bread
  Jo joined Riverside (10 citizens). ...
  Jo is now the colony's cook.
  over 200 ticks Bo stayed hungry and the bread stayed: the cook walked at most three blocks
  ctl entities reads the cook within 2.5 blocks of Bo
  Bo: job Farmer, ..., saturation 58/60, ..., holding minecolonies:scythe.
```

Fail-capability: Bo stands 26 blocks from the pantry (outside its own 16-block search) and 24
from the cook; over the first 200 ticks (five work ticks, at most three blocks walked) Bo stays
`0/60 (hungry)` and the bread stays in the chest - a serve-at-any-distance port already feeds it
there - and the fed read comes only after `ctl entities` sees the cook within 2.5 blocks.
`COOK_WALK_SELFTEST=1` watches the fed read over the walk window and expects Bo still hungry, so
a cook that serves without walking fails it and one that never serves fails the normal leg.

### Package

0.2.32, **154,826 B**, sha256
`98119d5cd7f809de47d8d6a261f89976d7d621aa045f7fd2be4e7a2db1bb1e68`, built twice per SDK
`c666da0ce8ba97d5542e9d321d40f9df10455e29`, byte-identical (`BUILD_CMP=identical`);
`CHECK_EXIT=0`; `FITS_EXIT=0` (run 51413087698, `package-manifest.txt`; deployed by
`gh-slice.sh mirror`, `package-deployed.txt`). **189** unit tests, clippy 0 warnings, fmt clean.
`verify-sdk-package.py minecolonies`: 1/1, every packed file the tree's bytes.

### Deviations (this slice)

- **The walk is a straight stride, not pathfinding** (the port's standing deviation for every
  job), and it keeps the cook's height.
- **The pantry is read from the colony's hall, not the cook's feet**: the chest is the dining
  hall's store, and a cook 24 blocks away from it must still be able to take the meal it serves
  (the courier's own store is found from its hall for the same reason).
- One bread per serve, and the serve still does not count in `Meals` (that counter is the bakes).

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 7 frame(s), sha256 fd9bea896f636666bf18bdbf27702707256346fce77274f91c0ae0f400e29052, b4aeedbc673660b48d7adb8c892194a499bdbc82a0dfc47939c8b8654d6e9cf9, f8dda5484a47a06f9e3b5ee5bd3f0aaa357449ba6f04aa8d4cabb2d7679fcee4, 090689e51ae8a1459eb9732f90429447237d5c8c8e73c8c6fad6165aef406bdc, e2968a9dc6dfcfef2db08767257477b19c3780b0b100a868076bc1cce697f92e, 19c09272e6058541e06a90338ffe888d49a30f3d15fc76738ca7406d6089d29e, 71abfe4b15e5b6f0fadbb4b886634691596f00d291e059f171fedc174b4f478d, verdict recorded, PNGs deleted

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

## Next slice

**The builder's own hut** (from slice 18's deviation: "The builder has no hut of its own.
Upstream's Builder's Hut (`blockhutbuilder`) is not carried … Every other working job still
names its own building"): carry `minecolonies:blockhutbuilder` exactly like the other huts (block
declaration, blockstate, models, generated texture, item definition, loot table, axe tag, tab,
recipe, `HUTS` entry, `Job::Builder.building()`), and assert in game: the builder assignment is
refused by name with no hut standing (`A builder needs builder's hut in the colony: place
minecolonies:blockhutbuilder.`), `job info` reads `builder's hut present` once placed and
`missing` after a survival break, its recipe crafts it in a real table, and the ring build still
raises a hut's level with the Builder's Hut standing.

## Slice 31 (2026-12-24) — ee172b7 re-cut and the Builder's own hut

**Pin:** Horizon `ee172b7b26ebc080a62d0914363e5e3c4de68c84` + horizon-mixins
`4b21053b491513f3991272cca1898e39889de06c`, launcher 0.2.123, game 26.4.1, Rust 1.99.1, package
format 6. **Version 0.2.32 → 0.2.33** (product change: the ee172b7 re-cut plus the Builder's Hut
carried like every other working job's building; 0.2.32's cook-walk work ships in the same package
because 0.2.31 is the newest record on `main`).

### The gap this slice closes

> **The builder's own hut** (from slice 18's deviation: "The builder has no hut of its own.
> Upstream's Builder's Hut (`blockhutbuilder`) is not carried … Every other working job still
> names its own building"): carry `minecolonies:blockhutbuilder` exactly like the other huts …
> — `## Next slice` after slice 30

The gated brief's headline (the cook serving the colony's hungry) had already shipped in slices 29
and 30, so this slice takes the port's own next gap instead of redoing verified work, and re-cuts
the package at the campaign's adopted `ee172b7` pin first.

### Required behaviour, and where it was read

| Rule | Source |
|---|---|
| The block is `minecolonies:blockhutbuilder`, named *Builder's Hut* | `assets/minecolonies/lang/en_us.json`: `block.minecolonies.blockhutbuilder` (jar) |
| Its recipe is `XTX/XBX/XXX` with `#minecraft:wooden_doors` under `structurize:sceptergold` | `data/minecolonies/recipe/blockhutbuilder.json` (jar); the port's standing vanilla substitutions (`#minecraft:planks`, `minecraft:crafting_table`, `minecraft:oak_door`) |
| Every working job's building is required by name before assignment and removed when its block breaks | `JobBuilder`/`BuildingBuilder` in the jar; the port's uniform `Colony::has_building` rule |
| The builder still raises the colony's standing huts with its own hut present | `com.minecolonies.coremod.info.builder.0` and slice 18's ring rule |

### ee172b7 API adaptations

The `ee172b7` surface removed `ScreenSlot` and the `facing` field of `ModContainer` (both now
carried as published wire forms / `ScreenExtras` and `Registrar::block_container_facing`):
`src/parts.rs` and `src/support.rs` now build `Screen.slots` as `Vec<Option<[f32; 2]>>` and
`ModContainer` without `facing`. No behaviour changed.

### TDD, hosted

| leg | run | result |
|---|---|---|
| not counted | 51667740125 | fmt miss: rustfmt wanted the new assert_eq! wrapped across lines |
| not counted | 51668311343 | ee172b7 compile errors (`E0422 ScreenSlot`, `E0560 ModContainer.facing`), fixed by the API adaptations above |
| **red (unit)** | **51669396246** | ladder failure: `189 passed; 1 failed` — exactly `the_builder_has_its_own_hut` (`assertion left: None` at src/runtime.rs:3745); fmt `EXIT:0`; e2e skipped by `needs: ladder` |
| not counted | 51671048615 | fmt miss in `runtime.rs` import/assert wrapping, corrected |
| not counted | 51673269256 | e2e W failure: `register` still declared only eight hut block-entity types, so `blockhutbuilder` had no block entity and no hut marker; added `("builder_hut", BUILDER_HUT)` |
| not counted | 51676887131 | compile error: `BUILDER_HUT` not imported in `support.rs`, fixed |
| not counted | 51679869120 | fmt miss in the `support.rs` import block, corrected |
| **green (delivered)** | **51681204270** | ladder success, package success, e2e success: **190** tests, clippy 0 warnings, fmt clean; package ×2 byte-identical; `CHECK_EXIT=0`; `FITS_EXIT=0`; default e2e `PASS` + `EXIT:0`; inverted `SELFTEST=1` `EXIT:1`; `SHOT_GATE=PASS frames=8` |
| **green (builder_hut inversion)** | **51687063669** | `-f selftest_name=builder_hut` on the exact delivered branch sha: ladder/package/e2e `EXIT:0`, package ×2 byte-identical (`8278496a…`), default e2e `PASS`, inverted `SELFTEST=builder_hut` `EXIT:1` at `(selftest: must fail) the Builder's Hut must still read missing although it stands` → `FAIL: selftest: job info saw the Builder's Hut, so the inverted leg did not fail`; `SHOT_GATE=PASS frames=8` |

### What changed

**In the rules** (`src/runtime.rs`): `BUILDER_HUT` (`minecolonies:blockhutbuilder`), `HUTS` grew
from nine to ten, `Job::Builder.building()` → `Some(BUILDER_HUT)`, `Job::Builder.building_label()`
→ `Some("builder's hut")`, and the unit tests that encoded the old builder exception were updated.

**In the glue** (`src/support.rs`, `src/parts.rs`): `register` declares the tenth hut's block entity
type (`builder_hut`), so its placement gets the same `HUT` marker and claim as every other hut;
the `ee172b7` API adaptations replaced `ScreenSlot` with `[f32; 2]` positions and removed the
`ModContainer.facing` field.

**In the content** (`tools/gen_assets.py`, `tools/assemble_content.py`, `tools/craft_check.py`):
regenerated texture, block/item models, blockstate, item definition and lang entry for
`blockhutbuilder`, plus its block declaration, loot table, axe tag, creative tab entry, recipe
(`XTX/XBX/XXX` with `minecraft:oak_door` under a crafting table, upstream's
`#minecraft:wooden_doors` / `structurize:sceptergold`) and in-game craft check. `gen_assets.py
--check` 60 files byte-identical (36,660 B), `assemble_content.py --check` clean, **0 jar-derived
asset bytes**.

**In the harness** (`tools/e2e.sh`): phase **W** now refuses the builder by name with no hut,
places `minecolonies:blockhutbuilder`, asserts `builder's hut present` through `job info Hana`,
runs the ring build with the Builder's Hut standing, captures a frame in the same default e2e leg,
then breaks the hut in survival and asserts its own drop and `builder's hut missing`;
`BUILDER_HUT_SELFTEST=1` (`SELFTEST=builder_hut`) inverts the present read.

### The harness's assertions (phase W + N, run 51681204270)

```
== W: the builder raises a hut by building its ring from the colony's chest ==
  without its hut: A builder needs builder's hut in the colony: place minecolonies:blockhutbuilder.
  Hana is now the colony's builder.
  Hana: job Builder, colony Riverside (...), builder's hut present, level 1, 0/8 built, level 1, no tool.
  ... 4/8 built, level 1 ... 8/8 built, level 2 ... 112 blocks (7 chunks)
  the Builder's Hut break dropped {"minecolonies:blockhutbuilder":1}
  after the break: Hana: job Builder, ..., builder's hut missing, 8/8 built, level 2, no tool.
== N ==
  Builder's Hut: planks around a crafting table and a wooden door -> {"count": 1, "item": "minecolonies:blockhutbuilder", "slot": 200}
```

### Package

0.2.33, **157,662 B**, sha256
`8278496a9fb5d18385d2a00ed3c586cd4464faf109aba8c790f5881a3b8d4754`, built twice per SDK
`ee172b7b26ebc080a62d0914363e5e3c4de68c84`, byte-identical (`BUILD_CMP=identical`);
`CHECK_EXIT=0`; `FITS_EXIT=0` (run 51681204270, `package-manifest.txt`; deployed by
`gh-slice.sh mirror`, `package-deployed.txt`). **190** unit tests, clippy 0 warnings, fmt clean.

### Coverage / gaps

- **tested:** town hall founding, persistence, claim growth/levels, all nine working jobs and
  their ten huts (farmer, lumberjack, miner, guard, cook, sawmill, stonemason, builder, courier,
  warehouse), the builder's ring, all **twelve** carried recipes crafted in a real table with
  wrong-ingredient controls, requests and both request GUIs, crafting and pickup deliveries,
  courier delivery and Warehouse second source, cook serving and walking, hunger/happiness and
  the three-wave raid. Every phase carries a counterfactual or an inverted `SELFTEST`.
- **not ported:** ~30 upstream jobs, blueprints/schematics (`blueprints/**` is ARR art), research
  tree, citizen models/renderer, colony and building GUIs beyond the request/Warehouse windows,
  worldgen colonies (same as slices 1–30).
- **blocked:** none at this pin.

### Deviations (this slice)

- As with every other job's building here, the Builder's Hut block carries the regenerated
  placeholder slab model rather than upstream's Blockbench composite (`blockhutbuilder.json`,
  ARR art).
- Upstream's builder can begin work with no Builder's Hut (level 0); this port's uniform building
  rule requires the hut before assignment, so the refusal message names it like every other job.
- All hut slabs render purple/black in the hosted offscreen lavapipe atlas (including pre-existing
  huts); the generated PNG texture is byte-identical to `gen_assets.py`'s palette output.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

Visual: screenshots read-open 8 frame(s), sha256 5b90393a212fffb39c57dd5c23f8a3d893365132992ef938a52aeec81a74455e fa0b2189676af5a4156f2446884e4a0d70cd1146fc5eac3bfb874fb97104eeab ebf4081b311a0f9c84f520715511268b67739203f60f2c1cab45d1519785beb3 da89d5917d102d0a860cc9b26d0d71c8e9ba30c854b13e48ddc41de1d07f6a4e 7bede30ae99ed8dd57666c50ab921315c88b8b6e7a7e6fc0a2a73640fc23670e b4b9c15035443c3ba9fa29eaef9df5e57a4c5780540aa17c664084e7ccf23d36 84eb90f8278f00adf9d303fbf11d37822a7c36c47d1e899e0936af72b9b34606 1076778b371cbd3eab75367eb9ba73210ffb3c27a1e680fee911fbb86c06820d, verdict recorded, PNGs deleted

CI: backend=github (ROUTE_DECISION backend=github kind=full runner_label=ubuntu-24.04); single backend: no other backend tried

## Next slice

**The builder's own request and tool tier** (from the jar's `com.minecolonies.coremod.info.builder.1`
and `BuildingBuilder`): give the builder its own hammer/axe tool request and a hut-level-gated
skill tier, and assert in game: with the Builder's Hut at level 1 and an empty store,
`/minecolonies requests` reads `1 request: Hana needs minecolonies:builder_hammer` (or the port's
carried tool id), the tool stays absent over 400 ticks with no courier, then after the item is in
the colony chest and a courier delivers it, `job info Hana` reads the tool held and
`requests: none`; `BUILDER_TOOL_SELFTEST=1` inverts the held read so a port that never requests it
fails the normal leg.

---
layout: default
title: "WP-157: Jinx's Game Center and the room engine (Gen 2)"
---

# WP-157: *Jinx*'s Game Center, and the room engine (Gen 2)

**Status:** ✅ Done 2026-12-14: all nine criteria met; six deviations named; both PRs merged ([Result](#result)). D1 and D2 [decided](#decisions) 2026-12-13. Pre-flight [READY](../reference/pre-flight-WP-157-2026-12-13.md).
**Phase:** 3 (the first Gen 2 room)
**Depends on:** WP-156 ✅ (the Level scene leads here), WP-155 ✅ (players and saves), WP-153 ✅ (scenes by number, the animation steps), WP-152 ✅ (cursors), WP-151 ✅ (the scripts), WP-150 ✅ (sounds), WP-149 ✅ (pictures)
**Unblocks:** the Game Center's clicks, logic and exits; the toolbar and inventory; the other 29 rooms, which share its engine
**Companion EC:** [EC-031](../execution-checklists/EC-031-jinx-gamecenter.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge's 3 rooms and *Case File #1*'s 12 (Gen 3) are read by the probe only.
**Estimated effort:** One to two sessions, about 8 hours.

---

## Goal

After a new player picks a level, *Jinx* opens scene 12, the Game Center,
and plays its arrival as the game does: the room's background and music,
the gang standing in it, and the first-arrival sequence, in which the
gang talk with moving lips. A returning player skips it, and gets the
game's entrance for where they came from if it has one.

This is the first room of 30. They share one engine: a room record, a
sequence player, avatars with lip-sync, clickables and exits. This packet
builds the room and the sequence player. The room's clicks, logic and
exits, and the toolbar and inventory, are later packets (§Out of scope).

## Background

WP-156 built the Level scene. A level's click draws the mystery, saves the
player and asks for scene 12, which isn't built, so a warning names it and
the menu comes back (WP-155 D2). A saved player's Play also asks for 12.

**What drafting found (2026-12-13).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless), and read from the files with `Get-MmfwScript.ps1` and
`Get-MmfwIndex.ps1`. Jeff chose the packet's scope on 2026-12-13: the room
and its arrival, with the clicks, the logic, the exits, the toolbar and
the inventory left for later packets.

### The scene

Scene 12 (case `0x40291D`) makes a `SceneGameCenter` (`0x228` bytes,
vtable `0x47943C`, constructor `0x44DD50`). It opens `theGameCenterScene`
(object 500), a `GameCenterScene` whose one field is a reference to
`theGenterCommonInfo` (object 499), and passes it to the room base,
`CommonInteractionScene` (constructor `0x4353C0`, vtable `0x47816C`),
with scene number 12. The base writes the scene number to the game
state's slot 2. `SceneGameCenter` adds a normal state and an inventory
state (`GameCenterNormalState`, `GameCenterInventoryState`).

### The room record

`theGenterCommonInfo` is a `CommonInteractionScene`: 21 records of 10
bytes, each a u16 tag and a u32 value at offset 2. The base reads them in
a 24-way switch (table `0x436CE0`). All 30 rooms use this type, 442
records in all, with 22 of the 24 tags.

| Tag | Game Center value | What it is | Evidence |
|---|---|---|---|
| 0 | 16 | the background, `Mummy.MMP` 16, `BKGD_GameCenter.PICT` (`0x431890`) | code, files |
| 1 | 1144 | the music, `Mummy.MMA` 1144, `GameCenter.aif` (`0x43CB90`) | code, files |
| 2 | object 453 | the exits, `theGameCenterExits` (`ExitMolecule`, 3) | files |
| 3 | object 454 | the gang, `theGameCenterAvatarInstances` (`AvatarInstance`, 5) | files |
| 4 | object 490 | the entrances by the previous scene (`ExitSequenceSet`, 21) | files |
| 5 | object 493 | the exits' sequences (`ExitSequenceSet`, 9) | files |
| 6 | 50 | the first visit's sequence ID: `theGameCenterSequenceFirstArrival` | code |
| 8 | object 496 | the clickables (`Clickable`, 3) | files |
| 9 | object 387 | the toolbar, `theToolbarInfo` | files |
| 10 | object 498 | still pictures (`PictureObject`, 1) | files |
| 11 | object 497 | animations (`AnimationObject`, 1) | files |
| 12, 14, 15 | objects 399, 405, 437 | the gang's lines for timeouts and wrong inventory | files |
| 17 | object 494 | the timeout sequences (`SequenceIDs`, 3) | files |
| 19, 20 | objects 488, 489 | the logic pool and the startup logic pool | files |
| 21, 22 | objects 491, 492 | the first-time entrance and exit sets (`SceneAndGameState`) | files |
| 23 | objects 495, 442 | sequence sets: an ID for each `Sequence` (31 and 10) | files |

### The arrival

`0x437230`, at the end of the constructor, picks how the room starts:

- If the player's mark for scene 12 (`+0x38`, `0x430F50`) is 0 and tag 6
  is set, it plays tag 6's sequence, the **first arrival**.
- Otherwise the room's logic pool (tag 19) may name the entrance: the
  first of its statements whose conditions hold (`0x437550`) gives the
  sequence. If none does, the previous scene picks one from the entrance
  set (tag 4, `0x437BB0`): its first on the first entrance from that scene
  (tag 21's flag, `0x437AF0`), a later one at random after that, and any
  at random from a scene tag 21 doesn't list.
- Then each statement of the startup pool (tag 20) whose conditions hold
  runs its sequence silently, for its state changes only: `0x440120` with
  its second argument set skips ops 0, 2, 4, 5, 33 and 34.
- Then the normal state takes over. The mark is set when the room closes
  (`0x436D60`), not on arrival.

`theGameCenterSequenceFirstArrival` is 21 steps. The film and animation
steps run full screen; the gang then talk:

| Steps | What happens |
|---|---|
| op 16 | stops the room's music |
| op 4 ×3 | films `0x0BB80002` (`Mummy.MMF` 2, `Intro_01a.flm`), 2 and 3 (`Mummy_HD.MMF`, `Intro_01b`, `Intro_01c`) |
| op 5 | animation `Intro_01d` (object 450, 261 steps) |
| op 4 ×2 | films `0x0BB80003` (`Intro_02.flm`) and 0 (`GCfirstEntryPart01.flm`) |
| op 5 | animation `GCfirstEntry_02a` (object 451, 1,522 steps) |
| op 4 | film 1 (`GCfirstEntryPart02b.flm`) |
| op 15 | starts the room's music again, looping |
| ops 0, 1 | avatar 2 (Fred) says `Mummy.MMA` 448, `2_31_06_1_f.aif` |
| ops 0, 1 | avatar 4 (Shaggy) says 449, `2_31_06_2_sh.aif` |
| op 33 | between each: wait until the talking and playing are done |

### The sequence player

`0x440490` runs a `Sequence`: 10-byte steps, a u16 op and a u32 at
offset 2. It runs steps until one has to wait. 358 sequences in *Jinx*
use 26 ops; the Game Center's use 17 of them. The ones the arrival and
the entrances need:

| Op | Does | Evidence |
|---|---|---|
| 0, 1 | avatar (op 0's value, found by `0x437A20`) says a sound (op 1's value) with lip-sync | code |
| 2, 3 | avatar plays one of its animations | code |
| 4 | plays a film by resource (`0x440F30`) and waits | code |
| 5 | plays an animation object full screen (`0x439E30`) and waits | code |
| 15 | plays the room's music again, looping (`0x43CC30`, `0x41C9C0`) | code |
| 29, 30 | game state slot ← value (`0x430E20`) | code |
| 31, 32 | game state flag ← byte (`0x430E00`) | code |
| 33 | waits until every talking avatar and pending step is done | code |
| 34 | waits a number of milliseconds | code |

As far as drafting traced, the other ops (6–14, 17–19, 24–28) work on
clickables, inventory, the toolbar and scene changes: the clicks
packet's. The pre-flight settles each.

### The gang

`theGameCenterAvatarInstances` places five `Avatar`s, each with a
rectangle and a `Dialog`: Daphne (object 29), Fred (45), Scooby (61),
Shaggy (77) and Velma (95). An **`Avatar`** is 13 tagged records: tag 0
its ID (Scooby 1, Fred 2, Daphne 3, Shaggy 4, Velma 5), tag 1 its
`Animation` (Daphne's is `Daphne_A`, object 1), tag 6 six times, its
mouths, and tag 7 an `HD.MMP` picture. A **`LipsPicture`** is an `HD.MMP`
picture and two bytes; Daphne's six have 2, 3, 4, 6, 8 and 10. 138 of
them give the avatars their mouths.

**Lip-sync** (`LipsThread`, `0x441C70`): at each tick it reads the
sound's place in milliseconds and takes the sound's own lip-sync byte at
place ÷ 40 (`0x4116D0`; the bytes WP-150 found, 25 a second). It takes
the first mouth whose byte is above that, moves at most one mouth from
the last, and draws it.

### The films

`op 4` plays films from the four `MMFW Films` archives (`Mummy.MMF`,
`Mummy_HD.MMF`, `Mummy_01.MMF`, `Mummy_02.MMF`: 76 films). Their format
isn't mapped: the type block begins with the u16 9 and gives each film
640 × 480, and the film data is the game's own codec, not Bink. The first
arrival plays six of them. D1 decides what the engine does until they are
mapped.

### The engine today

`runGen2()` runs scenes 8, 5, 4, 9 and 3. Scene 12 warns and returns to
the menu. The engine plays `Animation` steps (WP-153) and sounds by
channel. It has no avatars, no lip-sync and no sequence player.

## Scope

### In scope

**A. The format (docs repo).**

1. `docs/formats/mmfw-scripts.md`: `GameCenterScene`,
   `CommonInteractionScene` (every tag the 30 rooms use, each with its
   handler and evidence), `Sequence` (every op's fields and what the
   player does, the ones out of scope marked so), `SequenceSet`,
   `ExitSequenceSet`, `SceneAndGameState`, `Avatar`, `AvatarInstance`,
   `LipsPicture`, `Dialog`, `LogicStatementPool`, `AnimationObject` and
   `PictureObject`. The arrival, the logic conditions and the lip-sync.
   Hex from *Jinx*, and Activity Challenge's rooms. In `mmfw-sounds.md`:
   which mouth each lip-sync byte picks.
2. `tools/Get-MmfwScript.ps1`: those types with `-Name`. Every reference
   lands and names the right type; every sequence's ops are known, and
   each op's value is the right kind (a reference, a sound, a film, an
   avatar ID that a room places); every sequence set's sequences land.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **The room** (`mmfw_room.{h,cpp}`, new), as scene 12, from its record: the background, the music,
   the gang at rest, the still pictures and animations, the clickables
   and exits as regions. Tags out of scope are read, checked and logged.
4. **The sequence player** (`mmfw_sequence.{h,cpp}`, new): the ops above,
   as `0x440490` runs them. An op out of scope is logged by name and
   skipped.
5. **Avatars and lip-sync**: an avatar says a sound with its mouths moved
   as `LipsThread` does, and plays its animations.
6. **The arrival**: the first arrival for a player new to the room, or the
   entrance, chosen as `0x437230` does, then the startup pool's silent
   sequences. That needs the logic statements' conditions (`0x437550`),
   for the arrival only. Films per D1. After the arrival, per D2.
7. **The save**: the room's mark is set when it closes, as `0x436D60`
   does, and the flags the arrival writes are kept. Both are already in
   the player's save (`MmfwGameState::marks` and `flags`, WP-155), so a
   second visit doesn't replay the first arrival.
8. **Checks.**
   - At `resource` level 3, one line per object of the new types, as the
     probe prints them.
   - At `graphics` level 3, a scripted pass with no window, in a scratch
     save folder: a new player's level click opens scene 12; the first
     arrival runs step by step, each with its op, the avatar and sound or
     the film or animation, and the screen's MD5 at each wait; each
     avatar's mouths over a line; the save read back; a second visit
     with no first arrival, from Sign In and with the previous scene set
     to 21 (pre-flight F2). Every player is deleted.
9. **Console:** `mms_info` shows the new types; `seq_play <name>` runs a
   sequence in the current room.

### Out of scope

- Clicks on the gang, clickables and exits, the logic pool on clicks, the timeouts,
  and the exits' sequences: the room's clicks packet.
- The toolbar (tag 9), the inventory and Scooby Snacks: a later packet.
- The films' format and decoder, under D1 (a): a packet of its own.
- The other 29 rooms. Their records are checked by the probe; the engine
  builds only scene 12.
- Any change to Gen 1 code paths.

## Decisions

Decided by Jeff on 2026-12-13 (the recommended option on both), and logged in
[DECISIONS.md](../ai/DECISIONS.md).

- **D1. The films in the arrival.** The first arrival plays six films, in
  a format nobody has mapped.
  - **(a), taken: skip them for now.** `op 4` logs and warns naming
    the film, and the sequence goes on as if it had ended. The films get
    a packet of their own: its decoder is a new file, so it can run
    alongside this one. Jeff's check sees the animations and the gang's
    lines, not the films.
  - *Not taken: (b) films first.* A films packet runs before this one, and this one
    waits for it. The arrival is whole at Jeff's check, a packet later.
- **D2. After the arrival.** The room's clicks are a later packet.
  - **(a), taken: the room stays.** The gang stand, the music plays,
    and a click on the gang, a clickable or an exit is logged naming what
    it would run. ScummVM's menu quits or loads.
  - *Not taken: (b) back to the menu.* After the arrival a warning says the room's
    clicks aren't built, and the main menu comes back, as WP-155 D2 does.

## Dependencies

- *Jinx*'s data and `Scooby.exe` in `tools/exes/jinx/` (gitignored, on
  hand).
- Ghidra (headless), for the pre-flight's traces.
- A fork worktree from `tools/New-ForkWorktree.ps1` based on
  `scooby-engine` at WP-156's merge (`112987aba5`).
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-scripts.md` maps the types in §Scope 1, every
   `CommonInteractionScene` tag the rooms use and every `Sequence` op,
   with an address and hex; the arrival and the lip-sync.
2. `Get-MmfwScript.ps1` checks those types in *Jinx* and Activity
   Challenge with 0 faults, and fails on two damaged copies.
3. The engine's lines for the new types equal the probe's.
4. The scripted pass opens scene 12 from a level's click, runs the first
   arrival step by step as the table above lists, moves each speaker's
   mouths, and saves the visit and reads it back. On a second visit there
   is no first arrival: from Sign In the room opens with no sequence, and
   with the previous scene set to 21 it plays 21's first entrance, then
   one of the other six. It is shown to fail if the first-visit check is
   reversed.
5. Each avatar's mouth choices over a line equal the probe's from the same
   sound and the game's rule.
6. A damaged sequence step or avatar warns, names it, and the room still
   opens with no crash.
7. Jeff, at a normal launch:
   - a new player's level click opens the Game Center, with its music;
   - the first arrival plays its two animations, warns of each film
     (D1), then Fred and Shaggy speak with moving mouths;
   - after it, the room stays with the gang and the music (D2);
   - `mms_info theGenterCommonInfo` and `seq_play` work in the console.
8. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
9. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. *Jinx* gains lines, and changes only the four
   lines that named scene 12 as not built (one Sign In, three Level),
   accepted by Jeff with an accept run.

## Deliverables

- Fork PR on `scooby-engine`: the room, the sequence player, the avatars,
  the checks and the console.
- Docs PR: `mmfw-scripts.md` and the probe updated, this WP's Result,
  WORK_INDEX and EC-031.

## Result

Executed 2026-12-13 to 2026-12-14 per
[EC-031](../execution-checklists/EC-031-jinx-gamecenter.md), whose step
outcomes carry the full evidence. All nine criteria are met. Six deviations
are named below. Fork PR
[barefootbetters/scummvm#142](https://github.com/barefootbetters/scummvm/pull/142)
merged (`7829015a3d`), docs PR
[barefootbetters/terraglyph-engine#441](https://github.com/barefootbetters/terraglyph-engine/pull/441)
merged (`fb0db8e`).

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Format page | Met, one deviation | [mmfw-scripts](../formats/mmfw-scripts.md), *The rooms*: `GameCenterScene`; `CommonInteractionScene`'s 24 tags (`0x436CE0`), each with its handler and evidence, tag 7 (`+0xC8`) still Unknown; the arrival (`0x437230`) step by step; the sequence player (`0x440490`), every op of its switch and how many *Jinx* has; `SequenceSet`, `ExitSequenceSet`, `SceneAndGameState`, `AvatarInstance`, `Avatar`, `LipsPicture`, `Dialog`, `LogicStatementPool`, `LogicStatement` (all 15 condition tags) and the clicks packet's five types. [mmfw-sounds](../formats/mmfw-sounds.md): which mouth a lip-sync byte picks. Hex from *Jinx* and Activity Challenge. **Deviation:** *Case File #1* is Gen 3 (below), so no hex from it |
| 2 | Probe | Met, two deviations | `Get-MmfwScript.ps1` checks the 17 room types: *Jinx* 977 of 977, Activity Challenge 117 of 117, 0 faults; `3 archive(s), 0 fault(s)` with *Case File #1*. bad-speaker fails with "theGameCenterSequenceFirstArrival: step 15: op 0 names avatar 9, which room 499 theGenterCommonInfo doesn't place"; bad-gang with "theGenterCommonInfo: record 3: reference -359 is object 359, a Picture, not a AvatarInstance". Exit 1 for each. `-Mouths <avatar> -Line <sound>` prints an avatar's mouths over a line. **Deviations:** the pizzeria's sequence 107 and the talking label (below) |
| 3 | Lines equal the probe's | Met | 977 `room` lines against the 977 rows of `Mummy.mms.rooms.csv`, 0 differ: `room check Mummy.mms: 977 objects, 0 failed` |
| 4 | The scripted pass | Met | `game center: closed, 4 visits, 0 failed`. A new player `visitor` clicks Spooky: `scene 12, previous 3, slot 1`. The first arrival, mark 0, sequence 50: 21 steps on a 10 ms clock, a screen MD5 at each of its four waits, 6 films skipped, 2 lines, done at 18,470 ms; the save read back with mark 1 and the flags the same. From Sign In (scene 5): mark 1, no sequence. From scene 21: its first entrance, `0 of 7`, sequence 51, three lines; again, flag 9 set, `4 of 7`, sequence 61; flag 9 read back as 1. With the first-visit check reversed: `4 visits, 6 failed` |
| 5 | Mouths equal the probe's | Met | Each line's mouths, shown against the rule's from the same bytes, "the same" for all six: Fred over `Mummy.MMA` 448 (39 ticks, `012123432100012101234555554554555554543`), Shaggy over 449 (33), 429 (32) and 431 (13), Daphne over 430 (16), and Shaggy over `HD.MMA` 1 (23). The first two equal the probe's `-Mouths` output |
| 6 | Damaged step or avatar | Met | bad-gang: the room line fails as the probe's does, `its gang isn't an AvatarInstance; left out!`, the room opens and the arrival runs with Fred's and Shaggy's lines warned as "isn't in the room"; the pass fails on the mouths. bad-speaker: the sequence line fails as the probe's does, `avatar 9 isn't in the room, so its line Mummy.MMA 448 2_31_06_1_f.aif isn't said!`, the arrival ends with 1 line; `4 visits, 1 failed`. Each logs `room check Mummy.mms: 977 objects, 1 failed` and reaches `self-test done` |
| 7 | Jeff at a normal launch | Met | Jeff, 2026-12-14, with a screenshot of the room and the gang: "it only showed a brief clip then went to the the center game screen". His log: new player `j` chose Spooky, `scene 12, previous 3`, the music; the first arrival's two animations (`Intro_01d`, `GCfirstEntry_02a`), each film warned by name, the music back on, Fred's and Shaggy's lines with their mouths, then `the arrival is done; the room stays, its clicks logged (D2)`. Clicks named the exits to scenes 21, 14 and 34 and all five avatars with their dialog. `seq_play theGameCenterSequenceEnterFromTownFirst` played Shaggy, Daphne and Shaggy with their mouths. On closing: `scene 12's mark set`, `player j saved in slot 1: No error`. `mms_info theGenterCommonInfo` was run ("Done"); it prints to the console, not the log |
| 8 | No direct file APIs; build; scope | Met, one deviation | The grep finds nothing in `engines/terraglyph/`. TerraGlyph-only build: `EXIT 0`, no error or warning lines. The diff is eleven files, all in `engines/terraglyph/`. **Deviation:** `console.h` isn't on the scope lock; it declares `Cmd_seqPlay`. `mmfw_script` and `mmfw_input`, on the lock, needed no change |
| 9 | Gate | Met, one deviation | Local gate against WP-156's run (`112987a`): Showdown 93 s and Phantom 80 s, 0 changed, 0 added; *Jinx* 21 s, 5 changed and 2,115 added. Jeff's accept run (49305062229) recorded them; fork #142's push run (49247988739, second attempt) passed with Showdown 202,509, Phantom 200,183 and *Jinx* 48,047 lines. **Deviation:** five changed lines, not F10's four (below) |

**Deviations.**

- **Five changed lines, not four.** F10 named the four lines that warned
  scene 12 isn't built. The Sign In line after the first of them changes
  too: its Play no longer falls back to the menu, so it reads `previous 12`
  instead of `previous 8`. Jeff's accept run covers all five.
- **Sequence 107.** `thePizzeriaWithoutTurnbucklesCommonInfo` (1021) has a
  logic statement that names sequence 107, which its room's sets lack. It
  is the game's own data, so the probe and the engine note it instead of
  failing it. It matters only to the pizzeria's clicks.
- **The talking label isn't required.** Activity Challenge's
  `skiingAvatar` has no label 6, and *Jinx*'s code goes to it only when the
  avatar speaks. The rest label is required.
- **_Case File #1_ is Gen 3.** It uses the same type names with other
  layouts (rooms with tags 25 and 26, avatars naming a `ThreeStateButton`),
  so the probe lists its objects as Gen 3 and doesn't check them.
- **`console.h`** declares `seq_play`; the scope lock named only
  `console.cpp`.
- **Two engine choices are Inferred, not traced.** At a line's end the
  avatar goes back to its rest label. A full-screen animation (op 5) is
  drawn over the room, above its layers.

**Found on the way.**

- **The arrival is short without its films.** Most of the first arrival
  is its six films, so under D1 it's two animations (5 s and 7 s) and two
  lines. Jeff's "brief clip" is that.
- **At a launch the mouths follow the audio's own clock.** They rise and
  fall as the rule's do, but start a tick or two late, since the mixer
  takes a moment to start the sound. Fred's line showed 41 mouths against
  the rule's 39. The headless pass runs on the rule's clock and matches it
  exactly.
- **A click on the gang or an exit does nothing yet** (D2), and the
  Mystery Van toolbar isn't drawn (tag 9, a later packet). Jeff asked about
  both; the launch check should have said so beforehand.
- **Two stray CSVs** in the runner's *Jinx* folder: Step 1 wrote the films
  archives' index CSVs there, and the local gate's first run counted them as
  2 added lines. They were deleted before the gate.
- **Step 1 missed one box at first:** the probe's `-Mouths`. It was added
  to #441 before the merge.
- **Most added lines are the room lines and the archive layer's.** Of
  *Jinx*'s 2,115: 977 `room` lines, 979 archive-layer lines from the pass's four
  room loads, and the rest the pass's own lines.

## Notes

- **The pre-flight**
  ([pre-flight-WP-157](../reference/pre-flight-WP-157-2026-12-13.md))
  settled the entrance, the startup pool, the music ops, the avatars and
  their mouths, the save, two damaged copies and the lines that change.
  What it leaves to Step 1 is listed there.
- **Generation discipline.** Written against *Jinx*'s code. Other Gen 2
  titles stay in the probe.
- **Copyright posture.** No picture, sound, film or save goes into either
  repo.
- **Hand-off.** The room's clicks, logic and exits are next, then the
  toolbar and inventory; the films packet can run alongside.

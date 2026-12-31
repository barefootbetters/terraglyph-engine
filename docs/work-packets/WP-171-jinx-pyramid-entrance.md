---
layout: default
title: "WP-171: Jinx's Pyramid Entrance (Gen 2)"
---

# WP-171: *Jinx*'s Pyramid Entrance (Gen 2)

**Status:** ✅ Done 2026-12-30 ([§Result](#result)). Fork PR [barefootbetters/scummvm#204](https://github.com/barefootbetters/scummvm/pull/204) merged as `1d078e9d13`; docs #487 as `11bd4c5`. Drafted 2026-12-28. D1 and D2 [decided](#decisions) 2026-12-28. Pre-flight [READY](../reference/pre-flight-WP-171-2026-12-28.md).
**Phase:** 3 (Gen 2)
**Depends on:** WP-170 ✅ (the Pyramid Center, whose door leads here), WP-168 ✅ (op 6, the clickables' chance), WP-167 ✅ (the room scene for `GenericScene`, `scene_go`, `item_give`), WP-159 ✅ (the toolbar and the snack state), WP-157 ✅, WP-158 ✅ and WP-160 ✅ (rooms, clicks, the idle timer), WP-161 ✅ (films)
**Unblocks:** the Pyramid Interior (16), behind this door
**Companion EC:** [EC-045](../execution-checklists/EC-045-jinx-pyramid-entrance.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*.
**Estimated effort:** One session, about 60 minutes of its own time, then Jeff's launch, accept run and merges. The basis is WP-170's estimate, also 60: one room in place of three, but a new snack rule, a console command and the ghost. Each gate run is about 10 minutes.

---

## Goal

Scene 15, the Pyramid Entrance, plays as the game's.

- The pyramid's door in the Pyramid Center opens it.
- The doorway asks for Scooby Snacks: 2 at Spooky, 3 at Spookier, 4 at
  Spooktacular. Its first click plays two films.
- Each snack Scooby or Shaggy eats here counts, and the toolbar stays open
  until the last. Then the doorway lets the gang in: its sequence, then the
  main menu, as scene 16 isn't built.
- A click on the sky or the bush may scare up the ghost, which sends the
  gang back to the Game Center.

## Background

**What drafting found (2026-12-28).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless) and read from `Mummy.mms` with a scratch reader.

### The scene and its class

Case `0x403B5A` tests nothing: the application's `0x14`,
`thePyramidEntranceScene` (617, room 616), to `0x4557A0`. That is
`GenericScene`'s constructor step for step, with a vtable of its own,
`0x479C20` (`ScenePyramidEntrance`).

**One slot differs that matters**, 18, a snack eaten:

| | Every `GenericScene`, `0x438260` | The Pyramid Entrance, `0x4558C0` |
|---|---|---|
| Slot 18, the snacks the pyramid still wants | not touched | less one, unless it is 0 |
| Slot 0, the player's snacks | less one | less one |
| The toolbar | shuts | shuts only if slot 18 is now 0 |

Slot 0 of the vtable, the destructor, is the same function. The normal
state's 17 slots are the same, entry by entry. So the engine needs one table
row and one rule.

### The room (616)

| What | Value |
|---|---|
| Background, music | `Mummy.MMP` 26 `BKGD_PyramidEntrance.PICT`; `Mummy.MMA` 1144 `GameCenter.aif`, the Pyramid Center's own, so it plays on |
| Gang (579) | Daphne (3) at (94, 274) layer 401, Fred (2) (39, 242) 301, Scooby (1) (261, 300) 601, Shaggy (4) (301, 251) 201, Velma (5) (210, 281) 501 |
| Clickables (613) | 1 `PEclickSky`, layer 701, labels 2 and 3; 2 `PEclickBush`, 701, labels 2 to 4 |
| Animation (614) | 34 `GSmummy_PE`, the ghost, layer 201 |
| Tag 7 | sequence 0, the ghost's |
| Exits (578) | 16, the doorway, (155, 216)–(263, 360), hint `HD.MMA` 408; 14, (0, 360)–(240, 480), hint 444 |
| First arrival (tag 6) | 134: Velma's line, then Daphne's |
| Entrances (609) | from 14, 135; from 16, 180 |
| Exit sequences (610) | to 16: 174 the first time (flag 25), then one of 175 to 179; to 14: 181 or 182, no first time |
| Idle timer | lines 405; sequences 615 (139, 140) and 437 |
| Logic | 608, the seven statements below |
| Startup, pictures, tag 16 | none |

### The doorway

All seven statements want nothing in hand and a click on the exit to 16.
The first that holds plays, and the room stays:

| Slot 18 | Flag 24 is 0 | Flag 24 is 1 |
|---|---|---|
| 4 | 169 | 170 |
| 3 | 168 | 171 |
| 2 | 167 | 172 |
| 1 | 173 | 173 |
| 0 | none holds: the exit plays, and the gang go in | the same |

- **167, 168 and 169**: film `Mummy_01.MMF` 7 (`PEpyramidExitFirst`, 5
  seconds), then 10, 8 or 9 (about 9 seconds each), over the room's music;
  flag 24 ← 1; op 10, the toolbar with the snack box shaking.
- **170 to 173**: Scooby's line, Shaggy's line, then op 10.
- The mystery sets slot 18 to the level plus 2, once, as the player picks
  the level.
- **Snacks eaten before the first click count.** At Spooktacular, one eaten
  first leaves 3, so the first click plays Spookier's film (168). At Spooky
  it leaves 1: 173, no film, and flag 24 stays 0. The engine does the same.

### The ghost

A click on the sky or the bush draws against the level's chance, 5, 10 or 20
in 101 (WP-168). Under it, sequence 0 plays: the ghost shown and sent to
label 20, the music off, the five to label 244, then `GSpyramidEntrance`
(2,049 steps) in place of the room, the music on, and op 9 to scene 12. The
Game Center lists no entrance from 15, so it opens at rest. Every op here
already runs in the Town.

### Where the snacks come from

A new player has one snack, and the way here takes it: the Game Center's
exit wants one eaten there. More come only from the Food Fight (19) and the
Redemption Game (26), neither built. So in normal play this doorway asks,
and stays shut, until one of them is. D2 gives a debug command for now.

## Scope

### In scope

**A. The format and the probe (this repo, one PR).**

1. `docs/formats/mmfw-scripts.md`:
   - a section *The Pyramid Entrance*: the class and its one rule, the room,
     the doorway's statements, the films, the ghost, and the ways in and
     out, with hex from *Jinx*;
   - the table of four rooms with a class of their own, and the Unknowns:
     scene 15's differences are now read;
   - slot 18 and flags 24 and 25: what sets and reads each.
2. `tools/Get-MmfwScript.ps1` checks:
   - a statement's tag 4 value is a scene one of the room's exits leads to;
   - each scene in a room's exit sets (tags 5 and 22) is too.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **Scene 15** built through the room scene, from the application's
   `0x14`. The Pyramid Center's exit to 15 now opens it.
4. **The snack rule** of `0x4558C0`, for scene 15 only.
5. **Two warnings**, as a room loads, each naming the room and the object:
   the two faults of §Scope 2.
6. **The exit to 16**: its sequence, then a warning naming the scene, and
   the main menu with the player signed in and saved, as every unbuilt exit
   does since WP-158.
7. **The console's `snack_give [<count>]`** (D2): adds to slot 0, 1 by
   default, up to 99, the games' own limit, and refreshes the toolbar. It
   works in an open room, like `item_give`.
8. **Checks.** At `graphics` level 3, a new scripted pass, after the Pyramid
   Center's, in a scratch save folder:
   - a new player at Spooktacular takes the Pyramid Center's exit to 15:
     128, then room 616, 134, the music playing on;
   - each of the gang: their answer; the sky: labels 2, 3, 2; the bush: 2,
     3, 4, 2, each with the draw forced over the chance;
   - an idle tick that draws a line and one that draws a sequence;
   - the exit to 14, 181 or 182, then the Pyramid Center's 122; back in by
     135;
   - the doorway: 169, films 7 and 9, flag 24, the room stays, the snack box
     shaking; again: 170;
   - the snack box with slot 0 at 0: Scrappy's line; `snack_give`'s handler
     gives 4;
   - a snack to Fred: the wrong item's line, and slots 0 and 18 stay;
   - four snacks, to Scooby and Shaggy in turn: slot 18 at 3, 2, 1, 0, slot
     0 the same, the toolbar open until the fourth, flag 5 as it was; after
     each of the first three the doorway: 171, 172, 173;
   - the doorway: 174, flag 25, then the main menu; in again from 16 by
     180; the doorway again: one of 175 to 179;
   - one more snack given and eaten with slot 18 at 0: slot 18 stays 0, and
     the toolbar shuts;
   - the ghost, with the draw forced under the chance: sequence 0, then
     scene 12, and the Game Center at rest;
   - a second player at Spooky: 167, films 7 and 10; and one at Spookier who
     eats a snack first: 167 again, not 168;
   - the save read back: slots 0 and 18, flags 24 and 25, the mark for 15.

   Each line names the click, the sequence, the films and the screen's MD5.
   Every player is deleted.

### Out of scope

- The Pyramid Interior (16) and every other room.
- The Food Fight and the Redemption Game, which give snacks.
- The Sphinx Rear's own snack rule (33, slot 20), the same shape.
- Any change to Gen 1 code paths.

## Decisions

Decided by Jeff on 2026-12-28, and logged in
[DECISIONS.md](../ai/DECISIONS.md).

- **D1. Which room.**
  - **(a), taken (recommended): the Pyramid Entrance**, scene 15, behind the
    door WP-170 opened.
  - *Not taken: (b)* the Pyramid Entrance and the Sphinx Front (34)
    together, *(c)* the Rug Booth (22), *(d)* the Food Fight (19).
  - The question said the way inside goes to the main menu for now.
- **D2. How the doorway can be opened at a launch**, with no mini-game to
  give snacks.
  - **(a), taken (recommended): a debug console command** that gives snacks,
    as `item_give` gives items.
  - *Not taken: (b)* the scripted pass only.

## Dependencies

- *Jinx*'s data and `Scooby.exe` (gitignored, on hand; the CI copy in
  `C:\terraglyph-ci\games\jinx`).
- Ghidra (headless), for Step 1's details.
- A fork worktree from `tools/New-ForkWorktree.ps1` based on `scooby-engine`
  at `cebb1bb221` (WP-170) or later.
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-scripts.md` maps §Scope 1, each with an address and hex.
2. `Get-MmfwScript.ps1` checks §Scope 2 in *Jinx* with 0 faults, Activity
   Challenge and *Case File #1* are as before, and it fails on two damaged
   copies.
3. The engine builds scene 15, and a snack eaten there follows `0x4558C0`;
   in every other room it is as before.
4. The scripted pass, as §Scope 8 lists. It is shown to fail with scene 15's
   snack as every other room's (`0x438260`).
5. On each damaged copy the engine warns, naming the object, and carries on
   with no crash.
6. Jeff, at a normal launch, as a new player at Spooktacular:
   - in the Game Center, the snack box, then Scooby: the snack is eaten; the
     pyramid at the top middle; then, in the Pyramid Center, the pyramid's
     door at the right: the gang stand at the foot of the pyramid, and Velma
     and Daphne talk;
   - each of the gang answers a click;
   - the stone doorway, left of the middle: two films, then the toolbar opens
     with the snack box shaking; the doorway again: Scooby and Shaggy ask for
     snacks;
   - the debug console, `snack_give 4`: the snack box shows 4;
   - the snack box, then Scooby or Shaggy, four times: the toolbar stays
     open until the fourth, then shuts;
   - the doorway: a line or two, the gang go in, then the main menu, signed
     in;
   - New Mystery, the player's name, Play: the Pyramid Entrance comes back.
     The sky at the top left and the bush at the lower right move when
     clicked, and about one click in five the ghost appears, the gang jump,
     an animation plays, and the Game Center comes back;
   - the Pyramid Entrance once more, and the ground at the lower left: back
     to the Pyramid Center.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
8. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. *Jinx* changes only the pre-flight's line of its
   73,081 baseline lines, gains the new ones, and Jeff accepts it with an
   accept run.

## Deliverables

- Fork PR on `scooby-engine`: scene 15, its snack rule, the two warnings,
  `snack_give` and the pass.
- Docs PR: `mmfw-scripts.md` and the probe, then this WP's Result,
  WORK_INDEX and EC-045.

## Result

Executed 2026-12-28 to 2026-12-30 per
[EC-045](../execution-checklists/EC-045-jinx-pyramid-entrance.md), whose
step outcomes carry the full evidence. Seven of the eight criteria are met.
Criterion 6 is met in part: Jeff's launch walked the main route, and what it
didn't try is named below. Fork PR [barefootbetters/scummvm#204](https://github.com/barefootbetters/scummvm/pull/204)
(`a995f8c6d3`, off `58206fb52b`) merged as `1d078e9d13`; docs PR
[barefootbetters/terraglyph-engine#487](https://github.com/barefootbetters/terraglyph-engine/pull/487)
merged as `11bd4c5`. The merge's gate run on
`scooby-engine`, 52881934167, passed and saved the new baseline: *Jinx* as
accepted, 79,360 lines, and Gen 1 byte for byte as before.

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Format page | Met | [mmfw-scripts](../formats/mmfw-scripts.md#the-pyramid-entrance): `0x403B5A`, `0x4557A0` and `0x4558C0`, the room, the doorway, the ghost, the ways in and out, slot 18 and flags 24 and 25, and hex from `Mummy.mms` |
| 2 | Probe | Met | `Get-MmfwScript.ps1`: 3 archives, exit 0, 0 faults; every CSV byte for byte as the probe before it writes it. The damaged copies exit 1: `bad-exit` fails 607 (it waits for the exit to 17), `bad-first` fails 611 (scene 17, which no exit leads to) |
| 3 | The scene and its snack | Met | The pass, the driven loop and Jeff's log: slot 18 at 3, 2, 1, 0, and `the toolbar stays open` until the fourth, then `shuts`. Jeff's snack in the Game Center shut the toolbar at once, as before |
| 4 | The scripted pass | Met | `pyramid entrance pass: closed, 48 clicks, 0 failed`; three runs identical. With scene 15's snack as every other room's: 20 failed |
| 5 | Damaged copies | Met | `bad-exit`: the load warns naming 607, and the pass fails 8. `bad-first`: it warns naming 611, and the pass fails 3. Both reach `self-test done`, exit 0 |
| 6 | Jeff's launch | Met in part | Below |
| 7 | Grep, build, scope | Met | The grep finds nothing. TerraGlyph-only build: 0 errors, 0 warnings in `engines/terraglyph/`. 6 files, all in it |
| 8 | Self-test | Met | Accept run 52671037627 passed on all three titles, and the push check, 52433774423, passed on the same commit when that run started it again. Showdown (195,412 lines) and Phantom (200,226): identical to `58206fb52b`'s baseline in the accept run. *Jinx*: one of its 73,081 baseline lines changes, F9's, and 6,280 are added (79,360). In the push check one Phantom line, the window's size at start-up, also changed; the accept run on the same commit hasn't it |

**Jeff's launch**, 2026-12-29, read from its log, 19:01 to 19:06: a new
player at Spooktacular.

- The opening's film. The Game Center's pyramid before the snack: a Scooby
  Snack line, and the room stays. The snack to Scooby, and the pyramid again.
- The Pyramid Center, its door, and the Pyramid Entrance with 134.
- The doorway: 169, films 7 (5,066 ms) and 9 (9,383 ms), each whole and with
  0 ms waiting for its sound, then the toolbar open.
- `snack_give 4`. One click on Scooby while busy took no snack. Then four
  snacks, to Scooby and Shaggy in turn: slot 18 at 3, 2, 1, 0, and the
  toolbar open until the fourth.
- The doorway: 174, then the main menu, signed in. Play: the room again, with
  no entrance. Out to the Pyramid Center by the lower left, and back in by
  135. The doorway a second time, 177, and the main menu.
- The Pyramid Center and the Souvenir shop, then the main menu and Quit.

Not tried there: a click on any of the gang; the doorway a second time
before the snacks; the sky, the bush and the ghost. Jeff looked for the ghost
in the Pyramid Center, one room short, then said "Record it as is". The pass
covers all of them. The loop driven before the launch, in the real window by
a temporary build, not committed, that clicked for itself, covers the
doorway asking, the sky and the ghost.

The log has the room's music playing on from the Game Center, never stopped,
under both films too. Jeff's words on this launch don't cover the picture or
the sound.

**Found at execution.** The sky and the bush share layer 701. Over every
frame of both, decoded, they have no pixel in common, so their order never
shows.

**Not checked:** the scene side by side with the original game.

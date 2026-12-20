---
layout: default
title: "WP-168: Jinx's Town (Gen 2)"
---

# WP-168: *Jinx*'s Town (Gen 2)

**Status:** 📝 Drafted 2026-12-20. D1 and D2 [decided](#decisions) 2026-12-20. Pre-flight [READY](../reference/pre-flight-WP-168-2026-12-20.md).
**Phase:** 3 (Gen 2)
**Depends on:** WP-167 ✅ (the room scene for `GenericScene`, ops 17 to 19, `scene_go`), WP-157 to WP-159 ✅ (the Game Center, its clicks, exits, idle timer and toolbar), WP-161 ✅ (films and op 5's animations), WP-164 ✅ and WP-165 ✅ (the hit test and sprite blocking)
**Unblocks:** the Pyramid Entrance and the Sphinx Front, whose ghost scares use the same op 6 and chance rule; the Pizzeria, the Rug Booth and the Food Fight, the Town's other exits
**Companion EC:** [EC-042](../execution-checklists/EC-042-jinx-town.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*.
**Estimated effort:** One session, about 70 minutes of its own time, then Jeff's launch, accept run and merges. The basis is WP-167, the same size: one room in place of two, but one op, a chance rule and a longer walk in and out. Each gate run is about 10 minutes.

---

## Goal

Scene 21, the Town, plays as the game's, and the player walks to it from
the Game Center: the first room of *Jinx* reached with no console command.

- The Game Center's exit to 21 opens the Town, and the Town's exit to 12
  goes back.
- The gang (all five), their lines, the idle timer, the Pharaoh to click.
- A click on the Pharaoh may scare a ghost, by the game's chance for the
  level: the gang jump, an animation plays, and they run back to the Game
  Center.
- The three other exits play their sequences, then the main menu comes
  back with the player signed in (D2).

## Background

**What drafting found (2026-12-20).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless) and read from `Mummy.mms` with a scratch reader.

### Scene numbers

The application's switch (`0x403D30`) builds each scene from one of
`theMummyApplication`'s fields. Read from each case's push:

| Scene | Case | Field | Builds |
|---|---|---|---|
| 13 | `0x403A67` | `0x08` or `0x0C` by flag 86 | the Souvenir shop, with or without Joseph |
| 14 | `0x402AD1` | `0x10` | the Pyramid Center |
| 15 | `0x403B5A` | `0x14` | the Pyramid Entrance |
| 16 | `0x4029EC` | `0x18` or `0x1C` by flag 78 | the Pyramid Interior |
| 21 | `0x402984` | `0x04` | **the Town** |
| 34 | `0x403350` | `0x6C` | the Sphinx Front |

The Game Center's three exits go to 21, 14 and 34. 14 and 34 play a
Scooby Snack line while flag 5 is 0 (WP-158); 21 has no gate. So the Town
is the one room a new player walks to first.

### The room

`theTownScene` (539) names `theTownCommonInfo` (538), 20 records:

| What | Value |
|---|---|
| Background, music | `Mummy.MMP` 41 `BKGD_TownCenter.PICT`; `Mummy.MMA` 1139 `Bizarre.aif` |
| Gang | all five: Daphne (3) at (484, 270) layer 301, Fred (2) (423, 253) 701, Scooby (1) (220, 296) 601, Shaggy (4) (375, 242) 401, Velma (5) (317, 272) 501, each with an outdoor dialog |
| Still picture | ID 20, `Mummy.MMP` 1951 `TCscoobyCart_Mask`, at (98, 340), layer 801, in front of the gang |
| Animation | ID 34, `GSmummy_TC` (502), layer 201: the ghost |
| Clickable | ID 2, `TCclickPharoah` (501), layer 201, three click labels |
| Tag 7 | sequence 0, `theTownCenterSequenceGhostScared` (527) |
| First arrival (tag 6) | 332: Daphne's label 27, film `Mummy.MMF` 9 `TCfirstEntry` |
| Sets | 532 (the Town's 22) and 442 (the gang's 10 outdoor timeouts) |
| Idle timer | lines 405, sequences 436 (the outdoor set's) and 533 (164, 165) |
| Wrong item | 399, the gang's |
| Logic, startup | none |

`theTownCenterTimeoutStatements` (534) names four lines, but no record
points to it.

### The exits

| To | Region | Hint | First time (flag), then | What plays |
|---|---|---|---|---|
| 12, the Game Center | (538, 303)–(640, 480) | `HD.MMA` 425 | 345 (56), then 346 | Fred and Scooby talk, then three of the gang go |
| 22, the Rug Booth | (310, 172)–(561, 290) | 451 | 347 (57), then 348 | Daphne and Fred talk, then go |
| 24, the Pizzeria | (177, 260)–(299, 390) | 449 | 349 (58), then 350 or 351 | three lines each |
| 19, the Food Fight | (0, 315)–(150, 420), layer 901 | 479 | 352 (55), then 353 | 352 stops the music for film `Mummy.MMF` 1 `FFfirstEntry` |

The entrances: from 12, any of 334 to 338 at random (no first-time
flag); from 22, 340; from 24, 342; from 19, 343 the first time (flag 54,
film `Mummy.MMF` 0 `FFendGame`), then 344. A new player's first visit is
332, the first arrival.

### The ghost

A click on a clickable (`0x43E6B0`) draws 0 to 100 from the room's
generator. If tag 7 is set and the draw is under the stage's chance for the
level, tag 7's sequence plays; otherwise the click label. The engine warns
that it doesn't read the chance and plays the label (WP-158).

The chance (`0x43CFE0`) is the stage's `+0x4F0`, `+0x4F4` or `+0x4F8` for
game-state slot 3, the level, at 0, 1 or else. The stage's constructor
(`0x43C650`) reads them from offsets 4, 8 and 12 of the object it's built
with (`+0x1A8`), and offset 16 into `+0x500`. That object is
`theCommonApplicationData` (1665): Inferred from its bytes, a reference,
then **5, 10, 20** and 961, which fit those reads; Step 1 confirms it. So
Spooky scares the ghost on 5 clicks in 100, Spookier 10, Spooktacular 20.

`theTownCenterSequenceGhostScared` (527), 19 steps:

1. op 13 34: the ghost shown;
2. **op 6 34, label 20**: the ghost to its label 20;
3. 1,200 ms; op 16, the music stopped;
4. all five gang to label 244, their scared label;
5. 1,300 ms; op 5 `GStownCenter` (503, 1,977 records) in place of the room;
6. op 15, the music again; op 9 12: the room leaves for the Game Center.

The Pyramid Entrance and the Sphinx Front have a ghost-scared sequence
too (600 and 1278), each with op 6 on its own animation 34, label 20; their
tag 7s are 0 and 245.

### Op 6

The sequence player's case at `0x440740`:

- the value (`0x401BA0` by tag 6) is an `AnimationObject` ID, looked up
  among the room's (`0x437D20`: `+0xEC`, count `+0xE4`, pairs of ID and
  player);
- the next step, op 3, is a label; `0x4064C0` sends the player to it
  (its vtable `+0x20`), then calls `0x423D70` or `0x423E00` by the
  player's `+0x10`, as the clickables' labels do (`0x431CF0`);
- it doesn't wait. An ID the room hasn't returns 0, and the game calls
  through it: undefined. *Jinx*'s three op 6s all name 34, which each
  room has.

The engine has no op 6: it warns "isn't built" today.

## Scope

### In scope

**A. The format and the probe (this repo, one PR).**

1. `docs/formats/mmfw-scripts.md`:
   - the scene table: every room's case, field and flag;
   - op 6 in the op table, with `0x440740`, `0x437D20` and `0x4064C0`;
   - the clickable's chance: `0x43CFE0`, the stage's three fields and
     where they come from;
   - a section *The Town*: the room, the exits, the entrances and the
     ghost, with hex from *Jinx*;
   - the Unknowns updated.
2. `tools/Get-MmfwScript.ps1` checks:
   - each op 6's ID is an `AnimationObject` of every room whose sets hold
     the sequence;
   - each room's tag 7, if set, names a sequence of the room's sets;
   - `theCommonApplicationData`'s three chances are 0 to 100.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **Scene 21** built: the application's `0x04`, no flag, through the room
   scene WP-167 made. The Game Center's exit to 21 now opens it.
4. **Op 6**: the room's animation by ID to the label. An ID the room
   hasn't warns, naming the sequence, and does nothing.
5. **The chance**: a clickable with tag 7 plays tag 7's sequence when the
   draw is under the chance for slot 3, read from the application's
   common data; the warning goes.
6. **The exits** to 19, 22 and 24 (D2): their sequences, then a warning
   naming the scene, and the main menu with the player signed in and saved.
7. **Checks.**
   - At `resource` level 3, a line for the three chances.
   - At `graphics` level 3, a new scripted pass, after the Servants
     Chamber's, in a scratch save folder:
     - a new player; the Game Center's exit to 21: the Town, the first
       arrival 332 and film 9, the music;
     - each of the five gang: their answer;
     - the Pharaoh with the draw at the chance or above: labels 2, 3, 4,
       then 2;
     - the chance for each level, 5, 10 and 20, logged;
     - the Pharaoh with the draw under the chance: 527, the ghost shown and
       at label 20, the gang at 244, `GStownCenter`, then the Game Center
       from 21;
     - an idle tick that draws a sequence;
     - the Game Center's exit to 21 again: one of 334 to 338;
     - the exit to 12: 345, flag 56, then the Game Center's entrance from
       21;
     - the exits to 22, 24 and 19: 347, 349, and 352 with film 1, each
       then the main menu (D2), with flags 57, 58 and 55;
     - the saves read back.

     Each line names the click, the sequence, the films and the screen's
     MD5. Every player is deleted.
   - The Game Center pass's line "scene 21 isn't built" says it is.

**How the pass forces the draw** is the session's choice: a seed for the
room's generator found by trying, or a test hook on the draw. Either is
logged.

### Out of scope

- The Pizzeria, the Rug Booth, the Food Fight and every other room.
- The Pyramid Entrance's and the Sphinx Front's ghosts, which this op and
  this rule serve once those rooms are built.
- Any change to Gen 1 code paths.

## Decisions

Decided by Jeff on 2026-12-20 (the recommended option each time), and
logged in [DECISIONS.md](../ai/DECISIONS.md).

- **D1. Which room.**
  - **(a), taken: the Town**, scene 21, the Game Center's ungated exit:
    the first room a player walks to and back from.
  - *Not taken: (b)* the Pyramid Interior, which joins the Servants
    Chamber but is still reached only by `scene_go`; *(c)* the Pyramid
    Center, behind the snack gate.
- **D2. The exits to scenes not built** (19, 22 and 24).
  - **(a), taken: the main menu**, after the exit's sequence, signed in,
    as the Game Center's and the Servants Chamber's.
  - *Not taken: (b)* the Town again, with a warning naming the scene.

## Dependencies

- *Jinx*'s data and `Scooby.exe` (gitignored, on hand; the CI copy in
  `C:\terraglyph-ci\games\jinx`).
- Ghidra (headless), for Step 1's details.
- A fork worktree from `tools/New-ForkWorktree.ps1` based on `scooby-engine`
  at `5dfcf524b4` (WP-167) or later.
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-scripts.md` maps §Scope 1, each with an address and hex.
2. `Get-MmfwScript.ps1` checks §Scope 2 in *Jinx* with 0 faults, Activity
   Challenge and *Case File #1* are as before, and it fails on two damaged
   copies.
3. The engine's chance line equals the probe's: 5, 10, 20.
4. The scripted pass, as §Scope 7 lists, in that order. It is shown to fail
   with op 6 doing nothing.
5. On each damaged copy the engine warns, naming the object, and carries on
   with no crash.
6. Jeff, at a normal launch:
   - a new player at Spooktacular, in the Game Center, clicks the exit on
     the left: the Town opens with its film, and its music plays;
   - each of the gang says a line when clicked;
   - the Pharaoh moves when clicked; about one click in five, the ghost
     appears, the gang jump, an animation plays, and the Game Center comes
     back;
   - the Town again: the gang say a line as it opens;
   - the exit back to the Game Center: a line, then the Game Center;
   - the exit to the Pizzeria: three lines, then the main menu, signed in.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
8. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. *Jinx* changes only the pre-flight's line of its
   60,173 baseline lines, gains the new ones, and Jeff accepts it with an
   accept run.

## Deliverables

- Fork PR on `scooby-engine`: scene 21, op 6, the chance, the exits and
  the pass.
- Docs PR: `mmfw-scripts.md` and the probe, then this WP's Result,
  WORK_INDEX and EC-042.

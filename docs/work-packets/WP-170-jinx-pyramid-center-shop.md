---
layout: default
title: "WP-170: Jinx's Pyramid Center and Souvenir shop (Gen 2)"
---

# WP-170: *Jinx*'s Pyramid Center and Souvenir shop (Gen 2)

**Status:** ✅ Done 2026-12-28 ([§Result](#result)). Fork PR [barefootbetters/scummvm#186](https://github.com/barefootbetters/scummvm/pull/186) merged as `cebb1bb221`; docs #482 as `5f285ae`. Drafted 2026-12-22. D1 [decided](#decisions) 2026-12-22. Pre-flight [READY](../reference/pre-flight-WP-170-2026-12-22.md).
**Phase:** 3 (Gen 2)
**Depends on:** WP-169 ✅ (the scene table's rows), WP-167 ✅ (the room scene for `GenericScene`, `scene_go`, `item_give`), WP-157 to WP-160 ✅ (rooms, clicks, items, the idle timer, Suspects and Clues), WP-161 ✅ (films), WP-164 ✅ and WP-165 ✅ (the hit test and sprite blocking)
**Unblocks:** the Pyramid Entrance (15), the way into the pyramid; the dark room of the Sphinx (35), where the flashlight is used
**Companion EC:** [EC-044](../execution-checklists/EC-044-jinx-pyramid-center-shop.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*.
**Estimated effort:** One session, about 60 minutes of its own time, then Jeff's launch, accept run and merges. The basis is WP-169's estimate of 70: two scenes in place of one, but no new rule for choosing a room. Each gate run is about 10 minutes.

---

## Goal

Scenes 14 and 13, the Pyramid Center and the Souvenir shop, play as the
game's. Once Scooby or Shaggy has eaten a Scooby Snack, the player walks
from the Game Center to the Pyramid Center, into the shop, and back.

- The shop's first visit plays its film and puts Joseph on Suspects and
  Clues.
- The flashlight on the counter can be taken. A film plays, the shop opens
  again without Joseph, and the flashlight is in the toolbar.
- The pyramid's door plays its sequence, then the main menu comes back with
  the player signed in.

## Background

**What drafting found (2026-12-22).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless) and read from `Mummy.mms` with a scratch reader.

### The two scenes

- **Scene 14**, case `0x402AD1`: no flag, the application's `0x10`,
  `thePyramidCenterScene` (649, room 648).
- **Scene 13**, case `0x403A67`: flag 86, the flashlight taken. Clear, `0x08`,
  `theSouvenirWithJosephScene` (564, room 563). Set, `0x0C`,
  `theSouvenirWithoutJosephScene` (575, room 574).

Each is a `GenericScene` (`0x44DF40`), so the engine's table takes one row
for each.

| What | Pyramid Center (648) | Shop with Joseph (563) | Shop without (574) |
|---|---|---|---|
| Background | `Mummy.MMP` 25 `BKGD_PyramidCenter.PICT` | 44 `BKGD_Souvenir.pict` | the same |
| Music | `Mummy.MMA` 1144 `GameCenter.aif`, the Game Center's own | 1139 `Bizarre.aif` | the same |
| Gang | Daphne (3) at (218, 269) layer 401, Fred (2) (152, 243) 301, Scooby (1) (370, 279) 701, Shaggy (4) (410, 230) 501, Velma (5) (327, 269) 601 | Daphne (445, 115) 801, Fred (20, 90) 701, Scooby (400, 160) 1001, Shaggy (525, 75) 601, Velma (348, 140) 901 | the same |
| Others | none | Joseph (9) at (238, 112) layer 301 | none |
| Clickables | 0 `PCclickSand` | 0 `SSclickPyramid`, 2 `SSclickBottle`, 1 `SSclickPlant` | the same |
| Pictures | none | 21, the sale sign, layer 901; 10, the counter and what stands before Joseph, 401; 4, the flashlight, (159, 218) 301 | 21 and 10 |
| Exits | 12, 13, 15 | 14 | 14 |
| First arrival (tag 6) | 117 | 308 | none |
| Entrances | from 12: 117, 118; from 13: 119 to 121; from 15: 122 | from 14: 310, 311 | from 14: 312 |
| Idle timer | lines 405, sequences 437 and 644 (136 to 138) | lines 405, tag 16's 559, sequences 437 and 558 (315, 316) | the same, tag 16's 571 |
| Logic, startup | none | logic 553 | startup 572 |

Every clickable has three click labels, 2 to 4. Joseph's animation has no
label 3, 4 or 5, so a click on him is always a line, one of seven.

### The exits

| From, to | Region | Hint | First time (flag), then | What plays |
|---|---|---|---|---|
| 14 to 12, the Game Center | (30, 380)–(478, 480) | `HD.MMA` 425 | 123, always | Daphne and Shaggy go |
| 14 to 13, the shop | (173, 130)–(384, 335) | 411 | 124 (23), then 125 or 126 | Daphne's line, then the gang go |
| 14 to 15, the pyramid's door | (480, 270)–(600, 351) | 435 | 128 (22), then 129 to 133 | a line, but in 133, then the gang go |
| 13 to 14 | (100, 380)–(640, 480) | 444 | 313 (39), then 314 | two lines, then Shaggy goes |

None of the entrance sets has a first-time set in its room (tag 21), so
each draws any of its sequences. `Mummy.mms` holds one for the Pyramid
Center (642) and a picture list (647) that no room names.

### The shop

- **The first visit** (308): flag 76 ← 1, then film `Mummy_01.MMF` 17
  `SSfirstEntry.flm`, 28 seconds, with the music off. Flag 76 is Joseph's on
  Suspects and Clues.
- **The flashlight** (553): a click on picture 4 with no item in hand plays
  317: film 18 `SSgetFlashlight.flm`, 31 seconds; flags 86 and 40 ← 1;
  picture 4 hidden; then **op 9 to scene 13, from scene 13**.
- **The same scene again.** `0x43CA30`, which changes the scene, has no test
  for the one it is in. So the shop is built again, now with flag 86 set:
  room 574. It has no entrance from 13, so it opens at rest.
- **At the start** (572), silently: flag 40 at 1 gives item 4, the
  flashlight, and sets flag 40 back to 0 (307).
- **The first timeout** of each visit is always tag 16's line: Scooby says
  `Mummy.MMA` 453. These are the first rooms built that have tag 16.

### The way in

The Game Center's exit to 14 wants flag 5, a Scooby Snack eaten there. A
new player has one snack. Without it, the exit gives a snack line and the
room stays (WP-158). With it, 72 plays the first time (flag 6), then 73.

The engine at the pin already runs every op, picture and rule named here,
as the pre-flight's F7 lists. What it lacks is the two table rows, and a
warning for two kinds of bad data.

## Scope

### In scope

**A. The format and the probe (this repo, one PR).**

1. `docs/formats/mmfw-scripts.md`:
   - a section *The Pyramid Center and the Souvenir shop*: the three rooms,
     the exits, the entrances, the flashlight, the same scene opened again,
     and the ways in and out, with hex from *Jinx*;
   - tag 16 in a built room, on the idle timer's section;
   - flag 76, set by 308 as well as by 851, where the page lists what
     sets the suspects' flags;
   - the two records no room names (642, 647);
   - the Unknowns updated.
2. `tools/Get-MmfwScript.ps1` checks:
   - each clickable's click labels, 2 to its count + 1, are labels its
     animation has;
   - each statement's tag 3 value is the ID of a picture or an animation the
     statement's room places.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **Scenes 14 and 13** built through the room scene: `0x10`; and `0x08` or
   `0x0C` by flag 86. The Game Center's exit to 14 now opens it.
4. **Two warnings**, as a room loads, each naming the room and the object:
   - a clickable whose animation hasn't one of its click labels;
   - a statement that waits for a click on a picture or animation the room
     hasn't.
5. **The exit to 15**: its sequence, then a warning naming the scene, and
   the main menu with the player signed in and saved. This is the rule Jeff
   chose for unbuilt exits in WP-158, WP-167, WP-168 and WP-169.
6. **Checks.** At `graphics` level 3, a new scripted pass, after the
   Pizzeria's, in a scratch save folder:
   - a new player in the Game Center eats the snack, then takes the exit to
     14: 72, flag 6, room 648, 117, the music playing on;
   - each of the gang: their answer; the sand: labels 2, 3, 4, then 2;
   - an idle tick that draws a line and one that draws a sequence;
   - the exit to 13: 124, flag 23; room 563 by flag 86 clear, 308 and film
     17, flag 76, the shop's music;
   - Suspects and Clues: Joseph shown; back to 13 at rest, with no second
     film;
   - Joseph and each of the gang: their answer; the three clickables; a
     click on the counter does nothing;
   - the first timeout: Scooby's `Mummy.MMA` 453; a later one draws;
   - the exit to 14: 313, flag 39, then one of 119 to 121; the exit to 13
     again: 125 or 126, then 310 or 311;
   - the flashlight with an item in hand: the wrong-item answer, and it
     stays;
   - the flashlight: 317, film 18, flag 86, scene 13 from scene 13, room 574
     with no entrance, 307, item 4 in the toolbar, flag 40 back to 0, Joseph
     and picture 4 gone;
   - the exit to 14: 314; the shop once more: 312, and no second flashlight;
   - 14 to 12: 123, and the Game Center's entrance from 14 (57 to 59);
   - 14 to 15: 128, flag 22, then the main menu;
   - the save read back.

   Each line names the click, the sequence, the films and the screen's MD5.
   Every player is deleted.

### Out of scope

- The Pyramid Entrance (15), which has a class of its own, and every other
  room.
- What the flashlight does in scene 35.
- Any change to Gen 1 code paths.

## Decisions

Decided by Jeff on 2026-12-22, and logged in
[DECISIONS.md](../ai/DECISIONS.md).

- **D1. Which room.**
  - **(a), taken (recommended): the Pyramid Center and the Souvenir shop**,
    scenes 14 and 13, in one packet. The shop's one exit is the Pyramid
    Center, so the pair closes a loop.
  - *Not taken: (b)* the Sphinx Front (34), *(c)* the Rug Booth (22), *(d)*
    the Redemption Game (26).
  - The question said the pyramid's door returns to the main menu for now.

## Dependencies

- *Jinx*'s data and `Scooby.exe` (gitignored, on hand; the CI copy in
  `C:\terraglyph-ci\games\jinx`).
- Ghidra (headless), for Step 1's details.
- A fork worktree from `tools/New-ForkWorktree.ps1` based on `scooby-engine`
  at `a537bac67d` (WP-169) or later.
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-scripts.md` maps §Scope 1, each with an address and hex.
2. `Get-MmfwScript.ps1` checks §Scope 2 in *Jinx* with 0 faults, Activity
   Challenge and *Case File #1* are as before, and it fails on two damaged
   copies.
3. The engine builds scene 14, and picks scene 13's room by flag 86, also
   when scene 13 opens itself.
4. The scripted pass, as §Scope 6 lists. It is shown to fail with the shop
   always built from `0x08`.
5. On each damaged copy the engine warns, naming the object, and carries on
   with no crash.
6. Jeff, at a normal launch, as a new player:
   - in the Game Center, the snack box in the toolbar, then Scooby or
     Shaggy: the snack is eaten;
   - the exit to the Pyramid Center: the gang stand before the pyramid and a
     market stall, at sunset, and the Game Center's music plays on;
   - each of the gang answers a click, and the sand at the lower left moves;
   - the stall: a film plays, then Joseph stands behind the shop's counter,
     with the shop's music; Joseph and the gang answer, and the small
     pyramids and the bottles on the shelves, and the plant on the ground,
     move;
   - Suspects and Clues shows Joseph;
   - the blue flashlight on the counter: a film plays, then the shop is back
     without Joseph, and the flashlight is in the toolbar;
   - the bottom of the picture goes back to the Pyramid Center; in the shop
     again, Joseph and the counter's flashlight are still gone;
   - the pyramid's door, at the right: a line, then the main menu, signed
     in.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
8. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. *Jinx* keeps its 67,854 baseline lines unchanged,
   gains the new ones, and Jeff accepts it with an accept run.

## Deliverables

- Fork PR on `scooby-engine`: scenes 14 and 13, the two warnings and the
  pass.
- Docs PR: `mmfw-scripts.md` and the probe, then this WP's Result,
  WORK_INDEX and EC-044.

## Result

Executed 2026-12-22 to 2026-12-28 per
[EC-044](../execution-checklists/EC-044-jinx-pyramid-center-shop.md), whose
step outcomes carry the full evidence. Seven of the eight criteria are met.
Criterion 6 is met but for six steps that Jeff's launch didn't take, named
below. Fork PR [barefootbetters/scummvm#186](https://github.com/barefootbetters/scummvm/pull/186)
(`7142505692`, off `a537bac67d`) merged as `cebb1bb221`; docs PR
[barefootbetters/terraglyph-engine#482](https://github.com/barefootbetters/terraglyph-engine/pull/482)
merged as `5f285ae`. The merge's gate run on
`scooby-engine`, 52344423264, passed and saved the new baseline: *Jinx* as
accepted, 73,081 lines, and Gen 1 with WP-162's added lines.

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Format page | Met | [mmfw-scripts](../formats/mmfw-scripts.md#the-pyramid-center-and-the-souvenir-shop): `0x402AD1` and `0x403A67`, the three rooms, exits, entrances, the flashlight, the shop opening itself, tag 16 in a built room, what sets flag 76, the two records no room names, and hex from `Mummy.mms` |
| 2 | Probe | Met | `Get-MmfwScript.ps1`: 3 archives, exit 0, 0 faults; every CSV byte for byte as `main`'s probe writes it. The damaged copies exit 1: `bad-count` fails 560 (nine click labels, and `SSclickPlant` has no label 5), `bad-click` fails 553 (tag 3 waits for ID 44, which room 563 hasn't) |
| 3 | The rooms, and the shop by flag 86 | Met | The pass, the driven loop and Jeff's log: `flag 86 is 0: object 564`, then, scene 13 from scene 13, `flag 86 is 1: object 575` |
| 4 | The scripted pass | Met | `pyramid center pass: closed, 53 clicks, 0 failed`, in §Scope 6's order; every run identical. With the shop always from `0x08`: 6 failed |
| 5 | Damaged copies | Met | `bad-count`: the load warns naming 560 and `SSclickPlant`. `bad-click`: it warns naming 553 and ID 44. Both reach `self-test done`, exit 0 |
| 6 | Jeff's launch | Met in part | Below |
| 7 | Grep, build, scope | Met | The grep finds nothing. TerraGlyph-only build: 0 errors, 0 warnings. 4 files, all in `engines/terraglyph/` |
| 8 | Self-test | Met | Accept run 52212382828 passed on all three titles, and the push check, run 51264039271, passed on the same commit when the workflow's rerun-push-check job started it again. Showdown (182,367 lines) and Phantom (199,368): identical to `a537bac67d`'s baseline. *Jinx*: none of its 67,854 baseline lines changes, and 5,227 are added (73,081) |

**Jeff's launch.** Jeff, 2026-12-28, with screenshots of the Pyramid Center
and of the shop with Joseph: "looks good, I quit the game, check the log".
The log keeps one session, 08:20 to 08:26, a new player. The exit to the
Pyramid Center was tried before the snack, and it answered with a Scooby
Snack line and stayed shut. Then the snack to Scooby, and the exit again:
the Pyramid Center, with the Game Center's music playing on. The stall: film
17, skipped with Escape after 13.9 of its 28.3 seconds, then the shop with
Joseph and its own music. The small pyramids. The flashlight: film 18 in its
length (374 frames, 31,042 ms, 0 ms waiting for its sound), then the shop
without Joseph, the toolbar open with the flashlight. The bottles twice,
labels 2 and 3. The bottom of the picture, back to the Pyramid Center. The
pyramid's door: Velma's line, then the main menu, signed in.

Not tried at that launch: a click on any of the gang, on the sand, on Joseph
or on the plant; Suspects and Clues; and the shop a second time. The pass
covers all six, and so, but for the gang's answers, does the loop driven
before the launch in the real window by a temporary build, not committed,
that clicked for itself (EC-044 Step 3).

An earlier launch, 2026-12-27, went to the Town and the Pizzeria and never
reached these scenes, so it isn't counted.

**WP-162 merged meanwhile.** Fork
[barefootbetters/scummvm#174](https://github.com/barefootbetters/scummvm/pull/174),
Gen 1 only, merged on 2026-12-23 and edits `terraglyph.cpp` and `.h` too. It
merged with this change without a conflict. That merge, built and
self-tested locally before #186 merged, changed no accepted line but the
build banner.

**Found at execution.**

- Sequence 844 also sets flag 76 with no clue, beside 308; and 317 is the
  only sequence that names flag 86.
- The game sorts its sprites before a draw (`0x4103E0`) with a stable merge
  sort (`0x42B400`), so two on one layer keep their order. In these rooms no
  two on one layer ever share a pixel.

**Not checked:** the scenes side by side with the original game.

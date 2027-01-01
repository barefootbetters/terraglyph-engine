---
layout: default
title: "WP-172: Jinx's Pyramid Interior (Gen 2)"
---

# WP-172: *Jinx*'s Pyramid Interior (Gen 2)

**Status:** ✅ Done 2026-12-31 ([§Result](#result)). Fork PR [barefootbetters/scummvm#212](https://github.com/barefootbetters/scummvm/pull/212) merged as `76dad17df8`; docs #490 as `6f4501a`. Drafted 2026-12-30; D1 [decided](#decisions) the same day. Pre-flight [READY](../reference/pre-flight-WP-172-2026-12-30.md).
**Phase:** 3 (Gen 2)
**Depends on:** WP-171 ✅ (the Pyramid Entrance, whose doorway leads here; `snack_give`), WP-170 ✅ (a scene that opens itself again), WP-167 ✅ (the room scene for `GenericScene`, a room picked by flag 78, the Servants Chamber), WP-161 ✅ (films), WP-157 ✅, WP-158 ✅ and WP-159 ✅ (rooms, clicks, the idle timer, the toolbar)
**Unblocks:** the King's Chamber (20) and the chase (17); the Servants Chamber (18) in normal play
**Companion EC:** [EC-046](../execution-checklists/EC-046-jinx-pyramid-interior.md)
**Pre-flight:** Yes. The packet corrects a locked fact in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*.
**Estimated effort:** One session, about 60 minutes of its own time, then Jeff's launch, accept run and merges. The basis is WP-170's and WP-171's estimate, also 60: two rooms with no rule of their own, and one correction to how every room is drawn. Each gate run is about 10 minutes.

---

## Goal

Scene 16, the Pyramid Interior, plays as the game's.

- The Pyramid Entrance's open doorway leads to it. The first arrival plays a
  film.
- The hall is dark until the player holds the jade ushabti from the Game
  Center. With it, the torch burns and lights the hall.
- A click on the torch plays the film in which Daphne disappears. The hall
  comes back dark, with the other four, and they won't leave without
  Daphne.
- The door on the left leads to the Servants Chamber, which until now only the
  console could open. The door on the right, the King's Chamber, plays its
  sequence, then the main menu, as scene 20 isn't built.

## Background

**What drafting found (2026-12-30).** Traced in *Jinx*'s `Scooby.exe` (its
machine code, and Ghidra headless) and read from `Mummy.mms` with a scratch
reader.

### The scene and its two rooms

Case `0x4029EC` reads flag 78, Daphne lost. Clear, it builds the application's
`0x18`, `thePyramidInteriorSceneWithDaphne` (706, room 705); set, `0x1C`,
`thePyramidInteriorSceneWithoutDaphne` (678, room 677). Both go to `0x44DF40`,
so scene 16 is a plain `GenericScene` with no rule of its own.

| What | With Daphne (705) | Without (677) |
|---|---|---|
| Background, music | `Mummy.MMP` 27 `BKGD_PyramidIntHallOff.pict`; `Mummy.MMA` 1147 `InnerChambers.aif`, the Servants Chamber's own | the same |
| Gang | Daphne (3) at (299, 217) layer 701, Fred (2) (175, 214) 801, Scooby (1) (324, 246) 901, Shaggy (4) (429, 199) 601, Velma (5) (245, 254) 1001 | Fred 701, Scooby 801, Shaggy 601, Velma 901, at the same places |
| Clickable | ID 0 `PIclickFan`, layer 201, labels 2 to 4: a beetle comes out of the fan-shaped carving | ID 0 `PIclickFanDark`, the same |
| Picture | 22 `BKGD_PyramidIntHallOn.pict`, 640 × 480 at (0, 0), **layer 1**: the lit hall | none |
| Animation | 29 `PItorch`, layer 100, cursor 159 | none |
| Exits | 15, (0, 300)–(200, 480); 20, (500, 118)–(617, 321); 18, (34, 117)–(151, 322) | the same |
| First-time entrances | from 15, flag 27; from 17, flag 26 | none |
| Entrances | from 15, 184 then 185; from 17, 194; from 18, 201; from 20, 202 | from 18, 201; from 20, 202 |
| Exit sequences | to 18: 197 (flag 30), then 198; to 20: 199 (flag 29), then 200; to 15: 203 | to 18: 190 (flag 32), then 191; to 20: 192 (flag 31), then 193; to 15: none |
| Logic | 701: a click on the torch, 186 | 673: a click on the exit to 15, 188, and the room stays |
| Startup | 699: item 7 **not** held, 204 | none |
| Idle timer | lines 406; sequences 695 (195, 196) and 435 | sequences 672 (187 to 189), no lines |

### The torch and the ushabti

Startup statement 699 is named `thePIStartUpIfHaveStatueLogic`, but its tag is
7, and `0x437550` fails tag 7 when the item **is** held. So sequence 204, which
hides the torch and the lit hall, runs when the player hasn't got item 7, the
jade ushabti. The Game Center gives it (sequence 64). Nothing takes it but the
King's Chamber (730).

A click on the torch plays 186: flag 78 ← 1; the torch hidden; the music off;
film `Mummy_01.MMF` 11 (146 frames, 12,118 ms); the music on; op 9 to scene 16
from scene 16. Scene 16 opens again as room 677. The first arrival's film, 12,
is 264 frames, 21,912 ms.

### The background's layer is 0, not 100

`docs/formats/mmfw-scripts.md` and the engine put a scene's background at layer
100. The game puts it at **0**. `0x431890` takes a cursor and a layer, and the
100 is the cursor: the room's call (`0x435675`) passes `0x64` for the cursor and
0 for the layer. Nine of the ten calls that draw a background do the same; the
tenth takes its layer from a record.

It hasn't mattered, because no scene built so far has anything under layer 100.
Here it does: the lit hall is on layer 1, so the engine would hide it behind the
dark one, and draw the torch's flame in a bright square on a dark wall.

### Once Daphne is lost

Flag 78 is cleared only by the chase (scene 17, sequence 206), which the King's
Chamber leads to. Neither is built. So for now a player who clicks the torch
stays in the pyramid's inner rooms: the way out is refused, the Servants Chamber
leads back here, and the King's Chamber gives the main menu. The save is the
game's own, and plays on once those scenes are built.

## Scope

### In scope

**A. The format and the probe (this repo, one PR).**

1. `docs/formats/mmfw-scripts.md`:
   - a section *The Pyramid Interior*: the case, the two rooms, the torch and
     the ushabti, Daphne's disappearance, and the ways in and out, with hex
     from *Jinx*;
   - **the correction**: the background's layer is 0 and its cursor 100, at
     each place the page says layer 100 for a background (the `SoundScene`,
     `SuspectsAndCluesScene` and room tables);
   - flags 26, 27, 29 to 32 and 78, and item 7: what sets and reads each.
2. `tools/Get-MmfwScript.ps1` checks:
   - each scene in a room's first-time entrances (tag 21) is one its entrances
     (tag 4) list;
   - each op 9's scene, and each exit's, is one the switch at `0x403D30` has a
     case for: 0 to 29, 31 to 38, 50 and 51.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **Scene 16** built through the room scene: `0x18` or `0x1C` by flag 78. The
   Pyramid Entrance's open doorway and the Servants Chamber's exit now open it.
4. **The background at layer 0**, in every room, and in the console's text and
   the comments that say 100.
5. **Two warnings**, as a room loads, each naming the room and the object: the
   two faults of §Scope 2.
6. **The exit to 20**: its sequence, then a warning naming the scene, and the
   main menu with the player signed in and saved, as every unbuilt exit does
   since WP-158.
7. **Checks.** At `graphics` level 3, a new scripted pass, after the Pyramid
   Entrance's, in a scratch save folder:
   - a new player without the ushabti, from 15: 184 and film 12, flag 27; the
     torch and the lit hall hidden, and a click where the torch would be does
     nothing;
   - each of the gang: their answer; the carving: labels 2, 3, 4, 2;
   - an idle tick that draws a line and one that draws a sequence;
   - the exit to 15, 203, then the Pyramid Entrance's 180; back in by 185;
   - the exit to 18, 197 and flag 30: the Servants Chamber with Daphne, by its
     entrance from 16; its exit to 16, then 201;
   - the exit to 20, 199 and flag 29, then the main menu;
   - item 7 given, and the room again: the torch and the lit hall shown, and
     the frame's pixels above the gang are picture 28's, not 27's;
   - the torch: 186, flag 78, film 11, then scene 16 from scene 16: room 677,
     with four avatars and no entrance;
   - the carving; an idle tick, one of 187 to 189;
   - the exit to 15: 188, and the room stays;
   - the exit to 18, 190 and flag 32: the Servants Chamber without Daphne;
     back in by 201; again, 191;
   - the exit to 20, 192 and flag 31, then the main menu; in again from 20 by
     202;
   - the save read back: item 7, flags 27, 29 to 32 and 78, the mark for 16.

   Each line names the click, the sequence, the films and the screen's MD5.
   Every player is deleted.

### Out of scope

- The King's Chamber (20) and its own class, `0x44E020`; the chase (17), and so
  the entrance from it, 194.
- Every other room.
- Any change to Gen 1 code paths.

## Decisions

- **D1. Which room.** Decided 2026-12-30, by Jeff merging this draft (#489);
  logged in [DECISIONS.md](../ai/DECISIONS.md).
  - **(a), taken: the Pyramid Interior**, scene 16, behind the doorway
    WP-171 opened. It also puts the Servants Chamber in normal play.
  - *(b)* the Pyramid Interior and the King's Chamber (20) together. The King's
    Chamber has a class of its own that nobody has read yet.
  - *(c)* the Sphinx Front (34), the Game Center's last exit.
  - *(d)* the Rug Booth (22), off the Town.

The background's layer isn't a choice: the engine follows the game.

## Dependencies

- *Jinx*'s data and `Scooby.exe` (gitignored, on hand; the CI copy in
  `C:\terraglyph-ci\games\jinx`).
- A fork worktree from `tools/New-ForkWorktree.ps1` based on `scooby-engine`
  at `1d078e9d13` (WP-171) or later.
- The self-hosted runner, for the gate. It must be on within a day of the
  push, or GitHub cancels the queued check.

## Exit criteria

1. `mmfw-scripts.md` maps §Scope 1, each with an address and hex, and nowhere
   says a background is at layer 100.
2. `Get-MmfwScript.ps1` checks §Scope 2 in *Jinx* with 0 faults, Activity
   Challenge and *Case File #1* are as before, and it fails on two damaged
   copies.
3. The engine builds scene 16 by flag 78, and draws a room's background under
   everything else.
4. The scripted pass, as §Scope 7 lists. It is shown to fail with the
   background back at layer 100.
5. On each damaged copy the engine warns, naming the object, and carries on
   with no crash.
6. Jeff, at a normal launch, as a new player at **Spooky**:
   - in the **Game Center**: the small green statue left of Scooby: Fred says a
     line and takes it; the snack box, then Scooby; the pyramid at the top
     middle;
   - in the **Pyramid Center**: the pyramid's door at the right;
   - at the **Pyramid Entrance**: the stone doorway (two films); the debug
     console, `snack_give 2`; a snack to Scooby and one to Shaggy; the doorway
     again;
   - in the **Pyramid Interior**: a film, then the hall lit by a burning torch.
     A click on the fan-shaped carving between Daphne and Shaggy brings out a
     beetle;
   - still there, the door on the **left**: the Servants Chamber. Its door
     brings the lit hall back;
   - still there, the **torch**: a film, then the dark hall without Daphne;
   - still there, the ground at the **lower left**: they won't leave;
   - still there, the door on the **right**: a line or two, then the main menu,
     signed in.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
8. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. *Jinx* changes only the pre-flight's three lines of its
   79,360 baseline lines, gains the new ones, and Jeff accepts it with an
   accept run.

## Deliverables

- Fork PR on `scooby-engine`: scene 16, the background's layer, the two
  warnings and the pass.
- Docs PR: `mmfw-scripts.md` and the probe, then this WP's Result,
  WORK_INDEX and EC-046.

## Result

Executed 2026-12-30 to 2026-12-31 per
[EC-046](../execution-checklists/EC-046-jinx-pyramid-interior.md), whose step
outcomes carry the full evidence. Six of the eight criteria are met.
Criterion 6 is met in part: Jeff's launch went through both halls, and what it
didn't try is named below. Criterion 8 is met but for its count: 27 *Jinx*
lines change, not three.
The merge's gate run on `scooby-engine`, 52997593733, passed and saved the new
baseline: *Jinx* as accepted, 83,817 lines, and Gen 1 byte for byte as before.

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Format page | Met | [mmfw-scripts](../formats/mmfw-scripts.md#the-pyramid-interior): both rooms, the torch, Daphne and flag 78, the ways in and out, with addresses and hex from `Mummy.mms`. Nowhere is a background at layer 100 |
| 2 | Probe | Met | `Get-MmfwScript.ps1`: 3 archives, exit 0, 0 faults; all 39 CSVs byte for byte as before. The damaged copies exit 1: `bad-arrival` fails 704 (scene 14, which no entrance is from), `bad-scene` fails 689 (step 6, scene 52, which has no case) |
| 3 | The scene, and the layer | Met | The pass, both driven loops and Jeff's log: object 705 with flag 78 clear, 677 with it set. In the lit hall, above the gang and clear of the torch, every pixel is the lit picture's (69,824, and 36 the same in both) |
| 4 | The scripted pass | Met | `pyramid interior pass: closed, 26 clicks, 0 failed`. With the background at layer 100: 1 failed |
| 5 | Damaged copies | Met | `bad-arrival`: the load warns naming 704, and the pass fails 4. `bad-scene`: it warns naming 689, and the pass fails 1. Both reach `self-test done`, exit 0 |
| 6 | Jeff's launch | Met in part | Below |
| 7 | Grep, build, scope | Met | The grep finds nothing. TerraGlyph-only build: 0 errors, 0 warnings in `engines/terraglyph/`. 6 files, all in it |
| 8 | Self-test | Met, but 27 lines | Accept run 52992809166 passed on all three titles, and the push check, 52988178482, passed on the same commit when that run started it again. Showdown (195,412 lines) and Phantom (200,226) are identical to `1d078e9d13`'s baseline. *Jinx*: 27 of its 79,360 baseline lines change and 4,484 are added (83,817). Three are F9's. The other 24 are pictures of the jade ushabti's sparkle, no longer loaded once it is hidden. Jeff was told of the 27 and said to start the accept run |

**Jeff's launch**, 2026-12-31, read from its log, 07:06 to 07:32: a new
player at Spooky.

- The Game Center: the ushabti, a snack to Scooby, the pyramid. The Pyramid
  Center, and its door.
- The Pyramid Entrance: `snack_give 2`; the doorway, films 7 (5,063 ms) and 10
  (9,296 ms); two snacks, both to Scooby; the doorway again.
- The Pyramid Interior: film 12 (21,912 ms), then the torch two seconds later:
  film 11 (12,118 ms), each film with 0 ms waiting for its sound. Then the
  hall without Daphne.
- The left door, the Servants Chamber without her, the Diary there, and back.
  The right door, 192, and the main menu, signed in. Quit.

During the torch's film Jeff reported: "Daphne disappeared and then video cut
out, but sound still works." The self-test's *Showdown* window had opened over
the game; the log has the film ending and the hall opening. Asked later about
the steps left in the dark hall, Jeff said "All as listed".

Not in the log: a click on the carving, in either hall; the ground at the
lower left; the left door while the hall was lit. The two driven loops cover
all three, and the pass covers all but the lit hall's carving and left door.

**Not checked:** the scene side by side with the original game.

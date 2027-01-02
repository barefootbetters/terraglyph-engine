---
layout: default
title: "WP-174: Jinx's King's Chamber and chase (Gen 2)"
---

# WP-174: *Jinx*'s King's Chamber and chase (Gen 2)

**Status:** ✅ Done 2027-01-02 ([§Result](#result)). Fork PR [barefootbetters/scummvm#234](https://github.com/barefootbetters/scummvm/pull/234) merged as `21c63202cb`; docs #495 as `74462cf`. Drafted 2027-01-01; D1 [decided by Jeff](#decisions) the same day. Pre-flight [READY](../reference/pre-flight-WP-174-2027-01-01.md).
**Phase:** 3 (Gen 2)
**Depends on:** WP-172 ✅ (the Pyramid Interior, which leads here; a room's background at layer 0), WP-169 ✅ (an item used on an avatar, `item_give`), WP-167 ✅ (the room scene for `GenericScene`, a room picked by flag 78), WP-161 ✅ (films), WP-160 ✅ (Suspects and Clues, op 11), WP-157 ✅, WP-158 ✅ and WP-159 ✅ (rooms, clicks, the idle timer, the toolbar)
**Unblocks:** leaving the pyramid once Daphne is lost; the scarab's left half, which opens the Pizzeria with the Turnbuckles in normal play
**Companion EC:** [EC-047](../execution-checklists/EC-047-jinx-kings-chamber-chase.md)
**Pre-flight:** Yes. The packet adds to `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*.
**Estimated effort:** One session, about 75 minutes of its own time, then Jeff's launch, accept run and merges. The basis is WP-172's estimate of 60, plus one class with rules of its own and a second scene. Each gate run is about 10 minutes.

---

## Goal

Scenes 20 and 17, the King's Chamber and the chase, play as the game's, and
Daphne comes back.

- The Pyramid Interior's right door leads to the King's Chamber, with Daphne or
  without her.
- Without her, Helmut is there. Given the jade ushabti, he gives a clue, and
  Suspects and Clues opens.
- Back in the chamber, a film plays, Helmut is gone and the sarcophagus has
  moved off a hole in the floor.
- The hole leads to the chase: a film, the scarab's left half, and a click
  for the film that ends it. The Pyramid Interior opens with Daphne in it, and
  the player can leave.

## Background

**What drafting found (2027-01-01).** Traced in *Jinx*'s `Scooby.exe` (its
machine code, and Ghidra headless) and read from `Mummy.mms` with a scratch
reader.

### The scenes and their rooms

Case `0x402C88`, scene 20, reads flag 78, Daphne lost. Clear, it builds the
application's `0x24`, `theKingsChamberSceneDaphneNotLost` (763, room 762);
set, `0x28`, `theKingsChamberSceneDaphneLost` (746, room 745). Both go to
`0x44E020`, a class of its own. Case `0x402B3A`, scene 17, tests nothing: the
application's `0x20`, `thePyramidChaseScene` (714, room 713), to `0x44DF40`, a
plain `GenericScene`.

| What | Chamber, with Daphne (762) | Chamber, without (745) | The chase (713) |
|---|---|---|---|
| Background, music | `Mummy.MMP` 18 `BKGD_KingsChamber.PICT`; `Mummy.MMA` 1147 | the same | `Mummy.MMP` 14 `BKGD_ChaseStill.PICT`; `Mummy.MMA` 1141 |
| Avatars | Scooby (1) at (160, 232) layer 701, Shaggy (4) (160, 175) 501, Velma (5) (327, 225) 601 | the same, and Helmut (6) at (450, 180) layer 401, with seven answers | none |
| Clickables | ID 0 `KCclickBrick`, 3 labels; ID 1 `KCclickWeb`, 2 labels; layer 801 | the same | none |
| Pictures | 8 `BKGD_KingsChamberMask.PICT`, the sarcophagus, at (182, 166), layer 301 | 8, and 9 `KCsarcophagusMaskMoved.PICT`, moved, at (100, 142), layer 100 | none |
| Exits | 16, (20, 380)–(640, 480) | 16, the same; 17, (192, 213)–(424, 321), both layer 201 | 16, the whole screen |
| Entrances | from 16: 78 the first time (flag 17), then 79 | from 16: 84 the first time (flag 16) | from 20: 205 |
| Exit sequences | 82, 83 | to 16: 92, 93, 94; to 17: 97 | 206 |
| Logic | none | 736 to 739, below | none |
| Idle timer | lines 403; sequences 80, 81, 378, 379 | sequences 741: 88, 89, then 90 and 91 four times | nothing: no avatars |

Fred isn't in either chamber.

### The King's Chamber's own rules

`0x44E020` is a `GenericScene`'s constructor with one block added. Its vtable
and its normal state's are `GenericScene`'s, slot for slot, so clicks, snacks
and items work as in any room. Before the arrival:

1. **With Daphne** (flag 78 clear): nothing added.
2. **Without her, flag 12 clear** (Helmut hasn't the ushabti): picture 9, the
   moved sarcophagus, is hidden. Then the arrival (`0x437230`).
3. **Without her, flag 12 set:** picture 8 is hidden, so 9 and the hole show;
   avatar 6, Helmut, is removed; and tag 17's idle list is cut to its first
   two, 88 and 89. Then:
   - **flag 13 clear:** flag 13 ← 1, and sequence 96 (film 6) plays in the
     arrival's place. No pool, entrance or startup is asked;
   - **flag 13 set:** the arrival.

The sarcophagus is why the exit to 17 can't be clicked at first: picture 8 is
at layer 301, opaque over the exit's whole rectangle at 201.

### Helmut and the ushabti

Statement 736: the item state, item 7, avatar 6: sequence 95. It takes the
ushabti; flags 73, 12 and 14 ← 1; the next clue (op 11); film
`Mummy_01.MMF` 5; op 9 to scene 10, Suspects and Clues. That scene goes back to
20, where rule 3 plays film 6.

On a later arrival from 16, the pool (740) picks by flags 16, 12 and 14: 737,
not given yet, 85; 738, given, 86. The third, 739 (87), wants flag 12 set and 14
clear. Only 95 sets either flag, and it sets both; only 87 clears 14. So 739
can't hold in play.

### The chase

97 is film 2, then scene 17. Its entrance, 205, is film 0 (48,140 ms) and item
0, the scarab's left half. The still waits for a click anywhere: 206, flag 78 ←
0, film 1 (14,539 ms), then scene 16. There, room 705 plays 194, seven lines,
the first time (flag 26).

The ushabti is gone by then, so the hall is dark and the torch hidden: Daphne
can't be lost twice.

## Scope

### In scope

**A. The format and the probe (this repo, one PR).**

1. `docs/formats/mmfw-scripts.md`:
   - a section *The King's Chamber and the chase*: the cases, the three rooms,
     the constructor's rules, Helmut, the clue and the chase, with hex from
     *Jinx*;
   - the table of rooms with a class of their own: scene 20's row, and its
     entry under Unknowns;
   - flags 12 to 14, 16, 17, 26, 73 and 78: what sets and reads each;
   - *The ways in and out of the Pyramid Interior*: both are built.
2. `tools/Get-MmfwScript.ps1` checks:
   - a statement's tag 2 value is an avatar placed in each room whose pools
     hold it;
   - the room of the application's `0x28` has what `0x44E020` asks it for by
     number: still pictures 8 and 9, avatar 6, and sequence 96 in its sets.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **Scene 20** through the room scene: `0x24` or `0x28` by flag 78, with the
   constructor's rules.
4. **Scene 17** through the room scene: `0x20`.
5. **Two warnings**, as a room loads, each naming the room and the object: the
   two faults of §Scope 2. A picture, avatar or sequence the room lacks is
   skipped.
6. **Checks.** At `graphics` level 3, a new scripted pass, after the last one,
   in a scratch save folder:
   - with Daphne, from 16: 78 and film 4, flag 17; each of the three answers;
     the brick, labels 2, 3, 4, 2; the web, 2, 3, 2; the sarcophagus, nothing;
     an idle line and an idle sequence; the exit, 82 or 83; in again, 79;
   - without her, with the ushabti, from 16: 84 and film 3, flags 16 and 73;
     picture 9 hidden; Helmut's answers, all seven in turn; a click where the
     exit to 17 is lands on the sarcophagus; the exit to 16, one of 92 to 94;
     in again, 85;
   - the ushabti on Velma: the wrong item's line, and it is kept. On Helmut:
     95, item 7 gone, flags 12 and 14, the next clue's flag, film 5, scene 10;
   - Suspects and Clues, with the new clue, back to 20: film 6 and no
     entrance, flag 13; three avatars, picture 8 hidden and 9 shown; the idle
     list 88 and 89;
   - the exit to 16 and in again: 86;
   - the exit to 17: 97 and film 2. The chase: 205, film 0, item 0; an idle
     tick that does nothing; an item on the still, no line and no fault; a
     click, 206, flag 78 clear, film 1;
   - scene 16 from 17: room 705, 194, flag 26, the torch hidden; the exit to 15
     leaves;
   - the save read back: item 0, no item 7, flags 12 to 14, 16, 17, 26, 73 and
     78, the marks for 17 and 20.

   Each line names the click, the sequence, the films and the screen's MD5.
   Every player is deleted.

### Out of scope

- The finale and what the clues lead to.
- The Rug Booth (22), which the scarab's half changes.
- How Scooby's lines wait for his rest animation, a proposed follow-up of
  WP-173's.
- Every other room, and any change to Gen 1 code paths.

## Decisions

- **D1. Which room.** *Decided by Jeff, 2027-01-01:* the King's Chamber (20) and
  the chase (17) together, the recommended option. Not taken: the King's
  Chamber alone; the Sphinx Front (34); the Rug Booth (22). Logged in
  [DECISIONS.md](../ai/DECISIONS.md).

Nothing else is a choice: the engine follows the game.

## Dependencies

- *Jinx*'s data and `Scooby.exe` (gitignored, on hand; the CI copy in
  `C:\terraglyph-ci\games\jinx`).
- A fork worktree from `tools/New-ForkWorktree.ps1` based on `scooby-engine`
  at `4331b305a6` (WP-173) or later.
- The self-hosted runner, for the gate. It opens game windows while it runs, so
  Jeff's launch comes before the push.

## Exit criteria

1. `mmfw-scripts.md` maps §Scope 1, each fact with an address and hex.
2. `Get-MmfwScript.ps1` checks §Scope 2 in *Jinx* with 0 faults, Activity
   Challenge and *Case File #1* are as before, and it fails on two damaged
   copies.
3. The engine builds scenes 20 and 17, and the chamber in each of its four
   states: with Daphne; Helmut there; film 6; Helmut gone.
4. The scripted pass, as §Scope 6 lists. It is shown to fail with the
   constructor's rules left out.
5. On each damaged copy the engine warns, naming the object, and carries on
   with no crash.
6. Jeff, at a normal launch, signed in as the WP-172 test player, who has lost
   Daphne and holds the ushabti (or, without that save, a new player taken
   through WP-172's steps to the torch):
   - in the **Game Center**: the pyramid at the top middle; in the **Pyramid
     Center**: the pyramid's door at the right; at the **Pyramid Entrance**: the
     stone doorway;
   - in the **Pyramid Interior**, dark: the door on the **right**;
   - in the **King's Chamber**: a film of almost a minute, then Helmut at the
     right, in front of a closed sarcophagus. A click on Helmut: an answer. The
     loose brick at the upper left, and the web beside it;
   - still there: open the toolbar, pick up the green statue, click **Helmut**.
     A film, then **Suspects and Clues** with a new clue;
   - go back: a film, then the **King's Chamber** without Helmut, the
     sarcophagus moved off a hole;
   - still there, the **hole**, between Scooby and Velma: two films, then a
     still of Shaggy and Scooby;
   - on the **still**, a click anywhere: a film, then the **Pyramid Interior**
     with Daphne, and the gang talks;
   - still there, the ground at the **lower left**: the **Pyramid Entrance**.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
8. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. *Jinx* changes only the pre-flight's three lines of its
   85,142 baseline lines, gains the new ones, and Jeff accepts it with an
   accept run.

## Deliverables

- Fork PR on `scooby-engine`: scenes 20 and 17, the chamber's rules, the two
  warnings and the pass.
- Docs PR: `mmfw-scripts.md` and the probe, then this WP's Result,
  WORK_INDEX and EC-047.

## Result

Executed 2027-01-01 to 2027-01-02 per
[EC-047](../execution-checklists/EC-047-jinx-kings-chamber-chase.md), whose
step outcomes carry the full evidence. Seven of the eight criteria are met.
Criterion 6 is met in part: Jeff's launch went through both scenes, but its
save resumed in the Pyramid Interior, so the walk there from the Game Center
wasn't part of it.
The merge's gate run on `scooby-engine`, 53355059436, passed and saved the new
baseline.

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Format page | Met | [mmfw-scripts](../formats/mmfw-scripts.md#the-kings-chamber-and-the-chase): both cases, the three rooms, the constructor's rules, Helmut, the clue, the chase and the flags, with addresses and hex. A script compared 27 hex runs with `Mummy.mms`: all match |
| 2 | Probe | Met | `Get-MmfwScript.ps1`: 3 archives, exit 0, 0 faults; all 39 CSVs as before. The damaged copies exit 1: `bad-picture` fails 743 (no picture 9), `bad-helmut` fails 736 (avatar 2, whom the room doesn't place). Its tests for avatar 6 and sequence 96 have no damaged copy of their own |
| 3 | The scenes, and four states | Met | The pass and the driven loop: room 762 with flag 78 clear; 745 with Helmut there, with film 6, and with Helmut gone; 713. Jeff's log has the last three of the chamber's, and the chase |
| 4 | The scripted pass | Met | `kings chamber pass: closed, 34 clicks, 0 failed`. With the constructor's rules left out: 33 clicks, 18 failed |
| 5 | Damaged copies | Met | `bad-picture`: the load warns naming 743, and the pass fails 2. `bad-helmut`: it warns naming 736, and the pass fails 15. Both reach `self-test done`, exit 0 |
| 6 | Jeff's launch | Met in part | Below |
| 7 | Grep, build, scope | Met | The grep finds nothing. TerraGlyph-only build: 0 errors, 0 warnings in `engines/terraglyph/`. 4 files, all in it |
| 8 | Self-test | Met | Push check 53337096469: Showdown (195,412 lines) and Phantom (200,226) with no line changed, and *Jinx* failing only on the three lines that said scene 20 isn't built. It gains 3,620 (88,759). Jeff accepted the three; accept run 53346285298 passed with the same diff, and the push check, started again, passed |

**Jeff's launch**, 2027-01-02, read from its log, 05:52 to 08:13: the WP-172
test player, without Daphne and with the ushabti.

- Signed in, the player was back in the Pyramid Interior, where the save was
  made. The door on the right.
- The King's Chamber: film 3 (56,027 ms), Helmut there. Out to 16, the Servants
  Chamber and back, twice, and in by 85 each time. The web answered three
  clicks and the brick two. Helmut answered.
- The ushabti to Helmut: film 5 (10,126 ms), then Suspects and Clues with the
  hat feather clue. Back: film 6 (32,702 ms), Helmut gone.
- The hole: film 2 (19,007 ms), and the chase, film 0 (48,140 ms). The still
  waited 20 minutes for its click. Film 1 (14,539 ms), then the Pyramid
  Interior with Daphne, and the seven lines.
- After nearly two hours there, the ground at the lower left: the Pyramid
  Entrance, the main menu, and Quit. The log closed normally, with no error,
  and each of the six films had 0 ms waiting for its sound.

Asked whether that launch looked and sounded right, Jeff said "Yes".

Not in the log: the Game Center, the Pyramid Center and the Pyramid Entrance's
doorway on the way in, which WP-170 to WP-172's launches cover; and the
chamber with Daphne, which the pass and the driven loop cover.

**Not checked:** the scenes side by side with the original game.

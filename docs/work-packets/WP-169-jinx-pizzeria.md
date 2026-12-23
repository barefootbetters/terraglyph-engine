---
layout: default
title: "WP-169: Jinx's Pizzeria (Gen 2)"
---

# WP-169: *Jinx*'s Pizzeria (Gen 2)

**Status:** ✅ Done 2026-12-22 ([§Result](#result)). Fork PR [barefootbetters/scummvm#173](https://github.com/barefootbetters/scummvm/pull/173) merged as `a537bac67d`; docs #478 as `81514b0`. Drafted 2026-12-20. D1 [decided](#decisions) 2026-12-20. Pre-flight [READY](../reference/pre-flight-WP-169-2026-12-20.md).
**Phase:** 3 (Gen 2)
**Depends on:** WP-168 ✅ (the Town, whose exit leads here), WP-167 ✅ (the room scene for `GenericScene`, `scene_go`, `item_give`), WP-157 to WP-160 ✅ (rooms, clicks, items, the idle timer, how a clue is given), WP-161 ✅ (films), WP-164 ✅ and WP-165 ✅ (the hit test and sprite blocking)
**Unblocks:** the Redemption Game (26) and the bottle game (25), the Pizzeria's two mini-games; the Rug Booth (22), which picks its room by the same rule
**Companion EC:** [EC-043](../execution-checklists/EC-043-jinx-pizzeria.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*.
**Estimated effort:** One session, about 70 minutes of its own time, then Jeff's launch, accept run and merges. The basis is WP-168's estimate: this has two rooms in place of one, but no new op and no chance rule. Each gate run is about 10 minutes.

---

## Goal

Scene 24, the Pizzeria, plays as the game's, and the player walks in from
the Town and back.

- A new player finds Scooby, Shaggy and Velma there. Once the player holds
  the scarab, or its left half, Bob and Edna Turnbuckles are there too.
- The napkin on the table can be picked up, and stays gone.
- Winning the bottle game gives a clue the next time the room opens (the
  game itself isn't built, so the scripted pass sets its result).
- The exits to the two mini-games play their sequences, then the main menu
  comes back with the player signed in.

## Background

**What drafting found (2026-12-20).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless) and read from `Mummy.mms` with a scratch reader.

### Why this room

The Pyramid Entrance lets no one into the pyramid until Scooby and Shaggy
have eaten 2, 3 or 4 snacks there, by level (slot 18). A new player has
one. Two scenes give more, and both are one step from the Town:

- the Redemption Game (26), behind the Pizzeria: 6 snacks a prize
  (`0x457CC0`), and the whole scarab;
- the Food Fight (19): one at a time (`0x44D450`).

Both stop at 99. `mmfw-scripts.md` names only the first.

### Which room

Scene 24's case (`0x402D69`) asks the player's items (`0x430EF0`) for 0,
then for 1: the scarab's left half and the whole scarab. Either held, it
builds the application's `0x44`, `thePizzeriaSceneWithTurnbuckles` (1011,
room 1010). Neither, `0x48`, `thePizzeriaSceneWithoutTurnbuckles` (1022,
room 1021). It asks once, as the scene opens.

The engine picks a room by a flag or by nothing. This rule is new, and
scene 22, the Rug Booth, has the same one with `0x34` and `0x38`.

### The two rooms

| What | With the Turnbuckles (1010) | Without (1021) |
|---|---|---|
| Background, music | `Mummy.MMP` 23 `BKGD_Pizzeria.pict`; `Mummy.MMA` 1151 `PizzaParlor.aif` | the same |
| Gang | Scooby (1) at (215, 296) layer 501, Shaggy (4) (402, 242) 601, Velma (5) (327, 272) 401 | the same |
| Others | Edna (11) at (376, 191) layer 301, Bob (10) (400, 195) 201 | none |
| Clickable | ID 0, `PZclickSaltPepper` (975), layer 901, two click labels | the same |
| Pictures | 6, the napkin, (520, 380) layer 1101; 11, the table's mask, (449, 350) 801; 12, the "Out of Order" sign, (498, 199) 201 | the same |
| Exits | 21, the Town; 25, the bottle game; 26, the Redemption Game | 21 and 26 |
| Entrances from 21 | 98 the first time (flag 19), then 100 or 101 | 99 the first time (flag 18), then 100 or 101 |
| Sets | 998 (17 sequences) and 445 (2 timeouts) | 1019 (12) and 445 |
| Idle timer | lines 404, sequences 440 (380, 381) | the same |
| Wrong item | 397: Velma, Shaggy, Scooby | the same |
| Logic, startup | 1001, 1005 | the same |

100 and 101 are different sequences in the two rooms. Neither room has a
first arrival (tag 6).

Bob's and Edna's animations have no label 3, 4 or 5, so a click on either
is always a line, never a fidget.

### The exits

| To | Region | Hint | First time (flag), then | What plays |
|---|---|---|---|---|
| 21, the Town | (574, 172)–(629, 356) | `HD.MMA` 423 | any of 108, 109 | the three go |
| 25, the bottle game | (324, 227)–(381, 282) | 398 | 103 (20), then 104 to 106 | 103: Velma, film `Mummy.MMF` 6 `PZmeetTurnbuckles`, then Bob and Edna talk |
| 26, the Redemption Game | (495, 203)–(561, 308) | 399 | any of 110 to 112 | a line or two, then the three go |

The first-time films of the entrances: 98 plays `Mummy.MMF` 5
(`PPfirstEntryWithTrnbuckles`), 99 film 4 (`PPfirstEntryNoTrnbuckles`).

### The logic

- **The napkin** (1000): a click on picture 6 with no item in hand plays
  113: Scooby, Shaggy and Velma each say a line, item 5 is given, 6 is
  hidden, flag 88 ← 1.
- **The clue** (999): on arrival with slot 21 at 1, 107 plays: slot 21 ← 2,
  flag 77 ← 1, the next clue (op 11), Edna's line, then Suspects and Clues
  (op 9 10). The bottle game sets slot 21 to 1 (`0x454ED0`). Only 998
  holds 107; the probe has noted since WP-158 that 1021's sets don't.
- **At the start** (1005), silently, each that holds:
  - flag 84 at 1: item 1, the scarab, is given and flag 84 ← 0 (116). The
    Redemption Game sets flag 84 with its scarab prize (`0x457CC0`);
  - flag 88 at 1: the napkin hidden (114);
  - flag 85 at 0: the "Out of Order" sign hidden (115). The Redemption Game's
    code sets flag 85 (`0x457E9D`). The sign covers that game's exit.

The room is picked before the startup pool runs. So a player who comes back
from the Redemption Game with the scarab gets it in the room without the
Turnbuckles, and meets them on the next visit.

### Two corrections to the format page

- **Four rooms have a class of their own.** The page says each room's case
  goes to `0x44DF40`. Scenes 15 (`0x4557A0`), 20 (`0x44E020`), 31
  (`0x44AC20`) and 33 (`0x45D1A0`) don't. In 15's, a snack eaten also takes
  one off slot 18 (`0x4558C0`), the snacks the pyramid still wants; in
  33's, one off slot 20 (`0x45D260`). None of them is built.
- **Snacks** come from the Food Fight too, as above.

## Scope

### In scope

**A. The format and the probe (this repo, one PR).**

1. `docs/formats/mmfw-scripts.md`:
   - the scene table: cases 20, 22, 24, 28 and 33, with what each tests, and
     each case's constructor; the statement about `0x44DF40` corrected;
   - what `0x430EF0` reads: the player's items;
   - where snacks come from;
   - a section *The Pizzeria*: the two rooms, the exits, the entrances, the
     logic and the ways in and out, with hex from *Jinx*;
   - the Unknowns updated.
2. `tools/Get-MmfwScript.ps1` checks:
   - each op 7's and op 8's item, and each statement's tag 1, 6 and 7
     value, is an `InventoryData`'s item;
   - each op 2's label is one its avatar's animation has, in every room
     whose sets hold the sequence.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **Scene 24** built through the room scene: `0x44` with item 0 or 1 held,
   `0x48` with neither. The rule is written so scene 22 needs only its own
   row. The Town's exit to 24 now opens it.
4. **Two warnings**, each naming the sequence and the step:
   - op 7 or 8 with an item the toolbar's data hasn't: nothing given or
     taken;
   - op 2 with a label the avatar's animation hasn't: the label still
     played, as the game does, which ends the animation.
5. **The exits** to 25 and 26: their sequences, then a warning naming the
   scene, and the main menu with the player signed in and saved. This is
   the rule Jeff chose for unbuilt exits in WP-158, WP-167 and WP-168.
6. **Checks.** At `graphics` level 3, a new scripted pass, after the Town's,
   in a scratch save folder:
   - a new player in the Town takes the exit to 24: the room without the
     Turnbuckles, 99 and film 4, flag 18, the music; the napkin shown, the
     sign hidden;
   - each of the three: their answer;
   - the salt and pepper: labels 2, 3, then 2;
   - an idle tick that draws a line and one that draws a sequence;
   - the napkin: 113, item 5 in the toolbar, picture 6 hidden, flag 88;
   - the exit to 21, then the Town's entrance from 24 (342);
   - 24 again: 100 or 101, and the napkin still gone;
   - the exit to 26: one of 110 to 112, then the main menu;
   - flag 84 set, as the scarab prize leaves it, then 24: still the room
     without the Turnbuckles, item 1 given, flag 84 back to 0;
   - 24 once more, with the scarab held: the room with the Turnbuckles, 98
     and film 5, flag 19; Bob and Edna each a line;
   - the exit to 25: 103 with film 6, flag 20, then the main menu;
   - slot 21 set to 1, as the bottle game leaves it, then 24 from 25: 107,
     the clue, Suspects and Clues, and back to 24 with no second clue;
   - flag 85 set, then 24: the sign shown, and a click on it takes no exit;
   - item 0 alone: the room with the Turnbuckles;
   - the save read back.

   Each line names the click, the sequence, the films and the screen's MD5.
   Every player is deleted.

### Out of scope

- The Redemption Game, the bottle game, the Food Fight and every other
  room, the Rug Booth included.
- The four rooms with a class of their own: only the format page's
  correction.
- Any change to Gen 1 code paths.

## Decisions

Decided by Jeff on 2026-12-20, and logged in
[DECISIONS.md](../ai/DECISIONS.md).

- **D1. Which room.**
  - **(a), taken (recommended): the Pizzeria**, scene 24: the way to the
    Redemption Game, the napkin, and the scarab rule.
  - *Not taken: (b)* the Pizzeria and the Rug Booth together, *(c)* the Rug
    Booth alone, *(d)* the Pyramid Center, which needs almost no engine
    work but leads only to the Pyramid Entrance, where a new player lacks
    the snacks.
  - The question said the Redemption Game is the only source of snacks.
    That was wrong: the Food Fight, the Town's fourth exit, gives them too.
    The whole scarab comes only from the Pizzeria's side.

## Dependencies

- *Jinx*'s data and `Scooby.exe` (gitignored, on hand; the CI copy in
  `C:\terraglyph-ci\games\jinx`).
- Ghidra (headless), for Step 1's details.
- A fork worktree from `tools/New-ForkWorktree.ps1` based on `scooby-engine`
  at `3844cccfd7` (WP-168) or later.
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-scripts.md` maps §Scope 1, each with an address and hex.
2. `Get-MmfwScript.ps1` checks §Scope 2 in *Jinx* with 0 faults, Activity
   Challenge and *Case File #1* are as before, and it fails on two damaged
   copies.
3. The engine picks the room by the items: neither, item 0, item 1.
4. The scripted pass, as §Scope 6 lists. It is shown to fail with the room
   always built from `0x48`.
5. On each damaged copy the engine warns, naming the object, and carries on
   with no crash.
6. Jeff, at a normal launch:
   - a new player walks from the Game Center to the Town, and takes the
     Pizzeria exit: a film plays, then Scooby, Shaggy and Velma are in the
     Pizzeria, with its music;
   - each of the three answers a click, and the salt and pepper move;
   - the napkin on the table: three lines, and it goes into the toolbar;
   - the exit at the right edge goes back to the Town; in the Pizzeria
     again, the napkin is still gone;
   - with the scarab given from the console (`item_give 1`), out to the
     Town and back: a different film, and Bob and Edna stand behind the
     gang; each says a line when clicked;
   - the bottle game's exit: a film and some talk, then the main menu,
     signed in.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
8. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. *Jinx* changes only the pre-flight's line of its
   64,127 baseline lines, gains the new ones, and Jeff accepts it with an
   accept run.

## Deliverables

- Fork PR on `scooby-engine`: scene 24, the item rule, the two warnings and
  the pass.
- Docs PR: `mmfw-scripts.md` and the probe, then this WP's Result,
  WORK_INDEX and EC-043.

## Result

Executed 2026-12-20 to 2026-12-22 per
[EC-043](../execution-checklists/EC-043-jinx-pizzeria.md), whose step
outcomes carry the full evidence. All eight criteria are met. Fork PR
[barefootbetters/scummvm#173](https://github.com/barefootbetters/scummvm/pull/173)
(`ca648e09b8`, off `3844cccfd7`) merged as `a537bac67d`; docs PR
[barefootbetters/terraglyph-engine#478](https://github.com/barefootbetters/terraglyph-engine/pull/478)
merged as `81514b0`. The merge's gate run on `scooby-engine`, 51218226437 (`a537bac67d`), was still running when this was written.

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Format page | Met | [mmfw-scripts](../formats/mmfw-scripts.md#the-pizzeria): scene 24's case (`0x402D69`) and the player's items (`0x430EF0`); the scene table's cases 20, 22, 24, 28 and 33; the four rooms with a class of their own; where snacks come from; the Pizzeria's rooms, exits, entrances, napkin, clue, startup pool and sign, each with its address, and hex from `Mummy.mms` |
| 2 | Probe | Met | `Get-MmfwScript.ps1`: 3 archives, exit 0, 0 faults; every CSV byte for byte as `main`'s probe writes it. The damaged copies exit 1: `bad-item` fails 992 (op 7 names item 50), `bad-label` fails 987 (op 2 sends avatar 4 to label 222, which `Shaggy_A` hasn't) |
| 3 | The room by the items | Met | The pass: neither held, `0x48`; item 1, `0x44`; item 0 alone, `0x44`. The log names which, as `findGenericRoom` chose |
| 4 | The scripted pass | Met | `pizzeria pass: closed, 17 clicks, 0 failed`, in §Scope 6's order; two runs identical. Built with the room always from `0x48`: 18 failed |
| 5 | Damaged copies | Met | `bad-item`: op 7 warns naming `thePizzeriaSequencePickUpNapkin`, step 9, item 50, and nothing is given. `bad-label`: op 2 warns naming `thePizzeriaSequenceLeaveToTown01`, step 0, avatar 4, label 222. Both reach `self-test done`, exit 0 |
| 6 | Jeff's launch | Met | Below |
| 7 | Grep, build, scope | Met | The grep finds nothing. TerraGlyph-only build: 0 errors, 0 warnings. 6 files, all in `engines/terraglyph/` |
| 8 | Self-test | Met | Accept run 50960834754 passed on all three titles (attempt 2; attempt 1 ended when the PC crashed during the build). Showdown (182,367 lines) and Phantom (199,368): identical to `3844cccfd7`'s baseline. *Jinx*: of its 64,127 baseline lines only 63,830, the pre-flight's F9 line, changes; 3,727 added (67,854), `self-test done` still last. #173's push check, run 50735390830, failed on that line before the accept, then passed on attempt 2, which the workflow's rerun-push-check job started |

**Jeff's launch.** Asked "Did the Pizzeria look and sound right at your
launch?", Jeff answered, 2026-12-21: "Yes, all good". His log keeps one
session, 19:04 to 19:10, a new player at Spooky: the Town, then the
Pizzeria with neither item, film 4 in its length (241 frames) with 0 ms
waiting for its sound; Scooby, Velma and Shaggy each answered; the napkin
went into the toolbar; the salt and pepper played labels 2, 3 and 2; the
exit to 26 and the main menu, signed in; the Pizzeria again with the napkin
still gone, and the exit to 21. He typed `item_give 1` in the Game Center
rather than the Pizzeria, then walked to the Pizzeria: the room with the
Turnbuckles and film 5, which he skipped; Edna answered twice and Bob once;
the exit to 25, film 6 in its length (505 frames, 0 ms waiting), then the
main menu, signed in. Before the launch, the same loop was driven in the
real window by a temporary build, not committed, that clicked for itself,
with `item_give 1` typed in the debug console (EC-043 Step 3).

**Changed at execution.**

- **Criterion 6's wording.** Bob and Edna stand behind the gang, by the
  arcade machine, not behind the counter. The sign reads "Out of Order";
  this packet had called it "closed". Both corrected above.

**Found at execution.**

- Scene 25's class is `ScenePizzeriaFountain`, by its RTTI name; `0x454ED0`
  is its state `SequenceDone`'s entry, which sets slot 21.
- Flag 85 is set by `0x457E70`, the Redemption Game's state `BreakDown`,
  which `GetPrize` (`0x457CC0`) reaches once flags 80 to 83 are all set:
  the sign goes up when every prize is won.
- The Food Fight's snack, `0x44D450`, is reached from `0x44BA90` through
  `0x44D240`.
- An item the toolbar's data hasn't: op 7 adds it with no check, and a slot
  reads its picture past the list, undefined.
- The sign's colours differ slightly from the floor around it; the
  picture's own pixels do, as the probe decodes them.

**Not checked:** the sign and the item-0 room at a launch (the pass covers
them, and the driven loop set flag 85 by hand); the Pizzeria side by side
with the original game.

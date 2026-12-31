---
layout: default
title: "WP-163: Jinx's Diary (Gen 2)"
---

# WP-163: *Jinx*'s Diary (Gen 2)

**Status:** ✅ Done 2026-12-18 ([§Result](#result)). Drafted 2026-12-18. D1 [decided](#decisions) 2026-12-18. Pre-flight [READY](../reference/pre-flight-WP-163-2026-12-18.md).
**Phase:** 3 (Gen 2)
**Depends on:** WP-159 ✅ (the toolbar, whose button opens the scene, and op 12, which shows it), WP-161 ✅ (the films the two Diary sequences play), WP-160 ✅ (the way a scene leaves the room and comes back), WP-153 ✅ (the animation steps), WP-152 ✅ (the button scenes)
**Unblocks:** the Servants Chamber, whose two sequences give the Diary
**Companion EC:** [EC-037](../execution-checklists/EC-037-jinx-diary.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge and *Case File #1* have no `DiaryScene` or `PageSetList` object.
**Estimated effort:** One session, about 45 minutes of its own time, then Jeff's launch, accept run and merges. The basis is WP-160: about 50 minutes from the go to its fork PR, for a larger scene, and about 7 minutes for each gate run.

---

## Goal

The toolbar's Diary button opens the scene, and it works as the game's:

- the Diary opens over a still picture of the room, as the screen was when
  it was clicked;
- the book's first page turns in, and its page is read aloud;
- a click on the book's right edge turns to the next page, which is read in
  turn. After the fifth page the next click goes back to the first (D1);
- a click on the picture of the room, off the book, goes back to the room,
  and so does Escape.

## Background

WP-159's toolbar shows the Diary button while flag 4 is set, and sequence op
12 sets it. A click on the button warns that scene 11 isn't built, and the
room stays (WP-159 D1).

**What drafting found (2026-12-18).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless) and read from `Mummy.mms` with a scratch reader. Jeff
chose this packet once WP-161 was merged.

### The scene

Scene 11 is built at case `0x403690` of the application's switch
(`0x403D30`): constructor `0x449E70`, `0x84` bytes, vtable `0x47904C`. Its
record is `theDiaryScene` (1556), a `DiaryScene`, from the application's
offset `0xA0`:

| Offset | *Jinx*'s value | What |
|---|---|---|
| `0` | `FFFFFFFF` | not read by the constructor. Unknown |
| `4` | `theDiaryButtons` (1553) | two `ThreeStateButton`s |
| `8` | `theDiaryAnimation` (1554) | an `AnimationInstance`: `TDdiary` (1552) at (0, 0), layer 201 |
| `0xC` | `theDiaryPages` (1555) | a `PageSetList` of five records |

The buttons:

| ID | Pictures | At | Layer | Cursor |
|---|---|---|---|---|
| 0 | none in the record: the constructor gives it the still picture of the room, for all three states | (0, 0) | 0 | 154, `leftCursor` |
| 1 | `Mummy.MMP` 1989, `TDdiaryTrnRight_HS`, 55 × 362, for all three states | (538, 58) | 301 | 159, `pawOpenCursor` |

Button 1 lies along the right edge of the book, which `TDdiary` draws at
(47, 39), 546 × 388.

### The still picture of the room

The constructor makes a picture cache of its own (`0x40DF00`, `0x288` bytes,
two entries, archive ID `0xFEED`). It copies the stage's surface at `+0x4FC`
into it (`0x40E2B0`), and gives button 0 that picture for all three states
(`0x432010`). So the room the player left, toolbar and all, stays on screen
behind the book, still, and it is a button: a click on it is a click on ID
0. That `+0x4FC` holds the screen as last drawn is Inferred from the copy's
size and use.

### The pages

`0x449C50` builds the page player (`0x90` bytes, vtable `0x479028`), an
animation player (`0x405F10`) for the `AnimationInstance`. It registers key
0, whose callback (`0x449E60` → `0x406530`) holds the animation for ever
(`0x423EE0` with `0x7FFFFFFF`). It reads each `PageSetList` record's u16 at
offset 2 as a label: 3, 4, 5, 6 and 7 in *Jinx*. It plays the first, and
keeps its place in the list.

Each page's label in `TDdiary` (461 steps, 8 sprites, 1 channel):

1. draws the book (`Mummy.MMP` 2026, `TDdiaryDiary`) at (47, 39);
2. turns the page over about 16 frames of 83 ms, with the page halves
   (`Mummy.MMP` 1990 to 2037);
3. plays the page's voice on channel 0 (op 8, keep 1; op 9);
4. waits a frame of 24,000 ms, then one of 83, then holds, with op 10 key 0.

| Page | Label | Voice | Length |
|---|---|---|---|
| 1 | 3 | `Mummy.MMA` 1134, `36_01_1_t.aif` | 21.1 s |
| 2 | 4 | 1135, `36_02_1_t.aif` | 22.4 s |
| 3 | 5 | 1136, `36_03_1_t.aif` | 22.5 s |
| 4 | 6 | 1137, `36_04_1_t.aif` | 20.5 s |
| 5 | 7 | 1138, `36_05_1_t.aif` | 21.9 s |

`TDdiary` has nine more labels, which this scene never plays: 1 and 2 (the
book alone), 9 to 13 (a page turning left, `Mummy.MMP` 2027,
`TDpageTurnLft_01`), 14, and 8 (blank pages, then a jump to label 2). What
they were for is Inferred from their pictures only.

### A click, and Escape

- **The click handler** (`0x449BC0`, the vtable's slot 22):
  - ID 0, the room's picture: the stage's `+0x6C` with the scene kept at
    `+0x80`, which is the application's slot 2: the scene the Diary was
    opened from.
  - ID 1, the right edge: the next label in the list, from its start. After
    7 the list goes back to 3 (`0x44A690`).
- **Escape** (`0x44A190`, slot 2, key code 5): back to the room, as ID 0.
  Any other key goes to the base (`0x437130`).

### Coming back to the room

No room's entrance set or logic pool names scene 10 or 11 as the scene
before. So the room the player comes back to plays no entrance, as after
Suspects and Clues.

### How the game gives the Diary

Two sequences run op 12, both in the Servants Chamber, which isn't built:

| Sequence | Steps |
|---|---|
| `theServantsChamberSequenceYesDaphneDiarySelected` (780) | op 14 (ID 0), op 16 (music off), op 4 (`Mummy_01.MMF` 13, `SCdiaryWithDaphne`, 21.2 s), op 15 (music on), op 12 |
| `theServantsChamberSequenceNoDaphneDiarySelected` (828) | the same with `Mummy_01.MMF` 14, `SCdiaryWithoutDaphne`, 17.7 s |

The console's `seq_play` can run either in the Game Center: since WP-161 its
film plays, and op 12 sets flag 4 and opens the toolbar with the Diary.

## Scope

### In scope

**A. The format and the probe (this repo, one PR).**

1. `docs/formats/mmfw-scripts.md`:
   - a new section, *The Diary*: `DiaryScene` and `PageSetList`, the still
     picture of the room, the page player, the clicks and Escape, and
     `TDdiary`'s pages, each with its address, and hex from *Jinx*;
   - the Unknowns that the trace settles come out, and the ones it leaves
     go in.
2. `tools/Get-MmfwScript.ps1` checks each `DiaryScene`:
   - its three object fields land on a `ThreeStateButton` list, an
     `AnimationInstance` and a `PageSetList`;
   - its buttons are IDs 0 and 1;
   - each page's label is one its animation has.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **The scene**: a button scene, as Suspects and Clues is, with button 0's
   picture the room as last drawn, the page player, the clicks and Escape.
4. **The way in and out**: the toolbar's Diary button leaves the room for
   scene 11, in place of WP-159's warning. Button 0 and Escape go back to
   the scene the Diary was opened from, with no entrance.
5. **Checks.**
   - At `resource` level 3, a line for `theDiaryScene`, as the probe prints
     it.
   - At `graphics` level 3, a new scripted pass, after WP-161's, in a scratch
     save folder:
     - in the Game Center with flag 4 clear, the toolbar has no Diary;
     - `theServantsChamberSequenceYesDaphneDiarySelected` runs: its film
       plays, then flag 4 is set and the Diary shows;
     - a click on the Diary opens scene 11 over the room's picture. Page 1's
       label plays, its voice runs to the end, and the animation holds;
     - five clicks on the right edge: pages 2 to 5, then page 1 again, each
       with its own voice;
     - a click on the right edge during a voice starts the next page;
     - a click off the book: back to the Game Center, with no entrance, the
       Diary still in the toolbar;
     - opened again, it starts at page 1;
     - Escape: back to the Game Center;
     - the save read back: flag 4 is 1.

     Each line names the button, the label, the voice and the screen's MD5.
     Every player is deleted.
   - WP-159's toolbar pass clicks the Diary, which now leaves the room. As
     WP-160 did with its Suspects and Clues click, that click may move to the
     new pass, and the pass's later clicks renumber.

### Out of scope

- The Servants Chamber, and every other room that isn't built.
- The labels `TDdiary` has and this scene never plays (D1).
- A skip for the TV remote, which has no Escape. A click off the book leaves
  the Diary.
- Any change to Gen 1 code paths.

## Decisions

Decided by Jeff on 2026-12-18 (the recommended option), and logged in
[DECISIONS.md](../ai/DECISIONS.md).

- **D1. Turning back a page.** The game turns forward only, and wraps after
  page 5. `TDdiary` also has labels for a page turning left, which the game
  never plays.
  - **(a), taken: as the game.** Forward only, wrapping. The unused labels
    are mapped on the format page, not played.
  - *Not taken: (b) a turn back:* a click on the left edge plays a
    left-turn label and goes back a page. The hotspot would be invented, and
    which label goes with which page would be a guess.

## Dependencies

- *Jinx*'s data and `Scooby.exe` (gitignored, on hand; the CI copy in
  `C:\terraglyph-ci\games\jinx`).
- Ghidra (headless), for Step 1's details.
- A fork worktree from `tools/New-ForkWorktree.ps1` based on `scooby-engine`
  at `40f425e85a` (the limiter fix) or later, with Mony's layout: the *Jinx*
  code is in `engines/terraglyph/mmfw/`.
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-scripts.md` maps §Scope 1, each with an address and hex.
2. `Get-MmfwScript.ps1` checks §Scope 2 in *Jinx* with 0 faults, Activity
   Challenge and *Case File #1* are as before, and it fails on two damaged
   copies.
3. The engine's line for `theDiaryScene` equals the probe's.
4. The scripted pass, as §Scope 5 lists:
   - in order: no Diary; the sequence's film, then flag 4 and the Diary;
     page 1 with `Mummy.MMA` 1134; pages 2 to 5 with 1135 to 1138; page 1
     again with 1134; back with no entrance; Escape back;
   - a click during a voice starts the next page;
   - opened again, the Diary starts at page 1;
   - the save keeps flag 4.

   The pass is shown to fail with the page list not wrapping.
5. On each damaged copy the engine warns, naming the object, and carries on
   with no crash.
6. Jeff, at a normal launch:
   - in the Game Center, `seq_play theServantsChamberSequenceYesDaphneDiarySelected`
     in the console plays the film, and the toolbar opens with the Diary;
   - the Diary opens over the room, and page 1 turns in and is read aloud;
   - four clicks on the right edge of the book turn to pages 2 to 5, each
     read aloud, and a fifth brings page 1 back;
   - a click off the book goes back to the Game Center, and so does Escape;
   - at the next launch, the Diary is still in the toolbar.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
8. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. *Jinx* gains the new lines and changes only those
   pre-flight F9 names, accepted by Jeff with an accept run.

## Deliverables

- Fork PR on `scooby-engine`: the scene, the way in and out, and the pass.
- Docs PR: `mmfw-scripts.md` and the probe, then this WP's Result,
  WORK_INDEX and EC-037.

## Result

Executed 2026-12-18 per
[EC-037](../execution-checklists/EC-037-jinx-diary.md), whose step outcomes
carry the full evidence. All eight criteria are met. One deviation is named
below. Fork PR
[barefootbetters/scummvm#161](https://github.com/barefootbetters/scummvm/pull/161) merged (`48a813835e`),
docs PR
[barefootbetters/terraglyph-engine#461](https://github.com/barefootbetters/terraglyph-engine/pull/461)
merged (`2670dca`).

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Format page | Met | [mmfw-scripts](../formats/mmfw-scripts.md#the-diary): `DiaryScene` and `PageSetList`, the still picture of the room, the page player and `TDdiary`'s pages, the mouse, the clicks and Escape, the way back and the two sequences, each with its address, and hex from `Mummy.mms`. Its hit-test paragraph corrected (below) |
| 2 | Probe | Met | `Get-MmfwScript.ps1`: 3 archives, 0 faults; *Jinx*'s Diary 1 of 1, the other two 0 of 0, and every earlier CSV byte for byte as before. The damaged copies exit 1: "reference -1555 is object 1555, a PageSetList, not a AnimationInstance" and "page 3 names label 15, which TDdiary hasn't" |
| 3 | The line equals the probe's | Met | The engine's `diary` line is the probe's `diary.csv` row, word for word |
| 4 | The scripted pass | Met | `diary pass: closed, 13 clicks, 0 failed`, in the order §Scope 5 lists. With the wrap taken out (the place held at the last page): 6 failed, the fifth turn first |
| 5 | Damaged copies | Met | The bad scene warns that `theDiaryScene` (1556) can't be built, and the toolbar's button goes back to the Game Center; the bad page warns that page 3, in `theDiaryPages` (1555), names label 15, and the page is left out. Both runs reach `self-test done` |
| 6 | Jeff's launch | Met | Below |
| 7 | Grep, build, scope | Met | The grep finds nothing. TerraGlyph-only build: no warning or error in `engines/terraglyph/`. 9 files, all in `engines/terraglyph/` |
| 8 | Self-test | Met | Accept run 50349570764 passed on all three titles. Showdown and Phantom: 0 changed, 0 added. *Jinx*: 12 changed, 1,215 added, the lines F9 named. The push run's check went green when that run re-ran it |

**Jeff's launch.** In Jeff's words: "all six steps worked", the Diary still
in the toolbar at the next launch. The console's history from that launch
holds `seq_play theServantsChamberSequenceYesDaphneDiarySelected` twice.
The first was refused, "the room is busy with a sequence, a film": a new
player's first arrival plays the opening's films, and `seq_play` waits for
the room to be at rest. The second ran once the opening ended. The launch's
log keeps no debug lines, so which steps ran rests on Jeff's words. The same
loop was driven in the real window beforehand by a temporary build, not
committed, that clicked for itself:

- the toolbar's Diary, and page 1 read (`36_01_1_t.aif`, as speech);
- five turns: pages 2 to 5 and page 1 again, each voice as speech;
- a click on the book, which does nothing;
- a click on the room: back, with no entrance, the music still playing;
- the Diary again, at page 1; Escape: back.

**Deviation.**

- **The Diary hits as the game does; the other button scenes don't yet.**
  The button scenes since WP-152 hit only on opaque pixels (alpha 255). The
  game's threshold is `0xFE`, set by the stage's constructor (`0x43C650` →
  `0x4251C0`), so any pixel that isn't wholly clear hits. Button 1's picture
  has no opaque pixel (alphas 0 to 113), and the first self-test run failed
  27 checks with nothing to click. The button scene now takes its threshold
  per scene: the Diary's is the game's, and the main menu, Sign In, Level,
  Sound and Suspects and Clues keep 255. Moving them changes their points to
  click and the baseline, so it is a follow-up, in EC-037's captures. The
  rooms already hit on alpha 1 and up.

**Found at execution.** A click on the book does nothing, as in the game:
`TDdiary`'s sprites, which have no mouse region, answer the mouse with
nothing (`0x412A40`), so button 0 under them never hears it. The engine's
button scene gives a scene's animation sprites that block, off for every
other scene.

**The 12 changed *Jinx* lines** are F9's: WP-159's three "scene 11 isn't
built" lines go, and the toolbar pass's clicks 31 to 38 become 30 to 37,
with its summary. The 1,215 added are those nine lines renumbered, the
`diary` lines, the pass's, and the archive reads the pass makes.

**Not checked:** whether the game cuts a page's voice at the click, or only
at the next page's op 8, 1,245 ms later, as the engine does (`0x423DB0` not
traced; nothing logs it). It cuts it at the click: see the follow-up below. The Diary side by side with the original game.

## Follow-up 2026-12-31: the voice at the click

The question left open above is settled, and the engine follows the game.

- **The game.** A page turn (`0x449BC0`) plays its label with `0x4064F0`.
  That stops the runner first: `0x423DB0`, then `0x424170` → `0x406A30` in
  state 3, which hides every sprite and stops every channel (`0x41C410`). So
  the voice ends at the click. WP-172 found it; it was traced again here.
- **The engine.** `MmfwAnimPlayer::playLabel` stops the player, then starts
  the label, and the Diary's pages use it. Before, the voice ran on to the
  next page's op 8, 1,245 ms later.
- **The check.** The Diary's pass clicks 3,000 ms into page 2 and expects its
  voice on the channel before the click and none after. With the
  page turn as it was, the pass logs `1 failed`.
- **The start-up warning** that lists the scenes shown now names the Pyramid
  Entrance and the Pyramid Interior too.
- **Self-test.** No *Jinx* baseline line changes, and one is added, the new check's.
  Gen 1 is unchanged. Run locally against `76dad17df8`'s baseline.
- **Fork PR**
  [barefootbetters/scummvm#214](https://github.com/barefootbetters/scummvm/pull/214)
  (`f8375b60ef`).

**Not checked:** the other 20 callers of `0x4064F0`. Among them are the room's
avatars (`0x441A10`), the toolbar's snack box (`0x4428E0`, `0x442910`) and its
Mystery Machine (`0x442D10`, `0x444BF0`). The engine still starts their labels
without the stop.

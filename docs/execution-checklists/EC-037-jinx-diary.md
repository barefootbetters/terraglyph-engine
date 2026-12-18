---
layout: default
title: "EC-037: WP-163 Jinx Diary run sheet"
---

# EC-037: WP-163 *Jinx*'s Diary — run sheet

**Paired WP:** [WP-163](../work-packets/WP-163-jinx-diary.md)
**Purpose:** Run WP-163 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** done 2026-12-18.

Decision D1 is the WP's, not this sheet's. The time-boxes are the executing
session's own time, set from WP-160's.

---

## Pre-flight

- [x] WP-163 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-163](../reference/pre-flight-WP-163-2026-12-18.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA` and
    `Mummy_01.MMF`;
  - the scene, its record and its buttons;
  - the still picture of the room;
  - the page player and `TDdiary`'s pages;
  - the clicks, Escape, and the way back;
  - the two sequences that give the Diary;
  - two damaged copies, byte by byte;
  - the lines that change.
- [x] At least 1 GB free on C:. 3.0 GB at the claim.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds the limiter fix (`40f425e85a`) and Mony's layout, and the
      game files' hashes match the pre-flight's. Branch
      `wp-163-jinx-diary` in both, off `921171b` and `40f425e85a`; the five
      hashes matched.

## Step 1 — The format and the probe (time-box: 0:10)

- [x] `docs/formats/mmfw-scripts.md`: *The Diary*, each fact with its
      address, and hex from *Jinx*.
- [x] The details the pre-flight leaves to Step 1, settled or named.
- [x] `Get-MmfwScript.ps1`: 0 faults over *Jinx*, Activity Challenge and
      *Case File #1*.
- [x] The probe shown to fail on both damaged copies.

**Outcome:** Done 2026-12-18. The probe checks each `DiaryScene` and writes
`<archive>.diary.csv`: 3 archives, 0 faults; *Jinx* Diary 1/1, the other
two 0/0; *Jinx*'s Landed 855 → 858 (the three new objects), and every
earlier CSV byte for byte as before. The damaged copies fail, exit 1:
`reference -1555 is object 1555, a PageSetList, not a AnimationInstance`
and `page 3 names label 15, which TDdiary hasn't`.

The trace settled what a click on the book does: nothing. The stage's
dispatcher (`0x40D450`) asks sprites by layer (`0x4103E0`), and an
animation's sprite, which has no mouse region, answers with nothing
(`0x412A40`), so button 0 under it never hears the click. It also found
that the hit threshold isn't 0 at run time: the application's constructor
sets it to `0xFE` (`0x43C650` → `0x4251C0`), so any pixel not wholly clear
hits. Button 1's picture has no opaque pixel, so the engine's Diary takes
the game's test; the format page's hit-test paragraph is corrected. Left
Unknown: whether a click cuts the voice at once (`0x423DB0` not traced
further; the engine cuts it at the next page's op 8, 1,245 ms on),
`DiaryScene`'s offset 0 and `PageSetList`'s unread bytes, and what
`TDdiary`'s other labels were for.

## Step 2 — The engine (time-box: 0:15)

- [x] The scene: button 0 with the room as last drawn, button 1, the page
      player, the clicks and Escape.
- [x] The toolbar's Diary button leaves the room for scene 11; the way back
      plays no entrance.
- [x] The `resource` line for `theDiaryScene`.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** Done 2026-12-18. `MmfwDiaryScene` in `mmfw/input.cpp`, on
the button scene: button 0's three pictures are a copy of the Game
Center's last frame, button 1 is `TDdiaryTrnRight_HS`, and the page player
runs `TDdiary` from the pages' labels, holding at key 0. Two changes to the
button scene, both off for every other scene: `TDdiary`'s sprites take the
mouse and answer with nothing (`0x412A40`), so a click on the book does
nothing; and the Diary hits on alpha 1 and up, the game's `0xFE`. The
animation player keeps the sounds its op 9 starts, for the pass. The
toolbar's Diary button now leaves the room for scene 11, and WP-159's
"isn't built" warning and `takeUnbuiltScene()` are gone. `diary` lines at
`resource` level 3; `console.cpp` dumps both new types.

## Step 3 — The checks (time-box: 0:15)

- [x] At `resource` level 3, the `theDiaryScene` line equals the probe's.
- [x] The scripted pass, as WP-163 §Scope 5 lists. Shown to fail with the
      page list not wrapping.
- [x] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [x] Earlier lines unchanged, but for the pre-flight's F9.
- [x] Frames of the book over the room looked at, kept local.
- [x] The real loop driven once, from the toolbar's button through every
      page and both ways out, before Jeff's launch.
- [x] Jeff at a normal launch (WP criterion 6), told the exact steps.
- [x] The direct-file-API grep finds nothing.

**Outcome:** Done 2026-12-18. Jeff's launch: "all six steps worked", the
Diary still in the toolbar at the next launch. A new player's first arrival
plays the intro film, and `seq_play` waits for the room to be at rest. The engine's
line is the probe's CSV row, word for word. The pass: `closed, 13 clicks,
0 failed`. With the wrap taken out (the place held at the last page), it
fails 6 checks, the fifth turn first. The first run failed 27: button 1 had
no point to click, which is how the `0xFE` threshold was found. Damaged
copies: `theDiaryScene ... is a PageSetList, not a AnimationInstance` (the
Diary isn't built, and the toolbar's button goes back to the Game Center)
and `page 3 ... names label 15, which TDdiary hasn't; the page is left
out` (four pages turn); both reach `self-test done`. Against `40f425e85a`'s
baseline *Jinx* loses WP-159's three "scene 11 isn't built" lines at
51,647 to 51,649, clicks 31 to 38 of the toolbar pass become 30 to 37, and
the rest is added after the films pass: F9 as the pre-flight wrote it.

The real loop, on a temporary build that clicked for itself: the toolbar's
Diary, page 1 read (`36_01_1_t.aif`, as speech), five turns to pages 2 to
5 and page 1 again, each voice as speech, a click on the book (nothing), a
click on the room (back, no entrance, the music still playing), the Diary
again at page 1, Escape (back). Frames looked at: the book over the still
room, toolbar and all. What only Jeff's ears can tell: the five voices,
and that a turn cuts the voice before it (the code stops it at the next
page's op 8, 1,245 ms after the click; nothing logs it).

## Step 4 — The PRs (time-box: 0:10, and about 7 minutes for each gate run)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named.
- [x] First docs PR: the format page and the probe.
- [x] Fork PR opened.
- [x] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      the pre-flight's lines, accepted by Jeff with an accept run. The
      self-hosted runner must be online.
- [x] Jeff merged it.
- [x] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** done 2026-12-18 but this PR's merge. Local gate against
`40f425e85a`'s baselines: Showdown and Phantom pass with 0 lines changed;
*Jinx* changes only the 12 lines Step 3 names, and adds 1,215. Fork
[#161](https://github.com/barefootbetters/scummvm/pull/161), `34bb5f54e3`:
the push run (50343242954) failed on *Jinx*'s changed lines, as expected.
Jeff's accept run
(50349570764) passed on all three, with the same counts as the local gate,
and re-ran the push run, which passed. Merged: docs
[#461](https://github.com/barefootbetters/terraglyph-engine/pull/461)
`2670dca`, fork `48a813835e`.

## Definition of done

- Every step's outcome is recorded above.
- WP-163's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-163 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The Servants Chamber, whose two sequences give the Diary.
- A turn back through the pages (D1).
- A skip for the TV remote, which has no Escape.
- The other Gen 2 button scenes (main menu, Sign In, Level, Sound, Suspects
  and Clues) still hit only on alpha 255; the game hits on alpha 1 and up
  (`0x4251C0(0xFE)`), as the rooms already do. Their points to click and
  the baseline would move, so it is a packet of its own.

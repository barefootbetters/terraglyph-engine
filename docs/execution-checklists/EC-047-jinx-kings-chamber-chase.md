---
layout: default
title: "EC-047: WP-174 Jinx King's Chamber and chase run sheet"
---

# EC-047: WP-174 *Jinx*'s King's Chamber and chase — run sheet

**Paired WP:** [WP-174](../work-packets/WP-174-jinx-kings-chamber-chase.md)
**Purpose:** Run WP-174 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** Done, 2027-01-01 to 2027-01-02.

Decision D1 is the WP's, not this sheet's. The time-boxes are the executing
session's own time, set from WP-172's.

---

## Pre-flight

- [x] WP-174 is 📝 Drafted on `main`, and nobody else holds it: no other
      PR, branch or worktree in this repo or the fork names it.
- [x] D1 decided by Jeff, 2027-01-01, and logged in
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-174](../reference/pre-flight-WP-174-2027-01-01.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `Mummy_01.MMF`, `HD.MMP` and `HD.MMA`;
  - both scenes' cases, and the three rooms' records;
  - the King's Chamber's constructor, rule by rule;
  - Helmut, the ushabti, the clue and the flags;
  - what covers the exit to the chase;
  - two damaged copies, byte by byte;
  - the three baseline lines that change.
- [x] At least 1 GB free on C:. It had 77 GB at drafting.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim, off `4331b305a6` or later and `main`.
      `C:\dev\scummvm` is untouched. The game files' hashes match the
      pre-flight's.
- [x] If a follow-up on Scooby's lines has merged or is open, read its diff
      first: it changes `mmfw/room.cpp` too.
- [x] `tools/Invoke-SelfTest.ps1` and `Get-MmfwScript.ps1` are run from the
      docs worktree, not from `C:\dev\scooby-engine`.

## Step 1 — The format and the probe (time-box: 0:15)

- [x] `docs/formats/mmfw-scripts.md`: §Scope 1, each fact with its
      address, and hex from *Jinx*.
- [x] The details the pre-flight leaves to Step 1, settled or named.
- [x] `Get-MmfwScript.ps1`: 0 faults over *Jinx*, Activity Challenge and
      *Case File #1*, and every earlier CSV unchanged.
- [x] The probe shown to fail on both damaged copies.

**Outcome:** Done, in docs PR barefootbetters/terraglyph-engine#495. The format
page has a section on the King's Chamber and the chase. A script compared its
27 hex runs with `Mummy.mms`, and all match. The probe's two new checks: 0
faults over the three archives, and all 39 CSVs as the probe before it writes
them. It fails both damaged copies, naming 743 and 736; the probe before it
passed both. The details left to this step:

- **The music plays on under film 5**: 730 has no op to stop it.
- **The toolbar opens over the chase's still** as item 0 comes in, and stays
  open.
- **Suspects and Clues doesn't stop the chamber's music.**

Found beyond them: the chamber's pool doesn't ask the scene before, so 85 or 86
also plays on the way back from Suspects and Clues or the Diary.

## Step 2 — The engine (time-box: 0:15)

- [x] Scene 20 from `0x24` or `0x28`, by flag 78; scene 17 from `0x20`.
- [x] The constructor's rules, before the arrival: pictures 8 and 9, Helmut,
      the idle list, flag 13 and sequence 96.
- [x] The two warnings.
- [x] WP-172's pass expects scene 20 built.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** Done in fork commit `d888525c13`, 4 files. `findGenericRoom`'s
table has rows for scenes 20 and 17. `MmfwRoom::applyKingsChamberRules` runs
first in `arrive`, and `checkStatementObjects` and `checkKingsChamber` give the
two warnings. `Check-ScummvmStyle.ps1` reports 0 source findings. Its one
commit finding is the `Co-Authored-By` trailer.

## Step 3 — The checks (time-box: 0:30)

- [x] The scripted pass, as WP-174 §Scope 6 lists. Shown to fail with the
      constructor's rules left out.
- [x] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [x] Earlier lines as the pre-flight's F9 says. Any other changed line is
      explained before the push.
- [x] Frames of the chamber in its four states, the seven films and the chase's
      still, looked at and kept local.
- [x] The real loop driven once, from the Pyramid Interior through the chamber,
      Suspects and Clues and the chase to the Pyramid Entrance, before Jeff's
      launch.
- [x] Jeff at a normal launch (WP criterion 6), on a copy of the test player's
      save, before the fork push starts the runner. Every step names its room.
      Jeff's log read to its end before it is recorded.
- [x] The direct-file-API grep finds nothing.

**Outcome:** Done, but for the walk to the pyramid in Jeff's launch; the WP's
Result names it.

- **The pass** ends `kings chamber pass: closed, 34 clicks, 0 failed`.
- **With the constructor's rules left out**, it ends with 33 clicks, 18 failed.
- **The damaged copies**: `bad-picture` warns naming 743, 2 failed;
  `bad-helmut` warns naming 736, 15 failed. Both reach `self-test done`, exit
  0.
- **Earlier lines**: F9's three change, and no other.
- **The real loop**, driven by a temporary build that clicked for itself: the
  chamber with Daphne, the Pyramid Interior, the chamber with Helmut, the
  ushabti, Suspects and Clues, film 6, the hole, the chase, the Pyramid
  Interior with Daphne, and the Pyramid Entrance. Each of the seven films had
  0 ms waiting for its sound.
- **Frames looked at**: 22, of the chamber, the films and the still, kept
  local.
- **Jeff's launch**, 2027-01-02, 05:52 to 08:13
  ([WP-174 §Result](../work-packets/WP-174-jinx-kings-chamber-chase.md#result)).
  An earlier "All as listed" had no log behind it and isn't counted.
- **The grep** finds nothing.

## Step 4 — The PRs (time-box: 0:15, and about 10 minutes for each gate run)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named.
- [x] First docs PR: the format page and the probe.
- [x] Fork PR opened.
- [x] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      F9's lines and gaining lines, accepted by Jeff with an accept run. The
      runner must be on within a day of the push.
- [x] Jeff merged it.
- [x] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** Fork PR barefootbetters/scummvm#234 (`d888525c13`), docs PR
barefootbetters/terraglyph-engine#495.

The local gate, against `4331b305a6`'s baseline, read FAIL for all three titles
on the build banner: the local build has features the runner's hasn't. Past it,
Showdown changed nothing, Phantom added `Backward seeking in GZipReadStream
detected`, as in WP-172, and *Jinx* changed F9's three lines.

The push check, 53337096469, passed Gen 1 with no line changed, and failed
*Jinx* on F9's three. Accept run 53346285298, on the same commit, passed with
the same diff and started the push check again, and it passed too: *Jinx*
changes the three and gains 3,620 (88,759).

Fork #234 merged as `21c63202cb`, docs #495 as `74462cf`. The merge's gate
run, 53355059436, passed and saved the baseline: Showdown 195,412 lines and
Phantom 200,226, both byte for byte as before, and *Jinx* 88,759, as
accepted. The last box is this sheet's own PR, open for Jeff to merge.

## Definition of done

- Every step's outcome is recorded above.
- WP-174's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-174 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The Sphinx Front (34), the last Game Center exit not built.
- The Rug Booth (22), whose room the scarab's half changes.
- The Dig Site (31), the last room with a class nobody has read.

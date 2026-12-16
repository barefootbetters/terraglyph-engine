---
layout: default
title: "EC-034: WP-160 Jinx Suspects and Clues run sheet"
---

# EC-034: WP-160 *Jinx*'s Suspects and Clues scene — run sheet

**Paired WP:** [WP-160](../work-packets/WP-160-jinx-suspects-clues.md)
**Purpose:** Run WP-160 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not run.

Decisions D1 and D2 are the WP's, not this sheet's. Where a step depends on
one, it names it. The time-boxes are the executing session's own time, set
from WP-159's.

---

## Pre-flight

- [ ] WP-160 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [ ] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [ ] Pre-flight run, verdict READY
      ([pre-flight-WP-160](../reference/pre-flight-WP-160-2026-12-15.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `HD.MMA` and `HD.MMP`;
  - the scene's record and buttons;
  - the flags and slots that fill the board;
  - the arrival, the clicks, the idle lines and the accusation;
  - the two corrected records;
  - ops 9 and 11, and the sequences that run them;
  - what `0x4117D0` hides;
  - two damaged copies, byte by byte;
  - the lines that change.
- [ ] At least 1 GB free on C:.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds WP-159's merge, and the game files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 0:10)

- [ ] WP-160 §Scope 1 in `mmfw-scripts.md`, each with its address, and hex
      from *Jinx*. The two records corrected, and their Unknowns out.
- [ ] The details the pre-flight leaves to Step 1, settled or named.
- [ ] `Get-MmfwScript.ps1` checks §Scope 2, with 0 faults on all three
      titles.
- [ ] The probe shown to fail on both damaged copies.

**Outcome:** _not run_

## Step 2 — The scene (time-box: 0:15)

- [ ] The board from flags 67 to 77 and slots 9 to 14; hidden buttons
      neither drawn nor hit.
- [ ] The arrival line, the new clue's click at its end, the voices, the
      clue's text and the idle lines.
- [ ] The vase, back to the scene before (31 from 27).
- [ ] The accusation, per D1.
- [ ] The toolbar's button leaves the room for scene 10; the Diary still
      warns.
- [ ] Ops 9 and 11 (D2).
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** _not run_

## Step 3 — The checks (time-box: 0:15)

- [ ] At `resource` level 3, the lines for the clues, the suspects and the
      scene equal the probe's.
- [ ] The scripted pass at `graphics` level 3, as WP-160 §Scope 8 lists.
      Shown to fail with the suspects' flags read one off.
- [ ] The two damaged copies: each warns naming the object, and the scene
      carries on without crashing.
- [ ] WP-159's lines unchanged, but for the pre-flight's F9.
- [ ] Frames of the empty board, a part-filled one and the final one looked
      at, kept local.
- [ ] Jeff at a normal launch (WP criterion 6), told the exact steps.
- [ ] The direct-file-API grep finds nothing.

**Outcome:** _not run_

## Step 4 — The PRs (time-box: 0:10, and about 7 minutes for each gate run)

- [ ] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named. *Jinx*'s run time recorded.
- [ ] First docs PR: the format page and the probe.
- [ ] Fork PR opened.
- [ ] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      the pre-flight's lines, accepted by Jeff with an accept run. The
      self-hosted runner must be online.
- [ ] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** _not run_

## Definition of done

- Every step's outcome is recorded above.
- WP-160's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-160 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- _none yet_

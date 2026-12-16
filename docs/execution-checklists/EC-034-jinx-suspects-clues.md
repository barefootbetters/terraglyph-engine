---
layout: default
title: "EC-034: WP-160 Jinx Suspects and Clues run sheet"
---

# EC-034: WP-160 *Jinx*'s Suspects and Clues scene — run sheet

**Paired WP:** [WP-160](../work-packets/WP-160-jinx-suspects-clues.md)
**Purpose:** Run WP-160 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** done 2026-12-15.

Decisions D1 and D2 are the WP's, not this sheet's. Where a step depends on
one, it names it. The time-boxes are the executing session's own time, set
from WP-159's.

---

## Pre-flight

- [x] WP-160 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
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
- [x] At least 1 GB free on C:.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds WP-159's merge, and the game files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 0:10)

- [x] WP-160 §Scope 1 in `mmfw-scripts.md`, each with its address, and hex
      from *Jinx*. The two records corrected, and their Unknowns out.
- [x] The details the pre-flight leaves to Step 1, settled or named.
- [x] `Get-MmfwScript.ps1` checks §Scope 2, with 0 faults on all three
      titles.
- [x] The probe shown to fail on both damaged copies.

**Outcome:** done 2026-12-15. Docs worktree on
`wp-160-jinx-suspects-clues-exec`; fork worktree `wp-160-jinx-suspects-clues`
from #145's merge `31b0654583`. The format page gains *Suspects and Clues*
and ops 9 and 11, and corrects `ClueInformation` and `SuspectInformation`.
Of the pre-flight's five open details, the save is settled (the scene makes
none) and the rest are named on the page. One thing the pre-flight had wrong
is settled there too: a click during Shaggy's line does nothing. The probe:
0 faults over *Jinx* (`level` 37 of 37, `suspects` 1 of 1), Activity
Challenge and *Case File #1*. bad-clue and bad-voice fail with 2 faults
each, naming the object, exit 1. Docs
[#450](https://github.com/barefootbetters/terraglyph-engine/pull/450).

## Step 2 — The scene (time-box: 0:15)

- [x] The board from flags 67 to 77 and slots 9 to 14; hidden buttons
      neither drawn nor hit.
- [x] The arrival line, the new clue's click at its end, the voices, the
      clue's text and the idle lines.
- [x] The vase, back to the scene before (31 from 27).
- [x] The accusation, per D1.
- [x] The toolbar's button leaves the room for scene 10; the Diary still
      warns.
- [x] Ops 9 and 11 (D2).
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** done 2026-12-15. The scene is `MmfwSuspectsScene` and
`runSuspectsScene()`; ops 9 and 11 are in `mmfw_sequence` and `mmfw_room`.
TerraGlyph-only build: exit 0, no warning or error lines.

## Step 3 — The checks (time-box: 0:15)

- [x] At `resource` level 3, the lines for the clues, the suspects and the
      scene equal the probe's.
- [x] The scripted pass at `graphics` level 3, as WP-160 §Scope 8 lists.
      Shown to fail with the suspects' flags read one off.
- [x] The two damaged copies: each warns naming the object, and the scene
      carries on without crashing.
- [x] WP-159's lines unchanged, but for the pre-flight's F9.
- [x] Frames of the empty board, a part-filled one and the final one looked
      at, kept local.
- [x] Jeff at a normal launch (WP criterion 6), told the exact steps.
- [x] The direct-file-API grep finds nothing.

**Outcome:** done 2026-12-15. At the final commit (`0e3a9fef80`), 37 `level`
lines and 1 `suspects` line equal the probe's CSVs. The pass logs
`suspects pass: closed, 18 clicks, 0 failed`; with the suspects' flags read
one off, `10 failed`. The two damaged copies, on the final build: each fails
its own two lines, warns naming the clue or the suspect, and reaches
`self-test done`. F9's lines change and no others. Frames of the empty,
part-filled, five-clue and final boards looked at, kept local. The scene's
real loop was driven once by a temporary build, not committed, before Jeff's
launch. Jeff at a normal launch: every step worked but the last, which
was wrong. Sign In's arrows still show with one player, because the
background has them painted in (WP-160 §Result). The direct-file-API grep
finds nothing.

## Step 4 — The PRs (time-box: 0:10, and about 7 minutes for each gate run)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named. *Jinx*'s run time recorded.
- [x] First docs PR: the format page and the probe.
- [x] Fork PR opened.
- [x] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      the pre-flight's lines, accepted by Jeff with an accept run. The
      self-hosted runner must be online.
- [x] Jeff merged it.
- [x] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** done 2026-12-15 but this PR's merge. Local gate against WP-159's
run (`31b0654583`): Showdown 106 s and Phantom 81 s, 0 changed, 0 added.
*Jinx* 32 s, 47 changed, 1,644 added. Docs
[#450](https://github.com/barefootbetters/terraglyph-engine/pull/450)
merged (`9dfe44f`). Fork
[#148](https://github.com/barefootbetters/scummvm/pull/148): the
first push run (49705841327) stopped when the runner lost contact, before it
built. Jeff's accept run (49714000270) passed on all three, and so did the
push run's second attempt: Showdown 90 s, Phantom 109 s, *Jinx* 42 s and
53,324 lines. Jeff merged it (`f7207594ec`). This closing PR is the last
box.

## Definition of done

- Every step's outcome is recorded above.
- WP-160's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-160 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The finale (scene 6), with slot 8, the player cleared and the save deleted
  (D1).
- The Diary (scene 11).
- The rooms whose sequences give clues.
- The films (WP-157 D1). The "gets a clue" sequences each skip one.

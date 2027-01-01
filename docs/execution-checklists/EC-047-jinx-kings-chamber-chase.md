---
layout: default
title: "EC-047: WP-174 Jinx King's Chamber and chase run sheet"
---

# EC-047: WP-174 *Jinx*'s King's Chamber and chase — run sheet

**Paired WP:** [WP-174](../work-packets/WP-174-jinx-kings-chamber-chase.md)
**Purpose:** Run WP-174 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** 📝 drafted 2027-01-01, not started.

Decision D1 is the WP's, not this sheet's. The time-boxes are the executing
session's own time, set from WP-172's.

---

## Pre-flight

- [ ] WP-174 is 📝 Drafted on `main`, and nobody else holds it: no other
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
- [ ] At least 1 GB free on C:. It had 77 GB at drafting.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim, off `4331b305a6` or later and `main`.
      `C:\dev\scummvm` is untouched. The game files' hashes match the
      pre-flight's.
- [ ] If a follow-up on Scooby's lines has merged or is open, read its diff
      first: it changes `mmfw/room.cpp` too.
- [ ] `tools/Invoke-SelfTest.ps1` and `Get-MmfwScript.ps1` are run from the
      docs worktree, not from `C:\dev\scooby-engine`.

## Step 1 — The format and the probe (time-box: 0:15)

- [ ] `docs/formats/mmfw-scripts.md`: §Scope 1, each fact with its
      address, and hex from *Jinx*.
- [ ] The details the pre-flight leaves to Step 1, settled or named.
- [ ] `Get-MmfwScript.ps1`: 0 faults over *Jinx*, Activity Challenge and
      *Case File #1*, and every earlier CSV unchanged.
- [ ] The probe shown to fail on both damaged copies.

**Outcome:** —

## Step 2 — The engine (time-box: 0:15)

- [ ] Scene 20 from `0x24` or `0x28`, by flag 78; scene 17 from `0x20`.
- [ ] The constructor's rules, before the arrival: pictures 8 and 9, Helmut,
      the idle list, flag 13 and sequence 96.
- [ ] The two warnings.
- [ ] WP-172's pass expects scene 20 built.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** —

## Step 3 — The checks (time-box: 0:30)

- [ ] The scripted pass, as WP-174 §Scope 6 lists. Shown to fail with the
      constructor's rules left out.
- [ ] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [ ] Earlier lines as the pre-flight's F9 says. Any other changed line is
      explained before the push.
- [ ] Frames of the chamber in its four states, the seven films and the chase's
      still, looked at and kept local.
- [ ] The real loop driven once, from the Pyramid Interior through the chamber,
      Suspects and Clues and the chase to the Pyramid Entrance, before Jeff's
      launch.
- [ ] Jeff at a normal launch (WP criterion 6), on a copy of the test player's
      save, before the fork push starts the runner. Every step names its room.
      Jeff's log read to its end before it is recorded.
- [ ] The direct-file-API grep finds nothing.

**Outcome:** —

## Step 4 — The PRs (time-box: 0:15, and about 10 minutes for each gate run)

- [ ] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named.
- [ ] First docs PR: the format page and the probe.
- [ ] Fork PR opened.
- [ ] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      F9's lines and gaining lines, accepted by Jeff with an accept run. The
      runner must be on within a day of the push.
- [ ] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** —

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

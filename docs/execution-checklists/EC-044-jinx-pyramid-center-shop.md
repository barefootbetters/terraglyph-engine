---
layout: default
title: "EC-044: WP-170 Jinx Pyramid Center and Souvenir shop run sheet"
---

# EC-044: WP-170 *Jinx*'s Pyramid Center and Souvenir shop — run sheet

**Paired WP:** [WP-170](../work-packets/WP-170-jinx-pyramid-center-shop.md)
**Purpose:** Run WP-170 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** Not started.

Decision D1 is the WP's, not this sheet's. The time-boxes are the executing
session's own time, set from WP-169's.

---

## Pre-flight

- [ ] WP-170 is 📝 Drafted on `main`, and nobody else holds it: no other
      PR, branch or worktree in this repo or the fork names it.
- [x] D1 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-170](../reference/pre-flight-WP-170-2026-12-22.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `Mummy.MMF`, `HD.MMP` and `HD.MMA`;
  - the two scenes' cases, and the three rooms' records;
  - the shop opening itself;
  - what overlaps on a shared layer, and what a click on Joseph reaches;
  - two damaged copies, byte by byte;
  - that no baseline line should change.
- [ ] At least 1 GB free on C:.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim, off `a537bac67d` or later and `main`.
      `C:\dev\scummvm` is untouched. The game files' hashes match the
      pre-flight's.
- [ ] Fork PR [#174](https://github.com/barefootbetters/scummvm/pull/174)
      (WP-162), open at drafting, edits `terraglyph.cpp` and `.h` too: check
      whether it has merged, and start from the newest `scooby-engine`.

## Step 1 — The format and the probe (time-box: 0:15)

- [ ] `docs/formats/mmfw-scripts.md`: §Scope 1, each fact with its
      address, and hex from *Jinx*.
- [ ] The details the pre-flight leaves to Step 1, settled or named.
- [ ] `Get-MmfwScript.ps1`: 0 faults over *Jinx*, Activity Challenge and
      *Case File #1*, and every earlier CSV unchanged.
- [ ] The probe shown to fail on both damaged copies.

**Outcome:**

## Step 2 — The engine (time-box: 0:10)

- [ ] Scene 14 from `0x10`, scene 13 from `0x08` or `0x0C` by flag 86,
      through the room scene.
- [ ] The two warnings: a missing click label, a missing picture.
- [ ] The exit to 15: its sequence, then the main menu.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:**

## Step 3 — The checks (time-box: 0:20)

- [ ] The scripted pass, as WP-170 §Scope 6 lists. Shown to fail with the
      shop always built from `0x08`.
- [ ] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [ ] Earlier lines unchanged, as the pre-flight's F9 says.
- [ ] Frames of the three rooms, both films, and the counter before and
      after, looked at and kept local.
- [ ] The real loop driven once, from the Game Center's snack through the
      shop and the flashlight to the pyramid's door, before Jeff's launch.
- [ ] Jeff at a normal launch (WP criterion 6), told the exact steps, the
      snack first.
- [ ] The direct-file-API grep finds nothing.

**Outcome:**

## Step 4 — The PRs (time-box: 0:15, and about 10 minutes for each gate run)

- [ ] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named.
- [ ] First docs PR: the format page and the probe.
- [ ] Fork PR opened.
- [ ] Its `terraglyph-selftest` check is green, with *Jinx* only gaining
      lines, accepted by Jeff with an accept run. The self-hosted runner
      must be online.
- [ ] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:**

## Definition of done

- Every step's outcome is recorded above.
- WP-170's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-170 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The Pyramid Entrance (15), which has a class of its own.
- The Sphinx Front, the Rug Booth and the mini-games.
- Scene 35, where the flashlight is used.

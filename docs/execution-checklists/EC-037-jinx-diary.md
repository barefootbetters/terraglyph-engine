---
layout: default
title: "EC-037: WP-163 Jinx Diary run sheet"
---

# EC-037: WP-163 *Jinx*'s Diary — run sheet

**Paired WP:** [WP-163](../work-packets/WP-163-jinx-diary.md)
**Purpose:** Run WP-163 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** 🚧 executing, from 2026-12-18.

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
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds the limiter fix (`40f425e85a`) and Mony's layout, and the
      game files' hashes match the pre-flight's.

## Step 1 — The format and the probe (time-box: 0:10)

- [ ] `docs/formats/mmfw-scripts.md`: *The Diary*, each fact with its
      address, and hex from *Jinx*.
- [ ] The details the pre-flight leaves to Step 1, settled or named.
- [ ] `Get-MmfwScript.ps1`: 0 faults over *Jinx*, Activity Challenge and
      *Case File #1*.
- [ ] The probe shown to fail on both damaged copies.

**Outcome:**

## Step 2 — The engine (time-box: 0:15)

- [ ] The scene: button 0 with the room as last drawn, button 1, the page
      player, the clicks and Escape.
- [ ] The toolbar's Diary button leaves the room for scene 11; the way back
      plays no entrance.
- [ ] The `resource` line for `theDiaryScene`.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:**

## Step 3 — The checks (time-box: 0:15)

- [ ] At `resource` level 3, the `theDiaryScene` line equals the probe's.
- [ ] The scripted pass, as WP-163 §Scope 5 lists. Shown to fail with the
      page list not wrapping.
- [ ] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [ ] Earlier lines unchanged, but for the pre-flight's F9.
- [ ] Frames of the book over the room looked at, kept local.
- [ ] The real loop driven once, from the toolbar's button through every
      page and both ways out, before Jeff's launch.
- [ ] Jeff at a normal launch (WP criterion 6), told the exact steps.
- [ ] The direct-file-API grep finds nothing.

**Outcome:**

## Step 4 — The PRs (time-box: 0:10, and about 7 minutes for each gate run)

- [ ] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named.
- [ ] First docs PR: the format page and the probe.
- [ ] Fork PR opened.
- [ ] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      the pre-flight's lines, accepted by Jeff with an accept run. The
      self-hosted runner must be online.
- [ ] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:**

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

---
layout: default
title: "EC-046: WP-172 Jinx Pyramid Interior run sheet"
---

# EC-046: WP-172 *Jinx*'s Pyramid Interior — run sheet

**Paired WP:** [WP-172](../work-packets/WP-172-jinx-pyramid-interior.md)
**Purpose:** Run WP-172 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** 📝 drafted 2026-12-30, not started.

Decision D1 is the WP's, not this sheet's. The time-boxes are the executing
session's own time, set from WP-171's.

---

## Pre-flight

- [ ] WP-172 is 📝 Drafted on `main`, and nobody else holds it: no other
      PR, branch or worktree in this repo or the fork names it.
- [ ] D1 confirmed by Jeff (merging the draft confirms it), then recorded in
      the WP and logged in [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-172](../reference/pre-flight-WP-172-2026-12-30.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `Mummy_01.MMF`, `HD.MMP` and `HD.MMA`;
  - the scene's case, and both rooms' records;
  - the torch, the ushabti and flag 78;
  - the background's layer, at all ten calls;
  - what overlaps on a shared layer;
  - two damaged copies, byte by byte;
  - the three baseline lines that change.
- [ ] At least 1 GB free on C:. It had 95 GB at drafting.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim, off `1d078e9d13` or later and `main`.
      `C:\dev\scummvm` is untouched. The game files' hashes match the
      pre-flight's.
- [ ] `tools/Invoke-SelfTest.ps1` and `Get-MmfwScript.ps1` are run from the
      docs worktree, not from `C:\dev\scooby-engine`.

## Step 1 — The format and the probe (time-box: 0:15)

- [ ] `docs/formats/mmfw-scripts.md`: §Scope 1, each fact with its
      address, and hex from *Jinx*.
- [ ] The background's layer corrected everywhere the page gives it.
- [ ] The details the pre-flight leaves to Step 1, settled or named.
- [ ] `Get-MmfwScript.ps1`: 0 faults over *Jinx*, Activity Challenge and
      *Case File #1*, and every earlier CSV unchanged.
- [ ] The probe shown to fail on both damaged copies.

**Outcome:** —

## Step 2 — The engine (time-box: 0:10)

- [ ] Scene 16 from `0x18` or `0x1C`, by flag 78, through the room scene.
- [ ] The background at layer 0, in the room's draw list, the console's text
      and the comments.
- [ ] The two warnings: a first-time entrance's scene, a scene with no case.
- [ ] The exit to 20: its sequence, then the main menu.
- [ ] The passes of WP-167 and WP-171 expect scene 16 built.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** —

## Step 3 — The checks (time-box: 0:20)

- [ ] The scripted pass, as WP-172 §Scope 7 lists. Shown to fail with the
      background back at layer 100.
- [ ] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [ ] Earlier lines as the pre-flight's F9 says.
- [ ] Frames of the hall dark and lit, both films, and the hall without
      Daphne, looked at and kept local.
- [ ] The real loop driven once, from the Pyramid Entrance through both rooms
      and the Servants Chamber to the main menu, before Jeff's launch.
- [ ] Jeff at a normal launch (WP criterion 6). Every step names its room.
      Jeff's log read before it is recorded.
- [ ] The direct-file-API grep finds nothing.

**Outcome:** —

## Step 4 — The PRs (time-box: 0:15, and about 10 minutes for each gate run)

- [ ] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named.
- [ ] First docs PR: the format page, the probe and D1's log entry.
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
- WP-172's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-172 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The King's Chamber (20), its own class, and the chase (17), which give
  Daphne back.
- The Boat Dock (28), whose two exits also overlap on one layer.
- The Sphinx Front (34), the last Game Center exit not built.

---
layout: default
title: "EC-045: WP-171 Jinx Pyramid Entrance run sheet"
---

# EC-045: WP-171 *Jinx*'s Pyramid Entrance — run sheet

**Paired WP:** [WP-171](../work-packets/WP-171-jinx-pyramid-entrance.md)
**Purpose:** Run WP-171 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** 📝 drafted 2026-12-28, not started.

Decisions D1 and D2 are the WP's, not this sheet's. The time-boxes are the
executing session's own time, set from WP-170's.

---

## Pre-flight

- [ ] WP-171 is 📝 Drafted on `main`, and nobody else holds it: no other
      PR, branch or worktree in this repo or the fork names it.
- [x] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-171](../reference/pre-flight-WP-171-2026-12-28.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `Mummy.MMF`, `HD.MMP` and `HD.MMA`;
  - the scene's case and class, and the room's records;
  - the doorway's seven statements, slot 18 and flags 24 and 25;
  - the ghost, and what overlaps on a shared layer;
  - two damaged copies, byte by byte;
  - the one baseline line that changes.
- [ ] At least 1 GB free on C:. It had 7.1 GB at drafting.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim, off `cebb1bb221` or later and `main`.
      `C:\dev\scummvm` is untouched. The game files' hashes match the
      pre-flight's.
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

## Step 2 — The engine (time-box: 0:10)

- [ ] Scene 15 from `0x14`, through the room scene.
- [ ] The snack rule, `0x4558C0`, for scene 15 only.
- [ ] The two warnings: a statement's exit, an exit set's scene.
- [ ] The exit to 16: its sequence, then the main menu.
- [ ] `snack_give`.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** —

## Step 3 — The checks (time-box: 0:20)

- [ ] The scripted pass, as WP-171 §Scope 8 lists. Shown to fail with scene
      15's snack as every other room's.
- [ ] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [ ] Earlier lines as the pre-flight's F9 says.
- [ ] Frames of the room, both first-click films, the ghost over the gang
      and the toolbar between two snacks, looked at and kept local.
- [ ] The real loop driven once, from the Game Center's snack to the main
      menu and through the ghost, before Jeff's launch.
- [ ] Jeff at a normal launch (WP criterion 6), told the exact steps and
      where each exit is; its log read before it is recorded.
- [ ] The direct-file-API grep finds nothing.

**Outcome:** —

## Step 4 — The PRs (time-box: 0:15, and about 10 minutes for each gate run)

- [ ] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named.
- [ ] First docs PR: the format page and the probe.
- [ ] Fork PR opened.
- [ ] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      F9's line and gaining lines, accepted by Jeff with an accept run. The
      self-hosted runner must be online.
- [ ] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** —

## Definition of done

- Every step's outcome is recorded above.
- WP-171's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-171 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The Pyramid Interior (16), behind this door.
- The Food Fight (19) and the Redemption Game (26), which give snacks.
- The Sphinx Rear (33), whose snack rule is this one with slot 20.
- The Sphinx Front (34), the last Game Center exit not built.

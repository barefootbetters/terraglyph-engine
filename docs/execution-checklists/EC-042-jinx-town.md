---
layout: default
title: "EC-042: WP-168 Jinx Town run sheet"
---

# EC-042: WP-168 *Jinx*'s Town — run sheet

**Paired WP:** [WP-168](../work-packets/WP-168-jinx-town.md)
**Purpose:** Run WP-168 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** Not started.

Decisions D1 and D2 are the WP's, not this sheet's. The time-boxes are the
executing session's own time, set from WP-167's.

---

## Pre-flight

- [ ] WP-168 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-168](../reference/pre-flight-WP-168-2026-12-20.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `Mummy.MMF`, `HD.MMP` and `HD.MMA`;
  - the scene table, and scene 21's case;
  - the Town's records, exits and entrances;
  - op 6 and the clickable's chance;
  - the ghost's sequence;
  - two damaged copies, byte by byte;
  - the line that changes.
- [ ] At least 1 GB free on C:.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim, off `5dfcf524b4` or later and `main`.
      `C:\dev\scummvm` is untouched. The game files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 0:15)

- [ ] `docs/formats/mmfw-scripts.md`: §Scope 1, each fact with its
      address, and hex from *Jinx*.
- [ ] The details the pre-flight leaves to Step 1, settled or named.
- [ ] `Get-MmfwScript.ps1`: 0 faults over *Jinx*, Activity Challenge and
      *Case File #1*.
- [ ] The probe shown to fail on both damaged copies.

**Outcome:**

## Step 2 — The engine (time-box: 0:20)

- [ ] Scene 21, the application's `0x04`, through the room scene.
- [ ] Op 6.
- [ ] The clickable's chance, from the application's common data by slot 3.
- [ ] The exits to 19, 22 and 24: their sequences, then the main menu (D2).
- [ ] The `resource` line for the three chances.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:**

## Step 3 — The checks (time-box: 0:20)

- [ ] At `resource` level 3, the chances equal the probe's.
- [ ] The scripted pass, as WP-168 §Scope 7 lists. Shown to fail with op 6
      doing nothing.
- [ ] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [ ] Earlier lines unchanged, but for the pre-flight's F8.
- [ ] Frames of the Town, its first film, the ghost and `GStownCenter`
      looked at, kept local.
- [ ] The real loop driven once, from the Game Center's exit through the
      gang, the Pharaoh, the ghost and the exits, before Jeff's launch.
- [ ] Jeff at a normal launch (WP criterion 6), told the exact steps.
- [ ] The direct-file-API grep finds nothing.

**Outcome:**

## Step 4 — The PRs (time-box: 0:15, and about 10 minutes for each gate run)

- [ ] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named.
- [ ] First docs PR: the format page and the probe.
- [ ] Fork PR opened.
- [ ] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      the pre-flight's line, accepted by Jeff with an accept run. The
      self-hosted runner must be online.
- [ ] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:**

## Definition of done

- Every step's outcome is recorded above.
- WP-168's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-168 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The Pizzeria, the Rug Booth and the Food Fight, the Town's other exits.
- The Pyramid Entrance's and the Sphinx Front's ghosts.
- `theTownCenterTimeoutStatements` (534), which no record points to.

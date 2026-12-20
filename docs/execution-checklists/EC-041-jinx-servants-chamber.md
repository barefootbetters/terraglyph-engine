---
layout: default
title: "EC-041: WP-167 Jinx Servants Chamber run sheet"
---

# EC-041: WP-167 *Jinx*'s Servants Chamber — run sheet

**Paired WP:** [WP-167](../work-packets/WP-167-jinx-servants-chamber.md)
**Purpose:** Run WP-167 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not started.

Decisions D1 to D3 are the WP's, not this sheet's. The time-boxes are the
executing session's own time, set from WP-163's.

---

## Pre-flight

- [ ] WP-167 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1 to D3 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-167](../reference/pre-flight-WP-167-2026-12-19.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `Mummy_01.MMF`, `HD.MMP` and `HD.MMA`;
  - scene 18's case, `GenericScene` and its vtables;
  - both rooms' records;
  - the map's statements and sequences;
  - ops 17, 18 and 19;
  - the Diary and Daphne;
  - two damaged copies, byte by byte;
  - the lines that change.
- [ ] At least 1 GB free on C:.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds WP-166 (`5d7f10a5dc`), and the game files' hashes match the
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

- [ ] Scene 18: the room by flag 78, through a `GenericScene` room scene.
- [ ] Ops 17, 18 and 19.
- [ ] A snack's flag 5 in the Game Center only.
- [ ] The exit to 16: its sequence, then the main menu (D2).
- [ ] The two console commands (D1).
- [ ] The `resource` lines for the 28 `GenericScene`s.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:**

## Step 3 — The checks (time-box: 0:20)

- [ ] At `resource` level 3, the `GenericScene` lines equal the probe's.
- [ ] The scripted pass, as WP-167 §Scope 8 lists. Shown to fail with op 17
      not adding to the list.
- [ ] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [ ] Earlier lines unchanged, but for the pre-flight's F9.
- [ ] Frames of both rooms, the map's film and the Diary's looked at, kept
      local.
- [ ] The real loop driven once, from the console command through the map,
      the Diary, Daphne and the exit, before Jeff's launch.
- [ ] Jeff at a normal launch (WP criterion 6), told the exact steps.
- [ ] The direct-file-API grep finds nothing.

**Outcome:**

## Step 4 — The PRs (time-box: 0:15, and about 7 minutes for each gate run)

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
- WP-167's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-167 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The Pyramid Interior and Entrance, the way to this room.
- How the charcoal rubbing is made.
- The other 27 `GenericScene` rooms, which the room scene now serves.

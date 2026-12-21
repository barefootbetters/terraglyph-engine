---
layout: default
title: "EC-043: WP-169 Jinx Pizzeria run sheet"
---

# EC-043: WP-169 *Jinx*'s Pizzeria — run sheet

**Paired WP:** [WP-169](../work-packets/WP-169-jinx-pizzeria.md)
**Purpose:** Run WP-169 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** Not started.

Decision D1 is the WP's, not this sheet's. The time-boxes are the executing
session's own time, set from WP-168's.

---

## Pre-flight

- [ ] WP-169 is 📝 Drafted on `main`, and nobody else holds it: no other
      PR, branch or worktree in this repo or the fork names it.
- [x] D1 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-169](../reference/pre-flight-WP-169-2026-12-20.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `Mummy.MMF`, `HD.MMP` and `HD.MMA`;
  - every scene case's test, field and constructor;
  - the two rooms' records, exits, entrances and logic;
  - where snacks come from;
  - two damaged copies, byte by byte;
  - the line that changes.
- [ ] At least 1 GB free on C:.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim, off `3844cccfd7` or later and `main`.
      `C:\dev\scummvm` is untouched. The game files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 0:15)

- [ ] `docs/formats/mmfw-scripts.md`: §Scope 1, each fact with its
      address, and hex from *Jinx*.
- [ ] The two corrections made where the page states the old fact.
- [ ] The details the pre-flight leaves to Step 1, settled or named.
- [ ] `Get-MmfwScript.ps1`: 0 faults over *Jinx*, Activity Challenge and
      *Case File #1*, and every earlier CSV unchanged.
- [ ] The probe shown to fail on both damaged copies.

**Outcome:**

## Step 2 — The engine (time-box: 0:20)

- [ ] Scene 24, `0x44` or `0x48` by items 0 and 1, through the room scene.
- [ ] The two warnings: an unknown item, an unknown label.
- [ ] The exits to 25 and 26: their sequences, then the main menu.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:**

## Step 3 — The checks (time-box: 0:20)

- [ ] The scripted pass, as WP-169 §Scope 6 lists. Shown to fail with the
      room always built from `0x48`.
- [ ] The two damaged copies: each warns naming the object, and nothing
      crashes.
- [ ] Earlier lines unchanged, but for the pre-flight's F9.
- [ ] Frames of both rooms, their first films, the napkin before and after,
      and the sign looked at, kept local.
- [ ] The real loop driven once, from the Game Center through the Town, the
      napkin and back, then the Turnbuckles, before Jeff's launch.
- [ ] Jeff at a normal launch (WP criterion 6), told the exact steps, the
      console command included.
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
- WP-169's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-169 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The Redemption Game, the bottle game and the Food Fight.
- The Rug Booth, which the item rule serves with one more row.
- The rooms with a class of their own: 15, 20, 31 and 33.

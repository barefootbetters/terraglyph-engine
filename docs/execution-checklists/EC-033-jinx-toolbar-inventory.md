---
layout: default
title: "EC-033: WP-159 Jinx toolbar and inventory run sheet"
---

# EC-033: WP-159 *Jinx*'s toolbar and inventory — run sheet

**Paired WP:** [WP-159](../work-packets/WP-159-jinx-toolbar-inventory.md)
**Purpose:** Run WP-159 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not run.

Decisions D1 and D2 are the WP's, not this sheet's. Where a step depends on
one, it names it.

---

## Pre-flight

- [ ] WP-159 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [ ] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [ ] Pre-flight run, verdict READY
      ([pre-flight-WP-159](../reference/pre-flight-WP-159-2026-12-14.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `HD.MMA` and `HD.MMP`;
  - the toolbar's record, its types and its refresh;
  - the toolbar's IDs and what each one does;
  - the inventory, snack and help states;
  - the hints as `HD.MMA` sounds;
  - ops 7, 8, 10 and 12;
  - where the items, the snack count and the Diary sit in the save;
  - two damaged copies, byte by byte, both past byte 5,000;
  - the lines that change.
- [ ] At least 1 GB free on C:.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds WP-158's merge, and the game files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 1:15)

- [ ] WP-159 §Scope 1 in `mmfw-scripts.md`, each with its address: the
      toolbar's record and types, the IDs and clicks, the three states, tag
      12's lines, ops 7, 8, 10 and 12, the hints as sounds. Hex from
      *Jinx*.
- [ ] The details the pre-flight leaves to Step 1, settled or named.
- [ ] `Get-MmfwScript.ps1` checks §Scope 2, with 0 faults on all three
      titles.
- [ ] The probe shown to fail on both damaged copies.

**Outcome:** _not run_

## Step 2 — The toolbar, its buttons and the ops (time-box: 2:00)

- [ ] The toolbar built from tag 9 and drawn; the Mystery Machine opens and
      shuts it; the refresh shows the items, the snack count and the Diary.
- [ ] The buttons by ID; the main menu button's sound, save and menu;
      Suspects and Clues, and the Diary, per D1.
- [ ] Ops 7 (with its pairs and the toolbar), 8, 10 and 12.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** _not run_

## Step 3 — The states and the checks (time-box: 2:30)

- [ ] The inventory state: the item's cursor, the pool first, else tag
      12's next line and the item back.
- [ ] The snack state and the help state, with Scrappy talking (D2).
- [ ] At `resource` level 3, the lines for the newly checked types equal
      the probe's.
- [ ] The scripted pass at `graphics` level 3, as WP-159 §Scope 8 lists.
      Shown to fail with the snack state taking Fred.
- [ ] The two damaged copies: each warns naming the object, and the room
      carries on without crashing.
- [ ] WP-158's lines unchanged, but for the pre-flight's F11.
- [ ] Jeff at a normal launch (WP criterion 6), told the exact steps.
- [ ] The direct-file-API grep finds nothing.

**Outcome:** _not run_

## Step 4 — The PRs (time-box: 0:45)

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
- WP-159's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-159 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- _none yet_

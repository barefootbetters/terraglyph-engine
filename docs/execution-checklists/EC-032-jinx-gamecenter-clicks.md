---
layout: default
title: "EC-032: WP-158 Jinx Game Center clicks run sheet"
---

# EC-032: WP-158 *Jinx*'s Game Center: clicks, exits and the idle timer — run sheet

**Paired WP:** [WP-158](../work-packets/WP-158-jinx-gamecenter-clicks.md)
**Purpose:** Run WP-158 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not run.

Decisions D1 and D2 are the WP's, not this sheet's. Where a step depends on
one, it names it.

---

## Pre-flight

- [ ] WP-158 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [ ] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [ ] Pre-flight run, verdict READY
      ([pre-flight-WP-158](../reference/pre-flight-WP-158-2026-12-14.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA`,
    `HD.MMA` and `HD.MMP`;
  - the room's states and each click's handler;
  - the exit choice and the Scooby Snack rule;
  - the avatar's answer and the clickables;
  - the ushabti's statement, sequence and startup sequence;
  - ops 7, 10, 13 and 14;
  - the idle timer and the tags it reads;
  - where the items sit in the save;
  - two damaged copies, byte by byte, both past byte 5,000;
  - the lines that change.
- [ ] At least 1 GB free on C:.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds WP-157's merge, and the game files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 1:15)

- [ ] WP-158 §Scope 1 in `mmfw-scripts.md`, each with its address: the
      states, the clicks, the exits, the avatar's answer, the clickables
      and tag 7, ops 7, 10, 13 and 14, `Dialog`, `CharacterWithSound`,
      `SequenceIDs`, the idle timer. Hex from *Jinx*.
- [ ] The details the pre-flight leaves to Step 1, settled or named.
- [ ] `Get-MmfwScript.ps1` checks §Scope 2, with 0 faults on all three
      titles.
- [ ] `-Idle <seed>,<ticks>` prints the Game Center's picks.
- [ ] The probe shown to fail on both damaged copies.

**Outcome:** _not run_

## Step 2 — The states, the clicks and the ops (time-box: 2:00)

- [ ] The normal, sequence and leave states; a click during a sequence
      does nothing.
- [ ] The exits, the gang, the clickables, and the still pictures and
      animations, each through the logic pool first.
- [ ] Ops 7, 13 and 14; op 10 and op 7's toolbar logged by name and
      skipped; an item op 7 pairs warns.
- [ ] The exits: the Scooby Snack rule, the exit sequence, then D1.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** _not run_

## Step 3 — The idle timer and the checks (time-box: 2:00)

- [ ] The idle timer as `0x42FF30` runs it (D2).
- [ ] At `resource` level 3, the lines for the newly checked types equal
      the probe's.
- [ ] The scripted pass at `graphics` level 3, as WP-158 §Scope 8 lists.
      Its idle picks equal `-Idle`'s from the same seed. Shown to fail with
      the exit's first-time check reversed.
- [ ] The two damaged copies: each warns naming the object, and the room
      carries on without crashing.
- [ ] WP-157's lines unchanged, but for the pre-flight's four.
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
- WP-158's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-158 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- _none yet_

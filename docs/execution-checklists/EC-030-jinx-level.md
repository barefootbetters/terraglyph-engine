---
layout: default
title: "EC-030: WP-156 Jinx Level scene run sheet"
---

# EC-030: WP-156 *Jinx*'s Level scene and the new mystery — run sheet

**Paired WP:** [WP-156](../work-packets/WP-156-jinx-level.md)
**Purpose:** Run WP-156 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not run.

Decisions D1 and D2 are the WP's, not this sheet's. Where a step depends on
one, it names it.

---

## Pre-flight

- [x] WP-156 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md) (2026-12-13).
- [x] Pre-flight run, verdict READY once WP-155's fork PR is merged
      ([pre-flight-WP-156-2026-12-13](../reference/pre-flight-WP-156-2026-12-13.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP` and `Mummy.MMA`;
  - the click (F1) and the mystery's steps in order (F2);
  - the generator and the decks (F3);
  - the clues and suspects, with enough clues at every level (F4);
  - the music (F5) and the seeds in the self-test (F6);
  - the two damaged copies, byte by byte, both past byte 5,000 (F7);
  - the lines that change (F8).
- [ ] Fork [barefootbetters/scummvm#140](https://github.com/barefootbetters/scummvm/pull/140)
      (WP-155) reads `MERGED`.
- [ ] At least 1 GB free on C:.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds #140's merge, and the four files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 1:00)

- [ ] `LevelScene`, `ClueList`, `ClueInformation`, `SuspectList` and
      `SuspectInformation` in `mmfw-scripts.md`, each field with its
      address. The scene's buttons, voices and click (F1); the mystery
      (F2); the generator and decks (F3); the `Culprit` key. Hex from
      *Jinx*, and Activity Challenge's `LevelScene`.
- [ ] `Get-MmfwScript.ps1` shows the five types with `-Name`, and checks
      them: references land and name the right type, suspects 0–5 with a
      `SuspectInformation`, level rules 0–2, enough clues at every level
      (F4). 0 faults on *Jinx* and Activity Challenge.
- [ ] Under D1 (a): the probe recomputes a mystery from a level and its
      seeds.
- [ ] The probe shown to fail on both of F7's damaged copies.

**Outcome:** _not run_

## Step 2 — The mystery (time-box: 1:30)

- [ ] `mmfw_mystery`: the generator and the decks as F3 says, and F2's
      steps in order, per D1. Seeds from the engine's `RandomSource` under
      D1 (a).
- [ ] The `culprit` setting per D2.
- [ ] The save holds slots 3 and 7–20, and reads them back.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** _not run_

## Step 3 — The Level scene (time-box: 2:00)

- [ ] Scene 3 in `runGen2()`: the background, the three buttons and their
      voices; the Sign In music still playing; the volumes ScummVM's.
- [ ] The click: slot 3, the wait cursor, no more clicks, the mystery, the
      save, then a warning naming scene 12, the Game Center, and the menu,
      signed in.
- [ ] At `resource` level 3, the lines for the five types equal the
      probe's.
- [ ] The scripted pass at `graphics` level 3, as WP-156 §Scope 6 lists:
      each voice, a mystery at each level checked against every rule, the
      save read back, every player deleted. Shown to fail with the level
      rule reversed.
- [ ] Under D1 (a), the probe recomputes each of the pass's mysteries from
      its logged seeds. Under D2 (a), each `culprit` name gives that
      culprit.
- [ ] F7's two copies: each warns naming the object, and the scene still
      works without crashing.
- [ ] WP-152's to WP-154's lines unchanged; WP-155's change only as F8
      says.
- [ ] `mms_info` shows the five types; `mystery` prints the player's
      mystery. Run at Jeff's launch, since the console needs a window.
- [ ] Jeff at a normal launch (WP criterion 7).
- [ ] The direct-file-API grep finds nothing.

**Outcome:** _not run_

## Step 4 — The PRs (time-box: 0:45)

- [ ] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named. *Jinx*'s run time recorded.
- [ ] First docs PR: the format page and the probe.
- [ ] Fork PR opened.
- [ ] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      F8's lines, accepted by Jeff with an accept run. The self-hosted
      runner must be online.
- [ ] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** _not run_

## Definition of done

- Every step's outcome is recorded above.
- WP-156's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-156 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- _none yet_

---
layout: default
title: "EC-031: WP-157 Jinx Game Center run sheet"
---

# EC-031: WP-157 *Jinx*'s Game Center and the room engine — run sheet

**Paired WP:** [WP-157](../work-packets/WP-157-jinx-gamecenter.md)
**Purpose:** Run WP-157 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not run.

Decisions D1 and D2 are the WP's, not this sheet's. Where a step depends on
one, it names it.

---

## Pre-flight

- [ ] WP-157 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [ ] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [ ] Pre-flight run, verdict READY
      ([pre-flight-WP-157](../reference/pre-flight-WP-157-2026-12-13.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`, `Mummy.MMA` and
    the four `.MMF` films;
  - every `CommonInteractionScene` tag's handler;
  - every `Sequence` op's fields, and the ones in scope;
  - the entrance choice and the silent sequences;
  - `Avatar`, `AvatarInstance`, `LipsPicture` and `Dialog`, and the
    lip-sync table;
  - where the per-scene bytes and flags sit in the save;
  - two damaged copies, byte by byte, both past byte 5,000;
  - the lines that change.
- [ ] At least 1 GB free on C:.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds WP-156's merge, and the game files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 1:30)

- [ ] The types in WP-157 §Scope 1 in `mmfw-scripts.md`, each field with
      its address: every room tag, every sequence op, the arrival and the
      lip-sync. Hex from *Jinx*, Activity Challenge and *Case File #1*.
- [ ] `Get-MmfwScript.ps1` shows the new types with `-Name`, and checks
      them: references land and name the right type, every op known with
      a value of the right kind, every avatar ID a room plays is placed in
      it, every sequence set's sequences land. 0 faults on all three
      titles.
- [ ] The probe computes an avatar's mouths over a sound.
- [ ] The probe shown to fail on both damaged copies.

**Outcome:** _not run_

## Step 2 — The sequence player and the avatars (time-box: 2:30)

- [ ] `mmfw_sequence`: the ops in scope as `0x440490` runs them; the others
      logged by name and skipped. The silent mode.
- [ ] Avatars: standing, saying a sound with lip-sync, playing an
      animation.
- [ ] Films per D1.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** _not run_

## Step 3 — The Game Center (time-box: 2:30)

- [ ] Scene 12 in `runGen2()`: the room from its record; the music; the
      gang; the still pictures and animations; the clickables and exits as
      regions. Tags out of scope read, checked and logged.
- [ ] The arrival: the first arrival or the entrance, chosen as `0x437230`
      does; then the room per D2.
- [ ] The per-scene bytes and flags saved with the player and read back.
- [ ] At `resource` level 3, the lines for the new types equal the probe's.
- [ ] The scripted pass at `graphics` level 3, as WP-157 §Scope 8 lists.
      Shown to fail with the first-visit check reversed.
- [ ] Each speaker's mouths over a line equal the probe's.
- [ ] The two damaged copies: each warns naming the object, and the room
      still opens without crashing.
- [ ] WP-152's to WP-155's lines unchanged; WP-156's change only as the
      pre-flight says.
- [ ] `mms_info` shows the new types; `seq_play` runs a sequence. Run at
      Jeff's launch, since the console needs a window.
- [ ] Jeff at a normal launch (WP criterion 7), told the exact steps: a
      new name, Play, a level.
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
- WP-157's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-157 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- _none yet_

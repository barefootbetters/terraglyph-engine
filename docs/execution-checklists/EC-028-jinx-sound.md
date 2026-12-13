---
layout: default
title: "EC-028: WP-154 Jinx Sound scene run sheet"
---

# EC-028: WP-154 *Jinx*'s Sound scene and the sliders — run sheet

**Paired WP:** [WP-154](../work-packets/WP-154-jinx-sound.md)
**Purpose:** Run WP-154 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not run.

Decisions D1 and D2 are the WP's, not this sheet's. Where a step depends on
one, it names it.

---

## Pre-flight

- [x] WP-154 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md) (2026-12-12).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-154-2026-12-12](../reference/pre-flight-WP-154-2026-12-12.md)).
      It records:
  - the pin, and the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP`,
    `Mummy.MMA` and `HD.MMP`;
  - the fields the code reads, and no music to play (F1);
  - the move and release callbacks (F2);
  - the value's formula and rounding (F3);
  - each sample's mixer type (F4);
  - the two damaged copies, byte by byte, both past byte 5,000 (F7).
- [ ] At least 1 GB free on C:.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip is `a07ca78e13` or later, and the five files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 1:00)

- [ ] `SoundScene` and `Slider` in `mmfw-scripts.md`: each field with its
      address (F1), the drag rule and callbacks (F2), the value (F3),
      `SceneSoundMenu`'s callbacks and click, and the volume slots with their
      defaults. Hex from *Jinx* and Activity Challenge.
- [ ] `Get-MmfwScript.ps1` shows both types with `-Name`, the slider with its
      groove, knob and cursor named. It checks the Sound scene's objects in
      both titles, 0 faults.
- [ ] The probe shown to fail on both of F7's damaged copies.

**Outcome:** _not run_

## Step 2 — The slider (time-box: 1:15)

- [ ] The slider, per F2 and F3: the knob at its value's place; pressed,
      moved along the groove held between its ends, released; a move
      callback and a release callback; the value truncated as the game's.
- [ ] A slider that fails its check (ends not left to right on one level,
      or a knob that doesn't decode) is warned of, naming it, and left out.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** _not run_

## Step 3 — The Sound scene (time-box: 1:45)

- [ ] Scene 9 in `runGen2()`: the background, the vase and the three
      sliders, by layer. The vase goes to scene 8, with cursor 151 and the
      buttons locked as the game does.
- [ ] Volumes per D1: each knob starts from ScummVM's volume ×4. Music is
      set as its knob moves, dialog and effects on release, each with its
      sample. A volume is written only from a callback (F3). No music plays
      (D2, F1).
- [ ] At `resource` level 3, the scene's and the sliders' lines equal the
      probe's.
- [ ] The scripted pass at `graphics` level 3: opened from the menu's Sound;
      each knob pressed, dragged past both ends and released, logging its x
      and value, the scene's MD5, the volume set and the sample played; the
      vase to scene 8. The three volumes are restored at the end. Shown to
      fail with two sliders' volumes swapped.
- [ ] F7's two copies: each warns naming `theMusicSlider`, and the scene
      opens without it and doesn't crash.
- [ ] WP-152's and WP-153's lines unchanged (F5).
- [ ] `mms_info` shows `SoundScene` and `Slider`. Run at Jeff's launch,
      since the console needs a window.
- [ ] Jeff at a normal launch (WP criterion 6).
- [ ] The direct-file-API grep finds nothing.

**Outcome:** _not run_

## Step 4 — The PRs (time-box: 0:45)

- [ ] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named. *Jinx*'s run time recorded.
- [ ] Fork PR opened.
- [ ] Its `terraglyph-selftest` check is green, with *Jinx* only gaining
      lines. If a baseline line changed anyway, Jeff accepted it with an
      accept run. The self-hosted runner must be online.
- [ ] Jeff merged it.
- [ ] Docs PR: the format page, the probe, the WP's Result, WORK_INDEX and
      this sheet. Jeff merged it.

**Outcome:** _not run_

## Definition of done

- Every step's outcome is recorded above.
- WP-154's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-154 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- _none yet_

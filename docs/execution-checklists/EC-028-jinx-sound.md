---
layout: default
title: "EC-028: WP-154 Jinx Sound scene run sheet"
---

# EC-028: WP-154 *Jinx*'s Sound scene and the sliders — run sheet

**Paired WP:** [WP-154](../work-packets/WP-154-jinx-sound.md)
**Purpose:** Run WP-154 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** run 2026-12-12. All four steps done. `mms_info` wasn't run at Jeff's launch.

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
- [x] At least 1 GB free on C: (41.5 GB).
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip is `a07ca78e13` or later, and the five files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 1:00)

- [x] `SoundScene` and `Slider` in `mmfw-scripts.md`: each field with its
      address (F1), the drag rule and callbacks (F2), the value (F3),
      `SceneSoundMenu`'s callbacks and click, and the volume slots with their
      defaults. Hex from *Jinx* and Activity Challenge.
- [x] `Get-MmfwScript.ps1` shows both types with `-Name`, the slider with its
      groove, knob and cursor named. It checks the Sound scene's objects in
      both titles, 0 faults.
- [x] The probe shown to fail on both of F7's damaged copies.

**Outcome:** done 2026-12-12.

- The probe checks `SoundScene`'s and `Slider`'s references, and that
  each groove is level and runs left to right. It writes
  `<archive>.sound.csv`.
- Three titles: 0 faults. Sound objects: *Jinx* 4/4, Activity Challenge
  4/4, *Case File #1* 0/0. The reference counts are 558, 340 and 274,
  against 547, 329 and 274 before.
- bad-groove: `FAIL Mummy.mms 1502 theMusicSlider: the groove from (505,
  281) to (305, 281) isn't level and left to right`, exit 1.
- bad-knob: `FAIL … record 0 at 10: resource 0x0000082B is member 2091 of
  Mummy.MMP, which has 2091`, exit 1.
- `Mummy.mms.scripts.csv` is unchanged from WP-153's.

## Step 2 — The slider (time-box: 1:15)

- [x] The slider, per F2 and F3: the knob at its value's place; pressed,
      moved along the groove held between its ends, released; a move
      callback and a release callback; the value truncated as the game's.
- [x] A slider that fails its check (ends not left to right on one level,
      or a knob that doesn't decode) is warned of, naming it, and left out.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** done 2026-12-12. `MmfwSlider` is in `mmfw_input.{h,cpp}`, as
the scope lock allows. The build's two warnings are upstream's
(`engines/gob/dataio.cpp`, `audio/mac/halestorm.cpp`); none is in
`engines/terraglyph/`.

## Step 3 — The Sound scene (time-box: 1:45)

- [x] Scene 9 in `runGen2()`: the background, the vase and the three
      sliders, by layer. The vase goes to scene 8, with cursor 151 and the
      buttons locked as the game does.
- [x] Volumes per D1: each knob starts from ScummVM's volume ×4. Music is
      set as its knob moves, dialog and effects on release, each with its
      sample. A volume is written only from a callback (F3). No music plays
      (D2, F1).
- [x] At `resource` level 3, the scene's and the sliders' lines equal the
      probe's.
- [x] The scripted pass at `graphics` level 3: opened from the menu's Sound;
      each knob pressed, dragged past both ends and released, logging its x
      and value, the scene's MD5, the volume set and the sample played; the
      vase to scene 8. The three volumes are restored at the end. Shown to
      fail with two sliders' volumes swapped.
- [x] F7's two copies: each warns naming `theMusicSlider`, and the scene
      opens without it and doesn't crash.
- [x] WP-152's and WP-153's lines unchanged (F5).
- [ ] `mms_info` shows `SoundScene` and `Slider`. Run at Jeff's launch,
      since the console needs a window.
- [x] Jeff at a normal launch (WP criterion 6): "the sound scene worked"; his log and the saved volumes agree.
- [x] The direct-file-API grep finds nothing.

**Outcome:** done 2026-12-12, except Jeff's launch check and `mms_info`,
which runs at his launch.

- All 4 `slider` and `sound scene` lines equal the probe's CSV. A log
  with one knob member edited fails the comparison.
- The pass logs `23 events, 0 failed`, from volumes 192, 128 and 64
  (knobs at 455, 405 and 355).
  - Each knob reads 0 at x 305 past the left end and 1024 at x 505 past the
    right, and keeps its groove's y when dragged 40 below.
  - Music's volume follows each move: 0, 256, 64, 96. Dialog's and
    effects' don't move until release, then read 96.
  - The dialog sample, `Level_Spooky.AIF`, plays as speech, and the
    effects sample, `RGbuttonHit.AIF`, as an effect, each at mixer
    volume 96.
  - The vase clicks to scene 8 (previous 9) with cursor 151 and the
    buttons locked, and after that a knob takes no press.
  - The volumes after closing are the same as before it, and are put back.
- With dialog and effects swapped in `kSliderVolumeKeys`: `13 failed`.
  Reverted and rebuilt: `0 failed`.
- bad-groove and bad-knob each warn naming `theMusicSlider`, open with 2
  of 3 sliders, and end at `self-test done`, exit 0.
- Against WP-153's run, every *Jinx* line is kept in order, and 81 are
  added.

## Step 4 — The PRs (time-box: 0:45)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named. *Jinx*'s run time recorded.
- [x] Fork PR opened.
- [x] Its `terraglyph-selftest` check is green, with *Jinx* only gaining
      lines. If a baseline line changed anyway, Jeff accepted it with an
      accept run. The self-hosted runner must be online.
- [x] Jeff merged it.
- [x] Docs PR: the format page, the probe, the WP's Result, WORK_INDEX and
      this sheet. Jeff merged it.

**Outcome:** done.

- Local gate: PASS. Showdown (78 s) and Phantom (73 s): 0 changed, 0
  added. *Jinx*: 18 s.
- Fork PR [barefootbetters/scummvm#139](https://github.com/barefootbetters/scummvm/pull/139)
  passed its `terraglyph-selftest` check (run 49059452301) and is merged
  (`f1edfebee5`). Docs PR
  [barefootbetters/terraglyph-engine#433](https://github.com/barefootbetters/terraglyph-engine/pull/433)
  merged (`adae6f8`).

## Definition of done

- Every step's outcome is recorded above.
- WP-154's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-154 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- `tools/Check-ScummvmStyle.ps1` flags `engines/terraglyph/story_check.cpp`,
  which doesn't end with a newline. It predates this packet.

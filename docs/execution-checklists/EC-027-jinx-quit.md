---
layout: default
title: "EC-027: WP-153 Jinx Quit scene run sheet"
---

# EC-027: WP-153 *Jinx*'s Quit scene and the animation steps — run sheet

**Paired WP:** [WP-153](../work-packets/WP-153-jinx-quit.md)
**Purpose:** Run WP-153 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** done, 2026-12-12. Both PRs merged.

Decisions D1–D3 are the WP's, not this sheet's. Where a step depends on one,
it names it.

---

## Pre-flight

- [x] WP-153 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1–D3 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md) (2026-12-12).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-153-2026-12-12](../reference/pre-flight-WP-153-2026-12-12.md)).
      It records:
  - the pin, and the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP` and
    `HD.MMA`;
  - `QuitScene`'s fields and `SceneQuit`'s callbacks and click (F1);
  - the scene numbers 4, 8 and 50, and the previous scene at `+0x188` (F2);
  - every op of the step format by field and slot, and the counts by title
    (F3);
  - `QUITscooby`'s labels, and the op 10 that ends each line (F4);
  - the two damaged copies, byte by byte, both past byte 5,000 (F7).
- [x] At least 1 GB free on C:. 41.6 GB.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip is `ce74637244` or later, and the four files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 1:15)

- [x] `QuitScene` and `Animation` in `mmfw-scripts.md`: each field with its
      address, ops 5–15 by slot (F3), `SceneQuit`'s callbacks, the scene
      numbers and `SceneExitGame`. Hex from at least two archives.
- [x] `Get-MmfwScript.ps1` shows both types with `-Name`, an animation as its
      steps and labels. It checks every animation in all three titles: 134,
      52 and 105, 0 faults.
- [x] The probe shown to fail on both of F7's damaged copies.

**Outcome:** done, 2026-12-12.

- **Claims.** WP-153 had no `wp-153-*` branch in the fork, and no open PR
  but fork #12 and classics #123. Fork worktree
  `scummvm-wp-153-jinx-quit` at `ce74637244`, docs worktree
  `wp-153-jinx-quit-exec` from `main @ cf7ec29`, both pushed. The four
  files' SHA-256s equal the pre-flight's.
- **The probe:** *Jinx* 134/134, Activity Challenge 52/52, *Case File #1*
  105/105 animations pass, 0 faults, exit 0. Each passing animation gets a
  row in `<archive>.animations.csv`: index, name, steps, sprites,
  channels, labels and the MD5 of its steps as text. `QUITscooby`: 159
  steps, 2 sprites, 1 channel, labels `1|2|145|146|147|148|32767`.
- **A finding.** Activity Challenge's `CFTelevator` (object 152) jumps at
  step 41 to label 1, which no frame has. By `0x406C00` that ends the
  animation, so the probe notes it rather than failing it.
- **The damaged copies** fail, each naming the step, with exit 1:
  - bad-op: `step 12: op 16, which the runner doesn't have (5-15)`;
  - bad-pict: `step 12: resource 0x0000082B is member 2091 of Mummy.MMP, which has 2091`.
- **Decompiled this session** (Ghidra, headless): `0x407100`, `0x407150`,
  `0x407240`, `0x407290`, `0x4072E0`, `0x406C00`, `0x406CB0`,
  `0x407470`, `0x406290` and `0x4117D0`. They confirm F3. Op 10 leaves
  its callback registered, and a label search that misses ends the
  animation.

## Step 2 — The step player (time-box: 2:00)

- [x] The player, per D2: the header's sprites and channels; ops 5–11;
      ops 12–15 warned on; labels, holds, repeats and keyed callbacks; one
      sound handle per channel.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.
- [x] A headless *Jinx* run: the engine's line for each of the 134 animations
      equals the probe's, and the compare is shown to fail on an edited log
      first.
- [x] F7's two copies: each warns naming `QUITscooby` and the step, and
      doesn't crash.

**Outcome:** done, 2026-12-12.

- **The player** is `MmfwAnimation` and `MmfwAnimPlayer` in the new
  `engines/terraglyph/mmfw_anim.{h,cpp}`. Each step's check mirrors the
  probe's. A faulty step is warned of at load and skipped.
- **The build.** The first link failed on `MmfwAnimation::kEndLabel`, a
  static constant passed by reference, so it is copied to a local first.
  After that, `make` exits 0 with no error or warning from
  `engines/terraglyph/`.
- **The comparison.** All 134 of the engine's `animation` lines equal
  `Mummy.mms.animations.csv`: 134 equal, 0 differ, 0 missing, 0 extra,
  exit 0. With one MD5 in the log edited (`QUITscooby`'s), it reports 133
  equal and 1 differ, and exits 1. The first compare also counted the 88
  `animation QUITscooby, step …` sound and key lines as extra, so its
  pattern was narrowed to `animation <file>.mms <index> <name> steps`.
- **The damaged copies.** Each run logs `animation Mummy.mms 1506
  QUITscooby FAIL: step 12: …` and `WARNING: MMFW Mummy.mms: animation
  QUITscooby, step 12: …; the step is skipped`, then runs the Quit scene's
  pass to `self-test done`, exit 0. The engine words bad-pict's fault its
  own way (`picture 0x0000082B is in no open pictures archive, or past its
  last member`), not as the probe does. The self-test gate fails both runs
  on the `FAIL` lines, as it should.
- **A fix found here.** The first run logged `ManagedSurface::blendBlitFrom
  only accepts RGBA32!` for each picture with alpha, and drew none of them:
  `blendBlitFrom()` takes only `BlendBlit`'s own pixel format, which isn't
  the one the pictures decode to. WP-152's menu never met it, because its
  pictures are opaque. The scenes now blend with their own source-over-
  destination loop (`drawPicture()` in `mmfw_input.cpp`). The menu's lines
  are unchanged.

## Step 3 — Scenes and the Quit scene (time-box: 2:00)

- [x] Scenes by number, per D3: next and previous kept; 8 the menu, 4 Quit,
      50 the end; any other number warns, and the scene stays.
- [x] The Quit scene: the background, Yes and No, and `QUITscooby` at layer
      201. Labels 146, 145 and 2 on enter and leave. 147 or 148 on a click,
      with the buttons locked. On op 10 key 0, No goes back to the previous
      scene, and Yes ends the game per D1.
- [x] WP-152's input-pass lines unchanged (F5).
- [x] The scripted pass logs each label's frames, as composed-scene MD5s, and
      the events with the label each starts and where each click ends. It
      is shown to fail with two labels swapped.
- [ ] `mms_info` shows `QuitScene` and `Animation`. Run at Jeff's launch,
      since the console needs a window.
- [x] Jeff at a normal launch (WP criterion 6).
- [x] The direct-file-API grep finds nothing.

**Outcome:** done, 2026-12-12, but for `mms_info` at a launch.

- **Jeff's launch**, two runs: "yes the quit worked" and "No worked too,
  menu came back". The logs show the menu's Quit to scene 4, label 146
  over Yes and 145 over No, Yes's line to key 0 at step 79 and scene 50
  (the log closed a second later), and No's to key 0 at step 155 and back
  to scene 8. `mms_info` wasn't run at either launch.

- **The pass** (`quit scene` lines, after WP-152's): opened from the menu's
  button 1 (Quit) to scene 4, previous 8. Off the buttons, label 0 and
  cursor 100. Yes under the mouse starts 146 (`QUITeyes_02`), No 145
  (`QUITeyes_03`), and leaving either starts 2 (`QUITeyes_01`), each with
  `pawOpenCursor`. No's click starts 148 and locks the buttons: 30 frames
  of `BKGD_QuitMask` and the lip frames, then op 10 key 0 at step 154,
  to scene 8, previous 4. Yes under the mouse after that starts nothing.
  Reopened, Yes's click starts 147: 18 frames, then key 0 at step 78; the
  save step is skipped, since no player is signed in, and it goes to
  scene 50. The pass ends `8 events, 60 frames, 0 failed`.
- **Labels swapped.** With 145 and 146 exchanged in `MmfwQuitScene`, the
  pass logs `FAIL, Yes under the mouse … started label 145, not 146` and
  the same for No, and `2 failed`. The gate fails that run. Reverted and
  rebuilt.
- **F5.** The local gate shows no *Jinx* line changed, so WP-152's
  `menu input` lines are as they were.
- **The grep.** A case-sensitive `git grep -nE
  '(fopen|std::ifstream|CreateFile[AW]?)' -- engines/terraglyph/` finds
  nothing. A case-insensitive search matches `shelfOpen` in
  `wizards_check.cpp`, which isn't a file API.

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

**Outcome:** done, 2026-12-12.

- **Local gate** against the base's baseline (`ce74637244`): *Showdown*
  87 s and *Phantom* 65 s, 0 changed, 0 added. *Jinx* 17 s, 0 changed,
  304 added: the 134 `animation` lines, `animation check`, the `quit
  scene` lines and the player's sound and key lines.
- **Fork PR** [barefootbetters/scummvm#138](https://github.com/barefootbetters/scummvm/pull/138),
  commit `48f2a21318`. Its `terraglyph-selftest` passed (run
  49025345288): Showdown 83 s, Phantom 69 s, Jinx 18 s, with the same line
  counts as the local gate. Jeff merged it as `a07ca78e13`.
- **Docs PR** [barefootbetters/terraglyph-engine#429](https://github.com/barefootbetters/terraglyph-engine/pull/429), merged by Jeff as `b2198f3`.

## Definition of done

- Every step's outcome is recorded above.
- WP-153's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-153 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- _none yet_

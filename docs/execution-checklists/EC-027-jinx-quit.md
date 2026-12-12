---
layout: default
title: "EC-027: WP-153 Jinx Quit scene run sheet"
---

# EC-027: WP-153 *Jinx*'s Quit scene and the animation steps — run sheet

**Paired WP:** [WP-153](../work-packets/WP-153-jinx-quit.md)
**Purpose:** Run WP-153 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not run.

Decisions D1–D3 are the WP's, not this sheet's. Where a step depends on one,
it names it.

---

## Pre-flight

- [ ] WP-153 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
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
- [ ] At least 1 GB free on C:.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip is `ce74637244` or later, and the four files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 1:15)

- [ ] `QuitScene` and `Animation` in `mmfw-scripts.md`: each field with its
      address, ops 5–15 by slot (F3), `SceneQuit`'s callbacks, the scene
      numbers and `SceneExitGame`. Hex from at least two archives.
- [ ] `Get-MmfwScript.ps1` shows both types with `-Name`, an animation as its
      steps and labels. It checks every animation in all three titles: 134,
      52 and 105, 0 faults.
- [ ] The probe shown to fail on both of F7's damaged copies.

**Outcome:** _not run_

## Step 2 — The step player (time-box: 2:00)

- [ ] The player, per D2: the header's sprites and channels; ops 5–11;
      ops 12–15 warned on; labels, holds, repeats and keyed callbacks; one
      sound handle per channel.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.
- [ ] A headless *Jinx* run: the engine's line for each of the 134 animations
      equals the probe's, and the compare is shown to fail on an edited log
      first.
- [ ] F7's two copies: each warns naming `QUITscooby` and the step, and
      doesn't crash.

**Outcome:** _not run_

## Step 3 — Scenes and the Quit scene (time-box: 2:00)

- [ ] Scenes by number, per D3: next and previous kept; 8 the menu, 4 Quit,
      50 the end; any other number warns, and the scene stays.
- [ ] The Quit scene: the background, Yes and No, and `QUITscooby` at layer
      201. Labels 146, 145 and 2 on enter and leave. 147 or 148 on a click,
      with the buttons locked. On op 10 key 0, No goes back to the previous
      scene, and Yes ends the game per D1.
- [ ] WP-152's input-pass lines unchanged (F5).
- [ ] The scripted pass logs each label's frames, as composed-scene MD5s, and
      the events with the label each starts and where each click ends. It
      is shown to fail with two labels swapped.
- [ ] `mms_info` shows `QuitScene` and `Animation`. Run at Jeff's launch,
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
- WP-153's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-153 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- _none yet_

---
layout: default
title: "EC-024: WP-150 MMFW sounds run sheet"
---

# EC-024: WP-150 `MMFW` sounds — run sheet

**Paired WP:** [WP-150](../work-packets/WP-150-mmfw-sounds.md)
**Purpose:** Run WP-150 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not run.

Decisions D1–D3 are the WP's, not this sheet's; Jeff decided all three on
2026-12-10, as recommended. Where a step depends on one, it names it.

---

## Pre-flight

- [ ] WP-150 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1–D3 decided by Jeff (2026-12-10, as recommended), recorded in the WP
      and [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight [pre-flight-WP-150-2026-12-10](../reference/pre-flight-WP-150-2026-12-10.md),
      verdict READY. It records:
  - the pin `8151ae1b48`, and the `Scooby.exe` and `.MMA` hashes;
  - the format, confirmed by a second decoder and the game's own code (F1);
  - the scaling, the bytes to hash and four known MD5s (F2, F3);
  - where the tables are in `Scooby.exe` (F4);
  - what the engine needs to play a sound (F5), and the five damaged
    copies, byte by byte (F6).
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs
      worktree, both pushed as the claim. `C:\dev\scummvm` is untouched.

## Step 1 — The format and the probe (time-box: 2:00)

- [ ] The codec's tables written out by a script, per D2 and the pre-flight's
      F4.
- [ ] `tools/Get-MmfwSound.ps1` per WP §Scope 2, run over all five `.MMA`
      archives: 0 failures, counts as in the WP. CSVs saved beside the
      archives.
- [ ] The probe shown to fail on a corrupted scratch copy.
- [ ] Its 2,957 compressed sounds compared with the game's own decoder: no
      sample more than 1 away. Its 303 DPCM sounds equal to the game's.
- [ ] `docs/formats/mmfw-sounds.md` written, and `mmfw-container.md`
      updated per WP §Scope 1.

**Outcome:** _not run_

## Step 2 — The engine's decoders (time-box: 2:15)

- [ ] The type block, raw, DPCM and the compressed codec, per WP §Scope 4
      to 6.
- [ ] The level-3 sound check, its MD5s over the same bytes as the probe's.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.
- [ ] A headless Jinx run: all 1,812 MD5s equal the probe's CSVs, and the
      compare shown to fail on an edited log first.
- [ ] The five malformed cases of WP criterion 5, each rejected with its
      warning, no crash.
- [ ] The compressed decoder under ASan and UBSan in WSL: no finding.

**Outcome:** _not run_

## Step 3 — Playing a sound (time-box: 1:00)

- [ ] `snd_info`, `snd_play` and `snd_stop`. A plain launch stays silent (D1).
- [ ] The self-test run still ends by itself on its two last lines, both
      unchanged.
- [ ] Jeff runs the three commands in Jinx and listens to
      `Title_Screen_Music.AIF` (compressed, stereo),
      `MainMenu_NewMystery.AIF` (compressed, mono) and `Quit_ButtonNo.AIF`
      (DPCM, in `HD.MMA`).
- [ ] The direct-file-API grep finds nothing.

**Outcome:** _not run_

## Step 4 — The PRs (time-box: 0:45)

- [ ] `tools/Invoke-SelfTest.ps1` run locally on the build: all three titles
      pass against the base's baseline. Jinx's run time recorded.
- [ ] Fork PR opened.
- [ ] Its `terraglyph-selftest` check is green without an accept run.
- [ ] Jeff merged it.
- [ ] Docs PR: the format pages, the probe, the Integration notes, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** _not run_

## Definition of done

- Every step's outcome is recorded above.
- WP-150's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-150 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- _none yet_

---
layout: default
title: "EC-023: WP-149 MMFW pictures run sheet"
---

# EC-023: WP-149 `MMFW` pictures — run sheet

**Paired WP:** [WP-149](../work-packets/WP-149-mmfw-pictures.md)
**Purpose:** Run WP-149 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** 📝 drafted 2026-12-09, not started.

Decisions D1–D3 are the WP's, not this sheet's; Jeff decided all three on
2026-12-09, as recommended. Where a step depends on one, it names it.

---

## Pre-flight

- [ ] WP-149 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1–D3 decided by Jeff (2026-12-09, as recommended), recorded in the WP
      and [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight [pre-flight-WP-149-2026-12-09](../reference/pre-flight-WP-149-2026-12-09.md),
      verdict READY. It records:
  - the pin `a079be131d`, and the `Scooby.exe` and `.MMP` hashes;
  - the format, confirmed by a second decoder (F1) and by the original's
    own routines (F2, F3);
  - the bytes to hash, and the menu background's hash (F4);
  - the 32-bit screen, with all three self-tests unchanged (F5, F6);
  - what to do when a local self-test ends with exit 127 (F7).
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs
      worktree, both pushed as the claim. `C:\dev\scummvm` is untouched.

## Step 1 — The format and the probe (time-box: 1:30)

- [ ] The routines in the pre-flight's F2 cited in the format page. What
      reads the first flags array looked for in Ghidra, and recorded either
      way.
- [ ] `tools/Get-MmfwPicture.ps1` per WP §Scope 3, run over all five `.MMP`
      archives: 0 failures, counts as in the WP. CSVs saved beside the
      archives.
- [ ] The probe shown to fail on a corrupted scratch copy.
- [ ] `docs/formats/mmfw-pictures.md` written, and `mmfw-container.md`
      updated per WP §Scope 1.

**Outcome:** _not run_

## Step 2 — The decoder (time-box: 1:30)

- [ ] The type block, `mmfw_picture.{h,cpp}` and LZO1X (D2), per WP
      §Scope 5 and 6.
- [ ] The level-3 picture check, its MD5s over the same bytes as the
      probe's.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.
- [ ] A headless Jinx run: all 3,704 MD5s equal the probe's CSVs, and the
      compare shown to fail on an edited log first.
- [ ] The four malformed cases of WP criterion 5, each rejected with its
      warning, no crash.

**Outcome:** _not run_

## Step 3 — The screen (time-box: 1:00)

- [ ] The 32-bit screen for Gen 2, and the D1 behaviour, per WP §Scope 7.
- [ ] The screen's MD5 equals the probe's decode of `BKGD_MainMenu.PICT`.
- [ ] The self-test run still ends by itself on `self-test done` and the
      "not playable yet" line, both unchanged.
- [ ] A screenshot of the window sent to Jeff. The four console commands of
      WP criterion 6 run in Jinx.
- [ ] The direct-file-API grep finds nothing.

**Outcome:** _not run_

## Step 4 — The PRs (time-box: 0:45)

- [ ] `tools/Invoke-SelfTest.ps1` run locally on the build: all three titles
      pass against the base's baseline. Jinx's run time recorded.
- [ ] Fork PR opened. Its `terraglyph-selftest` check is green without an
      accept run. Jeff merges it.
- [ ] Docs PR: the format pages, the probe, Integration §5, the WP's
      Result, WORK_INDEX and this sheet. Jeff merges it.

**Outcome:** _not run_

## Definition of done

- Every step's outcome is recorded above.
- WP-149's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-149 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

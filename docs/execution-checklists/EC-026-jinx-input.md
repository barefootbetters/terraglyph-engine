---
layout: default
title: "EC-026: WP-152 Jinx input run sheet"
---

# EC-026: WP-152 *Jinx*'s cursors and the main menu's input — run sheet

**Paired WP:** [WP-152](../work-packets/WP-152-jinx-input.md)
**Purpose:** Run WP-152 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not run.

Decisions D1–D3 are the WP's, not this sheet's. Where a step depends on one,
it names it.

---

## Pre-flight

- [ ] WP-152 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1–D3 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md) (2026-12-11).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-152-2026-12-11](../reference/pre-flight-WP-152-2026-12-11.md)).
      It records:
  - the pin, and the hashes of `Scooby.exe`, `Mummy.mms` and `HD.MMP`;
  - `Cursor`'s fields and the still/animated split, read back from
    `0x43D240`;
  - the button's states and click rule, read back from `0x4346D0`;
  - which object each of the menu's click targets is;
  - the two damaged copies, byte by byte, both past byte 5,000.
- [ ] At least 1 GB free on C: (42 GB at the pre-flight; check again).
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs
      worktree, both pushed as the claim. `C:\dev\scummvm` is untouched.

## Step 1 — The format and the probe (time-box: 1:00)

- [ ] `CursorSet`, `Cursor` and `RawPicture` in `mmfw-scripts.md`, each field
      with its address; the button's states; offsets 14 and 18 corrected.
- [ ] `Get-MmfwScript.ps1` resolves every cursor's pictures in all three
      titles: 61, 13 and 16, 0 failed.
- [ ] The probe shown to fail on a damaged copy.

**Outcome:** _not run_

## Step 2 — The cursors (time-box: 1:30)

- [ ] The cursors read and decoded, per D2.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.
- [ ] A headless Jinx run: all 61 cursor lines equal the probe's, and the
      compare shown to fail on an edited log first.
- [ ] The two damaged copies: each leaves the system cursor with a warning
      naming the fault, no crash.

**Outcome:** _not run_

## Step 3 — The buttons and the menu (time-box: 1:30)

- [ ] The button regions: three states and the click rule.
- [ ] The rollover sounds per D3; the click per D1.
- [ ] The scripted pass logs each button's states, cursors and click, and is
      shown to fail with a state's picture swapped.
- [ ] `mms_info` shows the new types.
- [ ] Jeff at a normal launch: cursor, paw, states, sounds and click
      (WP criterion 6).
- [ ] The direct-file-API grep finds nothing.

**Outcome:** _not run_

## Step 4 — The PRs (time-box: 0:45)

- [ ] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      Jinx line that changed is named. Jinx's run time recorded.
- [ ] Fork PR opened.
- [ ] Its `terraglyph-selftest` check is green, with Jinx only gaining
      lines. If a baseline line changed anyway, Jeff accepted it with an
      accept run.
- [ ] Jeff merged it.
- [ ] Docs PR: the format page, the probe, the WP's Result, WORK_INDEX and
      this sheet. Jeff merged it.

**Outcome:** _not run_

## Definition of done

- Every step's outcome is recorded above.
- WP-152's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-152 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- _none yet_

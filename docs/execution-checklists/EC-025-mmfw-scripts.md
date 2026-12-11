---
layout: default
title: "EC-025: WP-151 MMFW scripts run sheet"
---

# EC-025: WP-151 `MMFW` scripts — run sheet

**Paired WP:** [WP-151](../work-packets/WP-151-mmfw-scripts.md)
**Purpose:** Run WP-151 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not run.

Decisions D1–D3 are the WP's, not this sheet's. Where a step depends on one,
it names it.

---

## Pre-flight

- [ ] WP-151 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1–D3 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md) (2026-12-11).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-151-2026-12-11](../reference/pre-flight-WP-151-2026-12-11.md)).
      It records:
  - the pin, and the `Scooby.exe` and three scripts archives' hashes;
  - the block's layout, read back from `0x41A180`;
  - the code that reads each of D2's types, by address;
  - the five damaged copies, byte by byte, all past byte 5,000.
- [ ] At least 1 GB free on C: (22 GB at the pre-flight; check again).
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs
      worktree, both pushed as the claim. `C:\dev\scummvm` is untouched.

## Step 1 — The format and the probe (time-box: 2:00)

- [ ] D2's types per the pre-flight's F3, each field with its address.
- [ ] `tools/Get-MmfwScript.ps1` per WP §Scope 2, run over all three
      scripts archives: 0 failures, counts as in the WP. CSVs saved beside
      the archives.
- [ ] Every reference in D2's types lands (WP criterion 3).
- [ ] The probe shown to fail on a corrupted scratch copy.
- [ ] `docs/formats/mmfw-scripts.md` written, and `mmfw-container.md`
      updated per WP §Scope 1.

**Outcome:** _not run_

## Step 2 — The engine's reader (time-box: 2:00)

- [ ] `MmfwScripts` and D2's types, per WP §Scope 4 and 5.
- [ ] The level-3 script check, its lines in the probe's form.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.
- [ ] A headless Jinx run: all 1,666 lines equal the probe's CSV, and the
      compare shown to fail on an edited log first.
- [ ] The five malformed cases of WP criterion 5, made as the pre-flight's
      F6 says, each rejected with its warning, no crash.

**Outcome:** _not run_

## Step 3 — The console and the launch (time-box: 1:15)

- [ ] `mms_list` and `mms_info`.
- [ ] D1's launch. No picture or sound name left in the Gen 2 code.
- [ ] The self-test builds the menu off-screen and logs its line before
      `self-test done`, and still ends by itself.
- [ ] Jeff runs `mms_info theMainMenuScene` in Jinx, and says whether the
      launch screen looks right.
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
- [ ] Docs PR: the format pages, the probe, the WP's Result, WORK_INDEX and
      this sheet. Jeff merged it.

**Outcome:** _not run_

## Definition of done

- Every step's outcome is recorded above.
- WP-151's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-151 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- _none yet_

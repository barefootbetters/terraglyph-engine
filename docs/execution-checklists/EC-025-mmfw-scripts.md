---
layout: default
title: "EC-025: WP-151 MMFW scripts run sheet"
---

# EC-025: WP-151 `MMFW` scripts — run sheet

**Paired WP:** [WP-151](../work-packets/WP-151-mmfw-scripts.md)
**Purpose:** Run WP-151 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** done 2026-12-11; all criteria met, both PRs merged.

Decisions D1–D3 are the WP's, not this sheet's. Where a step depends on one,
it names it.

---

## Pre-flight

- [x] WP-151 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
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
- [x] At least 1 GB free on C: (22 GB at the pre-flight; check again).
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs
      worktree, both pushed as the claim. `C:\dev\scummvm` is untouched.

## Step 1 — The format and the probe (time-box: 2:00)

- [x] D2's types per the pre-flight's F3, each field with its address.
- [x] `tools/Get-MmfwScript.ps1` per WP §Scope 2, run over all three
      scripts archives: 0 failures, counts as in the WP. CSVs saved beside
      the archives.
- [x] Every reference in D2's types lands (WP criterion 3).
- [x] The probe shown to fail on a corrupted scratch copy.
- [x] `docs/formats/mmfw-scripts.md` written, and `mmfw-container.md`
      updated per WP §Scope 1.

**Outcome:** Done. The probe reads all three archives with 0 faults: Jinx
1,666 objects (334 references landed, 25 none, 0 bad), Activity Challenge
380 (240, 1, 0), *Case File #1* 1,195 (86, 0, 0). Each of the five damaged
copies exits 1 with its own fault named. The copies need Jinx's other
archives beside them, or every resource reference fails (pre-flight Lessons
learned).

## Step 2 — The engine's reader (time-box: 2:00)

- [x] `MmfwScripts` and D2's types, per WP §Scope 4 and 5.
- [x] The level-3 script check, its lines in the probe's form.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.
- [x] A headless Jinx run: all 1,666 lines equal the probe's CSV, and the
      compare shown to fail on an edited log first.
- [x] The five malformed cases of WP criterion 5, made as the pre-flight's
      F6 says, each rejected with its warning, no crash.

**Outcome:** Done. The build has 0 warnings in `engines/terraglyph/` once a
`-Wcomment` from a new comment was fixed. A headless Jinx run's 1,666
`script` lines equal the probe's CSV, and the compare fails on a log with
one MD5 changed. `script check Mummy.mms: 1666 objects, 334 references
landed, 25 none, 0 failed`. The engine refuses each damaged copy with a
warning that names the fault, logs `scripts not open` and `menu built: FAIL`,
and ends with `self-test done`. `mmfw_archive.{h,cpp}` changed as well,
outside the scope lock, as `MmfwArchive` refused every `II` archive.
`mmfw_script.cpp` ran under ASan and UBSan in WSL over 90,000 damaged
copies of the three archives: 65,970 opened, 24,030 refused, no finding.

## Step 3 — The console and the launch (time-box: 1:15)

- [x] `mms_list` and `mms_info`.
- [x] D1's launch. No picture or sound name left in the Gen 2 code.
- [x] The self-test builds the menu off-screen and logs its line before
      `self-test done`, and still ends by itself.
- [x] Jeff runs `mms_info theMainMenuScene` in Jinx, and says whether the
      launch screen looks right.
- [x] The direct-file-API grep finds nothing.

**Outcome:** Done. Jeff ran `mms_info theMainMenuScene`, `mms_list
ThreeStateButton` and `mms_info theMainMenuButtons`, whose fields equal the
probe's. On the launch: "yes the Jinx's main menu looks correct, just missing
the mouse cursor" (2026-12-11). `menu built: theMainMenuScene from
theMummyApplication: background Mummy.MMP 21 BKGD_MainMenu.PICT, 4 buttons`
is logged before `self-test done`. Its MD5 equals the background's, as each
button's picture at rest is the background under it. Drawing the second
state changed the MD5, which shows the buttons are drawn. The Gen 2 code
names no picture or sound, and the grep finds nothing.

## Step 4 — The PRs (time-box: 0:45)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      Jinx line that changed is named. Jinx's run time recorded.
- [x] Fork PR opened.
- [x] Its `terraglyph-selftest` check is green, with Jinx only gaining
      lines. If a baseline line changed anyway, Jeff accepted it with an
      accept run.
- [x] Jeff merged it.
- [x] Docs PR: the format pages, the probe, the WP's Result, WORK_INDEX and
      this sheet. Jeff merged it.

**Outcome:** In progress. The local gate against the `e258c1f81f` baseline
passes. *Showdown* (106 s) and *Phantom* (90 s) have 0 lines changed or
added. *Jinx* (21 s, up from 19) has 0 removed or changed and 6,684 added:
the scripts archive's open and member lines, the object lines, the script
check and the menu line. Fork
[barefootbetters/scummvm#131](https://github.com/barefootbetters/scummvm/pull/131)
is opened. Its check passed,
[run 48887576145](https://github.com/barefootbetters/scummvm/actions/runs/48887576145):
all three titles PASS, no accept run. Jeff merged #131 (`666aefa538`) and
docs [#423](https://github.com/barefootbetters/terraglyph-engine/pull/423)
(`cd23d1e`).

## Definition of done

- Every step's outcome is recorded above.
- WP-151's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-151 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The composed menu can't show a missing button in *Jinx*, as the buttons
  at rest equal the background. A later packet with hover is where the
  buttons first show.
- No Gen 2 launch shows a mouse cursor (since WP-149). *Jinx*'s cursors are
  `theGameCursors`, a `CursorSet` of 61 `Cursor` objects, unmapped. For the
  packet that adds input and hover.

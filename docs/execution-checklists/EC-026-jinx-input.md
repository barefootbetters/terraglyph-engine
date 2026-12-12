---
layout: default
title: "EC-026: WP-152 Jinx input run sheet"
---

# EC-026: WP-152 *Jinx*'s cursors and the main menu's input — run sheet

**Paired WP:** [WP-152](../work-packets/WP-152-jinx-input.md)
**Purpose:** Run WP-152 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** done 2026-12-12; all criteria met, both PRs merged.

Decisions D1–D3 are the WP's, not this sheet's. Where a step depends on one,
it names it.

---

## Pre-flight

- [x] WP-152 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork (checked 2026-12-11, after
      #425 merged as `80b7339`).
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
- [x] At least 1 GB free on C: (43 GB).
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs
      worktree, both pushed as the claim. `C:\dev\scummvm` is untouched.
      The fork's tip was `33fc40c4e3`, and the three files' hashes matched
      the pre-flight's.

## Step 1 — The format and the probe (time-box: 1:00)

- [x] `CursorSet`, `Cursor` and `RawPicture` in `mmfw-scripts.md`, each field
      with its address; the button's states; offsets 14 and 18 corrected.
- [x] `Get-MmfwScript.ps1` resolves every cursor's pictures in all three
      titles: 61, 13 and 16, 0 failed.
- [x] The probe shown to fail on a damaged copy.

**Outcome:** done. *Case File #1* names its cursors' frame lists
`PictureList`, not `RawPicture`: the first probe run failed its 16 cursors
on that ("a PictureList, not a RawPicture"). Both types are now accepted,
with the same 4-byte record. Then `Mummy.mms` 61, `Bonus.mms` 13,
`Museum.MMS` 16 cursors, 0 faults, exit 0. The probe writes
`<archive>.cursors.csv`. On the bad-frame copy it fails, exit 1: `FAIL
Mummy.mms 233 arrowPicture: record 0 at 0: resource 0x2710064D is member
1613 of HD.MMP, which has 1613`. It can't fail no-arrow, a valid file (as
the pre-flight said). The format page has hex from all three archives.

## Step 2 — The cursors (time-box: 1:30)

- [x] The cursors read and decoded, per D2.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.
- [x] A headless Jinx run: all 61 cursor lines equal the probe's, and the
      compare shown to fail on an edited log first.
- [x] The two damaged copies: each leaves the system cursor with a warning
      naming the fault, no crash.

**Outcome:** done. `cursor check Mummy.mms: 61 cursors, 0 failed`. A scratch
compare (`Compare-Cursors.ps1`, kept out of the repos) checks each `cursor`
line against `Mummy.mms.cursors.csv`, and each `cursor frame` MD5 against
`Get-MmfwPicture.ps1`'s CSVs for `HD.MMP` and `Mummy.MMP`: 61 cursors, 91
frames, 0 differences, exit 0. On a log with one hotspot and one frame MD5
edited it reports exactly those 2, exit 1. Its first version read `HD.MMP`
only and flagged the item cursors, whose frames are in `Mummy.MMP`; that was
the compare's bug, not the engine's.

The damaged copies, each in a folder with Jinx's other archives:

- **no-arrow:** the self-test warns `there is no cursor 100, so a launch
  shows ScummVM's arrow for it` and finishes (`self-test done`). A launch
  warns `there is no cursor 100, so ScummVM's arrow is shown` and runs.
- **bad-frame:** the self-test warns `cursor 100 arrowCursor: frame 0,
  0x2710064d is in no open pictures archive; it is left out`, logs `cursor
  check Mummy.mms: 61 cursors, 1 failed`, and finishes. A launch warns the
  same, then `there is no cursor 100`, and runs.

The launches used SDL's dummy video driver and `--gfx-mode=surfacesdl`, so no
window opened, and were stopped by `timeout` after 12 s. The first try of
the fallback crashed the SDL surface renderer (`SDL_BlitSurface failed`):
ScummVM's arrow is 8-bit and the screen 32-bit. The arrow is now converted
to 32-bit, and both copies run. Two of six no-arrow launches, each the
first after a build, didn't end within 15 s of `timeout`'s SIGTERM and were
killed. Their logs end like the other four's, with no error. It didn't
recur in the four runs after.

## Step 3 — The buttons and the menu (time-box: 1:30)

- [x] The button regions: three states and the click rule.
- [x] The rollover sounds per D3; the click per D1.
- [x] The scripted pass logs each button's states, cursors and click, and is
      shown to fail with a state's picture swapped.
- [x] `mms_info` shows the new types. Jeff ran it at a launch on
      2026-12-12: `arrowCursor` (a `Cursor`: ID 100, still, hotspot (8, 12),
      `arrowPicture` named), `pawOpenPictures` (a `RawPicture`: HD.MMP
      1489–1492, named) and `theGameCursors` (a `CursorSet`: 61 cursors,
      each named). Every value equals the probe's CSV.
- [x] Jeff at a normal launch: cursor, paw, states, sounds and click
      (WP criterion 6). Jeff, 2026-12-12: "All looked right." His launch
      log shows `cursor 100 arrowCursor shown` and `cursor 159
      pawOpenCursor shown` as the mouse crossed the buttons, both rollover
      voices playing, and two clicks, each with its warning, the menu
      staying: button 0 (Play's run-time slot) and button 1
      (`theQuitScene`).
- [x] The direct-file-API grep finds nothing.

**Outcome:** done; Jeff's look passed on 2026-12-12. The
scripted pass, for each button (Quit 1, Play 0, Sound 3, New Mystery 2):

- under the mouse, state 1 (`MMquit_0003`, `MMplay_0003`, `MMsound_0003`,
  `MMnewMyst_0003`), cursor `159 pawOpenCursor`; sound `none` for Play and
  Quit, `MainMenu_Sound.AIF` and `MainMenu_NewMystery.AIF` for the others;
- pressed, state 2 (`…_0002`);
- released, state 1, click with the button's own ID, to `scene 4,
  theQuitScene (root 0x9C)`, `scene 9, theSoundScene (root 0x90)`, `scene
  5, theSignInScene (root 0x94)`, or Play's run-time slot;
- left, state 0, cursor `100 arrowCursor`, menu MD5 back to `b0431642…`.

A press on Quit released off it gives no click. Then `menu input: 4
buttons, 4 clicks, 0 failed`. Each state gives its own menu MD5. A scratch
compare (`Compare-MenuInput.ps1`) checks the states' pictures, cursors and
clicks against the probe's `-Name theMainMenuButtons` (offset 18 under the
mouse, 14 pressed): 0 differences. With offsets 14 and 18 swapped in
`getButtons()` and rebuilt, it fails on all 8 pictures, exit 1. The swap was
then undone and rebuilt.

`grep -rnE '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
finds nothing (exit 1).

## Step 4 — The PRs (time-box: 0:45)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      Jinx line that changed is named. Jinx's run time recorded.
- [x] Fork PR opened.
- [x] Its `terraglyph-selftest` check is green, with Jinx only gaining
      lines. If a baseline line changed anyway, Jeff accepted it with an
      accept run. (Green, with no accept needed.)
- [x] Jeff merged it.
- [x] Docs PR: the format page, the probe, the WP's Result, WORK_INDEX and
      this sheet. Jeff merged it.

**Outcome:** done. The local gate against the `33fc40c4e3` baseline:
PASS in 188 s. Showdown 82 s and Phantom 80 s, 0 changed, 0 added. Jinx 18 s,
0 changed, 397 added: `MMFW: 61 cursors`, the `cursor`, `cursor frame`, `cursor check` and `menu
input` lines, and the reads of `HD.MMP` and `Mummy.MMP` for the cursors'
frames. Fork PR
[barefootbetters/scummvm#136](https://github.com/barefootbetters/scummvm/pull/136)
(`7add6d3c41`) is open. Its `terraglyph-selftest` check (run 48933576398)
passed on 2026-12-12, once the self-hosted runner was online: Showdown 94 s
and Phantom 79 s, 0 changed, 0 added; Jinx 20 s, 0 changed, 397 added, the
same counts as the local gate. Jeff merged #136 (`ce74637244`) and
docs [#426](https://github.com/barefootbetters/terraglyph-engine/pull/426)
(`5bf8230`).

## Definition of done

- Every step's outcome is recorded above.
- WP-152's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-152 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- _none yet_

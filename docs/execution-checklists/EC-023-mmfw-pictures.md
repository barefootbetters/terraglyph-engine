---
layout: default
title: "EC-023: WP-149 MMFW pictures run sheet"
---

# EC-023: WP-149 `MMFW` pictures — run sheet

**Paired WP:** [WP-149](../work-packets/WP-149-mmfw-pictures.md)
**Purpose:** Run WP-149 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** ✅ done 2026-12-10.

Decisions D1–D3 are the WP's, not this sheet's; Jeff decided all three on
2026-12-09, as recommended. Where a step depends on one, it names it.

---

## Pre-flight

- [x] WP-149 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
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
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs
      worktree, both pushed as the claim. `C:\dev\scummvm` is untouched.

## Step 1 — The format and the probe (time-box: 1:30)

- [x] The routines in the pre-flight's F2 cited in the format page. What
      reads the first flags array looked for in Ghidra, and recorded either
      way.
- [x] `tools/Get-MmfwPicture.ps1` per WP §Scope 3, run over all five `.MMP`
      archives: 0 failures, counts as in the WP. CSVs saved beside the
      archives.
- [x] The probe shown to fail on a corrupted scratch copy.
- [x] `docs/formats/mmfw-pictures.md` written, and `mmfw-container.md`
      updated per WP §Scope 1.

**Outcome:** Done 2026-12-09. The hashes of `Scooby.exe` and the five
archives matched the pre-flight's. The probe decoded all five archives,
exit 0: 1,613, 2,091, 2,467, 3,186 and 1,727 pictures, 0 failed, with the
WP's LZO1X, 8-bit and row-table counts and the pre-flight's padded rows
(0, 408, 0, 3, 52). `BKGD_MainMenu.PICT` hashes to F4's
`b0431642ce0c3af0809fff5c44d32deb`. The CSVs are beside the archives
(gitignored). On four corrupted scratch copies it exits 1 and names the
fault each time: the block's version, a stream cut short, a row offset past
the end, runs past the width.
Ghidra 12.1.4, read-only on a scratch copy of the project, confirmed F2's
routines. The first flags array is touched only by its class's constructor,
destructor, reader, writer and two sizing routines, and none tests a value,
so its meaning stays Unknown. From the files: the alpha flags agree with the
decoded pixels, and the colours are straight, not premultiplied.

## Step 2 — The decoder (time-box: 1:30)

- [x] The type block, `mmfw_picture.{h,cpp}` and LZO1X (D2), per WP
      §Scope 5 and 6.
- [x] The level-3 picture check, its MD5s over the same bytes as the
      probe's.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.
- [x] A headless Jinx run: all 3,704 MD5s equal the probe's CSVs, and the
      compare shown to fail on an edited log first.
- [x] The four malformed cases of WP criterion 5, each rejected with its
      warning, no crash.

**Outcome:** Done 2026-12-09, fork commit `f3a23c33e3`. `MmfwPictures` in
`mmfw_picture.{h,cpp}`, LZO1X in `lzo1x.{h,cpp}`, the type block's bytes
through `MmfwArchive::readTypeBlock()`. Full build exit 0, no warning in
`engines/terraglyph/`. The level-3 check logs an MD5 a picture and ends on
`picture check: 3704 pictures, 0 failed`. All 3,704 equal the probe's CSVs.
The compare was first shown to fail on a log with one MD5 changed and one
line deleted.
The four malformed archives: each run exits 0 and reaches `self-test done`,
with these warnings:
`the type block's version is 11, not 12`; `the LZO1X stream is cut short`;
`row table offset 5 (0xffff) is past the end 0x7b0`;
`row 0's runs are 255 wide, past the width 26`.
Beyond the sheet, the LZO1X decoder ran under ASan and UBSan in WSL: 359,106
runs over intact, damaged, truncated and random streams, no finding.

## Step 3 — The screen (time-box: 1:00)

- [x] The 32-bit screen for Gen 2, and the D1 behaviour, per WP §Scope 7.
- [x] The screen's MD5 equals the probe's decode of `BKGD_MainMenu.PICT`.
- [x] The self-test run still ends by itself on `self-test done` and the
      "not playable yet" line, both unchanged.
- [x] A screenshot of the window sent to Jeff.
- [x] The four console commands of WP criterion 6 run in Jinx.
- [x] The direct-file-API grep finds nothing.

**Outcome:** Done 2026-12-09, except the console commands. Gen 2 asks for
RGBA32, Gen 1 still for RGB565. A normal launch draws the menu background,
logs `screen md5 b0431642ce0c3af0809fff5c44d32deb` (the probe's decode),
stays open, and exits 0 when its window is closed. The screenshot went to
Jeff. The self-test returns before that loop and still ends on its two
unchanged lines. The grep finds nothing.
One change the packet didn't foresee: Gen 1's console commands are now
registered only for Gen 1. Jinx's console can be opened for the first time,
and `profile` there would read a null inventory.
Jeff ran the four console commands in Jinx on 2026-12-10; the log and Jeff's
paste hold the output:

| Command | Result |
|---|---|
| `mmfw_list HD.MMP Ahmed` | 14 of 1,613 members, all 14 rows equal to `Get-MmfwIndex.ps1`'s |
| `mmfw_info Mummy.MMP BKGD_MainMenu.PICT` | member 21 of 2,091, offset `0x00af964f`, 1,228,800 bytes, as in the probe's list |
| `pict_info Mummy.MMP BKGD_MainMenu.PICT` | 640x480, 32-bit, flat, opaque, md5 `b0431642ce0c3af0809fff5c44d32deb` |
| `pict_show Mummy.MMP BKGD_TownCenter.PICT` | Town Center on screen, screen md5 `423c0ce0425a30f240eb6134992fea15`, the probe's |

## Step 4 — The PRs (time-box: 0:45)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build: all three titles
      pass against the base's baseline. Jinx's run time recorded.
- [x] Fork PR opened.
- [x] Its `terraglyph-selftest` check is green without an accept run.
- [x] Jeff merged it.
- [x] Docs PR: the format pages, the probe, Integration §5, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** Done 2026-12-10. `Invoke-SelfTest.ps1` against the
`a079be131d` baseline, exit 0:

| Title | Result | Time | Baseline lines removed or changed | Added |
|---|---|---|---|---|
| *Showdown* | PASS | 91 s | 0 | 0 |
| *Phantom* | PASS | 87 s | 0 | 0 |
| *Jinx* | PASS | 10 s, 6 s before | 0 | 11,122 |

A first run failed for a reason outside the code: the laptop slept through
it, and `-GameRoot` didn't name the baseline's folder (pre-flight
§Lessons learned).
Fork PR [barefootbetters/scummvm#125](https://github.com/barefootbetters/scummvm/pull/125).
Its check passed on the first run, [run 48685978776](https://github.com/barefootbetters/scummvm/actions/runs/48685978776),
with no accept: *Showdown* 103 s, *Phantom* 84 s, *Jinx* 8 s.
Jeff merged #125 as `8151ae1b48` and the docs PR,
[barefootbetters/terraglyph-engine#416](https://github.com/barefootbetters/terraglyph-engine/pull/416), as `743f6b5`.

## Definition of done

- Every step's outcome is recorded above.
- WP-149's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-149 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- `engines/terraglyph/story_check.cpp` has no newline at its end
  (`Check-ScummvmStyle.ps1`, in the base before this packet).
- [self-test.md](../reference/self-test.md) said *Jinx* had no game loop yet.
  Reworded in the closing PR.

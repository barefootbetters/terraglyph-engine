---
layout: default
title: "EC-022: WP-148 MMFW archive reader run sheet"
---

# EC-022: WP-148 `MMFW` archive reader — run sheet

**Paired WP:** [WP-148](../work-packets/WP-148-mmfw-archive.md)
**Purpose:** Run WP-148 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not started.

Decisions D1–D4 are the WP's, not this sheet's; Jeff decided all four on
2026-12-08, as recommended. Where a step depends on one, it names it.

---

## Pre-flight

- [ ] WP-148 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1–D4 decided by Jeff (2026-12-08, as recommended), recorded in the
      WP and [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight [pre-flight-WP-148-2026-12-08](../reference/pre-flight-WP-148-2026-12-08.md),
      verdict READY. It records:
  - the pin `9cf0f2d526`;
  - the binary identities of Jinx's three detection files;
  - the layout across 18 archives, with 32-byte names (F1, F2);
  - the dialog that blocks a Jinx launch today, and the clean exit with
    `ADGF_UNSTABLE` and `kNoError` (F3, F4);
  - the order for adding Jinx to the gate (F5);
  - the analyzed Ghidra project `ghidra\jinx.gpr` (F7).
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs
      worktree, both pushed as the claim. `C:\dev\scummvm` is untouched.

## Step 1 — The index and the probe (time-box: 1:30)

- [x] `tools/Get-MmfwIndex.ps1` per WP §Scope 3, written and run over Jinx's
      nine archives. Each passes; the CSVs are in `tools/exes/jinx/`.
- [x] Run over Activity Challenge's four and *Case File #1*'s five. Counts
      and any misfit recorded.
- [x] Bytes `0x14`–`0x23`, the name records and the per-member block
      dumped from at least two archives of each byte order, for Step 2.

**Outcome:** Done 2026-12-08. The probe passed all 18 archives, exit 0 for
each title's run: Jinx 9 of 9 (4 s), Activity Challenge 4 of 4,
*Case File #1* 5 of 5. Its checks also take the names: none empty, none
repeated. Nine CSVs written to `tools/exes/jinx/` (local). `-Dump` printed
`0x00`–`0x23`, the bytes after the offset table and the first bytes after
the names for `HD.MMA`, `HD.MMP`, `Mummy_HD.MMF` (BE) and `Mummy.mms`,
`Bonus.mms` (LE). Proved failing first: on three scratch copies of
`HD.MMA` it exits 1 with `magic is 'XMFW', not 'MMFW'`,
`last offset 0x7D9232 is not the file size 0x7D8232` and
`name record 0 is empty`.

## Step 2 — The executable (time-box: 1:00)

- [x] In Jinx's `Scooby.exe`, the routine that reads the count and offset
      table found from the `MMFW` labels' references; address recorded.
- [x] The name lookup found; address recorded. Whether it reads the
      per-member block, and which fields, recorded.
- [x] `mmfw-container.md` updated per WP §Scope 1, each finding tagged Gen 2
      (or Gen 2 and 3 where the probe showed it in *Case File #1*).

**Outcome:** Done 2026-12-08, headless Ghidra 12.1.4 on `ghidra\jinx.gpr`
(read-only) with a scratch trace script. Each tag string is returned by a
virtual at slot 3 of its class's vtable (films `0x408C40`). The header and
offsets are read by `0x418120`, the zero u16, names and a u32 a member by
`0x418A60`, the byte-order mark by `0x428E80`. New facts the probe alone
couldn't give: `0x12` is a version that must be 3; `0x14` is a checksum of
bytes `0x18`–end (recomputed in 5 archives, all match); `0x18` is the
archive's ID and `0x1A`/`0x1E` are build stamps checked against a table of
nine in the executable (`0x4A5848`, all nine match). **No name lookup
exists:** every opener passes the names flag clear, so the shipped game
skips the names with a seek to `0x2A + 40N` and addresses archives by ID.
The routine that reads the names when asked (`0x418A60`) is cited instead.
The per-member block is a u32 a member, then a block per type read by
slot 4 (addresses recorded, fields left Unknown).

## Step 3 — The reader (time-box: 1:30)

- [x] `MmfwArchive` per WP §Scope 5; the Gen 2 startup per §Scope 6 and D1;
      `mmfw_list` and `mmfw_info`; the D1 detection change.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.
- [x] Jinx at `--debuglevel=11` with a `--logfile`: the level-2 member
      list matches each archive's CSV exactly; level 3 reads back 0 bad;
      the run ends on `self-test done` and the item 6 message.
- [x] The three malformed cases of WP criterion 5, each rejected with its
      warning, no crash.
- [x] The direct-file-API grep finds nothing.

**Outcome:** Done 2026-12-08, fork commit `65fa09b6d2` on
`wp-148-mmfw-archive`, [fork PR #108](https://github.com/barefootbetters/scummvm/pull/108).
The diff is 8 files, all in `engines/terraglyph/`, the scope lock's list.

- Build (`../configure --disable-all-engines --enable-engine=terraglyph`,
  `make -j24`, UCRT64): exit 0 in 3 min 31 s; 2 lines with `warning:` in
  `make.log`, `gob/dataio.cpp` and `audio/mac/halestorm.cpp`, the
  pre-flight's baseline; none in `engines/terraglyph/`.
- Headless Jinx (`--debuglevel=11`, `--logfile`,
  `enable_unsupported_game_warning=false`): exit 0 in 25 s.
  `MMFW: 8 archives open, 0 failed`; each archive's level-1 line gives its
  tag, byte order, ID and count; `mmfw check: 8 archives, 0 failed`; then
  `self-test done` and `WARNING: jinxsphinx: the Gen 2 game is not playable
  yet; its archives were read and it stops here!`.
- Level 2 against the CSVs (a scratch compare script): all eight archives
  IDENTICAL, 7,592 members, index, name, offset and size, including the
  name with a trailing space. The compare was shown to fail first: one
  size edited in a copy of the log gave `DIFFER`, exit 1.
- Malformed, each a scratch copy of `HD.MMA` in a folder of hardlinks to the
  other files, so detection still matched: `bad magic 58 4d 46 57, not
  "MMFW"`; `offset 507 (0x7d9232) is past the file's end 0x7d8232`;
  `name record 0 is empty`. Each: the archive skipped,
  `MMFW: 7 archives open, 1 failed` (which the gate's fail pattern
  catches), the run to `self-test done`, exit 0, no crash.
- `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`:
  no match (ripgrep over the worktree, new files included).
- `Check-ScummvmStyle.ps1 -Scope Changed`: 0 source findings; one
  AI-TRAILER finding on the commit, the trailer the WP-147 commits on
  `scooby-engine` also carry.
- Not checked: the console commands interactively. The console opens only
  from a game loop, and Jinx has none yet.

## Step 4 — The gate and the PRs (time-box: 0:45)

- [ ] Fork PR opened. Its `terraglyph-selftest` check is green for
      *Showdown* and *Phantom* without an accept run. Jeff merges it.
- [ ] Per D4, only after that merge: `tools/exes/jinx` copied to
      `C:\terraglyph-ci\games\jinx`, and `Invoke-SelfTest.ps1` gains
      `jinx` (`GameId = 'jinxsphinx'`). A local run of the script on the
      merged build passes for all three titles.
- [ ] Docs PR: the format doc, the probe, the script change, the WP's
      Result, WORK_INDEX and this sheet. Jeff merges it.
- [ ] A `workflow_dispatch` run on `scooby-engine` (no accept) runs Jinx,
      passes, and saves a baseline with `jinx.normalized.log`.

**Outcome:**

## Definition of done

- Every step's outcome is recorded above.
- WP-148's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-148 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

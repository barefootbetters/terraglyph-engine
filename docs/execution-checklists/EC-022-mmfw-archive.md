---
layout: default
title: "EC-022: WP-148 MMFW archive reader run sheet"
---

# EC-022: WP-148 `MMFW` archive reader — run sheet

**Paired WP:** [WP-148](../work-packets/WP-148-mmfw-archive.md)
**Purpose:** Run WP-148 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** ✅ done 2026-12-08, all four steps.

Decisions D1–D4 are the WP's, not this sheet's; Jeff decided all four on
2026-12-08, as recommended. Where a step depends on one, it names it.

---

## Pre-flight

- [x] WP-148 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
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
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs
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

- [x] Fork PR opened. Its `terraglyph-selftest` check is green for
      *Showdown* and *Phantom* without an accept run. Jeff merges it.
- [x] Per D4, only after that merge: `tools/exes/jinx` copied to
      `C:\terraglyph-ci\games\jinx`, and `Invoke-SelfTest.ps1` gains
      `jinx` (`GameId = 'jinxsphinx'`). A local run of the script on the
      merged build passes for all three titles.
- [x] Docs PR: the format doc, the probe, the script change, the WP's
      Result, WORK_INDEX and this sheet. Jeff merges it.
- [x] A `workflow_dispatch` run on `scooby-engine` (no accept) runs Jinx,
      passes, and saves a baseline with `jinx.normalized.log`.

**Outcome:** Done 2026-12-08.

- **Fork PR [#108](https://github.com/barefootbetters/scummvm/pull/108),
  merged as `a079be131d`.**
  - Its first check (run 48136374565 on the pin, 48141396877 on
    `65fa09b6d2`) failed on *Phantom*: a hint check's voice line found
    4 streams playing. It failed the same way on the base `9cf0f2d526`, so
    it was a flake in the self-test, not this change. Fixed by fork
    [#110](https://github.com/barefootbetters/scummvm/pull/110)
    (`96fad7b110`, Jeff's accept run 48157498011).
  - #108 was rebased onto that fix (`26dc3dfe7b`). Its next check (run
    48161873510) failed on one *Phantom* line: the magnet room check's
    slowest room, a name that depends on machine load. Fixed by
    [#412](https://github.com/barefootbetters/terraglyph-engine/pull/412)
    in this repo (`5c25a42`).
  - The same run, re-run with no accept, then passed in 7 min 12 s:
    *Showdown* and *Phantom* 0 removed or changed and 0 added against the
    `96fad7b110` baseline. No accept record exists for `26dc3dfe7b`.
- **The game data.** After the merge, 13 files, 498,256,567 bytes, were
  copied from `tools\exes\jinx` to `C:\terraglyph-ci\games\jinx`, without
  the probe's CSVs. The copy's file count and byte total match the source;
  9.5 GB was left free.
- **The script.** `Invoke-SelfTest.ps1` gains `jinx` (`GameId =
  'jinxsphinx'`, folder `jinx`), and `docs/reference/self-test.md` gains
  the title.
- **The local run.** On the merged tree (`26dc3dfe7b` has the same tree as
  `a079be131d`, built in 58 s with no warnings), with
  `-GameRoot C:\terraglyph-ci\games` and the `a079be131d` baseline saved by
  CI run 48170188594:
  - exit 0, PASS in 239 s;
  - *Showdown*: 109 s, 202,509 lines, 0 diff;
  - *Phantom*: 93 s, 200,183 lines, 0 diff;
  - *Jinx*: 16 s, 16,965 lines, `MMFW: 8 archives open, 0 failed`,
    `mmfw check: 8 archives, 0 failed`, `self-test done`. Its (d) was not
    checked, since there is no baseline log yet.
  - A second *Jinx* run against the first differs in 0 lines, so *Jinx*
    adds no noise.
- **Docs PR [#413](https://github.com/barefootbetters/terraglyph-engine/pull/413),
  merged as `3929036`.**
- **The baseline.** After that merge, `workflow_dispatch`
  [run 48174528827](https://github.com/barefootbetters/scummvm/actions/runs/48174528827)
  ran on `scooby-engine` (`a079be131d`) with no accept, and passed:
  - *Showdown* 90 s, *Phantom* 98 s, *Jinx* 15 s with 16,965 lines;
  - `Baseline saved`, and `baselines\a079be131d…` now holds
    `jinx.normalized.log`, 973,602 bytes.

  The *Showdown* and *Phantom* logs are 17 and 14 bytes shorter than
  their earlier copies. That is rule 7 replacing each run's slowest-room
  name with `<room>`.

## Definition of done

- Every step's outcome is recorded above.
- WP-148's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-148 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- **Done (Jeff's go, "Fix the flake first").**
  - Self-test stream flake: fork [#110](https://github.com/barefootbetters/scummvm/pull/110)
    stops sound before each check, since a clip left over from the previous
    check could fill the four voice streams. Showdown's baseline changed by
    128 lines (accepted).
  - Slowest-room noise: [#412](https://github.com/barefootbetters/terraglyph-engine/pull/412)
    adds noise rule 7, and the compare now normalizes the stored baseline
    again.
- **Recorded, not fixed.** A branch based before `a079be131d` fails its
  base run, because *Jinx* there ends on the unsupported-game dialog. The
  fix is to rebase it. Noted in `self-test.md`.
- **Follow-up.** The console commands `mmfw_list` and `mmfw_info` have not
  been run interactively. Jinx has no game loop to open the console from;
  the first Gen 2 packet with a loop can check them.
  **Closed 2026-12-10 by WP-149.** Its menu loop gave Jinx a console, and Jeff
  ran `mmfw_list HD.MMP Ahmed` (14 of 1,613 members, each row equal to
  `Get-MmfwIndex.ps1`'s) and `mmfw_info Mummy.MMP BKGD_MainMenu.PICT` (member
  21 of 2,091, offset `0x00af964f`, 1,228,800 bytes, as in the probe's list).
  The evidence is in [EC-023 Step 3](EC-023-mmfw-pictures.md#step-3--the-screen-time-box-100).
  **Edge cases, 2026-12-11**, on `scooby-engine` `e258c1f81f` with a text-console
  build (`--enable-text-console`), so the console read its 17 commands from
  stdin and wrote to a file; Jeff opened it with Ctrl+Alt+D in Jinx. Each answer
  was compared by script with `Get-MmfwIndex.ps1`'s CSVs: 17 of 17 equal.

  | Command | Result |
  |---|---|
  | `mmfw_list`, `mmfw_info Mummy.MMA` | each command's usage line |
  | `mmfw_list Mummy.MMA` (by name, unfiltered) | 1,305 rows, every index, name, offset and size equal; `1305 of 1305 members (Sounds, ID 0x0000)` |
  | `mmfw_list <full path>\HD.MMP` (unfiltered) | 1,613 rows, all equal; `1613 of 1613 members (Pictures, ID 0x2710)` |
  | `mmfw_list HD.MMP zzz` | `0 of 1613 members (Pictures, ID 0x2710)` |
  | `mmfw_info` on members 0, 652 and 1304 of `Mummy.MMA`, and 0, 806 and 1612 of `HD.MMP` | index, count, tag, `big-endian`, ID, offset and size equal to the CSV row |
  | `mmfw_info Mummy.MMA NoSuchMember.aif` | `NoSuchMember.aif is not in Mummy.MMA` |
  | `mmfw_list Mummy.mms`, `mmfw_info Mummy.mms #0000` | `is not an open or readable MMFW archive`; the log: `a little-endian ("II") Scripts archive; its names are not mapped` (D3) |
  | `mmfw_list` on a missing full path, a missing name, and `Scooby.exe` | the same refusal; the log: `cannot open …`, and for the exe `bad magic 4d 5a 90 00, not "MMFW"` |

  One papercut: a full-path archive that opens still logs
  `MMFW: cannot open <path>` first, from `findMmfw()`'s search-path attempt
  before its file-path one. The fix is fork
  [#132](https://github.com/barefootbetters/scummvm/pull/132).

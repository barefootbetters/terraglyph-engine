---
layout: default
title: "WP-148: The MMFW archive reader (Gen 2)"
---

# WP-148: The `MMFW` archive reader as a `Common::Archive` (Gen 2)

**Status:** ✅ Done (2026-12-08): all ten criteria met, [§Result](#result). D1–D4 [decided](#decisions) by Jeff that day, as recommended. [Pre-flight](../reference/pre-flight-WP-148-2026-12-08.md) READY the same day.
**Phase:** 3 (resource loading). It takes the Phase 3 provisional line "`MMFW` container parser as `Common::Archive` subclass (Gen 2 / Gen 3)".
**Depends on:** WP-012 ✅ (Jinx detected as `kGen2`), WP-013 ✅ (Activity Challenge is Gen 2), WP-014 ✅ (the Gen 1 reader this one mirrors), WP-147 ✅ (the self-test gate that guards Gen 1 while this lands)
**Unblocks:** every Gen 2 resource packet: pictures (`.MMP`), sounds (`.MMA`), films (`.MMF`) and scripts (`.mms`); Activity Challenge after Jinx; the Gen 3 reader for *Case File #1*
**Companion EC:** [EC-022](../execution-checklists/EC-022-mmfw-archive.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/mmfw-container.md`, commits a tool script under `tools/`, adds code under `engines/terraglyph/` and may change Jinx's detection flag (D1).
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge (Gen 2) and *Case File #1* (Gen 3) only through the probe script, as cross-checks (D2).
**Estimated effort:** One session, about 4¾ hours (EC-022's time-boxes).

---

## Goal

The engine opens Jinx's `MMFW` archives and returns any member, by name, as
a `Common::SeekableReadStream`, as WP-014 did for Gen 1's `TGIFILE.ART`.
The container's index is mapped first and locked in the format doc, with a
probe script that gives the reference member list.

## Background

[mmfw-container](../formats/mmfw-container.md) knows the first 20 bytes:
the `MMFW` magic, a 12-byte content tag (`Films`, `Sounds`, `Pictures`,
`Scripts`) and a marker at `0x10`, `MM 00 03` in three kinds of archive and
`II 03 00` in the scripts archive. Its "Unknowns" are the index and the
entry records, so a reader can't be written from it yet. WP-014 could start
from a mapped header; this packet maps the header first.

**What drafting found (2026-12-08).** A probe of the nine archives in
`tools/exes/jinx/` fits one layout in every file. It still has to be checked
against the executable and written into the format doc:

| Offset | Size | Field (hypothesis) |
|---|---|---|
| `0x14` | 4 | differs per file (a checksum or id) |
| `0x18` | 2 | `0x0000`, `0x03E8`, `0x07D0`, `0x0BB8` or `0x2710` |
| `0x1A` | 8 | two u32s; equal in the `MM` archives |
| `0x22` | 2 | **member count** |
| `0x24` | 4 × (count + 1) | **member offsets**, ascending; the last is the file size |
| after the offsets | 2 | `0x0000` in every archive |
| then | 32 × count | names, each NUL-padded to 32 bytes: up to 31 characters (`ToolbarSSsnackBoxAnim_0001.PICT`), `MM` archives only |
| after the names | to the first member | a per-member block, not mapped: about 14 bytes a member in the sounds, 15 in the pictures, 30 in the films |

Numbers are big-endian after `MM 00 03` and little-endian after `II 03 00`.
For every archive the count and offsets fit the file exactly:

| Archive | Tag | Order | Members | Last offset = file size |
|---|---|---|---|---|
| `HD.MMA` | Sounds | BE | 507 | ✅ `0x007D8232` |
| `HD.MMP` | Pictures | BE | 1,613 | ✅ `0x00ABE22E` |
| `Mummy.MMA` | Sounds | BE | 1,305 | ✅ `0x0214154E` |
| `Mummy.MMF` | Films | BE | 10 | ✅ `0x03691AEE` |
| `Mummy_01.MMF` | Films | BE | 19 | ✅ `0x05D70960` |
| `Mummy_02.MMF` | Films | BE | 43 | ✅ `0x0A123B08` |
| `Mummy_HD.MMF` | Films | BE | 4 | ✅ `0x00A117BE` |
| `Mummy.MMP` | Pictures | BE | 2,091 | ✅ `0x0666AFF4` |
| `Mummy.mms` | Scripts | LE | 1,666 | ✅ `0x000D8983` |

Names read like the game's own: `Global_9501_1_SHAGGY.AIF` in the sounds,
`AhmedSzALips_01` and `BDdockEmptySign_Mask` in the pictures,
`FFendGame.flm` in the films. The scripts archive has no name records where
the others have them; a run of small little-endian u16s follows its offsets
instead. The [pre-flight](../reference/pre-flight-WP-148-2026-12-08.md) ran
the same probe over Activity Challenge's and *Case File #1*'s archives:
all nine fit too.

The `HD` archives aren't copies of the `Mummy` ones: the two share no
member names (the pre-flight's F2), and no archive repeats a name within
itself. How the game picks an archive for a name is a question for the
Gen 2 resource packets; here each archive is opened on its own.

## Scope

### In scope

**A. The format (docs repo).**

1. `docs/formats/mmfw-container.md` documents bytes `0x00`–`0x23`, the
   offset table, the name records and the per-member block's position and
   size, each with a hex citation from at least two archives. The block's
   fields are documented as far as the executable's code reads them; the
   rest are marked Unknown. The page's Status line and "Unknowns" are
   updated, and each finding is tagged Gen 2.
2. Jinx's `Scooby.exe` is traced in Ghidra to the routine that reads the
   count and the offset table, and to the routine that finds a member by
   name. Their addresses are cited, and the documented layout agrees with
   what they read. The byte order of the `II` archives is explained by the
   code, or recorded as Inferred.
3. `tools/Get-MmfwIndex.ps1` (PowerShell 7) lists each member of an `MMFW`
   archive (index, name, offset, size) and checks the magic, the tag, the
   byte order, ascending offsets and a last offset equal to the file size.
   It writes one CSV per archive as the reference list.
4. The probe is run over every `MMFW` archive on hand: Jinx's nine,
   Activity Challenge's four and *Case File #1*'s five. The counts and any
   archive that doesn't fit are recorded in the format doc (D2).

**B. The engine (fork, `engines/terraglyph/` only).**

5. `MmfwArchive` in `mmfw_archive.{h,cpp}`, a `Common::Archive`:
   - It validates the magic, the tag, the marker and the offset table
     against the file size.
   - It indexes members by name, case-insensitively. A duplicate name
     within one archive is logged and the first one wins.
   - Each member's stream is its span from the offset table.
   - It exposes the archive's tag and byte order.
6. **Startup for Gen 2.** `run()` adds the disc root to the search path and
   opens Jinx's archives (the `.mms` per D3). It logs each archive's tag and
   count on the `resource` channel at level 1, and every member's offset
   and size at level 2. At level 3 it reads every member back through
   `createReadStreamForMember()`. Then it logs that the Gen 2 game isn't
   playable yet and returns `Common::kNoError`. An error return would open a
   dialog and hang a headless run (pre-flight F4). How Jinx reaches `run()`
   is D1.
7. **Console:** `mmfw_list <archive> [prefix]` and
   `mmfw_info <archive> <name>`, beside `art_list` and `art_info`.
8. **The self-test end marker.** On Gen 2 the level-3 block ends with the
   same `self-test done` line as Gen 1, so `Invoke-SelfTest.ps1` can run it
   (D4).

**C. The gate (docs repo, per D4).**

9. `tools/Invoke-SelfTest.ps1` gains `jinx` as a title. It lands only
   after the fork PR is merged: CI runs `main`'s script against the base
   commit too, and a base without the reader can't launch Jinx. Jinx's
   first baseline is then saved by the next push to `scooby-engine`, with
   no accept run, because the script reports a title with no baseline log
   as not checked rather than failed.

### Out of scope

- Decoding members: pictures, sounds, films and scripts each get their own
  Gen 2 packet after this one.
- Choosing between an `HD` and a CD copy of a member, and searching members
  across archives. That belongs to the first Gen 2 packet that loads a
  resource by name.
- The scripts archive's names and format beyond its count and offsets (D3).
- Launching Activity Challenge or *Case File #1*. They stay
  `ADGF_UNSUPPORTED`; the probe covers them (D2).
- Any change to Gen 1 code paths. The gate checks that none slipped in.

## Decisions

**Decided (Jeff, 2026-12-08: "Yes, recommended"):** D1 (a), D2 (a), D3 (a) and D4 (a). The options not taken stay below for the record.

- **D1. How Jinx reaches `run()`.** Detection marks it `ADGF_UNSUPPORTED`,
  and ScummVM refuses to start such a game, so the reader can't run
  through a normal launch.
  - *(a, decided)* Change Jinx to `ADGF_UNSTABLE`, the flag
    *Showdown* and *Phantom* had while they were being ported. It starts
    after the "not yet fully supported" warning, runs the reader, and stops
    with the message from item 6.
  - *(b, not taken)* Keep `ADGF_UNSUPPORTED` and check the reader only from a
    console command on a Gen 1 launch that opens Jinx's files by path.
    Detection stays untouched, but the reader never runs on a Jinx launch,
    and item 6 drops out.
- **D2. Which titles the reader is checked against.**
  - *(a, decided)* Jinx in the engine; Activity Challenge and
    *Case File #1* through the probe only. The probe costs minutes and shows
    whether the layout holds across Gen 2 and into Gen 3.
  - *(b, not taken)* Jinx only, the others left for their own packets.
  - *(c, not taken)* Also launch Activity Challenge, which needs D1 for that entry
    too.
- **D3. The scripts archive (`.mms`).** Its numbers are little-endian, and
  its names aren't where the other archives have them.
  - *(a, decided)* The probe checks its count and offsets; the engine
    reader doesn't open it. The scripts packet maps its names along with
    its format.
  - *(b, not taken)* The engine opens it too, with members named by index
    (`#0000`…) until the names are mapped.
- **D4. Jinx in the CI gate.**
  - *(a, decided)* Yes, in this packet. Without it the Gen 2 self-test
    runs only by hand, the gap WP-147 closed for Gen 1. It needs a `jinx`
    folder under the runner's `TG_GAMES` (about 500 MB). As drafted it
    also needed an accept run; the pre-flight found the first baseline
    saves itself (item 9).
  - *(b, not taken)* Later, when Gen 2 has more than the reader to check.

## Dependencies

- Jinx's data and `Scooby.exe` in `tools/exes/jinx/` (gitignored, on hand:
  `Scooby.exe` SHA-256 `136A2768…0271`, per
  [scooby-exe](../formats/scooby-exe.md)). Activity Challenge's and
  *Case File #1*'s archives in `tools/exes/activity/` and
  `tools/exes/casefile1/`.
- Ghidra, with Jinx's `Scooby.exe` imported.
- The fork's `scooby-engine` branch, and a worktree from
  `tools/New-ForkWorktree.ps1`.
- The MSYS2 UCRT64 toolchain for the build, and the self-hosted runner for
  the gate.

## Exit criteria

1. `mmfw-container.md` documents items 1's fields with hex citations from
   at least two archives of each byte order present, and its Status line no
   longer reads "payload format unknown" for the index.
2. The Ghidra addresses of the count/offset reader and the name lookup are
   cited, and the layout in criterion 1 agrees with what they read.
3. `Get-MmfwIndex.ps1` passes on all nine Jinx archives and all four
   Activity Challenge archives: magic, tag, ascending offsets, last offset
   equal to file size. *Case File #1*'s result is recorded, pass or not.
4. For each Jinx archive the engine opens, its level-2 member list (name,
   offset, size) is identical to the probe's CSV. At level 3 every member
   reads back with the expected size: 0 bad.
5. A corrupted copy is rejected with a warning that names the fault, and
   the engine doesn't crash. Three cases: a wrong magic, an offset table
   past the file's end, and a zeroed name record. Each is made in a scratch
   copy of an archive the detection entry doesn't hash (any but
   `Mummy.MMP` and `Mummy.mms`), so the game is still detected.
6. Per D1: Jinx starts, runs the reader and stops with the item 6 message,
   without a crash.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing.
8. TerraGlyph-only build: 0 errors and 0 warnings in `engines/terraglyph/`.
   The fork diff stays inside `engines/terraglyph/`.
9. The fork PR's `terraglyph-selftest` check is green for *Showdown* and
   *Phantom* without an accept run: Gen 1's output is unchanged.
10. Per D4: after the docs PR lands, a push run on `scooby-engine` runs
    Jinx, passes, and saves a baseline holding `jinx.normalized.log`.

## Deliverables

- Fork PR on `scooby-engine`: `mmfw_archive.{h,cpp}`, the Gen 2 startup,
  the console commands, `module.mk`, and the D1 detection change.
- Docs PR: `mmfw-container.md`, `tools/Get-MmfwIndex.ps1`, the
  `Invoke-SelfTest.ps1` change (D4), this WP's Result, WORK_INDEX and
  EC-022.
- The probe's CSVs stay local (`tools/exes/` is gitignored); the format doc
  quotes their counts.

## Notes

- **Generation discipline.** Every finding is Gen 2 unless a *Case File #1*
  probe run shows the same field in Gen 3; then it says both.
- **Copyright posture.** The format doc carries offsets, field layouts and
  member counts, never member contents.
- **Hand-off.** The per-member block after the names is the first thing
  the picture, sound and film packets read. If the Ghidra trace in item 2
  reaches it, its fields go in the format doc now.

## Result

Executed 2026-12-08 per [EC-022](../execution-checklists/EC-022-mmfw-archive.md),
whose step outcomes carry the full evidence.

**PRs**
- Fork [barefootbetters/scummvm#108](https://github.com/barefootbetters/scummvm/pull/108),
  merged as `a079be131d`: the reader, the Gen 2 startup, the console
  commands and the D1 flag.
- Docs [barefootbetters/terraglyph-engine#413](https://github.com/barefootbetters/terraglyph-engine/pull/413),
  merged as `3929036`: the format doc, the probe, the `jinx` title, this
  Result. A closing PR records criterion 10 and the pre-flight's lessons.
- Two self-test flakes surfaced on #108's check and were fixed first:
  - fork [#110](https://github.com/barefootbetters/scummvm/pull/110):
    sound stopped between checks;
  - [#412](https://github.com/barefootbetters/terraglyph-engine/pull/412):
    the slowest magnet room masked.

| # | Criterion | Met | Evidence |
|---|---|---|---|
| 1 | Format doc, hex citations from both byte orders, Status line | ✅ | [mmfw-container](../formats/mmfw-container.md): bytes `0x00`–`0x23`, the offsets, the names and the per-member block's position, cited from `HD.MMA`, `HD.MMP`, `Mummy_HD.MMF` (BE) and `Mummy.mms`, `Bonus.mms` (LE). The Status line reads "Header and index mapped". |
| 2 | Ghidra addresses of the count/offset reader and the name lookup | ✅ with a correction | The header and offsets are read at `0x418120`, the names at `0x418A60`, the byte-order mark at `0x428E80`, and an archive is opened at `0x417BC0`. **There is no name lookup:** every opener passes the names flag clear and the game addresses archives by ID, so `0x418A60` is cited in its place. The layout agrees with what these routines read. |
| 3 | Probe passes on Jinx's 9 and Activity Challenge's 4; *Case File #1* recorded | ✅ | 9 of 9, 4 of 4 and 5 of 5, each exit 0. Shown failing first on three corrupted copies. |
| 4 | Level 2 identical to the CSVs; level 3 0 bad | ✅ | All 8 opened archives IDENTICAL, 7,592 members. `mmfw check: 8 archives, 0 failed`. |
| 5 | Three malformed copies rejected with a named warning, no crash | ✅ | `bad magic`, `offset … past the file's end`, `name record 0 is empty`. Each: `7 archives open, 1 failed`, exit 0. |
| 6 | Jinx starts, runs the reader, stops with the message | ✅ | Headless exit 0. The run ends on `self-test done`, then `the Gen 2 game is not playable yet`. |
| 7 | No direct file API | ✅ | The grep finds nothing, new files included. |
| 8 | 0 errors and 0 warnings in `engines/terraglyph/`; diff inside it | ✅ | Full build exit 0 with no terraglyph warnings. The rebuild of the merged tree has none either. The 8 files changed are all in `engines/terraglyph/`. |
| 9 | Fork check green for Gen 1 without an accept run | ✅ | Run 48161873510 on `26dc3dfe7b` (re-run): *Showdown* and *Phantom* 0 diff against `96fad7b110`. No accept record for that commit. |
| 10 | A `scooby-engine` run runs Jinx, passes, saves `jinx.normalized.log` | ✅ | `workflow_dispatch` [run 48174528827](https://github.com/barefootbetters/scummvm/actions/runs/48174528827) on `scooby-engine` (`a079be131d`), no accept, after #413 merged: *Showdown* PASS in 90 s, *Phantom* 98 s, *Jinx* 15 s with 16,965 lines. `Baseline saved` with `jinx.normalized.log` (973,602 bytes), which holds `MMFW: 8 archives open, 0 failed`, `mmfw check: 8 archives, 0 failed` and `self-test done`. Locally, a second *Jinx* run differs in 0 lines. |

Not checked: `mmfw_list` and `mmfw_info` interactively. The console needs a
game loop, and Jinx has none yet.

**Closed 2026-12-10 by WP-149** (its criterion 6): Jeff ran both commands in
Jinx's console, and each answer equals `Get-MmfwIndex.ps1`'s. The table is in
[EC-023 Step 3](../execution-checklists/EC-023-mmfw-pictures.md#step-3--the-screen-time-box-100).
The edge cases followed on 2026-12-11: the usage lines, both archives listed
unfiltered (2,918 rows), six `mmfw_info` members, a missing member, the
scripts archive and three unreadable paths, 17 of 17 equal to the CSVs. The
table is in [EC-022's follow-up](../execution-checklists/EC-022-mmfw-archive.md).

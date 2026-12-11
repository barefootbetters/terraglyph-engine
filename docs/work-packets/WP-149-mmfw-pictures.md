---
layout: default
title: "WP-149: The MMFW pictures (Gen 2)"
---

# WP-149: The `MMFW` pictures, and a Jinx background on screen (Gen 2)

**Status:** ✅ Done (2026-12-10), [§Result](#result): all nine criteria met, both PRs merged. D1–D3 [decided](#decisions) by Jeff on 2026-12-09, as recommended. [Pre-flight](../reference/pre-flight-WP-149-2026-12-09.md) READY the same day.
**Phase:** 3 (resource loading; first Gen 2 graphics)
**Depends on:** WP-148 ✅ (`MmfwArchive`, the mapped index, Jinx in the self-test gate), WP-015 ✅ (the Gen 1 packet this one mirrors)
**Unblocks:** Gen 2 sprites and rooms; the Gen 3 pictures of *Case File #1*, which use the same format
**Companion EC:** [EC-023](../execution-checklists/EC-023-mmfw-pictures.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, commits a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge (Gen 2) and *Case File #1* (Gen 3) through the probe only (D3).
**Estimated effort:** One session, about 4¾ hours (EC-023's time-boxes).

---

## Goal

The engine decodes every picture in Jinx's two `.MMP` archives, pixel for
pixel as the reference probe does, and draws one of the game's backgrounds
in the ScummVM window. It is the first Jinx art the fork shows, as WP-015
was for *Showdown* and *Phantom*.

## Background

[WP-148](WP-148-mmfw-archive.md) gives each member's bytes by name.
[mmfw-container](../formats/mmfw-container.md) leaves the pictures' type
block and their contents as Unknown, and names `0x413E70` in Jinx's
`Scooby.exe` as the routine to start from.

**What drafting found (2026-12-09).** A trace from that routine, and a
throwaway decoder run over every picture on hand, fit one format. All
11,084 pictures decode to exactly the expected size, in all three titles:

| Archive | Pictures | LZO1X | 8-bit | With a row table | Failed |
|---|---|---|---|---|---|
| Jinx `HD.MMP` | 1,613 | 1,501 | 1,501 | 1,495 | 0 |
| Jinx `Mummy.MMP` | 2,091 | 209 | 1,214 | 540 | 0 |
| Activity Challenge `BONUS.MMP` | 2,467 | 4 | 1,821 | 300 | 0 |
| *Case File #1* `MuseumCD.MMP` | 3,186 | 3,186 | 1,454 | 5 | 0 |
| *Case File #1* `MuseumHD.MMP` | 1,727 | 1,727 | 1,562 | 1,429 | 0 |

A background and two character sprites were written out as PNGs, and their
colours and outlines are right. The names end in `.PICT`, but this is not
the Macintosh PICT format.

**The type block** (from `0x2A + 40N`, big-endian, N members):

| Size | Field | Evidence |
|---|---|---|
| 2 | version, must be `0x0C` | code (`0x413E70`) |
| N × 1 | flags the game skips when it skips the names | code; meaning unknown |
| N × 1 | flags: `0x01` 8-bit pixels, `0x10` row table | code (`0x413D40`, `0x413E00`) |
| | flags: `0x0C` the alpha: 0 opaque, `0x04` on or off, `0x08` partial | code (`0x413DC0`, `0x412E70`) |
| N × 4 | height, then width, u16 each | code (`0x42AEC0`) and sizes |
| N × 4 | size once decompressed; 0 when the member isn't compressed | code (`0x413850`) |
| N × 1 | palette: 0 none, 1 its own, *n* ≥ 2 the archive's palette *n* − 2 | code (`0x413D60`, `0x413D90`) |
| 2 | count P of shared palettes | code |
| P × 1,024 | the shared palettes | code |

This also settles a question WP-148 left open. *Case File #1*'s
`MuseumHD.MMP` has a block 1,024 bytes longer than the others because it
carries one shared palette, which one picture uses. It isn't a Gen 3
difference.

**A picture's bytes**, in order:

1. If its decompressed size isn't 0, the member is one LZO1X stream
   (`0x42B560`). Every stream ends exactly at the member's end.
2. With palette 1, 1,024 bytes of palette: 256 colours of 4 bytes.
3. The pixels, either flat or by row table:
   - **Flat.** Height rows. An 8-bit row is padded to a multiple of 4 bytes.
   - **Row table** (checked by `0x4107C0`, drawn by `0x4109D0`). 2 × height + 1 u16 offsets from the table's
     start: height offsets to each row's runs, then height + 1 offsets to
     each row's pixels, the last being the end. A row's runs are bytes that
     alternate transparent and drawn widths, starting with transparent. They
     add up to the width, and only drawn pixels are stored.

A colour is 4 bytes: alpha, red, green, blue. The alpha is inverted, so 0 is
opaque and `FF` is transparent.

**One trap.** The last row's run list is padded to 4 bytes with leftover
bytes, 1 to 3 of them, in 463 of the pictures (408 of them in `Mummy.MMP`).
A decoder must stop when the runs reach the width, as the original does. One
that reads on to the next offset draws past the row.

## Scope

### In scope

**A. The format (docs repo).**

1. `docs/formats/mmfw-pictures.md`, a new page: the type block, the LZO1X
   stream, the palettes, the two pixel layouts and the colour order. Each
   field has its evidence level and its generation, and hex citations come
   from at least two archives. `mmfw-container.md` links to it, and its
   type-block row, *Case File #1* note and "Unknowns" are updated.
2. The trace is written up. The pre-flight found the routines that check and
   draw a row table and read the alpha (its F2), and they confirm the run
   rule, the inverted alpha and the `0x0C` flags. What reads the first flags
   array, if anything does, is looked for and stays Unknown if not found.
3. `tools/Get-MmfwPicture.ps1` (PowerShell 7, the decoding in embedded C#
   for speed). It decodes every picture of an archive, checks each size,
   and writes a CSV: index, name, width, height, flags, palette and an MD5
   of the decoded pixels. `-Name <picture> -Png <file>` writes one picture.
4. The probe is run over all five `.MMP` archives. The counts go in the
   format doc.

**B. The engine (fork, `engines/terraglyph/` only).**

5. **The type block.** `MmfwArchive`, or a pictures class over it, reads the
   block and checks its version, its length and its palette count against the
   first member's offset.
6. **The decoder**, `mmfw_picture.{h,cpp}`: a picture by name or index into a
   32-bit `Graphics::ManagedSurface` with normal (not inverted) alpha. Every
   run, offset and size is checked against the buffer and the picture's
   bounds. LZO1X per D2.
7. **The screen.** Gen 2 starts in a 32-bit format, since its art is 32-bit.
   Gen 1 keeps RGB565. What Jinx shows is D1. The self-test returns before
   the window opens, with its last two lines unchanged (pre-flight F6).
8. **Checks.** At `graphics` level 3, every picture is decoded and its MD5
   logged, in the form the probe writes, with a
   `picture check: <n> pictures, <m> failed` line.
9. **Console:** `pict_info <archive> <name>`.
   `pict_show <archive> <name>` too, if D1 gives it a window.

### Out of scope

- Sprites placed in rooms, animation, hotspots and the toolbar. They need
  the scripts (`.mms`), which have their own packet.
- How the game turns a resource number into an archive and a picture. That
  also belongs with the scripts. Here a picture is asked for by archive and
  name.
- Pictures wider or taller than the window: the top left 640 × 480 is shown.
- Sounds and films.
- Launching Activity Challenge or *Case File #1* (D3).
- Any change to Gen 1 code paths.

## Decisions

**Decided (Jeff, 2026-12-09: "Yes, as recommended"):** D1 (a), D2 (a) and D3 (a). The options not taken stay below for the record.

- **D1. What a normal Jinx launch shows.** Today it reads its archives and
  stops.
  - *(a, decided)* It draws `BKGD_MainMenu.PICT` and stays open until
    the window is closed, with the console available. `pict_show` can then
    look at any picture, and `mmfw_list` and `mmfw_info` can be run in the
    game they were written for. The self-test run still ends by itself,
    with today's lines unchanged.
  - *(b, not taken)* Decoder and checks only, no window. Smaller, but nothing can be
    looked at inside ScummVM.
- **D2. Where the LZO1X decoder lives.** ScummVM has one, but it is private
  to the Blade Runner engine (`engines/bladerunner/decompress_lzo.cpp`), so
  a TerraGlyph-only build can't link it.
  - *(a, decided)* Our own bounds-checked one in `engines/terraglyph/`.
    The fork's diff stays in one folder, as in every packet so far.
  - *(b, not taken)* Move Blade Runner's to `common/compression/` and use it from both.
    It avoids a second copy, which upstream reviewers would prefer, but it
    changes another engine. It can be done later, when the engine is
    submitted.
- **D3. Which titles.**
  - *(a, decided)* Jinx in the engine, the other two through the probe.
    Their pictures already decode, so their packets can reuse the reader.
  - *(b, not taken)* Also launch Activity Challenge. It needs its detection flag
    changed and its data added to the CI gate.

## Dependencies

- Jinx's data and `Scooby.exe` in `tools/exes/jinx/`, and the `.MMP`
  archives in `tools/exes/activity/` and `tools/exes/casefile1/`
  (gitignored, all on hand).
- Ghidra 12.1.4 and the analyzed project `ghidra\jinx.gpr` (gitignored).
- A fork worktree from `tools/New-ForkWorktree.ps1`, based on
  `a079be131d` or later, and the MSYS2 UCRT64 toolchain.
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-pictures.md` documents the type block and both pixel layouts, with
   hex citations from at least two archives, and cites the Ghidra address
   for every field marked Observed (code), including the row-table draw
   routine.
2. `Get-MmfwPicture.ps1` decodes all five archives with 0 failures: 1,613,
   2,091, 2,467, 3,186 and 1,727 pictures. It is shown to fail on a
   corrupted copy.
3. The engine's MD5 for each of Jinx's 3,704 pictures equals the probe's,
   over the bytes the pre-flight's F4 names.
4. Per D1: Jinx shows `BKGD_MainMenu.PICT`. The screen's MD5 equals the
   probe's decode of it, and a screenshot of the window is sent to Jeff.
5. Malformed pictures are rejected with a warning that names the fault, and
   the engine doesn't crash. Four cases: a wrong block version, a
   compressed stream cut short, a row offset past the end, and runs wider
   than the picture. The first two are made in a scratch copy of `HD.MMP`,
   which detection doesn't hash. The last two are made in `Mummy.MMP`, whose
   row-table pictures are mostly uncompressed, past the bytes detection
   hashes.
6. Per D1: `pict_info`, `pict_show`, `mmfw_list` and `mmfw_info` each run
   from the console in Jinx. This closes the check WP-148 left open, unless
   it has been done by then.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing.
8. TerraGlyph-only build: 0 errors and 0 warnings in `engines/terraglyph/`.
   The fork diff stays inside `engines/terraglyph/`.
9. The fork PR's `terraglyph-selftest` check is green for all three titles
   without an accept run: Gen 1 is unchanged, and Jinx only gains lines.

## Deliverables

- Fork PR on `scooby-engine`: the type block, the decoder, the Gen 2
  screen, the checks and the console commands.
- Docs PR: `mmfw-pictures.md`, the `mmfw-container.md` updates,
  `tools/Get-MmfwPicture.ps1`, the Gen 2 notes in
  [Integration §5](../02-SCUMMVM-INTEGRATION.md#5-graphics-output), this
  WP's Result, WORK_INDEX and EC-023.
- The CSVs and any PNGs stay local, and the format doc quotes the counts.

## Notes

- **Generation discipline.** Findings from the Jinx trace are Gen 2. The
  probe's runs over *Case File #1* make the layout Gen 2 and 3 (files).
- **Copyright posture.** No decoded picture goes in either repo. The docs
  carry layouts, counts and names.
- **Time in the gate.** Jinx's self-test takes about 15 s now. Decoding
  3,704 pictures adds to it, and the execution records by how much.
- **Hand-off.** Sounds are the likely next Gen 2 packet: their type block is
  2 + 10 bytes a member in every archive, read at `0x41DF20`.

## Result

Executed 2026-12-09 and 10 per [EC-023](../execution-checklists/EC-023-mmfw-pictures.md),
whose step outcomes carry the full evidence. All nine criteria are met and
both PRs are merged.

**PRs**
- Fork [barefootbetters/scummvm#125](https://github.com/barefootbetters/scummvm/pull/125),
  merged as `8151ae1b48`: the type
  block, the decoder, the Gen 2 screen, the checks and the console commands.
- Docs: [barefootbetters/terraglyph-engine#416](https://github.com/barefootbetters/terraglyph-engine/pull/416),
  merged as `743f6b5`: the format pages, the probe,
  Integration §5 and this Result.

| # | Criterion | Met | Evidence |
|---|---|---|---|
| 1 | Format page, hex citations from two archives, an address for each field from code | ✅ | [mmfw-pictures](../formats/mmfw-pictures.md), cited from `HD.MMP`, `Mummy.MMP` and *Case File #1*'s `MuseumHD.MMP`. The row table is checked at `0x4107C0` and drawn at `0x4109D0`. The first flags array is never used by the game, so its meaning stays Unknown. |
| 2 | Probe decodes all five archives, and fails on a corrupted copy | ✅ | 1,613, 2,091, 2,467, 3,186 and 1,727 pictures, 0 failed, exit 0. Exit 1 on four corrupted copies, each fault named. |
| 3 | The engine's 3,704 MD5s equal the probe's | ✅ | All identical. The compare was shown to fail on an edited log first. |
| 4 | Jinx shows the menu background; screen MD5; screenshot | ✅ | Screen MD5 `b0431642ce0c3af0809fff5c44d32deb`, the probe's decode. Screenshot sent to Jeff. |
| 5 | Four malformed cases rejected with a named warning, no crash | ✅ | Each run exits 0 and reaches `self-test done`. The warnings are in EC-023 Step 2. |
| 6 | Four console commands run in Jinx | ✅ | Run by Jeff, 2026-12-10. Each answer equals the probes'; the table is in EC-023 Step 3. This also closes the `mmfw_list` and `mmfw_info` check WP-148 left open. |
| 7 | No direct file API | ✅ | The grep finds nothing. |
| 8 | 0 errors and 0 warnings in `engines/terraglyph/`; diff inside it | ✅ | Full build exit 0, no warning there. The 11 files changed are all in that folder. |
| 9 | Fork check green for all three without an accept run | ✅ | [run 48685978776](https://github.com/barefootbetters/scummvm/actions/runs/48685978776) on `f3a23c33e3`: *Showdown*, *Phantom* and *Jinx* PASS, no accept. The same gate run locally against the `a079be131d` baseline: *Showdown* and *Phantom* 0 lines changed, *Jinx* 0 removed and 11,122 added. |

*Jinx*'s self-test takes 10 s on this machine, up from 6 s.

Not compared: a decoded picture with a capture of the original game. The
evidence for the pixels is the original's own code, two decoders that agree,
and the pictures looking right.

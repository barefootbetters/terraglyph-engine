---
layout: default
title: "WP-150: The MMFW sounds (Gen 2)"
---

# WP-150: The `MMFW` sounds, and Jinx's music and voices from the console (Gen 2)

**Status:** ✅ Done (2026-12-11), [Result](#result). D1–D3 [decided](#decisions) by Jeff the same day, as recommended. [Pre-flight](../reference/pre-flight-WP-150-2026-12-10.md) READY.
**Phase:** 3 (resource loading; first Gen 2 audio)
**Depends on:** WP-148 ✅ (`MmfwArchive`), WP-149 ✅ (the type-block reader, the Gen 2 window and console), WP-019 ✅ (the Gen 1 packet this one mirrors)
**Unblocks:** Gen 2 rooms with sound; lip sync; the Gen 3 sounds of *Case File #1*, which use the same format
**Companion EC:** [EC-024](../execution-checklists/EC-024-mmfw-sounds.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, commits a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge (Gen 2) and *Case File #1* (Gen 3) per D3.
**Estimated effort:** One session, about 6 hours (EC-024's time-boxes).

---

## Goal

The engine decodes every sound in Jinx's two `.MMA` archives, sample for
sample as the reference probe does, and plays any of them from the console.
It is the first Jinx audio in the fork, as WP-019 was for *Showdown*.

## Background

[WP-148](WP-148-mmfw-archive.md) gives each member's bytes by name.
[mmfw-container](../formats/mmfw-container.md) leaves the sounds' type block
and their contents as Unknown, and names `0x41DF20` in Jinx's `Scooby.exe`
as the routine to start from.

**What drafting found (2026-12-10).** A sound is stored one of three ways.
Two are simple. The third is a compressed format much like AAC, but not AAC,
and it holds 1,676 of Jinx's 1,812 sounds.

| Archive | Sounds | Raw | DPCM | Compressed | Compressed frames |
|---|---|---|---|---|---|
| Jinx `HD.MMA` | 507 | 0 | 2 | 505 | 32,721 |
| Jinx `Mummy.MMA` | 1,305 | 0 | 134 | 1,171 | 104,004 |
| Activity Challenge `BONUS.MMA` | 409 | 244 | 164 | 1 | 140 |
| *Case File #1* `MuseumCD.MMA` | 1,240 | 0 | 3 | 1,237 | 99,789 |
| *Case File #1* `MuseumHD.MMA` | 43 | 0 | 0 | 43 | 16,501 |

Jinx's sounds run 112 minutes and decode to 332 MB. The longest is 71
seconds. All are 16-bit at 22,050 Hz.

**How it was proved.** For the compressed sounds, the game's own decoder was
run outside the game as a reference. A 32-bit harness maps `Scooby.exe` and
calls its codec on each sound. A throwaway decoder written from the trace
was then compared with it, over all 2,957 compressed sounds in the table:

- 253,155 frames, none rejected, each ending less than a byte before its end.
- 308,647,936 samples, none more than 1 away from the reference. 99.97% are
  equal.

The [pre-flight](../reference/pre-flight-WP-150-2026-12-10.md) added two checks. A second decoder, written in C# from
this page, gives the same MD5 as the first for every compressed sound. The
game's own DPCM routine gives the same samples as ours for all 303 DPCM
sounds. The 244 raw sounds need no decoding, only a byte swap, and fit by
size.

### The type block

From `0x2A + 40N`, big-endian, N members. Read by `0x41DF20`. It is
2 + 10N bytes in all five archives.

| Size | Field | Evidence |
|---|---|---|
| 2 | version, must be 8 | code (`0x41DF20`) |
| N × 1 | flags A: bits 0–1 the rate (0 is 11,025, 1 is 22,050, else 44,100) | code (`0x41DC80`) |
| | flags A: `0x04` 16-bit, `0x08` stereo | code (`0x41DCA0`, `0x41DCC0`) |
| | flags A: `0x30` streamed; set only on 84 sounds of `BONUS.MMA` | code (`0x41DCE0`, `0x41BBB0`) |
| | flags A: `0xC0` has lip sync | code (`0x41DD90`) |
| N × 1 | flags B: bits 0–1 the codec (0 raw, 1 DPCM, 2 compressed) | code (`0x41DE30`, `0x41B320`) |
| | flags B: bits 2–6, a number used to size the stream buffer. It is 1 for raw, 2 for DPCM, 8 for compressed mono and 15 for compressed stereo, so it looks like the compression ratio. Four mono sounds in `MuseumCD.MMA` have 15. | code (`0x41DE50`); the meaning is inferred |
| N × 4 | count of lip-sync bytes, 0 for none | code (`0x41DDB0`) |
| N × 4 | size once decoded, in bytes | code (`0x41DE70`) |

### A sound's bytes

The lip-sync bytes come first, about 25 for each second, then the sound
(`0x41BD60`).

- **Raw.** Big-endian 16-bit samples (`0x42C850` swaps them).
- **DPCM** (`0x42C5F0`). One byte a sample, through a 256-entry table at
  `0x4A5EB8`. When the byte's low 7 bits are `0x30` or more, and the byte
  isn't `0xF8`, the table's value is added to the channel's last sample.
  Otherwise the value is the sample. Stereo alternates channels.
- **Compressed.** A table of big-endian u16 frame sizes, then the frames. A
  frame gives 1,024 samples a channel, so the table has
  decoded size ÷ (2,048 × channels) entries. Table and frames fill the
  member exactly.

### A compressed frame

Bits are read from the top of each byte. The parser is `0x461830`.

1. One bit, 0 in every frame.
2. 3 bits of block type: 0 long, 1 long before short, 2 long after short,
   3 eight short blocks of 128, 7 both 1 and 2. Types 4–6 look like a
   wavelet transform and weren't traced further. Every sound on hand uses
   only types 0–3.
3. For type 3, 7 bits that group the short blocks (`0x462130`).
4. One bit: is there a mid/side mask? If so, one bit a band (`0x462280`).
5. For each channel (`0x462510`):
   - **Sections** (`0x462580`): a 4-bit codebook, then a run of bands in
     5 bits, or 3 for short blocks. An all-ones run continues in the next.
   - **Scale factors** (`0x462880`): 7 bits for the first, then a Huffman
     step from the last, minus 60. One a band a group.
   - **Coefficients** (`0x462E10`): books 1–8 give four signed values, books
     9–15 give two, and book 0 is silence. In book 15, 16 means an escape
     follows.

A coefficient is the value to the power 1.5, with its sign, times the
band's gain. Gain *n* is 10^(*n*/10) × 16 rounded, over 32, up to *n* = 19,
and 10^(*n*/10) ÷ 2 rounded from 20 on. Then come the mid/side sum and an
inverse MDCT with overlap.

**Where it differs from AAC,** so a stock AAC decoder can't read it: the
power is 3/2 and not 4/3, the Huffman codes and band edges are its own, the
header is laid out differently, and the long window is neither AAC's sine nor
its KBD shape. Books 1–8 also hold only the combinations whose values add
up to an even number, 41 of 81 in books 1 and 2.

No name for the codec was found in the executable. Its closest public relative may
be AT&T and Lucent's PAC, which also switched between an MDCT and wavelets.
That is a guess.

**One trap.** A run of exactly all ones that reaches the last band is still
followed by a zero run. A decoder that stops at the last band without
reading it loses its place. Seven frames of `HD.MMA` show it.

## Scope

### In scope

**A. The format (docs repo).**

1. `docs/formats/mmfw-sounds.md`, a new page: the type block, the three
   codecs and the lip-sync bytes. Each field has its evidence level and its
   generation, and hex citations come from at least two archives.
   `mmfw-container.md` links to it, and its type-block row and "Unknowns"
   are updated.
2. `tools/Get-MmfwSound.ps1` (PowerShell 7, the decoding in embedded C# for
   speed). It decodes every sound of an archive, checks each size, and
   writes a CSV: index, name, rate, channels, codec, samples, lip-sync
   count and an MD5 of the decoded samples. `-Name <sound> -Wav <file>`
   writes one sound. It reads the codec's tables straight from `Scooby.exe`,
   so a slip in the engine's table file would show as MD5s that differ.
3. The probe is run over all five `.MMA` archives, and its compressed sounds
   are compared with the reference decoder's output.

**B. The engine (fork, `engines/terraglyph/` only).**

4. **The type block**, in an `MmfwSounds` class over `MmfwArchive`, as
   `MmfwPictures` is. It checks the version and the block's length.
5. **The decoders.** Raw and DPCM, then the compressed codec in files of its
   own. It stays in the engine's folder, as
   [Integration §6](../02-SCUMMVM-INTEGRATION.md#6-audio) allows for a codec
   only these games use. Every size, run, code and offset is checked against its buffer. The
   maths is in double precision, so the engine and the probe round alike. The
   pre-flight's two decoders, in C and C#, did so for all 2,957 sounds. Its
   F2 fixes the scaling both must use.
6. **The tables** the codec needs, per D2, as a header that
   `tools/New-MmfwCodecTables.ps1` writes from `Scooby.exe`.
7. **Checks.** At `audio` level 3, every sound is decoded and its MD5
   logged, in the form the probe writes, with a
   `sound check: <n> sounds, <m> failed` line.
8. **Console:** `snd_info <archive> <name>`, `snd_play <archive> <name>` and
   `snd_stop`. What a plain launch plays is D1.

### Out of scope

- Which sound the game plays when, with what volume and whether it loops.
  That is in the scripts (`.mms`), which have their own packet.
- Drawing mouths from the lip-sync bytes. They are read and counted only.
- The wavelet block types 4–6. No sound on hand uses them. A frame that does
  is rejected with a warning.
- Streaming from disc. A sound is decoded whole when it plays, at most about 6 MB.
- Films, and their sound.
- Any change to Gen 1 code paths.

## Decisions

**Decided (Jeff, 2026-12-10: "Yes, as recommended"):** D1 (a), D2 (a) and
D3 (a). The options not taken stay below for the record.

- **D1. What a plain Jinx launch plays.**
  - *(a, decided)* Nothing. The menu background stays silent, and
    `snd_play` plays any sound. Which music belongs to the menu is in the
    scripts, so the packet that reads them can get it right.
  - *(b, not taken)* `Title_Screen_Music.AIF` (10 seconds) behind the menu. Jinx makes
    a sound by itself, but the choice is ours, from the name alone.
- **D2. Where the codec's tables come from.** It needs 13,144 Huffman codes,
  the band edges and two windows. They sit in `Scooby.exe`, and no formula
  was found for the codes or the windows.
  - *(a, decided)* In our source, as a table file a script writes from
    `Scooby.exe`. One decoder then serves every title, and ScummVM's
    own audio decoders carry their tables this way.
  - *(b, not taken)* Read from the player's `Scooby.exe` when the game starts. The
    fork then carries none of the game's tables. Each release needs its own
    addresses, and a player must keep the executable, which detection
    already asks for.
- **D3. Which titles.**
  - *(a, decided)* Jinx in the engine, the other two through the probe,
    as in WP-149.
  - *(b, not taken)* Also launch Activity Challenge. It needs its detection flag
    changed and its data added to the CI gate.

## Dependencies

- Jinx's data and `Scooby.exe` in `tools/exes/jinx/`, and the `.MMA`
  archives in `tools/exes/activity/` and `tools/exes/casefile1/`
  (gitignored, all on hand).
- The reference harness from drafting. It is kept outside both repos, where the
  pre-flight's F1 says, and
  needs a 32-bit `gcc` in WSL.
- A fork worktree from `tools/New-ForkWorktree.ps1`, based on `8151ae1b48`
  or later, and the MSYS2 UCRT64 toolchain.
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-sounds.md` documents the type block and the three codecs, with hex
   citations from at least two archives and the Ghidra address for every
   field marked Observed (code).
2. `Get-MmfwSound.ps1` decodes all five archives with 0 failures: 507,
   1,305, 409, 1,240 and 43 sounds. It is shown to fail on a corrupted copy.
3. The probe's output for all 2,957 compressed sounds is within 1 of the
   game's own decoder at every sample, and its 303 DPCM sounds are equal to
   the game's.
4. The engine's MD5 for each of Jinx's 1,812 sounds equals the probe's.
5. Malformed sounds are rejected with a warning that names the fault, and
   the engine doesn't crash. Five cases, each in a scratch copy of `HD.MMA`,
   which detection doesn't hash: a wrong block version, a lip-sync count
   past the member's end, frame sizes that don't add up to the member, a
   frame cut short, and a section that runs past the last band.
6. The compressed decoder runs clean under ASan and UBSan over intact,
   damaged and truncated frames.
7. `snd_info`, `snd_play` and `snd_stop` each run from the console in Jinx.
   Jeff hears a voice line, a piece of music and a DPCM effect, and says
   whether they sound right. D1's choice is met.
8. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing.
9. TerraGlyph-only build: 0 errors and 0 warnings in `engines/terraglyph/`.
   The fork diff stays inside `engines/terraglyph/`.
10. The fork PR's `terraglyph-selftest` check is green for all three titles
    without an accept run: Gen 1 is unchanged, and Jinx only gains lines.

## Deliverables

- Fork PR on `scooby-engine`: the type block, the three decoders, the
  tables per D2, the checks and the console commands.
- Docs PR: `mmfw-sounds.md`, the `mmfw-container.md` updates,
  `tools/Get-MmfwSound.ps1` and `tools/New-MmfwCodecTables.ps1`, the audio notes in
  [Integration](../02-SCUMMVM-INTEGRATION.md), this WP's Result, WORK_INDEX
  and EC-024.
- The CSVs and any WAVs stay local, and the format doc quotes the counts.

## Notes

- **Generation discipline.** Findings from the Jinx trace are Gen 2. The
  probe's runs over *Case File #1* make the layout Gen 2 and 3 (files). The
  frames of *Case File #1* were decoded with Jinx's codec and tables, so
  both titles share them.
- **The last bit.** The original rounds in x87 precision. About 3 samples in
  10,000 differ from ours by 1, and this packet doesn't chase them.
- **Copyright posture.** No decoded sound goes in either repo. The docs
  carry layouts, counts and names.
- **Time in the gate.** Jinx's self-test takes about 10 s now. The
  throwaway decoder, built with optimisation, decodes `HD.MMA` in about 1 s.
  The execution records what the check adds.
- **Hand-off.** The scripts (`Mummy.mms`) are the likely next Gen 2 packet.
  They say which picture and sound belong where.

## Result

Executed 2026-12-10 and 11 per [EC-024](../execution-checklists/EC-024-mmfw-sounds.md),
whose step outcomes carry the full evidence. All ten criteria are
met and both PRs are merged.

**PRs**
- Fork [barefootbetters/scummvm#127](https://github.com/barefootbetters/scummvm/pull/127),
  merged as `e258c1f81f`: the type block, the decoders, the tables, the checks and the console
  commands.
- Docs [barefootbetters/terraglyph-engine#419](https://github.com/barefootbetters/terraglyph-engine/pull/419),
  merged as `1aada23`: the format pages, the two scripts, Integration §6 and
  this Result.

| # | Criterion | Met | Evidence |
|---|---|---|---|
| 1 | Format page, hex citations from two archives, an address for each field from code | ✅ | [mmfw-sounds](../formats/mmfw-sounds.md), cited from `HD.MMA`, `Mummy.MMA`, `BONUS.MMA` and *Case File #1*'s `MuseumHD.MMA`. |
| 2 | Probe decodes all five archives, and fails on a corrupted copy | ✅ | 507, 1,305, 409, 1,240 and 43 sounds, 0 failed, exit 0. Exit 1 on five damaged copies, each fault named. |
| 3 | The probe within 1 of the game's decoder; DPCM equal | ✅ | Its MD5s equal the pre-flight's for all 3,504 sounds. The 2,957 compressed and 303 DPCM ones were compared with the game's own code, sample by sample. |
| 4 | The engine's 1,812 MD5s equal the probe's | ✅ | All identical. The compare was shown to fail on an edited log first. |
| 5 | Five malformed cases rejected with a named warning, no crash | ✅ | Each run exits 0 and reaches `self-test done`. The warnings are in EC-024 Step 2. |
| 6 | Clean under ASan and UBSan | ✅ | 3,260 intact sounds and 118,280 damaged runs, no finding. |
| 7 | Three console commands; Jeff listens | ✅ | All three run by Jeff, 2026-12-11; the table is in EC-024 Step 3. Jeff: "Yes, they sound right" (2026-12-10). A plain launch plays nothing. |
| 8 | No direct file API | ✅ | The grep finds nothing. |
| 9 | 0 errors and 0 warnings in `engines/terraglyph/`; diff inside it | ✅ | Build exit 0, no warning. The 10 files changed are all in that folder. |
| 10 | Fork check green for all three without an accept run | ✅ | [run 48710489519](https://github.com/barefootbetters/scummvm/actions/runs/48710489519) on `b26110e99e`: *Showdown*, *Phantom* and *Jinx* PASS, no accept. The same gate run locally against the `8151ae1b48` baseline: *Showdown* and *Phantom* 0 lines changed, *Jinx* 0 removed and 5,446 added. |

*Jinx*'s self-test takes 19 s on this machine, up from 9 s.

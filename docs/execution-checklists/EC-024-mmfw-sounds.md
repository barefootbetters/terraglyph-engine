---
layout: default
title: "EC-024: WP-150 MMFW sounds run sheet"
---

# EC-024: WP-150 `MMFW` sounds — run sheet

**Paired WP:** [WP-150](../work-packets/WP-150-mmfw-sounds.md)
**Purpose:** Run WP-150 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** done 2026-12-11.

Decisions D1–D3 are the WP's, not this sheet's; Jeff decided all three on
2026-12-10, as recommended. Where a step depends on one, it names it.

---

## Pre-flight

- [x] WP-150 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1–D3 decided by Jeff (2026-12-10, as recommended), recorded in the WP
      and [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight [pre-flight-WP-150-2026-12-10](../reference/pre-flight-WP-150-2026-12-10.md),
      verdict READY. It records:
  - the pin `8151ae1b48`, and the `Scooby.exe` and `.MMA` hashes;
  - the format, confirmed by a second decoder and the game's own code (F1);
  - the scaling, the bytes to hash and four known MD5s (F2, F3);
  - where the tables are in `Scooby.exe` (F4);
  - what the engine needs to play a sound (F5), and the five damaged
    copies, byte by byte (F6).
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs
      worktree, both pushed as the claim. `C:\dev\scummvm` is untouched.

## Step 1 — The format and the probe (time-box: 2:00)

- [x] The codec's tables written out by a script, per D2 and the pre-flight's
      F4.
- [x] `tools/Get-MmfwSound.ps1` per WP §Scope 2, run over all five `.MMA`
      archives: 0 failures, counts as in the WP. CSVs saved beside the
      archives.
- [x] The probe shown to fail on a corrupted scratch copy.
- [x] Its 2,957 compressed sounds compared with the game's own decoder: no
      sample more than 1 away. Its 303 DPCM sounds equal to the game's.
- [x] `docs/formats/mmfw-sounds.md` written, and `mmfw-container.md`
      updated per WP §Scope 1.

**Outcome:** Done 2026-12-10. The hashes of `Scooby.exe` and the five
archives matched the pre-flight's. The tables script wrote 16 trees and
13,144 values, and gives the same file each time. The probe decoded all five
archives, exit 0: 507, 1,305, 409, 1,240 and 43 sounds, 0 failed, in 19 s.
The CSVs are beside the archives (gitignored).
All 3,504 rows equal the pre-flight's list, MD5 included. That list was
compared sample by sample with the game's own decoder for the 2,957
compressed sounds (none more than 1 away), and with the game's DPCM routine
for the 303 DPCM ones (all equal), so the probe's are the same samples. The
game's decoder wasn't run again here.
On the five damaged copies of the pre-flight's F6 the probe exits 1 and names
the fault each time. It exits 2 when `-Exe` isn't the known `Scooby.exe`.
One correction to the pre-flight: the longest escape on hand is 11 bits.

## Step 2 — The engine's decoders (time-box: 2:15)

- [x] The type block, raw, DPCM and the compressed codec, per WP §Scope 4
      to 6.
- [x] The level-3 sound check, its MD5s over the same bytes as the probe's.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.
- [x] A headless Jinx run: all 1,812 MD5s equal the probe's CSVs, and the
      compare shown to fail on an edited log first.
- [x] The five malformed cases of WP criterion 5, each rejected with its
      warning, no crash.
- [x] The compressed decoder under ASan and UBSan in WSL: no finding.

**Outcome:** Done 2026-12-10, fork commit `b26110e99e`. `MmfwSounds` in
`mmfw_sound.{h,cpp}`, the DPCM and compressed decoders in
`mmfw_codec.{h,cpp}`, the tables in `mmfw_codec_tables.h`. Build exit 0,
0 warnings. The level-3 check ends on
`sound check: 1812 sounds, 0 failed`. All 1,812 lines equal the probe's CSVs:
name, rate, channels, codec, length, lip-sync count and MD5. The compare was
first shown to fail on a log with one digit of one MD5 changed.
The five damaged archives: each run exits 0 and reaches `self-test done`, and
every other sound still decodes. The warnings:
`the type block's version is 7, not 8`;
`the lip sync is 2130706482 bytes, but the member has 10592`;
`the frames add up to 10543 bytes, but the sound has 10542`;
`frame 1 of 43 is cut short`;
`frame 1 of 43 has a section that runs past the last band`.
ASan and UBSan in WSL, the engine's `mmfw_codec.cpp` unchanged: all 3,260
compressed and DPCM sounds on hand, intact, and 118,280 runs over damaged,
truncated and random frames. No finding. A bounds check broken on purpose was
caught.

## Step 3 — Playing a sound (time-box: 1:00)

- [x] `snd_info`, `snd_play` and `snd_stop`. A plain launch stays silent (D1).
- [x] The self-test run still ends by itself on its two last lines, both
      unchanged.
- [x] Jeff runs the three commands in Jinx and listens to
      `Title_Screen_Music.AIF` (compressed, stereo),
      `MainMenu_NewMystery.AIF` (compressed, mono) and `Quit_ButtonNo.AIF`
      (DPCM, in `HD.MMA`).
- [x] The direct-file-API grep finds nothing.

**Outcome:** Done 2026-12-11. The code was done the day before. `snd_play` closes the console,
because an open console pauses the sound. A sound with lip sync plays at the
speech volume and any other at the effects volume. The self-test ends on its
two unchanged lines, and the grep finds nothing.
Jeff ran the console commands in Jinx on 2026-12-11; the log and Jeff's paste
hold the output:

| Command | Result |
|---|---|
| `snd_play HD.MMA Global_950_1_SHAGGY.AIF` | played twice, as speech, 1.764 s (compressed, mono) |
| `snd_play HD.MMA Quit_ButtonNo.AIF` | played, as speech, 1.811 s (DPCM) |
| `snd_info Mummy.MMA Title_Screen_Music.AIF` | sound 1155 of 1,305, compressed, 22,050 Hz, stereo, 9.938 s, md5 `eb25b1ee79f530eb1dc2aefcf7c047f9`, the probe's |
| `snd_play Mummy.MMA Title_Screen_Music.AIF` | played, as an effect, 9.938 s |
| `snd_stop`, with the music playing | the log says `sound stopped` |

On the sound, Jeff said on 2026-12-10: "Yes, they sound right". That day's log
has no sound in it, so the commands were asked for again, and the table is
from the next day.
`Global_950_1_SHAGGY.AIF` stood in for the sheet's `MainMenu_NewMystery.AIF`.
`Quit_ButtonNo.AIF` has lip sync, so it is a voice line and not an effect.

## Step 4 — The PRs (time-box: 0:45)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build: all three titles
      pass against the base's baseline. Jinx's run time recorded.
- [x] Fork PR opened.
- [x] Its `terraglyph-selftest` check is green without an accept run.
- [x] Jeff merged it.
- [x] Docs PR: the format pages, the probe, the Integration notes, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** Done 2026-12-11. `Invoke-SelfTest.ps1` against the `8151ae1b48` baseline,
2026-12-10, exit 0:

| Title | Result | Time | Baseline lines removed or changed | Added |
|---|---|---|---|---|
| *Showdown* | PASS | 92 s | 0 | 0 |
| *Phantom* | PASS | 90 s | 0 | 0 |
| *Jinx* | PASS | 19 s, 9 s before | 0 | 5,446 |

A first run failed for a reason outside the code: `-GameRoot` didn't name the
baseline's folder. [self-test](../reference/self-test.md) now says it must.
Fork PR [barefootbetters/scummvm#127](https://github.com/barefootbetters/scummvm/pull/127):
its check is green on `b26110e99e` without an accept run
([run 48710489519](https://github.com/barefootbetters/scummvm/actions/runs/48710489519):
93, 86 and 20 s), and Jeff merged it as `e258c1f81f`. Jeff merged docs PR
[#419](https://github.com/barefootbetters/terraglyph-engine/pull/419) as
`1aada23`.

## Definition of done

- Every step's outcome is recorded above.
- WP-150's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-150 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- _none yet_

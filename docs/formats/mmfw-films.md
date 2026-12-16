---
layout: default
title: "Format Spec: MMFW Films"
---

# Format Spec: `MMFW` Films (`.MMF` members)

**Status:** Mapped (WP-161, 2026-12-16): the type block, every chunk the films use, the pictures, the sounds, and how the game plays them. Every one of the 81 films on hand decodes to its end. Open: what is behind the few see-through pixels of one film, and what one byte the player sets is for.
**Engine generation:** **Gen 2** (Jinx 2001, Activity Challenge) traced in Jinx's `Scooby.exe`. *Case File #1* (Gen 3) has no films archive.
**Sample files:** the five `.MMF` archives in the local, gitignored `tools/exes/{jinx,activity}/`.
**Probe:** [`tools/Get-MmfwFilm.ps1`](../../tools/Get-MmfwFilm.ps1) decodes every film, checks it and writes MD5s of its pictures and sounds.
**Container:** [`mmfw-container.md`](mmfw-container.md): the header, offsets and names.

A film is a list of chunks: whole-screen pictures stored as changes, up to
four tracks of sound, and the times they are due. No known video codec is
involved.

Evidence levels are the container page's: **Observed (code)** cites the
address in Jinx's `Scooby.exe` (SHA-256 `136A2768…0271`) that reads the
field; **Observed (files)** holds in every film probed; **Inferred** is our
reading; **Unknown** is unmapped.

---

## The type block

It starts at `0x2A + 40N`, for N members, and runs to the first member:
4 + 26N bytes in all five archives. Numbers are big-endian. `0x408C50` (slot
4 of the films class's vtable) reads it in this order:

| Offset in the block | Size | Field | Evidence |
|---|---|---|---|
| `0` | 2 | version, must be 9 | code (`0x408C50`) |
| `2` | N × 1 | flags: bit 0 is 8-bit colour, bits 1–2 the alpha's kind | code (`0x408AB0`); 0 or 4 in every film |
| `2 + N` | N × 1 | palette, 0 for none | code (`0x408A50`, `0x408A80`); 0 in every film |
| `2 + 2N` | N × 8 | the frame: top, left, bottom, right, s16 each | code; (0, 0, 480, 640) in every film |
| `2 + 10N` | N × 4 | the scratch memory the film needs, in bytes | code (`0x408AF0`) |
| `2 + 14N` | N × 4 | [the tracks](#the-tracks), a byte each | code (`0x408B10`) |
| `2 + 18N` | N × 2 | how late the picture may run, in ms ([timing](#timing)) | code (`0x408BC0`); 1,500 in every film |
| `2 + 20N` | N × 4 | the read buffer, in bytes | code (`0x408BE0`) |
| `2 + 24N` | N × 2 | the data rate, in kbit/s | code (`0x408C00`, `0x408280`); 500 in Jinx, 250 in Activity Challenge |
| `2 + 26N` | 2 | count of shared palettes, 1,024 bytes each after it | code; 0 in every archive |

- **The scratch size** is exactly what the film's largest picture chunk
  takes, in all 81: the packed bytes of the first frame, the packed and the
  unpacked bytes of a change.
- **The data rate** sizes the disc reads: `0x408280` computes rate × 1,500 ×
  16 ÷ 125, which at 500 is 96,000 bytes, 1.5 seconds of data.

### The tracks

Four bytes a film. The tracks are counted up to the first without bit 6
(`0x408B10`).

| Bits | Meaning | Evidence |
|---|---|---|
| `0x03` | rate: 11,025 shifted left by it | code (`0x408B40`) |
| `0x04` | 16-bit | code (`0x408B60`) |
| `0x08` | stereo | code (`0x408B80`) |
| `0x10` | DPCM, else raw | code (`0x408BA0`) |
| `0x40` | the track is there | code (`0x408B10`) |

`0x440F30` gives each track a volume slider's slot: tracks 0 and 1 the
dialog's (5), track 2 the effects' (6), track 3 and up the music's (4).

---

## The chunks

A member is chunks end to end: u16 `F789`, u16 type, u32 size, then that many
bytes. The loop is `0x40AFB0`, its jump table `0x40B1AC`. Type 7 ends exactly
at the member's last byte (files).

| Type | Data | Does | Handler |
|---|---|---|---|
| 2 | u32 bytes of sound, u32 track, s32 frame or −1, the sound, 0–3 bytes of padding | [a piece of a sound](#sounds) | `0x40BBB0` |
| 3 | u32 track | the track's sound has no more | `0x40BE90` |
| 6 | u32 ms | the frame is whole; the next is due then | `0x40C250` |
| 7 | none | the film ends | `0x40C310` |
| 8 | u32 ms | a wait that isn't a frame: the picture stays | `0x40C360` |
| 10 | u32 packed, u32 unpacked, LZO1X | [the first frame](#pictures) | `0x40B2C0` |
| 11 | u32 packed, u32 unpacked, ten rectangles, LZO1X | [a change](#pictures) | `0x40B850` |

Types 0, 1, 4, 5 and 9 have handlers too. No film on hand has one.

Type 8 comes only in held stills, 166 to 186 ms apart, so that the sound
pieces keep coming.

### Pictures

Both are packed with the pictures' [LZO1X](mmfw-pictures.md#lzo1x). A pixel
is four bytes: alpha, red, green, blue. The alpha is inverted, 0 for opaque,
as in the [pictures](mmfw-pictures.md).

- **The first frame** (type 10) unpacks to the whole screen, 640 × 480 × 4 =
  1,228,800 bytes.
- **A change** (type 11) has ten rectangles (top, left, bottom, right, s16
  each) that say what to redraw, then its LZO1X at data + 88. That unpacks to
  runs over the screen's bytes, from its first:
  - s16: bytes to skip;
  - s16 *n*: above 0, *n* bytes to copy follow; below 0, one pixel follows,
    and fills −*n* bytes.

  Every pixel a change draws lies inside its rectangles (files).

Only `Intro_01b.flm` has see-through pixels: 54,086 of them, in frames 2 to
13.

### Sounds

A sound is type 2 chunks on one track, then a type 3. The first piece starts
it, at the frame it names; a piece that comes while the track plays is added
to the end. Every sound on hand starts on the frame its first piece sits at,
and none starts while its track still plays the last (files).

- **DPCM** is the sounds' ([mmfw-sounds](mmfw-sounds.md#dpcm), table
  `0x4A5EB8`, decoder `0x42C570`), with one difference: a track's last sample
  is set to 0 only when the film opens (`0x42C550`), so it **carries over**
  from one piece, and one sound, to the next.
- **Raw** 16-bit samples are big-endian (`0x407B20` → `0x405B20`).

---

## Timing

The player (`0x40AD70`) runs all chunks up to the next type 6, 7 or 8
(`0x40AEC0`). The first frame shows at once. Each later one shows when the
clock passes the film's start (`+0x448`) plus the time the last type 6 or 8
gave. If the clock is past several, all of them are decoded, so no change is
ever lost. The end comes when the last time passes.

**Sound runs ahead of the picture.** Over Jinx's 76 films, a track has 385 to
1,579 ms of sound queued beyond the picture (median 982), and never runs dry.

**When the picture is late.** If the clock passes the due time by more than
1,500 ms (`0x40AE21`–`0x40AE36`, the type block's field through `0x4078E0`
and `0x407F00`), every track is stopped and marked 1 (`0x40AE60`). Nothing
but the film's end (`0x40C310`) or a restart (`0x40AB20`) clears that mark,
and `0x40BBB0` drops a piece for a track that has it. So the rest of the film
is silent.

**Ours differs here**, on purpose. When the clock passes the end of what a
track has queued, the engine moves the film's start on by the difference. The
picture goes on from where the sound stopped, and the two stay together.

---

## How the game shows one

Sequence op 4 plays a film ([scripts](mmfw-scripts.md#a-film-or-an-animation-in-place-of-the-room)):
the room and the toolbar are hidden while it runs. Escape skips it, with the
rest of the sequence.

Two films of Jinx are named by no sequence: `BDtravelFirstEnd` (`Mummy_02.MMF`
1) and `PDAskysAndClues` (35).

---

## How it was checked

- **The probe** reads all 81 films with 0 faults, and checks every size, run,
  rectangle, time and track on the way.
- **The engine against the probe:** the same frames, length, sounds and MD5s
  for each of Jinx's 76 films. The engine has the DPCM table in its source,
  and the probe reads it from `Scooby.exe`.
- **Damaged copies:** one change whose unpacked size is 4 bytes too many, and
  one sound piece for track 5 of 4. The probe and the engine each name the
  film, the chunk and the fault.
- **Not checked:** a film side by side with the running game.

## Counts

`Get-MmfwFilm.ps1`, 2026-12-16, exit 0:

| Archive | Films | Frames | Changes | Sounds | Pieces | Type 8 | Length (ms) | Failed |
|---|---|---|---|---|---|---|---|---|
| Jinx `Mummy.MMF` | 10 | 2,935 | 1,791 | 68 | 4,578 | 0 | 241,611 | 0 |
| Jinx `Mummy_01.MMF` | 19 | 4,592 | 2,864 | 130 | 9,347 | 13 | 380,215 | 0 |
| Jinx `Mummy_02.MMF` | 43 | 9,986 | 6,446 | 227 | 15,824 | 0 | 832,697 | 0 |
| Jinx `Mummy_HD.MMF` | 4 | 535 | 224 | 18 | 1,299 | 16 | 44,570 | 0 |
| Activity Challenge `BONUS.MMF` | 5 | 860 | 552 | 23 | 1,993 | 10 | 73,297 | 0 |

## The hashes

The probe and the engine hash the same bytes: every picture chunk's unpacked
bytes in order; the last frame as red, green, blue and normal alpha; and each
track's samples as signed 16-bit little-endian, channels alternating. The
last frame of `GCfirstEntryPart01.flm` hashes to
`9728d9104997ab54c057f8bd2e2797d5`.

---

## Hex citations

Jinx `Mummy_HD.MMF`, N = 4, the block at `0x2A + 40N` = `0xCA`:

```
0x0000CA  00 09                        version 9
0x0000CC  00 00 04 04                  flags: 32-bit; alpha kind 2 in members 2 and 3
0x0000D0  00 00 00 00                  no palettes
0x0000D4  00 00 00 00 01 E0 02 80 ...  (0, 0, 480, 640), four times
0x0000F4  00 14 4B BD ...              member 0's scratch: 1,330,109 bytes
0x000104  55 55 5D 5D ...              two mono and two stereo tracks: 22,050 Hz, 16-bit, DPCM
0x000114  05 DC 05 DC 05 DC 05 DC      1,500 ms late at most
0x00011C  00 05 34 38 ...              member 0's read buffer: 341,048 bytes
0x00012C  01 F4 01 F4 01 F4 01 F4      500 kbit/s
0x000134  00 00                        no shared palettes
```

Its member 0, `GCfirstEntryPart01.flm`, from `0x136`:

```
0x000136  F7 89 00 0A 00 04 5B 60      type 10, 285,536 bytes
0x00013E  00 04 5B 56 00 12 C0 00      285,526 packed, 1,228,800 unpacked; then the LZO1X
0x045C9E  F7 89 00 06 00 00 00 04      type 6
0x045CA6  00 00 00 53                  frame 1 is due at 83 ms
0x045CAA  F7 89 00 02 00 00 0E 58      type 2, 3,672 bytes
0x045CB2  00 00 0E 4C 00 00 00 03      3,660 of sound, on track 3
0x045CBA  00 00 00 01 F8 F8 F8 F8 ...  from frame 1
0x06B81A  F7 89 00 03 00 00 00 04      type 3
0x06B822  00 00 00 00                  track 0's sound has no more
0x08056E  F7 89 00 0B 00 04 2A A0      type 11, 273,056 bytes
0x080576  00 04 2A 45 00 10 21 78      272,965 packed, 1,057,144 unpacked
0x08057E  00 00 00 00 01 BA 02 80 ...  the first rectangle: (0, 0)-(640, 442)
0x1F2266  F7 89 00 07 00 00 00 00      type 7: the end
```

---

## The routines

All Gen 2, Jinx `Scooby.exe`.

| Address | Role |
|---|---|
| `0x408C50` | reads the type block (slot 4) |
| `0x408B10`–`0x408BA0` | a film's tracks, and a track's rate, 16-bit, stereo, DPCM |
| `0x408BC0`, `0x408C00` | the lateness limit, the data rate; `0x408280` uses the rate |
| `0x407F20` | picks a track's decoder |
| `0x42C570`, `0x42C550` | DPCM, and its state set to 0 |
| `0x40AD70` | a tick of the player |
| `0x40AEC0`, `0x40AFB0` | runs the chunks to the next time; one chunk |
| `0x40AE60` | stops every track of a late film |
| `0x40AB20`, `0x40AB90` | restarts, stops a film |
| `0x440F30`, `0x440370` | op 4: starts a film; its end |

## Unknowns

- What the game shows behind a see-through pixel. The engine shows black.
- Byte `+0x34` of the application, which op 4 sets to 1 (`0x440F30`).
- Whether the cursor shows over a film. The executable never calls
  `ShowCursor`, and its window sets the cursor whenever asked (`0x4213F0`),
  so it probably does (Inferred). The engine shows it.

## References

- [WP-161](../work-packets/WP-161-jinx-films.md) and its
  [pre-flight](../reference/pre-flight-WP-161-2026-12-15.md). Two lines there
  are corrected here: a late film's limit is 1,500 ms, not half a second, and
  its sounds don't start again.
- The engine: `MmfwFilms`, `MmfwFilmReader` and `MmfwFilmPlayer` in
  `engines/terraglyph/mmfw_film.{h,cpp}`
- The films' sequences: [`mmfw-scripts.md`](mmfw-scripts.md)

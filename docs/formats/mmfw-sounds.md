---
layout: default
title: "Format Spec: MMFW Sounds"
---

# Format Spec: `MMFW` Sounds (`.MMA` members)

**Status:** Mapped (WP-150, 2026-12-10): the type block, the lip-sync bytes, and all three ways a sound is stored. Every one of the 3,504 sounds on hand decodes. Open: what one number in the type block means, and the compressed codec's three unused block types.
**Engine generation:** **Gen 2** (Jinx 2001, Activity Challenge) traced in Jinx's `Scooby.exe`; **Gen 3** (*Case File #1* 2002) from its files only.
**Sample files:** the five `.MMA` archives in the local, gitignored `tools/exes/{jinx,activity,casefile1}/`.
**Probe:** [`tools/Get-MmfwSound.ps1`](../../tools/Get-MmfwSound.ps1) decodes every sound, checks it and writes an MD5 for each.
**Container:** [`mmfw-container.md`](mmfw-container.md): the header, offsets and names.

The members' names often end in `.AIF`, but no member is an AIFF file.

Evidence levels are the container page's: **Observed (code)** cites the
address in Jinx's `Scooby.exe` (SHA-256 `136A2768…0271`) that reads the
field; **Observed (files)** holds in every archive probed; **Inferred** is
our reading; **Unknown** is unmapped. Code evidence is Gen 2. *Case File
#1*'s sounds decode with Jinx's codec and Jinx's tables, so the layout is
**Gen 2 and 3 (files)**.

---

## The type block

It starts at `0x2A + 40N`, for N members, and runs to the first member:
2 + 10N bytes in all five archives. Numbers are big-endian. `0x41DF20` (slot
4 of the sounds class's vtable) reads it in this order:

| Offset in the block | Size | Field | Evidence |
|---|---|---|---|
| `0` | 2 | version, must be 8 | code (`0x41DF20`) |
| `2` | N × 1 | flags A ([below](#flags-a)) | code (`0x41DC80`–`0x41DCE0`, `0x41DD90`) |
| `2 + N` | N × 1 | flags B ([below](#flags-b)) | code (`0x41DE30`, `0x41DE50`) |
| `2 + 2N` | N × 4 | count of lip-sync bytes, 0 for none | code (`0x41DDB0`) |
| `2 + 6N` | N × 4 | size once decoded, in bytes | code (`0x41DE70`) |

### Flags A

| Bits | Meaning | Evidence |
|---|---|---|
| `0x03` | rate: 0 is 11,025, 1 is 22,050, else 44,100 | code (`0x41DC80`) |
| `0x04` | 16-bit | code (`0x41DCA0`) |
| `0x08` | stereo | code (`0x41DCC0`) |
| `0x30` | streamed from disc as it plays | code (`0x41DCE0`, `0x41BBB0`) |
| `0xC0` | has lip sync | code (`0x41DD90`) |

Every sound on hand is 16-bit at 22,050 Hz (files). `0x30` is set on 84
sounds of `BONUS.MMA` and nowhere else.

### Flags B

| Bits | Meaning | Evidence |
|---|---|---|
| `0x03` | codec: 0 [raw](#raw), 1 [DPCM](#dpcm), 2 [compressed](#compressed) | code (`0x41DE30`, `0x41B320`) |
| `0x7C` | a number the game sizes its stream buffer by | code (`0x41DE50`); what it counts is inferred |

The number is 1 for raw, 2 for DPCM, 8 for compressed mono and 15 for
compressed stereo. **Inferred:** it is the compression ratio. Four compressed
mono sounds in `MuseumCD.MMA` have 15 all the same.

---

## A sound's bytes

`0x41BD60` loads a member: its lip-sync bytes, then the sound, to the end.

### Lip sync

One byte for each 40 ms of the sound, 25 a second. Values run from 0 up,
with 0 the commonest.

**Which mouth a byte picks** (WP-157, Observed (code)). An avatar talking
(`LipsThread`, its tick `0x441C70`) runs every 80 ms, its `Avatar`'s tag 4
([scripts](mmfw-scripts.md#avatar-10-byte-tagged-records)):

1. The place: the voice channel's time since its sound started, in ms, or 0
   if it isn't playing (`0x41C460`).
2. The level: the byte at place ÷ 40, or 0 past either end (`0x4116D0`).
3. The mouth: the first of the avatar's `LipsPicture`s, in their order,
   whose first byte is above the level (compared unsigned); the last if
   none is.
4. At most one mouth from the one before: the index is held between the
   last tick's − 1 and + 1. A new line starts from mouth 0.
5. The mouth's picture is set on the avatar's mouth sprite (its tag 3,
   `0x425000`), over whatever picture the talking label set.

Daphne's six mouths, `HD.MMP` 142–147 (`DaphneA_LIPs_0001`–`0006`), have 2,
3, 4, 6, 8 and 10: a level of 0 or 1 shows the first, 10 or more the last.
The engine keeps the bytes for this since WP-157.

`Get-MmfwScript.ps1 -Mouths <avatar> -Line <sound>` prints an avatar's
mouth at each tick over a line, from 0 ms while the sound plays, by these
steps. Fred's first line in the Game Center, `Mummy.MMA` 448, is 3,111 ms
with 78 bytes: 39 ticks, starting `0121234321`.

### Raw

Big-endian signed 16-bit samples, the channels alternating (`0x42C850` swaps
them). Only `BONUS.MMA` has any.

### DPCM

One byte a sample, the channels alternating (`0x42C5F0`). A byte looks up one
of 256 signed 16-bit values at `0x4A5EB8`:

- when its low 7 bits are `0x30` or more, and it isn't `0xF8`, the value is
  added to the channel's last sample;
- otherwise the value is the sample.

A channel starts from 0. No sound on hand leaves the 16-bit range.

### Compressed

A table of big-endian u16 frame sizes, then the frames, which fill the member
exactly. A frame is 1,024 samples a channel, so the table has
decoded size ÷ (2,048 × channels) entries.

The codec is much like AAC, but a stock AAC decoder can't read it:

- the power law is 3/2, not 4/3;
- the Huffman codes, band edges and gains are its own;
- the header is laid out differently;
- the long window is neither AAC's sine nor its KBD shape.

**Unknown:** its name. Nothing in the executable gives one. Its closest public
relative may be AT&T and Lucent's PAC, which also switched between an MDCT and
wavelets. That is a guess.

---

## A compressed frame

Bits are read from the top of each byte. The parser is `0x461830`.

1. **One bit,** 0 in every frame (files).
2. **Block type,** 3 bits:

   | Type | Block |
   |---|---|
   | 0 | long, 1,024 coefficients |
   | 1 | long, before short blocks |
   | 2 | long, after short blocks |
   | 3 | eight short blocks of 128 |
   | 4–6 | look like a wavelet transform; **Unknown**, and unused in every sound on hand |
   | 7 | long, between short blocks; also unused |

3. **Grouping,** type 3 only: 7 bits, one for each short block after the first
   (`0x462130`). A 1 joins the block to the group before it, a 0 starts a new
   one.
4. **Mid/side:** one bit. If it is 1, a mask follows, one bit a band a group
   (`0x462280`).
5. For each channel (`0x462510`), its [sections](#sections),
   [scale factors](#scale-factors) and [coefficients](#coefficients).

Fewer than 8 bits are left over at the end (files).

A **band** is a range of coefficients that share a codebook and a gain. A long
block has 49, with edges at `0x4AAE28`. A short one has 14, with edges at
`0x4AAED4`. Every band is a multiple of 4 wide.

### Sections

Runs of bands with the same codebook (`0x462580`): the codebook in 4 bits,
then the run in 5 bits, or 3 for short blocks. A run of all ones goes on in
the next 5 or 3 bits. The sections cover every band of every short block, not
one set a group.

**The trap.** A run of exactly all ones that reaches the last band is still
followed by a run of 0. A decoder that stops at the last band without reading
it loses its place. Seven frames of `HD.MMA` show it.

### Scale factors

One a band a group, skipped where the band is silent (codebook 0) in the whole
group (`0x462880`). The first is 7 bits. Each one after is a step from the
last: a value from codebook 16, less 60.

Scale factor *n* gives the band's **gain**, 0 to 96:

- 10^(*n*/10) × 16, rounded, over 32, for *n* below 20;
- 10^(*n*/10) ÷ 2, rounded, from 20 on.

### Coefficients

Codebooks 1 to 8 give four signed values at a time, 9 to 15 give two
(`0x462E10`). Codebook 0 is silence. In codebook 15, a value of 16 or −16 is
an **escape**: count ones from 4 up to the first 0, read that many bits *e*,
and the size is 2^count + *e*. The longest escape on hand is 11 bits.

A coefficient is the value to the power 3/2, with its sign, times the band's
gain.

The codes are trees of u32 nodes, root first. A node with bit 16 set branches:
a 1 bit goes to the next node, a 0 bit skips ahead by the low 16 bits. Any
other node is a value: four signed 4-bit numbers, first on top, or two signed
7-bit ones at bits 8 and 0.

| Book | Address | Values | Book | Address | Values |
|---|---|---|---|---|---|
| 1 | `0x47A5B8` | 41 | 9 | `0x48D3D8` | 121 |
| 2 | `0x47A6FC` | 41 | 10 | `0x48D79C` | 121 |
| 3 | `0x47A840` | 313 | 11 | `0x48DB60` | 225 |
| 4 | `0x47B204` | 313 | 12 | `0x48E264` | 441 |
| 5 | `0x47BBC8` | 1,201 | 13 | `0x48F028` | 625 |
| 6 | `0x47E14C` | 1,201 | 14 | `0x4903AC` | 729 |
| 7 | `0x4806D0` | 3,281 | 15 | `0x491A70` | 1,089 |
| 8 | `0x486D54` | 3,281 | 16 | `0x493C74` | 121 |

Books 1 to 8 hold only the combinations whose values add up to an even number.

### Mid and side

Where the mask is set, the second channel is the sum of the two, and the first
is the second less the first.

### Back to samples

For a block of *N* coefficients, *y*[*k*] = Σ *x*[*n*] cos(π/*N* (*n* + ½)(*k* + ½)),
times 1/(512√2) for a long block and 1/(64√2) for a short one.

Each block overlaps the one before it, with half-length *h* and window *W*:
512 and the 1,024 values at `0x4ADB28`, or 64 and the 128 values at
`0x4ACF28`. With *a* the first half of the last block and *b* the second half
of this one, for *j* from 0 to *h* − 1:

- out[*j*] = *b*[*j*] *W*[*j*] − *a*[*h*−1−*j*] *W*[2*h*−1−*j*]
- out[2*h*−1−*j*] = −*a*[*h*−1−*j*] *W*[*j*] − *b*[*j*] *W*[2*h*−1−*j*]

Between a long block and a short one the overlap is the short one, in the
middle, with 448 samples on either side copied. The ones from the newer long
block, and the ones a long block keeps for the short one after it, are negated
and reversed.

The sample is the nearest whole number, halves to even, within 16 bits. For
rates over 24,000 the game uses another long window (`0x4AAF28`). No sound
needs it, and the engine and the probe reject those rates.

---

## How it was checked

- **Against the game's own decoder.** A harness maps `Scooby.exe` and calls
  its codec (`0x45F270`, `0x45F470`). Over all 2,957 compressed sounds,
  308,647,936 samples, ours is never more than 1 away, and 99.97% are equal.
  The game rounds in x87 precision.
- **DPCM** the same way: all 303 sounds equal `0x42C5F0`'s output.
- **The engine against the probe:** the same MD5 for each of Jinx's 1,812
  sounds. The engine has the tables in its source, and the probe reads them
  from `Scooby.exe`.

## Counts

`Get-MmfwSound.ps1`, 2026-12-10, exit 0:

| Archive | Sounds | Raw | DPCM | Compressed | Frames | Types 0 / 1 / 2 / 3 | Failed |
|---|---|---|---|---|---|---|---|
| Jinx `HD.MMA` | 507 | 0 | 2 | 505 | 32,721 | 23,959 / 2,505 / 2,476 / 3,781 | 0 |
| Jinx `Mummy.MMA` | 1,305 | 0 | 134 | 1,171 | 104,004 | 78,745 / 7,282 / 7,196 / 10,781 | 0 |
| Activity Challenge `BONUS.MMA` | 409 | 244 | 164 | 1 | 140 | 87 / 14 / 14 / 25 | 0 |
| *Case File #1* `MuseumCD.MMA` | 1,240 | 0 | 3 | 1,237 | 99,789 | 72,668 / 7,628 / 7,503 / 11,990 | 0 |
| *Case File #1* `MuseumHD.MMA` | 43 | 0 | 0 | 43 | 16,501 | 13,331 / 911 / 909 / 1,350 | 0 |

## The hash

The probe and the engine hash the same bytes: the decoded samples as signed
16-bit little-endian, channels alternating, without the lip-sync bytes.
`Title_Screen_Music.AIF` hashes to `eb25b1ee79f530eb1dc2aefcf7c047f9`.

---

## Hex citations

Jinx `HD.MMA`, N = 507, the block at `0x2A + 40N` = `0x4F62`:

```
0x004F62  00 08 45 45 45 45 ...        version 8, then flags A: 22,050 Hz, 16-bit, lip sync
0x00515F  22                           flags B of member 0: compressed, number 8
0x00535A  00 00 00 32                  its 50 lip-sync bytes
0x005B46  00 01 58 00                  88,064 bytes decoded: 43 frames of 2,048
0x006332  00 12 1E 11 16 10 0E 06 ...  member 0: the lip sync
0x006364  00 03 01 4B 02 39 00 F0 ...  its frame sizes: 3, 331, 569, 240, ...
0x0063BA  10 7E 40                     frame 0: 0, type 1, no mask; book 0 for 31 + 18 bands: silence
0x0063BD  3E A0 FF FF FF 1F F0 ...     frame 1: 0, type 3, grouping 1110101

0x0050F0  45                           flags A of member 396, Quit_ButtonNo.AIF
0x0052EB  09                           flags B: DPCM, number 2
0x00598A  00 00 00 2E                  46 lip-sync bytes
0x006176  00 01 38 00                  79,872 bytes decoded, from 39,936
0x686414  F8 F8 F8 F8 F8 F8 F8 F8 ...  the sound, after its lip sync
```

Jinx `Mummy.MMA`, N = 1,305, the block at `0xCC12`:

```
0x00CC12  00 08 45 45 45 45 ...        version 8, then flags A
0x00D097  0D                           flags A of member 1155, Title_Screen_Music.AIF: stereo, no lip sync
0x00D5B0  3E                           flags B: compressed, number 15
0x00E852  00 00 00 00                  no lip sync
0x00FCB6  00 0D 60 00                  876,544 bytes decoded: 214 frames of 4,096
0x1CF7975 00 05 01 D3 03 19 01 07 ...  its frame sizes: 5, 467, 793, 263, ...
```

Activity Challenge `BONUS.MMA`, N = 409, the block at `0x4012`:

```
0x0041AD  04                           flags B of member 0: raw, number 1
0x004346  00 00 01 07                  263 lip-sync bytes
0x0049AA  00 07 11 FE                  463,358 bytes decoded, and as many stored: 0x76313 - 0x500E - 263
```

*Case File #1* `MuseumHD.MMA`, N = 43, the block at `0x6E2` (Gen 3, files):

```
0x0006E2  00 08 05 05 05 05 ...        version 8, then flags A: no lip sync
0x00070F  22                           flags B of member 0: compressed, number 8
0x0007E6  00 03 70 00                  225,280 bytes decoded: 110 frames of 2,048
0x000892  00 03 01 08 01 7F 00 DD ...  its frame sizes
0x00096E  10 7E 40                     frame 0, the same silence as in Jinx
```

---

## The routines

All Gen 2, Jinx `Scooby.exe`.

| Address | Role |
|---|---|
| `0x41DF20` | reads the type block (slot 4) |
| `0x41DC80`, `0x41DCA0`, `0x41DCC0` | flags A: rate, 16-bit, stereo |
| `0x41DCE0`, `0x41DD90` | flags A: streamed, lip sync |
| `0x41DE30`, `0x41DE50` | flags B: codec, the number |
| `0x41DDB0`, `0x41DE70` | the lip-sync count, and the decoded size |
| `0x41BD60` | loads a member |
| `0x41B320` | picks the decoder; `0x41BBB0` is the streaming path |
| `0x4116D0` | the lip-sync byte at a place in ms (WP-157) |
| `0x441C70` | `LipsThread`'s tick: picks the mouth |
| `0x42C850` | raw: swaps the bytes |
| `0x42C5F0` | DPCM |
| `0x45F270`, `0x45F470` | compressed: start a decoder, and decode |
| `0x461830` | a frame's header |
| `0x462130`, `0x462280` | the grouping, and the mid/side mask |
| `0x462510` | a channel; `0x462580` its sections, `0x462880` its scale factors, `0x462E10` its coefficients |

## Unknowns

- What the number in flags B counts.
- Block types 4 to 6, and the codec's name.
- Which sound plays when. That is in the scripts
  ([container](mmfw-container.md#unknowns)).

## References

- [WP-150](../work-packets/WP-150-mmfw-sounds.md) and its
  [pre-flight](../reference/pre-flight-WP-150-2026-12-10.md)
- The engine: `MmfwSounds` in `engines/terraglyph/mmfw_sound.{h,cpp}`, the
  codecs in `mmfw_codec.{h,cpp}`, their tables written by
  [`tools/New-MmfwCodecTables.ps1`](../../tools/New-MmfwCodecTables.ps1), and
  [Integration §6](../02-SCUMMVM-INTEGRATION.md#6-audio)
- The Gen 1 sounds: [`audio-archives.md`](audio-archives.md)

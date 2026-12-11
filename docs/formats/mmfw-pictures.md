---
layout: default
title: "Format Spec: MMFW Pictures"
---

# Format Spec: `MMFW` Pictures (`.MMP` members)

**Status:** Mapped (WP-149, 2026-12-10): the type block, the LZO1X stream, the palettes, both pixel layouts and the colour order. Every one of the 11,084 pictures on hand decodes. One field's meaning is open: the first flags array, which Jinx's executable never uses.
**Engine generation:** **Gen 2** (Jinx 2001, Activity Challenge) traced in Jinx's `Scooby.exe`; **Gen 3** (*Case File #1* 2002) from its files only.
**Sample files:** the five `.MMP` archives in the local, gitignored `tools/exes/{jinx,activity,casefile1}/`.
**Probe:** [`tools/Get-MmfwPicture.ps1`](../../tools/Get-MmfwPicture.ps1) decodes every picture, checks it and writes an MD5 for each.
**Container:** [`mmfw-container.md`](mmfw-container.md): the header, offsets and names.

The members' names often end in `.PICT`, but this is not the Macintosh PICT
format.

Evidence levels are the container page's: **Observed (code)** cites the
address in Jinx's `Scooby.exe` (SHA-256 `136A2768…0271`) that reads the
field; **Observed (files)** holds in every archive probed; **Unknown** is
unmapped. Code evidence is Gen 2. The same layout decodes every *Case
File #1* picture, so it is **Gen 2 and 3 (files)**.

---

## The type block

It starts at `0x2A + 40N`, for N members, and runs to the first member.
Numbers are big-endian. `0x413E70` (slot 4 of the pictures class's vtable,
`0x47703C`) reads it in this order:

| Offset in the block | Size | Field | Evidence |
|---|---|---|---|
| `0` | 2 | version, must be `0x0C`, else the reader's error 4 | code (`0x413E70`) |
| `2` | N × 1 | flags A, meaning Unknown ([below](#flags-a)) | code (`0x413E70`): read or skipped, never used |
| `2 + N` | N × 1 | flags B ([below](#flags-b)) | code (`0x413D40`, `0x413DC0`, `0x413E00`) |
| `2 + 2N` | N × 4 | height, then width, a u16 each | code (`0x42AEC0`), and the sizes fit |
| `2 + 6N` | N × 4 | size once decompressed, 0 if the member isn't compressed | code (`0x413E20`, used by `0x413850`) |
| `2 + 10N` | N × 1 | palette: 0 none, 1 its own, *n* ≥ 2 the archive's palette *n* − 2 | code (`0x413D60`, `0x413D90`) |
| `2 + 11N` | 2 | P, the number of shared palettes | code (`0x413E70`) |
| `4 + 11N` | P × 1,024 | the shared palettes | code (`0x428710`) |

P is 0 in four of the five archives. *Case File #1*'s `MuseumHD.MMP` has one
shared palette, which one picture uses (`BKGD_Credits.PICT`, palette 2).
That is the 1,024 bytes by which its block is longer than 4 + 11N.

### Flags A

`0x413E70` reads this array only when the archive is opened with names, and
seeks past it otherwise. Every opener in the game passes the names flag clear
([container](mmfw-container.md#names-at-runtime)), so the shipped game never
loads it. Its array object is at `+0x470` (data at `+0x478`). Besides the
reader, the executable touches it only in the constructor (`0x413B60`), the
destructor (`0x413BF0`), a writer that mirrors the reader (`0x414150`) and two
routines that size the arrays (`0x4142D0`, `0x414560`). None of them tests a
value. **Unknown:** what it recorded. The values seen are `0x00` to `0x30`;
`0x29` (1,500 of 1,613 in `HD.MMP`) and `0x01` (920 of 2,091 in `Mummy.MMP`)
are the commonest in Jinx.

### Flags B

| Bits | Meaning | Evidence |
|---|---|---|
| `0x01` | 8-bit pixels, through a palette; clear is 32-bit | code (`0x413D40`) |
| `0x0C` | the alpha: 0 opaque, `0x04` on or off, `0x08` partial | code (`0x413DC0`, `0x412E70`) |
| `0x10` | stored by a row table; clear is flat | code (`0x413E00`) |

No other bit is set in any of the five archives. The decoded alphas agree
with `0x0C` in the files: the 752 pictures with 0 are opaque in every pixel,
and the 337 with `0x04` hold only opaque and fully transparent pixels. All
but one of the 9,995 with `0x08` hold partial ones.

---

## A picture's bytes

`0x413850` loads a member, in this order:

1. **Decompress.** If the decompressed size isn't 0, the member is one
   [LZO1X](#lzo1x) stream (`0x42B560`).
2. **Palette.** With palette 1, the first 1,024 bytes are 256 colours
   (`0x4287A0`).
3. **Pixels**, to the end: [flat](#flat) or by a [row table](#row-table).

### Colours

A colour is 4 bytes, in a palette and in 32-bit pixels alike: **alpha, red,
green, blue**. The alpha is inverted: 0 is opaque and `FF` is transparent
(`0x412E70` returns it as is, and returns 0 for a picture whose `0x0C` flags
are 0). The game byte-swaps each colour as it loads (`0x405C10`, `0x429080`),
which leaves blue first and alpha last in memory.

The colours are not multiplied by their alpha: partly transparent pixels with
a channel above their opacity are common in all five archives (files).

Index 0 is transparent in an 8-bit picture with alpha. For a flat one,
`0x412E70` tests the index and doesn't read the palette. The first palette
entry is `FF 00 00 00` in every picture that has its own palette (files), so
reading the palette gives the same answer.

### Flat

Height rows, top to bottom. A 32-bit row is width × 4 bytes. An 8-bit row is
padded to a multiple of 4. The rows fill the rest of the member exactly
(files).

### Row table

Checked by `0x4107C0`, drawn by `0x4109D0`; `0x410720` finds the pixel at a
point.

| Offset in the table | Size | Field |
|---|---|---|
| `0` | height × 2 | offset of each row's runs |
| `2 × height` | (height + 1) × 2 | offset of each row's pixels; the last is the end |
| after | | the runs, then the pixels |

Offsets are big-endian u16s from the table's start. A row's **runs** are
bytes that alternate transparent and drawn widths, starting with transparent.
Only drawn pixels are stored. `0x4107C0` rejects the table unless:

- the row offsets ascend, and the last is below the first pixel offset;
- the pixel offsets never descend;
- each row's runs, read until they reach the width, stop exactly at it;
- each row's drawn widths, times the pixel size, equal its pixel bytes.

In the files the first row's runs also start right after the offsets, and the
last pixel offset is always the member's end.

**The trap.** The last row's run list is padded to 4 bytes with 1 to 3
leftover bytes in 463 pictures: 408 in `Mummy.MMP`, 3 in `MuseumCD.MMP` and 52
in `MuseumHD.MMP`. They aren't always zero. Stop at the width, as the game
does. Reading on to the next offset draws past the row.

### LZO1X

The standard LZO1X stream, with no header of its own (`0x42B560`). Every one
of the 6,627 compressed pictures ends with the marker `11 00 00` at the
member's last byte, and makes exactly the size the block gives.

A stream is a list of instructions. Each copies bytes from the stream
(literals), or copies a match from earlier output and then 0 to 3 literals:

| First byte *t* | Copies | From how far back |
|---|---|---|
| 0–15, after a match with no literals | 3 + *t* literals (0: longer) | — |
| 0–15, after a match with 1–3 literals | 2 bytes | 1 to 1,024 |
| 0–15, after a run of literals | 3 bytes | 2,049 to 3,072 |
| 16–31 | 2 + (*t* & 7) bytes (0: longer) | 16,385 to 49,151; 16,384 is the end marker |
| 32–63 | 2 + (*t* & 31) bytes (0: longer) | 1 to 16,384 |
| 64–255 | 1 + (*t* >> 5) bytes | 1 to 2,048 |

A first byte over 17 is a run of *t* − 17 literals instead. The engine's
decoder (`engines/terraglyph/lzo1x.cpp`) and the probe's are both written from
this table.

---

## Counts

`Get-MmfwPicture.ps1`, 2026-12-09, exit 0:

| Archive | Pictures | LZO1X | 8-bit | Row table | Last row padded | Failed |
|---|---|---|---|---|---|---|
| Jinx `HD.MMP` | 1,613 | 1,501 | 1,501 | 1,495 | 0 | 0 |
| Jinx `Mummy.MMP` | 2,091 | 209 | 1,214 | 540 | 408 | 0 |
| Activity Challenge `BONUS.MMP` | 2,467 | 4 | 1,821 | 300 | 0 | 0 |
| *Case File #1* `MuseumCD.MMP` | 3,186 | 3,186 | 1,454 | 5 | 3 | 0 |
| *Case File #1* `MuseumHD.MMP` | 1,727 | 1,727 | 1,562 | 1,429 | 52 | 0 |

The largest is 1,920 × 2,303 (`Mummy.MMP`). One picture in *Case File #1*,
`LOlftLtMask.PICT`, is 8-bit with no palette: a mask with nothing to colour
it. The probe writes it as grey. Gen 2 has none like it, and the engine
rejects one.

## The hash

The probe and the engine hash the same bytes: width × height × 4, in the
order red, green, blue, alpha, with normal alpha (255 is opaque), and
0, 0, 0, 0 for a pixel a row table leaves out. `BKGD_MainMenu.PICT` hashes to
`b0431642ce0c3af0809fff5c44d32deb`.

---

## Hex citations

Jinx `HD.MMP`, N = 1,613, the block at `0x2A + 40N` = `0xFC32`:

```
0x00FC32  00 0C 29 29 29 29 ...        version 0x0C, then flags A
0x010281  19 19 19 19 ...              flags B: 8-bit, partial alpha, row table
0x0108CE  00 2A 00 1D ...              member 0 is 42 high, 29 wide
0x012202  00 00 07 F0 ...              2,032 bytes once decompressed
0x013B36  01 01 01 01 ...              its own palette
0x014183  00 00                        no shared palettes
0x014185  16 FF 00 00 00 F0 4D ...     member 0: 22 - 17 = 5 literals, the first palette entry FF 00 00 00
0x0145FA  51 0E 0C 70 6C 11 00 00      its end, on the LZO1X end marker
```

Jinx `Mummy.MMP`, N = 2,091, the block at `0x146E2`:

```
0x0146E2  00 0C 20 20 20 01 ...        version 0x0C, then flags A
0x01578E  01 E0 02 80                  member 21, BKGD_MainMenu.PICT: 480 high, 640 wide
0xAF964F  00 65 23 02 00 64 23 02 ...  its first pixels: opaque, red 65, green 23, blue 02
0x015CD2  00 18 00 1A                  member 358: 24 high, 26 wide, flags 0x18 (32-bit, row table)
0x2C71BF2 00 62 00 69 00 70 ...        its row offsets; 0x62 = 2 x (2 x 24 + 1)
0x2C71C22 00 D0 00 F8 01 38 ...        its pixel offsets
0x2C71C52 07 B0                        the last: the member's end
0x2C71C54 05 05 05 02 03 03 03         row 0's runs, 26 in all: 5 clear, 5 drawn, 5 clear, 2 drawn, ...
0x2C71CC2 FE 08 08 08 FE 09 08 08      row 0's first pixels, almost transparent; 10 drawn x 4 = 0xF8 - 0xD0
```

*Case File #1* `MuseumHD.MMP`, N = 1,727, the block at `0x10E02` (Gen 3,
files):

```
0x010E02  00 0C 30 30 30 30 ...        version 0x0C, then flags A
0x011B82  01 E0 02 80 ...              member 0 is 480 high, 640 wide
0x01367E  00 12 C0 00 ...              1,228,800 bytes once decompressed
0x015839  00 01 FF 00 00 00 ...        one shared palette, and its first entry
0x0D18AA  23 B9 0D 14 0D 11 00 00      member 0's end, on the LZO1X end marker
```

---

## The routines

All Gen 2, Jinx `Scooby.exe`.

| Address | Role |
|---|---|
| `0x413E70` | reads the type block (slot 4) |
| `0x414150` | writes one (slot 5); nothing in the game was seen to call it directly |
| `0x413D40`, `0x413DC0`, `0x413E00` | flags B: 8-bit, the alpha as 0 to 3, row table |
| `0x413D60`, `0x413D90` | the palette's kind (0, 1 or 2 for shared), and the shared palette's number |
| `0x413DE0`, `0x413E20` | the size pair, and the decompressed size |
| `0x413850` | loads a member: reads, decompresses, then swaps the palette and pixels |
| `0x42B560` | the LZO1X decoder |
| `0x410960` | swaps a row table's offsets and its 32-bit pixels |
| `0x4107C0` | checks a row table |
| `0x4109D0` | draws a row-table picture |
| `0x410720` | the pixel at a point of a row-table picture, or none |
| `0x412E70` | the alpha at a point |

## Unknowns

- What flags A recorded.
- How a resource number reaches an archive and a picture. That belongs with
  the scripts ([container](mmfw-container.md#unknowns)).

## References

- [WP-149](../work-packets/WP-149-mmfw-pictures.md) and its
  [pre-flight](../reference/pre-flight-WP-149-2026-12-09.md)
- The engine: `MmfwPictures` in `engines/terraglyph/mmfw_picture.{h,cpp}`,
  and [Integration §5](../02-SCUMMVM-INTEGRATION.md#5-graphics-output)
- The Gen 1 pictures: [`tgifile-art.md`](tgifile-art.md#cel-format)

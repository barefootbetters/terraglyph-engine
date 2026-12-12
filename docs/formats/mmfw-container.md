---
layout: default
title: "Format Spec: MMFW Container"
---

# Format Spec: `MMFW` Container (Gen 2/3 archive format)

**Status:** Header and index mapped against Jinx's `Scooby.exe` (WP-148, 2026-12-08): the 36-byte header, the offset table, the name records and where the per-member block sits. The pictures' type block and contents are mapped in [mmfw-pictures](mmfw-pictures.md) (WP-149, 2026-12-10), the sounds' in [mmfw-sounds](mmfw-sounds.md) (WP-150, 2026-12-10), and the scripts' in [mmfw-scripts](mmfw-scripts.md) (WP-151, 2026-12-11). The films' are not.
**Engine generation:** **Gen 2** (Jinx 2001, Activity Challenge) and **Gen 3** (Case File #1 2002). Case File #2 (2003) runs a different engine with no `MMFW` ([WP-005](../work-packets/WP-005-engine-family-check.md)).
**Sample files:** the 18 archives in the local, gitignored `tools/exes/{jinx,activity,casefile1}/` (table below).
**Probe:** [`tools/Get-MmfwIndex.ps1`](../../tools/Get-MmfwIndex.ps1) lists each member (index, name, offset, size) and checks the index.
**Vision doc reference:** [Project Vision](../01-VISION.md) — Engine Lineage section

This is the archive container that **replaced** Gen 1's `TGIFILE.ART`
format starting with Jinx at the Sphinx (Oct 2001). One archive holds one
kind of resource, named by its tag: films, sounds, pictures or scripts.

Evidence levels: **Observed (code)** means the Ghidra trace of Jinx's
`Scooby.exe` (SHA-256 `136A2768…0271`, project `ghidra\jinx.gpr`) shows the
code reading the field; **Observed (files)** means the bytes fit in every
archive probed but no code read was traced; **Inferred** is a reading of
the values; **Unknown** is unmapped.

---

## Layout

Numbers are big-endian in an archive whose marker at `0x10` is `MM` and
little-endian when it is `II` (the scripts archives). Offsets are from the
start of the file.

```
Offset              Size        Field                                   Evidence
------------------  ----------  --------------------------------------  -------------------
0x00                16          tag string, "MMFW <Type>", NUL-padded   Observed (code)
0x10                2           byte-order mark: "MM" or "II"           Observed (code)
0x12                2           version, must be 3                      Observed (code)
0x14                4           checksum of bytes 0x18 to the end       Observed (code)
0x18                2           archive ID                              Observed (code)
0x1A                4           build stamp A                           Observed (code)
0x1E                4           build stamp B                           Observed (code)
0x22                2           member count N                          Observed (code)
0x24                4 x (N+1)   member offsets, ascending; the last     Observed (code)
                                is the file size
"MM" archives only:
0x24 + 4(N+1)       2           0x0000 (the reader rejects any other)   Observed (code)
0x2A + 4N           32 x N      member names, NUL-padded                Observed (code)
0x2A + 36N          4 x N       one u32 a member                        Observed (code)
0x2A + 40N          to offset 0 the type's own block                    Observed (code); pictures' fields
                                                                        in mmfw-pictures, sounds' in
                                                                        mmfw-sounds, others Unknown
"II" (scripts) archives:
0x24 + 4(N+1)       to offset 0 the scripts' own block                  Observed (code): mmfw-scripts
```

Member *i* is the bytes from offset *i* to offset *i*+1. All of it is
Gen 2. The probe found the same index in *Case File #1*'s five archives, so
the header, offsets and names are **Gen 2 and 3 (files)**; the Ghidra trace
is Gen 2 only.

### The fields

- **Tag string (`0x00`, 16 bytes).** The reader reads 16 bytes and compares
  them, as a C string, with the class's own tag: `MMFW Films`,
  `MMFW Pictures`, `MMFW Scripts` or `MMFW Sounds`. A mismatch is the
  reader's error 3. So the magic and the content tag are one field, not two.
  The four tags are the strings at `0x4748FC`, `0x477028`, `0x477188` and
  `0x47746C`, each returned by a one-instruction virtual (`0x408C40`,
  `0x413E60`, `0x41A170`, `0x41DF10`), slot 3 of its class's vtable.
- **Byte-order mark (`0x10`).** `FUN_00428E80` reads 2 bytes: `II`
  (`0x4949`) sets the stream to little-endian, `MM` (`0x4D4D`)
  big-endian, anything else is error 11. Every later number is read through
  that stream. This is why the scripts archives' `II 03 00` and the others'
  `MM 00 03` carry the same version.
- **Version (`0x12`).** A u16 that must be 3, else error 3.
- **Checksum (`0x14`).** A u32. When the open call's fourth argument is set,
  the reader seeks to the end, then back to `0x18`, runs a CRC over every
  byte from `0x18` to the end and compares (error 6). The CRC
  (`FUN_004285C0`, table from `FUN_00428580`) is MSB-first with polynomial
  `0x04C11DB7` and initial value 0, but its table is built as the XOR of
  `poly << k` for each set bit *k* of the index, which is not the standard
  CRC-32 table. Recomputed that way, it matches the stored value in
  `HD.MMA` (`BC DE 37 7F`), `HD.MMP`, `Mummy_HD.MMF`, `Mummy.mms`
  (`CA 87 42 65`, stored little-endian) and Activity Challenge's
  `Bonus.mms`. Every opener in the game passes 0, so the shipped game never
  checks it.
- **Archive ID (`0x18`).** A u16. The openers hand it back to their caller,
  which registers the archive under it (`FUN_004176C0` into the table at
  `0x4CCE00`, from `FUN_00407D20` for films). It is also the key of the
  build-stamp check. Values in Jinx: `0x0000` (`Mummy.MMP`, `Mummy.MMA`,
  `Mummy_HD.MMF`, `Mummy.mms`), `0x03E8`, `0x07D0` and `0x0BB8` (the three
  CD films), `0x2710` (`HD.MMA`, `HD.MMP`). **Observed (code):** a resource
  field in the scripts is a u32 with the archive's ID in the high 16 bits and
  the member's index in the low 16 (`0x412CA0`; WP-151). `0x27100622` is
  `HD.MMP` member 1,570. An object number in the scripts is built the same
  way (`0x419AA0`). See [mmfw-scripts](mmfw-scripts.md#references).
- **Build stamps (`0x1A`, `0x1E`).** Two u32s. `FUN_004241C0` formats
  `MM_TIMESTAMP_<ext>_<ID as %04X>`, finds it in the table at `0x4A5848`
  and accepts the archive if either stamp equals the table's value, else
  error 5. The table holds one entry for each of Jinx's nine archives, and
  each matches:

  | Table entry | Value | Archive | `0x1A` | `0x1E` |
  |---|---|---|---|---|
  | `MM_TIMESTAMP_MMP_0000` | `2E24A214` | `Mummy.MMP` | `2E24A214` | `2E24A214` |
  | `MM_TIMESTAMP_MMP_2710` | `2E0F2AC1` | `HD.MMP` | `2E0F2AC1` | `2E0F2AC1` |
  | `MM_TIMESTAMP_MMA_0000` | `2E1CE8AC` | `Mummy.MMA` | `2E1CE8AC` | `2E1CE8AC` |
  | `MM_TIMESTAMP_MMA_2710` | `2E0E96A8` | `HD.MMA` | `2E0F0329` | `2E0E96A8` |
  | `MM_TIMESTAMP_MMF_0BB8` | `2E1705E1` | `Mummy.MMF` | `2E1705E1` | `2E1705E1` |
  | `MM_TIMESTAMP_MMF_03E8` | `2E16DA43` | `Mummy_01.MMF` | `2E16DA43` | `2E16DA43` |
  | `MM_TIMESTAMP_MMF_07D0` | `2E24B282` | `Mummy_02.MMF` | `2E24B282` | `2E24B282` |
  | `MM_TIMESTAMP_MMF_0000` | `2E170BFB` | `Mummy_HD.MMF` | `2E170BFB` | `2E170BFB` |
  | `MM_TIMESTAMP_MMS_0000` | `AE24FDB6` | `Mummy.mms` | `AE26DA7B` | `AE24FDB6` |

  So an archive is tied to the executable it shipped with. What the stamp
  values count is **Unknown**.
- **Count and offsets (`0x22`, `0x24`).** `FUN_00418120` reads the u16
  count, calls the class's slot 6 to size its arrays, then reads count + 1
  u32 offsets. The last equals the file size in all 18 archives probed.
- **The zero after the offsets.** `FUN_00418A60` reads a u16 and rejects
  the archive (error 4) unless it is 0. It was 0 in all 14 `MM` archives.
- **Names (`0x2A + 4N`).** When the open call's third argument is set,
  `FUN_00418A60` reads N × 32 bytes of names and then N u32s; when it is
  clear, it seeks to `0x2A + 40N`, past both. The seek is the code's own
  statement that each name is 32 bytes and the u32s follow them. Names are
  ASCII, NUL-padded, up to 31 characters (`ToolbarSSsnackBoxAnim_0001.PICT`
  in `HD.MMP`); one in `HD.MMA` ends in a space
  (`Kings_Armory_150H_2_SHAGGY.AIF `). No `MM` archive repeats a name, even
  ignoring case.
- **The u32 a member (`0x2A + 36N`).** Read into its own array by the same
  routine. **Inferred:** Mac file dates (seconds since 1904): `HD.MMA`'s
  first is `B7 85 E1 C1`, which falls in July 2001.
- **The type's own block (`0x2A + 40N` to the first member).** Read by slot 4
  of each class: films `0x408C50`, pictures `0x413E70`, sounds `0x41DF20`,
  scripts `0x41A180`. The films' block starts with a u16 that must be 9.
  Sizes from the probe: 2 + 10 bytes a member in every sounds archive,
  4 + 11 a member and 1,024 a shared palette in the pictures, about 26 a
  member in the films. The pictures' fields are in
  [mmfw-pictures](mmfw-pictures.md#the-type-block) and the sounds' in
  [mmfw-sounds](mmfw-sounds.md#the-type-block); the others are the
  hand-off to their own resource packets.

### Names at runtime

The shipped game never reads the names. The four openers, called at startup
from `FUN_004217C0` for each archive listed in the string resources
`0x1DB`–`0x1E1`, all pass 0 as the open call's third argument: scripts
(`FUN_00419730`), pictures (`FUN_00421EC0` → `FUN_00413230`), sounds
(`FUN_00421EE0` → `FUN_0041B020`) and films (`FUN_00407BD0`). Nothing in the
executable touches the names buffer (`+0x46C`) but the constructors and
destructors, the reader (`0x418A60`), a writer (`0x418BC0`) and two array
helpers (`0x4186A0`, `0x418900`): there is no lookup by name. The game
addresses an archive by its ID (`0x18`). The names are still the archive's
own record of each member, and the engine's reader indexes members by them
(WP-148).

### The routines

All Gen 2, Jinx `Scooby.exe`. Ghidra's auto-analysis made no functions at
the vtable targets; the trace created them in a read-only session.

| Address | Role |
|---|---|
| `0x417A60` | base constructor: clears the names flag (`+0x42E`) and the checksum flag (`+0x42F`) |
| `0x417BC0` | open(spec, path, names flag, checksum flag): opens the file, then calls slot 4 |
| `0x418120` | reads the header: tag string, byte order, version, checksum, ID, stamps, count, offsets |
| `0x418A60` | reads the zero u16, then the names and the u32 array, or seeks past them |
| `0x417E40` | after open: the build-stamp check (`0x4241C0`) |
| `0x428E80` | reads the byte-order mark and sets the stream's order |
| `0x4285C0`, `0x428580` | the checksum and its table |
| `0x4184F0` | constructor of the class that adds the names and the u32 array; films, pictures and sounds derive from it |
| `0x419EE0` | the scripts constructor: it derives from the base (`0x417A60`) directly, so the scripts archives have no names (WP-148 D3). Their block is in [mmfw-scripts](mmfw-scripts.md) |

The reader's errors are the class's base code plus 3 (tag, byte order or
version), 4 (the zero u16), 5 (build stamp), 6 (checksum), 7 (read) or
9 (seek).

### Hex citations

Big-endian (`MM`), Jinx `HD.MMA` (507 members):

```
0x000000  4D 4D 46 57 20 53 6F 75 6E 64 73 00 00 00 00 00  MMFW Sounds.....
0x000010  4D 4D 00 03 BC DE 37 7F 27 10 2E 0F 03 29 2E 0E  MM....7.'....)..
0x000020  96 A8 01 FB 00 00 63 32 00 00 8C 92 ...           count 0x01FB, offset 0 = 0x6332
0x000810  00 7D 82 32 00 00 47 6C 6F 62 61 6C 5F 39 35 30  last offset 0x7D8232 (file size), 00 00, "Global_950…"
0x004776  B7 85 E1 C1 B7 85 E1 EA ...                       the u32 array (0x2A + 36 × 507)
```

Big-endian (`MM`), Jinx `HD.MMP` (1,613 members) and `Mummy_HD.MMF` (4):

```
HD.MMP        0x000010  4D 4D 00 03 C5 B0 53 8B 27 10 2E 0F 2A C1 2E 0F
              0x000020  2A C1 06 4D                                      count 0x064D
              0x001958  00 AB E2 2E 00 00 41 68 6D 65 64 53 7A 41 4C 69  last offset 0xABE22E, 00 00, "AhmedSzALi…"
Mummy_HD.MMF  0x000010  4D 4D 00 03 F1 36 2A 15 00 00 2E 17 0B FB 2E 17
              0x000020  0B FB 00 04                                      ID 0x0000, count 4
              0x000034  00 A1 17 BE 00 00 47 43 66 69 72 73 74 45 6E 74  last offset 0xA117BE, 00 00, "GCfirstEnt…"
```

Little-endian (`II`), Jinx `Mummy.mms` (1,666 members) and Activity
Challenge's `Bonus.mms` (380):

```
Mummy.mms  0x000000  4D 4D 46 57 20 53 63 72 69 70 74 73 00 00 00 00  MMFW Scripts....
           0x000010  49 49 03 00 CA 87 42 65 00 00 7B DA 26 AE B6 FD  II, version 3, checksum 0x654287CA
           0x000020  24 AE 82 06 EF 17 01 00                          count 0x0682, offset 0 = 0x117EF
           0x001A2C  83 89 0D 00 0C 00 FF FF FF FF ...                last offset 0xD8983 (file size), then the scripts' block
Bonus.mms  0x000010  49 49 03 00 75 46 D3 15 00 00 76 B6 24 AE 76 B6
           0x000020  24 AE 7C 01 79 36 00 00                          count 0x017C, offset 0 = 0x3679
           0x000614  34 6C 04 00 0C 00 FF FF ...                      last offset 0x46C34 (file size)
```

### Every archive on hand

`Get-MmfwIndex.ps1` passes on all 18 (2026-12-08): magic and tag, byte
order, ascending offsets, the last offset equal to the file size, and in the
`MM` archives non-empty, unrepeated names.

| Title | Archive | Tag | Order | ID | Members | Type block (bytes) |
|---|---|---|---|---|---|---|
| Jinx (Gen 2) | `HD.MMA` | Sounds | BE | `0x2710` | 507 | 2 + 10 × N |
| | `HD.MMP` | Pictures | BE | `0x2710` | 1,613 | 4 + 11 × N |
| | `Mummy.MMA` | Sounds | BE | `0x0000` | 1,305 | 2 + 10 × N |
| | `Mummy.MMF` | Films | BE | `0x0BB8` | 10 | 264 |
| | `Mummy_01.MMF` | Films | BE | `0x03E8` | 19 | 498 |
| | `Mummy_02.MMF` | Films | BE | `0x07D0` | 43 | 1,122 |
| | `Mummy_HD.MMF` | Films | BE | `0x0000` | 4 | 108 |
| | `Mummy.MMP` | Pictures | BE | `0x0000` | 2,091 | 4 + 11 × N |
| | `Mummy.mms` | Scripts | LE | `0x0000` | 1,666 | 64,959 |
| Activity Challenge (Gen 2) | `BONUS.MMA` | Sounds | BE | `0x0000` | 409 | 2 + 10 × N |
| | `BONUS.MMF` | Films | BE | `0x0000` | 5 | 134 |
| | `BONUS.MMP` | Pictures | BE | `0x0000` | 2,467 | 4 + 11 × N |
| | `Bonus.mms` | Scripts | LE | `0x0000` | 380 | 12,385 |
| *Case File #1* (Gen 3) | `MuseumCD.MMA` | Sounds | BE | `0x3A98` | 1,240 | 2 + 10 × N |
| | `MuseumCD.MMP` | Pictures | BE | `0x1388` | 3,186 | 4 + 11 × N |
| | `MuseumHD.MMA` | Sounds | BE | `0x2710` | 43 | 2 + 10 × N |
| | `MuseumHD.MMP` | Pictures | BE | `0x0000` | 1,727 | 4 + 11 × N + 1,024 |
| | `Museum.MMS` | Scripts | LE | `0x0000` | 1,195 | 51,977 |

"Type block" is the bytes from `0x2A + 40N` (from the end of the offset table
in a scripts archive) to the first member. *Case File #1*'s `MuseumHD.MMP`
has 1,024 bytes more than the other pictures archives because it carries one
[shared palette](mmfw-pictures.md#the-type-block). The layout allows any
number of them, so it isn't a Gen 3 difference (WP-149).

The `HD` and `Mummy` archives share no member names. Which one the game
reads a resource from is for the Gen 2 resource packets.

---

## Hypotheses (unverified)

| Hypothesis | Evidence | Confidence |
|---|---|---|
| The u32 a member after the names is a Mac file date | Values like `B785E1C1` fall in mid-2001 counted from 1904 | Medium |
| `.MMF`, `.MMA`, `.MMP` extensions encode content category and the tag is redundant | The extension and the tag agree in all 18 archives; the stamp check keys on the extension | Medium |

The earlier hypotheses about the header are settled above: `MM 00 03` and
`II 03 00` are a byte-order mark and version 3, and the header carries the
count and the offset table. The archive ID is not a base added to a
resource number: a resource number is the ID in its high 16 bits and the
member in its low 16 ([mmfw-scripts](mmfw-scripts.md#references), WP-151).
The pictures aren't compressed with
`TGIFILE.ART`'s `F0` encoding: they use LZO1X, or nothing
([mmfw-pictures](mmfw-pictures.md#lzo1x)).

---

## Unknowns

- What the build stamps at `0x1A` and `0x1E` count.
- The films' type block's fields. The scripts archives have no names; their
  block is mapped in [mmfw-scripts](mmfw-scripts.md).
- The films' own format.

## Investigation plan

1. **Type blocks.** Trace slot 4 of the films class (`0x408C50`) for the
   fields after the u32 array. The pictures (`0x413E70`, WP-149) and the
   sounds (`0x41DF20`, WP-150) are done.
2. **Resource numbers.** Follow the archive table at `0x4CCE00` to the
   routine that turns a resource number into an archive and an index.
3. **Gen 3.** Trace *Case File #1*'s own executable: its archives are read
   here by the Gen 2 layout, from the files only.

## Success conditions

1. Sub-header field layout fully documented. **Met (WP-148):** the header,
   offset table and names are mapped against the executable.
2. At least one payload entry extracted from a `MuseumCD.MMP` or `Mummy.MMF`,
   decoded and rendered to PNG/BMP matching in-game output. **Decoded
   (WP-149):** every picture of both archives' titles and of Activity
   Challenge, with `BKGD_MainMenu.PICT` shown in the engine. The decoder
   agrees with the original's own routines; no picture has been compared
   with a capture of the running game.

---

## Engine generation correspondence

| Gen | Title | Archive files | Format spec |
|---|---|---|---|
| 1 | Showdown | `TGIFILE.ART`, `Music.dat`, `Sfx.dat`, `Voice.dat` | [`tgifile-art.md`](tgifile-art.md) (+ [`audio-archives.md`](audio-archives.md) for Gen 1 audio) |
| 1 | Phantom | `TGIFILE.ART`, `MUSIC.DAT`, `SFX.DAT`, `VOICE.DAT`, verified Gen 1 by [WP-006](../work-packets/WP-006-phantom-archive-format.md) | same as Showdown |
| 2 | Jinx | `Mummy*.MMF`, `HD.MMA`, `HD.MMP`, `Mummy_HD.MMF`, `Mummy.mms` | this doc |
| 2 | Activity Challenge (WP-013) | `BONUS.MMF`, `BONUS.MMA`, `BONUS.MMP`, `Bonus.mms` | this doc |
| 3 | Case File #1 | `MuseumCD.MMP`, `MuseumCD.MMA`, `MuseumHD.MMP`, `MuseumHD.MMA`, `Museum.MMS` | this doc |
| — (not this lineage, [WP-005](../work-packets/WP-005-engine-family-check.md)) | Case File #2 | `.bul` bulk archives with a `.inx` index; no `MMFW` | not this doc; see [scooby-exe §Case File #2](scooby-exe.md#case-file-2-wp-005) |

---

## References

- [WP-148](../work-packets/WP-148-mmfw-archive.md): the mapping and the engine's `MmfwArchive`
- [`mmfw-pictures.md`](mmfw-pictures.md) ([WP-149](../work-packets/WP-149-mmfw-pictures.md)): the pictures' type block and contents
- [`mmfw-sounds.md`](mmfw-sounds.md) ([WP-150](../work-packets/WP-150-mmfw-sounds.md)): the sounds' type block and contents
- Vision doc: [Project Vision](../01-VISION.md) — Engine Lineage section
- Companion specs: [`tgifile-art.md`](tgifile-art.md) (Gen 1 archive format), [`audio-archives.md`](audio-archives.md), [`scooby-exe.md`](scooby-exe.md)

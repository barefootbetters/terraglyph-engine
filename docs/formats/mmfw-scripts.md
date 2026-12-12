---
layout: default
title: "Format Spec: MMFW Scripts"
---

# Format Spec: `MMFW` Scripts (`.mms`)

**Status:** Mapped (WP-151, 2026-12-11): the block, the members, the references, and five types' fields. Every one of the 3,241 objects on hand is read and checked. WP-152 (2026-12-11) adds the cursors (`CursorSet`, `Cursor`, `RawPicture`), the button's states and hit test, and what the main menu does with them. Open: one header value, and the fields of every other type.
**Engine generation:** **Gen 2** (Jinx 2001, Activity Challenge) traced in Jinx's `Scooby.exe`; **Gen 3** (*Case File #1* 2002) from its files only.
**Sample files:** `Mummy.mms`, `Bonus.mms` and `Museum.MMS` in the local, gitignored `tools/exes/{jinx,activity,casefile1}/`.
**Probe:** [`tools/Get-MmfwScript.ps1`](../../tools/Get-MmfwScript.ps1) reads every object, checks it and writes an MD5 for each.
**Container:** [`mmfw-container.md`](mmfw-container.md): the header and offsets. The scripts archive is the one little-endian (`II`) archive, and it has no member names.

The scripts are not a language. The game's scenes are C++ classes in the
executable (`SceneMainMenu`, `SceneTitleScreen` and others, by their RTTI
names). The scripts archive is the data they are built from: a database of
typed objects, with its own schema.

Evidence levels are the container page's: **Observed (code)** cites the
address in Jinx's `Scooby.exe` (SHA-256 `136A2768…0271`) that reads the
field; **Observed (files)** holds in every archive probed; **Inferred** is
our reading; **Unknown** is unmapped. Code evidence is Gen 2. The block's
layout holds in all three titles, so it is **Gen 2 and 3 (files)**. The
types differ by title (*Case File #1*'s scenes are `SM…` types), so the
field maps are Jinx's.

---

## The block

It starts at the end of the offset table, `0x24 + 4(N + 1)` for N
members, and runs to the first member. Little-endian throughout. The block
reader is `0x41A180`, slot 4 of the scripts class's vtable (`0x47719C`).

| Size | Field | Evidence |
|---|---|---|
| 2 | version, must be 12 | Observed (code): `0x41A180` |
| 2 | the strings' Mac script: if not −1, the member's strings are converted from code page 10,000 + this value. −1 in all three | Observed (code): `0x419820` |
| 2 | −1 in all three | Unknown: `0x41A180` stores it, and nothing found reads it |
| 4 | *base*: the first object a negative reference reaches. 1 in Jinx, 2 in Activity Challenge, 905 in *Case File #1* | Observed (code): `0x419DB0` |
| 4 | how many objects a negative reference reaches: 1,665, 378 and 290. *base* + this − 1 is the last object in all three | Observed (files) |
| 2 | *idOffset*, added to a reference's archive ID. 0 in all three | Observed (code): `0x419DB0` |
| 2 | T, the number of types: 104, 89 and 125 | Observed (code) |
| T × 2 | each type's record size in bytes | Observed (code); the members fit them |
| 2, 4 | the type-name count, and the names' length in bytes | Observed (code) |
| count × 4 | each type name's offset in the names | Observed (code) |
| length | the type names, NUL-ended (`Animation`, …, `MummyApplication`) | Observed (code) |
| N × 4 | each object's record count | Observed (code); the members fit them |
| N × 2 | each object's type | Observed (code) |
| 2, 4, N × 4, length | the object names, as for the types (`theMummyApplication`, `Daphne_A`, …) | Observed (code) |

The block ends exactly at the first member in all three archives. The type
names and the object names number T and N.

## The members

Member *i* is object *i*. Its bytes are its record count times its type's
record size. The records are packed with 2-byte alignment: a 4-byte field
can sit at offset 2.

Two types add NUL-ended strings after their records (Observed (files)):

- **`Animation`**: one, its own name.
- **`SceneSplashScreen`**: three video file names.

No other type has a byte after its records, and every member of the three
archives fits, with no byte left over. Strings appear in 135, 53 and 105
members respectively.

## How the game reads a record

An object is opened into a handle (`0x419AA0`). Its object number is the
scripts archive's ID in the high 16 bits and the member's index in the low
16. The archives register under their IDs. `0x419820` fills the handle with:

- the member's bytes;
- its record count;
- its type's record size;
- the header's *base*, reach and *idOffset*.

Four accessors read a field, given a record and a byte offset:

| Accessor | Reads |
|---|---|
| `0x419C50` | a u32 |
| `0x419C30` | a u16 |
| `0x419D80` | two s16s, x then y |
| `0x419DB0` | an object reference, as below |

## References

Observed (code), and checked over all three titles: every reference in the
five mapped types lands, on an object of the type the code expects or on a
member of an archive on hand.

**An object field** holds an i32 *v* (`0x419DB0`):

- 0 is none.
- A negative *v* is the object number *g* = *base* + |*v*| − 1.
- A positive *v* is *g* = *v* − 1.
- The archive ID is *g* / `0x7FFF` + *idOffset*, and the index is
  *g* mod `0x7FFF`.

Jinx's base is 1, so there −*i* is object *i*. In Activity Challenge, base 2,
the main menu's −326 is object 327, `theMainMenuButtons`.

**A picture or sound field** holds a u32 (`0x419C50`). `FFFFFFFF` is none
(`0x412CA0`). Otherwise the high 16 bits are the archive's ID (the
container's `0x18`) and the low 16 the member. The field's type says
whether it names a picture or a sound. In Jinx the main menu's background is
`0x00000015`, `Mummy.MMP` (ID 0) member 21. `mainMenuPicture` names
`0x27100622`, `HD.MMP` (ID `0x2710`) member 1,570.

| Title | References landed | None | Bad |
|---|---|---|---|
| Jinx | 334 | 25 | 0 |
| Activity Challenge | 240 | 1 | 0 |
| *Case File #1* | 86 | 0 | 0 |

## The mapped types

The classes were found from their RTTI names: `SceneMainMenu`'s vtable is
`0x479694`, `ThreeStateButton`'s `0x477E20`.

### `MummyApplication` (204 bytes)

51 object references, one record.

- The application's constructor (`0x402480`) opens object number 0, the
  first member of the scripts archive with ID 0.
- It reads `0xBC` (`theGameCursors`) and `0xC0`
  (`theCommonApplicationData`). Observed (code).
- **`0x88` is the main menu scene**, read by the accessor `0x403E90`.
  Observed (code).
- `0x8C`–`0x9C` have accessors of their own (`0x403EB0`–`0x403F30`).
  The application's loop (`0x402861`) opens a scene by number through a
  52-way switch (table `0x403D30`). The cases the main menu's clicks reach
  (WP-152):

  | Scene number | Case | Field | Accessor | In Jinx (Observed, files) |
  |---|---|---|---|---|
  | 4 | `0x4038F8` | `0x9C` | `0x403F30` | `theQuitScene`, object 1508 |
  | 5 | `0x403848` | `0x94` | `0x403EF0` | `theSignInScene`, object 1498 |
  | 9 | `0x4038B3` | `0x90` | `0x403ED0` | `theSoundScene`, object 1505 |

  Scene 2 opens `0xB4` (`theTitleScene`) and scene 3 `0x98`
  (`theLevelScene`).
- **`0xBC` is the cursors**, a `CursorSet`, handed to `0x43D240`. Observed
  (code).
- All 51 fields are object references, and every one lands. Observed
  (files).

### `MainMenuScene` (20 bytes)

Read by `SceneMainMenu`'s constructor, `0x450BB0`.

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | background picture, drawn at (0, 0) in layer 0 (`0x431890`) | picture | Observed (code) |
| `4` | music | sound | Inferred (files): Activity Challenge's names a sound, Jinx's is none, and Jinx's code doesn't read it |
| `8` | a sound, kept at `+0x80` | sound | Observed (code); used by the input |
| `0xC` | a sound, kept at `+0x84` | sound | Observed (code); used by the input |
| `0x10` | the buttons | object, a `ThreeStateButton` | Observed (code): passed to the scene base, `0x438660` |

### `ThreeStateButton` (26 bytes)

One button a record. The scene base (`0x438660`) reads every record in turn
and builds each button with `0x431D30`.

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | the button's ID, the key the scene keeps it under | u32 | Observed (code) |
| `4` | layer | u16 | Observed (code): `0x425210` |
| `6` | x, then y, of the top-left corner | two s16s | Observed (code): `0x419D80`. Each of Jinx's four menu buttons at rest equals the background at its (x, y), pixel for pixel |
| `10` | the picture shown at rest | picture | Observed (code): the one `0x431D30` draws first |
| `14` | the picture shown pressed, state 2 | picture | Observed (code): slot 2 |
| `18` | the picture shown under the mouse, state 1 | picture | Observed (code): slot 1 |
| `22` | the cursor's ID over the button | u32 | Observed (code): the mouse region's base (`0x4341B0`) takes it as its cursor. `0x9F` (159, `pawOpenCursor`) in Jinx |

WP-151 named offsets 14 and 18 the other way round. WP-152 traced the
states through the mouse region.

**The mouse region** (`0x4345B0`, vtable `0x477FBC`) has three handlers:

- **A mouse event over it** (`0x4346D0`). A press (event flag 2) marks it
  pressed and shows state 2. While the button is held (flag 1) and it is
  pressed, it stays in state 2. On the release, if pressed, it shows state 1
  and calls the sprite's hit test with the point; a hit fires the click.
  Any other event shows state 1.
- **Enter** (`0x4346B0`) runs the region's enter callback (`+0x24`) and
  clears the press. So a press dragged off and back on gives no click.
- **Leave** (`0x434790`) shows state 0 and runs the leave callback (`+0x30`).

**The hit test** (`0x425040`, slot 9 of the sprite's vtable `0x4778AC`):
the point must be inside the picture, on a pixel whose transparency
(`0x412E70`, byte 3 of the pixel: 0 opaque, `0xFF` clear) is at most the
global at `0x4CD15C`, which is 0 in the file. So only fully opaque pixels
hit. In the engine's decoded pictures, that is alpha 255. Observed (code).

**The main menu's callbacks** (`SceneMainMenu`, `0x450BB0`):

- **Rollover voices.** Through `0x4389D0` → `0x43C590`, the buttons with
  IDs 2 and 3 get enter callbacks `0x44E600` and `0x44E610`. Each plays
  one of the scene's sounds (offset 8, then 0xC) with `0x4352F0`. IDs 0
  and 1 have none. Observed (code).
- **Clicks.** The click handler `0x450AF0` switches on the button's ID and
  stores the next scene's number (`0x402790` → `0x43CA30`, `this + 0x184`):
  - ID 0, Play: the number the application keeps in its slot 2
    (`0x430E50`), known only at run time;
  - ID 1, Quit: 4;
  - ID 2, New Mystery: 5;
  - ID 3, Sound: 9.

  The numbers resolve to scenes through the application's switch (see
  `MummyApplication`). Then `0x43CB30` sets cursor 151 and the scene's
  buttons are disabled. Observed (code).
- **The background's cursor** is 100: `0x450BB0` passes it to `0x431890`,
  which passes it to the region (`0x434240`). Observed (code).

### `Picture` (10 bytes)

| Offset | Field | Read as |
|---|---|---|
| `0` | picture | picture |
| `4` | x, then y | two s16s |
| `8` | layer | u16 |

Observed (code): `0x442F00`, and `SceneTitleScreen`'s constructor
`0x439F70`, read it this way into the same sprite constructor, `0x425270`.

### `Sound` (4 bytes)

One sound a record. Observed (code): `0x4515E0`, a constructor of
`MiniComputerGameScene`'s, reads every record of `mcIncorrectSounds` this way.

### `CursorSet` (4 bytes)

One cursor a record, an object reference to a `Cursor`. `0x43D240` reads
every record in turn. Observed (code).

### `Cursor` (20 bytes)

One record, read by `0x43D240`.

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | the cursor's ID, the key in the application's map (`this + 0x12C`) | u32 | Observed (code): `0x419C50`, then `0x40F560` |
| `4` | the hotspot: x, then y | two s16s | Observed (code): `0x43E050` → `0x419D80` |
| `8` | the time between frames | u32 | Observed (code): `0x43E080`, read only for an animated cursor. 0 for Jinx's still cursors and 80 for the animated ones. Milliseconds is Inferred: the animated cursor hands it to a timer object (`0x423FE0`) |
| `0xC` | the pictures, a `RawPicture` | object | Observed (code): `0x419DB0` |
| `0x10` | handed to the animated cursor | u32 | Observed (code): `0x445CB0`'s fourth argument. `FFFFFFFF` in all but `helpCursor`, whose `0x271001F8` is `HD.MMA` member 504 (a sound, Inferred) |

**Still or animated is decided by the ID:** below `0x97` (151) a still
cursor (`0x425600`) shows the first picture only; from 151 an animated one
(`0x445CB0`, `0x445AA0`) shows every picture in turn. Observed (code). In
Jinx the IDs are 100–160 with no gap: 100–150 still, 151–160 animated.

Activity Challenge numbers its direction cursors from 103 and *Case File #1*
from 104, with frame time 80, so their games don't split at 151. Their code
isn't traced here.

### `RawPicture` (4 bytes)

One picture a record, read with `0x419C50` for each. Observed (code). *Case
File #1* calls the same 4-byte list `PictureList` (Observed, files: each
cursor's field `0xC` names one).

### Every other type

Read and size-checked only. Their fields are for the packets that need
them.

## The cursors on hand

| Archive | Cursors | Still | With 4 frames | Pictures from |
|---|---|---|---|---|
| Jinx `Mummy.mms` | 61 | 51 | 10 | `HD.MMP`, and `Mummy.MMP` for the items |
| Activity Challenge `Bonus.mms` | 13 | 3 | 10 | `BONUS.MMP` |
| *Case File #1* `Museum.MMS` | 16 | 3 | 13 | `MuseumHD.MMP`, `MuseumCD.MMP` |

Jinx's `arrowCursor` (100) is `GLBLcursorReArrow_0001`, 32×32, hotspot
(8, 12). `pawOpenCursor` (159) is `GLBLcursorRePawOpen_0001`–`0004`, 32×32,
hotspot (12, 11). Both are flags `0x19`, 32-bit with alpha.

## Counts

| Archive | Types | Types used | Objects | With strings | Time to probe |
|---|---|---|---|---|---|
| Jinx `Mummy.mms` | 104 | 99 | 1,666 | 135 | under 0.1 s |
| Activity Challenge `Bonus.mms` | 89 | 76 | 380 | 53 | under 0.1 s |
| *Case File #1* `Museum.MMS` | 125 | 92 | 1,195 | 105 | under 0.1 s |

## How it was checked

- **The probe** reads all three archives with 0 faults. It writes
  `<archive>.scripts.csv`: index, name, type, records, bytes, strings, and
  the MD5 of the member.
- **The engine** (`engines/terraglyph/mmfw_script.cpp`) logs the same values
  at `resource` level 3. All 1,666 of Jinx's lines equal the probe's CSV.
- **Five damaged copies** of `Mummy.mms`, each one change past byte 5,000,
  are each refused by the probe and by the engine with the fault named:
  - a version other than 12;
  - a type count that runs past the block;
  - an object whose type is past the type count;
  - a record count that doesn't fit the member;
  - a reference past the last object.
- **ASan and UBSan.** `mmfw_script.cpp`, unchanged, was built with both
  in WSL and run over 90,000 damaged copies of the three archives: one to
  four bytes, u16s or u32s set to random or edge values, in the block or the
  members. 65,970 opened and 24,030 were refused, with no finding.

The checks run in this order, so that each fault is caught by its own check:

1. The version.
2. Each count and length against the block.
3. That the names number the types and the members.
4. That the block ends at the first member.
5. That *base* + reach − 1 is the last object.
6. Every object's type, then every member's size, then the strings.
7. The references.

## Hex citations

The block's start in all three:

```
Mummy.mms   0x001A30  0C 00 FF FF FF FF 01 00 00 00 81 06 00 00 00 00 68 00   12, -1, -1, base 1, reach 1,665, idOffset 0, 104 types
            0x001A42  0A 00 16 00 06 00 0A 00 ...                             the record sizes: 10, 22, 6, 10, ...
Bonus.mms   0x000618  0C 00 FF FF FF FF 02 00 00 00 7A 01 00 00 00 00 59 00   base 2, reach 378, 89 types
Museum.MMS  0x0012D4  0C 00 FF FF FF FF 89 03 00 00 22 01 00 00 00 00 7D 00   base 905, reach 290, 125 types
```

`theMainMenuScene` and the first record of its buttons:

```
Mummy.mms  0x0BB0E6  15 00 00 00 FF FF FF FF F2 01 00 00 F3 01 00 00 71 FA FF FF
                     background 21; music none; sounds 498, 499; buttons -1423 = object 1423
           0x0BB07E  01 00 00 00 C9 00 03 00 12 01 B6 02 00 00 B7 02 00 00 B8 02 00 00 9F 00 00 00
                     ID 1; layer 201; at (3, 274); pictures 694, 695, 696; 0x9F
Bonus.mms  0x0265E1  35 01 00 00 3C 01 00 00 DE 00 00 00 C0 00 00 00 BA FE FF FF
                     background 309; music 316; sounds 222, 192; buttons -326 = object 327 (base 2)
           0x026579  01 00 00 00 C9 00 21 00 E6 00 02 06 00 00 03 06 00 00 04 06 00 00 6F 00 00 00
                     ID 1; layer 201; at (33, 230); pictures 1538, 1539, 1540; 0x6F
```

A `Picture` in both:

```
Mummy.mms  0x032476  22 06 10 27 0C 00 00 00 C9 00   HD.MMP (0x2710) member 1,570, at (12, 0), layer 201
Bonus.mms  0x0166A9  78 05 00 00 08 00 F6 FF C9 00   BONUS.MMP member 1,400, at (8, -10), layer 201
```

The cursors (WP-152):

```
Mummy.mms   0x031775  64 00 00 00 08 00 0C 00 00 00 00 00 17 FF FF FF FF FF FF FF
                      arrowCursor: ID 100; hotspot (8, 12); time 0; pictures -233 = object 233; none
            0x031609  B0 05 10 27                       arrowPicture: HD.MMP member 1,456
            0x031829  9F 00 00 00 0C 00 0B 00 50 00 00 00 0E FF FF FF FF FF FF FF
                      pawOpenCursor: ID 159; hotspot (12, 11); time 80; object 242
            0x03168D  D1 05 10 27 D2 05 10 27 D3 05 10 27 D4 05 10 27   pawOpenPictures: HD.MMP 1,489-1,492
            0x031C39  DA FE FF FF D9 FE FF FF D8 FE FF FF ...           theGameCursors: objects 294, 295, 296, ...
Bonus.mms   0x016079  64 00 00 00 08 00 0C 00 00 00 00 00 B8 FF FF FF FF FF FF FF
                      arrowCursor: ID 100; hotspot (8, 12); -72 = object 73 (base 2)
            0x01612D  6F 00 00 00 0C 00 0B 00 50 00 00 00 AF FF FF FF FF FF FF FF
                      pawOpenCursor: ID 111; time 80
Museum.MMS  0x00DEB9  64 00 00 00 08 00 0C 00 00 00 00 00 01 00 00 00 FF FF FF FF
                      arrowCursor: ID 100; 1 = object 0, arrowPicture, a PictureList
            0x00DDDD  72 06 00 00                       arrowPicture: MuseumHD.MMP (ID 0) member 1,650
            0x00DF95  70 00 00 00 0C 00 0B 00 50 00 00 00 0C 00 00 00 FF FF FF FF
                      pawOpenCursor: ID 112; time 80; 12 = object 11, pawOpenPictures
```

## The routines

All Gen 2, Jinx `Scooby.exe`.

| Address | Role |
|---|---|
| `0x41A180` | reads the block (vtable `0x47719C`, slot 4) |
| `0x419AA0` | opens an object into a handle, by object number |
| `0x419820` | fills the handle: bytes, counts, the record size, the header values; converts the strings |
| `0x419C50`, `0x419C30`, `0x419D80`, `0x419DB0` | read a u32, a u16, a point, an object reference |
| `0x412CA0` | opens a resource by number: none for `FFFFFFFF`, else the archive by the high half |
| `0x402480` | the application: opens object 0 |
| `0x403E90` | the application's main menu scene (`0x88`) |
| `0x450BB0` | `SceneMainMenu`'s constructor |
| `0x438660` | the scene base: builds the buttons |
| `0x431D30` | `ThreeStateButton`'s constructor |
| `0x439F70`, `0x442F00` | read `Picture` records |
| `0x4515E0` | reads a `Sound` object |
| `0x43D240` | reads the `CursorSet` and each `Cursor` (WP-152) |
| `0x425600`, `0x445CB0` | a still cursor, an animated one |
| `0x4345B0` | `ThreeStateButton`'s mouse region (vtable `0x477FBC`: `0x4346D0` events, `0x4346B0` enter, `0x434790` leave) |
| `0x425040` | the sprite's hit test, per pixel |
| `0x450AF0` | `SceneMainMenu`'s click handler |
| `0x44E600`, `0x44E610` | its rollover voices |
| `0x402790` → `0x43CA30` | stores the next scene's number |
| `0x402861` | the application's scene switch (table `0x403D30`) |

## Unknowns

- The block header's second u16, −1 in all three.
- The fields of every type but the eight above.
- The frame time's unit (milliseconds is Inferred).
- How Activity Challenge and *Case File #1* split still cursors from
  animated ones.
- Whether a rollover voice stops the one before it: not traced. The engine
  plays one at a time.
- Whether the strings' script is ever set: it isn't in any file on hand.

## References

- [WP-151](../work-packets/WP-151-mmfw-scripts.md) and its
  [pre-flight](../reference/pre-flight-WP-151-2026-12-11.md), where the
  fields were traced.
- [WP-152](../work-packets/WP-152-jinx-input.md) and its
  [pre-flight](../reference/pre-flight-WP-152-2026-12-11.md): the cursors,
  the button and the menu's input.
- [`mmfw-container.md`](mmfw-container.md),
  [`mmfw-pictures.md`](mmfw-pictures.md),
  [`mmfw-sounds.md`](mmfw-sounds.md).

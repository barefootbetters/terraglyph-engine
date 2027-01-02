---
layout: default
title: "Format Spec: MMFW Scripts"
---

# Format Spec: `MMFW` Scripts (`.mms`)

**Status:** Mapped (WP-151, 2026-12-11): the block, the members, the references, and five types' fields. Every one of the 3,241 objects on hand is read and checked. WP-152 (2026-12-11) adds the cursors (`CursorSet`, `Cursor`, `RawPicture`), the button's states and hit test, and what the main menu does with them. WP-153 (2026-12-12) adds `QuitScene` and `Animation`: every op of the step format, the Quit scene's callbacks, and the scene switch by number. WP-154 (2026-12-12) adds `SoundScene` and `Slider`: the drag, the value and its rounding, the Sound scene's callbacks and the game state's volumes. WP-155 (2026-12-12) adds `SignInScene`, `Letter`, `TextDisplay`, `SelectableTextDisplay` and `CharacterToLetterMap`: the Sign In scene, its text, its player list, and a player's save. WP-156 (2026-12-13) adds `LevelScene`, `ClueList`, `ClueInformation`, `SuspectList` and `SuspectInformation`: the Level scene, its click, and the new mystery with its generator and decks. WP-158 (2026-12-14) adds the room's states and clicks, its exits, the avatars' answers, the idle timer, ops 7, 10, 13 and 14, and `CharacterWithSound`. WP-160 (2026-12-15) adds `SuspectsAndCluesScene`, corrects `ClueInformation` and `SuspectInformation`, and adds ops 9 and 11. WP-161 (2026-12-16) adds how ops 4 and 5 take the room's place, and what Escape does. WP-163 (2026-12-18) adds `DiaryScene` and `PageSetList`: the Diary's still picture of the room, its page player and `TDdiary`'s pages, its click and Escape, and how the stage finds what is under the mouse. WP-164 (2026-12-18) settles the knob's hit test and finds the one sprite type with a threshold of its own. WP-165 (2026-12-19, drafted) maps which sprites answer the mouse with nothing, by class, in every built scene. WP-169 (2026-12-20) adds the player's items, the rest of the rooms' cases, the four rooms with a class of their own, where snacks come from, and the Pizzeria. WP-170 (2026-12-22) adds the Pyramid Center and the Souvenir shop, the first timeout's line in a built room, and the order of sprites on one layer. WP-171 (2026-12-28) adds the Pyramid Entrance. WP-172 (2026-12-30) adds the Pyramid Interior, corrects a background's layer (0, not 100), and settles which sprite takes a click on a shared layer and what hiding an animation stops. WP-174 (2027-01-01) adds the King's Chamber, the second room with a class of its own to be read, and the chase. Open: one header value, and the fields of every other type.
**Engine generation:** **Gen 2** (Jinx 2001, Activity Challenge) traced in Jinx's `Scooby.exe`; **Gen 3** (*Case File #1* 2002) from its files only.
**Sample files:** `Mummy.mms`, `Bonus.mms` and `Museum.MMS` in the local, gitignored `tools/exes/{jinx,activity,casefile1}/`.
**Probe:** [`tools/Get-MmfwScript.ps1`](../../tools/Get-MmfwScript.ps1) reads every object, checks it and writes an MD5 for each, checks every animation's steps, checks the Sound, Sign In, Level, Suspects and Clues and Diary scenes' objects, and replays a mystery from its seeds.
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
| Jinx | 727 | 25 | 0 |
| Activity Challenge | 446 | 1 | 0 |
| *Case File #1* | 274 | 0 | 0 |

These are the probe's counts with WP-156's types. Before them they were
658, 440 and 274: *Jinx* gains 69, its Level scene's 6 fields, its 34 clue
and suspect list records and its 29 clues' pictures; Activity Challenge
gains its Level scene's 6. The clues' sounds aren't counted (see
`ClueInformation`). WP-155's types added 100 to each Gen 2 title, from 558
and 340: its Sign In scene's 13 fields, its two fonts' 74 letters, its
name's font and its four list rows' 12 fields. With WP-154's types they
were 547, 329 and 274 before that.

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
  | 9 | `0x4038B3` | `0x90` | `0x403ED0` | `theSoundScene`, object 1505 (WP-154) |
  | 3 | `0x40393E` | `0x98` | `0x403F10` | `theLevelScene`, object 1500 (WP-156) |
  | 12 | `0x40291D` | `0` | | `theGameCenterScene`, object 500: where a level's click leads (WP-156) |
  | 10 | `0x40364A` | `0x8C` | `0x403EB0` | `theSuspectsAndCluesScene`, object 1493: the toolbar's button 3 (WP-160) |
  | 11 | `0x403690` | `0xA0` | | `theDiaryScene`, object 1556: the toolbar's button 8 (WP-163) |
  | 8 | `0x403604` | `0x88` | `0x403E90` | `theMainMenuScene` (WP-153) |
  | 50 | `0x403C3A` | none | | `SceneExitGame`: the game ends (WP-153) |

  Scene 2 opens `0xB4` (`theTitleScene`).
- **`0xC8` is the clues**, a `ClueList` (`theClues`, object 1490), read by
  the mystery `0x4013E0` (WP-156). **`0xC4` is the suspects**, a
  `SuspectList` (`theSuspects`, object 1431), read by `0x45D520` (WP-160).
  Observed (code).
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
sprite's `+0x18`. The sprite's constructors (`0x425210`, `0x425270`) copy
that from the global at `0x4CD15C`, which is 0 in the file. But the
application's constructor (`0x402480`) builds the stage (`0x43C650`), which
ends by setting the global to `0xFE` (`0x4251C0`), before any scene's sprite
is made. So any pixel not wholly clear hits: alpha 1 and up in the engine's
decoded pictures. A picture whose `0x0C` flags are 0 has transparency 0 in
every pixel (`0x412E70`, [the pictures page](mmfw-pictures.md#flags-b)), so
it hits anywhere in it. Every sprite but one takes the global: the
constructors `0x425210` and `0x425270` have 20 callers between them, the
buttons' (`0x431D30`), the knob's (`0x433150`) and the cursors' (`0x425600`,
`0x445CB0`) among them. The one
is `0x451220` (vtable `0x479760`), which sets its own `+0x18` to `0xFF`
(`0x4251D0`), so it hits anywhere in its picture. Its only caller is
`0x450FB0`, built by `0x4515E0`, a constructor of `MiniComputerGameScene`'s.
Observed (code); WP-163 found the `0xFE`, and WP-164 traced the callers.

The engine has one hit test, the game's, for every Gen 2 scene:
`mmfwPixelHits()`, used by the rooms, the toolbar, the button scenes and
the Sound scene's knob (WP-164). Until WP-164 the button scenes other than
the Diary, and the knob, took only alpha 255. The Diary's button 1 needs
the game's test: its picture's alphas run from 0 to 113 (normal alpha),
none opaque.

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

### `QuitScene` (20 bytes)

Read by `SceneQuit`'s constructor, `0x455A60` (RTTI `.?AVSceneQuit@@`,
vtable `0x479C9C`, `0x98` bytes). Scene 4 builds it from the application's
`0x9C` (WP-153).

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | background picture; its region gets cursor 100 (`0x431890`) | picture | Observed (code) |
| `4` | `FFFFFFFF` in Jinx | — | Unknown: the code doesn't read it. Music by analogy with `MainMenuScene` |
| `8` | the buttons, to the scene base (`0x438B30`) | object, a `ThreeStateButton` | Observed (code) |
| `0xC` | the animation, run at layer 201 from label 2 | object, an `Animation` | Observed (code): `0x455F10` → `0x419DB0`; the player `0x405F10` kept at `+0x8C`; layer `0x406250`, label `0x4064C0` |
| `0x10` | the scene Yes leads to, kept at `+0x94` | u32 | Observed (code). 50 in Jinx |

Jinx's buttons, `theQuitButtons`: ID 0 Yes at (23, 181), ID 1 No at
(529, 182), both layer 201 and cursor `0x9F`.

**The callbacks.** `0x4389D0` sets a button region's enter callback
(`+0x24`), and `0x438A80` → `0x43C5F0` its leave callback (`+0x30`).
Observed (code):

| Button | Enter | Leave |
|---|---|---|
| Yes (ID 0) | `0x455E40`: label 146 (`0x92`) | `0x455E80`: label 2 |
| No (ID 1) | `0x455E60`: label 145 (`0x91`) | `0x455E80`: label 2 |

Each does nothing once a button has been clicked (the flag at `+0x90`).

**The click** (`0x455920`). Observed (code):

- Yes: `0x455DE0` is registered on the animation under key 0 (`0x406290`),
  then label 147 (`0x93`).
- No: `0x455E10` under key 0, then label 148 (`0x94`).
- Then `+0x90` is set and the button scene's blocker is turned on
  (`0x4117D0(+0x74, 1)`, [below](#0x4117d0-shown-and-hidden)).

Op 10 with key 0, at the end of each line, runs the callback:

- `0x455DE0` calls `0x43CED0`, then the application's `+0x6C` with `+0x94`
  (50). `0x43CED0` saves through the application's `+0x180`, and only when
  a player name is set at `+0x1D0`.
- `0x455E10` calls `+0x6C` with the application's `+0x188`, the previous
  scene.

**The scene switch.** `+0x6C` is `0x402790` → `0x43CA30`:
`+0x188 = +0x184; +0x184 = n; +0x164 = 1`. So `+0x184` is the next scene
and `+0x188` the one before. The loop at `0x402861` checks `cmp eax, 0x33`
and jumps through `0x403D30` by the number. Observed (code):

| Scene | Case | Builds |
|---|---|---|
| 4 | `0x4038F8` | `SceneQuit`, from `0x9C` |
| 8 | `0x403604` | `SceneMainMenu` (`0x450BB0`), from `0x88` (`0x403E90` at `0x40362A`) |
| 50 | `0x403C3A` | `SceneExitGame` (`0x43AA10`, RTTI `.?AVSceneExitGame@@` at `0x4A6D00`, vtable `0x4783A4`). It reads no object and asks the application to end (`0x41FE30`) |

### `SoundScene` (32 bytes)

Read by `SceneSoundMenu`'s constructor, `0x45A840` (RTTI
`.?AVSceneSoundMenu@@`, `0x94` bytes). Scene 9 builds it from the
application's `0x90` (case `0x4038B3`, accessor `0x403ED0`) (WP-154). The
constructor gets the object by value and releases it at its end
(`0x419B20`), so the scene keeps no copy of it.

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | background picture; its region gets cursor 100 (`0x431890`), kept at `+0x60` | picture | Observed (code): `0x419C50` |
| `4` | a sound: music, by analogy with `MainMenuScene` | — | Unknown: the code doesn't read it, and nothing in the scene sets the music (`0x43CB90`). So no music plays in the scene |
| `8` | the effects sample, kept at `+0x8C` | sound | Observed (code): `0x419C50` |
| `0xC` | the dialog sample, kept at `+0x90` | sound | Observed (code): `0x419C50` |
| `0x10` | the buttons, to the scene base (`0x438B30`) | object, a `ThreeStateButton` | Observed (code): `0x419DB0` |
| `0x14` | the music slider, kept at `+0x80` | object, a `Slider` | Observed (code): `0x419DB0` → `SliderMolecule` (`0x433150`) |
| `0x18` | the dialog slider, kept at `+0x84` | object, a `Slider` | Observed (code), as `0x14` |
| `0x1C` | the effects slider, kept at `+0x88` | object, a `Slider` | Observed (code), as `0x14` |

Jinx's one button, `theSoundButtons`: ID 0, the back vase, at (587, 4),
layer 201, cursor `0x9D` (157, `up45RCursor`), `HD.MMP` 1454 at rest and
1453 pressed and under the mouse. Activity Challenge's is at the same place
with cursor `0x6D`.

**The sliders' callbacks.** `0x45A840` gives each `SliderMolecule` a move
callback (`+0x14`) and a release callback (`+0x20`); `0x40EA10` is an empty
one. Observed (code):

| Slider | Move | Release |
|---|---|---|
| Music | `0x45ADE0` (through `0x423CA0`) | empty |
| Dialog | empty | `0x45AE20` |
| Effects | empty | `0x45AE70` |

- `0x45ADE0` writes the knob's value to the game state's slot 4
  (`0x430E20`) and sets the application's music player's volume
  (`0x43D820`, `+0x198`).
- `0x45AE20` writes slot 5, then plays the dialog sample with `0x4352F0`,
  kind 0.
- `0x45AE70` writes slot 6, then plays the effects sample, kind 1.
- `0x4352F0(sample, kind)` sets the scene's one sound player (`+0x5C`) to
  the volume in slot 5 for kind 0, or slot 6 for kind 1, then plays the
  sample on it (`0x41C9C0`), stopping what it was playing.

So the music volume follows its knob as it moves, and the dialog and effects
volumes are set, and their samples played, once, when the knob is let go.

**The game state's volumes.** The game state object (constructor
`0x430BE0`, read by `0x430E50`, written by `0x430E20`) holds them in slots 4
(music), 5 (dialog) and 6 (effects), from 921, 1024 and 1024
(`0x399`, `0x400`, `0x400`). It holds the player's progress too, so the
volumes are kept with the signed-in player. Observed (code). The engine
uses ScummVM's own volumes instead (WP-154 D1): a knob's value is ScummVM's
volume × 4, and the volume the value / 4, truncated.

**The vase** (click handler `0x45A7E0`, in the vtable `0x47A210`): button
0 goes to scene 8 (the application's `+0x6C`). Any click then shows the
animated cursor 151 (`down45LCursor`, `0x43CB30`) and turns the blocker on
(`0x4117D0(+0x74, 1)`), as in the Quit scene. Observed (code).

### `Slider` (18 bytes)

Read by `SliderMolecule`'s constructor, `0x433150` (`0x5C` bytes).

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | 201 in every slider on hand | u16 | Unknown: not read. The knob's sprite is made with 0 in `0x425270`'s fourth argument. The engine draws the knob at this layer, as the buttons are drawn: Inferred |
| `2` | the groove's left end, kept at `+0x34` | two s16s | Observed (code): `0x419D80` |
| `6` | its right end, kept at `+0x3C` | two s16s | Observed (code): `0x419D80` |
| `0xA` | the knob's picture | picture | Observed (code): `0x412CA0` |
| `0xE` | the cursor over the knob | u32 | Observed (code): the knob's mouse region (`0x441230`). 100 in every slider on hand |

**The drag.** The knob is a sprite whose top-left corner sits on the
groove. The slider's constructor (`0x433150`) makes it a picture's sprite
(`0x425270`) and puts the knob's mouse region (`0x441230`, vtable
`0x4788EC`) at its `+0x10`, so the stage finds the knob under the mouse by
the sprite's hit test, as it finds a button (WP-164). Its region has three handlers. Observed (code):

- **Press** (`0x4333E0`): keeps the knob's offset from the mouse.
- **Move** (`0x433420`): the knob's x is the mouse's x plus that offset,
  held between the groove's ends (`+0x4C`, `+0x50`); its y is the left
  end's (`+0x38`). It then runs the move callback, if one is set
  (`0x40EAA0`).
- **Release** (`0x433480`): runs the release callback, if one is set.

**The value.** The range is set to 0–1024 for all three sliders
(`0x4334A0`). Both directions truncate toward zero (`__ftol`, `0x46AA60`).
Observed (code):

- knob to value (`0x4334C0`): *v* = trunc((*x* − *x0*) / (*x1* − *x0*) ×
  1024);
- value to knob (`0x433520`): *x* = trunc(*v* / 1024 × (*x1* − *x0*)) +
  *x0*.

The ends are exact. In between, a round trip can lose a little: the game's
default music value 921 puts the knob at 484, which reads back as 916. So
the engine writes a volume only from a callback, never on opening the scene.
ScummVM's default 192 (value 768) puts the knob at 455.

| Title | Music | Dialog | Effects | Knob |
|---|---|---|---|---|
| Jinx | (305, 281)–(505, 281) | (305, 421)–(505, 421) | (305, 351)–(505, 351) | `Mummy.MMP` 1834, `SOscarabSlider.PICT`, 30×41 |
| Activity Challenge | (117, 233)–(250, 233) | (117, 352)–(250, 352) | (117, 294)–(250, 294) | `BONUS.MMP` 2413 |

*Case File #1*'s sound dialog uses other types (`SMSoundDialogChildScene`,
`SMSliderMolecule` of 26 bytes); they aren't mapped.

### `SignInScene` (56 bytes)

Read by `SceneSignIn`'s constructor, `0x44E870`. Scene 5 builds it from the
application's `0x94` (WP-155). The main menu's New Mystery (button 2) goes
there.

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | background picture; its region gets cursor 100 | picture | Observed (code) |
| `4` | the music, played on the first Sign In since the game started (`0x43CB90(app, field, 1)` when the application's `+0x508` is set) | sound | Observed (code). That it loops is Inferred |
| `8` | the buttons, to the scene base | object, a `ThreeStateButton` | Observed (code) |
| `0xC` | the typed name's display (`0x432100`), kept at `+0x80` | object, a `TextDisplay` | Observed (code) |
| `0x10` | the player list (`0x44F480`) | object, a `SelectableTextDisplay` | Observed (code) |
| `0x14` | the letter map, read into two maps: character to ID (`+0x98`) and ID to character (`+0xA8`) | object, a `CharacterToLetterMap` | Observed (code) |
| `0x18` | the click, kept at `+0x1D0` | sound | Observed (code) |
| `0x1C` | the opening line (`+0x1B8`), played when the scene opens | sound | Observed (code) |
| `0x20` | the name prompt (`+0x1BC`) | sound | Observed (code) |
| `0x24` | the done prompt (`+0x1C0`) | sound | Observed (code) |
| `0x28` | the saved-game prompt (`+0x1C4`) | sound | Observed (code) |
| `0x2C` | Play's line (`+0x1C8`) | sound | Observed (code) |
| `0x30` | Quit's line (`+0x1CC`) | sound | Observed (code) |
| `0x34` | the idle time, in ms (`0x433670`) | u32 | Observed (code): 30,000 in *Jinx*, 12,000 in Activity Challenge |

Jinx's `theSignInButtons` has 42: Play (ID 0) at (505, 222), Quit (1) at
(4, 232), up (2) and down (3) at (443, 156) and (441, 280), backspace (4)
and space (5) at (427, 434) and (527, 434), and a button for each letter
and digit, IDs 6 to 41. No button has ID 42, the space's letter.

**The buttons** (`0x44F9D0`). Observed (code):

- **A letter, backspace or space** (IDs 6–1000, 4, 5): the click plays
  (`0x44F040`), the idle timer restarts (`0x4336A0`), a selected row is
  deselected, and the name is edited (`0x44E6E0`):
  - a letter is added while the name has fewer than 10, but a space
    (ID 42) not first and not after a space;
  - backspace takes the last off;
  - button 5 adds a space by the same rule, **at any length**: the game
    doesn't check the length there. The engine does the same.
- **Play** (0) runs `0x44EE70`, below.
- **Quit** (1) plays Quit's line with the scene change: scene 4 when it ends
  (`0x435140`).
- **Up and down** (2, 3): with a row selected and room to move, the
  selection moves a row; otherwise the list scrolls one player, with no
  bound check. Then the arrows are set (`0x44F860`).

Each click plays on the first of the scene's click channels (`+0x1D4`)
that is idle, or on a new one, so clicks overlap. The lines play on the
scene's one player, each stopping the one before.

**The keys** (`0x44F120`). A character is lower-cased (`0x46B0D7`) and,
if the map has it, typed as its button. Backspace is button 4. Delete
deletes the selected player: its save (`0x43CE70`), its list entry, and the
selection. Enter queues a callback bound at run time (`0x40DE80`), which
wasn't settled; **the engine takes it as Play: Inferred.**

**Play** (`0x44EE70`). Observed (code):

1. The idle timer restarts, and the signed-in player is saved (`0x43CED0`).
2. The name is the selected row's player, else the typed letters.
3. If a player has it, they are loaded (`0x43CF80`), the next scene is
   their slot 2 (`0x430E50`), the music volume is set from slot 4, and
   Play's line plays with the scene change.
4. Otherwise, with nothing typed, the name prompt plays if no line is
   playing (`+0x5C`'s flags `+4` and `+0x10`).
5. Otherwise the letters go through the map to characters (`+0xA8`), a
   player is made (`0x43CC70`), the next scene is 3, `theLevelScene`
   (the application's `0x98`), and Play's line plays with the scene change.

The engine doesn't set the music volume from slot 4: ScummVM's volumes are
the player's (WP-154 D1).

**The idle timer** (`0x44FD10`). When it fires: the done prompt if a name
is typed; otherwise a draw of 0 or 1 (`0x42B950`): 0 the name prompt, 1
the opening line with no players or the saved-game prompt. It then
restarts. The list, the arrows and Quit don't restart it.

**A player's save** (`0x4311F0`, then the subclass's `0x401370`; read back
by `0x430F60` and `0x401300`). The file is `<name>.sav`, the name in
characters. All u32s, little-endian:

| # | Field | Read back as |
|---|---|---|
| 1 | `6`, the version | anything else fails |
| 2 | the name's length, then each letter ID as a u16 | at most 10 |
| 3 | `91`, then 91 bytes | at most 91 |
| 4 | `26`, then 26 slots | at most 26 |
| 5 | a count, then that many values | at most 4 |
| 6 | `52`, then 52 bytes | at most 52 |
| 7 | a count, then that many values | at most 5 |
| 8 | `0xDEADDEAD` | anything else fails |
| 9 | the subclass's count, then that many values | at most 5 |

A new player's state (`0x401130` over `0x430BE0`) has slot 0 = 1, slot 2
= 12 (the scene to resume at), slots 4–6 = 921, 1024 and 1024, the rest 0,
and five subclass values of −1. The list is the folder's `.sav` files that
load (`0x43D420`), in the order `FindFirstFile` gives them, by name
ignoring case on NTFS. In ScummVM a player is a save named after them that
holds these bytes behind the engine's header (WP-155 D1), listed by name
ignoring case: Inferred.

### `Letter` (8 bytes)

A font: one record a letter. The `TextDisplay` builds a map from ID to
picture from it (`0x432100`).

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | the letter's ID | u32 | Observed (code) |
| `4` | its picture | picture | Observed (code) |

Each title has two: `theSignInScrollFont` and
`theSignInScrollHighlightFont`, 37 letters each, IDs 6 to 42. In Activity
Challenge the two have the same pictures.

**Drawing** (`0x432440`): left to right from the display's point, each
letter a sprite at the current x, at the display's y and layer; x then grows
by the letter picture's width (`0x412D30`). There is no centring and no
spacing. A letter the font lacks is skipped and doesn't move x. Observed
(code).

### `TextDisplay` (10 bytes)

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | layer | u16 | Observed (code): `0x432100` |
| `2` | x, y | two s16s | Observed (code) |
| `6` | the font | object, a `Letter` | Observed (code) |

Jinx's `theSignInTextDiplay` (the game's spelling): layer 201, at (219,
111), in `theSignInScrollFont`.

### `SelectableTextDisplay` (22 bytes)

One record a list row (`0x432650`).

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | layer | u16 | Observed (code) |
| `2` | x, y of the text | two s16s | Observed (code) |
| `6` | the font | object, a `Letter` | Observed (code) |
| `0xA` | the highlight font | object, a `Letter` | Observed (code) |
| `0xE` | the selection's yellow picture | picture | Observed (code) |
| `0x12` | x, y of that picture | two s16s | Observed (code) |

A row is two `TextDisplay`s at its point, one in each font, and the yellow
picture as a sprite at the row's layer − 5, hidden until the row is
selected (`0x432DB0`, `0x432DC0`). A mouse region over the yellow
picture's bounds, at the row's layer + 10, belongs to the row. A row's text
goes into one display and empties the other (`0x432C60`); its region swaps
them (`0x432A70`). **That the highlight font is the one under the mouse is
Inferred**, from the fonts' names.

Each title has four rows. Jinx's first is at (188, 169), its yellow
picture `Mummy.MMP` 1632 at (174, 168).

**The list** (`0x44F480`; the selected row `+0x2C` is counted from the top
of the list as shown, or −1; the first player shown is `+0x28`). Observed
(code):

- **Shown** (`0x44F860`): each row shows the player at the first shown plus
  the row, if there is one. Both arrows are enabled, then: with nothing
  selected, up is disabled at the top and down when the last player shows;
  with a row selected, up is disabled when the top row of the top is
  selected, and down when the last player shows and the bottom row is
  selected, or when there are fewer players than rows and the last one is
  selected.
- **One press** on a row (`0x44FBD0`) selects it, if a player shows there.
  **Two** select it and press Play (`0x44FC60`). The engine counts two
  presses on one row within 500 ms as two: Inferred.

### `CharacterToLetterMap` (6 bytes)

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | the character | byte | Observed (code): `0x44E870` |
| `1` | the same character in every record on hand | byte | Unknown: not read |
| `2` | its letter ID | u32 | Observed (code) |

Both titles map `a`–`z` to 6–31, `0`–`9` to 32–41 and the space to 42.

### `LevelScene` (24 bytes)

Read by `SceneLevelChooser`'s constructor, `0x44E330` (WP-156). Scene 3.

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | background picture, at [layer 0](#a-backgrounds-layer), cursor 100 (`0x431890`) | picture | Observed (code) |
| `4` | music | sound | Unknown: not read. *Jinx*'s is `Mummy.MMA` 1144, Activity Challenge's `BONUS.MMA` 316 |
| `8` | button 0's voice, kept at `+0x80` | sound | Observed (code): played by `0x44E600` |
| `0xC` | button 1's voice, `+0x84` | sound | Observed (code): `0x44E610` |
| `0x10` | button 2's voice, `+0x88` | sound | Observed (code): `0x44E620` |
| `0x14` | the buttons | object, a `ThreeStateButton` | Observed (code): passed to the button scene, `0x438B30` |

- **The buttons.** *Jinx*'s `theLevelButtons` (1499) has IDs 0, 1 and 2:
  Spooky, Spookier and Spooktacular. Each speaks its own voice as the mouse
  enters it (`0x4352F0`, at the dialog volume): `Level_Spooky.AIF` (497),
  `Level_Spookier.AIF` (495) and `Level_Spooktacular.AIF` (496).
- **The music.** The scene neither starts nor stops music; it sets the
  music volume from slot 4 (`0x43D820`). Sign In's music plays on.
- **A click** (`0x44E270`, the input's slot 6, vtable `0x4795C8`). In
  order, Observed (code):
  1. slot 3 = the button's ID, the level (`0x430E20`);
  2. cursor 151, the wait cursor (`0x43CB30`);
  3. the button scene's blocker on (`0x4117D0(+0x74, 1)`). It sits at layer
     `0x7FFF`; that it stops further clicks is Inferred;
  4. the mystery, the game state's `+0xC`, `0x4013E0` (below);
  5. the player saved (`0x43CED0`);
  6. scene 12, `theGameCenterScene` (`0x402790` with `0x403F70`).
- **Activity Challenge** has a `LevelScene` (330) of the same shape:
  background 308, music 316, voices 190, 188 and 189, buttons 329. It has
  no clue or suspect types.

### `ClueList` and `SuspectList` (10 bytes)

A list: each record a u16 (0 in every record on hand), an object reference
at offset 2, and a u32 (0). `0x4013E0` reads offset 2 of `ClueList`'s
records (`0x401BA0`, `0x419DB0`), and the Suspects and Clues scene
(`0x45D520`) reads both lists, `SuspectList` from the application's `0xC4`.
Observed (code).

- **`theClues`** (1490): 29 records, each a `ClueInformation`, in the order
  of their IDs (0–28).
- **`theSuspects`** (1431): 5 records, each a `SuspectInformation`.

### `ClueInformation` (32 bytes)

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | the clue's ID, the value the mystery stores | u32 | Observed (code): `0x4013E0` |
| `4` | its suspect: 0–4, or 5 for the final clue | u32 | Observed (code) |
| `8`, `0xC`, `0x10` | its button's pictures: at rest, pressed and under the mouse. The same one three times in every *Jinx* clue | picture | Observed (code): `0x45D520` hands them to the button, `0x432010` (WP-160) |
| `0x14` | its text, a `Picture` (*`<clue>`*`Text`) | object | Observed (code): shown while the mouse is over the button, `0x45E920` |
| `0x18` | its voice: `Mummy.MMA` 183–279 in 28 clues, `HD.MMA` 481 in the final clue | sound | Observed (code): `0x45E800` |
| `0x1C` | the level rule: 0 any level, 1 Spooky only, 2 any but Spooky | u32 | Observed (code) |

- **The suspects** in *Jinx*: 0 Helmut, 1 Starry, 2 Ishmael, 3 Joseph and
  4 Turnbuckles, by the culprit table (`0x4A2128`). 5 is
  `finalTreasureClue`, the one clue no suspect owns.
- **The rules.** Two clues are Spooky only (`archaeBrushClue`,
  `photoClue`), two are not at Spooky (`invitationClue`, `sextantClue`),
  and the rest are at every level.
- **The pictures** are `Mummy.MMP` 1,275 to 1,311, and the texts' 1,243 to
  1,274. WP-156 read the pictures as sounds, before the code that reads
  them was traced, and so noted seven as past `Mummy.MMA`'s last member
  (1,304). All 29 clues' land.
- **Enough clues.** The culprit's clues allowed at each level, for
  suspects 0–4: Spooky 5, 5, 4, 6, 6 (4 needed); Spookier and Spooktacular
  5, 5, 5, 6, 5 (3 needed). Each level also leaves enough of the others'.

### `SuspectInformation` (12 bytes)

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | the suspect's ID, 0–4 | u32 | Observed (code): `0x45D520` (WP-160) |
| `4` | its button's ID in the Suspects and Clues scene, 1–5 | u32 | Observed (code): `0x45D520` |
| `8` | its voice: `Mummy.MMA` 160, 158, 156, 164 and 162 | sound | Observed (code): `0x45E800` |

## Suspects and Clues

Traced for WP-160 in *Jinx*'s `Scooby.exe`. Observed (code) unless it says
otherwise. Scene 10 is case `0x40364A` of the application's table. It
builds `SceneSuspectsAndClues` (constructor `0x45D520`, `0xB4` bytes,
vtable `0x47A468`, destructor `0x45E550`) from the application's `0x8C`
(`0x403EB0`). The toolbar's button 3 and op 9 open it.

Activity Challenge lists the type and has no object of it. *Case File #1*
(Gen 3) has a type of its own, `SMSuspectsAndCluesScene` (48 bytes), not
read here.

### `SuspectsAndCluesScene` (32 bytes)

| Offset | Field | Read as | In *Jinx* |
|---|---|---|---|
| `0` | background, at [layer 0](#a-backgrounds-layer), cursor 100 | picture | `Mummy.MMP` 39, `BKGD_SuspectsChooser.PICT` |
| `4` | music. The constructor doesn't read it | sound | `Mummy.MMA` 1144, `GameCenter.aif` |
| `8` | the line on arrival | sound | `Mummy.MMA` 676, `SCshaggySusClues.AIF` |
| `0xC` | the line on arrival with the final clue in | sound | `Mummy.MMA` 165, `24_12_01_1_SC.aif` |
| `0x10` | the buttons | object, a `ThreeStateButton` | `theSuspectAndCluesButtons` (1425), 12 |
| `0x14` | the idle lines | object, a `Sound` | `theSuspectAndCluesRegularTimeouts` (1491): `Mummy.MMA` 675 |
| `0x18` | the idle lines with the final clue in | object, a `Sound` | `theSuspectAndCluesFinalTimeouts` (1492): `Mummy.MMA` 166, 167 |
| `0x1C` | the idle time in ms (`0x433670`) | u32 | 30,000 |

The buttons, by ID: 0 is done, the vase (`HD.MMP` 1454, 1453; layer 301,
cursor 152). 1 to 5 are the suspects Helmut, Starry, Ishmael, Joseph and
Turnbuckles. 6 to 11 are the clues, at (1, 147), (98, 147), (190, 147),
(288, 147), (382, 147) and (492, 109), their three picture fields none. The
suspects' and clues' layer is 201 and their cursor 159.

### The board

| Flags | Slots | What |
|---|---|---|
| 66 | | a new clue: the next arrival has it speak |
| 67–72 | 9–14 | the six clues found. The slot has the clue's ID, looked up in `theClues` (the application's `0xC8`). 72 and slot 14 are the final clue |
| 73–77 | | suspects 0 to 4 met (`theSuspects`, the application's `0xC4`) |

- **A suspect** not met has its button hidden, `0x4117D0(button, 0)`.
- **A clue** found gives its button its three pictures (`0x432010`). One
  not found has its button hidden. The last one found is kept as the
  newest.
- **The final clue** in hides the done button too, so an accusation is the
  only way out.

### `0x4117D0`: shown and hidden

`0x4117D0(object, v)` calls the object's vtable `+0x14` if its flag at `+4`
isn't v already. A button's (vtable `0x477E20`) is `0x40A6E0`: its mouse
region's flag ← v (`0x410E30`) and its picture's ← v (`0x424A40`). So 0
takes the button off the screen as well as out of the mouse's reach. It is
how ops 13 and 14 hide a room's pictures, and how Sign In hides its two
arrows at the ends of the list. Hiding those shows nothing: each one's
picture at rest (`Mummy.MMP` 1639 and 1636) is the background's own pixels
at its place, 812 of 812 and 899 of 899. Observed (files).

On the button scene's `+0x74`, the blocker, 1 turns it on: it lies over
every button at layer `0x7FFF`. The Quit, Sound and Level scenes do that at
a click.

### The arrival

The constructor:

1. With flag 66 set and a clue found, it makes a callback that clicks the
   newest clue. Flag 66 is cleared.
2. With flag 72 clear, the line at `8` plays with `0x45E690` at its end,
   which makes that click, and the idle lines are `0x14`'s. With it set,
   the line at `0xC` plays, nothing is clicked after it, and the idle lines
   are `0x18`'s.

**While the line plays, a click does nothing.** The scene is in
`WaitForMenuSoundToFinishState` (vtable `0x478230`), which shows cursor
151, the wait cursor (`0x43FEC0`). A button's click (`0x4507B0`) is passed
on only to a state that is a `ButtonSceneState`, and this one isn't. The
mouse still lights a button, and shows a clue's text. At the line's end
`0x43C110` puts in the normal state, `SuspectsAndCluesNormalState` (vtable
`0x47A4A8`), with the mouse's own cursor again (`0x43FD10`), and only then
is the new clue clicked.

### The clicks

`0x45D2C0` restarts the idle timer (`0x4336A0`), then goes by the button's
group, the byte at `0x45D4B0` + its ID:

| Button | Does |
|---|---|
| done (0) | the application's `+0x6C` with the scene before (`+0x188`); from 27, `theBoatTripScene`, with 31, `theDigSiteScene` |
| a suspect (1–5), flag 72 clear | its voice (`0x45E800`) |
| a suspect, flag 72 set | the accusation: `0x43CDF0` clears the signed-in player and deletes the save, slot 8 ← the suspect, then scene 6, `theFinaleScene` (the application's `0xA8`, case `0x403769`) |
| a clue (6–11) | its voice, flag 72 set or not |

- **The voices** play on the scene's one player (`0x4352F0`), each in place
  of the one before, at the dialog volume.
- **The mouse over a clue** shows its text (`0x45E920`), and off it hides
  it (`0x45EBD0`).
- **Left alone** for the idle time, `0x45D4C0` plays the next of the idle
  lines, in turn and round again, and starts the timer anew.
- **The save.** The scene makes none: `0x43CED0` is called only from Sign
  In's Play, Quit and Level.
- **The music.** The room's plays on. `0x43CB90` has ten callers and
  `0x43CC50` one, op 16, and none is in this scene's constructor or
  destructor, or in the room's destructor (`0x436D60`). Observed (code),
  WP-174.

The engine doesn't have the finale, so an accusation warns, keeps the
player and their save, and goes to the main menu (WP-160 D1).

### How a clue is given

**Op 11** (`0x438230`) calls the game state's `+0x10` (vtable `0x474384`),
`0x401A60`: the first of flags 67 to 72 that is clear is set, then flag 66.
With all six set, only flag 66 is. So the clues come in order and the sixth
is the final one. **Op 9** then opens scene 10. Seven of *Jinx*'s sequences
do both:

| Object | Sequence | Also sets |
|---|---|---|
| 730 | `theKingsChamberSequenceDaphneLostHelmutGetsGreenStatue` | flag 73 |
| 851 | `theRugBoothFromRugBoothGameSequenceGetClue` | flag 76 |
| 982 | `thePizzeriaSequenceEnterFromBottleGameGetClue` | flag 77 |
| 1118 | `theBoatTripToDigSiteFirstArrivalSequence` | flag 75 |
| 1305, 1306 | `theSphinxRearSequenceEnterFromPDAGameGetClueClosed`, `…Open` | flag 74 |
| 1397 | `theSphinxHiddenChamberSequenceLeaveToFinale` | |

None is in the Game Center's sets.

A suspect can be met with no clue. Two more sequences set flag 76, Joseph's,
and do no op 11: the Souvenir shop's first arrival, 308 (547), and 844,
`theRugBoothSequenceWithJosephFromTownCenterSequence` (WP-170).

## The Diary

Traced for WP-163 in *Jinx*'s `Scooby.exe`. Observed (code) unless it says
otherwise. Scene 11 is case `0x403690` of the application's switch
(`0x403D30`). It builds `DiaryScene` (constructor `0x449E70`, `0x84` bytes,
vtable `0x47904C`, destructor `0x44A0A0`) from the application's `0xA0`.
The toolbar's button 8, which op 12 shows, opens it (`0x404020`, the
application's `+0x6C` with 11).

Activity Challenge and *Case File #1* have no `DiaryScene` or `PageSetList`
object.

### `DiaryScene` (16 bytes)

| Offset | Field | Read as | In *Jinx* |
|---|---|---|---|
| `0` | not read by the constructor | | `FFFFFFFF` |
| `4` | the buttons, built by the scene base (`0x438660`) | object, a `ThreeStateButton` | `theDiaryButtons` (1553), 2 |
| `8` | the pages' animation (`0x419DB0(…, 8)`) | object, an `AnimationInstance` | `theDiaryAnimation` (1554): `TDdiary` (1552) at (0, 0), layer 201 |
| `0xC` | the pages (`0x419DB0(…, 0xC)`) | object, a `PageSetList` | `theDiaryPages` (1555), 5 |

The buttons:

| ID | Pictures | At | Layer | Cursor |
|---|---|---|---|---|
| 0 | none in the record: the room's still picture, below | (0, 0) | 0 | 154, `leftCursor` |
| 1 | `Mummy.MMP` 1989, `TDdiaryTrnRight_HS`, 55 × 362, for all three states | (538, 58) | 301 | 159, `pawOpenCursor` |

Button 1 lies along the right edge of the book, which `TDdiary` draws at
(47, 39), 546 × 388.

The constructor also takes the application's slot 2 (`0x430E50`) into
`+0x80`, the scene to go back to, and sets the stage's `+0x4EC` to 100: the
cursor `0x43CB60` shows when none other is asked for. The destructor puts 3
back.

### `PageSetList` (10 bytes)

| Offset | Field | Read as |
|---|---|---|
| `0` | not read; 0 in all five | u16 |
| `2` | a label of the scene's animation (`0x449C50` → `0x419C30`) | u16 |
| `4` | not read; 0 in all five | 8 bytes |

*Jinx*'s five records name labels 3, 4, 5, 6 and 7.

### The still picture of the room

The constructor makes a picture cache of its own (`0x40DF00(…, 2,
0xFEED)`, `0x288` bytes, "bitmap picture resource cache"). It copies the
stage's surface at `+0x4FC` into the cache's first free entry (`0x40E280`,
`0x40E2B0`), row by row, makes a picture of it (`0x412CF0`), and gives that
picture to button 0 for its three states (`0x438980(this, 0)`,
`0x432010`). So the room the player left, toolbar and all, stays behind the
book, still, and it is a button. That `+0x4FC` is the screen as last drawn
is Inferred: the copy is the stage's whole surface, and nothing else is
drawn behind the book.

### The page player

`0x449C50` builds it, `0x90` bytes, vtable `0x479028`, on the animation
player (`0x405F10`):

1. the instance's place and layer (`0x406210`, `0x406250`);
2. key 0 registered (`0x406290`), whose callback `0x449E60` is a thunk to
   `0x406530`: `0x423EE0(timer, 0x7FFFFFFF)`, so the animation holds for
   ever;
3. each `PageSetList` record's u16 at 2 into a list at `+0x80`
   (`0x409C00`);
4. the first label played (`0x4064F0`), and the list's place, `+0x8C`,
   moved on. At the list's end it goes back to its start.

`0x4064F0` stops the runner's timer if it runs (`0x423DB0`), goes to the
label (the runner's `+0x20`) and starts it again (`0x423D70`). The stop
[hides the sprites and stops the channel](#an-animation-hidden-or-shown), so
turning a page cuts the voice at the click (WP-172, traced again for
[WP-163's follow-up](../work-packets/WP-163-jinx-diary.md#follow-up-2026-12-31-the-voice-at-the-click)).
Observed (code): the first page is played so at `0x449DB2`, each turn at
`0x449BED`. The stop reaches the sprites and channels only if the runner has
run a frame (its `+0x10` at 2), so the first page has nothing to stop.

`0x4064C0` is the other way to a label: it doesn't stop the runner first.
`0x4064F0` has 22 callers in `Scooby.exe`: [the callers of
`0x4064F0`](#the-callers-of-0x4064f0).

### `TDdiary`'s pages

`TDdiary` has 461 steps, 8 sprites and 1 channel. Labels 3 to 7, the five
pages, have one shape (label 3, steps 55 to 101):

- step 55, a frame with label 3; steps 56 and 57, sprite 0 at (47, 39),
  layer 1, `Mummy.MMP` 2026 `TDdiaryDiary`, the book;
- 16 frames of 83 ms in all that turn the page, with the page halves
  (`Mummy.MMP` 1990 to 2037) on sprites 2, 3 and 4;
- step 95, op 8: channel 0, keep 1; step 96, op 9: the page's voice. They
  run in the sixteenth frame, 1,245 ms after the label starts;
- frames of 83, 24,000 and 83 ms, then a frame held (time −1) and op 10
  key 0 at step 101.

So a voice that runs to its end does so in the 24,000 ms frame, and the
page then holds.

| Page | Label | Voice | Length |
|---|---|---|---|
| 1 | 3 | `Mummy.MMA` 1134, `36_01_1_t.aif` | 21.1 s |
| 2 | 4 | 1135, `36_02_1_t.aif` | 22.4 s |
| 3 | 5 | 1136, `36_03_1_t.aif` | 22.5 s |
| 4 | 6 | 1137, `36_04_1_t.aif` | 20.5 s |
| 5 | 7 | 1138, `36_05_1_t.aif` | 21.9 s |

`TDdiary`'s other labels are never played by the scene: 1 and 2 (the book
alone), 9 to 13 (a page turning left, `Mummy.MMP` 2027
`TDpageTurnLft_01`), 14, and 8 (blank pages, then op 11 to label 2 at step
438). What they were for is Inferred from their pictures only (WP-163 D1).

### The mouse

The stage's dispatcher (`0x40D450`) finds what is under the mouse, unless
a press holds it (`+0x20`). It asks each of its views (`+0x18`) whose
rectangle holds the point; a view (vtable `0x4776F0`, slot 3, `0x424420`)
moves the point into its own place and asks its sprites (`0x4103E0`). Those
are sorted by layer (`0x42B3D0` with `0x4103C0`), and each shown one is
asked in turn (`0x424B10`, the sprite's slot 2) until one answers:

- the sprite's hit test (`0x425040`, slot 9) misses:
  no answer, and the next sprite is asked;
- it hits, and the sprite has a mouse region (`+0x10`): that region
  (`0x412A00`, kind 0);
- it hits, and the sprite has none, as an animation's: nothing (`0x412A40`,
  kind 1). No sprite under it is asked.

With kind 1 no region is under the mouse, and the stage shows its own
cursor (`0x40F690`). Two things follow for the Diary:

- **A click on the book does nothing.** The book and the turning page are
  `TDdiary`'s sprites, at layers 202 to 209 (201 and their own 1 to 8), with no region, over button 0
  at layer 0. Their pixels hit as a button's do: any that isn't wholly
  clear. So only the room's picture off the book is button 0. Under
  the book the cursor is the stage's, 100.
- **The sprites are asked from the top layer down, and on one layer the last
  made first.** Observed (code), WP-172: a new sprite joins the list's end
  (`0x410170`, `0x42B1A0`), the sort keeps one layer's order, and
  `0x4103E0` then walks the list from its end back. The Diary shows it:
  button 1, at layer 301, takes clicks over button 0, which is opaque across
  the screen at layer 0.

**Which sprites answer with nothing** (WP-165). The answer goes by the
sprite's class, from its vtable: slot 9, the hit test, and `+0x10`, the
region. Observed (code); the class names are the RTTI's.

| Class (vtable) | Hit test (slot 9) | Made by | Region |
|---|---|---|---|
| `MM2DPictureVisual` (`0x4778AC`, on `MM2DPictureBasedVisual`, `0x477870`) | `0x425040`, the picture's pixels | `0x425210`, `0x425270` | its owner's, or none |
| `MM2DBoxVisual` (`0x477838`), `MM2DOpaqueBoxVisual` (`0x4777C8`) | `0x424E80`, its rectangle | `0x424F60`, `0x424E30` | its owner's, or none |
| `InvisibleVisual` (`0x477EFC`) | `0x424E80`, its rectangle | the menus' blocker (`0x438B30`), `InvisibleHotspot` (`0x433720`, `0x4338B0`) | its owner's, or none |
| `NeverOnPictureVisual` (`0x478988`) | `0x4470D0`: never | a picture sprite, its vtable then replaced | none: never asked past the test |
| `MM2DFilmPlayerVisual` (`0x474934`) | `0x40A2D0`, the frame's pixels | `0x40A3E0` | none |
| `MM2DVisual` (`0x47775C`), `MM2DBoxBasedVisual` (`0x477790`) | `0x424B00`: never | | |

An animation's sprites are picture sprites (`0x406900` → `0x425210`).
`0x406440` puts a region into every one of them; without it they have
none. Which of the built scenes' sprites have none, and what is under them:

| Scene | Sprites with no region | Under them |
|---|---|---|
| The Diary | `TDdiary`'s (`0x449C50`) | button 0: they block it (above) |
| Quit | Scooby's animation (`0x455F10`), layers 202 and 203 | the background only. Across labels 2 and 145 to 148 its sprites lie in (347, 256)–(509, 392); Yes is (23, 181)–(126, 263) and No (529, 182)–(619, 258) |
| Sign In | the letters (`0x432440`), and a row's bar (`0x432650`, the row's layer − 5) | the row's region is an `MM2DBoxVisual` at the row's layer + 10, over its letters and bar. The typed name lies over the background |
| The film player | its frame | the room, hidden while a film plays |
| The menu scenes' blocker (`0x438B30`) | an `InvisibleVisual` at `0x7FFF`; whether it has a region isn't traced | every button, while it is on: it takes the click either way |

Everything else a built scene draws has a region or never hits:

- **Regions:** the buttons (`0x431D30`) and the backgrounds (`0x431890`,
  cursor 100); the knob (`0x433150`); the room's exits (`ExitMolecule`,
  `0x4316F0`: an `MM2DBoxVisual` at the exit's layer), clickables
  (`0x431AE0`), avatars (`Character`, `0x42F270` → `0x42FAC0`) and
  animation objects (`0x4363FD`), the last three through `0x406440`; the
  toolbar's buttons, the Mystery Machine (`0x442AD0`) and the snack box
  (`0x442490`).
- **Never hits:** the snack box's digits (`0x442490`), four of the slots'
  eight pictures (`0x443100`), one of the Diary button's two (`0x443F60`),
  and a clue's text in Suspects and Clues (`0x45EB08`).

Scenes not built have sprites with no region too: the Sphinx door's
Rosetta stone (`0x45B0C0`, layers 301 and 201), the boat puzzle
(`0x4463D0`, `0x446A60`), and `SceneTitleScreen`'s pictures (`0x439F70`).

**The engine** (WP-165) follows the rule by the sprite's class. A button
scene's extra picture says whether the game's sprite has a region
(`Layered::blocks`), and one that hits with none takes the point from every
button at or under its layer, in every scene. Quit's animation, the Diary's
pages and Sign In's letters and bar block; the knobs and a clue's text
don't. The room asks only regions, since every sprite it draws while it
takes clicks has one or never hits.

### A click, and Escape

The click handler is `0x449BC0`, the vtable's slot 22, as `0x45D2C0` is
for Suspects and Clues:

- **ID 0**, the room's picture: the stage's `+0x6C` with `+0x80`. The
  scene is left for the one the Diary was opened from.
- **Any other ID**, so button 1: the label at the list's place, from its
  start (`0x4064F0`), and the place moves on. At the list's end it goes back
  to its start (`0x44A690`). So the pages run 3, 4, 5, 6, 7, 3, …: the
  constructor plays page 1, and the first click page 2.

Slot 2 is `0x44A190`. Key code 5, Escape, does what ID 0 does. Any other key
goes to the base, `0x437130`.

The game turns forward only (D1). The engine does the same, and doesn't
play the left-turn labels.

### Coming back to the room

No room's `ExitSequenceSet`, `SceneAndGameState` or `LogicStatement` in
`Mummy.mms` names scene 10 or 11 as the scene before. So the room plays no
entrance when the Diary closes, as after Suspects and Clues. Observed
(files).

### How the game gives the Diary

Op 12 (`0x402140`) sets flag 4 and shows the toolbar's button 8. Two of the
358 `Sequence` objects run it, both in the Servants Chamber:

| Object | Steps |
|---|---|
| 780 `theServantsChamberSequenceYesDaphneDiarySelected` | op 14 (ID 0), op 16, op 4 (`0x03E8000D`: `Mummy_01.MMF` 13, `SCdiaryWithDaphne`, 21,248 ms), op 15, op 12 |
| 828 `theServantsChamberSequenceNoDaphneDiarySelected` | the same with `0x03E8000E`, `Mummy_01.MMF` 14, `SCdiaryWithoutDaphne`, 17,738 ms |

`Mummy_01.MMF`'s archive ID is `0x3E8`.

## The rooms

Traced for WP-157 in *Jinx*'s `Scooby.exe`. *Jinx* has 30 rooms and
Activity Challenge 3, each a `CommonInteractionScene`; *Case File #1*'s
12 use the same type names with other tags (its rooms have tags 25 and 26,
and its `Avatar`s name a `ThreeStateButton`), so it is Gen 3's layout and
isn't mapped here.

Four of the types are **tagged records**: 10 bytes, a u16 tag and a u32
value at offset 2 (the last 4 bytes 0 in every record on hand). The reader
switches on the tag and reads the value as the tag says.

### `GameCenterScene` (4 bytes)

Scene 12 (case `0x40291D`) makes a `SceneGameCenter` (`0x228` bytes, vtable
`0x47943C`, constructor `0x44DD50`). It opens `theGameCenterScene` (500),
whose one field is its room, `theGenterCommonInfo` (499), and passes it to
the room base with scene number 12. Observed (code).

### `GenericScene` (4 bytes)

Traced for WP-167. Every other room is a `GenericScene`: *Jinx* has 28, one
for each of the application's fields `0x04` to `0xB8`, and Activity
Challenge one. Its one field, like `GameCenterScene`'s, is its room's
`CommonInteractionScene`. Observed (code, files).

The constructor, `0x44DF40`, takes the field and the scene number from the
application's switch (`0x403D30`). It opens the field (`0x419DB0`,
`0x419AA0`), builds the room base (`0x401CB0`, a `0x228`-byte room), sets
the vtable `0x479490`, makes a `0x14`-byte normal state (`0x403FB0`:
`0x43E320`, vtable `0x4744EC`) and runs the arrival (`0x437230`). The
destructor is `0x455870`.

Slot by slot (read with a PE reader), the room's vtable and the normal
state's are the Game Center's but for:

| Slot | Game Center | `GenericScene` |
|---|---|---|
| room 0 | `0x44DE70` | `0x455870`, the destructors |
| room 18 (`+0x48`), a snack eaten | `0x44DEC0`: flag 5 ← 1, then `0x438260` | `0x438260`: slot 0 less one, the toolbar shut (`0x4452F0`). **No flag 5** |
| state 6, an exit | `0x44DCB0`: [the Scooby Snack rule](#the-exits), then `0x43E3F0` | `0x43E3F0`: the pool and the exit |
| state 14, a picture | `0x44DD30`, a thunk | `0x43ECB0`, what it calls |

The normal state's vtable ends at slot 16. What sits after it, at
`0x474530` and `0x474534` (`0x494D80`, `0x4040A0` for `GenericScene`;
`0x49C900`, `0x44DE70` for the Game Center), is the next class's: its RTTI
locator (`00 00 00 00 … 20 2B 4A 00 70 4D 49 00`, a type descriptor at
`0x4A2B20`) and its vtable's slot 0, the deleting destructor (`0x4040A0`
sets `0x474534` and frees). Observed (code).

**Scene 18, the Servants Chamber.** Case `0x402BA3` of the switch reads
flag 78 (`0x430E40`), Daphne lost. Set, it builds the room from the
application's `0x30`, `theServantsChamberSceneWithoutDaphne` (838, room
837); clear, from `0x2C`, `theServantsChamberSceneWithDaphne` (821, room
820). Both are scene `0x12`. [The Servants Chamber](#the-servants-chamber)
maps the two rooms.

**The scenes** (WP-168). The switch at `0x403D30` takes scenes 0 to 51
(`cmp eax, 0x33`). Each room's case pushes one of the application's fields
to `0x419DB0`, then to a constructor: `0x44DF40`, but for four rooms with a
class of their own, below. Observed (code):

| Scene | Case | Field | Room |
|---|---|---|---|
| 13 | `0x403A67` | flag 86 set: `0x0C` (`0x403A99`); clear: `0x08` (`0x403B06`) | [the Souvenir shop](#the-pyramid-center-and-the-souvenir-shop), without or with Joseph |
| 14 | `0x402AD1` | `0x10` | [the Pyramid Center](#the-pyramid-center-and-the-souvenir-shop) |
| 15 | `0x403B5A` | `0x14` | the Pyramid Entrance |
| 16 | `0x4029EC` | flag 78 set: `0x1C` (`0x402A1D`); clear: `0x18` (`0x402A84`) | [the Pyramid Interior](#the-pyramid-interior), without or with Daphne |
| 17 | `0x402B3A` | `0x20`, no flag | [the chase](#the-chase) |
| 18 | `0x402BA3` | flag 78 set: `0x30`; clear: `0x2C` | the Servants Chamber |
| 20 | `0x402C88` | flag 78 set: `0x28` (`0x402CB9`); clear: `0x24` (`0x402D1E`) | [the King's Chamber](#the-kings-chamber-and-the-chase), without or with Daphne |
| 21 | `0x402984` | `0x04`, no flag | the Town |
| 22 | `0x403494` | item 0 or 1 held: `0x34`; neither: `0x38` | the Rug Booth |
| 24 | `0x402D69` | item 0 or 1 held: `0x44`; neither: `0x48` | [the Pizzeria](#the-pizzeria) |
| 28 | `0x402ECC` | item 0 or 1 held, and flag 2 clear: `0x58`, or `0x54` with slot 23 at 0; otherwise `0x5C` | the Boat Dock |
| 31 | `0x403194` | `0x68` | the Dig Site |
| 33 | `0x403264` | slot 22 is 2: `0x74`; not: `0x70` | the Sphinx Rear |
| 34 | `0x403350` | `0x6C` | the Sphinx Front |
| 35, 36 | `0x403BCA`, `0x4033BC` | `0x7C`, `0x80` | the Sphinx's interior and hidden chamber |

Case 27 (`0x40305B`) builds the boat trip from `0x60`, and 19 (`0x403984`)
the Food Fight from `0x40`, a type of its own. Cases 23, 25, 26, 29, 32 and
37 build a `0x7C`-byte scene from `0x3C`, `0x4C`, `0x50`, `0x64`, `0x78`
and `0x84`: the mini-games, not rooms.

**The player's items** (WP-169). Cases 22, 24 and 28 call the application's
vtable `+0x74`, the game state, and `0x430EF0` on it with 0, then with 1:
the scarab's left half and the whole scarab. `0x430EF0` walks the list at
the game state's `+0x14` for the value: the player's items, which op 7 adds
to (`0x430E60`) and op 8 takes from (`0x430EC0`), and the save's `set`. A
case asks as the scene opens, before its room's startup pool runs.

**Four rooms have a class of their own** (WP-169), `MummyInteractionScene`'s
children like `GenericScene` by their RTTI. This page said each room's case
goes to `0x44DF40`; these don't:

| Scene | Constructor | Vtable | A snack eaten (slot 18) |
|---|---|---|---|
| 15, the Pyramid Entrance | `0x4557A0` | `0x479C20`, `ScenePyramidEntrance` | `0x4558C0`: slot 18, the snacks the pyramid still wants, less one if not 0; and slot 0 less one |
| 20, the King's Chamber | `0x44E020` | `0x479534`, `GenericScene`'s slot for slot | `0x438260`, `GenericScene`'s |
| 31, the Dig Site | `0x44AC20` | not read | not read |
| 33, the Sphinx Rear | `0x45D1A0` | `0x47A414`, `SceneSphinxRear` | `0x45D260`: the same with slot 20 |

Scene 15's snack is its only difference (WP-171): [the Pyramid
Entrance](#its-scene-and-its-one-rule). Scene 20's is in its constructor
alone (WP-174): [the King's Chamber's own rules](#the-kings-chambers-own-rules).
The engine builds these two. The other two aren't read, but for 33's snack.

**Scene 21, the Town.** Case `0x402984` reads no flag: the application's
`0x04`, `theTownScene` (539), whose room is `theTownCommonInfo` (538).
[The Town](#the-town) maps it.

```
Mummy.mms  0x0117F3  E5 FD FF FF   application 0x04: -539 theTownScene
           0x052F95  E6 FD FF FF   539: -538 theTownCommonInfo
```

### `CommonInteractionScene` (10-byte tagged records)

The room base, `CommonInteractionScene` (constructor `0x4353C0`, vtable
`0x47816C`). It writes its scene number to `+0x1F8` and to slot 2, then
reads each record by its tag (jump table `0x436CE0`). Observed (code),
unless the table says files.

| Tag | Handler | Value | What the room does with it | Evidence |
|---|---|---|---|---|
| 0 | `0x4355EE` | picture | the background, at [layer 0](#a-backgrounds-layer), cursor 100 (`0x431890`) | code |
| 1 | `0x4356AF` | sound | the music: plays, looping, unless it already is (`0x43CB90`); −1 stops it | code |
| 2 | `0x435701` | `ExitMolecule` | the exits | code, files |
| 3 | `0x4358A3` | `AvatarInstance` | the gang: each one built (below), kept in `+0x7C` | code |
| 4 | `0x435B75` | `ExitSequenceSet` | the entrances, by the scene before (`+0x94`) | code |
| 5 | `0x435D4D` | `ExitSequenceSet` | the exits' sequences, by scene (`+0xAC`): [the exits](#the-exits) | code, files |
| 6 | `0x435E37` | number | the first arrival's sequence ID (`+0xC4`) | code |
| 7 | `0x436937` | number | a sequence ID (`+0xC8`, −1 without the tag) a clickable's click plays by chance: [the clickables' chance](#the-clickables-chance). In 3 rooms: the Town (0), the Pyramid Entrance (0) and the Sphinx Front (245) | code, files |
| 8 | `0x435EA3` | `Clickable` | the clickables (`+0xD4`) | code, files |
| 9 | `0x436020` | `ToolbarScene` | [the toolbar](#the-toolbar) (`+0xF0`) | code, files |
| 10 | `0x4360B1` | `PictureObject` | still pictures (`+0xE0`, count `+0xD8`), shown or hidden by ops 13 and 14 | code, files |
| 11 | `0x4362A8` | `AnimationObject` | animations (`+0xEC`, count `+0xE4`), the same | code, files |
| 12, 14, 16 | `0x436565`, `0x4365A9`, `0x436642` | `CharacterWithSound` | lines: 12's (`+0xF4`, `+0xFC`) the wrong item's, said in turn ([the inventory state](#the-inventory-state)); 14's and 16's (`+0x100`, `+0x118`) [the idle timer's](#the-idle-timer) | code |
| 15, 17 | `0x4365BF`, `0x43666B` | `SequenceIDs` | the idle timer's sequences (`+0x10C`, `+0x124`) | code, files |
| 18 | `0x4366EE` | an object list | a picture's or animation's click: sequences by ID (`+0x200`, `0x437C40`). No room on hand has it | code |
| 19 | `0x436787` | `LogicStatementPool` | the logic pool (`+0x20C`) | code |
| 20 | `0x436861` | `LogicStatementPool` | the startup pool (`+0x218`) | code |
| 21 | `0x435C15` | `SceneAndGameState` | the first-time entrance set (`+0xA0`) | code |
| 22 | `0x435CB1` | `SceneAndGameState` | the first-time exit set (`+0xB8`) | code, files |
| 23 | `0x435ABD` | `SequenceSet` | the room's sequences, by ID (`+0x88`); a room may have several | code |

Tag 13's entry in the table is 0; no room has it. *Jinx*'s 442 records use 22 tags, and
Activity Challenge's 22 records 11 of them.

`theGenterCommonInfo` (499), 21 records: background `Mummy.MMP` 16
(`BKGD_GameCenter.PICT`), music `Mummy.MMA` 1144 (`GameCenter.aif`), exits
453, gang 454, sets 495 and 442, clickables 496, entrances 490, exit
sequences 493, first arrival 50, toolbar 387, pictures 498, animations 497,
lines 399 and 405, timeouts 437 and 494, logic 488, startup 489, first-time
sets 491 and 492.

### A background's layer

`0x431890(this, stage, handle, cursor, picture, point, layer, hint)` places a
picture with its mouse region. Observed (code): the cursor goes to the
region's constructor (`0x434240`), the layer to the sprite's (`0x425270`).

- **A room's background** (`0x435650`): layer 0, the point (0, 0), cursor
  `0x64`, no hint. Every other call that draws a background passes the same
  two, `0x439171`, `0x439475`, `0x44E500`, `0x44E99B`, `0x450D19`,
  `0x455CFF`, `0x45A906` and `0x45D660`, but for `0x44A4BA`, whose layer comes
  from its record.
- **A still picture** (tag 10, `0x4361D3`): its record's layer and cursor.

Until WP-172 this page took the 100 for the layer. In *Jinx*'s 30 rooms only
[the Pyramid Interior's lit hall](#the-ushabti-and-the-torch), at layer 1,
sits under 100, so no other room shows the difference.

### An animation hidden or shown

Ops 13 and 14 set an animation by `0x4117D0`, only if it differs, through its
vtable's `+0x14`, `0x406170` (WP-172). Observed (code).

- **Hidden**: its runner stops (`0x423DB0`). If it has run a frame, the runner
  is called once more (`0x424170` → `0x406A30`, state 3): every sprite is
  hidden and every channel stopped (`0x41C410`). If it hasn't, it never runs.
- **Shown**: it starts again from label 1.

A startup statement runs in the room's constructor, before the first frame,
so an animation it hides is never seen or heard.

### The callers of `0x4064F0`

An animation goes to a label in one of two ways (WP-173). Observed (code):

- **`0x4064F0`, with the stop.** If the runner runs, `0x423DB0` stops it, and
  if it has run a frame (its `+0x10` at 2) every sprite is hidden and every
  channel stopped (`0x406A30`, state 3). Then the label, and the start.
- **`0x4064C0`, without it.** The label, then the start, or the next frame set
  for now (`0x423E00`). What was shown and heard goes on until the label's own
  steps change it.

`Scooby.exe` has 22 calls to `0x4064F0`, by a scan of `.text` for calls and
jumps to it. The class names are from the RTTI. "Nothing" means that the
runner hasn't run a frame, or that the data leaves nothing to cut.

| Call | Where | Label | What the stop cuts |
|---|---|---|---|
| `0x44155F` | an avatar built (`0x4414C0`) | its rest label | nothing: its first |
| `0x44172A` | an avatar says a line (`0x4416C0`) | 6 | the sound of the label before, and a line still going |
| `0x441A2D`, `0x441AE5` | an avatar's label (`0x441A10`): op 2, a fidget, the snack's 199, Escape's 2 | its rest label, then the label | the same. The voice is stopped before both (`0x441A1F`), and its line's end called back |
| `0x441B0C` | a line's end (`0x441B00`) | its rest label | nothing: label 6 has no sound |
| `0x4428E8` | the snack box's key 0 (`0x4428E0`) | 231 | nothing: the shake's sound, 743 ms, is over by the key, at 900 |
| `0x442934` | the snack box's count hidden (`0x442910`) | 232, the shake | a shake still going, whose channel label 232's own op 8 stops too |
| `0x442A9E` | the snack box's count shown (`0x442940`), at each refresh | 231 | the shake's sound, in its first 743 ms |
| `0x442C3C` | the Mystery Machine built (`0x442AD0`) | 226 | nothing: its first |
| `0x442D15` | the Mystery Machine's key 0 (`0x442D10`) | 226 | never called: no step of `TOOLBAR_MM` has op 10 |
| `0x444D5E`, `0x444DF3` | the toolbar's slide ends, shut and open (`OpenCloseThread`, `0x444BF0`) | 226 | nothing: label 227's sound, 743 ms, is over before the slide, 1,050 ms or more |
| `0x449DB2`, `0x449BED` | [the Diary](#the-page-player): the first page, a turn | 3 to 7 | nothing; the page's voice |
| `0x44B52D` | the Food Fight (19): a `FruitPhysicsAnimation` built (`0x44B370`) | 56 | nothing: its first |
| `0x44B57C` | the same, `+0x20` (`0x44B560`), while its `+0x24` says no | 57 | not measured |
| `0x44B5C2` | the same, `+0x28` (`0x44B5C0`) | 56 | not measured |
| `0x44B88E` | the Food Fight: a `FlyingBirdAnimation`'s key 0 (`0x44B870`), once it has dropped a fruit (`0x44D580`) | the bird's second, `+0x84` | not measured |
| `0x44B9D5` | the Food Fight: a `TimerBirdAnimation` built (`0x44B8B0`) | 2 | nothing: its first |
| `0x44BB89` | the Food Fight: `TimerThread`'s tick (`0x44BAD0`) sends the next timer bird off | 62 | not measured |
| `0x44D40E` | the Food Fight: `0x44D240`, from `PhysicsThread`'s tick, sends the next flying bird, after a `0x4064C0` to label 1 | the bird's first, `+0x80` | nothing: it asks only for a bird that isn't running |
| `0x457A60` | the Redemption Game (26): its state `StartGame` entered (`0x457A50`), the animation at `+0xCC` | the scene's `+0xB8` | not measured |

So every label of the room's avatars, of the snack box and the van's 226 are
played with the stop, but for one: an avatar's key 0, the end of a label,
sends it to its rest label by `0x4064C0` (`0x4418A0`). The van's 227 and 229,
a clickable's labels, op 6's and Quit's go by `0x4064C0` too.

**What the avatars' stop cuts** (read from the files). No label of *Jinx*'s 17
avatars leaves a sprite another's first frame doesn't set, so it never shows.
Channel 0 is the one their labels play sounds on, and no label's first frame
stops it, so without the stop a sound runs on under the next label. The gang's
labels with one, in the built rooms' animations:

| | Labels | Sound |
|---|---|---|
| Daphne | 20, 244 | `HD.MMA` 482, 975 ms |
| Fred | 20, 244 | 486, 928 ms |
| Scooby | 3, 4, 5; 20, 244; 199, 244 | 491, 1,625 ms; 492, 1,207 ms; 490, 557 ms |
| Shaggy | 5, 199, 244; 20, 244 | 496, 417 ms; 489, 1,021 ms |
| Velma | 3, 4; 20, 244 | 501, 464 ms; 500, 975 ms |

#### Scooby's labels wait

Scooby is a `ScoobyCharacter` (vtable `0x477C7C`), the others `Character`s
(`0x477C5C`). Its two calls don't play anything: a line (`0x42F620`) and a
label (`0x42F690`) are kept at `+0x3C` and `+0x40`, one place that the next
call overwrites, and `+0x50`, busy, is set. Observed (code).

- His rest label's key 1 (`0x42F810`) plays what is kept, by `0x4416C0` or
  `0x441A10`; with nothing kept, it clears `+0x50`. The rest label has the key
  415 and 913 ms after its start, in a loop of 996.
- 17 labels don't wait (`0x42F690`'s table, `0x42F72C`): 26 to 29, 32, 33, 65
  to 67, 72 to 75, 234, 236, 238 and 240.

So a fidget or a line of his plays to its end first, and the stop then has
nothing to cut. Escape's label 2 waits too, so it doesn't cut his line.

The engine doesn't keep them: his lines and labels start at once, up to half
a second early or over what he is doing. The Pyramid Interior's sequence 193
shows it: he says `Mummy.MMA` 588, 2,321 ms, and is sent to label 71 800 ms in.
The game plays it after the line; the engine during it, and the line's end
sends him to rest.

### The arrival

`0x437230`, at the end of the constructor, picks how the room starts.
Observed (code).

1. If the player's mark for the room's scene (`gamestate+0x38`,
   `0x430F50`) is 0 and tag 6 is set, it plays tag 6's sequence: the
   **first arrival**.
2. Otherwise the logic pool (tag 19): the first statement whose conditions
   hold (`0x437550`, below) names the sequence, with the context (3, 3, …),
   its sixth value the scene before (the application's `+0x188`).
3. Otherwise the entrance set (tag 4) by the scene before:
   - `0x437AF0` looks the scene up in the first-time set (tag 21): not
     listed, 2; listed with its flag 0, 0, and the flag is set; else 1.
   - `0x437BB0` takes the set's sequences for that scene, n of them: for 0,
     the first; for 1, one at random in 1 to n − 1 (none if n is 1); for 2,
     any at random. The random draw is the room's generator (`+0x140`,
     `0x42B950`).
4. Then each statement of the startup pool (tag 20) whose conditions hold,
   with the context (5, 3, …), runs its sequence silently, for its state
   changes (`0x440120` with its third argument 1).
5. The room's destructor (`0x436D60`) sets the mark (`0x430F30`). The mark
   is the save's field 6 (52 bytes), the flags its field 3 (91 bytes).

A sequence ID is found in the room's sets (tag 23). The Game Center's
entrance set (490) lists scenes 21, 14 and 34, seven sequences each, and
its first-time set (491) gives them flags 9, 10 and 11. A player arriving
from Sign In (9) or the Level scene (3) gets no entrance.

### `Sequence` (10-byte tagged records)

The sequence player (`0x440490`) runs a sequence's steps until one has to
wait: while its talk count (`+0x34`) is above 0, or its flags `+0x38`
(a delay), `+0x39` (op 33), `+0x3A` (a film) or `+0x3B` (an animation) are
set, it returns. At the end it calls the room (`0x434DC0`). Silently
(`+0x4A`), ops 0, 2, 4, 5, 33 and 34 are skipped. Ops 1, 3, 30 and 32 are
the values of the op before them, read by tag (`0x401BA0`): a step of op 0
reads its sound from the next step, which must be op 1. Observed (code).

| Op | Value | Does | In *Jinx* |
|---|---|---|---|
| 0, 1 | avatar ID; sound | the avatar (`0x437A20`, by ID among the room's) says the sound: talk count + 1, its vtable `+4` (`0x42EEE0`), label 6, the line's end calls back `0x440320` | 568 |
| 2, 3 | avatar ID; label | the avatar's vtable `+8` (`0x42F410` → `0x441A10`): back to its rest label, then to this label | 371 |
| 4 | film | plays a [film](mmfw-films.md) in place of the room (`0x440F30`) and waits (`+0x3A`) ([below](#a-film-or-an-animation-in-place-of-the-room)) | 102 |
| 5 | `Animation` | plays it in place of the room (`0x439E30`) and waits (`+0x3B`) | 5 |
| 6, 3 | ID; label | `0x440740` (WP-168): the room's `AnimationObject` with the ID (`0x437D20`: `+0xEC`, count `+0xE4`, pairs of ID and player), sent to the next step's label (`0x4064C0`); one step more (`INC [ESI+0x30]`), as op 0 passes its op 1; no wait. An ID the room hasn't returns 0, and the game calls through it: undefined. [The ghost](#the-ghost) | 3 |
| 7 | item | the scene's vtable `+0x38` (`0x401EC0`): an item given, and the toolbar opened or refreshed ([the ops](#the-ops)) | 10 |
| 8 | item | the scene's vtable `+0x3C` (`0x4020C0`): an item taken ([the ops](#the-ops)) | 9 |
| 9 | scene | the application's vtable `+0x6C`: the room left for the scene | 41 |
| 10, 12 | 0 | the scene's vtable `+0x44` (`0x402270`), the snack box's count hidden; `+0x40` (`0x402140`), the Diary shown ([the ops](#the-ops)) | 13, 2 |
| 11 | 0 | `0x438230`: the next clue ([how a clue is given](#how-a-clue-is-given)) | 7 |
| 13, 14 | ID | shows, hides (`0x437F30` with 1, 0): the room's still picture with the ID (`+0xE0`), else its animation (`+0xEC`), set by `0x4117D0` if it differs; an ID in neither does nothing | 3, 42 |
| 15 | 0 | the room's music again, looping (`0x43CC30`) | 19 |
| 16 | 0 | the music stopped (`0x43CC50`) | 20 |
| 17 | sequence ID | `0x438320`: the ID added at the end of the room's idle sequences (`+0x124` the count, `+0x12C` the array, grown by doubling, `0x401B50`); [the idle timer](#the-idle-timer) draws from them (WP-167) | 13 |
| 18 | sequence ID | `0x438420`: the first equal ID taken out, the rest moved down. With none its index is −1, and the copy starts there: undefined; no sequence on hand has op 18 | 0 |
| 19 | 0 | `0x438490`: the idle sequences' count to 0 | 8 |
| 21, 23, 25, 27 | number | `0x404410` | 0 |
| 24, 26 | number | lists | 0 |
| 28 | `PictureObject` | pictures made (`0x431890`) | 2 |
| 29, 30 | slot; value | slot ← value (`0x430E20`) | 11 |
| 31, 32 | flag; 0 or 1 | flag ← byte (`0x430E00`) | 48 |
| 33 | 0 | waits until the talking is done (`+0x39`) | 730 |
| 34 | ms | waits (`+0x38`) | 28 |

Ops 20 and 22, and any above 34, fall through the switch: the step is
skipped. The Game Center's 41 sequences (its 31 and set 442's 10) use ops
0–5, 7, 10, 14–16 and 29–34. Op 14 runs silently too: the startup pool's
`GCStartupIfHaveStatueSequence` (487) is `14 35; 14 5`.

`theGameCenterSequenceFirstArrival` (458), 21 steps: op 16; films
`Mummy.MMF` 2, `Mummy_HD.MMF` 2 and 3; op 33; animation 450 `Intro_01d`;
op 33; films `Mummy.MMF` 3, `Mummy_HD.MMF` 0; op 33; animation 451
`GCfirstEntry_02a`; op 33; film `Mummy_HD.MMF` 1; op 33; op 15; avatar 2
(Fred) says `Mummy.MMA` 448; op 33; avatar 4 (Shaggy) says 449; op 33.

#### A film or an animation in place of the room

Ops 4 and 5 hide the room (WP-161, Observed (code)). Each calls `0x430750`,
which hides the view the room and the toolbar are drawn in (`+0x504`) and
shows a second one (`+0x510`), with only the film or the animation in it. At
the end (`0x440370`, `0x440400`) the room's view is back.

#### Escape

Escape is the game's key code 5 (`0x4A4B50`). The room (`0x437130`) passes it
to its state's slot 3, and only the sequence state does anything with it
(`0x43F060` → `0x4401A0`), in this order:

1. If the sequence waits for the talking (`+0x39`), each of the room's
   avatars goes to its label 2 by its vtable `+8`, as op 2 does; `0x441A10`
   stops its voice first. Scrappy isn't one of them, and [Scooby's label
   waits](#scoobys-labels-wait), so his line isn't cut. A line that runs on
   while the sequence waits for something else isn't cut.
2. The delay (`+0x38`) is dropped, a film (`+0x3A`) stopped (`0x40AB90`), an
   animation (`+0x3B`) stopped (`0x439F60`), and the room's view comes back.
3. The player turns silent (`+0x4A`) and runs the rest (`0x440490`): items,
   clues, flags, music and scene changes still happen, and nothing is said or
   shown.
4. The room goes to the state the sequence state holds (`+0x14`), as at the
   normal end.

So one press skips the rest of the sequence, not one film. The other states
ignore it.

### `SequenceSet` (8 bytes)

A sequence's ID (u32), then the `Sequence`. The Game Center's (495) has
31: IDs 49–73, 75–77, and the timeouts 155–157; `theGangOutsideGenericTimeoutSequenceSet` (442) 10.

### `ExitSequenceSet` (8 bytes) and `SceneAndGameState` (8 bytes)

`ExitSequenceSet`: a scene number and a sequence ID. `SceneAndGameState`:
a scene number and a flag (0–90) of the game state.

### `AvatarInstance` (14 bytes)

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | the `Avatar` | object | Observed (code): `0x42E980` |
| `4` | where its animation's origin goes | point (`0x419D80`), to `0x406210` | Observed (code) |
| `8` | the animation's layer | u16, to `0x406250` | Observed (code) |
| `0xA` | its `Dialog` | object | Observed (code): each record with offset 4 ≠ −1 kept at `+0x24` |

`theGameCenterAvatarInstances` (454): Daphne (3) at (375, 210) layer 401,
Fred (2) (325, 200) 501, Scooby (1) (156, 250) 701, Shaggy (4) (460, 205)
801, Velma (5) (265, 240) 601. The room builds Scooby (ID 1) as a `0x54`
avatar (`0x42F470`) and the rest as `0x3C` ones (`0x42F270`); both build
the base, `0x42E980`.

### `Avatar` (10-byte tagged records)

Read by `0x42E980` (vtable `0x477C30`, jump table `0x42EE3C`). Observed
(code).

| Tag | Value | What it is |
|---|---|---|
| 0 | number | its ID (`+0x20`), as sequences name it |
| 1 | `Animation` | its animation |
| 2 | number | its rest label: gone to when it is built and before op 2's label (`0x4414C0`, `0x441A10`), [with the stop](#the-callers-of-0x4064f0) |
| 3 | number | its mouth sprite, the animation's sprite the mouths are drawn on |
| 4 | number | the lip-sync tick, in ms |
| 5 | number | the channels added to its animation's (`0x441340` adds 5's + 1); the last is the voice channel, at the dialog volume (slot 5), the rest at the effects volume (slot 6) |
| 6 | `LipsPicture` | a mouth, in order; once for each |
| 7 | sound | Scrappy's hint for it (`+0x38`, `0x43FF90`): [the help state](#the-help-state). The gang's, in every room; −1 or absent for the rest |

Every *Jinx* and Activity Challenge avatar has 2, 8, 80 and 1 for tags 2–5.
Talking (op 0) goes to label 6 and plays the sound on the voice channel;
`daphneAAvatar` (29): `Daphne_A` (1), label 6 shows the body (`HD.MMP` 229)
at (0, 0) and sprite 8 at (17, 0), layer 9, with `DaphneA_LIPs_0001`, and
loops. Which mouth is drawn: [`mmfw-sounds.md`](mmfw-sounds.md#lip-sync).

### `LipsPicture` (6 bytes)

A picture, then two bytes, the same in every one on hand. The first is the
mouth's threshold (`0x419C10`, offset 4); the second isn't read. Daphne's
six: 2, 3, 4, 6, 8, 10.

### `Dialog` (8 bytes)

Two u32s: 6 in every record on hand, which `0x42E980` reads and drops;
then a sound, kept by the avatar (`+0x24`) unless it is −1. A click says
them in turn ([an avatar's answer](#an-avatars-answer)).
`fredAvatarDialog` (220): `HD.MMA` 160 and 162. Observed (code, files).

### `LogicStatementPool` (4 bytes) and `LogicStatement` (10-byte tagged records)

A pool lists statements. A statement's records are conditions, then its
sequence. `0x437550` tests them against a context of six values; all must
hold. Observed (code).

| Tag | Holds when |
|---|---|
| 0 | the value is context 0 |
| 1 | context 0 is 1 and the value is context 2 |
| 2 | context 1 is 2 and the value is context 3 |
| 3 | context 1 is 1 and the value is context 4 |
| 4 | context 1 is 0 and the value is context 5 |
| 5 | the value is context 5 (the scene before, on arrival) |
| 6, 7 | the value is, or isn't, among [the player's items](#genericscene-4-bytes) (`0x430EF0`) |
| 8 | the next two records compare, by the value: 0 `==`, 1 `!=`, 2 `<`, 3 `<=`, 4 `>`, 5 `>=` (table `0x437A08`) |
| 9–13 | an operand of 8's: 9 a slot (`0x430E50`), 10 a flag (`0x430E40`), 11 and 12 the value itself (`0x419CE0`), 13 the room's mark |
| 14 | the sequence ID, the last record |

`GCStartupIfHaveStatueLogic` (486): flag 87 == 1, then sequence 49. The
Game Center's logic pool (488) has one statement, `GCLogicGrabJadeUshabti`
(484): context 0 is 0 and context 1 is 1 with the value 5, which the
arrival's context never matches.

### `AnimationObject` (14 bytes), `PictureObject` (22 bytes), `Clickable` (12 bytes), `ExitMolecule` (22 bytes), `SequenceIDs` (4 bytes), `CharacterWithSound` (8 bytes)

Read from the files. What the room does with them: [the clicks](#the-states-and-the-clicks).

| Type | Fields |
|---|---|
| `AnimationObject` | ID (u32), layer (u16), `Animation`, cursor (u32) |
| `PictureObject` | ID (u32), picture, layer (u16), x, y (s16), Scrappy's hint (a sound, `+0x18`, `0x453E40`; −1 for none), cursor (u32) |
| `Clickable` | ID (u32), layer (u16), its click labels' count (u16, 3 in every one), `Animation` |
| `ExitMolecule` | scene (u32), rectangle (4 × s16), layer (u16), Scrappy's hint (a sound, `+0x1C`, `0x43FF70`), cursor (u32) |
| `SequenceIDs` | a sequence ID (u32) |
| `CharacterWithSound` | an avatar's ID (u32), a sound |

The Game Center: `GCushabtiSparkle` (452) as animation 35 at layer 301; a
still picture, `HD.MMP` 1512 at (184, 246); clickables 2, 3 and 0 on
`GCclickBeetle`, `GCclickTree` and `GCclickSand`; exits to 21 (0, 168)–
(151, 330), 14 (275, 120)–(371, 221) and 34 (524, 140)–(640, 280).
`theGangOutsideGenericTimeoutStatements` (405): Fred (2) `HD.MMA` 139 and
164, Daphne (3) 119 and 129, Scooby (1) 156, Shaggy (4) 133, Velma (5) 170
and 115.

### The states and the clicks

The room keeps a state manager (`+0x2C`; `0x42E4F0` sets the next state).
A click reaches the current state through a functor (`0x43BD60`, vtable
`0x4784B0`), which calls a slot by what was clicked. Observed (code).

| Clicked | Made by | Thunk | Slot |
|---|---|---|---|
| an exit | tag 2, `0x435701` | `0x40DE80` | 6 (`+0x18`) |
| an avatar | `0x42F270` | `0x42FAA0` | 7 (`+0x1C`) |
| a clickable | tag 8, `0x435EA3` | `0x43C2A0` | 8 (`+0x20`) |
| a still picture or an animation | tags 10, 11 | `0x43C2D0` | 14 (`+0x38`) |
| a line's end | `0x437DA0` | `0x43C2C0` | 11 (`+0x2C`) |

The Game Center's states:

- **Normal** (`GameCenterNormalState`, vtable `0x4793F4`): the room at rest.
  Entering it (slot 1, `0x43E370`) starts the idle timer (`0x42FE50`);
  leaving it (slot 2, `0x43E3C0`) stops it (`0x42FEA0`). Slot 16
  (`0x43EC30`) plays a sequence by ID.
- **Sequence** (`0x43EF30`, vtable `0x4786F0`; at `+0x1E0`, and `+0x1D8`
  for an exit's). Entering it (`0x43EF90`) copies its silent flag (`+0x1C`)
  to the player (`+0x49`), finds the sequence (`0x437A70`) and plays it
  (`0x440120`). The sequence's end (slot 12, `0x43FE80`) and
  [Escape](#escape) (slot 3, `0x43F060`) set the state it holds (`+0x14`);
  a click sets that to the normal state (`0x43E180`). Its click slots 6, 7, 8 and 14 are `0x4043F0`, `RET 4`: **a
  click while a sequence plays does nothing.**
- **Leave** (`0x43FBD0`, vtable `0x47883C`, at `+0x1E4`): entering it
  (`0x43FC20`) asks the application for the scene in its `+0x14` (vtable
  `+0x6C`). The room's destructor then sets its mark.
- **Inventory**, **snack** and **help**: [the toolbar](#the-inventory-state)
  (WP-159).

The normal state's clicks. A context is the logic pool's (tag 19,
`0x437510`; [the conditions](#logicstatementpool-4-bytes-and-logicstatement-10-byte-tagged-records)):
the first statement that holds names a sequence, which plays through the
sequence state. A "–" is a value the handler leaves unset on its stack; the
engine uses 0.

| Click | Handler | Idle timer | Context | If no statement holds |
|---|---|---|---|---|
| exit | `0x44DCB0` → `0x43E3F0` | reset | (0, 0, –, –, –, scene) | [the exit](#the-exits) |
| avatar | `0x43E5B0` | reset, first | (0, 2, –, avatar ID, –, –) | [its answer](#an-avatars-answer) |
| clickable | `0x43E6B0` | reset, unless tag 7 plays | none | below |
| picture or animation | `0x44DD30` → `0x43ECB0` | not reset | (0, 1, –, –, ID, –) | one of tag 18's sequences for the ID (`0x437C40`) |

**A clickable** (`0x43E6B0`). A draw of 0 to 100 from the room's generator
(`+0x140`, `0x42B950`), always. If tag 7 is set (`+0xC8` isn't −1) and the
draw is under the stage's chance for the level ([the clickables'
chance](#the-clickables-chance)), tag 7's sequence plays through the
sequence state (`+0x1E0`, `0x43E180`), at rest or not. Otherwise the idle
timer is reset (`0x42FEC0`), and, if its animation is held at
rest (`0x406550`), it plays label *n* + 2 (`0x431CF0`), and *n*, from 0,
goes up by 1 and back to 0 at the record's count. A Game Center clickable's
count is 3 and its animation has labels 1, 2, 3, 4 and 32767, so its clicks
go to 2, 3, 4, 2… and label 1 is its rest (Inferred: that the count is
`+0x14`).

**The jade ushabti.** Picture 5 (`HD.MMP` 1512) and animation 35
(`GCushabtiSparkle`, 452). `GCLogicGrabJadeUshabti` (484) holds for a click
on 5 with no item held (tags 0 = 0 and 3 = 5): sequence 64,
`theGameCenterSequenceClickJadeUshabti` (485): Fred (2) says `HD.MMA` 15;
op 33; op 7, item 7; op 14 on 5 and on 35; flag 87 ← 1. On each later
arrival the startup pool's `GCStartupIfHaveStatueLogic` (486, flag 87 == 1)
runs sequence 49 silently: `14 35; 14 5`.

### The clickables' chance

Traced for WP-168. Observed (code) unless it says otherwise.

- `0x43CFE0` reads the game state's slot 3, the level (`0x430E50`): 0
  gives the stage's `+0x4F0`, 1 `+0x4F4`, anything else `+0x4F8`.
- The stage's constructor, `0x43C650`, opens its fourth argument into
  `+0x1A8` (`0x419AA0`, `0x419B70`). Unless that is −1, it walks the list
  at its offset 0 into `+0x4DC` (the no-snack lines), and reads offsets 4,
  8 and 12 into `+0x4F0`, `+0x4F4` and `+0x4F8` (`0x43C826` to
  `0x43C84F`). Offset 16 goes into `+0x500`, the main menu's sound.
- Its one caller, `0x402480` (at `0x4024C5`), reads the application's field
  `0xC0` (`0x419DB0` with `0xC0`) and pushes it as that argument. In
  *Jinx* the field is `theCommonApplicationData` (1665).

So the chance is 5 at Spooky, 10 at Spookier and 20 at Spooktacular: a
click on a clickable with tag 7 plays its sequence on 5, 10 or 20 draws in
101. Activity Challenge's `theCommonApplicationData` (378) has 0, 0 and 0,
and none of its rooms has tag 7.

```
Mummy.mms  0x0118AF  7F F9 FF FF   application 0xC0: -1665 theCommonApplicationData
           0x0D896F  81 F9 FF FF 05 00 00 00 0A 00 00 00 14 00 00 00 C1 03 00 00
                     1665: -1663, then 5, 10, 20, 961
```

The engine logs the three at `resource` level 3, one "chance" line for each
`CommonApplicationData`, as `Get-MmfwScript.ps1` prints them.

### The exits

`0x44DCB0`, the Game Center's; a `GenericScene`'s exit is `0x43E3F0`
alone, from step 2. Observed (code).

1. An exit to any scene but 21 while flag 5 is 0 plays a Scooby Snack line
   and the room stays: sequence 75, 76 or 77 by slot 25 (0, 1, anything
   else; `0x43E280`). The three set slot 25 to 1, 2 and 1, so they go 75,
   76, 77, 76, 77…
2. Otherwise `0x43E3F0`: the idle timer reset, then the pool. **A statement
   that holds plays its sequence, and the room stays**: the sequence state
   returns to the normal state.
3. If none holds, `0x437AC0` chooses from the exit set (tag 5) by the scene,
   as the entrances are chosen: the first-time exit set (tag 22) by
   `0x437AF0`, then the sequences by `0x437BB0`. The sequence plays through
   the exit's sequence state (`+0x1D8`), which then sets the leave state.
   With no sequence for the scene, the leave state is set at once.
4. Either way the leave state's `+0x14` is the exit's scene (the exit's
   `+0x10`, by `0x437A60`).

*Jinx* has seven exits with no sequences, so they leave at once: in rooms
677, 1099, 1342, 1354, 1631 and 1661 (scenes 15, 34, 35, 35, 51 and 5), and
Activity Challenge's 375 (scene 15).

`theGameCenterExitSequences` (493): to 21, 65 to 68; to 14, 72 and 73; to
34, 69 to 71. `theGameCenterFirstTimeExitSet` (492): 21 flag 7, 14 flag 6,
34 flag 8.

### An avatar's answer

`0x42FBF0`, after the pool. Observed (code).

- If the avatar is busy (its vtable `+0xC`), nothing.
- It has **lines** if its `Dialog` kept a sound (`0x42F0C0`), and
  **fidgets** if its animation has label 3, 4 or 5 (`0x42EF70`).
- Lines only: unless someone is talking (the room's `+0x138`), the next
  line (`0x42F0D0`; `+0x30`, from 0, in turn), with the room's talk count
  + 1 (`0x437D80`).
- Fidgets only: the next fidget (`0x42F190`).
- Both, or neither: if someone is talking, a fidget. Otherwise a raw draw
  from the room's generator (`0x42B8D0`): even, a line; odd, a fidget.

A fidget plays label `+0x34`, then adds 1; if that is under 6 and the
animation has the label, it stays, else it is 3. `0x42E980` starts it at 3
if the animation has label 3, else 0. So the gang's fidgets go 3, 4, 5, 3….
A line is said as op 0 says one: label 6 and the mouths, then back to rest.

### The idle timer

The gang's talker (room `+0x64`, `0x42FB40`): an interval of 5,000 ms
(`+4`), a fidget count (`+0x14`) and a timeout count (`+0x18`). Starting it
(`0x42FE50`) and a click's reset (`0x42FEC0`, only while it runs) zero the
fidget count and set the tick for now + 5,000 ms. The normal state starts
it, so the first tick is 5,000 ms after the arrival's sequence ends. The
timeout count is zeroed only when the room is built. Observed (code).

Each tick (`0x42FF30`), if the room places avatars (`+0x7C`):

- **Fidget count under 4:** an avatar at random, a draw of 0 to n − 1 over
  the placed ones in order (`+0x84`); if it isn't busy and has fidgets, a
  fidget. The fidget count + 1, busy or not.
- **Otherwise:**
  - the room's first timeout with tag 16: tag 16's first line;
  - else a draw of 0 or 1. 0: a draw over tags 16's and 14's lines, in that
    order; the avatar says it (vtable `+4`) unless busy. 1: a draw over
    tags 17's and 15's sequences, in that order; it plays (`0x434DC0`).
  - **If the side drawn is empty, nothing** (WP-167): with no lines the 0
    branch, and with no sequences the 1 branch, skip their second draw
    (`0x43006B`: the sum of `+0x118` and `+0x100` not above 0;
    `0x43015E`: of `+0x124` and `+0x10C`; each `JLE 0x430247`, the counts'
    update). The generator moves once, not twice.
  - The fidget count 0, the timeout count + 1.
- The next tick is set for now + 5,000 ms.

A tick's sequence plays through the sequence state, so the normal state
starts the timer again when it ends. A line doesn't change the state.

In the Game Center (five avatars: Daphne, Fred, Scooby, Shaggy, Velma, by
`theGameCenterAvatarInstances`), tag 14 is 405's 8 lines, tag 15 437's 10
sequences, tag 17 494's 155 to 157, and there is no tag 16. Every draw is
`0x42B950` on the room's generator ([the mystery's](#the-mystery));
what seeds the room's isn't traced.

**Tag 16 in a built room** (WP-170): the Souvenir shop's two rooms have one
line each (559, 571), Scooby (1) with `Mummy.MMA` 453. So on each visit the
first timeout, the fifth tick, is that line, and only later ones draw. Of
*Jinx*'s other rooms only the Boat Dock's with the pulley mended has tag 16.

### The probe's room checks

`Get-MmfwScript.ps1` checks these 17 types in the two Gen 2 titles (an
archive whose application is `MummyApplication` or `BonusApplication`):

- every record's size, tag or op, and value: an object of the type above,
  a picture, sound or film that lands, a slot under 26, a flag under 91;
- a sequence's value ops each right after their op;
- an avatar's tags 0–5 once each, a mouth at least, its rest label in its
  animation, its mouth sprite among the animation's sprites;
- a statement's comparisons each followed by two operands, and its sequence
  last;
- a room's: its first arrival, entrances, exits' and timeouts' sequences in
  its sets, and every sequence in its sets naming only avatars the room
  places. A statement whose sequence its sets lack is noted, not failed:
  `thePizzeriaWithoutTurnbucklesCommonInfo` (1021) names 107;
- since WP-158: a `Dialog`'s sounds each land; a `CharacterWithSound`'s
  sound lands and its avatar is placed in each room that names it (tags 12,
  14, 16); op 13's and 14's ID is a still picture or animation of a room
  whose sets hold the sequence. An exit with no sequences, and an op 13 or
  14 whose ID only some of those rooms lack, are noted: the game does
  nothing there. `theServantsChamberSequenceStartupPickedUpMap` (789) hides
  ID 2, which `theServantsChamberWithoutDaphneCommonInfo` (837) lacks;
- since WP-167: op 17's and 18's ID is a sequence in the sets of each room
  whose sets hold the sequence, and a `GenericScene`'s one record is its
  room, a `CommonInteractionScene`. *Jinx* has 28 `GenericScene`s and
  Activity Challenge one, each with 0 faults;
- since WP-168: op 6's ID is an `AnimationObject` of each room whose sets
  hold the sequence; a room's tag 7, unless −1, is a sequence of its sets;
  and a `CommonApplicationData`'s three chances are each 0 to 100;
- since WP-169: op 7's and op 8's item, and a statement's tag 1, 6 and 7
  value, is an `InventoryData`'s item; and op 2's label is one a frame of
  its avatar's animation has, in each room whose sets hold the sequence.
  *Jinx*'s 12 `InventoryData` are items 0 to 11. Activity Challenge has
  none, and no op or statement that names an item;
- since WP-170: each `Clickable`'s click labels, 2 to its count + 1, are
  ones a frame of its animation has; and a statement's tag 3 value is the ID
  of a still picture or an animation of each room whose pools hold it. *Jinx*
  has 44 placed clickables and 44 tag 3s;
- since WP-171: a statement's tag 4 value is a scene one of the exits of each
  room whose pools hold it leads to, and so is each scene in a room's exit
  sets (tags 5 and 22). *Jinx* has 17 tag 4s and 141 records in its exit
  sets;
- since WP-172: each scene in a room's first-time entrances (tag 21) is one
  its entrances (tag 4) list; and the scene of each exit, and of each op 9 in
  the room's sets, is one the switch at `0x403D30` has a case for: 0 to 29,
  31 to 38, 50 and 51. The table sends 30 and 39 to 49 to its default,
  `0x403CD0`, and 51 is its last. *Jinx* has 14 tag 21 records, 41 op 9s and
  52 exits;
- since WP-174: a statement's tag 2 value is an avatar placed in each room
  whose pools hold it, and the room of the application's `0x28` has what [the
  King's Chamber's constructor](#the-kings-chambers-own-rules) asks it for by
  number: still pictures 8 and 9, avatar 6, and sequence 96 in its sets.
  *Jinx* has 4 tag 2s.

It writes `<archive>.rooms.csv`: index, name, type and "*n* records, md5
…", the MD5 of the records as `-Name` prints them, joined by newlines.
`CharacterWithSound`, checked since WP-158, has rows of its own in
`<archive>.clicks.csv`, so the 17 types' rows stay as they were.
`GenericScene` too: `<archive>.generic.csv` has index, name, type and
"room *n* *name*", and the earlier CSVs don't change. And
`CommonApplicationData` (WP-168): `<archive>.chance.csv` has its three
chances, "Spooky *a*, Spookier *b*, Spooktacular *c*", each also printed as
a "chance" line.

`-Idle <seed>,<ticks> -Name <room>` prints the idle timer's draws for a
room from a generator seeded with *seed*: each tick's fidget avatar, or its
timeout's line or sequence. It takes every avatar as free, as the engine's
pass leaves them; whether one is busy changes no draw.

## The toolbar

Traced for WP-159 in *Jinx*'s `Scooby.exe`. Observed (code), and read from
the files, unless a line says Inferred.

Tag 9 of the room record names a `ToolbarScene`. The room builds a
`ToolbarMolecule` from it (`0x444EF0`, `0x60` bytes, vtable `0x478ABC`)
and keeps it at `+0xF0`. 26 of *Jinx*'s 30 rooms name the same one,
`theToolbarInfo` (387, 22 records); the boat trip, the credits, the finale
and the brand have none. Activity Challenge has one `ToolbarScene` too.

### `ToolbarScene` (10-byte tagged records)

Tagged as the room's are. Tag 0 is read by the molecule (`0x444EF0`); the
rest by its child scene (`0x4443E0`, vtable `0x478A68`, jump table
`0x444AAC`). Tag 0 must be there once; 1 to 9 are each read once at most,
and 10 once per item.

| Tag | Value | What it is | *Jinx*'s | Kept at |
|---|---|---|---|---|
| 0 | `ToolbarData` | the bar | `toolbarInfo` (385) | the molecule |
| 1 | `Picture` | the main menu button, ID 0 (`0x442F00`) | `mainMenuPicture` (359), `HD.MMP` 1570 at (12, 0) | `+0x38` |
| 2 | `Picture` | the Suspects and Clues button, ID 3 (`0x442F00`) | `suspectsCluesPicture` (360), `HD.MMP` 1591 at (215, 5) | `+0x3C` |
| 3 | `InventorySlots` | the four slots, IDs 4–7 (`0x443100`) | `theSlots` (363) | `+0x40` |
| 4 | `AnimationInstance` | the Mystery Machine, ID 9 (`0x442AD0`) | `mysteryMachineInstance` (361): `TOOLBAR_MM` (358) at (530, 8) | `+0x34` |
| 5 | `AnimationInstance` | the snack box, ID 2 (`0x442490`) | `snackBoxInstance` (362): `TOOLBAR_SS` (357) at (150, 2) | `+0x30` |
| 6 | `RawPictureList` | the snack box's digits, 0 to 9 | `boxNumbers` (386): `HD.MMP` 1601, then 1592–1600 | the snack box's `+0x8C` |
| 7 | two s16s | where the digits go, from the snack box's place | (35, 42) | the snack box's `+0x98`, `+0x9C` |
| 8 | `AvatarInstance` | Scrappy, ID 1 (`0x442D20`), with the dialog and effects volumes (slots 5 and 6) | `theToolbarAvatarInstance` (372): `scrappyAvatar` (371) at (90, 0), no `Dialog` | `+0x2C` |
| 9 | `PictureWithoutLayer` | the Diary button, ID 8 (`0x443F60`) | `diaryPicture` (364), `HD.MMP` 1525 at (280, 5) | `+0x44` |
| 10 | `InventoryData` | an item's number and its toolbar picture | 12, `scarabLeftHalf` (373) to `invPoinsettiaStone` (384) | the slots' `+0x4C` |

Every button's cursor is 159, `pawOpenCursor` (`0x9F`). Each builder's
functor stores its button's ID at `+0xC` (`0x4454E0`).

`scrappyAvatar`: ID 0, animation `TOOLBAR_HELP` (356), rest label 2, mouth
sprite 8, a tick of 80 ms, tag 5 = 1, six mouths, and no tag 7.

### The toolbar's types

| Type | Size | Fields |
|---|---|---|
| `ToolbarData` | 20 | the viewport's rectangle (4 × s16); its left when shut (s32); the slide's tick in ms (s32); its step in pixels (s32) |
| `Picture` | 10 | a picture; x, y (s16); layer (u16) |
| `PictureWithoutLayer` | 8 | a picture; x, y (s16) |
| `InventorySlots` | 28 | the empty slot's picture and the full one's (the fingerprint, dim or lit); four places (2 × s16 each); the fingerprints' layer and the items' (u16) |
| `AnimationInstance` | 10 | an `Animation`; x, y (s16); layer (u16) |
| `RawPictureList` | 10 | a u16 (0 in every one on hand); a picture; a u32 (0) |
| `InventoryData` | 8 | the item's number (u32); its toolbar picture |

*Jinx*'s: `toolbarInfo` is (0, 410)–(640, 480), shut at −520, a tick of
30 ms and a step of 15 pixels. `theSlots` is `HD.MMP` 1538 and 1539, at
(476, 5), (430, 5), (380, 5) and (330, 5) in that order, layers 201 and
301. `statue` (380) is item 7, `HD.MMP` 1533. `Picture`, `AnimationInstance`
and `RawPictureList` are used outside the toolbar too, with the same
layout.

An item's cursor is `0x8A` + its number (`0x43EE20`): `statue`'s is 145.
Item 12 is no item (`0x443E50`), so no `InventoryData` may have it.

### The slide

The molecule makes a viewport (`+0x50`) at layer `0x4B2` (1202) and sets
its rectangle to (−520, 410)–(120, 480): it starts shut, its left at
`ToolbarData`'s rest. The toolbar is open when the viewport's left is 0
(`0x445260`).

Opening (`0x445270`, which also keeps a callback) and shutting (`0x4452F0`)
start only if the toolbar isn't moving: the Mystery Machine plays label 227
(`0xE3`), then `0x423D70` starts the slide object (vtable `0x478AA0`, its
tick `0x444BF0`; `+0x24` the tick, 30 ms; `+0x28` the step, 15). Its first
tick records whether it started open (`+0x20`). Each tick, from x:

- **Opening**: x + 15. At 0 or past it: x = 0, label 226 (`0xE2`), the
  slide stops and the callback (`+0x2C`) runs. Else, once x + 15 is −120 or
  more, label 229 (`0xE5`), once. Then x = x + 15.
- **Shutting**: while x is below the rest, x + 15, and at the rest or past
  it: x = rest, label 226, the slide stops, no callback. Otherwise x + 15
  while it is under 640; at 640 or past it, label 229 once and x = −640. So
  the bar slides off to the right and comes back in from the left.

So it opens in 35 ticks and shuts in 51 (Inferred: a tick every 30 ms from
the start).

### The refresh

The room's vtable `+0x34`, `0x401D20`:

1. Each slot emptied: `0x443E50(k, 12)`. An empty slot shows the dim
   fingerprint (`+0x28`) and hides its item's picture; a full one shows the
   lit fingerprint (`+0x34`) under the item's picture (`+0x4C[item]`).
2. The player's items (`0x430E60`'s list, the save's field 5) into slots 0,
   1, … in order.
3. The snack box's count from slot 0 (`0x442940`): the tens' digit and the
   units' from tag 6, side by side, centred across the snack box's place
   plus tag 7, (185, 44) in the bar, with their tops at it; label 231
   (`0xE7`). Their layer is the box's + 10 (`0x442490`), over its picture
   at + 2. `0x442910` hides them and plays label 232 (`0xE8`), the box's
   shake (`HD.MMP` 1602–1610 and `TOOLBARsnackBox.AIF`). Its op 10 with key 0 runs `0x4428E0`, which the
   builder (`0x442490`) registers: label 231 again, the box at rest
   (`HD.MMP` 1611, held), and both digits shown. Without it the animation runs
   on into label 32767, which hides both sprites.
4. The Diary shown while flag 4 is set, else hidden (`0x444380`).

### The buttons

A toolbar click reaches the room's current state as slot 13 with its ID.
The normal state's (`0x404020`): IDs 3 and 8 go straight to the
application (`+0x6C`, scenes 10 and 11); the rest go through `0x43E820`,
which first resets the idle timer (jump table `0x43EC04`).

| ID | Button | Case | Does |
|---|---|---|---|
| 0 | main menu | `0x43E9E6` | the stage's sound (`+0x500`), then the leave state to scene 8 (`0x435140`) |
| 1 | Scrappy | `0x43EAD9` | [the help state](#the-help-state) (`+0x1CC`) |
| 2 | the snack box | `0x43E856` | slot 0 above 0 (`0x4382E0`): [the snack state](#the-snack-state) (`+0x1F4`). Else the next of the stage's no-snack sounds (`+0x4DC`, `0x43FF20`, in turn); if it isn't −1 and no one is talking, Scrappy says it |
| 3 | Suspects and Clues | | scene 10 |
| 4–7 | a slot | `0x43EE20` | [the inventory state](#the-inventory-state) with the slot's item |
| 8 | the Diary | | scene 11 |
| 9 | the Mystery Machine | `0x43EB82` | opens the toolbar if it is shut, else shuts it |

The stage reads `theCommonApplicationData` (1665, `CommonApplicationData`,
20 bytes) when it is built: field 0 is `theScrappyNoScoobySnackSoundPool`
(1663, a `Sound`: `HD.MMA` 478 and 479), kept at `+0x4DC`; fields 4, 8 and
12 are 5, 10 and 20; field 16 is 961, a member of the application's own
sounds, `Mummy.MMA` 961 (`SignIn_ButtonQuit.AIF`), kept at `+0x500`.

`0x43EE20` doesn't check that the slot holds an item (Inferred: an empty
slot can't be clicked, since its item's picture is hidden).

### The cursor

The stage's cursor follows its mode (`+0x18C`, `0x434370`): 0, the
region's own; 1, cursor 0; 2 (help), 160 (`GLBLhelpAnim`) over a region
whose byte `+0x18` is set, else 101; 3, the held cursor (`+0x190`); 4,
cursor 3. `0x43CAC0` sets mode 2; `0x43CB00` mode 3 with a cursor.
(Inferred: `+0x18` means the region has a hint.)

### The inventory state

`GameCenterInventoryState` (vtable `0x4793A0`, room `+0x134`). Picking up
(`0x43EE20`) empties the slot, sets the cursor to `0x8A` + the item (mode
3) and enters the state with the item at `+0x18`. Its slots:

| Clicked | Slot | Handler | Context | If no statement holds |
|---|---|---|---|---|
| an exit | 6 | `0x43F600` | (1, 0, item, –, –, scene) | slot 17 |
| an avatar | 7 | `0x44DD40` → `0x43F700` | (1, 2, item, avatar ID, –, –) | slot 17 |
| a picture or animation | 14 | `0x43F7E0` | (1, 1, item, –, ID, –) | slot 17 |
| the background, a clickable, the toolbar | 3, 8, 9, 13 | `0x43E300`, `0x43E310` | none | slot 17 |

Leaving the state (slot 2, `0x43F5D0`) runs the refresh, which puts the
item back in its slot unless the sequence took it (op 8). A statement that
holds plays its sequence and the normal state follows.

**Slot 17, the wrong item** (`0x43F8C0`): if no one is talking (`+0x138`
is 0), the next of tag 12's lines (`0x437FD0`) and the normal state;
otherwise the line waits for the talking to end
(`PlayInvalidInventoryOnDoneTalkingState`, `+0x1F0`). Then the refresh.
`0x437FD0` says tag 12's line at `+0x130` by the avatar with its ID, adds 1
to the talk counts (`+0x138`, `+0x13C`), and moves `+0x130` on, back to 0
at the end.

The Game Center's pool has one statement, the ushabti's, which wants no
item, so every use there is the wrong item. Its tag 12 is
`theGangInvalidInventoryResponse` (399): Fred (2) `HD.MMA` 6, Velma (5) 5,
Shaggy (4) 4, Scooby (1) 3.

### The snack state

`0x43F9C0`, vtable `0x4787E8`, room `+0x1F4`. Entering it plays the snack
box's label 232 and sets the cursor to 150 (`scoobySnackCursor`). An avatar
click (`0x43FA70`) on Scooby (1) or Shaggy (4):

1. if the avatar isn't busy (its vtable `+0xC`): label 199 (`0x438120`,
   after its rest label, with a line's end callback), which only Scooby's
   and Shaggy's animations have; the room's vtable `+0x48`, in the Game
   Center `0x44DEC0`, flag 5 ← 1; then `0x438260`: slot 0 − 1, and the
   toolbar shuts; then the logic pool with (4, 3, –, –, –, –): a statement
   that holds runs silently. The Game Center has none. A
   [`GenericScene`](#genericscene-4-bytes)'s `+0x48` is `0x438260` alone:
   only the Game Center sets flag 5 (WP-167). [The Pyramid
   Entrance's](#its-scene-and-its-one-rule), `0x4558C0`, also counts slot 18
   down, and leaves the toolbar open until it is 0 (WP-171).
2. Busy or not, the normal state and the refresh.

Any other avatar, or any other click, is slot 17. **Flag 5 is the Sphinx
and pyramid gate** of WP-158: while it is 0 those exits play a Scooby
Snack line. A new player has one snack: the game state's constructor sets
slot 0 to 1 (`0x401130`).

**Where snacks come from** (WP-169). Two mini-games add to slot 0, each up
to 99. Neither is built. Observed (code), the classes by their RTTI names:

- the Redemption Game (26): `0x457CC0`, its state `GetPrize` entered
  (vtable `0x479D7C`), adds 6 for a prize of type 0;
- the Food Fight (19): `0x44D450`, called by `0x44D240`, adds 1.
  `0x44BA90`, `PhysicsThread`'s vtable `+0x14` (`0x4792B4`), calls `0x44D240` on its `+0x1C`. `0x44D450` writes the
  count to the object at `+0xE4`, as `SceneFoodFight`'s constructor
  (`0x44BC40`, vtable `0x4792EC`) does.

### The help state

`0x43F0D0`, vtable `0x478740`, room `+0x1CC`. Entering it sets cursor mode
2 (`0x43CAC0`).

| Clicked | Handler | Scrappy says |
|---|---|---|
| an exit | `0x43F120` | if no one is talking, the exit's hint (`+0x1C`, `0x43FF70`), unchecked |
| an avatar | `0x43F2A0` | its `Avatar`'s tag 7 (`+0x38`, `0x43FF90`), unless −1 |
| a still picture | `0x43F440` | its hint (`+0x18`, `0x453E40`), unless −1; an animation has none (`0x437CD0` looks among the still pictures only) |
| the background, a clickable, the toolbar | `0x43E300`, `0x43E310` → slot 17 (`0x43FE80`) | nothing |

Then the normal state (`+0x44`). Scrappy says them as op 0 says a line:
`0x43FFA0` → `0x440000`, label 6 and the sound, the talk count + 1.

**The hints are sounds** in `HD.MMA`, each `…_SC.aif`. The Game Center's
exits name 436 (to 21), 439 (to 14) and 437 (to 34); the gang's avatars
460 (Fred), 461 (Velma), 462 (Shaggy), 463 (Scooby) and 464 (Daphne).
Three rooms' still pictures have one: `theDigSitePictureObjects` (1251),
IDs 23–27, 431; `theSphinxRearPictureObjects` (1341), ID 15, 426;
`theSphinxHiddenChamberPictureObjects` (1416), ID 19, 442. Every other
`PictureObject` has −1.

### The ops

| Op | The room's vtable | Does |
|---|---|---|
| 7 | `+0x38`, `0x401EC0` | nothing if the item is held (`0x430EF0`). Items 1, 2 and 5 first join 0, 5 and 2 if those are held: the other is taken (`+0x3C`), and 2 or 5 becomes 6. The item joins the items (`0x430E60`). Then, shut, the toolbar opens with the refresh at its end (`0x445270`); open, the refresh |
| 8 | `+0x3C`, `0x4020C0` | if the item is held, it is taken (`0x430EC0`) and the refresh follows |
| 10 | `+0x44`, `0x402270` | open, the snack box's digits hidden (`0x442910`); shut, the toolbar opens with that at its end |
| 12 | `+0x40`, `0x402140` | only while flag 4 is 0: flag 4 ← 1; open, the refresh; shut, the toolbar opens with the refresh at its end |

*Jinx* uses op 7 10 times, 8 9 times, 10 13 times and 12 twice; the Game
Center op 7 once (the ushabti) and op 10 three times (the Scooby Snack
lines).

### The probe's toolbar checks

`Get-MmfwScript.ps1` checks the 8 types above in the two Gen 2 titles:

- each record's size, and every reference: an object of the type the tag
  or field names, or a picture that lands;
- a `ToolbarScene`'s tag 0 once, tags 1 to 9 once at most, no tag past 10;
- a `ToolbarData`'s one record, its tick and step above 0;
- an `InventoryData`'s item not 12, and its cursor, `0x8A` + the item, in
  the application's cursor set (`MummyApplication` `+0xBC`). Activity
  Challenge has no `InventoryData`.

It writes `<archive>.toolbar.csv`, as `rooms.csv` is written. Since WP-159
an `Avatar`'s tag 7 and a `PictureObject`'s and an `ExitMolecule`'s hint
are read as sounds, so 49 of *Jinx*'s `rooms.csv` rows changed their MD5:
22 `Avatar`s, 24 `ExitMolecule`s and the three `PictureObject`s above.

## The Servants Chamber

Scene 18 of *Jinx*, mapped for WP-167. Case `0x402BA3` picks its room by
flag 78 ([`GenericScene`](#genericscene-4-bytes)). Observed (code, files)
unless it says otherwise.

```
Mummy.mms  0x01181B  CB FC FF FF BA FC FF FF
                     application 0x2C: -821 theServantsChamberSceneWithDaphne
                     application 0x30: -838 theServantsChamberSceneWithoutDaphne
           0x05E1CD  CC FC FF FF   821: -820 theServantsChamberWithDaphneCommonInfo
           0x05E40B  BB FC FF FF   838: -837 theServantsChamberWithoutDaphneCommonInfo
```

### The two rooms

| | With Daphne (820, 15 records) | Without Daphne (837, 14 records) |
|---|---|---|
| Background, music | `Mummy.MMP` 43 `BKGD_ServantsChamber`; `Mummy.MMA` 1147 `InnerChambers` | the same |
| Gang | `daphneAAvatar` (29, ID 3) at (285, 234), layer 301, dialog `daphneAvatarDialogIndoor` (225); `fredAAvatar` (45, ID 2) at (217, 221), layer 401, dialog 221 | Fred (ID 2) at (217, 221), layer 301, dialog 0 |
| Still pictures | 0, the Diary (`HD.MMP` 1508) at (538, 359); 2, the map (`Mummy.MMP` 1322 `SCMPclickMap`) at (0, 210), layer 801 | 0, the Diary |
| Clickables (795) | `SCclickFace`, `SCclickSky`, `SCclickVase`, IDs 0 to 2, layer 201 | the same |
| Exit (767) | to 16, (71, 231)–(136, 366), hint `HD.MMA` 444, cursor 154 | the same |
| Entrances from 16 | 792: 222 the first time (819: flag 35), then 223 | 829: 216 or 217 at random |
| Exit sequences to 16 | 793: 243 or 244 at random | 830: 221 |
| Wrong item | 395: Fred, `HD.MMA` 6 | 396: Fred, `HD.MMA` 10 |
| Idle timer | lines 401: Fred 140, 165, Daphne 120, 130; no sequences | sequences 836: 218, 219; no lines |
| Logic, startup | 814 (the map, the Diary, Daphne); 818 | 834 (the Diary); 835 |

Neither room has tag 6, a first arrival, and neither pool has a statement
for the arrival's context (3, 3, …), so the entrance set decides. 820's
startup pool, with the context (5, 3, …): flag 1 == 1, 240 (789), op 14 2,
the map hidden; flag 4 == 1, 241 (790), op 14 0, the Diary hidden; flag 1
== 1, 242 (791), op 17 235, op 17 236. 837's has 241 alone.

```
           0x05D3C3  10 00 00 00 47 00 E7 00 88 00 6E 01 64 00 BC 01 10 27 9A 00 00 00
                     767: scene 16, (71, 231)-(136, 366), layer 100, hint HD.MMA 444, cursor 154
           0x05E377  DA 00 00 00 DB 00 00 00   836: sequences 218, 219
           0x05DA49  11 00 EB 00 00 00 00 00 00 00 11 00 EC 00 00 00 00 00 00 00
                     791: op 17 235; op 17 236
```

**Fred without Daphne.** His `AvatarInstance`'s dialog is 0, which
`0x42E980` reads as none (`0x419DB0` on offset 10). With no lines, a click
on him draws nothing at `0x42FBF0` and he fidgets. With no idle lines, the
room's idle timer draws "no lines" on the 0 side ([the idle
timer](#the-idle-timer)).

### The map

Items: 2 charcoal, 5 papyrus, 6 the charcoal rubbing on papyrus, 10 the
map. Op 7 makes 6 when 2 or 5 is given with the other held ([the
ops](#the-ops)). A click on the map (picture 2) runs the logic pool
(`0x43ECB0`). Its 14 statements, 799 to 805 with flag 38 set and 806 to 812
with it clear, each test what is held (context 0: 0 nothing, 1 an item; tag
1 the item), what the inventory holds (tags 6 and 7) and tag 3 = 2, the
picture. The first that holds wins:

| Held | Flag 38 clear (the first time) | Flag 38 set |
|---|---|---|
| the rubbing (6) | 233 (788): 224's steps, then 234's | 234 (787): below |
| charcoal (2) | 225 (775): op 19, op 17 231, then 224's steps | 230 (785): Fred and Daphne, a line each |
| papyrus (5) | 226 (776): op 19, op 17 229, then 224's steps | 228 (784): Daphne, a line |
| nothing, 6 in the inventory | 224 (774) | 232 (786): Fred, a line |
| nothing, 2 or 5 in it | 225 or 226 | 230 or 228 |
| nothing, none of 2, 5, 6, 10 | 224 | 227 (783): Daphne and Fred, a line each |

- **224**: flag 38 ← 1, Fred `Mummy.MMA` 848, film `0x03E80010`
  (`Mummy_01.MMF` 16, `SCfirstEntry.flm`, 149 frames), Fred 849. The film
  ends on the picture it starts on (its first and last frames are the same).
- **234**: op 8 6, flag 1 ← 1, op 14 2 (the map hidden), op 19, op 17 235,
  op 17 236, Daphne `HD.MMA` 200, Fred `Mummy.MMA` 867, film `0x03E8000F`
  (`Mummy_01.MMF` 15, `SCfindMap.flm`), op 7 10.
- 229 and 231 are the timeouts that hint at the other half; 235 and 236
  (769, 770) the ones after the map. With the map held and nothing in hand,
  no statement holds, and the click does nothing (Inferred from the table).

```
           0x05D5C1  13 00 00 00 00 00 00 00 00 00 11 00 E7 00 00 00 00 00 00 00
                     775: op 19; op 17 231
           0x05D62F  13 00 00 00 00 00 00 00 00 00 11 00 E5 00 00 00 00 00 00 00
                     776: op 19; op 17 229
           0x05D8D7  08 00 06 00 00 00 00 00 00 00 1F 00 01 00 00 00 00 00 00 00
                     20 00 01 00 00 00 00 00 00 00 0E 00 02 00 00 00 00 00 00 00
                     13 00 00 00 00 00 00 00 00 00 11 00 EB 00 00 00 00 00 00 00
                     11 00 EC 00 00 00 00 00 00 00
                     787: op 8 6; flag 1 ← 1; op 14 2; op 19; op 17 235; op 17 236
```

### The Diary and Daphne

- 813 (with Daphne) and 833 (without): nothing held, picture 0. 237 (780)
  or 220 (828): op 14 0, op 16 (the music stops), film `Mummy_01.MMF` 13
  `SCdiaryWithDaphne` or 14 `SCdiaryWithoutDaphne`, op 15, op 12: flag 4,
  and [the toolbar's Diary](#the-diary).
- 797: context 1 is 2, the value 3 (a click on Daphne), flag 36 == 0 and
  flag 4 == 1: 238 (781), flag 36 ← 1, Daphne `HD.MMA` 858, Fred 859.
  798: flag 36 == 1 and flag 37 == 0: 239 (782), flag 37 ← 1, three lines.
  Any other click on her is [her answer](#an-avatars-answer).

```
           0x05E049  00 00 00 00 00 00 00 00 00 00 03 00 00 00 00 00 00 00 00 00
                     0E 00 ED 00 00 00 00 00 00 00
                     813: context 0 is 0; picture 0; sequence 237
```

### The way in and out

The Pyramid Interior (16) is the only room with an exit to 18, in both its
rooms ([the Pyramid Interior](#the-pyramid-interior), WP-172); its entrance
set has 201 from 18. The exit to 16 plays 243 or 244
(221 without Daphne), then the room leaves for scene 16. A `GenericScene`'s
exit is `0x43E3F0` alone: no Scooby Snack rule.

## The Town

Scene 21 of *Jinx*, mapped for WP-168: the Game Center's exit with no
Scooby Snack gate, so the first room a new player walks to. Observed (code,
files) unless it says otherwise.

### The room

`theTownCommonInfo` (538), 20 records:

| What | Value |
|---|---|
| Background, music | `Mummy.MMP` 41 `BKGD_TownCenter.PICT`; `Mummy.MMA` 1139 `Bizarre.aif` |
| Gang (505) | all five: Daphne (ID 3) at (484, 270), layer 301; Fred (2) (423, 253), 701; Scooby (1) (220, 296), 601; Shaggy (4) (375, 242), 401; Velma (5) (317, 272), 501; each with its outdoor dialog (218 to 226) |
| Still picture (537) | ID 20, `TCscoobyCart_Mask` (`Mummy.MMP` 1951, 121 × 140, flags `0x09`), at (98, 340), layer 801, in front of the gang; no hint, cursor 100 |
| Animation (535) | ID 34, `GSmummy_TC` (502), layer 201: [the ghost](#the-ghost) |
| Clickable (536) | ID 2, `TCclickPharoah` (501), layer 201, three click labels: 2, 3, 4, 2… |
| Tag 7 | sequence 0, `theTownCenterSequenceGhostScared` (527) |
| First arrival (tag 6) | 332, `theTownCenterSequenceFirstArrival`: Daphne to label 27, film `Mummy.MMF` 9 `TCfirstEntry` (`0x0BB80009`) |
| Sets (tag 23) | 532 (the Town's 22) and 442 (the gang's 10 outdoor timeouts) |
| Idle timer | lines 405; sequences 436 (the outdoor set's) and 533 (164, 165) |
| Wrong item | 399, the gang's |
| Logic, startup | none |

With no logic pool, a click on one of the gang is [its
answer](#an-avatars-answer). The five use their `_A` animations, which all
have label 244; `Daphne_A` has 27. `theTownCenterTimeoutStatements` (534,
four lines) has no reference to it anywhere in `Mummy.mms`.

```
           0x052E9D  22 00 00 00 C9 00 0A FE FF FF 64 00 00 00
                     535: ID 34, layer 201, -502 GSmummy_TC, cursor 100
           0x052EAB  02 00 00 00 C9 00 03 00 0B FE FF FF
                     536: ID 2, layer 201, 3 click labels, -501 TCclickPharoah
           0x052E75  A4 00 00 00 A5 00 00 00   533: sequences 164, 165
           0x052F8B  07 00 00 00 00 00 00 00 00 00   538: tag 7, sequence 0
```

### The exits and entrances

`theTownExits` (504), 22 bytes each: the scene, the region, the layer,
the hint and the cursor.

| To | Region | Hint | First time (flag), then | What plays |
|---|---|---|---|---|
| 12, the Game Center | (538, 303)–(640, 480) | `HD.MMA` 425 | 345 (56), then 346 | Fred and Scooby talk, then three of the gang go |
| 22, the Rug Booth | (310, 172)–(561, 290) | 451 | 347 (57), then 348 | Daphne and Fred talk, then go |
| 24, the Pizzeria | (177, 260)–(299, 390) | 449 | 349 (58), then 350 or 351 | three lines each |
| 19, the Food Fight | (0, 315)–(150, 420), layer 901 | 479 | 352 (55), then 353 | 352 stops the music for film `Mummy.MMF` 1 `FFfirstEntry`, then plays it again |

The first-time exits are 530; the exit sets 531. The entrances (528):
from 12, any of 334 to 338 at random, with no first-time flag (`0x437BB0`,
case 2); from 22, 340; from 24, 342; from 19, 343 the first time (529:
flag 54, film `Mummy.MMF` 0 `FFendGame`), then 344. A new player's first
visit is 332, the first arrival.

```
           0x052495  13 00 00 00 00 00 3B 01 96 00 A4 01 85 03 DF 01 10 27 9F 00 00 00
                     504: scene 19, (0, 315)-(150, 420), layer 901, hint HD.MMA 479, cursor 159
           0x052D55  13 00 00 00 36 00 00 00   529: scene 19, flag 54
```

### The ghost

A click on the Pharaoh plays tag 7's sequence on a draw under [the
chance](#the-clickables-chance): 20 in 101 at Spooktacular.
`theTownCenterSequenceGhostScared` (527), 19 steps:

1. op 13 34: the ghost shown;
2. op 6 34, label 20: the ghost to its label 20;
3. op 34, 1,200 ms; op 16, the music stopped;
4. op 2 for each of the gang (3, 2, 5, 1, 4), label 244, their scared label;
5. op 34, 1,300 ms; op 5 `GStownCenter` (503, 1,977 steps) in place of
   the room;
6. op 15, the music again; op 9 12: the room leaves for the Game Center,
   whose entrance from 21 plays.

`GSmummy_TC` has labels 1, 2, 20 and 32767. Label 1's frame hides all five
sprites (layer −1), and the animation starts there, so the ghost is
"shown" from the arrival but draws nothing until op 6 sends it to 20.
Label 2's frame hides them too.

`0x4064C0`, which op 6 and a clickable's label (`0x431CF0`) both call,
sends the animation to the label (its vtable `+0x20`), then re-arms its
timer (`+0x14`): `0x423D70` if the timer has never run (`+0x10` is 0),
which starts it now, else `0x423E00` with 0, which sets the next frame for
now. Neither holds: the label's first frame runs at once.

The Pyramid Entrance and the Sphinx Front each have a ghost-scared
sequence too (600 and 1278), with op 6 on their own animation 34, label
20. [The first](#the-pyramid-entrances-ghost) is built (WP-171).

```
           0x052C4F  0D 00 22 00 00 00 00 00 00 00 06 00 22 00 00 00 00 00 00 00
                     03 00 14 00 00 00 00 00 00 00
                     527: op 13 34; op 6 34; op 3 20
```

### The way in and out

The Game Center's exit to 21 (453) opens the Town; it has no Scooby Snack
gate. The Town's exit to 12 goes back, as does the ghost's op 9. Its exit to
24 opens [the Pizzeria](#the-pizzeria) (WP-169). The exits to 19 and 22 lead
to scenes the engine doesn't build: each plays its sequence, then the main
menu comes back with the player signed in and saved (WP-168 D2).

## The Pizzeria

Scene 24 of *Jinx*, mapped for WP-169: the Town's exit, and the way to the
bottle game and the Redemption Game. Observed (code, files) unless it says
otherwise.

### Which room

Case `0x402D69` asks [the player's items](#genericscene-4-bytes) for 0,
then for 1. Either held, it jumps to `0x402E00` and builds the application's
`0x44`, `thePizzeriaSceneWithTurnbuckles` (1011, room 1010). Neither, it
builds `0x48`, `thePizzeriaSceneWithoutTurnbuckles` (1022, room 1021). Both
go to `0x44DF40` as scene `0x18`.

```
Mummy.mms  0x011833  0D FC FF FF 02 FC FF FF
                     application 0x44: -1011 thePizzeriaSceneWithTurnbuckles
                     application 0x48: -1022 thePizzeriaSceneWithoutTurnbuckles
           0x0761CA  0E FC FF FF   1011: -1010 thePizzeriaWithTurnbucklesCommonInfo
           0x0763F8  03 FC FF FF   1022: -1021 thePizzeriaWithoutTurnbucklesCommonInfo
```

### The two rooms

| What | With the Turnbuckles (1010) | Without (1021) |
|---|---|---|
| Background, music | `Mummy.MMP` 23 `BKGD_Pizzeria.pict`; `Mummy.MMA` 1151 `PizzaParlor.aif` | the same |
| Gang | Scooby (ID 1) at (215, 296), layer 501; Shaggy (4) (402, 242), 601; Velma (5) (327, 272), 401 | the same |
| Others | Edna (11) at (376, 191), layer 301; Bob (10) (400, 195), 201 | none |
| Clickable (1006) | ID 0, `PZclickSaltPepper` (975), layer 901, two click labels: 2, 3, 2… | the same |
| Pictures (1007) | 6, the napkin, `HD.MMP` 1515, (520, 380), layer 1101; 11, `PZtableMask`, `Mummy.MMP` 937, (449, 350), 801; 12, the "Out of Order" sign, 935, (498, 199), 201 | the same |
| Exits | 977: 21, 25, 26 | 1012: 21, 26 |
| Entrances | 996: from 21, 98 the first time (1008: flag 19), then 100 or 101 | 1017: from 21, 99 the first time (1020: flag 18), then 100 or 101 |
| Sets (tag 23) | 998 (17) and 445 (2 timeouts) | 1019 (12) and 445 |
| Idle timer | lines 404; sequences 440 (380, 381) | the same |
| Wrong item | 397: Velma, Shaggy, Scooby | the same |
| Logic, startup | 1001, 1005 | the same |

IDs 100 and 101 are different sequences in the two rooms (980 and 981;
1015 and 1016). Neither has tag 6, a first arrival, nor tag 7 or 17, nor an
animation (tag 11). An arrival from 25 or 26 has no entrance.

`Bob_A` and `Edna_A` have labels 1, 2, 6, 7, 8 and 32767, and none of 3, 4
and 5, so a click on either is always a line ([an avatar's
answer](#an-avatars-answer)).

```
           0x0760C4  06 00 00 00 EB 05 10 27 4D 04 08 02 7C 01 FF FF FF FF 9F 00 00 00
                     1007: ID 6, HD.MMP 1515, layer 1101, (520, 380), no hint, cursor 159
           0x076106  15 00 00 00 13 00 00 00   1008: scene 21, flag 19
           0x076346  15 00 00 00 12 00 00 00   1020: scene 21, flag 18
```

### The Pizzeria's exits and entrances

| To | Region | Hint | First time (flag), then | What plays |
|---|---|---|---|---|
| 21, the Town | (574, 172)–(629, 356) | `HD.MMA` 423 | any of 108, 109 | the three go |
| 25, the bottle game | (324, 227)–(381, 282) | 398 | 103 (1009: flag 20), then 104, 105 or 106 | 103: flag 77 ← 1, Velma, film `Mummy.MMF` 6 `PZmeetTurnbuckles`, then Edna and Bob talk |
| 26, the Redemption Game | (495, 203)–(561, 308) | 399 | any of 110 to 112 | a line or two, then the three go |

All are at layer 100. Of the first entrances, 98 plays film `Mummy.MMF` 5
`PPfirstEntryWithTrnbuckles` and 99 film 4 `PPfirstEntryNoTrnbuckles`.
Scene 25's class is `ScenePizzeriaFountain`, by its RTTI name.

```
           0x07587C  15 00 00 00 3E 02 AC 00 75 02 64 01 64 00 A7 01 10 27 9B 00 00 00
                     977: scene 21, (574, 172)-(629, 356), layer 100, hint HD.MMA 423, cursor 155
           0x075892  19 00 00 00 44 01 E3 00 7D 01 1A 01 64 00 8E 01 10 27 9E 00 00 00
                     977: scene 25, (324, 227)-(381, 282), layer 100, hint HD.MMA 398, cursor 158
           0x0758A8  1A 00 00 00 EF 01 CB 00 31 02 34 01 64 00 8F 01 10 27 9F 00 00 00
                     977: scene 26, (495, 203)-(561, 308), layer 100, hint HD.MMA 399, cursor 159
           0x07610E  19 00 00 00 14 00 00 00   1009: scene 25, flag 20
```

### The Pizzeria's logic

- **The napkin** (1000): nothing in hand and picture 6 clicked plays 113
  (992). Scooby, Shaggy and Velma each say a line; op 7 gives item 5, op 14
  hides 6, and flag 88 ← 1.
- **The clue** (999): on arrival with slot 21 at 1, 107 (982): slot 21 ← 2,
  flag 77 ← 1, the next clue (op 11), Edna's line, and op 9 10, Suspects and
  Clues. `0x454ED0` sets slot 21 to 1 if it is 0: it is the bottle game's
  state `SequenceDone` entered (vtable `0x479A30`). Only 998 holds 107; the
  room without the Turnbuckles hasn't it.
- **The startup pool** (1005), silently, each that holds:
  - 1002, flag 84 == 1: 116 (995) gives item 1, the whole scarab, and flag
    84 ← 0;
  - 1003, flag 88 == 1: 114 (993), the napkin hidden;
  - 1004, flag 85 == 0: 115 (994), the sign hidden.

The Redemption Game sets flags 84 and 85. `0x457CC0`, its state `GetPrize`
entered, sets the prize's own flag, and flag 84 for a prize of type 3, the
scarab. With flags 80 to 83 all set the next state is 8, `BreakDown`
(vtable `0x479D64`), whose entry, `0x457E70`, sets flag 85 (at `0x457E9D`).
So the "Out of Order" sign goes up once every prize is won.

The room is picked before the startup pool runs. So a player who comes back
from 26 with the scarab is given it in the room without the Turnbuckles,
and meets them on the next visit.

The sign, 66 × 109 at (498, 199), layer 201, covers the exit to 26 but for
the three columns at its left, x 495 to 497, and the row at its foot, y 308.
A click on it is a click on picture 12: the logic pool, where nothing holds,
so nothing happens. On the bare strip the engine still finds the exit
(Inferred from the regions and layers).

```
           0x07600E  00 00 00 00 00 00 00 00 00 00 03 00 06 00 00 00 00 00 00 00
                     0E 00 71 00 00 00 00 00 00 00
                     1000: context 0 is 0; context 4 is 6; sequence 113
           0x075FDC  00 00 03 00 00 00 00 00 00 00 08 00 00 00 00 00 00 00 00 00
                     09 00 15 00 00 00 00 00 00 00 0B 00 01 00 00 00 00 00 00 00
                     0E 00 6B 00 00 00 00 00 00 00
                     999: context 0 is 3; slot 21 == 1; sequence 107
```

### The Pizzeria's ways in and out

The Town's exit to 24 (504) opens it, and its exit to 21 goes back, to the
Town's entrance 342. Suspects and Clues, after 107, goes back to it with no
entrance. The exits to 25 and 26 lead to scenes the engine doesn't build:
each plays its sequence, then the main menu comes back with the player
signed in and saved.

## The Pyramid Center and the Souvenir shop

Scenes 14 and 13 of *Jinx*, mapped for WP-170: the Game Center's exit for a
player who has eaten a snack there, and the market stall before the pyramid,
where Joseph sells the flashlight. Observed (code, files) unless it says
otherwise.

### Which of the three rooms

- **Scene 14**, case `0x402AD1`, tests nothing: the application's `0x10`,
  `thePyramidCenterScene` (649, room 648).
- **Scene 13**, case `0x403A67`, reads flag 86 (`0x430E40`), the flashlight
  taken. Clear, it builds `0x08`, `theSouvenirWithJosephScene` (564, room
  563); set, `0x0C`, `theSouvenirWithoutJosephScene` (575, room 574).

Each goes to `0x44DF40`.

```
Mummy.mms  0x0117F7  CC FD FF FF   application 0x08: -564 theSouvenirWithJosephScene
           0x0117FB  C1 FD FF FF   application 0x0C: -575 theSouvenirWithoutJosephScene
           0x0117FF  77 FD FF FF   application 0x10: -649 thePyramidCenterScene
           0x055149  CD FD FF FF   564: -563 theSouvenirWithJosephCommonInfo
           0x055357  C2 FD FF FF   575: -574 theSouvenirWithoutJosephCommonInfo
           0x058492  78 FD FF FF   649: -648 thePyramidCenterCommonInfo
```

### The three rooms

| What | Pyramid Center (648) | Shop with Joseph (563) | Shop without (574) |
|---|---|---|---|
| Background | `Mummy.MMP` 25 `BKGD_PyramidCenter.PICT` | 44 `BKGD_Souvenir.pict` | the same |
| Music | `Mummy.MMA` 1144 `GameCenter.aif`, the Game Center's | 1139 `Bizarre.aif` | the same |
| Gang | 620: Daphne (3) at (218, 269), layer 401; Fred (2) (152, 243), 301; Scooby (1) (370, 279), 701; Shaggy (4) (410, 230), 501; Velma (5) (327, 269), 601 | 544: Daphne (445, 115), 801; Fred (20, 90), 701; Scooby (400, 160), 1001; Shaggy (525, 75), 601; Velma (348, 140), 901 | 565: the same |
| Others | none | Joseph (9) at (238, 112), layer 301 | none |
| Clickables | 646: ID 0 `PCclickSand`, layer 201 | 560: ID 0 `SSclickPyramid`, 201; 2 `SSclickBottle`, 201; 1 `SSclickPlant`, 1001 | the same |
| Pictures | none | 561: 21, the sale sign, `Mummy.MMP` 1837, (103, 347), layer 901; 10, the counter and what stands before Joseph, 1838, (234, 161), 401; 4, the flashlight, `HD.MMP` 1510, (159, 218), 301 | 570: 21 and 10 |
| Exits | 619: 12, 13, 15 | 543: 14 | the same |
| First arrival (tag 6) | 117 | 308 | none |
| Entrances | 640: from 12, 117 or 118; from 13, 119 to 121; from 15, 122 | 555: from 14, 310 or 311 | 568: from 14, 312 |
| Sets (tag 23) | 645 (19) and 442 (10 timeouts) | 557 (8) and 442 | 569 (6) and 442 |
| Idle timer | lines 405; sequences 644 (136 to 138) and 437 | lines 405, and tag 16's 559; sequences 558 (315, 316) and 437 | the same, but tag 16's 571 |
| Wrong item | 399: Fred, Velma, Shaggy, Scooby | the same | the same |
| Logic, startup | none | logic 554 (553) | startup 573 (572) |

Each clickable has three click labels, 2 to 4. None of the rooms has tag 7
(the clickables' chance), tag 11 (an animation) or tag 21 (a first-time
entrance set), so every entrance is a draw of its scene's. An arrival from a
scene its entrances don't list, such as 10, has none.

`Joseph_B` has labels 0, 1, 2, 6, 7, 8, 34 and 32767, and none of 3, 4 and
5, so a click on him is always a line, one of seven ([an avatar's
answer](#an-avatars-answer)).

**Two records no room names:** 642 `thePyramidCenterFirstTimeEntrances`
(scene 12, flag 21) and 647 `thePyramidCenterPictureObjects` (ID 4, `HD.MMP`
1509). So flag 21 is never set by an entrance.

### Their exits

| From, to | Region | Hint | First time (flag), then | What plays |
|---|---|---|---|---|
| 14 to 12, the Game Center | (30, 380)–(478, 480) | `HD.MMA` 425 | 123, always | Daphne and Shaggy go |
| 14 to 13, the shop | (173, 130)–(384, 335) | 411 | 124 (643: flag 23), then 125 or 126 | Daphne's line, then the gang go |
| 14 to 15, the pyramid's door | (480, 270)–(600, 351) | 435 | 128 (643: flag 22), then 129 to 133 | a line, but in 133, then the gang go |
| 13 to 14 | (100, 380)–(640, 480) | 444 | 313 (562: flag 39), then 314 | two lines, then Shaggy goes |

```
           0x057B4A  0C 00 00 00 1E 00 7C 01 DE 01 E0 01 64 00 A9 01 10 27 99 00 00 00
                     619: scene 12, (30, 380)-(478, 480), layer 100, hint HD.MMA 425, cursor 153
           0x057B60  0D 00 00 00 AD 00 82 00 80 01 4F 01 64 00 9B 01 10 27 99 00 00 00
                     619: scene 13, (173, 130)-(384, 335), layer 100, hint HD.MMA 411, cursor 153
           0x057B76  0F 00 00 00 E0 01 0E 01 58 02 5F 01 64 00 B3 01 10 27 9A 00 00 00
                     619: scene 15, (480, 270)-(600, 351), layer 100, hint HD.MMA 435, cursor 154
           0x054CAB  0E 00 00 00 64 00 7C 01 80 02 E0 01 64 00 BC 01 10 27 99 00 00 00
                     543: scene 14, (100, 380)-(640, 480), layer 100, hint HD.MMA 444, cursor 153
           0x05831C  0F 00 00 00 16 00 00 00 0D 00 00 00 17 00 00 00
                     643: scene 15, flag 22; scene 13, flag 23
           0x055083  0E 00 00 00 27 00 00 00   562: scene 14, flag 39
```

### Joseph and the flashlight

- **The first visit** (308, 547): flag 76 ← 1, Joseph's on [Suspects and
  Clues](#suspects-and-clues); music off, film `Mummy_01.MMF` 17
  `SSfirstEntry.flm` (341 frames, 28,303 ms), music on.
- **The flashlight** (553): nothing in hand and picture 4 clicked plays 317
  (552): music off, film 18 `SSgetFlashlight.flm` (374 frames, 31,042 ms),
  music on, flag 86 ← 1, flag 40 ← 1, op 14 hides 4, and op 9 to scene 13.
  With an item in hand no statement holds, so it is the wrong item's line.
- **The startup pool** (573): 572, flag 40 == 1, plays 307 (567) silently:
  flag 40 ← 0, and op 7 gives item 4, the flashlight. Op 7 also opens the
  toolbar, so the shop comes back with it open.

317 is *Jinx*'s only op 9 to 13, and it runs in 13. **`0x43CA30` doesn't
compare**: `+0x188`, the scene before, ← `+0x184`, the scene; `+0x184` ← the
new one; `+0x164`, changed, ← 1. So the shop closes and is built again, now
from `0x0C`, with 13 as the scene before. 568 lists 14 only, so no entrance
plays. Joseph and the flashlight stay gone: 317 is the only sequence that
names flag 86, and it sets it.

No statement reads flags 9 to 11, 22, 23, 39, 76 or 86. Flag 86 is read by
scene 13's case and flag 76 by Suspects and Clues (`0x45D520`).

```
           0x05506D  04 00 00 00 E6 05 10 27 2D 01 9F 00 DA 00 FF FF FF FF 9F 00 00 00
                     561: ID 4, HD.MMP 1510, layer 301, (159, 218), no hint, cursor 159
           0x054F8B  00 00 00 00 00 00 00 00 00 00 03 00 04 00 00 00 00 00 00 00
                     0E 00 3D 01 00 00 00 00 00 00
                     553: context 0 is 0; context 4 is 4; sequence 317
           0x055277  08 00 00 00 00 00 00 00 00 00 0A 00 28 00 00 00 00 00 00 00
                     0C 00 01 00 00 00 00 00 00 00 0E 00 33 01 00 00 00 00 00 00
                     572: flag 40 == 1; sequence 307
           0x055015  01 00 00 00 C5 01 00 00
                     559: Scooby (1) says Mummy.MMA 453; 571 is the same
```

### Sprites on one layer

Before it draws, `0x4103E0` sorts the sprites by layer if any has changed
(its byte at `+0x18`): `0x42B3D0`, a merge sort of a linked list (`0x42B400`)
with the comparison `0x4103C0`, one layer less than the other. A sprite moves
ahead only of a higher layer, so two on one layer keep the order they had.

In the shop, Joseph and the flashlight share 301, the pyramids and the
bottles 201, and the plant and Scooby 1001; each part of an animation adds
its own number to its layer. Over every frame, no two that end up on one
layer have a pixel in common, so that order never shows. A butterfly from the
bottles does cross the pyramids, on layer 207, over their 202 and 203.

### The ways in and out of the shop and the Pyramid Center

The Game Center's exit to 14 wants flag 5, a Scooby Snack eaten there
([the exits](#the-exits)): 72 the first time (flag 6), then 73. Its
entrances from 14 are 57 the first time (flag 10), then 58 or 59. The
Pyramid Center is the shop's only way in and out. The exit to 15 opens [the
Pyramid Entrance](#the-pyramid-entrance) (WP-171).

## The Pyramid Entrance

Scene 15 of *Jinx*, mapped for WP-171: the foot of the pyramid, behind the
Pyramid Center's door. Its doorway wants Scooby Snacks before it lets the
gang in. Observed (code, files) unless it says otherwise.

### Its scene and its one rule

Case `0x403B5A` tests nothing: the application's `0x14`,
`thePyramidEntranceScene` (617, a `GenericScene`, room 616), to `0x4557A0`.
That is `0x44DF40`, a `GenericScene`'s constructor, step for step: the same
base (`0x401CB0`), the same `0x14`-byte normal state (`0x403FB0`), the same
arrival (`0x437230`). Its vtables are its own, `0x479C20` for the room and
`0x479BD8` for the normal state. Read entry by entry:

- the normal state's 17 slots are `GenericScene`'s (`0x4744EC`);
- of the room's 20, 19 are `GenericScene`'s (`0x479490`). Slot 18 (`+0x48`),
  a snack eaten, is `0x4558C0` in place of `0x438260`.

`0x4558C0`, in order:

1. slot 18, the snacks the doorway still wants, is read. If it isn't 0, it
   goes down by one.
2. Slot 0, the player's snacks, goes down by one.
3. If slot 18 is 0 by now, the toolbar shuts (`0x4452F0`), whether this snack
   made it 0 or it was 0 before. Otherwise the toolbar stays open.

`0x438260` is the last two steps, and always shuts it. The rest of the snack
state is every room's: label 199, the pool with (4, 3), the normal state and
the refresh, which shows slot 0's count again. An avatar still eating is
busy, so a second snack in that time is not taken.

```
Mummy.mms  0x011803  97 FD FF FF   application 0x14: -617 thePyramidEntranceScene
           0x057324  98 FD FF FF   617: -616 thePyramidEntranceCommonInfo
```

### Its room

| What | Pyramid Entrance (616) |
|---|---|
| Background | `Mummy.MMP` 26 `BKGD_PyramidEntrance.PICT` |
| Music | `Mummy.MMA` 1144 `GameCenter.aif`, the Pyramid Center's |
| Gang | 579: Daphne (3) at (94, 274), layer 401; Fred (2) (39, 242), 301; Scooby (1) (261, 300), 601; Shaggy (4) (301, 251), 201; Velma (5) (210, 281), 501 |
| Clickables | 613: ID 1 `PEclickSky`, layer 701, labels 2 and 3; 2 `PEclickBush`, 701, labels 2 to 4 |
| Animations | 614: ID 34 `GSmummy_PE`, the ghost, layer 201 |
| Exits | 578: 16, 14 |
| First arrival (tag 6) | 134: Velma's line, then Daphne's |
| Entrances | 609: from 14, 135; from 16, 180 |
| Exit sequences | 610: to 16, 174 to 179; to 14, 181 and 182 |
| First-time exits (tag 22) | 611: 16, flag 25 |
| Sets (tag 23) | 612 (21) and 442 (10 timeouts) |
| Tag 7 | sequence 0, [the ghost](#the-pyramid-entrances-ghost) |
| Idle timer | lines 405; sequences 615 (139, 140) and 437 |
| Wrong item | 399: Fred, Velma, Shaggy, Scooby |
| Logic, startup | 608 (601 to 607); none |

It has no pictures (tag 10), first timeout's line (tag 16) or first-time
entrance set (tag 21).

| From, to | Region | Hint | First time (flag), then | What plays |
|---|---|---|---|---|
| 15 to 16, the doorway | (155, 216)–(263, 360) | `HD.MMA` 408 | 174 (flag 25), then one of 175 to 179 | one or two lines, then the gang go in |
| 15 to 14 | (0, 360)–(240, 480) | 444 | 181 or 182, always | a line, then Fred or Daphne goes |

The sky and the bush share layer 701, and four of the numbers their parts add
to it. Over every frame no pixel is in both, on any layer, so their order
never shows.

```
           0x0565EC  10 00 00 00 9B 00 D8 00 07 01 68 01 64 00 98 01 10 27 9B 00 00 00
                     578: scene 16, (155, 216)-(263, 360), layer 100, hint HD.MMA 408, cursor 155
           0x056602  0E 00 00 00 00 00 68 01 F0 00 E0 01 64 00 BC 01 10 27 97 00 00 00
                     578: scene 14, (0, 360)-(240, 480), layer 100, hint HD.MMA 444, cursor 151
           0x057138  0E 00 00 00 87 00 00 00 10 00 00 00 B4 00 00 00
                     609: from 14, 135; from 16, 180
           0x057188  10 00 00 00 19 00 00 00   611: scene 16, flag 25
           0x057238  01 00 00 00 BD 02 02 00 C0 FD FF FF
                     613: ID 1, layer 701, 2 click labels, -576 PEclickSky
           0x057244  02 00 00 00 BD 02 03 00 BF FD FF FF
                     613: ID 2, layer 701, 3 click labels, -577 PEclickBush
           0x057250  22 00 00 00 C9 00 7A FE FF FF 64 00 00 00
                     614: ID 34, layer 201, -390 GSmummy_PE, cursor 100
```

### The doorway

Each of the seven statements wants nothing in hand and a click on the exit
to 16. One that holds plays its sequence and the room stays; if none does,
it is an exit like any other.

| Slot 18, the snacks still wanted | Flag 24 is 0 | Flag 24 is 1 |
|---|---|---|
| 4 | 169 (603) | 170 (604) |
| 3 | 168 (602) | 171 (605) |
| 2 | 167 (601) | 172 (606) |
| 1 | 173 (607) | 173 |
| 0 | none: the gang go in | none |

- **167, 168 and 169** (585 to 587) play film `Mummy_01.MMF` 7
  `PEpyramidExitFirst` (61 frames, 5,063 ms), then 10 `…Spooky` (112, 9,296),
  8 `…Spookier` (111, 9,213) or 9 `…Spookiest` (113, 9,379); then flag 24 ← 1
  and op 10, the toolbar with the snack box shaking. None has op 16, so the
  music isn't stopped.
- **170 to 173** (588 to 591): Scooby's line, Shaggy's, then op 10.
- **Slot 18** starts at the level plus 2, set by the mystery (`0x4013E0`) as
  the player picks the level: 2 at Spooky, 3 at Spookier, 4 at Spooktacular.
  `0x4558C0` is the only other code that writes it, no sequence does, and
  only these statements read it.
- They read the snacks still wanted, not the level. A snack eaten before the
  first click plays a lower level's film; at Spooky it leaves 1, so 173
  plays, with no film, and flag 24 stays 0.
- A new player's one snack goes in the Game Center, whose exit here wants it
  eaten there ([the snack state](#the-snack-state)). More come only from the
  Food Fight and the Redemption Game.

```
           0x0570E0  00 00 00 00 00 00 00 00 00 00 04 00 10 00 00 00 00 00 00 00
                     08 00 00 00 00 00 00 00 00 00 09 00 12 00 00 00 00 00 00 00
                     0B 00 01 00 00 00 00 00 00 00 0E 00 AD 00 00 00 00 00 00 00
                     607: context 0 is 0; an exit to 16; slot 18 == 1; sequence 173
           0x0567BC  04 00 07 00 E8 03 00 00 00 00 04 00 0A 00 E8 03 00 00 00 00
                     1F 00 18 00 00 00 00 00 00 00 20 00 01 00 00 00 00 00 00 00
                     0A 00 00 00 00 00 00 00 00 00
                     585: films Mummy_01.MMF 7 and 10; flag 24 = 1; op 10
```

### The Pyramid Entrance's ghost

A click on the sky or the bush plays sequence 0,
`thePyramidEntranceGhostScareSequence` (600, 19 steps), under [the
chance](#the-clickables-chance). It is [the Town's](#the-ghost) step for
step, with its own ghost and animation: `GSmummy_PE` to label 20, and op 5
`GSpyramidEntrance` (392, 2,049 steps). It ends with op 9 to scene 12. The
Game Center's entrances list 14, 21 and 34 only, so none plays from 15.

The ghost shares layer 201 with Shaggy. Its parts add 2, 3 and 6, and
Shaggy's at label 244, which he holds while it shows, add 1. So it is drawn
over him.

```
           0x056E06  0D 00 22 00 00 00 00 00 00 00 06 00 22 00 00 00 00 00 00 00
                     03 00 14 00 00 00 00 00 00 00 22 00 B0 04 00 00 00 00 00 00
                     600: op 13 34; op 6 34; op 3 20; op 34, 1,200 ms
           0x057310  07 00 00 00 00 00 00 00 00 00   616: tag 7, sequence 0
```

### The ways in and out of the Pyramid Entrance

The Pyramid Center's exit to 15 opens it, and its exit to 14 goes back; the
[Pyramid Interior](#the-pyramid-interior) with Daphne (705) leads here too,
and is the way on. Without her (677) its exit here is never taken.

## The Pyramid Interior

Scene 16 of *Jinx*, mapped for WP-172: the hall behind the doorway. A torch
burns there for a player who has the ushabti, and Daphne disappears when it
is touched. Observed (code, files) unless it says otherwise.

### Which hall

Case `0x4029EC` asks for flag 78 (`0x430E40`): clear, the application's
`0x18`; set, its `0x1C`. Both go to `0x44DF40`, a `GenericScene`'s
constructor. It has no class of its own.

```
Mummy.mms  0x011807  3E FD FF FF 5A FD FF FF
                     application 0x18: -706 thePyramidInteriorSceneWithDaphne
                     application 0x1C: -678 thePyramidInteriorSceneWithoutDaphne
           0x05A37C  3F FD FF FF   706: -705 thePyramidInteriorDaphneNotLostCommonInfo
           0x059DA2  5B FD FF FF   678: -677 thePyramidInteriorDaphneLostCommonInfo
```

### Its two rooms

| What | With Daphne (705) | Without Daphne (677) |
|---|---|---|
| Background | `Mummy.MMP` 27, the hall unlit | the same |
| Music | `Mummy.MMA` 1147 `InnerChambers`, the Servants Chamber's | the same |
| Gang | 680: Daphne (3) at (299, 217), layer 701; Fred (2) (175, 214), 801; Scooby (1) (324, 246), 901; Shaggy (4) (429, 199), 601; Velma (5) (245, 254), 1001 | 658: Fred 701, Scooby 801, Shaggy 601, Velma 901, in the same places |
| Clickable | 696: ID 0 `PIclickFan`, layer 201, labels 2 to 4: the carving, and its beetle | 675: ID 0 `PIclickFanDark`, the same |
| Picture | 697: ID 22, `Mummy.MMP` 28, the lit hall, layer 1, (0, 0), cursor 100 | none |
| Animation | 698: ID 29 `PItorch`, layer 100, cursor 159 | none |
| Exits | 679: 15, 20, 18 | 653: the same |
| Entrances | 692: from 18, 201; from 20, 202; from 15, 184 and 185; from 17, 194 | 669: from 18, 201; from 20, 202 |
| First-time entrances (tag 21) | 704: 17, flag 26; 15, flag 27 | none |
| Exit sequences | 693 | 670: none to 15 |
| First-time exits (tag 22) | 703: 18, flag 30; 20, flag 29 | 676: 18, flag 32; 20, flag 31 |
| Sets (tag 23) | 694 (14), 441 (8 timeouts) | 671 (9) |
| Idle timer | lines 406; sequences 695 (195, 196) and 435 (8) | no lines; sequences 672 (187 to 189) |
| Wrong item | 400: Fred, Velma, Shaggy, Scooby | the same |
| Logic, startup | 702 (701); 700 (699) | 674 (673); none |

Neither has a first arrival (tag 6), a chance (tag 7) or a first timeout's
line (tag 16). An op 9 from scene 16 to 16 finds no entrance from 16, so
nothing plays.

| From, to | Region | Hint | With Daphne: the first time (flag), then | Without her |
|---|---|---|---|---|
| 16 to 15, lower left | (0, 300)–(200, 480) | `HD.MMA` 446; 441 without her | 203, always | [188](#daphne-disappears), and they stay |
| 16 to 20, the right door | (500, 118)–(617, 321) | 414 | 199 (flag 29), then 200 | 192 (flag 31), then 193 |
| 16 to 18, the left door | (34, 117)–(151, 322) | 413 | 197 (flag 30), then 198 | 190 (flag 32), then 191 |

Each is one to three lines, then one or two of them go.

- **From 15 the first time**, 184 (683): film `Mummy_01.MMF` 12 (264 frames,
  21,912 ms), flag 27. Later, 185 (664): Fred walks in, and he, Scooby and
  Shaggy speak.
- **The exits to 15 and 18 share a strip**, (34, 300)–(151, 322), on one
  layer. The records are read in order, 15 first, so 18 is asked first ([the
  mouse](#the-mouse)) and takes the click.
- **The music plays on** between here and the Servants Chamber: `0x43CB90`
  does nothing for the piece already playing.

```
           0x059DA6  0F 00 00 00 00 00 2C 01 C8 00 E0 01 64 00 BE 01 10 27 9A 00 00 00
                     679: scene 15, (0, 300)-(200, 480), layer 100, hint HD.MMA 446, cursor 154
           0x059DBC  14 00 00 00 F4 01 76 00 69 02 41 01 64 00 9E 01 10 27 9D 00 00 00
                     679: scene 20, (500, 118)-(617, 321), layer 100, hint HD.MMA 414, cursor 157
           0x059DD2  12 00 00 00 22 00 75 00 97 00 42 01 64 00 9D 01 10 27 9C 00 00 00
                     679: scene 18, (34, 117)-(151, 322), layer 100, hint HD.MMA 413, cursor 156
           0x0598D6  0F 00 00 00 00 00 2C 01 C8 00 E0 01 64 00 B9 01 10 27 9A 00 00 00
                     653: scene 15, the same but hint HD.MMA 441
           0x05A22A  00 00 00 00 C9 00 03 00 76 FD FF FF
                     696: ID 0, layer 201, 3 click labels, -650 PIclickFan
           0x05A294  12 00 00 00 1E 00 00 00 14 00 00 00 1D 00 00 00
                     703: to 18, flag 30; to 20, flag 29
           0x05A2A4  11 00 00 00 1A 00 00 00 0F 00 00 00 1B 00 00 00
                     704: from 17, flag 26; from 15, flag 27
           0x059D10  12 00 00 00 20 00 00 00 14 00 00 00 1F 00 00 00
                     676: to 18, flag 32; to 20, flag 31
```

### The ushabti and the torch

The hall is dark at layer 0. The lit hall, over it at layer 1, and the torch
are both shown as they are placed, and 699 hides them: **item 7 not held**,
sequence 204, op 14 on 29 and on 22. Its name, `thePIStartUpIfHaveStatueLogic`,
says the opposite of its test: tag 7 (`0x437550`, by `0x430EF0`) fails if the
item is there. [Fred takes item 7](#the-states-and-the-clicks) in the Game Center (485),
and 730, in the King's Chamber, takes it from the player.

- `PItorch` (652): 3 sprites, 2 channels. Label 1's frame plays `Mummy.MMA`
  1213, the crackle, and the last step goes back to label 1; label 32767
  hides it. Without the ushabti [it never runs](#an-animation-hidden-or-shown),
  so it isn't heard either.
- Hidden, it takes no click: what is behind it does.
- The lit hall covers the screen, so off everything else the click is on
  picture 22, which no statement wants.

```
           0x05A236  16 00 00 00 1C 00 00 00 01 00 00 00 00 00 FF FF FF FF 64 00 00 00
                     697: ID 22, Mummy.MMP 28, layer 1, (0, 0), no hint, cursor 100
           0x05A24C  1D 00 00 00 64 00 74 FD FF FF 9F 00 00 00
                     698: ID 29, layer 100, -652 PItorch, cursor 159
           0x05A25A  07 00 07 00 00 00 00 00 00 00 0E 00 CC 00 00 00 00 00 00 00
                     699: item 7 not held; sequence 204
           0x05A14E  0E 00 1D 00 00 00 00 00 00 00 0E 00 16 00 00 00 00 00 00 00
                     691: op 14 29; op 14 22
```

### Daphne disappears

701: nothing in hand and a click on the torch, sequence 186 (689). Flag 78
← 1; op 14 on the torch; op 16, the music stops; film `Mummy_01.MMF` 11 (146
frames, 12,118 ms); op 15; op 9 to scene 16, now the hall without her.

- **They won't leave without her.** 673: nothing in hand and the exit to 15,
  188: Scooby and Velma each say a line, and the room stays. With an item in
  hand 673 doesn't hold, but the inventory state's exit (`0x43F600`) then
  gives the wrong item's line.
- **Flag 78** is set by 689 alone, and cleared by 709 alone, the chase's (17).

```
           0x05A272  00 00 00 00 00 00 00 00 00 00 03 00 1D 00 00 00 00 00 00 00
                     0E 00 BA 00 00 00 00 00 00 00
                     701: context 0 is 0; a click on 29; sequence 186
           0x05A036  1F 00 4E 00 00 00 00 00 00 00 20 00 01 00 00 00 00 00 00 00
                     0E 00 1D 00 00 00 00 00 00 00 10 00 00 00 00 00 00 00 00 00
                     04 00 0B 00 E8 03 00 00 00 00 0F 00 00 00 00 00 00 00 00 00
                     09 00 10 00 00 00 00 00 00 00
                     689: flag 78 = 1; op 14 29; op 16; film Mummy_01.MMF 11;
                     op 15; op 9, scene 16
           0x059CE2  00 00 00 00 00 00 00 00 00 00 04 00 0F 00 00 00 00 00 00 00
                     0E 00 BC 00 00 00 00 00 00 00
                     673: context 0 is 0; an exit to 15; sequence 188
```

### Its flags

| Flag | Set by | Read by |
|---|---|---|
| 26, 27 | an arrival from 17, [the chase](#the-chase), from 15 | the same, for the first time (704) |
| 29, 30 | the exit to 20, to 18, with Daphne | the same (703) |
| 31, 32 | the exit to 20, to 18, without her | the same (676) |
| 78 | 689, the torch; cleared by 709, the chase | the cases of 16, 18 and 20, and 20's constructor |

### The ways in and out of the Pyramid Interior

The Pyramid Entrance's doorway (15), the Servants Chamber (18), the King's
Chamber (20) and the chase (17) lead here, and the engine builds all four.
The right door goes to [the King's Chamber](#the-kings-chamber-and-the-chase).
From the chase, flag 78 is clear again, so the hall is the one with Daphne:
194 (flag 26) the first time. The ushabti is gone by then, so the hall is dark
and the torch hidden.

## The King's Chamber and the chase

Scenes 20 and 17 of *Jinx*, mapped for WP-174: the room behind the Pyramid
Interior's right door, where Helmut wants the jade ushabti, and the chase
under it, which gives Daphne back. Observed (code, files) unless it says
otherwise.

### Which chamber

Case `0x402C88`, scene 20, asks for flag 78 (`0x430E40`): clear, the
application's `0x24`; set, its `0x28`. Both go to `0x44E020`, a class of its
own. Case `0x402B3A`, scene 17, asks nothing: `0x20`, to `0x44DF40`, a
`GenericScene`'s constructor.

```
Mummy.mms  0x01180F  36 FD FF FF 05 FD FF FF 16 FD FF FF
                     application 0x20: -714 thePyramidChaseScene
                     application 0x24: -763 theKingsChamberSceneDaphneNotLost
                     application 0x28: -746 theKingsChamberSceneDaphneLost
           0x05A42E  37 FD FF FF   714: -713 theChaseCommonInfo
           0x05BC72  17 FD FF FF   746: -745 KingsChamberDaphneLostCommonInfo
           0x05BF24  06 FD FF FF   763: -762 KingsChamberDaphneNotLostCommonInfo
```

### The three rooms

| What | Chamber, with Daphne (762) | Chamber, without her (745) | The chase (713) |
|---|---|---|---|
| Background | `Mummy.MMP` 18 `BKGD_KingsChamber.PICT` | the same | `Mummy.MMP` 14 `BKGD_ChaseStill.PICT` |
| Music | `Mummy.MMA` 1147 `InnerChambers`, the Pyramid Interior's | the same | `Mummy.MMA` 1141 |
| Avatars | 748: Scooby (1) at (160, 232), layer 701; Shaggy (4) (160, 175), 501; Velma (5) (327, 225), 601 | 718: the same, with no lines, and Helmut (6) (450, 180), 401, with seven | none |
| Clickables | 759: ID 0 `KCclickBrick`, labels 2 to 4; ID 1 `KCclickWeb`, 2 and 3; layer 801 | 742: the same | none |
| Pictures | 760: ID 8, the sarcophagus, `Mummy.MMP` 19, layer 301, (182, 166) | 743: 8, and ID 9, the sarcophagus moved, `Mummy.MMP` 576, layer 100, (100, 142) | none |
| Exits | 747: 16 | 717: 16, 17 | 707: 16, the whole screen |
| Entrances | 755: from 16, 78 and 79 | 733: from 16, 84 | 710: from 20, 205 |
| First-time entrances (tag 21) | 761: 16, flag 17 | 744: 16, flag 16 | none |
| Exit sequences | 756: to 16, 82 and 83 | 734: to 16, 92 to 94; to 17, 97 | 711: to 16, 206 |
| Sets (tag 23) | 757 (6), 444 (2 timeouts) | 735 (14) | 712 (2) |
| Idle timer | lines 403; sequences 758 (80, 81) and 439 (378, 379) | no lines; sequences 741: 88, 89, then 90 and 91 four times | none |
| Wrong item | 398: Velma, Shaggy, Scooby | 397: the same three, other lines | none |
| Logic | none | 740 (736 to 739) | none |

All three have the same toolbar (387). None has a first arrival (tag 6), a
chance (tag 7), a startup pool (tag 20) or a first timeout's line (tag 16).
Fred isn't in either chamber.

| From, to | Region | Hint | Plays |
|---|---|---|---|
| 20 to 16, the floor in front | (20, 380)–(640, 480) | `HD.MMA` 444 | with Daphne one of 82 and 83; without her one of 92 to 94 |
| 20 to 17, the hole in the floor | (192, 213)–(424, 321) | 428 | 97 |
| 17 to 16, the whole still | (0, 0)–(640, 480) | 444 | 206 |

- **With Daphne**, from 16 the first time, 78 (751): film `Mummy_01.MMF` 4,
  with the music on; then 79 (752), two lines.
- **Without her**, from 16 the first time, 84 (723): op 16, film 3, op 15,
  and flag 73 ← 1: Helmut is a [suspect met](#the-board). Later the pool
  answers first ([below](#helmut-and-the-ushabti)).
- **The sarcophagus covers the hole.** Picture 8, at layer 301, is opaque over
  the whole of the exit to 17, at layer 201, so until it is hidden a click
  there is a click on picture 8, which no statement wants.

```
           0x05B598  10 00 00 00 14 00 7C 01 80 02 E0 01 C9 00 BC 01 10 27 97 00 00 00
                     717: scene 16, (20, 380)-(640, 480), layer 201, hint HD.MMA 444, cursor 151
           0x05B5AE  11 00 00 00 C0 00 D5 00 A8 01 41 01 C9 00 AC 01 10 27 99 00 00 00
                     717: scene 17, (192, 213)-(424, 321), layer 201, hint HD.MMA 428, cursor 153
           0x05B5EE  8F FF FF FF C2 01 B4 00 91 01 1A FF FF FF
                     718: -113 helmutAAvatar at (450, 180), layer 401, -230 helmutAvatarDialog
           0x05BB9A  00 00 00 00 21 03 03 00 35 FD FF FF 01 00 00 00 21 03 02 00 34 FD FF FF
                     742: ID 0, layer 801, 3 click labels, -715 KCclickBrick;
                     ID 1, layer 801, 2 click labels, -716 KCclickWeb
           0x05BBB2  08 00 00 00 13 00 00 00 2D 01 B6 00 A6 00 FF FF FF FF 64 00 00 00
                     743: ID 8, Mummy.MMP 19, layer 301, (182, 166), no hint, cursor 100
           0x05BBC8  09 00 00 00 40 02 00 00 64 00 64 00 8E 00 FF FF FF FF 64 00 00 00
                     743: ID 9, Mummy.MMP 576, layer 100, (100, 142), no hint, cursor 100
           0x05BB72  58 00 00 00 59 00 00 00 5A 00 00 00 5B 00 00 00 5A 00 00 00
                     741: 88, 89, 90, 91, 90, and five more
           0x05BBDE  10 00 00 00 10 00 00 00   744: from 16, flag 16
           0x05BE7C  10 00 00 00 11 00 00 00   761: from 16, flag 17
           0x05BCF2  04 00 04 00 E8 03 00 00 00 00 21 00 00 00 00 00 00 00 00 00
                     751: film Mummy_01.MMF 4; op 33
           0x05B714  10 00 00 00 00 00 00 00 00 00 04 00 03 00 E8 03 00 00 00 00
                     0F 00 00 00 00 00 00 00 00 00 1F 00 49 00 00 00 00 00 00 00
                     20 00 01 00 00 00 00 00 00 00
                     723: op 16; film Mummy_01.MMF 3; op 15; flag 73 = 1
```

### The King's Chamber's own rules

`0x44E020` is [`GenericScene`'s constructor](#genericscene-4-bytes) with one
block added. Its vtable, `0x479534`, is `GenericScene`'s in all 20 slots, and
its normal state's, `0x4794EC`, in all 17, so a click, a snack or an item does
there what it does in any room. Before the arrival:

| At | What |
|---|---|
| `0x44E0AB` | flag 78. Clear, Daphne isn't lost: to `0x44E203` |
| `0x44E0C9` | flag 12. Clear, Helmut hasn't the ushabti: to `0x44E203` |
| `0x44E0E2` | picture 8 (`0x437CD0`) hidden (`0x4117D0` with 0), so 9 and the hole show |
| `0x44E0F3` | of the avatars (`+0x7C`), the first whose ID (`+0x20`) is 6, Helmut, removed (`0x407680`): destroyed, and the list closed up |
| `0x44E125` | every entry of tag 17's list (`+0x124`) past the second taken out (`0x458320`): 88 and 89 are left, the two in which Helmut says nothing |
| `0x44E14A` | flag 13. Set: to `0x44E1EA`, the arrival (`0x437230`) |
| `0x44E163` | flag 13 ← 1 (`0x430E00`), and a sequence state (`0x43EF30`) with `0x60`, 96, then the normal state. **The constructor returns here**, so no pool, entrance or startup is asked |
| `0x44E203` | flag 78 again. Set: picture 9 hidden (`0x44E217`). Then the arrival |

So the chamber has four states: with Daphne; Helmut there; film 6, once; and
Helmut gone.

- **Flag 13 is the constructor's alone.** No sequence, statement or first-time
  set names it, and of the calls to `0x430E00` and `0x430E40` only
  `0x44E170` and `0x44E155` have 13 pushed just before them.
- **Asked for and not there.** `0x437CD0` gives 0 for a still picture the room
  lacks, and `0x4117D0` reads through it with no check, so the game would
  crash. The engine warns and goes on.

### Helmut and the ushabti

Helmut answers a click with his seven lines, in turn: `Helmut_A` has labels 1,
2 and 6 to 8, no fidget. For the ushabti, 736: an item in hand, item 7, used on avatar 6: sequence 95 (730). It takes item 7;
flag 73 ← 1; [the next clue](#how-a-clue-is-given); flags 12 and 14 ← 1; film
`Mummy_01.MMF` 5; and op 9 to scene 10, [Suspects and
Clues](#suspects-and-clues). Its done button goes back to scene 20, where the
constructor plays 96 (731): op 16, film 6, op 15.

- **The music plays on** under film 5: 730 has no op 16, and op 4
  (`0x440F30`) starts and stops none. It plays on in Suspects and Clues too.
- **The ushabti on anyone else**, or any other item, is [the wrong
  item](#the-inventory-state): tag 12's next line, and it is kept.

On every later arrival the pool comes before the entrance. Its statements
don't ask the scene before, so 85 or 86 plays on the way back from Suspects
and Clues or the Diary as well as from 16:

| Statement | Flags 16, 12, 14 | Sequence |
|---|---|---|
| 737 | 1, 0, 0: Helmut hasn't it | 85 (724): Velma's label 67, Shaggy and Scooby each a line |
| 738 | 1, 1, 1: he has | 86 (725): Velma's label 67 and a line |
| 739 | 1, 1, 0 | 87 (726): flag 14 ← 0, op 16, film 6, op 15 |

**739 can't hold in play.** Flag 12 is set by 730 alone, which sets 14 too,
and flag 14 is cleared by 726 alone, which only 739 plays. By its name, 739
was the way back from Suspects and Clues; the constructor's 96 does its work.

```
           0x05B9F0  00 00 01 00 00 00 00 00 00 00 01 00 07 00 00 00 00 00 00 00
                     02 00 06 00 00 00 00 00 00 00 0E 00 5F 00 00 00 00 00 00 00
                     736: context 0 is 1; item 7; avatar 6; sequence 95
           0x05B8C2  08 00 07 00 00 00 00 00 00 00 1F 00 49 00 00 00 00 00 00 00
                     20 00 01 00 00 00 00 00 00 00 0B 00 00 00 00 00 00 00 00 00
                     1F 00 0C 00 00 00 00 00 00 00 20 00 01 00 00 00 00 00 00 00
                     1F 00 0E 00 00 00 00 00 00 00 20 00 01 00 00 00 00 00 00 00
                     04 00 05 00 E8 03 00 00 00 00 09 00 0A 00 00 00 00 00 00 00
                     730: item 7 taken; flag 73 = 1; the next clue; flag 12 = 1;
                     flag 14 = 1; film Mummy_01.MMF 5; op 9, scene 10
           0x05B926  10 00 00 00 00 00 00 00 00 00 04 00 06 00 E8 03 00 00 00 00
                     0F 00 00 00 00 00 00 00 00 00
                     731: op 16; film Mummy_01.MMF 6; op 15
           0x05BA18  00 00 03 00 00 00 00 00 00 00 08 00 00 00 00 00 00 00 00 00
                     0A 00 10 00 00 00 00 00 00 00 0C 00 01 00 00 00 00 00 00 00
                     737: context 0 is 3; flag 16 == 1; then flag 12 == 0,
                     flag 14 == 0, and at 0x05BA7C sequence 85 (0E 00 55 00 ...)
           0x05BAF4  739: the same, but flag 12 == 1, flag 14 == 0 (0x05BB3A:
                     08 00 00 ... 0A 00 0E 00 ... 0C 00 00 00 ...), sequence 87
           0x05B7DC  1F 00 0E 00 00 00 00 00 00 00 20 00 00 00 00 00 00 00 00 00
                     726: flag 14 = 0; then as 731
```

### The chase

The hole, 97 (732): op 16, film `Mummy_01.MMF` 2, then scene 17. Its entrance,
205 (708): film 0, 48,140 ms, and op 7, item 0, the scarab's left half. No
other sequence gives item 0. The room's own music plays from its first frame,
under the film.

- **The toolbar opens** over the still as the half comes in, as for any item
  given while it is shut ([op 7](#the-ops)), and stays open.
- **The still waits.** With no avatars [the idle tick](#the-idle-timer) does
  nothing. An item used on it finds no pool and no tag 12: `0x437FD0` returns
  at once with no lines, so nothing is said, and the item goes back.
- **A click anywhere** outside the toolbar, 206 (709): flag 78 ← 0, film 1,
  14,539 ms, then scene 16, [with Daphne in
  it](#the-ways-in-and-out-of-the-pyramid-interior).

Daphne can't be lost twice: 730 took the ushabti, and without it the torch is
hidden.

```
           0x05B944  10 00 00 00 00 00 00 00 00 00 04 00 02 00 E8 03 00 00 00 00
                     732: op 16; film Mummy_01.MMF 2
           0x05A380  10 00 00 00 00 00 00 00 80 02 E0 01 64 00 BC 01 10 27 9C 00 00 00
                     707: scene 16, (0, 0)-(640, 480), layer 100, hint HD.MMA 444, cursor 156
           0x05A396  04 00 00 00 E8 03 00 00 00 00 07 00 00 00 00 00 00 00 00 00
                     708: film Mummy_01.MMF 0; op 7, item 0
           0x05A3AA  1F 00 4E 00 00 00 00 00 00 00 20 00 00 00 00 00 00 00 00 00
                     04 00 01 00 E8 03 00 00 00 00
                     709: flag 78 = 0; film Mummy_01.MMF 1
           0x05A3C8  14 00 00 00 CD 00 00 00   710: from 20, 205
           0x05A3D0  10 00 00 00 CE 00 00 00   711: to 16, 206
           0x05A3E8  00 00 0E 00 00 00 00 00 00 00 01 00 75 04 00 00 00 00 00 00
                     713: background Mummy.MMP 14; music Mummy.MMA 1141
```

### The two scenes' flags

| Flag | Set by | Read by |
|---|---|---|
| 12 | 730: Helmut has the ushabti | 737 to 739; the constructor, `0x44E0D4` |
| 13 | the constructor, `0x44E170`: film 6 has played | the constructor, `0x44E155` |
| 14 | 730; cleared by 726, which can't play | 737 to 739 |
| 16 | the first arrival from 16 without Daphne (744) | the same; 737 to 739 |
| 17 | the first arrival from 16 with her (761) | the same |
| 26 | the first arrival in 16 from the chase (704) | the same |
| 73 | 723 and 730: Helmut met | [Suspects and Clues](#the-board), `0x45D6ED` |
| 78 | 689, [the torch](#daphne-disappears); cleared by 709 | the cases of 16, 18 and 20; the constructor, `0x44E0BC` and `0x44E20E` |

### The ways in and out of the King's Chamber

The Pyramid Interior (16) leads to the chamber, and the chamber to 16 and to
the chase (17), which goes on to 16. Suspects and Clues goes back to whichever
chamber opened it, and the Diary too. Neither chamber has an entrance from
them: with Daphne nothing plays, and without her 96, 85 or 86, [as
above](#helmut-and-the-ushabti).

## The mystery

`0x4013E0`, called by the Level scene's click with the level L (0 Spooky,
1 Spookier, 2 Spooktacular) in slot 3. Observed (code). It writes slots
7–18 and 20 of the game state, which the save holds.

1. **Left out.** Slots 16 and 17 = 3 and 4 at L 0, 4 and 5 at L 1, 5 and 5
   at L 2.
2. **Slot 15.** A deck of 4: draw; if the card is slot 16 or 17, draw again;
   if that one is too, draw once more.
3. **The culprit.** A generator is seeded. `0x445730` reads `Culprit` from
   `[Preferences]` in `Scooby.ini` (path from `0x445690`), default
   `INVALID`. If `0x445760` finds it in the table at `0x4A2128`
   (`SUSPECT_HELMUT`, `SUSPECT_STARRY`, `SUSPECT_ISHMAEL`, `SUSPECT_JOSEPH`,
   `SUSPECT_TURNBUCKLES`, as 0–4), that is the culprit. The comparison is
   `CompareStringA` with no flags, so it has case. Otherwise the culprit is
   a draw from 0 to 4. Slot 7 = the culprit, slot 8 = 5.
4. **The clues.** Each `ClueList` record's clue, if its rule allows L,
   goes to the culprit's list (its suspect is the culprit) or to the
   others' (any suspect but 5). The suspect-5 clue is the final clue,
   whatever its rule. Allowed: rule 0, or rule 1 at L 0, or rule 2 at
   L 1 or 2.
5. **Red herrings.** A deck of 5: L 0 draws one position, L 1 and 2 two.
6. **Dealing.** A deck over each list. Positions 0–4: a herring position
   takes the others' next card, the rest the culprit's.
7. **The slots.** 9–13 = the five clues' IDs, 14 = 8, 18 and 20 = L + 2.

So at Spooky the player has four of the culprit's clues and one red
herring; at Spookier and Spooktacular, three and two.

**The generator** (`0x42B800` seeds, `0x42B950(lo, hi)` draws).
Park–Miller, *y* = 16,807 *y* mod (2³¹ − 1) by Schrage's method, with a
32-entry shuffle table. Seeding: a negative seed gets 2³¹ − 1 added, 0
becomes 1; 8 steps, then 33 more filling the table from `+0x84` down to
`+4`, then `+0x84` = `+4`. A draw: *j* = `+0x84` / 2²⁶; `+0x84` = table[*j*];
one step; table[*j*] = the step's value. The result is `+0x84` mod (hi −
lo + 1) + lo. Observed (code).

**A deck** (`0x42BA60(n)`, `0x42BAB0` draws). The first draw fills 0 to
n − 1 (`0x42BB80`) and shuffles (`0x42BB00`). A draw past the end shuffles
again, without putting the cards back in order. The shuffle seeds a new
generator and swaps each card *k* with card `draw(0, n − 1)`; if the deck
was drawn from before and its first card is the last one drawn, it swaps
the first and the last. A deck of 0 cards draws past its end for ever.
Observed (code).

**The seeds.** The game seeds each generator from the clock (`0x405EB0`:
`timeGetTime()` since the first call, plus 1,000). They are taken in this
order: the slot-15 deck's shuffle, the culprit's generator (taken even when
the setting names the culprit), the herring deck's shuffle, then the
culprit's deck and the others' deck at their first draws, and again at any
later shuffle. Five in all when no deck runs out. The engine takes each
seed from its `RandomSource` (D1), so a self-test run with `random_seed`
draws the same mysteries; the probe's `-Mystery` replays a mystery from
its logged seeds. The `Culprit` setting is the ScummVM key `culprit` (D2).

### `Animation` (10-byte steps)

A list of steps, then the object's name as a string. Read by the player
`0x405F10`, whose header reader is `0x406570`, and run by the runner
`0x4066B0` (vtable `0x4746F0`). Each step is a u16 op, then 8 bytes the op
reads either as four s16s (`0x419D40`, at offset 2) or as one u32
(`0x419C50`, offset 2). Observed (code).

**The header.** Steps 0–3 are ops 0, 1, 2 and 3 in every animation on hand
(Observed, files).

- Op 1's first value is the number of sprites. Sprite *i* is created at
  layer *i* + 1, hidden (`0x406900` → `0x425210`, then `0x424A40(0)`).
  Observed (code).
- Op 2's first value is the number of sound channels (`0x41C8A0` each).
  Observed (code).
- Ops 0 and 3 carry nothing in Jinx or Activity Challenge. 31 op-3 records
  in *Case File #1* do. Unknown.

**A frame** (`0x406CB0`, runner slot `+0x30`). Observed (code):

1. It clears the selected sprite and channel.
2. It runs the steps from the counter (`+0x20`) through `0x406DA0`, until
   the step at the counter is an op 5. The op 5 the frame starts at is the
   first step it runs.
3. It applies a repeat (`0x407470`).
4. It waits the frame's time. A time held at `0x7FFFFFFF` waits for ever.

Past the last step the runner stops (`0x406A30`) and calls `+0x50`
(`0x407320`).

**The ops** (`0x406DA0` jumps through the table at `0x4070CC` by op − 5,
with no bounds check). Observed (code):

| Op | Fields | Slot | Effect |
|---|---|---|---|
| 5 | label, time, after, count | `+0x38` `0x407100` | A frame. A time below 1 holds the frame (`0x7FFFFFFF`). If count ≠ 0 and no repeat is running, a repeat starts here: every *after* frames, back to this step, *count* times in all. A negative count repeats until channel −count − 1 is idle (`0x407470`). Label 0 is no label |
| 6 | sprite, layer, x, y | `+0x3C` `0x407150` | Select the sprite (`+0x24`) and move it to (`+0x70` + x, `+0x74` + y). Layer −1 hides it. Layer 0 or more shows it, at the player's layer (`+0x78`) plus this one |
| 7 | picture (u32) | `+0x40` `0x407210` | Set the selected sprite's picture, if it changed (`0x425000`) |
| 8 | channel, keep, flag, — | `+0x44` `0x407240` | Select the channel (`+0x28`) and keep the flag (`+0x2C`). The channel is stopped first (`0x41C410`), unless *keep* is set and it is idle |
| 9 | sound (u32) | `+0x48` `0x407290` | Play it on the selected channel with the flag (`0x41C9C0`) |
| 10 | key (u32) | `+0x4C` `0x4072E0` | Run the callback registered under the key (`+0x60` map, `0x40EF00`), if any, and set `+0x35`. It stays registered |
| 11 | label | `+0x58` `0x4073A0` | Go to the label. The counter isn't advanced |
| 12 | channel, label | `+0x5C` `0x4073B0` | Go to the label if the channel is idle |
| 13 | flag | `+0x54` `0x407380` | Set `+0x35` |
| 14 | — | `+0x60` `0x4073E0` | Nothing in this runner: the slot returns 0 |
| 15 | — | `+0x64` `0x4043F0` | Nothing: an empty function |

**Going to a label** (`0x406C00`) finds the first op 5 that carries it. A
label no frame has leaves the counter past the last step, so the animation
ends. −1 goes to the end. It clears any repeat. Observed (code).

**Labels.** 32767 is the last label of every animation on hand (Observed,
files). Each scene starts the labels it needs; `QUITscooby`'s are below.

**The time** is in milliseconds: Inferred. The runner's clock is a timer
object (`0x4235F0`), as for the cursors. It fits the Quit lines: at 67 a
frame, each line's sound has ended before its op 10.

| Line | Sound | Frames to op 10 at 67 |
|---|---|---|
| Yes | `HD.MMA` 397, 21,722 samples at 22,050 Hz: 0.99 s | 18: 1.21 s |
| No | `HD.MMA` 396, 39,936 samples: 1.81 s | 30: 2.01 s |

**`QUITscooby`** (object 1506, 159 steps, 2 sprites, 1 channel). Every
frame is 67, except the ones that hold.

| Label | Steps | Does |
|---|---|---|
| 1 | 4–9 | hides both sprites; four frames. No scene starts it |
| 2 | 10–18 | sprite 0 at (425, 284), layer +1, `QUITeyes_01` (`Mummy.MMP` 955), then holds |
| 145 | 19–27 | the same with `QUITeyes_03` (957) |
| 146 | 28–36 | the same with `QUITeyes_02` (956) |
| 147 | 37–84 | channel 0 plays `Quit_ButtonYes.AIF` (`HD.MMA` 397); sprite 0 shows `BKGD_QuitMask` (971) at (360, 256); sprite 1, layer +2, cycles `ScbLip01`–`07` (964–970) near (364, 275); op 10 key 0 at step 79, in the 18th frame |
| 148 | 85–155 | the same with `Quit_ButtonNo.AIF` (396); op 10 key 0 at step 155, in the 30th frame |
| 32767 | 156–158 | hides both |

After step 79 the steps run on into label 148's, but by then the scene has
changed.

**What the animations on hand use.** Observed (files), by the probe:

| Title | Animations | Op 5 | Op 6 | Op 7 | Op 8 | Op 9 | Op 10 | Op 11 | Ops 4, 12–15 |
|---|---|---|---|---|---|---|---|---|---|
| Jinx | 134 | 18,175 | 37,445 | 16,811 | 410 | 406 | 410 | 196 | 0 |
| Activity Challenge | 52 | 8,275 | 10,948 | 6,208 | 181 | 177 | 255 | 66 | 0 |
| *Case File #1* | 105 | 20,612 | 29,350 | 14,229 | 647 | 643 | 363 | 289 | 0 |

- Sprites: 1–87 in Jinx, 1–38 in Activity Challenge, 1–98 in *Case File #1*.
- Channels: 0–4, 0–3 and 0–3.
- No op 5 repeats in Jinx or Activity Challenge. *Case File #1* has 19,
  each "after 1, count −1": a frame repeated until channel 0 is idle.
- One jump goes to a label no frame has: Activity Challenge's `CFTelevator`
  (object 152), step 41, label 1. By `0x406C00` that ends the animation.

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
- **The animations** (WP-153). The probe checks every `Animation`'s steps,
  134 in *Jinx*, 52 in *Activity Challenge* and 105 in *Case File #1*, with
  0 faults. It writes `<archive>.animations.csv` with each one's steps,
  sprites, channels, labels and the MD5 of its steps as text. The engine
  (`engines/terraglyph/mmfw_anim.cpp`) logs one `animation` line for each
  at `resource` level 3. All 134 of *Jinx*'s lines equal the probe's
  CSV, and the comparison fails when one MD5 in the log is edited.
- **Two damaged copies** of `Mummy.mms`, each with one step of
  `QUITscooby` changed (step 12's op set to 16; step 12's picture set past
  `Mummy.MMP`'s last member), are each failed by the probe with the step
  named. The engine logs the same fault on its `animation` line, warns
  when the Quit scene loads (`animation QUITscooby, step 12: …; the step is
  skipped`) and runs the scene to its end without a crash.
- **The Quit scene's labels** were checked against a pass with labels 145
  and 146 swapped in the engine: the self-test logs two `quit scene: FAIL`
  lines and `2 failed`.
- **The Sound scene** (WP-154). The probe checks each `SoundScene`'s and
  `Slider`'s references, and that each groove is level and runs left to
  right, 4 of 4 objects in *Jinx* and in Activity Challenge with 0 faults.
  It writes `<archive>.sound.csv` with each object's fields as text. The
  engine logs one `slider` or `sound scene` line for each at `resource`
  level 3, its knob decoded. All 4 of *Jinx*'s lines equal the probe's
  CSV, and the comparison fails when one knob member in the log is edited.
- **Two damaged copies** of `Mummy.mms`, each with one change to
  `theMusicSlider` (the groove's ends swapped; the knob set to `Mummy.MMP`
  member 2,091, one past the last), are each failed by the probe with the
  fault named. The engine warns naming `theMusicSlider`, leaves it out,
  and runs the scene with the other two sliders to `self-test done`.
- **The volumes** were checked against a pass with the dialog and effects
  volumes swapped in the engine: the self-test logs `13 failed`.
- **The Sign In scene** (WP-155). The probe checks the references of each
  `SignInScene`, `Letter`, `TextDisplay` and `SelectableTextDisplay`, and
  that every letter a scene's map types has a button (but the space) and a
  picture in each of its fonts: 6 of 6 objects in *Jinx* and in Activity
  Challenge, 0 faults; *Case File #1* has none of the five types. It writes
  `<archive>.signin.csv`. The engine logs one `sign in` line for each at
  `resource` level 3, every letter's picture decoded. All 6 of *Jinx*'s
  lines equal the probe's CSV.
- **Two damaged copies** of `Mummy.mms`, each 2 bytes from the game's (a
  letter of `theSignInScrollFont` set to `Mummy.MMP` member 2,091, one past
  the last; `theSignInScrollWindowTextDisplays`' first row's font set to
  object 1494, `theSignInButtons`), are each failed by the probe and by the
  engine's `sign in` line with the object named. The engine warns, opens the
  scene without letter `a` or without the first row, and runs its pass to
  `self-test done`.
- **The letters** were checked against a pass with `b` and `c` swapped in
  the scene's map in the engine: the self-test logs `2 failed`, the typed
  name and the save's name against the pass's own table of IDs.
- **The Level scene** (WP-156). The probe checks the references of each
  `LevelScene`, `ClueList`, `ClueInformation`, `SuspectList` and
  `SuspectInformation`, and that every level leaves the culprit and the
  others enough clues: 37 of 37 objects in *Jinx*, 1 of 1 in Activity
  Challenge, 0 faults. It writes `<archive>.level.csv`. The engine logs one
  `level` line for each at `resource` level 3. All 37 of *Jinx*'s lines
  equal the probe's CSV.
- **The mysteries.** The self-test draws nine: one at each level by a click,
  then one with the culprit set to each suspect in turn and one in the
  wrong case. The pass checks each against the rules above, kept apart from
  the engine's mystery code, and reads each click's save back. The probe's
  `-Mystery` replays all nine from their logged seeds and gets the same
  line. The pass was checked against a build with the level rule reversed:
  it logs `2 failed`, naming the clue and its rule.
- **Two damaged copies** of `Mummy.mms` (Spooky's voice set to
  `Mummy.MMA` member 1,305, one past the last; `theClues`' first record set
  to object 1432, a `Picture`) are each failed by the probe and by the
  engine's `level` line with the object named. The engine warns: Spooky is
  silent, or the mystery draws from the other 28 clues. Both run the pass to
  `self-test done`.

- **The toolbar** (WP-159). The probe checks the 8 toolbar types, 78 of 78
  objects in *Jinx* and 39 of 39 in Activity Challenge, with 0 faults, and
  writes `<archive>.toolbar.csv`. The engine logs one `toolbar` line for
  each at `resource` level 3; all 78 of *Jinx*'s lines equal the probe's
  CSV, and its 977 `room` and 19 `clicks` lines equal `rooms.csv` and
  `clicks.csv` with the hints read as sounds.
- **Two damaged copies** of `Mummy.mms` (`statue`'s picture set to `HD.MMP`
  member 32,765 at offset 206,248; Fred's hint, `fredAAvatar`'s tag 7, set
  to `HD.MMA` member 1,000 at offset 198,327) are each failed by the probe
  with the object named, and by the engine's `toolbar` or `room` line. The
  engine warns naming the item or the hint, leaves the picture out or says
  nothing, and runs its pass to `self-test done`.
- **The snack state** was checked against a build that lets Fred eat: the
  pass logs `3 failed`.
- **Suspects and Clues** (WP-160). The probe checks each clue's three
  pictures, text and voice, each suspect's voice, and the
  `SuspectsAndCluesScene`: its references, that it has buttons 0 and 6 to 11
  and one for each suspect, that neither list of idle lines is empty, and an
  idle time above 0. 37 of 37 `level` objects and the one scene in *Jinx*
  pass, 0 faults; the other two titles have none of the scene. It writes
  `<archive>.suspects.csv`. The engine logs one `level` or `suspects` line
  for each at `resource` level 3, and all 38 equal the probe's CSVs.
- **The scene's scripted pass** runs the empty board, a clue from one of the
  game's own sequences, five clues with five suspects, and the final clue
  with an accusation, and reads the save back. With the suspects' flags read
  one off it logs `10 failed`.
- **Two damaged copies** of `Mummy.mms`, each 4 bytes changed
  (`alienKeyChainClue`'s picture at rest set to `Mummy.MMP` member 32,767 at
  offset 766,922; Helmut's voice set to `Mummy.MMA` member 1,438, which only
  `Mummy.MMP` has, at offset 766,522), are each failed by the probe with the
  object named. Before WP-160 it passed both. The engine's `level` lines fail
  the same two objects in each. Its scene warns naming the clue or the
  suspect, leaves the clue off the board or the suspect silent, and the pass
  runs on to `self-test done`.
- **The Diary** (WP-163). The probe checks each `DiaryScene`: its three
  references, buttons with IDs 0 and 1, one `AnimationInstance` whose
  animation passes, and pages whose labels that animation has. *Jinx*'s one
  passes, 0 faults; the other two titles have none. It writes
  `<archive>.diary.csv`, and the engine's `diary` line at `resource` level 3
  equals it.
- **The Diary's scripted pass** opens it from the toolbar after one of the
  game's own sequences gives it, turns five pages and one during a voice,
  clicks the book, the room and Escape, and reads the save back. With the
  page list held at its last page it logs `6 failed`.
- **Two damaged copies** of `Mummy.mms`, each 1 byte changed
  (`theDiaryScene`'s animation set to −1555, the pages, at offset
  `0xBDBDD`; page 3's label set to 15 at `0xBDBB9`), are each failed by the
  probe with the object named. Before WP-163 it passed both. The engine
  warns naming the object, builds no Diary or leaves the page out, and runs
  on to `self-test done`.
- **The Servants Chamber** (WP-167). The probe checks each `GenericScene`'s
  room and each op 17's and 18's ID: *Jinx*'s 28 and Activity Challenge's
  one pass, 0 faults, and the earlier CSVs are byte for byte as before. It
  writes `<archive>.generic.csv`, and the engine's 28 `generic scene` lines
  at `resource` level 3 equal it.
- **The Servants Chamber's scripted pass** opens scene 18 in both rooms,
  clicks the clickables, Daphne, the map with nothing, with charcoal and
  with the rubbing, the Diary and the exit, ticks the idle timer, opens the
  room again and reads the saves back. With op 17 adding nothing it logs
  `4 failed`.
- **Two damaged copies** of `Mummy.mms`, each one change
  (`theServantsChamberSequenceStartupPickedUpMapTimeouts`' first op 17 set
  to 245, which the room's sets haven't, at offset `0x05DA4B`;
  `theServantsChamberSceneWithDaphne`'s room set to 819, a
  `SceneAndGameState`, at `0x05E1CD`), are each failed by the probe with the
  object named. Before WP-167 it passed both. The engine fails the same
  object in its `room` or `generic scene` lines, warns naming the sequence
  or leaves the room unbuilt, and runs on to `self-test done`.
- **The Pyramid Entrance** (WP-171). The probe checks each statement's tag 4
  and each scene in the exit sets: *Jinx*, Activity Challenge and *Case File
  #1* pass, 0 faults, and the earlier CSVs are byte for byte as before.
- **The Pyramid Entrance's scripted pass** opens the doorway: the films at
  each level, a snack at a time to Scooby and Shaggy with the toolbar open
  until the last, and the ghost. With a snack there as in every other room
  it logs `20 failed`.
- **Two damaged copies** of `Mummy.mms`, each 1 byte changed (607's exit set
  to 17 at offset `0x0570EC`; 611's scene to 17 at `0x057188`), are each
  failed by the probe with the object named. Before WP-171 it passed both.
  The engine warns naming the object, and runs on to `self-test done`.
- **The Pyramid Interior** (WP-172). The probe checks each first-time
  entrance's scene, and the case for each op 9's and exit's: *Jinx*, Activity
  Challenge and *Case File #1* pass, 0 faults, and the earlier CSVs are byte
  for byte as before.
- **Two damaged copies** of `Mummy.mms`, each 1 byte changed (704's second
  scene to 14 at offset `0x05A2AC`; 689's op 9 to scene 52 at `0x05A074`),
  are each failed by the probe with the object named. Before WP-172 it passed
  both.
- **The King's Chamber and the chase** (WP-174). The probe checks each
  statement's tag 2, and what the chamber's constructor asks its room for by
  number: *Jinx*, Activity Challenge and *Case File #1* pass, 0 faults, and the
  earlier CSVs are byte for byte as before.
- **Two damaged copies** of `Mummy.mms`, each 1 byte changed (743's second
  picture to ID 7 at offset `0x05BBC8`; 736's avatar to 2, Fred, at
  `0x05BA06`), are each failed by the probe with the object named. Before
  WP-174 it passed both.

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

The Quit scene and its animation (WP-153):

```
Mummy.mms   0x0BC5B7  1D 00 00 00 FF FF FF FF 1D FA FF FF 1E FA FF FF 32 00 00 00
                      theQuitScene: background 29; none; -1507 theQuitButtons; -1506 QUITscooby; 50
            0x0BC583  00 00 00 00 C9 00 17 00 B5 00 C1 03 00 00 C2 03 00 00 C3 03 00 00 9F 00 00 00
                      Yes: ID 0; layer 201; at (23, 181); pictures 961, 962, 963; 0x9F
            0x0BBF42  00 00 00 00 00 00 00 00 00 00   QUITscooby step 0: op 0
            0x0BBF4C  01 00 02 00 00 00 00 00 00 00   step 1: op 1, 2 sprites
            0x0BBF56  02 00 01 00 00 00 00 00 00 00   step 2: op 2, 1 channel
            0x0BBF6A  05 00 01 00 43 00 00 00 00 00   step 4: a frame, label 1, time 67
            0x0BBFB0  06 00 00 00 01 00 A9 01 1C 01   step 11: sprite 0, layer +1, at (425, 284)
            0x0BBFBA  07 00 BB 03 00 00 00 00 00 00   step 12: picture Mummy.MMP 955
            0x0BC0BE  08 00 00 00 01 00 00 00 00 00   step 38: channel 0, keep
            0x0BC0C8  09 00 8D 01 10 27 00 00 00 00   step 39: sound HD.MMA (0x2710) 397
            0x0BC550  0A 00 00 00 00 00 00 00 00 00   step 155: key 0
            0x0BC55A  05 00 FF 7F 43 00 00 00 00 00   step 156: a frame, label 32767
Bonus.mms   0x003713  01 00 0B 00 00 00 00 00 00 00   Bonus_Daphne step 1: 11 sprites
            0x00371D  02 00 01 00 00 00 00 00 00 00   step 2: 1 channel
            0x003781  07 00 AD 01 00 00 00 00 00 00   step 12: picture BONUS.MMP 429
Museum.MMS  0x01A33A  02 00 02 00 00 00 00 00 00 00   ICtestCone step 2: 2 channels
            0x01A7AE  05 00 00 00 53 00 01 00 FF FF   step 116: a frame of 83, repeated every frame until channel 0 is idle
```

The Sound scene and its sliders (WP-154):

```
Mummy.mms  0x0BBF22  23 00 00 00 78 04 00 00 DB 04 00 00 F1 01 00 00 23 FA FF FF 22 FA FF FF 21 FA FF FF 20 FA FF FF
                     theSoundScene: background 35; Mummy.MMA 1144 (not read); effects 1243; dialog 497;
                     -1501 theSoundButtons; -1502, -1503, -1504 the music, dialog and effects sliders
           0x0BBEEC  C9 00 31 01 19 01 F9 01 19 01 2A 07 00 00 64 00 00 00
                     theMusicSlider: 201; (305, 281) to (505, 281); knob Mummy.MMP 1834; cursor 100
           0x0BBEFE  C9 00 31 01 A5 01 F9 01 A5 01 2A 07 00 00 64 00 00 00   theDialogSlider: y 421
           0x0BBF10  C9 00 31 01 5F 01 F9 01 5F 01 2A 07 00 00 64 00 00 00   theEffectsSlider: y 351
           0x0BBED2  00 00 00 00 C9 00 4B 02 04 00 AE 05 10 27 AD 05 10 27 AD 05 10 27 9D 00 00 00
                     theSoundButtons: ID 0; layer 201; at (587, 4); HD.MMP 1454, 1453, 1453; 0x9D
Bonus.mms  0x027377  39 01 00 00 3C 01 00 00 E5 00 00 00 BE 00 00 00 AE FE FF FF AD FE FF FF AC FE FF FF AB FE FF FF
                     theSoundScene: background 313; BONUS.MMA 316; effects 229; dialog 190; -338 = object 339 (base 2); 340, 341, 342
           0x027341  C9 00 75 00 E9 00 FA 00 E9 00 6D 09 00 00 64 00 00 00
                     theMusicSlider: 201; (117, 233) to (250, 233); knob BONUS.MMP 2413; cursor 100
           0x027327  00 00 00 00 C9 00 4B 02 04 00 01 05 00 00 00 05 00 00 00 05 00 00 6D 00 00 00
                     theSoundButtons: ID 0; at (587, 4); BONUS.MMP 1281, 1280, 1280; 0x6D
```

The Sign In scene and its objects (WP-155):

```
Mummy.mms  0x0BBE34  21 00 00 00 78 04 00 00 2A FA FF FF 28 FA FF FF 27 FA FF FF 29 FA FF FF 06 05 00 00
                     BE 03 00 00 BF 03 00 00 BD 03 00 00 C0 03 00 00 BC 03 00 00 C1 03 00 00 30 75 00 00
                     theSignInScene: background 33; music Mummy.MMA 1144; -1494 theSignInButtons;
                     -1496 the name; -1497 the list; -1495 the map; click 1286;
                     lines 958, 959, 957, 960, 956, 961; idle 30,000
           0x0BBDD2  C9 00 DB 00 6F 00 7C FE FF FF   theSignInTextDiplay: layer 201; at (219, 111); -388 the font
           0x0BBDDC  C9 00 BC 00 A9 00 7C FE FF FF 7B FE FF FF 60 06 00 00 AE 00 A8 00
                     row 0: layer 201; at (188, 169); fonts -388, -389; yellow Mummy.MMP 1632 at (174, 168)
           0x0BBCF4  61 61 06 00 00 00 62 62 07 00 00 00 63 63 08 00 00 00   theLetterMap: a 6, b 7, c 8
           0x032720  06 00 00 00 10 07 00 00 07 00 00 00 11 07 00 00         theSignInScrollFont: 6 Mummy.MMP 1808, 7 1809
Bonus.mms  0x0272EF  38 01 00 00 3C 01 00 00 B3 FE FF FF B1 FE FF FF B0 FE FF FF B2 FE FF FF DF 00 00 00
                     E2 00 00 00 E3 00 00 00 E1 00 00 00 E2 00 00 00 E0 00 00 00 E5 00 00 00 E0 2E 00 00
                     theSignInScene: background 312; music 316; objects 334, 336, 337, 335 (base 2);
                     click 223; lines 226, 227, 225, 226, 224, 229; idle 12,000
```

The Level scene, its clues and suspects (WP-156):

```
Mummy.mms  0x0BBEBA  14 00 00 00 78 04 00 00 F1 01 00 00 EF 01 00 00 F0 01 00 00 25 FA FF FF
                     theLevelScene: background 20; Mummy.MMA 1144 (not read); voices 497, 495, 496;
                     -1499 theLevelButtons
           0x0BB762  00 00 4B FA FF FF 00 00 00 00   theClues record 0: -1461 alienKeyChainClue
           0x0BB3C2  00 00 00 00 01 00 00 00 14 05 00 00 14 05 00 00 14 05 00 00 68 FA FF FF E4 00 00 00 00 00 00 00
                     alienKeyChainClue: ID 0; suspect 1; sounds 1300 (x3); -1432 alienKeyChainText; 228; rule 0
           0x0BB522  0B 00 00 00 04 00 00 00 1A 05 00 00 1A 05 00 00 1A 05 00 00 5D FA FF FF E7 00 00 00 00 00 00 00
                     hatFeatherClue: ID 11; suspect 4; sounds Mummy.MMA 1306, past the last
           0x0BB4C2  08 00 00 00 05 00 00 00 01 05 00 00 01 05 00 00 01 05 00 00 60 FA FF FF E1 01 10 27 00 00 00 00
                     finalTreasureClue: ID 8; suspect 5; sounds 1281; -1440; 0x271001E1; rule 0
           0x0BB232  00 00 00 00 01 00 00 00 A0 00 00 00   helmutSuspect: ID 0; 1; 160
Bonus.mms  0x026643  34 01 00 00 3C 01 00 00 BE 00 00 00 BC 00 00 00 BD 00 00 00 B8 FE FF FF
                     theLevelScene: background 308; BONUS.MMA 316; voices 190, 188, 189; -328 = object 329 (base 2)
```

The rooms (WP-157):

```
Mummy.mms  0x04C6F0  0D FE FF FF                       theGameCenterScene: -499 theGenterCommonInfo
           0x04C61E  00 00 10 00 00 00 00 00 00 00     tag 0: background Mummy.MMP 16
                     01 00 78 04 00 00 00 00 00 00     tag 1: music Mummy.MMA 1144
                     02 00 3B FE FF FF 00 00 00 00     tag 2: -453 theGameCenterExits
                     03 00 3A FE FF FF 00 00 00 00     tag 3: -454 theGameCenterAvatarInstances
           0x04B860  10 00 00 00 00 00 00 00 00 00     theGameCenterSequenceFirstArrival step 0: op 16
                     04 00 02 00 B8 0B 00 00 00 00     step 1: op 4, film 0x0BB80002, Mummy.MMF 2
           0x04B784  E3 FF FF FF 77 01 D2 00 91 01 20 FF FF FF
                     theGameCenterAvatarInstances 0: -29 daphneAAvatar at (375, 210), layer 401, -224 daphneAvatarDialog
           0x0304E1  00 00 03 00 00 00 00 00 00 00     daphneAAvatar tag 0: ID 3
                     01 00 FF FF FF FF 00 00 00 00     tag 1: -1 Daphne_A
                     02 00 02 00 00 00 00 00 00 00     tag 2: rest label 2
                     03 00 08 00 00 00 00 00 00 00     tag 3: mouth sprite 8
           0x0304BD  8E 00 10 27 02 02                 daphneALipsPicture1: HD.MMP 142; 2, 2
           0x04C36E  08 00 00 00 00 00 00 00 00 00     GCStartupIfHaveStatueLogic: compare ==
                     0A 00 57 00 00 00 00 00 00 00     flag 87
                     0C 00 01 00 00 00 00 00 00 00     the value 1
                     0E 00 31 00 00 00 00 00 00 00     sequence 49
           0x04C3B2  15 00 00 00 33 00 00 00           theGameCenterEntranceSequences 0: scene 21, sequence 51
           0x04C45A  15 00 00 00 09 00 00 00           theGameCenterFirstTimeEntranceSet 0: scene 21, flag 9
           0x04C664  04 00 16 FE FF FF 00 00 00 00     theGenterCommonInfo tag 4: -490 entrances (WP-158 from here)
                     05 00 13 FE FF FF 00 00 00 00     tag 5: -493 theGameCenterExitSequences
           0x04C6A0  0C 00 71 FE FF FF 00 00 00 00     tag 12: -399 theGangInvalidInventoryResponse
                     0E 00 6B FE FF FF 00 00 00 00     tag 14: -405 theGangOutsideGenericTimeoutStatements
                     0F 00 4B FE FF FF 00 00 00 00     tag 15: -437 theGangOutsideWithPyramidLineGenericTimeoutSequences
                     11 00 12 FE FF FF 00 00 00 00     tag 17: -494 theGameCenterTimeoutSequences
           0x04C6E6  16 00 14 FE FF FF 00 00 00 00     tag 22: -492 theGameCenterFirstTimeExitSet
           0x04C48A  15 00 00 00 41 00 00 00 15 00 00 00 42 00 00 00
                     theGameCenterExitSequences 0, 1: scene 21, sequences 65, 66
           0x04C5D6  02 00 00 00 C9 00 03 00 40 FE FF FF   theGameCenterClickables 0: ID 2, layer 201, 3 labels, -448 GCclickBeetle
           0x04C31E  00 00 02 00 00 00 00 00 00 00     theGameCenterSequenceClickJadeUshabti step 0: op 0, Fred (2)
                     01 00 0F 00 10 27 00 00 00 00     step 1: HD.MMA 15
                     21 00 00 00 00 00 00 00 00 00     step 2: op 33
                     07 00 07 00 00 00 00 00 00 00     step 3: op 7, item 7
                     0E 00 05 00 00 00 00 00 00 00     step 4: op 14, ID 5
                     0E 00 23 00 00 00 00 00 00 00     step 5: op 14, ID 35
                     1F 00 57 00 00 00 00 00 00 00     step 6: op 31, flag 87
                     20 00 01 00 00 00 00 00 00 00     step 7: op 32, 1
           0x0314A1  06 00 00 00 A0 00 10 27           fredAvatarDialog 0: 6, HD.MMA 160
           0x044287  02 00 00 00 8B 00 10 27           theGangOutsideGenericTimeoutStatements 0: Fred (2), HD.MMA 139
Bonus.mms  0x01F731  00 00 33 01 00 00 00 00 00 00     theCampfireCommonInfo tag 0: background 307
                     01 00 3C 01 00 00 00 00 00 00     tag 1: music 316
```
The toolbar (WP-159):

```
Mummy.mms  0x04C682  09 00 7D FE FF FF 00 00 00 00     theGenterCommonInfo tag 9: -387 theToolbarInfo
           0x032644  00 00 7F FE FF FF 00 00 00 00     theToolbarInfo tag 0: -385 toolbarInfo
                     01 00 99 FE FF FF 00 00 00 00     tag 1: -359 mainMenuPicture
                     02 00 98 FE FF FF 00 00 00 00     tag 2: -360 suspectsCluesPicture
                     03 00 95 FE FF FF 00 00 00 00     tag 3: -363 theSlots
                     04 00 97 FE FF FF 00 00 00 00     tag 4: -361 mysteryMachineInstance
                     05 00 96 FE FF FF 00 00 00 00     tag 5: -362 snackBoxInstance
                     06 00 7E FE FF FF 00 00 00 00     tag 6: -386 boxNumbers
                     07 00 23 00 2A 00 00 00 00 00     tag 7: (35, 42)
                     08 00 8C FE FF FF 00 00 00 00     tag 8: -372 theToolbarAvatarInstance
                     09 00 94 FE FF FF 00 00 00 00     tag 9: -364 diaryPicture
                     0A 00 8B FE FF FF 00 00 00 00     tag 10: -373 scarabLeftHalf, then 374 to 384
           0x0325CC  00 00 9A 01 80 02 E0 01 F8 FD FF FF 1E 00 00 00 0F 00 00 00
                     toolbarInfo: (0, 410)-(640, 480); shut at -520; 30 ms; 15 px
           0x032480  37 06 10 27 D7 00 05 00 C9 00       suspectsCluesPicture: HD.MMP 1591 at (215, 5), layer 201
           0x03248A  9A FE FF FF 12 02 08 00 C9 00       mysteryMachineInstance: -358 TOOLBAR_MM at (530, 8), layer 201
           0x032494  9B FE FF FF 96 00 02 00 C9 00       snackBoxInstance: -357 TOOLBAR_SS at (150, 2), layer 201
           0x03249E  02 06 10 27 03 06 10 27 DC 01 05 00 AE 01 05 00 7C 01 05 00 4A 01 05 00 C9 00 2D 01
                     theSlots: HD.MMP 1538, 1539; (476, 5), (430, 5), (380, 5), (330, 5); layers 201, 301
           0x0324BA  F5 05 10 27 18 01 05 00             diaryPicture: HD.MMP 1525 at (280, 5)
           0x03255E  8D FE FF FF 5A 00 00 00 C9 00 00 00 00 00
                     theToolbarAvatarInstance: -371 scrappyAvatar at (90, 0), layer 201, no Dialog
           0x0325A4  07 00 00 00 FD 05 10 27             statue: item 7, HD.MMP 1533
           0x0325E0  00 00 41 06 10 27 00 00 00 00     boxNumbers 0: HD.MMP 1601
                     00 00 38 06 10 27 00 00 00 00     1: HD.MMP 1592
           0x0D896F  81 F9 FF FF 05 00 00 00 0A 00 00 00 14 00 00 00 C1 03 00 00
                     theCommonApplicationData: -1663 the no-snack sounds; 5, 10, 20; Mummy.MMA 961
           0x0441C7  02 00 00 00 06 00 10 27 05 00 00 00 05 00 10 27 04 00 00 00 04 00 10 27 01 00 00 00 03 00 10 27
                     theGangInvalidInventoryResponse: Fred HD.MMA 6, Velma 5, Shaggy 4, Scooby 3
           0x04B742  15 00 00 00 00 00 A8 00 97 00 4A 01 64 00 B4 01 10 27 9C 00 00 00
                     theGameCenterExits 0: scene 21, (0, 168)-(151, 330), layer 100, hint HD.MMA 436, cursor 156
           0x0306B5  07 00 CC 01 10 27 00 00 00 00     fredAAvatar tag 7: hint HD.MMA 460
           0x0ACE15  17 00 00 00 3C 00 00 00 C9 00 80 00 DA 00 AF 01 10 27 9F 00 00 00
                     theDigSitePictureObjects 1: ID 23, Mummy.MMP 60, layer 201, (128, 218), hint HD.MMA 431, cursor 159
```

Suspects and Clues (WP-160):

```
Mummy.mms  0x0BB890  27 00 00 00 78 04 00 00 A4 02 00 00 A5 00 00 00 6F FA FF FF 2D FA FF FF 2C FA FF FF 30 75 00 00
                     theSuspectsAndCluesScene: Mummy.MMP 39; Mummy.MMA 1144, 676, 165; -1425 the buttons; -1491, -1492 the idle lines; 30,000 ms
           0x0BB196  06 00 00 00 C9 00 01 00 93 00 FF FF FF FF FF FF FF FF FF FF FF FF 9F 00 00 00
                     theSuspectAndCluesButtons 6: ID 6, layer 201, (1, 147), no pictures, cursor 159
           0x0BB232  00 00 00 00 01 00 00 00 A0 00 00 00
                     helmutSuspect: suspect 0, button 1, Mummy.MMA 160
           0x0BB3C2  00 00 00 00 01 00 00 00 14 05 00 00 14 05 00 00 14 05 00 00 68 FA FF FF E4 00 00 00 00 00 00 00
                     alienKeyChainClue: clue 0, suspect 1, Mummy.MMP 1300 three times, -1432 its text, Mummy.MMA 228, any level
           0x0B5280  1D 00 16 00 00 00 00 00 00 00     theSphinxRearSequenceEnterFromPDAGameGetClueClosed step 0: op 29, slot 22
                     1E 00 02 00 00 00 00 00 00 00     step 1: op 30, 2
                     1F 00 4A 00 00 00 00 00 00 00     step 2: op 31, flag 74
                     20 00 01 00 00 00 00 00 00 00     step 3: op 32, 1
                     0B 00 00 00 00 00 00 00 00 00     step 4: op 11
                     04 00 24 00 D0 07 00 00 00 00     step 5: op 4, Mummy_02.MMF 36
                     09 00 0A 00 00 00 00 00 00 00     step 6: op 9, scene 10
```

The Diary (WP-163):

```
Mummy.mms  0x0BDBD5  FF FF FF FF EF F9 FF FF EE F9 FF FF ED F9 FF FF
                     theDiaryScene: not read; -1553 the buttons; -1554 the animation; -1555 the pages
           0x0BDB65  00 00 00 00 00 00 00 00 00 00 FF FF FF FF FF FF FF FF FF FF FF FF 9A 00 00 00
                     theDiaryButtons 0: ID 0, layer 0, (0, 0), no pictures, cursor 154
           0x0BDB7F  01 00 00 00 2D 01 1A 02 3A 00 C5 07 00 00 C5 07 00 00 C5 07 00 00 9F 00 00 00
                     theDiaryButtons 1: ID 1, layer 301, (538, 58), Mummy.MMP 1989 three times, cursor 159
           0x0BDB99  F0 F9 FF FF 00 00 00 00 C9 00
                     theDiaryAnimation: -1552 TDdiary at (0, 0), layer 201
           0x0BDBA3  00 00 03 00 00 00 00 00 00 00     theDiaryPages 0: label 3
                     00 00 04 00 00 00 00 00 00 00     1: label 4 (and 5, 6, 7)
           0x0BCB81  05 00 03 00 53 00 00 00 00 00     TDdiary step 55: frame, label 3, 83 ms
                     06 00 00 00 01 00 2F 00 27 00     step 56: sprite 0, layer 1, (47, 39)
                     07 00 EA 07 00 00 00 00 00 00     step 57: Mummy.MMP 2026
           0x0BCD11  08 00 00 00 01 00 00 00 00 00     step 95: channel 0, keep 1
                     09 00 6E 04 00 00 00 00 00 00     step 96: Mummy.MMA 1134
                     05 00 00 00 53 00 00 00 00 00     step 97: frame, 83 ms
                     05 00 00 00 C0 5D 00 00 00 00     step 98: frame, 24,000 ms
                     05 00 00 00 53 00 00 00 00 00     step 99: frame, 83 ms
                     05 00 00 00 FF FF 00 00 00 00     step 100: frame, held
                     0A 00 00 00 00 00 00 00 00 00     step 101: op 10, key 0
           0x05D70B  0E 00 00 00 00 00 00 00 00 00     theServantsChamberSequenceYesDaphneDiarySelected step 0: op 14, ID 0
                     10 00 00 00 00 00 00 00 00 00     step 1: op 16
                     04 00 0D 00 E8 03 00 00 00 00     step 2: op 4, Mummy_01.MMF 13
                     0F 00 00 00 00 00 00 00 00 00     step 3: op 15
                     0C 00 00 00 00 00 00 00 00 00     step 4: op 12
```

The Servants Chamber's (WP-167) are in [its section](#the-servants-chamber),
the Town's (WP-168) in [its](#the-town) and in [the clickables'
chance](#the-clickables-chance), the Pizzeria's (WP-169) in
[its](#the-pizzeria), the Pyramid Center's and the Souvenir shop's
(WP-170) in [theirs](#the-pyramid-center-and-the-souvenir-shop), the
Pyramid Entrance's (WP-171) in [its](#the-pyramid-entrance), and the Pyramid
Interior's (WP-172) in [its](#the-pyramid-interior), and the King's Chamber's
and the chase's (WP-174) in [theirs](#the-kings-chamber-and-the-chase).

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
| `0x455A60` | `SceneQuit`'s constructor (WP-153) |
| `0x455920` | its click handler; `0x455E40`, `0x455E60`, `0x455E80` its enter and leave callbacks; `0x455DE0`, `0x455E10` the lines' end callbacks |
| `0x43AA10` | `SceneExitGame`'s constructor |
| `0x405F10`, `0x406570` | the animation player, its header |
| `0x4066B0` | the runner (vtable `0x4746F0`): `0x406CB0` a frame, `0x406DA0` a step, `0x406C00` going to a label, `0x407470` the repeat |
| `0x407100`–`0x4073E0` | the ops' handlers (table `0x4070CC`) |
| `0x406290` | registers a callback under a key |
| `0x45A840` | `SceneSoundMenu`'s constructor (WP-154) |
| `0x45A7E0` | its click handler; `0x45ADE0`, `0x45AE20`, `0x45AE70` the music, dialog and effects callbacks |
| `0x4352F0` | plays a sample on the scene's player at the dialog or effects volume |
| `0x433150` | `SliderMolecule`'s constructor: `0x4333E0` press, `0x433420` move, `0x433480` release, `0x4334C0` value, `0x433520` knob from a value, `0x4334A0` range |
| `0x430BE0`, `0x430E50`, `0x430E20` | the game state: its constructor, a slot's read, a slot's write |
| `0x44E870` | `SceneSignIn`'s constructor (WP-155) |
| `0x44F9D0`, `0x44F120` | its click handler and its key handler |
| `0x44E6E0` | edits the typed name |
| `0x44EE70` | Play: a player loaded or made |
| `0x44FD10` | the idle timer's prompt; `0x433670`, `0x4336A0` start and restart the timer |
| `0x44F480`, `0x44F860` | the player list, and its rows and arrows shown |
| `0x44FBD0`, `0x44FC60`, `0x44F810`, `0x44F840` | a row pressed once, twice; deselect; the selected player |
| `0x432100`, `0x432440` | `TextDisplay`: its constructor, its drawing |
| `0x432650` | a list row |
| `0x4311F0`, `0x401370`; `0x430F60`, `0x401300` | a player's save written; read back |
| `0x43CC70`, `0x43CF80`, `0x43CED0`, `0x43CE70` | a player made, loaded, saved, deleted |
| `0x43D420` | the players listed |
| `0x4117D0` | a button, picture or the blocker shown or hidden; `0x40A6E0` a button's (its region `0x410E30`, its picture `0x424A40`) |
| `0x44E330` | `SceneLevelChooser`'s constructor (WP-156) |
| `0x44E270` | its click handler; `0x44E600`, `0x44E610`, `0x44E620` its voices |
| `0x4013E0` | the mystery (the game state's `+0xC`, vtable `0x474384`) |
| `0x42B800`, `0x42B950` | the generator: seeded, a draw |
| `0x42BA60`, `0x42BAB0`, `0x42BB00`, `0x42BB80` | a deck: made, a draw, the shuffle, the refill |
| `0x445730`, `0x445760` | the `Culprit` setting read, and found in the table at `0x4A2128` |
| `0x405EB0` | the clock |
| `0x44DD50` | `SceneGameCenter`'s constructor (WP-157) |
| `0x4353C0` | the room base, `CommonInteractionScene` (vtable `0x47816C`); its tags by `0x436CE0` |
| `0x437230` | the arrival; `0x437AF0` the first-time set, `0x437BB0` the entrance by the scene before |
| `0x437550` | a logic statement's conditions; `0x437A08` the comparisons |
| `0x436D60` | the room's destructor: the mark set (`0x430F30`); `0x430F50` reads it |
| `0x440490` | the sequence player; `0x440120` starts one, silently or not |
| `0x437A20` | an avatar by ID |
| `0x42E980` | `Avatar`'s constructor (tags by `0x42EE3C`); `0x42F270`, `0x42F470` its two classes |
| `0x441340`, `0x4414C0` | the avatar's animation with its channels added, and its talking part |
| `0x42EEE0` → `0x4416C0` | talks: label 6, the sound on the voice channel, a `LipsThread` |
| `0x441A10`, `0x441B00`, `0x4418A0` | plays a label, after the rest label; a line's end; key 0, to rest with no stop (WP-173) |
| `0x42F620`, `0x42F690`, `0x42F810` | `ScoobyCharacter`'s line and label, kept; its key 1, which plays them (WP-173) |
| `0x441B90`, `0x441C70` | `LipsThread`: made, its tick |
| `0x4116D0` | a sound's lip-sync byte at a place |
| `0x43CB90`, `0x43CC30`, `0x43CC50` | the room's music: started, started again, stopped |
| `0x43BD60` | a click's functor to the room's state (WP-158); thunks `0x40DE80`, `0x42FAA0`, `0x43C2A0`, `0x43C2D0`, `0x43C2C0` |
| `0x43E370`, `0x43E3C0` | the normal state entered, left |
| `0x44DCB0`, `0x43E3F0`, `0x43E280` | an exit: the Game Center's, the base's, the Scooby Snack lines |
| `0x437AC0` | an exit's sequence from the exit set |
| `0x43E5B0`, `0x42FBF0` | an avatar's click, and its answer |
| `0x42F0D0`, `0x42F190` | an avatar's next line, its next fidget |
| `0x43E6B0`, `0x431CF0`, `0x43CFE0` | a clickable's click, its next label, the stage's chance |
| `0x44DD30`, `0x43ECB0`, `0x437C40` | a picture's or animation's click, tag 18's sequences |
| `0x437510` | the logic pool's sequence for a context, or −1 |
| `0x43EF30`, `0x43EF90`, `0x43F060` | the sequence state, entered, its end |
| `0x43FBD0`, `0x43FC20` | the leave state, entered |
| `0x42FB40`, `0x42FF30` | the idle timer, its tick; `0x42FE50`, `0x42FEA0`, `0x42FEC0` start, stop, reset |
| `0x42B8D0` | the generator's raw draw |
| `0x401EC0`, `0x430E60` | op 7: an item given, and joined to the items |
| `0x437F30` | ops 13 and 14: a picture or animation shown or hidden |
| `0x444EF0`, `0x4443E0` | the toolbar's molecule (WP-159), its child scene (tags by `0x444AAC`) |
| `0x442F00`, `0x443100`, `0x442490`, `0x442AD0`, `0x442D20`, `0x443F60` | the toolbar's buttons built: the pictures, the slots, the snack box, the Mystery Machine, Scrappy, the Diary; `0x4454E0` keeps a button's ID |
| `0x445260`, `0x445270`, `0x4452F0` | the toolbar: open?, opened, shut |
| `0x423D70`, `0x444BF0` | the slide started, its tick (vtable `0x478AA0`) |
| `0x401D20` | the refresh; `0x443E50` a slot; `0x442940`, `0x442910` the snack box's count shown, hidden; `0x4428E0` its key 0, the box back; `0x444380` the Diary |
| `0x404020`, `0x43E820` | a toolbar click in the normal state (cases by `0x43EC04`) |
| `0x434370`, `0x43CAC0`, `0x43CB00` | the cursor by the stage's mode; help's mode; an item's |
| `0x43EE20` | an item picked up |
| `0x43F5D0`, `0x43F600`, `0x43F700`, `0x43F7E0`, `0x43F8C0` | the inventory state: left, an exit, an avatar, a picture or animation, the wrong item |
| `0x437FD0` | tag 12's next line |
| `0x43F9C0`, `0x43FA70`, `0x438120`, `0x438260` | the snack state, an avatar's snack, its label 199, the snack taken |
| `0x43F0D0`, `0x43F120`, `0x43F2A0`, `0x43F440` | the help state: an exit's, an avatar's, a picture's hint |
| `0x43FF70`, `0x43FF90`, `0x453E40`, `0x437CD0` | an exit's, an avatar's, a picture's hint; a still picture by ID |
| `0x43FFA0` → `0x440000` | Scrappy says a line |
| `0x4020C0`, `0x402270`, `0x402140` | ops 8, 10 and 12 |
| `0x435140` | the stage's sound, then the main menu |
| `0x45D520`, `0x45E550` | `SceneSuspectsAndClues`' constructor (WP-160), its destructor |
| `0x45D2C0`, `0x45D4C0` | its click (groups by `0x45D4B0`), its idle line |
| `0x432010` | a button given three pictures |
| `0x45E690`, `0x45E800` | the new clue clicked after the arrival line; a suspect's or clue's voice |
| `0x45E920`, `0x45EBD0` | a clue's text shown, hidden |
| `0x43FEC0`, `0x43C110`, `0x43FD10` | the arrival line's state entered; its end; the normal state entered |
| `0x4507B0` | a button's click passed to the scene's state |
| `0x43CDF0` | the player cleared and the save deleted, at an accusation |
| `0x438230`, `0x401A60` | op 11: the next clue |
| `0x449E70`, `0x44A0A0` | `DiaryScene`'s constructor (WP-163), its destructor |
| `0x40DF00`, `0x40E280`, `0x40E2B0`, `0x412CF0` | the Diary's picture cache, its free entry, the stage's surface copied in, a picture of it |
| `0x449C50`, `0x449E60` → `0x406530` | the page player built; its key 0, which holds the animation |
| `0x4064F0`, `0x423DB0`, `0x423D70` | a label played from its start: the runner stopped, its sprites hidden and its channels stopped, sent to the label, started |
| `0x449BC0`, `0x44A690` | the Diary's click; the list's place back to its start |
| `0x44A190`, `0x437130` | the Diary's key (Escape, code 5); the base's |
| `0x40D450` | the stage's dispatcher: what is under the mouse |
| `0x424420`, `0x4103E0`, `0x424B10` | a view's find; its sprites asked by layer; a sprite's answer |
| `0x412A00`, `0x412A40` | the answer: a region (kind 0); a sprite with none (kind 1) |
| `0x4251C0`, `0x4251D0` | the hit threshold: the global at `0x4CD15C` (the stage sets `0xFE`); one sprite's `+0x18` |
| `0x433150`, `0x441230` | the slider's constructor; the knob's mouse region (WP-164) |
| `0x450FB0`, `0x451220` | `MiniComputerGameScene`'s part with the one sprite that hits anywhere in its picture (WP-164) |
| `0x424B00`, `0x424E80`, `0x4470D0`, `0x40A2D0` | sprite hit tests: never; a rectangle; never (`NeverOnPictureVisual`); a film's frame (WP-165) |
| `0x424F60`, `0x40A3E0` | an `MM2DBoxVisual` made; the film player with its visual (WP-165) |
| `0x406440` | an animation's region put into each of its sprites (WP-165) |
| `0x4316F0`, `0x431AE0`, `0x42F270`, `0x42FAC0` | `ExitMolecule`, `Clickable` and `Character` built; an avatar's region (WP-165) |
| `0x45B0C0`, `0x4463D0`, `0x446A60` | the Rosetta stone, the boat puzzle's fish and buckets: sprites with no region in scenes not built (WP-165) |
| `0x44DF40`, `0x455870` | `GenericScene`'s constructor (WP-167, vtable `0x479490`), its destructor |
| `0x402BA3`, `0x430E40` | scene 18's case; flag 78 read |
| `0x438320`, `0x438420`, `0x438490` | ops 17, 18 and 19: the room's idle sequences added to, taken from, emptied |
| `0x403D30`, `0x402984` | the application's scene switch; scene 21's case, the Town (WP-168) |
| `0x440740`, `0x437D20` | op 6; the room's animation object by ID (WP-168) |
| `0x4064C0`, `0x423D70`, `0x423E00` | an animation to a label: its vtable `+0x20`, then its timer started, or set for now (WP-168) |
| `0x43E6B0`, `0x43CFE0` | a clickable's click; the stage's chance for the level (WP-168) |
| `0x402480`, `0x43C650` | the stage's constructors: the application's `0xC0` passed in; its chances read from it (WP-168) |
| `0x402D69`, `0x430EF0` | scene 24's case, the Pizzeria; whether the player holds an item (WP-169) |
| `0x4557A0`, `0x44E020`, `0x44AC20`, `0x45D1A0` | the constructors of scenes 15, 20, 31 and 33, each a class of its own (WP-169) |
| `0x4558C0`, `0x45D260` | a snack eaten in scene 15, and in 33 (WP-169) |
| `0x453E90`, `0x454ED0` | the bottle game's constructor; its state `SequenceDone` entered: slot 21 ← 1 (WP-169) |
| `0x455F20`, `0x457CC0`, `0x457E70` | the Redemption Game's constructor; its states `GetPrize` entered, and `BreakDown`: flag 85 ← 1 (WP-169) |
| `0x44BC40`, `0x44D240`, `0x44D450` | the Food Fight's constructor; a snack added (WP-169) |
| `0x402AD1`, `0x403A67` | scene 14's case, the Pyramid Center; scene 13's, the Souvenir shop, by flag 86 (WP-170) |
| `0x403B5A` | scene 15's case, the Pyramid Entrance (WP-171) |
| `0x4029EC` | scene 16's case, the Pyramid Interior, by flag 78 (WP-172) |
| `0x431890` | a picture placed with its mouse region: its cursor, then its layer (WP-172) |
| `0x406170` | an animation shown, from label 1, or hidden: its runner stopped, its sprites hidden, its channels stopped (WP-172) |
| `0x424170`, `0x406A30` | the runner's callback: a frame, or the end of a stop (WP-172) |
| `0x402C88`, `0x402B3A` | scene 20's case, the King's Chamber, by flag 78; scene 17's, the chase (WP-174) |
| `0x407680`, `0x458320` | entries taken out of a list: of objects, each destroyed; of numbers (WP-174) |
| `0x440F30` | op 4: a film in place of the room (WP-174) |
| `0x410170`, `0x42B1A0` | a sprite added to a view, at the list's end (WP-172) |
| `0x4103E0`, `0x4103C0`, `0x42B3D0`, `0x42B400` | the sprites sorted before a draw: one layer less than another; the list's merge sort (WP-170) |

## Unknowns

- The block header's second u16, −1 in all three.
- The fields of every type but the ones above.
- What sequence ops 21–28 do in a room: none of the Game Center's, the
  Servants Chamber's, the Town's, the Pizzeria's, the Pyramid Center's, the
  Souvenir shop's, the Pyramid Entrance's, the Pyramid Interior's, the King's
  Chamber's or the chase's sequences uses them.
- What the game shows for an item the toolbar's data hasn't: op 7
  (`0x401EC0`) adds any number, and a slot (`0x443E50`) then reads its
  picture past the list at `+0x4C`, with no check. No sequence on hand has
  one; the engine warns, and gives or takes nothing (WP-169).
- What scenes 31 and 33 do that a `GenericScene` doesn't, but for a snack
  eaten in 33.
- What the game does with an op 6 whose ID the room hasn't: `0x437D20`
  returns 0 and the game calls through it. No sequence on hand does; the
  engine warns and does nothing.
- What the game does when tag 7 names a sequence the room's sets haven't:
  none on hand does. The engine warns and the click plays the clickable's
  label.
- Why `theTownCenterTimeoutStatements` (534) exists: no record points to
  it.
- Op 18 with an ID the list hasn't: `0x438420` copies from index −1,
  undefined. No sequence on hand has op 18; the engine warns and does
  nothing.
- A `LipsPicture`'s second byte and a `Dialog`'s first u32.
- `RawPictureList`'s u16 and last u32: the toolbar reads neither.
- The order in which the toolbar's pieces are drawn over the room: the
  engine draws its viewport above the room (Inferred), each piece by its
  own layer, clipped to the viewport.
- Whether a click in the viewport that misses every button reaches the
  room. The engine passes it on (Inferred).
- What Enter calls in the Sign In scene (`0x40DE80` calls a function bound
  at run time). The engine takes it as Play.
- `CharacterToLetterMap`'s byte 1, the same character in every record.
- Whether the Sign In music loops. The engine loops it.
- `SoundScene`'s offset 4, and `Slider`'s offset 0 (201 in every one): the
  code reads neither.
- The cursors' frame time's unit, and the animations' (milliseconds is
  Inferred for both).
- `QuitScene`'s offset 4, and the header's ops 0 and 3.
- Op 9's flag, and the extra calls `0x407290` makes on channel 0 when
  `+0x34` is set.
- How Activity Challenge and *Case File #1* split still cursors from
  animated ones.
- Whether a rollover voice stops the one before it: not traced. The engine
  plays one at a time.
- Whether the strings' script is ever set: it isn't in any file on hand.
- The lists' u16 and last u32, 0 in every `ClueList` and `SuspectList`.
- `SuspectsAndCluesScene`'s offset 4: the constructor doesn't read it.
- Whether Suspects and Clues shows a clue's text if the mouse is already
  over its button on arrival. The engine does (Inferred).
- `LevelScene`'s offset 4: the code doesn't read it.
- What the Level scene's blocker does beyond its layer (Inferred: it stops
  clicks). The engine takes no click after the first.
- `DiaryScene`'s offset 0, and `PageSetList`'s u16 at 0 and last 8 bytes:
  the code reads none of them.
- That the stage's `+0x4FC` holds the screen as last drawn (Inferred).
- What `TDdiary`'s labels 1, 2 and 8 to 14 were for.

## References

- [WP-151](../work-packets/WP-151-mmfw-scripts.md) and its
  [pre-flight](../reference/pre-flight-WP-151-2026-12-11.md), where the
  fields were traced.
- [WP-152](../work-packets/WP-152-jinx-input.md) and its
  [pre-flight](../reference/pre-flight-WP-152-2026-12-11.md): the cursors,
  the button and the menu's input.
- [WP-153](../work-packets/WP-153-jinx-quit.md) and its
  [pre-flight](../reference/pre-flight-WP-153-2026-12-12.md): the Quit
  scene and the animation steps.
- [WP-154](../work-packets/WP-154-jinx-sound.md) and its
  [pre-flight](../reference/pre-flight-WP-154-2026-12-12.md): the Sound
  scene and the slider.
- [WP-155](../work-packets/WP-155-jinx-signin.md) and its
  [pre-flight](../reference/pre-flight-WP-155-2026-12-12.md): the Sign In
  scene, its text and list, and a player's save.
- [WP-156](../work-packets/WP-156-jinx-level.md) and its
  [pre-flight](../reference/pre-flight-WP-156-2026-12-13.md): the Level
  scene, the clues and suspects, and the mystery.
- [WP-157](../work-packets/WP-157-jinx-gamecenter.md) and its
  [pre-flight](../reference/pre-flight-WP-157-2026-12-13.md): the rooms,
  the sequences, the avatars and the logic.
- [WP-159](../work-packets/WP-159-jinx-toolbar-inventory.md) and its
  [pre-flight](../reference/pre-flight-WP-159-2026-12-14.md): the toolbar,
  the inventory, snack and help states, and the hints.
- [WP-160](../work-packets/WP-160-jinx-suspects-clues.md) and its
  [pre-flight](../reference/pre-flight-WP-160-2026-12-15.md): the Suspects
  and Clues scene, and how a clue is given.
- [WP-161](../work-packets/WP-161-jinx-films.md) and its
  [pre-flight](../reference/pre-flight-WP-161-2026-12-15.md): ops 4 and 5,
  and Escape.
- [WP-163](../work-packets/WP-163-jinx-diary.md) and its
  [pre-flight](../reference/pre-flight-WP-163-2026-12-18.md): the Diary,
  and what is under the mouse.
- [`mmfw-container.md`](mmfw-container.md),
  [`mmfw-films.md`](mmfw-films.md),
  [`mmfw-pictures.md`](mmfw-pictures.md),
  [`mmfw-sounds.md`](mmfw-sounds.md).

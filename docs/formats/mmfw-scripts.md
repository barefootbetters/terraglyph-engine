---
layout: default
title: "Format Spec: MMFW Scripts"
---

# Format Spec: `MMFW` Scripts (`.mms`)

**Status:** Mapped (WP-151, 2026-12-11): the block, the members, the references, and five types' fields. Every one of the 3,241 objects on hand is read and checked. WP-152 (2026-12-11) adds the cursors (`CursorSet`, `Cursor`, `RawPicture`), the button's states and hit test, and what the main menu does with them. WP-153 (2026-12-12) adds `QuitScene` and `Animation`: every op of the step format, the Quit scene's callbacks, and the scene switch by number. WP-154 (2026-12-12) adds `SoundScene` and `Slider`: the drag, the value and its rounding, the Sound scene's callbacks and the game state's volumes. WP-155 (2026-12-12) adds `SignInScene`, `Letter`, `TextDisplay`, `SelectableTextDisplay` and `CharacterToLetterMap`: the Sign In scene, its text, its player list, and a player's save. WP-156 (2026-12-13) adds `LevelScene`, `ClueList`, `ClueInformation`, `SuspectList` and `SuspectInformation`: the Level scene, its click, and the new mystery with its generator and decks. WP-158 (2026-12-14) adds the room's states and clicks, its exits, the avatars' answers, the idle timer, ops 7, 10, 13 and 14, and `CharacterWithSound`. Open: one header value, and the fields of every other type.
**Engine generation:** **Gen 2** (Jinx 2001, Activity Challenge) traced in Jinx's `Scooby.exe`; **Gen 3** (*Case File #1* 2002) from its files only.
**Sample files:** `Mummy.mms`, `Bonus.mms` and `Museum.MMS` in the local, gitignored `tools/exes/{jinx,activity,casefile1}/`.
**Probe:** [`tools/Get-MmfwScript.ps1`](../../tools/Get-MmfwScript.ps1) reads every object, checks it and writes an MD5 for each, checks every animation's steps, checks the Sound, Sign In and Level scenes' objects, and replays a mystery from its seeds.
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
  | 8 | `0x403604` | `0x88` | `0x403E90` | `theMainMenuScene` (WP-153) |
  | 50 | `0x403C3A` | none | | `SceneExitGame`: the game ends (WP-153) |

  Scene 2 opens `0xB4` (`theTitleScene`).
- **`0xC8` is the clues**, a `ClueList` (`theClues`, object 1490), read by
  the mystery `0x4013E0` (WP-156). Observed (code).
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
- Then `+0x90` is set and the buttons are disabled (`0x4117D0`, a virtual
  call on each region, not traced further).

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
animated cursor 151 (`down45LCursor`, `0x43CB30`) and locks the buttons
(`0x4117D0(1)`), as in the Quit scene. Observed (code).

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
groove. Its region has three handlers. Observed (code):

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
| `0` | background picture, at layer 100 (`0x431890`) | picture | Observed (code) |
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
records (`0x401BA0`, `0x419DB0`). Observed (code). Nothing found reads
`SuspectList`.

- **`theClues`** (1490): 29 records, each a `ClueInformation`, in the order
  of their IDs (0–28).
- **`theSuspects`** (1431): 5 records, each a `SuspectInformation`.

### `ClueInformation` (32 bytes)

| Offset | Field | Read as | Evidence |
|---|---|---|---|
| `0` | the clue's ID, the value the mystery stores | u32 | Observed (code): `0x4013E0` |
| `4` | its suspect: 0–4, or 5 for the final clue | u32 | Observed (code) |
| `8`, `0xC`, `0x10` | a sound each; the same sound three times in every *Jinx* clue | sound | Inferred (files): not read by the mystery |
| `0x14` | its picture, a `Picture` (*`<clue>`*`Text`) | object | Inferred (files): not read by the mystery |
| `0x18` | 183–279 in 28 clues; `0x271001E1` in the final clue | u32 | Unknown: not read by the mystery |
| `0x1C` | the level rule: 0 any level, 1 Spooky only, 2 any but Spooky | u32 | Observed (code) |

- **The suspects** in *Jinx*: 0 Helmut, 1 Starry, 2 Ishmael, 3 Joseph and
  4 Turnbuckles, by the culprit table (`0x4A2128`). 5 is
  `finalTreasureClue`, the one clue no suspect owns.
- **The rules.** Two clues are Spooky only (`archaeBrushClue`,
  `photoClue`), two are not at Spooky (`invitationClue`, `sextantClue`),
  and the rest are at every level.
- **The sounds.** Seven clues' sounds are past `Mummy.MMA`'s last member
  (1,304): `hatFeatherClue`, `luggageTagClue`, `photoClue`,
  `starChartClue`, `topekaPhoneClue`, `tornTagClue` and `tShirtClue` name
  1,305–1,311. The other 22 name short click sounds (`archaeBrushClue`:
  1,282, `SIclickHead.aif`). The mystery doesn't read them, so the probe
  notes the seven rather than failing them, and leaves the sounds to the
  packet whose scene plays a clue.
- **Enough clues.** The culprit's clues allowed at each level, for
  suspects 0–4: Spooky 5, 5, 4, 6, 6 (4 needed); Spookier and Spooktacular
  5, 5, 5, 6, 5 (3 needed). Each level also leaves enough of the others'.

### `SuspectInformation` (12 bytes)

The suspect's ID (0–4), then two u32s: 1–5, and 156–164. Nothing found
reads them. Unknown.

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

### `CommonInteractionScene` (10-byte tagged records)

The room base, `CommonInteractionScene` (constructor `0x4353C0`, vtable
`0x47816C`). It writes its scene number to `+0x1F8` and to slot 2, then
reads each record by its tag (jump table `0x436CE0`). Observed (code),
unless the table says files.

| Tag | Handler | Value | What the room does with it | Evidence |
|---|---|---|---|---|
| 0 | `0x4355EE` | picture | the background, at layer 100 (`0x431890`) | code |
| 1 | `0x4356AF` | sound | the music: plays, looping, unless it already is (`0x43CB90`); −1 stops it | code |
| 2 | `0x435701` | `ExitMolecule` | the exits | code, files |
| 3 | `0x4358A3` | `AvatarInstance` | the gang: each one built (below), kept in `+0x7C` | code |
| 4 | `0x435B75` | `ExitSequenceSet` | the entrances, by the scene before (`+0x94`) | code |
| 5 | `0x435D4D` | `ExitSequenceSet` | the exits' sequences, by scene (`+0xAC`): [the exits](#the-exits) | code, files |
| 6 | `0x435E37` | number | the first arrival's sequence ID (`+0xC4`) | code |
| 7 | `0x436937` | number | a sequence ID (`+0xC8`) a clickable's click plays by chance: [the clicks](#the-states-and-the-clicks). In 3 rooms, not the Game Center | code |
| 8 | `0x435EA3` | `Clickable` | the clickables (`+0xD4`) | code, files |
| 9 | `0x436020` | `ToolbarScene` | the toolbar | files |
| 10 | `0x4360B1` | `PictureObject` | still pictures (`+0xE0`, count `+0xD8`), shown or hidden by ops 13 and 14 | code, files |
| 11 | `0x4362A8` | `AnimationObject` | animations (`+0xEC`, count `+0xE4`), the same | code, files |
| 12, 14, 16 | `0x436565`, `0x4365A9`, `0x436642` | `CharacterWithSound` | lines: 12's (`+0xF4`, with a random draw) the inventory's wrong-item replies, the toolbar packet's; 14's and 16's (`+0x100`, `+0x118`) [the idle timer's](#the-idle-timer) | code |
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
| 4 | film | plays a film (`0x440F30`) and waits (`+0x3A`) | 102 |
| 5 | `Animation` | plays it full screen (`0x439E30`) and waits (`+0x3B`) | 5 |
| 6, 3 | ID; label | an `AnimationObject` by ID (`0x437D20`) to a label (`0x4064C0`) | 3 |
| 7 | item | the scene's vtable `+0x38` (`0x401EC0`): nothing if the item is held (`0x430EF0`); items 1, 2 and 5 first pair with 0, 5 and 2 (vtable `+0x3C`; 2 and 5 become 6); the item joins the game state's items (`0x430E60`, the save's field 5); then the toolbar's animation | 10 |
| 8 | number | the scene's vtable `+0x3C` | 9 |
| 9 | scene | the application's vtable `+0x6C` | 41 |
| 10, 12 | 0 | the scene's vtable `+0x44` (`0x402270`, the toolbar), `+0x40` | 13, 2 |
| 11 | 0 | `0x438230` | 7 |
| 13, 14 | ID | shows, hides (`0x437F30` with 1, 0): the room's still picture with the ID (`+0xE0`), else its animation (`+0xEC`), set by `0x4117D0` if it differs; an ID in neither does nothing | 3, 42 |
| 15 | 0 | the room's music again, looping (`0x43CC30`) | 19 |
| 16 | 0 | the music stopped (`0x43CC50`) | 20 |
| 17, 18, 19 | number | `0x438320`, `0x438420`, `0x438490` | 13, 0, 8 |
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
| 2 | number | its rest label: gone to when it is built and before op 2's label (`0x4414C0`, `0x441A10`) |
| 3 | number | its mouth sprite, the animation's sprite the mouths are drawn on |
| 4 | number | the lip-sync tick, in ms |
| 5 | number | the channels added to its animation's (`0x441340` adds 5's + 1); the last is the voice channel, at the dialog volume (slot 5), the rest at the effects volume (slot 6) |
| 6 | `LipsPicture` | a mouth, in order; once for each |
| 7 | picture | Unknown: kept at `+0x38` |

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
| 6, 7 | the value is, or isn't, in the game state's list (`0x430EF0`) |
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
| `PictureObject` | ID (u32), picture, layer (u16), x, y (s16), a picture (−1 in every one on hand), cursor (u32) |
| `Clickable` | ID (u32), layer (u16), its click labels' count (u16, 3 in every one), `Animation` |
| `ExitMolecule` | scene (u32), rectangle (4 × s16), layer (u16), picture, cursor (u32) |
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
  (`0x440120`). The end (slot 3, `0x43F060`) and slot 12 (`0x43FE80`) set
  the state it holds (`+0x14`); a click sets that to the normal state
  (`0x43E180`). Its click slots 6, 7, 8 and 14 are `0x4043F0`, `RET 4`: **a
  click while a sequence plays does nothing.**
- **Leave** (`0x43FBD0`, vtable `0x47883C`, at `+0x1E4`): entering it
  (`0x43FC20`) asks the application for the scene in its `+0x14` (vtable
  `+0x6C`). The room's destructor then sets its mark.
- **Inventory** (`GameCenterInventoryState`, vtable `0x4793A0`): while an
  item is held. The toolbar packet's.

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
(`+0x140`, `0x42B950`), always. If tag 7 is set and the draw is under the
stage's chance for the level (`0x43CFE0`: the stage's `+0x13C` to `+0x13E`
by slot 3), tag 7's sequence plays. Otherwise, if its animation is held at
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

### The exits

`0x44DCB0`, the Game Center's. Observed (code).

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
  - The fidget count 0, the timeout count + 1.
- The next tick is set for now + 5,000 ms.

A tick's sequence plays through the sequence state, so the normal state
starts the timer again when it ends. A line doesn't change the state.

In the Game Center (five avatars: Daphne, Fred, Scooby, Shaggy, Velma, by
`theGameCenterAvatarInstances`), tag 14 is 405's 8 lines, tag 15 437's 10
sequences, tag 17 494's 155 to 157, and there is no tag 16. Every draw is
`0x42B950` on the room's generator ([the mystery's](#the-mystery));
what seeds the room's isn't traced.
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
  ID 2, which `theServantsChamberWithoutDaphneCommonInfo` (837) lacks.

It writes `<archive>.rooms.csv`: index, name, type and "*n* records, md5
…", the MD5 of the records as `-Name` prints them, joined by newlines.
`CharacterWithSound`, checked since WP-158, has rows of its own in
`<archive>.clicks.csv`, so the 17 types' rows stay as they were.

`-Idle <seed>,<ticks> -Name <room>` prints the idle timer's draws for a
room from a generator seeded with *seed*: each tick's fidget avatar, or its
timeout's line or sequence. It takes every avatar as free, as the engine's
pass leaves them; whether one is busy changes no draw.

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
| `0x4117D0` | a button enabled or disabled |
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
| `0x441A10` | plays a label, after the rest label |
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

## Unknowns

- The block header's second u16, −1 in all three.
- The fields of every type but the ones above.
- What sequence ops 6, 8, 9, 11, 12, 17–19 and 21–28 do in a room: none of
  the Game Center's sequences uses them.
- What calls the sequence state's slot 12 (`0x43FE80`).
- An `Avatar`'s tag 7 picture, a `LipsPicture`'s second byte, a
  `Dialog`'s first u32 and a `PictureObject`'s second picture.
- What Enter calls in the Sign In scene (`0x40DE80` calls a function bound
  at run time). The engine takes it as Play.
- `CharacterToLetterMap`'s byte 1, the same character in every record.
- Whether the Sign In music loops. The engine loops it.
- `SoundScene`'s offset 4, and `Slider`'s offset 0 (201 in every one): the
  code reads neither.
- The knob's mouse region (`0x441230`): whether it hits on the knob's
  opaque pixels or its whole picture. The engine uses the buttons' per-pixel
  test.
- The cursors' frame time's unit, and the animations' (milliseconds is
  Inferred for both).
- What disabling a button (`0x4117D0`) does to its picture. The engine
  leaves the pictures as they are and shows cursor 100; since WP-155 a
  disabled button under the mouse goes back to rest, and takes no input.
- `QuitScene`'s offset 4, and the header's ops 0 and 3.
- Op 9's flag, and the extra calls `0x407290` makes on channel 0 when
  `+0x34` is set.
- How Activity Challenge and *Case File #1* split still cursors from
  animated ones.
- Whether a rollover voice stops the one before it: not traced. The engine
  plays one at a time.
- Whether the strings' script is ever set: it isn't in any file on hand.
- `ClueInformation`'s offset `0x18`, and whether its sounds and picture are
  what a later scene shows: the mystery reads neither. Read as a resource,
  the final clue's `0x271001E1` is member 481 of archive `0x2710`.
- Which sound the seven clues past `Mummy.MMA`'s end should play.
- `SuspectInformation`'s two u32s, and the lists' u16 and last u32.
- `LevelScene`'s offset 4: the code doesn't read it.
- What the Level scene's blocker does beyond its layer (Inferred: it stops
  clicks). The engine takes no click after the first.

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
- [`mmfw-container.md`](mmfw-container.md),
  [`mmfw-pictures.md`](mmfw-pictures.md),
  [`mmfw-sounds.md`](mmfw-sounds.md).

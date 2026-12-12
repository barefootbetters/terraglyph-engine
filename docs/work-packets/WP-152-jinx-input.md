---
layout: default
title: "WP-152: Jinx's cursors and the main menu's input (Gen 2)"
---

# WP-152: *Jinx*'s cursors, and input on the main menu (Gen 2)

**Status:** ✅ Done (2026-12-12). D1–D3 [decided](#decisions) 2026-12-11. Pre-flight [READY](../reference/pre-flight-WP-152-2026-12-11.md) 2026-12-11. Fork [barefootbetters/scummvm#136](https://github.com/barefootbetters/scummvm/pull/136) merged (`ce74637244`), docs [barefootbetters/terraglyph-engine#426](https://github.com/barefootbetters/terraglyph-engine/pull/426) merged (`5bf8230`).
**Phase:** 3 (first Gen 2 input)
**Depends on:** WP-151 ✅ (the scripts, the main menu), WP-150 ✅ (sounds), WP-149 ✅ (pictures)
**Unblocks:** every Gen 2 scene with buttons: the Sign In, level, sound and quit scenes; the rooms' cursors
**Companion EC:** [EC-026](../execution-checklists/EC-026-jinx-input.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge and *Case File #1* through the probe only, as in WP-151.
**Estimated effort:** One session, about 5 hours (EC-026's time-boxes).

---

## Goal

*Jinx*'s main menu works as the game's does, up to the click. The game's
own cursor shows and follows the mouse, and turns into the animated open paw
over a button. A button lights up under the mouse and changes again when
pressed. The two scroll buttons say their names. A click is recognised as
the game recognises it, and logged with where it would go.

## Background

WP-151 builds the main menu from the scripts, without input. Jeff's check
of it (2026-12-11): "yes the Jinx's main menu looks correct, just missing the
mouse cursor". No Gen 2 launch has shown a pointer since WP-149: the Gen 2
code gives ScummVM no cursor, and *Jinx*'s are in a type WP-151 didn't map.

**What drafting found (2026-12-11).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless).

### The cursors

The application's constructor (`0x402480`) opens `theMummyApplication`'s
field `0xBC`, `theGameCursors`, and hands it to `0x43D240`.

- **`CursorSet`** (4 bytes a record): one object reference a record. Jinx's
  set has 61 records.
- **`Cursor`** (20 bytes), read by `0x43D240`:

  | Offset | Field | Evidence |
  |---|---|---|
  | `0` | the cursor's ID, the key it is kept under (`this + 0x12C`) | code |
  | `4` | the hotspot, x then y (`0x419D80` through `0x43E050`) | code |
  | `8` | frame time, read for animated cursors only (`0x43E080`): 0 for the still ones, 80 for the animated | code reads it; "milliseconds" is Inferred |
  | `0xC` | its pictures: an object reference to a `RawPicture` | code |
  | `0x10` | passed to the animated cursor; `FFFFFFFF` but for `helpCursor`, whose `0x271001F8` is `HD.MMA` member 504 | code reads it; a sound is Inferred |

- **Still or animated** is by ID: below `0x97` (151) a still cursor
  (`0x425600`), else an animated one (`0x445CB0`), whose frames are every
  record of the `RawPicture`.
- **`RawPicture`** (4 bytes a record): one picture resource a record. The
  cursors' are `HD.MMP` pictures, 32-bit with alpha (`GLBLcursorReArrow_0001`,
  `GLBLcursorRePawOpen_0001`–`0004`, …).

| Title | Cursors | Still | Animated |
|---|---|---|---|
| Jinx | 61 | 51 (IDs 100–150: the arrow, help, items, landmarks) | 10 (151–160: eight directions, the open paw, help) |
| Activity Challenge | 13 | 3, by frame time 0 | 10, frame time 80, IDs 103–112 |
| *Case File #1* | 16 | 3, by frame time 0 | 13, frame time 80 |

Activity Challenge numbers its animated cursors from 103, so its game must
split them another way. That is one more reason to keep it to the probe.

### The buttons

`ThreeStateButton`'s mouse region (`0x4345B0`, vtable `0x477FBC`) drives
three states through the button's `0x431FD0`, which shows picture slot
*n*:

| State | When | Picture |
|---|---|---|
| 0, at rest | the mouse leaves (`0x434790`) | offset 10 (`MMquit_0001`) |
| 1, under the mouse | the mouse is over it, no button down (`0x4346D0`) | offset 18 (`MMquit_0003`) |
| 2, pressed | the left button goes down on it, and while it is held | offset 14 (`MMquit_0002`) |

The click is the release while still over the button (`0x4346D0` calls the
sprite's hit test, `0x425040`). The hit test is per pixel: inside the
picture's rectangle, and on a pixel that is fully opaque (`0x412E70` gives
the pixel's transparency, and the threshold at `0x4CD15C` is 0). The button's last field is passed to
the region as its cursor ID: `0x9F` is 159, `pawOpenCursor`. Entering the
region runs its "enter" callback (`0x4346B0`).

So WP-151's names for the two other pictures were the wrong way round:
offset 14 is the pressed picture and 18 the one under the mouse. The format
page is corrected.

### The main menu

`SceneMainMenu`'s constructor (`0x450BB0`) sets the "enter" callback of
buttons 2 and 3 (`0x4389D0` → `0x43C590`) to `0x44E600` and `0x44E610`.
Each plays the scene's sound at `+0x80` or `+0x84` (`0x4352F0`):

- New Mystery says `MainMenu_NewMystery.AIF`;
- Sound says `MainMenu_Sound.AIF`.

Play and Quit say nothing. The background's region is given cursor ID 100,
`arrowCursor` (`0x450BB0` → `0x431890` → `0x434240`).

A click goes to `0x450AF0`, which switches on the button's ID:

| ID | Button | The game goes to |
|---|---|---|
| 0 | Play | the scene number the application keeps in its slot 2 (`0x430E50`), known only at run time |
| 1 | Quit | scene 4, `theQuitScene` (root `0x9C`) |
| 2 | New Mystery | scene 5, `theSignInScene` (root `0x94`) |
| 3 | Sound | scene 9, `theSoundScene` (root `0x90`) |

A scene number only marks the next scene (`0x402790` → `0x43CA30`). The
application's loop builds it from a 52-way switch (`0x402861`, table at
`0x403D30`), each case opening one root field
([pre-flight](../reference/pre-flight-WP-152-2026-12-11.md) F4). Then
`0x43CB30` sets the cursor to 151 and the buttons are disabled until the
next scene.

### The engine today

Gen 1 draws its cursor as a sprite of the room. Gen 2 has no event handling
beyond quit: `runGen2()`'s loop polls events and updates the screen.

## Scope

### In scope

**A. The format (docs repo).**

1. `docs/formats/mmfw-scripts.md`: `CursorSet`, `Cursor` and `RawPicture`
   mapped, each field with its evidence and address; `ThreeStateButton`'s
   states and its offsets 14 and 18 corrected; the cursor field settled from
   Inferred to code; the main menu's callbacks and click targets.
2. `tools/Get-MmfwScript.ps1`: the three types' fields with `-Name`, and
   their references checked: every cursor's pictures land on a picture of an
   archive on hand, in all three titles.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **The cursors.** Read `theGameCursors` per D2: each cursor's ID, hotspot,
   frame time and frames, decoded from the picture archives. A launch shows
   cursor 100 over the menu, and the one a button names while over it.
   Animated cursors cycle their frames.
4. **The buttons.** A mouse region for each `ThreeStateButton` record, with
   the game's three states, its per-pixel hit test and its click rule. The
   menu is redrawn when a state changes.
5. **The main menu's input.** The rollover sounds per D3. A click per D1,
   naming the scene by its root field (`theQuitScene`, `theSignInScene`,
   `theSoundScene`, or Play's slot).
6. **Checks.** At `resource` level 3, a line for each cursor (ID, name,
   hotspot, frames and the frames' MD5s). At `graphics` level 3, a scripted
   pass over the menu with no window: each button under the mouse, pressed
   and released, each step's composed menu MD5, the cursor in use and the
   click it gives.
7. **Console:** `mms_info` shows the three new types' fields, with
   references named.

### Out of scope

- The scenes a click leads to, and leaving the menu (D1).
- The keyboard path of the button region (`0x434900`, flags `0x80` and
  `2`), and the TV remote and Hotspot Magnet for Gen 2.
- The cursors' sound (`helpCursor`'s `0x10`), until a scene uses it.
- The animation steps.
- Activity Challenge and *Case File #1* in the engine.
- Any change to Gen 1 code paths.

## Decisions

Decided by Jeff on 2026-12-11 ("Yes, as recommended"), and logged in
[DECISIONS.md](../ai/DECISIONS.md).

- **D1. What a click does: (a).** The game's click rule, then a log line and
  a warning naming the scene the game would go to. The menu stays. The next
  scenes are their own packets, and ScummVM's own quit (Ctrl+Q, the global
  menu) still works. *Not taken:* (b) Quit ends the game, which skips the
  game's yes/no scene; (c) building the scenes behind the four buttons.
- **D2. How the cursor is drawn: (a), ScummVM's cursor.** `CursorMan` is
  given the game's 32-bit picture with its alpha and hotspot, and each frame
  in turn for an animated cursor. It moves at the system's rate and needs no
  redraw of the scene. *Not taken:* (b) a sprite on top of the scene, as
  Gen 1 and the game's own `MMPlanarVisualCursor` do.
- **D3. The rollover sounds: (a), played.** New Mystery and Sound say their
  names when the mouse enters them, as the game does. A launch is silent
  until the mouse moves. *Not taken:* (b) silent until the scenes behind the
  buttons exist.

## Dependencies

- Jinx's data and `Scooby.exe` in `tools/exes/jinx/` (gitignored, on hand).
- Ghidra (headless) for the pre-flight's traces.
- A fork worktree from `tools/New-ForkWorktree.ps1`, based on `33fc40c4e3`
  or later, and the MSYS2 UCRT64 toolchain.
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-scripts.md` maps `CursorSet`, `Cursor` and `RawPicture`, and the
   button's states, with an address for every field marked Observed (code)
   and hex from at least two archives.
2. `Get-MmfwScript.ps1` resolves every cursor's pictures in all three titles,
   0 failed: Jinx 61, Activity Challenge 13, *Case File #1* 16.
3. The engine's cursor lines equal the probe's for all 61 of Jinx's cursors,
   with the frames' MD5s equal to `Get-MmfwPicture.ps1`'s.
4. The scripted pass logs, for each of the four buttons: the state-1 and
   state-2 pictures the format page names, `pawOpenCursor` over it, cursor
   100 off it, and one click with the button's ID on release. It is shown to
   fail if a state's picture is swapped.
5. A cursor whose pictures don't decode, or a set that names no cursor 100,
   leaves the system cursor in place with a warning that names it, and no
   crash. Two damaged copies, both past byte 5,000.
6. Jeff, at a normal launch: the cursor shows and follows the mouse, the paw
   opens over the buttons, the buttons light up and press, the sounds play
   per D3 and the click does what D1 says.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing.
8. TerraGlyph-only build: 0 errors and 0 warnings in `engines/terraglyph/`.
   The fork diff stays inside `engines/terraglyph/`.
9. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. Jinx only gains lines.

## Deliverables

- Fork PR on `scooby-engine`: the cursors, the button regions, the menu's
  input, the checks and the console's new types.
- Docs PR: `mmfw-scripts.md` and the probe updated, this WP's Result,
  WORK_INDEX and EC-026.

## Notes

- **Generation discipline.** The cursor and button code is Jinx's. Activity
  Challenge's cursor IDs show its game splits still and animated cursors
  another way, so nothing here is assumed for it.
- **Copyright posture.** No picture or sound goes into either repo. The docs
  carry layouts, counts and the few names needed to explain them.
- **The self-test and the mouse.** The gate runs without a window. The
  scripted pass drives the regions directly, so it doesn't depend on the
  system's mouse.
- **Hand-off.** The scenes behind the buttons follow, starting with the one
  D1 leaves the clearest: Quit's yes/no scene, or Sound's.

## Result

Executed 2026-12-11 per [EC-026](../execution-checklists/EC-026-jinx-input.md),
whose step outcomes carry the full evidence. All nine criteria are
met: Jeff's look passed on 2026-12-12, and so did the fork PR's CI. Both
PRs are merged: fork [barefootbetters/scummvm#136](https://github.com/barefootbetters/scummvm/pull/136)
as `ce74637244`, docs [barefootbetters/terraglyph-engine#426](https://github.com/barefootbetters/terraglyph-engine/pull/426)
as `5bf8230`.

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Format page | Met | [mmfw-scripts](../formats/mmfw-scripts.md): `CursorSet`, `Cursor`, `RawPicture` (and *Case File #1*'s `PictureList`), the region's handlers, the hit test, the callbacks and the click targets, each with its address; hex from all three archives |
| 2 | Probe: 61, 13, 16 | Met | `Get-MmfwScript.ps1`: 61, 13 and 16 cursors, 0 faults; it fails on the bad-frame copy |
| 3 | Cursor lines equal the probe's | Met | 61 `cursor` lines and 91 frame MD5s equal the probes' CSVs; the compare fails on an edited log |
| 4 | The scripted pass | Met | 4 buttons, 4 clicks, 0 failed; each button's state-1 and state-2 pictures, `pawOpenCursor` over it, 100 off it, the click with its ID; the compare against the probe fails on all 8 pictures with offsets 14 and 18 swapped |
| 5 | Damaged copies | Met | no-arrow and bad-frame: each warns naming cursor 100, shows ScummVM's arrow, and runs, in the self-test and at a launch (SDL dummy driver) |
| 6 | Jeff at a normal launch | Met | Jeff, 2026-12-12: "All looked right." His log: the arrow, the paw over the buttons, both rollover voices, and clicks on Play and Quit, each warning with its scene while the menu stays |
| 7 | No direct file APIs | Met | the grep finds nothing |
| 8 | Build, scope | Met | 0 warnings in `engines/terraglyph/`; the diff is inside it |
| 9 | Gate | Met | Fork #136's `terraglyph-selftest` (run 48933576398), PASS against the base's baseline: Showdown 94 s and Phantom 79 s, 0 changed, 0 added; Jinx 20 s, 0 changed, 397 added. The local gate against `33fc40c4e3` gave the same counts |

**Found on the way.**

- *Case File #1* names its cursors' frame lists `PictureList`; the probe
  and the engine accept both names.
- The SDL surface renderer crashed on ScummVM's 8-bit arrow over the 32-bit
  screen. The fallback arrow is converted to 32-bit.
- `mms_info` at Jeff's launch (2026-12-12) shows `arrowCursor`,
  `pawOpenPictures` and `theGameCursors` with every reference named, and
  values equal to the probe's.
- The engine's `script check` doesn't count the cursors' picture fields, so
  WP-151's baseline line stays as it was; the cursor check covers them.

---
layout: default
title: "WP-154: Jinx's Sound scene and the sliders (Gen 2)"
---

# WP-154: *Jinx*'s Sound scene, and the sliders (Gen 2)

**Status:** 📝 Drafted (2026-12-12). D1 and D2 open for Jeff.
**Phase:** 3 (the second Gen 2 scene after the main menu)
**Depends on:** WP-153 ✅ (scenes by number, the button scene, sounds by channel), WP-152 ✅ (cursors and buttons), WP-151 ✅ (the scripts), WP-150 ✅ (sounds), WP-149 ✅ (pictures)
**Unblocks:** every Gen 2 scene that sets a volume; the in-game options, which use the same game state's volume slots
**Companion EC:** EC-028, written once D1 and D2 are decided
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge's copy of the scene is read by the probe only. *Case File #1*'s sound dialog is another type (`SMSliderMolecule`) and is out of scope.
**Estimated effort:** One session, about 5 hours.

---

## Goal

The main menu's Sound button opens *Jinx*'s Sound scene, and the scene works
as the game's does. Three sliders set the music, dialog and effects volumes,
each knob dragged along its groove. Letting go of the dialog or the effects
knob plays a sample at the new volume. The vase in the corner goes back to
the main menu.

## Background

WP-153 gave the Gen 2 loop scenes by number, with the Quit scene as scene 4.
The main menu's Sound button still only logs its target and warns. The
Sound scene is the next smallest of the menu's scenes. It brings in the
`Slider` type and the game's three volumes.

**What drafting found (2026-12-12).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless), and read from the files with `Get-MmfwScript.ps1`.

### The scene

Scene 9 (case `0x4038B3`) builds `SceneSoundMenu` (RTTI
`.?AVSceneSoundMenu@@`, `0x94` bytes) from root field `0x90`, `theSoundScene`
(object 1505, at `Mummy.mms` `0xBBF22`). Its constructor is `0x45A840`.
**`SoundScene`** is 32 bytes:

| Offset | Field | In *Jinx* | Evidence |
|---|---|---|---|
| `0` | background picture, given cursor 100 (`0x431890`) | `Mummy.MMP` 35, `BKGD_SoundOptions.PICT`, 640×480 | code |
| `4` | a sound: music, by analogy with `MainMenuScene` | `Mummy.MMA` 1144, `GameCenter.aif` (418 KB) | the constructor doesn't read it |
| `8` | the effects sample, kept at `+0x8C` | `Mummy.MMA` 1243, `RGbuttonHit.AIF` | code |
| `0xC` | the dialog sample, kept at `+0x90` | `Mummy.MMA` 497, `Level_Spooky.AIF` | code |
| `0x10` | the buttons, to the scene base (`0x438B30`) | `theSoundButtons` (1501), one `ThreeStateButton` | code |
| `0x14` | the music slider | `theMusicSlider` (1502) | code |
| `0x18` | the dialog slider | `theDialogSlider` (1503) | code |
| `0x1C` | the effects slider | `theEffectsSlider` (1504) | code |

The one button is the back vase: ID 0, layer 201, at (587, 4), cursor
`0x9D`, pictures `HD.MMP` 1454 at rest and 1453 pressed and under the mouse
(`GLBLbackBtn_Vase`, `GLBLbackBtnHL_Vase`).

### The slider

**`Slider`** is 18 bytes, read by `SliderMolecule`'s constructor
(`0x433150`, `0x5C` bytes):

| Offset | Field | Music, dialog, effects in *Jinx* | Evidence |
|---|---|---|---|
| `0` | u16: the layer, by analogy with the buttons | 201 | the constructor doesn't read it |
| `2` | the groove's left end, two s16s | (305, 281), (305, 421), (305, 351) | code (`0x419D80`, kept at `+0x34`) |
| `6` | the groove's right end | (505, 281), (505, 421), (505, 351) | code (kept at `+0x3C`) |
| `0xA` | the knob's picture | `Mummy.MMP` 1834, `SOscarabSlider.PICT`, 30×41 | code |
| `0xE` | the cursor over the knob | 100 | code |

The knob is a sprite at the left end plus its value's share of the groove.
Pressing it keeps the offset from the mouse (`0x4333E0`). Dragging moves it
by the mouse's x, held between the two ends at the groove's y (`0x433420`).
Releasing it runs the slider's release callback (`0x433480`). Dragging also
runs a move callback when one is given. The value is the knob's place
along the groove, scaled to the slider's range (`0x4334C0`). The scene sets
every range to 0–1024 (`0x4334A0`), and sets each knob from the game's
state (`0x433520`).

### What the scene does

- **The volumes** are slots 4 (music), 5 (dialog) and 6 (effects) of the
  game's state object (`0x430E50` reads, `0x430E20` writes). Its constructor
  (`0x430BE0`) starts them at 921, 1024 and 1024. The same object holds the
  player's progress, so the volumes are kept with the signed-in player.
- **Music** (`0x45ADE0`): writes slot 4 and sets the music player's volume
  (`0x43D820`, the application's `+0x198`) at once.
- **Dialog** (`0x45AE20`): writes slot 5, then plays the sample at `0xC`
  at the dialog volume (`0x4352F0`, kind 0, slot 5).
- **Effects** (`0x45AE70`): writes slot 6, then plays the sample at `8` at
  the effects volume (`0x4352F0`, kind 1, slot 6).
- **The vase** (click handler `0x45A7E0`): button 0 goes to scene 8, the
  main menu. Any click then shows the animated cursor 151 (`0x43CB30`) and
  locks the buttons, as in the Quit scene.

Which callback runs on a move and which on release is read from the
arguments' order to `0x433150`. That is Inferred until the pre-flight
traces it (F2 below): music on each move, dialog and effects on release.

**Activity Challenge** has the same four objects (340–343), with its own
pictures and the same field layout. Its music slider's groove is (117, 233)
to (250, 233).

### The engine today

`runGen2()` runs scenes 8 and 4 by number (WP-153). The Sound button's
click warns that `theSoundScene` isn't built, and the menu stays. Sounds
play through ScummVM's mixer at its own volumes, with no game volume in
between.

## Scope

### In scope

**A. The format (docs repo).**

1. `docs/formats/mmfw-scripts.md`: `SoundScene` and `Slider` mapped, each
   field with its evidence and address. `SliderMolecule`'s drag rule and
   value, `SceneSoundMenu`'s callbacks and click, and the game state's
   volume slots with their defaults. Hex from *Jinx* and Activity Challenge.
2. `tools/Get-MmfwScript.ps1`: `SoundScene` and `Slider` with `-Name`. Both
   titles' objects are checked: every reference lands, each groove is level
   and runs left to right, and each knob's picture decodes.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **The slider.** A knob sprite on its groove, dragged as the game's: press
   on the knob, move along the groove held between its ends, release. A
   value 0–1024 from the knob's place, and the knob set from a value.
4. **The Sound scene** as scene 9: the background, the vase and the three
   sliders, drawn by layer as the other scenes are. The vase goes back to
   scene 8. The volumes go where D1 says. Letting go of the dialog or
   effects knob plays its sample at the new volume. Music per D2.
5. **Checks.**
   - At `resource` level 3, one line per slider and one for the scene: its
     fields, references named, as the probe prints them.
   - At `graphics` level 3, a scripted pass of the Sound scene with no
     window: opened from the menu's Sound; each knob pressed, dragged past
     both ends and released, with its value and the knob's x at each step,
     the scene's MD5, the volume set and the sample played; then the vase,
     ending at scene 8.
6. **Console:** `mms_info` shows `SoundScene` and `Slider`.

### Out of scope

- Play and New Mystery. They keep WP-152's warning.
- Players and saving. With no signed-in player, the game state's volumes
  live for the session only, except as D1 says.
- The keyboard and the TV remote on the sliders.
- *Case File #1*'s `SMSliderMolecule`, and Activity Challenge in the engine.
- Any change to Gen 1 code paths, or to how ScummVM's own options dialog
  works.

## Decisions

Open for Jeff. Each lists the options and a recommendation.

- **D1. Where the three volumes go.**
  - **(a) ScummVM's own volumes** *(recommended)*. Music maps to
    `music_volume`, dialog to `speech_volume`, effects to `sfx_volume`,
    scaled 0–1024 to 0–256. The sliders start from ScummVM's values, and a
    slider writes its value to the game's settings and calls
    `syncSoundSettings()`. ScummVM's options dialog and the game's sliders
    then agree, and the values outlast a restart, as a player's would in
    the game. *Jinx*'s sounds are already played as music, speech or
    effects by type, so each slider reaches the right sounds.
  - **(b) The game's own volumes.** The engine keeps slots 4–6 (0–1024,
    starting at 921, 1024, 1024) and scales each sound by them, on top of
    ScummVM's mixer. Closer to the game's code, but the values are lost on
    quit until players exist, and two sets of volumes stack.
- **D2. The music field (`4`, `GameCenter.aif`).** *Jinx*'s main menu has no
  music, and the scene's constructor doesn't read field 4.
  - **(a) As the code does** *(recommended)*. The pre-flight traces whether
    anything plays field 4 when the scene opens. If something does, the
    engine plays it as the scene's music, looping, at the music volume. If
    nothing does, the engine plays no music, and the music slider sets the
    volume only.
  - **(b) Always play it** while the scene is open, so the music slider can
    be heard, whatever the code does.

## Dependencies

- *Jinx*'s data and `Scooby.exe` in `tools/exes/jinx/` (gitignored, on
  hand). Activity Challenge's scripts for the probe.
- Ghidra (headless), for the pre-flight's traces.
- A fork worktree from `tools/New-ForkWorktree.ps1`, based on `a07ca78e13`
  or later, and the MSYS2 UCRT64 toolchain.
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-scripts.md` maps `SoundScene` and `Slider`, the slider's drag rule
   and value, the scene's callbacks and click, and the volume slots, each
   with an address and hex from at least two archives.
2. `Get-MmfwScript.ps1` checks the Sound scene's objects in *Jinx* and
   Activity Challenge with 0 faults, and fails on two damaged copies.
3. The engine's scene and slider lines equal the probe's for *Jinx*.
4. The scripted pass logs each slider's values as its knob is pressed,
   dragged past both ends and released: 0 at the left end, 1024 at the
   right, the knob held between them. It shows the volume set per D1, each
   sample played at release, and the vase ending at scene 8. It is shown to
   fail if two sliders' volumes are swapped.
5. A damaged slider (a groove whose ends are swapped, or a knob picture
   that doesn't decode) warns and names it, and the scene still opens with
   no crash.
6. Jeff, at a normal launch:
   - the menu's Sound opens the Sound scene;
   - each knob drags along its groove and stops at its ends;
   - letting go of the dialog and effects knobs plays their samples, louder
     or softer;
   - the vase returns to the menu;
   - the volumes do what D1 says, including in ScummVM's options under (a).
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing.
8. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`. The fork diff stays inside `engines/terraglyph/`.
9. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged, and *Jinx* only gains lines.

## Deliverables

- Fork PR on `scooby-engine`: the slider, the Sound scene, the checks and
  the console's new types.
- Docs PR: `mmfw-scripts.md` and the probe updated, this WP's Result,
  WORK_INDEX and EC-028.

## Notes

- **For the pre-flight.**
  - F1: `SoundScene`'s fields, and whether field 4 or the slider's offset 0
    is read anywhere.
  - F2: which callback runs on a move and which on release.
  - F3: the value's rounding at the ends.
  - F4: what `0x4352F0`'s kind 0 and 1 mean for the mixer.
  - F5: the scene's MD5s at the pin.
  - F6: two damaged copies past byte 5,000.
- **Generation discipline.** The slider is written against *Jinx*'s code.
  Activity Challenge shares the type, but stays in the probe.
- **Copyright posture.** No picture or sound goes into either repo.
- **Hand-off.** Sign In (the menu's Play, through slot 2) is next: it adds
  text entry and the players that the volumes and the save step need.

---
layout: default
title: "WP-153: Jinx's Quit scene and the animation steps (Gen 2)"
---

# WP-153: *Jinx*'s Quit scene, and the animation steps (Gen 2)

**Status:** 📝 Drafted (2026-12-12). D1–D3 open.
**Phase:** 3 (first Gen 2 scene after the main menu)
**Depends on:** WP-152 ✅ (cursors, buttons, the menu's clicks), WP-151 ✅ (the scripts), WP-150 ✅ (sounds), WP-149 ✅ (pictures)
**Unblocks:** every Gen 2 scene with an animation (all 134 of *Jinx*'s use the same step format); the Sound and Sign In scenes, which use the same scene switch
**Companion EC:** EC-027 (written with the pre-flight, once D1–D3 are decided)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge and *Case File #1* through the probe only, as in WP-151 and WP-152.
**Estimated effort:** One session, about 6 hours.

---

## Goal

The main menu's Quit button opens *Jinx*'s Quit scene, and the scene works as
the game's does. Scooby sits between a Yes and a No button and looks toward
the one under the mouse. A click locks the buttons and Scooby says his line.
After No, the main menu comes back. After Yes, the game ends.

## Background

WP-152 gave the main menu its cursor and buttons. A click there is logged
with the scene it would open, and the menu stays. The Quit scene is the
smallest of those scenes, but it brings in the step format that every
animation in the game uses.

**What drafting found (2026-12-12).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless), and read from the files with `Get-MmfwScript.ps1`.

### The scene

Scene 4 (case `0x4038F8`) builds `SceneQuit` (RTTI `.?AVSceneQuit@@`,
vtable `0x479C9C`, `0x98` bytes) from root field `0x9C`, `theQuitScene`
(object 1508). Its constructor is `0x455A60`. **`QuitScene`** is 20 bytes:

| Offset | Field | In *Jinx* | Evidence |
|---|---|---|---|
| `0` | background picture, given cursor 100 (`0x431890`) | `Mummy.MMP` 29, `BKGD_Quit.PICT`, 640×480 | code |
| `4` | music, by analogy with `MainMenuScene` | none (`FFFFFFFF`) | the code doesn't read it |
| `8` | the buttons, to the scene base (`0x438B30`) | `theQuitButtons` (1507), two `ThreeStateButton`s | code |
| `0xC` | an `Animation`, run at layer 201 (`0x405F10`, `0x406250`) | `QUITscooby` (1506) | code |
| `0x10` | the scene Yes leads to, kept at `+0x94` | 50 | code |

The buttons, both at layer 201 with the open paw over them:

| ID | Button | At | Pictures (rest, pressed, under the mouse) |
|---|---|---|---|
| 0 | Yes | (23, 181) | `QUITyes_01`–`03`, `Mummy.MMP` 961–963 |
| 1 | No | (529, 182) | `QUITno_01`–`03`, `Mummy.MMP` 958–960 |

### What the scene does

The constructor starts the animation at **label 2** (`0x4064C0`) and sets
callbacks on the buttons:

| Event | Callback | Effect |
|---|---|---|
| enter Yes | `0x455E40` | label `0x92` (146) |
| enter No | `0x455E60` | label `0x91` (145) |
| leave either | `0x455E80` | label 2 |

Each one does nothing once a button has been clicked (the flag at `+0x90`).

The click handler is `0x455920`:

- **Yes:** label `0x93` (147), with an end callback on the animation
  (`0x406290`). The callback, `0x455DE0`, runs the application's `0x43CED0`,
  which saves the signed-in player if there is one. It then goes to the
  scene at `+0x94`, which is 50.
- **No:** label `0x94` (148), with end callback `0x455E10`. That goes to the
  application's previous scene number (`+0x188`, kept by `0x43CA30`), which
  is the main menu.

Either click sets `+0x90` and disables the buttons.

- **Scene 50** (case `0x403C3A`) is `SceneExitGame` (`0x43AA10`, RTTI
  `.?AVSceneExitGame@@`). It reads no script object and asks the application
  to end.
- **The main menu is scene 8** (case `0x403604`). It calls `0x403E90` and
  `0x450BB0`.

### The animation steps

An **`Animation`** is a list of 10-byte steps. Each step starts with a u16
op, and the object's name follows the records as a string. The player
(`0x405F10`) reads a header from ops 0–3 (`0x406570`): op 1 gives the
number of sprites and op 2 the number of sound channels. The runner,
`0x4066B0` (vtable `0x4746F0`), then runs one frame at a time. It executes
steps (`0x406DA0`) until the next op 5, then waits for that frame's time
(`0x406CB0`).

`0x406DA0` jumps through a table at `0x4070CC` for ops 5–15. Each handler
reads its fields with the script accessors and calls one slot of the
runner:

| Op | Reads | Runner slot | Reading |
|---|---|---|---|
| 5 | four values | `+0x38` (`0x407100`) | a frame: its label, its time, and a repeat count and target |
| 6 | four values | `+0x3C` (`0x407150`) | select a sprite and set its frame |
| 7 | a picture | `+0x40` (`0x407210`) | set the selected sprite's picture |
| 8 | four values | `+0x44` (`0x407240`) | select a sound channel |
| 9 | a sound | `+0x48` | play it on the channel |
| 10 | one s16 | `+0x4C` | (pre-flight) |
| 11 | one s16 | `+0x58` | a jump: the step counter isn't advanced |
| 12 | x, y | `+0x5C` | (pre-flight) |
| 13 | a flag | `+0x54` | (pre-flight) |
| 14, 15 | | `0x407020`, `0x407071` | (pre-flight) |

**Labels.** A label is the first field of an op 5. Going to a label
(`0x406C00`) finds the op 5 that carries it. 32767 marks the end.
`QUITscooby` has 159 steps and these labels:

| Label | Step | What it shows |
|---|---|---|
| 1 | 4 | the start |
| 2 | 10 | at rest: `QUITeyes_01` |
| 145 | 19 | over No: the eyes turn (`QUITeyes_03`) |
| 146 | 28 | over Yes: the eyes turn (`QUITeyes_02`) |
| 147 | 37 | Yes clicked: `HD.MMA` 397 `Quit_ButtonYes.AIF`, with Scooby's lip frames `ScbLip01`–`07` |
| 148 | 85 | No clicked: `HD.MMA` 396 `Quit_ButtonNo.AIF`, with the lip frames |
| 32767 | 156 | the end |

Every frame's time is 67. "Milliseconds" is Inferred, as for the cursors:
the clock is the runner's timer, `0x4235F0`.

**Every title uses the same ops.** Counted over every `Animation` on hand:

| Title | Animations | Ops used |
|---|---|---|
| *Jinx* | 134 | 0–3, 5–11 |
| Activity Challenge | 52 | 0–3, 5–11 |
| *Case File #1* | 105 | 0–3, 5–11 |

No animation uses ops 4 or 12–15. `QUITscooby` uses everything up to 10.

### The engine today

`runGen2()` builds and shows the main menu (WP-151) with its cursor and
input (WP-152). A click only logs and warns. The Gen 2 loop has no notion
of a scene other than the menu.

## Scope

### In scope

**A. The format (docs repo).**

1. `docs/formats/mmfw-scripts.md`: `QuitScene` and `Animation` mapped, each
   field with its evidence and address. Ops 5–11 by what they do; ops 12–15
   from the code only. `SceneQuit`'s callbacks and click rule,
   `SceneExitGame`, and the scene switch's next and previous numbers
   (`+0x184`, `+0x188`), with the main menu as scene 8.
2. `tools/Get-MmfwScript.ps1`: `QuitScene` and `Animation` with `-Name`, an
   animation listed as its steps and labels. Every animation in all three
   titles is checked: each op is known, each picture and sound lands, and
   each ends at label 32767.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **The animation player.** Runs an `Animation`'s steps per D2: its
   sprites, frames, pictures, sounds, labels and jumps, on a clock, with an
   end callback. It draws into the scene's composed frame at the animation's
   layer.
4. **Scenes by number.** Per D3, the Gen 2 loop keeps the next and previous
   scene numbers and builds a scene from its number: 8 the main menu, 4 the
   Quit scene, 50 the end of the game. Any other number keeps WP-152's
   warning, and the scene stays.
5. **The Quit scene.** The background, the two buttons (WP-152's regions)
   and Scooby's animation. Labels change on enter, leave and click. The
   buttons lock after a click. No returns to the main menu when its label
   ends. Yes does what D1 says.
6. **Checks.**
   - At `resource` level 3, one line per animation: its steps, labels and
     sprites, and an MD5 of its decoded steps, for all 134 of *Jinx*'s.
   - At `graphics` level 3, a scripted pass of the Quit scene with no window
     and a stepped clock: each label's frames as composed-scene MD5s, and the
     enter, leave and click events with the label each one starts and where
     each click ends.
7. **Console:** `mms_info` shows `QuitScene` and `Animation` (its steps by
   op, with names).

### Out of scope

- The main menu's other three targets (Play, New Mystery, Sound). They keep
  WP-152's warning.
- The game's save step on Yes (`0x43CED0`). There is no signed-in player
  yet, so it is logged and skipped.
- Ops 12–15 in the engine: no animation on hand uses them. Met in a file,
  they warn.
- The keyboard and the TV remote on Gen 2 scenes.
- Activity Challenge and *Case File #1* in the engine.
- Any change to Gen 1 code paths.

## Decisions

Open. Each one changes the code this packet writes.

- **D1. What Yes does when Scooby's line ends.**
  - **(a) Recommended.** The game ends through ScummVM's own quit
    (`quitGame()`). ScummVM goes back to its launcher, or closes if the game
    was started from the command line. This is the game's own ending:
    scene 50 asks the application to end.
  - (b) Yes plays its line, then logs and warns that scene 50 isn't built,
    and the Quit scene stays, as the menu's other buttons do.
- **D2. How much of the step format the engine runs.**
  - **(a) Recommended.** Ops 5–11, the set used by every animation in all
    three titles, mapped from the code and run in the engine. Ops 12–15 are
    mapped from the code only and warn if met. The engine's step lines are
    checked against the probe for all 134 of *Jinx*'s animations. Later
    scenes then need no change to the player.
  - (b) Only what `QUITscooby` uses (5–10), with op 11 when a scene needs
    it.
  - (c) No player: Scooby's first frame as a still, the line played on a
    click, and the scene changes when the sound ends.
- **D3. How the engine moves between scenes.**
  - **(a) Recommended.** By the game's scene numbers. The loop keeps the
    next and the previous number, as the application does (`+0x184`,
    `+0x188`), and builds each scene from its number, so later scenes are
    one more entry each.
  - (b) A direct link from the main menu to the Quit scene and back.

## Dependencies

- *Jinx*'s data and `Scooby.exe` in `tools/exes/jinx/` (gitignored, on
  hand). Activity Challenge's and *Case File #1*'s scripts for the probe.
- Ghidra (headless) for the pre-flight's traces of ops 10 and 12–15, and op
  5's repeat fields.
- A fork worktree from `tools/New-ForkWorktree.ps1`, based on `ce74637244`
  or later, and the MSYS2 UCRT64 toolchain.
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-scripts.md` maps `QuitScene` and `Animation`: every op 5–11 with an
   address and its fields, ops 12–15 from the code, and hex from at least two
   archives. It also covers `SceneQuit`'s callbacks and `SceneExitGame`.
2. `Get-MmfwScript.ps1` checks every animation in all three titles with 0
   faults: *Jinx* 134, Activity Challenge 52, *Case File #1* 105.
3. The engine's animation lines equal the probe's for all 134 of *Jinx*'s
   animations.
4. The scripted pass logs the Quit scene's labels on enter, leave and click.
   It shows the buttons locked after a click, No ending at scene 8, and Yes
   ending per D1. It is shown to fail if two labels are swapped.
5. An animation with an unknown op, or one whose picture doesn't decode,
   warns and names it, and the scene still opens with no crash. Two damaged
   copies, both past byte 5,000.
6. Jeff, at a normal launch:
   - the menu's Quit opens the Quit scene;
   - Scooby's eyes follow Yes and No;
   - No says its line and returns to the menu;
   - Yes says its line and ends the game per D1.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing.
8. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`. The fork diff stays inside `engines/terraglyph/`.
9. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged, and Jinx only gains lines.

## Deliverables

- Fork PR on `scooby-engine`: the animation player, scenes by number, the
  Quit scene, the checks and the console's new types.
- Docs PR: `mmfw-scripts.md` and the probe updated, this WP's Result,
  WORK_INDEX and EC-027.

## Notes

- **Generation discipline.** The player is written against *Jinx*'s code.
  The other titles use the same ops, but they stay in the probe until a
  packet takes them on.
- **Copyright posture.** No picture or sound goes into either repo. The docs
  carry layouts, counts and the few names needed to explain them.
- **The self-test and the clock.** The scripted pass steps the animation
  with its own clock, so its frames don't depend on the machine's speed.
- **Hand-off.** Sound (scene 9) is next: it uses the same scene switch and
  adds sliders.

---
layout: default
title: "WP-164: Jinx's hit test in every button scene (Gen 2)"
---

# WP-164: *Jinx*'s hit test in every button scene (Gen 2)

**Status:** ✅ Done (2026-12-19), [§Result](#result): all five criteria met. Executed and drafted 2026-12-18. Pre-flight [READY](../reference/pre-flight-WP-164-2026-12-18.md).
**Phase:** 3 (Gen 2)
**Depends on:** WP-163 ✅ (which found the game's threshold and took it for the Diary only), WP-152 ✅ to WP-160 ✅ (the button scenes and the Sound scene's knob)
**Unblocks:** nothing named. Every later Gen 2 scene starts on the game's test.
**Companion EC:** [EC-038](../execution-checklists/EC-038-jinx-hit-test.md)
**Pre-flight:** Yes. The packet changes code under `engines/terraglyph/` and the self-test's baseline.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*.
**Estimated effort:** One session, about 30 minutes of its own time, then Jeff's accept run and merges.

---

## Goal

One hit test, the game's, for every Gen 2 scene. A pixel takes the mouse
when it isn't wholly clear, and every pixel of a picture with no alpha mask
does: the main menu, Quit, Sound (its buttons and its knob), Sign In,
Level, Suspects and Clues and the Diary test their buttons as the rooms and
the toolbar already do.

## Background

**The finding (WP-163, 2026-12-18).** The game's hit test (`0x425040`)
takes a pixel whose transparency is at most the sprite's `+0x18`, which the
sprite's constructor copies from the global at `0x4CD15C`. That is 0 in the
file, but the stage sets it to `0xFE` at start-up (`0x43C650` →
`0x4251C0`). So any pixel that isn't wholly clear hits. WP-163 took that
test for the Diary alone, whose page-turn edge has no opaque pixel, to keep
its baseline contained; the other button scenes still took alpha 255 only.
It logged the rest in [EC-037](../execution-checklists/EC-037-jinx-diary.md)'s
out-of-scope captures.

**What drafting found (2026-12-18).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless):

- **Every sprite but one takes the global.** `0x425210` and `0x425270`
  have 20 callers between them: the buttons' (`0x431D30`), the knob's
  (`0x433150`) and the cursors' (`0x425600`, `0x445CB0`) among them. The
  one is `0x451220`, which sets its own `0xFF` (`0x4251D0`), so it hits
  anywhere in its picture. Its only caller is `0x450FB0`, built by
  `MiniComputerGameScene`'s `0x4515E0`. That scene isn't built.
- **The knob is a picture's sprite.** The slider's constructor (`0x433150`)
  makes it with `0x425270` and puts the knob's mouse region (`0x441230`) at
  its `+0x10`. So the stage finds the knob by the same test. This settles
  the format page's open question on the knob.
- **A picture with no alpha mask hits everywhere.** `0x412E70` returns
  transparency 0 for a picture whose `0x0C` flags are 0
  ([the pictures page](../formats/mmfw-pictures.md#flags-b)). The room's
  test already did this.

**In the engine** (fork `scooby-engine` at `48a813835e`):

| Where | Test before |
|---|---|
| The rooms and the toolbar (`room.cpp`, `opaqueAt()`) | inside the picture, and either no mask or alpha 1 and up: the game's |
| The button scenes (`input.cpp`, `MmfwButtonScene::hitTest()` and `findPoint()`) | alpha at least `_hitAlpha`: 255, the Diary's 1 |
| The Sound scene's knob (`MmfwSlider::hitKnob()`, `findKnobPoint()`) | alpha 255 |

The toolbar shares the room's test, so it is already the game's.

## Scope

### In scope

**A. The engine (fork, `engines/terraglyph/mmfw/` only).**

1. One function, `mmfwPixelHits()` in `mmfw/picture.*`: inside the
   picture, and either no alpha mask or alpha 1 and up.
2. The room and the toolbar call it in place of `opaqueAt()`, which does
   the same.
3. The button scenes call it for their buttons, their blocking layers (the
   Diary's) and the points the self-test clicks. `_hitAlpha` goes.
4. The knob calls it, for its press and the point the self-test drags.

**B. The docs (this repo, one PR).**

5. `docs/formats/mmfw-scripts.md`: the hit-test paragraph says which sprites
   take the global and which one doesn't, and that the engine has one test;
   the knob's open question comes out; the addresses go in the index.
6. `docs/reference/self-test.md`: the changed click points and MD5s, each
   named.

### Out of scope

- `MiniComputerGameScene`, with the one sprite that hits anywhere in its
  picture.
- The blocking of animation sprites with no mouse region (`0x412A40`)
  outside the Diary. The engine takes it only in the Diary (WP-163); the
  Quit scene's animation and the other scenes' are a fidelity question of
  their own.
- Gen 1, which has its own hit test (`Room::hitTest()`).

## Decisions

None. The game's test is the one taken; no fork in the work was found.

## Dependencies

- *Jinx*'s data and `Scooby.exe` (gitignored, on hand; the CI copy in
  `C:\terraglyph-ci\games\jinx`).
- Ghidra (headless), for the callers.
- A fork worktree from `tools/New-ForkWorktree.ps1` based on `scooby-engine`
  at `48a813835e` (WP-163's merge) or later.
- The self-hosted runner, for the gate.

## Exit criteria

1. Every Gen 2 hit test in the engine goes through `mmfwPixelHits()`:
   `grep` finds no other alpha test of a pixel taking the mouse in
   `engines/terraglyph/mmfw/`.
2. `mmfw-scripts.md` maps §Scope 5, each with an address.
3. The self-test: every pass still ends with 0 failed. Each *Jinx* line that
   changes is named in `self-test.md` and the Result, with the reason: a
   click point that moved, or an MD5 of a screen drawn at it.
4. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
5. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. *Jinx* changes only the lines criterion 3 names,
   accepted by Jeff with an accept run.

## Deliverables

- Fork PR on `scooby-engine`: the one hit test.
- Docs PR: this WP, EC-038, the pre-flight, `mmfw-scripts.md`,
  `self-test.md` and WORK_INDEX.

## Result

Executed 2026-12-18 per
[EC-038](../execution-checklists/EC-038-jinx-hit-test.md); closed
2026-12-19. All five criteria are met. Fork PR
[barefootbetters/scummvm#163](https://github.com/barefootbetters/scummvm/pull/163)
(`ccbeb15440`) merged as `809988e740`; docs PR
[barefootbetters/terraglyph-engine#463](https://github.com/barefootbetters/terraglyph-engine/pull/463)
merged as `1e461dc`.

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | One test | Met | `mmfwPixelHits()` in `mmfw/picture.cpp`. `room.cpp`'s `hitsAt()` (was `opaqueAt()`), the button scene's `hitTest()` and `findPoint()`, the Diary's blocking layers, and the knob's `hitKnob()` and `findKnobPoint()` call it. `_hitAlpha` and `alphaAt()` are gone; the only other `colorToARGB` calls in `mmfw/` draw pictures |
| 2 | Format page | Met | [mmfw-scripts](../formats/mmfw-scripts.md): which sprites take the global and the one that doesn't (`0x451220`, `MiniComputerGameScene`'s), the knob's sprite and region (`0x433150`, `0x441230`), the engine's one test; the knob's Unknown out; four addresses in the index |
| 3 | The self-test | Met | Every pass ends 0 failed. *Jinx* changes 16 lines, each a click point, and no MD5 (below); [self-test](../reference/self-test.md) names them |
| 4 | Grep, build, scope | Met | The grep finds nothing. TerraGlyph-only build: no warning or error in `engines/terraglyph/`. 5 files, all in `engines/terraglyph/mmfw/` |
| 5 | The gate | Met | Accept run [50511952791](https://github.com/barefootbetters/scummvm/actions/runs/50511952791): Showdown and Phantom 0 changed, 0 added; *Jinx* 16 changed, 16 added, the same 16 as the local gate's. The push check (run 50456084855, attempt 2) then passed on the new baseline |

**The 16 changed *Jinx* lines.** Each is a point the pass clicks: the first
in a button's middle row that hits in all three states, now on a faint pixel
of a soft edge, further left.

| Scene | Lines | Point before | Point now |
|---|---|---|---|
| Sound | the vase under the mouse | (589, 30) | (587, 30) |
| Suspects and Clues | clicks 3, 4 and 5, the vase | (589, 448) | (587, 448) |
| | click 6, its hover line and click 12, alienKeyChainClue | (65, 266) | (38, 263) |
| | hover and click 13, hatFeatherClue | (163, 238) | (160, 238) |
| | hover and click 14, paintbrushClue | (272, 238) | (270, 238) |
| | hover and click 15, starChartClue | (329, 238) | (328, 238) |
| | hover and click 16, calculatorClue | (421, 238) | (419, 238) |
| | click 17, the final clue | (544, 200) | (542, 200) |

The screen MD5s on those lines are the same: the frame doesn't depend on
where in a button the mouse is. The main menu's, Quit's, Sign In's,
Level's, the Diary's and the knob's points didn't move: their pictures have
no faint pixel before the first opaque one in the rows scanned, or took the
game's test already.

**Not checked:** a normal launch. Nothing the player sees changes but where
a soft edge takes a click.

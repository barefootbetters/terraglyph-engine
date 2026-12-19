---
layout: default
title: "WP-165: Jinx's sprites with no mouse region block clicks (Gen 2)"
---

# WP-165: *Jinx*'s sprites with no mouse region block clicks (Gen 2)

**Status:** ✅ Done 2026-12-19, D1 = A. Fork PR [barefootbetters/scummvm#165](https://github.com/barefootbetters/scummvm/pull/165) merged as `2c48b4f63f`; docs #465 as `6550170`. Pre-flight [READY](../reference/pre-flight-WP-165-2026-12-19.md).
**Phase:** 3 (Gen 2)
**Depends on:** WP-164 ✅ (one hit test, the game's), WP-163 ✅ (the Diary, the one scene that blocks today), WP-152 ✅ to WP-161 ✅ (the scenes, the rooms and the toolbar)
**Unblocks:** nothing named. A later scene with sprites that have no region (the Sphinx door's Rosetta stone, the boat puzzle) starts on the game's rule.
**Companion EC:** [EC-039](../execution-checklists/EC-039-jinx-sprite-blocking.md)
**Pre-flight:** Yes. With D1 = A the packet changes code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*.
**Estimated effort:** With A, one session, about 30 minutes of its own time, then Jeff's merges. With B, none: the draft's docs PR is the packet.

---

## Goal

The game's rule for a sprite under the mouse that has no mouse region, in
every scene the engine builds: it answers with nothing (`0x412A40`), so no
sprite under it hears the click. Today the engine takes the rule only in
the Diary, by a per-scene flag.

## Background

**The rule (WP-163, 2026-12-18).** The stage's dispatcher (`0x40D450`) asks
a view's sprites from the top layer down (`0x4103E0`). Each answers through
`0x424B10`: if its hit test (slot 9) misses, the next is asked; if it hits
and has a region (`+0x10`), that region; if it hits and has none, nothing,
and the walk stops. WP-163 found it in the Diary, whose book blocks the
room's picture under it, and gave the engine's button scene a flag,
`_layersBlock`, that only the Diary sets. It logged the rest in
[EC-037](../execution-checklists/EC-037-jinx-diary.md)'s and
[EC-038](../execution-checklists/EC-038-jinx-hit-test.md)'s out-of-scope
captures.

**What drafting found (2026-12-19).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless; class names from the RTTI). The answer goes by the
sprite's class:

| Class | Hit test | Can block |
|---|---|---|
| `MM2DPictureVisual`: every picture and animation sprite | its pixels (`0x425040`) | yes, with no region |
| `MM2DBoxVisual`: exits, list rows; `InvisibleVisual`: the menus' blocker, hotspots | its rectangle (`0x424E80`) | yes, with no region |
| `NeverOnPictureVisual`: the snack box's digits, half the slots' pictures, a clue's text | never (`0x4470D0`) | no |
| `MM2DFilmPlayerVisual` | its frame | yes: it has no region |

An animation's sprites have a region only if `0x406440` gives them one.
The room's clickables, avatars and animation objects, the Mystery Machine
and the snack box all do. A census of every built scene
([the format page](../formats/mmfw-scripts.md#the-mouse), drafted with
this packet) finds:

- **The Diary**: `TDdiary`'s sprites block button 0. The engine does this
  (WP-163).
- **Quit**: Scooby's animation (`0x455F10`) has no region, but lies over
  the background only. Its sprites stay within (347, 256)–(509, 392) across
  every label the self-test plays; Yes is (23, 181)–(126, 263), No
  (529, 182)–(619, 258).
- **Sign In**: the letters (`0x432440`) and a row's bar have no region. A
  row's region is an `MM2DBoxVisual` 10 layers above its letters, so
  they can't block it; the engine asks the rows first, as that order gives.
  The typed name lies over the background.
- **The film player** has no region, and **the menus' blocker** lies over
  every button (its region isn't traced; it takes the click either way).
  The engine already takes no clicks while a film plays, and locks a
  scene's buttons where the blocker goes on.
- **Everything else** has a region (buttons, backgrounds, the knob, the
  room's exits, clickables, avatars and animation objects, the toolbar's
  buttons) or never hits.

So no built scene but the Diary has a sprite with no region over anything
that takes a click. What a player sees doesn't change with this packet.
Its use is the rule itself: scenes still to come have such sprites over
clickable things. The Rosetta stone's pictures at layers 301 and 201
(`0x45B0C0`) and the boat puzzle's fish and buckets (`0x4463D0`, `0x446A60`)
have none.

**In the engine** (fork `scooby-engine` at `809988e740`):

| Where | What blocks |
|---|---|
| `MmfwButtonScene::hitTest()` (`input.cpp`) | the scene's `getLayers()` pictures above the hit button, only if `_layersBlock`: the Diary |
| `MmfwRoom::hitTest()` (`room.cpp`) | nothing: only regions are asked. The room draws no sprite with no region but during a film or op 5, when it takes no clicks |

## Scope

What is in scope depends on D1.

### In scope with D1 = A

**A. The engine (fork, `engines/terraglyph/mmfw/` only).**

1. `MmfwButtonScene::Layered` says whether its sprite has a region:
   `bool blocks`, true for a sprite with none (`0x412A40`).
2. `hitTest()` lets any layer with `blocks` above the hit button take the
   point, in every scene. `_layersBlock` goes.
3. Each scene's `getLayers()` sets it by the game's class:
   - true for Quit's animation, the Diary's pages, and Sign In's letters
     and bar;
   - false for the Sound scene's knobs, which have their region (`0x433150`),
     and the Suspects and Clues clue text, a `NeverOnPictureVisual`
     (`0x45EB08`).
   Each with its address in a comment.
4. The room is unchanged, with a comment at `MmfwRoom::hitTest()` saying
   why: every sprite it asks has a region (the census).

**B. The docs (this repo).**

5. `docs/formats/mmfw-scripts.md`: the engine's rule, one sentence under
   the census.
6. `docs/reference/self-test.md`: any *Jinx* line that changes, named. None
   is expected.

### In scope with D1 = B

Nothing more. The census is on the format page with this draft, and each
later scene with a sprite that has no region takes the rule in its own
packet. WP-165 closes when the draft's docs PR merges.

### Out of scope

- Scenes not built: the Rosetta stone, the boat puzzle, `SceneTitleScreen`,
  `MiniComputerGameScene`.
- The order within a layer. The dispatcher sorts by layer (`0x42B3D0` with
  `0x4103C0`); how it orders sprites with the same layer isn't traced.
- Gen 1, which has its own hit test (`Room::hitTest()`).

## Decisions

**D1. Take the rule in the engine now, or record it and wait.** Decided
2026-12-19 by Jeff: **A**, as recommended.

- **A. By the sprite's class, in every button scene** (§Scope A). The
  engine follows the game's rule, and a new scene gets it by saying what
  its sprites are, not by opting in. The Diary's flag goes. No *Jinx* line
  is expected to change. Cost: one session.
- **B. Record it and wait** (§Scope B). The census is the deliverable; the
  Diary keeps its flag; the first scene that needs the rule (the Rosetta
  stone) takes it. Cost: none past this draft.

**Recommended: A.** The per-scene flag is what left the gap open: WP-163
had to find the blocking by its own failure, and the next scene with such a
sprite would have to do the same. By class, it's one line per sprite in
`getLayers()`, checked against the census. The cost is small and nothing
the player sees changes.

## Dependencies

- *Jinx*'s data and `Scooby.exe` (gitignored, on hand; the CI copy in
  `C:\terraglyph-ci\games\jinx`).
- With A: a fork worktree from `tools/New-ForkWorktree.ps1` based on
  `scooby-engine` at `809988e740` (WP-164's merge) or later, and the
  self-hosted runner for the gate.

## Exit criteria

With D1 = A:

1. `_layersBlock` is gone from the fork. `MmfwButtonScene::hitTest()`
   blocks on every layer with `blocks` set. Each `getLayers()` sets it as
   §Scope 3 lists, with the address.
2. `mmfw-scripts.md` has the census (this draft) and the engine's rule.
3. The self-test: every pass still ends with 0 failed. Any *Jinx* line that
   changes is named in `self-test.md` and the Result, with the reason.
4. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
5. The fork PR's `terraglyph-selftest` check is green for all three titles,
   with no accept run if no line changes.

With D1 = B: criterion 2's census, and the draft's docs PR merged.

## Result

Executed 2026-12-19 per
[EC-039](../execution-checklists/EC-039-jinx-sprite-blocking.md), D1 = A;
closed the same day. All five criteria are met. Fork PR
[barefootbetters/scummvm#165](https://github.com/barefootbetters/scummvm/pull/165)
(`bf9b329418`) merged as `2c48b4f63f`; docs PR
[barefootbetters/terraglyph-engine#465](https://github.com/barefootbetters/terraglyph-engine/pull/465)
merged as `6550170`.

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | The rule by class | Met | `Layered::blocks` in `mmfw/input.h`; `MmfwButtonScene::hitTest()` blocks on it in every scene; `_layersBlock` is gone (`grep` finds it nowhere). Quit's animation (`0x455F10`), the Diary's pages, Sign In's letters (`0x432440`) and bar set it; the knobs (`0x433150`) and a clue's text (`0x45EB08`) don't. `MmfwRoom::hitTest()` has the comment |
| 2 | Format page | Met | [mmfw-scripts](../formats/mmfw-scripts.md#the-mouse): the census, and the engine's rule under it |
| 3 | The self-test | Met | Local gate against `809988e740`'s baseline: PASS. Showdown, Phantom and *Jinx* each 0 changed, 0 added, so `self-test.md` has nothing to name |
| 4 | Grep, build, scope | Met | The direct-file-API grep finds nothing. TerraGlyph-only build: no warning or error in `engines/terraglyph/`. 3 files, all in `engines/terraglyph/mmfw/` |
| 5 | The gate | Met | The fork PR's `terraglyph-selftest` check passed (run [50525843413](https://github.com/barefootbetters/scummvm/actions/runs/50525843413), 7m41s) on the existing baseline; no accept run, since no line changed |

The prediction the draft left open holds: Sign In's typed name lies over no
button, or the pass's clicks there would have changed.

## Deliverables

- Docs PR (this draft): WP-165, EC-039, the pre-flight, the census on
  `mmfw-scripts.md`, WORK_INDEX.
- With A: a fork PR on `scooby-engine`, and a docs PR with the Result,
  `mmfw-scripts.md`'s sentence and `self-test.md` if a line changes.

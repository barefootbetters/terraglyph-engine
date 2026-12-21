---
layout: default
title: "EC-038: WP-164 Jinx hit test run sheet"
---

# EC-038: WP-164 *Jinx*'s hit test in every button scene — run sheet

**Paired WP:** [WP-164](../work-packets/WP-164-jinx-hit-test.md)
**Purpose:** Run WP-164 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** ✅ done 2026-12-19; executed 2026-12-18.

---

## Pre-flight

- [x] WP-164 and EC-038 are free: no other PR, branch or worktree in this
      repo or the fork names them. WP-162 and EC-036 are the Hotspot Magnet
      draft's ([#458](https://github.com/barefootbetters/terraglyph-engine/pull/458)).
- [x] WP-163's fork PR,
      [barefootbetters/scummvm#161](https://github.com/barefootbetters/scummvm/pull/161),
      merged (`48a813835e`) before the claim.
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-164](../reference/pre-flight-WP-164-2026-12-18.md)).
- [x] At least 1 GB free on C:. 27 GB at the claim.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. Branch `wp-164-jinx-hit-test` in both, off
      `c6e4180` and `48a813835e`. `C:\dev\scummvm` and `C:\dev\scooby-engine`
      are untouched.

## Step 1 — The trace and the format page (time-box: 0:10)

- [x] Who takes the global threshold, and who doesn't.
- [x] What the knob's sprite is.
- [x] `docs/formats/mmfw-scripts.md`: the hit-test paragraph, the knob,
      the index, and the knob's Unknown out.

**Outcome:** Done 2026-12-18. The sprite constructors `0x425210` and
`0x425270` (20 callers) take the global, `0xFE`; only `0x451220`, built for
`MiniComputerGameScene` (`0x4515E0` → `0x450FB0`), sets its own `0xFF`. The
knob is a picture's sprite (`0x425270`, from `0x433150`) with its region
(`0x441230`) at `+0x10`, so the stage finds it by the same test. The format
page says so, and the knob's Unknown is out.

## Step 2 — The engine (time-box: 0:10)

- [x] `mmfwPixelHits()` in `mmfw/picture.*`.
- [x] The room, the toolbar, the button scenes and the knob call it.
      `_hitAlpha` is gone.
- [x] TerraGlyph-only build: 0 errors, 0 warnings in `engines/terraglyph/`.
- [x] The direct-file-API grep finds nothing.

**Outcome:** Done 2026-12-18. `mmfwPixelHits()`: inside the picture, and
no alpha mask or alpha 1 and up. The room's `opaqueAt()`, which already did
this, is `hitsAt()` and calls it. The button scene's hit test, its points to
click and the Diary's blocking layers call it, and so does the knob.
`_hitAlpha` and `alphaAt()` are gone. Build: no warning or error in
`engines/terraglyph/`. The grep finds nothing. Commit `ccbeb15440`.

## Step 3 — The checks (time-box: 0:10, and about 7 minutes for each gate run)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, every
      pass ends with 0 failed, and every *Jinx* line that changed is named.
- [x] `docs/reference/self-test.md`: the changed lines.

**Outcome:** Done 2026-12-18. Local gate against `48a813835e`'s baseline:
Showdown and Phantom 0 changed, 0 added. *Jinx*: 16 changed, 16 added, 58,189
lines as before, every pass 0 failed. The 16 are click points moved left
onto a soft edge, no MD5 changed: the Sound scene's vase, and the Suspects
and Clues scene's vase (clicks 3 to 5) and six clues (hover lines, clicks 6
and 12 to 17). WP-164's Result lists each. The knob's points didn't move.

## Step 4 — The PRs

- [x] Docs PR opened.
- [x] Fork PR opened.
- [x] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      the lines Step 3 names, accepted by Jeff with an accept run. The
      self-hosted runner must be online.
- [x] Jeff merged both.

**Outcome:** Done 2026-12-19. Accept run
[50511952791](https://github.com/barefootbetters/scummvm/actions/runs/50511952791):
Showdown and Phantom 0 changed, 0 added; *Jinx* 16 changed, 16 added, the
same 16 Step 3 names. It re-ran the push check (run 50456084855, attempt 2),
which passed. Fork
[#163](https://github.com/barefootbetters/scummvm/pull/163) merged as
`809988e740`, docs
[#463](https://github.com/barefootbetters/terraglyph-engine/pull/463) as
`1e461dc`.

## Definition of done

- Every step's outcome is recorded above.
- WP-164's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-164 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- `MiniComputerGameScene`, whose one sprite type (`0x451220`) hits anywhere
  in its picture.
- Animation sprites with no mouse region block the mouse in every scene in
  the game (`0x412A40`); the engine takes that in the Diary only.

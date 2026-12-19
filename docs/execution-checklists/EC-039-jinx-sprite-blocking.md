---
layout: default
title: "EC-039: WP-165 Jinx sprite blocking run sheet"
---

# EC-039: WP-165 *Jinx*'s sprites with no mouse region block clicks — run sheet

**Paired WP:** [WP-165](../work-packets/WP-165-jinx-sprite-blocking.md)
**Purpose:** Run WP-165 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** ✅ done 2026-12-19, D1 = A.

---

## Pre-flight

- [x] WP-165 and EC-039 are free: no other PR, branch or worktree in this
      repo or the fork names them. Reserved on branch
      `wp-165-jinx-animation-blocking` (`3b05be5`).
- [x] WP-164's PRs merged: fork
      [barefootbetters/scummvm#163](https://github.com/barefootbetters/scummvm/pull/163)
      as `809988e740`, docs #463 and #464.
- [x] Pre-flight run, verdict READY for either answer to D1
      ([pre-flight-WP-165](../reference/pre-flight-WP-165-2026-12-19.md)).
- [x] D1 decided by Jeff: A.
- [x] With A: at least 1 GB free on C:, and a fork worktree from
      `tools/New-ForkWorktree.ps1` off `scooby-engine` at `809988e740` or
      later. `C:\dev\scummvm` and `C:\dev\scooby-engine` stay untouched.

With D1 = B, skip to Step 4: only the docs PR's merge is left.

## Step 1 — The engine (time-box: 0:15)

- [x] `MmfwButtonScene::Layered` has `blocks`; `hitTest()` blocks on it in
      every scene; `_layersBlock` is gone.
- [x] Quit's animation, the Diary's pages, and Sign In's letters and bar
      set it; the Sound scene's knobs and the Suspects and Clues clue text
      don't. Each with its address.
- [x] `MmfwRoom::hitTest()` has the comment: every sprite it asks has a
      region.
- [x] TerraGlyph-only build: 0 errors, 0 warnings in `engines/terraglyph/`.
- [x] The direct-file-API grep finds nothing.

**Outcome:** Done in the fork worktree `scummvm-wp-165-jinx-sprite-blocking`
(17 GB free), commit `bf9b329418`: 3 files in `engines/terraglyph/mmfw/`.
Configure and make exit 0; no warning or error line names `terraglyph`.

## Step 2 — The checks (time-box: 0:10, and about 7 minutes for a gate run)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`, against `809988e740`'s baseline:
      Gen 1 unchanged, every pass ends with 0 failed, and any *Jinx* line
      that changed is named.

**Outcome:** PASS. Showdown 202,509 lines, Phantom 200,183, *Jinx* 58,189,
each 0 changed and 0 added against the baseline. No line to name.

## Step 3 — The docs

- [x] `docs/formats/mmfw-scripts.md`: the engine's rule, under the census.
- [x] `docs/reference/self-test.md`: any changed line, named. None changed.
- [x] WP-165's Result.

**Outcome:** Done on the draft's branch, docs PR #465.

## Step 4 — The PRs

- [x] With A: fork PR opened
      ([barefootbetters/scummvm#165](https://github.com/barefootbetters/scummvm/pull/165)); its `terraglyph-selftest` check is green,
      with an accept run by Jeff only if a *Jinx* line changed.
- [x] Docs PR opened (#465, the draft's, with the Result).
- [x] Jeff merged them.

**Outcome:** The fork's `terraglyph-selftest` passed (run 50525843413, 7m41s),
no accept run; #465's ewiki build passed. Jeff merged the fork PR as
`2c48b4f63f` and #465 as `6550170`.

## Definition of done

- Every step's outcome is recorded above.
- WP-165's exit criteria for the chosen answer are all met, or each unmet
  one is named with its reason.
- WP-165 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The order the dispatcher gives sprites of the same layer (`0x42B3D0` with
  `0x4103C0`), not traced.

---
layout: default
title: "EC-036: Hotspot Magnet TerraGlyph input integration run sheet"
---

# EC-036: Hotspot Magnet TerraGlyph input integration — run sheet

**Paired WP:** [WP-162](../work-packets/WP-162-hotspot-magnet-input.md)
**Purpose:** Run WP-162 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** in progress (2026-12-21). The pre-flight and Steps 1–3 are done but for the Windows run; Steps 5 and 6 wait for Jeff at the TV.

Decision D1 is the WP's, not this sheet's. The time-boxes are the executing
session's own time; the TV sittings are Jeff's and aren't boxed.

---

## Pre-flight

- [x] WP-162 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1 decided by Jeff (2026-12-17), recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Write `docs/reference/pre-flight-WP-162-<date>.md`. It records the
      fork pin, the files and every point of WP-162's §Scope item 1:
  - whether #157, D1's backend change, is merged into `classics`;
  - how `initKeymaps()` knows a Gen 1 target;
  - the room classes for H10;
  - the reset sites;
  - the TV build's route;
  - the risks.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched.
- [x] The self-test run on both titles at the pin, with `random_seed` set:
      the baseline.

**Outcome:** done 2026-12-21.
- Nobody held WP-162: main, the fork's branches and open PRs were checked.
- The pre-flight is
  [pre-flight-WP-162-2026-12-21.md](../reference/pre-flight-WP-162-2026-12-21.md),
  verdict READY. The pin is `scooby-engine` at `3844cccfd7`.
- Worktrees: fork branch `wp-162-hotspot-magnet-input` and docs branch
  `docs/wp-162-execution`.
- The baseline at the pin (seed 147) passed on all three titles.

## Step 1 — The adapter and the keymaps (time-box: 1:30)

- [x] `InputAdapter` in `hotspot_magnet/`, with the 600 ms, the 80 ms and the
      ring window as named constants. No engine type.
- [x] Its self-test check, every case of WP-162 item 12. Shown to fail with
      the debounce or the hold's "used" mark removed.
- [x] The three keymaps in `initKeymaps()`, WP-113's alone when the key is
      off or unset, or for Gen 2 and 3.
- [x] TerraGlyph-only build: 0 errors, 0 warnings in `engines/terraglyph/`.

**Outcome:** done.
- `InputAdapter` has `kHoldMillis` 600, `kDebounceMillis` 80 and
  `kRingOkMillis` 0.
- `magnet adapter check: 17 cases, 101 steps, 0 failed` in both Gen 1
  titles.
- Shown to fail:
  - with the debounce check disabled, `debounce 79 and 81 ms` fails;
  - with `flip()`'s "used" mark removed, three cases fail (`hold just over
    600 ms, both ways`, `starts while held, long`, `mode set while OK
    held`).
- The keymaps are as WP-162 item 2. Gen 1 is known by game id
  (`showdown`, `phantomknight`), and the key is read with
  `Common::parseBool`.
- Build: 0 errors, 0 warnings. `Check-ScummvmStyle.ps1`: 0 source findings.

## Step 2 — The engine glue (time-box: 2:00)

- [x] The custom actions into the adapter, and its tick in the tick loop.
- [x] The direction keymap enabled and disabled with the mode.
- [x] A press: rebuild, `magnetCurrent()` with no selection, `navigate()`,
      the cursor adapter (warp, then a pushed mouse move).
- [x] OK: the click, with `_mouseDown`, `handleMouse(true, p)`, and the
      release with `handleRelease(p)` after one tick.
- [x] The resets in `showRoom()`, `playMovie()` and a new
      `pauseEngineIntern()`.
- [x] `startMode()`, `keepsMode()` and `clicksWithoutTarget()`, with the
      pre-flight's rooms and the corral.
- [x] `drawHotspots()` each frame and the show-all action. One frame with
      the display on measured; `hotspotDirty()` narrowed only if it's over
      budget.

**Outcome:** done.
- The cursor adapter warps, then pushes a mouse move.
- The click's release comes one game tick later through `handleRelease()`.
- The resets:
  - `showRoom()` and `playMovie()` reset the hold and make the pending
    release.
  - `pauseEngineIntern()` does the same on a pause, and calls
    `releaseAll()` on a resume.
  - The movie loop passes Magnet ENDs to the adapter.
- The room classes are the pre-flight's F4.
- Show-all: the slowest of 36 frames with the display on is 1 ms in each
  title, and the provider's slowest list 4 ms (*Showdown*) and 2 ms
  (*Phantom*). That's under budget, so `hotspotDirty()` is unchanged.

## Step 3 — The verbs, the checks and Windows (time-box: 1:30)

- [x] `nav`, `ok`, `okhold` and `magnet`, logging on `kDebugInput`.
- [x] The scripted passes of WP-162 item 12, on both titles.
- [x] The self-test against the baseline: no new failure or warning, every
      existing line matched, and the new lines named.
- [x] Off is today: with the key unset, the self-test matches the baseline.
- [ ] Windows, in a scaled window: arrows and keypad Enter; the 2 px holds
      against SDL's echo, or the finding is recorded. The Keymaps tab with
      the key on and off.
- [x] `tools/Invoke-SelfTest.ps1` run locally on the build.

**Outcome:** done but for the Windows run.
- The verbs log on `kDebugInput`.
- `checkMagnetInput()` passes: 27 passes in *Showdown*, 29 in *Phantom*, 0
  failed in each.
- `Invoke-SelfTest.ps1` (seed 147, all three titles) against the pin's
  baseline: PASS, with 0 lines removed or changed in any title. *Showdown*
  adds 13,045 lines and *Phantom* 858, all from the two new checks; *Jinx*
  adds 0. No added line is a warning.
- The self-test runs with the key unset, so the match also covers "off is
  today". The keymaps' own check covers unset, false, `maybe` and a Gen 2
  target.
- The Windows run (arrows, keypad Enter, the 2 px, the Keymaps tab on and
  off) is Jeff's: he runs the game and the session reads the log. Its
  launcher is in the session notes.

## Step 4 — The `classics` side (time-box: 1:00)

- [x] D1's backend change: fork PR #157 against `classics`, opened while
      drafting. Merged, or carried in the TV build.
- [x] H15: the gesture's path read, and either the change (its own PR) or
      the limitation written up, with why.
- [ ] A TV test build carrying the engine commits and these changes,
      installed with `adb install -r`. The TV is never uninstalled or
      cleared.
- [ ] `scummvm.ini` backed up, `hotspot_assist=true` set for both titles,
      and the debug settings in `[scummvm]`.

**Outcome:** partly done.
- D1: #157 is merged into `classics` as `37568accca`, so the TV build needs
  only this packet's engine commit.
- H15: the gesture is matched in Java (`ScummVMActivity.dispatchKeyEvent()`
  → `TestFeatures.onKeyEvent()` → `AdvancedMode`) before native code sees the
  key. The only native-to-Java game path is `setCurrentGame(target)`, so
  standing it down would need a new JNI call: more than "one flag set
  through an existing path". It's written up as a test-build limitation in
  the [smart-TV guide](../reference/scummvm-smart-tv.md#controls-on-a-tv)
  (pre-flight F7).
- Still to do, before the TV sitting: the test build (`classics` with
  #174 merged in, built in WSL), `adb install -r`, and `scummvm.ini`'s
  backup and keys.

## Step 5 — The TV checks (Jeff at the remote)

- [ ] OK held: one start and one end in the engine's log, beside
      `logcat`'s key lines.
- [ ] 50 presses of each direction: doubled reports counted, with their
      gaps. The 80 ms kept or changed.
- [ ] 20 presses at the ring's edge: stray OKs counted. The ring window
      set.
- [ ] A long OK switches both ways and clicks nothing, with no "Holding"
      message. A short OK clicks.
- [ ] Cursor mode entered and left with the remote alone.
- [ ] Knights of the Snack Table: a short OK at the bench fills a mug.
- [ ] BACK skips, MENU opens the main menu.
- [ ] H15's outcome tried in a room.
- [ ] Key removed: the remote as WP-113 left it, the backend's drag
      included.
- [ ] If a constant changed, the build is rebuilt and the changed check is
      run again.

**Outcome:** waiting for Jeff at the TCL, with the test build of Step 4.

## Step 6 — The playthroughs (Jeff at the remote)

- [ ] *Showdown* played through. Each sitting recorded:
  - the rooms played;
  - the rooms not played in Magnet mode, and how each was passed;
  - unintended clicks and stuck places;
  - ignored presses from the log.
- [ ] *Phantom* played through, recorded the same way.
- [ ] The navigation-surprise list, with WP-162 item 16's fields for each
      entry, written as it happens, not from memory afterwards.
- [ ] `scummvm.ini` restored after `am force-stop`, and what's left on the
      TV recorded.

**Outcome:** waiting for Jeff's sittings.

## Step 7 — The PRs and the records (time-box: 1:00)

- [x] Fork PR opened against `scooby-engine`.
- [x] Its `terraglyph-selftest` check is green. Any changed line is accepted
      by Jeff with an accept run. The self-hosted runner must be online.
- [x] Jeff merged it, and the merge commit is recorded.
- [x] The `classics` PR(s) merged, or their state recorded.
- [ ] Closing docs PR:
  - the plan sections of WP-162 item 18;
  - the smart-TV guide, if needed;
  - the WP's Result, with the surprise list;
  - WORK_INDEX and this sheet.
- [ ] The strict wiki build passes.

**Outcome:** in progress. Fork PR
[barefootbetters/scummvm#174](https://github.com/barefootbetters/scummvm/pull/174)
opened 2026-12-21 against `scooby-engine`. Its check passed with only added
lines, and Jeff merged it as `48e068ebc2`. #157, the one `classics` PR,
is merged as `37568accca`; H15 needed none. The closing records wait for
the TV. This docs PR carries the pre-flight, this sheet, the
WP's Status and Result so far, the WORK_INDEX row, the smart-TV guide's H15
note and the plan sections that don't wait on the TV.

## Definition of done

- Every step's outcome is recorded above.
- WP-162's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-162 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The stored selection, its drops and occlusion: packet 7.
- The option in the game's options dialog: packet 8.
- A fix from the surprise list: Jeff's, through CL-006 or a plan
  correction.

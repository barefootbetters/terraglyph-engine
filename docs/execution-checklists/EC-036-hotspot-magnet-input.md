---
layout: default
title: "EC-036: Hotspot Magnet TerraGlyph input integration run sheet"
---

# EC-036: Hotspot Magnet TerraGlyph input integration — run sheet

**Paired WP:** [WP-162](../work-packets/WP-162-hotspot-magnet-input.md)
**Purpose:** Run WP-162 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not started.

Decision D1 is the WP's, not this sheet's. The time-boxes are the executing
session's own time; the TV sittings are Jeff's and aren't boxed.

---

## Pre-flight

- [ ] WP-162 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1 decided by Jeff (2026-12-17), recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [ ] Write `docs/reference/pre-flight-WP-162-<date>.md`. It records the
      fork pin, the files and every point of WP-162's §Scope item 1:
  - whether #157, D1's backend change, is merged into `classics`;
  - how `initKeymaps()` knows a Gen 1 target;
  - the room classes for H10;
  - the reset sites;
  - the TV build's route;
  - the risks.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched.
- [ ] The self-test run on both titles at the pin, with `random_seed` set:
      the baseline.

## Step 1 — The adapter and the keymaps (time-box: 1:30)

- [ ] `InputAdapter` in `hotspot_magnet/`, with the 600 ms, the 80 ms and the
      ring window as named constants. No engine type.
- [ ] Its self-test check, every case of WP-162 item 12. Shown to fail with
      the debounce or the hold's "used" mark removed.
- [ ] The three keymaps in `initKeymaps()`, WP-113's alone when the key is
      off or unset, or for Gen 2 and 3.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings in `engines/terraglyph/`.

**Outcome:**

## Step 2 — The engine glue (time-box: 2:00)

- [ ] The custom actions into the adapter, and its tick in the tick loop.
- [ ] The direction keymap enabled and disabled with the mode.
- [ ] A press: rebuild, `magnetCurrent()` with no selection, `navigate()`,
      the cursor adapter (warp, then a pushed mouse move).
- [ ] OK: the click, with `_mouseDown`, `handleMouse(true, p)`, and the
      release with `handleRelease(p)` after one tick.
- [ ] The resets in `showRoom()`, `playMovie()` and a new
      `pauseEngineIntern()`.
- [ ] `startMode()`, `keepsMode()` and `clicksWithoutTarget()`, with the
      pre-flight's rooms and the corral.
- [ ] `drawHotspots()` each frame and the show-all action. One frame with
      the display on measured; `hotspotDirty()` narrowed only if it's over
      budget.

**Outcome:**

## Step 3 — The verbs, the checks and Windows (time-box: 1:30)

- [ ] `nav`, `ok`, `okhold` and `magnet`, logging on `kDebugInput`.
- [ ] The scripted passes of WP-162 item 12, on both titles.
- [ ] The self-test against the baseline: no new failure or warning, every
      existing line matched, and the new lines named.
- [ ] Off is today: with the key unset, the self-test matches the baseline.
- [ ] Windows, in a scaled window: arrows and keypad Enter; the 2 px holds
      against SDL's echo, or the finding is recorded. The Keymaps tab with
      the key on and off.
- [ ] `tools/Invoke-SelfTest.ps1` run locally on the build.

**Outcome:**

## Step 4 — The `classics` side (time-box: 1:00)

- [ ] D1's backend change: fork PR #157 against `classics`, opened while
      drafting. Merged, or carried in the TV build.
- [ ] H15: the gesture's path read, and either the change (its own PR) or
      the limitation written up, with why.
- [ ] A TV test build carrying the engine commits and these changes,
      installed with `adb install -r`. The TV is never uninstalled or
      cleared.
- [ ] `scummvm.ini` backed up, `hotspot_assist=true` set for both titles,
      and the debug settings in `[scummvm]`.

**Outcome:**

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

**Outcome:**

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

**Outcome:**

## Step 7 — The PRs and the records (time-box: 1:00)

- [ ] Fork PR opened against `scooby-engine`.
- [ ] Its `terraglyph-selftest` check is green. Any changed line is accepted
      by Jeff with an accept run. The self-hosted runner must be online.
- [ ] Jeff merged it, and the merge commit is recorded.
- [ ] The `classics` PR(s) merged, or their state recorded.
- [ ] Closing docs PR:
  - the plan sections of WP-162 item 18;
  - the smart-TV guide, if needed;
  - the WP's Result, with the surprise list;
  - WORK_INDEX and this sheet.
- [ ] The strict wiki build passes.

**Outcome:**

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

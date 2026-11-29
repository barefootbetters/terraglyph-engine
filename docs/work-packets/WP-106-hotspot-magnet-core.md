---
layout: default
title: "WP-106: Hotspot Magnet navigation core"
---

# WP-106: Hotspot Magnet navigation core — `navigate()` and its self-test

**Status:** 📝 Drafted (2026-11-28).
**Phase:** 5 (polish and accessibility).
**Depends on:**
- WP-091 ✅: the rules, the guarantee and the examples, in the plan's
  [§5](../reference/hotspot-magnet-plan.md#5-directional-navigation-algorithm)
  and
  [Appendix C](../reference/hotspot-magnet-plan.md#appendix-c-navigation-examples);
- Jeff's decisions H1–H24 ✅ (H15 conditional, and not this packet's).

**Unblocks:**
- [WP-107](WP-107-hotspot-magnet-provider.md), the provider, whose per-room
  check calls this packet's `navigate()`;
- packet 6, the input integration.

**Companion EC:** [EC-016](../execution-checklists/EC-016-hotspot-magnet-core.md).
**Pre-flight:** required. The packet adds files under `engines/terraglyph/**`.
The pre-flight is written at the start of execution, as
`docs/reference/pre-flight-WP-106-<date>.md`.
**Targets generation(s):** none for the core, which carries no generation.
Its self-test runs inside a Gen 1 game run, but reads no room.
**Estimated effort:** half a day to a day.

---

## Goal

Write packet 4 of the
[plan's sequence](../reference/hotspot-magnet-plan.md#11-development-work-packets):
the navigation core, component B. It's one pure function, `navigate()`, plus
`isGeometricConnected()`, written by hand from the plan's §5.1–5.5 and §5.8.

A self-test check runs:
- every case of Appendix C;
- a fixed-seed property test of the reachability guarantee.

Nothing calls the core in play yet. With or without Hotspot Assist, a player
sees no change.

## Background

- **The contract** (plan §4.3, Appendix B; H17, H24):
  - **Signature:** `int navigate(const Common::Array<Graphics::HotspotInfo>
    &targets, int current, const Common::Point &from, Direction dir, bool
    repeat)`.
  - **Returns:** the index to select. To stay, it returns `current` itself;
    it returns −1 only for an empty list.
  - **It never activates anything.**
  - **It keeps no state** and names no engine type.
  - **No directions parameter** (H24: packet 16 adds one if it needs it).
- **The rules** (plan §5.1–5.5; H18, H19):
  - a strict half-plane of candidates, with a 45° tier first;
  - the score major² + 4·minor², in integers;
  - ties broken by major, then y, then x;
  - stay when nothing lies that way;
  - with no selection, the rules run from the cursor, else the nearest
    target is selected;
  - `HotspotInfo::type` is ignored;
  - `repeat` is handled as a press (H21).
- **The guarantee** (plan §5.8; H20):
  - **The check:** on each press the core checks whether the list's
    geometric press graph is strongly connected.
  - **The fallback:** if it isn't, left and right follow the reading-order
    cycle (32 px rows) for that list, and up and down stay geometric.
  - **No selection:** with no selection, a press is always geometric.
  - **The precondition:** distinct points (H22, the provider's job, WP-107).
- **The tests** (plan §5.8; H23). Phase 1 runs the core's cases in the
  engine's self-test, not CxxTest; CxxTest comes when the core moves to
  `engines/` (packet 15).
  - **Where they run:** the self-test runs its script checks when the
    `script` debug channel is at level 3 or more. That's the block
    `checkRoomSetup()` through `checkAllMovies()`, `terraglyph.cpp:134-153`
    at fork `55c8b6b32ae3`, read while drafting.
- **Where it lives** (H4): inside `engines/terraglyph/` for Phase 1, in its
  own namespace with no TerraGlyph type, so packet 15 can move it.
- **Hand-written** (plan §14.1). The C++ is written from §5's text. WP-091's
  scratch check was never committed and isn't a source for this packet.
- **Fork tip while drafting:** `55c8b6b32ae3`. The pre-flight re-pins.
- **Supersession check (2026-11-28).** WORK_INDEX has no other core or
  navigation implementation packet, and plan §11 names this as packet 4.
  WP-104 (TV theme, draft PR open) holds EC-015, so this packet takes WP-106
  and EC-016.

## Scope

### In scope

1. **The pre-flight** (required for `engines/terraglyph/**`). It covers:
   - the fork pin;
   - a fork worktree from `tools/New-ForkWorktree.ps1`;
   - the file names, the self-test call site and the risks.
2. **The core** in new files, for example `engines/terraglyph/hotspot_magnet.h`
   and `.cpp`, added to `engines/terraglyph/module.mk`:
   - `namespace HotspotMagnet` with `Direction`, `navigate()` and
     `isGeometricConnected()`, as declared in Appendix B;
   - one addition for the check, `geometricChoice(targets, from, dir)`,
     which gives 5.1's choice before the fallback. It's recorded in Appendix
     B as an addition;
   - every rule of §5.1–5.5 and the fallback of §5.8, exactly as written;
   - integer arithmetic only. Scores fit `int32` for coordinates 0–16383
     (§5.2); a debug assert checks that range;
   - no engine type, no global state, no allocation that outlives a call;
   - ScummVM's code formatting and its GPL header.
3. **The self-test check**, for example `checkMagnetCore()` in a new
   `magnet_check.cpp`, called with the other script checks:
   - **Appendix C, one-to-one: 264 `navigate()` expectations.** They are:
     - C1–C13's four-direction tables: 232;
     - C9's no-selection rows: 8;
     - C14's four presses from a, and its four from the cursor (10, 10): 8;
     - C15's grid: 16.
   - **Each expectation in three variants:** as given; with the list reversed
     (expecting index n − 1 − i); and with `repeat` true (expecting the same
     result). That's 792 checks.
   - **C9's ten "5.1 alone" cells** through `geometricChoice()`: 802 checks in
     all, and the log states the total.
   - **`isGeometricConnected()`:** false for C9, true for the rest.
   - **A property test with a fixed seed** (`Common::RandomSource`), in two
     tiers:
     - **The screen.** Thousands of random layouts of distinct on-screen
       points, 40–64 of them, run through `isGeometricConnected()` alone
       (O(4n²) each), to collect the rare layouts that need the fallback.
     - **The full check.** Every fallback layout collected, plus a few
       hundred others of 1–64 points, gets these checks:
       - the press graph from `navigate()` is strongly connected, and the
         same under the reversed list;
       - left and right follow reading order exactly when
         `isGeometricConnected()` is false;
       - up and down always equal `geometricChoice()`;
       - with no selection, from a grid of cursor positions including the
         screen's edges, each press selects a target.
     - **The empty list** returns −1.
     - **The log:** the seed, the layout counts, how many needed the
       fallback, and the time it took.
   - **Performance:** time a few thousand `navigate()` calls at 54 targets,
     and log the time per call. The check flags it if a call takes over
     1 ms (§5.7).
   - **The result:** one pass line with the counts. On a failure: each
     failing case with its layout, origin, direction, and expected and actual
     result, and the self-test fails.
4. **The engine's self-test passes** on both titles, with no new warnings.
   - **The baseline:** a self-test run at the pin before any change.
   - **The comparison:** every existing check's result matches it. The new
     timing lines are expected to vary between runs.
5. **The fork PR** against `scooby-engine`, merged by hand after CI passes.
   It's reviewed by `tools/Check-ScummvmStyle.ps1` once that tool is on main
   (it's in open PR #209 today).
6. **Records:**
   - the plan: §11 packet 4 marked done; §5.7's estimate replaced with the
     measured time; Appendix B with `geometricChoice()` and any other
     departure; a revision-history row;
   - this WP's §Result;
   - EC-016;
   - the WORK_INDEX row;
   - the `tv-dpad` note in `dashboard.json`.

### Out of scope

- **The provider**, the point search, the hover and cursor-at-point rules,
  the listing hook and the per-room check. That's
  [WP-107](WP-107-hotspot-magnet-provider.md).
- **The input adapter** (component C), the keymaps, the cursor adapter,
  activation and H21's 80 ms constant. Packet 6.
- **The selection's lifetime** (§4.4). Packet 7.
- **The Hotspot Assist option.** Packet 8.
- **Calling the core from play.** Nothing calls it until packet 6.
- **CxxTest** (H23). Packet 15.
- **Any change to the rules.** If the C++ shows a rule is ambiguous or wrong,
  the packet stops, records it, and raises it to Jeff as a plan correction.
  It doesn't pick an answer in code.

## Exit criteria

1. **Pre-flight.** It exists, with the pin, the file names and the call site.
2. **The core** implements §5.1–5.5 and §5.8 with the Appendix B signatures,
   plus `geometricChoice()`. It has no engine type, no floating point and no
   state.
3. **Appendix C passes:** all 802 checks, and the logged total is 802.
4. **The property test passes.** Its seed, its layout counts and its
   fallback count are in the log.
5. **Performance is measured.**
   - **Windows:** logged, with no call over 1 ms at 54 targets.
   - **The Raspberry Pi:** measured if it's set up (§5.7 assigns the Pi run
     to this packet). If it isn't, that deviation is recorded and packet 11
     measures it.
6. **The self-test passes on both titles** with no new warnings, and every
   existing check matches the pre-change baseline.
7. **No change in play.** A `git grep` of the fork shows `navigate()` called
   only from the check. No keymap, option or input path changes.
8. **The fork PR** is merged against `scooby-engine`, and the merge commit
   is recorded.
9. **The records are updated:**
   - plan §11 and §5.7, Appendix B and the revision history;
   - WORK_INDEX and `dashboard.json`;
   - this WP's §Result.

   The strict wiki build passes
   (`hugo --config ewiki/hugo.toml --minify --panicOnWarning`).

## Deliverables

- **Fork:**
  - `engines/terraglyph/hotspot_magnet.{h,cpp}`;
  - `engines/terraglyph/magnet_check.cpp`;
  - the `module.mk` lines and the self-test call.

  The pre-flight fixes the final names.
- **This repo:**
  - the pre-flight;
  - this WP, EC-016 and the WORK_INDEX row;
  - plan §11, §5.7, Appendix B and the revision history;
  - `dashboard.json`.

## Notes

- **Hand-written** (plan §14.1). Appendix B's declarations and §5's rules
  are the specification, not code to paste.
- **Integers on every platform.** The tie-break and the 45° boundary are
  exact comparisons. Keep them in integers so x86 and ARM agree (§5.2).
- **Cost of a whole graph.** `navigate()` re-runs the connectivity check on
  each call, so building one press graph costs O(16n³). That's fine in a
  room, but time the property test, especially in a debug build.
- **Fork safety.** Work in a fork worktree, and never switch branches in the
  shared `C:\dev\scummvm` checkout.
- **Build hint.** `New-ForkWorktree.ps1` still prints
  `--enable-engine=scooby`. Use `terraglyph`; the fix is in open PR #211.

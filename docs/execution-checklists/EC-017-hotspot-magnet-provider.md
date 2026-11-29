---
layout: default
title: "EC-017: Hotspot Magnet TerraGlyph provider run sheet"
---

# EC-017: Hotspot Magnet TerraGlyph provider — run sheet

**Paired WP:** [WP-107](../work-packets/WP-107-hotspot-magnet-provider.md)
**Purpose:** Run WP-107 in a fixed order, recording each step's outcome as
it's done.
**Status:** not started.

---

## Pre-flight

- [ ] WP-106 is ✅ in WORK_INDEX. WP-107 is 📝 Drafted on `main`, and nobody
      else holds it.
- [ ] Write `docs/reference/pre-flight-WP-107-<date>.md`. It records the fork
      pin, the files and the override recount, and settles every point of
      WP-107's "For the pre-flight":
  - the run state;
  - the openings;
  - the toolbar;
  - the runtime.
- [ ] Create a fork worktree with `tools/New-ForkWorktree.ps1`, building
      with `--enable-engine=terraglyph`.
- [ ] Before any fork change, run the self-test on both titles at the pin and
      keep the logs as the baseline.

## Step 1 — Geometry (time-box: 2:00)

- [ ] `Room::getHitBox()`: the polygon box, or the union of the cels.
- [ ] The point search and the cache:
  - centre first, then 4 px rings;
  - the point is on screen and hit-tests to the sprite;
  - each cached point is re-checked at every rebuild.

**Outcome:**

## Step 2 — The filter and the hooks (time-box: 2:00)

- [ ] §4.6's rules 1–5, with H7's kinds, the click gate, and toolbar
      sprites that have a click index.
- [ ] The three target hooks on `RoomClass`: `addNavTargets()`,
      `isNavTargetValid()` and `navTargetAt()`. No other hook is declared.
- [ ] `ButtonRoom` and Wizard's Rule implement them.

**Outcome:**

## Step 3 — The click audit (time-box: 3:00)

- [ ] Re-grep `bool click(int sprite) override` at the pin and record the
      count. It was 32 in 28 headers at `55c8b6b32ae3`.
- [ ] Give each override one of WP-107 item 6's four verdicts. Add the hook
      for each "hook added", add a §6.8 row for each cursor-mode room, and
      raise each "Jeff decides" to Jeff.
- [ ] The table goes in WP-107's §Result as each verdict is made.

**Outcome:**

## Step 4 — One target per interaction, and the entry points (time-box: 1:30)

- [ ] Merge class targets with room sprites, and toolbar sprites by click
      index.
- [ ] Resolve other collisions in list order by the next grid point. The
      moved point still hit-tests, stays on screen, and makes no new
      collision.
- [ ] `listTargets()`, the `getHotspotPositions()` and `hotspotDirty()`
      overrides, `targetAt()`, and the `current` decision of §5.5. The last
      two go in Appendix B as additions.

**Outcome:**

## Step 5 — The checks (time-box: 3:30)

- [ ] The listing hook (§12.7) for every room of both titles, after the
      opening. It covers every failure condition and list of WP-107 item 9,
      plus the overrides' asserts.
- [ ] The `current` decision's cases (WP-107 item 10).
- [ ] The per-room check (§5.8):
  - the states: as started, and with the toolbar open where it can open;
  - the press graph and strong connectivity;
  - the fallback rooms named;
  - the two orders, by identity;
  - the no-selection grid with edges;
  - the pass and failure reports.
- [ ] Check the listing for the menu rooms' buttons and Wizard's Rule's six
      bottles.
- [ ] Each unpointed sprite and each empty list gets its reason. Ask Jeff to
      decide each.
- [ ] Run on both titles. Fix the provider for each failure the rules
      explain; raise any they don't to Jeff.

**Outcome:**

## Step 6 — Build, PR, records (time-box: 1:00)

- [ ] Build clean. Self-test on both titles: the new checks pass, and every
      existing result matches the baseline.
- [ ] No change in play: no cursor moves, nothing new draws, and no input
      path changes.
- [ ] The fork PR against `scooby-engine`, with the style check if it's on
      main. Merged by hand after CI passes, and the merge commit recorded.
- [ ] Plan:
  - §11 packet 5 ✅;
  - §5.8's fallback rooms;
  - §6.8's new rows;
  - Appendix B's additions;
  - a revision-history row.
- [ ] WP-107 §Result (with the audit and the room results), WORK_INDEX ✅,
      and the `tv-dpad` note. The strict wiki build passes.

**Outcome:**

---

## Definition of done

Every step's outcome is recorded, every WP-107 exit criterion is met with
its evidence, and the fork PR is merged.

## Out-of-scope captures

(none yet)

---
layout: default
title: "EC-016: Hotspot Magnet navigation core run sheet"
---

# EC-016: Hotspot Magnet navigation core — run sheet

**Paired WP:** [WP-106](../work-packets/WP-106-hotspot-magnet-core.md)
**Purpose:** Run WP-106 in a fixed order, recording each step's outcome as
it's done.
**Status:** not started.

---

## Pre-flight

- [ ] WP-106 is 📝 Drafted on `main`, and nobody else holds it: no open PR,
      branch or worktree names it.
- [ ] Write `docs/reference/pre-flight-WP-106-<date>.md`:
  - the fork pin;
  - the file names;
  - the self-test call site;
  - how the check is reached (`script` channel, level 3);
  - the risks.
- [ ] Create a fork worktree with `tools/New-ForkWorktree.ps1`, building
      with `--enable-engine=terraglyph` (the script's hint says `scooby`;
      PR #211). Never switch branches in `C:\dev\scummvm`.
- [ ] Before any fork change, run the self-test on both titles at the pin and
      keep the logs as the baseline.

## Step 1 — The core (time-box: 2:00)

- [ ] `HotspotMagnet::Direction`, `navigate()` and `isGeometricConnected()`,
      as declared in Appendix B, plus `geometricChoice()` for the check.
- [ ] §5.1 steps 1–7 in order: the origin, the strict half-plane, the
      tiers, the score, the tie-break, stay, and the fallback.
- [ ] §5.5's no-selection rule: geometric from the cursor, else the nearest.
- [ ] §5.8's check and reading order (32 px rows, cyclic left and right; up
      and down stay geometric).
- [ ] Integers only, with a debug assert that coordinates are in 0–16383.

**Outcome:**

## Step 2 — The self-test check (time-box: 1:30)

- [ ] Appendix C transcribed one-to-one: 264 `navigate()` expectations
      (232 + 8 + 8 + 16, as WP-106 item 3 breaks them down).
- [ ] Each run three ways (as given, reversed, repeat true): 792 checks.
      Plus C9's ten "5.1 alone" cells through `geometricChoice()`, for 802 in
      all, and the logged total is 802.
- [ ] `isGeometricConnected()` checked on C1–C15.
- [ ] The two-tier property test:
  - thousands of layouts screened with `isGeometricConnected()`;
  - the full checks on every fallback layout found and on a few hundred
    others: strong connectivity, order, reading order exactly when needed,
    up and down equal to `geometricChoice()`, and the no-selection grid with
    edges;
  - the empty list;
  - the seed, the counts, the fallback count and the time logged.
- [ ] The timing at 54 targets, flagged if a call takes over 1 ms.
- [ ] Wired in with the other script checks (`script` channel, level 3).
**Outcome:**

## Step 3 — Build, self-test, PR (time-box: 1:00)

- [ ] Build clean, with no new warnings.
- [ ] Self-test on *Showdown* and *Phantom*: the new check passes, and every
      existing result matches the baseline. The new timing lines may vary.
- [ ] `git grep` the fork: `navigate()` is called only from the check.
- [ ] Timing on Windows, and on the Pi if it's set up. If it isn't, record
      the deviation from §5.7 and hand it to packet 11.
- [ ] The fork PR against `scooby-engine`, with the style check. Merged by
      hand after CI passes, and the merge commit recorded.

**Outcome:**

## Step 4 — Records and close (time-box: 0:30)

- [ ] Plan: §11 packet 4 ✅, §5.7's estimate replaced with the measured time,
      Appendix B with `geometricChoice()` and any other departure, and a
      revision-history row.
- [ ] WP-106 §Result: each exit criterion with its evidence.
- [ ] WORK_INDEX row ✅, and the `tv-dpad` note.
- [ ] The strict wiki build passes.

**Outcome:**

---

## Definition of done

Every step's outcome is recorded, every WP-106 exit criterion is met with
its evidence, and the fork PR is merged.

## Out-of-scope captures

(none yet)

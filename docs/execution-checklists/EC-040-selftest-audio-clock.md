---
layout: default
title: "EC-040: WP-166 self-test audio clock run sheet"
---

# EC-040: WP-166 The self-test's audio clock — run sheet

**Paired WP:** [WP-166](../work-packets/WP-166-selftest-audio-clock.md)
**Purpose:** Run WP-166 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** in progress 2026-12-19; D1 = A.

---

## Pre-flight

- [x] WP-166 and EC-040 are free: no other PR, branch or worktree in this
      repo or the fork names them. Reserved on branch
      `wp-166-selftest-audio-clock` (`928484f`).
- [x] Step 0's numbers in.
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-166](../reference/pre-flight-WP-166-2026-12-19.md)).
- [x] D1 decided by Jeff: A.
- [ ] With A or F: at least 1 GB free on C:, and a fork worktree from
      `tools/New-ForkWorktree.ps1` off `scooby-engine` at `2c48b4f63f` or
      later. `C:\dev\scummvm` and `C:\dev\scooby-engine` stay untouched.

With D1 = B, skip to Step 4: only the docs PR's merge is left.

## Step 0 — Measure the probe (time-box: 0:20, most of it two gate runs)

The probe is the local worktree `wp-166-audio-clock-probe` (§Scope A,
unpushed). Its runs need Jeff's go: they run an unreviewed engine build
whose Gen 1 self-test uses ScummVM's default save folder.

- [x] Two local runs of `tools/Invoke-SelfTest.ps1 -Title all` on the
      probe build, with `-GameRoot C:\terraglyph-ci\games -AcceptChanges`,
      against `2c48b4f63f`'s baseline.
- [x] The two runs' normalized logs are byte-identical. Their raw lip-sync
      lines match too (rule 3 hides them in the normalized log).
- [x] The moved lines counted by class (lip sync, scene ticks, refusals,
      others), each with its reason.
- [x] Wall time per title, against `2c48b4f63f`'s.

**Outcome:** 2026-12-19, Jeff's go. Both runs PASS with byte-identical
normalized logs and raw lip-sync lines for all three titles; every check
ends with 0 failed and 0 stuck. Wall time: *Showdown* 101 and 92 s,
*Phantom* 93 and 90 s, *Jinx* 44 and 38 s, no more than without the clock.
Moved lines: *Showdown* 22,775 changed and 2,633 added, *Phantom* 1,816
and 1,002, *Jinx* none. By class, in WP-166 §Background: lip-sync lines
(*Showdown* 21,961 → 1,668), the music group's next track, the four-stream
refusals (no `Global.WRONG*` one left), and the lines that follow a clip's
end.

## Step 1 — The engine (time-box: 0:20)

- [ ] `Sound::setTickClock()`, `tickClock()` and the tick-counted elapsed
      time (WP-166 §Scope 1–3; with F, `tickClock()` pulls nothing).
- [ ] `run()` turns the clock on before the first Gen 1 check and off after
      `self-test done`.
- [ ] `tickClock()` once a tick in every path §Scope 5 lists.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings in `engines/terraglyph/`.
- [ ] The direct-file-API grep finds nothing.

**Outcome:**

## Step 2 — The checks (time-box: 0:15, and about 7 minutes a gate run)

- [ ] Two local gate runs with `main`'s script, against `2c48b4f63f`'s
      baseline with `-AcceptChanges`: byte-identical normalized logs for
      *Showdown* and *Phantom*; every check ends with 0 failed and 0
      stuck; *Jinx* unchanged.
- [ ] Wall time at most 25% over `2c48b4f63f`'s.

**Outcome:**

## Step 3 — The docs

- [ ] `docs/reference/self-test.md`: the clock, and each class of moved
      line named with its reason.
- [ ] WP-166's Result.

**Outcome:**

## Step 4 — The PRs

- [ ] With A or F: fork PR opened. Its check needs Jeff's accept run, and
      its normalized logs match Step 2's.
- [ ] Docs PR opened.
- [ ] Jeff merged them.

**Outcome:**

## Definition of done

- Every step's outcome is recorded above.
- WP-166's exit criteria for the chosen answer are all met, or each unmet
  one is named with its reason.
- WP-166 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- Removing rules 3 and 8 once the clock is in: a baseline reset of its
  own (WP-166 §Out of scope).
- *Jinx*'s scenes ask `_mixer` directly; the same clock would fit them if a
  line ever drifts.
- An idle `-Title all` run on 2026-12-19 added one *Phantom* line,
  `Backward seeking in GZipReadStream detected`, in the Sign In room. It
  is in none of the 24 saved baselines. It's an added line, which doesn't
  fail the gate.

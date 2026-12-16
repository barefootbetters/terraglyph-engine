---
layout: default
title: "EC-035: WP-161 Jinx films run sheet"
---

# EC-035: WP-161 *Jinx*'s films — run sheet

**Paired WP:** [WP-161](../work-packets/WP-161-jinx-films.md)
**Purpose:** Run WP-161 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not started.

Decision D1 is the WP's, not this sheet's. The time-boxes are the executing
session's own time, set from WP-159's.

---

## Pre-flight

- [ ] WP-161 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight run, verdict READY
      ([pre-flight-WP-161](../reference/pre-flight-WP-161-2026-12-15.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms` and the four film archives;
  - the type block and the chunks;
  - the decode of all 81 films;
  - the sound tracks and the timing;
  - how a sequence plays a film, and what Escape does;
  - two damaged copies, byte by byte;
  - the lines that change.
- [ ] At least 1 GB free on C:.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds WP-160's merge, and the game files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 0:10)

- [ ] `docs/formats/mmfw-films.md`, each fact with its address, and hex from
      *Jinx*. The films' Unknowns out of `mmfw-container.md`, and
      `mmfw-scripts.md` updated.
- [ ] The details the pre-flight leaves to Step 1, settled or named.
- [ ] `Get-MmfwFilm.ps1`: 0 faults over *Jinx*'s 76 films and Activity
      Challenge's 5.
- [ ] The probe shown to fail on both damaged copies.

**Outcome:**

## Step 2 — The engine (time-box: 0:15)

- [ ] `mmfw_film`: the type block, the frames and the sound tracks, read
      from the archive as they play.
- [ ] Op 4 plays the film and waits. A film that can't play warns, and the
      sequence goes on.
- [ ] The room and the toolbar hidden while a film or op 5's animation
      plays.
- [ ] Escape, per D1.
- [ ] `film_info` and `film_play`.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:**

## Step 3 — The checks (time-box: 0:15)

- [ ] At `resource` level 3, the 76 film lines equal the probe's CSVs.
- [ ] The scripted passes, as WP-161 §Scope 8 lists. The Escape check shown
      to fail with the silent run left out.
- [ ] The two damaged copies: each warns naming the film, the sequence goes
      on, and nothing crashes.
- [ ] Earlier lines unchanged, but for the pre-flight's F9.
- [ ] Frames of the opening looked at, kept local.
- [ ] The real loop driven once, with a film and Escape in it, before Jeff's
      launch.
- [ ] Jeff at a normal launch (WP criterion 6), told the exact steps.
- [ ] The direct-file-API grep finds nothing.

**Outcome:**

## Step 4 — The PRs (time-box: 0:10, and about 7 minutes for each gate run)

- [ ] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named. *Jinx*'s run time recorded.
- [ ] First docs PR: the format page and the probe.
- [ ] Fork PR opened.
- [ ] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      the pre-flight's lines, accepted by Jeff with an accept run. The
      self-hosted runner must be online.
- [ ] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:**

## Definition of done

- Every step's outcome is recorded above.
- WP-161's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-161 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- The finale (scene 6), whose ten sequences play 21 of the films.
- The rooms the other films belong to.
- A skip for the TV remote, which has no Escape.

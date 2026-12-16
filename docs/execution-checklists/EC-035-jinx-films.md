---
layout: default
title: "EC-035: WP-161 Jinx films run sheet"
---

# EC-035: WP-161 *Jinx*'s films — run sheet

**Paired WP:** [WP-161](../work-packets/WP-161-jinx-films.md)
**Purpose:** Run WP-161 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** done 2026-12-16.

Decision D1 is the WP's, not this sheet's. The time-boxes are the executing
session's own time, set from WP-159's.

---

## Pre-flight

- [x] WP-161 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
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
- [x] At least 1 GB free on C:.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds WP-160's merge, and the game files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 0:10)

- [x] `docs/formats/mmfw-films.md`, each fact with its address, and hex from
      *Jinx*. The films' Unknowns out of `mmfw-container.md`, and
      `mmfw-scripts.md` updated.
- [x] The details the pre-flight leaves to Step 1, settled or named.
- [x] `Get-MmfwFilm.ps1`: 0 faults over *Jinx*'s 76 films and Activity
      Challenge's 5.
- [x] The probe shown to fail on both damaged copies.

**Outcome:** done 2026-12-16. Docs worktree on `wp-161-jinx-films-format`; fork
worktree `wp-161-jinx-films` from #148's merge `f7207594ec`. The probe: 81
films, 0 faults; bad-delta and bad-track each fail naming `Intro_01c.flm`,
exit 1. The pre-flight's five open details:

- **The 1,500** is how late the picture may run, in ms, before the sounds
  stop. The 500 is a data rate. F4 had these the wrong way round.
- **Behind a see-through pixel:** still unknown, named on the page. The
  engine shows black.
- **The cursor over a film:** probably shows (Inferred). The engine shows it.
- **When Escape cuts a line,** each of the gang goes to label 2.
- **When the engine is late,** the film waits for its sound (WP §Result).

Docs [#453](https://github.com/barefootbetters/terraglyph-engine/pull/453).

## Step 2 — The engine (time-box: 0:15)

- [x] `mmfw_film`: the type block, the frames and the sound tracks, read
      from the archive as they play.
- [x] Op 4 plays the film and waits. A film that can't play warns, and the
      sequence goes on.
- [x] The room and the toolbar hidden while a film or op 5's animation
      plays.
- [x] Escape, per D1.
- [x] `film_info` and `film_play`.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** done 2026-12-16. `MmfwFilms`, `MmfwFilmReader` and
`MmfwFilmPlayer` are in `mmfw_film`; op 4's wait and Escape in
`mmfw_sequence` and `mmfw_room`. `mmfw_sound` needed no change. TerraGlyph-only
build: exit 0, no warning or error lines.

## Step 3 — The checks (time-box: 0:15)

- [x] At `resource` level 3, the 76 film lines equal the probe's CSVs.
- [x] The scripted passes, as WP-161 §Scope 8 lists. The Escape check shown
      to fail with the silent run left out.
- [x] The two damaged copies: each warns naming the film, the sequence goes
      on, and nothing crashes.
- [x] Earlier lines unchanged, but for the pre-flight's F9.
- [x] Frames of the opening looked at, kept local.
- [x] The real loop driven once, with a film and Escape in it, before Jeff's
      launch.
- [x] Jeff at a normal launch (WP criterion 6), told the exact steps.
- [x] The direct-file-API grep finds nothing.

**Outcome:** done 2026-12-16. 76 of 76 film lines equal the probe's CSVs.
`films pass: closed, 9 escapes, 0 failed`; with the silent run left out,
`5 failed`. Both damaged copies warn naming the film, go on, and reach
`self-test done`. Escape in the clue's film was not enough of a check: that
sequence gives its clue before the film. Three more of the game's sequences
were added, which give a flag, an item or a clue after theirs.

The real window was driven twice by a temporary build, not committed, its
sound written to a file. The first drive found `seq_play` losing a long
sequence to the idle timer, fixed. The second ran the clue's film to the
board, a pause and a stall of 4 seconds each, and Escape by key messages to
the window. The recorded sound matches the probe's tracks, film by film, and
stays with the picture after the pause and the stall. Frames from both
drives looked at, kept local. Jeff at a launch: "It all worked", "Yes, saw
and heard it"; its log was deleted unread (WP-161 §Result). The
direct-file-API grep finds nothing.

## Step 4 — The PRs (time-box: 0:10, and about 7 minutes for each gate run)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named. *Jinx*'s run time recorded.
- [x] First docs PR: the format page and the probe.
- [x] Fork PR opened.
- [x] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      the pre-flight's lines, accepted by Jeff with an accept run. The
      self-hosted runner must be online.
- [x] Jeff merged it.
- [x] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** done 2026-12-16 but this PR's merge. Local gate against WP-160's
run (`f7207594ec`): Showdown 101 s and Phantom 82 s, 0 changed, 0 added.
*Jinx* 35 s, 96 changed, 3,758 added; WP-161 §Result names them. Fork
[#150](https://github.com/barefootbetters/scummvm/pull/150): the push run
(49789452299) failed on *Jinx*'s changed lines, as expected, and Jeff's
accept run (49796541960) passed on all three. Merged: docs `3466486`, fork
`0695434e9e`.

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
- The engine's loops used one whole core. This sheet first blamed a covered
  window, which was wrong: it happened whenever the picture didn't change,
  open or covered. The 60 fps limiter turned itself off because vsync was
  on, and ScummVM only swaps, and so waits for vsync, when the screen has
  changed. Traced 2026-12-16, and fixed in fork
  [#155](https://github.com/barefootbetters/scummvm/pull/155).

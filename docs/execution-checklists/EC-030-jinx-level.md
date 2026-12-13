---
layout: default
title: "EC-030: WP-156 Jinx Level scene run sheet"
---

# EC-030: WP-156 *Jinx*'s Level scene and the new mystery — run sheet

**Paired WP:** [WP-156](../work-packets/WP-156-jinx-level.md)
**Purpose:** Run WP-156 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** done 2026-12-13, but the console at a launch (Step 3).

Decisions D1 and D2 are the WP's, not this sheet's. Where a step depends on
one, it names it.

---

## Pre-flight

- [x] WP-156 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md) (2026-12-13).
- [x] Pre-flight run, verdict READY once WP-155's fork PR is merged
      ([pre-flight-WP-156-2026-12-13](../reference/pre-flight-WP-156-2026-12-13.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP` and `Mummy.MMA`;
  - the click (F1) and the mystery's steps in order (F2);
  - the generator and the decks (F3);
  - the clues and suspects, with enough clues at every level (F4);
  - the music (F5) and the seeds in the self-test (F6);
  - the two damaged copies, byte by byte, both past byte 5,000 (F7);
  - the lines that change (F8).
- [x] Fork [barefootbetters/scummvm#140](https://github.com/barefootbetters/scummvm/pull/140)
      (WP-155) reads `MERGED`.
- [x] At least 1 GB free on C:.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds #140's merge, and the four files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 1:00)

- [x] `LevelScene`, `ClueList`, `ClueInformation`, `SuspectList` and
      `SuspectInformation` in `mmfw-scripts.md`, each field with its
      address. The scene's buttons, voices and click (F1); the mystery
      (F2); the generator and decks (F3); the `Culprit` key. Hex from
      *Jinx*, and Activity Challenge's `LevelScene`.
- [x] `Get-MmfwScript.ps1` shows the five types with `-Name`, and checks
      them: references land and name the right type, suspects 0–5 with a
      `SuspectInformation`, level rules 0–2, enough clues at every level
      (F4). 0 faults on *Jinx* and Activity Challenge.
- [x] Under D1 (a): the probe recomputes a mystery from a level and its
      seeds.
- [x] The probe shown to fail on both of F7's damaged copies.

**Outcome:** done 2026-12-13. Docs worktree `wp-156-jinx-level-exec` from
`main` `94527a3`; fork worktree `wp-156-jinx-level` from #140's merge
`0356b15fbd`; 34.8 GB free. The four game files' SHA-256 equal the
pre-flight's. The format page gains the five types, scene 3 and scene 12's
rows, and a section on the mystery. The probe checks the five types: *Jinx*
37 of 37 Level objects, 727 references landed, 0 faults; Activity
Challenge 1 of 1, 446, 0 faults; *Case File #1* 0 of 0, 274, 0 faults.
`-Name` works for `theLevelScene`, `theClues`, `photoClue` and
`helmutSuspect`. `-Mystery 1 -Seeds 11,22,33,44,55 -Culprit SUSPECT_JOSEPH`
prints a mystery, exit 0. bad-voice fails naming `theLevelScene` and
member 1305; bad-clue naming `theClues` and object 1432, a `Picture`; exit
1 for each. Seven clues' sounds are past `Mummy.MMA`'s last member in the
game's own file; the probe notes them, a deviation from WP-156 §Scope 2.

## Step 2 — The mystery (time-box: 1:30)

- [x] `mmfw_mystery`: the generator and the decks as F3 says, and F2's
      steps in order, per D1. Seeds from the engine's `RandomSource` under
      D1 (a).
- [x] The `culprit` setting per D2.
- [x] The save holds slots 3 and 7–20, and reads them back.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** done 2026-12-13. `mmfw_mystery.{h,cpp}` holds the
Park–Miller generator with its shuffle table, the decks, and `0x4013E0`'s
steps; the seeds come from the engine's `RandomSource` in F3's order. The
`culprit` key is matched exactly, so an unknown name or another case draws.
The pass reads every save back with slots 3 and 7–20 equal. `make exit 0`,
no error or warning lines in `make.log`.

## Step 3 — The Level scene (time-box: 2:00)

- [x] Scene 3 in `runGen2()`: the background, the three buttons and their
      voices; the Sign In music still playing; the volumes ScummVM's.
- [x] The click: slot 3, the wait cursor, no more clicks, the mystery, the
      save, then a warning naming scene 12, the Game Center, and the menu,
      signed in.
- [x] At `resource` level 3, the lines for the five types equal the
      probe's.
- [x] The scripted pass at `graphics` level 3, as WP-156 §Scope 6 lists:
      each voice, a mystery at each level checked against every rule, the
      save read back, every player deleted. Shown to fail with the level
      rule reversed.
- [x] Under D1 (a), the probe recomputes each of the pass's mysteries from
      its logged seeds. Under D2 (a), each `culprit` name gives that
      culprit.
- [x] F7's two copies: each warns naming the object, and the scene still
      works without crashing.
- [x] WP-152's to WP-154's lines unchanged; WP-155's change only as F8
      says.
- [ ] `mms_info` shows the five types; `mystery` prints the player's
      mystery. Run at Jeff's launch, since the console needs a window.
- [x] Jeff at a normal launch (WP criterion 7).
- [x] The direct-file-API grep finds nothing.

**Outcome:** done 2026-12-13 but the console. 37 of 37 `level` lines equal
the probe's `level.csv`. The pass logs `level scene: closed, 0 saved
players; 18 events, 0 failed`: voices 497, 495 and 496; nine mysteries
(one drawn at each level, five culprits set, `SUSPECT_helmut` drawn), each
keeping the rules and read back. The probe replays all nine from their
seeds, 0 differ. With the level rule reversed, `2 failed`; restored and
rebuilt. bad-voice warns naming Spooky's voice and opens the scene with 2
of 3 voices; bad-clue warns that clue 0 is left out and draws from the
rest; both reach `self-test done`. The grep, case-sensitive, finds
nothing. Jeff's launch, 2026-12-13 ("level scene opened and voices
played"): new players `fred` and `cat` reached scene 3, the three voices
played, each click drew a mystery the probe replays exactly, warned of
scene 12 and returned to the menu signed in. The console commands weren't
run. `console.h` declares `mystery` and isn't on the scope lock.

## Step 4 — The PRs (time-box: 0:45)

- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named. *Jinx*'s run time recorded.
- [x] First docs PR: the format page and the probe.
- [x] Fork PR opened.
- [x] Its `terraglyph-selftest` check is green, with *Jinx* changing only
      F8's lines, accepted by Jeff with an accept run. The self-hosted
      runner must be online.
- [x] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** done 2026-12-13 but this PR's merge. Local gate against
WP-155's run: Showdown 72 s and Phantom 71 s, 0 changed, 0 added; *Jinx*
18 s, 10 changed and 1,391 added. The ten are F8's: five `to scene 3, not
built: the main menu; scene 8, previous 3` lines, now `to scene 3; scene
3, previous 5`, and the five that follow, now `previous 3`. Docs
[#438](https://github.com/barefootbetters/terraglyph-engine/pull/438)
merged (`8e4b953`). Fork
[#141](https://github.com/barefootbetters/scummvm/pull/141): Jeff's
accept run 49128418231 passed and recorded the change, then the push run
49128152730 passed (Showdown 202,509 lines, Phantom 200,183, *Jinx*
45,937). Jeff merged it (`112987aba5`). This closing PR is the last box.

## Definition of done

- Every step's outcome is recorded above.
- WP-156's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-156 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- `Get-MmfwScript.ps1`'s comment help doesn't parse with `Get-Help`; `main`
  before WP-156 fails the same way.
- Scene 12, the Game Center: where every player goes after Sign In and the
  Level scene.

---
layout: default
title: "WP-166: The self-test's audio clock (Gen 1)"
---

# WP-166: The self-test's audio clock (Gen 1)

**Status:** ✅ Done 2026-12-19, D1 = A (Jeff). Fork PR [barefootbetters/scummvm#166](https://github.com/barefootbetters/scummvm/pull/166) merged as `5d7f10a5dc`; docs #468 as `0b0398a`. Pre-flight [READY](../reference/pre-flight-WP-166-2026-12-19.md).
**Phase:** 5 (tooling: the self-test gate)
**Depends on:** WP-147 ✅ (the gate)
**Unblocks:** nothing named. A gate that doesn't fail on a slow runner.
**Companion EC:** [EC-040](../execution-checklists/EC-040-selftest-audio-clock.md)
**Pre-flight:** Yes. With D1 = A or F the packet changes code under `engines/terraglyph/` and moves baseline lines.
**Targets generation(s):** Gen 1, *Showdown in Ghost Town* and *The Phantom Knight*. Gen 2 is out of scope (§Out of scope).
**Estimated effort:** With A or F, one session of about an hour, then an accept run and Jeff's merges. With B, none: this draft's docs PR is the packet.

---

## Goal

The Gen 1 self-test sees the same audio on every machine. Today its checks
run in game ticks, but the clips play on the audio device's mixer, which
ends them in wall-clock time. So what a check logs depends on how fast the
machine runs it. This packet puts the self-test's sound on a clock of its
own, or records why not.

## Background

**How the self-test keeps time.** The game owes 36 ticks a second
(`Room::kTicksPerSecond`; the real loop runs `elapsed * 36 / 1000` ticks,
`terraglyph.cpp` near line 4607). The self-test runs its ticks back to back,
as fast as the machine goes: `tickOnce()` (most room checks, the magnet,
the chases, the story), and loops of their own in `checkAllExits`,
`checkAllClickables`, `checkAllInventory` and `checkAllHints` (each a
`Ticker`), `checkAllRooms`, `checkMusicFade` and `idle_check.cpp`.

**Where the wall clock gets in.** `Sound` (`audio/sound.cpp`) asks the
device's mixer about every clip:

| Query | What it decides | Mixer call |
|---|---|---|
| `streamsPlaying()` | a voice or music clip is refused with four streams playing (`play()`) | `isSoundHandleActive` |
| `isClipPlaying()`, `isPlaying()` | a character stops talking (`Character::update()`); a scene, menu, Sign In, the accusation, Brad, Ewan and others move on | `isSoundHandleActive` |
| `getLipShape()`, `getClipMillis()`, `getElapsedMillis()` | the mouth shape; how far into a clip | `getElapsedTime`, which adds the wall-clock time since the mixer's last mix (`Channel::getElapsedTime()`, `audio/mixer.cpp` line 778) |

The device pulls samples in real time, so a check that runs many ticks in a
few milliseconds sees almost no audio time pass. The logs agree. In an idle
local run of `2c48b4f63f`, *Phantom*'s lip-sync lines are at byte 0 in
3,789 of 3,805; *Showdown*'s are at byte 0 in 3,854, bytes 1–4 in 4,675
and bytes 5–19 in 13,432. The gate is deterministic only while a check's
wall time stays well under its clips' lengths.

**Where it broke.**

- 2026-12-08: *Phantom*'s empty-snack-box hint line found 0 to 4 streams
  busy, left over from the check before, and failed every PR's check. Fork
  `2266816ca5` stops all sound before each check.
- 2026-12-19: the push check of `2c48b4f63f` (run 50529059312) failed twice
  and then passed. The inventory check's wrong-item lines are 1.4–1.9 s
  clips, and a slow run let one end. #467 adds noise rule 8, which writes a
  played wrong-item line and a refused one the same way.
- The same day, locally: a *Phantom* run slowed to 653 s (CI takes
  95–125 s) also drifted in the music group's next track (`Group1_N.Music`),
  Brad's armor pile (`Brad.Armor.N`) and Ewan's notebook pages
  (`Ewan.NOTEBOOKPAGEN_*`), about 490 changed lines. Runs at 287 and 301 s
  passed with rule 8.

**A probe of A (2026-12-19).** A local, unpushed fork worktree
(`wp-166-audio-clock-probe`, off `2c48b4f63f`) has §Scope A in about 75
lines. Its TerraGlyph-only build has 0 errors and 0 warnings. Two idle
`-Title all` runs of it, with `main`'s script against `2c48b4f63f`'s
baseline:

- **Deterministic.** The two runs' normalized logs are byte-identical for
  all three titles, and so are their raw lip-sync lines, which rule 3 hides.
- **No cost.** *Showdown* took 101 and 92 s, *Phantom* 93 and 90 s, *Jinx*
  44 and 38 s. The gate takes 95–125 s a title without the clock.
- **Every check passes.** 0 failed and 0 stuck, as in the baseline. *Jinx*
  is unchanged.
- **Lines that move** (against the baseline, `main`'s rules):

| Class | *Showdown* | *Phantom* | Why |
|---|---|---|---|
| Lip-sync lines, one a tick while a character talks | 21,961 → 1,668 | 3,805 → 2,944 | A line lasts its length in ticks, so a character stops talking when the game's would |
| The music group's next track (`music group N:`, `play GroupN_N.Music`, its file open) | about 2,100 a side | about 670 a side | A track ends after its length, so the next starts at another tick |
| Four-stream refusals | 15 → 6 | 20 → 4 | Earlier lines end in game time. No `Global.WRONG*` line is refused, so rule 8 matches nothing |
| Lines that follow a clip's end | Boot Hill's digging scenes and the fades, moved | the drawbridge, Brad's armor pile, the fades, moved; 15 more Wizard's Rule Room beats (275 → 290) | A check that waits for a line to end now sees it end |

*Showdown* changes 22,775 baseline lines and adds 2,633; *Phantom*
changes 1,816 and adds 1,002.

## Scope

What is in scope depends on D1.

### In scope with D1 = A (a game clock)

**A. The engine (fork, `engines/terraglyph/` only).**

1. `Sound::setTickClock(bool)`. On: `Sound` plays through an
   `Audio::MixerImpl` of its own (44,100 Hz, stereo) that no device pulls.
   Off: back to the device's mixer. Each switch stops all sound first.
2. `Sound::tickClock()` pulls one tick of samples from that mixer:
   44,100 / 36 = 1,225 frames. Clips then end after their length in ticks.
3. With the clock on, a clip's elapsed time is counted in ticks since it
   started (`Channel::startTick`), not read from the mixer, which would
   add wall-clock time. `getElapsedMillis()`, `getClipMillis()` and
   `getLipShape()` all use it.
4. `TerraglyphEngine::run()` turns the clock on before the first Gen 1
   check and off after `self-test done`. The game itself runs on the
   device's mixer as before.
5. Every self-test tick path calls `tickClock()` once a tick:
   `tickOnce()`, the two `Ticker::tick()`s, the loops in `checkAllExits`
   and `checkAllClickables`, and `idle_check.cpp`. `checkAllRooms` ticks
   only the rooms' pictures, `checkMusicFade` only the fade counter, and
   the story check's music turns stop each clip, so none needs it.

**B. The docs (this repo).**

6. `docs/reference/self-test.md`: the clock described, and every class of
   moved line named, with its reason. Rules 3 (lip-sync position) and 8
   (wrong-item lines) stay: with the clock they rewrite text that no longer
   varies, and nothing is lost but the comparison of what they hide.
   Removing them is a follow-up (§Out of scope).

### In scope with D1 = F (a frozen clock)

As A, but `tickClock()` pulls nothing and elapsed time stays 0. No clip in
the self-test ever ends on its own; only a stop ends it. Rules 3 and 8
stay, as with A.

### In scope with D1 = B

Nothing more. Rule 8 and the stop before each check stay. A drift that
shows up on CI gets its own rule, as rule 8 did. WP-166 closes when the
draft's docs PR merges.

### Out of scope

- Gen 2 (*Jinx*). Its scenes use `_mixer` directly (Sign In's line, the
  clicks, the music). None of its lines has drifted. A packet of its own if
  one does.
- The films' sound, which plays through the video decoder on the device's
  mixer (`movies/movie.cpp`).
- How the game sounds in play. The device's mixer and its timing are
  unchanged outside the self-test.
- Removing rules 3 and 8. The saved baselines are stored normalized, so
  dropping a rule makes every one of them differ, and builds without the
  clock would vary again on the text the rule hides. It needs a baseline
  reset of its own, after this packet's merge.

## Decisions

**D1. The self-test's audio clock.** Decided 2026-12-19 by Jeff: **A**.

- **A. A game clock** (§Scope A). A clip lasts its length in ticks, as in
  the game at 36 ticks a second, so a check sees a line end when the game
  would. Deterministic on any machine. Cost: one session; one accept run,
  with lines moving in both Gen 1 titles; some mixing time in each run.
- **F. A frozen clock** (§Scope F). Deterministic, and nearer today's logs:
  *Phantom*'s lip-sync positions are already almost all at byte 0.
  *Showdown*'s aren't, so its lines move too. No check sees a clip end on
  its own, so code that runs when a line ends goes unchecked unless a check
  stops the clip: a character with lip sync talks until then
  (`getLipShape()` stays at byte 0). Cost: as A, without the mixing.
- **B. Leave it** (§Scope B). Cost: none now. A slow runner can still fail
  the gate on a check rule 8 doesn't cover. Locally, runs up to 2.7× as
  long as CI's slowest (113 s) passed with rule 8, and one at 5.8× failed.
  Each such failure costs a re-run, and a rule after it.

**Recommended: A.** It ends the class of failure, not one case. It also
makes the self-test check what the game does, a line playing for its
length. The probe met the bar set for it: its two runs match each other,
every class of moved line has a reason, and a run takes no longer. The cost
is one accept run that moves about 25,000 *Showdown* lines and 2,800
*Phantom* lines, nearly all of them lip-sync and music-group lines.

## Dependencies

- The Gen 1 data in `C:\terraglyph-ci\games` (gitignored).
- With A or F: a fork worktree from `tools/New-ForkWorktree.ps1` off
  `scooby-engine` at `2c48b4f63f` or later, and the self-hosted runner for
  the gate and the accept run.

## Exit criteria

With D1 = A or F:

1. `Sound` has the clock (§Scope 1–3). The self-test turns it on and off
   (§Scope 4), and every path listed in §Scope 5 calls `tickClock()` once a
   tick.
2. `self-test.md` describes the clock.
3. Two local runs of the same build, and the fork PR's CI run, give
   byte-identical normalized logs for *Showdown* and *Phantom*.
4. Every check still ends with 0 failed and 0 stuck. Each class of line
   that moved from `2c48b4f63f`'s baseline is named in `self-test.md` and
   the Result, with its reason.
5. A full local gate run takes at most 25% longer than on `2c48b4f63f`.
6. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
7. The fork PR's `terraglyph-selftest` check is green after Jeff's accept
   run.

With D1 = B: the draft's docs PR merged.

## Result

Executed 2026-12-19 per
[EC-040](../execution-checklists/EC-040-selftest-audio-clock.md), D1 = A;
closed the same day. All seven criteria are met. Fork PR
[barefootbetters/scummvm#166](https://github.com/barefootbetters/scummvm/pull/166)
(`fc150c22dc`, off `2c48b4f63f`) merged as `5d7f10a5dc`; docs PR
[barefootbetters/terraglyph-engine#468](https://github.com/barefootbetters/terraglyph-engine/pull/468)
merged as `0b0398a`. The merge's own gate run, 50559655312, passed with 0 lines
changed in all three titles against the accepted run, and saved
`5d7f10a5dc`'s baseline.

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | The clock | Met | `Sound::setTickClock()`, `tickClock()` and `elapsedMillis()` in `audio/sound.cpp`; `run()` turns the clock on before the first Gen 1 check and off after `self-test done`; `tickClock()` in `tickOnce()`, both `Ticker::tick()`s, the exits and clickables loops, and `idle_check.cpp` |
| 2 | `self-test.md` | Met | [The audio clock](../reference/self-test.md#the-audio-clock): how it works, and the moved lines by class |
| 3 | Same log every run | Met | Two local `-Title all` runs give byte-identical normalized logs for all three titles, matching the probe's, and identical raw lip-sync lines. The CI push check's changed and added lines are the local runs' exactly, though it ran slower (*Showdown* 142 s, *Phantom* 111 s); locally *Phantom* also logs `Backward seeking in GZipReadStream detected`, as it did on `2c48b4f63f`'s build, and CI doesn't |
| 4 | Checks pass; moved lines named | Met | Every check ends with 0 failed and 0 stuck. Against `2c48b4f63f`: *Showdown* 22,775 changed or missing and 2,633 added, *Phantom* 1,816 and 1,002, *Jinx* none; by class in `self-test.md` |
| 5 | Wall time | Met | *Showdown* 107 and 83 s, *Phantom* 86 and 82 s, *Jinx* 36 and 34 s; `2c48b4f63f` took 94–100, 78–124 and 40–78 s |
| 6 | Grep, build, scope | Met | The direct-file-API grep finds nothing. TerraGlyph-only build: 0 errors, 0 warnings in `engines/terraglyph/`. 4 files, all in `engines/terraglyph/`. Style check: only AI-TRAILER, as on every internal commit |
| 7 | The gate | Met | Push check [50549565377](https://github.com/barefootbetters/scummvm/actions/runs/50549565377) failed on the moved lines only (*Jinx* passed). Jeff's accept run [50551618476](https://github.com/barefootbetters/scummvm/actions/runs/50551618476) passed with the same lines, and the re-run push check passed (7m19s) |

## Deliverables

- Docs PR (this draft): WP-166, EC-040, WORK_INDEX.
- With A or F: a fork PR on `scooby-engine`, and a docs PR with the
  Result and `self-test.md`.

## Notes

- The probe worktree is local and unpushed. If D1 is B, remove it with
  `tools/Remove-ForkWorktree.ps1 -Branch wp-166-audio-clock-probe -DeleteBranch`.
- Mixing costs nothing when no clip plays, and the probe's runs took no
  longer than the gate's.

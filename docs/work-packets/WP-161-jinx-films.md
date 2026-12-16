---
layout: default
title: "WP-161: Jinx's films (Gen 2)"
---

# WP-161: *Jinx*'s films (Gen 2)

**Status:** ✅ Done 2026-12-16 ([§Result](#result)). Drafted 2026-12-15. D1 [decided](#decisions) 2026-12-15. Pre-flight [READY](../reference/pre-flight-WP-161-2026-12-15.md).
**Phase:** 3 (Gen 2)
**Depends on:** WP-157 ✅ (the room engine and the sequence player), WP-149 ✅ (LZO1X and the pictures' pixels), WP-150 ✅ (DPCM sound), WP-148 ✅ (the archives), WP-160 ✅ (the sequences that give a clue, each with a film)
**Unblocks:** every room whose sequences play films, and the finale (scene 6)
**Companion EC:** [EC-035](../execution-checklists/EC-035-jinx-films.md)
**Pre-flight:** Yes. The packet locks a new page in `docs/formats/`, adds a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge has five films in the same format, which the probe reads. *Case File #1* (Gen 3) has no films archive.
**Estimated effort:** One session, about 50 minutes of its own time, then Jeff's launch, accept run and merges. The basis is WP-159: 45 minutes from the go to its fork PR, for a change of about this size, and about 7 minutes for each gate run.

---

## Goal

*Jinx*'s films play, in place of WP-157's warnings:

- a new player's first visit to the Game Center plays the opening as the
  game does: six films and two animations, with their sound, then Fred's
  and Shaggy's lines;
- a film covers the whole screen, toolbar included, and the sequence waits
  for it;
- Escape skips the rest of a sequence, as in the game (D1);
- the sequences that give a clue play theirs before the board opens;
- the self-test decodes all 76, and the engine's results equal the probe's.

## Background

WP-157 found op 4, which plays a film, but the films' format wasn't mapped.
So each film is named in a warning and skipped, and the opening shows only
its two animations. Jeff saw that at a launch on 2026-12-15 ("The opening
videos are incomplete"), and chose this packet once WP-160 was done.

**What drafting found (2026-12-15).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless), then tested: a scratch decoder read all 81 films of both
titles to their last byte with no fault, and frames from three of them were
looked at.

### The archives

| Archive | ID | Films |
|---|---|---|
| `Mummy_HD.MMF` | `0x0000` | 4 |
| `Mummy_01.MMF` | `0x03E8` | 19 |
| `Mummy_02.MMF` | `0x07D0` | 43 |
| `Mummy.MMF` | `0x0BB8` | 10 |
| Activity Challenge's `BONUS.MMF` | `0x0000` | 5 |

*Jinx*'s 76 films are 18,048 frames, 25 minutes in all. Every one is
640 × 480, and all but four keep one frame time, mostly 83 ms, about 12 a
second.

### A film

A film is a row of chunks, each with a mark (`F789`), a type, a size and
its data. Seven of the twelve types occur:

| Type | What it is |
|---|---|
| 10 | the first frame, whole, packed with LZO1X |
| 11 | a later frame's changes: ten rectangles, then runs of pixels, packed with LZO1X |
| 2 | a piece of sound for one track |
| 3 | the end of a track's sound |
| 6 | the time the next frame is due |
| 8 | a wait that isn't a frame |
| 7 | the end |

A film has up to four sound tracks, each raw or DPCM, mono or stereo. They
play at the player's own volumes: tracks 1 and 2 as dialog, 3 as effects
and 4 as music (`0x440F30`).

Every frame is drawn, in order, when it is due. If the player falls more
than 1.5 seconds behind, it stops the sounds, and they stay stopped until
the film ends. (Corrected at execution: the draft had half a second, and the
sounds starting again.)

### A film in a sequence

Op 4 (`0x440F30`) hides the room's whole view, toolbar and all, and shows a
second view with the film in it (`0x430750`). At the film's end
(`0x440370`) the room comes back (`0x430770`) and the sequence goes on. Op
5's full-screen animations use the same swap. The engine draws those over
the room instead.

*Jinx*'s 358 sequences have 102 op-4 steps, and they play 74 of the 76
films. `BDtravelFirstEnd` and `PDAskysAndClues` are never played. Two
places are reachable today:

- **the Game Center's first arrival** (sequence 458): `Intro_01a`,
  `Intro_01b`, `Intro_01c`, animation 450, `Intro_02`,
  `GCfirstEntryPart01`, animation 451, `GCfirstEntryPart02b`. The films run
  2 minutes 10 seconds;
- **a sequence that gives a clue**, with the console's `seq_play`. WP-160's
  plays `PDAwin`.

### Escape

The game's key table (`0x4A4B50`) has Escape as code 5. The room
(`0x437130`) passes it to its state, and only the sequence state does
anything with it (`0x43F060` → `0x4401A0`):

- what is playing stops: the line, the delay, the film or the animation;
- the room comes back;
- the rest of the sequence runs silently, so its items, flags, music and
  scene change still happen.

So Escape skips the rest of the sequence, not only the film. ScummVM's Skip
action already sends Escape, from the key or a gamepad's Y.

## Scope

### In scope

**A. The format and the probe (this repo, one PR).**

1. `docs/formats/mmfw-films.md`, new: the type block, the chunks, the
   deltas' runs, the pixels, the sound tracks, the player's timing, and how
   a sequence plays one, each with its address, and hex from *Jinx*.
   `mmfw-container.md`'s two Unknowns about films come out, and
   `mmfw-scripts.md` gains op 4's and op 5's view swap and what Escape
   does. Its Unknown about the sequence state's slot 12 is settled: it is
   the sequence's normal end.
2. `tools/Get-MmfwFilm.ps1`, new, as the pictures' and sounds' probes are:
   - it decodes every film and checks each chunk, run and sound piece;
   - a CSV an archive: each film's name, frames, length in ms, tracks, the
     MD5 of its unpacked picture data, of its last frame, and of each
     track's samples;
   - with `-Name`: a frame to a PNG, or a track to a WAV, kept local.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **The films' reader**, `mmfw_film.h` and `.cpp`: the type block, and a
   player that reads a film from its archive as it plays, so no film is
   held whole in memory.
4. **Op 4** plays the film and waits for it, with its sound at the game's
   volumes. A film that can't be read or decoded warns, naming it, and the
   sequence goes on.
5. **The swap.** While a film or op 5's animation plays, the room and the
   toolbar aren't drawn. Where a picture is see-through, black shows.
6. **Escape** (D1): the rest of the sequence skipped as the game does, in
   every sequence a room plays.
7. **The console**: `film_info` gives a film's facts, and `film_play` plays
   any film by name in the open room.
8. **Checks.**
   - At `resource` level 3, a line for each film, equal to the probe's
     CSV.
   - At `graphics` level 3, the passes of WP-157 and WP-160 play their
     films on the pass's own clock:
     - the first visit: each film named with its length and the screen's
       MD5 at its first and last frames, and the room back after it;
     - the first visit again for another new player, Escape in the second
       film: the room at rest, the music on, both lines unsaid;
     - Escape during a line, during op 5's animation, and in the film of a
       sequence that gives a clue: the clue is still given, and the board
       still opens;
     - Escape at rest does nothing.

### Out of scope

- The rooms the other films belong to.
- Activity Challenge in the engine.
- A click, or the TV remote's OK, as a skip. The game has neither.
- Escape in the game's other scenes that use it (`0x44A190`, `0x44A650`),
  which aren't built.
- Any change to Gen 1 code paths.

## Decisions

Decided by Jeff on 2026-12-15 (the recommended option), and logged in
[DECISIONS.md](../ai/DECISIONS.md).

- **D1. Escape.** The first visit's films run 2 minutes 10 seconds.
  - **(a), taken: as the game.** Escape skips the rest of the sequence,
    and the steps that give items, flags or scene changes still run. It
    works in every sequence, not only those with films.
  - *Not taken: (b) one film at a time.* Unlike the game: up to six presses
    for the opening, and the animations between couldn't be skipped.
  - *Not taken: (c) no skip yet,* with Escape a later packet, and every
    launch check with a new player sitting through the opening.

## Dependencies

- *Jinx*'s data and `Scooby.exe` (gitignored, on hand; the CI copy in
  `C:\terraglyph-ci\games\jinx`, which has all four film archives).
- Ghidra (headless), for Step 1's details.
- A fork worktree from `tools/New-ForkWorktree.ps1` based on
  `scooby-engine` at WP-160's merge (`f7207594ec`).
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-films.md` maps §Scope 1, each fact with an address and hex, and
   the two other pages are updated.
2. `Get-MmfwFilm.ps1` decodes *Jinx*'s 76 films and Activity Challenge's 5
   with 0 faults, and fails on two damaged copies, naming the film.
3. The engine's 76 film lines equal the probe's CSVs.
4. The scripted passes, as §Scope 8 lists:
   - the first visit plays its six films in order, skips none, and ends
     with both lines said;
   - Escape brings the room back with the music on;
   - Escape in a clue's film still gives the clue and opens the board.

   The Escape check is shown to fail with the silent run left out.
5. On a damaged copy, the film warns and is named, the sequence goes on,
   and nothing crashes.
6. Jeff, at a normal launch with a new player:
   - the opening plays through, with picture and sound together, into the
     Game Center and the two lines;
   - Escape in the opening goes to the Game Center with its music;
   - `seq_play theSphinxRearSequenceEnterFromPDAGameGetClueClosed` plays
     its film, then opens the board with the clue.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
8. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. *Jinx* gains the new lines and changes only those
   pre-flight F9 names, accepted by Jeff with an accept run.

## Deliverables

- Fork PR on `scooby-engine`: the films, the swap, Escape, the console
  commands and the checks.
- Docs PR: `mmfw-films.md` and `Get-MmfwFilm.ps1`, then this WP's Result,
  WORK_INDEX and EC-035.

## Result

Executed 2026-12-16 per
[EC-035](../execution-checklists/EC-035-jinx-films.md), whose step outcomes
carry the full evidence. All eight criteria are met. Two deviations are named
below. Fork PR
[barefootbetters/scummvm#150](https://github.com/barefootbetters/scummvm/pull/150) merged (`0695434e9e`),
docs PR
[barefootbetters/terraglyph-engine#453](https://github.com/barefootbetters/terraglyph-engine/pull/453)
merged (`3466486`).

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Format page | Met | [mmfw-films](../formats/mmfw-films.md): the type block, the chunks, the pictures, the sounds and the timing, each with its address, and hex from `Mummy_HD.MMF`. The container and [scripts](../formats/mmfw-scripts.md#escape) pages updated |
| 2 | Probe | Met | `Get-MmfwFilm.ps1`: 81 films, 0 faults, exit 0. bad-delta fails with "the chunk at 0x563e0, type 11, frame 16: the LZO1X stream makes 10332 bytes, not 10336"; bad-track with "the chunk at 0x242e4, type 2, frame 0: track 5 of 4". Both name `Intro_01c.flm`, exit 1 |
| 3 | Lines equal the probe's | Met | 76 of 76 film lines equal the CSVs: frames, length, tracks, sounds, and the MD5s of the pictures, the last frame and each track |
| 4 | The scripted passes | Met | The first visit plays its six films in order, skips none, and says both lines. `films pass: closed, 9 escapes, 0 failed`. With the silent run left out: 5 failed |
| 5 | Damaged copies | Met | Each warns naming `Mummy_HD.MMF 3 Intro_01c.flm` and the chunk, the sequence goes on to both lines, and the run reaches `self-test done`, exit 0 |
| 6 | Jeff's launch | Met | Below |
| 7 | Grep, build, scope | Met | The grep finds nothing. TerraGlyph-only build: exit 0, no warning or error lines. 11 files, all in `engines/terraglyph/` |
| 8 | Self-test | Met | Accept run 49796541960 passed on all three titles. Showdown and Phantom: 0 changed, 0 added. *Jinx*: 96 changed, 3,758 added |

**Jeff's launch.** In Jeff's words: "It all worked", and, asked whether the
opening was played and its sound heard on this build, "Yes, saw and heard
it". A launch on 2026-12-16, 04:17 to 04:20, left a log and a saved player. The
executing session deleted both with its worktree before reading them, so
which steps that launch ran rests on Jeff's words. The same steps were driven in the real
window beforehand by a temporary build, not committed, and its log has them:

- the opening's six films, each ending on time, and both lines;
- `seq_play theSphinxRearSequenceEnterFromPDAGameGetClueClosed`: its film,
  then the board with Starry and the calculator;
- Escape in the opening's second film: the Game Center, its music on.

**Deviations.**

- **A late film waits for its sound.** The game silences a film that falls
  more than 1.5 seconds behind, until it ends. The engine moves the film's
  start on by the time its sound has been dry, so picture and sound go on
  together. A 5-second stall in the films pass costs 4.1 seconds of waiting
  and the film plays to its end.
- **`seq_play` changed.** It ran a sequence with the room still in its normal
  state, so the idle timer could start another in its place. In the first
  drive of the real window that lost the clue's sequence 8 seconds into its
  film. It now goes through the sequence state, as the game's own do, and
  refuses while the room is busy.

**The room's clock** is now the engine's play time, which stops while the
engine is paused, as the mixer does.

**The 96 changed *Jinx* lines.** Ten are gone: F9's nine warnings, and the
first visit's summary, which says 0 films skipped, not 6. The other 86 are
still in the log, later. Eight file-open lines are added before the first
visit, where the engine opens the four film archives.

**Not checked:** a film side by side with the original game running.

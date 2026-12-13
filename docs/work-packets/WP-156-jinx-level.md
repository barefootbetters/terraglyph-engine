---
layout: default
title: "WP-156: Jinx's Level scene and the new mystery (Gen 2)"
---

# WP-156: *Jinx*'s Level scene, and the new mystery (Gen 2)

**Status:** ✅ Done 2026-12-13: all nine criteria met but one item, the console's `mystery` at a launch; two deviations named; both PRs merged ([Result](#result)). D1 and D2 [decided](#decisions) 2026-12-13. Pre-flight [READY](../reference/pre-flight-WP-156-2026-12-13.md) 2026-12-13.
**Phase:** 3 (the second Gen 2 scene on the way into the game)
**Depends on:** WP-155 (Sign In, Gen 2 players), WP-154 ✅ (the volumes, D1), WP-153 ✅ (scenes by number, the button scene), WP-152 ✅ (cursors and buttons), WP-151 ✅ (the scripts), WP-150 ✅ (sounds), WP-149 ✅ (pictures)
**Unblocks:** the Game Center (scene 12), where every new and saved player goes next
**Companion EC:** [EC-030](../execution-checklists/EC-030-jinx-level.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge's `LevelScene` is read by the probe only. *Case File #1* has none of the five types.
**Estimated effort:** One to two sessions, about 6 hours.

---

## Goal

A new player's Play on the Sign In scene opens *Jinx*'s Level scene, and
it works as the game's does. The player picks Spooky, Spookier or
Spooktacular; each button speaks its name under the mouse. The click sets
the level, draws the mystery (the culprit and the clues), and saves the
player.

This is the step that makes a game: from here on, a player's save holds a
mystery. The next stop is the Game Center (scene 12).

## Background

WP-155 built Sign In. A new name makes a player, and Play's line then asks
for scene 3, which isn't built, so the menu comes back signed in (WP-155
D2). A saved player asks for their slot 2, 12 for every player so far.

**What drafting found (2026-12-13).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless), and read from the files with `Get-MmfwScript.ps1` and
`Get-MmfwIndex.ps1`.

### The scene

Scene 3 (case `0x40393E`) builds `SceneLevelChooser` (`0x8C` bytes,
vtable `0x479588`) from root field `0x98`, `theLevelScene` (object 1500).
Its constructor is `0x44E330`. **`LevelScene`** is 24 bytes:

| Offset | Field | In *Jinx* | Evidence |
|---|---|---|---|
| `0` | background picture, layer 100 (`0x431890`) | `Mummy.MMP` 20, `BKGD_Level.PICT` | code |
| `4` | music | `Mummy.MMA` 1144, `GameCenter.aif` | files: the constructor doesn't read it |
| `8` | button 0's rollover voice, kept at `+0x80` | 497, `Level_Spooky.AIF` | code |
| `0xC` | button 1's, at `+0x84` | 495, `Level_Spookier.AIF` | code |
| `0x10` | button 2's, at `+0x88` | 496, `Level_Spooktacular.AIF` | code |
| `0x14` | the buttons, to the scene base (`0x438B30`) | `theLevelButtons` (1499), 3 `ThreeStateButton`s | code |

The constructor also sets the music's volume from the game state's slot 4
(`0x43D820`). The music is the application's: Sign In started it, and it
keeps playing.

| ID | Button | At | Pictures |
|---|---|---|---|
| 0 | Spooky | (6, 144) | `LEVELspooky` 607–609 |
| 1 | Spookier | (223, 130) | `TITLEspookier` 611–613 |
| 2 | Spooktacular | (402, 170) | `LEVELspookiest` 604–606 |

All three are at layer 201 with cursor `0x9F`. Each gets an enter callback
(`0x4389D0`): `0x44E600`, `0x44E610` and `0x44E620` play the voice at
`+0x80`, `+0x84` or `+0x88` with `0x4352F0`. These are the same routines
that give the main menu its rollover voices (WP-152).

### The click

`0x44E270`, the scene's click handler, does these in order:

1. Writes the button's ID, 0 to 2, to the game state's **slot 3, the
   level** (`0x430E20`).
2. Sets the wait cursor (`0x43CB30`, cursor 151) and turns on the button
   scene's blocker (`+0x74`, `0x4117D0(…, 1)`), so nothing more is clicked.
3. Calls the game state's `+0xC`, **`0x4013E0`, which draws the mystery**.
4. Saves the player (`0x43CED0`).
5. Goes to the application's `+0x78` (`0x403F70`), which returns **12**
   (application `+0x6C`).

No line plays. Scene 12 reads root field `0`, `theGameCenterScene`
(object 500).

### The mystery (`0x4013E0`)

From the level in slot 3, it writes slots 7 to 20:

- **Slots 16 and 17**: the suspects left out of the level. Spooky leaves out
  3 and 4, Spookier 4, Spooktacular none (5 stands for none).
- **Slot 15**: a suspect from a deck of 0–3, drawn again if it is one left
  out.
- **Slot 7, the culprit**: the `Culprit` key in `Scooby.ini`'s
  `[Preferences]` if it names one of the five, else a draw of 0–4. Slot 8
  is 5.
- **The clues** come from `theClues`, a `ClueList` of 29
  `ClueInformation`s. Each clue names a suspect (0–4, or 5 for the final
  treasure) and a level rule (0 any, 1 Spooky only, 2 not Spooky). The
  clues allowed at the level are split into the culprit's, the others',
  and the final clue.
- **Five clues** are dealt: one position (Spooky) or two (Spookier and
  Spooktacular), drawn from a deck of five, get another suspect's clue as
  a red herring; the rest get the culprit's. Each comes from its own
  shuffled deck, so none repeats. **Slots 9–13** hold the five clues' IDs,
  in order. Slot 14 is 8.
- **Slots 18 and 20**: 2, 3 or 4 by level.

**The randomness.** `0x42B800` and `0x42B950` are a Park–Miller generator
(×16,807 mod 2³¹ − 1, Schrage's method) behind a 32-entry shuffle table.
The decks (`0x42BA60`, `0x42BAB0`) hold 0 to n − 1, shuffled (`0x42BB00`)
when they run out, and never repeat the last card across a shuffle. Every
generator, including each deck's shuffle, is seeded from the clock
(`0x405EB0`: `timeGetTime()` since the first call, plus 1,000).

### The suspects and the clues

| Suspect | ID | `SuspectInformation` |
|---|---|---|
| Helmut | 0 | 1426, `helmutSuspect` |
| Starry | 1 | 1427 |
| Ishmael | 2 | 1428 |
| Joseph | 3 | 1429 |
| Turnbuckles | 4 | 1430 |

The `Culprit` key takes `SUSPECT_HELMUT`, `SUSPECT_STARRY`,
`SUSPECT_ISHMAEL`, `SUSPECT_JOSEPH` or `SUSPECT_TURNBUCKLES` (the table at
`0x4A2128`). **`ClueInformation`** is 32 bytes. The mystery reads offset 0
(the clue's ID, 0–28), 4 (its suspect) and `0x1C` (its level rule). The
three sounds, picture and number between them are read by later scenes.

### The engine today

`runGen2()` runs scenes 8, 5, 4 and 9. Sign In's new player goes to scene
3, which warns and returns to the menu (WP-155 D2). The game state has
slots, but nothing writes 3 or 7–20.

## Scope

### In scope

**A. The format (docs repo).**

1. `docs/formats/mmfw-scripts.md`: `LevelScene`, `ClueList`,
   `ClueInformation`, `SuspectList` and `SuspectInformation`, each field
   with its evidence and address. The scene's buttons, voices and click;
   the mystery's steps and slots; the generator, the decks and their
   seeds; the `Culprit` key. Hex from *Jinx*, and Activity Challenge's
   `LevelScene`.
2. `tools/Get-MmfwScript.ps1`: the five types with `-Name`. Every reference
   lands and names the right type, each clue's suspect is 0–5 and has a
   `SuspectInformation` (or is 5), each level rule is 0–2, and every level
   leaves the culprit enough clues for any culprit (Spooky 4, the others
   3).

**B. The engine (fork, `engines/terraglyph/` only).**

3. **The mystery**, in a new `mmfw_mystery.{h,cpp}`: the generator and the
   decks as the game has them, and `0x4013E0`'s steps in its order, per D1.
   The `Culprit` setting per D2.
4. **The Level scene** as scene 3: the background, the three buttons, their
   voices, and the click's five steps. The Sign In music keeps playing. The
   volumes stay ScummVM's (WP-154 D1).
5. **Where the click leads.** Scene 12 isn't built, so after the save, as
   WP-155 D2 does for Play: a warning naming scene 12, the Game Center, and
   the menu, signed in.
6. **Checks.**
   - At `resource` level 3, one line per object of the five types, as the
     probe prints them.
   - At `graphics` level 3, a scripted pass with no window, in a scratch
     save folder: Sign In makes a player and opens scene 3; each button's
     voice under the mouse; then, for each level, a click on a fresh
     player. Each mystery is checked against the rules above: the culprit,
     the herrings' count and owner, five distinct clues allowed at the
     level, and slots 7–20. The save is read back. Every player is
     deleted.
   - A `culprit` setting forces each of the five culprits in turn.
7. **Console:** `mms_info` shows the five types, and `mystery` prints the
   signed-in player's level, culprit and clues by name.

### Out of scope

- The Game Center (scene 12) and everything after it. It gets WP-155 D2's
  handling.
- What the clues' sounds, pictures and numbers do: the Suspects and Clues
  scene and the Diary read them.
- Slot 19 and the subclass's five values, which other scenes write.
- Any change to Gen 1 code paths.

## Decisions

Decided by Jeff on 2026-12-13 (the recommended option on both), and logged in
[DECISIONS.md](../ai/DECISIONS.md).

- **D1. How the mystery's draws are made.**
  - **(a), taken: the game's own generator and decks, seeded from the
    engine's `RandomSource`.** Every place the game seeds from the clock
    takes its seed from ScummVM's random source instead. The mystery then
    follows the game's code draw for draw. The self-test's `random_seed`
    makes it the same on every run, and the probe can recompute a mystery
    from its seeds as a cross-check.
  - *Not taken: (b) ScummVM's `RandomSource` for every draw, with the decks' rules
    kept.* Less code, the same odds in practice, but the probe can't
    recompute a mystery.
- **D2. The `Culprit` key.**
  - **(a), taken: a `culprit` setting in the game's ScummVM config**,
    taking the same five names. A tester can force a culprit, as with the
    game's `Scooby.ini`. It isn't shown in ScummVM's options. An unknown
    name means a draw, as in the game.
  - *Not taken: (b) leave it out.* Every culprit is drawn.

## Dependencies

- *Jinx*'s data and `Scooby.exe` in `tools/exes/jinx/` (gitignored, on
  hand).
- Ghidra (headless), for the pre-flight's traces.
- WP-155's fork PR merged, and a fork worktree from
  `tools/New-ForkWorktree.ps1` based on it.
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-scripts.md` maps the five types, the scene's buttons, voices and
   click, the mystery's steps and slots, the generator and the decks, each
   with an address and hex.
2. `Get-MmfwScript.ps1` checks the five types in *Jinx*, and `LevelScene`
   in Activity Challenge, with 0 faults, and fails on two damaged copies.
3. The engine's lines for the five types equal the probe's.
4. The scripted pass opens scene 3 from Sign In, plays each voice, and
   draws a mystery at each level that keeps every rule, then saves it and
   reads it back. It is shown to fail if the level rule is reversed.
5. Under D1 (a), the probe recomputes each of the pass's mysteries from
   its logged seeds, clue for clue. Under D2 (a), each of the five
   `culprit` names gives that culprit.
6. A damaged voice or clue warns, names it, and the scene still works with
   no crash.
7. Jeff, at a normal launch:
   - a new name's Play opens the Level scene;
   - each button speaks its name under the mouse;
   - a click goes, with a warning naming scene 12, to the menu, signed in;
   - `mystery` in the console shows the level, culprit and five clues.
8. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
9. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. *Jinx* gains lines, and changes only the Sign In
   lines that named scene 3 as not built, accepted by Jeff with an accept
   run.

## Deliverables

- Fork PR on `scooby-engine`: the mystery, the Level scene, the checks and
  the console.
- Docs PR: `mmfw-scripts.md` and the probe updated, this WP's Result,
  WORK_INDEX and EC-030.

## Result

Executed 2026-12-13 per [EC-030](../execution-checklists/EC-030-jinx-level.md),
whose step outcomes carry the full evidence. All nine criteria are met but
one item: criterion 7's `mystery` wasn't run in the console at a launch.
Two deviations are named below. Fork PR
[barefootbetters/scummvm#141](https://github.com/barefootbetters/scummvm/pull/141)
merged (`112987aba5`), docs PR
[barefootbetters/terraglyph-engine#438](https://github.com/barefootbetters/terraglyph-engine/pull/438)
merged (`8e4b953`).

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Format page | Met | [mmfw-scripts](../formats/mmfw-scripts.md): `LevelScene`, `ClueList`, `SuspectList`, `ClueInformation` and `SuspectInformation` field by field with addresses; scene 3's buttons, voices and click; [The mystery](../formats/mmfw-scripts.md#the-mystery): its steps and slots, the generator, the decks, the seeds and the `culprit` key. Hex from *Jinx* (`theLevelScene`, `theClues`, three clues, `helmutSuspect`) and Activity Challenge's `LevelScene` |
| 2 | Probe | Met, one deviation | `Get-MmfwScript.ps1`: 37 of 37 Level objects in *Jinx* and 1 of 1 in Activity Challenge, 0 faults on all three titles (references landed: 727, 446 and 274). bad-voice fails with "theLevelScene: record 0 at 8: resource 0x00000519 is member 1305 of Mummy.MMA, which has 1305"; bad-clue with "theClues: record 0 at 2: reference -1432 is object 1432, a Picture, not a ClueInformation". Exit 1 for each. **Deviation:** seven clues' sounds don't land (below); the probe and the engine note them instead of failing them |
| 3 | Lines equal the probe's | Met | 37 of 37 `level` lines equal `Mummy.mms.level.csv`: `level check Mummy.mms: 37 objects, 0 failed` |
| 4 | The scripted pass | Met | `level scene: closed, 0 saved players; 18 events, 0 failed`. Three new players' Play opens `scene 3, previous 5`; voices 497, 495 and 496 under buttons 0–2; a mystery at each level that keeps every rule; a second click refused; each save read back equal. With the level rule reversed it logs "clue 21's level rule 2 isn't allowed at level 0" and "clue 18's level rule 1 isn't allowed at level 1", `2 failed` |
| 5 | Replays and culprits | Met | The probe's `-Mystery` recomputes all nine of the pass's mysteries from their logged seeds, 0 differ, and both of Jeff's launch mysteries exactly. `culprit` `SUSPECT_HELMUT`, `_STARRY`, `_ISHMAEL`, `_JOSEPH` and `_TURNBUCKLES` give culprits 0–4, "(set)"; `SUSPECT_helmut` gives a drawn one, since the game matches the case |
| 6 | Damaged voice or clue | Met | bad-voice warns "theLevelScene's Spooky voice, 0x00000519, is in no open sounds archive; the button is silent!", opens the scene with 2 of 3 voices, and the pass counts the silent voice as its 1 failure. bad-clue warns that clue 0, object 1432, a Picture, "is left out", and the pass draws from the rest with 0 failed. Both log `level check Mummy.mms: 37 objects, 1 failed` and reach `self-test done` |
| 7 | Jeff at a normal launch | Met but the console | Jeff, 2026-12-13: "level scene opened and voices played", with a screenshot of the scene. His log: new players `fred` and `cat`, each Play to `scene 3, previous 5` with `3 of 3 voices`; `Level_Spooky`, `Level_Spookier` and `Level_Spooktacular` each played under the mouse; each click showed cursor 151, drew the mystery (fred: Spooky, Starry; cat: Spookier, Helmut), saved the player, warned naming scene 12, the Game Center, and the menu came back signed in. `mystery` and `mms_info` weren't run |
| 8 | No direct file APIs; build; scope | Met, one deviation | The grep finds nothing in `engines/terraglyph/`. TerraGlyph-only build: `make exit 0`, no error or warning lines. The diff is eleven files, all in `engines/terraglyph/`. **Deviation:** `console.h` isn't on the scope lock; it declares `Cmd_mystery` |
| 9 | Gate | Met | Local gate against WP-155's run: Showdown 72 s and Phantom 71 s, 0 changed, 0 added; *Jinx* 18 s, 10 changed, exactly F8's, and 1,391 added. Jeff's accept run (49128418231) recorded them; fork #141's push run (49128152730) passed with the same line counts: Showdown 202,509, Phantom 200,183, *Jinx* 45,937 |

**Deviations.**

- **Seven clue sounds aren't in the game.** `hatFeatherClue`,
  `luggageTagClue`, `photoClue`, `starChartClue`, `topekaPhoneClue`,
  `tornTagClue` and `tShirtClue` name `Mummy.MMA` members 1305–1311; its
  last is 1304. §Scope 2 asked that every reference land. These are the
  game's own file, so the probe and the engine note them and go on. They
  matter only to the scenes that play a clue's sound.
- **`console.h`** declares the new `mystery` command; the scope lock named
  only `console.cpp`.

**Found on the way.**

- **A saved player's Play goes to scene 12.** Jeff's first two launches
  chose an existing player and never reached scene 3. The check needs a
  new name.
- **`--logfile` is overwritten at each launch**, so a launch the log
  doesn't show can't be checked later. Ask for the run's log, or its
  console output, before the next launch.
- **The base had no baseline.** `scooby-engine`'s push run for #140's merge
  (`0356b15fbd`) failed on a network reset at checkout, so #141's run
  built and ran the base first.
- **Most added lines are the archive layer's.** Of *Jinx*'s 1,391, 645 are
  `Mummy.MMP` opens from the pass's scene loads; the rest are `level` and
  `level scene` lines and the players' saves.

## Notes

- **The pre-flight** settled the open points: the click's steps (F1); the
  mystery's steps in order (F2); the generator and the decks (F3); the
  clues and suspects in the files (F4); the music (F5); the seeds in the
  self-test (F6); two damaged copies (F7); and the lines that change
  (F8).
- **Generation discipline.** Written against *Jinx*'s code. Other Gen 2
  titles stay in the probe.
- **Copyright posture.** No picture, sound or save goes into either repo.
- **Hand-off.** The Game Center (scene 12) is next: the hub every player
  reaches after Sign In.

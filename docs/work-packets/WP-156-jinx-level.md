---
layout: default
title: "WP-156: Jinx's Level scene and the new mystery (Gen 2)"
---

# WP-156: *Jinx*'s Level scene, and the new mystery (Gen 2)

**Status:** 📝 Drafted (2026-12-13). D1 and D2 [decided](#decisions) 2026-12-13. Pre-flight [READY](../reference/pre-flight-WP-156-2026-12-13.md) 2026-12-13, once WP-155's fork PR is merged.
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

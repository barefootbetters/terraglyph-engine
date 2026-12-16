---
layout: default
title: "WP-160: Jinx's Suspects and Clues scene (Gen 2)"
---

# WP-160: *Jinx*'s Suspects and Clues scene (Gen 2)

**Status:** ✅ Done 2026-12-15 ([§Result](#result)). Drafted 2026-12-15. D1 and D2 [decided](#decisions) 2026-12-15. Pre-flight [READY](../reference/pre-flight-WP-160-2026-12-15.md).
**Phase:** 3 (Gen 2)
**Depends on:** WP-159 ✅ (the toolbar, whose button opens the scene), WP-156 ✅ (the mystery, which picks the clues), WP-152 ✅ (the button scenes), WP-155 ✅ (players and saves)
**Unblocks:** the rooms that give clues, whose sequences end in ops 11 and 9; the finale (scene 6), which the accusation opens
**Companion EC:** [EC-034](../execution-checklists/EC-034-jinx-suspects-clues.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge lists the scene's type but has no object of it, and *Case File #1* (Gen 3) has a type of its own, so neither has this scene.
**Estimated effort:** One session, about 50 minutes of its own time, then Jeff's launch, accept run and merges. The basis is WP-159: 45 minutes from the go to its fork PR, for a larger change, and about 7 minutes for each gate run.

---

## Goal

The toolbar's Suspects and Clues button opens the scene, and it works as
the game's:

- the suspects the player has met and the clues found so far are on the
  board. The others aren't there at all;
- Shaggy says his line on arrival. After it, a clue just found speaks for
  itself;
- a click on a suspect or a clue plays its voice, and the mouse over a clue
  shows its text at the bottom;
- left alone for 30 seconds, Shaggy prompts;
- the vase goes back to the room;
- once the final clue is in, Shaggy's line and prompts change, the vase is
  gone, and a click on a suspect accuses them. The finale isn't built, so a
  warning names the suspect and the scene, the player is kept, and the main
  menu comes back (D1);
- the game's own "gets a clue" sequences give a clue and open the scene
  (D2).

## Background

WP-156 draws the mystery: the culprit and the six clues' IDs, in slots 7 to
14. Nothing shows them yet. WP-159's toolbar has the button for scene 10,
which warns and stays.

**What drafting found (2026-12-15).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless) and read from the files with `Get-MmfwScript.ps1` and a
scratch scan of all 1,666 script objects. Jeff chose this packet once
WP-159 was merged.

### The scene

Scene 10 is `SceneSuspectsAndClues` (case `0x40364A`, constructor
`0x45D520`, `0xB4` bytes, vtable `0x47A468`). Its record is
`theSuspectsAndCluesScene` (1493), from the application's offset `0x8C`:

| Offset | *Jinx*'s value | What |
|---|---|---|
| `0` | `Mummy.MMP` 39, `BKGD_SuspectsChooser.PICT` | the background |
| `4` | `Mummy.MMA` 1144, `GameCenter.aif` | music. The constructor doesn't read it |
| `8` | `Mummy.MMA` 676, `SCshaggySusClues.AIF` | the line on arrival |
| `0xC` | `Mummy.MMA` 165, `24_12_01_1_SC.aif` | the line on arrival once the final clue is in |
| `0x10` | `theSuspectAndCluesButtons` (1425) | 12 buttons |
| `0x14` | `theSuspectAndCluesRegularTimeouts` (1491) | the idle lines: `Mummy.MMA` 675 |
| `0x18` | `theSuspectAndCluesFinalTimeouts` (1492) | the idle lines once the final clue is in: `Mummy.MMA` 166, 167 |
| `0x1C` | 30,000 | the idle time, in ms |

The buttons are of the type the menus use:

| ID | What | At | Layer | Cursor |
|---|---|---|---|---|
| 0 | done, the vase (`HD.MMP` 1454, 1453) | (587, 422) | 301 | 152 |
| 1 | Helmut (`Mummy.MMP` 1316, 1317) | (135, 23) | 201 | 159 |
| 2 | Starry (1318, 1319) | (9, 23) | 201 | 159 |
| 3 | Ishmael (1312, 1313) | (519, 33) | 201 | 159 |
| 4 | Joseph (1314, 1315) | (403, 24) | 201 | 159 |
| 5 | Turnbuckles (1320, 1321) | (244, 13) | 201 | 159 |
| 6–11 | the six clues, with no picture of their own | (1, 147), (98, 147), (190, 147), (288, 147), (382, 147), (492, 109) | 201 | 159 |

### What is on the board

- **Suspects.** Flags 73 to 77 are suspects 0 to 4 met. With a flag clear,
  its button is hidden.
- **Clues.** Slots 9 to 14 hold the clues' IDs, found in `theClues` (1490),
  one for each of buttons 6 to 11. Flags 67 to 72 say which are found. Set,
  the button takes its clue's three pictures (`0x432010`). Clear, it is
  hidden.
- **Hidden means gone.** `0x4117D0(button, 0)` clears the mouse region's
  flag and the picture's (`0x40A6E0`, `0x424A40`), so nothing is drawn and
  nothing is hit. Sign In's two arrows use the same call. The engine takes
  their input away but still draws them, and WP-156's format page has this
  as an Unknown.

### The arrival, and the new clue

Flag 72, the final clue, splits the scene in two.

- **Clear:** the line at `8` plays, and `0x45E690` runs at its end. If flag
  66, a new clue, was set when the scene was built, it clicks the newest
  clue, so that clue's voice plays. Flag 66 is cleared by the constructor.
- **Set:** the line at `0xC` plays, the vase is hidden, and no clue is
  clicked. With no vase, an accusation is the only way out of the scene.

The scene has one player for its voices (`0x4352F0`), so a click during
Shaggy's line stops it, and the new clue's click with it.

### A click

`0x45D2C0` starts the idle timer again, then goes by group (`0x45D4B0`):

| Button | What it does |
|---|---|
| done | the scene before. From scene 27, the boat trip, it is 31, the dig site |
| a suspect, flag 72 clear | its voice |
| a clue | its voice, at any time |
| a suspect, flag 72 set | the accusation: the signed-in player is cleared and the save deleted (`0x43CDF0`), slot 8 ← the suspect, then scene 6, `theFinaleScene` |

The mouse over a clue shows its text picture, and off it hides it
(`0x45E920`, `0x45EBD0`).

### Two records the format page has wrong

WP-156 mapped these without the code that reads them. This scene reads
them:

- **`SuspectInformation`**: the suspect's ID, **its button's ID** (1 to 5)
  and **its voice** (`Mummy.MMA` 160, 158, 156, 164 and 162).
- **`ClueInformation`**: `8`, `0xC` and `0x10` are its **three pictures**,
  at rest, pressed and under the mouse, not sounds. `0x14` is its text, and
  `0x18` is its **voice** (`Mummy.MMA` 183 to 279; the final clue's is
  `HD.MMA` 481).

So the seven "missing clue sounds" WP-156 noted aren't missing. They are
pictures 1,305 to 1,311 of `Mummy.MMP`, which has 2,091.

### How the game gives a clue

Seven of *Jinx*'s sequences run **op 11** (`0x438230`), which calls the game
state's `+0x10` (`0x401A60`): the first of flags 67 to 72 that is clear is
set, then flag 66. So clues always come in order, and the sixth is the
final one. Each sequence ends in **op 9** with scene 10, and six of them set
a suspect's met flag first. The engine skips both ops today.

None of the seven is in the Game Center, the only room built. The console's
`seq_play` can run any of them there.

## Scope

### In scope

**A. The format and the probe (this repo, one PR).**

1. `docs/formats/mmfw-scripts.md`:
   - a new section, *Suspects and Clues*: the record, the buttons, the
     flags and slots, the arrival, the clicks, the idle lines and the
     accusation, each with its address, and hex from *Jinx*;
   - `SuspectInformation` and `ClueInformation` corrected, with the seven
     sounds that were pictures;
   - ops 9 and 11, and what `0x4117D0` does to a picture. Their Unknowns
     come out.
2. `tools/Get-MmfwScript.ps1`:
   - the clues' three pictures and text land in `Mummy.MMP`, and the
     suspects' and clues' voices in a sounds archive. One that doesn't is a
     fault, not a note;
   - each suspect's button ID is in the scene's buttons;
   - `SuspectsAndCluesScene` is checked: its pictures, sounds, buttons and
     idle lines land.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **The scene**, a button scene as Sign In and Level are: the board from
   the flags and slots, the arrival line, the new clue, the clicks, the
   clue's text, the idle lines, and the vase.
4. **Hidden buttons**: a disabled button isn't drawn. This also hides Sign
   In's arrows at the ends of its list, as the game does.
5. **The accusation**: D1.
6. **The way in and out**: the toolbar's button leaves the room for scene
   10, in place of WP-159's warning, and the vase comes back to the room.
   The Diary's warning stays.
7. **Ops 9 and 11** (D2). Op 9 leaves the room for its scene. A scene that
   isn't built gets WP-158's warning and the main menu.
8. **Checks.**
   - At `resource` level 3, the clue and suspect lines as corrected, and a
     line for `SuspectsAndCluesScene`, as the probe prints them.
   - At `graphics` level 3, a new scripted pass, after WP-159's, in a
     scratch save folder. It sets its own clues in slots 9 to 14, then:
     - opens the scene with no flag set: only the vase, Shaggy's line, the
       idle line at 30 seconds, and a click where each suspect and clue
       would be hits nothing;
     - clicks the vase, back to the Game Center with no entrance;
     - plays one of the game's "gets a clue" sequences there, so op 11 sets
       flags 67 and 66 and op 9 opens the scene; Shaggy's line ends, and
       the new clue's voice plays. The scene opened again doesn't repeat
       it;
     - gives the clues one by one to the fifth, with all five suspects met,
       and clicks every suspect and every clue on the board: each voice is
       named;
     - moves over each clue and off it: its text shown, then gone;
     - clicks a clue during Shaggy's line: the line stops and the new clue
       isn't clicked;
     - gives the sixth, the final clue: the other line, no vase, both idle
       lines in turn, the clue's voice, and an accusation (D1);
     - reads the save back: the player is still there, unchanged.

     Each line names the button, the flag that chose it, the voice, and the
     screen's MD5. Every player is deleted.

### Out of scope

- The finale (scene 6), and deleting the player before it (D1).
- The rooms that give clues. Their sequences are only played from the
  console and the pass.
- The Diary (scene 11).
- The films in those sequences (WP-157 D1), which are still skipped by
  name.
- Any change to Gen 1 code paths.

## Decisions

Decided by Jeff on 2026-12-15 (the recommended option on both), and logged
in [DECISIONS.md](../ai/DECISIONS.md).

- **D1. The accusation.** The game clears the player, deletes the save and
  plays the finale, which isn't built.
  - **(a), taken: a warning, then the main menu, the player kept.** The
    warning names the suspect and scene 6. The save is kept as it was, and
    the main menu comes back with the player signed in, as from the Game
    Center's unbuilt exits. The packet that builds the finale adds the
    delete.
  - *Not taken: (b) the same warning, and the scene stays open.* With the
    final clue in, the vase is gone, so the player would have no way out
    but ScummVM's own menu.
  - *Not taken: (c) the scene stays and the vase is shown,* unlike the
    game.
  - *Not taken: (d) the delete, as the game does,* then the main menu, with
    no finale to show for it.
- **D2. Giving clues before their rooms exist.**
  - **(a), taken: build ops 9 and 11 now.** `seq_play` of one of the game's
    own sequences gives a clue and opens the scene, and the later rooms
    need nothing more for it.
  - *Not taken: (b) leave both ops for the rooms,* so a launch would show
    only the empty board, Shaggy's line and the vase.

## Dependencies

- *Jinx*'s data and `Scooby.exe` (gitignored, on hand; the CI copy in
  `C:\terraglyph-ci\games\jinx`).
- Ghidra (headless), for Step 1's details.
- A fork worktree from `tools/New-ForkWorktree.ps1` based on
  `scooby-engine` at WP-159's merge (`31b0654583`).
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-scripts.md` maps §Scope 1, each with an address and hex, and the
   two records are corrected.
2. `Get-MmfwScript.ps1` checks §Scope 2 in *Jinx* with 0 faults, Activity
   Challenge and *Case File #1* are as before, and it fails on two damaged
   copies.
3. The engine's lines for the clues, the suspects and the scene equal the
   probe's.
4. The scripted pass, as §Scope 8 lists:
   - the empty board has one button, the vase;
   - op 11 sets flags 67 to 72 in order, and 66 each time;
   - after Shaggy's line the new clue's voice plays, once;
   - five suspects and six clues each play their own voice, and each clue
     shows its own text;
   - with the final clue the vase is gone, `Mummy.MMA` 165 plays on
     arrival, then 166 and 167 when idle;
   - the accusation warns, naming the suspect and scene 6, the main menu
     comes back with the player signed in, and the save is as it was;
   - the vase goes back to scene 12.

   The pass is shown to fail with the suspects' flags read one off.
5. A damaged clue picture or suspect voice warns and names it, and the
   scene carries on with no crash.
6. Jeff, at a normal launch:
   - Suspects and Clues opens the empty board with Shaggy's line, and the
     vase comes back to the Game Center;
   - `seq_play theSphinxRearSequenceEnterFromPDAGameGetClueClosed` in the
     console opens it with Starry and a clue, and after Shaggy's line the
     clue speaks;
   - the mouse over the clue shows its text, and a click on Starry or the
     clue plays its voice;
   - the same command five more times brings the final clue: the vase is
     gone, and a click on Starry warns and brings the main menu back (D1);
   - the player is still in Sign In's list, whose arrows are gone when
     there is nothing to scroll.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
8. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. *Jinx* gains the new lines and changes only those
   pre-flight F9 names, accepted by Jeff with an accept run.

## Deliverables

- Fork PR on `scooby-engine`: the scene, hidden buttons, ops 9 and 11, and
  the pass.
- Docs PR: `mmfw-scripts.md` and the probe, then this WP's Result,
  WORK_INDEX and EC-034.

## Result

Executed 2026-12-15 per
[EC-034](../execution-checklists/EC-034-jinx-suspects-clues.md), whose step
outcomes carry the full evidence. All eight criteria are met, except one
part of the sixth, which the criterion had wrong. Two deviations are named
below. Fork PR
[barefootbetters/scummvm#148](https://github.com/barefootbetters/scummvm/pull/148)
merged (`f7207594ec`), docs PR
[barefootbetters/terraglyph-engine#450](https://github.com/barefootbetters/terraglyph-engine/pull/450)
merged (`9dfe44f`).

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Format page | Met | [mmfw-scripts](../formats/mmfw-scripts.md#suspects-and-clues): *Suspects and Clues*, with its record, board, arrival, clicks and how a clue is given, each with its address; the two records corrected; hex from *Jinx* |
| 2 | Probe | Met | `Get-MmfwScript.ps1`: 0 faults over *Jinx* (`level` 37 of 37, `suspects` 1 of 1), Activity Challenge and *Case File #1*. bad-clue fails with "alienKeyChainClue: record 0 at 8: resource 0x00007FFF is member 32767 of Mummy.MMP, which has 2091"; bad-voice with "helmutSuspect: record 0 at 8: resource 0x0000059E is member 1438 of Mummy.MMA, which has 1305". Exit 1 for each |
| 3 | Lines equal the probe's | Met | At the final commit: 37 `level` lines and 1 `suspects` line against the CSVs, 0 differ |
| 4 | The scripted pass | Met | `suspects pass: closed, 18 clicks, 0 failed`, covering each step the criterion lists. With the suspects' flags read one off, on the build before the last check (the final clue's text) was added: 10 failed |
| 5 | Damaged picture or voice | Met | bad-clue: `alienKeyChainClue ClueInformation FAIL: its picture at rest, 0x00007fff, is in no open pictures archive`; a warning names the clue, its button stays hidden, and the pass fails 10 checks. bad-voice: `helmutSuspect SuspectInformation FAIL: its voice, 0x0000059e, is in no open sounds archive`; a warning names Helmut, who is silent, and the pass fails 1. Each run reaches `self-test done` |
| 6 | Jeff at a normal launch | Met, but for the arrows, which the criterion had wrong | 2026-12-15, below |
| 7 | No direct file APIs; build; scope | Met | The grep finds nothing in `engines/terraglyph/`. TerraGlyph-only build: make exit 0, 0 warning or error lines. The diff is 13 files, all on the scope lock |
| 8 | Gate | Met | The first push run (49705841327) stopped when the runner lost contact, before it built. Jeff's accept run (49714000270) passed, and the push run's second attempt passed: Showdown 90 s and Phantom 109 s, 0 changed, 0 added; *Jinx* 42 s and 53,324 lines, 47 changed, 1,644 added |

**Jeff's launch.** New player `j`, at `0e3a9fef80`. From the log:

- The toolbar's Suspects and Clues opened the empty board with Shaggy's
  line, and the vase came back to the Game Center with no entrance.
- `seq_play theSphinxRearSequenceEnterFromPDAGameGetClueClosed` opened the
  board with Starry and the calculator, which spoke after Shaggy's line.
  Starry and the calculator each said their line when clicked.
- Opened again from the toolbar, no clue spoke after the line.
- Five more times: the Arabic ledger, the register tape, the fish hook and
  the paintbrush each spoke, then the final clue brought its own line.
- A click on Starry: the warning, and the main menu with `j` signed in.
- A second launch: New Mystery listed `j`. Both arrows still showed, in
  Jeff's screenshot (below).

The log doesn't record the mouse over a clue, so its text is the pass's
check, with frames of two clues' texts looked at.

**Deviations.**

- **A click during Shaggy's line does nothing.** The Background and §Scope 8
  above say it stops the line, and the new clue's click with it. The scene
  passes clicks on only once the line has ended (`0x478230`, `0x4507B0`).
  The engine and the pass follow the game, and the format page has it.
- **Sign In's arrows don't go.** Criterion 6 and §Scope 4 expected them gone
  with nothing to scroll. The engine does hide the two buttons, but
  `BKGD_SignIn.PICT` has both arrows painted in at the same places, and the
  buttons' pictures at rest (`Mummy.MMP` 1639 and 1636) equal it pixel for
  pixel. So it looks the same either way, as the game's own pictures make
  it.

**The 47 changed *Jinx* lines** are F9's: the 34 `level` lines; WP-159's
three for its Suspects and Clues click, which moved to the new pass; and the
10 after them, renumbered.

**The engine's own choices**, not traced: a room with op 9 in its sequence
leaves at its next update; and a new clue whose picture can't be drawn still
speaks.

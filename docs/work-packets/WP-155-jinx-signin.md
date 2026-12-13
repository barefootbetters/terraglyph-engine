---
layout: default
title: "WP-155: Jinx's Sign In scene and the players (Gen 2)"
---

# WP-155: *Jinx*'s Sign In scene, and the players (Gen 2)

**Status:** ✅ Done 2026-12-13: all nine criteria met, criterion 6 with two items checked by the scripted pass instead of at a launch; both PRs merged ([Result](#result)). D1 and D2 [decided](#decisions) 2026-12-12. Pre-flight [READY](../reference/pre-flight-WP-155-2026-12-12.md) 2026-12-12.
**Phase:** 3 (the first Gen 2 scene on the way into the game)
**Depends on:** WP-154 (the volumes, D1), WP-153 ✅ (scenes by number, the button scene, sounds by channel), WP-152 ✅ (cursors and buttons), WP-151 ✅ (the scripts), WP-150 ✅ (sounds), WP-149 ✅ (pictures)
**Unblocks:** the Level scene (scene 3) and every scene a signed-in player resumes at; the save step WP-153 skips
**Companion EC:** [EC-029](../execution-checklists/EC-029-jinx-signin.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge's copy of the scene is read by the probe only. *Case File #1* has none of the five types.
**Estimated effort:** Two sessions, about 8 hours.

---

## Goal

The main menu's New Mystery opens *Jinx*'s Sign In scene, and the scene
works as the game's does. The player types a name on the on-screen keyboard
or the real one, or picks a saved player from the list, and presses Play.
Shaggy's lines prompt them when they wait. A new player is saved; a saved
player is loaded. Quit goes to the Quit scene.

This is the first step toward a playable *Jinx*: after Sign In come the
Level scene (a new player) and the scene a saved player left off at.

## Background

WP-152 to WP-154 built the main menu, the Quit scene and the Sound scene.
Play and New Mystery still only warn. New Mystery goes to scene 5, Sign
In. Play goes to the scene in the game state's slot 2, which is where a
signed-in player left off. With no one signed in, it is the game state's
default, 12.

**What drafting found (2026-12-12).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless), and read from the files with `Get-MmfwScript.ps1` and
`Get-MmfwIndex.ps1`.

### The scene

Scene 5 (case `0x403848`) builds `SceneSignIn` (`0x1E0` bytes, vtable
`0x4795F4`) from root field `0x94`, `theSignInScene` (object 1498). Its
constructor is `0x44E870`. The application's byte `+0x508`, set at start
(`0x402480`) and cleared here, is passed in. **`SignInScene`** is 56 bytes:

| Offset | Field | In *Jinx* | Evidence |
|---|---|---|---|
| `0` | background picture, cursor 100 (`0x431890`) | `Mummy.MMP` 33, `BKGD_SignIn.PICT` | code |
| `4` | music, played when `+0x508` is set: the first Sign In after the game starts (`0x43CB90`) | `Mummy.MMA` 1144, `GameCenter.aif` | code |
| `8` | the buttons, to the scene base (`0x438B30`) | `theSignInButtons` (1494), 42 `ThreeStateButton`s | code |
| `0xC` | the typed name's `TextDisplay` (`0x432100`) | `theSignInTextDiplay` (1496) | code |
| `0x10` | the player list's `SelectableTextDisplay` (`0x44F480`) | `theSignInScrollWindowTextDisplays` (1497), 4 rows | code |
| `0x14` | the `CharacterToLetterMap`, both ways (`+0x98`, `+0xA8`) | `theLetterMap` (1495), 37 entries | code |
| `0x18` | the key click, on a free channel (`0x44F040`) | `Mummy.MMA` 1286, `SignInClick.AIF` | code |
| `0x1C` | the opening line, also an idle prompt | 958, `SignIn_Intro.AIF` | code |
| `0x20` | the name prompt | 959, `SignIn_NamePrompt.AIF` | code |
| `0x24` | the done prompt | 957, `SignIn_DonePrompt.AIF` | code |
| `0x28` | the saved-game prompt | 960, `SignIn_ShaggySavedGame.AIF` | code |
| `0x2C` | Play's line | 956, `SignIn_ButtonPlay.AIF` | code |
| `0x30` | Quit's line | 961, `SignIn_ButtonQuit.AIF` | code |
| `0x34` | the idle time, ms (`0x433670`) | 30,000 | code |

### The buttons

| ID | Button | At | Pictures |
|---|---|---|---|
| 0 | Play | (505, 222) | `SignInPlay` 1640 |
| 1 | Quit | (4, 232) | `SignInQuit` 1641 |
| 2, 3 | the list's up and down arrows | (443, 156), (441, 280) | `SignInArrUp` 1639, `SignInArrDown` 1636 |
| 4 | backspace (the left arrow) | (427, 434) | `SignInArrLeft` 1637 |
| 5 | space (the right arrow) | (527, 434) | `SignInArrRight` 1638 |
| 6–41 | the letters a–z and 0–9 | along the bottom and sides | `SignIn_00` 1642 onward |

**`CharacterToLetterMap`** is 6-byte records: two bytes (the character, as
typed and as shown), then the letter's ID as a u32. `a`–`z` are 6–31, `0`–`9`
are 32–41, and space is 42, which has no button: button 5 types it.

### The text

The game draws text from pictures, one per letter, so no font comes from
Windows.

- **`Letter`** is 8-byte records: the letter's ID, then its picture.
  `theSignInScrollFont` (388) and `theSignInScrollHighlightFont` (389) each
  have 37, IDs 6–42 (`SignInScrollFont_a.PICT` is `Mummy.MMP` 1808).
- **`TextDisplay`** (10 bytes): u16 layer, s16 x, s16 y, the font. The
  typed name is at (219, 111), layer 201, in font 388.
- **`SelectableTextDisplay`** (22 bytes per row): u16 layer, s16 x, s16 y,
  the font, the highlight font, a highlight picture, and the picture's x
  and y. Four rows at x 188, y 169, 202, 235 and 268, with highlights
  `SignInYellow_01`–`_04` (1632–1635).

### What the scene does

- **Opening.** It lists the players (application `+0x70`, `0x43D420`),
  plays the opening line, and starts the idle timer.
- **Typing.** A letter button, or a key whose character is in the map
  (`0x44F120`, event 0), plays the click, restarts the idle timer, clears
  the list's selection and adds the letter (`0x44E6E0`). A name is at most
  10 letters. Space is refused first and after a space. Backspace is
  button 4 or event 2.
- **The list.** Up and down move the selection, scrolling at the ends
  (`0x44F9D0` cases 2 and 3). One click on a row selects it (`0x44FBD0`);
  two play it (`0x44FC60`). Event 1, the Delete key, deletes the selected
  player's save (`0x43CE70`) and removes the row.
- **Play** (`0x44EE70`). The current player is saved first (`0x43CED0`).
  - The selected row's name, or the typed one, is looked for among the
    players. A saved player is loaded (`0x43CF80`), and the next scene is
    their slot 2.
  - A new name makes a new player (`0x43CC70`), whose save is written at
    once. The next scene is 3, the Level scene (`theLevelScene`, root
    `0x98`, `0x44E330`).
  - With no name and no row, the name prompt plays instead, if no line is
    playing.

  Play's line plays, and when it ends the scene changes (`0x435140` →
  `0x43FC20` → application `+0x6C`).
- **Quit** (`0x44F9D0` case 1): Quit's line, then scene 4, the Quit scene.
- **Waiting** (`0x44FD10`, every 30 s): with a name typed, the done prompt.
  Otherwise one of two at random (`0x42B950`): the name prompt, or, with no
  players, the opening line and, with players, the saved-game prompt.

### Players

A player is `<name>.sav` in a folder the application builds (`0x43D940`).
The save is the game state (`0x401130`, a `0x430BE0` with five more
slots): the player's name as letters, then its slots. A new player's
state starts at slot 2 = 12, slots 4–6 = 921, 1024 and 1024 (the
volumes), and slots 19 and 21–24 = 0.

### The engine today

`runGen2()` runs scenes 8, 4 and 9. New Mystery warns that
`theSignInScene` isn't built. No Gen 2 player exists, so the Quit scene's
save step is skipped. Text has never been drawn in Gen 2.

## Scope

### In scope

**A. The format (docs repo).**

1. `docs/formats/mmfw-scripts.md`: `SignInScene`, `CharacterToLetterMap`,
   `Letter`, `TextDisplay` and `SelectableTextDisplay` mapped, each field
   with its evidence and address. The scene's buttons, keys, list, idle
   prompts and exits. The game state's layout as a `.sav` holds it. Hex
   from *Jinx* and Activity Challenge.
2. `tools/Get-MmfwScript.ps1`: the five types with `-Name`, in both titles.
   Every reference lands and names the right type, every letter in a map
   has a button and a picture in each font, and every row's highlight
   decodes.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **Text.** A line of letters drawn from a `Letter` font, as the game
   places them (pre-flight F1), in a new `mmfw_text.{h,cpp}`.
4. **Players**, per D1: listed, created, loaded, deleted and saved. The
   Quit scene's save step saves the signed-in player.
5. **The Sign In scene** as scene 5: the background, the 42 buttons, the
   typed name, the four-row list with its arrows and highlight, the
   keyboard, the click, the lines and the idle prompts, and the first
   Sign In's music. Play and Quit as the game does them, except where D2
   says. Loading a player doesn't change the volumes: they stay
   ScummVM's (WP-154 D1).
6. **Checks.**
   - At `resource` level 3, one line per object of the five types, as the
     probe prints them.
   - At `graphics` level 3, a scripted pass of Sign In with no window, in
     a scratch save folder: opened from New Mystery; a name typed with the
     buttons and the keyboard, with backspace, space and the length limit;
     Play, making a new player, then D2; reopened, the player listed,
     selected, played and loaded; the idle prompt; the player deleted;
     Quit to scene 4. The typed name's and list's MD5s at each step.
   - `tools/Invoke-SelfTest.ps1` gives each title an empty `savepath`
     (pre-flight F8), so the pass never touches real saves.
7. **Console:** `mms_info` shows the five types.

### Out of scope

- The Level scene (scene 3), and the scenes a saved player resumes at.
  They get D2's handling.
- The game's start (scene 0) and its first-run path. The engine still
  starts at the main menu.
- The keyboard on other scenes, and the TV remote on this one.
- Reading the original game's `.sav` files from a Windows install.
- Any change to Gen 1 code paths.

## Decisions

Decided by Jeff on 2026-12-12 ("Yes, as recommended"), and logged in
[DECISIONS.md](../ai/DECISIONS.md).

- **D1. Where players live: (a), ScummVM saves, as Gen 1 does (WP-028).**
  A player is a save whose description is their name, in ScummVM's save
  folder, one slot each. The save holds the game state as the game's
  `.sav` does. Players show in ScummVM's own save list and can be deleted
  there. *Not taken:* (b) the game's own `<name>.sav` files, byte for
  byte, in a folder under ScummVM's save path.
- **D2. Where Play leads while the next scenes aren't built: (a), back to
  the main menu, signed in.** After Play's line, a warning names the scene
  the game would open, and the menu opens with the player signed in. The
  menu's Play then warns as it does now. *Not taken:* (b) staying on Sign
  In.

## Dependencies

- *Jinx*'s data and `Scooby.exe` in `tools/exes/jinx/` (gitignored, on
  hand).
- Ghidra (headless), for the pre-flight's traces.
- WP-154's fork PR merged, and a fork worktree from
  `tools/New-ForkWorktree.ps1` based on it.
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-scripts.md` maps the five types, the scene's buttons, keys, list,
   prompts and exits, and the game state's `.sav` layout, each with an
   address and hex.
2. `Get-MmfwScript.ps1` checks the Sign In objects in *Jinx* and Activity
   Challenge with 0 faults, and fails on two damaged copies.
3. The engine's lines for the five types equal the probe's.
4. The scripted pass types, plays, makes, lists, loads and deletes a
   player as the game does, and ends at scene 4. It is shown to fail if
   two letters' IDs are swapped.
5. A damaged font letter or list row warns, names it, and the scene still
   opens with no crash.
6. Jeff, at a normal launch:
   - New Mystery opens Sign In, with Shaggy's opening line;
   - typing with the buttons and the keyboard shows the name, with
     backspace and space working;
   - Play makes a player, which then does what D2 says;
   - reopened, the player is in the list and loads on Play or two clicks;
   - waiting brings a prompt;
   - Delete removes the player, and Quit goes to the Quit scene;
   - under D1 (a), the player shows in ScummVM's save list.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing.
8. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`. The fork diff stays inside `engines/terraglyph/`.
9. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged, and *Jinx* only gains lines.

## Deliverables

- Fork PR on `scooby-engine`: text, players, the Sign In scene, the checks
  and the console's new types.
- Docs PR: `mmfw-scripts.md` and the probe updated, this WP's Result,
  WORK_INDEX and EC-029.

## Result

Executed 2026-12-13 per [EC-029](../execution-checklists/EC-029-jinx-signin.md),
whose step outcomes carry the full evidence. All nine criteria are met;
criterion 6's Delete and Enter were checked by the scripted pass, not at a
launch. Fork PR [barefootbetters/scummvm#140](https://github.com/barefootbetters/scummvm/pull/140)
merged (`0356b15fbd`), docs PR
[barefootbetters/terraglyph-engine#435](https://github.com/barefootbetters/terraglyph-engine/pull/435)
merged (`9722e1c`).

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Format page | Met | [mmfw-scripts](../formats/mmfw-scripts.md): `SignInScene`, `Letter`, `TextDisplay`, `SelectableTextDisplay` and `CharacterToLetterMap` field by field with addresses; the 42 buttons, the keys, Play, the idle prompts, the list and arrows; a player's `.sav` layout; hex from *Jinx* and Activity Challenge |
| 2 | Probe | Met | `Get-MmfwScript.ps1`: 6 of 6 Sign In objects in *Jinx* and in Activity Challenge, 0 faults on all three titles. bad-font fails with "theSignInScrollFont: record 0 at 4: resource 0x0000082B is member 2091 of Mummy.MMP, which has 2091"; bad-row with "reference -1494 is object 1494, a ThreeStateButton, not a Letter". Exit 1 for each |
| 3 | Lines equal the probe's | Met | 6 of 6 `sign in` lines equal `Mummy.mms.signin.csv`: `sign in check Mummy.mms: 6 objects, 0 failed` |
| 4 | The scripted pass | Met | `sign in scene: closed, 0 saved players; 72 events, 0 failed`, twice, identical but for the build stamp. It types `scooby doo` by key and button (IDs `24 8 20 20 7 30 42 9 20 20`), refuses a leading and a double space and an 11th letter (the space button, as the game's, checks no length, so it can add an 11th character), makes five players by Play and Enter, lists them by name ignoring case, scrolls with the arrows (the down arrow disabled at the end), loads one by two presses (scene slot 12), deletes all five, plays the name prompt for an empty Play, and Quits to scene 4 (previous 5). With `b` and `c` swapped in the scene's map, it logs `2 failed` |
| 5 | Damaged font or row | Met | bad-font warns naming `theSignInScrollFont` and letter 6, and the pass runs with 0 failed; bad-row warns once naming row 0, and the pass runs with 3 rows, `63 events, 0 failed`. Each logs `sign in check Mummy.mms: 6 objects, 1 failed`, reaches `self-test done`, and leaves no save |
| 6 | Jeff at a normal launch | Met, two items by the pass | Jeff, 2026-12-13: "it works", with a screenshot of the scene and his player. His logs: New Mystery to scene 5 with `SignIn_Intro.AIF` and `GameCenter.aif` looping; `j`, then `h123456789` typed (10 letters) and backspaced; Play made `j` in slot 1, warned of scene 3 and returned to the menu signed in; reopened, `1 players`, the saved-game and done prompts after 30 s idle; a click on row 0 loaded `j` and Play warned of scene 12; Quit's line, then scene 4, whose Yes saved `j`. `scummvm --list-saves --game=jinx` on his config lists slot 1, `j`. Delete and Enter weren't tried at a launch; the pass deletes five players and makes four by Enter. Jeff didn't remark on the hover font, so it and Enter stay Inferred. `mms_info` wasn't run |
| 7 | No direct file APIs | Met | `grep -E '(fopen\|std::ifstream\|CreateFile[AW]?)'` finds nothing in `engines/terraglyph/` |
| 8 | Build, scope | Met | TerraGlyph-only build: 0 errors, 0 warnings in `engines/terraglyph/`. The diff is eleven files of the scope lock, all in `engines/terraglyph/` |
| 9 | Gate | Met | Fork #140's `terraglyph-selftest` passed (run 49079449461): Showdown and Phantom 0 changed, 0 added; Jinx 0 changed, 3,557 added, 20 s. The local gate agreed: Showdown 67 s and Phantom 68 s unchanged, Jinx 18 s |

**Found on the way.**

- **Gen 1's baseline counts Jeff's saves.** The pre-flight's F8 gave every
  title an empty save folder. That changed 24 of Showdown's lines: its
  Sign In checks count the players in ScummVM's default folder (two
  Showdown saves today), and "NEWBIE" took slot 1 instead of 3. So only
  *Jinx* gets its own folder. Making Gen 1 hermetic needs its baselines
  accepted again, and is a change of its own.
- **Pushing a fork branch runs the self-test** with `main`'s tools. The
  first run of `wp-155-jinx-signin` would have used no save folder; it was
  cancelled while queued, and run again once #435 had merged.
- **Most added lines are the archive layer's.** Of *Jinx*'s 3,557, 3,464
  are `Opening hashed` and `createReadStreamForMember('Mummy.MMP')`, from
  the scene's letter pictures; 93 are `sign in` and `player` lines.
- **The runner was down** from 21:17 on 2026-12-12 until Jeff started it
  at 14:21 the next day; #140's run waited in the queue.

## Notes
- **The pre-flight** settled the open points: the text layout (F1); the
  `.sav` layout (F2); the list's order, hover and clicks (F3); the keys
  (F4); the idle timer (F5); a repeatable random draw (F6); two damaged
  copies (F7); and an empty save folder for the self-test (F8). The hover
  font and Enter are Inferred, for Jeff's check to settle.
- **Generation discipline.** Written against *Jinx*'s code. Other Gen 2
  titles stay in the probe.
- **Copyright posture.** No picture, sound or save goes into either repo.
- **Hand-off.** The Level scene (scene 3) is next. Its three level buttons
  set the level and lead into the game.

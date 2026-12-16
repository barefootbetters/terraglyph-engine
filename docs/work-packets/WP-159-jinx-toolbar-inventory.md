---
layout: default
title: "WP-159: Jinx's toolbar and inventory (Gen 2)"
---

# WP-159: *Jinx*'s toolbar and inventory (Gen 2)

**Status:** ✅ Done 2026-12-15 ([§Result](#result)). Drafted 2026-12-14. D1 and D2 [decided](#decisions) 2026-12-14. Pre-flight [READY](../reference/pre-flight-WP-159-2026-12-14.md).
**Phase:** 3 (the first Gen 2 room)
**Depends on:** WP-158 ✅ (the states, the clicks, op 7's items), WP-157 ✅ (the room, the sequence player, the avatars), WP-155 ✅ (players and saves)
**Unblocks:** Suspects and Clues (scene 10) and the Diary (scene 11), which the toolbar opens; the item uses of the rooms that have them; the other 29 rooms' toolbars, which are the same one
**Companion EC:** [EC-033](../execution-checklists/EC-033-jinx-toolbar-inventory.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge's toolbar (6 records, no slots) is read by the probe only; *Case File #1*'s (Gen 3) is listed only.
**Estimated effort:** One session, about 7 hours.

---

## Goal

In the Game Center, the toolbar at the bottom of the screen works as the
game's:

- the Mystery Machine opens and closes it;
- its four slots show the player's items. A click picks one up as the
  cursor; used on the room, it goes through the logic pool first, and
  where nothing holds, a gang member says a wrong-item line and the item
  goes back;
- the snack box shows the Scooby Snack count. With snacks, a click picks
  one up, and Scooby or Shaggy eats it, which lets the gang leave for the
  Sphinx and the pyramid. With none, Scrappy says so;
- Scrappy's button starts help: a click on an exit or a gang member, and
  Scrappy says a hint, with his mouth moving (D2);
- the main menu button plays its sound, saves, and the main menu comes
  back signed in;
- Suspects and Clues and the Diary warn, naming the scene, and the room
  stays (D1);
- ops 7, 8, 10 and 12 drive the toolbar as the game's do.

## Background

WP-158 made the Game Center's clicks work. Op 7 puts an item in the
player's items, but nothing shows it, and ops 10 and 7's toolbar step are
logged and skipped. The bottom of the screen is empty: Jeff noted at
WP-157's launch that the Mystery Machine is missing.

**What drafting found (2026-12-14).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless) and read from the files with `Get-MmfwScript.ps1`. Jeff
chose this packet as WP-158's hand-off named it.

### The toolbar

Tag 9 of the room record names a `ToolbarScene`. The room builds a
`ToolbarMolecule` from it (`0x444EF0`, `0x60` bytes, vtable `0x478ABC`)
and keeps it at `+0xF0`. 26 of the 30 rooms name the same one,
`theToolbarInfo` (387, 22 records); the boat trip, the credits, the finale
and the brand have none. Its records are tagged, as the room's
are, and read by its child scene (`0x4443E0`, vtable `0x478A68`, jump table
`0x444AAC`):

| Tag | Value in *Jinx* | What it is | Kept at |
|---|---|---|---|
| 0 | `toolbarInfo` (385), `ToolbarData` | the bar: rectangle (0, 410)–(640, 480), then −520, 30 and 15 | the molecule |
| 1 | `mainMenuPicture` (359), `HD.MMP` 1570 at (12, 0) | the main menu button, ID 0 (`0x442F00`) | `+0x38` |
| 2 | `suspectsCluesPicture` (360), `HD.MMP` 1591 at (215, 5) | the Suspects and Clues button, ID 3 | `+0x3C` |
| 3 | `theSlots` (363), `InventorySlots` | the four slots (`0x443100`) | `+0x40` |
| 4 | `mysteryMachineInstance` (361): `TOOLBAR_MM` at (530, 8) | the Mystery Machine (`0x442AD0`) | `+0x34` |
| 5 | `snackBoxInstance` (362): `TOOLBAR_SS` at (150, 2) | the snack box (`0x442490`) | `+0x30` |
| 6 | `boxNumbers` (386), 10 pictures | the snack box's digits 0–9 | the snack box's `+0x8C` |
| 7 | (35, 42) | where the digits go in the box | the snack box's `+0x98` |
| 8 | `theToolbarAvatarInstance` (372): `scrappyAvatar` at (90, 0) | Scrappy (`0x442D20`), with the dialog and effects volumes | `+0x2C` |
| 9 | `diaryPicture` (364), `HD.MMP` 1525 at (280, 5) | the Diary button (`0x443F60`) | `+0x44` |
| 10 | 12 × `InventoryData` (373–384) | each item's number and toolbar picture | the slots' `+0x44` |

All the buttons sit at layer 201. The refresh (the room's vtable `+0x34`,
`0x401D20`) empties the four slots, fills them from the player's items in
order, sets the snack box's count from slot 0 (`0x442940`: two digits from
tag 6) and shows the Diary while flag 4 is set (`0x444380`).

### The clicks

A toolbar click reaches the room's current state as slot 13 with an ID.
The normal state (`0x404020`, then `0x43E820`, jump table `0x43EC04`):

| ID | Button | Does |
|---|---|---|
| 0 | main menu | the stage's sound (`+0x500`, `Mummy.MMA` 961, `SignIn_ButtonQuit.AIF`, from `theCommonApplicationData`), then the leave state to scene 8, the main menu (`0x435140`) |
| 1 | Scrappy | the help state (`+0x1CC`) |
| 2 | the snack box | with slot 0 above 0, the snack state (`+0x1F4`); else, if no one is talking, Scrappy says the next of the stage's no-snack sounds (`+0x4DC`, `theScrappyNoScoobySnackSoundPool`, in turn) |
| 3 | Suspects and Clues | scene 10 (the application's `+0x6C`) |
| 4–7 | a slot | the inventory state with that slot's item (`0x43EE20`) |
| 8 | the Diary | scene 11 |
| 9 | the Mystery Machine | opens the toolbar if it is shut (`0x445270`), shuts it if it is open (`0x4452F0`); its animation plays label 227 |

Every ID but 3 and 8 first resets the idle timer.

### The inventory state

`GameCenterInventoryState` (vtable `0x4793A0`, room `+0x134`). Picking an
item up (`0x43EE20`) empties its slot, sets the cursor to `0x8A` + the
item (the item's own cursor in `theGameCursors`) and enters the state with
the item (`+0x18`). Then:

| Clicked | Handler | Context | If no statement holds |
|---|---|---|---|
| an exit | `0x43F600` | (1, 0, item, –, –, scene) | the wrong-item line |
| an avatar | `0x43F700` | (1, 2, item, avatar) | the wrong-item line |
| a picture or animation | `0x43F7E0` | (1, 1, item, –, ID) | the wrong-item line |
| a clickable, the toolbar | `0x43E310` | none | the wrong-item line |

A statement that holds plays its sequence and returns to the normal state.
**The wrong-item line** (`0x43F8C0`): if no one is talking, the next of tag
12's lines, in turn (`0x437FD0`, index `+0x130`), said by its avatar;
otherwise it waits for the talking to end (`+0x1F0`,
`PlayInvalidInventoryOnDoneTalkingState`). Then the normal state, and the
refresh puts the item back in its slot. The Game Center's pool has one
statement, the ushabti's, which wants no item, so every use there ends in
a wrong-item line: tag 12 is `theGangInvalidInventoryResponse` (399), four
lines.

### The snack state

`0x43F9C0`, vtable `0x4787E8`, room `+0x1F4`. Entering it plays the snack
box's label 232 and sets the cursor to 150 (`scoobySnackCursor`). An avatar
click (`0x43FA70`) on Scooby (1) or Shaggy (4), if not busy:

1. the avatar plays label 199 (`0x438120`), which only Scooby's and
   Shaggy's animations have;
2. the room's vtable `+0x48`: in the Game Center (`0x44DEC0`) flag 5 ← 1,
   then slot 0 − 1 and the toolbar shuts (`0x438260`);
3. the logic pool with (4, 3): a statement that holds runs silently. The
   Game Center has none.

Any other click is the wrong-item line. **Flag 5 is the Sphinx and pyramid
gate** of WP-158: while it is 0 those exits play a Scooby Snack line
instead. Snacks are earned in the Redemption Game, which isn't built.

### The help state

`0x43F0D0`, vtable `0x478740`, room `+0x1CC`. Entering it sets the stage's
cursor mode to 2 (`0x43CAC0`). If no one is talking:

| Clicked | Handler | Scrappy says |
|---|---|---|
| an exit | `0x43F120` | the exit's hint (`+0x1C`, `0x43FF70`) |
| an avatar | `0x43F2A0` | its `Avatar`'s tag 7 (`+0x38`, `0x43FF90`), unless −1 |
| a still picture | `0x43F440` | its hint (`+0x18`, `0x453E40`), unless −1; an animation finds none (`0x437CD0` looks in the still pictures only) |

Then the normal state. A still picture's hint is, Inferred, the
`PictureObject` field the format page lists as "a picture (−1 in every one
on hand)", so no picture in *Jinx* has one; Step 1 confirms it. Scrappy says them through his avatar on the toolbar
(`0x43FFA0` → `0x440000`: label 6 and the sound, as op 0 does).

**The hints are sounds.** The format page reads an `Avatar`'s tag 7 and an
`ExitMolecule`'s fifth field as pictures. They are `HD.MMA` sounds: the
Game Center's exits name 436, 439 and 437, and the gang 460 (Fred), 461
(Velma), 462 (Shaggy), 463 (Scooby) and 464 (Daphne), all named `…_SC.aif`
in `HD.MMA`, Scrappy's lines.

### The ops

| Op | The room's vtable | Does |
|---|---|---|
| 7 | `+0x38`, `0x401EC0` | WP-158's, now whole: items 1, 2 and 5 first pair (`+0x3C` removes 0, 5 or 2; 2 and 5 then become 6); then, if the toolbar is shut, it opens and the refresh follows (`0x445270`); else the refresh |
| 8 | `+0x3C`, `0x4020C0` | if the item is held, it is removed and the refresh follows |
| 10 | `+0x44`, `0x402270` | the snack box's label 232; the toolbar opens first if it is shut |
| 12 | `+0x40`, `0x402140` | if flag 4 is 0: flag 4 ← 1, the toolbar opens, the refresh shows the Diary |

*Jinx* uses op 7 10 times, 8 9 times, 10 13 times and 12 twice. The Game
Center: op 7 once (the ushabti) and op 10 three times (the Scooby Snack
lines).

### The save

The items are field 5 (WP-158). The snack count is slot 0 and the Diary
flag 4, both already saved. No new field.

### The engine today

`MmfwRoom` runs the normal, sequence and leave states, the clicks, the
exits and the idle timer. Tags 9 and 12 are read and kept for later
packets. Op 7 adds the item and logs its toolbar step; op 10 is logged and
skipped; ops 8 and 12 are skipped. Nothing is drawn below the room.

## Scope

### In scope

**A. The format (docs repo).**

1. `docs/formats/mmfw-scripts.md`: the toolbar's record and each of its
   types (`ToolbarScene`, `ToolbarData`, `InventorySlots`, `InventoryData`,
   `AnimationInstance`, `Picture`, `PictureWithoutLayer`,
   `RawPictureList`); the toolbar's IDs and clicks; the inventory, snack
   and help states; tag 12's lines; ops 7, 8, 10 and 12; the hints as
   sounds. Each with its address, and hex from *Jinx*.
2. `tools/Get-MmfwScript.ps1`:
   - every `ToolbarScene` tag lands on its type, in *Jinx* and Activity
     Challenge;
   - the buttons', slots', digits' and items' pictures land in `HD.MMP`;
   - each item has its cursor, `0x8A` + its number, in the cursor set;
   - an `Avatar`'s tag 7 and an `ExitMolecule`'s hint are read as `HD.MMA`
     sounds, and land.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **The toolbar**: built from tag 9 and drawn as the game draws it. The
   Mystery Machine opens and shuts it; the refresh shows the items, the
   snack count and the Diary.
4. **The buttons**, by ID, as the normal state takes them. Main menu: its
   sound, the player saved with the room's mark, then the main menu signed
   in. Suspects and Clues, and the Diary: D1.
5. **The inventory state**: the item as the cursor; exits, avatars,
   pictures and animations through the logic pool first; else tag 12's
   next line, and the item back.
6. **The snack state and the help state**, with Scrappy talking (D2).
7. **The ops**: 7 whole (its pairs and the toolbar), 8, 10 and 12.
8. **Checks.**
   - At `resource` level 3, one line per object of the newly checked
     types, as the probe prints them.
   - At `graphics` level 3, a new scripted pass, after WP-158's, in a
     scratch save folder. A new player's room opens with its mark set. The
     pass:
     - opens and shuts the toolbar with the Mystery Machine;
     - clicks the ushabti, so item 7 fills the first slot;
     - picks it up and uses it on Fred, the beetle, the exit to 34 and the
       toolbar, so four wrong-item lines play in turn and the item goes
       back each time;
     - clicks the snack box with no snacks, twice;
     - starts help and clicks each exit and each gang member;
     - clicks Suspects and Clues, and the Diary (D1);
     - sets slot 0 to 2, picks up a snack and gives it to Fred, then picks
       up another and gives it to Scooby;
     - clicks the exit to 34, which now leaves (WP-158 D1);
     - opens the room again, clicks the main menu button, and reads the
       save back.

     Each line names the button or handler, the context, the statement or
     fallback, the line or sequence, and the screen's MD5 at each wait.
     Every player is deleted.

### Out of scope

- Suspects and Clues (scene 10) and the Diary (scene 11): each is a packet
  of its own (D1).
- The Redemption Game, where snacks are earned.
- The other rooms' item uses, though they run on the same code. Their
  records are checked by the probe.
- The films (WP-157 D1).
- Any change to Gen 1 code paths.

## Decisions

Decided by Jeff on 2026-12-14 (the recommended option on both), and logged
in [DECISIONS.md](../ai/DECISIONS.md).

- **D1. Suspects and Clues, and the Diary.** Scenes 10 and 11 aren't
  built.
  - **(a), taken: a warning, and the room stays.** A warning names the
    scene, and the Game Center stays as it was, the toolbar open. The game
    comes back to the room from both, so nothing is lost.
  - *Not taken: (b) a warning, and back to the menu,* as WP-158's exits
    do.
  - *Not taken: (c) build them here,* which would about double the packet.
- **D2. Scrappy's help and the snacks.**
  - **(a), taken: in this packet.** Scrappy talks with his mouth moving;
    his hints, the no-snack line, and giving a snack. The pass sets the
    snack count, since the Game Center can't earn one.
  - *Not taken: (b) later,* with Scrappy's button and the snack box only
    logging their clicks.

## Dependencies

- *Jinx*'s data and `Scooby.exe` (gitignored, on hand; the CI copy in
  `C:\terraglyph-ci\games\jinx`).
- Ghidra (headless), for Step 1's details.
- A fork worktree from `tools/New-ForkWorktree.ps1` based on
  `scooby-engine` at WP-158's merge (`219798bbcc`).
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-scripts.md` maps §Scope 1, each with an address and hex.
2. `Get-MmfwScript.ps1` checks the types in §Scope 2 in *Jinx* and
   Activity Challenge with 0 faults, and fails on two damaged copies.
3. The engine's lines for the newly checked types equal the probe's.
4. The scripted pass, as §Scope 8 lists:
   - the Mystery Machine opens and shuts the toolbar;
   - item 7 fills the first slot; picked up, the cursor is 145 and the
     slot empty;
   - each use plays the next of tag 12's four lines, said by its avatar,
     and the item goes back to its slot;
   - the snack box with no snacks: Scrappy's two no-snack sounds, in turn;
   - help: Scrappy says 436, 439 and 437 for the exits, and each gang
     member's tag 7;
   - Suspects and Clues, and the Diary: D1's warning, and the room stays;
   - the snack to Fred is the wrong-item line; to Scooby: label 199, flag
     5 set, slot 0 down to 1, the toolbar shut;
   - the exit to 34 then plays its leave sequence, not a Scooby Snack line;
   - the main menu button plays `Mummy.MMA` 961, and the main menu comes
     back with the player signed in;
   - the save reads back with item 7, slot 0 = 1 and flag 5.

   The pass is shown to fail with the snack state taking Fred.
5. A damaged item picture or hint warns and names it, and the room carries
   on with no crash.
6. Jeff, at a normal launch:
   - the Mystery Machine is at the bottom, and opens and shuts the
     toolbar;
   - the ushabti goes into a slot;
   - picked up and used on a gang member, a wrong-item line plays and it
     goes back;
   - the snack box: Scrappy says there are none;
   - Scrappy's button, then an exit or a gang member: a hint;
   - Suspects and Clues, and the Diary: the warning, and the room stays
     (D1);
   - the main menu button: the main menu, signed in.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
8. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. *Jinx* gains the new pass's lines and changes only
   the lines pre-flight F11 names, accepted by Jeff with an accept run.

## Deliverables

- Fork PR on `scooby-engine`: the toolbar, the buttons, the three states,
  the ops and the pass.
- Docs PR: `mmfw-scripts.md` and the probe, then this WP's Result,
  WORK_INDEX and EC-033.

## Result

Executed 2026-12-14 and 2026-12-15 per
[EC-033](../execution-checklists/EC-033-jinx-toolbar-inventory.md), whose
step outcomes carry the full evidence. All eight criteria are met. Four
deviations are named below. Fork PR
[barefootbetters/scummvm#145](https://github.com/barefootbetters/scummvm/pull/145)
merged (`31b0654583`), docs PR
[barefootbetters/terraglyph-engine#447](https://github.com/barefootbetters/terraglyph-engine/pull/447)
merged (`065bebf`).

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Format page | Met | [mmfw-scripts](../formats/mmfw-scripts.md#the-toolbar): *The toolbar*, with its record, 7 types, slide, refresh, buttons, cursor, three states and four ops, each with its address; hex from *Jinx* |
| 2 | Probe | Met | `Get-MmfwScript.ps1`: 0 faults over *Jinx* (toolbar 78 of 78), Activity Challenge (39 of 39) and *Case File #1* (Gen 3). bad-item fails with "statue: record 0: resource 0x27107FFD is member 32765 of HD.MMP, which has 1613"; bad-hint with "fredAAvatar: record 12: resource 0x271003E8 is member 1000 of HD.MMA, which has 507". Exit 1 for each |
| 3 | Lines equal the probe's | Met | At the final commit: 78 `toolbar`, 977 `room` and 19 `clicks` lines against the CSVs, 0 differ |
| 4 | The scripted pass | Met | `toolbar pass: closed, 39 clicks, 0 failed`, covering each step the criterion lists. With the snack state taking Fred: 3 failed. Two checks were added after Jeff's launches: the snack box back 2 s after op 10 (1 failed without its callback), and another count changing the screen (1 failed with the old layer) |
| 5 | Damaged picture or hint | Met | At the final commit. bad-item: `toolbar Mummy.mms 380 statue InventoryData FAIL: … member 32765 of HD.MMP, which has 1613`; a warning names "the toolbar's item statue", its slot shows no picture, and the pass fails 15 checks, since the item can't be picked up. bad-hint: `room Mummy.mms 45 fredAAvatar Avatar FAIL: … member 1000 of HD.MMA, which has 507`; a warning names "fredAAvatar's hint (tag 7)", Scrappy says nothing, and the pass fails 1. Each run reaches `self-test done` |
| 6 | Jeff at a normal launch | Met, two parts by the pass | Four launches, 2026-12-14 and 2026-12-15, below |
| 7 | No direct file APIs; build; scope | Met | The grep finds nothing in `engines/terraglyph/`. TerraGlyph-only build: make exit 0, 0 warning or error lines. The diff is six files, all on the scope lock: `mmfw_room`, `mmfw_sequence` and `terraglyph`, `.h` and `.cpp` each |
| 8 | Gate | Met, one deviation | The final push run (49565657197): Showdown and Phantom pass (202,509 and 200,183 lines), *Jinx* fails on its changed lines alone. Jeff's accept run (49599099047) passed, and the push run's second attempt passed: Showdown 83 s, Phantom 93 s, *Jinx* 33 s and 51,727 lines. **Deviation:** 114 changed lines, not F11's 70 at most (below) |

**Jeff's launches.**

1. New player `j`, at `deea24eb7c`. The pyramid exit's Scooby Snack line
   opened the toolbar, and then "the scooby snack box is also missing", with
   a screenshot. The ushabti went into the items.
2. New player `jj`, at `ed3fda582b`: the box was back but "empty". The main
   menu button: its sound, then the menu with `jj` signed in.
3. New player `jjj`, at `7a81ab3d61`: "ok Scooby ate the scooby snack". The
   log: the snack state, label 199, flag 5, slot 0 from 1 to 0, the toolbar
   shut.
4. `jjj` again: the Mystery Machine opened the toolbar; the statue picked up
   (cursor 145) and used on Fred, who said `HD.MMA` 6; Scrappy's help on
   Velma, `HD.MMA` 461; Suspects and Clues, the warning, and the room
   stayed.

**Two parts by the pass.** Jeff clicked the empty snack box while the gang's
timeout sequence played, so the click did nothing, as in the game; the
no-snack line is the pass's check. The Diary needs flag 4, which nothing
built yet sets, so its warning is the pass's too.

**Deviations.**

- **114 changed lines, not 70 at most.** 65 are F11's: 61 Game Center
  screens and 4 op lines. The other 49 are `room` lines whose MD5 changes
  because their hint is now read as a sound: 22 `Avatar`, 24 `ExitMolecule`
  and 3 `PictureObject`.
- **Two drawing bugs reached Jeff's launches.** The snack box vanished after
  its shake: its builder registers `0x4428E0` under key 0, which the engine
  lacked. Then its count was drawn under its picture: the builder puts the
  digits at the box's layer + 10. The pass had checked the count's flag, not
  the screen.
- **Still pictures have hints in three rooms** (`HD.MMA` 431, 426 and 442).
  The help state's section above, from the format page, put them all at
  none.
- **The pass empties slot 0 before the no-snack clicks.** A new player
  starts with one snack (`0x401130`).

**Inferred, and named on the format page**: the toolbar's place in the
drawing order, and that a click in its viewport that misses every button
reaches the room.

## Notes

- **The pre-flight**
  ([pre-flight-WP-159](../reference/pre-flight-WP-159-2026-12-14.md))
  settled the toolbar's record, its buttons and IDs, the three states, the
  hints, the ops, the save, two damaged copies and the lines that change.
  What it leaves to Step 1 is listed there.
- **Generation discipline.** Written against *Jinx*'s code. Activity
  Challenge's toolbar stays in the probe.
- **Copyright posture.** No picture, sound, film or save goes into either
  repo.
- **Hand-off.** Suspects and Clues (scene 10) and the Diary (scene 11) are
  the natural next packets; then the rooms the exits lead to.

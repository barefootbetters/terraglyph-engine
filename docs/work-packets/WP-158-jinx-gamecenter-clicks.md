---
layout: default
title: "WP-158: Jinx's Game Center: clicks, exits and the idle timer (Gen 2)"
---

# WP-158: *Jinx*'s Game Center: clicks, exits and the idle timer (Gen 2)

**Status:** ✅ Done 2026-12-14: all eight criteria met; seven deviations named; both PRs merged ([Result](#result)). D1 and D2 [decided](#decisions) 2026-12-14. Pre-flight [READY](../reference/pre-flight-WP-158-2026-12-14.md).
**Phase:** 3 (the first Gen 2 room)
**Depends on:** WP-157 ✅ (the room, the sequence player, the gang), WP-156 ✅ (the Level scene), WP-155 ✅ (players and saves)
**Unblocks:** the toolbar and inventory; scenes 21, 14 and 34, which the exits lead to; the other 29 rooms' clicks, which run on the same states
**Companion EC:** [EC-032](../execution-checklists/EC-032-jinx-gamecenter-clicks.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge's 3 rooms and *Case File #1*'s 12 (Gen 3) are read by the probe only.
**Estimated effort:** One session, about 6 hours.

---

## Goal

In the Game Center, the player's clicks do what the game's do:

- a gang member answers: the next line of their dialog, with moving
  mouths, or a fidget;
- the beetle, the tree and the sand play their animations;
- the jade ushabti: Fred talks, it goes into the player's items, and it is
  gone from the room, on this visit and every later one;
- an exit plays the gang's leave sequence, then a warning names the scene
  and the main menu comes back (D1). Towards the Sphinx or the pyramid,
  while the game's flag 5 is 0, one of three Scooby Snack lines plays
  instead and the room stays;
- left alone, the gang fidget, then talk to the player or play a timeout
  sequence (D2).

## Background

WP-157 built the room and its arrival. After the arrival the room stays,
and a click is only logged, naming what it would run (WP-157 D2).

**What drafting found (2026-12-14).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless) and read from the files with `Get-MmfwScript.ps1`. Jeff
chose this packet's scope on 2026-12-14: clicks and exits. The toolbar and
inventory are the next packet.

### The room's states

The room keeps a state manager (`+0x2C`; `0x42E4F0` sets the next state).
A click reaches the current state through a functor (`0x43BD60`, vtable
`0x4784B0`): it casts the receiver to `CommonInteractionSceneState` and
calls a slot by what was clicked.

| Clicked | Made by | Thunk | Slot |
|---|---|---|---|
| an exit | tag 2, `0x435701` | `0x40DE80` | 6 (`+0x18`) |
| an avatar | `0x42F270` | `0x42FAA0` | 7 (`+0x1C`) |
| a clickable | tag 8, `0x435EA3` | `0x43C2A0` | 8 (`+0x20`) |
| a still picture or an animation | tags 10, 11 | `0x43C2D0` | 14 (`+0x38`) |
| a line's end | `0x437DA0` | `0x43C2C0` | 11 (`+0x2C`) |

The Game Center (`0x44DD50`) adds two states to the base's:

- **The normal state** (`GameCenterNormalState`, vtable `0x4793F4`): the
  room at rest. Its clicks are below. Entering it starts the idle timer
  (`0x43E370` → `0x42FE50`), leaving stops it (`0x43E3C0` → `0x42FEA0`),
  and each click resets it (`0x42FEC0`).
- **The inventory state** (`GameCenterInventoryState`, vtable `0x4793A0`):
  while an item is held. It is the inventory packet's.

The base's states that the clicks use:

- **The sequence state** (`0x43EF30`, vtable `0x4786F0`; at `+0x1E0`, and
  at `+0x1D8` for exit sequences). It plays a sequence, then sets the
  state it holds (`+0x14`). Its click slots 6, 7, 8 and 14 are empty
  (`RET 4`): **a click while a sequence plays does nothing**.
- **The leave state** (`0x43FBD0`, vtable `0x47883C`, at `+0x1E4`).
  Entering it asks the application for the scene in its `+0x14`
  (`0x43FC20` → vtable `+0x6C`).

### The clicks

Each click but a clickable's first asks the room's logic pool (tag 19,
`0x437510`) with a context of six values (WP-157's conditions, `0x437550`).
A statement that holds names a sequence, which plays through the sequence
state and returns to the normal state.

| Click | Handler | Context | If no statement holds |
|---|---|---|---|
| exit | `0x44DCB0` → `0x43E3F0` | (0, 0, –, –, –, scene) | the exit sequence, then the leave state |
| avatar | `0x43E5B0` | (0, 2, –, avatar ID) | the avatar's own answer (`0x42FBF0`) |
| clickable | `0x43E6B0` | none | tag 7's sequence by chance, else the clickable's animation |
| picture or animation | `0x44DD30` → `0x43ECB0` | (0, 1, –, –, ID) | one of tag 18's sequences for the ID, at random (`0x437C40`) |

**An exit** (`0x44DCB0`):

1. An exit to any scene but 21 while flag 5 is 0 plays a Scooby Snack
   line instead, and the room stays: sequence 75, 76 or 77 by slot 25 (0,
   1, anything else; `0x43E280`). The three set slot 25 to 1, 2 and 1, so
   they go 75, 76, 77, 76, 77…
2. Otherwise `0x43E3F0`: the pool. If no statement holds, the exit
   sequence (`0x437AC0`) is chosen from the exit set (tag 5) by the scene,
   as the entrances are: the first one the first time (tag 22's flag,
   `0x437AF0`, set then), after that one of the others at random
   (`0x437BB0`).
3. The sequence plays (`+0x1D8`), then the leave state asks for the scene.
   The room's destructor sets its mark (WP-157).

**An avatar** (`0x42FBF0`). If it is busy (vtable `+0xC`), nothing.
Otherwise it either says its `Dialog`'s next line, in turn (`0x42F0D0`), or
fidgets: its animation's labels 3, 4 and 5 in turn (`0x42F190`, label
cycle `+0x34`). With both, the parity of a draw from the room's generator
picks (`0x42B8D0`). While anyone is talking (`+0x138`), only a fidget.

**A clickable** (`0x43E6B0`). A draw of 0 to 100 (`0x42B950`). If tag 7
is set and the draw is under the stage's chance for the level (`0x43CFE0`:
stage `+0x13C` to `+0x13E` by slot 3), tag 7's sequence plays. **Tag 7 is
that sequence**; the Game Center has none. Otherwise the clickable's
animation plays its next click label, in turn, when it is idle
(`0x431CF0`).

**The ushabti.** `GCLogicGrabJadeUshabti` (484) holds for picture 5 with
no item: sequence 64, `theGameCenterSequenceClickJadeUshabti`:

| Step | Op | Does |
|---|---|---|
| 0–2 | 0, 1, 33 | Fred (2) says `HD.MMA` 15 |
| 3 | 7 | item 7 into the player's items |
| 4, 5 | 14 | hides picture 5 and animation 35 (`GCushabtiSparkle`) |
| 6, 7 | 31, 32 | flag 87 ← 1 |

On every later arrival the startup pool's `GCStartupIfHaveStatueLogic`
(486, flag 87 == 1) runs `GCStartupIfHaveStatueSequence` (487) silently:
op 14 hides 35 and 5. WP-157's player skips op 14, so today the ushabti
comes back.

### The ops this packet adds

The Game Center's 41 sequences (its 31 and the gang's 10 in set 442) use
ops 0–5, 7, 10, 14–16 and 29–34. WP-157 runs all but 7, 10 and 14.

| Op | Value | Does | Game Center |
|---|---|---|---|
| 7 | item | the room's vtable `+0x38` (`0x401EC0`): if the item isn't held (`0x430EF0`), it joins the game state's items (`0x430E60`), the save's field 5. Items 1, 2 and 5 first pair with 0, 5 and 2 (vtable `+0x3C`); then the toolbar's animation | 1 |
| 10 | 0 | the room's vtable `+0x44` (`0x402270`): the toolbar | 3, the Scooby Snack lines |
| 13, 14 | ID | a still picture or animation of the room's shown or hidden (`0x437F30` → `0x4117D0`) | 4 hides |

None of the Game Center's sequences uses ops 6, 8, 9, 11–13 or 17–28.

### The idle timer

The gang's talker (room `+0x64`, `0x42FB40`) ticks every 5,000 ms
(`0x42FF30`) while the normal state holds:

- **Ticks 1 to 4:** an avatar at random (`0x42B950`), if it isn't busy and
  its animation has labels 3 to 5, fidgets (`0x42F190`).
- **Tick 5:** on the room's first timeout, tag 16's first line, if the
  room has tag 16. Otherwise a draw of 0 or 1: 0, a line at random from
  tags 16 and 14 (an avatar and a sound); 1, a sequence at random from tags
  17 and 15. Then the count starts again.

The Game Center has tag 14, `theGangOutsideGenericTimeoutStatements` (405,
8 lines); tag 15, `theGangOutsideWithPyramidLineGenericTimeoutSequences`
(437, 10 sequences of set 442); tag 17, `theGameCenterTimeoutSequences`
(494: 155, 156 and 157); and no tag 16.

### The engine today

`MmfwRoom` builds the room, its regions, cursors and hit test, and
`MmfwSequencePlayer` runs ops 0–5, 15, 16 and 29–34. A click logs what it
would run. Op 14 is logged and skipped. Tags 5, 12, 14, 15, 17 and 22 are
read and kept for later packets.

## Scope

### In scope

**A. The format (docs repo).**

1. `docs/formats/mmfw-scripts.md`: the room's states and how a click
   reaches them; each click's handler; the exit choice and the Scooby
   Snack rule; the avatar's answer; the clickables and tag 7; ops 7, 10,
   13 and 14; `Dialog`, `CharacterWithSound` and `SequenceIDs`; the idle
   timer. Each with its address, and hex from *Jinx*.
2. `tools/Get-MmfwScript.ps1`:
   - a `Dialog`'s lines each land;
   - a `CharacterWithSound`'s avatar is placed in each room that uses it,
     and its sound lands;
   - op 13's and 14's ID is a still picture or animation of each room
     whose sets hold the sequence;
   - every exit has sequences in its room's exit set;
   - `-Idle <seed>,<ticks>` prints the idle timer's picks for a room.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **The states**: normal, sequence and leave, as above. Clicks while a
   sequence plays do nothing.
4. **The clicks**: the exits, the gang, the clickables, and the still
   pictures and animations, each through the logic pool first, as the
   normal state does.
5. **The ops**: 7 (the item into the game state's items, saved), 13 and
   14. Op 10 and op 7's toolbar animation are logged by name and skipped,
   as the toolbar packet's. An item that op 7 pairs (1, 2 or 5) warns: its
   pairing is the inventory packet's.
6. **The exits**: the Scooby Snack rule, the exit sequence, then D1.
7. **The idle timer**, per D2.
8. **Checks.**
   - At `resource` level 3, one line per object of the newly checked types,
     as the probe prints them.
   - At `graphics` level 3, a new scripted pass, after WP-157's, in a
     scratch save folder. A new player's room opens with its mark set. The
     pass:
     - clicks each avatar twice;
     - clicks each clickable twice;
     - clicks the ushabti, then where it was;
     - clicks the exits to 34, 14 and 34, with flag 5 at 0;
     - runs the idle timer's ticks from a fixed seed;
     - clicks the exit to 21;
     - reads the save back;
     - opens the room again;
     - clicks the exit to 21 again.

     Each line names the handler, the context, the statement or fallback,
     and the sequence or animation, with the screen's MD5 at each wait.
     Every player is deleted.

### Out of scope

- The toolbar, the inventory and Scooby Snacks: the inventory state, op
  10, op 7's toolbar animation and its pairs, tag 9, tag 12's lines. The
  next packet.
- Scenes 21, 14 and 34: each is a room packet of its own.
- The films (WP-157 D1).
- The other 29 rooms' clicks, though they run on the same code. Their
  records are checked by the probe.
- Any change to Gen 1 code paths.

## Decisions

Decided by Jeff on 2026-12-14 (the recommended option on both), and logged
in [DECISIONS.md](../ai/DECISIONS.md).

- **D1. After an exit.** Scenes 21, 14 and 34 aren't built.
  - **(a), taken: a warning, and back to the menu.** The leave sequence
    plays, the room closes (its mark set), the player is saved, a warning
    names the scene, and the main menu comes back signed in, as WP-155 and
    WP-156 did.
  - *Not taken: (b) come back in.* The Game Center reopens as if arriving
    from that scene, so its entrance plays.
  - *Not taken: (c) stay.* The room stays after the leave sequence, with
    the gang where it walked them.
- **D2. The idle timer.**
  - **(a), taken: in this packet.** The gang fidget and talk when the
    player is idle, as the game's do.
  - *Not taken: (b) later.* A timeouts packet, with the room still between
    clicks until then.

## Dependencies

- *Jinx*'s data and `Scooby.exe` (gitignored, on hand; the CI copy in
  `C:\terraglyph-ci\games\jinx`).
- Ghidra (headless), for Step 1's details.
- A fork worktree from `tools/New-ForkWorktree.ps1` based on
  `scooby-engine` at WP-157's merge (`7829015a3d`).
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-scripts.md` maps §Scope 1, each with an address and hex.
2. `Get-MmfwScript.ps1` checks the types in §Scope 2 in *Jinx* and
   Activity Challenge with 0 faults, and fails on two damaged copies.
3. The engine's lines for the newly checked types equal the probe's, and
   the pass's idle picks equal `-Idle`'s from the same seed.
4. The scripted pass, as §Scope 8 lists:
   - each avatar answers as `0x42FBF0` does, its lines with their mouths;
   - each clickable plays its labels in turn;
   - the ushabti plays sequence 64, puts item 7 in the items, hides
     picture 5 and animation 35, and sets flag 87; a click where it was
     reaches the background;
   - the exits to 34, 14 and 34 play 75, 76 and 77, and the room stays;
   - the exit to 21 plays 65 the first time (flag 7), then D1;
   - the save reads back with the mark, item 7 and flags 7 and 87;
   - the room opens again with the ushabti hidden by the startup pool;
   - the second exit to 21 plays one of 66 to 68.

   The pass is shown to fail with the exit's first-time check reversed.
5. A damaged hide step or dialog line warns and names it, and the room
   carries on with no crash.
6. Jeff, at a normal launch:
   - the gang answer his clicks;
   - the beetle, the tree and the sand move;
   - the ushabti goes, and stays gone when he comes back;
   - the Sphinx and pyramid exits play the Scooby Snack lines, and the
     room stays;
   - the town exit plays the gang leaving, then the warning and the menu
     (D1);
   - left alone, the gang fidget and talk (D2).
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
8. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. *Jinx* gains the new pass's lines and changes only
   the four room lines that list the tags kept for later packets (pre-flight
   F11), accepted by Jeff with an accept run.

## Deliverables

- Fork PR on `scooby-engine`: the states, the clicks, the ops, the exits,
  the idle timer and the pass.
- Docs PR: `mmfw-scripts.md` and the probe, then this WP's Result,
  WORK_INDEX and EC-032.

## Result

Executed 2026-12-14 per
[EC-032](../execution-checklists/EC-032-jinx-gamecenter-clicks.md), whose
step outcomes carry the full evidence. All eight criteria are met. Seven
deviations are named below. Fork PR
[barefootbetters/scummvm#143](https://github.com/barefootbetters/scummvm/pull/143)
merged (`219798bbcc`), docs PR
[barefootbetters/terraglyph-engine#444](https://github.com/barefootbetters/terraglyph-engine/pull/444)
merged (`31b5ada`).

| # | Criterion | Status | Evidence |
|---|---|---|---|
| 1 | Format page | Met | [mmfw-scripts](../formats/mmfw-scripts.md): tags 5, 7, 8, 10, 11, 12/14/16, 15/17, 18 and 22 in the room's tag table; ops 7, 8, 10, 13 and 14 in the sequence player's; new sections *The states and the clicks*, *The exits*, *An avatar's answer* (`0x42FBF0`) and *The idle timer* (`0x42FF30`); `Dialog`, `CharacterWithSound` and the `Clickable` click count. Each with its address and hex from *Jinx*. Tag 18 and the stage's chance for tag 7 stay Unknown |
| 2 | Probe | Met | `Get-MmfwScript.ps1`: 0 faults over *Jinx* (rooms 977 of 977, clicks 19 of 19), Activity Challenge (117 of 117, 1 of 1) and *Case File #1* (Gen 3). Six *Jinx* exits and one Bonus exit with no sequences are noted, and room 837's lack of 789's op 14 ID 2. bad-hide fails with "theGameCenterSequenceClickJadeUshabti: step 4: op 14 names ID 6, which no room that plays it has as a still picture or animation"; bad-dialog with "fredAvatarDialog: record 0: resource 0x27107FA0 is member 32672 of HD.MMA, which has 507". Exit 1 for each. `-Idle 147,15` prints 15 ticks, exit 0 |
| 3 | Lines equal the probe's | Met | 19 `clicks` lines against the 19 rows of `clicks.csv`, 0 differ; 977 `room` lines against `rooms.csv`, 0 differ (`room check Mummy.mms: 977 objects, 0 failed`). The pass's ten idle ticks from seed 147 equal `-Name theGenterCommonInfo -Idle 147,10` line for line |
| 4 | The scripted pass | Met | `game center clicks: closed, 23 clicks, 0 failed`. The gang twice each: a line with its mouths ("the same") on an even draw, a fidget (labels 3, then 4) on an odd one. The beetle, tree and sand twice each: labels 2, then 3, back at rest between. The ushabti: sequence 64, then `item 7 held, picture 5 hidden, animation 35 hidden, flag 87 is 1`; a click where it was reaches `the background: nothing`. The exits to 34, 14 and 34 play 75, 76 and 77 by slot 25, and the room stays. The exit to 21: `the first time (flag 7), 0 of 4: sequence 65`, then the leave and D1. The save reads back `mark 1, items 1, item 7 held, flag 7 is 1, flag 87 is 1`. The room again from Sign In: the startup pool's sequence 49 runs silently and the ushabti stays hidden (checked). The second exit to 21: `again (flag 7 set) … 3 of 4: sequence 68`. With the first-time check reversed: 2 failed |
| 5 | Damaged step or line | Met | bad-hide: `room Mummy.mms 485 … FAIL: step 4: op 14 names ID 6 …`; the pass fails the ushabti's 2 checks. bad-dialog: `220 fredAvatarDialog Dialog FAIL: record 0: resource 0x27107FA0 is member 32672 of HD.MMA, which has 507`; the pass fails Fred's answer. Each run reaches `self-test done` and leaves no player behind |
| 6 | Jeff at a normal launch | Met, one part by the pass | Two launches, 2026-12-14. The first, new player `j`, with a screenshot of the room without the ushabti: "I picked up the shiny statue". His log: the ushabti's sequence 64, item 7, both hidden, flag 87; the pyramid exit's Scooby Snack line (75) with the room staying; four fidgets, then the timeout sequence 366, two clicks during it doing nothing; Daphne, Velma, Scooby and Shaggy fidgeting and Fred's line; the town exit, the leave, `the Game Center's exit leads to scene 21, which isn't built yet, so the main menu comes back with j signed in`. The second, new player `jj`: the beetle and tree played label 2, the ushabti again, and the town exit played the first-time sequence 65. **One part by the pass:** Jeff didn't sign in again and press Play, so the ushabti staying gone is the pass's check (criterion 4), not his. The sand wasn't clicked at a launch either; the pass clicks it. The first launch's town exit is below |
| 7 | No direct file APIs; build; scope | Met | The grep finds nothing in `engines/terraglyph/`. TerraGlyph-only build: make exit 0, 0 warning or error lines. The diff is six files, all on the scope lock: `mmfw_room`, `mmfw_sequence` and `terraglyph`, `.h` and `.cpp` each. `mmfw_script` and `console.cpp` needed no change |
| 8 | Gate | Met, one deviation | Local gate against WP-157's run (`7829015`): Showdown 94 s and Phantom 99 s, 0 changed, 0 added; *Jinx* 30 s, 71 changed, 1,883 added. #143's first push run (49349999905) failed on those 71 and one Phantom line (below). Jeff's accept run (49366627120) passed with Showdown and Phantom at 0 changed and *Jinx* at 71, and recorded them; the push run's second attempt passed (Showdown 202,509 lines, Phantom 200,183, *Jinx* 49,859). **Deviation:** 71 changed lines, not F11's four (below) |

**Deviations.**

- **71 changed lines, not four.** F11 named WP-157's four room summaries,
  which now read "tags 9, 12". The other 67 follow from two fixes to
  WP-157's room, both needed for the clicks to work:
  - 46 `key N, no callback` lines: the avatars' animation keys now have
    callbacks (45 are Scooby's key 1, one Daphne's);
  - 14 `HD.MMP` open lines and 7 arrival screen MD5s: the avatars come
    back to rest between lines instead of running on into labels they
    don't show, and the clickables and the sparkle now draw.
- **The avatars' keys, traced and kept in the room.** Key 0 sends an avatar
  to its rest label (`0x4414C0` registers `0x4418A0`); key 2 holds it
  (`0x441820` → `0x406530`); Scooby's key 1 clears his busy byte (`0x42F810`,
  `+0x50`, read by `0x42FB30`). They belong to the animation player, but
  `mmfw_anim` isn't on the scope lock, so the room handles them after each
  avatar's update. Which avatars have Scooby's class is Inferred from a key
  1 in the rest label; the game knows it from the class.
- **Placed animations and clickables start at their first label.** WP-157
  loaded them but never ran them, so the sparkle and the clickables weren't
  drawn and couldn't be clicked. Starting at the first label is Inferred.
- **A click lands on a sprite's opaque pixels** (Inferred), not its
  bounding box: a gang member's box covered the clickables before them.
  Exits stay rectangles.
- **The arrival's entrance keeps the engine's generator.** The room's own
  generator (seeded by the pass) drives the clicks and the idle timer;
  `chooseEntrance` still draws from the engine's, as WP-157 left it.
- **Scooby's queued label** (`+0x40`, played when key 1 fires) isn't
  modelled: nothing in the Game Center queues one.
- **Slot 12 of the sequence state** (`0x43FE80`): what calls it is still
  Unknown. The other three details left to Step 1 are on the format page.

**Found on the way.**

- **Flag 7 was already set at the first launch's first town exit.** Jeff's
  new player `j` got the "again" sequence 68, not the first-time 65. Nothing
  in that log writes flag 7 before the click; its save holds only flags 7
  and 87. A headless run of the same path (Sign In, Level, the first
  arrival) with a watch on flag 7 kept it at 0 until the exit, and the
  second launch, new player `jj`, played 65. Not reproduced, not explained;
  the next packet that touches the town exit can watch for it.
- **A Phantom flake failed #143's first push run**: a narrator line that
  found 4 streams playing in the baseline played this time. It passed
  locally with 0 changes and at 0 changed in the accept run. EC-022 records
  the same kind of line failing on an untouched base.
- **The pass needs a settle after each open.** At 0 ms no avatar had drawn,
  so its region was empty; the pass now runs the room until it's quiet
  first.

## Notes

- **The pre-flight**
  ([pre-flight-WP-158](../reference/pre-flight-WP-158-2026-12-14.md))
  settled the states, the clicks, the exits, the ushabti, the ops, the idle
  timer, the save's items, two damaged copies and the lines that change.
  What it leaves to Step 1 is listed there.
- **Generation discipline.** Written against *Jinx*'s code. Other Gen 2
  titles stay in the probe.
- **Copyright posture.** No picture, sound, film or save goes into either
  repo.
- **Hand-off.** The toolbar and inventory are next: the inventory state,
  ops 7's toolbar and 10, the items' pairs and tag 12's lines.

---
layout: default
title: "WP-167: Jinx's Servants Chamber (Gen 2)"
---

# WP-167: *Jinx*'s Servants Chamber (Gen 2)

**Status:** 📝 Drafted 2026-12-19. D1 to D3 [decided](#decisions) 2026-12-19. Pre-flight [READY](../reference/pre-flight-WP-167-2026-12-19.md).
**Phase:** 3 (Gen 2)
**Depends on:** WP-157 ✅ and WP-158 ✅ (the room, its arrival, clicks, exits and idle timer), WP-159 ✅ (the toolbar, items and the Diary's op 12), WP-161 ✅ (films), WP-163 ✅ (the Diary), WP-164 ✅ and WP-165 ✅ (the hit test and sprite blocking)
**Unblocks:** the other 27 `GenericScene` rooms, which this packet's room scene serves; the Pyramid Interior, whose exit leads here
**Companion EC:** [EC-041](../execution-checklists/EC-041-jinx-servants-chamber.md)
**Pre-flight:** Yes. The packet locks facts in `docs/formats/`, changes a tool script and adds code under `engines/terraglyph/`.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*. Activity Challenge's three rooms are `GenericScene`s too, but none is opened here.
**Estimated effort:** One session, about 70 minutes of its own time, then Jeff's launch, accept run and merges. The basis is WP-163: about 50 minutes for one scene; this one has two rooms, three new ops, two console commands and a longer pass. Each gate run is about 7 minutes.

---

## Goal

Scene 18, the Servants Chamber, plays as the game's, in both its rooms:

- **with Daphne** (flag 78 clear): Daphne and Fred, the map on the wall,
  the Diary on the floor, three things to click, and the gang's lines;
- **without Daphne** (flag 78 set): Fred alone and the Diary.

The player reaches it with a console command (D1), since the Pyramid
Interior before it isn't built. Its one exit plays its sequence, then the
main menu comes back with the player signed in (D2).

## Background

**What drafting found (2026-12-19).** Traced in *Jinx*'s `Scooby.exe`
(Ghidra, headless) and read from `Mummy.mms` with a scratch reader.

### Scene 18 and its two rooms

Case `0x402BA3` of the application's switch reads flag 78
(`0x430E40`). Set, it builds the room from the application's `0x30`,
`theServantsChamberSceneWithoutDaphne` (838); clear, from `0x2C`,
`theServantsChamberSceneWithDaphne` (821). Both go to the same
constructor, `0x44DF40`, with scene number 18.

A `GenericScene` is 4 bytes, its room. *Jinx* has 28 of them, every room but
the Game Center. The constructor builds the room base (`0x401CB0`), sets
the vtable `0x479490`, makes the normal state (`0x403FB0`, vtable
`0x4744EC`) and runs the arrival (`0x437230`). Set against the Game
Center's, the room differs in two slots and the normal state in four:

| What | Game Center | `GenericScene` |
|---|---|---|
| room slot 18, a snack eaten | `0x44DEC0`: flag 5 ← 1, then `0x438260` | `0x438260`: slot 0 less one, the toolbar shut. No flag 5 |
| normal state slot 6, an exit | `0x44DCB0`: the Scooby Snack rule, then `0x43E3F0` | `0x43E3F0` |
| normal state slot 14, a picture | `0x44DD30`, a thunk to `0x43ECB0` | `0x43ECB0` |

The rest (the destructors, slots 17 and 18 of the state) is the type's
own. So the engine's room serves a `GenericScene` as it is, but for the
snack's flag 5, which it sets in every room today.

### The rooms

| | With Daphne (820) | Without Daphne (837) |
|---|---|---|
| Background, music | `Mummy.MMP` 43 `BKGD_ServantsChamber`; `Mummy.MMA` 1147 `InnerChambers` | the same |
| Gang | Daphne (3) at (285, 234) layer 301, Fred (2) at (217, 221) layer 401 | Fred (2) at (217, 221) layer 301, no dialog |
| Still pictures | 0, the Diary (`HD.MMP` 1508) at (538, 359); 2, the map (`Mummy.MMP` 1322 `SCMPclickMap`) at (0, 210), layer 801 | 0, the Diary |
| Clickables | `SCclickFace`, `SCclickSky`, `SCclickVase`, IDs 0 to 2, layer 201 | the same |
| Exit | to 16, (71, 231)–(136, 366), hint `HD.MMA` 444 | the same |
| Entrances from 16 | 222 the first time (flag 35), then 223 | 216 or 217 at random |
| Exit sequences to 16 | 243 or 244 at random | 221 |
| Wrong item | Fred, `HD.MMA` 6 | Fred, `HD.MMA` 10 |
| Idle timer | lines: Fred 140, 165, Daphne 120, 130; no sequences until op 17 | sequences 218, 219; no lines |
| Logic | Daphne twice, the map (14 statements), the Diary | the Diary |
| Startup | the map gone (flag 1), the Diary gone (flag 4), the map's idle sequences (flag 1) | the Diary gone (flag 4) |

### The map

Items: 2 charcoal, 5 papyrus, 6 the charcoal rubbing on papyrus, 10 the
map. A click on the map (picture 2) is checked by the logic pool, first
hold wins:

| Held | Flag 38 clear (first time) | Flag 38 set |
|---|---|---|
| the rubbing (6) | 233: 224's lines and film, then as 234 | 234: rubbing taken, flag 1, the map hidden, op 19, op 17 235 and 236, Daphne `HD.MMA` 200, Fred `Mummy.MMA` 867, film `Mummy_01.MMF` 15 `SCfindMap`, the map given |
| charcoal (2) | 225: op 19, op 17 229, then 224 | 230: Fred and Daphne say a line each |
| papyrus (5) | 226: op 19, op 17 231, then 224 | 228: Daphne says a line |
| nothing, with 6 | 224: flag 38, Fred 848, film `Mummy_01.MMF` 16 `SCfirstEntry`, Fred 849 | 232: Fred says a line |
| nothing, with 2 or 5 | 225 or 226 | 230 or 228 |
| nothing, none of 2, 5, 6, 10 | 224 | 227: Daphne and Fred say a line each |

`SCfirstEntry` is the film 224 names (`0x03E80010`), though its name says
otherwise. With the map held and nothing in hand, no statement holds, and
the click does nothing (Inferred from the table).

### Ops 17, 18 and 19

The room's idle sequences (tag 17, `+0x124` count, `+0x12C` array) can
change while the room is open:

- **op 17** (`0x438320`) adds the sequence ID to the end of the list;
- **op 18** (`0x438420`) takes the first one equal to the ID out. If none
  is, the copy starts from index −1: undefined in the game. No sequence in
  *Jinx* or Activity Challenge has op 18;
- **op 19** (`0x438490`) empties it.

The engine has none of them: each warns "isn't built" today. *Jinx* has 13
op 17s and 8 op 19s, 12 of them in this room, the rest in the Dig Site and
the Sphinx's rear.

### The Diary and Daphne

- A click on the Diary (picture 0) with nothing in hand plays 237 (with
  Daphne: film `Mummy_01.MMF` 13 `SCdiaryWithDaphne`) or 220 (without:
  14 `SCdiaryWithoutDaphne`). Each hides the Diary, stops the music for the
  film, and runs op 12: flag 4, and the toolbar's Diary (WP-163).
- A click on Daphne with the Diary (flag 4) and flag 36 clear: 238, flag 36
  ← 1 and two lines. Again, flag 37 clear: 239, flag 37 ← 1 and three. Any
  other click on her is her answer, as in the Game Center.

### How the rubbing is made

No sequence gives item 6. It is likely made in the inventory, from items 2
and 5, which the Dig Site and the Pizzeria give; that isn't traced, and isn't
in this packet. So the launch and the pass give items with a console
command.

## Scope

### In scope

**A. The format and the probe (this repo, one PR).**

1. `docs/formats/mmfw-scripts.md`:
   - `GenericScene`, scene 18's case and the two rooms;
   - the room and normal state vtables set against the Game Center's;
   - ops 17, 18 and 19 in the op table;
   - the Servants Chamber's map, Diary and Daphne, with hex from *Jinx*;
   - the Unknowns updated.
2. `tools/Get-MmfwScript.ps1` checks:
   - each `GenericScene`'s field lands on a `CommonInteractionScene`;
   - each op 17's and 18's ID is a sequence in the sets of every room whose
     sets hold the sequence.

**B. The engine (fork, `engines/terraglyph/` only).**

3. **A room scene for `GenericScene`**: scene 18 opens the room by flag 78,
   with scene number 18, as the Game Center opens its own. Scene 18 is
   built; the 27 other `GenericScene` scenes stay unbuilt.
4. **Ops 17, 18 and 19** on the room's idle sequences. Op 18 with an ID not
   in the list warns and does nothing.
5. **A snack** sets flag 5 in the Game Center only.
6. **The exit** to 16 (D2): its sequence, then a warning naming scene 16,
   and the main menu with the player signed in and saved, as the Game
   Center's unbuilt exits.
7. **Two console commands** (D1):
   - one that opens a built Gen 2 scene as if arriving from a given scene,
     for scene 18 from 16 by default;
   - one that gives an item by number, as op 7 does.
8. **Checks.**
   - At `resource` level 3, a line for each `GenericScene`, as the probe
     prints it.
   - At `graphics` level 3, a new scripted pass, after the Diary pass, in a
     scratch save folder:
     - scene 18 from 16, flag 78 clear: the room with Daphne, its music,
       entrance 222 and flag 35;
     - the face, the sky and the vase: label 2 each;
     - Daphne before the Diary: her answer;
     - the map with nothing: 224, flag 38, film 16; again: 227;
     - charcoal given, held on the map: 230;
     - the rubbing given, held on the map: 234, the list emptied then 235
       and 236, the map hidden and given, the rubbing gone, flag 1;
     - an idle tick that draws a sequence: 235 or 236;
     - the Diary: 237, film 13, flag 4, the toolbar's Diary;
     - Daphne: 238, then 239;
     - the exit: 243 or 244, then the main menu (D2), the mark for 18;
     - scene 18 again: entrance 223, the map and the Diary hidden, the
       idle sequences 235 and 236;
     - a new player with flag 78 set: the room without Daphne, entrance 216
       or 217, Fred alone; the Diary: 220, film 14;
     - the saves read back.

     Each line names the click, the sequence, the films and the screen's
     MD5. Every player is deleted.

### Out of scope

- The Pyramid Interior and Entrance, and every other room.
- How the rubbing is made.
- Op 18's index −1 case, which no sequence reaches.
- Any change to Gen 1 code paths.

## Decisions

Decided by Jeff on 2026-12-19 (the recommended option each time), and
logged in [DECISIONS.md](../ai/DECISIONS.md).

- **D1. The way in.** The Pyramid Interior and Entrance aren't built.
  - **(a), taken: a console command** opens a built scene as if arriving
    from a given scene. Like `seq_play`, it's a debug tool.
  - *Not taken: (b)* hold the packet until the way there is built.
- **D2. The exit to scene 16**, which isn't built.
  - **(a), taken: the main menu**, after the exit's sequence, signed in,
    as the Game Center's unbuilt exits (WP-158 D1).
  - *Not taken: (b)* back to the Game Center, which the game never does.
- **D3. Which rooms.**
  - **(a), taken: both**, chosen by flag 78 as the game does.
  - *Not taken: (b)* the room with Daphne only.

The item command rides with D1: the pass and the launch can't reach the map
without the rubbing, and nothing built gives it.

## Dependencies

- *Jinx*'s data and `Scooby.exe` (gitignored, on hand; the CI copy in
  `C:\terraglyph-ci\games\jinx`).
- Ghidra (headless), for Step 1's details.
- A fork worktree from `tools/New-ForkWorktree.ps1` based on `scooby-engine`
  at `5d7f10a5dc` (WP-166) or later.
- The self-hosted runner, for the gate.

## Exit criteria

1. `mmfw-scripts.md` maps §Scope 1, each with an address and hex.
2. `Get-MmfwScript.ps1` checks §Scope 2 in *Jinx* with 0 faults, Activity
   Challenge and *Case File #1* are as before, and it fails on two damaged
   copies.
3. The engine's lines for the 28 `GenericScene`s equal the probe's.
4. The scripted pass, as §Scope 8 lists, in that order. It is shown to fail
   with op 17 not adding to the list.
5. On each damaged copy the engine warns, naming the object, and carries on
   with no crash.
6. Jeff, at a normal launch:
   - in the Game Center, the console's command opens the Servants Chamber:
     Daphne and Fred talk as the room appears, and its music plays;
   - the face, the sky and the vase each move when clicked;
   - a click on the Diary plays its film, and the Diary is in the toolbar;
   - a click on Daphne after that: she and Fred talk;
   - a click on the map: Fred talks, a short film plays;
   - with the rubbing given by the console and held, a click on the map:
     the map film plays, and the map is in the toolbar;
   - the exit: Fred or Daphne says a line, then the main menu, signed in;
   - the chamber opened again: the map and the Diary are gone from the room.
7. `grep -E '(fopen|std::ifstream|CreateFile[AW]?)' engines/terraglyph/`
   finds nothing. A TerraGlyph-only build has 0 errors and 0 warnings in
   `engines/terraglyph/`, and the fork diff stays inside it.
8. The fork PR's `terraglyph-selftest` check is green for all three titles.
   Gen 1 is unchanged. *Jinx* changes none of its 58,189 baseline lines
   but the last, and gains the new ones, accepted by Jeff with an accept
   run.

## Deliverables

- Fork PR on `scooby-engine`: the room scene, the ops, the snack's flag, the
  exit, the console commands and the pass.
- Docs PR: `mmfw-scripts.md` and the probe, then this WP's Result,
  WORK_INDEX and EC-041.

---
layout: default
title: "WP-101: Phantom's wizard's bedroom and veranda, played"
---

# WP-101: Phantom's wizard's bedroom and veranda, played (Gen 1)

**Status:** ✅ Done (2026-11-28). Fork PR [barefootbetters/scummvm#26](https://github.com/barefootbetters/scummvm/pull/26) merged on 2026-11-28 (merge commit `1604799960`).
**Phase:** 5 (from the search of the packets for rooms checked only by name)
**Depends on:** WP-081 ✅ (the two rooms' classes), WP-094 ✅ (the Wizard's Rule Room the wizard sends the gang to)
**Companion EC:** none (inline checklist under Exit criteria)
**Pre-flight:** [pre-flight-WP-101-2026-11-28](../reference/pre-flight-WP-101-2026-11-28.md). Required: the packet modifies `engines/terraglyph/**`.
**Targets generation(s):** Gen 1, *Phantom of the Knight* only. Showdown has neither room.
**Estimated effort:** A few hours

---

## Goal

Play the wizard's bedroom (`ROOM_P24_Wizards_Bedroom`, `0x42CCF0`) and the
veranda (`ROOM_P28_Veranda`, `0x4183B0`) through the engine's mouse and tick,
and live, against the decompile, and fix what differs.

## Background

[WP-081](WP-081-wizards-bedroom-veranda.md) ported both rooms. Its self-test
checked the classes, the clips and the claim by name. Its live run saw the
bedroom enter and the veranda draw. It noted that "the base click of the wizard
with the plain arrow" was left to the engine. The pair was third on the list
from Jeff's search of the packets, after WP-099 and WP-100.

**The fork at `1539a7b` (source):**

- **The Wizard's Rule Room unreachable, a soft-lock.** The bedroom's tick
  doesn't leave the wizard's click to the base. With the arrow, it sends the
  gang to `ROOM_P30_WFR` through movie 60. The fork left that out, the
  bedroom's only exit is to the library, and nothing else asks for the WFR.
  So the wizard's game, and with it his clue, couldn't be reached in play.
  WP-083 and WP-094 reached the room only through `start_room`.
- **The scroll** (`Wizards_Bedroom.Scroll`) is a sound. The fork started it as
  a scene, which found no lines and played nothing.
- **Giving the clue** holds input and hides the cursor until the exit to the
  suspects. The fork did neither.

## Scope

**In scope:** fork `wizards_bedroom_rooms.{h,cpp}` and
`wizards_bedroom_check.cpp`; this packet, its pre-flight, a WP-101 note in
[scooby-exe](../formats/scooby-exe.md), a pointer in WP-081, and the index row.

**Out of scope:** the veranda, which matches the original, beyond playing it.

## Exit criteria

1. [x] **Self-test.** The new lines match text written from the decompile
   before the run. The rest matches the WP-100 self-test except for the per-run
   random keys. No new warnings.
2. [x] **Live (session).** A click on the wizard plays movie 60 into the
   Wizard's Rule Room.
3. [x] **Process.** The fork PR against `scooby-engine` is open (merged later the same day), and each claim
   carries its evidence label.

## Result

Every claim is Gen 1, Phantom. Evidence labels: **source** (the decompile),
**self-test**, **log** (the engine's debug log of a live run), **live —
session** (a scripted run this session drove). Nothing here is **live —
Jeff**.

**Source.** `Scooby.exe` (SHA-256 `619EA687…AF807ED`), Ghidra 12.1.4 headless:
- both classes and their vtables;
- the listing of the bedroom's tick, which gives the hidden arguments: `0x3C`
  and `0x46E4F4`, `ROOM_P30_WFR`.

The veranda matches the fork (the well's cycle, Big Head, the openings and the
keys).

**The port (source).** On `wp-101-wizards-bedroom` (`002baf691b`):
- **The wizard's click**, through the class's click hook, as the arena takes
  Brad's;
- **the scroll** as a sound;
- **input held and the cursor hidden** while the clue is armed.

**Self-test (self-test).** The text was written from the decompile before the
run (kept locally). Each line clicks through the engine's mouse.

- **From the library:** the wizard is met, the map hidden, nothing armed.
  - Clicking the wizard leads to `ROOM_P30_WFR` through movie 60.
  - With another item as the cursor, there's no room change.
- **Up from the WFR:**
  - The clue is owned, the wizard is in state 15 (`GIVES`), the accusation is
    armed, input held and the cursor hidden.
  - The map shows and `Wizards_Bedroom.Scroll` plays.
  - Then `ROOM_Suspect_Chooser`.
- **The clue owned, no map:** the map shows and the scroll sound plays. A click
  on the map, and it's held. Entered again: the map is hidden and the sound
  doesn't play.
- **The veranda:**
  - Fresh, the opening is `Veranda.270D_`.
  - Four clicks on the well, going to Big Head and back each time:
    `Veranda.290B_`, `290X1_`, `290X2_`, `290B_`, each on
    `BIG_HEAD_BG_P44P22` and back to the veranda. `WellClicks` ends at 2.
  - Entered again: no opening.
  - With `Entrances` 1 and `WellClicks` 0: `Veranda.290_`.
  - From Big Head: no opening.

**What failed first.** The first run's veranda line alternated between a line
and nothing. My check clicked the well again without going to Big Head, which
the room had already asked for, so every other click went nowhere. With the
check going to Big Head and back, as play does, the cycle matches.

The rest of the self-test matches the WP-100 run (`1539a7b`) except for the
per-run random keys. The runtime warnings match, 18 each.

**Build (log).** Terraglyph only, in the fork worktree; no warnings in the
engine.

**Live (live — session, with log).** `start_room=ROOM_P24_Wizards_Bedroom`; a
mouse sweep found the wizard at (340, 240). Then:
1. `click at 340,240 on 5 OBJ_WIZARD`;
2. `the wizard clicked, to ROOM_P30_WFR movie 60`;
3. movie 60, 424 frames in 35.4 s;
4. `ROOM_P30_WFR` loads with its six bottles.

This is the first time the Wizard's Rule Room has been reached by playing the
fork rather than through `start_room`.

## Deliverables

- Fork: `wp-101-wizards-bedroom`, PR [barefootbetters/scummvm#26](https://github.com/barefootbetters/scummvm/pull/26)
  (`002baf691b`), merged on 2026-11-28 as `1604799960`; the fork worktree is
  removed, and `C:\dev\scummvm` was rebuilt from it. Staged by name:
  `wizards_bedroom_rooms.{h,cpp}` and
  `wizards_bedroom_check.cpp`.
- Docs: this packet, its pre-flight, the WP-101 note in scooby-exe, the pointer
  in WP-081, and the index row.
- Local only: the decompile dumps, the self-test and live logs, and the
  screenshots.

## Notes

- **The rest of the search:** the wizard's library
  ([WP-077](WP-077-wizards-skull.md)) and the maze centre's shears
  ([WP-075](WP-075-maze-interior.md)).
- **WP-087's playthrough** would have hit this one at once. These three
  soft-locks (the blue ball, the WFR, and the earlier fountain) are the kind
  only a played run finds.

---
layout: default
title: "WP-133: Phantom's Wizard's Rule Room bottles, played"
---

# WP-133: Phantom's Wizard's Rule Room bottles, played (Gen 1)

**Status:** 🚧 In Progress (2026-12-01).
**Phase:** 5 (rooms played)
**Depends on:** WP-083 ✅ (the port of the room), WP-094 ✅ (the game played through the engine's tick), WP-116 ✅ (`handleEvent()`)
**Companion EC:** none (inline checklist under Exit criteria)
**Pre-flight:** [pre-flight-WP-133-2026-12-01](../reference/pre-flight-WP-133-2026-12-01.md). Required: the packet modifies `engines/terraglyph/**`.
**Targets generation(s):** Gen 1, *Phantom of the Knight* only.
**Estimated effort:** Two hours

---

## Goal

Play the Wizard's Rule Room's bottles (`ROOM_P30_WFR`, tick `0x41C3A0`)
through the engine's own event path, against the decompile, and fix what
differs.

[WP-094](WP-094-wfr-game.md) played the game through the engine's tick. Its
check still clicked a bottle by calling the room class's `click()`, never
through the mouse (`wfr_check.cpp:195`). It's the last of the 11 checks that
click through a class or script function, the one the
[WP-087 pre-flight](../reference/pre-flight-WP-087-2026-11-30.md) left open.
Jeff picked the bottles over the wizard's skull (2026-12-01). The bottles'
parent and hit test changed the same day (fork PR
[barefootbetters/scummvm#58](https://github.com/barefootbetters/scummvm/pull/58)),
so a played check covers that change too.

## What the decompile says

- **The cursor** (`0x41C3A0`, at the top): with the mouse below row 240
  (`DAT_00474d60 +0x1E > 0xF0`), the open hand when any bottle is under the
  mouse (`+0x08`), else the default cursor (vtable `+0x0C`).
- **A click** (`0x41C3A0`): the player's beat lights its bottle only when that
  bottle is under the mouse (`+0x08`) and the button went down this tick (input
  `DAT_00474d9c +0x20`, bit value 4). The beat is then done with: the light
  for 12 ticks (`+0x134`), the potion and the colour.
- A wizard's beat and a gap don't read the click. Late in a beat (past 0.49 of
  it) the tick returns before reading it, so a press there is lost.

## Scope

**In scope:**
- **Fork:** `wfr_check.cpp` (a played section at the end of
  `checkWizardsRule`, with events fed through `handleEvent()`).
- **Docs:** this packet, its pre-flight, a note in
  [scooby-exe](../formats/scooby-exe.md), a pointer in WP-094, and the index
  row.

**Out of scope:** the wizard's skull (`wizards_check.cpp:174`), which also
calls its class directly; the song's clock, which the check still sets.

## Exit criteria

1. [ ] **Expectations first.** The new lines are written from the decompile
   before the run.
2. [ ] **Self-test.** The new lines match the decompile. The rest matches the
   last run on `scooby-engine` except for the per-run random keys. No new
   warnings.
3. [ ] **Live.** A scripted run shows the open hand on a bottle and a bottle
   lit by a click.
4. [ ] **Process.** The fork PR against `scooby-engine` is open.

## Expectations (written before the run)

Level 0, the room's random draws forced to 1, the clock set as the direct
lines set it.

- **Hover:** a point found on each of the 6 bottles by their polygons; the open
  hand on all 6; off them below row 240, the default cursor.
- **Clean:** the same as the direct `clean` line: RED, GREEN and BLUE lit on
  beats 0–2 and 8–10, a snack on beat 11, Potions 1–3 with their colours and
  `Correct2`.
- **Wrong bottle** (GREEN on beat 8, which wants RED): beat 8 not lit; on beat
  9 a glass breaks, a life goes, and GREEN lights; no snack on beat 11.
- **Late press** (RED on beat 8 at 0.7 of it): beat 8 not lit; beat 9 missed,
  as for the wrong bottle.
- **The wizard's beats pressed** (beats 0–2): his bottles lit, and no potion.
- **A gap pressed** (beat 11): nothing lit, and the snack still given.

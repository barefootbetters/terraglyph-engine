---
layout: default
title: "WP-140: the pointer stays visible in the Knights of the Snack Table"
---

# WP-140: the pointer stays visible in the Knights of the Snack Table (Gen 1)

**Status:** 📝 Drafted (2026-12-02). Not started.
**Phase:** 5 (polish)
**Depends on:** WP-073 ✅ (the room), WP-090 ✅ (the serving game), WP-116 ✅ (`handleEvent()`)
**Found by:** [WP-087](WP-087-phantom-closeout.md)'s live run, 2026-12-02, EC-010 beat 13
**Companion EC:** none (inline checklist under Exit criteria)
**Pre-flight:** Required: the packet modifies `engines/terraglyph/**`.
**Targets generation(s):** Gen 1, *Phantom of the Knight* only.
**Estimated effort:** One to two hours

---

## Goal

Keep the mouse pointer drawn over the whole of `ROOM_P31_KST`, so the
player can see where they are steering Shaggy and where a click will land.

## Background

In WP-087's live run (2026-12-02) Jeff found no pointer in the Knights of
the Snack Table: *"the mouse pointer is missing to control Shaggy. You can
blindly move him and refill the root beer with mouse clicks"*. The game
itself worked: the log shows rounds served and the exit to the dining room
(`run1.log`, 20:09).

The port hides the pointer on purpose. `KstRoom::hidesCursor()`
(`kst_rooms.cpp:740`) hides it whenever the mouse is below row 100
(`kCursorRows`, `kst_rooms.cpp:57–58`), the value WP-090 read from the
original at `0x45EDAC`. So by the decompile, the retail game hides the pointer too;
this isn't a port defect.

**Jeff's call (2026-12-02):** keep the pointer visible anyway. It's a
deliberate change from the original's behaviour, for playability.

## Scope

### In scope

1. `KstRoom::hidesCursor()` stops hiding the pointer over the play area.
   Which cursor shows there (the room's default arrow, or another the
   original's cursor set offers) is the packet's to pick and record.
2. The comment at `kst_rooms.cpp:57` says the original hides it below row
   100 and that the port shows it anyway, by Jeff's decision, with this WP's
   number.
3. `kst_check.cpp`: any line that records the cursor hidden below row 100
   now records it shown. Every other KST line is unchanged.

### Out of scope

- The serving game's rules, timing or input (WP-090).
- Hidden pointers in other rooms. Several rooms hide the pointer while a
  scene plays (`hidesCursor()` in the armory, below the balcony, Brad's
  game and others); those follow the original and stay.

## Exit criteria

1. [ ] Over the KST's play area the pointer is drawn: **self-test** (a
   `kst_check` line with the mouse below row 100 records the cursor shown)
   and **live** (Jeff or a session sees it while serving).
2. [ ] Shaggy still follows the mouse between the benches, and a press
   still fills a mug and the release slides it (the WP-090 lines match
   their baseline but for the cursor).
3. [ ] The rest of the self-test matches its baseline but for the random
   keys.
4. [ ] Fork PR opened against `scooby-engine` from its own worktree
   (`tools/New-ForkWorktree.ps1`).

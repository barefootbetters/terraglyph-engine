---
layout: default
title: "WP-141: the Wizard's Rule Room bottles don't take a live player's clicks"
---

# WP-141: the Wizard's Rule Room bottles don't take a live player's clicks (Gen 1)

**Status:** 📝 Drafted (2026-12-02). Not started.
**Phase:** 5 (polish)
**Depends on:** WP-083 ✅, WP-094 ✅, WP-133 ✅ (the bottles, played through the event path)
**Found by:** [WP-087](WP-087-phantom-closeout.md)'s live run, 2026-12-02, EC-010 beat 20
**Companion EC:** none (inline checklist under Exit criteria)
**Pre-flight:** Required if the fix modifies `engines/terraglyph/**`.
**Targets generation(s):** Gen 1, *Phantom of the Knight* only.
**Estimated effort:** Half a day (most of it the diagnosis)

---

## Goal

Find why Jeff couldn't select the bottles in `ROOM_P30_WFR` during WP-087's
live run, and fix it so a player can follow the wizard's pattern with the
real mouse.

## What the run showed

- **Jeff, live (2026-12-02):** *"I'm unable to select the potions to match the
  color pattern"*, with a screenshot of the room mid-song (the wizard dancing,
  the six bottles on the table, the arrow cursor over Scooby).
- **Log** (`C:\pcloud\scooby-engine\verification\wp-087-2026-12-01\run1.log`,
  `--debuglevel=1`, fork `c1f2825762`), 20:32:55–20:33:54. The room opened
  (`wfr: from ROOM_P24_Wizards_Bedroom, 5 lives`), then five phrases in a row
  ended `wfr: a beat missed, a glass breaks` and `wfr: N phrases missed of 5`.
  Not one phrase was clean. Then came `wfr: back to the wizard's bedroom` and
  movie 11 (`0xB`), and the bedroom gave the wizard's clue (`Generated clue 3
  (WIZARD_COUPON)`). The run goes on, so this isn't a progression blocker; but
  the room's game can't be played.
- The level-1 log doesn't show whether any click reached
  `WizardsRuleRoom::click()` (`wfr_rooms.cpp:371`); the beat lines are level 2
  (`wfr_rooms.cpp:453`).

## Leads (to check, not conclusions)

1. **Timing, not hit-testing.** It's a rhythm game: a click counts only on the
   player's own beat (8–15 of each 16-beat phrase), on that beat's bottle
   (WP-094). A player who clicks the pattern after the wizard finishes, at
   their own pace, misses every beat. That may be the original's design, with
   a feel the port doesn't convey (no cue for "your turn").
2. **The click path.** WP-133 (fork `1b5db3fc40`) clicked a bottle through
   `handleEvent()` and lit it on beat 8, and its live session saw the open hand
   over a bottle. Since then, fork PRs #61 and #62 (Hotspot Magnet, WP-106 and
   WP-107) added nav targets to this class. By reading, they don't touch
   `click()` or the tick; confirm it on a run.
3. **The cursor.** The decompile shows the open hand over a bottle when the
   mouse is below row 240. Jeff's screenshot shows the arrow, over Scooby,
   above the bottles. See whether the hand ever showed.

## Scope

### In scope

1. A live or session-driven replay of the room at `--debuglevel=2` with
   `--logfile`, clicking the bottles in the wizard's order, on the player's
   beats and off them. Record which clicks reach `click()` and on which beat.
2. A fix for whatever differs from the decompile, in its own fork PR with a
   self-test line, or, if the port matches the original, a written finding and
   Jeff's call on whether to add a "your turn" cue.

### Out of scope

- The song's clock and the phrase table (WP-094), unless the replay shows them
  wrong.

## Exit criteria

1. [ ] The replay's log, named, shows a click on a lit bottle on the player's
   beat reaching `click()` and counting.
2. [ ] Jeff, or a watched session, plays a clean phrase with the real mouse
   (`wfr: a phrase played clean`).
3. [ ] The self-test matches its baseline but for the random keys and any
   line the fix changes on purpose.

---
layout: default
title: "WP-142: the Mermaid's Cavern hotspot's animation doesn't show"
---

# WP-142: the Mermaid's Cavern hotspot's animation doesn't show (Gen 1)

**Status:** 📝 Drafted (2026-12-02). Not started.
**Phase:** 5 (polish)
**Depends on:** WP-078 ✅ (the room), WP-100 ✅ (the room, played)
**Found by:** [WP-087](WP-087-phantom-closeout.md)'s live run, 2026-12-02, EC-010 beat 18
**Companion EC:** none (inline checklist under Exit criteria)
**Pre-flight:** Required if the fix modifies `engines/terraglyph/**`.
**Targets generation(s):** Gen 1, *Phantom of the Knight* only.
**Estimated effort:** Two hours

---

## Goal

Make `OBJ_P21_MERMAID_HOTSPOT2`'s animation visible when it's clicked in
`ROOM_P21_Mermaids_Cavern`, as the original draws it.

## What the run showed

- **Jeff, live (2026-12-02):** *"animations don't show with clicks"*, with a
  screenshot of the cavern. Asked which spot and where: *"only this cavern, the
  one that should animate"*.
- **Log** (`C:\pcloud\scooby-engine\verification\wp-087-2026-12-01\run1.log`,
  fork `c1f2825762`) at 20:38:03: `clickable OBJ_P21_MERMAID_HOTSPOT2 clicked at
  tick 1958: anim ANIM_P21_MERMAID_HOTSPOT2A steps 6 sound
  SFX_P21_MERMAID_HOTSPOT2A next ANIM_P21_MERMAID_HOTSPOT2B`, then `rests on
  ANIM_P21_MERMAID_HOTSPOT2B at tick 1976`. The engine ran the animation and its
  sound; the screen didn't show it.
- **The art** (the self-test's cel check, fork `1b5db3fc40`): HOTSPOT2 has 24
  cels of about 16×72. HOTSPOT3 has none (196 bytes, no cels), so a click on it
  only plays its sound. That's the disc's data, not this defect.

## Leads (to check, not conclusions)

1. **Draw order.** The self-test's room check lists the cavern's order as the
   five characters, the ghost, HOTSPOT1–3, the ruby, the exit, then layer 0. If
   HOTSPOT2 sits where a character or a layer covers it, it plays unseen.
   Compare the decompile's claim for the cavern's hotspots (layer, depth,
   parent), as fork PRs #58 and #59 did for other *Phantom* rooms.
2. **Its place.** Confirm the cels draw at the placement's position, not off
   screen or under the toolbar.
3. **The frame.** A capture of the room on each tick of the animation shows
   whether any of its cels reach the screen.

## Scope

### In scope

1. Find why HOTSPOT2's cels don't show, and fix it in its own fork PR, with
   a self-test line recording the frame changing while the animation plays.

### Out of scope

- HOTSPOT3 (no cels on the disc) and the room's other behaviour (WP-100).

## Exit criteria

1. [ ] The self-test shows the room's frame changing over HOTSPOT2's six steps.
2. [ ] Jeff, or a watched session, sees the animation play when clicking it.
3. [ ] The rest of the self-test matches its baseline but for the random keys
   and any line the fix changes on purpose.

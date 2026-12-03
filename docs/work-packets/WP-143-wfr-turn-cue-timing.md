---
layout: default
title: "WP-143: a \"your turn\" cue and forgiving timing in the Wizard's Rule Room"
---

# WP-143: a "your turn" cue and forgiving timing in the Wizard's Rule Room (Gen 1)

**Status:** 📝 Drafted (2026-12-03). Not started. D1–D4 decided by Jeff (2026-12-03): the wizard turns to watch, a window 0.25 of a beat early, a short light and click for a lost click, always on.
**Phase:** 5 (polish)
**Depends on:** WP-094 ✅ (the rhythm game), WP-133 ✅ (the bottles played through the event path), WP-141 ✅ (the finding; docs PR [#374](https://github.com/barefootbetters/terraglyph-engine/pull/374)), fork PR [barefootbetters/scummvm#69](https://github.com/barefootbetters/scummvm/pull/69) (the `wfr: a click on …` line the live check reads), merged first
**Found by:** [WP-141](WP-141-wfr-bottles-live-clicks.md), Jeff's call of 2026-12-03
**Companion EC:** none (inline checklist under Exit criteria)
**Pre-flight:** Required: the packet modifies `engines/terraglyph/**`.
**Targets generation(s):** Gen 1, *Phantom of the Knight* only.
**Estimated effort:** Half a day, plus Jeff's live check

---

## Goal

Make the Wizard's Rule Room playable by a person at the real mouse: show
when the player's turn starts, count a click that lands a little early, and
answer a click that doesn't count.

## Background

[WP-141](WP-141-wfr-bottles-live-clicks.md#result) found that the port
plays the room exactly as the original does (`0x41C3A0`). In Jeff's replay
every click reached the room, and the one that landed on its beat counted.
The rest were lost to the original's rule. Four things make that rule read
as "the bottles don't take clicks":

1. **The turn comes late and unmarked.** The player repeats the wizard's
   bottles eight beats after he lights them. After a three-bottle phrase
   that's five silent beats, about 4.5 s after his last bottle. Only Scooby
   turning to dance marks the start of the turn.
2. **The miss is called almost at once.** A missed beat breaks the glass on
   the player's next beat, half a second into the turn.
3. **A lost click is silent.** No light and no sound.
4. **The window opens on the beat.** A click counts only in the beat's first
   0.49 (about 355 ms). Jeff's PINK, about 100 ms early, was lost.

**Jeff's call (2026-12-03):** "Cue + forgiving timing": a cue when the
player's half starts, a window that opens a little before the beat, and a
light or sound for a lost click. This is a deliberate departure from the
original, as [WP-140](WP-140-kst-cursor-visible.md)'s pointer was. Point 2,
the miss called on the next beat, isn't part of the call; see Out of scope.

## What the game ships (source: the game data)

Read from `tools\exes\phantom` for this draft:

- **No "your turn" line.** The room's voice clips are `Wizards_Rule.Correct1–5_1_NARRATOR`,
  `Incorrect`, `Incorrect2` and `Incorrect3_1_NARRATOR` and the six colour
  calls (`Wizards_Rule.Red` … `Brown`), all in `SFX.DAT`, plus
  `WFR.Potion_1–6`. The song is `Wizards_Rule.Music` (`VOICE.DAT`).
- **The wizard's watch animations aren't used.** `TGIFILE.ART` has
  `ANIM_WFR_WIZARDTURN_WATCH` and `ANIM_WFR_WIZARDWATCH` beside Scooby's
  pair. The dancer class plays them by mode (`setMode()`, modes 2 and 4), but
  the tick only ever turns *Scooby* to watch (`wfr_rooms.cpp`, `turnWatch(_scooby)`).
  On the player's beats the wizard dances on.
- **Short UI sounds** from other rooms: `Sign_In.Click`,
  `Gardeners_House.Button_Click`. No chime or bell.

## Decisions

Jeff took all four recommendations on 2026-12-03 ("Yes, all four").

### D1: the cue

| Option | What the player sees or hears | Notes |
|---|---|---|
| **A. The wizard turns to watch** | On beat 8 the wizard turns (`…WIZARDTURN_WATCH`) and watches (`…WIZARDWATCH`) through the player's half, as Scooby does on his | The game's own art, never played. The two dancers trade places, which reads as "your turn" without words. |
| B. A tick on each of the player's beats | `Sign_In.Click` on beats 8–15 | Also shows *where* the beats are, which is the timing problem. It's a sound from another room, over the song. |
| C. The bottles flash on beat 8 | All six bottles lit for a few ticks | Lit bottles already mean "the wizard's pattern", so this could mislead. |

**Decided: A.** It uses the room's own art and keeps the song clean.
If Jeff's live check finds the beats still hard to place, B can be added on
top in the same packet.

### D2: how early a click may land

Today a click counts in `[beat, beat + 0.49)`. The change opens the window
early: a click in the last part of the beat before a player's beat is held,
and taken on that beat's first tick, as if it had landed on it.

| Option | The window | Early by |
|---|---|---|
| A. 0.15 of a beat | `[beat − 0.15, beat + 0.49)` | ~110 ms |
| **B. 0.25 of a beat** | `[beat − 0.25, beat + 0.49)` | ~180 ms |
| C. 0.35 of a beat | `[beat − 0.35, beat + 0.49)` | ~255 ms |

**Decided: B.** It covers Jeff's PINK (0.14 early) with room to
spare, and still leaves a gap between beats so a late click on one beat
can't count for the next. The late end stays 0.49, the original's.

### D3: the answer to a lost click

| Option | A lost click | A counted click (unchanged) |
|---|---|---|
| **A. A short light and a click** | the bottle lit 4 ticks, `Sign_In.Click` | lit 12 ticks, `WFR.Potion_<n>`, the colour called |
| B. A short light only | the bottle lit 4 ticks, silent | same |
| C. The potion sound only | `WFR.Potion_<n>`, no light, no colour | same |

**Decided: A.** The light says the click was taken, the click says
it didn't score, and only a counted click calls the colour. Option C
borrows a counted click's sound, so a lost click would sound like a hit.

### D4: always on, or a game option

| Option | |
|---|---|
| **A. Always on** | As WP-140's pointer. One way to play. |
| B. A game option, on by default | A ScummVM game option ("Original rhythm timing") brings back the retail rules. More code and a check per mode. |

**Decided: A**, as WP-140. The original's rules stay in the history
and in WP-094.

## Scope

### In scope

1. **Fork, `wfr_rooms.{h,cpp}`:** the cue (D1), the early window (D2) and
   the lost-click answer (D3), each with a comment that names the
   original's behaviour, says the port departs from it by Jeff's decision,
   and gives this WP's number. The `wfr: a click on …` line (fork #69) gets
   a verdict for a held early click, for example `early, held for beat 8`.
2. **Fork, `wfr_check.cpp`:** a check line for each change, plus a
   `play early press` line: a press at beat 7.85 (inside a 0.25 window)
   counts for beat 8, and a press at 7.70 doesn't. Every existing
   `wizard's rule room check` line keeps its format. A line that changes on
   purpose is named in the pre-flight before the first run.
3. **Docs:** this packet, its pre-flight, the index row, a pointer from
   WP-141 §Result, and a "Departs from the original" note in the WFR section
   of [scooby-exe](../formats/scooby-exe.md#phantoms-wizards-rule-room-wp-083).

### Out of scope

- **The miss called on the next beat** (point 2 above). It isn't part of
  Jeff's call. If his live check still finds it harsh, it's a new decision
  and a new line here, not a silent extra.
- The song's clock, the beat rate, the late end of the window, the phrase
  table and the lives (WP-094).
- Any other room.

## Exit criteria

1. [ ] **Self-test.** The new lines match text written from the source and
   committed to the pre-flight before the first run. Seeded
   (`random_seed`), with the baseline run twice for the noise floor, the
   rest of the self-test matches but for the lines named as changing on
   purpose.
2. [ ] **The original's rules otherwise hold.** The `play clean`,
   `play wrong bottle`, `play late press` and `play not the player's` lines
   match the baseline. Where D1 changes the wizard's anim on beat 8, the
   changed text is named in the pre-flight first.
3. [ ] **Live — Jeff.** With the real mouse, Jeff plays a clean phrase
   (`wfr: a phrase played clean` in his `--debuglevel=2` log), and says in
   his own words whether the cue and the lost-click answer read. Carried
   over from WP-141's exit criterion 2.
4. [ ] **Process.** The fork PR against `scooby-engine` is opened from its
   own worktree (`tools/New-ForkWorktree.ps1`); Jeff merges.

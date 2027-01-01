---
layout: default
title: "WP-173: Jinx's labels played with the stop first (Gen 2)"
---

# WP-173: *Jinx*'s labels played with the stop first (Gen 2)

**Status:** ✅ Done (2026-12-31); fork PR [barefootbetters/scummvm#215](https://github.com/barefootbetters/scummvm/pull/215) merged as `4331b305a6`
**Phase:** 3 (Gen 2)
**Depends on:** WP-163 ✅ and its follow-up ([barefootbetters/scummvm#214](https://github.com/barefootbetters/scummvm/pull/214), `MmfwAnimPlayer::playLabel()`), WP-157 ✅ to WP-159 ✅ (the room's avatars and toolbar)
**Unblocks:** the Food Fight and the Redemption Game, whose eight calls are traced here.
**Companion EC:** none. One rule and its call sites.
**Pre-flight:** none. The task was given with its scope, checks and exit criteria.
**Targets generation(s):** Gen 2, *Jinx at the Sphinx*.

---

## Goal

Where the game stops an animation before it starts a label, the engine does
too, in every scene that is built.

## Background

The game has two ways to a label: `0x4064F0`, which stops the animation
first, and `0x4064C0`, which doesn't. The engine has both, `playLabel()` and
`gotoLabel()`, but only the Diary used the first (WP-163's follow-up,
2026-12-31). `0x4064F0` has 22 callers; 20 weren't traced.

## Scope

1. Each of the 20 calls traced: the scene, the label, and what the stop cuts.
2. The room's and the toolbar's `gotoLabel()` calls set against them, and
   changed only where the game stops first.
3. The callers on the format page, each with its address.

### Out of scope

- **Scooby's queue** (`ScoobyCharacter`, below), found by the trace. It changes
  when his lines and labels start, so it is a packet of its own.
- The Food Fight and the Redemption Game, which aren't built.

## What the trace found

[The callers of `0x4064F0`](../formats/mmfw-scripts.md#the-callers-of-0x4064f0)
has all 22; none is unknown.

| Calls | Whose | Built |
|---|---|---|
| 5 | the room's avatars: built, a line, a label (twice), a line's end | yes |
| 3 | the toolbar's snack box | yes |
| 4 | the toolbar's Mystery Machine, one of them never reached | yes |
| 2 | the Diary | yes, done before |
| 7 | the Food Fight (19) | no |
| 1 | the Redemption Game (26) | no |

**What a player could hear.** Three things ran on in the engine that the game
stops:

- a gang member's label sound, when a line or another label came during it:
  Fred, Daphne, Shaggy and Velma. The longest is 1,021 ms;
- a gang member's line, when a label came during it: a click's line, then an
  exit whose sequence moves them. The line's end then sent them to rest and cut
  the label short;
- the snack box's shake, 743 ms, when a refresh came during it: the snack
  given to Scooby or Shaggy at once.

**Nothing to see.** No label leaves a sprite that the next one's first frame
doesn't set, in any avatar, the snack box or the Mystery Machine.

**Where the game doesn't stop.** Key 0, a label's own end, sends an avatar to
rest by `0x4064C0` (`0x4418A0`). The engine keeps `gotoLabel()` there, and for
the van's 227 and 229, the clickables, op 6 and Quit.

**Scooby.** His class keeps a line or a label until his rest label's key 1,
but for 17 labels
([format](../formats/mmfw-scripts.md#scoobys-labels-wait)). The engine starts
them at once. A stop there would cut a sound the game lets finish, so the
engine stops only for the 17.

## The change

Fork, `engines/terraglyph/` only.

- `MmfwRoom::goLabel()` takes the stop or not. A line, a line's end, op 2, a
  fidget, the snack's label 199 and Escape's label 2 take it; key 0 doesn't.
- `MmfwRoom::playFromRest()` is `0x441A10`: the line cut, the rest label, the
  label. `cutLine()` ends the line as the game does, so a sequence that waits
  for it goes on.
- The snack box's 231 and 232 and the van's 226 use `playLabel()`.
- `playLabel()` can leave the sprites until the label's first frame. The room
  is drawn between the two, and would show a frame without the avatar.

## Exit criteria

1. Every caller named, or listed as unknown.
2. A self-test check for each behaviour changed, shown to fail without it.
3. `Invoke-SelfTest.ps1`: each changed *Jinx* baseline line explained;
   *Showdown* and *Phantom* unchanged.
4. The fork PR and the docs PR open for Jeff.

## Result

Run locally on 2026-12-31 against the accepted baseline of `76dad17df8`.

| Criterion | Result |
|---|---|
| 1. Callers | All 22 named, by class and address; none unknown |
| 2. Checks | A `label stop pass` in the *Jinx* self-test: 0 failed. Shown to fail, below |
| 3. Self-test | No line of *Jinx*, *Showdown* or *Phantom* changed but the build's list of features, which differs on this PC's compiler setup |
| 4. PRs | Fork [barefootbetters/scummvm#215](https://github.com/barefootbetters/scummvm/pull/215), its self-test passed on the runner, merged as `4331b305a6`; and the docs PR this page came in |

**The checks fail without the change.** Two builds with the room altered, *Jinx*
only:

- **As it was**, no label stopping first and no line cut: 16 failed. They are
  each of the four's label, line and cut line; Scooby's label 74; the Mystery
  Machine; the snack box's refresh; and its shake's key 0.
- **Every avatar's label stopping first**, key 0's and Scooby's queued ones too:
  6 failed. They are key 0 for each of the four, and Scooby's labels 71 and 74.
  The Pyramid Interior's pass changes too: Scooby's label 71 cuts his line
  before the exit to 20 (sequence 193), which the game plays out.

**Not covered.** The snack box's 232 is played with the stop, but no check hears
a difference: nothing of the box's sounds as it is played. The same is true of
an avatar's first label and the end of its line. The pass is silent and reads
the engine's channels; nobody has listened to the change in a launch.

**Follow-up.** Scooby's queue (`0x42F620`, `0x42F690`, `0x42F810`): his lines
and labels wait for his rest label's key 1, and Escape doesn't cut his line.

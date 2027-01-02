---
layout: default
title: "The Self-Test Gate and the Command Guard"
---

# The self-test gate and the command guard

> **Work packet:** [WP-147](../work-packets/WP-147-selftest-gate.md), run sheet
> [EC-021](../execution-checklists/EC-021-selftest-gate.md). This page explains
> how to run the engine's self-test, what the fork's `terraglyph-selftest`
> check does, and how the command guard hook works.

The engine runs a self-test at start-up when its debug channels are on: about
two dozen `check…()` calls in `TerraglyphEngine::run()` that log what they
observe for *Showdown* and *Phantom*. Its last line is `self-test done`.
For *Jinx* (Gen 2, [WP-148](../work-packets/WP-148-mmfw-archive.md)) the
self-test opens each `MMFW` archive, lists its members and reads each one back.
It decodes every picture ([WP-149](../work-packets/WP-149-mmfw-pictures.md))
and every sound ([WP-150](../work-packets/WP-150-mmfw-sounds.md)) and logs
each one's MD5. It reads every script object
([WP-151](../work-packets/WP-151-mmfw-scripts.md)), logs each one's MD5 and a
`script check` line with the references followed, and logs `menu built` with
the main menu's MD5. It decodes every cursor and logs each one with its
frames' MD5s, then runs a scripted pass over the menu's buttons with no window
([WP-152](../work-packets/WP-152-jinx-input.md): `cursor`, `cursor frame`,
`cursor check` and `menu input` lines). It checks every animation's steps
and logs one `animation` line each, which equals the probe's
`animations.csv` row, then an `animation check` line. It runs a scripted
pass of the Quit scene with the animation stepped by frame count
([WP-153](../work-packets/WP-153-jinx-quit.md): `quit scene` lines, ending
with `quit scene: … events, … frames, … failed`). Last, it logs one `slider`
or `sound scene` line for each of the Sound scene's objects, each equal to
the probe's `sound.csv` row, and a `sound check` line, then runs a scripted
pass of the Sound scene: each knob dragged past both ends and let go, the
volumes and samples at each step, then the vase
([WP-154](../work-packets/WP-154-jinx-sound.md): `sound scene` lines, ending
with `sound scene: volumes put back; … events, … failed`). The pass sets
ScummVM's three volumes to 192, 128 and 64 and puts them back at its end.
Last, it logs one `sign in` line for each object of the Sign In scene's five
types, each equal to the probe's `signin.csv` row, and a `sign in check`
line, then runs a scripted pass of the Sign In scene: typing by key and by
button, Play making players, the list, its arrows and clicks, Delete, and
Quit ([WP-155](../work-packets/WP-155-jinx-signin.md): `sign in scene`
lines, ending with `sign in scene: closed, 0 saved players; … events, …
failed`). The pass refuses a save folder that already holds players and
deletes every player it makes. `Invoke-SelfTest.ps1` gives *Jinx* an empty
save folder of its own for it; Gen 1 uses ScummVM's default folder, whose
saves its baseline counts.
After that, it logs one `level` line for each object of the Level scene's
five types, each equal to the probe's `level.csv` row, and a `level check`
line. Then a scripted pass of the Level scene: new players' Play opens
scene 3, each button's voice under the mouse, a mystery drawn at each
level and with each of the five `culprit` names, each checked against the
game's rules and read back from the save, and a second click refused
([WP-156](../work-packets/WP-156-jinx-level.md): `mystery:` and `level
scene` lines, ending with `level scene: closed, 0 saved players; …
events, … failed`). Each `mystery:` line gives its seeds, so the probe's
`-Mystery` can draw it again. The pass deletes every player it makes.
After that, it logs one `room` line for each object of the rooms' 17
types, each equal to the probe's `rooms.csv` row, and a `room check` line.
Then a scripted pass of the Game Center, scene 12: a new player's level
click opens it; the first arrival runs on its own clock, with the screen's
MD5 at each wait and each line's mouths against the rule's; the save is
read back; then visits from Sign In (no sequence) and twice from scene 21
(its first entrance, then another)
([WP-157](../work-packets/WP-157-jinx-gamecenter.md): `game center:` lines,
ending with `game center: closed, 4 visits, … failed`). The pass deletes
every player it makes.
After that, it logs one `clicks` line for each of the 19 `CharacterWithSound`
objects, each equal to the probe's `clicks.csv` row, and a `clicks check`
line. Then a second pass of the Game Center, its clicks: a new player with
the room's mark set clicks each of the gang and each clickable twice, takes
the ushabti and clicks where it was, clicks the Sphinx and pyramid exits
(the Scooby Snack lines), leaves a room alone for ten idle ticks from seed
147, then takes the town exit for the first time and reads the save back;
the room opens again with the ushabti hidden, and the town exit plays one
of the later sequences
([WP-158](../work-packets/WP-158-jinx-gamecenter-clicks.md): `game center
clicks:` lines, ending with `game center clicks: closed, … clicks, …
failed`). Its idle ticks equal the probe's `-Idle 147,10`. The pass
deletes every player it makes.
Next come one `toolbar` line for each of the 78 objects of the toolbar's
types, each equal to the probe's `toolbar.csv` row, and a `toolbar check`
line. Then a third pass of the Game Center, its toolbar: the Mystery
Machine opens and shuts it; the ushabti goes into a slot and is used four
times, with a wrong-item line each time; the snack box with none, twice;
Scrappy's help on each exit and each of the gang; the Diary; a snack to Fred, then one to Scooby; op 10's shake; the exit to
34, which now leaves; then the main menu button and the save read back
([WP-159](../work-packets/WP-159-jinx-toolbar-inventory.md): `toolbar pass:`
lines, ending with `toolbar pass: closed, … clicks, … failed`). It checks
that another snack count changes the screen, not only the count's flag. It
deletes every player it makes.
Next come one `suspects` line for the `SuspectsAndCluesScene`, equal to the
probe's `suspects.csv` row, and a `suspects check` line. Then the scene's
pass: the toolbar's button, the way in; the empty board, where a click on
each place a suspect or clue would be hits nothing, its idle line twice, and
the vase; a clue from one of the game's own sequences, which speaks after
Shaggy's line, once; a click during the line, which does nothing; five clues
and five suspects, each with its voice, and each clue with its text; the
final clue, with no vase; an accusation; and the save read back
([WP-160](../work-packets/WP-160-jinx-suspects-clues.md): `suspects pass:`
lines, ending with `suspects pass: closed, … clicks, … failed`). It deletes
its player.
Last come one `film` line for each of the 76 films, decoded from end to end,
each equal to the probe's `films.csv` row, and a `film check` line. Then the
films' pass: Escape in the first arrival's second film, in its first
animation and in Fred's line; at rest, where it does nothing; in a film
alone; and in the films of four of the game's sequences, which must still
give their clue, flag, item or scene change. A film stalled for 5 seconds
must wait for its sound and play on
([WP-161](../work-packets/WP-161-jinx-films.md): `films pass:` lines, ending
with `films pass: closed, … escapes, … failed`). It deletes its player. The
two passes above that meet films play them too, on their own clocks.
Then a `diary` line for `theDiaryScene`, equal to the probe's `diary.csv`
row, and a `diary check` line. Then the Diary's pass: the toolbar with no
Diary; one of the game's two sequences that give it, whose film plays
before flag 4 and the Diary; the Diary over the room's picture, with page
1 read; five turns, pages 2 to 5 and page 1 again, each with its own
voice; a turn during a voice, which stops it at the click; a click on the book, which does nothing; a
click off it, back with no entrance; the Diary again at page 1; Escape;
and the save read back
([WP-163](../work-packets/WP-163-jinx-diary.md): `diary pass:` lines,
ending with `diary pass: closed, … clicks, … failed`). It deletes its
player.
Then a `generic scene` line for each of the 28 `GenericScene`s, equal to
the probe's `generic.csv` row. Then the Servants Chamber's pass: scene 18
opened as `scene_go` opens it, after scene 16, with flag 78 clear: the room
with Daphne, its music and entrance 222; the idle timer before op 17, with
lines and no sequences; the face, the sky and the vase; Daphne before the
Diary; the map with nothing in hand, 224 and film 16, then 227; the
charcoal given and held on the map, 230; the rubbing given and held on the
map, 234 and film 15, which leaves the idle sequences 235 and 236, the map
hidden and given, and the rubbing gone; an idle tick that draws 235 or 236;
the Diary, 237 and film 13; Daphne, 238, then 239; the exit, 243 or 244,
and the main menu it would bring back; the room again, entrance 223; the
save read back; then a new player with flag 78 set: the room without
Daphne, entrance 216 or 217, its idle timer with no lines, Fred, who
fidgets, the Diary, 220 and film 14, and that save read back
([WP-167](../work-packets/WP-167-jinx-servants-chamber.md): `servants
chamber pass:` lines, ending with `servants chamber pass: closed, … clicks,
… failed`). It deletes its players.
Then a `chance` line for each `CommonApplicationData`, equal to the probe's
(*Jinx*'s three are 5, 10 and 20), and its `chance check` line. Then the
Town's pass: a new player at Spooktacular, in the Game Center, takes the
exit to 21: the Town, its first arrival 332, film 9 and its music; each of
the five gang and their answer; the Pharaoh with the draw at the chance or
above, labels 2, 3, 4, then 2; the chance for each level; the Pharaoh with
the draw under the chance, by a one-draw test hook: tag 7's sequence 527,
the ghost shown at label 20, the gang at 244, `GStownCenter`, then the Game
Center from 21; the exit to 21 again, one of 334 to 338; an idle tick that
draws a sequence; the exit to 12, 345 and flag 56, then the Game Center's
entrance from 21; the exits to 22, 24 and 19, 347, 349, and 352 with film
1, each with its flag and the main menu it would bring back; and the save
read back ([WP-168](../work-packets/WP-168-jinx-town.md): `town pass:`
lines, ending with `town pass: closed, … clicks, … failed`). It deletes its
players. The Game Center pass's D1 line says scene 21 is built.
Then the Pizzeria's pass: a new player at Spooktacular takes the Town's
exit to 24 with neither item 0 nor 1: the room without the Turnbuckles, 99
and film 4, the napkin shown and the sign hidden; each of the three and
their answer; the salt and pepper, labels 2, 3, 2; an idle tick that draws
a line and one that draws a sequence; the napkin, 113, item 5 and flag 88;
the exit to 21 and the Town's entrance 342; 24 again, the napkin gone; the
exit to 26, then the main menu it would bring back; flag 84 set: still the
room without them, and the scarab given; the room with the Turnbuckles, 98
and film 5, Bob and Edna; the exit to 25, 103 and film 6; slot 21 at 1:
107, the clue, Suspects and Clues and back, no second clue; flag 85: the
sign, and the exit beside it; item 0 alone; and the save read back
([WP-169](../work-packets/WP-169-jinx-pizzeria.md): `pizzeria pass:`
lines, ending with `pizzeria pass: closed, … clicks, … failed`). It deletes
its players. The Town pass's D2 line for its exit to 24 says scene 24 is
built.
Then the Pyramid Center's pass: a new player eats the snack in the Game
Center and takes the exit to 14, 72 and flag 6: 117, the music playing on;
each of the gang and their answer; the sand, labels 2, 3, 4, 2; an idle
tick that draws a line and one that draws a sequence; the exit to 13, 124
and flag 23: the shop with Joseph, 308 and film 17, flag 76; Suspects and
Clues with Joseph on it, and back with no second film; Joseph, the gang and
the three clickables; the first timeout, Scooby's 453; out by 313 and in
again; the flashlight with an item in hand, which leaves it; the flashlight,
317 and film 18, then scene 13 from scene 13: the shop without Joseph, item
4 in the toolbar; out by 314 and in by 312, with no second flashlight; 14 to
the Game Center, 123; the exit to 15, 128 and flag 22, and the main menu it
would bring back; and the save read back
([WP-170](../work-packets/WP-170-jinx-pyramid-center-shop.md): `pyramid
center pass:` lines, ending with `pyramid center pass: closed, … clicks, …
failed`). It deletes its players.
Then the Pyramid Entrance's pass: a new player at Spooktacular takes the
Pyramid Center's exit to 15, 128: 134, the music playing on; each of the
gang and their answer; the sky, labels 2, 3, 2, and the bush, 2, 3, 4, 2; an
idle tick that draws a line and one that draws a sequence; out to 14 and
back in by 135; the doorway, 169 with films 7 and 9 and flag 24, then 170;
the snack box with no snack; `snack_give`'s 4; a snack to Fred, which counts
nowhere; four snacks to Scooby and Shaggy, slot 18 from 4 to 0 and the
toolbar open until the last, with the doorway's 171, 172 and 173 between
them; the doorway open, 174 and flag 25, and the main menu it would bring
back; in from 16 by 180, and the doorway again; a snack with slot 18 at 0;
the ghost, sequence 0, and the Game Center; a second player at Spooky, 167
with films 7 and 10; one at Spookier who eats a snack first, 167 again; and
the save read back
([WP-171](../work-packets/WP-171-jinx-pyramid-entrance.md): `pyramid
entrance pass:` lines, ending with `pyramid entrance pass: closed, …
clicks, … failed`). It deletes its players.

Then the Pyramid Interior's pass: a new player without the jade ushabti
comes in from 15 by 184 and film 12, the hall dark and nothing where the
torch would be; each of the gang; the carving; an idle line and an idle
sequence; the strip the exits to 15 and 18 share; out to 15 and back, to the
Servants Chamber with Daphne and back, and by the exit to 20, which would open
the King's Chamber; the ushabti given, and the hall lit, its picture over
the background; the torch, 186 with film 11 and flag 78, and the scene again
without Daphne; the carving, an idle sequence, the exit to 15 that keeps them
there, the Servants Chamber without her, and 20 twice; and the save read back
([WP-172](../work-packets/WP-172-jinx-pyramid-interior.md): `pyramid
interior pass:` lines, ending with `pyramid interior pass: closed, …
clicks, … failed`). It deletes its player.

Then the label stop pass, in the Game Center at rest, silent, with no player.
For Fred, Daphne, Shaggy and Velma: a label during label 20's sound, a line
during it, a label 300 ms into the line, and label 20 to its end, whose key 0
stops nothing. For Scooby: label 71, which the game queues, so his sound goes
on, and 74, which cuts it. For the toolbar: the Mystery Machine's sound as the
bar slides and once it rests, a refresh during the snack box's shake, and a
shake to its end. Each line names the channel's sound before and after
([WP-173](../work-packets/WP-173-jinx-label-stop.md): `label stop pass:`
lines, ending with `label stop pass: closed, … failed`).

Then the King's Chamber's pass. A new player with Daphne comes in from 16 by
78 and film 4; each of the three; the brick and the web, each round to its
first label again; the sarcophagus, which does nothing; an idle line and an
idle sequence; out to 16 and back in by 79. Then without her, with the jade
ushabti: 84 and film 3; Helmut's seven answers and the first again; the
sarcophagus where the hole is; out, and in by 85; the ushabti on Velma, who
turns it down, and on Helmut, 95 with film 5; Suspects and Clues with the new
clue, and back to 96 with film 6, Helmut gone; out, and in by 86; the hole, 97
with film 2. The chase: 205 with film 0 and the scarab's half; an idle tick
that does nothing; the half on the still, which does nothing; the still, 206
with film 1. The Pyramid Interior with Daphne, 194, and its exit to 15; and
the save read back
([WP-174](../work-packets/WP-174-jinx-kings-chamber-chase.md): `kings
chamber pass:` lines, ending with `kings chamber pass: closed, … clicks, …
failed`). It deletes its player.

Every *Jinx* pass finds the points it clicks with the game's hit test
([WP-164](../work-packets/WP-164-jinx-hit-test.md)): inside the picture, on
a pixel that isn't wholly clear, or anywhere in a picture with no alpha
mask. Each button's point is the first in its middle row that hits in all
three states, so on a soft edge it lies where a faint pixel is. WP-164 moved
16 lines' points that way and changed no MD5: the Sound scene's vase,
(589, 30) to (587, 30); the Suspects and Clues scene's vase, (589, 448) to
(587, 448), in clicks 3 to 5; and its six clues, in their hover lines and
clicks 6 and 12 to 17, each 1 to 27 pixels further left.
Then it logs `self-test done` and stops. A normal *Jinx* launch shows the
main menu, built from the scripts, with the game's cursors and working
buttons. Its Quit opens the Quit scene, its Sound the Sound scene and its
New Mystery the Sign In scene, whose Play takes a new player to the Level
scene and its level to the Game Center, where the gang, the clickables,
the ushabti, the exits and the toolbar answer clicks and the idle timer
runs. A new player's first visit plays the opening's films, which Escape
skips. The toolbar's Suspects and Clues opens that scene, and its Diary
the Diary. The Game Center's left exit opens the Town, whose Pharaoh may
scare up the ghost, and the Town's exit to the Pizzeria opens it, in the
room with the Turnbuckles once item 0 or 1 is held. Once Scooby or Shaggy
has eaten a snack there, the Game Center's exit at the pyramid opens the
Pyramid Center, its stall the Souvenir shop, and its door the Pyramid
Entrance. The console's `scene_go 18` opens the Servants Chamber,
`item_give` gives an item, and `snack_give` Scooby Snacks, which open the
Pyramid Entrance's doorway to the Pyramid Interior. The Interior's
left door opens the Servants Chamber too. A normal launch stays open instead.
`tools/Invoke-SelfTest.ps1` runs it headlessly for all three titles and compares
the result with an earlier run. The fork runs the same script on every push
to its branches, as a required check on PRs to `scooby-engine`.

## Running it locally

From PowerShell 7, after building the fork out of tree (see
[fork worktrees](../../tools/New-ForkWorktree.ps1)):

```powershell
pwsh tools\Invoke-SelfTest.ps1 -ScummVM C:\claude-worktrees\scummvm-<branch>\build-terraglyph\scummvm.exe -OutDir $env:TEMP\st-base
```

That run has no baseline, so it checks only criteria (a)–(c) below. To compare
a change with the commit before it, run the base build first, then the change
against it:

```powershell
pwsh tools\Invoke-SelfTest.ps1 -ScummVM <base>\scummvm.exe -OutDir $env:TEMP\st-base
pwsh tools\Invoke-SelfTest.ps1 -ScummVM <head>\scummvm.exe -Baseline $env:TEMP\st-base -OutDir $env:TEMP\st-head
```

Give both runs the same `-GameRoot`. The log quotes the game's folder, so a
different one changes thousands of lines in every title. The runner's baselines
in `C:\terraglyph-ci\baselines` were made with `-GameRoot C:\terraglyph-ci\games`.

| Parameter | Default | What it does |
|---|---|---|
| `-ScummVM` | — | The built `scummvm.exe` |
| `-Title` | `all` | `showdown`, `phantom`, `jinx` or `all` |
| `-GameRoot` | `tools\exes` | A folder with one folder per title (`showdown`, `phantom`, `jinx`) |
| `-Baseline` | none | A folder with an earlier run's `<title>.normalized.log` files |
| `-OutDir` | — | Where the outputs go |
| `-Seed` | `147` | `random_seed`; unseeded, the villain and clue draws make thousands of lines differ |
| `-TimeoutSeconds` | `900` | A run takes about 80–100 s for a Gen 1 title, about 20 s for *Jinx* |
| `-AcceptChanges` | off | Report changed baseline lines without failing on them |

For each title the script writes a temporary config with
`enable_unsupported_game_warning=false`, the seed, the title's game path and
`test_script=quit`. It launches the exe through the MSYS2 UCRT64 login shell
with `--debuglevel=11` and `--logfile`, under coreutils `timeout`, which kills
only the process it started. `test_script=quit` ends the run with exit 0 once
the self-test is done.

**Outputs:** `summary.md`, `diff.txt`, and per title `<title>.raw.log` and
`<title>.normalized.log`. The logs quote the games' room, object and clue
names: keep them on your disk. Don't commit them.

## The verdict

The run fails (exit 1, the reason in `summary.md`) when any of these happens:

| | Fails when | Why |
|---|---|---|
| (a) | A line matches `\bFAIL\b` or `\b[1-9][0-9]* (failed\|failures)\b` | The checks that judge themselves write these. The bare word `failed` is not a failure: the baseline logs it hundreds of times, as the original game does (`Failed to locate Group…`) |
| (b) | `self-test done` is missing | The run stopped before the last check: a crash, a hang or a timeout |
| (c) | The run timed out or exited non-zero | |
| (d) | A baseline line is missing or changed | Most checks log what they observe without judging it. A changed line is a changed behaviour |

Added lines are listed in `summary.md` and don't fail the run, because a new
check adds lines. `-AcceptChanges` lists (d) without failing on it. Exit 2 is
a setup error: no exe, no game folder, no MSYS2.

### When only lines are missing

When (d) finds baseline lines missing and nothing new or changed, the summary
says the log probably lost lines. Run the same build again. If it passes, the
log was at fault; if the same lines are missing again, a check stopped running.

ScummVM's log writer doesn't check whether a write worked
(`Log::print()` in `backends/log/log.cpp`), so a failed write drops lines and
nothing reports it. It happened once, on 2026-12-16 (fork PR #12's check, run
49864127027): *Showdown*'s log was 1,507 lines short, and four more runs of the
same commit matched the baseline exactly. The cause of the lost writes isn't
known. The disk was nearly full that day, with about 8 GB free.

## The audio clock

Since [WP-166](../work-packets/WP-166-selftest-audio-clock.md), the Gen 1
self-test's sound runs on a clock of its own. The checks run their ticks as
fast as the machine goes, so on the audio device's mixer a clip ended after
some wall-clock time that varied by machine: whether a voice line found four
streams busy, when a character stopped talking, the lip-sync position and
the music group's next track all depended on the runner's speed. A slow run
failed the gate on 2026-12-08 and 2026-12-19.

- `Sound::setTickClock(true)`, before the first Gen 1 check, plays the
  clips through an `Audio::MixerImpl` of `Sound`'s own. `setTickClock(false)`,
  after `self-test done`, goes back to the device's mixer for the game.
- `Sound::tickClock()` pulls one tick of samples from it: 1,225 frames at
  44,100 Hz, 1/36 s. A clip ends after its length in ticks.
- A clip's elapsed time is counted in ticks, because the mixer's
  (`Channel::getElapsedTime()`) adds the wall-clock time since its last mix.
- `tickOnce()`, both `Ticker::tick()`s, the exits and clickables loops, and
  `idle_check.cpp` tick the clock once a tick. A new check that ticks the
  game itself must call `tickClock()` once a tick too.

The change moves lines once, for WP-166's accept run: *Showdown* 22,775
changed or missing and 2,633 added, *Phantom* 1,816 and 1,002, *Jinx* none.

| Lines | *Showdown* | *Phantom* | Why |
|---|---|---|---|
| Lip-sync lines, one a tick while a character talks | 21,961 → 1,668 | 3,805 → 2,944 | A line lasts its length in ticks, so a character stops talking when the game's would |
| The music group's next track (`music group N:`, its `play` and file open) | about 2,100 a side | about 670 a side | A track ends after its length, so the next starts at another tick |
| Four-stream refusals | 15 → 6 | 20 → 4 | Earlier lines end in game time. No `Global.WRONG*` line is refused |
| Lines that follow a clip's end | Boot Hill's digging scenes and the fades | the drawbridge, Brad's armor pile, the fades; 15 more Wizard's Rule Room beats | A check that waits for a line to end now sees it end |

Rule 3 below, and rule 8 (the wrong-item lines, #467), now rewrite text
that doesn't vary in Gen 1. They stay,
because the saved baselines are stored normalized: dropping a rule makes
every saved baseline differ, and needs a baseline reset of its own.

## Normalizing

The script keeps each log up to `self-test done` and rewrites the text that
varies from run to run. Each rule was added for a difference a run showed;
add a new one the same way, with its why here and in the script's
`$NoiseRules`.

| # | Rule | Why it is noise |
|---|---|---|
| 1 | Strip the `[YYYY-MM-DD hh:mm:ss] ` prefix | The wall clock |
| 2 | `\d+(\.\d+)? ?(ms\|µs\|us)\b` → `<t>` | Measured durations depend on machine load |
| 3 | In `lip sync: <clip> byte N, shape N`, the two numbers → `N` | The lip-sync position is sampled against audio playback time. The clip names and the line count stay compared |
| 4 | Drop `, OVER <t>` from `magnet core check time:` | The magnet core check flags a press slower than 1 ms; on a debug build that depends on machine load. The press count and the sum stay compared |
| 5 | Drop lines starting `RateConverter_Impl::` | ScummVM's audio thread logs these, and they land in a different place from run to run |
| 6 | `ScummVM <version> (<build date>)` → `ScummVM <version> (<build>)` | The first line carries the build's compile time. CI compares a base build with a head build |
| 7 | In `magnet room check:`, the room after `the slowest list <t>` → `<room>` | Which room's list was slowest depends on machine load. The room, state and failure counts stay compared |
| 8 | `play Global.WRONG… from Voice.dat: …` and `Failed to create stream for Global.WRONG…: 4 streams playing` → `wrong-item line <clip>: played, or refused with all streams playing` | The inventory check plays the wrong-item lines back to back, faster than real time. The four-stream limit counts an earlier line as playing until the mixer finishes it in real time, so a slow run plays a line a quick one refuses. The clip's format and MD5 stay compared in its census line (`clip Voice.dat …`), and the scene lines around it stay compared |

The comparison normalizes the stored baseline again with the current rules, so
a rule added after a baseline was saved applies to both sides. The rules leave
already-normalized text unchanged.

Measured on the WP-147 build: two runs of one build, and two builds of one
source, differ in 0 lines after
the rules. Leaving out rule 1 makes about 400,000 lines differ, rule 2 4–6,
rule 3 2,530 (*Showdown*) or 4 (*Phantom*), rule 5 8 (*Phantom*), and rule 6
the first line between two builds. Rule 4 didn't fire in those runs (the
slowest press was 1 ms, the limit); the pre-flight saw it on the same code
under load, and the runner shares Jeff's PC. Rule 7 came from fork PR #108's
check (run 48161873510): *Phantom*'s slowest room was `ROOM_P10_Throne_Room`
against the baseline's `ROOM_P12_Dining_Room`, the only line that differed.

Rule 8 came from the push check of `scooby-engine` at `2c48b4f63f` (run
50529059312): attempts 1 and 2 failed on one *Phantom* line, a
`Global.WRONGN_1_NARRATOR` the baseline refuses, played; attempt 3 passed with
no change. *Phantom* took 106 and 113 s in the failing attempts and 95 s in
the passing one. The rule rewrites 13 *Showdown* lines and 19 *Phantom* lines,
and none of *Jinx*'s. On the same build, three idle *Phantom* runs and two run
beside 32 busy processes (287 and 301 s) gave the same normalized log, which
matched the baseline; without the rule the two loaded runs differed in 8 and
10 lines, all wrong-item lines. A third loaded run took 653 s and also failed
with the rule: the music group's next track, Brad's armor pile and Ewan's
notebook lines wait on the mixer too, and drift only when a run is that slow.

## The CI check

`.github/workflows/terraglyph-selftest.yml` on the fork's `scooby-engine`
branch runs on every push to a branch of the fork other than `master` and
`classics`, and when run by hand.

- **Where:** a self-hosted runner on Jeff's laptop, labels `self-hosted`,
  `windows` and `terraglyph-gamedata`, run with `run.cmd` under Jeff's own
  account (no admin on that machine, so no service account). It holds the
  game data (`C:\terraglyph-ci\games`: `showdown`, `phantom`, and `jinx`
  since WP-148) and MSYS2. Jobs run only while
  `run.cmd` is open.
- **Pushes only, never `pull_request`.** A `pull_request` run takes the
  workflow file from the PR itself, so a PR from another fork could rewrite
  it and run its own code on the runner, as Jeff; a job `if:` can't stop
  that. Pushes and manual runs need write access to the fork. The check
  lands on the pushed commit, which is the head of any PR from that branch,
  so it gates PRs all the same. A PR from another fork starts nothing: to
  gate one, read it, then push its branch to the fork. The fork's approval
  policy for PRs from forks (`all_external_contributors`) stays on as well.
- **The script** comes from this repo at `main` (the repository variable
  `TERRAGLYPH_TOOLS_REF` names a docs branch instead, to try a script change
  before it merges).
- **The build** is out of tree, with `--enable-engine=terraglyph`, in build
  folders the runner keeps between jobs (`build-head`, `build-base`).
- **The baseline.** A push to `scooby-engine` saves its normalized logs on
  the runner under `baselines\<sha>`. A push to another branch compares with
  its merge-base on `scooby-engine`, building and running that commit first
  if its logs are missing. A base that predates the `self-test done` marker
  (the branch that added it) has no baseline, and the check covers (a)–(c)
  only. A baseline without `jinx.normalized.log` (one saved before WP-148)
  skips (d) for *Jinx* only. A base before fork PR #108 (`a079be1`) has no
  Gen 2 path: *Jinx* there ends on an error dialog and times out, so the base
  run fails. Rebase such a branch onto `scooby-engine`.
- **A baseline is checked before it is saved.** Otherwise a log that lost lines
  would become the baseline, and later branches would pass without those
  checks. A `scooby-engine` commit's run is compared with the accepted run of
  the branch it merged, if there was one, and otherwise with the last baseline
  before it. If the check goes red there, nothing is saved. Re-run it if the
  log only lost lines; if the changes were meant (two branches merged close
  together, say), run the workflow on `scooby-engine` with **accept** ticked.
- **What leaves the runner:** `summary.md` (also shown on the run's summary
  page) and `diff.txt`, as the `terraglyph-selftest` artifact, kept 14 days.
  The logs stay on the runner.

### Accepting an intended change

When a branch changes check lines on purpose, the check goes red on (d) and
`summary.md` lists the lines. If the change is what the packet meant, Jeff
runs the workflow by hand on the branch, with **accept** ticked. Either use
**Actions → terraglyph-selftest → Run workflow**, or:

```powershell
gh workflow run terraglyph-selftest.yml -R barefootbetters/scummvm --ref <branch> -f accept=true
```

That run passes `-AcceptChanges`, so the lines are still listed but don't
fail it. If it passes, it does two more things:

- It records the acceptance on the runner, in
  `accepted\<sha>.txt`: who, which run, and when. The run's normalized logs go
  beside it, in `accepted\<sha>\`, for the merge's own run to be compared with.
- A GitHub-hosted job then re-runs the commit's push check. That check
  finds the record, passes, and says who accepted the change.

The re-run is what turns the PR green. GitHub counts only the push run's
check toward a PR's required check; a manual run's check on the same commit
doesn't count. The manual run, with its actor, is the record that the
change was decided, not drifted into.

Acceptance is per commit, so a new push to the branch needs a new accept
run.

### When the runner is off

The check is required, so a PR waits. A queued job expires after 24 hours;
re-run it from the PR's Checks tab once the runner is back.

## The command guard

`tools/hooks/Test-CommandGuard.ps1` is a Claude Code `PreToolUse` hook for the
`Bash` and `PowerShell` tools. It blocks three moves sessions have made by
mistake, each costly to undo:

| Rule | Blocks | Because |
|---|---|---|
| H1 | `git add -A`/`--all`/`.`, or `git commit -a`/`--all`, in `C:\dev\scooby-engine` or `C:\dev\scummvm` | Peer sessions switch those checkouts' branches and leave edits in them (2026-11-22, 2026-11-23). Worktrees are allowed |
| H2 | `gh pr`/`issue`/`run`/`workflow`/`release` without `-R` in a checkout whose `origin` is `barefootbetters/scummvm` | Fork checkouts carry an `upstream` remote; a bare `gh pr view 46` showed upstream's PR #46 (2026-11-30) |
| H3 | `git push <remote> --delete`/`-d <branch>`, `git push <remote> :<branch>`, `gh api -X DELETE …/git/refs/heads/<branch>`, while a PR with that head is open | Deleting an open PR's head closes the PR (2026-12-01). If the PR state or the branch names can't be read, the delete is blocked too |

The guard finds the directory each command acts on from the hook's `cwd`, a
`cd`/`Set-Location` earlier in the same line, or `git -C`. A blocked command
gets exit 2 and a message naming the rule and the way through. H1 and H2 fail
open: a command the guard can't parse, or an error in the guard, is allowed.
`gh pr merge --delete-branch` is allowed, because it merges first. Deleting a
closed PR's branch is allowed: closing it was the decision.

H3 also looks inside loops, script blocks, assignments and `xargs`. When the
branch names come from a variable, a splat or a pipeline, the guard can't look
them up, so it blocks. Write the names out instead: `git push origin --delete
<branch> <branch> ...`. Until 2026-12-27 it let these through, and a session
deleted 16 branches with `git push origin @spec` unchecked (all were merged).
An ordinary push of a variable branch is allowed. The guard makes one `gh`
call per repository, so a long list stays inside the hook's 10 s timeout.

**Install** (user level, because the shared checkout's branch changes under a
project hook):

```powershell
pwsh tools\hooks\Install-CommandGuard.ps1
```

It copies the guard to `~/.claude/hooks/` and writes one `PreToolUse` entry
(matcher `Bash|PowerShell`) to `~/.claude/settings.json`, with four handlers
filtered by `if`: `Bash(git *)`, `Bash(gh *)`, `PowerShell(git *)` and
`PowerShell(gh *)`. A pwsh start costs about 2 s, so the filter starts the
guard only for `git` and `gh` calls; other shell calls pay nothing. Running
the installer again changes nothing, and it keeps every other hook and key.
`-Uninstall` removes it.

The filter matches a command that starts with `git` or `gh`. A git run
another way (a full path, `$(which git)`) doesn't start the guard. The guard
is a net for habits, not a sandbox.

**Tests:** `pwsh tools\hooks\Test-CommandGuard.Tests.ps1`, 90 cases
including the incidents as written, offline (stubs stand in for the remotes,
the PR lookup and `gh`). `.github/workflows/hooks.yml` runs them on PRs
that touch `tools/hooks/`.

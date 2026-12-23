---
layout: default
title: "WP-162: Hotspot Magnet TerraGlyph input integration"
---

# WP-162: Hotspot Magnet TerraGlyph input integration — the keymaps, the cursor and OK (Gen 1)

**Status:** 🚧 In progress (2026-12-23). The engine is merged: fork PR
[barefootbetters/scummvm#174](https://github.com/barefootbetters/scummvm/pull/174),
merge commit `48e068ebc2`, with its `terraglyph-selftest` check green. The Windows run, the TV checks and the
playthroughs (items 13–16) wait for Jeff ([§Result](#result)).
[D1](#decisions) was decided on 2026-12-17 (the recommended option). Its
backend change, fork PR
[barefootbetters/scummvm#157](https://github.com/barefootbetters/scummvm/pull/157),
is merged into `classics` as `37568accca`.
**Phase:** 5 (polish and accessibility).
**Depends on:**
- [WP-106](WP-106-hotspot-magnet-core.md) ✅: `navigate()`;
- [WP-107](WP-107-hotspot-magnet-provider.md) ✅: `listTargets()`,
  `magnetCurrent()`, `targetAt()` and the room-class target hooks;
- [WP-113](WP-113-tv-dpad-game-keymap.md) ✅: `terraglyph-default`, the
  keymap this packet builds on;
- Jeff's decisions H1–H25 ✅ (plan
  [§10.4](../reference/hotspot-magnet-plan.md#104-open-design-decisions)),
  and D1 below ✅.

**Unblocks:**
- packet 7, the selection's lifetime, which stores the selection this
  packet leaves to hover ([§Boundaries](#boundaries));
- packet 8, the Hotspot Assist option in the game's options;
- packet 10, Android TV validation;
- a design question in the private Classics project (CL-006): whether some
  rooms need hand-written navigation data. It waits for this packet's TV
  playthrough ([§Scope](#in-scope) item 16).

**Companion EC:** [EC-036](../execution-checklists/EC-036-hotspot-magnet-input.md).
**Pre-flight:** required. The packet changes `engines/terraglyph/**`. It's
written at the start of execution, as
`docs/reference/pre-flight-WP-162-<date>.md`.
**Targets generation(s):** Gen 1 (*Showdown*, *Phantom*). Gen 2 and 3 get no
Magnet keymap and no Magnet code path.
**Estimated effort:** about two days of session time for the engine, the
checks and the Windows run. Then the TV: one sitting for the remote checks,
and a playthrough of each title with the remote, each likely a few hours
of Jeff's time (an estimate from the closeouts' playthroughs, WP-079 and
WP-087).

---

## Goal

Write packet 6 of the
[plan's sequence](../reference/hotspot-magnet-plan.md#11-development-work-packets):
the TV remote's D-pad and OK drive Hotspot Magnet in a Gen 1 game.

With `hotspot_assist` on for a Gen 1 target:
- an arrow moves the game's cursor to the next target that way, through
  WP-106's `navigate()` over WP-107's list;
- a short OK clicks the target under the cursor, as a real press and release
  would;
- a long OK switches between Magnet mode and the free pointer (cursor mode),
  and clicks nothing;
- each room starts in the mode its class says.

With `hotspot_assist` off or unset, input is exactly today's: WP-113's
keymap, and no Magnet code runs.

The packet ends with both titles played through on the TCL with the stock
remote in Magnet mode, and a list of the rooms where navigation surprised the
player.

## Background

- **What exists** (fork `origin/scooby-engine` at `ef8d56ce69`, read while
  drafting; the pre-flight re-pins).
  - **The core** is `engines/terraglyph/hotspot_magnet/navigation.{h,cpp}`,
    with its check in `navigation_check.cpp`.
  - **The provider** is `engines/terraglyph/rooms/common/magnet_provider.cpp`,
    with its check in `rooms/common/magnet_check.cpp`. The room-class hooks
    are in `rooms/class.h:96-109`.
  - **The paths in WP-106 and WP-107 are out of date.** The engine's refactor
    moved these files after both packets closed. The pre-flight lists the
    current ones.
  - **Nothing calls the core or the provider in play.** The only callers are
    the two checks.
  - **The keymap.** `TerraglyphMetaEngine::initKeymaps()`
    (`metaengine.cpp:51-121`) returns WP-113's `terraglyph-default` for every
    target, Gen 2's included. Left click is on `MOUSE_LEFT`, `JOY_A` and
    `JOY_CENTER`.
  - **Gen 1's input** is one event loop in `run()` (`terraglyph.cpp:4154`)
    and the movie's own loop (`movies/movie.cpp:117`). `handleEvent()`
    (`terraglyph.cpp:4279-4296`) sets `_mouseDown` on a button down and
    clears it on the up. The other event loops in `terraglyph.cpp` are Gen
    2's scenes.
  - **A release path the plan doesn't name.** A real button-up also calls
    `handleRelease(p)` (`terraglyph.cpp:4298-4306`), which gives the room
    class the sprite under the pointer. Maria's game reads it. H9's
    engine-made release must do the same, or a click from OK isn't the
    press and release a mouse makes. This keeps H9 as decided ("through the
    existing click path"); the plan's §4.2 E gets a line at the close.
  - **Not there yet:** a `pauseEngineIntern()` override, a `warpMouse()`
    call, and any custom engine action.
- **What this packet builds** (plan §4.2 C, D and E, §4.3, §4.5, §6.1–6.4,
  §7.3; Appendix B):
  - **The keymaps** (H1, H16; plan
    [§6.4](../reference/hotspot-magnet-plan.md#64-gamepad-and-keyboard-support)).
    With Hotspot Assist on, three game keymaps: `terraglyph-default`
    without `JOY_A` and `JOY_CENTER` on left click and with `JOY_X` added to
    it; `terraglyph-magnet-ok`, always on; `terraglyph-magnet-dir`, on in
    Magnet mode only. With it off, WP-113's keymap unchanged.
  - **The input adapter** (component C; plan
    [§6.2](../reference/hotspot-magnet-plan.md#62-cursor-mode-fallback-requirement)):
    the mode, OK's hold, and the directions' held state. It knows no engine
    type and lives beside the core in `hotspot_magnet/`.
  - **The cursor adapter** (D; plan §4.5): `warpMouse()`, then a pushed
    `EVENT_MOUSEMOVE`, never while a release is pending.
  - **Activation** (E; H9): `_mouseDown` set, `handleMouse(true, p)`, and the
    release after one game tick.
  - **The starting mode** (H10), and the corral's OK with no target (H11):
    the hooks `startMode()`, `keepsMode()` and `clicksWithoutTarget()` on
    `RoomClass`. WP-107 left them to this packet.
  - **The show-all display** (plan §6.5): the `drawHotspots()` call each frame
    and the show-all action. WP-107 left both to this packet, with whether to
    narrow `hotspotDirty()`.
  - **The test verbs** (plan
    [§12.7](../reference/hotspot-magnet-plan.md#127-test-hooks)): `nav`, `ok`,
    `okhold` and `magnet`.
- **What the TV must settle** (the plan leaves these to packet 6):
  - inside ScummVM, OK held gives one start and one end, with the repeats
    between ignored (H6, E26's open item);
  - whether the remote reports one press twice, and whether H21's 80 ms
    catches it. The TV app's own code says the second report comes about
    50 ms after the first one's release;
  - whether a press on the ring's edge also sends OK, and if so the window
    the adapter ignores an OK in (plan §6.3);
  - H10's 600 ms, by feel;
  - whether a short OK serves in Knights of the Snack Table (plan §6.8);
  - the test-build gesture (H15; below).
- **The TV backend's hold-to-drag** (found while drafting; this is D1).
  Since 2026-12-09 the TV app's backend has its own long press of OK
  ([barefootbetters/scummvm#120](https://github.com/barefootbetters/scummvm/pull/120),
  `handleRemoteHold()`, `backends/platform/android/events.cpp:402-451` on the
  fork's `classics` branch at `8e953d8236`). In any running, unpaused game,
  on a device with `gui_dpad_focus` set:
  - OK's down passes through at once, and its repeats are dropped;
  - a release after 500 ms or more is swallowed, so the left button stays
    down, with "Holding. Press OK to let go" on screen;
  - the next OK press sends the held button's up, and its own down and up
    are swallowed.

  It's how Jeff won Brad's game on the remote (2026-12-08). With Magnet's
  keymaps it breaks H6:
  - a hold of 600 ms or more switches the mode, but its release never
    reaches the engine, so the screen says "Holding" and the player must
    press OK again before the next OK can click;
  - a press between 500 and 600 ms should be a short press and click. The
    backend swallows its release, so the engine sees OK still held, and at
    600 ms it switches the mode instead.

  No choice of Magnet's threshold avoids it: H6 needs the release, and the
  backend swallows every release past 500 ms. The plan's 6.8 rows written
  before #120 ("not playable on the remote") are also stale for Hotspot
  Assist off. The close records that; it doesn't change H11.
- **The test-build gesture** (H15, E33). Test builds of the TV app open their
  advanced mode on up, down, up, down, left, right, left, right within 10 s
  (`AdvancedMode.java:26-31` on `classics`). That code now ignores a key that
  repeats the one before, and ignores OK, so a doubled report can't complete
  it and a ring press can't break it. A player moving between targets could
  still make it, and the activity then opens the advanced mode over the
  game. H15: keep the gesture, but it must not unexpectedly interrupt Magnet
  navigation; investigate turning it off while Magnet mode is active, and
  if that's disproportionate, document it as a test-build limitation.
  Release builds stay as they are.
- **Where the TV builds come from.** The TV app builds from the fork's
  `classics` branch since WP-144, which takes `scooby-engine` by merge.
  `classics` holds WP-107's provider (`37b75bf77e`) but not today's
  `scooby-engine` tip. The TV run needs a test build carrying this packet's
  engine commits, plus D1's change and any H15 change, which are backend
  changes on `classics`.
- **Supersession check (2026-12-17).** WORK_INDEX has no other input or
  Magnet packet, and plan §11 names this as packet 6 with no WP. No branch,
  commit or open PR in this repo, the fork, `scooby-engine-private` or
  `classics` uses WP-162 or claims packet 6. WP-161 and EC-035 are the last
  on `main`, so this takes WP-162 and EC-036.

## Boundaries

**Packet 7, dynamic hotspot handling.** The plan gives packet 7 the
selection's lifetime (§4.4, §5.6), and WP-107 left it storing and dropping
the selection. This packet stores no selection:
- **What it does instead.** On each press and each OK it passes no
  selection to `magnetCurrent()`, so `current` is the target under the
  cursor (5.5's hover row), or none.
- **Why that works.** The cursor adapter puts the cursor on a point that
  hit-tests to its target, so the next press starts from that target.
- **Why it's safe.** OK clicks what is under the cursor, re-checked by the
  hit test that hover is. So a target that vanished can't be clicked (H8),
  and nothing can outlive a room change, a scene or a dialog.
- **What a stored selection adds.** Its only effect over hover is
  occlusion: when a character walks in front of the selected target, a
  stored selection keeps it and blocks the click, where hover takes the
  character or nothing.
- **What a half-built selection would break.** `MagnetTarget` holds a source
  and an index but no room. Stored without §4.4's drops, an index could
  outlive a room change and click a different object in the next room.

So packet 7 keeps all of it:
- the stored selection, with the room in its identity;
- every drop in §4.4's table, and the per-tick checks;
- occlusion;
- the activation re-check against the stored selection;
- the live tests of moving and appearing targets (§12.2).

Packet 6 adds the hooks at the room change, the movie and the pause only for
its own resets (§6.2): OK's hold, and a pending release. Packet 7 adds its
drops at the same places.

**Packet 8, configuration and fallback.**
- **Packet 8 has:**
  - the option a parent sees (§6.6): the `ADExtraGuiOptionsMap` entry, the
    `GAMEOPTION_HOTSPOT_ASSIST` flag on the three Gen 1 detection entries,
    the label, and the tooltip with the fallback instructions;
  - the check that turning it off restores today's input, through the
    options dialog (§7.4).
- **This packet has:**
  - reading the key (`ConfMan.getBool("hotspot_assist", target)` in
    `initKeymaps()` and at the engine's start);
  - the cursor-mode fallback itself (H6, H10, H16).

  Its tests set the key in `scummvm.ini` by hand, as WP-113 did on the TV.
  It still shows that with the key off or unset its own changes alter
  nothing (exit criterion 9).

Both boundaries separate cleanly, so neither is a question for Jeff. If the
executing session finds otherwise, it stops and raises it.

## Decisions

Decided by Jeff on 2026-12-17 (the recommended option: "Yes, turn it
off"), and logged in [DECISIONS.md](../ai/DECISIONS.md).

- **D1. The TV backend's hold-to-drag and Magnet's hold (H6).**
  - **(a), taken: the backend's hold stands down when the game has Hotspot
    Assist on.**
    - **The rule:** with Hotspot Assist on in the running game,
      `handleRemoteHold()` passes OK through untouched, in either mode, and
      H6 works as decided.
    - **Everywhere else, nothing changes.** That's every other game, and
      TerraGlyph with Hotspot Assist off, where the drag stays as Jeff
      used it.
    - **The drag rooms with Hotspot Assist on:** the Options knobs, Brad's
      game and the vault's clock stay unsupported on the remote until
      packet 16, as H11 has it. A parent who needs them turns Hotspot
      Assist off for that game.
    - **The change:** fork PR [barefootbetters/scummvm#157](https://github.com/barefootbetters/scummvm/pull/157), against `classics`.
      It reads `hotspot_assist` from the running game's own settings, the
      key this packet reads, rather than asking the Keymapper whether a game
      keymap takes `JOY_CENTER`, as this draft first proposed. Nothing sets
      the keymaps yet, so the key is what can be tested now, set by hand.
      A value that isn't a bool counts as off.
  - *Not taken: (b) the backend's hold stands down in Magnet mode only, and
    drags in cursor mode.* Cursor mode keeps the drag, but a long OK in cursor mode
    then latches the button instead of returning to Magnet mode, so H6's
    way back is lost on the TV. It needs a change to H6, which this packet
    doesn't make.
  - *Not taken: (c) leave both as they are.* Broken on the TV, as
    [§Background](#background) shows.

## Scope

### In scope

1. **The pre-flight.** It covers:
   - the fork pin and a fork worktree (`tools/New-ForkWorktree.ps1`);
   - the current file names, and the files this packet adds;
   - whether D1's backend change (#157) is merged into `classics`, or
     carried in the TV test build;
   - how `initKeymaps(target)` knows a target is Gen 1 (its game id against
     the detection table, or another way the code allows);
   - the room classes for H10: those that start in cursor mode (from §6.8:
     the nine jigsaws' `ArtifactRoom`, Maria's game, Pie Noon, Knights of
     the Snack Table) and those that keep the player's mode (the close-ups
     and Big Head);
   - where the hold's and the release's resets go: `showRoom()`,
     `playMovie()`, and a new `pauseEngineIntern()`;
   - the TV build: the `classics` merge or test build that carries this
     packet, D1's change and any H15 change;
   - the risks.
2. **The keymaps** (plan §6.4, H1, H16), in `initKeymaps()`. With
   `hotspot_assist` true for a Gen 1 target:
   - **`terraglyph-default`**, always on: WP-113's actions under the same
     standard action ids, with left click on `MOUSE_LEFT` and `JOY_X`, and
     with skip line on period only;
   - **`terraglyph-magnet-ok`**, always on: one action, Magnet's OK, on
     `JOY_CENTER`, `JOY_A` and keypad Enter;
   - **`terraglyph-magnet-dir`**, on in Magnet mode only: up, down, left and
     right on `JOY_UP`…`JOY_RIGHT`, `JOY_HAT_Y-`/`+`, `JOY_HAT_X-`/`+` and
     the arrow keys;
   - partial matches off in all three, as in the default.

   `JOY_A` and `JOY_CENTER` are each in one keymap only (E28). With the key
   false or unset, or for a Gen 2 or 3 target, `initKeymaps()` returns
   WP-113's keymap unchanged. The show-all action is added in both cases
   when `hotspotsEnabled(target)`.
3. **The input adapter** (component C), in `hotspot_magnet/`, as Appendix
   B's `InputAdapter`:
   - **The hold.** OK's first start records the time. Later starts while
     it's held are ignored. On a tick past 600 ms (H10) the mode flips and
     the hold is marked used. At OK's end, a used hold gives nothing;
     otherwise it gives activate.
   - **The directions.** A start gives navigate; starts while held are
     ignored; repeats are off (a delay of 0, H21).
   - **The debounce.** A direction's start within 80 ms of that
     direction's last end is ignored. The 80 ms is one named constant
     (H21).
   - **A ring-OK window.** An OK that starts within a window of a
     direction's start is ignored. It's a named constant, 0 (off) unless
     the TV shows the ring sending OK (plan §6.3), and then set from what
     the TV shows.
   - **The rest:** an end with no start is ignored; `reset()` clears the
     hold with no click; `setMode()` and `getMode()`.
   - **No engine type** and no clock of its own: the engine passes the
     time in.
4. **The engine glue**, in TerraGlyph:
   - `handleEvent()` takes the Magnet actions'
     `EVENT_CUSTOM_ENGINE_ACTION_START` and `_END` and passes them to the
     adapter;
   - the adapter's `tick()` runs once per game tick, in the tick loop;
   - a mode change enables or disables `terraglyph-magnet-dir` (plan §6.2).
     In cursor mode the D-pad then falls through to the Virtual Mouse.
5. **A press in Magnet mode** (plan §5.5, §6.1; H8, H17):
   - the provider rebuilds the list;
   - `current` is `magnetCurrent()` with no selection;
   - `navigate()` picks the target;
   - the cursor adapter moves the cursor to its point. If `navigate()`
     returns `current` itself, the cursor goes to that target's point
     (still within 2 px of the cursor, by 5.5's hover row).
   - **The cursor adapter** (D; plan §4.5): `warpMouse(x, y)` first, then a
     pushed `EVENT_MOUSEMOVE` at the point, so hover, rollover cursors and
     `ButtonRoom`'s hover sound follow. It records the point. It never runs
     while a release is pending.
   - A press never clicks (H17). A room class's own directions
     (`RoomClass::navigate(dir)`) are packet 16's and aren't called.
6. **OK** (plan §6.1; H6, H9, H11):
   - **A short OK in Magnet mode:** the provider rebuilds the list, and the
     target under the cursor (`magnetCurrent()` with no selection) is
     clicked at the cursor. With none: a click at the cursor if the room
     class is busy (a skip) or `clicksWithoutTarget()` is true (the
     corral); otherwise nothing.
   - **A short OK in cursor mode:** a click at the pointer.
   - **The click** (E, H9):
     - set `_mouseDown`, then call `handleMouse(true, p)`;
     - once at least one game tick has run, clear `_mouseDown` and call
       `handleRelease(p)`, as a real button-up does;
     - ticks are counted in the tick loop (36 a second), not in frames.
   - **A long OK** switches the mode when 600 ms pass, and its release
     clicks nothing.
7. **The resets** (plan §6.2). OK's hold is cleared, with no click, and a
   pending release is made at once:
   - when a room is entered (`showRoom()`);
   - when a movie starts (`playMovie()`), whose own loop drops releases
     (E40);
   - when the engine pauses for the main menu or a dialog: a new
     `pauseEngineIntern()` override.
8. **The starting mode** (H10). `RoomClass` gains `startMode()` (Magnet by
   default), `keepsMode()` (false by default) and `clicksWithoutTarget()`
   (false by default). The classes the pre-flight lists implement them, and
   the corral implements `clicksWithoutTarget()`. At each room entry the
   adapter takes the class's mode, unless the class keeps the player's.
   A game starts in Magnet mode.
9. **The show-all display** (plan §6.5). `drawHotspots()` is called each
   frame, and the show-all action comes with the keymaps (item 2).
   `hotspotDirty()` is narrowed only if a measured frame with the display on
   costs over a frame's budget. WP-107 measured 3–5 ms a list in a debug
   build. The measurement and the choice are recorded.
10. **The test-build gesture** (H15). Read how the gesture reaches the
    activity (`ScummVMActivity.java`, `TestFeatures`, on `classics`), and
    find the smallest way for it to stand down while Magnet mode is active.
    Then one of:
    - **a change in proportion** (one flag the activity reads, set through
      an existing path), made on `classics` in its own PR, with release
      builds unchanged;
    - **otherwise**, the conflict written up as a temporary test-build
      limitation, in the smart-TV guide and the WP's Result, with what was
      found to make it disproportionate.
11. **The `test_script` verbs** (plan §12.7), beside `down` and `up`:
    - `nav up`, `nav down`, `nav left` and `nav right`, each a start and an
      end;
    - `ok`, a short press;
    - `okhold <ms>`, OK held that long;
    - `magnet`, which logs the mode, the target under the cursor and the
      last point moved to.

    The verbs call the adapter directly, since a pushed hardware event is
    never mapped (E44), and log through `debugC` on `kDebugInput`.
12. **The self-test** (H23), with the script checks:
    - **The adapter's check.** Every rule of item 3, with the times given:
      - a short press;
      - a hold just under 600 ms and just over;
      - repeated starts while held;
      - an end with no start, for OK and for a direction;
      - a direction's start at 79 ms and at 81 ms after its end;
      - `reset()` mid-hold;
      - a mode set while OK is held.
    - **Scripted passes** in a few rooms of each title, through the verbs:
      - a `nav` moves the cursor to the target `navigate()` gives (the
        logged point equals the listed one);
      - `ok` on an exit leaves by it, and on a clickable gives its
        response;
      - `okhold 700` changes the mode and clicks nothing;
      - in cursor mode, `nav` does nothing to the selection and `ok` clicks
        at the pointer;
      - a room that starts in cursor mode starts there;
      - the corral's `ok` with no target clicks;
      - a click's release arrives after one tick, and none is left pending
        after a room change, a movie or a pause.
    - **No new failure,** and every existing check matches the baseline at
      the pin.
13. **The Windows run** (plan §7.5):
    - with the arrow keys and keypad Enter, in a scaled window: an arrow
      moves the game's cursor to a target, and the next arrow starts from
      it. That checks 5.5's 2 px against SDL's echo of the warp. If the
      echo drops it, that's recorded and raised;
    - the Keymaps tab lists the three keymaps with Hotspot Assist on, and
      WP-113's alone with it off;
    - with a recognised game controller, if one is at hand: its D-pad and
      `JOY_A` do what the remote's do.
14. **The TV checks**, on the TCL 65Q77K with the stock remote, using a test
    build from item 1:
    - **OK's events:** one start and one end for a held OK, with `adb
      logcat`'s key lines beside the engine's `kDebugInput` log (E26's
      open item);
    - **doubled reports:** count them in the log over 50 presses of each
      direction, with each gap, and set the 80 ms from what's seen;
    - **the ring:** 20 presses near the ring's edge, counting stray OKs;
      set item 3's window from what's seen;
    - **the hold:** a long OK switches the mode both ways and clicks
      nothing, and a short OK clicks. That holds under D1's outcome, with
      no "Holding" message;
    - **the plan's §6.2 requirement:** cursor mode is entered and left with
      the remote alone, with no system-reserved button and no accidental
      click;
    - **Knights of the Snack Table:** a short OK at Shaggy's bench fills a
      mug (plan §6.8);
    - **unchanged:** BACK still skips, and MENU still opens the main menu;
    - **H15:** item 10's outcome, tried with the gesture made in a room;
    - **Hotspot Assist off:** with the key removed, the remote behaves as
      WP-113 left it, the backend's drag included.
15. **The playthroughs.** Jeff plays *Showdown* and *Phantom* through on the
    TCL with the stock remote, in Magnet mode wherever the room allows.
    - The session sets the key, collects the logs and records each sitting.
    - The rooms §6.8 plays in cursor mode are played there.
    - The three that aren't playable on the remote with Hotspot Assist on
      (the Options knobs, Brad's game and the vault's clock, until packet
      16) are each passed another way, and the way is recorded: Hotspot
      Assist turned off for that room, a gamepad, or the debug tools.
    - Recorded for each title: the rooms played, any click that did
      something other than what the player meant, any place the player got
      stuck, and every press the log shows ignored.
16. **The navigation-surprise list.** During both playthroughs, list:
    - each room where an arrow went somewhere surprising;
    - each room where a common target took too many presses.

    For each, record:
    - the title and the room;
    - where the press started, the arrow, where it went and where the
      player expected;
    - for a common target, the presses it took from where the player
      usually is (the room's entry, or the last target clicked);
    - **the fix:** whether a general rule would fix it (a change to the
      plan's §5 rules, which would be Jeff's) or a change to that one room
      (a room-class hook, or hand-written data for that room), with why.

    Jeff judges "surprising" and "too many" at the remote; the session
    records his words and the log's presses. The list goes in the WP's
    Result, and feeds CL-006 in the Classics project. "None" is a result,
    and is recorded as such.
17. **The PRs.**
    - **The fork PR** against `scooby-engine`, merged by hand after its
      `terraglyph-selftest` check passes.
    - **The `classics` PR(s):** D1's is #157; H15's, if made. They're merged by
      the Classics project's process.
18. **The records:**
    - the plan:
      - §11, packet 6 marked done;
      - §4.2 E (`handleRelease()`);
      - §6.3, with the measured doubled reports, the ring and the 80 ms;
      - §6.4, if a binding changed;
      - §6.8, with the TV backend's drag for Hotspot Assist off, and the
        KST finding;
      - §14.3, step 11 (H15);
      - Appendix B, with the new hooks and any departure;
      - the revision history;
    - the smart-TV guide, if the gesture stays a test-build limitation;
    - this WP's Result, with the surprise list;
    - EC-036 and the WORK_INDEX row.

### Out of scope

- **Storing and dropping the selection,** §4.4's table, occlusion and the
  activation re-check against a stored selection: packet 7
  ([§Boundaries](#boundaries)).
- **The option in the game's options dialog,** its tooltip and the
  detection entries' flag: packet 8.
- **A room class's own directions,** and the assists for the knobs, Brad's
  game and the vault's clock: packet 16 (H11, H24).
- **Held-direction repeats:** none in Phase 1 (H21).
- **A selection or mode marker:** none in Phase 1 (H14). The playthroughs
  note whether the modes were told apart, for packet 10's user tests.
- **The Raspberry Pi** and a raw SDL joystick's hat: packet 11.
- **CxxTest:** packet 15 (H23).
- **Gen 2 and 3:** no Magnet keymap or code path.
- **Any change to H1–H25 or to §5's rules.** If the code, the TV or the
  playthroughs show one is wrong, the packet records it and raises it to
  Jeff. The surprise list proposes fixes; it doesn't make them.

## Dependencies

- The fork, through `tools/New-ForkWorktree.ps1`, based on `scooby-engine`
  at the pre-flight's pin.
- Both titles' data, and the self-hosted runner for the fork PR's gate.
- The WSL Android build per the [smart-TV guide](../reference/scummvm-smart-tv.md),
  a test build of the TV app from item 1's route, and Windows `adb` to the
  TCL 65Q77K.
- Jeff at the TV with the stock remote, for items 14–16.

## Exit criteria

1. **Pre-flight.** It exists, with D1 decided and every point of item 1
   settled.
2. **The keymaps.** With the key on for a Gen 1 target, the Keymaps tab lists
   the three keymaps of item 2, and `JOY_A` and `JOY_CENTER` each appear in
   one. With it off or unset, and for a Gen 2 target, it lists WP-113's
   alone.
3. **The adapter** implements item 3, with no engine type, and its
   self-test check passes every case of item 12.
4. **The scripted passes** of item 12 pass on both titles, and the
   self-test has no new failure or warning. Every existing check matches
   the baseline at the pin.
5. **Activation.** A click from OK reaches `handleMouse(true, p)` with
   `_mouseDown` set, and its release, with `handleRelease(p)`, after at least
   one tick. No release is left pending after a room change, a movie or a
   pause.
6. **Windows.** Item 13's checks pass, or the 2 px finding is recorded and
   raised.
7. **The TV.** Item 14's checks pass on the TCL, with the measured doubled
   reports, ring presses and threshold recorded. The 80 ms and the ring
   window are set from them. A long OK never clicks, a short OK always
   does, and cursor mode is entered and left with the remote alone.
8. **H15.** The gesture stands down while Magnet mode is active, or the
   conflict is documented as a test-build limitation with the reason.
   Release builds are unchanged.
9. **Off is today.** With the key off or unset:
   - the self-test matches the baseline;
   - the Keymaps tab matches criterion 2;
   - on the TV, the remote behaves as WP-113 left it, with the backend's
     drag.
10. **The playthroughs.** Both titles are played through on the TCL, each
    sitting recorded as item 15 says, with every room not played in Magnet
    mode named with how it was passed.
11. **The surprise list** is in the Result, with item 16's fields for each
    entry, or "none" for a title.
12. **The PRs.** The fork PR is merged with its `terraglyph-selftest` check
    green, and the merge commit recorded. The `classics` PR(s) are merged,
    or their state is recorded.
13. **The records** of item 18 are updated, and the strict wiki build passes
    (`hugo --config ewiki/hugo.toml --minify --panicOnWarning`).

## Deliverables

- **Fork, `scooby-engine`:**
  - the adapter in `hotspot_magnet/`;
  - the keymaps in `metaengine.cpp`;
  - the glue, the cursor adapter and activation in TerraGlyph;
  - the `RoomClass` hooks and their rooms;
  - `pauseEngineIntern()`;
  - the verbs and the checks.

  The pre-flight fixes the names.
- **Fork, `classics`:** D1's backend change (#157), and H15's if made.
- **This repo:**
  - the pre-flight;
  - this WP, EC-036 and the WORK_INDEX row;
  - the plan sections of item 18;
  - the smart-TV guide, if needed.
- **Local only:** TV screencaps and logs that show the games' art.

## Notes

- **Hand-written** (plan §14.1). The plan's text and Appendix B are the
  specification, not code to paste.
- **Fork safety.** Work in a fork worktree, and never switch branches in the
  shared `C:\dev\scummvm` checkout.
- **Driving the TV from `adb`.**
  - Use D-pad key events (19–23), never `input tap` inside a running game.
  - Hold OK with `input keycombination -t <ms> 23 116`. The engine gets the
    release `<ms>` later, which is enough for its own hold timing. The
    backend's hold-to-drag (scummvm#120) instead times the hold from the
    release's event time, which this command sets to the press's, so to it
    every such hold is 0 ms. To check that path, inject the release with its
    real time, as scummvm#157's check did.
  - The engine's debug settings go in `scummvm.ini`'s `[scummvm]` section,
    and the log is read with `run-as`.
  - The app rewrites `scummvm.ini` on exit, so `am force-stop` before
    editing it.
  - `logcat`'s key lines show every key the app gets, the real remote's
    included.
- **The playthroughs are Jeff's.** The session prepares the build and the
  key, reads the logs, and records what Jeff says. It doesn't report a room
  as played unless the log or Jeff says so.
- **What packet 7 changes later.** With a stored selection, the playthrough's
  occlusion cases (a character walking over the cursor's target) behave
  differently. The surprise list notes any it hit.

## Result

**In progress, 2026-12-23.** The engine is merged, and its self-test gate passed. Items 13–16 wait for Jeff. Run sheet:
[EC-036](../execution-checklists/EC-036-hotspot-magnet-input.md).
Pre-flight:
[pre-flight-WP-162-2026-12-21.md](../reference/pre-flight-WP-162-2026-12-21.md).

### The engine

- **Fork PR:**
  [barefootbetters/scummvm#174](https://github.com/barefootbetters/scummvm/pull/174),
  on `scooby-engine` at the pin `3844cccfd7`. Its `terraglyph-selftest`
  check passed on the runner (9 min 32 s), and Jeff merged it as
  `48e068ebc2`.
- **Files added:**
  - `hotspot_magnet/input.{h,cpp}`, the adapter;
  - `hotspot_magnet/input_check.cpp`, its check;
  - `rooms/common/magnet_input.cpp`, the glue, the cursor adapter, the
    click and the verbs;
  - `rooms/common/magnet_input_check.cpp`, the scripted passes.
- **Files changed:**
  - `metaengine.{h,cpp}`: the keymaps and `isHotspotAssistOn()`;
  - `terraglyph.{h,cpp}` and `movies/movie.cpp`: the hooks and the resets;
  - `rooms/class.h` and the room headers of pre-flight F4.
- **Exit criteria 2–5, the scripted ones.** `Invoke-SelfTest.ps1` (seed 147,
  all three titles) against the pin's baseline passes. No title has a line
  removed or changed. *Showdown* adds 13,045 lines and *Phantom* 858, all
  from the two new checks; *Jinx* adds none, and none of the added lines is
  a warning.
  - The adapter: 17 cases, 101 steps, 0 failed. It fails with the debounce
    taken out (1 case) or the hold's "used" mark taken out (3 cases).
  - The scripted passes: 27 in *Showdown* and 29 in *Phantom*, 0 failed.
    - *Showdown*: the exit was Street 3's to the Saloon, the clickable a
      Town Center hotspot, and the corral's click with no target at 72,8.
    - *Phantom*: the exit was the Knights of the Snack Table's to the Dining
      Room, and the clickable one in the Room of Doors.
  - The keymaps: with the key unset, false, `maybe`, or true for *Jinx*, the
    tab lists WP-113's keymap alone. With it true for a Gen 1 game it lists
    three, and `JOY_A` and `JOY_CENTER` each appear in one.
- **The show-all display** (item 9). The slowest of 36 frames with the
  display on took 1 ms in each title. The provider's slowest list took 4 ms
  in *Showdown* and 2 ms in *Phantom*. Both are under a frame's budget, so
  `hotspotDirty()` is unchanged.
- **H15** (item 10, exit criterion 8). The gesture is a test-build
  limitation, and the [smart-TV guide](../reference/scummvm-smart-tv.md#controls-on-a-tv)
  says so. The test build reads the keys in Java before the engine sees them
  (`ScummVMActivity.dispatchKeyEvent()` → `TestFeatures.onKeyEvent()` →
  `AdvancedMode`), and the only engine-to-app call that names the game is
  `setCurrentGame(target)`. Standing the gesture down in Magnet mode would
  need a new JNI call, not one flag set through an existing path. Release
  builds have no gesture.

### Departures from the plan's text

- **Gen 1 is known by game id** (`showdown`, `phantomknight`). The detection
  table belongs to the detection plugin, which `initKeymaps()` can't reach.
  The key is read with `Common::parseBool`, since `ConfMan.getBool()` errors
  on a value that isn't a bool. A bad value reads as off.
- **`reset()` marks a held OK used** rather than clearing it. Its later end
  then clicks nothing, and a press held over a room change can't click in
  the next room.
- **A hold of 600 ms or more ends in a flip** even if no tick ran past the
  threshold first. A long OK never clicks.
- **The movie's own loop passes Magnet ENDs** to the adapter, since it takes
  the events while a movie plays. A resume from a pause calls
  `releaseAll()`, because the pause may have eaten the keys' ENDs.
- **No movie file in the self-test's data** (local or the runner's). So the
  check resets directly and logs `no movie file here, playMovie() not run`.
  The reset's call in `playMovie()` is the first line of the function.

### Not done yet

- **Item 13, the Windows run** (exit criterion 6): the arrows and keypad
  Enter in a scaled window, the 2 px against SDL's echo, and the Keymaps tab
  on and off. Jeff runs it, and the session reads the log.
- **Item 14, the TV checks** (exit criteria 7 and 9's TV part). They need a
  test build of `classics` with #174 merged in, built in WSL, and Jeff at
  the TCL.
- **Items 15–16, the playthroughs and the surprise list** (exit criteria 10
  and 11): Jeff's sittings.
- **Item 18's TV records:** the plan's §6.3 (the measured doubles, the ring
  and the 80 ms) and §6.8 (the drag with the key off, KST), and §11's
  packet 6 marked done.

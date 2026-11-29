---
layout: default
title: "WP-107: Hotspot Magnet TerraGlyph provider"
---

# WP-107: Hotspot Magnet TerraGlyph provider — targets, points and the per-room check (Gen 1)

**Status:** 📝 Drafted (2026-11-28).
**Phase:** 5 (polish and accessibility).
**Depends on:**
- [WP-106](WP-106-hotspot-magnet-core.md) ✅: the core's `navigate()`,
  `isGeometricConnected()` and `geometricChoice()`, which the per-room check
  calls;
- WP-089 ✅ and WP-091 ✅: the provider's design in the plan's
  [§4.3–4.6](../reference/hotspot-magnet-plan.md#43-interfaces) and
  [§5.5](../reference/hotspot-magnet-plan.md#55-initial-selection), and the
  checks in [§5.8](../reference/hotspot-magnet-plan.md#58-hotspot-reachability)
  and [§12.7](../reference/hotspot-magnet-plan.md#127-test-hooks);
- Jeff's decisions H1–H24 ✅.

**Unblocks:**
- packet 6, the input integration, which moves the cursor to and clicks the
  targets this packet lists;
- packet 7, the selection's lifetime;
- packet 16, the room assists, which builds on the room-class target hooks
  added here.

**Companion EC:** [EC-017](../execution-checklists/EC-017-hotspot-magnet-provider.md).
**Pre-flight:** required. The packet changes `engines/terraglyph/**`. The
pre-flight is written at the start of execution, as
`docs/reference/pre-flight-WP-107-<date>.md`.
**Targets generation(s):** Gen 1 (*Showdown*, *Phantom*).
**Estimated effort:** two to three days. The checks cover 122 rooms, and the
click audit covers 32 overrides.

---

## Goal

Write packet 5 of the
[plan's sequence](../reference/hotspot-magnet-plan.md#11-development-work-packets):
component A, TerraGlyph's hotspot provider. For the room the player is in,
it lists the eligible targets:
- each with an identity;
- each with an interaction point that hit-tests to it;
- no two sharing a point.

It also decides what `current` is for a press or an OK (plan §5.5: the hover
and cursor-at-point rules).

Two self-test checks come with it:
- **the listing hook** (§12.7), which lists every room's targets;
- **the per-room reachability check** (§5.8), which proves every target in
  every room of both titles is reachable, and names each room that needs the
  reading-order fallback.

Nothing in play moves or clicks yet; packet 6 does that. With or without
Hotspot Assist, a player sees no change.

## Background

- **What the provider must give** (plan §4.3–4.6, §5.5; H2, H3, H7, H12, H13,
  H17, H22):
  - **The list.** One `Graphics::HotspotInfo` per target. Each target's
    identity (`MagnetTarget`: room or room class, and an index) is kept in a
    second array beside it, and `HotspotInfo` is unchanged.
  - **The filter** (§4.6 rules 1–5):
    - the eligible kinds (exits, clickables, requires and inventory objects,
      toolbar sprites), plus targets the room class adds;
    - not hidden or detached;
    - with an item in hand, exits and clickables left out;
    - an empty list while a scene runs, input is blocked or the class is
      busy;
    - a point on screen.

    "Toolbar sprite" means a toolbar sprite with a click index, so the
    toolbar's hit-blocker sprites are left out (`inventory.cpp:241-246` at
    `55c8b6b32ae3`).
  - **The point** (§4.5, H3). The search box is the step's polygon box, or
    the union of the frame's cels; `getFrameRect()` gives only the first cel
    (`room.h:267-268`). The search tries the box's centre, then 4 px rings
    outward, and takes the first on-screen point that `hitTest()` resolves to
    the sprite. Points are cached per sprite and step, and every cached point
    is re-checked at each rebuild. The polygon box is private today, so the
    packet adds `Room::getHitBox(sprite)`.
  - **One target per interaction** (H22, §7.6):
    - A class target on a room sprite merges with that sprite.
    - Toolbar sprites that click the same index are one target, such as an
      item over its slot or the snack box's digits. So the open toolbar gives
      at most nine.
    - Two genuinely different interactions stay separately reachable.
    - Any other collision moves the later target's point to its next grid
      point. "Later" means later in the provider's list order: the room's
      sprites in draw order, then the class's targets in hook order, then the
      toolbar. The moved point still hit-tests to its own target, stays on
      screen and creates no new collision.
  - **`current`** (§5.5, H17). This is the provider's, as Appendix C notes.
    From the selection's identity (or none), the cursor and the point the
    cursor adapter last moved it to:
    - a selection whose point the cursor has left by more than 2 px drops;
    - with none, a target under the cursor counts as selected. That's a
      sprite by `hitTest()`, or a class target by `RoomClass::navTargetAt()`.

    It's one pure provider function. Packets 6 and 7 call it, and packet 7
    stores and drops the selection.
- **The room-class hooks** (H11, H13; Appendix B):
  - **Declared here:** only the three target hooks on `RoomClass`:
    `addNavTargets()`, `isNavTargetValid()` and `navTargetAt()`.
  - **`ButtonRoom`** adds its visible buttons (`getButtonCount()`,
    `getButtonSprite()`, `room_class.h:97-98`). That covers the main menu,
    level select, quit, Sign In's buttons and the clue book.
  - **Wizard's Rule** adds its six bottles, which are plain sprites (E45).
  - **Left for other packets:** a class's own directions, `navigate(dir)`,
    are packet 16's. The starting mode (`startMode()`, `keepsMode()`) and
    OK with no target (`clicksWithoutTarget()`, the corral) are packet 6's.
- **The click audit** (WP-091, EC-013's capture). At fork `55c8b6b32ae3`
  there are **32** `bool click(int sprite) override` declarations in **28**
  headers, `ButtonRoom`'s own included. WP-101 added the wizard's bedroom's.
  - **Why it matters:** each takes a click before the kind checks
    (`handleMouse()`, `terraglyph.cpp:362-363`). Any that act on sprites of
    a kind H7 leaves out need the hook, or those objects aren't targets.
  - **Why the listing hook can't find them:** its "unpointed sprites" report
    covers only sprites of an eligible kind.
  - **Expected cases:** §6.8 leaves three open as "cursor mode, or a hook":
    Sign In's player rows, the artifact jigsaw's places and Maria's pans.
  - **Not part of it:** rooms that read the pointer in `tick()` (Pie Noon,
    KST, the corral) are §6.8's, not the click audit's.
- **Drift since WP-091's pin `1539a7b59cf3`** that bears on the provider. The
  session that ported these rooms flagged it, and the pre-flight confirms it
  at its pin:
  - **WP-101** (fork #26): the wizard's bedroom takes a click on the wizard
    (to the Wizard's Rule room) and holds input while it gives the clue.
  - **WP-102** (#27): the library shelf is now a requires object.
  - **WP-103** (#29): the maze centre's exits go through `leaveBy()`, and
    taking the shears hides them and holds input.
  - **WP-105** (#30): no change in behavior. The button sound moved to
    `TerraglyphEngine::buttonSound()`.
- **The show-all display** (§6.5). The same list serves ScummVM's hotspot
  display through the `getHotspotPositions()` override. `hotspotDirty()`
  reports a change only after a room change, a step change, or a hide or
  show.
  - **Why the drawing waits for packet 6:** the display draws only while the
    show action has turned it on (`Engine::drawHotspots()` returns otherwise,
    `engine.cpp:792-794`; `showHotspots()` at `:751-752`), and that action
    comes with packet 6's keymaps. So the `drawHotspots()` call each frame
    moves there too.
  - **What this packet tests:** both overrides, directly.
- **The checks' environment.**
  - The self-test's script checks run with the `script` channel at level 3
    (`terraglyph.cpp:134-153` at `55c8b6b32ae3`).
  - `checkMenus()` already enters rooms through `showRoom()` there
    (`:623-624`).
  - The bare `Room` that `checkAllRooms()` builds has no room class, toolbar
    or inventory, so it can't serve (§12.7).
- **Fork tip while drafting:** `55c8b6b32ae3`. The pre-flight re-pins and
  recounts the overrides.
- **Supersession check (2026-11-28).** WORK_INDEX has no other provider
  packet, and plan §11 names this as packet 5. It takes WP-107 and EC-017
  after WP-106 and EC-016.

## Scope

### In scope

1. **The pre-flight.** It covers:
   - the fork pin, and a fork worktree (`tools/New-ForkWorktree.ps1`);
   - the file names, and the override recount;
   - how the checks enter rooms, wait out openings and open the toolbar
     (see "For the pre-flight" below);
   - the risks.
2. **`Room::getHitBox(sprite)`.** The current step's polygon box, offset by
   the sprite's position, or the union of the current frame's cels (E37).
3. **The point search and cache** (§4.5). Centre first, then 4 px rings: the
   first on-screen point that hit-tests to the sprite. Cached per sprite and
   step, and re-checked at every rebuild.
4. **The filter** (§4.6), exactly as written, with H7's kinds and the click
   gate.
5. **The three target hooks** on `RoomClass`: `addNavTargets()`,
   `isNavTargetValid()` and `navTargetAt()`. `ButtonRoom` and Wizard's Rule
   implement them, as does any room the audit names.
6. **The click audit.** Read every override at the pin, and give each one of
   these verdicts:
   - **Eligible kinds only:** nothing to add.
   - **Hook added:** the class now adds the sprites it acts on.
   - **A §6.8 cursor-mode room, recorded:** its objects aren't sprites to
     select, for example Sign In's rows, the jigsaw's places and Maria's pans.
     Each is recorded as a §6.8 row.
   - **Jeff decides:** neither rule settles it. The packet raises it rather
     than choosing.

   The override list and its verdicts go in the WP's §Result.
7. **One target per interaction** (H22), with its three rules and the
   collision rule as defined above.
8. **The provider's entry points:**
   - **From Appendix B:** `listTargets(targets, ids)`, and the
     `getHotspotPositions()` and `hotspotDirty()` overrides.
   - **Additions, recorded in Appendix B:** `targetAt(point)` (the hover
     lookup), and the `current` decision of §5.5 as one function: the
     selection's identity, the cursor and the last warp point give the
     index, or −1.
9. **The listing hook** (§12.7). A self-test check enters every room of both
   titles through `showRoom()`, after its opening, and logs every target
   with its identity, label and point.
   - **It fails if:**
     - a sprite target's point doesn't hit-test to its sprite;
     - a class target's `navTargetAt(point)` isn't its index;
     - a point is off screen;
     - two targets share a point;
     - the open toolbar gives more than one target per click index.
   - **It also lists:**
     - every eligible sprite that got no point;
     - every room whose list is empty at its start state, with the reason
       (a busy class, input held, or a redirect).
   - **Its asserts, room by room:**
     - `getHotspotPositions()` equals `listTargets()`;
     - `hotspotDirty()` is false on a second read with no change, and true
       after `showRoom()`, a step change, or a hide or show.
10. **The `current` decision's cases.** In the self-test:
    - a selection with the cursor at its point, and within 2 px;
    - the cursor moved more than 2 px away;
    - hover over a sprite target, and over a class target;
    - hover over nothing.
11. **The per-room reachability check** (§5.8), on the listing hook's
    output, with everything §5.8 lists:
    - **States:** each room as it starts, and with the toolbar open where
      `isToolbarHidden()` doesn't hide it, waiting until it's open.
    - **The graph:** the press graph from `navigate()`, and strong
      connectivity by a forward and a backward search. A failure fails the
      self-test.
    - **The geometric graph:** `isGeometricConnected()`, with each room that
      needs the fallback named, with its stranded targets.
    - **Order:** the graph from the reversed list matches edge for edge, by
      identity.
    - **No selection:** the smoke grid, edges included.
    - **The report:** on a pass, one line per room and state, with the
      target count and whether the fallback ran. On a failure:
      - the room and the state;
      - every target with its identity, label and point;
      - the unreached target and the presses tried.
12. **The self-test passes** on both titles, with no new warnings.
    - **The baseline:** a self-test run at the pin before any change.
    - **The comparison:** every existing check's result matches it.
13. **The fork PR** against `scooby-engine`, merged by hand after CI passes.
    It's reviewed by `tools/Check-ScummvmStyle.ps1` once that tool is on main
    (open PR #209).
14. **Records:**
    - the plan: §11 packet 5 marked done; §5.8 with the list of rooms that
      need the fallback; §6.8 with any new rows from the audit; Appendix B
      with the two additions and any other departure; a revision-history row;
    - this WP's §Result, with the audit and the room results;
    - EC-017;
    - the WORK_INDEX row;
    - the `dashboard.json` note.

### Out of scope

- **Moving the cursor, clicking, the keymaps and the input adapter.**
  Packet 6. That includes:
  - the show-all toggle and the `drawHotspots()` call;
  - the starting-mode hooks;
  - `clicksWithoutTarget()`.
- **Storing and dropping the selection** (§4.4), and the activation
  re-check. Packet 7 calls this packet's `current` decision.
- **The Hotspot Assist option.** Packet 8.
- **A room class's own directions** (`navigate(dir)`, H24). Packet 16.
- **Characters as targets** (H7: later).
- **States reached by play** and moving targets: the live tests (§12.2).
- **Any change to the rules** of §4.5, §4.6, §5.5 or §5.8. If the code or
  the rooms show a rule is wrong, the packet records it and raises it to
  Jeff. It doesn't decide in code.

## For the pre-flight

Points the pre-flight must settle, from the cold review of this draft:

- **Run state:**
  - Set `_checking`, or `showRoom()` saves the profile.
  - Build fresh room classes, since classes keep state across visits
    (`checkMenus()`'s pattern).
  - Reset the inventory, with nothing in hand.
  - Enter each room from one fixed room, as `checkMenus()` does with
    `showRoom(game)`, because some openings depend on the room the player
    came from.
- **Openings:**
  - Skip them rather than tick through, with a tick cap (§12.7).
  - Handle rooms that redirect at once: the title, Big Head, the credits,
    the chases.
  - Wizard's Rule's clock is the song's position, and the room leaves when
    the song ends. The check needs a way to hold it.
- **The toolbar.** `Inventory::clickToolbar()` is private
  (`inventory.h:174`, `:211`). Use `checkAllInventory()`'s pattern instead:
  a click on `getVanSprite()`, then run until the toolbar is open.
- **Runtime.** A press graph costs O(16n³) through `navigate()`. Time both
  checks over 122 rooms in two states.

## Exit criteria

1. **Pre-flight.** It exists and settles every point above.
2. **`getHitBox()`, the point search and cache, and the filter** implement
   §4.5 and §4.6 as written.
3. **The hooks.** The three target hooks are on `RoomClass`, and `ButtonRoom`
   and Wizard's Rule implement them. The listing shows the menu rooms'
   buttons and Wizard's Rule's six bottles as targets.
4. **The click audit is complete.** Every override at the pin is listed with
   its verdict, every "hook added" has its hook, and every "Jeff decides" is
   decided.
5. **One target per interaction.** In every room, the listing hook finds no
   shared point, no failed hit test, no point off screen, and at most one
   target per toolbar click index.
6. **Unpointed sprites and empty lists.** None, or each is listed with its
   reason and Jeff's decision on it.
7. **The `current` decision's cases pass**, and the
   `getHotspotPositions()` and `hotspotDirty()` asserts pass.
8. **The per-room check passes in every room of both titles**, as started and
   with the toolbar open where it can open. The log names each room that
   needs the reading-order fallback, and no failing or empty room is accepted
   silently (H20, §7.6).
9. **The self-test passes on both titles** with no new warnings, and every
   existing check matches the pre-change baseline.
10. **No change in play.** No cursor moves, nothing new draws, and no input
    path changes.
11. **The fork PR** is merged against `scooby-engine`, and the merge commit
    is recorded.
12. **The records** are updated, including §5.8's fallback rooms and any
    §6.8 rows. The strict wiki build passes.

## Deliverables

- **Fork:**
  - the provider in `terraglyph.{h,cpp}` or a new `magnet_provider.cpp`;
  - `Room::getHitBox()`;
  - the `RoomClass` hooks, with `ButtonRoom`, Wizard's Rule and any room the
    audit names;
  - the two checks;
  - the `module.mk` lines.

  The pre-flight fixes the names.
- **This repo:**
  - the pre-flight;
  - this WP, EC-017 and the WORK_INDEX row;
  - the plan's §11, §5.8, §6.8, Appendix B and revision history;
  - `dashboard.json`.

## Notes

- **Hand-written** (plan §14.1). The plan's text is the specification.
- **The audit is the long pole.** Record each verdict as it's made, so a
  stopped session loses nothing.
- **A room that fails** reachability or the listing is a finding, not
  something to hide. Record it, fix the provider if the rules say how, and
  ask Jeff if they don't.
- **Fork safety.** Work in a fork worktree, and never switch branches in the
  shared `C:\dev\scummvm` checkout. `New-ForkWorktree.ps1` still prints
  `--enable-engine=scooby`; use `terraglyph` (the fix is in open PR #211).

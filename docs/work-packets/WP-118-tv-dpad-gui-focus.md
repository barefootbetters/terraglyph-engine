---
layout: default
title: "WP-118: TV remote D-pad focus in the launcher and menus"
---

# WP-118: TV remote D-pad focus in the launcher and menus

**Status:** 📝 Drafted (2026-11-29). Decisions D1–D6 answered by Jeff on
2026-11-29, all as recommended ([§Decisions](#decisions-for-jeff),
[DECISIONS.md](../ai/DECISIONS.md#2026-11-29--wp-118-decisions-tv-remote-d-pad-focus));
ready for pre-flight.
**Phase:** 5 (polish & distribution).
**Depends on:**
- [WP-104](WP-104-tv-reskin-theme-branding.md) (🚧): the TV theme the focus
  state is drawn in, and D7's list-view default this packet may reverse;
- [WP-113](WP-113-tv-dpad-game-keymap.md) ✅: the game keymap that gives the
  D-pad to the game. This packet must not change it.

**Unblocks:** WP-104 exit criterion 10 (the remote's arrows), the grid as the
TV default again (D7), and a remote-only first run.
**Companion EC:** [EC-018](../execution-checklists/EC-018-tv-dpad-gui-focus.md).
**Pre-flight:** required. The packet changes the fork's shared GUI code
(`gui/**`) and the Android backend's default bindings, outside
`engines/terraglyph/`.
**Targets generation(s):** none. The GUI is engine-independent; no Gen 1–3
claim is made.
**Estimated effort:** three to five days, most of it the focus traversal and
the device checks.

---

## Goal

In ScummVM's own screens on the TV (the launcher, its dialogs and the in-game
menu), the remote's D-pad moves a visible focus from control to control, OK
activates the focused control, and BACK closes the dialog, instead of the
D-pad driving the on-screen pointer. Something is focused whenever a dialog
opens. The launcher's grid view works the same way, so it can be the TV
default again.

## Background

- **Jeff at 3 m, 2026-11-28** (WP-104 §Result): "arrows move the pointer, not
  the highlight". It holds in the list view as well as the grid, so D7's
  premise, that the list view gives the remote arrow navigation, doesn't hold
  on the TV.
- **Why.** The Android backend binds the D-pad's joystick buttons (`JOY_UP`…
  `JOY_RIGHT`, which is what the TCL's remote sends, WP-113 §Diagnosis) to the
  Global keymap's Virtual Mouse (`VMOUSEUP`…), and it replaces the GUI
  keymap's own `JOY_*` defaults for Up, Down, Left and Right with the keyboard
  arrows only (`backends/platform/android/android.cpp`, in
  `getKeymapperDefaultBindings()`, at `scooby-engine` `0c4c18ec59`). The
  comment there says why, and names this packet's work as the condition for
  undoing it:
  > TODO If/when full key-based (ie. non-mouse) navigation of the ScummVM GUI
  > is implemented, we can revert back to the core behavior of DPAD being
  > mapped to "up", "down", "left", "right" directions.
- **What the GUI has today** (fork `0c4c18ec59`, which includes upstream to
  2026-11-21):
  - A focused widget per dialog (`Dialog::_focusedWidget`), given only to
    widgets whose `wantsFocus()` is true: the edit field, the list (and
    grouped list), the console and About's scroller. Buttons, checkboxes,
    radio buttons, sliders, pop-ups and tabs never take focus.
  - The list moves its selection on the arrow keys when focused, and the
    launcher's Tab switches the focus between the list (or grid) and the
    search field.
  - No widget is drawn as focused. The theme has the states disabled,
    enabled, highlight (hover) and pressed, and no focus state.
  - Upstream's recent focus work, already in the fork: focus changes are
    spoken for text-to-speech (`bc9a62f95f`, `d9c03aec2f`), the dialog-open
    focus chain (`9b21baacd4`), list arrow keys scroll to the selection
    (`2cf0713e29`, `0a5743bbc9`). Upstream's `fa8126a019` (2026-11-22, "GUI:
    Make GridWidget accept focus") isn't in the fork yet.
- **The grid's keyboard pop-up** (WP-104 §Notes): in the grid view the search
  field takes the focus on launch, which opens the touch keyboard on the TV.
- **Hotspot Magnet is a different layer.** It moves a selection between a
  game's hotspots, in games only, and its code lives in `engines/` (plan
  H1, H4). Its directional rules (plan §5, after Android's `FocusFinder`)
  are a good model for moving between GUI controls, but `gui/` can't call
  into `engines/` (D3).

## Scope

### In scope

1. **Focus traversal in `GUI::Dialog`.** Up, Down, Left and Right move the
   focus to the nearest focusable widget in that direction, chosen by
   on-screen geometry (D3). Focusable: buttons (and drop-down and picture
   buttons), checkboxes, radio buttons, sliders, pop-ups, tabs, the list,
   the grid, edit fields. A focused widget that uses the arrow itself (the
   list moving its selection, a slider changing its value, a tab row moving
   between tabs) keeps it, and passes the press on at its edge (the list's
   last row, the slider's end).
2. **Activation.** OK (`JOY_CENTER`, `JOY_A`, Enter) activates the focused
   widget as a click would: presses a button, toggles a checkbox, opens a
   pop-up or starts the selected game. BACK closes the dialog, as today.
3. **Initial focus.** Every dialog opens with a control focused: the launcher
   on the game list's selection (or its first game), other dialogs on their
   first focusable widget or a default the dialog names. In the grid, the
   search field is not the initial focus (the touch-keyboard pop-up).
4. **The focus is visible.** The focused widget draws in a focus state (D4),
   in both the stock themes and the TV theme, readable at 3 m. Scroll
   containers (the options tabs) scroll to keep the focus in view.
5. **The grid.** The grid takes focus (upstream `fa8126a019` brought in),
   and the arrows move its selection by cell, scrolling as needed; OK starts
   the game.
6. **The bindings.** In the GUI keymap, the D-pad (`JOY_UP`…`JOY_RIGHT`, and
   `JOY_HAT_*` for game controllers) maps to Up, Down, Left and Right, which
   wins over the Global Virtual Mouse in GUI context. Where this applies is
   D2. The left stick keeps the Virtual Mouse, and every binding stays
   remappable in Global Options → Keymaps.
7. **The screens checked on the TCL 65Q77K with the stock remote:** the
   launcher (list and grid, the buttons, search), Global Options (each tab),
   Game Options, About, the file browser (Add Game), message boxes (the
   testing warning), the in-game menu, save and load. Jeff checks at 3 m.

### Out of scope

- **Hotspot Magnet** and anything in a game's own screens: WP-106, WP-107
  and packet 6 of the plan. WP-113's game keymap stays as is.
- **Guided import and the empty-library welcome:** new flows (WP-104 §Out of
  scope).
- **A simplified options set** for families: its own packet.
- **Theme work beyond the focus state:** WP-104's theme carries everything
  else.
- **Sending the change upstream:** D6 decides whether to offer it; this
  packet doesn't open an upstream PR.
- **Windows and Raspberry Pi** default bindings: unchanged, though the
  traversal itself works with a keyboard's arrows on every platform.

## Decisions for Jeff

Jeff, 2026-11-29: "Yes, all six". Every recommendation below is the decision.

| # | Question | Options | Recommendation (approved) |
|---|---|---|---|
| D1 | How far the traversal reaches | (a) generic, in `GUI::Dialog`, for every dialog; (b) the launcher only, first | **(a).** A launcher-only version leaves the remote stuck the moment any dialog opens (Add Game, Options, a message box), which is the problem Jeff hit. |
| D2 | Where the D-pad goes to focus | (a) every Android build; (b) TV builds only (a leanback device, or the TV app's packaged defaults); (c) a setting, default on for TV | **(b).** Phones and tablets keep today's pointer behaviour, and the TV app turns focus on with the `tvapp.ini` defaults WP-104 already reads. |
| D3 | The direction rule | (a) the Hotspot Magnet core's rules, rewritten in `gui/` (beam, then score, integer tie-break); (b) a simpler nearest-centre rule; (c) move WP-106's `navigate()` to `common/` and share it | **(a).** Same behaviour players learn in games, no dependency between `gui/` and `engines/`. (c) waits for WP-106 to exist and for maintainer feedback (plan H4). |
| D4 | The focus state's look | (a) reuse the highlight (hover) state; (b) a new focus state with its own theme draw steps | **(a) first.** No theme-format change, and WP-104's theme already makes the highlight readable. (b) if Jeff's 3 m check can't tell focus from hover. |
| D5 | The grid as TV default again (D7) | (a) in this packet, after Jeff's 3 m check passes in the grid; (b) a later change | **(a).** D7 made the list a stopgap until D-pad navigation works; this packet is that condition. |
| D6 | Upstream | (a) write it upstream-ready and offer it to the ScummVM team after it ships here; (b) keep it fork-only | **(a).** The Android comment above asks for exactly this. Upstream's `AI-GUIDELINES.md` (recorded at WP-010) governs any submission, so Jeff decides how it's sent. |

## Dependencies

- The fork's `scooby-engine` branch at or after `0c4c18ec59`, and upstream
  `fa8126a019` to bring in.
- The WSL Android build with FreeType (`/opt/build/ft-v7a`) and the private
  identity, as WP-104 built it; the TCL 65Q77K on Windows `adb`, pinned with
  `-s`; the stock remote, and a game controller for `JOY_HAT_*`.
- MSYS2 UCRT64 for the Windows build (keyboard arrows, mouse regression).

## Execution

1. Fork worktree with `tools/New-ForkWorktree.ps1`; cherry-pick upstream
   `fa8126a019`.
2. The traversal and activation in `GUI::Dialog` and the widgets (scope 1–3),
   then the focus state (scope 4) and the grid (scope 5).
3. The Android bindings (scope 6), as D2 decides.
4. Windows build: keyboard arrows move the focus in every scope-7 screen, the
   mouse behaves as before.
5. TV build, versionCode above the TV's, `adb install -r` (never uninstall or
   clear data); scope 7 on the TCL with screencaps, then Jeff at 3 m.
6. D5, if (a): the TV default back to the grid, Jeff's check in the grid.
7. Fork PR into `scooby-engine`; docs close (this WP, WORK_INDEX, WP-104
   criterion 10, D7's note in `DECISIONS.md`).

## Exit criteria

1. [ ] On the TCL with the stock remote, in the launcher's list view, the
   D-pad moves a visible focus between the game list and every button, and
   the list's selection with Up and Down; OK starts the selected game
   (screencaps).
2. [ ] Same in the grid view, by cell; the touch keyboard doesn't open on
   launch (screencaps).
3. [ ] Every scope-7 dialog opens with a control focused, and every control
   in it can be reached and activated with the D-pad and OK alone; BACK
   closes it (screencaps per dialog).
4. [ ] Jeff at 3 m with the remote: the focus is visible and the launcher,
   Global Options, Add Game and the in-game menu are usable without the
   pointer (quoted).
5. [ ] In a game, the D-pad still does what WP-113 made it do (moves the
   game's cursor at Showdown's Sign In), and the left stick of a controller
   still moves the pointer in the GUI.
6. [ ] On Windows, the keyboard's arrows move the focus in the same dialogs,
   and mouse use is unchanged.
7. [ ] The change builds under GCC (Windows) and clang (Android) with no new
   warnings in `gui/` or `backends/platform/android/`.
8. [ ] D5's outcome applied (D1–D6 answered 2026-11-29, all as recommended).
9. [ ] WP-104 criterion 10 updated with this packet's result.

## Deliverables

- Fork commits on `wp-118-tv-dpad-gui-focus`, ScummVM-style prefixes (`GUI:`,
  `ANDROID:`), one concern each, brand-free; fork PR into `scooby-engine`.
- This WP's §Result, EC-018, the WORK_INDEX row, WP-104 criterion 10.
- Captures stay local where they show the app's name or id.

## Notes

- **WP-104 named this packet** as the follow-up for "grid keys, button focus,
  focus state, something-focused-at-launch" (§Out of scope) and as the
  condition that brings the grid back (D7, `docs/ai/DECISIONS.md`).
- **Text-to-speech.** Upstream already speaks the widget that gains the focus
  (`bc9a62f95f`), so the traversal should give spoken feedback for free;
  worth a check on Windows, where TTS is available.
- **The touch keyboard.** Any edit field that takes the focus may open it on
  Android; scope 3 keeps it from happening on launch, and an edit field
  should open the keyboard only on OK.

---
layout: default
title: "EC-018: TV remote D-pad focus in the launcher and menus run sheet"
---

# EC-018: TV remote D-pad focus in the launcher and menus — run sheet

**Paired WP:** [WP-118](../work-packets/WP-118-tv-dpad-gui-focus.md)
**Purpose:** Run WP-118 in a fixed order, recording each step's outcome as
it's done.
**Status:** not started.

---

## Pre-flight

- [ ] WP-118 is 📝 Drafted on `main` (D1–D6 answered 2026-11-29), and
      nobody else holds it: no open PR, branch or worktree names it.
- [ ] Write `docs/reference/pre-flight-WP-118-<date>.md`:
  - the fork pin, and whether upstream `fa8126a019` is still needed;
  - the files to change in `gui/` and `backends/platform/android/`;
  - D2's switch (how a TV build turns focus on);
  - the risks: widgets that eat arrow keys, scroll containers, pop-ups,
    the touch keyboard, WP-113's game keymap.
- [ ] Create a fork worktree with `tools/New-ForkWorktree.ps1`. Never switch
      branches in `C:\dev\scummvm`.
- [ ] Record the TV's current versionCode; the new build goes above it.

## Step 1 — Grid focus from upstream (time-box: 0:30)

- [ ] Cherry-pick `fa8126a019` ("GUI: Make GridWidget accept focus"), or
      note that the fork already has it.

**Outcome:**

## Step 2 — Traversal and activation (time-box: 6:00)

- [ ] Which widgets can take the focus (WP-118 scope 1), without changing
      what a mouse click focuses.
- [ ] The direction rule, as D3 decides, over the dialog's visible focusable
      widgets, including those inside containers and tabs.
- [ ] Widgets that use an arrow themselves keep it, and hand it on at their
      edge (list, grid, slider, tabs, pop-up).
- [ ] OK activates the focused widget; an edit field opens the keyboard only
      on OK.
- [ ] The initial focus for every dialog (scope 3); in the launcher, the
      list's or grid's selection, never the search field.

**Outcome:**

## Step 3 — The focus state (time-box: 2:00)

- [ ] The focused widget draws as D4 decides, in the stock themes and the
      TV theme.
- [ ] Scroll containers scroll the focus into view.

**Outcome:**

## Step 4 — Android bindings (time-box: 1:00)

- [ ] The GUI keymap's Up, Down, Left and Right on the D-pad (and
      `JOY_HAT_*`) where D2 says; the left stick keeps the Virtual Mouse.
- [ ] The bindings show in Global Options → Keymaps and can be remapped.

**Outcome:**

## Step 5 — Windows check (time-box: 1:30)

- [ ] GCC build, no new warnings in `gui/`.
- [ ] Keyboard arrows move the focus in every WP-118 scope-7 dialog; the
      mouse is unchanged; text-to-speech names the focused widget.

**Outcome:**

## Step 6 — TV check (time-box: 3:00)

- [ ] clang build with FreeType and the private identity, no new warnings
      in `gui/` or `backends/platform/android/`; `adb install -r` only.
- [ ] Scope 7 on the TCL with screencaps, one per dialog: the focus is shown
      on open, every control is reachable, OK activates, BACK closes.
      WP-118 criteria 1–3.
- [ ] In Showdown, the D-pad still moves the game's cursor at Sign In.
      Criterion 5.
- [ ] Jeff at 3 m with the remote, quoted. Criterion 4.
- [ ] D5: if (a), the TV default goes back to the grid, and Jeff checks the
      grid.

**Outcome:**

## Step 7 — Close (time-box: 1:00)

- [ ] Fork PR into `scooby-engine`, ScummVM-style commits, brand-free (grep
      every staged diff for the app's name and id).
- [ ] WP-118 §Result, this EC, the WORK_INDEX row, WP-104 criterion 10,
      and D7's note in `docs/ai/DECISIONS.md` if D5 is (a).

**Outcome:**

## Definition of done

- Every step's outcome recorded, WP-118's exit criteria met, its status
  updated.

## Out-of-scope captures

-

---
layout: default
title: "EC-029: WP-155 Jinx Sign In scene run sheet"
---

# EC-029: WP-155 *Jinx*'s Sign In scene and the players — run sheet

**Paired WP:** [WP-155](../work-packets/WP-155-jinx-signin.md)
**Purpose:** Run WP-155 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not run.

Decisions D1 and D2 are the WP's, not this sheet's. Where a step depends on
one, it names it.

---

## Pre-flight

- [x] WP-155 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1 and D2 decided by Jeff, recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md) (2026-12-12).
- [x] Pre-flight run, verdict READY once WP-154's fork PR is merged
      ([pre-flight-WP-155-2026-12-12](../reference/pre-flight-WP-155-2026-12-12.md)).
      It records:
  - the hashes of `Scooby.exe`, `Mummy.mms`, `Mummy.MMP` and `Mummy.MMA`;
  - the text layout (F1);
  - the `.sav` layout (F2);
  - the list (F3) and the keys (F4);
  - the idle timer (F5) and the random draw (F6);
  - the two damaged copies, byte by byte, both past byte 5,000 (F7);
  - the self-test's save folder (F8).
- [ ] Fork [barefootbetters/scummvm#139](https://github.com/barefootbetters/scummvm/pull/139)
      (WP-154) reads `MERGED`.
- [ ] At least 1 GB free on C:.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds #139's merge, and the four files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 1:15)

- [ ] `SignInScene`, `CharacterToLetterMap`, `Letter`, `TextDisplay` and
      `SelectableTextDisplay` in `mmfw-scripts.md`, each field with its
      address. The scene's buttons, keys (F4), list (F3), prompts (F5) and
      exits, the text layout (F1) and the `.sav` layout (F2). Hex from
      *Jinx* and Activity Challenge.
- [ ] `Get-MmfwScript.ps1` shows the five types with `-Name`, and checks
      both titles' objects: references land and name the right type, every
      mapped letter has a button and a picture in each font, every row's
      highlight decodes. 0 faults.
- [ ] The probe shown to fail on both of F7's damaged copies.

**Outcome:** _not run_

## Step 2 — Text and players (time-box: 2:00)

- [ ] `mmfw_text`: a `Letter` font and a `TextDisplay` drawn as F1 says. A
      letter the font lacks is skipped; a font that fails its check is
      warned of, naming it.
- [ ] Gen 2 players per D1: a save whose description is the name, holding
      F2's layout behind the engine's header. Listed by name, ignoring
      case (F3); made; loaded; deleted. Gen 1's save body unchanged.
- [ ] The Quit scene's save step saves the signed-in player.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** _not run_

## Step 3 — The Sign In scene (time-box: 3:00)

- [ ] Scene 5 in `runGen2()`: the background, the 42 buttons, the typed
      name, the four rows with their arrows and yellow bar, the click, the
      opening line, and the first Sign In's music.
- [ ] Typing by button and by key (F4): at most 10 letters, no leading or
      double space, backspace. Delete removes the selected player.
- [ ] The list (F3): up and down with scrolling and hiding arrows, one
      click selects, two play, the hover font.
- [ ] Play: a saved player loads, a new name makes a player, no name plays
      the name prompt. After Play's line, per D2: a warning naming scene 3
      or the player's slot 2, and the menu, signed in. The volumes stay
      ScummVM's (WP-154 D1).
- [ ] Quit: its line, then scene 4.
- [ ] The idle prompts (F5), drawn from the engine's random source (F6).
- [ ] `Invoke-SelfTest.ps1` gives each title an empty `savepath` (F8). The
      local gate with it shows Gen 1 unchanged.
- [ ] At `resource` level 3, the lines for the five types equal the
      probe's.
- [ ] The scripted pass at `graphics` level 3, as WP-155 §Scope 6 lists,
      ending at scene 4 with its player deleted. Shown to fail with two
      letters' IDs swapped.
- [ ] F7's two copies: each warns naming the object, and the scene opens
      without the letter or the row and doesn't crash.
- [ ] WP-152's to WP-154's lines unchanged.
- [ ] `mms_info` shows the five types. Run at Jeff's launch, since the
      console needs a window.
- [ ] Jeff at a normal launch (WP criterion 6), settling the hover font and
      Enter (F1, F4).
- [ ] The direct-file-API grep finds nothing.

**Outcome:** _not run_

## Step 4 — The PRs (time-box: 0:45)

- [ ] First docs PR: `Invoke-SelfTest.ps1`'s `savepath`, the format page
      and the probe. Jeff merges it **before** the fork PR's check runs
      (F8).
- [ ] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named. *Jinx*'s run time recorded.
- [ ] Fork PR opened.
- [ ] Its `terraglyph-selftest` check is green, with *Jinx* only gaining
      lines. If a baseline line changed anyway, Jeff accepted it with an
      accept run. The self-hosted runner must be online.
- [ ] Jeff merged it.
- [ ] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** _not run_

## Definition of done

- Every step's outcome is recorded above.
- WP-155's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-155 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- _none yet_

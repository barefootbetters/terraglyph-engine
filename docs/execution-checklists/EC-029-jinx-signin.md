---
layout: default
title: "EC-029: WP-155 Jinx Sign In scene run sheet"
---

# EC-029: WP-155 *Jinx*'s Sign In scene and the players — run sheet

**Paired WP:** [WP-155](../work-packets/WP-155-jinx-signin.md)
**Purpose:** Run WP-155 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** done 2026-12-13: every step run; WP-155 ✅.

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
- [x] Fork [barefootbetters/scummvm#139](https://github.com/barefootbetters/scummvm/pull/139)
      (WP-154) reads `MERGED`.
- [x] At least 1 GB free on C:.
- [x] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs worktree,
      both pushed as the claim. `C:\dev\scummvm` is untouched. The fork's
      tip holds #139's merge, and the four files' hashes match the
      pre-flight's.

## Step 1 — The format and the probe (time-box: 1:15)

- [x] `SignInScene`, `CharacterToLetterMap`, `Letter`, `TextDisplay` and
      `SelectableTextDisplay` in `mmfw-scripts.md`, each field with its
      address. The scene's buttons, keys (F4), list (F3), prompts (F5) and
      exits, the text layout (F1) and the `.sav` layout (F2). Hex from
      *Jinx* and Activity Challenge.
- [x] `Get-MmfwScript.ps1` shows the five types with `-Name`, and checks
      both titles' objects: references land and name the right type, every
      mapped letter has a button and a picture in each font, every row's
      highlight decodes. 0 faults.
- [x] The probe shown to fail on both of F7's damaged copies.

**Outcome:** done. The five types are on the format page with their
addresses, from *Jinx*'s and Activity Challenge's hex. The probe finds 6
of 6 Sign In objects in each, 0 faults on all three titles, and writes
`<archive>.signin.csv`. bad-font fails ("theSignInScrollFont: record 0 at
4: resource 0x0000082B is member 2091 of Mummy.MMP, which has 2091") and
bad-row fails ("reference -1494 is object 1494, a ThreeStateButton, not a
Letter"), exit 1 each. Merged in docs #435.

## Step 2 — Text and players (time-box: 2:00)

- [x] `mmfw_text`: a `Letter` font and a `TextDisplay` drawn as F1 says. A
      letter the font lacks is skipped; a font that fails its check is
      warned of, naming it.
- [x] Gen 2 players per D1: a save whose description is the name, holding
      F2's layout behind the engine's header. Listed by name, ignoring
      case (F3); made; loaded; deleted. Gen 1's save body unchanged.
- [x] The Quit scene's save step saves the signed-in player.
- [x] TerraGlyph-only build: 0 errors, 0 warnings.

**Outcome:** done. `mmfw_text.{h,cpp}` draws letters left to right by
width and skips a missing one; a font that fails its check is warned of
once, naming it. Players are ScummVM saves named after them, holding F2's
layout behind the engine's header; listed by name ignoring case, made,
loaded and deleted; Gen 1's body unchanged. The Quit scene's Yes saves the
signed-in player (Jeff's launch: `player j saved in slot 1`). Build: 0
errors, 0 warnings.

## Step 3 — The Sign In scene (time-box: 3:00)

- [x] Scene 5 in `runGen2()`: the background, the 42 buttons, the typed
      name, the four rows with their arrows and yellow bar, the click, the
      opening line, and the first Sign In's music.
- [x] Typing by button and by key (F4): at most 10 letters, no leading or
      double space, backspace. Delete removes the selected player.
- [x] The list (F3): up and down with scrolling and hiding arrows, one
      click selects, two play, the hover font.
- [x] Play: a saved player loads, a new name makes a player, no name plays
      the name prompt. After Play's line, per D2: a warning naming scene 3
      or the player's slot 2, and the menu, signed in. The volumes stay
      ScummVM's (WP-154 D1).
- [x] Quit: its line, then scene 4.
- [x] The idle prompts (F5), drawn from the engine's random source (F6).
- [x] `Invoke-SelfTest.ps1` gives *Jinx* an empty `savepath` (F8, narrowed:
      every title's changed 24 of Showdown's lines). The local gate with it
      shows Gen 1 unchanged.
- [x] At `resource` level 3, the lines for the five types equal the
      probe's.
- [x] The scripted pass at `graphics` level 3, as WP-155 §Scope 6 lists,
      ending at scene 4 with its player deleted. Shown to fail with two
      letters' IDs swapped.
- [x] F7's two copies: each warns naming the object, and the scene opens
      without the letter or the row and doesn't crash.
- [x] WP-152's to WP-154's lines unchanged.
- [ ] `mms_info` shows the five types. Run at Jeff's launch, since the
      console needs a window. **Not run:** the console wasn't opened.
- [x] Jeff at a normal launch (WP criterion 6), settling the hover font and
      Enter (F1, F4). Delete and Enter weren't tried at a launch; the
      scripted pass covers both. Jeff didn't remark on the hover font, so
      it and Enter stay Inferred.
- [x] The direct-file-API grep finds nothing.

**Outcome:** done. The pass: `sign in scene: closed, 0 saved players; 72
events, 0 failed`, twice, identical but for the build stamp; with `b` and
`c` swapped it logs `2 failed`. The 6 `sign in` lines equal the probe's
CSV. bad-font and bad-row each warn naming the object and run to `self-test
done`. WP-152's to WP-154's lines are unchanged: every line of the
`a07ca78` baseline is kept, and all 81 of #139's added lines. The local
gate with *Jinx*-only `savepath` showed Gen 1 unchanged; with a `savepath`
for every title, Showdown changed 24 lines (WP-155 §Result), so F8 was
narrowed to *Jinx*. Jeff's launches covered criterion 6 but Delete and
Enter, which the pass covers; the hover font and Enter stay Inferred, and
`mms_info` wasn't run. The grep finds nothing.

## Step 4 — The PRs (time-box: 0:45)

- [x] First docs PR: `Invoke-SelfTest.ps1`'s `savepath`, the format page
      and the probe. Jeff merges it **before** the fork PR's check runs
      (F8).
- [x] `tools/Invoke-SelfTest.ps1` run locally on the build, with
      `-GameRoot C:\terraglyph-ci\games`: Gen 1 passes unchanged, and every
      *Jinx* line that changed is named. *Jinx*'s run time recorded.
- [x] Fork PR opened.
- [x] Its `terraglyph-selftest` check is green, with *Jinx* only gaining
      lines. If a baseline line changed anyway, Jeff accepted it with an
      accept run. The self-hosted runner must be online.
- [x] Jeff merged it.
- [x] Closing docs PR: the Integration and self-test pages, the WP's
      Result, WORK_INDEX and this sheet. Jeff merged it.

**Outcome:** done. Docs #435 merged before the fork's check ran. The local
gate passed: Showdown 67 s and Phantom 68 s unchanged, *Jinx* 18 s, only
gaining lines. Fork #140's `terraglyph-selftest` passed (run 49079449461):
*Jinx* 0 changed, 3,557 added, no accept run needed. Jeff merged #140.
This closing PR carries the pages, the Result, WORK_INDEX and this sheet.

## Definition of done

- Every step's outcome is recorded above.
- WP-155's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-155 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

- Make Gen 1's self-test hermetic: an empty save folder for every title,
  with Gen 1's baselines accepted again.

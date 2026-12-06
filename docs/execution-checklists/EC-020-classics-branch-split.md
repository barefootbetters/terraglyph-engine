---
layout: default
title: "EC-020: WP-144 Phase C, split the fork's branches run sheet"
---

# EC-020: WP-144 Phase C, split the fork's branches — run sheet

**Paired WP:** [WP-144](../work-packets/WP-144-classics-split.md), Phase C
only.
**Purpose:** Run Phase C in a fixed order, recording each step's outcome as
it's done. This is the step that can lose work, so every step that writes to
the fork has a check that reads it back.
**Status:** done 2026-12-05 (started the same day).

The method is the one Jeff signed off with Phase B: the engine-only
`scooby-engine` is the base's tree plus `engines/terraglyph/`, reached by
restoring the 61 non-engine files to `2982fe324b` in one commit, not by 35
reverts ([§Result](../work-packets/WP-144-classics-split.md#result), the
[classification](../work-packets/WP-144-phase-b-classification.md#notes-for-phase-c)).
The app's branch is `classics` (WP-144 Decision 2). Phase C's exit is met by
the builds this sheet records, not fork CI (Decision 5), and the
upstream-candidate branches are cut after Phase D, not here (Decision 6).

**Fixed values** (from Phase B, re-checked at the
[pre-flight](../reference/pre-flight-WP-144-phase-c-2026-12-05.md)):

| Name | Value |
|---|---|
| Pre-split tip `T` | `1dfbfb7375` (`origin/scooby-engine`, the fork #80 merge) |
| Base `B` | `2982fe324b`, `git merge-base T upstream/master` |
| Tag | `pre-classics-split-2026-12`, on `T` |
| Non-engine files | 61: 48 modified, 13 added by the fork (the classification's per-file table) |

---

## Pre-flight

- [ ] The [pre-flight](../reference/pre-flight-WP-144-phase-c-2026-12-05.md)
      verdict is READY and this sheet is on `main`.
- [ ] Re-run Phase A's inventory (Phase A, "Left before Phase C" item 7):
  - `gh pr list -R barefootbetters/scummvm --state open`: nothing against
    `scooby-engine` except Mony's #12, which carries across;
  - no app session working `scooby-engine` (`list_sessions`, and
    `git -C C:\dev\scummvm worktree list` for fork worktrees on it);
  - `C:\dev\scummvm` clean on `scooby-engine`.
- [ ] `git fetch origin` and `git fetch upstream master` in `C:\dev\scummvm`
      (refs only), then `git rev-parse origin/scooby-engine` = `T`. **If the
      tip moved, stop:** classify the new commits the way Phase B did, add
      them to the classification, and re-run this pre-flight before step 1.
- [ ] `git diff --name-status B T -- . ':!engines/terraglyph'` lists exactly
      the 61 files of the classification's per-file table (48 `M`, 13 `A`).
- [ ] No branch or tag already named `classics` or
      `pre-classics-split-2026-12` on the fork (`git ls-remote origin`).
- [ ] Tell the sessions that cut fork work (none at the pre-flight) that
      `scooby-engine` is frozen from step 1 until step 4's PR merges.

**Outcome:** Run 2026-12-05. The only open fork PR is #12 (against `master`); no app session and no fork worktree on `scooby-engine` (the others are the three Carmen ones, `copilot-review-config` and `wp-082-upstream-prep`); `C:\dev\scummvm` clean on `scooby-engine`. `origin/scooby-engine` = `1dfbfb7375`, base `2982fe324b`, unchanged since Phase B. The non-engine diff is 48 `M` and 13 `A`, the counts the classification gives (its per-file table groups `.cpp`/`.h` pairs and the theme zips into one row, so it isn't a line-for-line list; the step 3 lists come from `git diff`). No `classics` branch or `pre-classics-split-*` tag on the fork. No session cuts fork work from `scooby-engine`, so there was nobody to tell about the freeze.

## Step 1 — Tag the pre-split tip (time-box: 0:15)

- [ ] In a fork worktree from `tools/New-ForkWorktree.ps1` (never in
      `C:\dev\scummvm`): `git tag -a pre-classics-split-2026-12 T -m "Tip of
      scooby-engine before the Classics split (WP-144 Phase C)"`.
- [ ] `git push origin pre-classics-split-2026-12`.
- [ ] `git ls-remote origin refs/tags/pre-classics-split-2026-12^{}` gives
      `T`.

**Outcome:** `pre-classics-split-2026-12` (annotated) pushed from the fork worktree `scummvm-wp-144-engine-only`; it peels to `1dfbfb7375`.

## Step 2 — Create `classics` at the tip (time-box: 0:15)

- [ ] `git push origin T:refs/heads/classics`.
- [ ] `git ls-remote origin refs/heads/classics` gives `T`, and its tree
      equals the tag's: `git rev-parse origin/classics^{tree}` =
      `git rev-parse T^{tree}`.

**Outcome:** `classics` pushed to the fork at `1dfbfb7375`; `git ls-remote` reads it back, and its tree equals the tag's (`f23ce46356`).

## Step 3 — The engine-only branch (time-box: 3:00)

Worktree: `tools/New-ForkWorktree.ps1 -Branch wp-144-engine-only` (cut from
`origin/scooby-engine` = `T`).

**3a. Baseline build, before any change.** In the MSYS2 UCRT64 shell:

- [ ] `build-tip/`: `../configure --disable-all-engines
      --enable-engine=terraglyph`, then `make -j`. Keep this `scummvm.exe` as
      the self-test baseline. Record the warning count in
      `engines/terraglyph/`.

**3b. The restore commit.**

- [ ] `git checkout B -- <the 48 modified files>` and `git rm <the 13 added
      files>`, both lists taken from `git diff --name-status B HEAD -- .
      ':!engines/terraglyph'`, never typed by hand.
- [ ] `git diff --cached --stat` shows 61 files and nothing under
      `engines/terraglyph/`.
- [ ] One commit, for example `ANDROID: GUI: Move the TV app to the classics
      branch`, whose body names the tag, the `classics` branch, `B` and WP-144.
- [ ] Checks, each one empty:
  - `git diff --name-only B HEAD -- . ':!engines/terraglyph'` (nothing
    outside the engine differs from the base);
  - `git diff --name-only T HEAD -- engines/terraglyph` (the engine is
    untouched).

**3c. Builds.**

- [ ] Engine on, `build-on/`: the configure line of 3a; no build error, and
      the engine's warning count equal to 3a's.
- [ ] Engine off, `build-off/`: `../configure --disable-all-engines`; no
      build error. The launcher starts and lists no TerraGlyph target as
      playable.
- [ ] Release line, `build-release/`: `../configure --disable-all-engines
      --enable-engine=terraglyph --enable-release --disable-debug`, as
      `tools/Make-Release.ps1` runs it; no warning in `engines/terraglyph/`.

**3d. Gen 1 self-tests.** The headless recipe the engine's WPs use:
`--debuglevel=11`, `enable_unsupported_game_warning=false`, `--logfile`,
launched from the UCRT64 shell, the same `random_seed` in both configs.

- [ ] For `showdown` and `phantomknight`: the baseline exe from 3a twice
      (the noise floor), then the `build-on` exe once.
- [ ] Each target's `build-on` log differs from the baseline by no more than
      the two baseline runs differ from each other, and every `check` line
      matches.

**Outcome:** restore commit `36af2db6d7` (`ANDROID: GUI: Move the TV app to the classics branch`) on `wp-144-engine-only`: 48 files back to `2982fe324b`, 13 removed, 61 in all, none under `engines/terraglyph/`. Both checks are empty. The baseline was built in a detached worktree at the tag (`scummvm-wp-144-tip-baseline`), so the restore didn't wait on it.

| Build | Result |
|---|---|
| Tip baseline, engine on | OK; 0 warnings in `engines/terraglyph/`; 2 upstream warnings (`audio/mac/halestorm.cpp`, `engines/gob/dataio.cpp`) |
| Engine-only, engine on | OK; 0 engine warnings; the same 2 upstream warnings |
| Engine-only, release line | OK; 0 engine warnings (29 upstream ones at `-O2`, none in the engine) |
| Engine-only, engine off | OK; `--list-engines` lists none (engine on lists `terraglyph`). The launcher window wasn't opened. |

Self-tests with `random_seed=140`, config and logs in `C:\pcloud\scooby-engine\verification\wp-144-phase-c-2026-12-05\`:

| Game | `check` lines | `check` diffs, ms masked (tip1/tip2, tip1/on, tip2/on) | All-line diffs (same pairs) |
|---|---|---|---|
| `showdown` | 2,176 | 0, 0, 0 | 15,010, 11,586, 6,720 |
| `phantomknight` | 1,950 | 0, 0, 0 | 902, 1,044, 318 |

The only `check` line that differs is the last one's elapsed `ms`, between the two baseline runs as much as against the branch. The other differences are lip-sync and voice-stream timing (Shaggy on the street, Fred in the souvenir shop), the same kinds in both baseline pairs. Phantom's tip1/on count is a little above tip1/tip2, and tip2/on is the lowest of the three.

## Step 4 — Fork PR into `scooby-engine` (time-box: 0:30, then Jeff's review)

- [ ] Push `wp-144-engine-only`; open the PR with
      `gh pr create -R barefootbetters/scummvm --base scooby-engine`. The body
      gives 3b's checks, 3c's builds, 3d's self-test result, the tag and
      `classics`.
- [ ] Jeff reviews and merges. Record the merged commit as `R` (the restore
      commit's SHA on `scooby-engine`, or the merge commit if it's merged
      with one).
- [ ] After the merge:
      `git diff --name-only $(git merge-base origin/scooby-engine
      upstream/master) origin/scooby-engine -- . ':!engines/terraglyph'` is
      empty, and `git merge-base --is-ancestor T origin/scooby-engine` holds.
- [ ] Fast-forward `C:\dev\scummvm` (`git pull --ff-only`; it stays on
      `scooby-engine`).

**Outcome:** Fork [#84](https://github.com/barefootbetters/scummvm/pull/84) opened 2026-12-05 from `wp-144-engine-only` into `scooby-engine`: one commit, 61 files, mergeable. Merged 2026-12-05 on Jeff's yes, with a merge commit as fork PRs are: **`R` = `4dcf7db2a1`** (parents `1dfbfb7375` and the restore commit `36af2db6d7`). After the merge: nothing outside `engines/terraglyph/` differs from the merge base `2982fe324b`; `engines/terraglyph/` is unchanged from `T`; `T` is an ancestor of `scooby-engine`; the tag and `classics` still peel to `T`. `C:\dev\scummvm` fast-forwarded to `R` and is clean on `scooby-engine`.

## Step 5 — Mony and #12 (time-box: 0:10)

- [ ] Jeff tells Mony the split is in, or says yes to a comment on
      [#12](https://github.com/barefootbetters/scummvm/pull/12) before one is
      posted. The message asks him to rebase #12 onto `scooby-engine` at `R`
      and repoint it there.
- [ ] Record the date the hold on `engines/terraglyph/` changes starts
      (WP-144 Phase C step 5). It lasts until #12 merges.

**Outcome:** Posted on Jeff's yes, 2026-12-05
([comment on #12](https://github.com/barefootbetters/scummvm/pull/12#issuecomment-7452342910)).
It asks Mony to rebase #12 onto `scooby-engine` at `4dcf7db2a1` and change
its base. **The hold on `engines/terraglyph/` changes starts 2026-12-05** and
lasts until #12 merges.

## Step 6 — `classics` records the split without taking it (time-box: 1:30)

A plain merge of `scooby-engine` into `classics` would apply `R` to
`classics` and delete the TV app, since the two branches' merge base is `T`.
So `classics` merges `R` with the `ours` strategy: the history records the
split as merged, the tree stays the TV app's, and every later engine commit
merges in normally.

Worktree: `tools/New-ForkWorktree.ps1 -Branch wp-144-classics-merge -Base
classics`.

- [ ] `git merge -s ours --no-ff R -m "Merge scooby-engine's split; classics
      keeps the TV app (WP-144)"`.
- [ ] `git rev-parse HEAD^{tree}` = `git rev-parse T^{tree}`. If it doesn't,
      stop.
- [ ] If `scooby-engine` has commits after `R` (it shouldn't, under the
      freeze), merge them now with a normal merge, and list them.
- [ ] Fork PR into `classics`; Jeff reviews and merges.
- [ ] APK: build `classics` with `tools/Build-AndroidRelease.ps1` the way
      WP-088's dry run did on `T`. `unzip -l` lists the same files as the
      dry-run bundle's APK (or a build of the tag, if that bundle is gone),
      with sizes equal apart from the version and native code.
- [ ] TCL 65Q77K, Windows `adb`, `adb install -r` only, never clear data:
      the app starts, the grid shows its covers, one TerraGlyph game
      launches, and the Get and Update tiles show as before.

**Outcome:** 2026-12-05.

- **Merge.** Worktree `scummvm-wp-144-classics-merge` from `classics` at `T`.
  `git merge -s ours --no-ff R` gave `7274e094f4` (parents `T` and `R`). Its
  tree is `f23ce46356`, the same as `T`'s. `scooby-engine` has no commits
  after `R`. Fork [#85](https://github.com/barefootbetters/scummvm/pull/85)
  into `classics`: 0 files changed, mergeable. Merged on Jeff's yes as `ecb47d5e1d`; `classics`' tree is still `T`'s.
- **APK.** `Build-AndroidRelease.ps1 -DryRun -Branch wp-144-classics-merge`
  passed on `7274e09`: both ABIs, libpng, FreeType, no cloud, 16 KB aligned,
  `com.barefootbetters.classics` 26041000, 101,028,544 bytes. The comparison
  is against WP-088's dry-run bundle of `T` (2026-12-05 08:41, 101,027,611
  bytes), which is still in `%TEMP%`. Both bundles have the same 210 entries.
  Five entries differ: the three throwaway-key signature files
  (`MANIFEST.MF`, `UPLOAD.SF`, `UPLOAD.RSA`), and the arm64 `libscummvm.so`
  and its symbols, which are the same size with different bytes. Everything
  else is identical, including the version.
- **TCL** (Windows `adb`). The bundle has a throwaway key and the release
  package isn't on the TV with any data. So the run used a `.debug` build of
  the same tree, made the way WP-145's 26041078 was (v7a, the private
  identity): 26041079 `2026.4.1-wp144.1`, 84,237,633 bytes, 0 TerraGlyph
  warnings.
  - `adb install -r`: Success in 7 s. The first install time is still
    2026-11-26, so the data is kept.
  - Cold start: `am start -W` reported `Status: ok`, 1,247 ms.
  - The grid shows its covers in the app's theme: *Beneath a Steel Sky*,
    *Phantom* and *Showdown*.
  - The beta manifest loaded with 4 packages. `available.json` was
    "unchanged: 3 game(s) with a tile, 0 to get, 0 to update", so the tile
    list matches the one 26041078 wrote. No Get or Update tile shows,
    because every game in the manifest is installed and current.
  - *Showdown* launched from its tile and ran to the Sign In screen with the
    saved `STEST` profile. No crash in logcat.
  - Captures and logs are in the verification folder: `tcl-grid.png`,
    `tcl-focus.png`, `tcl-showdown.png`, `apk-dryrun-classics-merge.log` and
    `tv-debug-build.log`.

## Step 7 — Upstream-candidate branches

Not in Phase C (WP-144 Decision 6): each unit's branch is cut from upstream's
`master` when that unit is weighed, after Phase D. Nothing to do here.

## Step 8 — Point the scripts at the right branch (time-box: 1:00)

In this repo, on its own branch and PR.

- [ ] For each script that names `scooby-engine` (at the pre-flight:
      `Build-AndroidRelease.ps1`, `Make-Release.ps1`, `New-GamePackage.ps1`,
      `New-RuntimeFileList.ps1`, `Update-Fork.ps1`, `Check-ScummvmStyle.ps1`,
      `New-ForkWorktree.ps1`), record whether it builds or checks the engine
      or the TV app.
- [ ] TV scripts default to `classics`; engine scripts keep
      `scooby-engine`. `New-ForkWorktree.ps1` keeps `scooby-engine` as its
      default `-Base` and its help shows `-Base classics` for TV work.
- [ ] Each changed script runs once (`-WhatIf` or a dry run where it has
      one) against the branch it now names.

**Outcome:** 2026-12-05, on branch `claude/wp-144-phase-c-scripts`.

- **Build-AndroidRelease.ps1** builds the TV app. Its `-Branch` default is now
  `classics`, and its help says why.
- **New-ForkWorktree.ps1** keeps `scooby-engine` as its default `-Base`. Its
  help now has a `-Base classics` example for TV work.
- **Unchanged, because they build, sync or check the engine:**
  `Make-Release.ps1` (the Windows engine preview), `Update-Fork.ps1` (the
  engine's upstream sync) and `Check-ScummvmStyle.ps1`.
- **Unchanged, because they don't name a branch:** `New-GamePackage.ps1` and
  `New-RuntimeFileList.ps1` name only the pCloud folder.
- **Runs.**
  - `Build-AndroidRelease.ps1 -DryRun` with no `-Branch` resolved
    `origin/classics` (`T`, before #85's merge) and passed:
    101,027,326 bytes.
  - `New-ForkWorktree.ps1 -Base classics` made step 6's worktree. Only its
    help changed after that.
  - Both scripts parse, and `Get-Help` shows the new default and the new
    example.

## Step 9 — Close (time-box: 0:45)

- [ ] WP-144 §Result gets a "Phase C" subsection: the tag, `classics` at
      `T`, `R`, step 6's merge, the PR links, the build and self-test
      results, and the Phase C exit check.
- [ ] WP-144's status and WORK_INDEX row move to Phase D.
- [ ] Remove this phase's fork worktrees once their PRs report `MERGED`
      (`gh pr view -R barefootbetters/scummvm`), and delete merged branches
      only then.
- [ ] Hand-offs, one line each in §Result: WP-088 resumes with a fresh
      pre-flight against `classics`; #209's two Copilot instruction files can
      go to `scooby-engine` in a commit of their own; the hold for #12 is on.

**Outcome:** 2026-12-05.

- WP-144 §Result has its Phase C subsection, and the status and WORK_INDEX
  row move to Phase D.
- #84 and #85 report `MERGED`. Their worktrees (`scummvm-wp-144-engine-only`,
  `scummvm-wp-144-classics-merge`, and the detached
  `scummvm-wp-144-tip-baseline`) and the WSL build tree `/opt/build/wt/wp144c`
  are removed.
- The branches `wp-144-engine-only` and `wp-144-classics-merge` are deleted
  locally and on the fork.
- The fork's branches are now `master`, `scooby-engine`, `classics`, `carmen`
  and `carmen-wp-015`.
- The hand-offs are in §Result.
- The hold for #12 started 2026-12-05 with step 5's note.

---

## Definition of done

- Every step's outcome is recorded above (step 7 has none).
- WP-144's Phase C exit is met: the builds and self-tests of step 3 on
  `scooby-engine`, and step 6's APK on the TCL for `classics` (Decision 5).
- No pre-split commit is lost: the tag is on the fork at `T`, and `T` is an
  ancestor of both `scooby-engine` and `classics`.
- WP-144's status and WORK_INDEX row are updated.

## If something goes wrong

- **Before step 4's merge**, nothing on `scooby-engine` has changed; delete
  the work branch and start again from `T`.
- **After it**, the tag and `classics` both hold `T`. Undo with a revert of
  `R` on `scooby-engine` through a fork PR, never a force-push.

## Out-of-scope captures

Record temptations here as one-line follow-ups and move on. Not this phase:
syncing `scooby-engine` with upstream past `B`, offering any unit upstream,
the Classics repo (Phase D), and #12 itself.

-

---
layout: default
title: "WP-144: Split the TV app out of TerraGlyph into Barefoot Betters Classics"
---

# WP-144: Split the TV app out of TerraGlyph into Barefoot Betters Classics

**Status:** ✅ Done (2026-12-06): all five phases ran. Phase A (cleanup) is done: its exit was met
2026-12-05 ([§Phase A](#phase-a--cleanup-before-the-split)). Phase B
(classification) is done: Jeff signed it off 2026-12-05 ([§Result](#result)),
and its docs are merged ([#395](https://github.com/barefootbetters/terraglyph-engine/pull/395)). Phase C (split the
fork's branches) is done: its exit was met 2026-12-05
([§Result](#phase-c-2026-12-05)). `scooby-engine` holds the engine alone,
and the TV app is on `classics`. Mony rebased
[#12](https://github.com/barefootbetters/scummvm/pull/12) onto the new
`scooby-engine`, and it merged 2026-12-16, which ended the hold on
`engines/terraglyph/`. **Phase D ran 2026-12-06** from its READY
[pre-flight](../reference/pre-flight-WP-144-phase-d-2026-12-05.md): the
governance moved to `barefootbetters/classics`, with stubs at every old
path, and its exit was met live the same day
([§Result](#phase-d-2026-12-06)). **Phase E (repoint) ran 2026-12-06**:
the portfolio, the studio dashboard, this repo's README and dashboard, and
both repos' decision logs now point at Classics
([§Result](#phase-e-2026-12-06)). Phase C ran by
[EC-020](../execution-checklists/EC-020-classics-branch-split.md) from its
READY [pre-flight](../reference/pre-flight-WP-144-phase-c-2026-12-05.md).
**Phase:** 5 (polish & distribution).
**Depends on:** the in-flight work in [§Phase A](#phase-a--cleanup-before-the-split)
landing or closing. No engine WP depends on this one.
**Companion EC:** [EC-020](../execution-checklists/EC-020-classics-branch-split.md),
for Phase C, the step that can lose work.
**Targets:** the fork `barefootbetters/scummvm`, this repo, the private repo
`barefootbetters/scooby-engine-private`, and a new private Classics repo.
**Estimated effort:** Phase A a few days of normal work; Phases B–E one to two
sessions.

---

## Goal

Separate the two products that now share one branch and one set of repos:

- **TerraGlyph** is the engine: getting the Scooby-Doo games to run in
  ScummVM. Its fork branch should hold the engine and nothing else, so it's
  ready to offer upstream.
- **Barefoot Betters Classics** is the app and the business: the Google TV
  app, its reskin, game-data delivery, the catalog across engines (TerraGlyph,
  SCUMM, Mohawk, Ruffle) and the licensing for every title.

## Why now

- **The fork's `scooby-engine` branch mixes them.** Against upstream, about
  three-quarters of its changed files are `engines/terraglyph/`. The rest are
  the TV app: the Android backend and manifest, `dists/android/`, the GUI
  themes and layouts, and `gui/widgets/` changes for the TV grid and D-pad
  focus ([§Phase B](#phase-b--classify-the-forks-non-engine-changes)).
- **Upstream will review an engine as an engine.** A submission should touch
  `engines/terraglyph/` plus only the shared hooks it truly needs. Branding,
  a custom theme and Android app identity don't belong in it.
- **Classics is bigger than one engine.** Its catalog already includes titles
  on other engines, so its planning, app work and licensing can't keep living
  inside the TerraGlyph repos.

## Target layout

| Where | Holds |
|---|---|
| Fork, `scooby-engine` branch | TerraGlyph only: `engines/terraglyph/` and the smallest set of shared hooks it needs. The source of any upstream PR. |
| Fork, new `classics` branch | Upstream, plus TerraGlyph merged in, plus the TV app: reskin, Android backend and manifest, `dists/android/`, the TV grid. The Classics APK builds from this branch, and it's the public source for each shipped build. |
| Fork, one branch per fix | Changes any ScummVM user on a TV would want, such as the D-pad focus in menus. Offered upstream as their own small PRs; `classics` merges them meanwhile. |
| This repo | Engine governance: vision, WPs, ECs, formats, decisions, the engine's tools. Finished TV WPs stay here as history. |
| `scooby-engine-private` | Engine-private pages only (contributor work, upstream outreach). |
| New private Classics repo | Classics governance and its own Access-gated ewiki: TV app WPs and ECs, build and preview scripts, reskin specs and the TV theme, app identity and art, game-data packaging and the beta Worker, the business pages, and all licensing. |
| Second brain | One portfolio entry pointing at the Classics repo. |

The reskin's code stays in the public fork. The fork is where it builds, and
ScummVM's GPLv3+ license means each shipped build's source has to be
published; a private repo can't serve as that source.

## Phase A — Cleanup before the split

Land or close what's in flight, so Phase C moves a quiet branch. The first
snapshot was taken 2026-12-03; the run below re-took it on 2026-12-05. Re-run
the inventory once more before starting Phase C.

**Exit:** no open fork PR against `scooby-engine` except ones agreed to carry
across; no session working the fork; `C:\dev\scummvm` clean on
`scooby-engine`.

**Rules for the cleanup:** delete a fork branch only after `gh pr view`
reports its PR as `MERGED`, since deleting the head of an open PR closes the
PR. A branch with no PR and no commits ahead of `scooby-engine` can go. Remove
a worktree only when it has nothing uncommitted or unpushed. Nothing is merged
or closed without Jeff's yes.

### Run of 2026-12-05

**Closed since the first snapshot.** Fork [#69](https://github.com/barefootbetters/scummvm/pull/69)
(WP-141) merged 2026-12-04, and WP-141's worktree is gone. In this repo,
[#373](https://github.com/barefootbetters/terraglyph-engine/pull/373),
[#374](https://github.com/barefootbetters/terraglyph-engine/pull/374) and
[#376](https://github.com/barefootbetters/terraglyph-engine/pull/376) merged;
[#375](https://github.com/barefootbetters/terraglyph-engine/pull/375) closed
(the TV draft it collided with is now [WP-145](WP-145-tv-get-tiles.md),
Classics work that Phase D moves); [#360](https://github.com/barefootbetters/terraglyph-engine/pull/360)
(WP-107) merged 2026-12-04; and [#389](https://github.com/barefootbetters/terraglyph-engine/pull/389)
recorded the timing of #12.

**Open PRs:**

| Repo | PR | Base | What | State and the call it needs |
|---|---|---|---|---|
| fork | [#12](https://github.com/barefootbetters/scummvm/pull/12) | `master` | Mony's engine-layout refactor | **Carries across, by decision.** Agreed with Mony (2026-12-05): it stays open through Phase C, and he rebases it onto the engine-only `scooby-engine` and repoints it there once he hears the split is in ([Phase C step 5](#phase-c--split-the-forks-branches)). **Merged** 2026-12-16 (`082808e86b`). |
| fork | [#79](https://github.com/barefootbetters/scummvm/pull/79) | `carmen` | `MOHAWK: CSTIME`: handle the remove-character scene event (the Carmen Sandiego WP-014), opened 2026-12-05 after the first run | Carmen work; it targets `carmen`, so it doesn't hold up the split. |
| fork | [#77](https://github.com/barefootbetters/scummvm/pull/77) | `carmen` | `MOHAWK: CSTIME`: click to pick up and drop items (the Carmen Sandiego WP-007) | **Needs work.** Waiting on Jeff's live check of scene 3, and on one launch of The New Kid on the Block to confirm Living Books shows no new option once that game is on disk. Then Jeff merges it, and carmen-sandiego#21 follows. It targets `carmen`, so it doesn't hold up the split. |
| this repo | [#211](https://github.com/barefootbetters/terraglyph-engine/pull/211) | `main` | The fork scripts build `terraglyph`, not `scooby` | **Merged** 2026-12-05 (`0601f48`), on Jeff's yes. At the run it was ready to merge: Still needed: `main`'s `Make-Release.ps1` still runs `configure --enable-engine=scooby`, which configure rejects, so the release script hasn't run since the engine rename. Mergeable. Land it before Phase C step 8, which edits `New-ForkWorktree.ps1` again. |
| this repo | [#209](https://github.com/barefootbetters/terraglyph-engine/pull/209) | `main` | ScummVM style checker and Copilot review guide | **Merged** 2026-12-05 (`bda09c2`), on Jeff's yes. At the run it was ready to merge as tooling: Mergeable; its own tests pass (28 of 28). Run against the fork's `scooby-engine` at `323e89d12f`, the checker reports one real finding: `engines/terraglyph/story_check.cpp` has no final newline. The guide's setup step, two `.github/` Copilot instruction files committed to `scooby-engine`, was never done: the files sit uncommitted in the `copilot-review-config` fork worktree. Committing them now would add fork-only files to the branch Phase C is cleaning, so the open call is when they go in: after Phase C, in a commit of their own, or not at all. |

**Fork branches.** `origin` had 50 branches. 45 were deleted, each only
after `gh pr view` reported its PR `MERGED` with the same head commit as the
branch tip: `claude/wp-077-wizards-skull` (#3), `fix-drawbridge-flag-wrap`
(#14), `scooby-adgf-testing` (#7), and every `wp-078` to `wp-132` branch (#4
to #57). Three of them showed one or two commits ahead of `scooby-engine`
(`scooby-adgf-testing`, `wp-080-suspect-board-exit`,
`wp-081-wizards-bedroom-veranda`). Those are the pre-squash originals of
squash-merged PRs, under the old `engines/scooby/` path; each tip is the
merged PR's head, so nothing was lost. Kept: `scooby-engine`, `master`,
`carmen`, `carmen-wp-007` (the head of #77) and `carmen-wp-014` (the Carmen
WP-014 session is working it). The local branch
`claude/verify-showdown-5d3e09` (no PR, contained in `scooby-engine`) was
deleted too.

**Fork worktrees** (under `C:\claude-worktrees\`):

| Worktree | State | Done |
|---|---|---|
| `scummvm\verify-showdown-5d3e09` | Detached, clean, contained in `scooby-engine` | Removed |
| `scummvm-wp-078-bedroom-cavern` | Clean, pushed, #4 merged | Removed, local branch deleted |
| `scummvm-wp-081-wizards-bedroom-veranda-wfr` | Clean, pushed, #6 merged | Removed, local branch deleted |
| `scummvm-wp-083-wfr` | Clean, pushed, #9 merged | Removed, local branch deleted |
| `scummvm-scooby-adgf-testing` | Clean, pushed, #7 merged | Removed, local branch deleted |
| `scummvm-wp-082-upstream-prep` | One uncommitted edit, Showdown's flag `ADGF_UNSTABLE` to `ADGF_TESTING` in `engines/scooby/detection_tables.h`; no remote branch | **Left.** The edit is superseded (#7, and `8cb9617318` under `engines/terraglyph/`), so it's safe to discard on Jeff's say. |
| `scummvm-copilot-review-config` | Two untracked files, `.github/copilot-instructions.md` and `.github/instructions/scummvm-engine.instructions.md`; no remote branch | **Left**, until the #209 call |
| `scummvm-wp-145-tv-get-tiles` | WP-145's fork work: 14 modified and 2 new files (the Android `advanced/` package code, `jni-android.cpp`, the grid), +373/−25, all uncommitted, no remote branch, 2 commits behind `scooby-engine` | **Left.** Its session ended partway through the TV check. It then finished: fork [#80](https://github.com/barefootbetters/scummvm/pull/80) merged 2026-12-05 (`1dfbfb7375`), and the worktree and branch are gone. |
| `scummvm-carmen-wp-007`, `scummvm-carmen-wp-014`, `scummvm-carmen-verify` | Carmen Sandiego (CSTIME) work on `carmen`; clean and pushed | Left to the Carmen sessions |

**This repo's worktrees** outside the app's session folders:
`terraglyph-cf3-ruffle-label` (#329 merged, clean) was removed and its branch
deleted. Kept: `terraglyph-engine-copilot-review` (#209) and
`terraglyph-engine-fix-scripts` (#211), both open, and `wp-088-execution`
(WP-088's claim, live). `terraglyph-engine-fix-ewiki-comments` is clean and its
PR, #212, closed as superseded by #217; it's safe to remove, and the PR keeps
its commit. The worktrees under `C:\claude-worktrees\scooby-engine\` belong to
app sessions and are left to them; WP-145's docs branch there,
`docs/wp-145-tv-get-tiles`, is pushed with no PR yet.

**`C:\dev\scummvm`:** clean on `scooby-engine`, 44 commits behind `origin`;
fast-forwarded to `323e89d12f`, and again to `1dfbfb7375` once #80 merged.
Clean.

**Sessions working this repo or the fork** (2026-12-05):

| Session | Works on | What's left |
|---|---|---|
| Execute WP-145 | Fork worktree `wp-145-tv-get-tiles`; docs branch `docs/wp-145-tv-get-tiles` | Ended partway through the TV check, with the fork changes above uncommitted. Done (WP-145 ✅, 2026-12-05): fork [#80](https://github.com/barefootbetters/scummvm/pull/80) merged into `scooby-engine`, the split's call met. |
| Session WP-088 | This repo; builds the Play release from the fork at `323e89d12f` | ⏸ On hold until this split (Jeff, 2026-12-05: "Yes, check and hold"). Build 1 not made, no tag, no ledger; the TCL release-build launch check ran from a dry-run bundle on `1dfbfb7375` and passed. Resumes after Phase C with a fresh pre-flight against the app's branch. It reads the fork, it doesn't change it; nothing of it blocks Phase C. |
| Carmen Sandiego WP-014 | carmen-sandiego; fork branch `carmen-wp-014` | Working (reading `TIME32.EXE`). |
| Session WP-007 (Carmen) | Fork #77, carmen-sandiego#21 | Waiting on Jeff's live check, then his merge of #77. |
| Carmen WP-004, WP-003 setup, Living Books | carmen-sandiego #26, #24, #22 | Open docs PRs in carmen-sandiego; nothing on the fork. |
| ScummVM TerraGlyph Copilot review workflow | #209, #211 | Not running; ends with those PRs. |
| Licensing audit review, Draw order bugs, Progress and questions for Mony | Merged #379, #378, #389 | Nothing left; can be archived. |

### Exit check, 2026-12-05

1. **No open fork PR against `scooby-engine` except agreed carries: met.**
   The only open fork PRs are #12 (agreed), and #77 and #79 (against `carmen`).
2. **No session working the fork: met for `scooby-engine`.** WP-145's fork
   work, uncommitted at the first run, merged as fork #80 the same day. The
   Carmen sessions work the fork's `carmen`
   branches, which Phase C doesn't touch; whether they count here is Jeff's
   call (they don't, on this reading of the exit, since the split moves only
   `scooby-engine` and `classics`).
3. **`C:\dev\scummvm` clean on `scooby-engine`: met** (`1dfbfb7375`).

**Phase A's exit is met.** #209 and #211 merged the same day, and their
worktrees and branches are gone.

**Left before Phase C:**

1. ~~WP-145's fork work.~~ **Decided (Jeff, 2026-12-05): it finishes before
   the split. Done:** fork [#80](https://github.com/barefootbetters/scummvm/pull/80)
   merged into `scooby-engine` (`1dfbfb7375`), so `classics` gets it at
   Phase C step 2.
2. ~~Merge #211.~~ Merged (`0601f48`).
3. ~~Merge #209.~~ Merged (`bda09c2`). Its two Copilot instruction files stay
   in the `copilot-review-config` fork worktree for now; adding them to the
   fork waits until after Phase C, in a commit of their own.
4. #77 and #79 (Carmen, against `carmen`): Jeff's checks and merges. They
   don't block the split.
5. Discard the superseded edit in `scummvm-wp-082-upstream-prep` and remove
   that worktree; remove `terraglyph-engine-fix-ewiki-comments`.
6. Archive the finished sessions.
7. Re-run the inventory just before Phase C step 1.

## Phase B — Classify the fork's non-engine changes

List every commit on `scooby-engine` that touches files outside
`engines/terraglyph/` (118 of 228 commits on 2026-12-03), and put each file
and commit in one bucket. A first pass by path:

| Bucket | Files (first pass) | Likely WPs |
|---|---|---|
| **Classics** | `backends/platform/android/advanced/**` (the package installer), both `AndroidManifest.xml`, `dists/android/build.gradle`, `gui/themes/**`, `gui/about.cpp`, `gui/launcher.cpp`, `gui/widgets/grid.*` | WP-085, WP-096, WP-104, WP-132, WP-135–WP-137 |
| **Upstream candidate** | `gui/dialog.*`, `gui/gui-manager.*`, `gui/widget.*`, `gui/widgets/{edittext,list,popup,scrollcontainer,tab}.*`, `gui/options.*`, `gui/editgamedialog.*`, `gui/saveload-dialog.cpp`, `engines/dialogs.cpp` | WP-118, WP-123 |
| **Check per commit** | `backends/platform/android/android.cpp`, `ScummVMActivity.java`, `TestFeatures.java`, `base/commandLine.cpp`, `common/zip-set.*`, `gui/ThemeEngine.*`, `gui/ThemeParser.cpp` | WP-113, the package and ISO-free work |
| **Engine hook** | Whatever the engine can't build without | — |

A commit that mixes buckets gets split before Phase C, not carried across.

**Exit:** a table in this WP's §Result naming every non-engine commit and its
bucket, with Jeff's sign-off on the upstream candidates. **Met 2026-12-05**
([§Result](#result)).

## Phase C — Split the fork's branches

1. Tag the current tip (`pre-classics-split-2026-12`) so nothing is lost.
2. Create `classics` from that tip. It starts with everything, so the TV app
   keeps building exactly as today.
3. On a new branch from `scooby-engine`, take out the Classics and
   upstream-candidate commits, keeping the engine hooks (Phase B found none).
   As signed off with Phase B, this is one commit that restores the 61
   non-engine files to the base `2982fe324b`, not 35 reverts. Build with the
   engine enabled and disabled, and run the Gen 1 self-tests. The branch should
   differ from its merge base with upstream only in `engines/terraglyph/`.
4. Merge that into `scooby-engine` through a fork PR that Jeff reviews.
5. Tell Mony the split is in, so he rebases [#12](https://github.com/barefootbetters/scummvm/pull/12)
   onto the new `scooby-engine` and repoints it there. Until #12 merges, hold
   other changes under `engines/terraglyph/`: his move renames most of the
   engine's files, and anything landing during the rebase conflicts with it.
6. Merge `scooby-engine` into `classics` and confirm the TV build is unchanged:
   same APK contents apart from the version, and the same results on the TCL.
   The merge of step 4's restore commit uses the `ours` strategy: a plain
   merge would carry the restore into `classics` and delete the TV app
   ([pre-flight](../reference/pre-flight-WP-144-phase-c-2026-12-05.md)
   finding 1). `classics`' tree must still equal the old tip's afterwards.
   Later engine commits merge normally.
7. *Moved out of Phase C (Decision 6).* A branch per upstream candidate is
   cut from upstream's `master` when that unit is weighed, after Phase D.
8. Update `tools/New-ForkWorktree.ps1` and the fork scripts so TV work cuts
   from `classics` and engine work from `scooby-engine`.

**Exit:** `scooby-engine` touches only the engine and its hooks; `classics`
builds the same APK as before the split; both build. Per Decision 5 the
builds are the ones EC-020 records: `scooby-engine` on Windows with the engine
on, off and with the release line, passing the Gen 1 self-tests; `classics`'
APK running on the TCL. CI on the fork waits until an upstream offer is near.

## Phase D — Create the Classics repo and move the governance

1. Create the private repo and its Access-gated ewiki on the shared theme,
   with the `Claude verify` Service Auth policy.
   **Started early, 2026-12-05 (Jeff's ask):** the private
   `barefootbetters/classics` repo exists, and its ewiki (theme v1.5.1) is live
   at `ewiki.barefootbettersclassics.com` behind Access, with `Claude verify`.
   New Classics pages (the reskin log, the walkthrough
   player) start there; the moves in steps 2–5 still wait for Phase C.
2. Move from this repo: the TV build and preview scripts
   (`tools/Build-AndroidRelease.ps1`, `tools/Start-TvAppPreview.ps1`,
   `tools/Invoke-TvFiller.ps1`), any TV WPs still open, and their ECs. Decide
   per file for `tools/packages/` (game-data packaging).
3. Move from `scooby-engine-private`: the business, platform-vision and
   licensing pages, the TV theme and app identity, the TV pack metadata, the
   reskin and UI pages, game thumbnails, and the beta-data Worker.
4. Organize licensing by licensor, with one rights matrix and one outreach
   log across every title.
5. Leave redirect stubs at the old ewiki paths, so links from earlier pages,
   PRs and notes keep working.

**Exit:** the Classics ewiki builds strict and is live behind Access; every
moved page resolves; this repo and the private repo build strict with the
stubs.

## Phase E — Repoint

- Add the Classics repo to the second brain's portfolio and the studio
  dashboard.
- Update this repo's README, WORK_INDEX and CLAUDE.md, and any session notes
  that name the fork branch for TV work.
- Log the decisions: the engine-side split in this repo's
  [DECISIONS.md](../ai/DECISIONS.md); the Classics side on the private
  vision page.

## Decisions for Jeff

1. **The repo name.** **Decided (Jeff, 2026-12-03):** a new private
   `barefootbetters/classics` repo for the product. The campaign site's repo,
   formerly `barefoot-classics`, is renamed `barefootbettersclassics-com` (at
   `C:\www\barefootbettersclassics-com`) after the site's own domain,
   `barefootbettersclassics.com`. `classics.barefootbetters.com` redirects
   there once the new domain is live.
2. **The fork branch name.** **Decided (Jeff, 2026-12-05):** `classics`.
3. **Finished TV WPs.** **Decided (Jeff, 2026-12-06):** they stay here as
   history, and only open or future TV work moves.
4. **Upstream candidates.** Which of Phase B's candidates to offer upstream,
   and when. **Decided (Jeff, 2026-12-05):** none is offered until the split
   is validated (Phase C, then Phase D); then U1–U6 are weighed one at a
   time, with upstream's AI-authorship requirement settled before any is
   sent, and U6 only on the conditions in [§Result](#result). Upstream
   acceptance doesn't hold up the split.
5. **What "build in CI" means in Phase C's exit.** The fork has never run CI:
   no workflow is registered and there have been no runs, since a fork's
   workflows stay off until turned on in its Actions tab. Upstream's
   `ci.yml` also builds default engines only, and the engine's
   `configure.engine` sets its build-by-default to `no`, so even with Actions
   on, CI would build both branches' non-engine trees but never the engine
   ([pre-flight](../reference/pre-flight-WP-144-phase-c-2026-12-05.md)
   finding 2). **Decided (Jeff, 2026-12-05):** the exit reads as the builds
   EC-020 records: on Windows, the engine on, off and with the release line,
   plus the Gen 1 self-tests; and `classics`' APK on the TCL. Turning on
   Actions for the fork waits until an upstream offer is near.
   **Revised (Jeff, 2026-12-07)** for one workflow:
   [WP-147](WP-147-selftest-gate.md#decisions) D3 turns Actions on for
   `terraglyph-selftest`, which builds the engine; upstream's workflows stay
   off until an upstream offer is near.
6. **Phase C step 7, the upstream-candidate branches.** Under Decision 4 no
   unit is offered until Phase D is done. Branches cut onto today's
   `upstream/master` would go stale through Phase D (it's 793 commits past
   the base already, and two of those touch U2's files). The tag and
   `classics` already keep every candidate commit reachable. **Decided
   (Jeff, 2026-12-05):** step 7 moves out of Phase C; each unit's branch is
   cut when that unit is weighed, after Phase D.
7. **The TV reference docs** (Phase D). **Decided (Jeff, 2026-12-06):** move
   the Play runbook and the package manifest format; keep the general
   smart-TV guide and the ISO-free study here.
8. **Game-data packaging, per file** (Phase D step 2). **Decided (Jeff,
   2026-12-06):** the runtime file lists and `New-RuntimeFileList.ps1` stay;
   `New-GamePackage.ps1` moves.
9. **IDs of moved WPs and ECs.** **Decided (Jeff, 2026-12-06):** they keep
   their numbers; new Classics work starts a `CL-` series.
10. **Where Classics decisions live.** **Decided (Jeff, 2026-12-06):** the
    vision page moves whole with its **Decided** items; Classics'
    `DECISIONS.md` links to them and takes new decisions in full.
11. **Step 4's scope.** **Decided (Jeff, 2026-12-06):** the licensing pages
    move whole; step 4 adds an index by licensor, one rights matrix and one
    outreach log, built from what they already say.

Decisions 7–11 come from the
[Phase D pre-flight](../reference/pre-flight-WP-144-phase-d-2026-12-05.md),
which gives the reasons.

## Acceptance criteria

1. Every non-engine commit on the old `scooby-engine` tip is classified, and
   the classification is in §Result.
2. `scooby-engine` differs from upstream only in `engines/terraglyph/` and
   the listed hooks, builds with the engine enabled and disabled, and passes
   the Gen 1 self-tests.
3. `classics` builds an APK that matches the pre-split build apart from the
   version, and it runs on the TCL 65Q77K.
4. The Classics repo and ewiki are live, with the moved pages resolving and
   redirect stubs at the old paths.
5. No work is lost: the tag from Phase C step 1 is pushed, and every
   pre-split commit is reachable from `scooby-engine`, `classics` or an
   upstream-candidate branch.

## Risks

- **A commit split wrong** leaves the engine needing a TV file, or the app
  missing a change. The per-commit table and building both branches catch it.
- **Merging the engine-only `scooby-engine` into `classics`** would delete the
  TV app from `classics`. Phase C step 6 merges the restore commit with the
  `ours` strategy and checks the tree.
- **Long-lived open branches** cut from the old tip need rebasing onto the
  right branch. Phase A keeps that list short.
- **Mony's refactor (#12)** touches engine layout broadly. Landing it across
  the split doubles the conflict work. Agreed with Mony (2026-12-05): it
  lands after the split, rebased once onto the engine-only branch (Phase C
  step 5).

## Result

### Phase B, 2026-12-05

Full table: [WP-144 Phase B classification](WP-144-phase-b-classification.md).
Fork tip `1dfbfb7375`, base `2982fe324b` (its merge-base with upstream
`master` at `bc684bf6cb`).

- **35 non-merge commits** of 174 touch a file outside the engine, across
  61 files. The first pass's 118 counted the engine's commits from before
  the `engines/scooby/` rename; counted as engine, they drop out.
- **Classics: 21** (WP-085, WP-096, five of WP-104's seven, WP-135, WP-136,
  WP-137, WP-145).
- **Upstream candidates: 13**, in six offering units: U1 backend defaults
  (two WP-104 commits), U2 arrow-key focus in dialogs, U3 the grid's arrow
  keys, U4 the Android D-pad (WP-118), U5 the Control tab (WP-123), U6 icon
  packs from `SearchMan` (WP-132).
- **Already upstream: 1**, `516b27b7d3`, a cherry-pick of `fa8126a019`.
- **Engine hooks: none.** The engine includes nothing the fork changed and
  uses no symbol or setting the 35 commits add.
- **Mixed commits: none.** Six files carry commits from two buckets; the
  appendix lists them in order for Phase C.
- **First-pass corrections:** `gui/themes/**` is the Control tab (U5), not
  Classics; `gui/widgets/grid.*`, `gui/ThemeEngine.*`, `android.cpp` and
  `engines/dialogs.cpp` split by commit.

**Signed off (Jeff, 2026-12-05).** Phase B is approved:

- **The classification and the six upstream-candidate units** (U1–U6). The
  13 commits are candidates, not automatic submissions. The commit already
  upstream (`516b27b7d3`) is left out of any future offer.
- **The grid theme hooks** (WP-135, WP-136, WP-137) stay Classics. Revisit
  an upstream offer if another theme needs them or a general use for them
  appears.
- **U6** (icon packs from `SearchMan`) stays a candidate, on conditions: a
  cross-platform regression test, proof that existing icon-pack loading is
  unchanged, a plain account of what it gives ScummVM generally, and
  upstream's contribution and AI-authorship rules met.
- **Decision 4: no upstream submission until the split is validated.** The
  order is Phase C (validate the engine-only branch), then Phase D (validate
  Classics on its own), then weigh U1–U6 one at a time, and settle upstream's
  AI-authorship requirement before any is sent. Upstream acceptance is not a
  dependency of the split.
- **The engine-only approach for Phase C:** start from the base, keep
  `engines/terraglyph/`, and restore the 61 non-engine files to the base's
  state, instead of 35 reverts, as long as the result passes Phase C's builds
  and checks. Phase C still needs its EC and pre-flight first.

The sign-off rests on the reported findings; Jeff didn't audit the
repository separately. Jeff's priority: get TerraGlyph cleanly separated from
Classics first; upstream contributions mustn't delay that.

### Phase C, 2026-12-05

Run by [EC-020](../execution-checklists/EC-020-classics-branch-split.md),
which records every command and check.

**Fork commits and PRs**

- **Tag** `pre-classics-split-2026-12`, an annotated tag on the old tip `T` =
  `1dfbfb7375`. It is pushed.
- **`classics`** was created at `T`.
- **Engine-only restore.** Commit `36af2db6d7` restores the 61 non-engine
  files to the base `2982fe324b`: 48 restored and 13 removed.
  - It went into `scooby-engine` through fork
    [#84](https://github.com/barefootbetters/scummvm/pull/84), merged on
    Jeff's yes: **`R` = `4dcf7db2a1`**.
  - After the merge, nothing outside `engines/terraglyph/` differs from the
    merge base with upstream, and the engine is unchanged from `T`.
- **`classics` records the split.**
  [#85](https://github.com/barefootbetters/scummvm/pull/85) merged `R` with
  `-s ours` as `7274e094f4`, and #85 itself merged as `ecb47d5e1d`, on
  Jeff's yes.
  - `classics`' tree is still `f23ce46356`, `T`'s tree.
  - Both `T` and `R` are ancestors of `classics`, so later engine commits
    merge in normally.

**Builds and tests**

- **`scooby-engine` builds** on Windows (UCRT64) with the engine on, with the
  release line, and with it off. None of the builds has a warning in
  `engines/terraglyph/`.
- **Gen 1 self-tests** with a fixed seed match the baseline of `T` on every
  `check` line: 2,176 for *Showdown* and 1,950 for *Phantom*.
- **`classics`' APK.** The release dry run lists the same 210 entries as
  WP-088's dry-run bundle of `T`. The only differences are the throwaway-key
  signatures and the arm64 native library, which is the same size.
- **TCL.** A `.debug` build of the same tree went over 26041078 with
  `adb install -r` as 26041079, keeping the app's data.
  - The grid shows its covers.
  - The tile list is unchanged: 3 tiles, 0 Get, 0 Update.
  - *Showdown* launched to its Sign In screen.

**Scripts.** `Build-AndroidRelease.ps1` now defaults to `classics`, and
`New-ForkWorktree.ps1`'s help shows `-Base classics`, in
[#399](https://github.com/barefootbetters/terraglyph-engine/pull/399). The
engine scripts stay on `scooby-engine`.

**Exit check: met.**

- `scooby-engine` touches only the engine; there are no hooks.
- `classics` builds the same APK as before the split and runs on the TCL.
- Both build, as Decision 5 defines it.
- No work is lost: the tag is at `T`, and `T` is an ancestor of both
  branches.
- Step 7 moved out of Phase C (Decision 6).

**Step 5.** On Jeff's yes, a
[comment on #12](https://github.com/barefootbetters/scummvm/pull/12#issuecomment-7452342910)
asks Mony to rebase it onto `scooby-engine` at `R` and change its base
(2026-12-05).

**Hand-offs**

- WP-088 resumes with a fresh pre-flight against `classics`, whose
  `Build-AndroidRelease.ps1` default now points there once #399 merges.
- #209's two Copilot instruction files can go to `scooby-engine` in a commit
  of their own. Their worktree, `scummvm-copilot-review-config`, is still on
  the fork.
- **The hold for #12 is on from 2026-12-05.** Changes under
  `engines/terraglyph/` wait until #12 merges. **Ended 2026-12-16**, when #12
  merged.

### Phase D, 2026-12-06

Run from the READY [pre-flight](../reference/pre-flight-WP-144-phase-d-2026-12-05.md)
on Jeff's go. Decisions 3 and 7–11 as recommended. Step 1 (the repo and its
ewiki) was done early, on 2026-12-05.

**Three PRs, merged in this order**, so no stub points at a page that isn't
there yet:

1. [barefootbetters/classics#3](https://github.com/barefootbetters/classics/pull/3):
   the new home. It copies from `scooby-engine-private` at `67c256a` and
   from this repo at `16b6867`:
   - from the private repo: the vision (whole), the business, app, catalog,
     delivery and licensing pages, `app-identity/` and `beta-data/`;
   - from this repo: WP-084, 085, 088 and 104, EC-007, 008, 011 and 015, the
     Play runbook and the package manifest format, and the four TV scripts;
   - step 4: an index by licensor, one rights matrix (the 85 catalog titles
     and 9 candidates) and one outreach log, built from the moved pages.
2. [barefootbetters/scooby-engine-private#110](https://github.com/barefootbetters/scooby-engine-private/pull/110):
   18 stub pages, a README in each of five moved folders, and the 257 moved
   non-page files removed. `private/README.md` lists what stayed.
3. [#402](https://github.com/barefootbetters/terraglyph-engine/pull/402): 10 stub pages, four stub scripts that exit with a
   pointer, and the four moved WPs' WORK_INDEX rows.

**Links.** Links between moved pages became relative. Links to pages that
stayed now point at the engine wiki (40 distinct, each 200 with the service
token). `Publish-BetaGame.ps1` now builds with Classics' own
`New-GamePackage.ps1` and opens its publish PRs in Classics.

**Checks before merge**

- The Classics ewiki's gates pass: strict build, 57 pages, determinism,
  Pagefind, no JavaScript.
- This repo's ewiki, built with the private stubs mounted, passes its gates
  at 386 pages, 26 of them private.
- The beta-data Worker builds from its new path (`wrangler deploy
  --dry-run`, with its D1 and R2 bindings). Nothing was deployed.

**Merged 2026-12-06 on Jeff's yes, in order:**
- classics#3 as `9a68e83`;
- scooby-engine-private#110 as `1bb0761`;
- #402 as `0677e7b`.

**Exit check: met (2026-12-06, live, with the `Claude verify` token).**
- **The Classics ewiki deployed from `9a68e83`.** All 41 pages return 200
  with the token and 302 without it.
- **This repo's ewiki deployed from `0677e7b`**, with the private stubs
  mounted. The stubs are live on both sides:
  - the moved private pages: vision, commercial strategy, licensing audit,
    and the `tv-app-identity` and `game-thumbnails` folder READMEs;
  - the moved public pages: WP-088, EC-011, the manifest format.
  Each links its new home.
- The pages that stayed (`private/README.md`, Mony's page and the Carmen
  stub) and WP-144 return 200.

### Phase E, 2026-12-06

Each repo got its own PR:

- **Classics**, [barefootbetters/classics#5](https://github.com/barefootbetters/classics/pull/5):
  - its own `dashboard.json`. The TV milestones and the two TV parking-lot
    items moved there from this repo's dashboard, with WP-088's Play testing
    as its focus.
  - its first decision, "The app gets its own fork branch", in its
    `docs/ai/DECISIONS.md`. Decision 10 put new Classics decisions there, not
    on the vision page as this phase first said.
  - `STATUS.md` records WP-144 as done.
- **The second brain's portfolio**,
  [barefootbetters/jefferyjjensen-corporate-memory#132](https://github.com/barefootbetters/jefferyjjensen-corporate-memory/pull/132):
  the Classics section names the repo, the `classics` branch for the app's
  code and the repo as where its memory lives; its row in the repo table is
  updated to match.
- **The studio dashboard**,
  [barefootbetters/bb-studio-dashboard#77](https://github.com/barefootbetters/bb-studio-dashboard/pull/77)
  (its WP-018): a sixth instance, `classics`, at
  `dashboard.barefootbettersclassics.com`, built from the Classics repo's
  `dashboard.json`. It deploys once Jeff has done four things:
  1. created a read token for the Classics repo (`CLASSICS_READ_TOKEN`);
  2. added the `barefootbettersclassics.com` zone to the deploy token;
  3. created the Access app;
  4. set `DEPLOY_CLASSICS` to true.
  Merge classics#5 before #77, so the instance has a `dashboard.json` to read.
- **This repo**, [#404](https://github.com/barefootbetters/terraglyph-engine/pull/404):
  - The README says Classics is its own product, and where its code and
    planning live.
  - The smart-TV page and the ISO-free study point at the scripts' new home in
    Classics.
  - `dashboard.json` drops the TV workstream and the two TV parking-lot items;
    its focus is now Generation 1 done and the TV app moved to Classics.
  - [DECISIONS.md](../ai/DECISIONS.md) logs the engine side of the split.
  - This WP and WORK_INDEX close.

This repo has no `CLAUDE.md` to update. The session memory that told a session
to fetch the fork's `scooby-engine` branch before a WP now names `classics`
for TV app WPs.

**Exit check: met (2026-12-06).** The portfolio, the dashboard and this repo
point at Classics for the TV app, and both decision logs record the split. The
dashboard instance goes live on Jeff's four steps above.

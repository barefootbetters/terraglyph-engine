---
layout: default
title: "WP-144: Split the TV app out of TerraGlyph into Barefoot Betters Classics"
---

# WP-144: Split the TV app out of TerraGlyph into Barefoot Betters Classics

**Status:** 📝 Drafted (2026-12-03). Phase A (cleanup) runs first, over the
next few days. Phases B–E open after a pre-flight.
**Phase:** 5 (polish & distribution).
**Depends on:** the in-flight work in [§Phase A](#phase-a--cleanup-before-the-split)
landing or closing. No engine WP depends on this one.
**Companion EC:** none yet. Write one before Phase C, the branch split, since
that's the step that can lose work.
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

Land or close what's in flight, so Phase C moves a quiet branch. Snapshot
taken 2026-12-03; re-run the inventory before starting Phase C.

**Open PRs to land or close:**

| Repo | PR | What |
|---|---|---|
| fork | [#69](https://github.com/barefootbetters/scummvm/pull/69) | WP-141, the Wizard's Rule Room bottles |
| fork | [#12](https://github.com/barefootbetters/scummvm/pull/12) | Mony's engine-layout refactor. **Lands after the split** (agreed with Mony, 2026-12-05): it stays open through Phase C, and he rebases it onto the engine-only `scooby-engine` once he hears the split is in ([Phase C step 5](#phase-c--split-the-forks-branches)). It targets `master` today, so it's repointed at `scooby-engine` in the same rebase. |
| this repo | [#373](https://github.com/barefootbetters/terraglyph-engine/pull/373), [#374](https://github.com/barefootbetters/terraglyph-engine/pull/374) | WP-141 docs |
| this repo | [#375](https://github.com/barefootbetters/terraglyph-engine/pull/375), [#376](https://github.com/barefootbetters/terraglyph-engine/pull/376) | Two drafts both numbered WP-143. #375 keeps WP-143; the TV one (Get and Update tiles) landed as drafted and was renumbered [WP-145](WP-145-tv-get-tiles.md). It is Classics work, and Phase D moves it. |
| this repo | [#360](https://github.com/barefootbetters/terraglyph-engine/pull/360) | WP-107, Hotspot Magnet provider (one decision open) |
| this repo | [#209](https://github.com/barefootbetters/terraglyph-engine/pull/209), [#211](https://github.com/barefootbetters/terraglyph-engine/pull/211) | Style checker and Copilot review workflow; fork-script engine id fix |

**Fork branches already merged into `scooby-engine`:** about 40 `wp-*`
branches show no commits ahead of it. Delete each one only after `gh` reports
its PR as `MERGED`; deleting the head of an open PR closes the PR.

**Fork worktrees to remove** (under `C:\claude-worktrees\`): the ones for
WP-078, WP-081, WP-082, WP-083, `scooby-adgf-testing`,
`copilot-review-config` and the detached `verify-showdown` checkout, once
each has nothing unpushed. Keep WP-141's until fork PR #69 merges.

**Sessions:** finish or archive the sessions working this repo and the fork,
so none is mid-change when Phase C starts.

**Exit:** no open fork PR against `scooby-engine` except ones agreed to carry
across; no session working the fork; `C:\dev\scummvm` clean on
`scooby-engine`.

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
bucket, with Jeff's sign-off on the upstream candidates.

## Phase C — Split the fork's branches

1. Tag the current tip (`pre-classics-split-2026-12`) so nothing is lost.
2. Create `classics` from that tip. It starts with everything, so the TV app
   keeps building exactly as today.
3. On a new branch from `scooby-engine`, revert or rewrite out the Classics
   and upstream-candidate commits, keeping the engine hooks. Build with the
   engine enabled and disabled, and run the Gen 1 self-tests. The branch should
   differ from upstream only in `engines/terraglyph/` and the hooks.
4. Merge that into `scooby-engine` through a fork PR that Jeff reviews.
5. Tell Mony the split is in, so he rebases [#12](https://github.com/barefootbetters/scummvm/pull/12)
   onto the new `scooby-engine` and repoints it there. Until #12 merges, hold
   other changes under `engines/terraglyph/`: his move renames most of the
   engine's files, and anything landing during the rebase conflicts with it.
6. Merge `scooby-engine` into `classics` and confirm the TV build is unchanged:
   same APK contents apart from the version, and the same results on the TCL.
7. Cut a branch per upstream candidate from upstream's `master` and leave each
   ready to offer.
8. Update `tools/New-ForkWorktree.ps1` and the fork scripts so TV work cuts
   from `classics` and engine work from `scooby-engine`.

**Exit:** `scooby-engine` touches only the engine and its hooks; `classics`
builds the same APK as before the split; both build in CI.

## Phase D — Create the Classics repo and move the governance

1. Create the private repo and its Access-gated ewiki on the shared theme,
   with the `Claude verify` Service Auth policy.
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
2. **The fork branch name.** `classics` is proposed.
3. **Finished TV WPs.** Recommended: they stay here as history, and only open
   or future TV work moves.
4. **Upstream candidates.** Which of Phase B's candidates to offer upstream,
   and when.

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
- **Long-lived open branches** cut from the old tip need rebasing onto the
  right branch. Phase A keeps that list short.
- **Mony's refactor (#12)** touches engine layout broadly. Landing it across
  the split doubles the conflict work. Agreed with Mony (2026-12-05): it
  lands after the split, rebased once onto the engine-only branch (Phase C
  step 5).

## Result

*Filled in at close.*

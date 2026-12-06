---
layout: default
title: "Pre-Flight — WP-144 Phase D — 2026-12-05"
---

# Pre-Flight — WP-144 Phase D — 2026-12-05

> Filled-in copy of [docs/reference/pre-flight](pre-flight.md) for
> [WP-144](../work-packets/WP-144-classics-split.md), **scoped to Phase D
> only** (create the Classics repo and move the governance). Phase C's was
> [pre-flight-WP-144-phase-c-2026-12-05](pre-flight-WP-144-phase-c-2026-12-05.md).
> Verdict at the bottom.

---

## Header

- **WP:** `WP-144`, Phase D
- **Title:** Create the Classics repo and move the governance
- **Companion EC:** none. Phase D copies files and leaves stubs, and every
  source stays in its repo's history, so no step can lose work. The move list
  and scope lock below are the checklist.
- **Pre-flight date:** `2026-12-05`
- **Targets generation(s):** N-A. Phase D moves pages and scripts; it locks no
  engine or format fact.
- **Targets disc(s):** N-A.

## Pre-flight intent

> Validating readiness for WP-144 Phase D. Not moving, copying or deleting
> anything in any repo. Verdict only.

## Dependency check

| Prereq | State | Notes |
|---|---|---|
| WP-144 Phase C | Done 2026-12-05, exit met; docs merged | [#400](https://github.com/barefootbetters/terraglyph-engine/pull/400) (`e5a485f`), scripts [#399](https://github.com/barefootbetters/terraglyph-engine/pull/399) (`18f4e67`). `classics` holds the TV app; `scooby-engine` is engine-only. |
| Phase D step 1: the repo and its ewiki | Done early, 2026-12-05 | Private [`barefootbetters/classics`](https://github.com/barefootbetters/classics) at `C:\dev\classics`, `main` at `2442bf1`. Its ewiki is on theme v1.5.1 and live at `ewiki.barefootbettersclassics.com`: `/` and `/app/scummvm-reskin/` return 200 with the `Claude verify` token and 302 without it. Its ewiki CI passes on `main`. |
| [#398](https://github.com/barefootbetters/terraglyph-engine/pull/398) (records step 1 in WP-144) | Open, mergeable | It adds five lines under step 1. It should merge before Phase D runs, so this PR and the execution PRs don't edit the same lines. |
| [classics#1](https://github.com/barefootbetters/classics/pull/1) | Open | Fixes two facts in `CLAUDE.md` and `STATUS.md` from the first commit. It should merge before Phase D edits `STATUS.md`. |
| WP-144 Decision 3 (finished TV WPs) | Decided (Jeff, 2026-12-06) | They stay here as history. See §Decisions. |
| Decisions 7–11 (this pre-flight) | Decided (Jeff, 2026-12-06) | All as recommended. See §Decisions. |

## Repo state

- [x] **Claim.**
  - This repo: no open PR or branch for Phase D, and no `pre-flight-WP-144-phase-d-*` on `main`.
  - `barefootbetters/classics`: one open PR, #1, unrelated.
  - `scooby-engine-private`: no open PR. `main` is at `67c256a`.
  - No running app session is working Phase D. The session that made the
    Classics repo is idle, and its PR is #398.
  - This branch, `claude/wp-144-phase-d-preflight`, starts from
    `origin/main` at `e5a485f`.
- [x] **The private pages reach the engine ewiki.** `.github/workflows/ewiki.yml`
  checks out `scooby-engine-private` into `ewiki/_private`. Locally,
  `_private` is a junction to `C:\dev\scooby-engine-private`. Stubs left in
  `private/` keep rendering there.
- [x] **The Classics ewiki** renders `C:\dev\classics\docs` and checks it with
  `ewiki/Invoke-SiteGates.ps1`: the one-door check, the theme pin, a section
  page per folder, and the theme's five gates.
- [x] **Inbound links.**
  - 30 files in this repo link into the private repo, mostly to
    `private/tv-app-identity/` (30 links) and `private/commercial-strategy.md`
    (6).
  - The private pages link to each other about 170 times. The most-linked
    targets are `commercial-strategy.md`, `licensing-audit.md` and
    `licensing-deck.md`.

## The move list

### From `scooby-engine-private` (Phase D step 3)

| Source | What it is | Proposed home in `classics` |
|---|---|---|
| `private/classics-platform-vision.md` | The platform vision and every pre-repo **Decided** item | `docs/vision.md`, whole (Decision 10) |
| `private/commercial-strategy.md`, `support-offering-plan.md` | Business strategy and the paid-assistance proposal | `docs/business/` |
| `private/tsotc-feasibility.md`, `tsotc-paid-app.md` | First Play candidate research and its licensing review | `docs/business/` |
| `private/case-file-3-ruffle-tv-plan.md` and its folder | Ruffle engine TV plan | `docs/app/` |
| `private/classics-ui-redesign.md`, `classics-ui/` | UI redesign and TV grid captures | `docs/app/` |
| `private/tv-reskin-requirements.md`, `-asset-list.md`, `-art-brief.md` | The reskin specs | `docs/app/` |
| `private/tv-app-identity/` (48 MB: identity assets and resources, the TV theme, thumbnails, tools, the ScummVM-team questions draft) | App identity | `app-identity/`, at the repo root (Decision 8 note: it's build input, not a page) |
| `private/game-thumbnails.md`, `game-thumbnails/` (33 MB) | Catalog art and its page generator | `docs/catalog/` |
| `private/beta-game-data-hosting.md` | Beta game-data design | `docs/delivery/` |
| `beta-data/` (the Worker, manifest and tools) | The beta-data Worker and its scripts | `beta-data/`, at the repo root |
| `private/licensing-audit.md` and folder, `licensing-deck.md` and folder, `tlc-catalog-history.md` | Licensing | `docs/licensing/`, under step 4's index (Decision 11) |

**Stays** (engine-private): `mony-case-file-1.md`,
`scummvm-upstream-outreach.md`, and the `carmen-engine-audit.md` stub. That
stub's last line, which says Carmen's licensing stays on these pages, gets
repointed to the Classics licensing index. `private/README.md` becomes the
index of what stayed and where the rest went.

### From this repo (Phase D step 2)

| Source | Proposed home | Notes |
|---|---|---|
| `tools/Build-AndroidRelease.ps1`, `Start-TvAppPreview.ps1`, `Invoke-TvFiller.ps1` | `scripts/` | Build-AndroidRelease's help links the runbook; it moves with it (Decision 7). |
| `tools/New-GamePackage.ps1` | `scripts/` | Per Decision 8. Its list path becomes a parameter that defaults to `C:\dev\scooby-engine\tools\packages`. |
| WP-084, WP-085, WP-088, WP-104 | `docs/work-packets/` | Every TV WP still open (WORK_INDEX, 2026-12-05). WP-088 is on hold, and its fresh pre-flight is written in Classics. |
| EC-007, EC-008, EC-011, EC-015 | `docs/execution-checklists/` | Their ECs. |
| `docs/reference/play-internal-testing.md`, `tv-package-manifest.md` | `docs/reference/` | Per Decision 7. |

**Stays:** finished TV WPs and their ECs, pre-flights and session notes
(Decision 3). Also staying: `scummvm-smart-tv.md`, the ISO-free study,
`tools/packages/` with its runtime file lists, and `New-RuntimeFileList.ps1`
(Decisions 7 and 8).

### How a move is done

- **Copy at a named commit.** The Classics commit message gives the source
  repo and SHA. The history stays in the source repo, which isn't deleted.
  This is the same pattern Carmen's move used on 2026-12-03.
- **Rewrite links** so every moved page links the way the Classics ewiki
  expects. The strict build and the one-door check catch any that break.
- **Leave a stub at every old path.** A moved page keeps its file, with its
  front matter, a "(moved)" title, one paragraph naming the new home, and the
  link. A moved folder keeps a `README.md` that does the same, so the 30
  GitHub links into `private/tv-app-identity/` land on a pointer. In this
  repo, the WORK_INDEX rows of moved WPs read "Moved to Classics" and link the
  stub.
- **Remove non-page payload from the source after the copy:** images, the
  Worker, tools and theme files, so a single copy stays live. This happens in
  the same PR as the stubs.

## Findings

**1. Step 1 is already done.** The repo, the ewiki, Access, the `Claude
verify` policy and the strict CI were all live on 2026-12-05, recorded in
Classics' `docs/ai/DECISIONS.md` and in #398. Phase D starts at step 2.

**2. Decision 3 was never answered.** WP-144 records it as "Recommended: they
stay here as history." Phase D's move list depends on it: whether about a
dozen finished TV WPs, their ECs, pre-flights and session notes move, or only the
four open ones. Jeff answered it on 2026-12-06: they stay.

**3. The WP's step 2 names scripts, WPs and ECs, but not the TV reference
docs.** Those are the Play runbook, the package manifest format and the
smart-TV guide. Leaving them behind would split the TV app's docs across two
repos; moving the smart-TV guide would break 19 engine-side references to a
general ScummVM-on-a-TV guide. Decision 7 settles it.

**4. Moved WPs need IDs that can't collide.** If Classics keeps numbering at
WP-146 while this repo also continues at WP-146, two packets share a number.
Decision 9 settles it.

**5. Two rules about Classics decisions meet here.** Jeff kept the vision
page whole (2026-12-02), and Classics decisions are recorded there as
**Decided**. Classics' new `DECISIONS.md` says Phase D moves them into it.
Copying 9 Decided items out of the page would duplicate them; extracting
them would split the page. Decision 10 settles it.

**6. Step 4 is writing, not moving.** "Organize licensing by licensor, with
one rights matrix and one outreach log" sits on top of about 3,000 lines:
`licensing-audit.md` (1,159 lines, already grouped by rights holder),
`licensing-deck.md`, `tlc-catalog-history.md`, the licensing sections of
`tsotc-paid-app.md` and `commercial-strategy.md`, and Carmen's mentions.
Rewriting them would make Phase D a research WP. Decision 11 keeps it to an
index.

**7. The beta-data Worker moves as source only.** Its bindings and secrets
live in Cloudflare, not the repo, so a copy changes nothing that's deployed.
Phase D doesn't deploy it. `wrangler deploy --dry-run` from the new path
proves it still builds.

**8. The TV build reads `/opt/build/tv-app-identity` in WSL, not the repo.**
Moving `tv-app-identity/` changes only where its README says to copy from.
The next TV build after the move (WP-088's) is the check.

## Decisions for Jeff

Jeff accepted all six as recommended on 2026-12-06. The move list and scope
lock already follow them.

3. **Finished TV WPs** (WP-144's Decision 3). **Decided (Jeff,
   2026-12-06):** they stay here as history with their ECs, pre-flights and
   session notes; only open and future TV work moves.
7. **The TV reference docs.** **Decided (Jeff, 2026-12-06):** move `play-internal-testing.md`
   (the Play runbook) and `tv-package-manifest.md` (the delivery format) to
   Classics. Keep `scummvm-smart-tv.md` (a general ScummVM-on-a-TV guide, 19
   references) and the ISO-free study (an engine finding) here; Classics
   links to them.
8. **Game-data packaging, per file.** **Decided (Jeff, 2026-12-06):** the runtime file lists,
   their README and `New-RuntimeFileList.ps1` stay here: they record what the
   engine reads from a disc. `New-GamePackage.ps1` moves, because it builds
   what Classics ships, and it takes the lists' folder as a parameter.
9. **IDs.** **Decided (Jeff, 2026-12-06):** moved WPs and ECs keep their numbers (WP-084,
   WP-085, WP-088, WP-104; EC-007, EC-008, EC-011, EC-015), so every
   existing reference stays true. New Classics work starts its own series
   with a prefix, `CL-001` on, and this repo's WP and EC numbering carries
   on as before.
10. **Where Classics decisions live.** **Decided (Jeff, 2026-12-06):** the vision page moves
    whole, with its **Decided** items in place. Classics' `DECISIONS.md` gets
    one dated line per decision linking to its place on the page, not a
    copy. New decisions go in `DECISIONS.md` in full.
11. **Step 4's scope.** **Decided (Jeff, 2026-12-06):** the licensing pages move whole. Step 4
    adds three things in `docs/licensing/`, all built from what the moved
    pages already say, with no new research and no rewrite of the moved
    pages:
    - an index by licensor (WBD/Hanna-Barbera; HMH/Riverdeep/Veritas for
      TLC; the original developers; Revolution for *Beneath a Steel Sky*;
      TSoTC's CC BY-SA authors; Case File #3; HarperCollins Productions for
      Carmen);
    - one rights matrix, starting from `licensing-audit.md`'s title-by-title
      matrix and extended to every catalog title;
    - one outreach log, newest first.

## Scope lock (for the executing session)

**Writes allowed:**

- `barefootbetters/classics`: the moved files at their homes in §The move
  list; the licensing index, rights matrix and outreach log; section pages
  under `ewiki/content/`; `README.md`, `docs/ai/STATUS.md` and
  `docs/ai/DECISIONS.md`.
- `scooby-engine-private`: stubs at every moved path; removing moved
  non-page files; `private/README.md`; the `carmen-engine-audit.md` stub's
  licensing line.
- This repo: stubs for the moved WPs, ECs, reference docs and scripts;
  WORK_INDEX rows; `docs/work-packets/WP-144-classics-split.md` for outcomes;
  this pre-flight's lessons.

Each repo gets its own branch and PR, which Jeff merges. Order: Classics
first (the new home), then the private repo's stubs, then this repo's. A stub
never lands before the page it points to is on `main`.

**Forbidden:**

- Deploying the beta-data Worker or changing anything in Cloudflare.
- Editing the content of moved pages beyond link rewrites and front matter.
- Splitting the vision page.
- The fork, `engines/terraglyph/`, and any session's open work.
- Phase E's repointing: the second brain, the studio dashboard, README,
  CLAUDE.md and `dashboard.json`.
- Merging any PR without Jeff's yes.

**Exit check before each commit:** `git diff --cached --name-only` is inside
the lists above. Stage explicit paths; never `git add -A`.

## Risks

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| A moved page's links break in its new home | high without the check | med | `Invoke-SiteGates.ps1` strict build and the one-door check on the Classics PR; a live check of every moved page with the `Claude verify` token after merge. |
| Old links (30 public files, earlier PRs, notes) dead-end | med | med | A stub at every old path and a `README.md` in every moved folder; the engine ewiki's strict build runs with the stubs. |
| Two live copies drift | med | med | Payload is removed from the source in the stub PR; pages become stubs, not copies. |
| A session edits a page mid-move | low | med | Re-check open PRs and running sessions in all three repos before each PR; the move PRs land the same day. |
| The beta-data Worker is redeployed by accident | low | high | No deploy in Phase D (finding 7); a dry run only. |
| The TV build loses its identity files | low | high | The build reads WSL's copy (finding 8). The README's copy step is repointed, and WP-088's next build is the check. |
| About 90 MB of art and identity binaries make the Classics repo heavy | certain | low | Same files, same size as in the private repo; no LFS needed at this size. |
| WP numbering collides | med without Decision 9 | low | The `CL-` prefix for new Classics work. |

## Verdict

- [x] **READY TO EXECUTE**, once #398 and classics#1 are merged. Phase C
  is done and merged, step 1 is live, the claim is clean, and Decisions 3 and
  7–11 are answered (Jeff, 2026-12-06), all as recommended, so the move list
  and scope lock stand as written. The draft of this artifact was NOT READY
  on those six decisions alone; Jeff's answers landed in the same PR. Before
  its first PR, the executing session re-checks that #398 and classics#1 are
  merged and re-runs the claim in all three repos.
- [ ] **NOT READY**

Reviewer: Claude (Phase D pre-flight session), for Jeff
Date: 2026-12-05; verdict 2026-12-06

A READY verdict authorizes Phase D only. Phase E needs no pre-flight of its
own unless it locks a new fact.

## After execution — lessons learned

**Lesson: a shortcode can name a page too.** The link rewriter handled
Markdown links, but `commercial-strategy.md` pulls a section of
`tlc-catalog-history` in with `include-section page=`. That isn't a link,
so it kept the old sibling path. The strict build caught it. When moving
pages, search for `page=` and other shortcode parameters as well as links.

**Lesson: look for code that reads another repo's file by path.**
`Publish-BetaGame.ps1` built packages from `git show
origin/main:tools/New-GamePackage.ps1` in the engine repo, so moving that
script would have broken publishing with no error until the next run. Before
moving a file, grep every repo for its path in `git show` and `Join-Path`
calls as well as in links.

**Lesson: count links by parsing them.** The survey's count of 30 links into
`private/tv-app-identity/` was path mentions in text and code spans, not
links. A grep for a path overcounts; parse the Markdown links when sizing the
stubs.

**Lesson: compare blobs after a copy.** 253 of the 260 moved non-page files
match their source blobs exactly; the other 7 are the files edited on
purpose. It's a cheap proof that the export and line-ending normalization
changed nothing.

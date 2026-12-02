---
layout: default
title: "WP-139: Beta game-data hosting, Phase 1"
---

# WP-139: Beta game-data hosting, Phase 1

**Status:** 🚧 Executing (2026-12-02). Claimed by pushing this branch.
**Phase:** 5 (polish & distribution).
**Depends on:** [WP-134](WP-134-gen1-runtime-packages.md) ✅ (the packages);
[WP-085](WP-085-tv-app-pipeline.md) ✅ and [WP-096](WP-096-tv-package-reliability.md) ✅
(the installer, its resume and its manifest, in the fork's test builds).
**Plan:** the private ewiki page *Beta game data on Cloudflare R2* (§Access,
Phase 1), merged 2026-12-02. Jeff approved Phase 1 the same day; that's the
answer to the [ISO-free study's §L.3](../reference/iso-free-execution-feasibility-2026-11-28.md#l-open-questions)
(a Worker gate, not presigned links or Access tokens).
**Companion EC:** — (one session).
**Targets generation(s):** Gen 1 packages; any format-1 package.
**Estimated effort:** one day.

---

## Goal

Host game-data packages for the TV app's test builds on Cloudflare: a private
R2 bucket, read only by a Worker that checks a per-tester key on every
request. Prove it end to end on the TCL 65Q77K with no app change.

## Scope

**In:**

- A private R2 bucket, `scooby-beta-packages`, with no `r2.dev` URL and no
  custom domain of its own.
- A D1 database, `beta-testers`: `testers` (SHA-256 of the key, name, status
  `active` / `suspended` / `revoked`, optional expiry) and `downloads`
  (tester, object, bytes, status, time).
- A Worker, `scooby-beta-data`, on `beta-data.barefootbetters.com`:
  - `GET /m/<key>` returns `manifests/beta.json` with each `url` rewritten to
    `/p/<key>/<id>/<version>/<file>`.
  - `GET /p/<key>/…` streams the object. It sends R2's strong `ETag`, answers
    `Range` with a `206` and the right `Content-Range`, and answers an
    `If-Range` that doesn't match with a `200` and the whole object.
  - Any key that isn't active, whether unknown, malformed or past its expiry,
    gets an empty `404`. The Worker's own logs never hold a key.
- Admin scripts in PowerShell: `New-BetaTester`, `Set-BetaTester`,
  `Get-BetaDownloads`.
- Uploads: *Beneath a Steel Sky* (freeware, from `tv-test-packages`),
  *Showdown* (`showdown-en-aug2001` 1), a test id with a deliberately wrong
  hash, and `manifests/beta.json`.

The Worker and the scripts live in the private repo
(`barefootbetters/scooby-engine-private`, `beta-data/`). This repo keeps the
WP and the result.

**Out:**

- Phase 2: activation codes, device tokens, entitlements and the admin page.
- *Phantom*, which waits on the WP-087 closeout's file-list recheck.
- Any tester outside the studio. Stage 3 waits on the licensing audit.
- App changes.

## Acceptance criteria

These are the plan's eight, run on the TCL with the test build:

1. A known key loads the manifest and installs a package, and the app's
   Verify passes.
2. An unknown key, a malformed key and a bare `/m/` each get an empty `404`,
   on both the manifest and a package URL.
3. Revoking a tester mid-download makes the next manifest load and the resume
   request `404`. A suspended tester restored to `active` works again.
4. A package whose bytes don't match its manifest SHA-256 is refused, and
   nothing is installed.
5. A download cut off resumes: the app logs `HTTP 206` and appends. Replacing
   the object between attempts gets a `200` to `If-Range`, and the download
   starts over.
6. A failed update over the Worker leaves the installed version playable.
7. No key shows up in the Worker's log lines or in the app's shared diagnostic
   log.
8. `Get-BetaDownloads` lists every download above with its tester, object and
   bytes.

Criteria 2 and 5's headers are also checked with `curl` before the TV.

## Pre-flight

- **Account:** the barefootbetters.com zone is on the Cloudflare account that
  wrangler is logged in to, and no `scooby-beta-packages` bucket, `beta-testers`
  database or `beta-data` hostname exists yet.
- **Credentials:** the Worker reads R2 through a binding, so it needs no R2
  token. Uploads use the existing rclone `r2` remote if its key can write the
  new bucket. If it can't, they go through `wrangler`. Neither puts a
  credential in the repo.
- **Reversible:** each resource can be deleted on its own: the bucket, the
  database, the Worker and its custom domain.
- **No game data leaves the account:** the bucket is private, and the only
  key is Jeff's own.

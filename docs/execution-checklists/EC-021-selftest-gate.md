---
layout: default
title: "EC-021: WP-147 self-test gate and command guard run sheet"
---

# EC-021: WP-147 self-test gate and command guard — run sheet

**Paired WP:** [WP-147](../work-packets/WP-147-selftest-gate.md)
**Purpose:** Run WP-147 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** done (2026-12-08). Every step's outcome is recorded below. WP-147 is ✅; criterion 8 was checked in this session, not a fresh one, with Jeff's OK.

Decisions D1–D4 are the WP's, not this sheet's; Jeff decided all four on
2026-12-07, as recommended.

---

## Pre-flight

- [x] WP-147 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork. (`git ls-remote` for
      `*147*` empty in both; no open PR names WP-147; `main @ ece30e5`.)
- [x] D1–D4 decided by Jeff (2026-12-07), recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight [pre-flight-WP-147-2026-12-07](../reference/pre-flight-WP-147-2026-12-07.md),
      verdict READY. It records:
  - the pin `4dcf7db2a1`;
  - the binary identities;
  - the hook's exec form and its `if` filters (F6, F7);
  - `test_script=quit` exiting 0 (F1);
  - the five noise rules (F3);
  - the failure regex (F4);
  - the order for turning on Actions (F8).
- [x] A fork worktree from `tools/New-ForkWorktree.ps1`, branch
      `wp-147-selftest-gate`, pushed as the claim. `C:\dev\scummvm` is
      untouched. (`C:\claude-worktrees\scummvm-wp-147-selftest-gate`, off
      `origin/scooby-engine @ 4dcf7db2a1`; the docs worktree
      `C:\claude-worktrees\scooby-engine\wp-147-selftest-gate`, pushed first.)

## Step 1 — The marker and the runner (time-box: 2:00)

- [x] `debugC(3, kDebugScript, "self-test done");` as the last statement of
      the self-test block, with its comment. Build clean, no new warnings
      (exit 2).
- [x] `tools/Invoke-SelfTest.ps1` per WP §Scope 2–4, with the game paths
      as parameters (F1). Inside `bash -lc` it `cd`s to an explicit path,
      because `CHERE_INVOKING` isn't honoured. It strips the timestamp
      prefix (F2), and criterion (a) is exactly F4's two regexes. It kills
      only the PID it started.
- [x] A run on the pin build, both titles. Record each title's wall time.

**Outcome:** Done 2026-12-07.

- **The marker:** `engines/terraglyph/terraglyph.cpp`, three lines after
  `checkMagnetRooms();`: a two-line comment naming WP-147 and the `debugC`.
  `git diff --stat`: 1 file, 3 insertions. Configure plus build in
  `build-terraglyph` took 3 min 44 s, exit 0. `make.log` has 2 `warning:`
  lines (`gob/dataio.cpp`, `audio/mac/halestorm.cpp`), the pre-flight's
  baseline of 2, neither in `engines/terraglyph/`.
- **The script:** game paths come from `-GameRoot` (a folder with
  `showdown` and `phantom`). It runs the exe as `exec timeout
  --kill-after=15 <s> ./scummvm.exe …` inside `bash -lc`, after a `cd` to the
  exe's folder: coreutils `timeout` signals only its own child, and the
  script's outer guard kills only the shell's own process tree. The diff is
  `git diff --no-index -U0`; a `-` line is (d), a `+` line is added.
- **Run 1** (marker build, seed 147, no baseline): Showdown PASS in 95 s,
  exit 0, 202,505 normalized lines; Phantom PASS in 84 s, exit 0, 200,183
  lines. Both normalized logs end with `self-test done`, after the
  `magnet room check:` summary line.

## Step 2 — The noise floor (time-box: 1:00)

- [x] The same build, a second run. Diff the normalized logs.
- [x] Start from F3's five rules. For each line that still differs, add
      one pattern, with a comment naming what varies. Add nothing
      speculative, and drop any of the five this build doesn't need.
- [x] A third run against the second: `diff.txt` empty, exit 0 (exit 1).
- [x] `-TimeoutSeconds 30`: exit 1, "self-test done missing" (exit 4).

**Outcome:** Done 2026-12-07. Six rules; noise floor 0 on one build and
across two builds.

- **Run 2 against run 1** (same build): Showdown PASS 80 s, Phantom PASS
  86 s, `diff.txt` empty, exit 0.
- **What each rule removes** (run 1 against run 2, each rule left out in
  turn): timestamp about 405,000 (Showdown) / 400,000 (Phantom) lines;
  durations 4 / 6; lip sync 2,530 / 4; `RateConverter_Impl::` 0 / 8;
  magnet `OVER` 0 / 0. In all four runs `magnet core check time:` read
  "the slowest 1 ms", one under the flag, so rule 4 never fired. **Kept
  anyway, a judgment call:** the pre-flight saw it fire on the same source
  under load (F3), and the runner shares Jeff's PC; dropping it would make
  a busy PC turn a clean PR red. Jeff can strike it.
- **Rule 6, the build date, observed:** `base/version.cpp` touched (mtime
  only) and relinked, so build B differs from build A only in the compile
  time. Run 3 (build B, rules 1–5) against run 2 (build A): FAIL, exit 1,
  and `diff.txt` is exactly line 1 in each title, `ScummVM 2026.4.1git (Dec
  7 2026 21:03:38)` → `(… 21:13:17)`. CI compares a base build with a head
  build, so without it every PR fails. Rule 6 rewrites that line's
  parenthesis to `(<build>)`.
- **The third run:** run 4 (build A, all six rules, no baseline) PASS 81 s /
  70 s; run 5 (build B) against run 4: PASS 79 s / 76 s, `diff.txt` 0
  bytes, exit 0. This crosses two builds, which covers the same-build case
  and the CI one.
- **Timeout:** `-Title showdown -TimeoutSeconds 30`: FAIL in 32 s, exit 1;
  `summary.md`: "(c) timed out after 32 s (exit 124)", "(b) self-test done
  missing". `timeout` killed the exe; no `scummvm` process was left.
- **diff.txt carries no local paths:** the script diffs copies named
  `baseline/<title>.log` and `run/<title>.log`, because the CI uploads it.
- **Probe, not adopted:** `SDL_VIDEODRIVER=dummy` exits after 3 s with 23
  lines and no self-test, so it is no fallback for a runner without a
  desktop.

## Step 3 — The command guard (time-box: 1:30)

- [x] `Test-CommandGuard.ps1` with H1–H3 per WP §Scope 9.
- [x] `Test-CommandGuard.Tests.ps1`: at least 30 cases, the three incidents
      among them; all pass locally (exit 7, local half).
- [x] `Install-CommandGuard.ps1`, run twice. `settings.json` has one
      `PreToolUse` entry (matcher `Bash|PowerShell`) with F7's four
      handlers, each with its `if`, in exec form (`pwsh`, `-NoProfile`,
      `-File`, the absolute path) and `timeout: 10`. The `SessionStart`
      hook is intact (exit 9).
- [x] `.github/workflows/hooks.yml`.
- [x] In a fresh session, the live checks of exit 8. Record each command and
      the guard's message. Add F7's two PowerShell forms. If either gets
      through, remove the `if` from the two `PowerShell` handlers, re-run
      them, and record the change. (Run in the executing session after the
      install, not a fresh one: see the outcome.)
- [x] Time a shell call with no `git` (`ls`) and one with `git status`. The
      first should add nothing measurable, the second about 1.8 s (F7).

**Outcome:** Done 2026-12-07, with one reading of H3 and one deviation.

- **Tests:** 49 table cases plus 3 end-to-end runs (JSON on stdin, exit code
  and stderr checked), 52 in all. Local: `52 passed, 0 failed, 52 cases`,
  exit 0. In `hooks.yml` on #409: the same line, job `test` green.
- **Install:** `Install-CommandGuard.ps1` run twice on the real
  `~/.claude/settings.json` (a copy of the old file kept as
  `settings.json.bak`). The second run printed `guard: … is current` and
  `settings: … unchanged`, and the file's hash didn't change. Read back:
  1 `PreToolUse` entry, 4 handlers, ifs `Bash(git *), Bash(gh *),
  PowerShell(git *), PowerShell(gh *)`, each `pwsh -NoProfile
  -NonInteractive -File C:/Users/jjensen/.claude/hooks/Test-CommandGuard.ps1`,
  `timeout: 10`; `SessionStart` still `node
  C:/Users/jjensen/.claude/hooks/worktree-hooks-path-guard.mjs`.
- **Live checks** (the hook as Claude Code ran it; each blocked line is the
  incident's command with `--dry-run` added, so a miss would have changed
  nothing):

  | Tool | Command (cwd) | Result |
  |---|---|---|
  | Bash | `cd /c/dev/scooby-engine && git add -A --dry-run && git commit --dry-run -m "live check"` | Blocked, H1: "`git add -A --dry-run` in the shared checkout C:\dev\scooby-engine. Peer sessions switch its branch…" |
  | Bash | `cd /c/claude-worktrees/scummvm-wp-147-selftest-gate && gh pr view 46` | Blocked, H2: "`gh pr view 46` without -R in the fork checkout … Add -R barefootbetters/scummvm…" |
  | Bash | `git push --dry-run origin --delete wp-147-selftest-gate` (docs worktree; #409 open) | Blocked, H3: "barefootbetters/terraglyph-engine has an open PR with the head 'wp-147-selftest-gate'. Deleting the branch closes that PR…" |
  | PowerShell | `Set-Location C:\dev\scooby-engine; git add -A --dry-run` | Blocked, H1 (F7's form) |
  | PowerShell | `cd C:\claude-worktrees\scummvm-wp-147-selftest-gate; gh pr view 1` | Blocked, H2 (F7's form) |
  | Bash | `git add -A` in the docs worktree | Allowed |
  | Bash | `gh pr view 12 -R barefootbetters/scummvm --json number,state` | Allowed: `#12 OPEN` |
  | Bash | `git push --dry-run origin --delete claude/activity-detection` (its PR MERGED) | Allowed: `- [deleted]` (dry run; `ls-remote` shows the branch still there) |

  Both PowerShell forms were blocked, so the `PowerShell(...)` `if` filters
  stay.
- **Timing:** the guard as the hook runs it (`pwsh -NoProfile
  -NonInteractive -File`, JSON for `git status` on stdin) took 1,985, 2,010,
  2,024, 1,891 and 1,975 ms, mean 1,977; a bare `pwsh -Command 'exit 0'`
  1,749 ms. A shell call with no `git`/`gh` matches no `if` and starts no
  process: `cd /c/dev/scooby-engine && "$(which git)" add -A --dry-run`,
  which the guard would block as H1, ran (exit 0), so the guard didn't start
  for it. That is also the filter's limit, written into `self-test.md`.
- **H3 and closed PRs (a reading of the WP):** WP §Scope 9 says block "while
  a PR with that head isn't `MERGED`", but Step 4 and exit criterion 3 delete
  the throwaway PR's branch once it reads `CLOSED`, and the incident was an
  open PR closed by the delete. The guard blocks while a PR with that head
  is **open** (or the state can't be read); a closed PR's branch can be
  deleted. Jeff can tighten it to merged-only if he wants Step 4's delete
  done by hand.
- **Deviation: not a fresh session.** The session prompt has no spawned
  sessions, so the live checks ran in the executing session, after the
  install. F6's "edits are normally picked up mid-session" held: the first
  `gh pr view 1` after the install was blocked. A fresh-session re-run is
  Jeff's to do if he wants it (the same eight commands).

## Step 4 — The runner and the workflow (time-box: 1:30)

- [x] **Turning on Actions, in pre-flight F8's order** (exit 6):
  1. Set the approval policy to `all_outside_collaborators`.
  2. Make sure no fork PR branch is being pushed or edited.
  3. Jeff enables Actions in the fork's Actions tab.
  4. Within the same minute, `gh workflow disable` both "Close PRs if the
     author has not read and followed AI-GUIDELINES.md" and `CI`.
  5. `gh workflow list --all` shows both `disabled_manually`.

  Nothing touching `terraglyph-selftest.yml` is pushed before this box is
  checked.
- [x] (as D5 changed it) Jeff registers the runner: a service under a dedicated account, with
      the labels `self-hosted`, `windows` and `terraglyph-gamedata`. That
      account gets read access to the two game folders, or the script's
      game paths point at a copy it owns.
- [x] (as D6 changed it) `terraglyph-selftest.yml` per WP §Scope 6, in the fork PR with the
      marker.
- [x] A push to `scooby-engine` saves its baseline on the runner. Check the
      directory for the SHA.
- [x] A clean PR: green (exit 5).
- [x] (as D6 changed it: an **accept** run, not the label) A throwaway PR that changes one check's expectation: red, the line
      named in `summary.md`. Then Jeff adds `selftest-change-ok`, the job
      re-runs, and it goes green. Close the PR and delete its branch, but
      only once `gh pr view N -R barefootbetters/scummvm --json state` reads
      `CLOSED` (exit 3).
- [x] Jeff adds `terraglyph-selftest` as a required check on `scooby-engine`
      (exit 5).

**Outcome (in progress, 2026-12-08):**

- **F8, in order (2026-12-07).** The approval policy was set first, as
  `all_external_contributors`. `all_outside_collaborators` is not a value
  the API takes; it returned 422. Jeff enabled Actions. Within the same
  minute both upstream workflows were disabled, and `gh workflow list --all`
  read `disabled_manually` for both. Upstream's #12 was still OPEN
  afterwards, untouched. Nothing touching the workflow was pushed before
  that.
- **The runner, per D5.** There is no service and no dedicated account,
  because the laptop has no admin. `config.cmd --unattended` then `run.cmd`
  run as Jeff, with the runner name `jeff-pc-terraglyph` and labels
  `self-hosted`, `windows` and `terraglyph-gamedata`. The game data is a
  copy in `C:\terraglyph-ci\games`, and its hashes match the pre-flight's
  table.
- **The workflow, per D6.** It runs on pushes and by hand, never on
  `pull_request`, and an **accept** input replaces the label. It went in
  the fork PR with the marker (#98, `8aeb281950`). Jeff created the
  `selftest-change-ok` label under §Scope 6 and deleted it once D6 dropped
  it. Repository variable `TERRAGLYPH_TOOLS_REF` = `wp-147-selftest-gate`,
  until this repo's PR merges.
- **#98's own check: green.** This was run 47997844810, attempt 2, a push
  on `wp-147-selftest-gate`. The base `4dcf7db2a1` predates the marker, so
  there was no baseline and (a)–(c) only: *Showdown* PASS in 70 s
  (202,505 lines) and *Phantom* PASS in 73 s (200,183), with an empty
  `diff.txt`. Attempt 1 was cancelled during the first build, which ran
  9 min including about 4 min of checkouts. Its build folder carried over,
  so attempt 2's `make` took 8 s and the whole job took 5 min 46 s.
- **Branch protection (Jeff's go, 2026-12-08).** `scooby-engine` now
  requires the check `terraglyph-selftest`, which GitHub tied to the
  GitHub Actions app (`app_id` 15368). `strict` is off, `enforce_admins` is
  off, and there is no review rule. The API read it back that way. #98 then
  read `CLEAN`, and Jeff merged it as `5e90d94ed4`.
- **The baseline.** The push run on `scooby-engine` (48093862644) passed:
  *Showdown* in 75 s and *Phantom* in 72 s. It logged
  `Baseline saved: C:\terraglyph-ci\baselines\5e90d94ed4…`. The folder
  holds `showdown.normalized.log` (14,054,743 bytes) and
  `phantom.normalized.log` (14,034,425).
- **A clean PR: green.** Throwaway fork #102 changed only a comment beside
  the marker. Run 48096674101 compared it with the `5e90d94ed4` baseline:
  *Showdown* PASS in 99 s and *Phantom* in 88 s, 0 lines removed, changed
  or added, and a 0-byte `diff.txt`. The PR read `CLEAN`. It was closed,
  and its branch was deleted once the PR read `CLOSED`.
- **A planted regression: red.** Throwaway fork #100 changed one target in
  `checkMusicFade()` (`fadeMusic(90, …)` to `80`). Run 48094197046 failed
  on (d) in both titles. `summary.md` listed the 7 missing or changed lines
  (`music fades down to 90%…`, `fade check down 90/2: …` and the five after
  them) and the 7 added. `diff.txt` is that one 7-line hunk, right after
  `accusation check: done`. The PR read `BLOCKED`.
- **Accepting it: a gap, then a fix.** Jeff ran the workflow by hand with
  **accept** (48099252320). It passed with the 7 lines listed, but #100
  stayed `BLOCKED`. GraphQL showed the PR's required context is only the
  push run's check run; a `workflow_dispatch` check on the same commit
  doesn't count. Fork #103 fixes it. A passing accept run writes
  `C:\terraglyph-ci\accepted\<sha>.txt` (who, which run, when). A
  GitHub-hosted job with `actions: write` then re-runs the commit's push
  check. The re-run reads the record and passes with `-AcceptChanges`.
  Concurrency is now per event. #103's own check was green (48101904715).
  The fix was cherry-picked onto #100 (`1e2bf0a6ae`), whose push check went
  red again (48101971767). Jeff ran **accept** again (48105332826): both
  jobs succeeded, and the push check's attempt 2 logged "this commit's
  changed lines were accepted (by barefootbetters in run 48105332826…)" and
  passed. #100 read `CLEAN`.
- **Cleanup.** #100 and #102 were closed. Each branch was deleted from the
  fork only after `gh pr view N --json state` read `CLOSED`. The first try
  at #100 put the close and the delete in one command, and the command
  guard blocked it (H3), because the PR was still open when the command was
  checked. That is H3 working live. Both throwaway worktrees are removed.

## Step 5 — Records and close (time-box: 0:30)

- [x] `docs/reference/self-test.md`.
- [x] The [wp-lifecycle](../reference/wp-lifecycle.md) §Execution Definition
      of Done line.
- [x] WP-147 §Result, the WORK_INDEX row ✅, and this sheet's status.
- [x] The strict wiki build passes (exit 10).

**Outcome (2026-12-08):**

- `self-test.md` covers running the test locally, the verdict, the six
  normalizing rules and their whys, the CI check, accepting a change
  (rewritten for #103's re-run), the runner being off, and the command
  guard.
- The lifecycle line names the fork PR's `terraglyph-selftest` check, or
  an **accept** run, as an engine packet's self-test evidence.
- WP-147 §Result has the evidence for each criterion, and the pre-flight's
  §Lessons learned is written.
- #409's `build` check is the strict wiki build
  (`Invoke-WikiGates -PanicOnWarning`), and it passes on the final commit.
- Left for Jeff: merge fork #103 and #409. Then delete the variable
  `TERRAGLYPH_TOOLS_REF`, so CI takes the script from `main`. Both
  worktrees are removed after both PRs read MERGED.

---

## Definition of done

Every step's outcome is recorded, every WP-147 exit criterion is met with
its evidence, and the fork PR and this repo's PR are merged.

## Out-of-scope captures

- The self-test has no movie coverage on these game copies (pre-flight F5).
- There are no golden images; the gate compares log lines only.
- D5 and D6 are in WP-147 and here, not in DECISIONS.md, which is outside
  the scope lock. Log them there in a later docs change if wanted.
- The skipped `rerun-push-check` job shows on push runs as a neutral check.
  It doesn't block.

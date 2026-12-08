---
layout: default
title: "EC-021: WP-147 self-test gate and command guard run sheet"
---

# EC-021: WP-147 self-test gate and command guard — run sheet

**Paired WP:** [WP-147](../work-packets/WP-147-selftest-gate.md)
**Purpose:** Run WP-147 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not started. Pre-flight READY 2026-12-07.

Decisions D1–D4 are the WP's, not this sheet's; Jeff decided all four on
2026-12-07, as recommended.

---

## Pre-flight

- [ ] WP-147 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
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
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1`, branch
      `wp-147-selftest-gate`, pushed as the claim. `C:\dev\scummvm` is
      untouched.

## Step 1 — The marker and the runner (time-box: 2:00)

- [ ] `debugC(3, kDebugScript, "self-test done");` as the last statement of
      the self-test block, with its comment. Build clean, no new warnings
      (exit 2).
- [ ] `tools/Invoke-SelfTest.ps1` per WP §Scope 2–4, with the game paths
      as parameters (F1). Inside `bash -lc` it `cd`s to an explicit path,
      because `CHERE_INVOKING` isn't honoured. It strips the timestamp
      prefix (F2), and criterion (a) is exactly F4's two regexes. It kills
      only the PID it started.
- [ ] A run on the pin build, both titles. Record each title's wall time.

**Outcome:**

## Step 2 — The noise floor (time-box: 1:00)

- [ ] The same build, a second run. Diff the normalized logs.
- [ ] Start from F3's five rules. For each line that still differs, add
      one pattern, with a comment naming what varies. Add nothing
      speculative, and drop any of the five this build doesn't need.
- [ ] A third run against the second: `diff.txt` empty, exit 0 (exit 1).
- [ ] `-TimeoutSeconds 30`: exit 1, "self-test done missing" (exit 4).

**Outcome:**

## Step 3 — The command guard (time-box: 1:30)

- [ ] `Test-CommandGuard.ps1` with H1–H3 per WP §Scope 9.
- [ ] `Test-CommandGuard.Tests.ps1`: at least 30 cases, the three incidents
      among them; all pass locally (exit 7, local half).
- [ ] `Install-CommandGuard.ps1`, run twice. `settings.json` has one
      `PreToolUse` entry (matcher `Bash|PowerShell`) with F7's four
      handlers, each with its `if`, in exec form (`pwsh`, `-NoProfile`,
      `-File`, the absolute path) and `timeout: 10`. The `SessionStart`
      hook is intact (exit 9).
- [ ] `.github/workflows/hooks.yml`.
- [ ] In a fresh session, the live checks of exit 8. Record each command and
      the guard's message. Add F7's two PowerShell forms. If either gets
      through, remove the `if` from the two `PowerShell` handlers, re-run
      them, and record the change.
- [ ] Time a shell call with no `git` (`ls`) and one with `git status`. The
      first should add nothing measurable, the second about 1.8 s (F7).

**Outcome:**

## Step 4 — The runner and the workflow (time-box: 1:30)

- [ ] **Turning on Actions, in pre-flight F8's order** (exit 6):
  1. Set the approval policy to `all_outside_collaborators`.
  2. Make sure no fork PR branch is being pushed or edited.
  3. Jeff enables Actions in the fork's Actions tab.
  4. Within the same minute, `gh workflow disable` both "Close PRs if the
     author has not read and followed AI-GUIDELINES.md" and `CI`.
  5. `gh workflow list --all` shows both `disabled_manually`.

  Nothing touching `terraglyph-selftest.yml` is pushed before this box is
  checked.
- [ ] Jeff registers the runner: a service under a dedicated account, with
      the labels `self-hosted`, `windows` and `terraglyph-gamedata`. That
      account gets read access to the two game folders, or the script's
      game paths point at a copy it owns.
- [ ] `terraglyph-selftest.yml` per WP §Scope 6, in the fork PR with the
      marker.
- [ ] A push to `scooby-engine` saves its baseline on the runner. Check the
      directory for the SHA.
- [ ] A clean PR: green (exit 5).
- [ ] A throwaway PR that changes one check's expectation: red, the line
      named in `summary.md`. Then Jeff adds `selftest-change-ok`, the job
      re-runs, and it goes green. Close the PR and delete its branch, but
      only once `gh pr view N -R barefootbetters/scummvm --json state` reads
      `CLOSED` (exit 3).
- [ ] Jeff adds `terraglyph-selftest` as a required check on `scooby-engine`
      (exit 5).

**Outcome:**

## Step 5 — Records and close (time-box: 0:30)

- [ ] `docs/reference/self-test.md`.
- [ ] The [wp-lifecycle](../reference/wp-lifecycle.md) §Execution Definition
      of Done line.
- [ ] WP-147 §Result, the WORK_INDEX row ✅, and this sheet's status.
- [ ] The strict wiki build passes (exit 10).

**Outcome:**

---

## Definition of done

Every step's outcome is recorded, every WP-147 exit criterion is met with
its evidence, and the fork PR and this repo's PR are merged.

## Out-of-scope captures

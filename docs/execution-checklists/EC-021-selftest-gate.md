---
layout: default
title: "EC-021: WP-147 self-test gate and command guard run sheet"
---

# EC-021: WP-147 self-test gate and command guard — run sheet

**Paired WP:** [WP-147](../work-packets/WP-147-selftest-gate.md)
**Purpose:** Run WP-147 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not started.

Decisions D1–D4 are the WP's, not this sheet's; Jeff decided all four on
2026-12-07, as recommended.

---

## Pre-flight

- [ ] WP-147 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1–D4 decided by Jeff (2026-12-07), recorded in the WP and
      [DECISIONS.md](../ai/DECISIONS.md).
- [ ] Pre-flight artifact `pre-flight-WP-147-<date>.md`, verdict READY. It
      records:
  - the fork pin;
  - the binary identities for *Showdown* and *Phantom*;
  - how a `PreToolUse` hook's command resolves on Windows (which shell runs
    it, and whether `pwsh -File <path>` needs an absolute path);
  - whether `test_script=quit` ends the process with exit 0 after the
    self-test block.
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1`, branch
      `wp-147-selftest-gate`, pushed as the claim. `C:\dev\scummvm` is
      untouched.

## Step 1 — The marker and the runner (time-box: 2:00)

- [ ] `debugC(3, kDebugScript, "self-test done");` as the last statement of
      the self-test block, with its comment. Build clean, no new warnings
      (exit 2).
- [ ] `tools/Invoke-SelfTest.ps1` per WP §Scope 2–4. It kills only the PID
      it started.
- [ ] A run on the pin build, both titles. Record each title's wall time.

**Outcome:**

## Step 2 — The noise floor (time-box: 1:00)

- [ ] The same build, a second run. Diff the normalized logs.
- [ ] For each line that differs, add one noise pattern, with a comment
      naming what varies. Add nothing speculative.
- [ ] A third run against the second: `diff.txt` empty, exit 0 (exit 1).
- [ ] `-TimeoutSeconds 30`: exit 1, "self-test done missing" (exit 4).

**Outcome:**

## Step 3 — The command guard (time-box: 1:30)

- [ ] `Test-CommandGuard.ps1` with H1–H3 per WP §Scope 9.
- [ ] `Test-CommandGuard.Tests.ps1`: at least 30 cases, the three incidents
      among them; all pass locally (exit 7, local half).
- [ ] `Install-CommandGuard.ps1`, run twice. `settings.json` has one
      `PreToolUse` entry and its `SessionStart` hook (exit 9).
- [ ] `.github/workflows/hooks.yml`.
- [ ] In a fresh session, the live checks of exit 8. Record each command and
      the guard's message.

**Outcome:**

## Step 4 — The runner and the workflow (time-box: 1:30)

- [ ] Jeff: enable Actions on the fork, register the runner (service,
      dedicated account, labels), and turn on "Require approval for all
      outside collaborators" (exit 6). Disable upstream's workflows per D3.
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

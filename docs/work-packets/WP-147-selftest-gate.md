---
layout: default
title: "WP-147: The self-test gates every fork PR, and three session rules become hooks"
---

# WP-147: The self-test gates every fork PR, and three session rules become hooks

**Status:** ✅ Done (2026-12-08), [§Result](#result). Criterion 8 was checked in the executing session, not a fresh one; Jeff accepted the deviation. [Pre-flight](../reference/pre-flight-WP-147-2026-12-07.md) READY 2026-12-07. D1–D4 [decided](#decisions) by Jeff that day, as recommended, and D5–D6 during execution.
**Phase:** 5 (tooling that serves every later packet)
**Depends on:** WP-144 ✅ (the fork's `scooby-engine` branch is engine-only),
WP-130 ✅ (the `test_script` driver and its `quit` verb)
**Unblocks:** a required self-test check on fork PRs; cold reviews that read
the CI's log and diff instead of a session's summary; the Classics repo
reusing the gate
**Companion EC:** [EC-021](../execution-checklists/EC-021-selftest-gate.md)
**Pre-flight:** Yes. The packet commits tool scripts under `tools/**`, adds a
line to `engines/terraglyph/terraglyph.cpp` and adds a workflow to the fork.
**Targets generation(s):** Gen 1, *Showdown* and *Phantom*, the only titles
with a self-test. The runner and the hooks don't depend on the generation.
**Estimated effort:** Two sessions, about 6½ hours (EC-021's time-boxes).

---

## Goal

Two things that a person or a session now does from memory become checks a
machine runs:

- **The self-test runs on every fork PR** and on every push to the fork's
  `scooby-engine` branch. A committed script builds the engine, runs both
  titles' self-test, compares the result with the base commit's run and
  fails the check on any failed check line, a missing end-of-test marker, a
  crash or a changed line.
- **Three rules that sessions have broken become hooks.** A `PreToolUse` hook
  blocks `git add -A` in a shared checkout, a `gh pr`/`gh issue` without
  `-R` in a fork checkout, and deleting a remote branch whose PR isn't
  merged.

## Background

**The self-test is the gate, but only a person runs it.** Every engine packet
since WP-010 adds checks to the self-test block (`terraglyph.cpp:132–160`, 24
`check…()` calls under `debugChannelSet(3, kDebugScript)`), and each packet's
gate is "the self-test passes and matches the baseline". Each session runs it
by hand:

- [EC-016](../execution-checklists/EC-016-hotspot-magnet-core.md) Step 3
  records it plainly: "the fork has no CI. The gate was the self-test and a
  cold review."
- The script that ran it wasn't committed. EC-016's out-of-scope captures:
  "Script local; noted for whoever runs the self-test next."
- The fork's Actions have never run. `ci.yml` (upstream's) triggers on
  `[push, pull_request]`, but `gh api repos/barefootbetters/scummvm/actions/workflows`
  returns `total_count: 0` (checked 2026-12-07). GitHub keeps a fork's
  workflows off until someone enables them in the fork's Actions tab.
- Turning them on wouldn't test the engine anyway. Upstream's `ci.yml`
  builds default engines only, and `configure.engine` sets TerraGlyph's
  build-by-default to `no`. That was WP-144's finding when
  [Decision 5](WP-144-classics-split.md#decisions-for-jeff) (Jeff, 2026-12-05) deferred
  the fork's Actions "until an upstream offer is near". This packet asks to
  turn them on earlier, for a workflow of its own that does build the engine.
  See D3.

The recipe for a run that a script can repeat is known. Each piece was found
by an earlier session:

- `--debuglevel=11`, because `--debugflags=script` doesn't turn the channels on
  in this launch path.
- `enable_unsupported_game_warning=false` in `[scummvm]`, or the
  `ADGF_UNSTABLE` warning blocks a headless run.
- `--logfile=<Windows path>`. Stdout is lost when the process is killed.
- Launch from the MSYS2 UCRT64 shell. From Git Bash the exe exits with 127.
- `random_seed=<n>` in `[scummvm]`. Unseeded, the villain and clue draws make
  about 6,000 lines differ. Seeded, only lip-sync timing jitter is left
  (found in WP-140, 2026-12-02).
- Kill a run by its own PID, never by image name. Other sessions may have a
  ScummVM open.

What's missing is a way for a script to know the test ended. Today a run
stops when a person sees the last check's line, and the last check changes
whenever a packet adds one.

**Three corrections live only as notes to sessions.** Each one cost a
cleanup:

| Date | What happened | The rule a session now has to remember |
|---|---|---|
| 2026-11-22 | `git add -A && git commit` in `C:\dev\scooby-engine` committed onto a peer session's branch, after it switched the shared checkout, and swept up that session's unstaged edit | Never `git add -A` in a shared checkout; commit in a worktree |
| 2026-11-30 | A bare `gh pr view 46` in a fork worktree resolved to upstream's PR #46, a 2011 patch, because fork checkouts carry an `upstream` remote | Pass `-R barefootbetters/scummvm` to every `gh pr`/`gh issue` in a fork checkout |
| 2026-12-01 | A cleanup script printed `OPEN` for two PRs and still deleted their head branches; GitHub closed both PRs | Delete a PR's head branch only when its state is `MERGED` |

Each rule can be checked against the command text, so a hook can enforce it
whatever a session has read.

**Hooks go in at user level.** Claude Desktop loads a project's hooks from
the canonical checkout. `C:\dev\scooby-engine` is shared, and peer sessions
switch its branch, so a hook committed to `.claude/settings.json` would come
and go with that branch. Legendary Arena hit the same problem and moved its
guard to a user-level hook (`~/.claude/hooks/worktree-hooks-path-guard.mjs`,
legendary-arena D-24643). This packet keeps the guard's source and tests in
the repo and installs a copy at user level.

**Not a duplicate of WP-146.** [WP-146](WP-146-ai-gameplay-agent.md)'s agent
checks its own clicks against the engine log, but it is a player and a
recorder, not a gate on changes. The supersession check found nothing else.

## Scope

### In scope

**Part A: the runner**

1. **An end-of-test marker.** One line in `terraglyph.cpp`, the last
   statement in the `kDebugScript` self-test block:
   `debugC(3, kDebugScript, "self-test done");`, with a comment naming this
   WP. No other engine change.
2. **`tools/Invoke-SelfTest.ps1`** (PowerShell 7). Parameters:
   - `-ScummVM`: the built exe.
   - `-Title showdown|phantom|all`, default `all`.
   - `-Baseline`: a directory of earlier normalized logs, or none.
   - `-OutDir`.
   - `-Seed`, default fixed and named in the script.
   - `-TimeoutSeconds`, default 900.

   For each title it:
   1. Writes a temporary config: `[scummvm]` with
      `enable_unsupported_game_warning=false` and `random_seed`, and the title's
      game domain copied from the runner's own ScummVM config, plus
      `test_script=quit`.
   2. Launches through the UCRT64 shell with `--config`, `--debuglevel=11` and
      `--logfile`.
   3. Waits for exit, or kills its own PID at the timeout.
3. **Normalizing.** The script keeps the log up to `self-test done`, then
   removes run-to-run noise with a named list of patterns, each with a
   comment saying why it is noise: timings in `ms`/`µs`, and the lip-sync
   jitter lines WP-140 found. The list starts with only the patterns that
   step 2 of EC-021 shows are needed.
4. **The verdict.** Exit code 1, with the reason in `summary.md`, when any of
   these happens:
   - (a) A line contains `FAIL`, or reports a non-zero `N failed`.
   - (b) `self-test done` is missing.
   - (c) The process timed out or exited non-zero.
   - (d) A baseline line is missing or changed.

   Added lines are listed in `summary.md` and don't fail the run, because new
   checks add lines. `-AcceptChanges` reports (d) without failing.

   Outputs: `summary.md`, `diff.txt`, the normalized log and the raw log.

**Part B: CI on the fork**

5. **A self-hosted runner** on Jeff's PC, with the labels `self-hosted`,
   `windows` and `terraglyph-gamedata`. It runs as a Windows service under a
   dedicated local account that can read the game data and MSYS2 but not
   Jeff's profile.
6. **`.github/workflows/terraglyph-selftest.yml`** on the fork's
   `scooby-engine` branch. It runs on `pull_request` to `scooby-engine` and on
   `push` to it, and only when the PR's head repo is the fork itself.
   - The job carries
     `if: github.event_name == 'push' || github.event.pull_request.head.repo.full_name == github.repository`.
     A PR from another fork (for example monyarm's #12) never runs code on
     the runner. The fork's Actions setting "Require approval for all outside
     collaborators" is on as a second lock.
   - It checks out the fork at the PR head, and the docs repo's `tools/` at
     `main`, so CI and a local run use the same script.
   - It builds out of tree with `--enable-engine=terraglyph`, in a build
     directory the runner keeps between jobs.
   - **The baseline.** A push to `scooby-engine` saves its normalized logs on
     the runner under the commit SHA. A PR compares with its base SHA's logs.
     If they're missing, it builds and runs the base first.
   - It uploads `summary.md` and `diff.txt` as artifacts, kept for 14 days.
     The raw and normalized logs stay on the runner: they quote the games'
     room, object and clue names.
   - If the PR carries the label `selftest-change-ok`, the job passes
     `-AcceptChanges`. Jeff adds the label when a packet changes check lines
     on purpose, so an intended change is a recorded decision.
7. **Required check.** The job is a required status check in the branch
   protection on the fork's `scooby-engine` branch.
8. **The fork's Actions on.** Jeff enables them in the fork's Actions tab.
   Upstream's workflows are disabled with `gh workflow disable`, per D3.

**Part C: the hooks**

9. **`tools/hooks/Test-CommandGuard.ps1`**, a `PreToolUse` hook for the `Bash`
   and `PowerShell` tools. It reads the hook's JSON from stdin and finds the
   directory the command acts on: the hook's `cwd`, changed by a leading
   `cd <path> &&`, `Set-Location <path>;` or `git -C <path>`. It blocks
   (exit 2, the reason on stderr) when:
   - **H1:** `git add -A`, `--all` or `.`, or `git commit -a`/`--all`, acts on a
     shared checkout (`C:\dev\scooby-engine` or `C:\dev\scummvm`). The same
     commands in a worktree are allowed.
   - **H2:** `gh pr`, `gh issue`, `gh run`, `gh workflow` or `gh release`
     without `-R`/`--repo` acts on a checkout whose `origin` is
     `barefootbetters/scummvm`.
   - **H3:** a remote branch delete, while a PR with that head isn't `MERGED`.
     The delete commands it recognizes:
     - `git push <remote> --delete`/`-d <branch>`
     - `git push <remote> :<branch>`
     - `gh api -X DELETE …/git/refs/heads/<branch>`

     `gh pr merge --delete-branch` is allowed, because it merges first.

     If the PR state can't be read, the delete is blocked, with a message to
     check the state and delete by hand.

   For H1 and H2 the guard fails open. A command it can't parse is allowed,
   and an error in the guard itself is noted on stderr and allowed.
10. **`tools/hooks/Test-CommandGuard.Tests.ps1`.** At least 30 table-driven
    cases. Each gives a command, a `cwd` and an expected allow or block. They
    include the three incidents above as written. A stub stands in for the PR
    lookup, so the tests run offline. Plain PowerShell, no Pester dependency.
11. **`tools/hooks/Install-CommandGuard.ps1`.** It copies the guard to
    `~/.claude/hooks/` and adds a `PreToolUse` entry (matcher
    `Bash|PowerShell`) to `~/.claude/settings.json`. Per the pre-flight's
    F7, that entry holds four handlers filtered by `if` (`git *` and `gh *`
    for each tool), so the guard starts only for those commands. Running it again changes
    nothing, and it keeps the existing `SessionStart` hook and every other
    key.
12. **`.github/workflows/hooks.yml`** in this repo. It runs the tests with
    `pwsh` on `ubuntu-latest` for PRs that touch `tools/hooks/**`.

**Part D: records**

13. **`docs/reference/self-test.md`.** How to run the self-test locally, what
    the CI check does, what each verdict means, how to accept an intended
    change, and how to install the hooks.
14. **[wp-lifecycle](../reference/wp-lifecycle.md) §Execution Definition of
    Done.** For engine packets, the fork PR's `terraglyph-selftest` check is
    green, or Jeff labelled it `selftest-change-ok`. That replaces a
    hand-run self-test as the evidence.

### Out of scope

- **Comparing `shot` screenshots with golden images.** The `test_script`
  `shot` verb takes pictures that nothing compares. A later packet, once this
  gate runs.
- **Cold reviews that read the CI artifacts** in place of the session's EC
  outcome. That is a change to how reviews are briefed, made once the
  artifacts exist.
- **Thinner pre-flight artifacts** now that a check guards the baseline.
  Jeff's call, after the gate has run for a while.
- **Gen 2 and Gen 3 titles.** They have no self-test yet. The script takes a
  title list, so they join when their self-tests exist.
- **Upstream's multi-platform builds** (`ci.yml`) on the fork. See D3.
- **The Classics repo.** It gets H2 and H3 for free, because the hook is
  user-level. Its own self-test gate is a Classics packet.
- **The TV and Android builds.** They are Classics' now (WP-144).
- **The memory notes behind H1–H3.** They stay, because they explain the
  why. The hook is what enforces them.

## Decisions

**Decided (Jeff, 2026-12-07: "Yes, recommended"):** the recommended option in each, as below.
Each one is also logged in [DECISIONS.md](../ai/DECISIONS.md).

- **D1: where the runner script lives.** **Decided:** this repo's `tools/`,
  next to `New-ForkWorktree.ps1`. The workflow checks it out at `main`, so a
  local run and CI use one script, and a change to it is reviewed here.
  *Not taken:* in the fork, next to the workflow. That pins the script to
  the engine commit, but it adds non-engine files to a branch WP-144 made
  engine-only.
- **D2: hook level.** **Decided:** user level, installed from the repo (see
  §Background). *Not taken:* project `.claude/settings.json`, which comes
  and goes with whatever branch the shared checkout is on.
- **D3: the fork's Actions now, ahead of WP-144 Decision 5's "until an
  upstream offer is near".** **Decided:** turn Actions on for
  `terraglyph-selftest` alone, and disable upstream's `CI` (`ci.yml`) and
  `check-commit-authors` on the fork. Those two would build every platform on
  every push to every branch, including `master` syncs, and never build the
  engine (the reason behind Decision 5). They come back when an upstream offer
  is near, as Decision 5 has it. *Not taken:* keeping Decision 5 as it
  stood, which would have held Part B back.
- **D4: required check, on Jeff's PC.** **Decided:** required, with the
  runner on the main PC. While the PC is off, a PR waits; queued jobs expire
  after 24 hours and are re-run. *Not taken:* informative only, or a
  dedicated machine.

**Decided during execution (Jeff, 2026-12-07; logged in [DECISIONS.md](../ai/DECISIONS.md) on 2026-12-08):**

- **D5: the runner runs as Jeff, on the work laptop.** The laptop has no
  admin rights, so §Scope 5's Windows service under a dedicated account
  can't be installed. **Decided:** register the runner without a service
  (`config.cmd --unattended`, then `run.cmd`) under Jeff's own account.
  Jobs run only while `run.cmd` is open. *Not taken:* another PC with admin,
  set up as §Scope 5 has it; or deferring the runner.
- **D6: pushes only, never `pull_request`.** Found when the runner page
  warned against self-hosted runners on a public repository: a
  `pull_request` run takes the workflow file from the PR itself, so a PR
  from another fork could rewrite `terraglyph-selftest.yml`, drop its `if:`
  and run its own code on the runner, which under D5 is Jeff's account.
  §Scope 6's `if:` was never a lock; the approval click was the only one.
  **Decided:** the workflow runs on pushes to the fork's own branches (not
  `master` or `classics`) and by hand. A push compares with its merge-base
  on `scooby-engine`. An intended change is accepted by a manual run with
  **accept** ticked, in place of the `selftest-change-ok` label. That run
  records the acceptance and re-runs the commit's push check, because a PR
  counts only the push check (found in EC-021 Step 4, fork #103). The check
  lands on the pushed commit, the PR's head, so it still gates PRs from the
  fork's branches; a PR from another fork starts nothing until its branch is
  pushed to the fork. *Not taken:* keep `pull_request` and rely on the
  approval policy alone; or drop the CI half for now.

## Dependencies

- **Fork pin:** `scooby-engine` at or after `4dcf7db2a1` (WP-144's engine-only
  merge). Pre-flight records the actual pin.
- **Game data:** *Showdown* and *Phantom* installed where the runner's
  ScummVM config points. Their identities are in the pre-flight's binary
  table.
- **MSYS2 UCRT64** at `C:\msys64`, with the build toolchain the fork
  worktrees already use.
- **GitHub:** admin on `barefootbetters/scummvm`, for Actions, the runner,
  branch protection and the label.
- **Tools:** `pwsh` 7 and `gh`.

## Exit criteria

1. **Zero noise floor.** `Invoke-SelfTest.ps1` run twice on the pin, both
   titles, gives an empty `diff.txt` and exit 0. The noise patterns used are
   listed in `self-test.md`.
2. **The engine change is the marker.** `git diff` on the fork is the
   `self-test done` line and its comment, and both titles' logs end the
   self-test with it.
3. **A planted regression fails.** A throwaway fork PR that changes one
   check's expected value gets a red `terraglyph-selftest` check, and
   `summary.md` names the changed line. With `selftest-change-ok` added and
   the job re-run, it goes green. The PR is closed and its branch deleted
   after both runs.
4. **A crash fails.** A run with `-TimeoutSeconds` shorter than the
   self-test gives exit 1 with "self-test done missing".
5. **A clean PR passes**, and branch protection lists `terraglyph-selftest` as
   required on `scooby-engine`.
6. **Other forks can't use the runner.** The job's `if:` condition is in the
   workflow, and the fork's Actions setting requires approval for outside
   collaborators. Both are shown in the PR or the §Result.
7. **The guard's tests pass:** at least 30 cases, green locally and in
   `hooks.yml`.
8. **The guard works live.** In a fresh session after install:
   - Blocked: the three incident commands.
   - Allowed: `git add -A` in a worktree,
     `gh pr view N -R barefootbetters/scummvm`, and deleting a merged PR's
     head branch.
9. **The install is idempotent.** Running it twice leaves one `PreToolUse`
   entry and the `SessionStart` hook intact.
10. **The records are done.** `self-test.md` exists, the lifecycle line is in,
    WORK_INDEX shows ✅, and the strict wiki build passes.

## Deliverables

**This repo:**

- `tools/Invoke-SelfTest.ps1`
- `tools/hooks/Test-CommandGuard.ps1`
- `tools/hooks/Test-CommandGuard.Tests.ps1`
- `tools/hooks/Install-CommandGuard.ps1`
- `.github/workflows/hooks.yml`
- `docs/reference/self-test.md`
- The [wp-lifecycle](../reference/wp-lifecycle.md) line
- This WP's §Result, EC-021's outcomes and the WORK_INDEX row

**The fork:**

- The marker line in `engines/terraglyph/terraglyph.cpp`
- `.github/workflows/terraglyph-selftest.yml`

**Settings, not files:** the runner, the branch protection, the label, the
Actions toggles and the user-level hook install.

**Never committed:** game data, raw or normalized logs, and the runner's
config (it holds game paths).

## Notes

- **Copyright.** The logs quote the games' names for rooms, objects and
  clues. They stay on the runner and on Jeff's disk. Artifacts on the public
  fork are the summary and the diff, kept 14 days.
- **Why the hooks block and don't warn.** All three rules cover moves that
  are costly to undo: a commit on a peer's branch, an edit to someone
  else's PR, a closed PR. Everything else in a session stays a two-way door.
- **The gate is evidence for a reviewer.** Once it runs, a cold review can
  start from the PR's `summary.md` and `diff.txt` instead of the builder's
  account of its run. That is the out-of-scope review change above.

## Result

**Executed 2026-12-07 to 2026-12-08**
([EC-021](../execution-checklists/EC-021-selftest-gate.md) has each step's
outcome).

- **Fork:** [barefootbetters/scummvm#98](https://github.com/barefootbetters/scummvm/pull/98),
  merged as `5e90d94ed4`. It adds the marker and the workflow.
- **Fork:** [barefootbetters/scummvm#103](https://github.com/barefootbetters/scummvm/pull/103).
  A passing accept run now re-runs the push check. This was found while
  proving criterion 3.
- **This repo:** [barefootbetters/terraglyph-engine#409](https://github.com/barefootbetters/terraglyph-engine/pull/409).

D5 and D6 changed two parts of the plan:

- **The runner (D5)** runs under Jeff's account on his work laptop, through
  `run.cmd`, not as a service. Jobs run only while it is open.
- **The workflow (D6)** runs on pushes and by hand, never on
  `pull_request`. An **accept** run replaces the `selftest-change-ok` label.

Criteria 3 and 6 below are read as D6 changed them.

| # | Criterion | Evidence |
|---|---|---|
| 1 | Zero noise floor | Local runs 4 and 5 compared two builds of the pin, both titles, after the marker. The diff was empty and both exited 0. In CI, clean throwaway fork #102 compared with the `5e90d94ed4` baseline from another build. Its `diff.txt` was 0 bytes (run 48096674101). `self-test.md` lists the six rules. Rule 6, the build date, was found when two builds were compared. |
| 2 | The engine change is the marker | #98 changes `terraglyph.cpp` by +3 lines: the `self-test done` line and its two comment lines. Its other file is the workflow. Both titles' logs end the self-test with `self-test done`. |
| 3 | A planted regression fails | #100 planted one changed fade target. Run 48094197046 went red on (d) in both titles, and `summary.md` named the 7 changed `music fades`/`fade check` lines. The PR read `BLOCKED`. Jeff then ran **accept**. That run passed, but the PR stayed `BLOCKED`, because GitHub counts only the push run's check toward a PR. #103 fixed it: a passing accept run records the acceptance and re-runs the push check. The fix was cherry-picked onto #100, which went red again (48101971767). Jeff's accept run 48105332826 then re-ran it, and attempt 2 passed with "accepted (by barefootbetters in run 48105332826)". #100 read `CLEAN`. It was closed, and its branch was deleted once it read `CLOSED`. |
| 4 | A crash fails | Running with `-TimeoutSeconds 30` gave exit 1. `summary.md` reads `(c) timed out after 32 s (exit 124)` and `(b) self-test done missing`. |
| 5 | A clean PR passes, and the check is required | #102 went green against the baseline (above). Branch protection on `scooby-engine` lists `terraglyph-selftest` as required (Actions app; `strict` and `enforce_admins` off), read back from the API. |
| 6 | Other forks can't use the runner | Read as D6 changed it: there is no `if:`, because a `pull_request` run could drop one. The workflow's `on:` is `push` (`branches-ignore: [master, classics]`) and `workflow_dispatch` alone, so a PR from another fork starts nothing. The fork's approval policy reads `all_external_contributors`. Both are in #98 and EC-021 Step 4. |
| 7 | The guard's tests pass | 52 cases (49 table cases, 3 end-to-end): green locally and in `hooks.yml` on #409. |
| 8 | The guard works live | All three incident commands were blocked live, and the three allowed commands went through, after the install. That was in this session, not a fresh one (EC-021 Step 3). **Deviation, accepted by Jeff (2026-12-08):** the in-session check stands for the fresh-session one. |
| 9 | The install is idempotent | A second run left one `PreToolUse` entry with its four handlers, and the `SessionStart` hook unchanged. |
| 10 | The records are done | `self-test.md`, the lifecycle line, this §Result, EC-021 and the WORK_INDEX row are in #409. #409's `build` check runs the strict wiki build (`Invoke-WikiGates -PanicOnWarning`), and it passes. |

**Settings left behind:**

- The runner `jeff-pc-terraglyph`.
- The fork's Actions, with `CI` and the PR-closer `disabled_manually`.
- The approval policy `all_external_contributors`.
- Branch protection on `scooby-engine`.
- The baseline for `5e90d94ed4` under `C:\terraglyph-ci\baselines`.
- The command guard in `~/.claude/settings.json`.
- The repository variable `TERRAGLYPH_TOOLS_REF`, set to
  `wp-147-selftest-gate` while #409 is open. Delete it once #409 merges,
  so CI takes the script from `main`.

**Out of scope, captured:**

- The self-test has no movie coverage on these copies (pre-flight F5).
- There are no golden images.
- The engine's behaviour is unchanged.
- D5 and D6 were logged in [DECISIONS.md](../ai/DECISIONS.md) after
  close, at Jeff's request (2026-12-08).
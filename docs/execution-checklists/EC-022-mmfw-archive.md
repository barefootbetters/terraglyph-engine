---
layout: default
title: "EC-022: WP-148 MMFW archive reader run sheet"
---

# EC-022: WP-148 `MMFW` archive reader — run sheet

**Paired WP:** [WP-148](../work-packets/WP-148-mmfw-archive.md)
**Purpose:** Run WP-148 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not started.

Decisions D1–D4 are the WP's, not this sheet's; Jeff decided all four on
2026-12-08, as recommended. Where a step depends on one, it names it.

---

## Pre-flight

- [ ] WP-148 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1–D4 decided by Jeff (2026-12-08, as recommended), recorded in the
      WP and [DECISIONS.md](../ai/DECISIONS.md).
- [x] Pre-flight [pre-flight-WP-148-2026-12-08](../reference/pre-flight-WP-148-2026-12-08.md),
      verdict READY. It records:
  - the pin `9cf0f2d526`;
  - the binary identities of Jinx's three detection files;
  - the layout across 18 archives, with 32-byte names (F1, F2);
  - the dialog that blocks a Jinx launch today, and the clean exit with
    `ADGF_UNSTABLE` and `kNoError` (F3, F4);
  - the order for adding Jinx to the gate (F5);
  - the analyzed Ghidra project `ghidra\jinx.gpr` (F7).
- [ ] A fork worktree from `tools/New-ForkWorktree.ps1` and a docs
      worktree, both pushed as the claim. `C:\dev\scummvm` is untouched.

## Step 1 — The index and the probe (time-box: 1:30)

- [ ] `tools/Get-MmfwIndex.ps1` per WP §Scope 3, written and run over Jinx's
      nine archives. Each passes; the CSVs are in `tools/exes/jinx/`.
- [ ] Run over Activity Challenge's four and *Case File #1*'s five. Counts
      and any misfit recorded.
- [ ] Bytes `0x14`–`0x23`, the name records and the per-member block
      dumped from at least two archives of each byte order, for Step 2.

**Outcome:**

## Step 2 — The executable (time-box: 1:00)

- [ ] In Jinx's `Scooby.exe`, the routine that reads the count and offset
      table found from the `MMFW` labels' references; address recorded.
- [ ] The name lookup found; address recorded. Whether it reads the
      per-member block, and which fields, recorded.
- [ ] `mmfw-container.md` updated per WP §Scope 1, each finding tagged Gen 2
      (or Gen 2 and 3 where the probe showed it in *Case File #1*).

**Outcome:**

## Step 3 — The reader (time-box: 1:30)

- [ ] `MmfwArchive` per WP §Scope 5; the Gen 2 startup per §Scope 6 and D1;
      `mmfw_list` and `mmfw_info`; the D1 detection change.
- [ ] TerraGlyph-only build: 0 errors, 0 warnings.
- [ ] Jinx at `--debuglevel=11` with a `--logfile`: the level-2 member
      list matches each archive's CSV exactly; level 3 reads back 0 bad;
      the run ends on `self-test done` and the item 6 message.
- [ ] The three malformed cases of WP criterion 5, each rejected with its
      warning, no crash.
- [ ] The direct-file-API grep finds nothing.

**Outcome:**

## Step 4 — The gate and the PRs (time-box: 0:45)

- [ ] Fork PR opened. Its `terraglyph-selftest` check is green for
      *Showdown* and *Phantom* without an accept run. Jeff merges it.
- [ ] Per D4, only after that merge: `tools/exes/jinx` copied to
      `C:\terraglyph-ci\games\jinx`, and `Invoke-SelfTest.ps1` gains
      `jinx` (`GameId = 'jinxsphinx'`). A local run of the script on the
      merged build passes for all three titles.
- [ ] Docs PR: the format doc, the probe, the script change, the WP's
      Result, WORK_INDEX and this sheet. Jeff merges it.
- [ ] A `workflow_dispatch` run on `scooby-engine` (no accept) runs Jinx,
      passes, and saves a baseline with `jinx.normalized.log`.

**Outcome:**

## Definition of done

- Every step's outcome is recorded above.
- WP-148's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-148 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

---
layout: default
title: "EC-022: WP-148 MMFW archive reader run sheet"
---

# EC-022: WP-148 `MMFW` archive reader — run sheet

**Paired WP:** [WP-148](../work-packets/WP-148-mmfw-archive.md)
**Purpose:** Run WP-148 in a fixed order, recording each step's outcome as
it's done. Each step ends on a check that reads the result back.
**Status:** not started.

Decisions D1–D4 are the WP's, not this sheet's. Where a step depends on one,
it names it.

---

## Pre-flight

- [ ] WP-148 is 📝 Drafted on `main`, and nobody else holds it: no other PR,
      branch or worktree in this repo or the fork.
- [x] D1–D4 decided by Jeff (2026-12-08, as recommended), recorded in the
      WP and [DECISIONS.md](../ai/DECISIONS.md).
- [ ] Pre-flight `pre-flight-WP-148-<date>.md`, verdict READY. It records:
  - the fork pin;
  - the binary identities of Jinx's `Scooby.exe` and the three detection
    files;
  - that `ADGF_UNSUPPORTED` blocks a Jinx launch today (the reason for D1);
  - the runner's `TG_GAMES` contents (D4).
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

- [ ] Per D4: `Invoke-SelfTest.ps1` gains `jinx`; Jeff has the `jinx`
      folder in the runner's `TG_GAMES`.
- [ ] Fork PR opened. Its `terraglyph-selftest` check is green for
      *Showdown* and *Phantom* without an accept run.
- [ ] Per D4: Jeff starts the accept run for Jinx's first baseline; the
      check goes green on its own after it.
- [ ] Docs PR: the format doc, the probe, the WP's Result, WORK_INDEX and
      this sheet.

**Outcome:**

## Definition of done

- Every step's outcome is recorded above.
- WP-148's exit criteria are all met, or each unmet one is named with its
  reason.
- WP-148 and its WORK_INDEX row read ✅.

## Out-of-scope captures

Record anything tempting here as a one-line follow-up and move on.

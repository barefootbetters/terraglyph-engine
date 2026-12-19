<#
.SYNOPSIS
    Run the TerraGlyph engine's in-process self-test headlessly for each
    title, normalize the logs and compare them with a baseline (WP-147; Jinx
    added by WP-148).

.DESCRIPTION
    For each title the script writes a temporary ScummVM config:
    [scummvm] with enable_unsupported_game_warning=false and random_seed, and
    a game domain with the title's path, for Jinx an empty save folder of
    the run's own (savepath, since WP-155), and test_script=quit. Gen 1 uses
    ScummVM's default save folder, and its baseline counts the players saved
    there. It launches the
    exe through the MSYS2 UCRT64 login shell (so the UCRT/SDL DLLs resolve)
    with --config, --debuglevel=11 and --logfile, under coreutils `timeout`,
    which kills only the process it started. --debuglevel=11 turns on every
    debug channel, so the self-test block in TerraglyphEngine::run() runs;
    the engine logs "self-test done" at its end, and test_script=quit then
    ends the run with exit 0. Jinx (Gen 2) has no game loop yet: its run
    reads and checks its MMFW archives, logs "self-test done" and returns.

    The log is cut after "self-test done" and normalized with the named noise
    rules below ($NoiseRules); each says why its text varies from run to run.
    The verdict fails (exit 1, the reason in summary.md) when:
      (a) a line contains FAIL, or reports a non-zero "N failed"/"N failures";
      (b) "self-test done" is missing;
      (c) the run timed out or exited non-zero;
      (d) a baseline line is missing or changed.
    Added lines are listed in summary.md and don't fail the run, because new
    checks add lines. -AcceptChanges reports (d) without failing.
    When (d) finds lines missing and nothing new or changed, summary.md says
    the log probably lost lines: ScummVM's log writer doesn't check its
    writes. Run the same build again before looking for a bug.

    Outputs in -OutDir: summary.md, diff.txt, <title>.normalized.log and
    <title>.raw.log. The logs quote the games' room, object and clue names:
    keep them local. Only summary.md and diff.txt are meant to leave the
    machine (the CI uploads those two).

    See docs/reference/self-test.md.

.PARAMETER ScummVM
    The built scummvm.exe.

.PARAMETER Title
    showdown, phantom, jinx or all (default all).

.PARAMETER GameRoot
    The folder holding one folder per title (showdown, phantom, jinx). Default:
    tools\exes next to this script, the local copies every hand-run baseline
    has used.

.PARAMETER Baseline
    A directory with an earlier run's <title>.normalized.log files. Without
    it, or when a title's file is missing, (d) is skipped and summary.md says
    so.

.PARAMETER OutDir
    Where the outputs go. Created if missing.

.PARAMETER Seed
    random_seed for the run (default 147). Unseeded, the villain and clue
    draws make thousands of lines differ.

.PARAMETER TimeoutSeconds
    Kill the run after this long (default 900; a run takes about 100 s).

.PARAMETER AcceptChanges
    Report changed or missing baseline lines without failing on them. The CI
    passes it when the PR carries the selftest-change-ok label.

.PARAMETER MSys
    The MSYS2 root (default C:\msys64).

.EXAMPLE
    pwsh tools\Invoke-SelfTest.ps1 -ScummVM C:\claude-worktrees\scummvm-x\build-terraglyph\scummvm.exe -OutDir $env:TEMP\st1

.EXAMPLE
    pwsh tools\Invoke-SelfTest.ps1 -ScummVM .\scummvm.exe -Baseline $env:TEMP\st1 -OutDir $env:TEMP\st2

.NOTES
    Exit codes: 0 pass, 1 the verdict failed, 2 a setup error (no exe, no
    game folder, no MSYS2).
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ScummVM,
    [ValidateSet('showdown', 'phantom', 'jinx', 'all')]
    [string]$Title = 'all',
    [string]$GameRoot = (Join-Path $PSScriptRoot 'exes'),
    [string]$Baseline = '',
    [Parameter(Mandatory = $true)]
    [string]$OutDir,
    [int]$Seed = 147,
    [int]$TimeoutSeconds = 900,
    [switch]$AcceptChanges,
    [string]$MSys = 'C:\msys64'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# The titles: config target, gameid, and the folder under -GameRoot. Jinx is
# Gen 2 (WP-148): the MMFW archive reader's checks, then a clean stop.
$Titles = [ordered]@{
    showdown = @{ GameId = 'showdown';      Folder = 'showdown' }
    phantom  = @{ GameId = 'phantomknight'; Folder = 'phantom' }
    jinx     = @{ GameId = 'jinxsphinx';    Folder = 'jinx'; OwnSaves = $true }
}

$EndMarker = 'self-test done'

# Run-to-run noise. Applied in order to each line after the cut; a rule with
# Drop removes the line, otherwise Pattern is replaced with Replace. Add a
# rule only for a difference a run showed, and give it its why here and in
# docs/reference/self-test.md.
$NoiseRules = @(
    @{ Name = 'timestamp'
       Why = 'The log prefixes every line with the wall-clock time.'
       Pattern = '^\[\d{4}-\d\d-\d\d \d\d:\d\d:\d\d\] '; Replace = '' }
    @{ Name = 'durations'
       Why = 'Measured durations (ms, us) depend on machine load.'
       Pattern = '\d+(\.\d+)? ?(ms|µs|us)\b'; Replace = '<t>' }
    @{ Name = 'lip-sync position'
       Why = 'The lip-sync byte and shape are sampled against audio playback time. The clip names and the line count stay compared.'
       Pattern = '(lip sync: \S+ byte )\d+, shape \d+'; Replace = '${1}N, shape N' }
    @{ Name = 'magnet time budget'
       Why = 'The magnet core check flags a press slower than 1 ms; on a debug build that depends on machine load. The press count and the sum stay compared.'
       Pattern = '^(magnet core check time:.*), OVER <t>'; Replace = '$1' }
    @{ Name = 'audio rate converter'
       Why = "ScummVM's audio thread logs these, and they land in a different place from run to run."
       Pattern = '^RateConverter_Impl::'; Drop = $true }
    @{ Name = 'build date'
       Why = "The first line carries the build's compile time, and CI compares a base build with a head build."
       Pattern = '^(ScummVM \S+) \(.*\)$'; Replace = '$1 (<build>)' }
    @{ Name = 'slowest magnet room'
       Why = 'The magnet room check names the room whose list was slowest, which depends on machine load. The room, state and failure counts stay compared.'
       Pattern = '(the slowest list <t>) \([^)]*\)'; Replace = '$1 (<room>)' }
    @{ Name = 'wrong-item line stream'
       Why = "The inventory check plays the wrong-item lines (Global.WRONG*) back to back, faster than real time, and the four-stream limit counts an earlier line as playing until the mixer finishes it in real time. A slow run plays a line a quick one refuses. The clip's format and MD5 stay compared in its census line, and the scene lines around it stay compared."
       Pattern = '^(?:play (Global\.WRONG\w*) from Voice\.dat: .*|Failed to create stream for (Global\.WRONG\w*): \d+ streams playing)$'
       Replace = 'wrong-item line ${1}${2}: played, or refused with all streams playing' }
)

# Criterion (a), exactly pre-flight F4's two patterns. The bare word
# "failed" is the baseline behaving as the original game does.
$FailPatterns = @('\bFAIL\b', '\b[1-9][0-9]* (failed|failures)\b')

function Stop-Setup([string]$msg) { Write-Error $msg -ErrorAction Continue; exit 2 }

function ConvertTo-MsysPath([string]$path) {
    $full = [System.IO.Path]::GetFullPath($path)
    if ($full -match '^([A-Za-z]):\\(.*)$') {
        return '/' + $Matches[1].ToLower() + '/' + ($Matches[2] -replace '\\', '/')
    }
    return $full -replace '\\', '/'
}

function Get-NormalizedLines([string[]]$raw) {
    $out = [System.Collections.Generic.List[string]]::new()
    $done = $false
    foreach ($line in $raw) {
        $l = $line
        $drop = $false
        foreach ($r in $NoiseRules) {
            if ($r.ContainsKey('Drop')) {
                if ($l -match $r.Pattern) { $drop = $true; break }
            } else {
                $l = $l -replace $r.Pattern, $r.Replace
            }
        }
        if ($drop) { continue }
        $out.Add($l)
        if ($l -ceq $EndMarker) { $done = $true; break }
    }
    return [pscustomobject]@{ Lines = $out; Done = $done }
}

# Whether the run's lines are all in the baseline, in the same order, with
# some left out. A changed behaviour writes a new or different line; a log
# that lost lines doesn't. Git's diff can't tell: it may align a gap as
# removed and added lines.
function Test-OnlyMissingLines([string[]]$base, [string[]]$lines) {
    if ($lines.Count -ge $base.Count) { return $false }
    $i = 0
    foreach ($l in $lines) {
        while ($i -lt $base.Count -and $base[$i] -cne $l) { $i++ }
        if ($i -eq $base.Count) { return $false }
        $i++
    }
    return $true
}

# --- Setup checks ----------------------------------------------------------
if (-not (Test-Path -LiteralPath $ScummVM -PathType Leaf)) { Stop-Setup "ScummVM exe not found: $ScummVM" }
$ScummVM = (Resolve-Path -LiteralPath $ScummVM).Path
$bash = Join-Path $MSys 'usr\bin\bash.exe'
if (-not (Test-Path -LiteralPath $bash)) { Stop-Setup "MSYS2 bash not found: $bash" }
$git = Get-Command git -ErrorAction SilentlyContinue
if (-not $git) { Stop-Setup 'git is needed for the baseline diff (git diff --no-index).' }
if ($Baseline -and -not (Test-Path -LiteralPath $Baseline -PathType Container)) { Stop-Setup "Baseline directory not found: $Baseline" }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$OutDir = (Resolve-Path -LiteralPath $OutDir).Path

$run = if ($Title -eq 'all') { @($Titles.Keys) } else { @($Title) }
foreach ($t in $run) {
    $p = Join-Path $GameRoot $Titles[$t].Folder
    if (-not (Test-Path -LiteralPath $p -PathType Container)) { Stop-Setup "Game folder for ${t} not found: $p" }
}

$work = Join-Path ([System.IO.Path]::GetTempPath()) ("selftest-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Force -Path $work | Out-Null

$summary = [System.Collections.Generic.List[string]]::new()
$diffAll = [System.Collections.Generic.List[string]]::new()
$failed = $false
$exeDir = ConvertTo-MsysPath (Split-Path $ScummVM -Parent)
$exeName = Split-Path $ScummVM -Leaf

$summary.Add('# TerraGlyph self-test')
$summary.Add('')
$summary.Add("- Exe: ``$exeName``, seed $Seed, timeout $TimeoutSeconds s")
$summary.Add("- Baseline: $(if ($Baseline) { 'given' } else { 'none' })$(if ($AcceptChanges) { '; -AcceptChanges: changed lines are reported, not failed' })")
$summary.Add('')

try {
    foreach ($t in $run) {
        $info = $Titles[$t]
        $gamePath = (Resolve-Path -LiteralPath (Join-Path $GameRoot $info.Folder)).Path
        $ini = Join-Path $work "$t.ini"
        $rawLog = Join-Path $OutDir "$t.raw.log"
        $normLog = Join-Path $OutDir "$t.normalized.log"
        Remove-Item -LiteralPath $rawLog, $normLog -ErrorAction SilentlyContinue
        # An empty save folder of the run's own for Jinx (WP-155): its Sign In
        # pass makes and deletes players, and must not see or touch real saves.
        # Gen 1 keeps ScummVM's default folder: its baseline lines count the
        # players saved there.
        $saves = if ($info.ContainsKey('OwnSaves')) { Join-Path $work "$t.saves" } else { $null }
        if ($saves) { New-Item -ItemType Directory -Force -Path $saves | Out-Null }

        @(
            '[scummvm]'
            'enable_unsupported_game_warning=false'
            "random_seed=$Seed"
            ''
            "[$t]"
            'engineid=terraglyph'
            "gameid=$($info.GameId)"
            'language=en'
            'platform=windows'
            "path=$gamePath"
            if ($saves) { "savepath=$saves" }
            'test_script=quit'
        ) | Set-Content -LiteralPath $ini -Encoding utf8NoBOM

        # Inside `bash -lc` the login shell starts in $HOME (CHERE_INVOKING
        # isn't honoured), so cd to the exe's folder explicitly. `timeout`
        # signals only its own child; exit 124 means it fired.
        $cmd = "cd '$exeDir' && exec timeout --kill-after=15 $TimeoutSeconds ./$exeName --config='$ini' --debuglevel=11 --logfile='$rawLog' $t"
        $psi = [System.Diagnostics.ProcessStartInfo]::new($bash)
        $psi.ArgumentList.Add('-lc')
        $psi.ArgumentList.Add($cmd)
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.Environment['MSYSTEM'] = 'UCRT64'
        $psi.Environment['CHERE_INVOKING'] = '1'

        Write-Host "==> $t : running (timeout $TimeoutSeconds s)"
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $proc = [System.Diagnostics.Process]::Start($psi)
        $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
        $stderrTask = $proc.StandardError.ReadToEndAsync()
        # The outer guard, in case timeout itself hangs: kill the shell's own
        # process tree (never by image name; other ScummVMs may be open).
        $outerKilled = $false
        if (-not $proc.WaitForExit(($TimeoutSeconds + 60) * 1000)) {
            $proc.Kill($true)
            $proc.WaitForExit()
            $outerKilled = $true
        }
        $proc.WaitForExit()
        $sw.Stop()
        $exit = $proc.ExitCode
        $null = $stdoutTask.Result, $stderrTask.Result
        $timedOut = $outerKilled -or $exit -eq 124 -or $exit -eq 137
        $secs = [int]$sw.Elapsed.TotalSeconds

        $reasons = [System.Collections.Generic.List[string]]::new()
        $raw = if (Test-Path -LiteralPath $rawLog) { [System.IO.File]::ReadAllLines($rawLog) } else { @() }
        $norm = Get-NormalizedLines $raw
        [System.IO.File]::WriteAllLines($normLog, $norm.Lines)

        # (c)
        if ($timedOut) { $reasons.Add("(c) timed out after $secs s (exit $exit)") }
        elseif ($exit -ne 0) { $reasons.Add("(c) exited $exit") }
        # (b)
        if (-not $norm.Done) { $reasons.Add("(b) self-test done missing") }
        # (a)
        $failHits = [System.Collections.Generic.List[string]]::new()
        foreach ($l in $norm.Lines) {
            foreach ($pat in $FailPatterns) { if ($l -cmatch $pat) { $failHits.Add($l); break } }
        }
        if ($failHits.Count -gt 0) { $reasons.Add("(a) $($failHits.Count) failed check line(s)") }

        # (d)
        $removed = [System.Collections.Generic.List[string]]::new()
        $added = [System.Collections.Generic.List[string]]::new()
        $baseFile = if ($Baseline) { Join-Path $Baseline "$t.normalized.log" } else { '' }
        $baseNote = ''
        if (-not $Baseline) { $baseNote = 'no baseline given; (d) not checked' }
        elseif (-not (Test-Path -LiteralPath $baseFile)) { $baseNote = "no $t.normalized.log in the baseline; (d) not checked" }
        else {
            # Diff copies under relative names, so diff.txt (which leaves the
            # machine in CI) carries no local paths.
            foreach ($side in 'baseline', 'run') { New-Item -ItemType Directory -Force -Path (Join-Path $work $side) | Out-Null }
            # The baseline is normalized again, so a rule added since it was
            # saved applies to both sides (the rules leave normalized text as is).
            $baseLines = (Get-NormalizedLines ([System.IO.File]::ReadAllLines($baseFile))).Lines
            [System.IO.File]::WriteAllLines((Join-Path $work "baseline\$t.log"), $baseLines)
            Copy-Item -LiteralPath $normLog -Destination (Join-Path $work "run\$t.log")
            Push-Location -LiteralPath $work
            try { $d = & git diff --no-index --no-color --no-prefix -U0 -- "baseline/$t.log" "run/$t.log" 2>&1; $gitExit = $LASTEXITCODE }
            finally { Pop-Location }
            if ($gitExit -gt 1) { throw "git diff failed ($gitExit): $d" }
            if ($gitExit -eq 1) {
                $diffAll.Add("### $t")
                foreach ($l in $d) {
                    $diffAll.Add([string]$l)
                    if ($l -like '---*' -or $l -like '+++*') { continue }
                    if ($l.StartsWith('-')) { $removed.Add($l.Substring(1)) }
                    elseif ($l.StartsWith('+')) { $added.Add($l.Substring(1)) }
                }
                $diffAll.Add('')
            }
            if ($removed.Count -gt 0) {
                $msg = "(d) $($removed.Count) baseline line(s) missing or changed"
                $advice = ''
                # Only for a run that finished: a crash or a timeout cuts the
                # log short too, and (b) or (c) already says so.
                if ($reasons.Count -eq 0 -and (Test-OnlyMissingLines $baseLines $norm.Lines)) {
                    $msg = "(d) $($baseLines.Count - $norm.Lines.Count) baseline line(s) missing, none new or changed"
                    $advice = '. The log probably lost lines: run the same build again. If the same lines are missing again, a check stopped running'
                }
                if ($AcceptChanges) { $baseNote = "$msg, accepted (-AcceptChanges)$advice" } else { $reasons.Add("$msg$advice") }
            }
        }

        $verdict = if ($reasons.Count -eq 0) { 'PASS' } else { 'FAIL'; $failed = $true }
        Write-Host "    $t : $verdict in $secs s, exit $exit, $($norm.Lines.Count) lines"

        $summary.Add("## $t : $verdict")
        $summary.Add('')
        $summary.Add("- Wall time $secs s, exit $exit, $($norm.Lines.Count) normalized lines")
        foreach ($r in $reasons) { $summary.Add("- $r") }
        if ($baseNote) { $summary.Add("- $baseNote") }
        $summary.Add("- Baseline diff: $($removed.Count) removed or changed, $($added.Count) added")
        $cap = 40
        foreach ($sec in @(@('Failed check lines', $failHits), @('Missing or changed baseline lines', $removed), @('Added lines (do not fail the run)', $added))) {
            $list = $sec[1]
            if ($list.Count -eq 0) { continue }
            $summary.Add('')
            $summary.Add("### $($sec[0])")
            $summary.Add('')
            $summary.Add('```')
            foreach ($l in ($list | Select-Object -First $cap)) { $summary.Add($l) }
            if ($list.Count -gt $cap) { $summary.Add("... and $($list.Count - $cap) more (diff.txt)") }
            $summary.Add('```')
        }
        $summary.Add('')
    }
} finally {
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}

$summary.Insert(2, "**Verdict: $(if ($failed) { 'FAIL' } else { 'PASS' })**")
$summary.Insert(3, '')
[System.IO.File]::WriteAllLines((Join-Path $OutDir 'summary.md'), $summary)
[System.IO.File]::WriteAllLines((Join-Path $OutDir 'diff.txt'), $diffAll)
Write-Host "==> $(if ($failed) { 'FAIL' } else { 'PASS' }) - $(Join-Path $OutDir 'summary.md')"
exit $(if ($failed) { 1 } else { 0 })

<#
.SYNOPSIS
    Install the command guard (Test-CommandGuard.ps1) as a user-level Claude
    Code PreToolUse hook (WP-147).

.DESCRIPTION
    Copies Test-CommandGuard.ps1 to ~/.claude/hooks/ and writes one
    PreToolUse entry (matcher Bash|PowerShell) to ~/.claude/settings.json.
    The entry holds four handlers, filtered by `if` so the guard starts only
    for git and gh commands (a pwsh start costs about 1.8 s):

        Bash(git *)   Bash(gh *)   PowerShell(git *)   PowerShell(gh *)

    Each runs the guard in exec form (pwsh -NoProfile -NonInteractive -File
    <absolute path>, no shell) with timeout 10.

    Running it again changes nothing: it finds its own entry by the guard's
    file name and replaces it, and keeps every other hook (SessionStart
    included) and every other key. When settings.json changes, the old file
    is kept as settings.json.bak.

    The hook is user level, not in the repo's .claude/settings.json, because
    the shared checkout's branch changes under it (WP-147 D2).

.PARAMETER NoPowerShellIf
    Drop the `if` from the PowerShell handlers (one unfiltered PowerShell
    handler). The fallback for pre-flight F7 if PowerShell(...) rules are not
    split per statement; every PowerShell call then pays the pwsh start.

.PARAMETER Uninstall
    Remove the entry and the installed copy.

.PARAMETER ClaudeDir
    The user's .claude folder (default ~/.claude).

.EXAMPLE
    pwsh tools\hooks\Install-CommandGuard.ps1
#>
[CmdletBinding()]
param(
    [switch]$NoPowerShellIf,
    [switch]$Uninstall,
    [string]$ClaudeDir = (Join-Path $HOME '.claude')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$guardName = 'Test-CommandGuard.ps1'
$source = Join-Path $PSScriptRoot $guardName
$hooksDir = Join-Path $ClaudeDir 'hooks'
$target = Join-Path $hooksDir $guardName
$settingsPath = Join-Path $ClaudeDir 'settings.json'
$targetArg = $target -replace '\\', '/'

function Test-OurEntry($entry) {
    if (-not ($entry -is [System.Collections.IDictionary]) -or -not $entry.Contains('hooks')) { return $false }
    foreach ($h in @($entry['hooks'])) {
        if ($h -is [System.Collections.IDictionary]) {
            $text = (@($h['command']) + @(if ($h.Contains('args')) { $h['args'] })) -join ' '
            if ($text -like "*$guardName*") { return $true }
        }
    }
    return $false
}

function New-Handler([string]$If) {
    $h = [ordered]@{
        type    = 'command'
        command = 'pwsh'
        args    = @('-NoProfile', '-NonInteractive', '-File', $targetArg)
        timeout = 10
    }
    if ($If) { $h['if'] = $If }
    return $h
}

# Read settings.json, keeping key order.
$settings = if (Test-Path -LiteralPath $settingsPath) {
    $text = Get-Content -Raw -LiteralPath $settingsPath
    if ($text.Trim()) { $text | ConvertFrom-Json -AsHashtable } else { [ordered]@{} }
} else { [ordered]@{} }
$before = if (Test-Path -LiteralPath $settingsPath) { Get-Content -Raw -LiteralPath $settingsPath } else { '' }

if (-not $settings.Contains('hooks')) { $settings['hooks'] = [ordered]@{} }
$hooks = $settings['hooks']
$pre = [System.Collections.Generic.List[object]]::new()
if ($hooks.Contains('PreToolUse')) { foreach ($e in @($hooks['PreToolUse'])) { if (-not (Test-OurEntry $e)) { $pre.Add($e) } } }

if (-not $Uninstall) {
    $handlers = @(
        New-Handler 'Bash(git *)'
        New-Handler 'Bash(gh *)'
    )
    if ($NoPowerShellIf) {
        $handlers += New-Handler ''
    } else {
        $handlers += New-Handler 'PowerShell(git *)'
        $handlers += New-Handler 'PowerShell(gh *)'
    }
    $pre.Add([ordered]@{ matcher = 'Bash|PowerShell'; hooks = $handlers })
}

if ($pre.Count -gt 0) { $hooks['PreToolUse'] = $pre.ToArray() } else { $hooks.Remove('PreToolUse') }
if ($hooks.Count -eq 0) { $settings.Remove('hooks') }

# The guard's copy.
if ($Uninstall) {
    Remove-Item -LiteralPath $target -ErrorAction SilentlyContinue
} else {
    New-Item -ItemType Directory -Force -Path $hooksDir | Out-Null
    $same = (Test-Path -LiteralPath $target) -and ((Get-FileHash -LiteralPath $target).Hash -eq (Get-FileHash -LiteralPath $source).Hash)
    if ($same) { Write-Host "guard: $target is current" }
    else { Copy-Item -LiteralPath $source -Destination $target -Force; Write-Host "guard: copied to $target" }
}

$after = ($settings | ConvertTo-Json -Depth 32) + "`n"
if ($after -eq $before -or ($before -and ($before | ConvertFrom-Json -AsHashtable | ConvertTo-Json -Depth 32) -eq ($settings | ConvertTo-Json -Depth 32))) {
    Write-Host "settings: $settingsPath unchanged"
} else {
    if ($before) { Set-Content -LiteralPath "$settingsPath.bak" -Value $before -NoNewline -Encoding utf8NoBOM }
    Set-Content -LiteralPath $settingsPath -Value $after -NoNewline -Encoding utf8NoBOM
    Write-Host "settings: $settingsPath updated$(if ($before) { " (the old file is $settingsPath.bak)" })"
}

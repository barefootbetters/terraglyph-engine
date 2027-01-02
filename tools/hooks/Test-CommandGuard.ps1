<#
.SYNOPSIS
    A Claude Code PreToolUse hook that blocks three git/gh moves sessions
    have made by mistake (WP-147). Installed at user level by
    Install-CommandGuard.ps1.

.DESCRIPTION
    Reads the hook's JSON from stdin (tool_name, tool_input.command, cwd) and
    works out the directory each git/gh command in the line acts on: the
    hook's cwd, changed by a cd / Set-Location / Push-Location earlier in the
    same line, or by git -C <path>. It blocks (exit 2, the reason on stderr)
    when:

      H1  git add -A / --all / ., or git commit -a / --all, acts on a shared
          checkout (C:\dev\scooby-engine, C:\dev\scummvm). The same commands
          in a worktree are allowed.
      H2  gh pr / issue / run / workflow / release without -R / --repo acts
          on a checkout whose origin is barefootbetters/scummvm. Fork
          checkouts carry an `upstream` remote, and gh may resolve to it.
      H3  a remote branch delete while a PR with that head is open:
          git push <remote> --delete|-d <branch>, git push <remote> :<branch>,
          gh api -X DELETE .../git/refs/heads/<branch>. Deleting an open
          PR's head closes the PR. If the PR state can't be read, the delete
          is blocked too. gh pr merge --delete-branch is allowed (it merges
          first). The delete is found inside a loop, a script block or an
          xargs call as well. When the names come from a variable, a splat
          or a pipeline, the guard can't look them up, so it blocks and asks
          for the names written out. git push --mirror and --prune delete
          branches they don't name, so they are blocked unless --dry-run is
          there too.

    H1 and H2 fail open: a command the guard can't parse is allowed, and an
    error in the guard is noted on stderr and allowed (exit 0).

    Dot-source the script to get its functions without running it (the
    tests do): . .\Test-CommandGuard.ps1

.NOTES
    Exit 0 allow, exit 2 block. Source and tests: barefootbetters/terraglyph-engine
    tools/hooks/. See docs/reference/self-test.md §The command guard.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest

$script:SharedCheckouts = @('C:\dev\scooby-engine', 'C:\dev\scummvm')
$script:ForkRepo = 'barefootbetters/scummvm'
$script:GhRepoScoped = @('pr', 'issue', 'run', 'workflow', 'release')

# --- Parsing ---------------------------------------------------------------

# Split a command line into segments at ; && || | and newlines, outside
# quotes. Returns each segment's text.
function Split-CommandLine([string]$Line) {
    $segs = [System.Collections.Generic.List[string]]::new()
    $sb = [System.Text.StringBuilder]::new()
    $q = [char]0
    for ($i = 0; $i -lt $Line.Length; $i++) {
        $c = $Line[$i]
        if ($q) {
            if ($c -eq $q) { $q = [char]0 }
            [void]$sb.Append($c); continue
        }
        if ($c -eq "'" -or $c -eq '"') { $q = $c; [void]$sb.Append($c); continue }
        if ($c -eq ';' -or $c -eq "`n" -or $c -eq "`r" -or $c -eq '|' -or ($c -eq '&' -and $i + 1 -lt $Line.Length -and $Line[$i + 1] -eq '&')) {
            if ($c -eq '&' -or ($c -eq '|' -and $i + 1 -lt $Line.Length -and $Line[$i + 1] -eq '|')) { $i++ }
            $segs.Add($sb.ToString()); [void]$sb.Clear(); continue
        }
        [void]$sb.Append($c)
    }
    $segs.Add($sb.ToString())
    return @($segs | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}

# Split a segment into words, dropping quotes. Good enough for the shapes the
# rules look at; anything stranger is allowed by the caller.
function Split-Words([string]$Segment) {
    $words = [System.Collections.Generic.List[string]]::new()
    $sb = [System.Text.StringBuilder]::new()
    $q = [char]0; $have = $false
    foreach ($c in $Segment.ToCharArray()) {
        if ($q) {
            if ($c -eq $q) { $q = [char]0 } else { [void]$sb.Append($c) }
            continue
        }
        if ($c -eq "'" -or $c -eq '"') { $q = $c; $have = $true; continue }
        if ([char]::IsWhiteSpace($c)) {
            if ($have -or $sb.Length) { $words.Add($sb.ToString()); [void]$sb.Clear(); $have = $false }
            continue
        }
        [void]$sb.Append($c)
    }
    if ($have -or $sb.Length) { $words.Add($sb.ToString()) }
    return , $words.ToArray()
}

# A path as Windows sees it: /c/x and C:/x become C:\x, ~ is the profile,
# relative paths are joined to $Base. No trailing separator.
function Resolve-GuardPath([string]$Path, [string]$Base) {
    $p = $Path.Trim()
    if ($p -match '^/([a-zA-Z])(/|$)(.*)$') { $p = "$($Matches[1]):\$($Matches[3])" }
    if ($p -eq '~' -or $p.StartsWith('~/') -or $p.StartsWith('~\')) { $p = $script:HomeDir + $p.Substring(1) }
    $p = $p -replace '/', '\'
    if ($p -notmatch '^[a-zA-Z]:' -and $Base) { $p = $Base.TrimEnd('\') + '\' + $p }
    # Collapse . and .. by hand: GetFullPath would treat C:\ as relative on
    # Linux, where hooks.yml runs the tests.
    $parts = [System.Collections.Generic.List[string]]::new()
    foreach ($s in ($p -split '\\')) {
        if ($s -eq '' -or $s -eq '.') { continue }
        if ($s -eq '..') { if ($parts.Count -gt 1) { $parts.RemoveAt($parts.Count - 1) }; continue }
        $parts.Add($s)
    }
    $r = $parts -join '\'
    if ($r -match '^[a-zA-Z]:$') { $r += '\' }
    return $r
}

$script:HomeDir = $HOME

# True when $Dir is a worktree's root: it holds a .git file, not a folder.
$script:IsWorktreeRoot = {
    param([string]$Dir)
    Test-Path -LiteralPath (Join-Path $Dir '.git') -PathType Leaf
}

# True when $Dir is a shared checkout or inside one, and not inside a
# worktree nested in it.
function Test-SharedCheckout([string]$Dir) {
    foreach ($root in $script:SharedCheckouts) {
        $r = $root.TrimEnd('\')
        if ($Dir -ieq $r -or $Dir.StartsWith("$r\", [System.StringComparison]::OrdinalIgnoreCase)) {
            $d = $Dir
            while ($d.Length -gt $r.Length) {
                if (& $script:IsWorktreeRoot $d) { return $false }
                $d = $d.Substring(0, $d.LastIndexOf('\'))
            }
            return $true
        }
    }
    return $false
}

# owner/repo from a GitHub remote URL, or $null.
function ConvertTo-RepoSlug([string]$Url) {
    if ($Url -match 'github\.com[:/]+([^/]+)/([^/\s]+?)(\.git)?/?$') { return "$($Matches[1])/$($Matches[2])" }
    return $null
}

# --- Lookups (the tests replace these) -------------------------------------

$script:RemoteLookup = {
    param([string]$Dir, [string]$Remote)
    $url = & git -C $Dir remote get-url $Remote 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $url) { return $null }
    return ConvertTo-RepoSlug ([string]$url)
}

# Returns 'OPEN' when a PR with this head is open, 'NONE' when none is, or
# $null when the state can't be read.
# One gh call per repository, however many branches: a call per branch could
# run past the hook's 10 s timeout, and a hook that times out doesn't block.
$script:OpenHeads = @{}
$script:PrLimit = 1000
$script:PrLookup = {
    param([string]$Repo, [string]$Branch)
    if (-not $script:OpenHeads.ContainsKey($Repo)) {
        $json = & gh pr list -R $Repo --state open --limit $script:PrLimit --json headRefName 2>$null
        if ($LASTEXITCODE -ne 0 -or -not $json) { return $null }
        $heads = @($json | ConvertFrom-Json | ForEach-Object { $_.headRefName })
        if ($heads.Count -ge $script:PrLimit) { return $null }
        $script:OpenHeads[$Repo] = $heads
    }
    if ($script:OpenHeads[$Repo] -contains $Branch) { return 'OPEN' }
    return 'NONE'
}

# --- The rules -------------------------------------------------------------

function New-Block([string]$Rule, [string]$Message) {
    return [pscustomobject]@{ Rule = $Rule; Message = "Blocked by the command guard ($Rule): $Message" }
}

# True when a word's value is only known at run time: a variable, a splat, a
# subexpression or a brace expansion.
function Test-Opaque([string]$Word) {
    return $Word -match '[$`(){}]' -or $Word -match '^@[A-Za-z_(]'
}

# The git and gh calls inside a segment that starts with something else: a
# loop, a script block, an assignment, xargs. Each has Exe and Words.
function Find-NestedCall([string[]]$W) {
    if ($W[0] -in 'echo', 'printf', 'write-host', 'write-output', 'write-warning', 'write-error', 'grep', 'rg', 'select-string' -or $W[0].StartsWith('#')) { return }
    for ($j = 0; $j -lt $W.Count; $j++) {
        if ($W[$j] -notmatch '^(?:.*[{(])?(?:.*[\\/])?(git|gh)(?:\.exe)?$') { continue }
        $exe = $Matches[1].ToLowerInvariant()
        $words = [System.Collections.Generic.List[string]]::new()
        for ($k = $j + 1; $k -lt $W.Count; $k++) {
            if ($W[$k] -match '^[})]+$') { break }
            # A bracket that closes the block, not one the word opened.
            $words.Add($(if ($W[$k] -match '[{(]') { $W[$k] } else { $W[$k].TrimEnd('}', ')') }))
        }
        # xargs adds words the guard can't see.
        if ($j -gt 0 -and @($W[0..($j - 1)] | Where-Object { $_ -match '(^|[\\/])xargs$' }).Count) { $words.Add('$xargs') }
        [pscustomobject]@{ Exe = $exe; Words = $words.ToArray() }
    }
}

# True when a segment that isn't itself a git or gh call builds a branch
# delete for a later push: a :<branch> refspec, --delete, a quoted -d, or a
# --mirror or --prune in a string or a list (other tools have a --prune).
function Test-DeleteHint([string]$Segment) {
    if ((Split-Words $Segment) -match '^(?:.*[{(])?(?:.*[\\/])?(git|gh)(?:\.exe)?$') { return $false }
    return $Segment -match '--delete(?![\w-])' -or
        $Segment -match '[''"]-d[''"]' -or
        $Segment -match '(?:[''"(,=]|[''"(][^''"()]*\s)--(?:mirror|prune)(?![\w-])' -or
        $Segment -match '(?:^|[\s(,=@{+])[''"]?\+?:(?:refs/|[$\w{(%])' -or
        $Segment -match '[''"]\+?:[''"]\s*\+'
}

# Check one command line. Returns $null to allow, or a block with Rule and
# Message.
function Test-GuardedCommand([string]$Command, [string]$Cwd) {
    $dir = Resolve-GuardPath $Cwd ''
    # Join lines continued with a backtick or a backslash.
    $segments = Split-CommandLine ($Command -replace '(?<=\s)[`\\]\r?\n', ' ')
    $hint = @($segments | Where-Object { Test-DeleteHint $_ }).Count -gt 0
    foreach ($seg in $segments) {
        $w = Split-Words $seg
        if ($w.Count -eq 0) { continue }
        # Leading env assignments (GH_REPO=x gh ...) and PowerShell's &.
        $envVars = @{}
        $i = 0
        while ($i -lt $w.Count -and ($w[$i] -match '^([A-Za-z_][A-Za-z0-9_]*)=(.*)$' -or $w[$i] -eq '&')) {
            if ($w[$i] -ne '&') { $envVars[$Matches[1]] = $Matches[2] }
            $i++
        }
        if ($i -ge $w.Count) { continue }
        $exe = [System.IO.Path]::GetFileNameWithoutExtension($w[$i]).ToLowerInvariant()
        $args_ = @(if ($i + 1 -lt $w.Count) { $w[($i + 1)..($w.Count - 1)] })

        switch ($exe) {
            { $_ -in 'cd', 'set-location', 'sl', 'chdir', 'pushd', 'push-location' } {
                $target = @($args_ | Where-Object { $_ -notmatch '^-(LiteralPath|Path)$' -and $_ -notlike '-*' } | Select-Object -First 1)
                if ($target.Count -gt 0) { $dir = Resolve-GuardPath $target[0] $dir }
                continue
            }
            'git' {
                $r = Test-GitCommand $args_ $dir $hint
                if ($r) { return $r }
            }
            'gh' {
                $r = Test-GhCommand $args_ $dir $envVars
                if ($r) { return $r }
            }
            default {
                # Only H3 looks inside: H1 and H2 keep to plain commands.
                foreach ($call in @(Find-NestedCall $w[$i..($w.Count - 1)])) {
                    $r = if ($call.Exe -eq 'git') { Test-GitCommand $call.Words $dir $hint -OnlyH3 } else { Test-GhApiDelete $call.Words }
                    if ($r) { return $r }
                }
            }
        }
    }
    return $null
}

function Test-GitCommand([string[]]$A, [string]$Dir, [bool]$DeleteHint, [switch]$OnlyH3) {
    $d = $Dir
    $k = 0
    # git's own options before the subcommand.
    while ($k -lt $A.Count -and $A[$k].StartsWith('-')) {
        if ($A[$k] -eq '-C' -and $k + 1 -lt $A.Count) { $d = Resolve-GuardPath $A[$k + 1] $d; $k += 2; continue }
        if ($A[$k] -in '-c', '--git-dir', '--work-tree', '--namespace') { $k += 2; continue }
        $k++
    }
    if ($k -ge $A.Count) { return $null }
    $sub = $A[$k]
    $rest = @(if ($k + 1 -lt $A.Count) { $A[($k + 1)..($A.Count - 1)] })

    # H1
    if ($sub -eq 'add' -and -not $OnlyH3) {
        $all = $false
        foreach ($x in $rest) {
            if ($x -in '-A', '--all', '.', '--no-ignore-removal', ':/', '*') { $all = $true }
            elseif ($x -match '^-[a-zA-Z]+$' -and $x.Contains('A')) { $all = $true }
        }
        if ($all -and (Test-SharedCheckout $d)) {
            return New-Block 'H1' "``git add $($rest -join ' ')`` in the shared checkout $d. Peer sessions switch its branch and leave unstaged edits there, so this can commit onto their branch and sweep in their files. Work in a worktree under C:\claude-worktrees\, or stage explicit paths (git add <path> ...)."
        }
    }
    if ($sub -eq 'commit' -and -not $OnlyH3) {
        $all = $false
        $skip = $false
        foreach ($x in $rest) {
            if ($skip) { $skip = $false; continue }
            if ($x -eq '--all') { $all = $true; continue }
            if ($x -in '--message', '--file', '--author', '--date', '--reuse-message', '--reedit-message', '--fixup', '--squash', '--template', '--trailer') { $skip = $true; continue }
            if ($x -match '^-([a-zA-Z]+)$') {
                foreach ($ch in $Matches[1].ToCharArray()) {
                    if ($ch -ceq 'a') { $all = $true; break }
                    if ($ch -cin 'm', 'F', 'C', 'c', 't') { break }
                }
                if ($x -cmatch '[mFCct]$') { $skip = $true }
            }
        }
        if ($all -and (Test-SharedCheckout $d)) {
            return New-Block 'H1' "``git commit -a`` in the shared checkout $d. It stages every tracked change in a working tree peer sessions also edit. Commit in a worktree under C:\claude-worktrees\, or name the paths (git commit <path> ... -m ...)."
        }
    }

    # H3
    if ($sub -eq 'push') {
        $pos = [System.Collections.Generic.List[string]]::new()
        $delete = $false
        $mirror = $false; $prune = $false; $dryRun = $false
        $skip = $false
        foreach ($x in $rest) {
            if ($skip) { $skip = $false; continue }
            # A redirection, with its target in the same word or the next.
            if ($x -match '^[\d*&]?>{1,2}(.*)$') { $skip = -not $Matches[1]; continue }
            if ($x -in '--delete', '-d') { $delete = $true; continue }
            # The last of --x and --no-x wins, as in git.
            if ($x -match '^--(no-)?(mirror|prune|dry-run)$') {
                $on = -not $Matches[1]
                switch ($Matches[2]) { 'mirror' { $mirror = $on } 'prune' { $prune = $on } 'dry-run' { $dryRun = $on } }
                continue
            }
            if ($x -cmatch '^-[46fquv]*n[46fquv]*$') { $dryRun = $true; continue }
            if ($x -in '--repo', '-o', '--push-option', '--receive-pack', '--exec') { $skip = $true; continue }
            if ($x.StartsWith('-')) { continue }
            $pos.Add($x)
        }
        if (($mirror -or $prune) -and -not $dryRun) {
            return New-Block 'H3' "``git push $($rest -join ' ')`` deletes every remote branch it covers that has no local copy, and closes any open PR on them. The guard can't tell which those are. Run it with --dry-run to list them, then delete the ones you mean by name: git push origin --delete <branch> <branch> ... To push branches without deleting any, name them or use --all."
        }
        # Names the guard can't read: any in a delete, a :<name> refspec, or
        # any at all when the line builds a delete elsewhere.
        foreach ($x in $pos) {
            if ((Test-Opaque $x) -and ($delete -or $DeleteHint -or $x -match '^\+?:.')) { return New-UnreadableDelete "git push $($rest -join ' ')" }
        }
        if ($pos.Count -lt 2) { return $null }
        $remote = $pos[0]
        $branches = [System.Collections.Generic.List[string]]::new()
        # PowerShell passes a,b as two arguments.
        foreach ($ref in $pos | Select-Object -Skip 1 | ForEach-Object { $_ -split ',' } | Where-Object { $_ }) {
            if ($delete) { $branches.Add(($ref -replace '^refs/heads/', '')) }
            elseif ($ref -match '^\+?:(.+)$') { $branches.Add(($Matches[1] -replace '^refs/heads/', '')) }
        }
        if ($branches.Count -eq 0) { return $null }
        $repo = if ($remote -match '^(https?://|git@)') { ConvertTo-RepoSlug $remote } else { & $script:RemoteLookup $d $remote }
        foreach ($b in $branches) {
            $r = Test-BranchDelete $repo $b
            if ($r) { return $r }
        }
    }
    return $null
}

function Test-GhCommand([string[]]$A, [string]$Dir, [hashtable]$EnvVars) {
    if ($A.Count -eq 0) { return $null }
    $sub = $A[0]

    # H2
    if ($sub -in $script:GhRepoScoped) {
        $hasRepo = $EnvVars.ContainsKey('GH_REPO')
        foreach ($x in $A) {
            if ($x -in '-R', '--repo' -or $x -like '--repo=*' -or $x -cmatch '^-R.+' -or $x -match '^https://github\.com/') { $hasRepo = $true }
        }
        if (-not $hasRepo) {
            $origin = & $script:RemoteLookup $Dir 'origin'
            if ($origin -and $origin -ieq $script:ForkRepo) {
                return New-Block 'H2' "``gh $($A -join ' ')`` without -R in the fork checkout $Dir. Fork checkouts carry an ``upstream`` remote, and gh can resolve to scummvm/scummvm's PR or issue of the same number. Add -R $($script:ForkRepo) (or -R scummvm/scummvm if upstream is what you mean)."
            }
        }
    }

    return Test-GhApiDelete $A
}

# H3: gh api -X DELETE .../git/refs/heads/<branch>
function Test-GhApiDelete([string[]]$A) {
    if ($A.Count -gt 0 -and $A[0] -eq 'api') {
        $method = ''
        $path = ''
        for ($k = 1; $k -lt $A.Count; $k++) {
            $x = $A[$k]
            if ($x -in '-X', '--method') { if ($k + 1 -lt $A.Count) { $method = $A[$k + 1]; $k++ }; continue }
            if ($x -cmatch '^-X(.+)$' -or $x -match '^--method=(.+)$') { $method = $Matches[1]; continue }
            if ($x -match 'git/refs/heads/') { $path = $x }
        }
        if ($method -ieq 'DELETE' -and $path -match 'git/refs/heads/(.*)$' -and (Test-Opaque $Matches[1])) {
            return New-UnreadableDelete "gh api -X DELETE $path"
        }
        if ($method -ieq 'DELETE' -and $path -match '(?:^|/)repos/([^/]+)/([^/]+)/git/refs/heads/(.+)$') {
            return Test-BranchDelete "$($Matches[1])/$($Matches[2])" $Matches[3]
        }
        if ($method -ieq 'DELETE' -and $path) {
            return New-Block 'H3' "``gh api -X DELETE $path``: the guard can't tell which repository this branch is in, so it can't check for an open PR. Check with gh pr list -R <owner/repo> --head <branch> --state all, then delete by hand."
        }
    }
    return $null
}

function New-UnreadableDelete([string]$What) {
    return New-Block 'H3' "``$What`` deletes remote branches, but the names come from a variable, a list or a pipeline, so the guard can't check each one for an open PR. Write the names out, in a command of their own: git push origin --delete <branch> <branch> ..."
}

function Test-BranchDelete([string]$Repo, [string]$Branch) {
    if (-not $Repo) {
        return New-Block 'H3' "deleting the remote branch '$Branch', but the guard can't tell which GitHub repository the remote is, so it can't check for an open PR. Check with gh pr list -R <owner/repo> --head $Branch --state all, then delete it by hand."
    }
    $state = try { & $script:PrLookup $Repo $Branch } catch { $null }
    if ($null -eq $state) {
        return New-Block 'H3' "deleting $Repo's branch '$Branch', but the PR state couldn't be read (gh offline or not signed in?). Check with gh pr list -R $Repo --head $Branch --state all; delete it by hand only if no PR with that head is open."
    }
    if ($state -eq 'OPEN') {
        return New-Block 'H3' "$Repo has an open PR with the head '$Branch'. Deleting the branch closes that PR. Delete it only once gh pr view <N> -R $Repo --json state reads MERGED (or CLOSED, for a PR closed on purpose)."
    }
    return $null
}

# --- Main ------------------------------------------------------------------

if ($MyInvocation.InvocationName -ne '.') {
    try {
        $raw = [Console]::In.ReadToEnd()
        $hook = $raw | ConvertFrom-Json
        $command = [string]$hook.tool_input.command
        $cwd = if ($hook.PSObject.Properties['cwd'] -and $hook.cwd) { [string]$hook.cwd } else { (Get-Location).Path }
        if (-not $command) { exit 0 }
        $block = Test-GuardedCommand $command $cwd
        if ($block) {
            [Console]::Error.WriteLine($block.Message)
            exit 2
        }
        exit 0
    } catch {
        [Console]::Error.WriteLine("command guard: allowed after an internal error: $($_.Exception.Message)")
        exit 0
    }
}

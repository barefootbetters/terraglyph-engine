<#
.SYNOPSIS
    Table-driven tests for Test-CommandGuard.ps1 (WP-147). Plain PowerShell,
    no Pester; runs offline.

.DESCRIPTION
    Dot-sources the guard and replaces its three lookups with stubs:
    the remote URL of a checkout, whether a folder is a worktree's root, and
    the PR state for a branch. Each case gives a command, the hook's cwd and
    the expected allow or block (with the rule). Three more cases run the
    guard as Claude Code does, JSON on stdin, and check the exit code.

    The three incidents behind the rules are among the cases, as written.

.NOTES
    Exit 0 when every case passes, 1 otherwise. hooks.yml runs it on
    ubuntu-latest; the paths are Windows paths either way, because the guard
    parses them as text.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$guard = Join-Path $PSScriptRoot 'Test-CommandGuard.ps1'
. $guard
$realPrLookup = $script:PrLookup

# --- Stubs -----------------------------------------------------------------

$script:SharedCheckouts = @('C:\dev\scooby-engine', 'C:\dev\scummvm')

$script:IsWorktreeRoot = {
    param([string]$Dir)
    $Dir -ieq 'C:\dev\scooby-engine\.claude\worktrees\nested'
}

$script:RemoteLookup = {
    param([string]$Dir, [string]$Remote)
    $fork = $Dir -like 'C:\dev\scummvm*' -or $Dir -like 'C:\claude-worktrees\scummvm-*'
    $docs = $Dir -like 'C:\dev\scooby-engine*' -or $Dir -like 'C:\claude-worktrees\scooby-engine\*'
    if ($fork -and $Remote -eq 'origin') { return 'barefootbetters/scummvm' }
    if ($fork -and $Remote -eq 'upstream') { return 'scummvm/scummvm' }
    if ($docs -and $Remote -eq 'origin') { return 'barefootbetters/terraglyph-engine' }
    return $null
}

$script:PrStates = @{
    'barefootbetters/scummvm|wp-open'                   = 'OPEN'
    'barefootbetters/terraglyph-engine|wp-open-docs'    = 'OPEN'
    'barefootbetters/terraglyph-engine|wp-merged'       = 'NONE'   # merged: no open PR
    'barefootbetters/scummvm|wp-closed'                 = 'NONE'   # closed on purpose
    'barefootbetters/terraglyph-engine|gh-down'         = $null    # state can't be read
}
$script:PrLookup = {
    param([string]$Repo, [string]$Branch)
    $key = "$Repo|$Branch"
    if ($script:PrStates.ContainsKey($key)) { return $script:PrStates[$key] }
    return 'NONE'
}

# --- Cases -----------------------------------------------------------------

$docsShared = 'C:\dev\scooby-engine'
$forkShared = 'C:\dev\scummvm'
$docsWt = 'C:\claude-worktrees\scooby-engine\wp-147-selftest-gate'
$forkWt = 'C:\claude-worktrees\scummvm-wp-147-selftest-gate'
$home_ = 'C:\Users\jjensen'

# Expect: 'allow' or the rule that blocks (H1, H2, H3).
$cases = @(
    # H1: blocked in a shared checkout
    @{ N = 'incident 2026-11-22: git add -A && git commit in the shared docs checkout'; C = 'git add -A && git commit -m "docs: status screen map"'; D = $docsShared; E = 'H1' }
    @{ N = 'cd into the shared checkout first (Bash)'; C = 'cd /c/dev/scooby-engine && git add -A && git commit -m "x"'; D = $home_; E = 'H1' }
    @{ N = 'git -C the shared checkout add --all'; C = 'git -C C:/dev/scooby-engine add --all'; D = $home_; E = 'H1' }
    @{ N = 'git add . in the shared fork checkout'; C = 'git add .'; D = $forkShared; E = 'H1' }
    @{ N = 'git commit -am'; C = 'git commit -am "wip"'; D = $docsShared; E = 'H1' }
    @{ N = 'git commit --all'; C = 'git commit --all -m wip'; D = $forkShared; E = 'H1' }
    @{ N = 'incident 2026-11-23 (mirror): git commit -a in the shared checkout'; C = 'git commit -a -m "tgifile notes"'; D = $docsShared; E = 'H1' }
    @{ N = 'Set-Location into the shared checkout (PowerShell)'; C = 'Set-Location C:\dev\scooby-engine; git add -A'; D = $home_; E = 'H1' }
    @{ N = 'a subfolder of the shared checkout'; C = 'git add -A'; D = 'C:\dev\scooby-engine\docs'; E = 'H1' }
    @{ N = 'cd to a subfolder of the shared fork'; C = 'cd C:\dev\scummvm\engines && git add .'; D = $home_; E = 'H1' }
    @{ N = 'cd with a relative path into the shared checkout'; C = 'cd ../scooby-engine && git add -A'; D = 'C:\dev\other'; E = 'H1' }
    # H1: allowed
    @{ N = 'git add -A in a worktree'; C = 'git add -A && git commit -m "x"'; D = $docsWt; E = 'allow' }
    @{ N = 'explicit paths in the shared checkout'; C = 'git add docs/x.md && git commit -m "add all the things"'; D = $docsShared; E = 'allow' }
    @{ N = 'a message that starts with -a'; C = 'git commit -m "-a flag" docs/x.md'; D = $docsShared; E = 'allow' }
    @{ N = 'a worktree nested in the shared checkout'; C = 'git add -A'; D = 'C:\dev\scooby-engine\.claude\worktrees\nested'; E = 'allow' }
    @{ N = 'cd out of the shared checkout into a worktree'; C = 'cd C:\claude-worktrees\scummvm-wp-1 && git add -A'; D = $docsShared; E = 'allow' }
    @{ N = 'git -C a worktree from the shared checkout'; C = 'git -C C:\claude-worktrees\x add -A'; D = $docsShared; E = 'allow' }
    @{ N = 'git add -p in the shared checkout'; C = 'git add -p'; D = $docsShared; E = 'allow' }
    @{ N = 'git add -A only quoted in an echo'; C = 'echo "git add -A"'; D = $docsShared; E = 'allow' }
    @{ N = 'git status in the shared checkout'; C = 'git status --short'; D = $docsShared; E = 'allow' }
    # H2: blocked in a fork checkout
    @{ N = 'incident 2026-11-30: bare gh pr view in a fork worktree'; C = 'gh pr view 46'; D = 'C:\claude-worktrees\scummvm-wp-130-test-script'; E = 'H2' }
    @{ N = 'cd into the shared fork, gh issue list'; C = 'cd /c/dev/scummvm && gh issue list'; D = $home_; E = 'H2' }
    @{ N = 'gh run list in a fork worktree'; C = 'gh run list'; D = $forkWt; E = 'H2' }
    @{ N = 'cd into a fork worktree, gh pr view (PowerShell)'; C = 'cd C:\claude-worktrees\scummvm-wp-147-selftest-gate; gh pr view 1'; D = $home_; E = 'H2' }
    @{ N = 'gh workflow list in a fork worktree'; C = 'gh workflow list --all'; D = $forkWt; E = 'H2' }
    @{ N = 'gh release list in the shared fork'; C = 'gh release list'; D = $forkShared; E = 'H2' }
    # H2: allowed
    @{ N = 'gh pr view -R the fork'; C = 'gh pr view 46 -R barefootbetters/scummvm'; D = $forkWt; E = 'allow' }
    @{ N = 'gh pr view --repo= the fork'; C = 'gh pr view 46 --repo=barefootbetters/scummvm'; D = $forkWt; E = 'allow' }
    @{ N = 'GH_REPO set on the command'; C = 'GH_REPO=barefootbetters/scummvm gh pr list'; D = $forkWt; E = 'allow' }
    @{ N = 'a PR URL names the repo'; C = 'gh pr view https://github.com/barefootbetters/scummvm/pull/12'; D = $forkWt; E = 'allow' }
    @{ N = 'bare gh pr view in the docs checkout'; C = 'gh pr view 408'; D = $docsShared; E = 'allow' }
    @{ N = 'gh api with the repo in the path'; C = 'gh api repos/barefootbetters/scummvm/pulls/12'; D = $forkWt; E = 'allow' }
    @{ N = 'gh auth status in a fork worktree'; C = 'gh auth status'; D = $forkWt; E = 'allow' }
    # H3: blocked
    @{ N = 'incident 2026-12-01: deleting an open PR''s head'; C = 'git push origin --delete wp-open'; D = $forkWt; E = 'H3' }
    @{ N = 'git push -d before the remote'; C = 'git push -d origin wp-open'; D = $forkWt; E = 'H3' }
    @{ N = 'git push origin :branch'; C = 'git push origin :wp-open'; D = $forkWt; E = 'H3' }
    @{ N = 'gh api -X DELETE on a ref'; C = 'gh api -X DELETE repos/barefootbetters/scummvm/git/refs/heads/wp-open'; D = $home_; E = 'H3' }
    @{ N = 'gh api --method DELETE on a ref'; C = 'gh api --method DELETE /repos/barefootbetters/scummvm/git/refs/heads/wp-open'; D = $home_; E = 'H3' }
    @{ N = 'the PR state can''t be read'; C = 'git push origin --delete gh-down'; D = $docsWt; E = 'H3' }
    @{ N = 'an open PR, deleted after a cd'; C = 'cd C:\claude-worktrees\scooby-engine\x && git push origin --delete wp-open-docs'; D = $home_; E = 'H3' }
    @{ N = 'one open among several branches'; C = 'git push origin --delete wp-merged wp-open-docs'; D = $docsWt; E = 'H3' }
    @{ N = 'a remote the guard can''t resolve'; C = 'git push mystery --delete wp-x'; D = $home_; E = 'H3' }
    # H3: names the guard can't read
    @{ N = 'incident 2026-12-27: 16 deletes in a splatted list'; C = '$spec = @(); foreach ($b in $remote) { $spec += ":refs/heads/$b" }; git -C $m push @lease origin @spec 2>&1'; D = $docsWt; E = 'H3' }
    @{ N = 'a splat that carries --delete'; C = '$a = @("--delete", "wp-open-docs"); git push origin @a'; D = $docsWt; E = 'H3' }
    @{ N = 'a splat that carries -d'; C = '$a = "-d", "wp-open-docs"; git push origin @a'; D = $docsWt; E = 'H3' }
    @{ N = 'a refspec joined to a variable'; C = '$r = ":" + $b; git push origin $r'; D = $docsWt; E = 'H3' }
    @{ N = 'only a splat after --delete'; C = 'git push --delete @names'; D = $docsWt; E = 'H3' }
    @{ N = 'a variable branch name'; C = '$b = "wp-open-docs"; git push origin --delete $b'; D = $docsWt; E = 'H3' }
    @{ N = 'a variable in a :refspec'; C = 'git push origin ":refs/heads/$b"'; D = $docsWt; E = 'H3' }
    @{ N = 'a foreach loop'; C = 'foreach ($b in "wp-open-docs") { git push origin --delete $b }'; D = $docsWt; E = 'H3' }
    @{ N = 'a foreach loop with no spaces'; C = 'foreach($b in $x){git push origin --delete $b}'; D = $docsWt; E = 'H3' }
    @{ N = 'ForEach-Object over a pipeline'; C = '"wp-open-docs" | ForEach-Object { git push origin --delete $_ }'; D = $docsWt; E = 'H3' }
    @{ N = 'a Bash for loop'; C = 'for b in wp-open-docs; do git push origin --delete "$b"; done'; D = $docsWt; E = 'H3' }
    @{ N = 'a Bash array of refspecs'; C = 'refs=(:wp-open-docs :wp-merged); git push origin "${refs[@]}"'; D = $docsWt; E = 'H3' }
    @{ N = 'xargs'; C = 'echo wp-open-docs | xargs git push origin --delete'; D = $docsWt; E = 'H3' }
    @{ N = 'xargs -I{}'; C = 'cat list.txt | xargs -I{} git push origin :{}'; D = $docsWt; E = 'H3' }
    @{ N = 'a Bash brace expansion'; C = 'git push origin --delete wp-{open-docs,merged}'; D = $docsWt; E = 'H3' }
    @{ N = 'a subexpression'; C = 'git push origin --delete $(git branch -r --merged)'; D = $docsWt; E = 'H3' }
    @{ N = 'gh api -X DELETE in a loop'; C = 'foreach ($b in $x) { gh api -X DELETE "repos/barefootbetters/scummvm/git/refs/heads/$b" }'; D = $home_; E = 'H3' }
    # H3: an open PR's head, found inside something else
    @{ N = 'a comma list'; C = 'git push origin --delete wp-merged,wp-open-docs'; D = $docsWt; E = 'H3' }
    @{ N = 'a literal delete inside an if'; C = 'if ($ok) { git push origin --delete wp-open-docs }'; D = $docsWt; E = 'H3' }
    @{ N = 'a literal delete whose output is kept'; C = '$out = git push origin --delete wp-open-docs 2>&1'; D = $docsWt; E = 'H3' }
    @{ N = 'a list continued with a backtick'; C = "git push origin --delete wp-merged ```n  wp-open-docs"; D = $docsWt; E = 'H3' }
    @{ N = 'a list continued with a backslash'; C = "git push origin --delete wp-merged \`r`n  wp-open-docs"; D = $docsWt; E = 'H3' }
    # H3: --mirror and --prune delete branches they don't name
    @{ N = 'git push --mirror'; C = 'git push --mirror'; D = $docsWt; E = 'H3' }
    @{ N = 'git push --mirror to a URL'; C = 'git push --mirror https://github.com/barefootbetters/scummvm.git'; D = $home_; E = 'H3' }
    @{ N = 'git push --prune after the remote'; C = 'git push origin --prune "refs/heads/*:refs/heads/*"'; D = $docsWt; E = 'H3' }
    @{ N = 'git push --all --prune'; C = 'git push --all --prune origin'; D = $docsWt; E = 'H3' }
    @{ N = 'git -C, then push --mirror'; C = 'git -C C:\dev\scummvm push --force --mirror origin'; D = $home_; E = 'H3' }
    @{ N = '--mirror inside an if'; C = 'if ($ok) { git push --mirror origin }'; D = $docsWt; E = 'H3' }
    @{ N = '--prune as a block''s last word'; C = 'foreach ($r in $x) {git push $r --prune}'; D = $docsWt; E = 'H3' }
    @{ N = '--no-mirror, then --mirror'; C = 'git push --no-mirror --mirror origin'; D = $docsWt; E = 'H3' }
    @{ N = 'a dry run turned off again'; C = 'git push --mirror --dry-run --no-dry-run origin'; D = $docsWt; E = 'H3' }
    @{ N = 'a push option that looks like a dry run'; C = 'git push --mirror -o -n origin'; D = $docsWt; E = 'H3' }
    @{ N = 'a splat that carries --mirror'; C = '$a = @("--force", "--mirror"); git push origin @a'; D = $docsWt; E = 'H3' }
    @{ N = 'a Bash string that carries --prune'; C = 'opts="--all --prune"; git push $opts origin'; D = $docsWt; E = 'H3' }
    @{ N = 'a Bash array that carries --mirror'; C = 'a=(--mirror origin); git push "${a[@]}"'; D = $docsWt; E = 'H3' }
    @{ N = 'a --mirror dry run'; C = 'git push --mirror --dry-run origin'; D = $docsWt; E = 'allow' }
    @{ N = 'a --prune dry run with -n'; C = 'git push -n --prune origin "refs/heads/*"'; D = $docsWt; E = 'allow' }
    @{ N = 'a --prune dry run with -fn'; C = 'git push -fn --prune --all origin'; D = $docsWt; E = 'allow' }
    @{ N = '--no-prune'; C = 'git push --no-prune origin main'; D = $docsWt; E = 'allow' }
    @{ N = 'git push --all'; C = 'git push --all origin'; D = $docsWt; E = 'allow' }
    @{ N = 'git fetch --prune, then a variable push'; C = 'git fetch --prune origin; git push origin $b'; D = $docsWt; E = 'allow' }
    @{ N = 'git remote prune'; C = 'git remote prune origin'; D = $docsWt; E = 'allow' }
    @{ N = 'git clone --mirror'; C = 'git clone --mirror https://github.com/barefootbetters/scummvm.git'; D = $home_; E = 'allow' }
    @{ N = 'another tool''s --prune, then a variable push'; C = 'kubectl apply --prune -f x; git push origin $b'; D = $docsWt; E = 'allow' }
    @{ N = 'a branch named prune'; C = 'git push origin prune'; D = $docsWt; E = 'allow' }
    # H3: allowed
    @{ N = 'a literal list, all merged'; C = 'git push origin --delete wp-merged wp-other wp-third'; D = $docsWt; E = 'allow' }
    @{ N = 'a literal merged delete inside an if'; C = 'if ($ok) { git push origin --delete wp-merged }'; D = $docsWt; E = 'allow' }
    @{ N = 'a delete with its errors sent to $null'; C = 'git push origin --delete wp-merged 2>$null'; D = $docsWt; E = 'allow' }
    @{ N = 'an ordinary push of a variable branch'; C = 'git push -u origin $branch'; D = $docsWt; E = 'allow' }
    @{ N = 'an ordinary push in a loop'; C = 'foreach ($b in $x) { git push origin $b }'; D = $docsWt; E = 'allow' }
    @{ N = 'a variable push after a local branch delete'; C = 'git branch --delete old; git push origin "$b"'; D = $docsWt; E = 'allow' }
    @{ N = 'a variable push after a message with :word:'; C = 'git commit -m "fix :bug: --delete" x.md; git push origin $b'; D = $docsWt; E = 'allow' }
    @{ N = 'a variable push beside JSON'; C = '$j = ''{"on":true}''; git push origin $b'; D = $docsWt; E = 'allow' }
    @{ N = 'a local branch delete in a loop'; C = 'foreach ($b in $x) { git branch -d $b }'; D = $docsWt; E = 'allow' }
    @{ N = 'a delete only printed'; C = 'echo git push origin --delete wp-open-docs'; D = $docsWt; E = 'allow' }
    @{ N = 'H1 stays with plain commands'; C = 'if ($ok) { git add -A }'; D = $docsShared; E = 'allow' }
    @{ N = 'deleting a merged PR''s head'; C = 'git push origin --delete wp-merged'; D = $docsWt; E = 'allow' }
    @{ N = 'deleting a PR''s head once it is closed'; C = 'git push origin --delete wp-closed'; D = $forkWt; E = 'allow' }
    @{ N = 'gh pr merge --delete-branch'; C = 'gh pr merge 5 --squash --delete-branch -R barefootbetters/scummvm'; D = $forkWt; E = 'allow' }
    @{ N = 'an ordinary push of an open PR''s branch'; C = 'git push origin wp-open'; D = $forkWt; E = 'allow' }
    @{ N = 'git push -u origin HEAD'; C = 'git push -u origin HEAD'; D = $forkWt; E = 'allow' }
    # Not git or gh
    @{ N = 'ls'; C = 'ls -la'; D = $docsShared; E = 'allow' }
    @{ N = 'an empty command'; C = ''; D = $docsShared; E = 'allow' }
)

# --- Run -------------------------------------------------------------------

$pass = 0; $fail = 0
foreach ($c in $cases) {
    $r = Test-GuardedCommand $c.C $c.D
    $got = if ($r) { $r.Rule } else { 'allow' }
    if ($got -eq $c.E) { $pass++; Write-Host "  ok    $($c.E.PadRight(5)) $($c.N)" }
    else { $fail++; Write-Host "  FAIL  expected $($c.E), got $got : $($c.N)  [$($c.C)] in $($c.D)" -ForegroundColor Red }
}

# The real PR lookup, with gh stubbed: one call per repository, and no answer
# when gh fails or the list may be cut short.
$script:ghCalls = 0; $script:ghExit = 0
function gh { $script:ghCalls++; $global:LASTEXITCODE = $script:ghExit; if ($script:ghExit -eq 0) { $script:ghOut } }
function Test-Lookup([string]$Name, [bool]$Ok) {
    if ($Ok) { $script:pass++; Write-Host "  ok    look  $Name" }
    else { $script:fail++; Write-Host "  FAIL  $Name" -ForegroundColor Red }
}
$script:ghOut = '[{"headRefName":"wp-a"},{"headRefName":"wp-b"}]'
$got = @('wp-a', 'wp-b', 'wp-c' | ForEach-Object { & $realPrLookup 'o/r' $_ }) -join ' '
Test-Lookup 'open heads are found' ($got -eq 'OPEN OPEN NONE')
Test-Lookup 'three branches cost one gh call' ($script:ghCalls -eq 1)
$script:ghOut = '[]'
Test-Lookup 'no open PRs' ((& $realPrLookup 'o/none' 'wp-a') -eq 'NONE')
$script:ghOut = '[{"headRefName":"wp-a"},{"headRefName":"wp-b"}]'; $script:PrLimit = 2
Test-Lookup 'a full page is not trusted' ($null -eq (& $realPrLookup 'o/full' 'wp-z'))
$script:ghExit = 1
Test-Lookup 'gh failing gives no answer' ($null -eq (& $realPrLookup 'o/down' 'wp-a'))

# End to end: the guard as Claude Code runs it, JSON on stdin.
$pwsh = (Get-Process -Id $PID).Path
$e2e = @(
    @{ N = 'end to end: H1 blocks with exit 2 and names the rule'; J = @{ tool_name = 'Bash'; cwd = $docsShared; tool_input = @{ command = 'git add -A' } }; Exit = 2; Err = 'H1' }
    @{ N = 'end to end: ls is allowed with exit 0'; J = @{ tool_name = 'PowerShell'; cwd = $docsShared; tool_input = @{ command = 'ls' } }; Exit = 0; Err = '' }
    @{ N = 'end to end: bad JSON fails open with exit 0'; J = $null; Exit = 0; Err = 'internal error' }
)
foreach ($t in $e2e) {
    $json = if ($t.J) { $t.J | ConvertTo-Json -Compress -Depth 4 } else { '{not json' }
    $errFile = [System.IO.Path]::GetTempFileName()
    $json | & $pwsh -NoProfile -NonInteractive -File $guard 2> $errFile | Out-Null
    $code = $LASTEXITCODE
    $err = Get-Content -Raw -LiteralPath $errFile
    Remove-Item -LiteralPath $errFile
    $ok = $code -eq $t.Exit -and ((-not $t.Err) -or ($err -and $err.Contains($t.Err)))
    if ($ok) { $pass++; Write-Host "  ok    e2e   $($t.N)" }
    else { $fail++; Write-Host "  FAIL  $($t.N): exit $code, stderr '$err'" -ForegroundColor Red }
}

Write-Host ""
Write-Host "$pass passed, $fail failed, $($pass + $fail) cases"
exit $(if ($fail -eq 0) { 0 } else { 1 })

# TerraGlyphAgent.psm1: the generic half of the WP-146 gameplay agent.
#
# Everything here works for any TerraGlyph game the engine runs: launching the
# engine with its own config and log, capturing the game window, sending
# validated actions as posted mouse and key messages, reading the engine's
# debug log for verification, asking a model for the next step, and recording
# the window's video with the game's own audio. What is specific to one game
# (its target, its prompt, its completion check) comes from a game profile,
# tools/agent/games/<id>.psd1.
#
# Requires PowerShell 7, ffmpeg/ffprobe 8.1 or later on PATH (gfxcapture), and
# app-audio-capture.exe (Build-AppAudioCapture.ps1). See
# docs/reference/ai-gameplay-agent.md.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not ('TgAgent.Native' -as [type])) {
	Add-Type -Namespace TgAgent -Name Native -MemberDefinition @'
[DllImport("user32.dll")] static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
[DllImport("user32.dll")] static extern bool GetClientRect(IntPtr h, out RECT r);
[DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
[StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
static IntPtr Lp(int x, int y) { return (IntPtr)((y << 16) | (x & 0xFFFF)); }
public static int[] ClientSize(IntPtr h) { RECT r; GetClientRect(h, out r); return new int[] { r.R - r.L, r.B - r.T }; }
// Move, press and release go into the window's queue together. SDL treats a
// posted move while the real cursor is elsewhere as an enter followed by a
// leave; queued back to back, the press is handled before the leave's clamp.
public static void Click(IntPtr h, int x, int y) {
  IntPtr l = Lp(x, y);
  PostMessage(h, 0x0200, IntPtr.Zero, l); PostMessage(h, 0x0201, (IntPtr)1, l); PostMessage(h, 0x0202, IntPtr.Zero, l);
}
public static void Move(IntPtr h, int x, int y) { PostMessage(h, 0x0200, IntPtr.Zero, Lp(x, y)); }
public static void Drag(IntPtr h, int x0, int y0, int x1, int y1, int steps) {
  PostMessage(h, 0x0200, IntPtr.Zero, Lp(x0, y0)); PostMessage(h, 0x0201, (IntPtr)1, Lp(x0, y0));
  for (int i = 1; i <= steps; i++) {
    int x = x0 + (x1 - x0) * i / steps, y = y0 + (y1 - y0) * i / steps;
    PostMessage(h, 0x0200, (IntPtr)1, Lp(x, y));
  }
  PostMessage(h, 0x0202, IntPtr.Zero, Lp(x1, y1));
}
public static void Key(IntPtr h, int vk) {
  PostMessage(h, 0x0100, (IntPtr)vk, (IntPtr)1); PostMessage(h, 0x0101, (IntPtr)vk, unchecked((IntPtr)(int)0xC0000001));
}
'@
}

# --- Runs and their log ------------------------------------------------------

# human: a person plays and the agent only records (Record-Play.ps1).
$script:RunModes = 'autonomous', 'assisted', 'guided', 'human'

function New-TgRun {
	<#
	A run folder with run.jsonl; every line carries the run mode, and
	"diagnostics": true when the model is shown engine detail a player
	doesn't see (object and scene names).
	#>
	param(
		[Parameter(Mandatory)][string]$OutputRoot,
		[Parameter(Mandatory)][ValidateSet('autonomous', 'assisted', 'guided', 'human')][string]$Mode,
		[Parameter(Mandatory)][string]$GameId,
		[string]$Label = 'run',
		[switch]$Diagnostics
	)
	$id = '{0}-{1}-{2}' -f (Get-Date -Format 'yyyyMMdd-HHmmss'), $GameId, $Label
	$dir = Join-Path $OutputRoot $id
	foreach ($sub in '', 'frames', 'decisions', 'saves', 'recording') {
		New-Item -ItemType Directory -Force (Join-Path $dir $sub) | Out-Null
	}
	$run = [pscustomobject]@{ Id = $id; Dir = $dir; Mode = $Mode; Diagnostics = [bool]$Diagnostics; GameId = $GameId; Log = (Join-Path $dir 'run.jsonl'); Interventions = 0 }
	Write-TgEvent $run 'run_start' @{ mode = $Mode; game = $GameId; label = $Label }
	$run
}

function Write-TgEvent {
	param([Parameter(Mandatory)]$Run, [Parameter(Mandatory)][string]$Type, [hashtable]$Data = @{})
	$line = [ordered]@{ t = (Get-Date).ToString('o'); run = $Run.Id; mode = $Run.Mode; type = $Type }
	if ($Run.PSObject.Properties['Diagnostics'] -and $Run.Diagnostics) { $line.diagnostics = $true }
	foreach ($k in $Data.Keys) { $line[$k] = $Data[$k] }
	Add-Content -LiteralPath $Run.Log -Value ($line | ConvertTo-Json -Compress -Depth 12) -Encoding utf8
}

function Add-TgIntervention {
	<# Any human (or out-of-loop) step in a run: logged, counted, and it makes the run assisted. #>
	param([Parameter(Mandatory)]$Run, [Parameter(Mandatory)][string]$What, [string]$Who = 'operator')
	if ($Run.Mode -eq 'autonomous') {
		throw "an intervention in an autonomous run: start it as assisted ($What)"
	}
	$Run.Interventions++
	Write-TgEvent $Run 'intervention' @{ who = $Who; what = $What; count = $Run.Interventions }
}

# --- The engine --------------------------------------------------------------

function Start-TgGame {
	<#
	Launches the engine on one target with a config of its own (never the
	user's scummvm.ini) and the input, script and audio debug channels logged. The
	log is the agent's read-only view of the engine: where clicks landed,
	which exits were taken, which room is up.
	#>
	param(
		[Parameter(Mandatory)]$Run,
		[Parameter(Mandatory)][hashtable]$GameProfile,
		[Parameter(Mandatory)][string]$GamePath,
		[Parameter(Mandatory)][string]$ScummvmExe,
		[string]$RuntimePath = 'C:\msys64\ucrt64\bin',
		[int]$SaveSlot = -1,
		# A checkpoint's saves folder (Save-TgCheckpoint) to start from: copied
		# into this run's own saves folder, so the checkpoint itself never changes.
		[string]$SavesFrom,
		# The game session in this run (a restart after a crash is the next one);
		# each has its own engine log, engine.log then engine-2.log and so on.
		[int]$Session = 1,
		[int]$TimeoutSeconds = 30,
		# The window's client size, width and height. Without it the engine's
		# OpenGL manager opens at half the desktop's width, 4:3 (960x720 on a
		# 1920-wide screen); with it, at this size (last_window_width/height).
		[int[]]$WindowSize
	)
	$ini = Join-Path $Run.Dir 'scummvm.ini'
	$log = Join-Path $Run.Dir $(if ($Session -le 1) { 'engine.log' } else { "engine-$Session.log" })
	$saves = Join-Path $Run.Dir 'saves'
	if ($SavesFrom) {
		New-Item -ItemType Directory -Force -Path $saves | Out-Null
		Copy-Item -Path (Join-Path $SavesFrom '*') -Destination $saves -Force
	}
	@"
[scummvm]
enable_unsupported_game_warning=false
fullscreen=false
confirm_exit=false
gui_return_to_launcher_at_exit=false
$(if ($WindowSize) { "last_window_width=$($WindowSize[0])`nlast_window_height=$($WindowSize[1])" })

[$($GameProfile.Target)]
gameid=$($GameProfile.GameId)
engineid=$($GameProfile.EngineId)
description=$($GameProfile.Title)
path=$GamePath
savepath=$saves
"@ | Set-Content -LiteralPath $ini -Encoding utf8

	$argv = @("--config=$ini", '--debugflags=input,script,audio', '--debuglevel=1', "--logfile=$log")
	if ($SaveSlot -ge 0) { $argv += "--save-slot=$SaveSlot" }
	$argv += $GameProfile.Target
	$psi = [Diagnostics.ProcessStartInfo]::new($ScummvmExe)
	foreach ($a in $argv) { $psi.ArgumentList.Add($a) }
	$psi.WorkingDirectory = $Run.Dir
	$psi.UseShellExecute = $false
	# The engine's console output goes nowhere: --logfile has it, and inheriting
	# the agent's own stdout would interleave it with the agent's output.
	$psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true; $psi.CreateNoWindow = $true
	$psi.Environment['PATH'] = "$RuntimePath;$env:PATH"
	$proc = [Diagnostics.Process]::Start($psi)
	$proc.BeginOutputReadLine(); $proc.BeginErrorReadLine()

	$deadline = (Get-Date).AddSeconds($TimeoutSeconds)
	do {
		Start-Sleep -Milliseconds 300
		$proc.Refresh()
		if ($proc.HasExited) { throw "the engine exited with code $($proc.ExitCode); see $log" }
	} while ($proc.MainWindowHandle -eq 0 -and (Get-Date) -lt $deadline)
	if ($proc.MainWindowHandle -eq 0) { throw "no engine window after $TimeoutSeconds s" }

	$game = [pscustomobject]@{
		Process = $proc; Pid = $proc.Id; Hwnd = [IntPtr]$proc.MainWindowHandle; Log = $log
		Width = $GameProfile.Width; Height = $GameProfile.Height; LogLine = 0; Room = $null; Session = $Session
	}
	Write-TgEvent $Run 'game_start' @{ pid = $proc.Id; session = $Session; log = $log; target = $GameProfile.Target; exe = $ScummvmExe; save_slot = $SaveSlot; saves_from = $SavesFrom; window_size = $WindowSize }
	$game
}

function Stop-TgGame {
	param([Parameter(Mandatory)]$Run, [Parameter(Mandatory)]$Game)
	$crashed = $Game.Process.HasExited
	if (-not $crashed) {
		$Game.Process.CloseMainWindow() | Out-Null
		if (-not $Game.Process.WaitForExit(5000)) { $Game.Process.Kill() }
	}
	Write-TgEvent $Run 'game_stop' @{ pid = $Game.Pid; session = $Game.Session; already_exited = $crashed }
}

function Test-TgGameAlive {
	<# False once the engine process has exited or its window is gone. #>
	param([Parameter(Mandatory)]$Game)
	$Game.Process.Refresh()
	-not $Game.Process.HasExited -and [TgAgent.Native]::IsWindow($Game.Hwnd)
}

# The engine's debug lines the agent reads. Input and room facts only; never
# the [Game] values, clues or the villain (those stay in diagnostics mode).
$script:LogPatterns = [ordered]@{
	click    = '\] click at (?<x>\d+),(?<y>\d+) on (?<hit>.+)$'
	exit     = '\] exit (?<label>.+) clicked: going to (?<room>\S+)'
	refused  = '\] exit (?<object>\S+): the room''s class keeps the gang here'
	room     = '\] room (?<room>ROOM_\S+): opening'
	scene    = '\] scene (?<scene>\S+) starts'
	movie    = '\] Playing movie \((?<movie>\d+)\)'
	movieEnd = '\] movie \((?<movie>\d+)\) ended'
	sound    = '\] play (?<clip>\S+) from (?<archive>[^:]+):'
	soundEnd = '\] sound (?<clip>\S+) ended'
	saved    = '\] player (?<player>.+) saved in slot (?<slot>\d+): (?<result>.+)$'
	finished = '\] credits: the game is over for (?<player>.+)$'
	# The cursor the game draws when the pointer comes onto something new. Only
	# the cursor's name reaches the model (Find-TgCursorSpots); the hovered
	# object's name stays in the log.
	hover    = '\] hover (?<hit>.+), cursor (?<cursor>\S*)$'
}

function Read-TgEngineLog {
	<# The engine log's new lines since the last read, as events. #>
	param([Parameter(Mandatory)]$Game)
	# Read from where the last read stopped (the engine keeps the file open
	# for writing); a line not yet ended waits for the next read.
	$lines = @()
	if (Test-Path -LiteralPath $Game.Log) {
		if (-not $Game.PSObject.Properties['LogPos']) { $Game | Add-Member -NotePropertyName LogPos -NotePropertyValue 0L; $Game | Add-Member -NotePropertyName LogTail -NotePropertyValue '' }
		$fs = [IO.FileStream]::new($Game.Log, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete)
		try {
			if ($fs.Length -gt $Game.LogPos) {
				$fs.Position = $Game.LogPos
				$buf = [byte[]]::new($fs.Length - $Game.LogPos)
				$n = $fs.Read($buf, 0, $buf.Length)
				$Game.LogPos += $n
				$text = $Game.LogTail + [Text.Encoding]::UTF8.GetString($buf, 0, $n)
				$parts = $text -split "`r?`n"
				$Game.LogTail = $parts[-1]
				if ($parts.Count -gt 1) { $lines = @($parts[0..($parts.Count - 2)]) }
				$Game.LogLine += $lines.Count
			}
		} finally { $fs.Dispose() }
	}
	$events = foreach ($l in $lines) {
		foreach ($kind in $script:LogPatterns.Keys) {
			$m = [regex]::Match($l, $script:LogPatterns[$kind])
			if ($m.Success) {
				$e = [ordered]@{ kind = $kind }
				foreach ($g in $m.Groups) { if ($g.Name -notmatch '^\d+$') { $e[$g.Name] = $g.Value } }
				if ($kind -eq 'room') { $Game.Room = $e.room }
				if ($kind -eq 'hover') { $Game | Add-Member -NotePropertyName Hover -NotePropertyValue ([pscustomobject]$e) -Force }
				[pscustomobject]$e
			}
		}
	}
	[pscustomobject]@{ Lines = $lines; Events = @($events) }
}

function Wait-TgEngineEvent {
	<# Waits for an engine event of a kind (and, if given, a field matching a pattern). #>
	param([Parameter(Mandatory)]$Game, [Parameter(Mandatory)][string]$Kind, [string]$Field, [string]$Match = '.', [int]$TimeoutSeconds = 60)
	$deadline = (Get-Date).AddSeconds($TimeoutSeconds)
	while ((Get-Date) -lt $deadline) {
		foreach ($e in (Read-TgEngineLog $Game).Events) {
			if ($e.kind -eq $Kind -and (-not $Field -or $e.$Field -match $Match)) { return $e }
		}
		Start-Sleep -Milliseconds 250
	}
	$null
}

# --- Seeing and acting -------------------------------------------------------

function Save-TgFrame {
	<#
	One frame of the game window's client area, scaled to the game's own size.
	A minimized window can't be captured: it is restored first, without taking
	the focus (SW_SHOWNOACTIVATE), and -Run gets a window_restored event.
	#>
	param([Parameter(Mandatory)]$Game, [Parameter(Mandatory)][string]$Path, $Run)
	if ([TgAgent.Native]::IsIconic($Game.Hwnd)) {
		[TgAgent.Native]::ShowWindow($Game.Hwnd, 4) | Out-Null
		Start-Sleep -Milliseconds 500
		if ($Run) { Write-TgEvent $Run 'window_restored' @{ frame = $Path } }
		if ([TgAgent.Native]::IsIconic($Game.Hwnd)) { throw 'the game window is minimized and did not restore; it has to stay restored to be captured' }
	}
	$graph = "gfxcapture=hwnd=$([int64]$Game.Hwnd):capture_cursor=false,hwdownload,format=bgra,scale=$($Game.Width):$($Game.Height):flags=bicubic"
	# gfxcapture delivers a frame only when the window changes: a scene with
	# nothing moving times out (-138). Then the pointer is moved to a corner,
	# which redraws the game's cursor, and the capture is tried again.
	for ($try = 1; ; $try++) {
		& ffmpeg -hide_banner -loglevel error -y -filter_complex $graph -frames:v 1 $Path
		if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $Path)) { break }
		if ($try -ge 3) { throw "frame capture failed ($LASTEXITCODE)" }
		$code = $LASTEXITCODE
		if ($Run) { Write-TgEvent $Run 'frame_retry' @{ frame = $Path; try = $try; exit_code = $code } }
		[TgAgent.Native]::Move($Game.Hwnd, 1 + 2 * $try, 1 + 2 * $try)
		Start-Sleep -Milliseconds 100
	}
	$Path
}

function Get-TgField { param($Object, [string]$Name) $p = $Object.PSObject.Properties[$Name]; if ($p) { $p.Value } }

function Get-TgCursorWords {
	<# A cursor's name as a player would describe it. #>
	param([string]$Cursor)
	$dirs = @{ U = 'up'; D = 'down'; L = 'left'; R = 'right' }
	if ($Cursor -match '^ANIM_CURSORE(?<d>[UDLR])(?:45(?<s>[LR]))?$') {
		$d = $dirs[$Matches['d']]; if ($Matches['s']) { $d += '-' + $dirs[$Matches['s']] }
		return "an exit arrow pointing $d (a way out)"
	}
	switch ($Cursor) {
		'ANIM_CURSOROPEN' { 'an open hand (something to use, take or talk to)' }
		'ANIM_CURSORARROW' { 'the plain arrow' }
		'ANIM_CURSORSNACK' { 'the snack' }
		'ANIM_CURSORSCRAPPY' { 'Scrappy' }
		'ANIM_CURSORSCRAPPY_ANIM' { 'Scrappy wiggling (he has a hint here)' }
		default { "a different cursor ($(($Cursor -replace '^ANIM_CURSOR', '').ToLowerInvariant()))" }
	}
}

function New-TgSweepOverlay {
	<#
	A copy of a frame with a pointer sweep painted on it: a square at each
	point where the cursor wasn't the plain one, yellow for the open hand, blue
	for an exit arrow, magenta for anything else. What a player would remember
	from feeling around the scene, drawn where they felt it.
	#>
	param([Parameter(Mandatory)][string]$Frame, [Parameter(Mandatory)]$Sweep, [Parameter(Mandatory)][string]$Path)
	Add-Type -AssemblyName System.Drawing
	$src = [Drawing.Image]::FromFile($Frame)
	try { $bmp = [Drawing.Bitmap]::new($src) } finally { $src.Dispose() }
	$g = [Drawing.Graphics]::FromImage($bmp)
	try {
		$brushes = @{
			open = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(120, 255, 230, 0))
			exit = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(120, 0, 150, 255))
			other = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(120, 255, 0, 255))
		}
		$sx = $bmp.Width / 640.0; $sy = $bmp.Height / 480.0
		$half = [int]($Sweep.grid / 2) - 1
		foreach ($p in $Sweep.points) {
			if (-not $p.cursor -or $p.cursor -eq $Sweep.plain) { continue }
			$b = if ($p.cursor -eq 'ANIM_CURSOROPEN') { $brushes.open } elseif ($p.cursor -match '^ANIM_CURSORE[UDLR]') { $brushes.exit } else { $brushes.other }
			$g.FillRectangle($b, [float](($p.x - $half) * $sx), [float](($p.y - $half) * $sy), [float](2 * $half * $sx), [float](2 * $half * $sy))
		}
		$brushes.Values | ForEach-Object { $_.Dispose() }
	} finally { $g.Dispose() }
	$bmp.Save($Path, [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
	$Path
}

function Find-TgCursorSpots {
	<#
	Moves the pointer over the game window in a grid (posted mouse moves, no
	clicks) and returns where the cursor the game draws differs from its plain
	one: what a player finds by moving the mouse around a scene. Hidden
	hotspots that show a cursor turn up here though nothing on screen marks
	them.

	The cursor at each point comes from the engine's input log ("hover ...,
	cursor NAME"), logged when the pointer comes onto something new. A posted
	move while the real mouse is elsewhere is followed by a leave, so the
	first hover line after a move is the point's, and no line means the point
	shows what was showing before. Neighbouring points make one spot when the
	log has them on the same thing, so things side by side stay apart; still,
	only cursor names go into Spots; the hovered
	objects' names are kept in Points for the run's own log.

	Events other than hover lines that the log had meanwhile are returned in
	Events, for the caller to account for (a line that played, a scene).
	#>
	param([Parameter(Mandatory)]$Game, [int]$Grid = 16, [int]$WaitMs = 70, [int]$Top = 0, [int]$Bottom = -1,
		# The game's plain cursor. If the first row mostly shows another (an item
		# or Scrappy is held), the sweep stops there: Aborted, nothing found.
		[string]$ExpectPlain)
	if ($Bottom -lt 0) { $Bottom = $Game.Height - 1 }
	if (-not [TgAgent.Native]::IsWindow($Game.Hwnd)) { throw 'the game window is gone' }
	$size = [TgAgent.Native]::ClientSize($Game.Hwnd)
	$sx = $size[0] / $Game.Width; $sy = $size[1] / $Game.Height
	$other = [Collections.Generic.List[object]]::new()
	# What shows before the first move: the last hover line read so far.
	foreach ($e in (Read-TgEngineLog $Game).Events) { $other.Add($e) }
	$cur = if ($Game.PSObject.Properties['Hover'] -and $Game.Hover) { $Game.Hover } else { $null }
	$cols = [int][math]::Floor(($Game.Width - 1 - $Grid / 2) / $Grid) + 1
	$rows = [int][math]::Floor(($Bottom - $Top - $Grid / 2) / $Grid) + 1
	$cells = New-Object 'object[,]' $rows, $cols
	$points = [Collections.Generic.List[object]]::new()
	$lines = 0
	$watch = [Diagnostics.Stopwatch]::StartNew()
	for ($r = 0; $r -lt $rows; $r++) {
		$y = [int]($Top + $Grid / 2 + $r * $Grid)
		for ($i = 0; $i -lt $cols; $i++) {
			$c = if ($r % 2) { $cols - 1 - $i } else { $i }       # back and forth, row by row
			$x = [int]($Grid / 2 + $c * $Grid)
			[TgAgent.Native]::Move($Game.Hwnd, [int][math]::Floor(($x + 0.5) * $sx), [int][math]::Floor(($y + 0.5) * $sy))
			$hovers = [Collections.Generic.List[object]]::new()
			$t = [Diagnostics.Stopwatch]::StartNew(); $ms = $null; $ms2 = $null
			# The point's line and the leave's after it: once both are in, the
			# point is done; a point with no line waits out WaitMs.
			while ($t.ElapsedMilliseconds -lt $WaitMs -and $hovers.Count -lt 2) {
				Start-Sleep -Milliseconds 5
				foreach ($e in (Read-TgEngineLog $Game).Events) { if ($e.kind -eq 'hover') { $hovers.Add($e); if ($null -eq $ms) { $ms = $t.ElapsedMilliseconds } else { $ms2 = $t.ElapsedMilliseconds } } else { $other.Add($e) } }
			}
			$lines += $hovers.Count
			$here = if ($hovers.Count) { $hovers[0] } else { $cur }
			if ($hovers.Count) { $cur = $hovers[$hovers.Count - 1] }
			# A cell is its cursor and the thing under it, so two things side by
			# side with the same cursor stay two spots (a key on the floor beside
			# a character); only the cursor is reported.
			$cells[$r, $c] = if ($here) { "$($here.cursor)|$($here.hit)" } else { $null }
			$points.Add([pscustomobject]@{ x = $x; y = $y; cursor = if ($here) { $here.cursor } else { $null }; hit = if ($here) { $here.hit } else { $null }; ms = $ms; ms2 = $ms2; lines = $hovers.Count })
		}
		if ($r -eq 0 -and $ExpectPlain) {
			$first = ($points | Where-Object cursor | Group-Object cursor | Sort-Object Count -Descending | Select-Object -First 1).Name
			if ($first -and $first -ne $ExpectPlain) {
				$Game | Add-Member -NotePropertyName Hover -NotePropertyValue $cur -Force
				return [pscustomobject]@{ Plain = $first; Spots = @(); Points = $points; Grid = $Grid; Seconds = [math]::Round($watch.Elapsed.TotalSeconds, 1)
					HoverLines = $lines; TookInput = $lines -gt 0; Aborted = "the cursor was $first, not $ExpectPlain"; Events = $other }
			}
		}
	}
	$Game | Add-Member -NotePropertyName Hover -NotePropertyValue $cur -Force
	# The plain cursor is the one most of the scene shows.
	$plain = ($points | Where-Object cursor | Group-Object cursor | Sort-Object Count -Descending | Select-Object -First 1).Name
	# Neighbouring points with the same cursor on the same thing make one spot.
	$seenCell = New-Object 'bool[,]' $rows, $cols
	$spots = [Collections.Generic.List[object]]::new()
	for ($r = 0; $r -lt $rows; $r++) {
		for ($c = 0; $c -lt $cols; $c++) {
			$key = $cells[$r, $c]
			if ($seenCell[$r, $c] -or -not $key) { continue }
			$name = ($key -split '\|', 2)[0]
			if ($name -eq $plain) { continue }
			$queue = [Collections.Generic.Queue[int[]]]::new(); $queue.Enqueue(@($r, $c)); $seenCell[$r, $c] = $true
			$member = [Collections.Generic.List[int[]]]::new()
			while ($queue.Count) {
				$p = $queue.Dequeue(); $member.Add($p)
				foreach ($n in @(@(($p[0] - 1), $p[1]), @(($p[0] + 1), $p[1]), @($p[0], ($p[1] - 1)), @($p[0], ($p[1] + 1)))) {
					if ($n[0] -lt 0 -or $n[0] -ge $rows -or $n[1] -lt 0 -or $n[1] -ge $cols) { continue }
					if ($seenCell[$n[0], $n[1]] -or $cells[$n[0], $n[1]] -ne $key) { continue }
					$seenCell[$n[0], $n[1]] = $true; $queue.Enqueue($n)
				}
			}
			$xs = $member | ForEach-Object { [int]($Grid / 2 + $_[1] * $Grid) }
			$ys = $member | ForEach-Object { [int]($Top + $Grid / 2 + $_[0] * $Grid) }
			$mx = ($xs | Measure-Object -Average).Average; $my = ($ys | Measure-Object -Average).Average
			# The member point nearest the middle, so the spot's point is on it.
			$best = $member | Sort-Object { [math]::Pow([int]($Grid / 2 + $_[1] * $Grid) - $mx, 2) + [math]::Pow([int]($Top + $Grid / 2 + $_[0] * $Grid) - $my, 2) } | Select-Object -First 1
			$spots.Add([pscustomobject]@{
				cursor = $name; words = (Get-TgCursorWords $name); points = $member.Count
				x = [int]($Grid / 2 + $best[1] * $Grid); y = [int]($Top + $Grid / 2 + $best[0] * $Grid)
				left = ($xs | Measure-Object -Minimum).Minimum - [int]($Grid / 2); right = ($xs | Measure-Object -Maximum).Maximum + [int]($Grid / 2)
				top = ($ys | Measure-Object -Minimum).Minimum - [int]($Grid / 2); bottom = ($ys | Measure-Object -Maximum).Maximum + [int]($Grid / 2)
			})
		}
	}
	[pscustomobject]@{
		Plain = $plain; Spots = @($spots | Sort-Object y, x); Points = $points; Grid = $Grid; Seconds = [math]::Round($watch.Elapsed.TotalSeconds, 1)
		HoverLines = $lines; TookInput = $lines -gt 0; Aborted = $null; Events = $other
	}
}

$script:VirtualKeys = @{ Enter = 0x0D; Escape = 0x1B; Space = 0x20; Backspace = 0x08 }

function Test-TgAction {
	<# The checks every action passes before it reaches the game. Returns the problems found. #>
	param([Parameter(Mandatory)]$Action, [int]$Width = 640, [int]$Height = 480)
	$problems = [Collections.Generic.List[string]]::new()
	foreach ($f in 'observation', 'objective', 'action', 'target', 'expected_result', 'confidence') {
		if ($null -eq $Action.PSObject.Properties[$f]) { $problems.Add("missing $f") }
	}
	if ($problems.Count) { return $problems }
	$extra = $Action.PSObject.Properties.Name | Where-Object { $_ -notin 'observation', 'objective', 'action', 'target', 'expected_result', 'confidence' }
	if ($extra) { $problems.Add("unknown fields: $($extra -join ', ')") }
	$c = $Action.confidence -as [double]
	if ($null -eq $c -or $c -lt 0 -or $c -gt 1) { $problems.Add('confidence must be 0 to 1') }
	$t = $Action.target
	if ($t -isnot [psobject] -and $t -isnot [hashtable]) { $problems.Add('target must be an object'); return $problems }
	$inside = { param($x, $y) ($x -is [ValueType]) -and ($y -is [ValueType]) -and $x -ge 0 -and $x -lt $Width -and $y -ge 0 -and $y -lt $Height }
	switch ($Action.action) {
		'click' { if (-not (& $inside (Get-TgField $t x) (Get-TgField $t y))) { $problems.Add("click target outside 0-$($Width-1), 0-$($Height-1)") } }
		'drag' {
			if (-not (& $inside (Get-TgField $t x) (Get-TgField $t y))) { $problems.Add('drag start outside the frame') }
			if (-not (& $inside (Get-TgField $t to_x) (Get-TgField $t to_y))) { $problems.Add('drag end outside the frame') }
		}
		'key' {
			$k = [string](Get-TgField $t key)
			if (-not ($script:VirtualKeys.ContainsKey($k) -or $k -match '^[A-Za-z0-9]$')) { $problems.Add("key '$k' is not allowed") }
		}
		'wait' { $ms = (Get-TgField $t ms) -as [int]; if ($null -eq $ms -or $ms -lt 250 -or $ms -gt 15000) { $problems.Add('wait ms must be 250-15000') } }
		default { $problems.Add("action '$($Action.action)' is not one of click, drag, key, wait") }
	}
	$problems
}

function Invoke-TgAction {
	<# Sends one validated action to the game window as posted messages (the real cursor is never moved). #>
	param([Parameter(Mandatory)]$Game, [Parameter(Mandatory)]$Action)
	$bad = @(Test-TgAction $Action -Width $Game.Width -Height $Game.Height)
	if ($bad.Count) { throw "refused: $($bad -join '; ')" }
	if (-not [TgAgent.Native]::IsWindow($Game.Hwnd)) { throw 'the game window is gone' }
	$size = [TgAgent.Native]::ClientSize($Game.Hwnd)
	$sx = $size[0] / $Game.Width; $sy = $size[1] / $Game.Height
	$t = $Action.target
	switch ($Action.action) {
		# The window pixel at the centre of the game pixel, rounded down, so the
		# engine maps it back to the same game pixel.
		'click' { [TgAgent.Native]::Click($Game.Hwnd, [int][math]::Floor(($t.x + 0.5) * $sx), [int][math]::Floor(($t.y + 0.5) * $sy)) }
		'drag' {
			[TgAgent.Native]::Drag($Game.Hwnd, [int][math]::Floor(($t.x + 0.5) * $sx), [int][math]::Floor(($t.y + 0.5) * $sy),
				[int][math]::Floor(($t.to_x + 0.5) * $sx), [int][math]::Floor(($t.to_y + 0.5) * $sy), 12)
		}
		'key' {
			$k = [string]$t.key
			$vk = if ($script:VirtualKeys.ContainsKey($k)) { $script:VirtualKeys[$k] } else { [int][char]$k.ToUpperInvariant() }
			[TgAgent.Native]::Key($Game.Hwnd, $vk)
		}
		'wait' { Start-Sleep -Milliseconds ([int]$t.ms) }
	}
}

function Wait-TgSettled {
	<#
	Waits until the game has finished reacting to the last action: no new
	engine log line for -QuietMs and no movie still playing, but at least
	-MinMs and at most -MaxMs. A spoken line keeps the log busy (the audio
	channel logs once a second while a clip plays), so a room change that
	comes after a character's line is still caught.
	#>
	param([Parameter(Mandatory)]$Game, [int]$MinMs = 500, [int]$QuietMs = 1500, [int]$MaxMs = 90000)
	$watch = [Diagnostics.Stopwatch]::StartNew()
	$events = [Collections.Generic.List[object]]::new()
	$lastLine = 0; $moviesOpen = 0
	while ($true) {
		$read = Read-TgEngineLog $Game
		if ($read.Lines.Count) { $lastLine = $watch.ElapsedMilliseconds }
		foreach ($e in $read.Events) {
			$events.Add($e)
			if ($e.kind -eq 'movie') { $moviesOpen++ }
			elseif ($e.kind -eq 'movieEnd' -and $moviesOpen -gt 0) { $moviesOpen-- }
		}
		$now = $watch.ElapsedMilliseconds
		if ($now -ge $MaxMs) { break }
		if ($now -ge $MinMs -and $moviesOpen -eq 0 -and $now - $lastLine -ge $QuietMs) { break }
		Start-Sleep -Milliseconds 200
	}
	[pscustomobject]@{ Events = $events; Ms = [int]$watch.ElapsedMilliseconds; TimedOut = $watch.ElapsedMilliseconds -ge $MaxMs }
}

function Get-TgVoiceLines {
	<#
	The voice clips among engine events, as the player heard them: the speaker
	(the clip name's all-capitals part, e.g. SHAGGY) and the words from a
	clip-name-to-text table (Export-VoiceText.ps1). A clip missing from the
	table still says that someone spoke.
	#>
	param([AllowEmptyCollection()][string[]]$Clips = @(), $VoiceText)
	foreach ($clip in $Clips) {
		$who = ($clip -split '[._]' | Where-Object { $_ -cmatch '^[A-Z]{3,}$' } | Select-Object -Last 1)
		if (-not $who) { $who = 'someone' }
		$text = $null
		if ($VoiceText -and $VoiceText.PSObject.Properties[$clip]) { $text = $VoiceText.$clip.text }
		[pscustomobject]@{ clip = $clip; speaker = $who; text = $text }
	}
}

function Get-TgVerification {
	<#
	What the engine log says the last action did, read once the game has
	settled (Wait-TgSettled). This is the part of the engine's data the model
	may see in normal play: whether a click registered, whether it hit
	something, whether the room changed, whether a movie played, whether the
	gang refused an exit (the player sees them stay put and hears why), and
	which voice clips played (the runner turns them into the words the player
	heard). Object names stay out unless -Diagnostics.
	#>
	param([Parameter(Mandatory)]$Game, [Parameter(Mandatory)][AllowEmptyString()][string]$RoomBefore, [switch]$Diagnostics,
		[int]$MinMs = 500, [int]$QuietMs = 1500, [int]$MaxMs = 90000)
	$settled = Wait-TgSettled -Game $Game -MinMs $MinMs -QuietMs $QuietMs -MaxMs $MaxMs
	$ev = $settled.Events
	$clicks = @($ev | Where-Object kind -eq 'click')
	$v = [ordered]@{
		click_registered = $clicks.Count -gt 0
		hit_something    = [bool]($clicks | Where-Object { $_.hit -notmatch '^(-|layer \d+)$' })
		room_before      = $RoomBefore
		room_after       = $Game.Room
		room_changed     = $Game.Room -ne $RoomBefore
		movie_played     = [bool]($ev | Where-Object kind -eq 'movie')
		speech_played    = [bool]($ev | Where-Object kind -eq 'sound')
		exit_refused     = [bool]($ev | Where-Object kind -eq 'refused')
		scenes           = @($ev | Where-Object kind -eq 'scene' | ForEach-Object scene)
		voice_clips      = @($ev | Where-Object { $_.kind -eq 'sound' -and $_.archive -eq 'Voice.dat' } | ForEach-Object clip)
		game_finished    = [bool]($ev | Where-Object kind -eq 'finished')
		settled_ms       = $settled.Ms
		settle_timed_out = $settled.TimedOut
	}
	if ($Diagnostics) { $v.engine_events = $ev }
	[pscustomobject]$v
}

# --- Checkpoints -------------------------------------------------------------

function Save-TgCheckpoint {
	<#
	Keeps a copy of the run's saves folder right after the game has written the
	player's save (the engine writes it in the player's slot as each game room
	starts; the log says "player NAME saved in slot N"). Start-TgGame -SavesFrom
	<checkpoint>\saves -SaveSlot N starts a new run from it. These are the
	game's own saves, made the way the game makes them; nothing is edited.
	#>
	param([Parameter(Mandatory)]$Run, [Parameter(Mandatory)][int]$Slot, [Parameter(Mandatory)][int]$Step, [string]$Room)
	$src = Join-Path $Run.Dir 'saves'
	if (-not (Test-Path -LiteralPath $src)) { return $null }
	$name = '{0:d3}-{1}' -f $Step, ($Room -replace '^ROOM_', '' -replace '[^\w-]', '_')
	$dir = Join-Path $Run.Dir "checkpoints\$name"
	New-Item -ItemType Directory -Force -Path (Join-Path $dir 'saves') | Out-Null
	Copy-Item -Path (Join-Path $src '*') -Destination (Join-Path $dir 'saves') -Force
	$cp = [ordered]@{ run = $Run.Id; game = $Run.GameId; step = $Step; room = $Room; slot = $Slot; time = (Get-Date).ToString('o'); dir = $dir }
	$cp | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $dir 'checkpoint.json') -Encoding utf8
	Write-TgEvent $Run 'checkpoint' $cp
	[pscustomobject]$cp
}

# --- Deciding ----------------------------------------------------------------

function Get-TgActionSchema {
	$s = Get-Content -Raw (Join-Path $PSScriptRoot 'action.schema.json') | ConvertFrom-Json -AsHashtable
	$s.Remove('$comment')
	$s
}

function Invoke-TgDecision {
	<#
	Asks for the next action. Backends:
	  api   - the Claude Messages API (ANTHROPIC_API_KEY, or ANTHROPIC_AUTH_TOKEN as a bearer token);
	  file  - writes step-NNN.request.json and waits for step-NNN.decision.json from outside the
	          loop (an operator). A file decision is an intervention: the run must be assisted.
	#>
	param(
		[Parameter(Mandatory)]$Run, [Parameter(Mandatory)][hashtable]$GameProfile,
		[Parameter(Mandatory)][int]$Step, [Parameter(Mandatory)][string]$Frame, [Parameter(Mandatory)][string]$Context,
		[ValidateSet('api', 'file')][string]$Backend = 'api',
		[string]$Model = 'claude-opus-5-5', [ValidateSet('low', 'medium', 'high')][string]$Effort = 'low',
		[int]$FileTimeoutSeconds = 900,
		[int]$Retries = 6,
		# More images after the frame (a pointer sweep's overlay), PNG.
		[string[]]$ExtraImages = @()
	)
	$stem = Join-Path $Run.Dir ('decisions\step-{0:d3}' -f $Step)
	if ($Backend -eq 'file') {
		Add-TgIntervention $Run "step $Step decided outside the agent's model loop (file backend)"
		[ordered]@{ step = $Step; frame = $Frame; extra_images = $ExtraImages; system = $GameProfile.SystemPrompt; context = $Context; schema = 'tools/agent/action.schema.json' } |
			ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$stem.request.json" -Encoding utf8
		$deadline = (Get-Date).AddSeconds($FileTimeoutSeconds)
		while (-not (Test-Path -LiteralPath "$stem.decision.json")) {
			if ((Get-Date) -gt $deadline) { throw "no decision for step $Step after $FileTimeoutSeconds s" }
			Start-Sleep -Milliseconds 500
		}
		Start-Sleep -Milliseconds 300
		$decision = Get-Content -Raw -LiteralPath "$stem.decision.json" | ConvertFrom-Json
		return [pscustomobject]@{ Action = $decision; Backend = 'file'; Usage = $null; Seconds = $null }
	}

	$headers = @{ 'anthropic-version' = '2026-10-21'; 'anthropic-beta' = 'server-side-fallback-2026-07-01' }
	if ($env:ANTHROPIC_API_KEY) { $headers['x-api-key'] = $env:ANTHROPIC_API_KEY }
	elseif ($env:ANTHROPIC_AUTH_TOKEN) { $headers['Authorization'] = "Bearer $env:ANTHROPIC_AUTH_TOKEN" }
	else { throw 'no API credential: set ANTHROPIC_API_KEY (User scope) or use -Backend file' }
	$content = [Collections.Generic.List[object]]::new()
	foreach ($img in @($Frame) + $ExtraImages) {
		$content.Add(@{ type = 'image'; source = @{ type = 'base64'; media_type = 'image/png'; data = [Convert]::ToBase64String([IO.File]::ReadAllBytes($img)) } })
	}
	$content.Add(@{ type = 'text'; text = $Context })
	$body = [ordered]@{
		model         = $Model
		max_tokens    = 8000
		fallbacks     = 'default'
		system        = @(@{ type = 'text'; text = $GameProfile.SystemPrompt; cache_control = @{ type = 'ephemeral' } })
		output_config = @{ effort = $Effort; format = @{ type = 'json_schema'; schema = (Get-TgActionSchema) } }
		messages      = @(@{
				role    = 'user'
				content = $content.ToArray()
			})
	}
	$json = $body | ConvertTo-Json -Depth 30 -Compress
	$watch = [Diagnostics.Stopwatch]::StartNew()
	# Overload, rate limits, server errors and dropped connections are retried
	# with a growing wait (or the server's retry-after); anything else throws.
	for ($try = 1; ; $try++) {
		try {
			$resp = Invoke-RestMethod -Method Post -Uri 'https://api.anthropic.com/v1/messages' -Headers $headers -ContentType 'application/json' -Body $json -TimeoutSec 180
			break
		} catch {
			$code = if ($_.Exception.PSObject.Properties['Response'] -and $_.Exception.Response) { [int]$_.Exception.Response.StatusCode } else { 0 }
			if ($try -ge $Retries -or ($code -and $code -notin 408, 409, 429, 500, 502, 503, 504, 529)) { throw }
			$wait = 5 * [math]::Pow(2, $try - 1)
			if ($code -and $_.Exception.Response.Headers.RetryAfter -and $_.Exception.Response.Headers.RetryAfter.Delta) { $wait = [math]::Max($wait, $_.Exception.Response.Headers.RetryAfter.Delta.TotalSeconds) }
			Write-TgEvent $Run 'api_retry' @{ step = $Step; try = $try; status = $code; error = "$($_.Exception.Message)"; wait_s = $wait }
			Start-Sleep -Seconds ([math]::Min($wait, 120))
		}
	}
	$watch.Stop()
	$resp | ConvertTo-Json -Depth 30 | Set-Content -LiteralPath "$stem.response.json" -Encoding utf8
	if ($resp.stop_reason -eq 'refusal') { throw "the model declined step $Step ($($resp.stop_details.category))" }
	$text = ($resp.content | Where-Object type -eq 'text' | Select-Object -First 1).text
	if (-not $text) { throw "no text block in the response to step $Step (stop_reason $($resp.stop_reason))" }
	$text | Set-Content -LiteralPath "$stem.decision.json" -Encoding utf8
	[pscustomobject]@{ Action = ($text | ConvertFrom-Json); Backend = "api:$($resp.model)"; Usage = $resp.usage; Seconds = $watch.Elapsed.TotalSeconds }
}

# --- Recording ---------------------------------------------------------------

function Get-TgUnixMicros { [int64](([DateTime]::UtcNow.Ticks - 621355968000000000L) / 10) }

function Start-TgRecording {
	<#
	Records the game window (FFmpeg gfxcapture) and the game process's own
	audio (app-audio-capture.exe, process loopback) as two master files. Both
	are anchored to one wall-clock origin: video frames are stamped with the
	time they pass through FFmpeg, the WAV's sidecar holds its first sample's
	time, and Join-TgRecording lines them up from those.
	#>
	param([Parameter(Mandatory)]$Run, [Parameter(Mandatory)]$Game, [Parameter(Mandatory)][string]$AudioHelper, [int]$Fps = 30,
		# Segment number: its masters go in recording\seg-NNN\ (0: recording\ itself).
		[int]$Segment = 0)
	$dir = if ($Segment -gt 0) { Join-Path $Run.Dir ('recording\seg-{0:d3}' -f $Segment) } else { Join-Path $Run.Dir 'recording' }
	New-Item -ItemType Directory -Force -Path $dir | Out-Null
	$t0 = [int64](Get-TgUnixMicros)
	$rec = [pscustomobject]@{
		Segment = $Segment; Session = $Game.Session; Dir = $dir; T0 = $t0; Video = (Join-Path $dir 'master-video.mkv'); Audio = (Join-Path $dir 'master-audio.wav')
		StopFile = (Join-Path $dir 'stop'); VideoProc = $null; AudioProc = $null; VideoErr = (Join-Path $dir 'ffmpeg-video.log')
	}
	$ap = [Diagnostics.ProcessStartInfo]::new($AudioHelper)
	foreach ($a in '--pid', "$($Game.Pid)", '--out', $rec.Audio, '--stop-file', $rec.StopFile) { $ap.ArgumentList.Add($a) }
	$ap.UseShellExecute = $false; $ap.RedirectStandardError = $true; $ap.CreateNoWindow = $true
	$rec.AudioProc = [Diagnostics.Process]::Start($ap)

	$graph = "gfxcapture=hwnd=$([int64]$Game.Hwnd):capture_cursor=false:max_framerate=$Fps,hwdownload,format=bgra,setpts=(RTCTIME-$t0)/(TB*1000000)"
	$vp = [Diagnostics.ProcessStartInfo]::new('ffmpeg')
	foreach ($a in '-hide_banner', '-loglevel', 'warning', '-nostats', '-filter_complex', $graph, '-copyts', '-fps_mode', 'passthrough',
		'-c:v', 'libx264', '-preset', 'veryfast', '-crf', '16', '-pix_fmt', 'yuv420p', '-f', 'matroska', $rec.Video) { $vp.ArgumentList.Add($a) }
	$vp.UseShellExecute = $false; $vp.RedirectStandardInput = $true; $vp.RedirectStandardError = $true; $vp.CreateNoWindow = $true
	$rec.VideoProc = [Diagnostics.Process]::Start($vp)
	Write-TgEvent $Run 'recording_start' @{ segment = $Segment; session = $Game.Session; t0_unix_us = $t0; video = $rec.Video; audio = $rec.Audio }
	$rec
}

function Stop-TgRecording {
	param([Parameter(Mandatory)]$Run, [Parameter(Mandatory)]$Recording)
	# Video first, then audio, so the audio covers every video frame. FFmpeg
	# can take a few seconds to drain after 'q'.
	# FFmpeg ends by itself if the window closes first (a crash, say).
	if (-not $Recording.VideoProc.HasExited) {
		try { $Recording.VideoProc.StandardInput.Write('q'); $Recording.VideoProc.StandardInput.Flush() } catch { }
	}
	if (-not $Recording.VideoProc.WaitForExit(30000)) { $Recording.VideoProc.Kill() }
	New-Item -ItemType File -Force $Recording.StopFile | Out-Null
	$Recording.VideoProc.StandardError.ReadToEnd() | Set-Content -LiteralPath $Recording.VideoErr
	if (-not $Recording.AudioProc.WaitForExit(30000)) { $Recording.AudioProc.Kill() }
	$Recording.AudioProc.StandardError.ReadToEnd() | Set-Content -LiteralPath (Join-Path $Recording.Dir 'audio-capture.log')
	Write-TgEvent $Run 'recording_stop' @{ segment = $Recording.Segment; video_exit = $Recording.VideoProc.ExitCode; audio_exit = $Recording.AudioProc.ExitCode }
}

function Join-TgRecording {
	<#
	Muxes the two masters into one MP4 at a constant frame rate, cut to the
	span both cover. The masters are kept as they are.
	#>
	param([Parameter(Mandatory)]$Recording, [Parameter(Mandatory)][string]$OutFile, [int]$Fps = 30)
	$v = & ffprobe -v error -show_entries 'format=start_time,duration' -of json $Recording.Video | ConvertFrom-Json
	$vStart = [double]$v.format.start_time; $vEnd = $vStart + [double]$v.format.duration
	$side = Get-Content -Raw "$($Recording.Audio).json" | ConvertFrom-Json
	$aStart = ([double]$side.start_unix_us - $Recording.T0) / 1e6; $aEnd = $aStart + [double]$side.seconds
	$s = [math]::Max($vStart, $aStart); $e = [math]::Min($vEnd, $aEnd)
	if ($e - $s -lt 1) { throw "the video ($vStart-$vEnd s) and audio ($aStart-$aEnd s) barely overlap" }
	$inv = [Globalization.CultureInfo]::InvariantCulture
	# (PowerShell names are case-insensitive: $S would overwrite $s.)
	$sTxt = $s.ToString('0.000', $inv); $eTxt = $e.ToString('0.000', $inv); $off = $aStart.ToString('0.000000', $inv)
	$graph = "[0:v]trim=start=${sTxt}:end=${eTxt},setpts=PTS-STARTPTS,fps=$Fps,format=yuv420p[v];[1:a]atrim=start=${sTxt}:end=${eTxt},asetpts=PTS-STARTPTS[a]"
	& ffmpeg -hide_banner -loglevel error -y -copyts -i $Recording.Video -itsoffset $off -i $Recording.Audio -filter_complex $graph `
		-map '[v]' -map '[a]' -c:v libx264 -preset medium -crf 18 -c:a aac -b:a 192k -movflags +faststart $OutFile
	if ($LASTEXITCODE -ne 0) { throw "mux failed ($LASTEXITCODE)" }
	[pscustomobject]@{ File = $OutFile; VideoSpan = @($vStart, $vEnd); AudioSpan = @($aStart, $aEnd); Cut = @($s, $e) }
}

function Join-TgSegments {
	<#
	Joins segment MP4s (Join-TgRecording results, in order) into one. Where a
	segment overlaps the next (a planned rotation records both for a moment),
	the earlier one is cut where the next begins, by wall clock, so nothing
	plays twice. Where there is a gap (a crash and restart) the two simply
	follow each other; the run log says what happened in between. Returns the
	file and, per segment, its wall-clock span and its offset in the output.
	#>
	param([Parameter(Mandatory)][object[]]$Parts, [Parameter(Mandatory)][string]$OutFile)
	$inv = [Globalization.CultureInfo]::InvariantCulture
	$spans = foreach ($p in $Parts) {
		$startUs = $p.T0 + [int64]($p.Mp4.Cut[0] * 1e6); $endUs = $p.T0 + [int64]($p.Mp4.Cut[1] * 1e6)
		[pscustomobject]@{ File = $p.Mp4.File; Segment = $p.Segment; StartUs = $startUs; EndUs = $endUs; KeepS = ($endUs - $startUs) / 1e6; OffsetS = 0.0 }
	}
	$spans = @($spans)
	for ($i = 0; $i -lt $spans.Count - 1; $i++) {
		if ($spans[$i + 1].StartUs -lt $spans[$i].EndUs) { $spans[$i].KeepS = [math]::Max(0.1, ($spans[$i + 1].StartUs - $spans[$i].StartUs) / 1e6) }
	}
	$off = 0.0
	foreach ($sp in $spans) { $sp.OffsetS = $off; $off += $sp.KeepS }
	if ($spans.Count -eq 1) {
		Copy-Item -LiteralPath $spans[0].File -Destination $OutFile -Force
		return [pscustomobject]@{ File = $OutFile; Segments = $spans }
	}
	$argv = @('-hide_banner', '-loglevel', 'error', '-y')
	foreach ($sp in $spans) { $argv += '-i', $sp.File }
	$graph = (0..($spans.Count - 1) | ForEach-Object {
			$k = $spans[$_].KeepS.ToString('0.000', $inv)
			"[${_}:v]trim=end=$k,setpts=PTS-STARTPTS[v$_];[${_}:a]atrim=end=$k,asetpts=PTS-STARTPTS[a$_]"
		}) -join ';'
	$graph += ';' + ((0..($spans.Count - 1) | ForEach-Object { "[v$_][a$_]" }) -join '') + "concat=n=$($spans.Count):v=1:a=1[v][a]"
	$argv += '-filter_complex', $graph, '-map', '[v]', '-map', '[a]', '-c:v', 'libx264', '-preset', 'medium', '-crf', '18', '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', $OutFile
	& ffmpeg @argv
	if ($LASTEXITCODE -ne 0) { throw "joining segments failed ($LASTEXITCODE)" }
	[pscustomobject]@{ File = $OutFile; Segments = $spans }
}

function Test-TgMedia {
	<# ffprobe's view of a recording: duration, each stream, and the audio's level. #>
	param([Parameter(Mandatory)][string]$Path)
	$p = & ffprobe -v error -show_entries 'format=duration,size:stream=index,codec_type,codec_name,width,height,r_frame_rate,sample_rate,channels,duration' -of json $Path | ConvertFrom-Json
	$vol = (& ffmpeg -hide_banner -i $Path -map 0:a:0 -af volumedetect -f null - 2>&1) -join "`n"
	$mean = [regex]::Match($vol, 'mean_volume: (-?[\d.]+) dB').Groups[1].Value
	$max = [regex]::Match($vol, 'max_volume: (-?[\d.]+) dB').Groups[1].Value
	[pscustomobject]@{
		Path            = $Path
		DurationSeconds = [double]$p.format.duration
		Bytes           = [int64]$p.format.size
		Streams         = $p.streams
		HasVideo        = [bool]($p.streams | Where-Object codec_type -eq 'video')
		HasAudio        = [bool]($p.streams | Where-Object codec_type -eq 'audio')
		AudioMeanDb     = if ($mean) { [double]$mean } else { $null }
		AudioMaxDb      = if ($max) { [double]$max } else { $null }
	}
}

Export-ModuleMember -Function New-TgRun, Write-TgEvent, Add-TgIntervention, Start-TgGame, Stop-TgGame, Test-TgGameAlive, Read-TgEngineLog, Save-TgCheckpoint, Join-TgSegments,
	Wait-TgEngineEvent, Wait-TgSettled, Get-TgVoiceLines, Save-TgFrame, Test-TgAction, Invoke-TgAction, Get-TgVerification, Get-TgActionSchema, Invoke-TgDecision,
	Start-TgRecording, Stop-TgRecording, Join-TgRecording, Test-TgMedia, Find-TgCursorSpots, Get-TgCursorWords, New-TgSweepOverlay

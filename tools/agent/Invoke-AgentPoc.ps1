<#
.SYNOPSIS
WP-146 proof of concept: launch the game, look, decide, act, check, and record.

.DESCRIPTION
One short run of the agent loop on a game profile:
  1. launches the engine with its own config and debug log;
  2. starts recording the game window and the game's own audio;
  3. waits for the profile's ready room;
  4. for each step: captures a frame, asks the decision backend for one action
     (JSON: observation, objective, action, target, expected_result,
     confidence), validates it, sends it to the window, captures the result
     and reads the engine log to verify it;
  5. stops recording, muxes an MP4 and checks it with ffprobe.
Everything lands in a run folder under -OutputRoot: run.jsonl (every line
labelled with the run mode), frames, decisions, the engine log, the master
video and audio per segment, gameplay.mp4 (and gameplay-edited.mp4) and
report.json.

With -Backend file the decisions come from outside the agent's own model
loop, so the run is labelled assisted and each step is logged as an
intervention.

-Steps caps the number of steps; -MaxMinutes, if set, also stops the loop
once that much play time has passed since the ready room (the step under way
finishes). report.json adds up the API's usage and prices it.

Each time the game writes the player's save (as every game room starts), the
run keeps a checkpoint of it under checkpoints\. -ResumeFrom <checkpoint
folder> starts a new run from one.

Stuck: once -StuckSteps steps go by with nothing new (no new scene, line,
room or movie), the model is told so and given the profile's StuckHint; at
twice that, its effort goes up to medium; at -StuckAbortSteps (0: never) the
run stops rather than spend more.

Recording comes in segments (recording\seg-NNN\, masters kept as recorded):
a new one starts every -SegmentMinutes (overlapping the last by a moment, so
nothing is missed) and after a restart. If the game stops (a crash, the
window gone), the run starts it again from the last checkpoint, up to
-MaxRestarts times, and tells the model what was undone. The segments are
joined into gameplay.mp4; New-EditedCopy.ps1 then makes gameplay-edited.mp4
with the model's thinking pauses shortened (-NoEditedCopy to skip).

The run ends at the game's ending (the profile's FinishedEvent), -Steps,
-MaxMinutes, -StuckAbortSteps, -MaxRestarts, less than -MinFreeGB free on the
run folder's drive, a file named stop-run put in the run folder (to end it by
hand: New-Item <run>\stop-run), or an unexpected error; report.json says which
(stop_reason), lists the room transitions, and the video is joined either way.

Pointer sweep: once a scene has gone -StuckSteps steps with nothing new, the
pointer is moved over the whole scene in a grid (-SweepGrid pixels; mouse
moves, no clicks) and the model is told where the cursor changes shape, as a
player finds things by moving the mouse around; hidden hotspots that show a
cursor turn up this way. It runs again in that scene only after something new
has played there (or after a restart). A point waits -SweepWaitMs for the
engine's answer, which comes in 30 ms typically and 61 ms at the 99th
percentile; a point that answers moves on at once. The cursor's name is read from the engine's input log (what the
game draws); the objects' names are not shown to the model. Each sweep is in
sweeps\step-NNN.json. -SweepGrid 0 turns it off.

-Diagnostics also shows the model what a player doesn't see: the engine's
names for what each click hit and for the scenes that played. Every log line
and the report say so ("diagnostics": true); such a run is not plain play.

.EXAMPLE
pwsh tools/agent/Invoke-AgentPoc.ps1 -GamePath D:\scooby -Backend api -Steps 3

.EXAMPLE
pwsh tools/agent/Invoke-AgentPoc.ps1 -GamePath D:\scooby -Backend api -Steps 200 -MaxMinutes 5 -Label m1

.EXAMPLE
pwsh tools/agent/Invoke-AgentPoc.ps1 -GamePath D:\scooby -Steps 200 -MaxMinutes 5 -ResumeFrom C:\pcloud\scooby-engine\agent-runs\<run>\checkpoints\012-P03_Street1
#>
[CmdletBinding()]
param(
	[Parameter(Mandatory)][string]$GamePath,
	[string]$Game = 'showdown',
	[string]$ScummvmExe = 'C:\dev\scummvm\scummvm.exe',
	[string]$OutputRoot = 'C:\pcloud\scooby-engine\agent-runs',
	[ValidateSet('api', 'file')][string]$Backend = 'api',
	[string]$Model = 'claude-opus-5-5',
	[ValidateSet('low', 'medium', 'high')][string]$Effort = 'low',
	[int]$Steps = 1,
	[double]$MaxMinutes = 0,
	[string]$Label = 'poc',
	[int]$MaxSettleMs = 90000,
	[int]$TailSeconds = 6,
	[string]$AudioHelper = (Join-Path $PSScriptRoot 'bin\app-audio-capture.exe'),
	[string]$VoiceText,
	[int]$HistorySteps = 8,
	[string]$ResumeFrom,
	[int]$StuckSteps = 8,
	[int]$StuckAbortSteps = 40,
	[double]$SegmentMinutes = 30,
	[double]$MinFreeGB = 5,
	[int]$MaxRestarts = 3,
	[switch]$NoEditedCopy,
	[switch]$Diagnostics,
	# The pointer sweep when stuck (Find-TgCursorSpots): grid spacing in game
	# pixels (0: no sweep) and how long each point waits for the engine.
	[int]$SweepGrid = 16,
	[int]$SweepWaitMs = 70
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'TerraGlyphAgent.psm1') -Force
$profileData = Import-PowerShellDataFile (Join-Path $PSScriptRoot "games\$Game.psd1")
if (-not (Test-Path $AudioHelper)) { throw "no $AudioHelper; run Build-AppAudioCapture.ps1" }

if (-not $VoiceText) { $VoiceText = "C:\pcloud\scooby-engine\agent-data\$Game-voice-text.json" }
$voiceTable = if (Test-Path -LiteralPath $VoiceText) { (Get-Content -Raw -LiteralPath $VoiceText | ConvertFrom-Json).clips } else { $null }

$mode = if ($Backend -eq 'file') { 'assisted' } else { 'autonomous' }
$run = New-TgRun -OutputRoot $OutputRoot -Mode $mode -GameId $profileData.Id -Label $Label -Diagnostics:$Diagnostics
Write-Host "run $($run.Id) ($mode) in $($run.Dir)"
Write-TgEvent $run 'voice_text' @{ path = $VoiceText; clips = if ($voiceTable) { @($voiceTable.PSObject.Properties).Count } else { 0 } }
if (-not $voiceTable) { Write-Warning "no voice text at $VoiceText; the model will know someone spoke, not what they said (Export-VoiceText.ps1)" }
$resume = $null
if ($ResumeFrom) {
	$resume = Get-Content -Raw -LiteralPath (Join-Path $ResumeFrom 'checkpoint.json') | ConvertFrom-Json
	Write-TgEvent $run 'resume' @{ from = $ResumeFrom; run = $resume.run; step = $resume.step; room = $resume.room; slot = $resume.slot }
}

# What the model is told besides the screenshot (generic; nothing here reads
# game state beyond the engine log's input, room, scene and sound lines).
$heard = [Collections.Generic.List[string]]::new()          # voice clips since the last screenshot
$tried = @{}                                                 # scene -> what was tried there (step, text)
$rooms = [Collections.Generic.List[string]]::new()
$seen = @{ scene = @{}; clip = @{}; room = @{} }             # what has happened at least once this run
$lastNewScene = 0                                            # the step at which a scene played for the first time
$lastProgress = 0                                            # the last step at which anything new happened
$checkpoint = $resume
$stuckLevel = 0
$sweeps = @{}                                                # scene -> the last pointer sweep there
$newSceneIn = @{}                                            # scene -> the step a new scene last played there
$sweepRetryAt = 0                                            # after a sweep the game didn't answer
function Get-SweepText([string]$room) {
	# What the last sweep of this scene found, each spot marked by whether a
	# click has landed on it since.
	$s = $sweeps[$room]
	if (-not $s) { return '' }
	$pad = [int]($s.grid / 2)
	$clicks = @($results | Where-Object { $_.step -gt $s.step -and $_.action -and $_.action.action -eq 'click' -and $_.verification -and $_.verification.room_before -eq $room } | ForEach-Object { $_.action.target })
	$out = foreach ($p in @($s.spots | Select-Object -First 40)) {
		$hit = [bool]($clicks | Where-Object { $_.x -ge $p.left - $pad -and $_.x -le $p.right + $pad -and $_.y -ge $p.top - $pad -and $_.y -le $p.bottom + $pad })
		"- $($p.words) at $($p.x),$($p.y) (spans x $($p.left)-$($p.right), y $($p.top)-$($p.bottom)); clicked since: $(if ($hit) { 'yes' } else { 'NO' })"
	}
	$note = if ($newSceneIn.ContainsKey($room) -and $s.step -lt $newSceneIn[$room]) { ' Something new has happened since, so it may have changed.' } else { '' }
	"`nMoving the pointer over this whole scene at step $($s.step), the cursor changed from $(Get-TgCursorWords $s.plain) at these spots (each one thing; a small spot can be a small thing that is easy to miss on screen):$note`n$(if ($out) { $out -join "`n" } else { '(nowhere)' })`nThe second image is this screenshot with that sweep painted on: yellow squares where the cursor is an open hand, blue where it is an exit arrow, magenta where it is another cursor. Yellow over a place where nothing is drawn is something hidden worth clicking."
}
function Use-Events($events, [int]$at) {
	# Returns what was new in these events; keeps checkpoints as the game saves.
	$new = [ordered]@{ scenes = 0; lines = 0; rooms = 0; movies = 0 }
	$room = $tg.Room
	foreach ($e in $events) {
		switch ($e.kind) {
			'sound' { if ($e.archive -eq 'Voice.dat') { $heard.Add($e.clip); if (-not $seen.clip[$e.clip]) { $seen.clip[$e.clip] = $at; $new.lines++ } } }
			'scene' { if (-not $seen.scene[$e.scene]) { $seen.scene[$e.scene] = $at; $new.scenes++; if ($room) { $newSceneIn["$room"] = $at } } }
			'room' {
				$room = $e.room; if (-not $seen.room[$e.room]) { $seen.room[$e.room] = $at; $new.rooms++ }
				# The engine can log the same room twice on one entry (after the opening movie).
				$last = if ($transitions.Count) { $transitions[$transitions.Count - 1] } else { $null }
				if (-not ($last -and $last.room -eq $e.room -and $last.step -eq $at -and $last.session -eq $session)) {
					$transitions.Add([pscustomobject]@{ step = $at; room = $e.room; t = (Get-Date).ToString('o'); session = $session })
				}
			}
			'finished' { $script:finishedAt = $at }
			'movie' { $new.movies++ }
			'saved' { if ($e.result -eq 'No error') { $script:checkpoint = Save-TgCheckpoint -Run $run -Slot ([int]$e.slot) -Step $at -Room $room } }
		}
	}
	if ($new.scenes) { $script:lastNewScene = $at }
	if ($new.scenes -or $new.lines -or $new.rooms -or $new.movies) { $script:lastProgress = $at }
	[pscustomobject]$new
}
function Get-Outcome($v, $new) {
	if (-not $v) { return 'rejected before it was sent' }
	if ($v.room_changed) { return "the scene changed to $($v.room_after)" }
	if ($v.exit_refused) { return 'the gang refused to leave' }
	if ($v.movie_played) { return 'a movie played' }
	if ($new -and $new.scenes) { return 'something new happened (see what was said)' }
	if ($v.hit_something) { return 'hit something; the scene stayed' }
	if ($v.click_registered) { return 'nothing there' }
	'no click'
}
function Get-Tried([string]$room) {
	# What was tried in this scene; what came before the last new event is
	# marked, since that event may have changed it (an item used, a line said).
	if (-not $tried.ContainsKey($room)) { return '(nothing yet)' }
	$all = @($tried[$room] | Select-Object -Last 20)
	$old = @($all | Where-Object { $_.step -lt $lastNewScene })
	$now = @($all | Where-Object { $_.step -ge $lastNewScene })
	$out = @()
	if ($old.Count) { $out += "Before step $($lastNewScene), when something new happened (these may work differently now):"; $out += $old.text }
	if ($old.Count -and $now.Count) { $out += 'Since then:' }
	if ($now.Count) { $out += $now.text }
	$out -join "`n"
}
function Get-Target($a) {
	if (-not $a) { return '(no action yet)' }
	if ($a.action -eq 'wait') { return "wait $($a.target.ms) ms" }
	if ($a.action -eq 'key') { return "key $($a.target.key)" }
	"$($a.action) '$($a.target.label)' at $($a.target.x),$($a.target.y)"
}
$tg = $null; $rec = $null; $playMinutes = 0
$transitions = [Collections.Generic.List[object]]::new()     # every room the engine opened, in order
$finishedAt = 0; $stopReason = 'step limit'; $runError = $null
$playClock = $null
$results = [Collections.Generic.List[object]]::new()
$segments = [Collections.Generic.List[object]]::new()      # every recording, in order
$sweepLog = [Collections.Generic.List[object]]::new()      # every pointer sweep, in order
$session = 0; $restarts = 0; $restartNote = ''; $step = 1
function Start-Session([string]$Why) {
	# One engine process with its own recording segment: from the last
	# checkpoint if there is one (a -ResumeFrom checkpoint counts), else new.
	$script:session++
	$cp = $script:checkpoint
	if ($cp) {
		$script:tg = Start-TgGame -Run $run -GameProfile $profileData -GamePath $GamePath -ScummvmExe $ScummvmExe -Session $session -SaveSlot $cp.slot -SavesFrom (Join-Path $cp.dir 'saves')
		$readyRoom = $cp.room
	} else {
		$script:tg = Start-TgGame -Run $run -GameProfile $profileData -GamePath $GamePath -ScummvmExe $ScummvmExe -Session $session
		$readyRoom = $profileData.ReadyRoom
	}
	$script:rec = Start-TgRecording -Run $run -Game $tg -AudioHelper $AudioHelper -Segment ($segments.Count + 1)
	$segments.Add($rec)
	$script:segmentClock = [Diagnostics.Stopwatch]::StartNew()
	$ready = Wait-TgEngineEvent -Game $tg -Kind room -Field room -Match "^$readyRoom$" -TimeoutSeconds 90
	if (-not $ready) { throw "$readyRoom never came up" }
	Write-TgEvent $run 'ready' @{ room = $tg.Room; session = $session; why = $Why; checkpoint = if ($cp) { $cp.dir } else { $null } }
	$transitions.Add([pscustomobject]@{ step = $step; room = $tg.Room; t = (Get-Date).ToString('o'); session = $session })
	# The room's opening lines (a loaded save starts with them too) hold input
	# until they end; what was said is the first thing the model hears.
	$opening = Wait-TgSettled -Game $tg -MinMs 3000 -QuietMs 2000 -MaxMs 60000
	Use-Events $opening.Events $step | Out-Null
	if ($tg.Room -and -not $rooms.Contains($tg.Room)) { $rooms.Add($tg.Room) }
	$seen.room[$tg.Room] = $step
}
function Restart-Game([string]$Reason) {
	# The game stopped: close out its segment and start it again from the last
	# checkpoint. Returns $false once -MaxRestarts is used up.
	$code = try { $tg.Process.ExitCode } catch { $null }
	Write-TgEvent $run 'game_stopped' @{ step = $step; session = $session; exit_code = $code; error = $Reason; checkpoint = if ($checkpoint) { $checkpoint.dir } else { $null } }
	Stop-TgRecording -Run $run -Recording $rec
	Stop-TgGame -Run $run -Game $tg
	if ($restarts -ge $MaxRestarts) { Write-TgEvent $run 'restart_limit' @{ step = $step; restarts = $restarts }; return $false }
	$script:restarts++
	Start-Session "restart $restarts after the game stopped at step $step"
	$script:restartNote = if ($checkpoint) {
		"`nThe game stopped at step $step and was started again from its save at the start of $($checkpoint.room) (step $($checkpoint.step)). Anything done after that is undone."
	} else { "`nThe game stopped at step $step and was started again from the beginning." }
	$script:lastNewScene = $step          # what was tried before is marked as possibly changed
	$script:sweeps = @{}                  # and what the sweeps found, from a game that went back
	$script:lastProgress = $step
	$true
}
$driveRoot = [IO.Path]::GetPathRoot((Resolve-Path -LiteralPath $run.Dir).Path)
try {
	Start-Session 'start'

	$playClock = [Diagnostics.Stopwatch]::StartNew()
	$last = $null
	for ($step = 1; $step -le $Steps; $step++) {
		if ($finishedAt) {
			Write-TgEvent $run 'game_finished' @{ step = $finishedAt; steps_done = $step - 1 }
			$stopReason = "the game's ending (credits) at step $finishedAt"; break
		}
		if ($MaxMinutes -gt 0 -and $playClock.Elapsed.TotalMinutes -ge $MaxMinutes) {
			Write-TgEvent $run 'time_cap' @{ minutes = $MaxMinutes; steps_done = $step - 1 }
			$stopReason = "the time cap ($MaxMinutes minutes)"; break
		}
		# A file named stop-run in the run folder ends the run between steps, with
		# its report and video, as a cap would (killing the process loses both).
		if (Test-Path -LiteralPath (Join-Path $run.Dir 'stop-run')) {
			Write-TgEvent $run 'stopped_by_hand' @{ steps_done = $step - 1 }
			$stopReason = 'stopped by hand (stop-run file)'; break
		}
		$freeGB = [IO.DriveInfo]::new($driveRoot).AvailableFreeSpace / 1GB
		if ($freeGB -lt $MinFreeGB) {
			Write-TgEvent $run 'disk_low' @{ step = $step; free_gb = [math]::Round($freeGB, 2); min_gb = $MinFreeGB }
			$stopReason = "low disk space ($([math]::Round($freeGB, 1)) GB free)"; break
		}
		if (-not (Test-TgGameAlive $tg)) {
			if (Restart-Game 'the game was not running at the start of the step') { $step--; continue } else { $stopReason = "the restart limit ($MaxRestarts)"; break }
		}
		# A new segment every -SegmentMinutes: the next starts before the last
		# stops, so the two overlap and Join-TgSegments cuts the seam.
		if ($SegmentMinutes -gt 0 -and $segmentClock.Elapsed.TotalMinutes -ge $SegmentMinutes) {
			$old = $rec
			$rec = Start-TgRecording -Run $run -Game $tg -AudioHelper $AudioHelper -Segment ($segments.Count + 1)
			$segments.Add($rec); $segmentClock = [Diagnostics.Stopwatch]::StartNew()
			Start-Sleep -Seconds 2
			Stop-TgRecording -Run $run -Recording $old
			Write-TgEvent $run 'segment_rotate' @{ step = $step; from = $old.Segment; to = $rec.Segment }
		}
		try {
		$acted = $false; $d = $null
		Use-Events (Read-TgEngineLog $tg).Events $step | Out-Null
		if ($tg.Room -and -not $rooms.Contains($tg.Room)) { $rooms.Add($tg.Room) }
		# The pointer sweep: once nothing new has happened for -StuckSteps steps,
		# in a scene not swept since something new last played in it (a scene
		# revisited unchanged keeps its sweep: in M2b four sweeps of the Town
		# Center found the same spots).
		$here = "$($tg.Room)"; $prevSweep = $sweeps[$here]
		$changedAt = if ($newSceneIn.ContainsKey($here)) { $newSceneIn[$here] } else { 0 }
		# Not in a scene just entered (a menu visited on the way): three steps in it first.
		$enteredAt = ($transitions | Where-Object room -eq $here | Select-Object -Last 1).step
		if ($SweepGrid -gt 0 -and $StuckSteps -gt 0 -and ($step - 1 - $lastProgress) -ge $StuckSteps -and $step -ge $sweepRetryAt -and
			$null -ne $enteredAt -and ($step - $enteredAt) -ge 3 -and
			(-not $prevSweep -or $prevSweep.step -lt $changedAt)) {
			$sw = Find-TgCursorSpots -Game $tg -Grid $SweepGrid -WaitMs $SweepWaitMs -ExpectPlain $profileData.PlainCursor
			Use-Events $sw.Events $step | Out-Null
			$file = Join-Path $run.Dir ('sweeps\step-{0:d3}.json' -f $step)
			New-Item -ItemType Directory -Force (Split-Path $file) | Out-Null
			[ordered]@{ step = $step; room = $here; grid = $sw.Grid; wait_ms = $SweepWaitMs; seconds = $sw.Seconds; plain = $sw.Plain; hover_lines = $sw.HoverLines; spots = $sw.Spots; points = $sw.Points } |
				ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $file -Encoding utf8
			$spotsOut = @($sw.Spots | ForEach-Object { [ordered]@{ cursor = $_.cursor; x = $_.x; y = $_.y; left = $_.left; right = $_.right; top = $_.top; bottom = $_.bottom; points = $_.points } })
			Write-TgEvent $run 'sweep' @{ step = $step; room = $here; grid = $sw.Grid; seconds = $sw.Seconds; plain = $sw.Plain; took_input = $sw.TookInput; aborted = $sw.Aborted; hover_lines = $sw.HoverLines; spots = $spotsOut; file = $file }
			$sweepLog.Add([pscustomobject]@{ step = $step; room = $here; seconds = $sw.Seconds; took_input = $sw.TookInput; aborted = $sw.Aborted; spots = $sw.Spots.Count })
			if ($sw.Aborted) {
				$sweepRetryAt = $step + 1                     # something was held; the next click usually puts it down
			} elseif ($sw.TookInput -and $tg.Room -eq $here) {
				$sweeps[$here] = [pscustomobject]@{ step = $step; grid = $sw.Grid; plain = $sw.Plain; spots = $sw.Spots; points = $sw.Points }
			} else { $sweepRetryAt = $step + 4 }          # the game wasn't taking input: try again in a few steps
		}
		$before = Save-TgFrame -Game $tg -Run $run -Path (Join-Path $run.Dir ('frames\step-{0:d3}-before.png' -f $step))

		$lines = @(Get-TgVoiceLines -Clips $heard.ToArray() -VoiceText $voiceTable)
		$heard.Clear()
		$heardText = if ($lines.Count) { ($lines | ForEach-Object { if ($_.text) { "$($_.speaker): `"$($_.text)`"" } else { "$($_.speaker) spoke (no transcript)" } }) -join "`n" } else { '(nothing)' }
		$recent = @($results | Select-Object -Last $HistorySteps | ForEach-Object { "step $($_.step): $(Get-Target $_.action) -> $($_.outcome)" }) -join "`n"

		# Stuck: nothing new for a while. Level 1 tells the model; 2 also raises
		# its effort; at -StuckAbortSteps the run stops.
		$idle = $step - 1 - $lastProgress
		$level = if ($StuckSteps -le 0) { 0 } elseif ($idle -ge 2 * $StuckSteps) { 2 } elseif ($idle -ge $StuckSteps) { 1 } else { 0 }
		if ($level -ne $stuckLevel) { Write-TgEvent $run 'stuck' @{ step = $step; level = $level; steps_without_progress = $idle }; $stuckLevel = $level }
		if ($StuckAbortSteps -gt 0 -and $idle -ge $StuckAbortSteps) {
			Write-TgEvent $run 'stuck_abort' @{ step = $step; steps_without_progress = $idle; checkpoint = if ($checkpoint) { $checkpoint.dir } else { $null } }
			$stopReason = "stuck: nothing new for $idle steps"; break
		}
		$stuckText = if ($level) {
			"`nNothing new has happened for $idle steps (no new scene, line or place). What you have been doing isn't working: try something you haven't tried, somewhere you haven't tried it.$(if ($profileData.StuckHint) { ' ' + $profileData.StuckHint })"
		} else { '' }
		$stepEffort = if ($level -ge 2 -and $Effort -eq 'low') { 'medium' } else { $Effort }
		$diagText = ''
		if ($Diagnostics -and $last -and $last.PSObject.Properties['engine_events']) {
			$hits = @($last.engine_events | Where-Object kind -eq 'click' | ForEach-Object hit)
			$scn = @($last.engine_events | Where-Object kind -eq 'scene' | ForEach-Object scene)
			$diagText = "`nEngine detail (diagnostics run): your last click hit $(if ($hits.Count) { $hits -join ', ' } else { 'nothing' }); scenes that played: $(if ($scn.Count) { $scn -join ', ' } else { 'none' })."
		}

		$context = @"
Step $step. Scene: $($tg.Room). Scenes visited: $($rooms -join ', ').
Heard since your last screenshot:
$heardText
Tried in this scene so far:
$(Get-Tried "$($tg.Room)")$(Get-SweepText "$($tg.Room)")
Last steps:
$(if ($recent) { $recent } else { '(none)' })$restartNote$diagText$stuckText
Choose the next action.
"@
		$restartNote = ''
		Write-TgEvent $run 'context' @{ step = $step; scene = $tg.Room; heard = $lines; stuck_level = $level; effort = $stepEffort; text = $context }
		$extra = @()
		if ($sweeps[$here] -and $tg.Room -eq $here) {
			$extra = @(New-TgSweepOverlay -Frame $before -Sweep $sweeps[$here] -Path (Join-Path $run.Dir ('frames\step-{0:d3}-sweep.png' -f $step)))
		}
		$d = Invoke-TgDecision -Run $run -GameProfile $profileData -Step $step -Frame $before -Context $context -Backend $Backend -Model $Model -Effort $stepEffort -ExtraImages $extra
		$problems = @(Test-TgAction $d.Action -Width $tg.Width -Height $tg.Height)
		Write-TgEvent $run 'decision' @{ step = $step; backend = $d.Backend; seconds = $d.Seconds; usage = $d.Usage; action = $d.Action; problems = $problems }
		if ($problems.Count) {
			Write-TgEvent $run 'action_rejected' @{ step = $step; problems = $problems }
			$results.Add([pscustomobject]@{ step = $step; action = $d.Action; rejected = $problems; verification = $null; outcome = (Get-Outcome $null $null) })
			continue
		}
		$acted = $false
		Use-Events (Read-TgEngineLog $tg).Events $step | Out-Null        # while the model was deciding
		$roomBefore = $tg.Room
		Invoke-TgAction -Game $tg -Action $d.Action
		$acted = $true
		Write-TgEvent $run 'action' @{ step = $step; action = $d.Action.action; target = $d.Action.target }
		$last = Get-TgVerification -Game $tg -RoomBefore $roomBefore -MaxMs $MaxSettleMs -Diagnostics
		$new = Use-Events $last.engine_events $step
		if (-not $Diagnostics) { $last.PSObject.Properties.Remove('engine_events') }
		$outcome = Get-Outcome $last $new
		if ($d.Action.action -ne 'wait') {
			if (-not $tried.ContainsKey("$roomBefore")) { $tried["$roomBefore"] = [Collections.Generic.List[object]]::new() }
			$tried["$roomBefore"].Add([pscustomobject]@{ step = $step; text = "step ${step}: $(Get-Target $d.Action) -> $outcome" })
		}
		$after = Save-TgFrame -Game $tg -Run $run -Path (Join-Path $run.Dir ('frames\step-{0:d3}-after.png' -f $step))
		Write-TgEvent $run 'result' @{ step = $step; verification = $last; new = $new; outcome = $outcome; frame_after = $after }
		$results.Add([pscustomobject]@{ step = $step; action = $d.Action; rejected = @(); verification = $last; new = $new; outcome = $outcome; effort = $stepEffort; frame_before = $before; frame_after = $after; usage = $d.Usage; decide_seconds = $d.Seconds })
		} catch {
			# Only a stopped game is handled here; anything else ends the run.
			if (Test-TgGameAlive $tg) { throw }
			$err = "$($_.Exception.Message)"
			$results.Add([pscustomobject]@{ step = $step; action = if ($d) { $d.Action } else { $null }; rejected = @(); verification = $null; outcome = 'the game stopped'; acted = $acted; error = $err
				usage = if ($d) { $d.Usage } else { $null } })
			if (-not (Restart-Game $err)) { $stopReason = "the restart limit ($MaxRestarts)"; break }
		}
		$d = $null
		if ($finishedAt) { continue }      # the check at the top of the loop ends the run
	}
	if ($finishedAt -and $stopReason -notlike "the game's ending*") { $stopReason = "the game's ending (credits) at step $finishedAt" }
	Start-Sleep -Seconds $TailSeconds
}
catch {
	# An unexpected error still leaves a joined video and a report.
	$runError = "$($_.Exception.Message)"
	$stopReason = "error: $runError"
	Write-TgEvent $run 'run_error' @{ step = $step; error = $runError; where = "$($_.InvocationInfo.ScriptName):$($_.InvocationInfo.ScriptLineNumber)" }
	Write-Warning "run error at step ${step}: $runError"
}
finally {
	if ($playClock) { $playMinutes = $playClock.Elapsed.TotalMinutes }
	if ($rec -and -not $rec.VideoProc.HasExited) { Stop-TgRecording -Run $run -Recording $rec }
	elseif ($rec -and -not (Test-Path -LiteralPath $rec.StopFile)) { Stop-TgRecording -Run $run -Recording $rec }
	if ($tg) { Stop-TgGame -Run $run -Game $tg }
}

# Each segment muxed on its own (kept), joined into gameplay.mp4, and the
# edited copy made (Join-RunRecording.ps1 can do this again later).
$joined = & (Join-Path $PSScriptRoot 'Join-RunRecording.ps1') -RunDir $run.Dir -NoEditedCopy:$NoEditedCopy
foreach ($u in $joined.Unusable) { Write-TgEvent $run 'segment_unusable' @{ segment = $u.segment; error = $u.error } }
if ($joined.EditedError) { Write-TgEvent $run 'edited_copy_failed' @{ error = $joined.EditedError } }
if ($joined.MarkedError) { Write-TgEvent $run 'click_marks_failed' @{ error = $joined.MarkedError } }
$mp4 = [pscustomobject]@{ File = $joined.File; Segments = $joined.Segments }
$media = $joined.Media
$edited = $joined.Edited
$checks = [ordered]@{
	mp4_exists         = Test-Path $mp4.File
	has_video          = $media.HasVideo
	has_audio          = $media.HasAudio
	duration_ok        = $media.DurationSeconds -ge 10
	audio_not_silent   = $null -ne $media.AudioMeanDb -and $media.AudioMeanDb -gt -60
	every_action_valid = -not ($results | Where-Object { $_.rejected.Count })
	click_registered   = [bool]($results | Where-Object { $_.verification -and $_.verification.click_registered })
}
# Cost from the API's own usage counts. Rates are USD per million tokens
# (input, output); a cache write is 1.25x input. The cache-read rate differs
# by model, so it is priced here at the full input rate: an upper bound.
$rates = @{ 'claude-opus-5-5' = @(4, 20); 'claude-sonnet-5-5' = @(2, 10); 'claude-haiku-5-5' = @(0.10, 0.50); 'claude-fable-5-2' = @(8, 40) }
function Get-UsageCount($u, $n) { $p = $u.PSObject.Properties[$n]; if ($p -and $null -ne $p.Value) { [int64]$p.Value } else { 0L } }
$tok = [ordered]@{ input = 0L; output = 0L; cache_write = 0L; cache_read = 0L }
foreach ($r in $results) {
	if (-not $r.PSObject.Properties['usage'] -or -not $r.usage) { continue }
	$tok.input += (Get-UsageCount $r.usage 'input_tokens')
	$tok.output += (Get-UsageCount $r.usage 'output_tokens')
	$tok.cache_write += (Get-UsageCount $r.usage 'cache_creation_input_tokens')
	$tok.cache_read += (Get-UsageCount $r.usage 'cache_read_input_tokens')
}
$cost = $null
if ($Backend -eq 'api' -and $rates.ContainsKey($Model)) {
	$in = $rates[$Model][0]; $out = $rates[$Model][1]
	$usd = ($tok.input * $in + $tok.cache_write * $in * 1.25 + $tok.cache_read * $in + $tok.output * $out) / 1e6
	$cost = [ordered]@{
		tokens = $tok; usd = [math]::Round($usd, 4); play_minutes = [math]::Round($playMinutes, 2)
		usd_per_hour = if ($playMinutes -gt 0) { [math]::Round($usd * 60 / $playMinutes, 2) } else { $null }
		steps_per_hour = if ($playMinutes -gt 0) { [math]::Round($results.Count * 60 / $playMinutes, 1) } else { $null }
		note = 'cache reads priced at the full input rate (upper bound)'
	}
}
$report = [ordered]@{
	run = $run.Id; mode = $run.Mode; diagnostics = [bool]$Diagnostics; interventions = $run.Interventions; backend = $Backend; model = if ($Backend -eq 'api') { $Model } else { $null }
	play_minutes = [math]::Round($playMinutes, 2); cost = $cost
	sessions = $session; restarts = $restarts; segments = $segments.Count; edited_copy = $edited; marked_copy = $joined.Marked
	resumed_from = $ResumeFrom; last_checkpoint = if ($checkpoint) { $checkpoint.dir } else { $null }
	stop_reason = $stopReason; finished = [bool]$finishedAt; steps_done = $results.Count
	actions = @($results | Where-Object { $_.verification }).Count; room_transitions = $transitions
	rooms = $rooms; new_scenes = $seen.scene.Count; lines_heard = $seen.clip.Count; sweeps = $sweepLog
	steps = $results; recording = $mp4; media = $media; checks = $checks; passed = -not ($checks.Values -contains $false)
}
$report | ConvertTo-Json -Depth 12 | Set-Content (Join-Path $run.Dir 'report.json') -Encoding utf8
Write-TgEvent $run 'run_end' @{ passed = $report.passed; stop_reason = $stopReason; checks = $checks; interventions = $run.Interventions }
$checks.GetEnumerator() | ForEach-Object { '{0,-20} {1}' -f $_.Key, $_.Value }
"mp4: $($mp4.File)  $([math]::Round($media.DurationSeconds,2)) s, audio mean $($media.AudioMeanDb) dB"
"report: $(Join-Path $run.Dir 'report.json')"

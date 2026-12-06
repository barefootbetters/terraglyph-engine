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
video and audio, poc.mp4 and report.json.

With -Backend file the decisions come from outside the agent's own model
loop, so the run is labelled assisted and each step is logged as an
intervention.

-Steps caps the number of steps; -MaxMinutes, if set, also stops the loop
once that much play time has passed since the ready room (the step under way
finishes). report.json adds up the API's usage and prices it.

.EXAMPLE
pwsh tools/agent/Invoke-AgentPoc.ps1 -GamePath D:\scooby -Backend api -Steps 3

.EXAMPLE
pwsh tools/agent/Invoke-AgentPoc.ps1 -GamePath D:\scooby -Backend api -Steps 200 -MaxMinutes 5 -Label m1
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
	[int]$HistorySteps = 8
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'TerraGlyphAgent.psm1') -Force
$profileData = Import-PowerShellDataFile (Join-Path $PSScriptRoot "games\$Game.psd1")
if (-not (Test-Path $AudioHelper)) { throw "no $AudioHelper; run Build-AppAudioCapture.ps1" }

if (-not $VoiceText) { $VoiceText = "C:\pcloud\scooby-engine\agent-data\$Game-voice-text.json" }
$voiceTable = if (Test-Path -LiteralPath $VoiceText) { (Get-Content -Raw -LiteralPath $VoiceText | ConvertFrom-Json).clips } else { $null }

$mode = if ($Backend -eq 'file') { 'assisted' } else { 'autonomous' }
$run = New-TgRun -OutputRoot $OutputRoot -Mode $mode -GameId $profileData.Id -Label $Label
Write-Host "run $($run.Id) ($mode) in $($run.Dir)"
Write-TgEvent $run 'voice_text' @{ path = $VoiceText; clips = if ($voiceTable) { @($voiceTable.PSObject.Properties).Count } else { 0 } }
if (-not $voiceTable) { Write-Warning "no voice text at $VoiceText; the model will know someone spoke, not what they said (Export-VoiceText.ps1)" }

# What the model is told besides the screenshot (generic; nothing here reads game state).
$heard = [Collections.Generic.List[string]]::new()          # voice clips since the last screenshot
$tried = @{}                                                 # scene -> what was tried there and what came of it
$rooms = [Collections.Generic.List[string]]::new()
function Add-Heard($events) { foreach ($e in $events) { if ($e.kind -eq 'sound' -and $e.archive -eq 'Voice.dat') { $heard.Add($e.clip) } } }
function Get-Outcome($v) {
	if (-not $v) { return 'rejected before it was sent' }
	if ($v.room_changed) { return "the scene changed to $($v.room_after)" }
	if ($v.exit_refused) { return 'the gang refused to leave' }
	if ($v.movie_played) { return 'a movie played' }
	if ($v.hit_something) { return 'hit something; the scene stayed' }
	if ($v.click_registered) { return 'nothing there' }
	'no click'
}
function Get-Target($a) {
	if ($a.action -eq 'wait') { return "wait $($a.target.ms) ms" }
	if ($a.action -eq 'key') { return "key $($a.target.key)" }
	"$($a.action) '$($a.target.label)' at $($a.target.x),$($a.target.y)"
}
$tg = $null; $rec = $null; $playMinutes = 0
$results = [Collections.Generic.List[object]]::new()
try {
	$tg = Start-TgGame -Run $run -GameProfile $profileData -GamePath $GamePath -ScummvmExe $ScummvmExe
	$rec = Start-TgRecording -Run $run -Game $tg -AudioHelper $AudioHelper
	$ready = Wait-TgEngineEvent -Game $tg -Kind room -Field room -Match "^$($profileData.ReadyRoom)$" -TimeoutSeconds 90
	if (-not $ready) { throw "$($profileData.ReadyRoom) never came up" }
	Write-TgEvent $run 'ready' @{ room = $tg.Room }
	Start-Sleep -Seconds 3

	$playClock = [Diagnostics.Stopwatch]::StartNew()
	$last = $null
	for ($step = 1; $step -le $Steps; $step++) {
		if ($MaxMinutes -gt 0 -and $playClock.Elapsed.TotalMinutes -ge $MaxMinutes) {
			Write-TgEvent $run 'time_cap' @{ minutes = $MaxMinutes; steps_done = $step - 1 }
			break
		}
		Add-Heard (Read-TgEngineLog $tg).Events
		if ($tg.Room -and -not $rooms.Contains($tg.Room)) { $rooms.Add($tg.Room) }
		$before = Save-TgFrame -Game $tg -Path (Join-Path $run.Dir ('frames\step-{0:d3}-before.png' -f $step))

		$lines = @(Get-TgVoiceLines -Clips $heard.ToArray() -VoiceText $voiceTable)
		$heard.Clear()
		$heardText = if ($lines.Count) { ($lines | ForEach-Object { if ($_.text) { "$($_.speaker): `"$($_.text)`"" } else { "$($_.speaker) spoke (no transcript)" } }) -join "`n" } else { '(nothing)' }
		$recent = @($results | Select-Object -Last $HistorySteps | ForEach-Object { "step $($_.step): $(Get-Target $_.action) -> $(Get-Outcome $_.verification)" }) -join "`n"
		$here = if ($tried.ContainsKey("$($tg.Room)")) { ($tried["$($tg.Room)"] | Select-Object -Last 20) -join "`n" } else { '(nothing yet)' }
		$context = @"
Step $step. Scene: $($tg.Room). Scenes visited: $($rooms -join ', ').
Heard since your last screenshot:
$heardText
Tried in this scene so far:
$here
Last steps:
$(if ($recent) { $recent } else { '(none)' })
Choose the next action.
"@
		Write-TgEvent $run 'context' @{ step = $step; scene = $tg.Room; heard = $lines }
		$d = Invoke-TgDecision -Run $run -GameProfile $profileData -Step $step -Frame $before -Context $context -Backend $Backend -Model $Model -Effort $Effort
		$problems = @(Test-TgAction $d.Action -Width $tg.Width -Height $tg.Height)
		Write-TgEvent $run 'decision' @{ step = $step; backend = $d.Backend; seconds = $d.Seconds; usage = $d.Usage; action = $d.Action; problems = $problems }
		if ($problems.Count) {
			Write-TgEvent $run 'action_rejected' @{ step = $step; problems = $problems }
			$results.Add([pscustomobject]@{ step = $step; action = $d.Action; rejected = $problems; verification = $null })
			continue
		}
		Add-Heard (Read-TgEngineLog $tg).Events        # spoken while the model was deciding
		$roomBefore = $tg.Room
		Invoke-TgAction -Game $tg -Action $d.Action
		Write-TgEvent $run 'action' @{ step = $step; action = $d.Action.action; target = $d.Action.target }
		$last = Get-TgVerification -Game $tg -RoomBefore $roomBefore -MaxMs $MaxSettleMs
		foreach ($c in $last.voice_clips) { $heard.Add($c) }
		if ($d.Action.action -ne 'wait') {
			if (-not $tried.ContainsKey("$roomBefore")) { $tried["$roomBefore"] = [Collections.Generic.List[string]]::new() }
			$tried["$roomBefore"].Add("$(Get-Target $d.Action) -> $(Get-Outcome $last)")
		}
		$after = Save-TgFrame -Game $tg -Path (Join-Path $run.Dir ('frames\step-{0:d3}-after.png' -f $step))
		Write-TgEvent $run 'result' @{ step = $step; verification = $last; frame_after = $after }
		$results.Add([pscustomobject]@{ step = $step; action = $d.Action; rejected = @(); verification = $last; frame_before = $before; frame_after = $after; usage = $d.Usage; decide_seconds = $d.Seconds })
	}
	$playMinutes = $playClock.Elapsed.TotalMinutes
	Start-Sleep -Seconds $TailSeconds
}
finally {
	if ($rec) { Stop-TgRecording -Run $run -Recording $rec }
	if ($tg) { Stop-TgGame -Run $run -Game $tg }
}

$mp4 = Join-TgRecording -Recording $rec -OutFile (Join-Path $run.Dir 'poc.mp4')
$media = Test-TgMedia $mp4.File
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
	run = $run.Id; mode = $run.Mode; interventions = $run.Interventions; backend = $Backend; model = if ($Backend -eq 'api') { $Model } else { $null }
	play_minutes = [math]::Round($playMinutes, 2); cost = $cost
	steps = $results; recording = $mp4; media = $media; checks = $checks; passed = -not ($checks.Values -contains $false)
}
$report | ConvertTo-Json -Depth 12 | Set-Content (Join-Path $run.Dir 'report.json') -Encoding utf8
Write-TgEvent $run 'run_end' @{ passed = $report.passed; checks = $checks; interventions = $run.Interventions }
$checks.GetEnumerator() | ForEach-Object { '{0,-20} {1}' -f $_.Key, $_.Value }
"mp4: $($mp4.File)  $([math]::Round($media.DurationSeconds,2)) s, audio mean $($media.AudioMeanDb) dB"
"report: $(Join-Path $run.Dir 'report.json')"

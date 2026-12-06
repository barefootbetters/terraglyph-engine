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

.EXAMPLE
pwsh tools/agent/Invoke-AgentPoc.ps1 -GamePath D:\scooby -Backend api -Steps 3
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
	[int]$SettleMs = 2000,
	[int]$TailSeconds = 6,
	[string]$AudioHelper = (Join-Path $PSScriptRoot 'bin\app-audio-capture.exe')
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'TerraGlyphAgent.psm1') -Force
$profileData = Import-PowerShellDataFile (Join-Path $PSScriptRoot "games\$Game.psd1")
if (-not (Test-Path $AudioHelper)) { throw "no $AudioHelper; run Build-AppAudioCapture.ps1" }

$mode = if ($Backend -eq 'file') { 'assisted' } else { 'autonomous' }
$run = New-TgRun -OutputRoot $OutputRoot -Mode $mode -GameId $profileData.Id -Label 'poc'
Write-Host "run $($run.Id) ($mode) in $($run.Dir)"
$tg = $null; $rec = $null
$results = [Collections.Generic.List[object]]::new()
try {
	$tg = Start-TgGame -Run $run -GameProfile $profileData -GamePath $GamePath -ScummvmExe $ScummvmExe
	$rec = Start-TgRecording -Run $run -Game $tg -AudioHelper $AudioHelper
	$ready = Wait-TgEngineEvent -Game $tg -Kind room -Field room -Match "^$($profileData.ReadyRoom)$" -TimeoutSeconds 90
	if (-not $ready) { throw "$($profileData.ReadyRoom) never came up" }
	Write-TgEvent $run 'ready' @{ room = $tg.Room }
	Start-Sleep -Seconds 3

	$last = $null
	for ($step = 1; $step -le $Steps; $step++) {
		$before = Save-TgFrame -Game $tg -Path (Join-Path $run.Dir ('frames\step-{0:d3}-before.png' -f $step))
		$history = ($results | ForEach-Object { "step $($_.step): $($_.action.action) at $($_.action.target.label) -> registered $($_.verification.click_registered), room changed $($_.verification.room_changed)" }) -join "`n"
		$context = "Step $step of this session.`nEarlier steps:`n$(if ($history) { $history } else { '(none)' })`nWhat the last action did: $(if ($last) { $last | ConvertTo-Json -Compress } else { '(nothing yet)' })`nChoose the next action."
		$d = Invoke-TgDecision -Run $run -GameProfile $profileData -Step $step -Frame $before -Context $context -Backend $Backend -Model $Model -Effort $Effort
		$problems = @(Test-TgAction $d.Action -Width $tg.Width -Height $tg.Height)
		Write-TgEvent $run 'decision' @{ step = $step; backend = $d.Backend; seconds = $d.Seconds; usage = $d.Usage; action = $d.Action; problems = $problems }
		if ($problems.Count) {
			Write-TgEvent $run 'action_rejected' @{ step = $step; problems = $problems }
			$results.Add([pscustomobject]@{ step = $step; action = $d.Action; rejected = $problems; verification = $null })
			continue
		}
		Read-TgEngineLog $tg | Out-Null
		$roomBefore = $tg.Room
		Invoke-TgAction -Game $tg -Action $d.Action
		Write-TgEvent $run 'action' @{ step = $step; action = $d.Action.action; target = $d.Action.target }
		Start-Sleep -Milliseconds $SettleMs
		$after = Save-TgFrame -Game $tg -Path (Join-Path $run.Dir ('frames\step-{0:d3}-after.png' -f $step))
		$last = Get-TgVerification -Game $tg -RoomBefore $roomBefore
		Write-TgEvent $run 'result' @{ step = $step; verification = $last; frame_after = $after }
		$results.Add([pscustomobject]@{ step = $step; action = $d.Action; rejected = @(); verification = $last; frame_before = $before; frame_after = $after })
	}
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
$report = [ordered]@{
	run = $run.Id; mode = $run.Mode; interventions = $run.Interventions; backend = $Backend; model = if ($Backend -eq 'api') { $Model } else { $null }
	steps = $results; recording = $mp4; media = $media; checks = $checks; passed = -not ($checks.Values -contains $false)
}
$report | ConvertTo-Json -Depth 12 | Set-Content (Join-Path $run.Dir 'report.json') -Encoding utf8
Write-TgEvent $run 'run_end' @{ passed = $report.passed; checks = $checks; interventions = $run.Interventions }
$checks.GetEnumerator() | ForEach-Object { '{0,-20} {1}' -f $_.Key, $_.Value }
"mp4: $($mp4.File)  $([math]::Round($media.DurationSeconds,2)) s, audio mean $($media.AudioMeanDb) dB"
"report: $(Join-Path $run.Dir 'report.json')"

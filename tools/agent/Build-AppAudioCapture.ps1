<#
.SYNOPSIS
Builds app-audio-capture.exe, the agent's per-process audio recorder (WP-146).

.DESCRIPTION
Compiles tools/agent/native/app-audio-capture.cpp with the MSYS2 UCRT64 g++
the engine build already uses, statically linked so it runs without the UCRT64
DLLs on PATH. The result goes to tools/agent/bin/ (gitignored).

.EXAMPLE
pwsh tools/agent/Build-AppAudioCapture.ps1
#>
[CmdletBinding()]
param(
	[string]$Msys = 'C:\msys64\ucrt64\bin'
)
$ErrorActionPreference = 'Stop'
$src = Join-Path $PSScriptRoot 'native\app-audio-capture.cpp'
$bin = Join-Path $PSScriptRoot 'bin'
New-Item -ItemType Directory -Force $bin | Out-Null
$out = Join-Path $bin 'app-audio-capture.exe'
$env:PATH = "$Msys;$env:PATH"
& (Join-Path $Msys 'g++.exe') -O2 -municode -static -o $out $src -lole32 -luuid
if ($LASTEXITCODE -ne 0) { throw "g++ failed ($LASTEXITCODE)" }
Get-Item $out | Select-Object FullName, Length, LastWriteTime

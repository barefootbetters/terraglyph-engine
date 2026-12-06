<#
.SYNOPSIS
Builds the agent's native helpers (WP-146).

.DESCRIPTION
Compiles, with the MSYS2 UCRT64 toolchain the engine build already uses:
  app-audio-capture.exe - the per-process audio recorder, statically linked so
                          it runs without the UCRT64 DLLs on PATH;
  av-sync-source.exe    - the flash-and-tone source Test-AvSync.ps1 records,
                          on SDL2 like the engine (needs ucrt64\bin on PATH to
                          run, as the engine does).
Both go to tools/agent/bin/ (gitignored).

.EXAMPLE
pwsh tools/agent/Build-AppAudioCapture.ps1
#>
[CmdletBinding()]
param(
	[string]$Msys = 'C:\msys64\ucrt64\bin'
)
$ErrorActionPreference = 'Stop'
$bin = Join-Path $PSScriptRoot 'bin'
New-Item -ItemType Directory -Force $bin | Out-Null
$env:PATH = "$Msys;$env:PATH"

$out = Join-Path $bin 'app-audio-capture.exe'
& (Join-Path $Msys 'g++.exe') -O2 -municode -static -o $out (Join-Path $PSScriptRoot 'native\app-audio-capture.cpp') -lole32 -luuid
if ($LASTEXITCODE -ne 0) { throw "g++ failed ($LASTEXITCODE)" }

$sync = Join-Path $bin 'av-sync-source.exe'
$inc = Join-Path (Split-Path $Msys) 'include\SDL2'
$lib = Join-Path (Split-Path $Msys) 'lib'
& (Join-Path $Msys 'gcc.exe') -O2 "-I$inc" -Dmain=SDL_main -o $sync (Join-Path $PSScriptRoot 'native\av-sync-source.c') "-L$lib" -lmingw32 -mwindows -lSDL2main -lSDL2 -lm
if ($LASTEXITCODE -ne 0) { throw "gcc failed ($LASTEXITCODE)" }

Get-Item $out, $sync | Select-Object FullName, Length, LastWriteTime

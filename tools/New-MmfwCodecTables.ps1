<#
.SYNOPSIS
    Write the fork's table file for the MMFW sound codecs from Jinx's
    Scooby.exe (WP-150, decision D2).

.DESCRIPTION
    Reads the tables that the compressed sounds and the DPCM sounds need from
    Jinx at the Sphinx's Scooby.exe and writes them as a C++ header, the
    fork's engines/terraglyph/mmfw_codec_tables.h:

      - the 16 Huffman trees, 15 for coefficients and one for scale factors;
      - the band edges of long and short blocks;
      - the two windows;
      - the DPCM values.

    The executable is checked by its SHA-256, because the addresses hold for
    that release only. Each tree is walked from its root: every node has to
    be reached once, and the number of values has to be the one expected.

    The same input always gives the same file, so running it again shows
    whether the committed header was edited by hand.

    Layout: docs/formats/mmfw-sounds.md.

.PARAMETER Exe
    Jinx's Scooby.exe. Default: tools/exes/jinx/Scooby.exe.

.PARAMETER OutFile
    The header to write.

.EXAMPLE
    pwsh tools\New-MmfwCodecTables.ps1 -OutFile C:\claude-worktrees\scummvm-wp-150-mmfw-sounds\engines\terraglyph\mmfw_codec_tables.h

.NOTES
    Exit codes: 0 written, 1 the executable isn't the known release or a
    table fails its check.
#>
[CmdletBinding()]
param(
    [string]$Exe = (Join-Path $PSScriptRoot 'exes\jinx\Scooby.exe'),

    [Parameter(Mandatory = $true)]
    [string]$OutFile
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$exeSha256 = '136a276872803ac99b0d050b21cc3a83f8e1608f2394c33865cfff781fb20271'

# Address, and how many values the tree holds. The last one is the scale
# factors'.
$trees = @(
    @(0x47A5B8, 41), @(0x47A6FC, 41), @(0x47A840, 313), @(0x47B204, 313),
    @(0x47BBC8, 1201), @(0x47E14C, 1201), @(0x4806D0, 3281), @(0x486D54, 3281),
    @(0x48D3D8, 121), @(0x48D79C, 121), @(0x48DB60, 225), @(0x48E264, 441),
    @(0x48F028, 625), @(0x4903AC, 729), @(0x491A70, 1089), @(0x493C74, 121)
)

function Stop-Run([string]$message) {
    Write-Host "FAIL: $message"
    exit 1
}

$hash = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash.ToLowerInvariant()
if ($hash -ne $exeSha256) { Stop-Run "$Exe is not Jinx's known Scooby.exe (SHA-256 $hash)" }
$image = [IO.File]::ReadAllBytes((Convert-Path -LiteralPath $Exe))

# A virtual address's place in the file, from the section table.
$pe = [BitConverter]::ToInt32($image, 0x3C)
$sectionTable = $pe + 24 + [BitConverter]::ToUInt16($image, $pe + 20)
$sections = foreach ($i in 0..([BitConverter]::ToUInt16($image, $pe + 6) - 1)) {
    $s = $sectionTable + 40 * $i
    [pscustomobject]@{
        Address = 0x400000 + [BitConverter]::ToInt32($image, $s + 12)
        Size    = [BitConverter]::ToInt32($image, $s + 16)
        Offset  = [BitConverter]::ToInt32($image, $s + 20)
    }
}
function Get-Offset([int]$address) {
    foreach ($s in $sections) {
        if ($address -ge $s.Address -and $address -lt $s.Address + $s.Size) { return $s.Offset + $address - $s.Address }
    }
    throw "0x$($address.ToString('X')) is in no section"
}

# A tree is stored root first. A node with bit 16 set branches: a 1 bit goes
# to the next node, a 0 bit skips ahead by the low 16 bits. Any other node is
# a value. The walk finds the tree's length and checks it has no loose nodes.
function Get-Tree([int]$address, [int]$values) {
    $at = Get-Offset $address
    $nodes = [System.Collections.Generic.List[uint32]]::new()
    $leaves = 0
    $size = 1
    $reached = [System.Collections.Generic.HashSet[int]]::new()
    [void]$reached.Add(0)
    for ($i = 0; $i -lt $size; $i++) {
        $node = [BitConverter]::ToUInt32($image, $at + 4 * $i)
        $nodes.Add($node)
        if (-not $reached.Contains($i)) { Stop-Run "the tree at 0x$($address.ToString('X')) has a loose node, $i" }
        if ($node -band 0x10000) {
            $skip = $node -band 0xFFFF
            if ($skip -lt 2 -or -not $reached.Add($i + 1) -or -not $reached.Add($i + $skip)) {
                Stop-Run "the tree at 0x$($address.ToString('X')) joins up at node $i"
            }
            $size = [Math]::Max($size, $i + $skip + 1)
        } else {
            if ($node -gt 0xFFFF) { Stop-Run "the tree at 0x$($address.ToString('X')) has a value over 16 bits at node $i" }
            $leaves++
        }
    }
    if ($leaves -ne $values) { Stop-Run "the tree at 0x$($address.ToString('X')) has $leaves values, not $values" }
    return , $nodes.ToArray()
}

function Get-Edges([int]$address, [int]$count, [int]$last) {
    $at = Get-Offset $address
    $edges = foreach ($i in 0..($count - 1)) { [int][BitConverter]::ToUInt16($image, $at + 2 * $i) }
    foreach ($i in 1..($count - 1)) { if ($edges[$i] -le $edges[$i - 1]) { Stop-Run "band edge $i is out of order" } }
    if ($edges[-1] -ne $last) { Stop-Run "the last band ends at $($edges[-1]), not $last" }
    return $edges
}

function Get-Floats([int]$address, [int]$count) {
    $at = Get-Offset $address
    foreach ($i in 0..($count - 1)) {
        $v = [BitConverter]::ToSingle($image, $at + 4 * $i)
        if (-not ($v -gt -1.01 -and $v -lt 1.01)) { Stop-Run "window value $i is $v" }
        # Nine digits give back the same float.
        $text = $v.ToString('G9', [Globalization.CultureInfo]::InvariantCulture)
        if ($text -notmatch '[.E]') { $text += '.0' }
        $text + 'f'
    }
}

$out = [System.Text.StringBuilder]::new()
function Add-Line([string]$text = '') { [void]$out.Append($text).Append("`n") }
function Add-Table([string]$type, [string]$name, [string[]]$values, [int]$perLine) {
    Add-Line "static const $type $name[$($values.Count)] = {"
    for ($i = 0; $i -lt $values.Count; $i += $perLine) {
        $end = [Math]::Min($i + $perLine, $values.Count)
        $line = "`t" + ($values[$i..($end - 1)] -join ', ')
        if ($end -lt $values.Count) { $line += ',' }
        Add-Line $line
    }
    Add-Line '};'
    Add-Line
}

Add-Line @'
/* ScummVM - Graphic Adventure Engine
 *
 * ScummVM is the legal property of its developers, whose names
 * are too numerous to list here. Please refer to the COPYRIGHT
 * file distributed with this source distribution.
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 *
 */

#ifndef TERRAGLYPH_MMFW_CODEC_TABLES_H
#define TERRAGLYPH_MMFW_CODEC_TABLES_H

// Written by tools/New-MmfwCodecTables.ps1 in the terraglyph-engine
// repository. Don't edit it by hand. Only mmfw_codec.cpp includes it.

#include "common/scummsys.h"

namespace Terraglyph {
'@
Add-Line

Add-Line '// Where each band ends, in coefficients.'
$long = @(Get-Edges 0x4AAE28 49 1024)
$short = @(Get-Edges 0x4AAED4 14 128)
Add-Table 'uint16' 'kLongBands' $long 14
Add-Table 'uint16' 'kShortBands' $short 14

Add-Line '// What a byte of a DPCM sound stands for.'
$at = Get-Offset 0x4A5EB8
Add-Table 'int16' 'kDpcmValues' @(foreach ($i in 0..255) { [BitConverter]::ToInt16($image, $at + 2 * $i) }) 12

Add-Line '// The rising half of each window, then the falling half. The long one is for'
Add-Line '// rates up to 24,000.'
Add-Table 'float' 'kLongWindow' @(Get-Floats 0x4ADB28 1024) 8
Add-Table 'float' 'kShortWindow' @(Get-Floats 0x4ACF28 128) 8

Add-Line '// The Huffman trees, root first. A node with bit 16 set branches: a 1 bit'
Add-Line '// goes to the next node, a 0 bit skips ahead by the low 16 bits. Any other'
Add-Line '// node is a value.'
$names = [System.Collections.Generic.List[string]]::new()
$total = 0
for ($b = 0; $b -lt $trees.Count; $b++) {
    $nodes = Get-Tree $trees[$b][0] $trees[$b][1]
    $total += $trees[$b][1]
    $name = if ($b -lt 15) { "kBook$($b + 1)" } else { 'kScaleFactorBook' }
    if ($b -lt 15) { $names.Add($name) }
    Add-Table 'uint32' $name @($nodes | ForEach-Object { '0x{0:x}' -f $_ }) 14
}

Add-Line '// The coefficient books, by their number in the stream. 0 is silence.'
Add-Line 'static const uint32 *const kBooks[16] = {'
Add-Line "`tnullptr, $($names[0..6] -join ', '),"
Add-Line "`t$($names[7..14] -join ', ')"
Add-Line '};'
Add-Line
Add-Line '} // End of namespace Terraglyph'
Add-Line
[void]$out.Append("#endif // TERRAGLYPH_MMFW_CODEC_TABLES_H`n")

$target = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutFile)
[IO.File]::WriteAllText($target, $out.ToString().Replace("`r`n", "`n"), [Text.UTF8Encoding]::new($false))
Write-Host "Wrote $target ($([Math]::Round((Get-Item -LiteralPath $target).Length / 1KB)) KB): $($trees.Count) trees, $total values"
exit 0

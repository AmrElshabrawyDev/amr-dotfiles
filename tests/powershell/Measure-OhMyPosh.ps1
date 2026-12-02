<#
.SYNOPSIS
    Splits the time of "oh-my-posh init" into its two parts.

.DESCRIPTION
    `oh-my-posh init pwsh | Invoke-Expression` does two things:
      1. starts the oh-my-posh program, which prints one line of PowerShell
      2. runs that line, which loads oh-my-posh's own saved script
    Only part 1 could be saved by a cache. This measures both, each in a new
    PowerShell (median of -Runs), and shows the printed line with its session
    id hidden, so we can see whether a cache is worth it.
    It only reads and measures; it changes nothing.

    Run: pwsh -NoProfile -File tests\powershell\Measure-OhMyPosh.ps1
#>
[CmdletBinding()]
param(
    [string]$Dotfiles = (Split-Path (Split-Path $PSScriptRoot)),
    [int]$Runs = 7
)

$ErrorActionPreference = 'Stop'
if (-not (Get-Command oh-my-posh -ErrorAction SilentlyContinue)) { throw 'oh-my-posh is not on PATH' }
$theme = Join-Path $Dotfiles 'oh-my-posh\amr.omp.json'
$pwshExe = (Get-Process -Id $PID).Path

$code = @"
Import-Module PSReadLine -ErrorAction SilentlyContinue
`$sw = [Diagnostics.Stopwatch]::StartNew()
`$line = oh-my-posh init pwsh --config '$theme' | Out-String
`$program = `$sw.Elapsed.TotalMilliseconds
`$sw.Restart()
Invoke-Expression `$line
`$script = `$sw.Elapsed.TotalMilliseconds
[pscustomobject]@{ program = `$program; script = `$script; line = `$line.Trim() } | ConvertTo-Json -Compress
"@
$encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($code))

$samples = foreach ($i in 1..$Runs) {
    $out = & $pwshExe -NoProfile -NoLogo -NonInteractive -EncodedCommand $encoded 2>$null
    $out | Where-Object { $_ -is [string] -and $_.StartsWith('{') } | Select-Object -Last 1 | ConvertFrom-Json
}

function Get-Median($values) {
    $sorted = $values | Sort-Object
    [math]::Round($sorted[[int][math]::Floor($sorted.Count / 2)])
}

$program = Get-Median $samples.program
$script = Get-Median $samples.script
Write-Host "oh-my-posh $(oh-my-posh version)" -ForegroundColor Cyan
Write-Host ("  1. start oh-my-posh, get the line   {0,5} ms   <- a cache saves this" -f $program)
Write-Host ("  2. run the line (its saved script)  {0,5} ms" -f $script)
Write-Host ("  total                               {0,5} ms   (median of {1})" -f ($program + $script), $Runs)

# The line, with the session id hidden: each tab gets its own
$line = $samples[0].line -replace '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}', '<session-id>'
Write-Host "`nThe line oh-my-posh prints:" -ForegroundColor Cyan
Write-Host $line

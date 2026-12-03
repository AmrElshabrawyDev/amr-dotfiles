<#
.SYNOPSIS
    Checks the amr-dotfiles PowerShell profile on a real Windows machine.

.DESCRIPTION
    Every check runs in a new PowerShell started with -NoProfile, whose home
    folder is a temporary folder, so your real profile, caches and zoxide
    history are never touched. The temporary folder is deleted at the end.

    Run it from anywhere:
        pwsh -NoProfile -File <dotfiles>\tests\powershell\Test-Profile.ps1

    It prints one PASS or FAIL line per check, the load times of your current
    profile and the new one, and both prompts so you can compare them.
#>
[CmdletBinding()]
param(
    # The amr-dotfiles folder (default: two folders up from this script)
    [string]$Dotfiles = (Split-Path (Split-Path $PSScriptRoot)),
    # How many new shells to time for each profile
    [int]$Runs = 5
)

$ErrorActionPreference = 'Stop'
$pwshExe = (Get-Process -Id $PID).Path
$loader = Join-Path $Dotfiles 'powershell\Microsoft.PowerShell_profile.ps1'
$results = [System.Collections.Generic.List[object]]::new()

function Add-Result([string]$Name, [bool]$Ok, [string]$Detail = '') {
    $results.Add([pscustomobject]@{ Check = $Name; Result = $(if ($Ok) { 'PASS' } else { 'FAIL' }); Detail = $Detail })
}

# Starts a new PowerShell with a temporary home and runs $Code in it. The code
# must end by printing one JSON line; that line comes back as an object.
# -RealHome keeps your home folder (only to time your current profile, which
# reads its theme from there).
function Invoke-Fresh([string]$Code, [string]$TempHome, [switch]$RealHome) {
    $wrapped = @"
`$ErrorActionPreference = 'Continue'
`$env:AMR_DOTFILES = '$Dotfiles'
$Code
"@
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($wrapped))
    $saved = @{ USERPROFILE = $env:USERPROFILE; HOME = $env:HOME; _ZO_DATA_DIR = $env:_ZO_DATA_DIR }
    try {
        if (-not $RealHome) {
            $env:USERPROFILE = $TempHome
            $env:HOME = $TempHome
            $env:_ZO_DATA_DIR = Join-Path $TempHome 'zoxide'
        }
        $out = & $pwshExe -NoProfile -NoLogo -NonInteractive -EncodedCommand $encoded 2>&1
    } finally {
        foreach ($k in $saved.Keys) { Set-Item -Path "Env:$k" -Value $saved[$k] -ErrorAction SilentlyContinue }
    }
    $json = $out | Where-Object { $_ -is [string] -and $_.StartsWith('{') } | Select-Object -Last 1
    if (-not $json) { throw "No result from the test shell. Its output:`n$($out -join "`n")" }
    return $json | ConvertFrom-Json
}

$tempHome = Join-Path ([IO.Path]::GetTempPath()) ("amr-dotfiles-test-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $tempHome | Out-Null

try {
    Write-Host "Testing $Dotfiles with PowerShell $($PSVersionTable.PSVersion)" -ForegroundColor Cyan

    # ---- 1. Every file parses ----
    $files = Get-ChildItem (Join-Path $Dotfiles 'powershell') -Filter *.ps1
    foreach ($f in $files) {
        $tokens = $null; $errors = $null
        [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errors)
        Add-Result "parses: $($f.Name)" ($errors.Count -eq 0) (($errors | ForEach-Object { "line $($_.Extent.StartLineNumber): $($_.Message)" }) -join '; ')
        $nonAscii = [IO.File]::ReadAllBytes($f.FullName) | Where-Object { $_ -gt 127 } | Select-Object -First 1
        Add-Result "plain ASCII: $($f.Name)" ($null -eq $nonAscii) 'Windows PowerShell 5.1 misreads UTF-8 without a BOM'
        # This test runs with -ExecutionPolicy Bypass, which hides this problem:
        # a real tab (RemoteSigned) refuses a file marked as downloaded
        $mark = Get-Item $f.FullName -Stream Zone.Identifier -ErrorAction SilentlyContinue
        Add-Result "not marked as downloaded: $($f.Name)" ($null -eq $mark) $(if ($mark) { 'run: Unblock-File, or install.ps1 (it unblocks)' } else { '' })
    }

    # ---- 2. The profile loads, and the shortcuts are the right commands ----
    $r = Invoke-Fresh -TempHome $tempHome -Code @"
`$Error.Clear()
. '$loader'
# Each error with the file and line that raised it
`$loadErrors = @(`$Error | ForEach-Object {
    `$at = `$_.InvocationInfo
    if (`$at -and `$at.ScriptName) { "`$(Split-Path `$at.ScriptName -Leaf):`$(`$at.ScriptLineNumber) `$_" } else { "`$_" }
})

# A fake git that prints its arguments, so the shortcuts can be called safely
function global:git { (`$args | ForEach-Object { "[`$_]" }) -join '' }

`$kinds = @{}
foreach (`$n in 'gc','gl','gp','ni','gs','gst','gsta','gstp','ga','gco','pni','..','prev','fastfetch') {
    `$cmd = Get-Command `$n -ErrorAction SilentlyContinue
    `$kinds[`$n] = if (`$cmd) { "`$(`$cmd.CommandType)" } else { 'missing' }
}
# A fake fastfetch that prints its arguments, found first on PATH
`$fakeDir = Join-Path ([IO.Path]::GetTempPath()) "amr-fake-fastfetch-`$PID"
New-Item -ItemType Directory -Force -Path `$fakeDir | Out-Null
Set-Content -Path (Join-Path `$fakeDir 'fastfetch.cmd') -Value '@echo %*' -Encoding ascii
`$env:PATH = "`$fakeDir;`$env:PATH"
`$fastfetchArgs = (fastfetch --pipe | Out-String).Trim()
Remove-Item -Recurse -Force `$fakeDir
`$idle = @(Get-EventSubscriber -SourceIdentifier PowerShell.OnIdle -ErrorAction SilentlyContinue)
[pscustomobject]@{
    errors      = `$loadErrors
    kinds       = `$kinds
    gcMessage   = gc fix the header
    gcEmpty     = gc
    gaEmpty     = ga
    gstOut      = gst
    gstaOut     = gsta
    poshConfig  = `$env:POSH_CONFIG
    idleCount   = `$idle.Count
    zoxide      = [bool](Get-Command zoxide -ErrorAction SilentlyContinue)
    zFunction   = [bool](Get-Command z -ErrorAction SilentlyContinue)
    zCache      = Test-Path (Join-Path `$HOME '.cache\pwsh\zoxide.ps1')
    ompFound    = [bool](Get-Command oh-my-posh -ErrorAction SilentlyContinue)
    fastfetch   = `$fastfetchArgs
    ezaFound    = [bool](Get-Command eza -CommandType Application -ErrorAction SilentlyContinue)
    lsKind      = "`$((Get-Command ls).CommandType)"
} | ConvertTo-Json -Compress -Depth 4
"@

    Add-Result 'profile loads without errors' ($r.errors.Count -eq 0) ($r.errors -join ' | ')
    foreach ($n in 'gc', 'gl', 'gp', 'ni', 'gst', 'gsta', 'ga', 'gco', 'pni', '..', 'prev', 'fastfetch') {
        $kind = $r.kinds.$n
        Add-Result "$n is our function" ($kind -eq 'Function') "found: $kind"
    }
    Add-Result 'gc "message" commits with one message' ($r.gcMessage -eq '[commit][-m][fix the header]') $r.gcMessage
    Add-Result 'fastfetch uses the repo config (Windows flag)' ($r.fastfetch -like '--config *fastfetch\windows.jsonc* --pipe') $r.fastfetch
    if ($r.ezaFound) { Add-Result 'ls lists with eza, like zsh and bash' ($r.lsKind -eq 'Function') "found: $($r.lsKind)" }
    else { Add-Result 'ls stays Get-ChildItem without eza' ($r.lsKind -eq 'Alias') "found: $($r.lsKind)" }
    Add-Result 'gc alone opens the editor' ($r.gcEmpty -eq '[commit][--verbose]') $r.gcEmpty
    Add-Result 'ga alone adds everything' ($r.gaEmpty -eq '[add][.]') $r.gaEmpty
    Add-Result 'gst is git status (like zsh)' ($r.gstOut -eq '[status]') $r.gstOut
    Add-Result 'gsta is git stash push' ($r.gstaOut -eq '[stash][push]') $r.gstaOut
    Add-Result 'heavy modules wait for idle (one event)' ($r.idleCount -eq 1) "subscribers: $($r.idleCount)"
    if ($r.ompFound) {
        Add-Result 'oh-my-posh uses amr.omp.json' ($r.poshConfig -like '*amr.omp.json') $r.poshConfig
    } else {
        Add-Result 'oh-my-posh installed' $false 'oh-my-posh was not found on PATH'
    }
    if ($r.zoxide) {
        Add-Result 'zoxide: z works' $r.zFunction
        Add-Result 'zoxide: init script cached' $r.zCache
    }

    # ---- 3. The second start uses the cache (the file is not rewritten) ----
    if ($r.zoxide) {
        $cacheFile = Join-Path $tempHome '.cache\pwsh\zoxide.ps1'
        $before = (Get-Item $cacheFile).LastWriteTimeUtc
        Start-Sleep -Milliseconds 1100
        $null = Invoke-Fresh -TempHome $tempHome -Code ". '$loader'; '{}'"
        $after = (Get-Item $cacheFile).LastWriteTimeUtc
        Add-Result 'zoxide: second start reuses the cache' ($before -eq $after)
    }

    # ---- 4. Load time: your current profile and the new one ----
    $timeCode = {
        param($ProfilePath)
        # PSReadLine is loaded before a real profile runs, so load it before the clock starts
        "Import-Module PSReadLine -ErrorAction SilentlyContinue; `$sw = [Diagnostics.Stopwatch]::StartNew(); . '$ProfilePath'; `$sw.Stop(); [pscustomobject]@{ ms = `$sw.Elapsed.TotalMilliseconds } | ConvertTo-Json -Compress"
    }
    $current = $PROFILE.CurrentUserCurrentHost
    $times = [ordered]@{}
    $candidates = [ordered]@{ 'new profile' = $loader }
    # Compare with your own profile only before installing: afterwards $PROFILE
    # is this loader too, and the two numbers would time the same thing
    $currentIsOurs = (Test-Path $current) -and (Select-String -Path $current -Pattern 'amr-dotfiles loader' -SimpleMatch -Quiet)
    if ((Test-Path $current) -and -not $currentIsOurs) {
        $candidates = [ordered]@{ 'your current profile' = $current; 'new profile' = $loader }
    }
    # Your current profile runs with your real home, as it does every day; the
    # new one with the test home, whose zoxide cache the checks above made.
    foreach ($label in $candidates.Keys) {
        $ms = foreach ($i in 1..$Runs) {
            (Invoke-Fresh -TempHome $tempHome -RealHome:($label -ne 'new profile') -Code (& $timeCode $candidates[$label])).ms
        }
        $sorted = $ms | Sort-Object
        $times[$label] = [math]::Round($sorted[[int][math]::Floor($sorted.Count / 2)])
    }

    # ---- 5. Where the time goes: each part on its own, in new shells ----
    $parts = [ordered]@{}
    $theme = Join-Path $Dotfiles 'oh-my-posh\amr.omp.json'
    if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
        $parts['oh-my-posh init'] = "oh-my-posh init pwsh --config '$theme' | Invoke-Expression"
    }
    if (Get-Command zoxide -ErrorAction SilentlyContinue) {
        $parts['zoxide init, not cached'] = 'Invoke-Expression (& { (zoxide init powershell | Out-String) })'
        $parts['zoxide init, cached'] = ". (Join-Path `$HOME '.cache\pwsh\zoxide.ps1')"
    }
    # The times go in their own table: writing into $parts while looping over
    # its keys stops .NET with "Collection was modified"
    $partTimes = [ordered]@{}
    foreach ($label in $parts.Keys) {
        $code = "Import-Module PSReadLine -ErrorAction SilentlyContinue; `$sw = [Diagnostics.Stopwatch]::StartNew(); $($parts[$label]); `$sw.Stop(); [pscustomobject]@{ ms = `$sw.Elapsed.TotalMilliseconds } | ConvertTo-Json -Compress"
        $ms = foreach ($i in 1..$Runs) { (Invoke-Fresh -TempHome $tempHome -Code $code).ms }
        $sorted = $ms | Sort-Object
        $partTimes[$label] = [math]::Round($sorted[[int][math]::Floor($sorted.Count / 2)])
    }
}
finally {
    Remove-Item -Recurse -Force $tempHome -ErrorAction SilentlyContinue
}

# ---- Report ----
$results | Format-Table -AutoSize -Wrap | Out-String -Width 200 | Write-Host
$failed = @($results | Where-Object Result -eq 'FAIL').Count
Write-Host ("{0} checks, {1} failed" -f $results.Count, $failed) -ForegroundColor $(if ($failed) { 'Red' } else { 'Green' })

Write-Host "`nLoad time (median of $Runs new shells):" -ForegroundColor Cyan
foreach ($k in $times.Keys) { Write-Host ("  {0,-24} {1,6} ms" -f $k, $times[$k]) }
if ($currentIsOurs) { Write-Host '  (your $PROFILE is already the amr-dotfiles loader, so there is no old profile to compare)' }
if ($partTimes.Count) {
    Write-Host "`nParts of the new profile, each alone (median of $Runs):" -ForegroundColor Cyan
    foreach ($k in $partTimes.Keys) { Write-Host ("  {0,-24} {1,6} ms" -f $k, $partTimes[$k]) }
}

# ---- Both prompts, to compare by eye ----
if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    $old = Join-Path $HOME '.config\oh-my-posh\amr-theme.omp.json'
    $new = Join-Path $Dotfiles 'oh-my-posh\amr.omp.json'
    foreach ($pair in @(@('old theme', $old), @('new theme', $new))) {
        if (-not (Test-Path $pair[1])) { continue }
        Write-Host "`n$($pair[0]) (after success, then after an error):" -ForegroundColor Cyan
        foreach ($status in 0, 1) {
            # The prompt has two lines; joined with a newline, not the space
            # Write-Host puts between the items of a list
            $lines = oh-my-posh print primary --config $pair[1] --shell pwsh --status $status --terminal-width $Host.UI.RawUI.WindowSize.Width
            Write-Host ($lines -join "`n")
        }
    }
}

exit $failed

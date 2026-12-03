<#
.SYNOPSIS
    amr-dotfiles installer for PowerShell 7 on Windows.

.DESCRIPTION
    Replaces your PowerShell profile ($PROFILE) with a small loader that reads
    powershell\profile.ps1 from the dotfiles folder, after backing up the old
    one. Adds the "Amr Rich Github" Windows Terminal color scheme as a fragment
    (settings.json is not touched). Tools that are missing are listed with the
    command to install them; nothing else is installed.

    Backups go to ~\.config\amr-dotfiles-backup\<date-time>\powershell\.

.EXAMPLE
    .\install.ps1 -DryRun     # show what would change
    .\install.ps1             # install
    .\install.ps1 -Restore    # put back the profile from the last backup
#>
[CmdletBinding()]
param(
    [switch]$DryRun,
    [switch]$Restore
)

$ErrorActionPreference = 'Stop'
$RepoUrl = 'https://github.com/AmrElshabrawyDev/amr-dotfiles.git'
$BackupRoot = Join-Path $HOME '.config\amr-dotfiles-backup'
$ProfilePath = $PROFILE.CurrentUserCurrentHost
$Fragments = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\amr-dotfiles'

function Step([string]$Text) { Write-Host "-> $Text" -ForegroundColor Cyan }
function Warn([string]$Text) { Write-Host "!  $Text" -ForegroundColor Yellow }
# Runs the action, or only describes it with -DryRun
function Invoke-Change([string]$Description, [scriptblock]$Action) {
    if ($DryRun) { Write-Host "   [dry run] $Description" } else { & $Action }
}

# ----------------------------------------
# Restore
# ----------------------------------------
if ($Restore) {
    $latest = Get-ChildItem $BackupRoot -Directory -ErrorAction SilentlyContinue |
        Where-Object { Test-Path (Join-Path $_.FullName 'powershell\Microsoft.PowerShell_profile.ps1') } |
        Sort-Object Name | Select-Object -Last 1
    if (-not $latest) { Warn "No PowerShell backup found in $BackupRoot"; exit 1 }
    $saved = Join-Path $latest.FullName 'powershell\Microsoft.PowerShell_profile.ps1'
    Step "Restoring $ProfilePath from $saved"
    Invoke-Change "copy $saved to $ProfilePath" { Copy-Item $saved $ProfilePath -Force }
    if (Test-Path $Fragments) {
        Step 'Removing the Windows Terminal scheme'
        Invoke-Change "remove $Fragments" { Remove-Item $Fragments -Recurse -Force }
    }
    Write-Host 'Done. Open a new PowerShell tab.'
    exit 0
}

# ----------------------------------------
# Where the dotfiles live
# ----------------------------------------
# From a clone: that folder. Run any other way: clone into ~\.config\amr-dotfiles.
if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot 'powershell\profile.ps1'))) {
    $Dotfiles = $PSScriptRoot
} else {
    $Dotfiles = if ($env:AMR_DOTFILES) { $env:AMR_DOTFILES } else { Join-Path $HOME '.config\amr-dotfiles' }
    if (-not (Test-Path (Join-Path $Dotfiles '.git'))) {
        if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw 'git is needed to download the dotfiles: winget install Git.Git' }
        Step "Cloning $RepoUrl into $Dotfiles"
        Invoke-Change "git clone $RepoUrl $Dotfiles" { git clone --depth=1 $RepoUrl $Dotfiles }
    }
}
Write-Host "Dotfiles folder: $Dotfiles"

# Files from a downloaded zip carry Windows' "from the internet" mark (Mark of
# the Web). With the usual RemoteSigned policy, PowerShell then refuses to load
# the profile ("is not digitally signed"). A git clone has no mark. You chose
# to install these files, so the mark is removed from the PowerShell scripts.
$marked = Get-ChildItem (Join-Path $Dotfiles 'powershell') -Filter *.ps1 |
    Where-Object { Get-Item $_.FullName -Stream Zone.Identifier -ErrorAction SilentlyContinue }
if ($marked) {
    Step "Unblocking $(@($marked).Count) PowerShell file(s) marked as downloaded"
    Invoke-Change "Unblock-File $($marked.Name -join ', ')" { $marked | Unblock-File }
}

# ----------------------------------------
# The profile loader
# ----------------------------------------
$backupDir = Join-Path $BackupRoot ((Get-Date -Format 'yyyyMMdd-HHmmss') + '\powershell')
if (Test-Path $ProfilePath) {
    $isOurs = Select-String -Path $ProfilePath -Pattern 'amr-dotfiles loader' -SimpleMatch -Quiet
    if (-not $isOurs) {
        Step "Backing up $ProfilePath"
        Invoke-Change "copy it to $backupDir" {
            New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
            Copy-Item $ProfilePath $backupDir
        }
    }
}

# The loader holds the dotfiles path; inside your home it is written from $HOME
$homePrefix = $HOME.TrimEnd('\') + '\'
$pathInLoader = if ($Dotfiles.StartsWith($homePrefix, [StringComparison]::OrdinalIgnoreCase)) {
    "Join-Path `$HOME '" + $Dotfiles.Substring($homePrefix.Length) + "'"
} else {
    "'" + $Dotfiles + "'"
}
$loader = Get-Content (Join-Path $Dotfiles 'powershell\Microsoft.PowerShell_profile.ps1') -Raw
$loader = $loader.Replace("Join-Path `$HOME '.config\amr-dotfiles'", $pathInLoader)

Step "Writing $ProfilePath"
Invoke-Change "write the loader to $ProfilePath" {
    New-Item -ItemType Directory -Force -Path (Split-Path $ProfilePath) | Out-Null
    Set-Content -Path $ProfilePath -Value $loader -Encoding utf8 -NoNewline
}

# ----------------------------------------
# Windows Terminal color scheme (a fragment: settings.json is not touched)
# ----------------------------------------
if ($env:LOCALAPPDATA) {
    Step 'Adding the Windows Terminal scheme "Amr Rich Github"'
    Invoke-Change "copy the scheme to $Fragments" {
        New-Item -ItemType Directory -Force -Path $Fragments | Out-Null
        Copy-Item (Join-Path $Dotfiles 'windows-terminal\amr-rich-github.json') $Fragments -Force
    }
}

# ----------------------------------------
# Clear the cache, so the new profile rebuilds it
# ----------------------------------------
$cache = Join-Path $HOME '.cache\pwsh'
if (Test-Path $cache) {
    Invoke-Change "clear $cache" { Remove-Item (Join-Path $cache '*.ps1') -ErrorAction SilentlyContinue }
}

# ----------------------------------------
# What is missing (listed, not installed)
# ----------------------------------------
$missing = @()
if (-not (Get-Command oh-my-posh -ErrorAction SilentlyContinue)) { $missing += 'oh-my-posh (the prompt):  winget install JanDeDobbeleer.OhMyPosh' }
if (-not (Get-Command zoxide -ErrorAction SilentlyContinue)) { $missing += 'zoxide (optional):  winget install ajeetdsouza.zoxide' }
if (-not (Get-Command fastfetch -CommandType Application -ErrorAction SilentlyContinue)) { $missing += 'fastfetch (optional, system info):  winget install fastfetch' }
if (-not (Get-Command fzf -ErrorAction SilentlyContinue)) { $missing += 'fzf (optional, for PSFzf):  winget install junegunn.fzf' }
foreach ($module in 'PSFzf', 'Terminal-Icons') {
    if (-not (Get-Module -ListAvailable $module)) { $missing += "$module (optional):  Install-Module $module -Scope CurrentUser" }
}

Write-Host ''
if ($missing) {
    Warn 'Not installed yet (the profile works without the optional ones):'
    $missing | ForEach-Object { Write-Host "    - $_" }
}
if ($DryRun) { Write-Host 'Dry run: nothing was changed.'; exit 0 }
if (Test-Path $backupDir) {
    Write-Host "Your old profile is in $backupDir (undo: .\install.ps1 -Restore)."
    Write-Host 'Move your personal functions to profile.local.ps1 next to $PROFILE (example: powershell\profile.local.example.ps1).'
}
Write-Host 'Done. Open a new PowerShell tab.'
Write-Host 'Windows Terminal: Settings > Defaults > Appearance > Color scheme > Amr Rich Github, font MesloLGS NF.'

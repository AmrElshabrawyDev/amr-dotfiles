# =============================================================
# amr-dotfiles: PowerShell profile
# =============================================================
# Loaded by your $PROFILE (powershell/Microsoft.PowerShell_profile.ps1).
# The prompt is oh-my-posh with oh-my-posh/amr.omp.json, the same look as
# starship in zsh and bash. Your own additions go in profile.local.ps1 next to
# $PROFILE, never in this file (an update would replace it).
#
# This file is plain ASCII on purpose: Windows PowerShell 5.1 misreads UTF-8
# files that have no BOM.

$AmrDotfiles = if ($env:AMR_DOTFILES) { $env:AMR_DOTFILES } else { Split-Path $PSScriptRoot }

# -ErrorAction Ignore, never SilentlyContinue, for anything that may be missing
# (a tool that is not installed, an alias that is not there): SilentlyContinue
# hides the error but still adds it to $Error.

# =============================
# Cached init scripts
# =============================
# Some tools print a script that the shell must run at startup. Starting the
# tool on every new tab costs time on Windows, so the script is saved once and
# made again when the tool is updated: Scoop's folder for it (or the program
# file) is newer than the saved copy. Clear-AmrCache removes the saved copies.
$AmrCacheDir = Join-Path $HOME '.cache\pwsh'

function Get-AmrCachedInit {
    param([string]$Name, [string]$Command, [string[]]$Arguments)
    $exe = Get-Command $Command -CommandType Application -ErrorAction Ignore | Select-Object -First 1
    if (-not $exe) { return $null }
    $file = Join-Path $AmrCacheDir "$Name.ps1"
    # Test-Path first: Get-Item on a missing path adds an error to $Error even
    # with -ErrorAction SilentlyContinue
    $saved = if (Test-Path $file) { Get-Item $file } else { $null }
    $scoopDir = Join-Path $HOME "scoop\apps\$Command\current"
    $installed = if (Test-Path $scoopDir) { Get-Item $scoopDir } else { Get-Item $exe.Source }
    if (-not $saved -or $saved.LastWriteTime -lt $installed.LastWriteTime) {
        $script = & $exe.Source @Arguments | Out-String
        # Nothing printed: save nothing, so the next start tries again
        if (-not $script.Trim()) { return $null }
        New-Item -ItemType Directory -Force -Path $AmrCacheDir | Out-Null
        Set-Content -Path $file -Value $script -Encoding utf8
    }
    return $file
}

function Clear-AmrCache {
    Remove-Item -Path (Join-Path $AmrCacheDir '*.ps1') -ErrorAction Ignore
    Write-Host 'Cleared. Open a new tab to rebuild the cache.'
}

# =============================
# Prompt: oh-my-posh
# =============================
# Not cached: oh-my-posh caches its own script, and the line it prints holds a
# new session id for each tab.
$AmrTheme = Join-Path $AmrDotfiles 'oh-my-posh\amr.omp.json'
if ((Get-Command oh-my-posh -ErrorAction Ignore) -and (Test-Path $AmrTheme)) {
    oh-my-posh init pwsh --config $AmrTheme | Invoke-Expression
}

# =============================
# PSReadLine (better typing)
# =============================
# Suggestions from history, shown as a list. Needs PSReadLine 2.2 or newer;
# Windows PowerShell 5.1 ships 2.0, which would print errors here. Skipped
# when the output goes to a file or another program (scripts, AI agents):
# PSReadLine then fails with "The handle is invalid".
$psrl = Get-Module PSReadLine
if ($psrl -and -not [Console]::IsOutputRedirected) {
    if ($psrl.Version -ge [version]'2.2') {
        Set-PSReadLineOption -PredictionSource History
        Set-PSReadLineOption -PredictionViewStyle ListView
    }
    # Right arrow accepts the suggestion one word at a time
    Set-PSReadLineKeyHandler -Key RightArrow -Function ForwardWord
}
Remove-Variable psrl

# =============================
# Heavy modules: load once, after the prompt shows
# =============================
# Terminal-Icons (icons in ls) and PSFzf (Ctrl+f files, Ctrl+r history) take
# time to import, so they load the first time the shell is idle, once.
# -Global makes them visible outside this event's own scope.
$null = Register-EngineEvent -SourceIdentifier PowerShell.OnIdle -MaxTriggerCount 1 -Action {
    Import-Module Terminal-Icons -Global -ErrorAction Ignore
    if (Import-Module PSFzf -Global -PassThru -ErrorAction Ignore) {
        Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+f' -PSReadlineChordReverseHistory 'Ctrl+r'
    }
}

# =============================
# Built-in aliases that hide the shortcuts below
# =============================
# PowerShell's own aliases win over functions with the same name, so gc
# (Get-Content), gl (Get-Location), gp (Get-ItemProperty) and ni (New-Item)
# ran instead of the git and npm shortcuts. Removed for this session only;
# cat, pwd and New-Item still work.
foreach ($name in 'gc', 'gl', 'gp', 'ni') {
    Remove-Item -Path "Alias:$name" -Force -ErrorAction Ignore
}
Remove-Variable name -ErrorAction Ignore

# =============================
# Aliases
# =============================
Set-Alias -Name g -Value git
Set-Alias -Name k -Value kubectl
Set-Alias -Name c -Value code

function .. { Set-Location .. }
function ... { Set-Location ../.. }
function .... { Set-Location ../../.. }
function prev { Set-Location - }
function home { Set-Location ~ }

# =============================
# Listing with icons (eza), the same as zsh and bash
# =============================
# shell/aliases.sh has the same names and options. Only when eza is installed:
# without it, ls stays PowerShell's Get-ChildItem. Finding eza on PATH starts
# no program.
if (Get-Command eza -CommandType Application -ErrorAction Ignore) {
    $env:EZA_CONFIG_DIR = Join-Path $HOME '.config\eza'
    # ls is a built-in alias (Get-ChildItem), and aliases win over functions
    Remove-Item -Path Alias:ls -Force -ErrorAction Ignore
    function ls  { eza --icons --group-directories-first @args }   # directories first
    function ll  { eza -alh --icons --git @args }                  # details with git status
    function la  { eza -a --icons --tree @args }                   # everything, as a tree
    function l   { eza -1 --icons @args }                          # one per line
    function lt  { eza --tree --icons @args }                      # tree view
    function lf  { eza --only-files --icons @args }                # files only
    function lr  { eza -R --icons @args }                          # recursive
    function lm  { eza -l --sort=modified --icons @args }          # newest last
    function lz  { eza -l --sort=size --icons @args }              # biggest last
}

# =============================
# Git (the same names and meanings as Oh My Zsh's git plugin in zsh)
# =============================
function gs   { git status -sb @args }                  # short status
function gst  { git status @args }                      # full status (zsh: gst)
function ga   { if ($args) { git add @args } else { git add . } }   # no path = everything
function gc {
    # No message opens the editor like zsh; gc fix the header -> one message
    if ($args) { git commit -m ($args -join ' ') } else { git commit --verbose }
}
function gp   { git push @args }
function gl   { git pull @args }
function gd   { git diff @args }
function glog { git log --oneline --graph --decorate -20 @args }
function gb   { git branch -vv @args }
function gco {
    if (-not $args) { Write-Host 'Usage: gco <branch>' -ForegroundColor Yellow; return }
    git checkout @args
}
function gsta { git stash push @args }                  # was gst; gst is status in zsh
function gstp { git stash pop @args }

# =============================
# Node / npm / pnpm (the same names as zsh)
# =============================
function ni   { npm install @args }
function nig  { npm install -g @args }
function nrd  { npm run dev @args }
function nrb  { npm run build @args }
function nrt  { npm run test @args }
function nrl  { npm run lint @args }
function ns   { npm start @args }
function nlg  { npm list -g --depth=0 }
function nrc  { npm run }
# pnpm installs its own short command, pn, so there is no pn function here
function pni  { pnpm install @args }
function pnd  { pnpm dev @args }
function pnb  { pnpm build @args }
function pnt  { pnpm test @args }
function pnl  { pnpm lint @args }
function serve { pnpm dlx serve @args }
function eslf { eslint --fix @args }
function prf  { prettier --write @args }
function cnext { pnpm create next-app@latest @args }
function cvite { pnpm create vite@latest @args }

# =============================
# fastfetch: system info next to the OS logo
# =============================
# In this setup's colors, like zsh and bash: on Windows the classic Windows flag
# (fastfetch\windows.jsonc), elsewhere the system's own logo (config.jsonc).
# Only when you type it, so new tabs stay fast. fastfetch.exe runs it with your
# own config.
function fastfetch {
    $exe = Get-Command fastfetch -CommandType Application -ErrorAction Ignore | Select-Object -First 1
    if (-not $exe) { Write-Host 'fastfetch is not installed:  scoop install fastfetch  (or winget install fastfetch)'; return }
    $file = if ($env:OS -eq 'Windows_NT') { 'windows.jsonc' } else { 'config.jsonc' }
    & $exe.Source --config (Join-Path $AmrDotfiles "fastfetch\$file") @args
}

# =============================
# zoxide: "z name" jumps to the folder you visit most (cached)
# =============================
# Last, because it wraps the prompt that oh-my-posh set up.
$AmrZoxide = Get-AmrCachedInit -Name zoxide -Command zoxide -Arguments 'init', 'powershell'
if ($AmrZoxide) { . $AmrZoxide }
Remove-Variable AmrZoxide

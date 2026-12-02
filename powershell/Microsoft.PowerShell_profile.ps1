# amr-dotfiles loader, installed as your $PROFILE.
# It loads the shared profile from the dotfiles folder, then your own
# profile.local.ps1 (next to this file) if you have one. Put personal
# functions there: this file is replaced when you reinstall.

if (-not $env:AMR_DOTFILES) { $env:AMR_DOTFILES = Join-Path $HOME '.config\amr-dotfiles' }

$amrProfile = Join-Path $env:AMR_DOTFILES 'powershell\profile.ps1'
if (Test-Path $amrProfile) {
    . $amrProfile
} else {
    Write-Warning "amr-dotfiles: $amrProfile not found. Set AMR_DOTFILES to the folder you cloned."
}

$amrLocal = Join-Path (Split-Path $PROFILE) 'profile.local.ps1'
if (Test-Path $amrLocal) { . $amrLocal }

Remove-Variable amrProfile, amrLocal

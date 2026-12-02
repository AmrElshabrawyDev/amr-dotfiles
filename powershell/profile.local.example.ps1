# Personal additions. Copy this file to profile.local.ps1 next to your $PROFILE
# (run: Split-Path $PROFILE) and edit it. It is loaded after the shared profile,
# so anything here wins, and it is never committed.

# Open the Antigravity IDE
# Set-Alias -Name ag -Value antigravity-ide

# Jump to your projects folder
# function dev {
#     Set-Location ~\projects
#     Get-ChildItem
# }

# One Windows Terminal tab: editor on the left, dev server on the right, a shell below
# function dev-setup {
#     wt -w 0 `
#         new-tab --title "Dev" -d . -- nvim `
#         `; split-pane -V -s 0.30 -d . -- pnpm dev `
#         `; focus-pane -t 0 `
#         `; split-pane -H -s 0.30 -d .
# }

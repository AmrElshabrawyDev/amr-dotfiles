# === fzf ===
# Ctrl+R history, Ctrl+T files, Alt+C folders. Loaded after Oh My Zsh on
# purpose: its key-bindings file sets Ctrl+R to the plain history search, and
# whatever binds a key last wins.
_cached_init fzf fzf --zsh
if (( ${+commands[rg]} )) && [[ -z $FZF_DEFAULT_COMMAND ]]; then
  # List files with ripgrep, skip .git (the default the fzf plugin chose)
  export FZF_DEFAULT_COMMAND='rg --files --hidden --glob "!.git/*"'
fi

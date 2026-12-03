# === Aliases ===
# Oh My Zsh's git plugin adds the git aliases (gst, gco, gp...): run `alias | grep git`.
# The rest are shared with bash, in shell/aliases.sh.
source "$AMR_DOTFILES/shell/aliases.sh"

# amr- and Tab lists only the commands. With Oh My Zsh's HYPHEN_INSENSITIVE,
# amr- also matches this setup's variables (AMR_DOTFILES...), which zsh offers
# at the start of a line as `NAME=value`. They stay reachable as $AMR_<Tab>.
zstyle ':completion:*:-command-:*:parameters' ignored-patterns 'AMR_*' '_AMR_*'

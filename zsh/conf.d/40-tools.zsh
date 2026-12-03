# === Tools ===
# less, the pager behind git diff and git log: -R keeps colours, -F exits at
# once when the output fits one screen, -X keeps the output on screen after quitting
export LESS='-R -F -X'

# zoxide: "z name" jumps to the folder you visit most that matches (cached)
_cached_init zoxide zoxide init zsh

# zoxide 0.10.0 bug in Git Bash: __zoxide_pwd hands the text "\builtin pwd -L"
# to cygpath instead of running it, so zoxide stops recording folders
# ("not a directory: C:\builtin pwd -L"). Fixed upstream (zoxide issues 1259
# and 1298). This replaces the function only while the installed zoxide still
# has the bug, so it does nothing after the fix ships.
if [[ ${functions[__zoxide_pwd]} == *cygpath* && ${functions[__zoxide_pwd]} != *'$('* ]]; then
  __zoxide_pwd() { \command cygpath -w "$(\builtin pwd -L)"; }
fi

# starship prompt, with the config from this repo (a STARSHIP_CONFIG you set
# yourself wins). Cached; --print-full-init is the complete script, the short
# "starship init zsh" would start starship again to fetch it.
#
# Two lines of starship's script are left out, because each starts starship
# again (slow on Windows): RPROMPT asks for a right side on every prompt, and
# this layout has none (the right part sits in the main prompt); PROMPT2 asks
# for the "..." continuation text when the tab opens. That text is written
# here instead, in the theme's white, like oh-my-posh's " ... ".
# Only when zsh uses starship (AMR_ZSH_PROMPT=starship, see ~/.zshrc).
if [[ $AMR_ZSH_PROMPT == starship ]]; then
  export STARSHIP_CONFIG=${STARSHIP_CONFIG:-$AMR_DOTFILES/starship/starship.toml}
  export STARSHIP_LOG=${STARSHIP_LOG:-error}   # no "scanning timed out" warnings
  _cached_init starship --drop 'RPROMPT=' --drop 'PROMPT2=' starship init zsh --print-full-init
fi
# The "..." under a command that goes on (both prompts)
PROMPT2=$'%{\e[38;2;255;255;255m%} ... %{\e[0m%} '

# The prompt shows the package manager's icon next to the Node.js version, like
# the oh-my-posh theme. The prompts cannot look at lock files, so this checks them
# before each prompt (file tests only, no programs) and hands the icon over in
# _AMR_NODE_PM. The first file found wins, in oh-my-posh's order. The icons are
# written as UTF-8 bytes: $'\uXXXX' fails when the locale is not UTF-8.
_amr_node_pm() {
  local icon=
  if   [[ -e pnpm-lock.yaml ]]; then icon=$'\xef\x80\x8a '
  elif [[ -e yarn.lock ]]; then icon=$'\xee\x9a\xa7 '
  elif [[ -e bun.lockb || -e bun.lock ]]; then icon=$'\xee\x9d\xaf'
  elif [[ -e package-lock.json || -e package.json ]]; then icon=$'\xee\x98\x96 '
  fi
  if [[ -n $icon ]]; then export _AMR_NODE_PM=$icon; else unset _AMR_NODE_PM; fi
}
precmd_functions+=(_amr_node_pm)

# zsh's own help pages: "run-help echo"
unalias run-help 2>/dev/null
autoload -Uz run-help
HELPDIR="/usr/share/zsh/$ZSH_VERSION/help"

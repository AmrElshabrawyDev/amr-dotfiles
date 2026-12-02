# === Show each command of a multi-line paste before it runs ===
# A paste of several lines runs as one block; this prints "▶ command" before
# each command, like PowerShell does, so every output sits under its command.
# Each command is shown once, even inside a loop. Single commands stay quiet.
# print -r shows the command as plain text and never runs anything inside it
# again (print -P would, with Oh My Zsh), and it goes to the screen
# (/dev/tty), never into a command's output or a $(...).
typeset -gi _paste_multi=0
typeset -gA _paste_seen
_paste_mark() {
  _paste_seen=()
  [[ $1 == *$'\n'* ]] && _paste_multi=1
}
_paste_clear() { _paste_multi=0 }
preexec_functions+=(_paste_mark)
precmd_functions=(_paste_clear $precmd_functions)
trap '(( _paste_multi && ! ${#funcstack} && ! ZSH_SUBSHELL && ! ${+_paste_seen[$ZSH_DEBUG_CMD]} )) && { _paste_seen[$ZSH_DEBUG_CMD]=1; print -r -- $'"'"'\e[36m▶\e[0m '"'"'"$ZSH_DEBUG_CMD" > /dev/tty }' DEBUG

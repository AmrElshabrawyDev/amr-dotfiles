# === Startup cache ===
# Starting a program from zsh is slow on Windows (about 0.3 s each), and
# starship, zoxide, fzf and dircolors were started on every new tab only to
# print the same setup script. _cached_init saves that script once in
# ~/.cache/zsh and reads the file afterwards. It rebuilds the file when the
# tool is updated by Scoop; after any other change, run zsh-cache-clear.
# Usage: _cached_init NAME [--drop TEXT]... COMMAND ARGS...
# --drop leaves out every line of the script that starts with TEXT.
_cached_init() {
  local name=$1; shift
  local -a drop
  while [[ $1 == --drop ]]; do drop+=("$2"); shift 2; done
  local bin=${commands[$name]}
  [[ -n $bin ]] || return 0

  local cache=$HOME/.cache/zsh/$name.zsh
  local installed=$HOME/scoop/apps/$name/current
  [[ -e $installed ]] || installed=$bin

  if [[ ! -s $cache || $installed -nt $cache ]]; then
    mkdir -p ${cache:h}
    "$@" >| $cache || { rm -f $cache; return 1; }
    if (( $#drop )); then
      local -a lines=("${(@f)$(<$cache)}")
      local text
      for text in $drop; do lines=(${lines:#${(b)text}*}); done
      print -rl -- $lines >| $cache
    fi
  fi
  source $cache
}

zsh-cache-clear() {
  rm -f ~/.cache/zsh/*.zsh ${ZSH_CUSTOM:-$ZSH/custom}/plugins/git/git.plugin.zsh \
    && print -r -- 'Startup cache cleared: open a new tab.'
}

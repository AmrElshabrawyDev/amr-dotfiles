# === Fewer programs at startup ===
# Two programs ran on every new tab only to get an answer that changes when a
# tool is updated.

# 1. LS_COLORS: Oh My Zsh runs `dircolors -b` unless LS_COLORS is already set
_cached_init dircolors dircolors -b

# 2. The git plugin runs `git version` to pick its aliases. Oh My Zsh loads a
#    plugin from $ZSH_CUSTOM before its own copy, so keep a copy there with the
#    version written in. It is rebuilt when the plugin or git changes; if the
#    plugin's version line ever changes shape, the copy is removed and the
#    original plugin is used, unchanged.
#    Oh My Zsh's own plugin caches the version since December 2026 (its line
#    changed shape then), so with an up-to-date Oh My Zsh this copy is not
#    made; it still helps an older one.
() {
  local src=$ZSH/plugins/git/git.plugin.zsh
  local out=${ZSH_CUSTOM:-$ZSH/custom}/plugins/git/git.plugin.zsh
  local git_bin=${commands[git]}
  [[ -f $src && -n $git_bin ]] || return 0
  local installed=$HOME/scoop/apps/git/current
  [[ -e $installed ]] || installed=$git_bin
  [[ -s $out && $out -nt $src && $out -nt $installed ]] && return 0

  local line='git_version="${${(As: :)$(git version 2>/dev/null)}[3]}"'
  local -a lines=("${(@f)$(<$src)}")
  local index=${lines[(ie)$line]}
  if (( index > $#lines )); then
    # Only when a copy is left: `rm` is a program, and would run on every tab
    [[ -e $out ]] && rm -f $out
    return 0
  fi
  local version=${${(As: :)$(command git version 2>/dev/null)}[3]}
  [[ -n $version ]] || return 0
  lines[$index]="git_version=${(qq)version}  # written by amr-dotfiles (05-fewer-programs.zsh)"
  mkdir -p ${out:h} && print -rl -- "${lines[@]}" >| $out
}

# === Editor shell integration (VS Code, Cursor, Antigravity, other VS Code forks) ===
# The editor injects its integration into the bash it starts, but .bashrc runs
# `exec zsh` before that script finishes, so zsh never got it: agents could not
# see when a command ended and kept waiting. Load the editor's zsh script here.
#
# Every VS Code fork sets TERM_PROGRAM=vscode and VSCODE_GIT_ASKPASS_NODE (the
# path of the editor's own program), so that path tells which editor is
# running and where its script is.
if [[ $TERM_PROGRAM == vscode ]]; then
  # Left over from the bash injection that never finished. With it set, the
  # editor's zsh script acts as if it was injected and moves HISTFILE away.
  unset VSCODE_INJECTION

  _vsc_exe=${VSCODE_GIT_ASKPASS_NODE//\\//}       # C:\x\Cursor.exe → C:/x/Cursor.exe
  [[ $_vsc_exe == [A-Za-z]:/* ]] && (( ${+commands[cygpath]} )) && _vsc_exe=$(cygpath -u "$_vsc_exe")
  _vsc_name=${${_vsc_exe:t:r}:l}                  # code, cursor, antigravity, ...
  [[ -z $_vsc_name || $_vsc_name == node ]] && _vsc_name=code
  _vsc_cache=$HOME/.cache/zsh/editor-integration-$_vsc_name
  _vsc_script=
  [[ -r $_vsc_cache ]] && read -r _vsc_script < $_vsc_cache

  if [[ ! -f $_vsc_script ]]; then
    # 1. Next to the program: <app>/resources/app/... or <app>/<version>/resources/app/...
    #    Two patterns, not one: zsh allows no "/" inside a (a|b) glob group.
    _vsc_rel=resources/app/out/vs/workbench/contrib/terminal/common/scripts/shellIntegration-rc.zsh
    _vsc_found=( ${_vsc_exe:h}/$_vsc_rel(N) ${_vsc_exe:h}/*/$_vsc_rel(N) )
    _vsc_script=${_vsc_found[1]}
    # 2. Ask the editor's command line tool (starts Node.js once, so it is slow)
    if [[ -z $_vsc_script ]] && (( ${+commands[$_vsc_name]} )); then
      _vsc_script=$("$_vsc_name" --locate-shell-integration-path zsh 2>/dev/null)
      (( ${+commands[cygpath]} )) && [[ -n $_vsc_script ]] && _vsc_script=$(cygpath -u "$_vsc_script")
    fi
    # Cached until the editor updates and the file moves
    [[ -f $_vsc_script ]] && mkdir -p ${_vsc_cache:h} && print -r -- $_vsc_script >| $_vsc_cache
  fi

  [[ -f $_vsc_script ]] && source $_vsc_script
  unset _vsc_exe _vsc_name _vsc_cache _vsc_script _vsc_found _vsc_rel
fi

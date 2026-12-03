# =============================================================
# amr-dotfiles: Powerlevel10k prompt for zsh
# =============================================================
# The same layout, shapes and colors as oh-my-posh (PowerShell) and starship
# (bash). Used when AMR_ZSH_PROMPT=p10k (the default); AMR_ZSH_PROMPT=starship
# switches zsh back to starship.
#
#   ❯ [ OS user shell ] ❯ [ path ] ❯ [ git ] ❯ ─────── ❮ [ python ] [ node ] ❮ [ ⏰ time ] ❮
#   ❯
#
# Powerlevel10k normally draws its own separators between segments. Here every
# segment has no background and no separator, and draws its own shape: a notch
# (the arrow drawn reversed), the text, then an arrow. That is what lets the
# chevrons between segments turn green or red with the last command's result,
# like the oh-my-posh theme.
#
# The icons in the code are written as UTF-8 bytes ($'\xee\x82\xb0'): they
# work in any locale, and stay readable in an editor without a Nerd Font.

# ──────────────────────────────
# Palette (generated from themes/palette.json: run pnpm build)
# ──────────────────────────────
# amr-palette-start
typeset -gA _amr_color=(
  ok           '#33DD2D'
  error        '#F1184C'
  night        '#003543'
  white        '#FFFFFF'
  lime         '#D2FF5E'
  sky          '#0087D8'
  black        '#000000'
  ink          '#193549'
  git_changed  '#FFA07A'
  git_diverged '#FA8072'
  git_ahead    '#20B2AA'
  git_behind   '#FF7F50'
)
# amr-palette-end

# ──────────────────────────────
# Shapes and icons
# ──────────────────────────────
typeset -g _amr_right=$'\xee\x82\xb0'      # U+E0B0 arrow pointing right
typeset -g _amr_left=$'\xee\x82\xb2'       # U+E0B2 arrow pointing left
typeset -g _amr_thin=$'\xee\x82\xb1'       # U+E0B1 thin arrow, between path parts
typeset -g _amr_folder=$'\xef\x84\x95'     # U+F115 folder, for the parts left out
typeset -g _amr_branch=$'\xee\xac\xa7'     # U+EB27 git branch
typeset -g _amr_staged=$'\xef\x81\x86'     # U+F046 staged changes
typeset -g _amr_working=$'\xef\x81\x84'    # U+F044 changes not staged
typeset -g _amr_stash=$'\xee\xad\x8b'      # U+EB4B stash
typeset -g _amr_node=$'\xee\x98\x97'       # U+E617 Node.js
typeset -g _amr_python=$'\xee\x88\xb5'     # U+E235 Python
typeset -g _amr_home=$'\xf0\x9f\x8f\xb0'   # 🏰 home
typeset -g _amr_clock=$'\xe2\x8f\xb0'      # ⏰ time
typeset -g _amr_lock=$'\xf0\x9f\x94\x92'   # 🔒 root

# The OS icon, worked out once: the same icons the oh-my-posh theme uses
typeset -g _amr_os_icon
case $OSTYPE in
  msys*|cygwin*) _amr_os_icon=$'\xee\x9c\x8f ' ;;   # U+E70F Windows
  darwin*)       _amr_os_icon=$'\xee\x9c\x91 ' ;;   # U+E711 Apple
  *)
    _amr_os_icon=$'\xee\x9c\x92 '                   # U+E712 Linux
    if [[ -r /etc/os-release ]]; then
      local _amr_id=${${(M)${(f)"$(</etc/os-release)"}:#ID=*}#ID=}
      case ${_amr_id//\"/} in
        ubuntu) _amr_os_icon=$'\xef\x8c\x9b' ;;     # U+F31B
        debian) _amr_os_icon=$'\xef\x8c\x86' ;;     # U+F306
        fedora) _amr_os_icon=$'\xef\x8c\x8a' ;;     # U+F30A
        arch)   _amr_os_icon=$'\xef\x8c\x83' ;;     # U+F303
        alpine) _amr_os_icon=$'\xef\x8c\x80' ;;     # U+F300
      esac
      unset _amr_id
    fi
    ;;
esac

# A segment on the left: notch, text on its color, arrow. A segment on the
# right is the mirror image: arrow, text, notch. %S draws the notch reversed:
# the arrow in the terminal's own background, cut into the segment color.
# The result goes in $REPLY, not printed: catching printed text with $(...)
# starts a subshell, and on Windows each one costs milliseconds per prompt.
function _amr_left_shape() {  # bg text
  REPLY="%F{${_amr_color[$1]}}%S$_amr_right%s%K{${_amr_color[$1]}}$2%k%F{${_amr_color[$1]}}$_amr_right%f"
}
function _amr_right_shape() {  # bg text
  REPLY="%F{${_amr_color[$1]}}$_amr_left%K{${_amr_color[$1]}}$2%k%F{${_amr_color[$1]}}%S$_amr_left%s%f"
}

# ──────────────────────────────
# Segments
# ──────────────────────────────
# The last command's result, saved before Powerlevel10k builds the prompt
typeset -gi _amr_status=0
function _amr_save_status() { _amr_status=$? }

# ❯ on the left and ❮ on the right: green after success, red after a failure
function prompt_amr_chevron() {
  local c=${_amr_color[ok]}
  (( _amr_status )) && c=${_amr_color[error]}
  p10k segment -t "%F{$c}%S$_amr_right%s$_amr_right%f"
}
function prompt_amr_chevron_left() {
  local c=${_amr_color[ok]}
  (( _amr_status )) && c=${_amr_color[error]}
  p10k segment -t "%F{$c}$_amr_left%S$_amr_left%s%f"
}

# OS icon, user name and shell, like oh-my-posh's os, session and shell. The
# arrows drawn in the segment's own color are invisible: they are the spaces.
function prompt_amr_user() {
  local n=${_amr_color[night]} hidden="%F{${_amr_color[night]}}$_amr_right"
  _amr_left_shape night "%F{${_amr_color[white]}} $_amr_os_icon$hidden%F{${_amr_color[lime]}}%n$hidden%F{${_amr_color[white]}}zsh "
  p10k segment -t "$REPLY"
}

# The path, shortened like oh-my-posh's "agnoster_short": 🏰 › folder › current
function prompt_amr_dir() {
  local p=${(%):-%~}
  [[ $p == '~'* ]] && p=$_amr_home${p#\~}
  # Git Bash shows drives as /c/...; oh-my-posh and starship show C:
  if [[ $OSTYPE == (msys|cygwin)* && $p == /[a-zA-Z](/*|) ]]; then
    p="${(U)p[2]}:${p:2}"
  fi
  [[ $p == /?* ]] && p=${p#/}
  local -a parts=(${(s:/:)p})
  local text
  if (( $#parts >= 3 )); then
    text="${parts[1]} $_amr_thin $_amr_folder $_amr_thin ${parts[-1]}"
  elif (( $#parts == 2 )); then
    text="${parts[1]} $_amr_thin ${parts[2]}"
  else
    text=${parts[1]:-/}
  fi
  # %% keeps a % in a folder name from being read as a prompt escape
  _amr_left_shape sky "%F{${_amr_color[black]}} ${text//\%/%%}"
  p10k segment -t "$REPLY"
}

# git: the color follows the repo state, in oh-my-posh's order: changes, then
# ahead and behind, then ahead, then behind, else lime.
# $1 is 1 when Powerlevel10k sees changes. It is only used when its fast git
# helper (gitstatus) is not running: then git's own commands give the text.
function _amr_git_formatter() {
  emulate -L zsh
  typeset -g _amr_git_format
  local bg=lime
  if [[ -z $VCS_STATUS_RESULT ]]; then
    (( $1 )) && bg=git_changed
    _amr_left_shape $bg "%F{${_amr_color[ink]}} ${P9K_CONTENT} "
    _amr_git_format=$REPLY
    return
  fi
  local changes=$(( VCS_STATUS_NUM_STAGED + VCS_STATUS_NUM_UNSTAGED + VCS_STATUS_NUM_UNTRACKED + VCS_STATUS_NUM_CONFLICTED ))
  if (( changes )); then
    bg=git_changed
  elif (( VCS_STATUS_COMMITS_AHEAD && VCS_STATUS_COMMITS_BEHIND )); then
    bg=git_diverged
  elif (( VCS_STATUS_COMMITS_AHEAD )); then
    bg=git_ahead
  elif (( VCS_STATUS_COMMITS_BEHIND )); then
    bg=git_behind
  fi

  local branch=${VCS_STATUS_LOCAL_BRANCH:-@${VCS_STATUS_COMMIT[1,8]}}
  local text=" $_amr_branch ${branch[1,25]//\%/%%}"
  local -a staged working
  (( VCS_STATUS_NUM_STAGED )) && staged+=" +$VCS_STATUS_NUM_STAGED"
  (( VCS_STATUS_NUM_UNTRACKED )) && working+=" ?$VCS_STATUS_NUM_UNTRACKED"
  (( VCS_STATUS_NUM_UNSTAGED )) && working+=" ~$VCS_STATUS_NUM_UNSTAGED"
  (( VCS_STATUS_NUM_CONFLICTED )) && working+=" x$VCS_STATUS_NUM_CONFLICTED"
  (( $#staged )) && text+=" $_amr_staged${(j::)staged}"
  (( $#staged && $#working )) && text+=" |"
  (( $#working )) && text+=" $_amr_working${(j::)working}"
  (( VCS_STATUS_STASHES )) && text+=" $_amr_stash $VCS_STATUS_STASHES"
  _amr_left_shape $bg "%F{${_amr_color[ink]}}$text "
  _amr_git_format=$REPLY
}
functions -M _amr_git_formatter 2>/dev/null

function prompt_amr_python() {
  [[ -n $VIRTUAL_ENV ]] || return
  _amr_right_shape sky "%F{${_amr_color[black]}} $_amr_python ${VIRTUAL_ENV:t} "
  p10k segment -t "$REPLY"
}

# The package manager icon in front of the Node.js version (_AMR_NODE_PM, set
# in 40-tools.zsh), then the version from Powerlevel10k's node_version segment
function _amr_node_text() {
  _amr_right_shape lime "%F{${_amr_color[ink]}} ${_AMR_NODE_PM}${P9K_CONTENT#v} $_amr_node "
  typeset -g _amr_node_format=$REPLY
}
functions -M _amr_node_text 2>/dev/null

function prompt_amr_time() {
  _amr_right_shape night "%F{${_amr_color[white]}} $_amr_clock %D{%H:%M} "
  p10k segment -t "$REPLY"
}

# Second line: a red 🔒 when running as root or administrator
function prompt_amr_root() {
  (( UID == 0 )) || [[ -n $_amr_is_admin ]] || return
  _amr_left_shape error "%F{${_amr_color[ink]}} $_amr_lock "
  p10k segment -t "$REPLY"
}

# ──────────────────────────────
# Instant prompt
# ──────────────────────────────
# Powerlevel10k saves the prompt (per folder) and shows it at once when a tab
# opens, before the rest of ~/.zshrc loads. It saves only the segments that
# have an instant_prompt_* function, so each segment above gets one. A new tab
# has no failed command yet, so its chevrons are always green.
function instant_prompt_amr_chevron()      { local _amr_status=0; prompt_amr_chevron }
function instant_prompt_amr_chevron_left() { local _amr_status=0; prompt_amr_chevron_left }
function instant_prompt_amr_user()         { prompt_amr_user }
function instant_prompt_amr_dir()          { prompt_amr_dir }
function instant_prompt_amr_python()       { prompt_amr_python }
function instant_prompt_amr_time()         { prompt_amr_time }
function instant_prompt_amr_root()         { prompt_amr_root }

# ──────────────────────────────
# Powerlevel10k settings
# ──────────────────────────────
() {
  emulate -L zsh -o extended_glob
  unset -m '(POWERLEVEL9K_*|DEFAULT_USER)~POWERLEVEL9K_GITSTATUS_DIR'

  typeset -g POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(
    amr_chevron amr_user amr_chevron amr_dir amr_chevron vcs amr_chevron
    newline
    amr_root amr_chevron
  )
  typeset -g POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS=(
    amr_chevron_left amr_python node_version amr_chevron_left amr_time amr_chevron_left
    newline
  )

  # No backgrounds, separators or spaces of its own: each segment draws itself
  typeset -g POWERLEVEL9K_BACKGROUND=
  typeset -g POWERLEVEL9K_{LEFT,RIGHT}_{LEFT,RIGHT}_WHITESPACE=
  typeset -g POWERLEVEL9K_{LEFT,RIGHT}_SUBSEGMENT_SEPARATOR=
  typeset -g POWERLEVEL9K_{LEFT,RIGHT}_SEGMENT_SEPARATOR=
  typeset -g POWERLEVEL9K_LEFT_PROMPT_LAST_SEGMENT_END_SYMBOL=
  typeset -g POWERLEVEL9K_RIGHT_PROMPT_FIRST_SEGMENT_START_SYMBOL=
  typeset -g POWERLEVEL9K_LEFT_PROMPT_FIRST_SEGMENT_START_SYMBOL=
  typeset -g POWERLEVEL9K_RIGHT_PROMPT_LAST_SEGMENT_END_SYMBOL=
  typeset -g POWERLEVEL9K_VISUAL_IDENTIFIER_EXPANSION=
  typeset -g POWERLEVEL9K_MULTILINE_{FIRST,NEWLINE,LAST}_PROMPT_{PREFIX,SUFFIX}=
  typeset -g POWERLEVEL9K_MULTILINE_FIRST_PROMPT_GAP_CHAR=' '
  typeset -g POWERLEVEL9K_PROMPT_ADD_NEWLINE=false
  typeset -g POWERLEVEL9K_PROMPT_CHAR_LEFT_PROMPT_LAST_SEGMENT_END_SYMBOL=

  # git: Powerlevel10k's fast git helper (gitstatus), drawn by _amr_git_formatter
  typeset -g POWERLEVEL9K_VCS_BACKENDS=(git)
  typeset -g POWERLEVEL9K_VCS_DISABLE_GITSTATUS_FORMATTING=true
  typeset -g POWERLEVEL9K_VCS_CONTENT_EXPANSION='${$((_amr_git_formatter(0)))+${_amr_git_format}}'
  typeset -g POWERLEVEL9K_VCS_{MODIFIED,UNTRACKED,CONFLICTED}_CONTENT_EXPANSION='${$((_amr_git_formatter(1)))+${_amr_git_format}}'
  typeset -g POWERLEVEL9K_VCS_{STAGED,UNSTAGED,UNTRACKED,CONFLICTED,COMMITS_AHEAD,COMMITS_BEHIND}_MAX_NUM=-1
  typeset -g POWERLEVEL9K_VCS_BRANCH_ICON="$_amr_branch "  # for git's own commands (below)
  # gitstatus downloads a small program (gitstatusd) the first time. Where that
  # cannot work (no internet, or a system it has no build for), set
  # AMR_GITSTATUS=off in ~/.zshenv: git's own commands are used instead, slower.
  [[ $AMR_GITSTATUS == off ]] && typeset -g POWERLEVEL9K_DISABLE_GITSTATUS=true

  # Node.js: shown in a project folder, like oh-my-posh ("display_mode": "files")
  typeset -g POWERLEVEL9K_NODE_VERSION_PROJECT_ONLY=true
  typeset -g POWERLEVEL9K_NODE_VERSION_CONTENT_EXPANSION='${$((_amr_node_text()))+${_amr_node_format}}'

  typeset -g POWERLEVEL9K_TRANSIENT_PROMPT=off
  typeset -g POWERLEVEL9K_INSTANT_PROMPT=quiet
  typeset -g POWERLEVEL9K_DISABLE_HOT_RELOAD=true
  typeset -g POWERLEVEL9K_DISABLE_CONFIGURATION_WIZARD=true

  (( ! $+functions[p10k] )) || p10k reload
}

# Run before Powerlevel10k's own hook builds the prompt: save $?, and find the
# package manager icon (40-tools.zsh)
precmd_functions=(_amr_save_status _amr_node_pm ${precmd_functions:#(_amr_save_status|_amr_node_pm)})

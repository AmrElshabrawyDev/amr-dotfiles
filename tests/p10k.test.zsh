#!/usr/bin/env zsh
# Tests the git segment of zsh/p10k.zsh: its color and text for each repo
# state, given the VCS_STATUS_* values Powerlevel10k's gitstatus provides.
# Needs only zsh (not Powerlevel10k). Run: zsh tests/p10k.test.zsh
emulate -L zsh
setopt extended_glob
# Read the icons as characters (the prompt itself needs no locale)
export LC_ALL=C.UTF-8
repo=${0:A:h:h}
source $repo/zsh/p10k.zsh

integer passed=0 failed=0
# The color of the segment's body and its text, icons shown as <XXXX>
render() {
  _amr_git_formatter ${1:-0}
  local t=$_amr_git_format
  REPLY_BG=${${(M)t:#*%K\{(#b)([^\}]#)\}*}:+$match[1]}
  t=${t//\%[FK]\{[^\}]#\}/}; t=${t//\%[SskKf]/}
  local out= c
  for c in ${(s::)t}; do
    if (( #c >= 0xE000 && #c <= 0xF8FF )); then out+="<$(( [##16] #c ))>"; else out+=$c; fi
  done
  REPLY_TEXT=$out
}
check() {  # name expected-color expected-text
  if [[ $REPLY_BG == ${_amr_color[$2]} && $REPLY_TEXT == $3 ]]; then
    (( ++passed )); print -r -- "  ok    $1"
  else
    (( ++failed )); print -r -- "  FAIL  $1: got [$REPLY_BG] [$REPLY_TEXT], want [${_amr_color[$2]}] [$3]"
  fi
}
reset_status() {
  VCS_STATUS_RESULT=ok-sync VCS_STATUS_LOCAL_BRANCH=main VCS_STATUS_COMMIT=0123456789abcdef
  VCS_STATUS_NUM_STAGED=0 VCS_STATUS_NUM_UNSTAGED=0 VCS_STATUS_NUM_UNTRACKED=0 VCS_STATUS_NUM_CONFLICTED=0
  VCS_STATUS_COMMITS_AHEAD=0 VCS_STATUS_COMMITS_BEHIND=0 VCS_STATUS_STASHES=0
}
# Each segment is drawn as: notch, body, arrow. The text sits between them.
A='<E0B0>'
body() { print -rn -- "$A$1$A" }

print "git segment with gitstatus"
reset_status; render;                          check "clean is lime"                lime         "$(body ' <EB27> main ')"
reset_status; VCS_STATUS_NUM_UNSTAGED=3; render; check "changed files"              git_changed  "$(body ' <EB27> main <F044> ~3 ')"
reset_status; VCS_STATUS_NUM_STAGED=1 VCS_STATUS_NUM_UNTRACKED=2; render
check "staged and new files"                   git_changed  "$(body ' <EB27> main <F046> +1 | <F044> ?2 ')"
reset_status; VCS_STATUS_COMMITS_AHEAD=2; render; check "ahead"                     git_ahead    "$(body ' <EB27> main ')"
reset_status; VCS_STATUS_COMMITS_BEHIND=1; render; check "behind"                   git_behind   "$(body ' <EB27> main ')"
reset_status; VCS_STATUS_COMMITS_AHEAD=1 VCS_STATUS_COMMITS_BEHIND=1; render
check "ahead and behind"                       git_diverged "$(body ' <EB27> main ')"
reset_status; VCS_STATUS_COMMITS_AHEAD=1 VCS_STATUS_NUM_CONFLICTED=1; render
check "changes win over ahead"                 git_changed  "$(body ' <EB27> main <F044> x1 ')"
reset_status; VCS_STATUS_STASHES=2; render;    check "stash count"                  lime         "$(body ' <EB27> main <EB4B> 2 ')"
reset_status; VCS_STATUS_LOCAL_BRANCH=; render; check "detached HEAD shows the commit" lime       "$(body ' <EB27> @01234567 ')"
reset_status; VCS_STATUS_LOCAL_BRANCH=feature/a-very-long-branch-name-here; render
check "long branch cut at 25"                  lime         "$(body ' <EB27> feature/a-very-long-branc ')"
reset_status; VCS_STATUS_LOCAL_BRANCH='50%-off'; render
check "a % in a branch is kept"                lime         "$(body ' <EB27> 50%%-off ')"

print "git segment without gitstatus (git's own commands)"
unset VCS_STATUS_RESULT; P9K_CONTENT='main'
render 0; check "clean"   lime        "$(body ' main ')"
render 1; check "changed" git_changed "$(body ' main ')"

print "\n$passed passed, $failed failed"
(( failed == 0 ))

#!/usr/bin/env bash
# Tests install.sh in a throwaway home folder: dry run, install, reinstall,
# bash mode, restore, and that the installed shells start without errors.
# Run: bash tests/install.test.sh
# Oh My Zsh is cloned by the installer (network), unless OMZ_SOURCE points to
# a local copy to use instead.

set -uo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/amr-install-test.XXXXXX")
trap 'rm -rf "$work"' EXIT

passed=0 failed=0
check() { # check "name" command...
  local name=$1; shift
  if "$@"; then passed=$((passed + 1)); printf '  ok    %s\n' "$name"
  else failed=$((failed + 1)); printf '  FAIL  %s\n' "$name"; fi
}
contains() { grep -qF -- "$2" "$1"; }
lacks() { ! grep -qF -- "$2" "$1"; }
# Passes when $1 is empty; otherwise shows it (the first 20 lines), so a CI log says why
empty() { [[ -z $1 ]] && return 0; printf '%s\n' "$1" | head -n 20 | sed 's/^/        | /'; return 1; }
same_tree() { diff -r "$1" "$2" >/dev/null; }

export HOME=$work/home
mkdir -p "$HOME"
printf 'OLD-ZSHRC\n' > "$HOME/.zshrc"
printf 'OLD-BASHRC\n' > "$HOME/.bashrc"
printf '# OLD-ZSHENV\n' > "$HOME/.zshenv"
if [[ -n ${OMZ_SOURCE:-} ]]; then cp -r "$OMZ_SOURCE" "$HOME/.oh-my-zsh"; fi
if [[ -n ${P10K_SOURCE:-} ]]; then
  mkdir -p "$HOME/.oh-my-zsh/custom/themes" && cp -r "$P10K_SOURCE" "$HOME/.oh-my-zsh/custom/themes/powerlevel10k"
fi
# Powerlevel10k's gitstatus would download its helper program; not in tests
export AMR_GITSTATUS=off
# A UTF-8 locale, as Git Bash sets (without one, Powerlevel10k runs `locale -a`)
export LANG=C.UTF-8
install() { (cd "$work" && "$repo/install.sh" "$@") > "$work/out.txt" 2>&1; }

echo "dry run"
cp -r "$HOME" "$work/home-before"
install --dry-run --zsh
check "changes nothing" same_tree "$work/home-before" "$HOME"
check "says it is a dry run" contains "$work/out.txt" "Dry run: nothing was changed."

echo "install --zsh"
install --zsh
check "exit status 0" test $? -eq 0
check "~/.zshrc is the loader" contains "$HOME/.zshrc" "amr-dotfiles loader"
check "~/.zshrc points at this repo" contains "$HOME/.zshrc" "AMR_DOTFILES:-$repo}"
check "~/.zshrc reads the setup from the repo (git pull updates it)" lacks "$HOME/.zshrc" "conf.d"
check "~/.bashrc hands over to zsh" contains "$HOME/.bashrc" ': "${AMR_START_ZSH:=1}"'
check "~/.bash_profile created" test -f "$HOME/.bash_profile"
backups=("$HOME"/.config/amr-dotfiles-backup/*/)
check "one backup folder" test ${#backups[@]} -eq 1
check "backup keeps the old ~/.zshrc" contains "${backups[0]}.zshrc" "OLD-ZSHRC"
check "backup keeps the old ~/.bashrc" contains "${backups[0]}.bashrc" "OLD-BASHRC"
check "~/.zshenv skips Ubuntu's second compinit" contains "$HOME/.zshenv" "skip_global_compinit=1"
check "~/.zshenv keeps what was in it" contains "$HOME/.zshenv" "OLD-ZSHENV"
check "backup keeps the old ~/.zshenv" contains "${backups[0]}.zshenv" "OLD-ZSHENV"
check "Oh My Zsh is there" test -f "$HOME/.oh-my-zsh/oh-my-zsh.sh"
check "Powerlevel10k is there" test -f "$HOME/.oh-my-zsh/custom/themes/powerlevel10k/powerlevel10k.zsh-theme"

echo "the installed shells start cleanly"
zsh_err=$(cd "$HOME" && TERM=xterm-256color zsh -i -c 'print -r -- "$AMR_DOTFILES|${+functions[_cached_init]}|$AMR_ZSH_PROMPT|${+functions[p10k]}"' 2>&1 >"$work/zsh.out")
check "zsh starts with no error output" empty "$zsh_err"
check "zsh loaded the repo modules and Powerlevel10k" contains "$work/zsh.out" "$repo|1|p10k|1"
(cd "$HOME" && zsh -i -c 'print -r -- "${aliases[fastfetch]}"; zstyle -s ":completion:*:-command-:*:parameters" ignored-patterns x; print -r -- "tab hides: $x"') >"$work/zsh-extra.out" 2>/dev/null
check "fastfetch in zsh reads the repo config" contains "$work/zsh-extra.out" "fastfetch --config \"\$AMR_DOTFILES/fastfetch/config.jsonc\""
check "amr- and Tab hides the AMR_ variables" contains "$work/zsh-extra.out" "tab hides: AMR_* _AMR_*"
# Git Bash and zsh on Windows set MSYSTEM: there fastfetch draws the Windows flag
for sh in bash zsh; do
  MSYSTEM=MINGW64 AMR_DOTFILES=$repo "$sh" -c 'source "$AMR_DOTFILES/shell/aliases.sh"; alias fastfetch' >"$work/ff-$sh.out" 2>&1
  check "fastfetch in $sh on Windows reads windows.jsonc" contains "$work/ff-$sh.out" "fastfetch/windows.jsonc"
done
# Inside VS Code (or a fork), zsh loads the editor's shell integration script,
# found next to the editor's program; here a fake editor in a folder with a space
editor="$work/Microsoft VS Code"
mkdir -p "$editor/resources/app/out/vs/workbench/contrib/terminal/common/scripts"
printf 'amr_test_integration=loaded\n' >"$editor/resources/app/out/vs/workbench/contrib/terminal/common/scripts/shellIntegration-rc.zsh"
zsh_err=$(cd "$HOME" && TERM=xterm-256color TERM_PROGRAM=vscode VSCODE_GIT_ASKPASS_NODE="$editor/Code.exe" \
  zsh -i -c 'print -r -- "integration: $amr_test_integration"' 2>&1 >"$work/zsh-editor.out")
check "zsh in an editor terminal starts with no error output" empty "$zsh_err"
check "zsh in an editor terminal loads the editor's integration" contains "$work/zsh-editor.out" "integration: loaded"
check "the integration's path is cached for the next tab" test -s "$HOME/.cache/zsh/editor-integration-code"
zsh_err=$(cd "$HOME" && TERM=xterm-256color AMR_ZSH_PROMPT=starship zsh -i -c 'print -r -- "$AMR_ZSH_PROMPT|${+functions[prompt_starship_precmd]}|${+functions[p10k]}"' 2>&1 >"$work/zsh-starship.out")
check "zsh with AMR_ZSH_PROMPT=starship starts with no error output" empty "$zsh_err"
check "zsh with AMR_ZSH_PROMPT=starship uses starship" contains "$work/zsh-starship.out" "starship|1|0"
if command -v strace >/dev/null 2>&1; then
  # Speed is the point of this setup: once the caches exist, opening a tab
  # must start no programs at all (each costs tens of ms on Windows)
  (cd "$HOME" && zsh -i -c exit >/dev/null 2>&1) # builds the caches
  (cd "$HOME" && strace -f -qq -e trace=execve -o "$work/strace.txt" zsh -i -c exit >/dev/null 2>&1)
  # The first execve is zsh itself; any other is a program started on the way
  programs=$(grep execve "$work/strace.txt" | tail -n +2 | sed 's/.*execve("\([^"]*\)".*/\1/')
  check "a cached zsh start runs no programs" empty "$programs"
else
  echo "  skip  program count (strace is not installed)"
fi
bash_err=$(cd "$HOME" && TERM=xterm-256color AMR_START_ZSH=0 bash -i -c 'echo "$AMR_DOTFILES|$(type -t gst)|$(type -t fastfetch)"' 2>&1 >"$work/bash.out" | grep -v 'job control\|process group')
check "bash starts with no error output" empty "$bash_err"
check "bash loaded the aliases" contains "$work/bash.out" "$repo|alias|alias"

echo "reinstall"
sleep 1 # a new backup would get a new folder name
install --zsh
backups=("$HOME"/.config/amr-dotfiles-backup/*/)
check "no second backup of our own loaders" test ${#backups[@]} -eq 1
check "~/.zshenv gets the line once" test "$(grep -c '^skip_global_compinit=1' "$HOME/.zshenv")" -eq 1

echo "install --bash"
install --bash
check "~/.bashrc stays in bash" contains "$HOME/.bashrc" ': "${AMR_START_ZSH:=0}"'

echo "restore"
# install.sh --all runs install.ps1 right after, which keeps the PowerShell
# profile in a newer backup folder of its own: restore must still find ~/.zshrc
mkdir -p "$HOME/.config/amr-dotfiles-backup/99991231-235959/powershell"
printf 'OLD-PROFILE\n' >"$HOME/.config/amr-dotfiles-backup/99991231-235959/powershell/Microsoft.PowerShell_profile.ps1"
install --restore
check "~/.zshrc is back" contains "$HOME/.zshrc" "OLD-ZSHRC"
check "~/.bashrc is back" contains "$HOME/.bashrc" "OLD-BASHRC"
check "~/.zshenv is back" lacks "$HOME/.zshenv" "skip_global_compinit"
check "loader is gone from ~/.zshrc" lacks "$HOME/.zshrc" "amr-dotfiles loader"

printf '\n%d passed, %d failed\n' "$passed" "$failed"
((failed == 0))

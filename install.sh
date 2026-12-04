#!/usr/bin/env bash
# =============================================================
# amr-dotfiles installer for zsh and bash (Linux, macOS, Git Bash on Windows)
# =============================================================
# Usage:
#   ./install.sh --zsh        zsh + Oh My Zsh + Powerlevel10k (Git Bash opens zsh)
#   ./install.sh --bash       bash only, with the same prompt and aliases
#   ./install.sh --all        --zsh, plus PowerShell when pwsh is installed
#   ./install.sh --dry-run    show what would change, change nothing
#   ./install.sh --restore    put back the files from the last backup
#
# What it changes, and nothing else:
#   ~/.zshrc, ~/.bashrc       replaced by small loaders (old ones backed up)
#   ~/.zshenv                 one line added (--zsh): skip_global_compinit=1
#   ~/.bash_profile           created only if missing
#   ~/.oh-my-zsh              cloned if missing (--zsh), with Powerlevel10k in it
#   Windows Terminal          a color scheme file in its Fragments folder
# Backups go to ~/.config/amr-dotfiles-backup/<date-time>/.

set -euo pipefail

REPO_URL="https://github.com/AmrElshabrawyDev/amr-dotfiles.git"
OMZ_URL="https://github.com/ohmyzsh/ohmyzsh.git"
P10K_URL="https://github.com/romkatv/powerlevel10k.git"
BACKUP_ROOT="$HOME/.config/amr-dotfiles-backup"

mode= dry_run=0
for arg in "$@"; do
  case $arg in
    --zsh | --bash | --all | --restore) mode=${arg#--} ;;
    --dry-run) dry_run=1 ;;
    -h | --help) sed -n '2,19p' "$0" 2>/dev/null || true; exit 0 ;;
    *) echo "Unknown option: $arg (try --help)" >&2; exit 2 ;;
  esac
done
if [[ -z $mode ]]; then
  if [[ $dry_run == 1 ]]; then mode=zsh; else
    echo "Choose one: --zsh, --bash, --all or --restore (add --dry-run to preview)" >&2
    exit 2
  fi
fi

say() { printf '%s\n' "$*"; }
step() { printf '\033[36m→\033[0m %s\n' "$*"; }
warn() { printf '\033[33m!\033[0m %s\n' "$*"; }
# Runs a command, or only prints it with --dry-run
run() {
  if [[ $dry_run == 1 ]]; then printf '  [dry run] %s\n' "$*"; else "$@"; fi
}

# ──────────────────────────────
# Where the dotfiles live
# ──────────────────────────────
# From a clone: that folder. From the one-line install (curl ... | bash):
# clone into ~/.config/amr-dotfiles first.
script_dir=
if [[ -n ${BASH_SOURCE[0]:-} && -f ${BASH_SOURCE[0]} ]]; then
  script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
fi
if [[ -n $script_dir && -f $script_dir/zsh/zshrc ]]; then
  DOTFILES=$script_dir
else
  DOTFILES="${AMR_DOTFILES:-$HOME/.config/amr-dotfiles}"
  if [[ ! -d $DOTFILES/.git ]]; then
    step "Cloning $REPO_URL into $DOTFILES"
    run git clone --depth=1 "$REPO_URL" "$DOTFILES"
  fi
fi
say "Dotfiles folder: $DOTFILES"

# The loaders hold this path; inside your home it is written as $HOME/...
# so the same files work for another user name.
if [[ $DOTFILES == "$HOME"/* ]]; then
  dotfiles_in_loader="\$HOME/${DOTFILES#"$HOME"/}"
else
  dotfiles_in_loader=$DOTFILES
fi

is_windows() { [[ -n ${MSYSTEM:-} || ${OSTYPE:-} == msys* || ${OSTYPE:-} == cygwin* ]]; }

# ──────────────────────────────
# Backups
# ──────────────────────────────
backup_dir="$BACKUP_ROOT/$(date +%Y%m%d-%H%M%S)"

# Copies a file into this run's backup folder before it is replaced. A file
# that is already our loader is not backed up again.
backup() {
  local file=$1
  [[ -e $file ]] || return 0
  if grep -q 'amr-dotfiles loader' "$file" 2>/dev/null; then return 0; fi
  step "Backing up $file"
  run mkdir -p "$backup_dir"
  run cp -p "$file" "$backup_dir/"
}

# Writes a loader: the repo's file with the dotfiles path and options filled in
install_loader() {
  local source=$1 target=$2 start_zsh=${3:-}
  backup "$target"
  step "Writing $target"
  [[ $dry_run == 1 ]] && { say "  [dry run] write $target from ${source#"$DOTFILES"/}"; return; }
  local text
  text=$(<"$source")
  text=${text//'$HOME/.config/amr-dotfiles'/$dotfiles_in_loader}
  if [[ -n $start_zsh ]]; then
    text=${text//': "${AMR_START_ZSH:=1}"'/": \"\${AMR_START_ZSH:=$start_zsh}\""}
  fi
  printf '%s\n' "$text" > "$target"
}

# ──────────────────────────────
# Restore
# ──────────────────────────────
if [[ $mode == restore ]]; then
  # The newest folder with shell files in it. install.ps1 (run by --all right
  # after this script) keeps the PowerShell profile in a folder of its own,
  # which holds no shell files and must be skipped. Folder names sort by date.
  latest=
  for dir in "$BACKUP_ROOT"/*/; do
    for file in "$dir".[!.]* "$dir"*; do
      if [[ -f $file ]]; then latest=$dir; break; fi
    done
  done
  if [[ -z $latest ]]; then
    warn "No backup of shell files found in $BACKUP_ROOT"
    exit 1
  fi
  step "Restoring from $latest"
  for file in "$latest".[!.]* "$latest"*; do
    [[ -f $file ]] || continue
    run cp -p "$file" "$HOME/$(basename "$file")"
    say "  restored ~/$(basename "$file")"
  done
  if is_windows && [[ -n ${LOCALAPPDATA:-} ]]; then
    fragments="$(cygpath -u "$LOCALAPPDATA" 2>/dev/null || echo "$LOCALAPPDATA")/Microsoft/Windows Terminal/Fragments/amr-dotfiles"
    [[ -d $fragments ]] && { step "Removing the Windows Terminal scheme"; run rm -rf "$fragments"; }
  fi
  say "Done. Open a new tab."
  exit 0
fi

# ──────────────────────────────
# Checks: what is missing is reported, not installed behind your back
# ──────────────────────────────
missing=()
command -v git >/dev/null 2>&1 || missing+=("git")
command -v starship >/dev/null 2>&1 || missing+=("starship  (https://starship.rs: scoop install starship, brew install starship)")
if [[ $mode != bash ]]; then
  command -v zsh >/dev/null 2>&1 || missing+=("zsh  (Git Bash on Windows: see docs/zsh-on-windows.md)")
fi
for tool in fzf zoxide eza fastfetch; do
  command -v "$tool" >/dev/null 2>&1 || missing+=("$tool  (optional)")
done

# ──────────────────────────────
# zsh
# ──────────────────────────────
if [[ $mode == zsh || $mode == all ]]; then
  if [[ ! -d $HOME/.oh-my-zsh ]]; then
    step "Cloning Oh My Zsh from $OMZ_URL (its own installer would replace ~/.zshrc)"
    run git clone --depth=1 "$OMZ_URL" "$HOME/.oh-my-zsh"
  fi
  p10k_dir="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"
  if [[ ! -d $p10k_dir ]]; then
    step "Cloning Powerlevel10k from $P10K_URL (the zsh prompt)"
    run git clone --depth=1 "$P10K_URL" "$p10k_dir"
  fi
  install_loader "$DOTFILES/zsh/zshrc.loader" "$HOME/.zshrc"
  # Debian and Ubuntu's /etc/zsh/zshrc runs compinit before ~/.zshrc, and Oh My
  # Zsh runs it again: completion was set up twice per tab. That first run also
  # checks folder permissions, and with a folder other users can write to, it
  # asks a question; with no terminal (scripts, CI) zsh stops it with an error.
  # This line in ~/.zshenv is Ubuntu's own switch to skip it (other systems
  # ignore it).
  if ! grep -qs '^skip_global_compinit=1' "$HOME/.zshenv"; then
    backup "$HOME/.zshenv"
    step "Adding skip_global_compinit=1 to ~/.zshenv (completion is set up once, by Oh My Zsh)"
    if [[ $dry_run == 1 ]]; then
      say "  [dry run] add one line to ~/.zshenv"
    else
      if [[ -s $HOME/.zshenv ]]; then printf '\n' >> "$HOME/.zshenv"; fi
      printf '%s\n' "# amr-dotfiles: Oh My Zsh sets up completion; skip the copy in /etc/zsh/zshrc" \
        "skip_global_compinit=1" >> "$HOME/.zshenv"
    fi
  fi
  # The startup cache is rebuilt from the new files on the next tab
  run rm -f "$HOME"/.cache/zsh/*.zsh
fi

# ──────────────────────────────
# bash (in --zsh mode it hands over to zsh in Git Bash)
# ──────────────────────────────
if [[ $mode == bash ]]; then start_zsh=0; else start_zsh=1; fi
install_loader "$DOTFILES/bash/bashrc.loader" "$HOME/.bashrc" "$start_zsh"
if [[ ! -e $HOME/.bash_profile ]]; then
  step "Writing ~/.bash_profile"
  run cp "$DOTFILES/bash/bash_profile" "$HOME/.bash_profile"
fi
run rm -f "$HOME"/.cache/bash/*.bash

# ──────────────────────────────
# Windows Terminal color scheme (a fragment: settings.json is not touched)
# ──────────────────────────────
if is_windows && [[ -n ${LOCALAPPDATA:-} ]]; then
  fragments="$(cygpath -u "$LOCALAPPDATA" 2>/dev/null || echo "$LOCALAPPDATA")/Microsoft/Windows Terminal/Fragments/amr-dotfiles"
  step "Adding the Windows Terminal scheme \"Amr Rich Github\""
  run mkdir -p "$fragments"
  run cp "$DOTFILES/windows-terminal/amr-rich-github.json" "$fragments/"
fi

# ──────────────────────────────
# PowerShell (--all)
# ──────────────────────────────
if [[ $mode == all ]]; then
  if command -v pwsh >/dev/null 2>&1; then
    step "PowerShell: running install.ps1"
    ps_args=(-NoProfile -ExecutionPolicy Bypass -File "$DOTFILES/install.ps1")
    [[ $dry_run == 1 ]] && ps_args+=(-DryRun)
    pwsh "${ps_args[@]}"
  else
    warn "pwsh not found: PowerShell skipped"
  fi
fi

# ──────────────────────────────
# Done
# ──────────────────────────────
say ""
if ((${#missing[@]})); then
  warn "Not installed yet (the setup works without the optional ones):"
  for item in "${missing[@]}"; do say "    - $item"; done
fi
[[ $dry_run == 1 ]] && say "Dry run: nothing was changed." && exit 0
[[ -d $backup_dir ]] && say "Your old files are in $backup_dir (undo: ./install.sh --restore)"
say "Done. Open a new terminal tab."
say "Personal settings go in ~/.zshrc.local or ~/.bashrc.local (examples in $DOTFILES/zsh/zshrc.local.example)."
if is_windows; then
  say "Windows Terminal: Settings > Defaults > Appearance > Color scheme > Amr Rich Github, font MesloLGS NF."
fi

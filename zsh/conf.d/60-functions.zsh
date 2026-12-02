# === Functions ===
# fzf pickers (fzc, fzn, fzd, fzp, fif) and small helpers (mkcd, extract, ff, google).

# File search
# Interactive file search and edit with preview
# Remove previous aliases before defining functions.
unalias fzc fzn fzag fzd 2>/dev/null

# Select a file and open it in the requested editor.
_amr_fzf_edit() {
  local editor="$1"
  local selected
  local -a preview_opts

  if ! command -v "$editor" >/dev/null 2>&1; then
    print -u2 -r -- "Editor not found: $editor"
    return 127
  fi

  if command -v bat >/dev/null 2>&1; then
    preview_opts=(
      --preview 'bat --color=always --style=numbers --line-range=:500 -- {}'
    )
  fi

  IFS= read -r -d '' selected < <(
    command find . -type d \( -name .git -o -name node_modules \) -prune \
      -o -type f -print0 |
      command fzf --read0 --print0 --no-multi \
        --height=70% --reverse --border "${preview_opts[@]}"
  ) || return 0

  command "$editor" -- "$selected"
}

fzc() {
  _amr_fzf_edit code
}

fzn() {
  _amr_fzf_edit nvim
}

fzag() {
  _amr_fzf_edit antigravity
}

# Select a directory without changing it when selection is cancelled.
fzd() {
  local selected

  IFS= read -r -d '' selected < <(
    command find . -type d \( -name .git -o -name node_modules \) -prune \
      -o -type d -print0 |
      command fzf --read0 --print0 --no-multi \
        --height=70% --reverse --border
  ) || return 0

  builtin cd -- "$selected"
}
# Find Files
fzp() {
  fzf --query="$1" --preview="bat --color=always --style=numbers --line-range=:500 {}"
}
# Find In Files
fif() {
  if (( $# != 1 )) || [[ -z "$1" ]]; then
    print -u2 -r -- 'Usage: fif "search text"'
    return 1
  fi

  local query="$1"
  local selected tool
  local -a preview_opts

  for tool in rg fzf nvim; do
    if ! command -v "$tool" >/dev/null 2>&1; then
      print -u2 -r -- "Required tool not found: $tool"
      return 127
    fi
  done

  if command -v bat >/dev/null 2>&1; then
    preview_opts=(
      --preview 'bat --color=always --style=numbers --line-range=:500 -- {}'
    )
  fi

  IFS= read -r -d '' selected < <(
    command rg --files-with-matches --null \
      --fixed-strings --smart-case \
      --glob '!node_modules/**' \
      -- "$query" . |
      command fzf --read0 --print0 --no-multi \
        --height=70% --reverse --border \
        --header 'Select a matching file; Esc to cancel' \
        "${preview_opts[@]}"
  ) || return 0

  command nvim -- "$selected"
}

# === Function for quickly editing config files ===
zconfig() {
    case "$1" in
        zsh)      ${EDITOR:-code} $AMR_DOTFILES ;;                # the whole setup
        local)    ${EDITOR:-code} ~/.zshrc.local ;;                # your own additions
        starship) ${EDITOR:-code} ${STARSHIP_CONFIG:-$AMR_DOTFILES/starship/starship.toml} ;;
        colors)   ${EDITOR:-code} $AMR_DOTFILES/themes/palette.json ;;
        git)      ${EDITOR:-code} ~/.gitconfig ;;
        *)        echo "Usage: zconfig [zsh|local|starship|colors|git]" ;;
    esac
}

# Function to create directories and cd into them in one command
mkcd() {
    mkdir -p "$1" && cd "$1"
}

# Function to extract various archive formats
extract() {
    if [ -f "$1" ]; then
        case "$1" in
            *.tar.bz2)   tar xjf "$1"     ;;
            *.tar.gz)    tar xzf "$1"     ;;
            *.bz2)       bunzip2 "$1"     ;;
            *.rar)       unrar e "$1"     ;;
            *.gz)        gunzip "$1"      ;;
            *.tar)       tar xf "$1"      ;;
            *.tbz2)      tar xjf "$1"     ;;
            *.tgz)       tar xzf "$1"     ;;
            *.zip)       unzip "$1"       ;;
            *.Z)         uncompress "$1"  ;;
            *.7z)        7z x "$1"        ;;
            *)          echo "'$1' cannot be extracted" ;;
        esac
    else
        echo "'$1' is not a valid file"
    fi
}

# Function to search for a file using find
ff() { find . -type f -iname "*$1*"; }

# Function to search for a directory using find
fd() { find . -type d -iname "*$1*"; }

# Function to launch Google search from browser.
google() {
    if [ -z "$1" ]; then
        echo "Please provide a search query"
        echo "Usage: google <query>"
    else
        case "$(uname)" in
            "Darwin") open "https://www.google.com/search?q=$1" ;;
            "Linux") xdg-open "https://www.google.com/search?q=$1" ;;
            "MINGW"*|"MSYS"*) start "https://www.google.com/search?q=$1" ;;
            *) echo "Unsupported operating system" ;;
        esac
    fi
}

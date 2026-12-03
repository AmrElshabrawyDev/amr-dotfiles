# === Aliases shared by zsh and bash ===
# Sourced by zsh/conf.d/50-aliases.zsh and bash/bashrc. Only syntax both shells
# read the same way. Git aliases: Oh My Zsh's git plugin in zsh, and
# shell/git-aliases.sh in bash, with the same names and meanings.
# PowerShell has the same names in powershell/profile.ps1.

# Listing with icons (eza); the plain ls stays when eza is not installed.
# `command -v` is built into both shells, so this starts no program.
if command -v eza >/dev/null 2>&1; then
  export EZA_CONFIG_DIR="$HOME/.config/eza"
  alias ls='eza --icons --group-directories-first'    # directories first
  alias ll='eza -alh --icons --git'                   # details with git status
  alias la='eza -a --icons --tree'                    # everything, as a tree
  alias l='eza -1 --icons'                            # one per line
  alias lsd='eza -d */'                               # directories only
  alias lt='eza --tree --icons'                       # tree view
  alias lf='eza --only-files --icons'                 # files only
  alias lr='eza -R --icons'                           # recursive
  alias lm='eza -l --sort=modified --icons'           # newest last
  alias lz='eza -l --sort=size --icons'               # biggest last
fi

# Git: short status in every shell
alias gs='git status -sb'

# Front-end: npm and pnpm (pnpm installs its own short command, pn)
alias ni='npm install'
alias nig='npm install -g'
alias ns='npm start'
alias nlg='npm list -g --depth=0'
alias nrc='npm run'
alias nrd='npm run dev'
alias nrb='npm run build'
alias nrt='npm run test'
alias nrl='npm run lint'
alias pni='pnpm install'
alias pnd='pnpm dev'
alias pnb='pnpm build'
alias pnt='pnpm test'
alias pnl='pnpm lint'
alias serve='pnpm dlx serve'                    # quick static server
alias eslf='eslint --fix'
alias prf='prettier --write'
alias cnext='pnpm create next-app@latest'
alias cvite='pnpm create vite@latest'

# Editor
alias c='code'

# Navigation
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias prev='cd -'
alias home='cd ~'

# System
alias cls='clear'
alias h='history'
alias df='df -h'
alias du='du -h'

# Safety. rm deletes for good (no Recycle Bin), so -I asks once, and only for
# a big delete: more than 3 files, or a folder (-r). Type y to go on; Enter
# alone means no. One to three files go without a question.
alias rm='rm -I'
# cp and mv ask only before overwriting a file that exists (y to go on)
alias cp='cp -i'
alias mv='mv -i'

# Check the whole setup and see what to fix
alias amr-doctor='bash "$AMR_DOTFILES/bin/amr-doctor"'
# Measure how fast zsh opens and draws the prompt (Powerlevel10k vs starship)
alias amr-bench='bash "$AMR_DOTFILES/bin/amr-bench"'

# System info next to the OS logo, in this setup's colors (fastfetch/*.jsonc).
# Only when you type it: it never runs on its own, so new tabs stay fast. On
# Windows (Git Bash) it draws the classic Windows flag in the prompt's colors.
# `command fastfetch` runs it with your own config instead.
case "${MSYSTEM:+windows}$OSTYPE" in
  windows* | msys* | cygwin*) alias fastfetch='fastfetch --config "$AMR_DOTFILES/fastfetch/windows.jsonc"' ;;
  *) alias fastfetch='fastfetch --config "$AMR_DOTFILES/fastfetch/config.jsonc"' ;;
esac

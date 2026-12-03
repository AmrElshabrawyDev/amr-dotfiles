<div align="center">
  <img src="docs/screenshots/cover.png" alt="amr-dotfiles: the same prompt in zsh, bash and PowerShell, with fastfetch, in Windows Terminal" width="100%">

  <h1>amr-dotfiles</h1>

  <p>One prompt and one color palette for zsh, bash and PowerShell, tuned to open a new terminal tab on Windows in 0.6 seconds.</p>

  <p>
    <a href="https://github.com/AmrElshabrawyDev/amr-dotfiles/actions/workflows/test.yml"><img src="https://github.com/AmrElshabrawyDev/amr-dotfiles/actions/workflows/test.yml/badge.svg?branch=main" alt="Tests on Ubuntu and Windows"></a>
  </p>

  <p>
    <a href="https://github.com/AmrElshabrawyDev/rich-black-theme"><strong>The VS Code theme</strong></a> ·
    <a href="docs/speed.md">How it got 5× faster</a> ·
    <a href="#getting-started">Install it</a>
  </p>
</div>

## Overview

**The problem:** a new zsh tab in Git Bash took **3.09 seconds** to open. AI
agents in VS Code kept waiting on commands that had already finished. And zsh
and PowerShell each had their own look.

**The solution:** a small, tested setup. Tool scripts are cached so a new tab
starts no programs. The editor's shell integration loads into zsh. One palette
file feeds three of the most popular prompt engines, built to look the same:
Powerlevel10k in zsh, starship in bash and oh-my-posh in PowerShell.

**The result**, measured on Windows with `amr-bench` (median of 7):

|                           | Powerlevel10k (now) | starship (before) |
| ------------------------- | ------------------- | ----------------- |
| New tab: the prompt shows | **74 ms**           | 599 ms            |
| Each Enter in a git repo  | **151 ms**          | 594 ms            |

That is about 8× sooner on a new tab and 4× faster on each Enter. zsh itself
loads in 0.67 s (it took 3.09 s at the start), and a cached start runs **0
programs**. The prompts were rendered and compared color by color. See
[docs/speed.md](docs/speed.md).

## Features

- **Same colors everywhere, three engines**: Powerlevel10k (zsh), starship (bash) and oh-my-posh (PowerShell) show the same segments and colors, from one palette file.
- **Git at a glance**: in zsh and PowerShell the git segment changes color with the repo: changes, ahead, behind, or both.
- **Know which shell you are in**: the prompt shows `zsh`, `bash` or `pwsh` next to your user name.
- **Red or green at a glance**: the arrows between segments turn red when the last command failed.
- **Fast on Windows**: cached init scripts; no `git version`, `dircolors` or extra starship runs on every tab.
- **Works with AI agents in VS Code, Cursor and Antigravity**: zsh loads the editor's shell integration, so agents see when a command ends.
- **Same shortcuts in every shell**: `gst`, `gco`, `gp`, `ni`, `pnd`... mean the same in zsh, bash and PowerShell, and with eza installed, `ls` lists files with icons the same way in all three.
- **Safe to try**: the installer backs up every file it replaces, has `--dry-run`, and `--restore` puts everything back.
- **`amr-doctor`**: one command checks the whole setup and says what to fix.
- **System info in the same colors**: `fastfetch` shows your OS logo, CPU, GPU, memory and disk in the palette's colors; on Windows, the classic Windows flag in the prompt's four colors. It runs only when you type it, and shows no computer name or IP address, so a screenshot is safe to share.
- **Readable colors**: contrast checked by tests (text 4.5:1, status arrows 3:1).

## Tech stack

| Area            | Tools                                                                                                                                                               |
| --------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Shells          | zsh 5.9 + Oh My Zsh, bash 5, PowerShell 7                                                                                                                           |
| Prompts         | Powerlevel10k (zsh), starship (bash, and zsh if you choose it), oh-my-posh (PowerShell)                                                                             |
| Terminal        | Windows Terminal (color scheme as a fragment), Git Bash on Windows                                                                                                  |
| Helpers         | fzf, zoxide, eza, fastfetch (all optional)                                                                                                                          |
| Build and tests | TypeScript (`strict`, run directly by Node.js), ESLint (type-aware), Prettier, Vitest, pnpm, bash and PowerShell test scripts, GitHub Actions on Ubuntu and Windows |

## Getting started

### Requirements

- Git
- To change the colors or run the theme tests: Node.js 22.18 or newer (it runs TypeScript files as they are) and pnpm
- A [Nerd Font](https://www.nerdfonts.com/), for example **MesloLGS NF**, set as your terminal font
- For zsh: zsh itself (on Windows: [zsh in Git Bash](docs/zsh-on-windows.md)). The installer clones Oh My Zsh and [Powerlevel10k](https://github.com/romkatv/powerlevel10k)
- For bash: [starship](https://starship.rs)
- For PowerShell 7: [oh-my-posh](https://ohmyposh.dev)
- Optional: fzf, zoxide, eza, [fastfetch](https://github.com/fastfetch-cli/fastfetch) (`scoop install fastfetch`), and the PowerShell modules PSFzf and Terminal-Icons

### Setup

```bash
git clone https://github.com/AmrElshabrawyDev/amr-dotfiles.git ~/.config/amr-dotfiles
```

```bash
cd ~/.config/amr-dotfiles
```

Preview what will change, then install:

```bash
./install.sh --zsh --dry-run
```

```bash
./install.sh --zsh
```

| Option      | What you get                                        |
| ----------- | --------------------------------------------------- |
| `--zsh`     | zsh + Oh My Zsh + Powerlevel10k; Git Bash opens zsh |
| `--bash`    | bash only, with the same prompt and aliases         |
| `--all`     | `--zsh`, plus PowerShell when `pwsh` is installed   |
| `--restore` | puts back your files from the last backup           |

PowerShell 7 on its own:

```powershell
.\install.ps1 -DryRun
```

```powershell
.\install.ps1
```

Then in Windows Terminal: **Settings → Defaults → Appearance → Color scheme →
Amr Rich Github**, font **MesloLGS NF**.

#### One-line install

> **Read a script before you run it.** These download and run the installer
> straight from GitHub. Read it first:
> [install.sh](install.sh), [install.ps1](install.ps1).

```bash
curl -fsSL https://raw.githubusercontent.com/AmrElshabrawyDev/amr-dotfiles/main/install.sh | bash -s -- --zsh
```

```powershell
irm https://raw.githubusercontent.com/AmrElshabrawyDev/amr-dotfiles/main/install.ps1 | iex
```

### Environment variables

| Name              | Used for                                                                                                  | Required |
| ----------------- | --------------------------------------------------------------------------------------------------------- | -------- |
| `AMR_DOTFILES`    | Where the repo is (the installer writes it into the loaders)                                              | No       |
| `AMR_START_ZSH`   | `0` keeps a Git Bash tab in bash: `AMR_START_ZSH=0 bash`                                                  | No       |
| `AMR_ZSH_PROMPT`  | `starship` makes zsh use starship instead of Powerlevel10k (set it in `~/.zshenv`)                        | No       |
| `AMR_GITSTATUS`   | `off` stops Powerlevel10k's gitstatus helper; git's own commands are used, slower (set it in `~/.zshenv`) | No       |
| `STARSHIP_CONFIG` | Set it to use your own starship config instead of the repo's                                              | No       |

### Your own settings

The installer never edits these, and git ignores them:

| Shell      | File                                   | Example                                                                      |
| ---------- | -------------------------------------- | ---------------------------------------------------------------------------- |
| zsh        | `~/.zshrc.local`                       | [zsh/zshrc.local.example](zsh/zshrc.local.example)                           |
| bash       | `~/.bashrc.local`                      |                                                                              |
| PowerShell | `profile.local.ps1` next to `$PROFILE` | [powershell/profile.local.example.ps1](powershell/profile.local.example.ps1) |

## Scripts

| Command                                                   | What it does                                                                                                                                     |
| --------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| `amr-doctor`                                              | Checks the setup: files, tools, line endings, icons, start time                                                                                  |
| `amr-bench`                                               | Measures, inside a git folder: how soon the prompt shows in a new tab, when zsh has fully loaded, and each Enter, for Powerlevel10k and starship |
| `fastfetch`                                               | System info next to the OS logo, in the palette's colors. `command fastfetch` (zsh, bash) or `fastfetch.exe` (PowerShell) uses your own config   |
| `zconfig zsh\|local\|starship\|colors\|git`               | Opens a config file in your editor                                                                                                               |
| `zsh-cache-clear` / `bash-cache-clear` / `Clear-AmrCache` | Rebuilds the startup cache on the next tab                                                                                                       |
| `zsh-restore`                                             | Puts zsh back into Git after `scoop update git`                                                                                                  |
| `pnpm build`                                              | Writes the palette into the Powerlevel10k, starship, oh-my-posh, Windows Terminal and fastfetch files                                            |
| `pnpm lint`                                               | ESLint, with type-aware rules                                                                                                                    |
| `pnpm format`                                             | Prettier, writes the files                                                                                                                       |
| `pnpm typecheck`                                          | Checks the TypeScript (`tsc --noEmit`)                                                                                                           |
| `pnpm test`                                               | Vitest: contrast, and the theme files match the palette                                                                                          |
| `pnpm check`                                              | lint + format check + typecheck + build check + tests: run before every commit                                                                   |
| `bash tests/install.test.sh`                              | Installs into a throwaway home and checks everything                                                                                             |
| `pwsh -File tests/powershell/Test-Profile.ps1`            | Checks the PowerShell profile in throwaway shells                                                                                                |

### Shortcuts in every shell

| Shortcut        | Runs                     |     | Shortcut | Runs                              |
| --------------- | ------------------------ | --- | -------- | --------------------------------- |
| `gst`           | `git status`             |     | `ni`     | `npm install`                     |
| `gs`            | `git status -sb`         |     | `nrd`    | `npm run dev`                     |
| `ga`            | `git add`                |     | `pni`    | `pnpm install`                    |
| `gc`            | `git commit`             |     | `pnd`    | `pnpm dev`                        |
| `gco`           | `git checkout`           |     | `..`     | `cd ..`                           |
| `gp` / `gl`     | `git push` / `git pull`  |     | `z name` | jump to a folder you use (zoxide) |
| `gsta` / `gstp` | `git stash push` / `pop` |     | `c`      | `code`                            |

## Project structure

```text
zsh/zshrc.loader       # installed as ~/.zshrc: reads zsh/zshrc from the repo
zsh/zshrc              # the zsh setup
zsh/p10k.zsh           # the Powerlevel10k prompt
zsh/conf.d/            # 0*.zsh before Oh My Zsh (caches), [1-9]*.zsh after
bash/                  # bashrc (setup), bashrc.loader (~/.bashrc), bash_profile
shell/                 # aliases shared by zsh and bash
powershell/            # profile.ps1, the $PROFILE loader, a local example
starship/starship.toml # the prompt for bash (and zsh, if you choose it)
oh-my-posh/            # the prompt for PowerShell
themes/palette.json    # every color, in one place
windows-terminal/      # the color scheme fragment (generated)
fastfetch/              # system info: config.jsonc, and windows.jsonc with the Windows flag (generated)
scripts/               # build-themes.ts, contrast.ts
bin/amr-doctor         # the setup check
tests/                 # theme, installer and PowerShell tests
docs/                  # zsh on Windows, speed, screenshots
```

## Testing

- **Themes** (Vitest, 53 tests): the generated files match `palette.json`, no color is set outside the palette, all prompt and fastfetch text reads at 4.5:1 or more, the status arrows reach 3:1 against the terminal, fastfetch shows no computer name, IP address or Wi-Fi, and its Windows config differs only in the logo.
- **Git segment** (`tests/p10k.test.zsh`, 13 checks): the Powerlevel10k git color and text for each repo state, in oh-my-posh's order.
- **Installer** (37 checks): dry run changes nothing, backups keep your old files, zsh starts without errors with either prompt (also on Ubuntu, which sets up completion a second time unless `~/.zshenv` says `skip_global_compinit=1`; the installer adds that line), bash too, a cached zsh start runs no programs, `fastfetch` reads the repo config (the Windows one in Git Bash), `amr-` and Tab lists only commands, zsh in a VS Code terminal loads the editor's shell integration (from a folder with spaces in its name), and restore brings everything back.
- **PowerShell**: the profile loads without errors, the shortcuts beat PowerShell's own `gc`, `gl`, `gp` and `ni` aliases, `gc "message"` makes one commit, `fastfetch` reads the repo config, `ls` uses eza when it is installed, and the startup time is measured.
- Each check was proved able to fail by breaking the code on purpose first.

```bash
pnpm check
```

```bash
zsh tests/p10k.test.zsh
```

```bash
bash tests/install.test.sh
```

## Key decisions

- **Loaders, not symlinks:** `~/.zshrc` is a small file that reads the repo. Symlinks need admin rights or Developer Mode on Windows; a loader works everywhere, and `git pull` updates you.
- **Powerlevel10k in zsh:** it draws the prompt inside zsh and gets the git status from a helper that keeps running, so pressing Enter usually starts no program (the Node.js version is read once and kept until `node` changes). starship took about 473 ms per prompt in a git folder on Windows (measured), most of it waiting on git. It also colors the git segment by state, which starship cannot.
- **starship stays one line away:** Powerlevel10k's README says the project now has [very limited support](https://github.com/romkatv/powerlevel10k). If a zsh update ever breaks it, `export AMR_ZSH_PROMPT=starship` in `~/.zshenv` switches back. bash always uses starship.
- **oh-my-posh in PowerShell:** the original theme. The other two were built from it and compared with it cell by cell.
- **A Windows Terminal fragment:** the color scheme goes in its own file, which Windows Terminal reads by itself, so `settings.json` is never edited.
- **Report, don't install:** the installers list missing tools with the command to get them, instead of installing programs behind your back.

### Known differences between the prompts

- starship (bash) cannot change the git segment's color with the repo's state, so it shows `⇡` `⇣` counts instead. Powerlevel10k and oh-my-posh do change it.
- oh-my-posh and Powerlevel10k show a 🔒 on the second line when you run as root or administrator; starship has no matching segment.
- Without gitstatus (`AMR_GITSTATUS=off`), Powerlevel10k uses git's own commands: the colors stay right, the text is shorter.

### VS Code, Cursor and Antigravity

These editors lower the contrast of colors they find too faint, which changes
the prompt's colors. To see them as designed, set
[`terminal.integrated.minimumContrastRatio`](https://code.visualstudio.com/docs/terminal/appearance#_minimum-contrast-ratio)
to `1` in your settings.

### Security note on gitstatus

The first time zsh opens in a git folder, Powerlevel10k downloads its
`gitstatusd` helper from GitHub. Its installer turns off the TLS certificate
check (`curl -k`), then checks the file against a SHA-256 hash written in the
Powerlevel10k code you cloned. To skip the download, set `AMR_GITSTATUS=off`.

## Roadmap

- [ ] Screenshots of all three shells for the cover
- [ ] Publish the VS Code theme to Open VSX, for Cursor and Antigravity
- [ ] `amr-doctor` for PowerShell

## Credits

[Oh My Zsh](https://ohmyz.sh), [Powerlevel10k](https://github.com/romkatv/powerlevel10k), [starship](https://starship.rs),
[oh-my-posh](https://ohmyposh.dev), [fzf](https://github.com/junegunn/fzf),
[zoxide](https://github.com/ajeetdsouza/zoxide), [eza](https://github.com/eza-community/eza) and [fastfetch](https://github.com/fastfetch-cli/fastfetch).
For an eza color theme, see [eza-themes](https://github.com/eza-community/eza-themes)
and put the file in `~/.config/eza/theme.yml`.

## License

MIT © 2026 Amr Elshabrawy

---

<div align="center">
  <a href="https://amrelshabrawydev.github.io">
    <img src="https://amrelshabrawydev.github.io/logo-512.png" alt="Amr Elshabrawy logo" width="72" height="72">
  </a>

  <p><strong>Amr Elshabrawy</strong> · Front-End Developer · React, Next.js &amp; TypeScript</p>

  <p>
    <a href="https://amrelshabrawydev.github.io"><img src="https://img.shields.io/badge/Website-003543?style=for-the-badge&amp;logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCI%2BPGcgZmlsbD0ibm9uZSIgc3Ryb2tlPSIjRDJGRjVFIiBzdHJva2Utd2lkdGg9IjIiPjxjaXJjbGUgY3g9IjEyIiBjeT0iMTIiIHI9IjkuNSIvPjxlbGxpcHNlIGN4PSIxMiIgY3k9IjEyIiByeD0iNCIgcnk9IjkuNSIvPjxwYXRoIGQ9Ik0yLjUgMTJoMTlNNCA3aDE2TTQgMTdoMTYiLz48L2c%2BPC9zdmc%2B" alt="Website"></a>
    <a href="https://www.linkedin.com/in/amr-elshabrawy-dev"><img src="https://img.shields.io/badge/LinkedIn-003543?style=for-the-badge&amp;logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCI%2BPGcgZmlsbD0iIzAwODdEOCI%2BPGNpcmNsZSBjeD0iNSIgY3k9IjUiIHI9IjIuNCIvPjxyZWN0IHg9IjMiIHk9IjkiIHdpZHRoPSI0IiBoZWlnaHQ9IjEyIi8%2BPHBhdGggZD0iTTkgOWgzLjh2MS43QzEzLjUgOS42IDE1IDkgMTYuNSA5IDE5LjYgOSAyMSAxMSAyMSAxNC4zVjIxaC00di02LjJjMC0xLjYtLjYtMi41LTEuOS0yLjUtMS40IDAtMi4xIDEtMi4xIDIuNVYyMUg5eiIvPjwvZz48L3N2Zz4%3D" alt="LinkedIn"></a>
    <a href="https://github.com/AmrElshabrawyDev"><img src="https://img.shields.io/badge/GitHub-003543?style=for-the-badge&amp;logo=github&amp;logoColor=FFFFFF" alt="GitHub"></a>
    <a href="https://mostaql.com/u/Amr_Elshabrawy"><img src="https://img.shields.io/badge/Mostaql-003543?style=for-the-badge&amp;logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCI%2BPGcgZmlsbD0iIzIwQjJBQSI%2BPHBhdGggZD0iTTkgM2g2YTIgMiAwIDAgMSAyIDJ2MmgtMlY1SDl2Mkg3VjVhMiAyIDAgMCAxIDItMnoiLz48cmVjdCB4PSIyIiB5PSI3IiB3aWR0aD0iMjAiIGhlaWdodD0iMTMiIHJ4PSIyIi8%2BPC9nPjwvc3ZnPg%3D%3D" alt="Mostaql"></a>
    <a href="https://khamsat.com/user/amrelshabrawydev"><img src="https://img.shields.io/badge/Khamsat-003543?style=for-the-badge&amp;logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCAyNCAyNCI%2BPGcgZmlsbD0iI0ZGQTA3QSI%2BPHBhdGggZD0iTTkgM2g2YTIgMiAwIDAgMSAyIDJ2MmgtMlY1SDl2Mkg3VjVhMiAyIDAgMCAxIDItMnoiLz48cmVjdCB4PSIyIiB5PSI3IiB3aWR0aD0iMjAiIGhlaWdodD0iMTMiIHJ4PSIyIi8%2BPC9nPjwvc3ZnPg%3D%3D" alt="Khamsat"></a>
    <a href="https://wa.me/201202546653"><img src="https://img.shields.io/badge/WhatsApp-003543?style=for-the-badge&amp;logo=whatsapp&amp;logoColor=33DD2D" alt="WhatsApp"></a>
    <a href="mailto:amrelshabrawy.dev@gmail.com"><img src="https://img.shields.io/badge/Email-003543?style=for-the-badge&amp;logo=gmail&amp;logoColor=F1184C" alt="Email"></a>
  </p>

  <p>Need a fast, SEO-ready website or web app in Arabic &amp; English? <a href="https://amrelshabrawydev.github.io/contact">Let's talk</a>.</p>
</div>

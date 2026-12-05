# Speed: from 3.09 s to 0.60 s

Opening a zsh tab in Git Bash took **3.09 seconds** on average. It now takes
**0.60 to 0.64 seconds**, about 5 times faster, with every alias, plugin and
key binding still working. Measured with `time zsh -i -c exit` on the same
Windows laptop, after each step:

| Step                                                            | New tab     |
| --------------------------------------------------------------- | ----------- |
| Start                                                           | 3.09 s      |
| Cache the scripts of starship, zoxide and fzf; skip `compaudit` | 1.30 s      |
| Update Oh My Zsh (it now caches its own `ls` and `diff` checks) | 0.85 s      |
| Stop running `git version` and `dircolors` on every tab         | 0.60–0.64 s |

## Why Windows is slow here

On Linux, starting a small program takes a millisecond or two. In Git Bash,
MSYS2 has to emulate `fork()` on Windows, and each program costs tens to
hundreds of milliseconds. Oh My Zsh and the usual tool setup start several
programs on every tab, only to print the same text each time:

```zsh
eval "$(starship init zsh)"   # starts starship
eval "$(zoxide init zsh)"     # starts zoxide
source <(fzf --zsh)           # starts fzf
```

## What the repo does

- **Cached init scripts** (`zsh/conf.d/00-cache.zsh`): each tool's script is
  saved once in `~/.cache/zsh` and read from the file afterwards. It is made
  again when Scoop updates the tool. `zsh-cache-clear` clears it by hand.
- **No `git version` on every tab** (`05-fewer-programs.zsh`): Oh My Zsh's git
  plugin asks git for its version to pick aliases. A copy of the plugin with
  the version written in is kept in `$ZSH_CUSTOM`, which Oh My Zsh loads
  first. It is rebuilt when git or the plugin changes. Since December 2026
  Oh My Zsh's plugin caches the version itself (for a day), so with an
  up-to-date Oh My Zsh the copy is not needed and not made.
- **No `dircolors` on every tab**: its output is cached the same way.
- **Starship once per prompt**: the full init script (`--print-full-init`),
  so starship does not start a second time to fetch it. Starship's script
  also asked for a right-side prompt on every prompt (this layout has none)
  and for the `...` continuation text on every new tab; both lines are left
  out of the cached script, and the `...` is written in the shell itself. In
  bash, starship's command timer is left out too: it started `starship time`
  twice per command, and the prompt does not show durations.
- **Package manager icon without a program**: the shell checks lock files
  with file tests, which start nothing.

After all this, a cached zsh start launches **no programs** before the
prompt, and each prompt is exactly one `starship prompt` (checked with
`strace` on Linux; `tests/install.test.sh` checks the start on every change).
Before, each prompt started starship twice and each tab once more.

## Check your own numbers

```bash
amr-doctor
```

It times three zsh starts and shows the best. On Windows, anything under
about 0.7 s is in line with the numbers above.

## The zsh prompt: starship, then Powerlevel10k

Opening a tab was fast, but every prompt still cost time. Inside this repo on
Windows, `time (repeat 10 starship prompt >/dev/null)` took 4.729 s: about
**473 ms each time you press Enter**, at 7% CPU, so starship was mostly
waiting. `starship timings` showed where:

| Part            | Time            |
| --------------- | --------------- |
| `git_status`    | 214 ms          |
| `git_branch`    | 147 ms          |
| `nodejs`        | 63 ms           |
| everything else | under 1 ms each |

Powerlevel10k draws the prompt inside zsh, and its gitstatus helper keeps
running in the background with the repo's state ready, so the prompt does not
wait for git. It reads the Node.js version once and keeps it until `node`
changes. A cached zsh start with Powerlevel10k still starts **no programs**
(checked with `strace`; on Windows the gitstatus helper is started once per
tab, in the background).

`amr-bench`, run in this repo on Windows (median of 7):

|                        | Powerlevel10k | starship |
| ---------------------- | ------------- | -------- |
| prompt shown (new tab) | 74 ms         | 599 ms   |
| fully loaded           | 668 ms        | 599 ms   |
| each Enter             | 151 ms        | 594 ms   |

- **prompt shown**: with Powerlevel10k the instant prompt draws the last
  prompt right away. `amr-bench` estimates it as the total time minus the part
  of `~/.zshrc` that runs after the instant prompt.
- **fully loaded**: Powerlevel10k adds about 70 ms to loading zsh, but you
  see the prompt about 0.5 s before that.
- **each Enter**: building one prompt. Powerlevel10k does not wait for git;
  starship runs git each time.

It measures time only, not memory or CPU load.

Two programs Powerlevel10k would start on every tab are avoided: `who`, to
detect SSH (the prompt does not show it), and `locale -a`, which only runs
when the locale is not UTF-8 (`amr-doctor` warns about that).

## PowerShell

Measured with `tests/powershell/Test-Profile.ps1` (median of 5 new shells):

| Profile      | Load time |
| ------------ | --------- |
| Before       | 593 ms    |
| amr-dotfiles | 466 ms    |

The zoxide script is cached the same way as in zsh (161 ms → 116 ms). Most of
what is left is oh-my-posh: 376 ms in all, measured with
`tests/powershell/Measure-OhMyPosh.ps1` and split in two:

| Part                                          | Time   |
| --------------------------------------------- | ------ |
| Start `oh-my-posh` to print its one-line init | 115 ms |
| Run that line (oh-my-posh's own saved script) | 261 ms |

Only the first part could be cached, and the line holds a new session id
for each tab and a path that changes between oh-my-posh versions. Saving
115 ms was not worth breaking the prompt after an update, so it is not
cached.

## The prompt

`starship timings` lists how long each part of the prompt took. The slow
ones on Windows are version lookups (`node --version`, `python --version`),
which only run inside a project that uses them. `command_timeout = 500` in
`starship/starship.toml` skips any lookup slower than half a second rather
than waiting for it.

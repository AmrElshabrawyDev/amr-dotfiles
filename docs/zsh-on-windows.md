# zsh in Git Bash on Windows

Git for Windows ships bash, not zsh. Git Bash is built on MSYS2 though, and
MSYS2 has a zsh package, so you can copy zsh into Git's folder and have Git
Bash start it. No WSL and no virtual machine.

## 1. Find Git's folder

| How you installed Git          | Git's folder                           |
| ------------------------------ | -------------------------------------- |
| The installer from git-scm.com | `C:\Program Files\Git`                 |
| Scoop (`scoop install git`)    | `%USERPROFILE%\scoop\apps\git\current` |

## 2. Download zsh

Open the [MSYS2 zsh package page](https://packages.msys2.org/package/zsh?repo=msys&variant=x86_64)
and download the file, named like `zsh-5.9-5-x86_64.pkg.tar.zst`.

It is compressed with zstd. [PeaZip](https://peazip.github.io/) opens it.
Recent Windows 11 versions can extract `.tar.zst` files too.

## 3. Copy it into Git's folder

The archive has an `etc` and a `usr` folder. Copy both into Git's folder and
**merge** them with the folders already there. Writing to `C:\Program Files\Git`
needs administrator rights; Scoop's folder does not.

Check it in a new Git Bash tab:

```bash
zsh --version
```

## 4. Start zsh from Git Bash

`./install.sh --zsh` does this: its `~/.bashrc` hands over to zsh when a Git
Bash tab opens. For one plain bash session, run `AMR_START_ZSH=0 bash`.

## 5. Scoop users: keep a backup of zsh

`scoop update git` installs a fresh copy of Git, without zsh. Save zsh once in
an archive, so you can put it back with one command:

```bash
mkdir -p ~/zsh-backups
```

```bash
tar -czf ~/zsh-backups/zsh-5.9-$(date +%Y%m%d).tar.gz -C / etc/zsh usr/bin/zsh.exe usr/bin/zsh-5.9.exe usr/lib/zsh usr/share/zsh
```

After a `scoop update git`, Git Bash prints "zsh is missing". Run:

```bash
zsh-restore
```

It extracts the newest archive in `~/zsh-backups` into Git's folder.

## Why it is slow, and what this repo does about it

On Windows, starting a program from a shell costs far more than on Linux, and
Oh My Zsh starts several on every new tab. See [speed.md](speed.md) for what
was measured and changed.

## Credits

The method comes from community guides, for example
[Zsh on Windows via MSYS2](https://medium.com/@borekb/zsh-via-msys2-on-windows-3964a943b1ce)
and [ZSH on Windows (git bash)](https://wrrathy.github.io/bash/shell/git/zsh/windows/2024/12/11/zsh-on-windows-git-bash.html).

# configs

Personal development configuration sync: one repo, three platforms
(macOS / Linux / Windows), applied by per-platform setup scripts.

[English](README.md) | [中文](README.zh-CN.md)

## Layout

```text
common/           cross-platform configs
  .vimrc          vim config; plugins managed by vim-plug
  .vim/           colors, vim-plug autoload, undo/swap/backup dirs
  .nvimrc         neovim loader: reuses ~/.vimrc via runtimepath/packpath,
                  installed as ~/.config/nvim/init.vim
  .tmux.conf      tmux config; plugins managed by tpm; session
                  persistence via resurrect/continuum (.tmux/tmuxp were
                  evaluated and rejected: the framework conflicts with
                  the existing keybindings, tmuxp solves a non-problem
                  while resurrect already persists sessions)
  tmux/weather.sh  Open-Meteo weather with ipwho.is IP geolocation and emoji icons
  .starship.toml  shell prompt (dracula): HH:MM time leads, then
                  ssh/cwd/git/exit/root; plain PS1 fallback without starship
  ghostty/config  terminal font stack: JetBrainsMono Nerd Font Mono +
                  Sarasa Term SC (CJK) fallback; macos-option-as-alt
                  maps Option to Alt, so the whole Emacs Meta chord
                  family (M-b/M-f, M-d, M-. …) works as on Linux/Windows
  .tioconfig      tio serial console: 115200 8N1 defaults plus named
                  profiles; replaced minicom (tio keeps reconnecting to
                  /dev/serial/by-id targets and logs without a menu)
  pnpm.pkglist    shared global Node.js CLI packages managed by pnpm
                  across macOS, Linux, and Windows (replaces npm)
  .gitconfig .gitignore .gitattributes .git-templates/  shared git setup
  .editorconfig .gdbinit .ideavimrc .ssh/config
darwin/           macOS: zsh configs, brew formula/cask lists, setup.zsh
linux/            Linux: bash configs, apt mirrors, pkg lists, setup.sh
windows/          Windows: scoop + WSL setup script, pwsh profile,
                  Windows Terminal settings
```

## How it works

- **No submodules.** Vim/tmux plugins are declared in their configs and
  installed by plugin managers: `vim-plug` for vim (`.vimrc` Plug list;
  setup scripts also run a headless `:PlugInstall`), `tpm` for tmux
  (`@plugin` entries; setup scripts clone tpm, press `prefix + I` to
  fetch the rest). `git submodule update --init` is gone.
- **Neovim reuses the Vim config.** `~/.config/nvim/init.vim` symlinks to
  `common/.nvimrc`, which prepends `~/.vim` to `runtimepath`/`packpath`
  and sources `~/.vimrc`. One config for both editors.
- **One prompt everywhere.** bash, zsh and PowerShell all init starship
  and read the same `~/.config/starship.toml` (linked from
  `common/.starship.toml`). Fonts ship per platform: brew casks on
  macOS, the scoop nerd-fonts bucket on Windows, per-user downloads
  under `~/.local/share/fonts` on Linux.
- **One terminal input contract.** All three platforms export
  `EDITOR=nvim`, `PAGER=less`, `LESS='-iR'` (`.zshenv` / `.bash_env` /
  pwsh profile): `-R` keeps ANSI colors, `-i` case-insensitive search,
  and no `-e`/`-E` so less never auto-quits at end-of-file (Ctrl+D at
  the bottom just stops; `q` exits). ghostty's macos-option-as-alt
  maps Option to Alt for every Meta chord, and each consumer binds
  its own subset (zsh/readline nearly all of them, less and
  PSReadLine a smaller set — see their key tables). ssh `^C` is
  interpreted by the remote pty — the session only drops when the
  remote CLI exits on it, so `.ssh/config` keeps a commented
  RemoteCommand tmux pattern for the interactive hosts.
- **Package lists restore a machine.** `darwin/brew.pkglist` +
  `brew.casklist`, `linux/apt.pkglist`, the scoop list inside
  `windows/windows-setup.ps1`, and the shared `common/pnpm.pkglist`
  (global Node.js packages via pnpm, replacing npm) record what to
  install.
- **tldr pages** are cloned to `~/source/tldr` by the Linux setup
  (`linux/.tldrrc` points `tldr-py` there).

## Setup

```zsh
# macOS (zsh)
git clone <this-repo> && cd configs && zsh darwin/setup.zsh
```

```bash
# Linux (bash, run as root or with an apt-capable user)
bash linux/setup.sh
```

```powershell
# Windows (PowerShell, run as admin for scoop + WSL)
windows/windows-setup.ps1
```

All three scripts follow the same priority order: editor config and
plugins first, then fonts/terminal, prompt config last. Links to the
repo are absolute symlinks, so editing a file in the repo reaches every
shell immediately; re-running a setup script skips or asks about
existing links instead of clobbering them.

Notes:

- On a fresh macOS box the first `infect` run installs brew (and with it
  neovim) at the end, so run it twice to pick up the headless
  `:PlugInstall`.
- Linux fonts and ghostty come from upstream releases and community
  packages where distros lack them; the setup scripts print a warning
  and continue when a source is unreachable.

<!-- 中文文档: README.zh-CN.md -->

## TODO

- [ ] pwsh setup polish; setup script end-to-end tests
- [ ] WSL support (tpm/tldr bootstrap inside the WSL section)

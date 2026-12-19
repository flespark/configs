# configs

个人开发配置同步仓库：一份配置，三个平台（macOS / Linux / Windows），
由各平台的 setup 脚本统一落地。

[English](README.md) | [中文](README.zh-CN.md)

## 目录结构

```text
common/           跨平台共享配置
  .vimrc          vim 配置；插件由 vim-plug 管理
  .vim/           配色、vim-plug autoload、undo/swap/backup 目录
  .nvimrc         neovim 加载器：经 runtimepath/packpath 复用 ~/.vimrc，
                  安装为 ~/.config/nvim/init.vim
  .tmux.conf      tmux 配置；插件由 tpm 管理；会话持久化靠
                  resurrect/continuum（.tmux/tmuxp 已评估并放弃：
                  前者与现有键位冲突大，后者解决的问题 resurrect
                  已覆盖）
  tmux/weather.sh  Open-Meteo 天气模块，通过 ipwho.is 定位并显示 emoji 图标
  .starship.toml  shell 提示行（dracula 配色）：HH:MM 时间前置，
                  其后 ssh/目录/git/退出码/root；无 starship 时回退纯色 PS1
  ghostty/config  终端字体栈：JetBrainsMono Nerd Font Mono +
                  Sarasa Term SC（中文）回退；macos-option-as-alt
                  把 Option 映射为 Alt，Emacs Meta 键族（M-b/M-f、
                  M-d、M-. 等）三端一致
  .tioconfig      串口控制台 tio：115200 8N1 默认参数与命名 profile；
                  取代 minicom（tio 能持续重连 /dev/serial/by-id 目标，
                  日志直接落盘，无需菜单）
  pnpm.pkglist    三端共享的 pnpm 全局 Node.js CLI 软件包清单（取代 npm）
  .gitconfig .gitignore .gitattributes .git-templates/  共享 git 配置
  .editorconfig .gdbinit .ideavimrc .ssh/config
darwin/           macOS：zsh 配置、brew formula/cask 列表、setup.zsh
linux/            Linux：bash 配置、apt 镜像源、软件包列表、setup.sh
windows/          Windows：scoop + WSL 安装脚本、pwsh profile、
                  Windows Terminal 配置
.github/workflows/ci.yml  macOS/Linux/Windows 三端 GitHub Actions CI（lint + 验证）
tests/            本地验证脚本：
  verify-darwin.zsh  macOS setup + 幂等 + 交互 shell 冒烟
  verify-linux.sh    Linux setup + 幂等 + 交互 shell 冒烟
  verify-windows.ps1 Windows setup + profile 冒烟（pwsh）
  verify-pkglists.sh 软件包列表格式 + --check-brew/--check-pnpm/--check-apt
```

## 工作方式

- **不使用 submodule。** vim/tmux 插件在各自配置文件里声明、由插件
  管理器安装：vim 走 `vim-plug`（`.vimrc` 的 Plug 列表，setup 脚本
  还会跑 headless `:PlugInstall`），tmux 走 `tpm`（`@plugin` 声明，
  setup 脚本克隆 tpm，会话内按 `prefix + I` 拉取其余插件）。
  `git submodule update --init` 已成为历史。
- **Neovim 复用 Vim 配置。** `~/.config/nvim/init.vim` 软链到
  `common/.nvimrc`，它把 `~/.vim` 加进 `runtimepath`/`packpath` 后
  source `~/.vimrc`——两个编辑器共用一份配置。
- **三端同一提示行。** bash、zsh、PowerShell 都 init starship，读
  同一份 `~/.config/starship.toml`（软链自 `common/.starship.toml`）。
  字体按平台供给：macOS 走 brew cask，Windows 走 scoop nerd-fonts
  bucket，Linux 按用户下载到 `~/.local/share/fonts`。
- **三端同一终端输入约定。** `.zshenv` / `.bash_env` / pwsh profile
  统一导出 `EDITOR=nvim`、`PAGER=less`、`LESS='-iR'`：-R 保留 ANSI
  颜色，-i 忽略大小写搜索，不带 -e/-E，less 翻到文件尾不会自动退出
  （Ctrl+D 到底只停不动，q 退出）。ghostty 开启 macos-option-as-alt，
  Option 被当作 Alt 发送，各程序按自身键位表响应 Meta 键族
  （zsh/readline 几乎全绑，less 与 PSReadLine 只绑子集）。ssh 的
  ^C 由远端 pty 解释，
  仅当远端 CLI 被它退出时才断开会话，`.ssh/config` 内交互主机
  留有注释的 RemoteCommand tmux 方案。
- **软件包列表还原整机环境。** `darwin/brew.pkglist` + `brew.casklist`、
  `linux/apt.pkglist`、`windows/windows-setup.ps1` 内置的 scoop 列表，
  以及三端共享的 `common/pnpm.pkglist`（以 pnpm 取代 npm 管理全局
  Node.js 包）共同记录了需要安装的内容。
- **tldr 页面**由 Linux setup 克隆到 `~/source/tldr`
  （`linux/.tldrrc` 把 `tldr-py` 指向该目录）。

## 安装

```zsh
# macOS (zsh)
git clone <this-repo> && cd configs && zsh darwin/setup.zsh
```

```bash
# Linux (bash，以 root 或具备 apt 权限的用户运行)
bash linux/setup.sh
```

```powershell
# Windows (PowerShell，scoop + WSL 需要管理员)
windows/windows-setup.ps1
```

三个脚本遵循同一优先级：编辑器与插件先行，字体/终端次之，提示行
配置最后。配置以绝对路径软链回仓库，改仓库文件即时生效；重复运行
setup 会跳过或询问已存在的链接，不会静默覆盖。

注意：

- 全新 macOS 机器首次 `infect` 时 brew（连同 neovim）在最后一步才
  装好，需要再跑一次让 headless `:PlugInstall` 生效。
- Linux 的字体和 ghostty 来自上游 release 与社区包（发行版仓库缺失
  时的补充）；下载源不可达时脚本打印警告并继续。

### 验证与 CI

`.github/workflows/ci.yml` 跑 `lint`（bash/zsh 语法、ShellCheck、软件包
列表格式与 npm 检查）以及 `darwin`、`linux`、`windows` 三端 setup 验证
任务；手动触发时可经 `check_pkglists` 输入跳过软件源检查。

setup 脚本支持便于测试的开关与对应环境变量，用于离线或无头运行：

- macOS：`darwin/setup.zsh [--skip-pkgs] [--skip-plugins]`
  （`CONFIGS_SKIP_PKGS=1`、`CONFIGS_SKIP_PLUGINS=1`）
- Linux：`linux/setup.sh [--non-interactive] [--skip-pkgs] [--skip-plugins]`
  （`CONFIGS_NONINTERACTIVE=1`、`CONFIGS_SKIP_PKGS=1`、
  `CONFIGS_SKIP_PLUGINS=1`）
- Windows：`windows/windows-setup.ps1 [-SkipPackages] [-SkipPlugins] [-SkipWsl]`

本地验证脚本：

```bash
zsh tests/verify-darwin.zsh
bash tests/verify-linux.sh
pwsh -NoProfile -File tests/verify-windows.ps1
bash tests/verify-pkglists.sh
```

`tests/verify-pkglists.sh` 支持 `--check-brew`、`--check-pnpm`、
`--check-apt`，分别对 brew、npm、apt 软件源做校验。

## TODO

- [x] pwsh 安装流程打磨；setup 脚本端到端测试
- [ ] WSL 支持（WSL 段落内补 tpm/tldr 引导）

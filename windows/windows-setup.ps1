[CmdletBinding()]
param(
    [switch]$SkipPackages,
    [switch]$SkipWsl,
    [switch]$SkipPlugins,
    [string]$HomeDir = $HOME,
    [string]$LocalAppDataDir = $env:LOCALAPPDATA,
    [string]$ProfilePath = $PROFILE
)

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path

# Dotfiles: always installed, idempotent, and copied without sudo since
# every destination lives under the current user's profile.
Copy-Item -Path (Join-Path $RepoRoot 'common\.gitconfig') -Destination (Join-Path $HomeDir '.gitconfig') -Force
Copy-Item -Path (Join-Path $RepoRoot 'common\.vimrc') -Destination (Join-Path $HomeDir '.vimrc') -Force
$vimDest = Join-Path $HomeDir '.vim'
if (Test-Path -Path $vimDest) {
    Remove-Item -Path $vimDest -Recurse -Force
}
Copy-Item -Path (Join-Path $RepoRoot 'common\.vim') -Destination $vimDest -Recurse -Force

# Neovim reuses the shared Vim config: common/.nvimrc prepends ~/.vim to
# runtimepath/packpath and sources ~/.vimrc, so install it as init.vim
# (nvim on Windows reads $env:LOCALAPPDATA\nvim\init.vim).
$nvimConf = Join-Path $LocalAppDataDir 'nvim'
if (!(Test-Path -Path $nvimConf)) {
    New-Item -ItemType Directory -Path $nvimConf -Force | Out-Null
}
Copy-Item -Path (Join-Path $RepoRoot 'common\.nvimrc') -Destination (Join-Path $nvimConf 'init.vim') -Force

# ghostty reads $HOME\.config\ghostty\config on every platform
$ghosttyConf = Join-Path $HomeDir '.config\ghostty'
if (!(Test-Path -Path $ghosttyConf)) {
    New-Item -ItemType Directory -Path $ghosttyConf -Force | Out-Null
}
Copy-Item -Path (Join-Path $RepoRoot 'common\ghostty\config') -Destination (Join-Path $ghosttyConf 'config') -Force

# starship prompt (replaces powerline-go): config at ~\.config\starship.toml
$starshipDir = Join-Path $HomeDir '.config'
if (!(Test-Path -Path $starshipDir)) {
    New-Item -ItemType Directory -Path $starshipDir -Force | Out-Null
}
Copy-Item -Path (Join-Path $RepoRoot 'common\.starship.toml') -Destination (Join-Path $starshipDir 'starship.toml') -Force

Copy-Item -Path (Join-Path $RepoRoot 'common\.editorconfig') -Destination (Join-Path $HomeDir '.editorconfig') -Force
if ($ProfilePath) {
    $profileDir = Split-Path -Parent $ProfilePath
    if ($profileDir -and !(Test-Path -Path $profileDir)) {
        New-Item -ItemType Directory -Path $profileDir -Force | Out-Null
    }
    Copy-Item -Path (Join-Path $RepoRoot 'windows\profile.ps1') -Destination $ProfilePath -Force
}

if (-not $SkipPackages) {
    # Install Scoop only when missing. Customize the install location by
    # setting $env:SCOOP before running this script, e.g.:
    #   $env:SCOOP = 'D:\Software\Scoop'
    if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) {
        try {
            Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force -ErrorAction Stop
        } catch {
            Write-Warning "Set-ExecutionPolicy failed: $_"
        }
        # If you want to work under a proxy, Scoop obeys the general proxy
        # environment variables, e.g.:
        # [Environment]::SetEnvironmentVariable('http_proxy','localhost:8889', 'User')
        # [Environment]::SetEnvironmentVariable('https_proxy','localhost:8889', 'User')
        # or by internal config: scoop config proxy localhost:8889
        Invoke-RestMethod -Uri https://get.scoop.sh | Invoke-Expression
    }
    if ($env:SCOOP) {
        [Environment]::SetEnvironmentVariable('SCOOP', $env:SCOOP, 'User')
    }

    scoop bucket add extras
    scoop bucket add nirsoft
    scoop bucket add nerd-fonts
    scoop bucket add nonportable
    scoop bucket add java

    # nmap: for wireshark and ncat
    $scoopPackages = @(
        'anaconda3'
        'arduino'
        'astyle'
        'autohotkey'
        'paint.net'
        'doxygen'
        'graphviz'
        'obs-studio'
        'localsend'
        'freecad'
        'goldendict'
        'blender'
        'irfanview'
        'imhex'
        'ngspice'
        'clion'
        'iconv'
        'stlink'
        'pulseview'
        'openocd'
        'gcc-arm-none-eabi'
        'xtensa-esp32-elf'
        'ninja'
        'tealdeer'
        'wireshark'
        'kdiff3'
        'kicad'
        'mingw'
        'nmap'
        'portable-virtualbox'
        'v2ray'
        'qv2ray'
        'neovim'
        'less'
        'fd'
        'ripgrep'
        'starship'
        'sd'
        'trzsz'
        'aria2'
        'motix'
        'typora'
        'putty'
        'srecord'
        'sudo'
        'busybox'
        'deskpins'
        'ditto'
        'sourcetrail'
        'vim'
        'windows-terminal'
        'sumatrapdf'
        'everything'
        'winpython'
        'openjdk'
        'eclipse-cpp'
        'vscode'
        'windows-terminal'
        'winmerge'
        'wiztree'
        'alacritty'
        'etcher'
        'notepad3'
        'googlechrome'
        'listary1desktop'
        'telegram'
        'clangd'
        'cmake'
        'winscp'
        'anki'
        'ipscan'
        'picgo'
        'nodejs'
        'yarn'
        'vlc'
        'rufus'
        'hugo'
        'gopeed'
        'vcredist2022'
        'zeal'
        'logseq'
        'lux'
        'alist'
        'mosh-client'
        'powertoys'
        'vncviewer'
        'snipaste'
        'sharex'
        'trafficmonitor'
        'winsw'
        'frp'
        'zadig-np'
        'dismplusplus'
        'stlink'
        'meshroom'
    )
    scoop install @scoopPackages

    $scoopFonts = @(
        'firacode'
        'JetBrains-Mono'
        'Cascadia-Code'
        'SarasaGothic-ttc'
    )
    scoop install --global @scoopFonts

    # pnpm (replaces npm for global Node.js CLI packages; list shared in common/pnpm.pkglist)
    if (-not (Get-Command pnpm -ErrorAction SilentlyContinue)) {
        Invoke-WebRequest https://get.pnpm.io/install.ps1 -UseBasicParsing | Invoke-Expression
    }
    if (-not $env:PNPM_HOME) {
        $env:PNPM_HOME = "$env:LOCALAPPDATA\pnpm"
    }
    $env:PNPM_BIN = "$env:PNPM_HOME\bin"
    foreach ($pnpmDir in @($env:PNPM_BIN, $env:PNPM_HOME)) {
        if ((Test-Path $pnpmDir) -and (($env:Path -split ';') -notcontains $pnpmDir)) {
            $env:Path = "$pnpmDir;$env:Path"
        }
    }
    Get-Content (Join-Path $RepoRoot 'common\pnpm.pkglist') | ForEach-Object {
        $pkg = $_.Trim()
        if ($pkg -and -not $pkg.StartsWith('#')) {
            pnpm add -g $pkg
        }
    }
}

# Initialize vim-plug plugins (all formerly submodule-managed)
if (-not $SkipPlugins) {
    if (Get-Command nvim -ErrorAction SilentlyContinue) {
        nvim --headless '+PlugInstall' '+qa'
    }
}

if (-not $SkipWsl) {
    # setup wsl + arch linux （Version 1903 or higher, with Build 18362 or higher）
    # maybe wsl.exe --install alse works
    # refers to:
    # https://rashil2000.me/blogs/kde-arch-wsl
    # https://github.com/yuk7/ArchWSL/issues/190
    dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart
    Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux
    dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart
    # reboot !!!
    # install wsl_update_x64.msi from https://wslstorestorage.blob.core.windows.net/wslblob/wsl_update_x64.msi

    wsl --set-default-version 2
    scoop install lxrunoffline
    if (!(Test-Path -Path 'D:\Download')) {
        New-Item -ItemType Directory -Path 'D:\Download' | Out-Null
    }
    Invoke-WebRequest -Uri https://mirrors.edge.kernel.org/archlinux/iso/2022.10.01/archlinux-bootstrap-2022.10.01-x86_64.tar.gz -OutFile 'D:\Download\archlinux-bootstrap.tar.gz'

    if (!(Test-Path -Path 'D:\WSL\arch')) {
        New-Item -ItemType Directory -Path 'D:\WSL\arch' | Out-Null
    }

    lxrunoffline.exe i -n Arch -d D:\WSL\arch\ -f D:\Download\archlinux-bootstrap.tar.gz -r root.x86_64

    # check whether install on wsl2
    # wsl -l -v
    # if not, convert to wsl2
    # wsl --set-version Arch 2

    # start archlinux
    wsl ~ -d Arch

    # The remaining commands are Arch Linux commands to run inside the WSL
    # guest, not from the Windows shell:
    # config use tencent source mirror:
    # Server = https://mirrors.cloud.tencent.com/archlinux/$repo/os/$arch
    # notepad.exe /etc/pacman.d/mirrorlist
    # install basic devel tools
    # pacman-key --init
    # pacman-key --populate archlinux
    # pacman -Syu base base-devel vim
    # bootstrap tpm for the shared .tmux.conf (prefix + I inside tmux installs plugins)
    # git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
    # add non-root user:
    # useradd -m -G wheel username
    # passwd username
    # EDITOR=vim visudo
    # uncomment the line that says %wheel ALL=(ALL) ALL
    # Exit Arch. To make this new user the default user of Arch:
    # LxRunOffline su -n Arch -v 1000
}

# oh-my-posh command prompt fot microsoft terminal:
# Install-Module posh-git -Scope CurrentUser
# Install-Module oh-my-posh -Scope CurrentUser

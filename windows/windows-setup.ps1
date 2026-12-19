# enable pwshell run not signed script
Set-ExecutionPolicy Unrestricted

# Install scoop
# When scoop already installed, run 'D:\Software\Scoop\apps\scoop\current\bin\refresh.ps1' to enable scoop agian
# You may also add %SCOOP%\shims to PATH
Set-ExecutionPolicy RemoteSigned -scope CurrentUser
$env:SCOOP='D:\Software\Scoop'
[Environment]::SetEnvironmentVariable('SCOOP', $env:SCOOP, 'User')
$env:SCOOP_GLOBAL='D:\Software\Scoop'
[Environment]::SetEnvironmentVariable('SCOOP_GLOBAL', $env:SCOOP_GLOBAL, 'Machine')
Set-ExecutionPolicy RemoteSigned -scope CurrentUser
# Invoke-Expression (New-Object System.Net.WebClient).DownloadString('https://get.scoop.sh')
irm https://raw.fastgit.org/scoopinstaller/install/master/install.ps1 -o scoop-install.ps1
# If want to work under proxy, scoop also obey to general proxy environment variables.
# all install command will bypass proxy, eg.:
# [Environment]::SetEnvironmentVariable('http_proxy','localhost:8889', 'Machine')
# [Environment]::SetEnvironmentVariable('https_proxy','localhost:8889', 'Machine')
# or by internal config: scoop config proxy localhost:8889
(Get-Content scoop_install.ps1).replace('https://github.com/ScoopInstaller/', 'https://hub.fastgit.xyz/ScoopInstaller/') | Set-Content scoop_install.ps1
.\scoop_install.ps1

scoop install sudo
# TODO: install git-windows.exe from inland mirror site
sudo Copy-Item .gitconfig ~ -Force

# Neovim reuses the shared Vim config: common/.nvimrc prepends ~/.vim to
# runtimepath/packpath and sources ~/.vimrc, so install it as init.vim
# (nvim on Windows reads $env:LOCALAPPDATA\nvim\init.vim).
sudo Copy-Item common\.vimrc ~ -Force
sudo Copy-Item common\.vim ~ -Force -Recurse
$nvimConf = "$env:LOCALAPPDATA\nvim"
if (!(Test-Path -Path $nvimConf)) {
    New-Item -ItemType Directory -Path $nvimConf | Out-Null
}
sudo Copy-Item common\.nvimrc "$nvimConf\init.vim" -Force

# Initialize vim-plug plugins (all formerly submodule-managed)
nvim --headless +PlugInstall +qa

# ghostty reads $HOME\.config\ghostty\config on every platform
if (!(Test-Path -Path "$env:USERPROFILE\.config\ghostty")) {
    New-Item -ItemType Directory -Path "$env:USERPROFILE\.config\ghostty" | Out-Null
}
sudo Copy-Item common\ghostty\config "$env:USERPROFILE\.config\ghostty\config" -Force

# starship prompt (replaces powerline-go): config at ~\.config\starship.toml
if (!(Test-Path -Path "$env:USERPROFILE\.config")) {
    New-Item -ItemType Directory -Path "$env:USERPROFILE\.config" | Out-Null
}
sudo Copy-Item common\.starship.toml "$env:USERPROFILE\.config\starship.toml" -Force

scoop bucket add extras
scoop bucket add nirsoft
scoop bucket add nerd-fonts
scoop bucket add nonportable
scoop bucket addd java

<##
 # namp: for wireshark and ncat
##>
scoop install \
	anaconda3 \
	arduino \
	astyle \
	autohotkey \
	paint.net \
	doxygen \
	graphviz \
	obs-studio \
	localsend \
	freecad \
	goldendict \
	blender \
	irfanview \
	imhex \
	ngspice \
	clion \
	iconv \
	stlink \
	pulseview \
	openocd \
	gcc-arm-none-eabi \
	xtensa-esp32-elf \
	ninja \
	tealdeer \
	wireshark \
	kdiff3 \
	kicad \
	mingw \
	nmap \
	portable-virtualbox \
	v2ray \
	qv2ray \
	neovim \
	less \
	fd \
	ripgrep \
	starship \
	sd \
	trzsz \
	aria2 \
	motix \
	typora \
	putty \
	srecord \
	sudo \
	busybox \
	deskpins \
	ditto \
	sourcetrail \
	vim \
	windows-terminal \
	sumatrapdf \
	everything \
	winpython \
	openjdk \
	eclipse-cpp \
	vscode \
	windows-terminal \
	winmerge \
	wiztree \
	alacritty \
	etcher \
	notepad3 \
	googlechrome \
	listary1desktop \
	telegram \
	clangd \
	cmake \
	winscp \
	anki \
	ipscan \
	picgo \
	nodejs \
	yarn \
	vlc \
	rufus \
	hugo \
	gopeed \
	vcredist2022 \
	zeal \
	logseq \
	lux \
	alist \
	mosh-client \
	powertoys \
	vncviewer \
	snipaste \
	sharex \
	trafficmonitor \
	winsw \
	frp \
	zadig-np \
	dismplusplus \
	stlink \
	meshroom

scoop install --global \
    firacode \
    JetBrains-Mono \
    Cascadia-Code \
    SarasaGothic-ttc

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
Get-Content common\pnpm.pkglist | ForEach-Object {
    $pkg = $_.Trim()
    if ($pkg -and -not $pkg.StartsWith('#')) {
        pnpm add -g $pkg
    }
}

# setup wsl + arch linux （Version 1903 or higher, with Build 18362 or higher）
# maybe wsl.exe --install alse works
# refers to:
# https://rashil2000.me/blogs/kde-arch-wsl
# https://github.com/yuk7/ArchWSL/issues/190
dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux
dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart
# reboot !!!
# install  wsl_update_x64.msi from https://wslstorestorage.blob.core.windows.net/wslblob/wsl_update_x64.msi

wsl --set-default-version 2
scoop install lxrunoffline
if (!(Test-Path -Path 'D:\Download')) {
      mkdir 'D:\Download'
}
Invoke-WebRequest -Uri https://mirrors.edge.kernel.org/archlinux/iso/2022.10.01/archlinux-bootstrap-2022.10.01-x86_64.tar.gz -Out D:\Download\archlinux-bootstrap.tar.gz

if (!(Test-Path -Path 'D:\WSL\arch')) {
      mkdir 'D:\WSL\arch'
}

lxrunoffline.exe i -n Arch -d D:\WSL\arch\ -f D:\Download\archlinux-bootstrap.tar.gz -r root.x86_64

# check whether install on wsl2
# wsl -l -v
# if not, convert to wsl2
# wsl --set-version Arch 2

# start archlinux
wsl ~ -d Arch
# config use tencent source mirror:
# Server = https://mirrors.cloud.tencent.com/archlinux/$repo/os/$arch
notepad.exe /etc/pacman.d/mirrorlist
# install basic devel tools
pacman-key --init
pacman-key --populate archlinux
pacman -Syu base base-devel vim
# bootstrap tpm for the shared .tmux.conf (prefix + I inside tmux installs plugins)
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
# add non-root user:
# useradd -m -G wheel username
# passwd username
# EDITOR=vim visudo
# uncomment the line that says %wheel ALL=(ALL) ALL
# Exit Arch. To make this new user the default user of Arch:
# LxRunOffline su -n Arch -v 1000

# oh-my-posh command prompt fot microsoft terminal:
# Install-Module posh-git -Scope CurrentUser
# Install-Module oh-my-posh -Scope CurrentUser


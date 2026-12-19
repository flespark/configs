#!/bin/bash

set -e

read_bool() {
    if (($# != 1)); then
        echo "internal error: bad usage of ${FUNCNAME[0]}" >&2
        return 1
    fi
    read -r -p "$1 [Y/n] >"
    [[ "$REPLY" =~ [Yy] ]]
}


bash_setup() {
    # re-entry defence: the repo block merges exactly once and never
    # clobbers local content without asking.
    local sentinel
    # first non-blank line: an empty sentinel would match anything
    sentinel=$(grep -m1 -v '^[[:space:]]*$' linux/.bashrc)
    if [ -n "$sentinel" ] && grep -qF "$sentinel" "$HOME/.bashrc" 2>/dev/null; then
        echo "$HOME/.bashrc already carries the repo block, skip."
        return 0
    fi
    if [ ! -f "$HOME/.bashrc" ]; then
        cat /etc/skel/.bashrc linux/.bashrc > "$HOME/.bashrc"
    elif cmp -s /etc/skel/.bashrc "$HOME/.bashrc"; then
        # pristine skeleton: append the repo block
        cat linux/.bashrc >> "$HOME/.bashrc"
    elif read_bool "$HOME/.bashrc has local content, append the repo block?"; then
        printf '\n' >> "$HOME/.bashrc"
        cat linux/.bashrc >> "$HOME/.bashrc"
    else
        echo "$HOME/.bashrc left untouched."
        return 0
    fi
    for bash_file in linux/.inputrc linux/.bash_*; do
        if [ -f "$HOME/$bash_file" ]; then
            printf "bash_file: %s exist\n" "$bash_file"
            exit 1
        else
            ln -srL "$bash_file" "$HOME/"
        fi
    done
    # shellcheck disable=SC1090
    . ~/.bashrc
}

vim_setup() {
    local features
    echo > common/.vim/.viminfo
    features=$(vim --version | sed -n -e '/+job/p' -e '/+channel/p' -e '/+timers/p' | wc -l)
    if ((features == 3)); then
        if [ -e "$HOME/.vimrc" ] || [ -L "$HOME/.vimrc" ]; then
            if read_bool "$HOME/.vimrc exist, overwrite it?"; then
                ln -srLf common/.vimrc "$HOME/"
            fi
        else
            ln -srL common/.vimrc "$HOME/"
        fi
        if [ -e "$HOME/.vim" ] || [ -L "$HOME/.vim" ]; then
            if read_bool "$HOME/.vim exist, replace it?"; then
                ln -srLf common/.vim "$HOME/"
            fi
        else
            ln -srL common/.vim "$HOME/"
        fi
    else
        echo -e "Vim version must above 8.0 with features +job +timer +channel for LSP support
        \rplease manually upgrade first!"
        return 1
    fi
}

nvim_setup() {
    if ! type -P nvim >/dev/null; then
        echo "nvim not installed, skip"
        return 0
    fi
    # .nvimrc reuses the vim config: prepends ~/.vim to runtimepath/packpath
    # and sources ~/.vimrc.
    mkdir -p "$HOME/.config/nvim"
    if [ -e "$HOME/.config/nvim/init.vim" ] || [ -L "$HOME/.config/nvim/init.vim" ]; then
        if read_bool "$HOME/.config/nvim/init.vim exist, overwrite it?"; then
            ln -srLf common/.nvimrc "$HOME/.config/nvim/init.vim"
        fi
    else
        ln -srL common/.nvimrc "$HOME/.config/nvim/init.vim"
    fi
}

git_setup() {
    if ! type -P git >/dev/null; then
        echo "git not installed"
        return 1
    fi
    local git_user, git_mail
    if [ -f "$HOME/.gitconfig" ]; then
        if read_bool "$HOME/.gitconfig exist, overwrite it?"; then
            git_user=$(git config user.name)
            git_mail=$(git config user.mail)
            for git_dir in .gitconfig  .git_*; do
                ln -srfL "$git_dir" "$HOME"/
            done
            git config -g user.name "$git_user" >/dev/null
            git config -g user.mail "$git_mail" >/dev/null
        else
            return 1
        fi
    else
        for git_dir in common/.gitconfig  common/.gitignore common/.git_*; do
            ln -srL "$git_dir" "$HOME"/
        done
    fi
}

editorconfig_setup() {
    # link like the other managed configs: repo updates reach home instantly,
    # and the lookup walks up from ~/Project/configs to ~/.editorconfig, so
    # the rules also govern this repo's own files outside common/.
    ln -srL common/.editorconfig "$HOME/.editorconfig"
}

tio_setup() {
    # ~/.tioconfig is tio's last search path (XDG locations win), but it is
    # a plain home dotfile, so it links like .tmux.conf instead of needing
    # ~/.config/tio created.
    if [ -e "$HOME/.tioconfig" ] || [ -L "$HOME/.tioconfig" ]; then
        if read_bool "$HOME/.tioconfig exist, overwrite it?"; then
            ln -srLf common/.tioconfig "$HOME"/
        fi
    else
        ln -srL common/.tioconfig "$HOME"/
    fi
}

tmux_setup() {
    ln -srfL common/.tmux.conf "$HOME"/
    mkdir -p "$HOME/.config/tmux"
    ln -srLf common/tmux/weather.sh "$HOME/.config/tmux/weather.sh"
    # bootstrap tpm, the tmux plugin manager: it installs/serves the
    # plugins declared in .tmux.conf (prefix + I inside tmux).
    mkdir -p "$HOME/.tmux/plugins"
    if [ ! -d "$HOME/.tmux/plugins/tpm/.git" ]; then
        git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
    fi
}

tldr_setup() {
    # tldr-py reads repo_directory from ~/.tldrrc (~/source/tldr);
    # formerly the tldr-pages git submodule.
    if [ -d "$HOME/source/tldr/.git" ]; then
        return 0
    fi
    mkdir -p "$HOME/source"
    git clone --depth 1 https://github.com/tldr-pages/tldr.git "$HOME/source/tldr"
}

ghostty_install() {
    # ghostty ships no official Linux binaries: distro package where
    # available, else the community .deb the official docs recommend
    # (https://ghostty.org/docs/install/binary).
    local distro
    distro=$(sed -n 's/^ID=\([a-z]\+\)/\1/p' /etc/os-release)
    case $distro in
        debian|ubuntu)
            type -P ghostty >/dev/null && return 0
            if ! apt install -y ghostty 2>/dev/null; then
                # community build (mkasberg/ghostty-ubuntu); carries the
                # risks the official docs note for community binaries
                /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/mkasberg/ghostty-ubuntu/HEAD/install.sh)" || \
                    echo "warn: ghostty install failed; see https://ghostty.org/docs/install/binary"
            fi
            ;;
        arch)
            type -P ghostty >/dev/null && return 0
            pacman --noconfirm -S ghostty
            ;;
    esac
}

fonts_setup() {
    # terminal fonts the ghostty config expects: patched JetBrainsMono
    # (nerd icons) + Sarasa Term SC (CJK, terminal-tuned 1:2 grid).
    # Neither is packaged for apt; install per-user under ~/.local/share.
    local fontdir="$HOME/.local/share/fonts"
    local url
    mkdir -p "$fontdir"
    if ! fc-list 2>/dev/null | grep -qi "JetBrainsMono Nerd Font Mono"; then
        curl -fsSL -o /tmp/jetbrainsmono-nf.zip \
            https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip
        unzip -o -j /tmp/jetbrainsmono-nf.zip "*JetBrainsMonoNerdFontMono-*.ttf" -d "$fontdir"
        rm -f /tmp/jetbrainsmono-nf.zip
    fi
    if ! fc-list 2>/dev/null | grep -qi "Sarasa Term SC"; then
        # release asset names carry the version; resolve via the GitHub API.
        # SarasaTermSC ships only as .7z (~66MB, Term SC alone).
        url=$(curl -fsSL https://api.github.com/repos/be5invis/Sarasa-Gothic/releases/latest \
            | sed -n 's/.*"browser_download_url": *"\([^"]*SarasaTermSC-TTF-[0-9.]*\.7z\)".*/\1/p' \
            | head -1)
        if [ -n "$url" ] && command -v 7z >/dev/null; then
            curl -fsSL -o /tmp/sarasa-term-sc.7z "$url"
            7z x -y -o"$fontdir" /tmp/sarasa-term-sc.7z "*.ttf"
            rm -f /tmp/sarasa-term-sc.7z
        else
            echo "warn: Sarasa Term SC needs 7z (p7zip) and network; skipping"
        fi
    fi
    fc-cache -f >/dev/null 2>&1 || echo "warn: fc-cache unavailable; relogin to pick up fonts"
}

starship_setup() {
    # starship reads ~/.config/starship.toml by default
    mkdir -p "$HOME/.config"
    if [ -e "$HOME/.config/starship.toml" ] || [ -L "$HOME/.config/starship.toml" ]; then
        if read_bool "$HOME/.config/starship.toml exist, overwrite it?"; then
            ln -srLf common/.starship.toml "$HOME/.config/starship.toml"
        fi
    else
        ln -srL common/.starship.toml "$HOME/.config/starship.toml"
    fi
}

ghostty_setup() {
    mkdir -p "$HOME/.config/ghostty"
    if [ -e "$HOME/.config/ghostty/config" ] || [ -L "$HOME/.config/ghostty/config" ]; then
        if read_bool "$HOME/.config/ghostty/config exist, overwrite it?"; then
            ln -srLf common/ghostty/config "$HOME/.config/ghostty/config"
        fi
    else
        ln -srL common/ghostty/config "$HOME/.config/ghostty/config"
    fi
}

plug_install() {
    if type -P nvim >/dev/null; then
        nvim --headless '+PlugInstall' '+qa' || echo "warn: PlugInstall failed, run :PlugInstall manually"
    elif type -P vim >/dev/null; then
        vim -es '+PlugInstall' '+qa' || echo "warn: PlugInstall failed, run :PlugInstall manually"
    fi
}

command_install() {
    local distro
    distro=$(sed -n 's/^ID=\([a-z]\+\)/\1/p' /etc/os-release)
    # FIXME: pacman use different pkg name
    pkg=linux/apt.pkglist


    case $distro in
        debian|ubuntu)
            apt-get update
            while read -r pkg; do
                apt install -y "$pkg"
            done < linux/apt.pkglist
            # starship is not packaged for apt; use the official installer
            curl -fsSL https://starship.rs/install.sh | sh -s -- -y
            ;;
        arch)
            pacman -Syu
            pacman --noconfirm -S starship
            while read -r pkg; do
                pacman --noconfirm -S "$pkg"
            done < pacman.pkglist
            ;;
    esac
}

pnpm_setup() {
    export PNPM_HOME="${PNPM_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/pnpm}"
    export PNPM_BIN="${PNPM_BIN:-$PNPM_HOME/bin}"
    case ":$PATH:" in
        *":$PNPM_BIN:"*) ;;
        *) export PATH="$PNPM_BIN:$PATH" ;;
    esac
    case ":$PATH:" in
        *":$PNPM_HOME:"*) ;;
        *) export PATH="$PNPM_HOME:$PATH" ;;
    esac
    if ! type -P pnpm >/dev/null; then
        curl -fsSL https://get.pnpm.io/install.sh | sh - || {
            echo "warn: pnpm install failed; skipping global packages"
            return 0
        }
    fi
    while IFS= read -r pkg; do
        [ -n "$pkg" ] && [[ "$pkg" != \#* ]] && {
            pnpm add -g "$pkg" || echo "warn: pnpm add -g $pkg failed"
        }
    done < common/pnpm.pkglist
}

infect() {
    pushd "$(git rev-parse --show-toplevel)"
    command_install
    bash_setup
    tmux_setup
    tldr_setup
    git_setup
    vim_setup
    nvim_setup
    plug_install
    fonts_setup
    ghostty_install
    ghostty_setup
    tio_setup
    starship_setup
    pnpm_setup
    popd
}

infect

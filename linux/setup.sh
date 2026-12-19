#!/bin/bash

set -e

read_bool() {
    if (($# != 1)); then
        echo "internal error: bad usage of ${FUNCNAME[0]}" >&2
        return 1
    fi
    if [[ "${noninteractive:-${CONFIGS_NONINTERACTIVE:-0}}" == 1 ]]; then
        return 1
    fi
    if ! read -r -p "$1 [Y/n] >"; then
        return 1
    fi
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
    local bash_file dst
    if [ ! -f "$HOME/.bashrc" ]; then
        if [ -f /etc/skel/.bashrc ]; then
            cat /etc/skel/.bashrc linux/.bashrc > "$HOME/.bashrc"
        else
            cat linux/.bashrc > "$HOME/.bashrc"
        fi
    elif [ -f /etc/skel/.bashrc ] && cmp -s /etc/skel/.bashrc "$HOME/.bashrc"; then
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
        dst="$HOME/$(basename "$bash_file")"
        if [ -e "$dst" ] || [ -L "$dst" ]; then
            printf "bash_file: %s exist, skip\n" "$dst"
        else
            ln -srL "$bash_file" "$HOME/"
        fi
    done
}

vim_setup() {
    local features=0
    if type -P vim >/dev/null; then
        features=$(vim --version | sed -n -e '/+job/p' -e '/+channel/p' -e '/+timers/p' | wc -l | tr -d '[:space:]')
    fi
    # .nvimrc reuses the vim config: link it when either vim has the LSP
    # features or nvim is available.
    if ((features == 3)) || type -P nvim >/dev/null; then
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
        echo "warn: Vim must be >= 8.0 with +job +channel +timers, or nvim must be installed; skipping vim config"
        return 0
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
    local git_user git_mail git_dir dst
    if [ -e "$HOME/.gitconfig" ] || [ -L "$HOME/.gitconfig" ]; then
        if read_bool "$HOME/.gitconfig exist, overwrite it?"; then
            git_user=$(git config user.name || true)
            git_mail=$(git config user.email || true)
            for git_dir in common/.gitconfig common/.gitignore common/.gitattributes common/.git-templates; do
                [ -e "$git_dir" ] || continue
                ln -srfL "$git_dir" "$HOME"/
            done
            if [ -n "$git_user" ]; then
                git config --global user.name "$git_user" >/dev/null
            fi
            if [ -n "$git_mail" ]; then
                git config --global user.email "$git_mail" >/dev/null
            fi
        else
            echo "$HOME/.gitconfig exists, skip"
            return 0
        fi
    else
        for git_dir in common/.gitconfig common/.gitignore common/.gitattributes common/.git-templates; do
            [ -e "$git_dir" ] || continue
            dst="$HOME/$(basename "$git_dir")"
            if [ -e "$dst" ] || [ -L "$dst" ]; then
                printf "git file: %s exist, skip\n" "$dst"
                continue
            fi
            ln -srL "$git_dir" "$HOME"/
        done
    fi
}

editorconfig_setup() {
    # link like the other managed configs: repo updates reach home instantly,
    # and the lookup walks up from ~/Project/configs to ~/.editorconfig, so
    # the rules also govern this repo's own files outside common/.
    if [ -e "$HOME/.editorconfig" ] || [ -L "$HOME/.editorconfig" ]; then
        if read_bool "$HOME/.editorconfig exist, overwrite it?"; then
            ln -srLf common/.editorconfig "$HOME/.editorconfig"
        else
            echo "$HOME/.editorconfig exists, skip"
        fi
    else
        ln -srL common/.editorconfig "$HOME/.editorconfig"
    fi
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
    local skip_plugins="${1:-${CONFIGS_SKIP_PLUGINS:-0}}"
    ln -srfL common/.tmux.conf "$HOME"/
    mkdir -p "$HOME/.config/tmux"
    ln -srLf common/tmux/weather.sh "$HOME/.config/tmux/weather.sh"
    # bootstrap tpm, the tmux plugin manager: it installs/serves the
    # plugins declared in .tmux.conf (prefix + I inside tmux).
    mkdir -p "$HOME/.tmux/plugins"
    if [[ "$skip_plugins" == 1 ]]; then
        echo "tmux plugins: skipped"
    elif [ ! -d "$HOME/.tmux/plugins/tpm/.git" ]; then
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

run_root() {
    if [ "$(id -u)" -ne 0 ] && type -P sudo >/dev/null; then
        sudo "$@"
    else
        "$@"
    fi
}

command_install() {
    local distro
    distro=$(sed -n 's/^ID=\([a-z]\+\)/\1/p' /etc/os-release)
    # FIXME: pacman use different pkg name
    case $distro in
        debian|ubuntu)
            run_root apt-get update
            while read -r pkg; do
                [ -n "$pkg" ] && run_root apt install -y "$pkg"
            done < linux/apt.pkglist
            # starship is not packaged for apt; use the official installer
            curl -fsSL https://starship.rs/install.sh | run_root sh -s -- -y
            ;;
        arch)
            run_root pacman -Syu
            run_root pacman --noconfirm -S starship
            while read -r pkg; do
                [ -n "$pkg" ] && run_root pacman --noconfirm -S "$pkg"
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
    local skip_pkgs="${CONFIGS_SKIP_PKGS:-0}"
    local skip_plugins="${CONFIGS_SKIP_PLUGINS:-0}"
    local noninteractive="${CONFIGS_NONINTERACTIVE:-0}"
    while (($# > 0)); do
        case "$1" in
            --skip-pkgs) skip_pkgs=1 ;;
            --skip-plugins) skip_plugins=1 ;;
            --non-interactive) noninteractive=1 ;;
            *) echo "unknown option: $1" >&2 ;;
        esac
        shift
    done

    pushd "$(git rev-parse --show-toplevel)" >/dev/null
    if [[ "$skip_pkgs" != 1 ]]; then
        command_install
    fi
    bash_setup
    tmux_setup "$skip_plugins"
    if [[ "$skip_plugins" != 1 ]]; then
        tldr_setup
    fi
    git_setup
    vim_setup
    nvim_setup
    if [[ "$skip_plugins" != 1 ]]; then
        plug_install
    fi
    if [[ "$skip_pkgs" != 1 ]]; then
        fonts_setup
        ghostty_install
    fi
    ghostty_setup
    tio_setup
    starship_setup
    editorconfig_setup
    if [[ "$skip_pkgs" != 1 ]]; then
        pnpm_setup
    fi
    popd >/dev/null
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    infect "$@"
fi

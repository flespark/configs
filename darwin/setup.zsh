#!/bin/zsh

zsh_setup() {
    # macOS ln has no -r: link by absolute path from the repo root (infect
    # pushd'd here). Existing files are skipped, not fatal.
    # .zshrc/.zshenv have no underscore: the glob alone never matched them.
    for zsh_file in darwin/.zshrc darwin/.zshenv darwin/.zsh_*; do
        local dst="$HOME/${zsh_file:t}"
        if [ -e "$dst" ] || [ -L "$dst" ]; then
            printf "zsh file: %s exist, skip\n" "$dst"
        else
            ln -s "$(pwd)/$zsh_file" "$dst"
        fi
    done
}

vim_setup() {
    local features
    features=$(vim --version | sed -n -e '/+job/p' -e '/+channel/p' -e '/+timers/p' | wc -l)
    if ((features == 3)); then
        for vim_file in .vimrc .vim; do
            if [ -e "$HOME/$vim_file" ] || [ -L "$HOME/$vim_file" ]; then
                printf "vim file: %s exist\n" "$HOME/$vim_file"
                exit 1
            fi
        done
        # macOS ln has no -r: link by absolute path from the repo root (infect
        # pushd'd here).
        ln -s "$(pwd)/common/.vimrc" "$HOME/.vimrc"
        ln -s "$(pwd)/common/.vim" "$HOME/.vim"
    else
        printf "Vim version must above 8.0 with features +job +timer +channel for LSP support\n"
        printf "macOS bundled vim lacks these; 'brew install vim' first, then re-run.\n"
        return 1
    fi
}

nvim_setup() {
    if ! command -v nvim >/dev/null; then
        printf "nvim not installed, skip\n"
        return 0
    fi
    # .nvimrc reuses the vim config: prepends ~/.vim to runtimepath/packpath
    # and sources ~/.vimrc.
    mkdir -p "$HOME/.config/nvim"
    if [ -e "$HOME/.config/nvim/init.vim" ] || [ -L "$HOME/.config/nvim/init.vim" ]; then
        printf "nvim init: %s exist\n" "$HOME/.config/nvim/init.vim"
        exit 1
    fi
    ln -s "$(pwd)/common/.nvimrc" "$HOME/.config/nvim/init.vim"
}

tmux_setup() {
    if [ -e "$HOME/.tmux.conf" ] || [ -L "$HOME/.tmux.conf" ]; then
        printf "tmux file: %s exist, skip\n" "$HOME/.tmux.conf"
    else
        ln -s "$(pwd)/common/.tmux.conf" "$HOME/.tmux.conf"
    fi
    mkdir -p "$HOME/.config/tmux"
    if [ -e "$HOME/.config/tmux/weather.sh" ] || [ -L "$HOME/.config/tmux/weather.sh" ]; then
        printf "tmux weather script: %s exist, skip\n" "$HOME/.config/tmux/weather.sh"
    else
        ln -s "$(pwd)/common/tmux/weather.sh" "$HOME/.config/tmux/weather.sh"
    fi
    # bootstrap tpm, the tmux plugin manager (prefix + I inside tmux).
    mkdir -p "$HOME/.tmux/plugins"
    if [ ! -d "$HOME/.tmux/plugins/tpm/.git" ]; then
        git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
    fi
}

starship_setup() {
    mkdir -p "$HOME/.config"
    if [ -e "$HOME/.config/starship.toml" ] || [ -L "$HOME/.config/starship.toml" ]; then
        printf "starship config: %s exist, skip\n" "$HOME/.config/starship.toml"
        return 0
    fi
    # macOS ln has no -r: link by absolute path from the repo root (infect
    # pushd'd here). starship reads ~/.config/starship.toml by default.
    ln -s "$(pwd)/common/.starship.toml" "$HOME/.config/starship.toml"
}

ghostty_setup() {
    mkdir -p "$HOME/.config/ghostty"
    if [ -e "$HOME/.config/ghostty/config" ] || [ -L "$HOME/.config/ghostty/config" ]; then
        printf "ghostty config: %s exist, skip\n" "$HOME/.config/ghostty/config"
        return 0
    fi
    # macOS ln has no -r: link by absolute path from the repo root (infect
    # pushd'd here).
    ln -s "$(pwd)/common/ghostty/config" "$HOME/.config/ghostty/config"
}

tio_setup() {
    # ~/.tioconfig is tio's last search path (XDG locations win), but it is
    # a plain home dotfile, so it links like .tmux.conf instead of needing
    # ~/.config/tio created.
    if [ -e "$HOME/.tioconfig" ] || [ -L "$HOME/.tioconfig" ]; then
        printf "tio config: %s exist, skip\n" "$HOME/.tioconfig"
        return 0
    fi
    ln -s "$(pwd)/common/.tioconfig" "$HOME/.tioconfig"
}

plug_install() {
    if command -v nvim >/dev/null; then
        nvim --headless '+PlugInstall' '+qa' || printf "warn: PlugInstall failed\n"
    elif command -v vim >/dev/null; then
        vim -es '+PlugInstall' +qa || printf "warn: PlugInstall failed\n"
    fi
}

editorconfig_setup() {
    if [ -e "$HOME/.editorconfig" ] || [ -L "$HOME/.editorconfig" ]; then
        printf "editorconfig: %s exist, skip\n" "$HOME/.editorconfig"
        return 0
    fi
    # macOS ln has no -r: link by absolute path from the repo root (infect
    # pushd'd here). The lookup walks up from ~/Project/configs to ~/.editorconfig,
    # so the rules also govern this repo's own files outside common/.
    ln -s "$(pwd)/common/.editorconfig" "$HOME/.editorconfig"
}

brew_setup() {
    # official installer; the aliyun mirror is abandoned (brew.git data
    # incomplete - see the linked .zshenv for the NO_AUTO_UPDATE/CLEANUP vars).
    if ! command -v brew >/dev/null; then
        /bin/zsh -c "$(curl -fsSL https://github.com/Homebrew/install/raw/master/install.sh)"
    fi
    # restore the tracked tool/app lists (formulae leaves + casks)
    while read -r pkg; do
        [ -n "$pkg" ] && brew install "$pkg"
    done < darwin/brew.pkglist
    while read -r cask; do
        [ -n "$cask" ] && brew install --cask "$cask"
    done < darwin/brew.casklist
}

pnpm_setup() {
    export PNPM_HOME="${PNPM_HOME:-$HOME/Library/pnpm}"
    export PNPM_BIN="${PNPM_BIN:-$PNPM_HOME/bin}"
    case ":$PATH:" in
        *":$PNPM_BIN:"*) ;;
        *) export PATH="$PNPM_BIN:$PATH" ;;
    esac
    case ":$PATH:" in
        *":$PNPM_HOME:"*) ;;
        *) export PATH="$PNPM_HOME:$PATH" ;;
    esac
    if ! command -v pnpm >/dev/null; then
        curl -fsSL https://get.pnpm.io/install.sh | sh - || {
            printf "warn: pnpm install failed, skip global packages\n"
            return 0
        }
    fi
    while IFS= read -r pkg; do
        [ -n "$pkg" ] && [[ "$pkg" != \#* ]] && {
            pnpm add -g "$pkg" || printf "warn: pnpm add -g %s failed\n" "$pkg"
        }
    done < common/pnpm.pkglist
}

infect() {
    pushd $(git rev-parse --show-toplevel)
    zsh_setup
    vim_setup
    nvim_setup
    plug_install
    ghostty_setup
    tio_setup
    tmux_setup
    starship_setup
    brew_setup
    pnpm_setup
    popd
}

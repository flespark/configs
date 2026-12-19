#!/bin/zsh

zsh_setup() {
    mkdir -p "$HOME"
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
    local vim_file dst
    local features=0
    if command -v vim >/dev/null; then
        features=$(vim --version | sed -n -e '/+job/p' -e '/+channel/p' -e '/+timers/p' | wc -l | tr -d '[:space:]')
    fi
    # .nvimrc sources ~/.vimrc and uses ~/.vim, so link them when either vim
    # has the LSP features or nvim is available.
    if ((features == 3)) || command -v nvim >/dev/null; then
        for vim_file in .vimrc .vim; do
            dst="$HOME/$vim_file"
            if [ -e "$dst" ] || [ -L "$dst" ]; then
                printf "vim file: %s exist, skip\n" "$dst"
                continue
            fi
            # macOS ln has no -r: link by absolute path from the repo root
            # (infect pushd'd here).
            ln -s "$(pwd)/common/$vim_file" "$dst"
        done
    else
        printf "warn: Vim must be >= 8.0 with +job +channel +timers, or nvim must be installed; skipping vim links\n"
        return 0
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
        printf "nvim init: %s exist, skip\n" "$HOME/.config/nvim/init.vim"
        return 0
    fi
    ln -s "$(pwd)/common/.nvimrc" "$HOME/.config/nvim/init.vim"
}

tmux_setup() {
    local skip_plugins="${1:-${CONFIGS_SKIP_PLUGINS:-0}}"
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
    if [[ "$skip_plugins" == 1 ]]; then
        printf "tmux plugins: skipped\n"
    elif [ ! -d "$HOME/.tmux/plugins/tpm/.git" ]; then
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
        [ -n "$pkg" ] || continue
        case "$pkg" in
            */*/*)
                brew tap "${pkg%/*}"
                brew trust --formula "$pkg" 2>/dev/null || true
                ;;
        esac
        brew install "$pkg"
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
    local skip_pkgs="${CONFIGS_SKIP_PKGS:-0}"
    local skip_plugins="${CONFIGS_SKIP_PLUGINS:-0}"
    local arg
    for arg in "$@"; do
        case "$arg" in
            --skip-pkgs) skip_pkgs=1 ;;
            --skip-plugins) skip_plugins=1 ;;
            *) printf "unknown option: %s\n" "$arg" >&2 ;;
        esac
    done

    pushd "$(git rev-parse --show-toplevel)" >/dev/null
    zsh_setup
    vim_setup
    nvim_setup
    editorconfig_setup
    if [[ "$skip_plugins" == 1 ]]; then
        printf "plugins: skipped\n"
    else
        plug_install
    fi
    ghostty_setup
    tio_setup
    tmux_setup "$skip_plugins"
    starship_setup
    if [[ "$skip_pkgs" == 1 ]]; then
        printf "pkgs: skipped\n"
    else
        brew_setup
        pnpm_setup
    fi
    popd >/dev/null
}

if [[ "${ZSH_EVAL_CONTEXT:-}" != *:file ]]; then
    infect "$@"
fi

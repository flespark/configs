#!/bin/zsh
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd -P)
REPO_ROOT=$(cd "$SCRIPT_DIR/.." && pwd -P)
cd "$REPO_ROOT"

failures=0
fail() {
    print -u2 "FAIL: $*"
    failures=$((failures + 1))
}

zsh -n darwin/setup.zsh darwin/.zshrc darwin/.zshenv darwin/.zsh_alias
print "OK: zsh syntax"

TMP_HOME=$(mktemp -d)
trap 'rm -rf "$TMP_HOME"' EXIT

verify_link() {
    local rel="$1"
    local target="$2"
    local link="$TMP_HOME/$rel"
    local expected="$REPO_ROOT/$target"
    if [ ! -L "$link" ]; then
        fail "$rel is missing or not a symlink"
        return 0
    fi
    if [ ! -e "$link" ]; then
        fail "$rel is a dangling symlink"
        return 0
    fi
    local actual="${link:A}"
    local want="${expected:A}"
    if [ "$actual" != "$want" ]; then
        fail "$rel resolves to $actual, expected $want"
        return 0
    fi
    print "OK: $rel -> $actual"
}

vim_has_lsp=0
if command -v vim >/dev/null 2>&1; then
    features=$(vim --version | sed -n -e '/+job/p' -e '/+channel/p' -e '/+timers/p' | wc -l | tr -d '[:space:]')
    if ((features == 3)); then
        vim_has_lsp=1
    fi
fi
nvim_installed=0
if command -v nvim >/dev/null 2>&1; then
    nvim_installed=1
fi

verify_links() {
    verify_link .zshrc darwin/.zshrc
    verify_link .zshenv darwin/.zshenv
    verify_link .zsh_alias darwin/.zsh_alias
    verify_link .editorconfig common/.editorconfig
    verify_link .tioconfig common/.tioconfig
    verify_link .tmux.conf common/.tmux.conf
    verify_link .config/tmux/weather.sh common/tmux/weather.sh
    verify_link .config/ghostty/config common/ghostty/config
    verify_link .config/starship.toml common/.starship.toml
    if ((vim_has_lsp == 1 || nvim_installed == 1)); then
        verify_link .vimrc common/.vimrc
        verify_link .vim common/.vim
    fi
    if ((nvim_installed == 1)); then
        verify_link .config/nvim/init.vim common/.nvimrc
    fi
}

if ! HOME="$TMP_HOME" CONFIGS_SKIP_PKGS=1 CONFIGS_SKIP_PLUGINS=1 zsh darwin/setup.zsh; then
    fail "darwin/setup.zsh first run failed"
fi
verify_links

if ! HOME="$TMP_HOME" zsh darwin/setup.zsh --skip-pkgs --skip-plugins; then
    fail "darwin/setup.zsh second run failed"
fi
verify_links

if ! HOME="$TMP_HOME" zsh -i -c 'exit'; then
    fail "interactive zsh smoke test failed"
else
    print "OK: interactive zsh exits 0"
fi

if ((nvim_installed == 1)); then
    if ! HOME="$TMP_HOME" nvim --headless '+qa'; then
        fail "nvim smoke test failed"
    else
        print "OK: nvim --headless exits 0"
    fi
fi

if ((failures > 0)); then
    print -u2 "darwin verification failed with $failures error(s)"
    exit 1
fi
print "OK: darwin verification passed"

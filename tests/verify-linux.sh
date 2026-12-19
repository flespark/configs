#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
REPO_ROOT=$(cd "$SCRIPT_DIR/.." && pwd -P)
cd "$REPO_ROOT"

failures=0
fail() {
    echo "FAIL: $*" >&2
    failures=$((failures + 1))
}

bash -n linux/setup.sh linux/.bash_env linux/.bashrc linux/.bash_alias
echo "OK: bash syntax"

if command -v shellcheck >/dev/null 2>&1; then
    shellcheck -S warning linux/setup.sh linux/.bash_env
    echo "OK: shellcheck"
fi

resolve_path() {
    local target="$1"
    local dir
    while [ -L "$target" ]; do
        dir=$(cd -P "$(dirname "$target")" && pwd -P)
        target=$(readlink "$target")
        case "$target" in
            /*) ;;
            *) target="$dir/$target" ;;
        esac
    done
    dir=$(cd -P "$(dirname "$target")" && pwd -P)
    printf '%s/%s\n' "$dir" "$(basename "$target")"
}

TMP_HOME=$(mktemp -d)
trap 'rm -rf "$TMP_HOME"' EXIT

verify_link() {
    local rel="$1"
    local target="$2"
    local link="$TMP_HOME/$rel"
    local expected="$REPO_ROOT/$target"
    local actual want
    if [ ! -L "$link" ]; then
        fail "$rel is missing or not a symlink"
        return 0
    fi
    if [ ! -e "$link" ]; then
        fail "$rel is a dangling symlink"
        return 0
    fi
    actual=$(resolve_path "$link")
    want=$(resolve_path "$expected")
    if [ "$actual" != "$want" ]; then
        fail "$rel resolves to $actual, expected $want"
        return 0
    fi
    echo "OK: $rel -> $actual"
}

vim_has_lsp=0
if command -v vim >/dev/null 2>&1; then
    features=$(vim --version | sed -n -e '/+job/p' -e '/+channel/p' -e '/+timers/p' | wc -l | tr -d '[:space:]')
    if [ "$features" -eq 3 ]; then
        vim_has_lsp=1
    fi
fi
nvim_installed=0
if command -v nvim >/dev/null 2>&1; then
    nvim_installed=1
fi

verify_links() {
    verify_link .inputrc linux/.inputrc
    verify_link .bash_alias linux/.bash_alias
    verify_link .bash_env linux/.bash_env
    verify_link .bash_comp linux/.bash_comp
    verify_link .gitconfig common/.gitconfig
    verify_link .gitignore common/.gitignore
    verify_link .gitattributes common/.gitattributes
    verify_link .git-templates common/.git-templates
    verify_link .editorconfig common/.editorconfig
    verify_link .tioconfig common/.tioconfig
    verify_link .tmux.conf common/.tmux.conf
    verify_link .config/tmux/weather.sh common/tmux/weather.sh
    verify_link .config/ghostty/config common/ghostty/config
    verify_link .config/starship.toml common/.starship.toml
    if [ "$vim_has_lsp" -eq 1 ] || [ "$nvim_installed" -eq 1 ]; then
        verify_link .vimrc common/.vimrc
        verify_link .vim common/.vim
    fi
    if [ "$nvim_installed" -eq 1 ]; then
        verify_link .config/nvim/init.vim common/.nvimrc
    fi
}

verify_bashrc() {
    local bashrc="$TMP_HOME/.bashrc"
    local sentinel count
    if [ ! -f "$bashrc" ]; then
        fail ".bashrc was not created"
        return 0
    fi
    sentinel=$(grep -m1 -v '^[[:space:]]*$' linux/.bashrc)
    count=$(grep -cF "$sentinel" "$bashrc" || true)
    if [ "$count" -ne 1 ]; then
        fail ".bashrc sentinel appears $count times, expected 1"
        return 0
    fi
    echo "OK: .bashrc contains repo sentinel exactly once"
}

if ! HOME="$TMP_HOME" CONFIGS_NONINTERACTIVE=1 CONFIGS_SKIP_PKGS=1 CONFIGS_SKIP_PLUGINS=1 bash linux/setup.sh; then
    fail "linux/setup.sh first run failed"
fi
verify_bashrc
verify_links

if ! HOME="$TMP_HOME" bash linux/setup.sh --non-interactive --skip-pkgs --skip-plugins; then
    fail "linux/setup.sh second run failed"
fi
verify_bashrc
verify_links

if ! HOME="$TMP_HOME" bash -i -c 'exit'; then
    fail "interactive bash smoke test failed"
else
    echo "OK: interactive bash exits 0"
fi

if [ "$nvim_installed" -eq 1 ]; then
    if ! HOME="$TMP_HOME" nvim --headless '+qa'; then
        fail "nvim smoke test failed"
    else
        echo "OK: nvim --headless exits 0"
    fi
fi

if [ "$failures" -gt 0 ]; then
    echo "linux verification failed with $failures error(s)" >&2
    exit 1
fi
echo "OK: linux verification passed"

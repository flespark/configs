#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd "$SCRIPT_DIR/.." && pwd -P)
cd "$REPO_ROOT"

FORMAT_FILES=(
    darwin/brew.pkglist
    darwin/brew.casklist
    linux/apt.pkglist
    common/pnpm.pkglist
)

CHECK_PNPM=0
CHECK_BREW=0
CHECK_APT=0
errors=0

usage() {
    cat <<'EOF'
Usage: tests/verify-pkglists.sh [--check-pnpm] [--check-brew] [--check-apt]

Always checks formatting of:
  darwin/brew.pkglist, darwin/brew.casklist, linux/apt.pkglist, common/pnpm.pkglist

Optional checks:
  --check-pnpm   verify every package in common/pnpm.pkglist exists on npm
  --check-brew   tap custom taps, then verify every brew formula and cask exists
  --check-apt    verify every package in linux/apt.pkglist via apt-cache
EOF
}

fail() {
    echo "ERROR: $*" >&2
    errors=$((errors + 1))
}

while (($# > 0)); do
    case "$1" in
        --check-pnpm) CHECK_PNPM=1 ;;
        --check-brew) CHECK_BREW=1 ;;
        --check-apt) CHECK_APT=1 ;;
        -h|--help) usage; exit 0 ;;
        *)
            echo "ERROR: unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
    shift
done

check_file_format() {
    local file="$1"
    if [ ! -f "$file" ]; then
        fail "$file: file does not exist"
        return 0
    fi
    if [ ! -s "$file" ]; then
        fail "$file: file is empty"
        return 0
    fi

    local magic
    magic=$(head -c 3 "$file" | od -An -tx1 | tr -d '[:space:]')
    if [ "$magic" = "efbbbf" ]; then
        fail "$file: contains UTF-8 BOM"
    fi
    if LC_ALL=C grep -q $'\r' "$file"; then
        fail "$file: contains CR (CRLF line endings)"
    fi
    magic=$(tail -c 1 "$file" | od -An -tx1 | tr -d '[:space:]')
    if [ "$magic" != "0a" ]; then
        fail "$file: does not end with a newline"
    fi

    local matches
    if matches=$(LC_ALL=C grep -n '^[[:space:]]*$' "$file"); then
        echo "  blank line(s) in $file:" >&2
        printf '%s\n' "$matches" | sed 's/^/    /' >&2
        errors=$((errors + 1))
    fi
    if matches=$(LC_ALL=C grep -nE '^[[:space:]]+|[[:space:]]+$' "$file"); then
        echo "  leading/trailing whitespace in $file:" >&2
        printf '%s\n' "$matches" | sed 's/^/    /' >&2
        errors=$((errors + 1))
    fi

    local dups
    dups=$(LC_ALL=C sort "$file" | uniq -d)
    if [ -n "$dups" ]; then
        echo "  duplicate entries in $file:" >&2
        printf '%s\n' "$dups" | sed 's/^/    /' >&2
        errors=$((errors + 1))
    fi
}

check_pnpm() {
    if ! command -v npm >/dev/null 2>&1; then
        fail "npm is not installed; cannot run --check-pnpm"
        return 0
    fi
    local pkg missing=0
    while IFS= read -r pkg; do
        [ -n "$pkg" ] || continue
        if ! npm view "$pkg" name >/dev/null 2>&1; then
            fail "missing npm package: $pkg"
            missing=$((missing + 1))
        fi
    done < common/pnpm.pkglist
    if [ "$missing" -gt 0 ]; then
        echo "pnpm: $missing package(s) missing from npm registry" >&2
    else
        echo "OK: all pnpm packages exist on npm registry"
    fi
}

check_brew() {
    if ! command -v brew >/dev/null 2>&1; then
        fail "brew is not installed; cannot run --check-brew"
        return 0
    fi
    export HOMEBREW_NO_AUTO_UPDATE=1
    local pkg cask tap installed_taps missing=0
    if ! installed_taps=$(brew tap 2>/dev/null); then
        fail "brew tap failed"
        return 0
    fi

    # Ensure custom taps referenced by formulas such as wader/tap/fq are tapped.
    while IFS= read -r pkg; do
        [ -n "$pkg" ] || continue
        case "$pkg" in
            */*/*)
                tap=${pkg%/*}
                if ! grep -Fxq "$tap" <<< "$installed_taps"; then
                    if brew tap "$tap"; then
                        installed_taps=$(brew tap 2>/dev/null)
                    else
                        fail "brew tap failed: $tap (required by $pkg)"
                    fi
                fi
                ;;
        esac
    done < darwin/brew.pkglist

    while IFS= read -r pkg; do
        [ -n "$pkg" ] || continue
        if ! brew info --formula "$pkg" >/dev/null 2>&1; then
            fail "missing brew formula: $pkg"
            missing=$((missing + 1))
        fi
    done < darwin/brew.pkglist

    while IFS= read -r cask; do
        [ -n "$cask" ] || continue
        if ! brew info --cask "$cask" >/dev/null 2>&1; then
            fail "missing brew cask: $cask"
            missing=$((missing + 1))
        fi
    done < darwin/brew.casklist

    if [ "$missing" -gt 0 ]; then
        echo "brew: $missing formula(s)/cask(s) missing or unavailable" >&2
    else
        echo "OK: all brew formulae and casks exist"
    fi
}

check_apt() {
    if ! command -v apt-cache >/dev/null 2>&1; then
        fail "apt-cache is not available; cannot run --check-apt"
        return 0
    fi
    local pkg missing=0
    while IFS= read -r pkg; do
        [ -n "$pkg" ] || continue
        if ! apt-cache show "$pkg" >/dev/null 2>&1; then
            fail "missing apt package: $pkg"
            missing=$((missing + 1))
        fi
    done < linux/apt.pkglist
    if [ "$missing" -gt 0 ]; then
        echo "apt: $missing package(s) missing" >&2
    else
        echo "OK: all apt packages are available"
    fi
}

for file in "${FORMAT_FILES[@]}"; do
    check_file_format "$file"
done

if [ "$errors" -gt 0 ]; then
    echo "pkglist formatting check failed with $errors error(s)" >&2
    exit 1
fi
echo "OK: pkglist formatting"

if [ "$CHECK_PNPM" -eq 1 ]; then
    check_pnpm
fi
if [ "$CHECK_BREW" -eq 1 ]; then
    check_brew
fi
if [ "$CHECK_APT" -eq 1 ]; then
    check_apt
fi

if [ "$errors" -gt 0 ]; then
    echo "package list verification failed with $errors error(s)" >&2
    exit 1
fi
echo "OK: package list verification passed"

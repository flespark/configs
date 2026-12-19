[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

# basic
export EDITOR=nvim
export PAGER=less
# less: -R keeps ANSI colors (git diff etc.), -i case-insensitive search;
# deliberately no -e/-E so paging to end-of-file never auto-quits —
# Ctrl+D at the bottom just stops, q exits.
export LESS='-iR'

# uv
export PATH="$HOME/.local/bin:$PATH"

# cache
export PATH="/opt/homebrew/opt/ccache/libexec:${PATH}"

# flutter
export PATH="$HOME/flutter/bin:${PATH}"

# texinfo
export PATH="/opt/homebrew/opt/texinfo/bin:${PATH}"

# homebrew: upstream GitHub source via a TUN proxy; the aliyun mirror is
# abandoned (brew.git data was incomplete there)
# export HOMEBREW_API_DOMAIN="https://mirrors.aliyun.com/homebrew-bottles/api"
# export HOMEBREW_BREW_GIT_REMOTE="https://mirrors.aliyun.com/homebrew/brew.git"
# export HOMEBREW_CORE_GIT_REMOTE="https://mirrors.aliyun.com/homebrew/homebrew-core.git"
# export HOMEBREW_BOTTLE_DOMAIN="https://mirrors.aliyun.com/homebrew/homebrew-bottles"

# never auto-check for updates when running brew
export HOMEBREW_NO_AUTO_UPDATE=1
# run brew cleanup automatically after install/upgrade (and periodically)
export HOMEBREW_INSTALL_CLEANUP=1

# java sdk
if /usr/libexec/java_home -v 17 >/dev/null 2>&1; then
    export JAVA_HOME=$(/usr/libexec/java_home -v 17)
    export PATH=$JAVA_HOME/bin:$PATH
fi

# android sdk
export ANDROID_HOME=/opt/homebrew/share/android-commandlinetools

export PATH=$PATH:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools



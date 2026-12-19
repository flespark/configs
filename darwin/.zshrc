HISTSIZE=5000
SAVEHIST=5000

setopt IGNORE_EOF

[ -f ~/.zsh_alias ] && source ~/.zsh_alias

# environment token save in single file
[ -f ~/.secret.env ] && source ~/.secret.env

# mask proxy under tun mode
# toggle_proxy on
# The following lines have been added by Docker Desktop to enable Docker CLI completions.
if [ -d "$HOME/.docker/completions" ]; then
    fpath=("$HOME/.docker/completions" $fpath)
fi
autoload -Uz compinit
compinit
# End of Docker CLI completions

# Keep emacs keybind explicitly, zsh change to vi keybind when grep vi in EDITOR
bindkey -e


# Added by Antigravity CLI installer
export PATH="$HOME/.local/bin:$PATH"

[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

# prompt: fallback PS1 synced from linux/.bashrc. starship (replacing
# powerline-go: better performance and shell compatibility) takes over
# when installed; its config is linked to ~/.config/starship.toml by the
# setup scripts.
PROMPT=$'%{\e[0;31m%}%T %{\e[32m%}%1~ %{\e[36m%}>%{\e[00m%}'

if command -v starship >/dev/null; then
    eval "$(starship init zsh)"
fi

# pnpm
export PNPM_HOME="$HOME/Library/pnpm"
export PNPM_BIN="$PNPM_HOME/bin"
case ":$PATH:" in
    *":$PNPM_BIN:"*) ;;
    *) export PATH="$PNPM_BIN:$PATH" ;;
esac
case ":$PATH:" in
    *":$PNPM_HOME:"*) ;;
    *) export PATH="$PNPM_HOME:$PATH" ;;
esac
# pnpm end

#!/usr/bin/env zsh

if [[ ! -o login ]]; then source "$HOME/.config/dotfiles/common.sh" zsh; fi

# Add Homebrew completions before Oh My Zsh runs compinit.
typeset -U path fpath
fpath=("$HOMEBREW_PREFIX/share/zsh/site-functions" "${fpath[@]}")
ZSH_THEME=""
export ZSH_DISABLE_COMPFIX=true
export ZSH="$HOME/.oh-my-zsh"
export ZSH_COMPDUMP="$HOME/.cache/.zcompdump"
# The kubectl plugin does nothing if kubectl isn't installed.
plugins=(docker git kubectl)
source "$ZSH/oh-my-zsh.sh"

eval "$(starship init zsh)"
eval "$(fzf --zsh)"

# Helpers linked by mise. zsh-work exists only with the work profile.
for _dotfiles_file in "$HOME"/.config/dotfiles/{zsh,zsh-work}/*.sh(N); do source "$_dotfiles_file"; done
unset _dotfiles_file

source "$HOMEBREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
source "$HOMEBREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
source "$DOTFILES_ROOT/conf/zsh/syntax-highlighting.sh"

if [[ -f "$HOME/.zshrc.local" ]]; then source "$HOME/.zshrc.local"; fi

#!/usr/bin/env zsh

if [[ ! -o login ]]; then source "$HOME/.config/dotfiles/common.sh" zsh; fi

# Add Homebrew completions before Oh My Zsh runs compinit.
typeset -U path fpath
fpath=("$HOMEBREW_PREFIX/share/zsh/site-functions" "${fpath[@]}")
ZSH_THEME=""
export ZSH_DISABLE_COMPFIX=true
export ZSH="$HOME/.oh-my-zsh"
export ZSH_COMPDUMP="$HOME/.cache/.zcompdump"
# These plugins do nothing if their tool isn't installed. argocd adds completions.
plugins=(argocd docker git kubectl)
source "$ZSH/oh-my-zsh.sh"

eval "$(starship init zsh)"
eval "$(fzf --zsh)"

# Helpers linked by mise.
for _dotfiles_file in "$HOME"/.config/dotfiles/zsh/*.sh(N); do source "$_dotfiles_file"; done
unset _dotfiles_file

source "$HOMEBREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
source "$HOMEBREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
source "$DOTFILES_ROOT/conf/zsh/syntax-highlighting.sh"

if [[ -f "$HOME/.zshrc.local" ]]; then source "$HOME/.zshrc.local"; fi

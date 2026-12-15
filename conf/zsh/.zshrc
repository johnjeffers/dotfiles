#!/usr/bin/env zsh

if [[ ! -o login ]]; then source "$HOME/.config/dotfiles/common.sh" zsh; fi

# Add Homebrew completions before Oh My Zsh runs compinit.
typeset -U path fpath
fpath=("$HOMEBREW_PREFIX/share/zsh/site-functions" "${fpath[@]}")
ZSH_THEME=""
export ZSH_DISABLE_COMPFIX=true
export ZSH="$HOME/.oh-my-zsh"
export ZSH_COMPDUMP="$HOME/.cache/.zcompdump"
plugins=(docker git)
if [[ "$DOTFILES_WORK" == true ]]; then plugins+=(kubectl); fi
source "$ZSH/oh-my-zsh.sh"

eval "$(starship init zsh)"
eval "$(fzf --zsh)"

source "$DOTFILES_ROOT/conf/zsh/functions/docker.sh"
source "$DOTFILES_ROOT/conf/zsh/functions/git.sh"
if [[ "$DOTFILES_WORK" == true ]]; then
  source "$DOTFILES_ROOT/conf/zsh/work/aliases.sh"
  source "$DOTFILES_ROOT/conf/zsh/work/aws.sh"
  source "$DOTFILES_ROOT/conf/zsh/work/kubernetes.sh"
fi

source "$HOMEBREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
source "$HOMEBREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
source "$DOTFILES_ROOT/conf/zsh/syntax-highlighting.sh"

if [[ -f "$HOME/.zshrc.local" ]]; then source "$HOME/.zshrc.local"; fi

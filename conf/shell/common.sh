# Shared by Bash and Zsh. The startup file passes the shell name.
# shellcheck shell=bash disable=SC1090,SC1091

DOTFILES_ROOT="$(readlink -f "$HOME/.config/dotfiles/common.sh")"
DOTFILES_ROOT="${DOTFILES_ROOT%/conf/shell/common.sh}"

HOMEBREW_PREFIX="${HOMEBREW_PREFIX:-/opt/homebrew}"
eval "$("$HOMEBREW_PREFIX/bin/brew" shellenv "$1")"
if [[ -f "$HOME/.cargo/env" ]]; then source "$HOME/.cargo/env"; fi

export GOPATH="${GOPATH:-$HOME/go}"
for _dotfiles_dir in "$GOPATH/bin" "$HOME/.local/bin"; do
  if [[ ":$PATH:" != *":$_dotfiles_dir:"* ]]; then PATH="$PATH:$_dotfiles_dir"; fi
done
unset _dotfiles_dir

# The work profile links this file.
if [[ -f "$HOME/.config/dotfiles/work.sh" ]]; then source "$HOME/.config/dotfiles/work.sh"; fi

if [[ $- == *i* ]]; then
  eval "$(mise activate "$1")"
else
  eval "$(mise activate "$1" --shims)"
fi

alias c='clear'
alias watch='watch '

alias dfsetup='/bin/sh "$DOTFILES_ROOT/setup.sh"'

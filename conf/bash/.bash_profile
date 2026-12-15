#!/usr/bin/env bash
# shellcheck disable=1090,1091

# Set up the shell for brew
eval "$(/opt/homebrew/bin/brew shellenv)"

[ -f "${HOME}/.bash_profile.local" ] && source "${HOME}/.bash_profile.local"

# Bash login shells don't read .bashrc automatically.
if [[ $- == *i* && -f "$HOME/.bashrc" ]]; then
  source "$HOME/.bashrc"
else
  if [[ -f "$HOME/.cargo/env" ]]; then . "$HOME/.cargo/env"; fi
  eval "$(mise activate bash --shims)"
fi

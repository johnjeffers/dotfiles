#!/usr/bin/env zsh
# shellcheck disable=1090,1091

# Set up the shell for brew.
eval "$(/opt/homebrew/bin/brew shellenv)"

[ -f "${HOME}/.zprofile.local" ] && source "${HOME}/.zprofile.local"

# Make tools available to login shells that don't read .zshrc.
eval "$(mise activate zsh --shims)"

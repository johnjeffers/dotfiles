#!/usr/bin/env zsh
# shellcheck disable=1090,1091

# Set up the shell for brew.
eval "$(/opt/homebrew/bin/brew shellenv)"

[ -f "${HOME}/.zprofile.local" ] && source "${HOME}/.zprofile.local"

# devsetup script
export PATH=/Users/john/dev/bin:$PATH
alias devsetup="/Volumes/git/inversoft/fusionauth-eng/fusionauth-developer/setup.sh"

# Make tools available to login shells that don't read .zshrc.
eval "$(mise activate zsh --shims)"

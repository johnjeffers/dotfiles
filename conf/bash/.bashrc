#!/usr/bin/env bash
# shellcheck disable=1090,1091
# I don't use bash much, but if I need to, let's have a nice looking prompt.

# MacOS warns you if you're using bash. Turn that off.
export BASH_SILENCE_DEPRECATION_WARNING=1

if [[ -f "$HOME/.cargo/env" ]]; then . "$HOME/.cargo/env"; fi
eval "$(mise activate bash)"
eval "$(starship init bash)"

if [[ -f "$HOME/.bashrc.local" ]]; then source "$HOME/.bashrc.local"; fi

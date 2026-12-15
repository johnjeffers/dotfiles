#!/usr/bin/env bash
# shellcheck disable=1090,1091

if ! shopt -q login_shell; then source "$HOME/.config/dotfiles/common.sh" bash; fi

export BASH_SILENCE_DEPRECATION_WARNING=1
eval "$(starship init bash)"

if [[ -f "$HOME/.bashrc.local" ]]; then source "$HOME/.bashrc.local"; fi

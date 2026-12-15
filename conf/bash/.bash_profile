#!/usr/bin/env bash
# shellcheck disable=1090,1091

source "$HOME/.config/dotfiles/common.sh" bash
if [[ -f "$HOME/.bash_profile.local" ]]; then source "$HOME/.bash_profile.local"; fi

# Bash login shells don't read .bashrc automatically.
if [[ $- == *i* && -f "$HOME/.bashrc" ]]; then source "$HOME/.bashrc"; fi

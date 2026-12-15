#!/usr/bin/env bash

function setup_starship() {
  apply_dotfiles \
    "${HOME}/Library/Fonts/MonacoNerdFont-Regular.ttf" \
    "${HOME}/Library/Fonts/MonacoNerdFontMono-Regular.ttf" \
    "${HOME}/.config/starship.toml"

  success "Configured starship"
}

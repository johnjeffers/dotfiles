#!/usr/bin/env bash

function setup_starship() {
  # Install fonts used by iTerm2/Starship.
  create_directory "${HOME}/Library/Fonts"
  local font
  for font in MonacoNerdFont-Regular.ttf MonacoNerdFontMono-Regular.ttf; do
    if file_missing "${HOME}/Library/Fonts/${font}"; then
      info "Installing font ${font}..."
      cp "${MYDIR}/fonts/${font}" "${HOME}/Library/Fonts"
    fi
  done

  apply_dotfiles "${HOME}/.config/starship.toml"

  success "Configured starship"
}

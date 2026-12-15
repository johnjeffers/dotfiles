#!/usr/bin/env bash

function setup_zsh() {
  apply_dotfiles "${HOME}/.zshrc" "${HOME}/.zprofile"
  apply_work_dotfiles "${HOME}/.zshrc.local" "${HOME}/.zprofile.local"

  success "Configured zsh"
}

#!/usr/bin/env bash

function setup_bash() {
  apply_dotfiles "${HOME}/.bashrc" "${HOME}/.bash_profile"
  apply_work_dotfiles "${HOME}/.bashrc.local" "${HOME}/.bash_profile.local"

  success "Configured bash"
}

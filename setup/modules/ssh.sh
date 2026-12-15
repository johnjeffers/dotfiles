#!/usr/bin/env bash

function setup_ssh() {
  apply_dotfiles "${HOME}/.ssh/config"
  apply_work_dotfiles "${HOME}/.ssh/config.local"

  success "Configured ssh"
}

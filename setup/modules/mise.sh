#!/usr/bin/env bash

function setup_mise() {
  local config_dir="${MISE_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/mise}/conf.d"
  apply_dotfiles "${config_dir}/10-dotfiles.toml"
  apply_work_dotfiles "${config_dir}/20-dotfiles-work.toml"

  mise install
  success "Configured mise"
}

#!/usr/bin/env bash

function setup_mise() {
  if command_missing mise; then
    fail "Cannot find mise! Run the brew module first."
  fi

  # Leave config.toml available for machine-specific settings.
  local config_dir="${MISE_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/mise}/conf.d"
  local work_src="${MYDIR}/conf/mise/tools.work.toml"
  local work_link="${config_dir}/20-dotfiles-work.toml"
  create_directory "${config_dir}"
  link_with_backup "${MYDIR}/conf/mise/tools.toml" "${config_dir}/10-dotfiles.toml"

  if [[ "${BREW_WORK}" == true ]]; then
    link_with_backup "${work_src}" "${work_link}"
  elif is_symlink "${work_link}" && [[ "$(readlink "${work_link}")" == "${work_src}" ]]; then
    unlink "${work_link}"
  fi

  mise install
  success "Configured mise"
}

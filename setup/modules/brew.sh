#!/usr/bin/env bash
# shellcheck disable=1091

setup_brew() {
  # Install brew if it's not already installed.
  if command_missing brew; then
    install_brew
  fi

  install_brewfiles
  success "Done with brew tasks\n"
}


function install_brew() {
  info "Installing brew"
  if ! /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; then
    fail "Unable to install brew"
  fi
  success "brew installed successfully"

  # Set up the shell init files and reload so brew is available for next steps.
  shell_init profile "eval \"\$(${BREWDIR}/bin/brew shellenv)\""
  reload_shell
}


function install_brewfiles() {
  local args=(install --no-upgrade)
  local brewfiles=(minimal)
  local brewfile
  if [[ "${VERBOSE}" == true ]]; then args+=(--verbose); fi
  if [[ "${BREW_BASE}" == true ]]; then brewfiles+=(base); fi
  if [[ "${BREW_HOME}" == true ]]; then brewfiles+=(home); fi
  if [[ "${BREW_WORK}" == true ]]; then brewfiles+=(work); fi

  for brewfile in "${brewfiles[@]}"; do
    info "\nInstalling ${brewfile} brewfile"
    brew bundle "${args[@]}" --file "${MYDIR}/brew/${brewfile}.brewfile"
  done
}

#!/usr/bin/env bash

function setup_iterm() {
  if app_installed iTerm; then
    run_local_mise bootstrap macos defaults apply --yes
    success "Configured iTerm2"
  else
    error "Cannot find iTerm2!"
  fi
}

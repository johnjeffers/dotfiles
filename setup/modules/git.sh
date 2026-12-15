#!/usr/bin/env bash

function setup_git() {
  run_local_mise run --skip-tools git
  success "Configured git"
}

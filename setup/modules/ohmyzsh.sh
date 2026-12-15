#!/usr/bin/env bash

function setup_ohmyzsh() {
  run_local_mise bootstrap repos apply --yes --skip-dirty
  success "Configured oh-my-zsh"
}

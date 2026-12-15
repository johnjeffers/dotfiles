#!/usr/bin/env zsh
# shellcheck disable=1071

### Path additions to support various things.

# Sublime Text
path+=("/Applications/Sublime Text.app/Contents/SharedSupport/bin")

# Go
export GOPATH=$HOME/go
path+=("$HOME/go/bin")

# Keep user-installed commands available after Homebrew's tools.
path+=("$HOME/.local/bin")

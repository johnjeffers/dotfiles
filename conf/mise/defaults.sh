#!/usr/bin/env bash
set -euo pipefail

# Both hooks exec this script, so their parent is the same mise process.
pending="${TMPDIR:-$HOME}/.dfsetup-defaults.$PPID"

if [[ "$1" == before ]]; then
  umask 077
  mise bootstrap macos defaults status --json |
    jq -c '
      .macos_defaults.entries[]
      | select(.domain == "com.apple.finder" or .domain == "com.apple.dock")
      | select(.state == "unset" or .state == "differs")
      | del(.current, .state)
    ' > "$pending"
  exit 0
fi

trap 'rm -f "$pending"' EXIT
[[ -s "$pending" ]] || exit 0

# Match the exact key, nested path and desired value, and restart each app once.
mise bootstrap macos defaults status --json |
  jq -r --slurpfile pending "$pending" '
    [.macos_defaults.entries[]
      | select(.state == "set")
      | del(.current, .state)
      | select(IN($pending[]))
      | .domain
    ] | unique[]
  ' |
  while IFS= read -r domain; do
    case "$domain" in
      com.apple.finder) killall Finder || true ;;
      com.apple.dock)   killall Dock || true ;;
    esac
  done

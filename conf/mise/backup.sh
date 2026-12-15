#!/usr/bin/env bash
set -euo pipefail

# Read the active targets from mise so the backup list follows both profiles
# and custom config paths. Git templates have their own backup policy.
action=${1:-backup}
mise dot status --json |
  jq --raw-output0 --arg root "$(pwd -P)" --arg action "$action" '
    .files[]
    | select(.origin.config == ($root + "/mise.toml") or .origin.config == ($root + "/mise.work.toml"))
    | select(.state == "differs")
    | select(.mode == "symlink" or (.mode == "copy" and $action == "backup"))
    | .target
  ' |
  while IFS= read -r -d '' target; do
    if [[ "$target" == \~/* ]]; then target="$HOME/${target#\~/}"; fi
    [[ -f "$target" && ! -L "$target" ]] || continue

    # A hidden sibling stays outside the SSH config.local* include glob.
    name="${target##*/}"
    backup=$(mktemp "${target%/*}/.${name#.}.$(date +%Y%m%d%H%M%S).XXXXXX")
    cp -p "$target" "$backup"
    echo "Backed up $target to $backup"
    if [[ "$action" == adopt ]]; then
      mise --no-hooks dot apply --yes --force "$target" </dev/null
    fi
  done

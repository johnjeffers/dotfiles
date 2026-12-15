#!/usr/bin/env bash
set -euo pipefail

# mise's pre-dotfiles hook sees the complete selection, even for a targeted
# apply. Keep one backup per distinct original across retries and --force.
mise dot status --json |
  jq --raw-output0 --arg root "$(pwd -P)" '
    (.files[], .edits[])
    | select(.origin.config_root == $root and .state != "applied")
    | .target // .path
  ' |
  while IFS= read -r -d '' target; do
    if [[ "$target" == \~/* ]]; then target="$HOME/${target#\~/}"; fi
    if [[ -L "$target" || ( -e "$target" && ! -f "$target" ) ]]; then
      echo "Refusing to replace $target. Move it aside first." >&2
      exit 1
    fi
    [[ -f "$target" ]] || continue

    # Keep backups out of SSH's config.local* include.
    name="${target##*/}"
    prefix="${target%/*}/.${name#.}"
    for previous in "$prefix".[0-9]*.??????; do
      if [[ -f "$previous" && ! -L "$previous" ]] && cmp -s "$target" "$previous"; then
        continue 2
      fi
    done
    backup=$(mktemp "$prefix.$(date +%Y%m%d%H%M%S).XXXXXX")
    cp -p "$target" "$backup"
    echo "Backed up $target to $backup"
  done

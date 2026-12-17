#!/usr/bin/env bash
set -euo pipefail

# Keep one backup per distinct original across retries and --force.
function backup() {
  local target=$1 name prefix previous copy
  if [[ "$target" == \~/* ]]; then target="$HOME/${target#\~/}"; fi
  if [[ -L "$target" || ( -e "$target" && ! -f "$target" ) ]]; then
    echo "Refusing to replace $target. Move it aside first." >&2
    exit 1
  fi
  [[ -f "$target" ]] || return 0

  # Keep backups out of SSH's config.local* include.
  name="${target##*/}"
  prefix="${target%/*}/.${name#.}"
  for previous in "$prefix".[0-9]*.??????; do
    if [[ -f "$previous" && ! -L "$previous" ]] && cmp -s "$target" "$previous"; then
      return 0
    fi
  done
  copy=$(mktemp "$prefix.$(date +%Y%m%d%H%M%S).XXXXXX")
  cp -p "$target" "$copy"
  echo "Backed up $target to $copy"
}

# Only setup.sh's bootstrap path applies Git settings alongside dotfiles.
if [[ ${DOTFILES_UPGRADE:-} == 1 ]] && ! mise bootstrap settings status git --missing >/dev/null; then
  backup "$HOME/.gitconfig"
fi

mise dot status --json |
  jq --raw-output0 --arg root "$(pwd -P)" '
    (.files[], .edits[])
    | select(.origin.config_root == $root and .state != "applied")
    | .target // .path
  ' |
  while IFS= read -r -d '' target; do backup "$target"; done

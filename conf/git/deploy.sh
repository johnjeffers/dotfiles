#!/usr/bin/env bash
set -euo pipefail

action=${1-apply}
case "$#:$action" in
  0:apply|1:apply|1:preview|1:status) ;;
  *) echo "Usage: mise run git [apply|preview|status]" >&2; exit 2 ;;
esac

for key in MY_NAME MY_EMAIL PUBLIC_NAME PUBLIC_EMAIL WORK_NAME WORK_EMAIL; do
  if [[ ! ${!key:-} =~ [^[:space:]] ]]; then
    echo "Set $key in .env before configuring Git. See .env.example." >&2
    exit 1
  fi
done

# Match repos opened via the physical volume as well as the ~/git symlink.
function repo_root() {
  local dir="$1"
  if [[ "$dir" == \~/* ]]; then dir="$HOME/${dir#\~/}"; fi
  if [[ "$dir" != /* || "$dir" == / ]]; then
    echo "Expected an absolute or home-relative repository path, got $dir" >&2
    return 1
  fi
  if [[ "$action" == apply ]]; then mkdir -p "$dir" || return 1; fi
  if [[ -d "$dir" ]]; then
    cd "$dir" && pwd -P
  else
    printf '%s\n' "${dir%/}"
  fi
}

MY_REPOS=$(repo_root "${MY_REPOS:-$HOME/git/personal}")
PUBLIC_REPOS=$(repo_root "${PUBLIC_REPOS:-$HOME/git/public}")
WORK_REPOS=$(repo_root "${WORK_REPOS:-$HOME/git/mycompany}")
export PUBLIC_REPOS WORK_REPOS
if [[ "$PUBLIC_REPOS" == "$WORK_REPOS" || "$MY_REPOS" == "$PUBLIC_REPOS" || "$MY_REPOS" == "$WORK_REPOS" ||
      "$PUBLIC_REPOS" -ef "$HOME" || "$WORK_REPOS" -ef "$HOME" ]]; then
  echo "Use different directories for personal, public and work repositories." >&2
  exit 1
fi

targets=("$HOME/.gitconfig" "$PUBLIC_REPOS/.gitconfig" "$WORK_REPOS/.gitconfig")
if [[ "$action" == status ]]; then
  exec mise -E git dot status --missing "${targets[@]}"
fi
if [[ "$action" == preview ]]; then
  exec mise --no-hooks -E git dot apply --dry-run "${targets[@]}"
fi

# Keep the originals in place until mise has rendered all three templates.
roles=(global public work)
backup=""
for i in "${!targets[@]}"; do
  target="${targets[i]}"
  if [[ -L "$target" || ( -e "$target" && ! -f "$target" ) ]]; then
    echo "Refusing to replace $target" >&2
    exit 1
  fi
  if [[ -f "$target" ]] && ! mise -E git dot status --missing "$target" >/dev/null; then
    if [[ -z "$backup" ]]; then
      state="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles"
      mkdir -p "$state"
      backup=$(mktemp -d "$state/git-$(date +%Y%m%d-%H%M%S)-XXXXXX")
      echo "Backing up changed Git files in $backup"
    fi
    cp -p "$target" "$backup/${roles[i]}.gitconfig"
  fi
done
mise --no-hooks -E git dot apply --yes "${targets[@]}"

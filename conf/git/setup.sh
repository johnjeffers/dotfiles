#!/usr/bin/env bash
set -euo pipefail

global="$HOME/.gitconfig"
old_personal=$(mise vars dotfiles_git_my_repos)
old_public=$(mise vars dotfiles_git_public_repos)
old_work=$(mise vars dotfiles_git_work_repos)
if [[ ${1:-} != --edit && -n "$old_personal" && -n "$old_public" && -n "$old_work" ]]; then
  exit 0
fi

function ask() {
  local answer
  while read -r -p "$1${2:+ [$2]}: " answer; do
    answer=${answer:-$2}
    if [[ -n "$answer" ]]; then
      printf '%s\n' "$answer"
      return
    fi
  done
  echo "Git setup cancelled." >&2
  return 1
}

function directory() {
  local dir
  dir=$(ask "$1 repositories" "$2") || return 1
  if [[ "$dir" == \~/* ]]; then dir="$HOME/${dir#*/}"; fi
  if [[ "$dir" != /* || "$dir" == *'*'* || "$dir" == *'?'* || "$dir" == *'['* ]]; then
    echo "Use an absolute path or ~/path without Git wildcards." >&2
    return 1
  fi
  printf '%s\n' "$dir"
}

# Suggest the first value found in the given Git files.
function ask_git() {
  local label=$1 key=$2 file current=''
  shift 2
  for file in "$@"; do
    current=$(git config --file "$file" --default '' --get "$key") || return 1
    if [[ -n "$current" ]]; then break; fi
  done
  ask "$label" "$current"
}

echo "Git setup will update your name and emails. Press Return to keep each default."
personal=$(directory Personal "${old_personal:-~/git/personal}")
public=$(directory Public "${old_public:-~/git/public}")
work=$(directory Work "${old_work:-~/git/mycompany}")

name=$(ask_git "Full name" user.name "$global")
email=$(ask_git "Personal and public email" user.email "$global")
# After a move, the new work directory has no email yet. Offer the previous one.
work_email=$(ask_git "Work email" user.email "$work/.gitconfig" ${old_work:+"$old_work/.gitconfig"})

# Match repositories on the underlying volume even when ~/git is a symlink.
mkdir -p "$personal" "$public" "$work"
personal=$(cd "$personal" && pwd -P)
public_root=$(cd "$public" && pwd -P)
work_root=$(cd "$work" && pwd -P)
if [[ "$work" -ef "$HOME" || "$personal/" == "$work_root/"* || "$public_root/" == "$work_root/"* ]]; then
  echo "Choose a work directory that doesn't contain personal or public repositories." >&2
  exit 1
fi

# Keep new identity fields outside the [user] section managed by mise.
if ! git config --file "$global" --get user.name >/dev/null ||
   ! git config --file "$global" --get user.email >/dev/null; then
  printf '\n[user]\n' >> "$global"
fi
git config --file "$global" --replace-all user.name "$name"
git config --file "$global" --replace-all user.email "$email"
git config --file "$work_root/.gitconfig" --replace-all user.email "$work_email"
git config --file "$work_root/.gitconfig" --unset-all user.name || [[ $? == 5 ]]

# Retire matching public/work includes. Git returns 5 when the key is absent.
for dir in "${old_public:-$public}" "${old_work:-$work}" "$public_root" "$work_root"; do
  for suffix in / '/**'; do
    git config --file "$global" --fixed-value --unset-all \
      "includeIf.gitdir/i:$dir$suffix.path" "$dir/.gitconfig" || [[ $? == 5 ]]
  done
done
git config --file "$global" --add "includeIf.gitdir/i:$work_root/.path" "$work_root/.gitconfig"

mise vars dotfiles_git_my_repos="$personal" dotfiles_git_public_repos="$public_root" dotfiles_git_work_repos="$work_root"

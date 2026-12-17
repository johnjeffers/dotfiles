#!/usr/bin/env bash
set -euo pipefail

global="$HOME/.gitconfig"
personal=$(mise vars dotfiles_git_my_repos)
public=$(mise vars dotfiles_git_public_repos)
work=$(mise vars dotfiles_git_work_repos)

function value() {
  git config --file "$1" --default "${3:-}" --get "$2"
}

# Saved paths can outlive either Git config.
name=$(value "$global" user.name)
email=$(value "$global" user.email)
work_email=''
if [[ -n "$work" ]]; then work_email=$(value "$work/.gitconfig" user.email); fi
if [[ ${1:-} != --edit && -d "$personal" && -d "$public" && -d "$work" &&
      -n "$name" && -n "$email" && -n "$work_email" ]] &&
   git config --file "$global" --fixed-value --get "includeIf.gitdir/i:$work/.path" "$work/.gitconfig" >/dev/null; then
  exit 0
fi

function ask() {
  local answer=''
  until [[ -n "$answer" ]]; do
    read -r -p "$1${2:+ [$2]}: " answer || { echo "Git setup cancelled." >&2; return 1; }
    answer=${answer:-$2}
  done
  printf '%s\n' "$answer"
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

echo "Git setup will update your name and emails. Press Return to keep each default."
old_work=$work
personal=$(directory Personal "${personal:-~/git/personal}")
public=$(directory Public "${public:-~/git/public}")
work=$(directory Work "${work:-~/git/mycompany}")
name=$(ask "Full name" "$name")
email=$(ask "Personal and public email" "$email")
# When moving, prefer an existing email at the destination.
if [[ "$work" != "$old_work" ]]; then work_email=$(value "$work/.gitconfig" user.email "$work_email"); fi
work_email=$(ask "Work email" "$work_email")

# Match repositories on the underlying volume even when ~/git is a symlink.
mkdir -p "$personal" "$public" "$work"
personal=$(cd "$personal" && pwd -P)
public=$(cd "$public" && pwd -P)
work=$(cd "$work" && pwd -P)
if [[ "$work" -ef "$HOME" || "$personal/" == "$work/"* || "$public/" == "$work/"* ]]; then
  echo "Choose a work directory that doesn't contain personal or public repositories." >&2
  exit 1
fi

git config --file "$global" --replace-all user.name "$name"
git config --file "$global" --replace-all user.email "$email"
git config --file "$work/.gitconfig" --replace-all user.email "$work_email"
git config --file "$work/.gitconfig" --unset-all user.name || [[ $? == 5 ]]

# Put our include after the default email. Leave unrelated includes alone.
for dir in "$old_work" "$work"; do
  [[ -n "$dir" ]] || continue
  git config --file "$global" --fixed-value --unset-all "includeIf.gitdir/i:$dir/.path" "$dir/.gitconfig" || [[ $? == 5 ]]
done
git config --file "$global" --add "includeIf.gitdir/i:$work/.path" "$work/.gitconfig"

mise vars dotfiles_git_my_repos="$personal" dotfiles_git_public_repos="$public" dotfiles_git_work_repos="$work"

#!/usr/bin/env bash
set -euo pipefail

global="$HOME/.gitconfig"
work=$(mise vars dotfiles_git_work_repos)

function value() {
  git config --file "$1" --default '' --get "$2"
}

name=$(value "$global" user.name)
email=$(value "$global" user.email)
work_email=''
if [[ -n "$work" ]]; then work_email=$(value "$work/.gitconfig" user.email); fi
if [[ ${1:-} != --edit && -d "$work" && -n "$name" && -n "$email" && -n "$work_email" ]] &&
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

echo "Git setup will update your name and emails. Press Return to keep each default."
old_work=$work
work=$(ask "Work repositories" "${work:-~/git/mycompany}")
if [[ "$work" == \~/* ]]; then work="$HOME/${work#*/}"; fi
if [[ "$work" != /* ]]; then echo "Use an absolute path or ~/path." >&2; exit 1; fi
name=$(ask "Full name" "$name")
email=$(ask "Personal and public email" "$email")
work_email=$(ask "Work email" "$work_email")

# Match repositories on the underlying volume even when ~/git is a symlink.
mkdir -p "$work"
work=$(cd "$work" && pwd -P)
# Keep the work email out of these. The last two are [bootstrap.directories] in mise.toml.
for dir in "$HOME" "$HOME/git" "$HOME/git/johnjeffers" "$HOME/git/public"; do
  if [[ -d "$dir" && "$(cd "$dir" && pwd -P)/" == "$work/"* ]]; then
    echo "The work directory can't be or contain $dir." >&2
    exit 1
  fi
done

git config --file "$global" --replace-all user.name "$name"
git config --file "$global" --replace-all user.email "$email"
git config --file "$work/.gitconfig" --replace-all user.email "$work_email"

# Put our include after the default email. Leave unrelated includes alone.
for dir in "$old_work" "$work"; do
  [[ -n "$dir" ]] || continue
  git config --file "$global" --fixed-value --unset-all "includeIf.gitdir/i:$dir/.path" "$dir/.gitconfig" || [[ $? == 5 ]]
done
git config --file "$global" --add "includeIf.gitdir/i:$work/.path" "$work/.gitconfig"

mise vars dotfiles_git_work_repos="$work"

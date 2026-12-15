#!/usr/bin/env zsh

# Cleans up local git branches that have been removed from the remote, excluding the main branch.
alias git-branch-cleanup='git fetch --prune && git branch -vv | awk '\''/: gone]/{print $1}'\'' | grep -v '\''^main$'\'' | xargs git branch -D'

# Update only clean branches with an upstream, including linked worktrees.
git-pull-dirs() {
  local marker dir changes
  local failed=0
  while IFS= read -r -d '' marker; do
    dir="${marker:h}"
    git -C "$dir" rev-parse --verify --quiet '@{upstream}' >/dev/null 2>&1 || continue
    changes=$(git -C "$dir" status --porcelain) || return
    if [[ -n "$changes" ]]; then
      echo "Skipping $dir (local changes)"
      continue
    fi
    echo "Updating $dir"
    git -C "$dir" pull --ff-only || failed=1
  done < <(find "$PWD" -name '*terraform*' -prune -o -name .git -prune -print0)
  return "$failed"
}

git-pretty-log() {
  local format='%C(always,yellow)%h%C(reset) %C(always,green)%ar%C(reset){%C(always,bold blue)%an%C(reset){%C(always,red)%d%C(reset) %s'
  git log --graph --pretty="tformat:$format" "$@" |
    column -t -s '{' |
    less -XRS --quit-if-one-screen
}

#!/usr/bin/env zsh

# Cleans up local git branches that have been removed from the remote, excluding the main branch.
alias git-branch-cleanup='git fetch --prune && git branch -vv | awk '\''/: gone]/{print $1}'\'' | grep -v '\''^main$'\'' | xargs git branch -D'

git-pretty-log() {
  local format='%C(always,yellow)%h%C(reset) %C(always,green)%ar%C(reset){%C(always,bold blue)%an%C(reset){%C(always,red)%d%C(reset) %s'
  git log --graph --pretty="tformat:$format" "$@" |
    column -t -s '{' |
    less -XRS --quit-if-one-screen
}

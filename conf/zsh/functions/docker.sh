#!/usr/bin/env zsh

# Let Docker ask for confirmation. Leave volumes alone.
docker-purge() {
  docker system prune --all
}

dockerhub-tags() {
  if (( $# < 2 || $# > 3 )); then
    echo "Usage: dockerhub-tags <namespace> <image> [filter]" >&2
    return 1
  fi

  local url="https://hub.docker.com/v2/namespaces/$1/repositories/$2/tags?page_size=100" page
  while [[ -n "$url" ]]; do
    page=$(curl -fsSL -- "$url") || return
    jq -r --arg filter "${3:-}" '.results[].name | select(test($filter; "i"))' <<< "$page" || return
    url=$(jq -r '.next // empty' <<< "$page") || return
  done
}

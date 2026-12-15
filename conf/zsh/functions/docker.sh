#!/usr/bin/env zsh

# Prune unused resources, including named volumes, without prompting.
docker-purge() {
  docker container prune -f
  docker image prune -f -a
  docker volume prune -f -a
  docker builder prune -f
  docker system prune -f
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

#!/bin/sh
set -eu

# Use this checkout's profiles even when called from another mise project.
cd -P "$(dirname "$0")"
unset MISE_ENV

# On a new Mac, Homebrew may not be on PATH until the shell files are linked.
if ! command -v brew >/dev/null; then
  export PATH="/opt/homebrew/bin:$PATH"
fi

case " $* " in
  *" --dry-run "*|*" -n "*|*" --help "*|*" -h "*)
    if ! command -v brew >/dev/null; then echo "Setup would install Homebrew."; fi
    if ! command -v mise >/dev/null; then
      echo "Setup would run 'brew install mise'. Further preview requires mise."
      exit 0
    fi ;;
  *)
    if ! command -v brew >/dev/null; then
      echo "Installing Homebrew..."
      installer=$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)
      /bin/bash -c "$installer"
      if ! command -v brew >/dev/null; then
        echo "Homebrew installation did not provide /opt/homebrew/bin/brew." >&2
        exit 1
      fi
    fi
    if ! command -v mise >/dev/null; then brew install mise; fi ;;
esac

case "${1:-}" in
  git|dock:clear|hostname|touch-id)
    # mise reads flags such as --dry-run before the task name.
    task=$1
    shift
    exec mise run "$@" "$task" ;;
  dot) exec mise "$@" ;;
esac

export DOTFILES_UPGRADE=1
exec mise bootstrap --upgrade "$@"

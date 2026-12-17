#!/bin/sh
set -eu

case "${1:-}" in
  -h|--help)
    cat <<'EOF'
Usage
  ./setup.sh [command] [options]   From this checkout
  dfsetup [command] [options]      From anywhere after setup

With no arguments, install or update software, apply dotfiles and profiles,
and enable the macOS firewall if it's off (requires administrator privileges).

Commands
  git                    Review your Git name, emails and repository directories
  dot status             Check dotfiles for changes and conflicts
  dot apply              Apply dotfiles
  firewall status        Check the macOS firewall
  hostname               Rename this Mac
  touch-id               Enable Touch ID for sudo
  dock:clear             Ask before removing all pinned apps from the Dock
  unapply work           Remove work links after deselecting the work profile

Options
  -h, --help             Show this help
  -n, --dry-run          Preview changes
  --only packages,tools  Update software only
  --skip-dirty           Leave modified repositories alone
  -E <profiles>          Select profiles, e.g. dfsetup -E work,desktop

Profiles (save your selection in .miserc.local.toml)
  work                   Add work tools, shell helpers and OrbStack SSH settings
  desktop                Apply macOS preferences and restart Finder and the Dock
EOF
    exit 0 ;;
esac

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

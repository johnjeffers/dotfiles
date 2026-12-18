#!/bin/sh
set -eu

case "${1:-}" in
  -h|--help)
    cat <<'EOF'
Usage
  ./setup.sh [command] [options]   From this checkout
  dfsetup [command] [options]      From anywhere after setup

Full setup updates software, dotfiles and macOS preferences. It enables the
firewall and Touch ID for sudo if needed (requires administrator privileges).

Inspect setup
  status                 Compare this Mac with the setup configuration
  status --missing       Show status and exit 1 if any checked item differs
  status --last-applied  Show the last successful bootstrap run
  plan                   Preview package installs, firewall changes and hooks
  settings status git    Check shared Git settings separately from status
  packages status        Check the configured Homebrew formulae and casks
  dot status             Check dotfiles for changes and conflicts
  macos defaults status  Check macOS preferences
  firewall status        Check the macOS firewall

Commands
  git                    Review your Git name, emails and repository directories
  dot apply              Apply dotfiles
  hostname               Rename this Mac
  dock:clear             Ask before removing all pinned apps from the Dock
  unapply work           Remove work links after deselecting the work profile

Options
  -h, --help             Show this help
  -n, --dry-run          Preview the full setup, including dotfiles and tools
  --only packages,tools  Update software only
  -E work                Add work tools, shell helpers and OrbStack SSH settings
EOF
    exit 0 ;;
esac

# Use this checkout's profiles even when called from another mise project.
cd -P "$(dirname "$0")"
unset MISE_ENV

# On a new Mac, Homebrew may not be on PATH until the shell files are linked.
command -v brew >/dev/null || export PATH="/opt/homebrew/bin:$PATH"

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
  git|dock:clear|hostname)
    # mise reads flags such as --dry-run before the task name.
    task=$1
    shift
    exec mise run "$@" "$task" ;;
  dot) exec mise "$@" ;;
  packages)
    case "${2:-}" in upgrade|up) exec mise bootstrap "$@" --yes ;; esac ;;
esac

DOTFILES_UPGRADE=1 exec mise bootstrap "$@"

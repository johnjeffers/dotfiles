# Shared by Bash and Zsh. The startup file passes the shell name.
# shellcheck shell=bash disable=SC1090,SC1091

DOTFILES_ROOT="$(readlink -f "$HOME/.config/dotfiles/common.sh")"
DOTFILES_ROOT="${DOTFILES_ROOT%/conf/shell/common.sh}"

HOMEBREW_PREFIX="${HOMEBREW_PREFIX:-/opt/homebrew}"
eval "$("$HOMEBREW_PREFIX/bin/brew" shellenv "$1")"
if [[ -f "$HOME/.cargo/env" ]]; then source "$HOME/.cargo/env"; fi

export GOPATH="${GOPATH:-$HOME/go}"
for _dotfiles_dir in "/Applications/Sublime Text.app/Contents/SharedSupport/bin" "$GOPATH/bin" "$HOME/.local/bin"; do
  if [[ ":$PATH:" != *":$_dotfiles_dir:"* ]]; then PATH="$PATH:$_dotfiles_dir"; fi
done
unset _dotfiles_dir

# The deployed link selects the work profile, independent of the current project.
DOTFILES_WORK=false
if [[ "$HOME/.config/dotfiles/work.sh" -ef "$DOTFILES_ROOT/conf/shell/work.sh" ]]; then
  # Read by .zshrc when selecting the work plugins and helpers.
  # shellcheck disable=SC2034
  DOTFILES_WORK=true
  source "$HOME/.config/dotfiles/work.sh"
fi

if [[ $- == *i* ]]; then
  eval "$(mise activate "$1")"
else
  eval "$(mise activate "$1" --shims)"
fi

alias c='clear'
alias watch='watch '

unalias swup 2>/dev/null || true
swup() {
  if (( $# > 1 )) || [[ $# == 1 && "$1" != --dry-run ]]; then
    echo "Usage: swup [--dry-run]" >&2
    return 2
  fi
  MISE_TASK_RUN_AUTO_INSTALL=false mise -C "$DOTFILES_ROOT" run "$@" update
}

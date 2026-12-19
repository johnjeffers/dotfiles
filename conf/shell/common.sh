# Shared by Bash and Zsh. The startup file passes the shell name.
# shellcheck shell=bash disable=SC1090,SC1091

DOTFILES_ROOT="$(readlink -f "$HOME/.config/dotfiles/common.sh")"
DOTFILES_ROOT="${DOTFILES_ROOT%/conf/shell/common.sh}"

HOMEBREW_PREFIX="${HOMEBREW_PREFIX:-/opt/homebrew}"
eval "$("$HOMEBREW_PREFIX/bin/brew" shellenv "$1")"

export GOPATH="${GOPATH:-$HOME/go}"
# libpq is keg-only, so Homebrew doesn't link psql into its bin.
for _dotfiles_dir in "$GOPATH/bin" "$HOME/.local/bin" "$HOMEBREW_PREFIX/opt/libpq/bin"; do
  if [[ ":$PATH:" != *":$_dotfiles_dir:"* ]]; then PATH="$PATH:$_dotfiles_dir"; fi
done
unset _dotfiles_dir

# Setup that other tools install, if present.
for _dotfiles_file in "$HOME/.cargo/env" "$HOME/.aws/aws.sh" "$HOME/.orbstack/shell/init.$1" \
  "$HOME/google-cloud-sdk/path.$1.inc" "$HOME/google-cloud-sdk/completion.$1.inc"; do
  if [[ -f "$_dotfiles_file" ]]; then source "$_dotfiles_file"; fi
done
unset _dotfiles_file

if [[ $- == *i* ]]; then
  eval "$(mise activate "$1")"
else
  eval "$(mise activate "$1" --shims)"
fi

alias c='clear'
alias watch='watch '

alias dfsetup='/bin/sh "$DOTFILES_ROOT/setup.sh"'

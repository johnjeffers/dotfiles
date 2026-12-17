# Loaded by common.sh only on machines with the work profile.
# shellcheck shell=bash disable=SC1090,SC1091

if [[ -f "$HOME/.aws/aws.sh" ]]; then source "$HOME/.aws/aws.sh"; fi
if [[ -f "$HOME/.orbstack/shell/init.$1" ]]; then source "$HOME/.orbstack/shell/init.$1"; fi

if [[ "$1" == zsh ]]; then
  if [[ -f "$HOME/google-cloud-sdk/path.zsh.inc" ]]; then source "$HOME/google-cloud-sdk/path.zsh.inc"; fi
  if [[ -f "$HOME/google-cloud-sdk/completion.zsh.inc" ]]; then source "$HOME/google-cloud-sdk/completion.zsh.inc"; fi
  if [[ -d "$HOMEBREW_PREFIX/opt/libpq/bin" ]]; then export PATH="$HOMEBREW_PREFIX/opt/libpq/bin:$PATH"; fi
fi

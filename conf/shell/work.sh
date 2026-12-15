# Loaded by common.sh only on machines with the work profile.
# shellcheck shell=bash disable=SC1090,SC1091

if [[ ":$PATH:" != *":$HOME/dev/bin:"* ]]; then export PATH="$HOME/dev/bin:$PATH"; fi
alias devsetup="/Volumes/git/inversoft/fusionauth-eng/fusionauth-developer/setup.sh"

if [[ -f "$HOME/.aws/aws.sh" ]]; then source "$HOME/.aws/aws.sh"; fi
source "$HOME/.orbstack/shell/init.$1" 2>/dev/null || :

if [[ "$1" == zsh ]]; then
  if [[ -f "$HOME/google-cloud-sdk/path.zsh.inc" ]]; then source "$HOME/google-cloud-sdk/path.zsh.inc"; fi
  if [[ -f "$HOME/google-cloud-sdk/completion.zsh.inc" ]]; then source "$HOME/google-cloud-sdk/completion.zsh.inc"; fi
  export PATH="$HOMEBREW_PREFIX/opt/libpq/bin:$PATH"
fi

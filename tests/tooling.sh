#!/usr/bin/env bash
# Run with /bin/bash to cover the Bash version on a new Mac.
set -euo pipefail

cd "$(dirname "$0")/.."
mise_bin=$(type -P mise)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tmp=$(cd "$tmp" && pwd -P)
repo="$tmp/dotfiles test"
mkdir -p "$repo/conf/zsh/configs" "$tmp/bin" "$tmp/home/.config/mise"
cp -R setup.sh setup brew mise.toml "$repo/"
cp -R conf/mise "$repo/conf/"
cp conf/zsh/configs/3-aliases.sh "$repo/conf/zsh/configs/"
touch "$repo/.first_run"

# Stub installs and upgrades and keep user config out of the test.
export HOME="$tmp/home" PATH="$tmp/bin:/usr/bin:/bin" TERM=xterm
unset XDG_CONFIG_HOME MISE_CONFIG_DIR
cat > "$tmp/bin/brew" <<'SH'
#!/bin/sh
echo "${0##*/} $*" >> "$HOME/log"
SH
chmod +x "$tmp/bin/brew"
ln -s brew "$tmp/bin/mise"
cd "$HOME"
echo '[settings]' > .config/mise/config.toml
shared=.config/mise/conf.d/10-dotfiles.toml
work=.config/mise/conf.d/20-dotfiles-work.toml

echo 'BREW_WORK=true' > "$repo/.env"
/bin/bash "$repo/setup.sh" --only brew,mise
diff -u - log <<EOF
brew bundle install --no-upgrade --file $repo/brew/minimal.brewfile
brew bundle install --no-upgrade --file $repo/brew/work.brewfile
mise install
EOF
[[ "$(readlink "$shared")" == "$repo/conf/mise/tools.toml" ]]
[[ "$(readlink "$work")" == "$repo/conf/mise/tools.work.toml" ]]

echo 'BREW_WORK=false' > "$repo/.env"
/bin/bash "$repo/setup.sh" --only mise
[[ -L "$shared" && ! -L "$work" ]]
ln -s "$HOME/.config/mise/config.toml" "$work"
/bin/bash "$repo/setup.sh" --only mise
[[ "$(readlink "$work")" == "$HOME/.config/mise/config.toml" ]]
[[ "$(cat .config/mise/config.toml)" == '[settings]' ]]

# An existing shell may still have the old alias when .zshrc is reloaded.
: > log
/bin/zsh -efc '
  alias swup=false
  MYDIR="$1/conf/zsh"
  source "$MYDIR/configs/3-aliases.sh"
  swup --dry-run
  swup
  if swup --dry-run extra 2>/dev/null; then exit 1; fi
' zsh "$repo"
diff -u - log <<EOF
mise -C $repo run --dry-run update
mise -C $repo run update
EOF

# Exercise the real task runner with only the stubs on its package manager PATH.
mkdir "$tmp/runner"
env -i HOME="$tmp/runner" PATH="$PATH" MISE_OFFLINE=1 "$mise_bin" -C "$repo" run update
diff -u - "$tmp/runner/log" <<EOF
brew upgrade --formula
mise upgrade --global
EOF

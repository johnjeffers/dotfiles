#!/usr/bin/env bash
# Run with /bin/bash to cover the Bash version on a new Mac.
set -euo pipefail

cd "$(dirname "$0")/.."
mise_bin=$(type -P mise)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tmp=$(cd "$tmp" && pwd -P)
repo="$tmp/dotfiles test"
mkdir -p "$repo" "$tmp/bin" "$tmp/home/.config/mise"
cp -R setup.sh setup brew conf fonts mise.toml mise.work.toml "$repo/"
touch "$repo/.first_run"

# Stub installs and upgrades and keep user config out of the test.
export HOME="$tmp/home" PATH="$tmp/bin:/usr/bin:/bin" TERM=xterm
unset XDG_CONFIG_HOME MISE_CONFIG_DIR MISE_ENV
export mise_bin
cat > "$tmp/bin/brew" <<'SH'
#!/bin/sh
if [ "${0##*/}" = mise ] && { [ "$1" = dot ] || [ "$1" = -E ]; }; then
  exec env -i HOME="$HOME" PATH="$PATH" MISE_OFFLINE=1 MISE_ENV="${MISE_ENV:-}" \
    MISE_CONFIG_DIR="${MISE_CONFIG_DIR:-$HOME/.config/mise}" "$mise_bin" "$@"
fi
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
[[ ! -e .zshrc && ! -e .ssh/config ]]

# Only the selected module should deploy. Preserve existing regular files.
echo 'original' > .zshrc
/bin/bash "$repo/setup.sh" --only zsh
[[ "$(cat .zshrc.[0-9]*)" == original ]]
[[ "$(readlink .zshrc)" == "$repo/conf/zsh/.zshrc" ]]
[[ "$(readlink .zprofile.local)" == "$repo/conf/zsh/.zprofile.work" ]]
[[ ! -e .bashrc && ! -e .ssh/config ]]

mkdir .ssh
echo 'original ssh' > .ssh/config.local
/bin/bash "$repo/setup.sh" --only bash,zsh,ssh,starship
[[ "$(cat .ssh/.config.local.[0-9]*)" == 'original ssh' ]]
[[ "$(readlink .ssh/config.local)" == "$repo/conf/ssh/config.work" ]]
[[ "$(readlink .config/starship.toml)" == "$repo/conf/starship/starship.toml" ]]
cmp Library/Fonts/MonacoNerdFont-Regular.ttf "$repo/fonts/MonacoNerdFont-Regular.ttf"
(cd "$repo" && mise -E work dot status --missing >/dev/null)

echo 'BREW_WORK=false' > "$repo/.env"
/bin/bash "$repo/setup.sh" --only mise,bash,zsh,ssh,starship
[[ -L "$shared" && ! -L "$work" ]]
for overlay in .bashrc.local .bash_profile.local .zshrc.local .zprofile.local .ssh/config.local; do
  [[ ! -L "$overlay" ]]
done
(cd "$repo" && mise dot status --missing >/dev/null)
echo 'personal' > .zshrc.local
ln -s "$HOME/.config/mise/config.toml" "$work"
/bin/bash "$repo/setup.sh" --only mise,zsh
[[ "$(cat .zshrc.local)" == personal ]]
[[ "$(readlink "$work")" == "$HOME/.config/mise/config.toml" ]]
[[ "$(cat .config/mise/config.toml)" == '[settings]' ]]

MISE_CONFIG_DIR="$HOME/custom config" /bin/bash "$repo/setup.sh" --only mise
[[ "$(readlink 'custom config/conf.d/10-dotfiles.toml')" == "$repo/conf/mise/tools.toml" ]]

# A missing source must not strand a pre-existing file under its backup name.
mv .config/starship.toml .config/previous-link
echo 'personal prompt' > .config/starship.toml
mv "$repo/conf/starship/starship.toml" "$repo/conf/starship/missing"
if /bin/bash "$repo/setup.sh" --only starship > failed-apply.log 2>&1; then
  echo "Expected deployment to fail with a missing source" >&2
  exit 1
fi
[[ "$(cat .config/starship.toml)" == 'personal prompt' ]]
mv "$repo/conf/starship/missing" "$repo/conf/starship/starship.toml"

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

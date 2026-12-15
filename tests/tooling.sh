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
cp -R setup.sh setup brew conf fonts mise.toml mise.work.toml mise.git.toml "$repo/"
touch "$repo/.first_run"

# Stub installs and upgrades and keep user config out of the test.
export HOME="$tmp/home" PATH="$tmp/bin:/usr/bin:/bin" TERM=xterm
unset XDG_CONFIG_HOME MISE_CONFIG_DIR MISE_ENV
export mise_bin
cat > "$tmp/bin/brew" <<'SH'
#!/bin/sh
if [ "${0##*/}" = mise ]; then
  # macOS defaults can affect the logged-in user even with a temporary HOME.
  if [ "$1" = bootstrap ] && [ "$2" != repos ]; then set -- "$@" --dry-run; fi
  case "$1" in
    dot|-E|bootstrap|run)
      exec env -i HOME="$HOME" PATH="$PATH" MISE_OFFLINE=1 MISE_ENV="${MISE_ENV:-}" \
        GIT_ALLOW_PROTOCOL=file MISE_CONFIG_DIR="${MISE_CONFIG_DIR:-$HOME/.config/mise}" "$mise_bin" "$@"
      ;;
  esac
fi
echo "${0##*/} $*" >> "$HOME/log"
SH
cat > "$tmp/bin/curl" <<'SH'
#!/bin/sh
set -eu
test "$4" = https://packagecontrol.io/Package%20Control.sublime-package
echo download >> "$HOME/downloads"
echo package > "$3"
test ! -f "$HOME/fail-download"
SH
chmod +x "$tmp/bin/brew" "$tmp/bin/curl"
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

# Exercise a real clone without network access or a shell installer.
git init -q "$tmp/ohmyzsh"
echo original > "$tmp/ohmyzsh/oh-my-zsh.sh"
git -C "$tmp/ohmyzsh" add oh-my-zsh.sh
git -C "$tmp/ohmyzsh" -c user.name=Test -c user.email=test@example.org commit -qm initial
git config --file "$HOME/.gitconfig" "url.$tmp/ohmyzsh.insteadOf" https://github.com/ohmyzsh/ohmyzsh.git
cat > .config/mise/conf.d/unrelated.toml <<'EOF'
[bootstrap.repos]
"~/other" = { url = "https://github.com/ohmyzsh/ohmyzsh.git" }
[bootstrap.settings.macos.defaults."com.example.unrelated"]
OtherPreference = true
EOF
/bin/bash "$repo/setup.sh" --only ohmyzsh
[[ "$(cat .oh-my-zsh/oh-my-zsh.sh)" == original && ! -e .zshrc && ! -e other ]]
echo modified > .oh-my-zsh/oh-my-zsh.sh
/bin/bash "$repo/setup.sh" --only ohmyzsh
[[ "$(cat .oh-my-zsh/oh-my-zsh.sh)" == modified ]]

mkdir -p Applications/iTerm.app "Applications/Sublime Text.app"
/bin/bash "$repo/setup.sh" --only iterm > iterm.log 2>&1
grep -F "defaults write com.googlecode.iterm2 PrefsCustomFolder -string '$repo/conf/iterm'" iterm.log
if grep -q com.example.unrelated iterm.log; then exit 1; fi
[[ ! -e Library/Fonts && ! -e downloads ]]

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
for font in MonacoNerdFont-Regular.ttf MonacoNerdFontMono-Regular.ttf; do
  cmp "Library/Fonts/$font" "$repo/fonts/$font"
  [[ ! -L "Library/Fonts/$font" ]]
done

sublime="Library/Application Support/Sublime Text"
settings="$sublime/Packages/User"
package="$sublime/Installed Packages/Package Control.sublime-package"
license="$settings/Theme - Monokai Pro.sublime-settings"
[[ ! -e "$sublime" ]]
touch fail-download
if /bin/bash "$repo/setup.sh" --only sublime </dev/null > failed-download.log 2>&1; then
  echo "Expected a failed download to stop Sublime setup" >&2
  exit 1
fi
[[ ! -e "$package" && ! -e "$settings" ]]
[[ -z "$(find "$sublime/Installed Packages" -name '.package-control.*')" ]]
rm fail-download
mkdir -p "$settings"
echo personal > "$settings/Preferences.sublime-settings"
printf 'test@example.org\ntest-key\n' | /bin/bash "$repo/setup.sh" --only sublime
[[ "$(cat "$settings"/.Preferences.sublime-settings.[0-9]*)" == personal ]]
grep -q test-key "$license"
echo local > "$license"
/bin/bash "$repo/setup.sh" --only starship,sublime </dev/null
[[ "$(cat "$license")" == local && "$(cat "$package")" == package ]]
[[ "$(grep -c download downloads)" == 2 ]]
for source in "$repo"/conf/sublime/*.sublime-settings; do
  cmp "$source" "$settings/${source##*/}"
  [[ ! -L "$settings/${source##*/}" ]]
done
[[ "$(find "$settings" Library/Fonts -name '.*.[0-9]*' | wc -l)" -eq 1 ]]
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
env -i HOME="$tmp/runner" PATH="$PATH" MISE_OFFLINE=1 "$mise_bin" -C "$repo" bootstrap --only task --yes
[[ "$(cat "$tmp/runner/$package")" == package && ! -e "$tmp/runner/$license" ]]
env -i HOME="$tmp/runner" PATH="$PATH" MISE_OFFLINE=1 "$mise_bin" -C "$repo" run update
diff -u - "$tmp/runner/log" <<EOF
brew upgrade --formula
mise upgrade --global
EOF

# Git also works directly from mise, without the setup runner or its first-run prompts.
mkdir "$tmp/git home" "$tmp/git-bin" "$tmp/volume"
ln -s "$mise_bin" "$tmp/git-bin/mise"
export HOME="$tmp/git home" PATH="$tmp/git-bin:/usr/bin:/bin" MISE_OFFLINE=1
unset XDG_STATE_HOME MY_NAME MY_EMAIL PUBLIC_NAME PUBLIC_EMAIL WORK_NAME WORK_EMAIL
ln -s "$tmp/volume" "$HOME/git"
cd "$repo"
echo '[alias]' > "$HOME/.gitconfig"
if mise run git > "$tmp/missing.log" 2>&1; then
  echo "Expected missing Git identities to stop deployment" >&2
  exit 1
fi
[[ "$(cat "$HOME/.gitconfig")" == '[alias]' ]]
cat > .env <<'EOF'
MY_NAME="Personal Example"
MY_EMAIL=personal@example.org
MY_REPOS=~/git/personal
PUBLIC_NAME="Public Example"
PUBLIC_EMAIL=public@example.org
PUBLIC_REPOS="~/git/public repos"
WORK_NAME="Work Example"
WORK_EMAIL=work@example.org
WORK_REPOS="$HOME/git/work"
EOF
mise run git preview
[[ ! -d "$HOME/git/personal" && "$(cat "$HOME/.gitconfig")" == '[alias]' ]]
mise run git
mise run git status >/dev/null
[[ -d "$HOME/git/personal" && ! -e "$HOME/.zshrc" ]]
[[ "$(cat "$HOME"/.local/state/dotfiles/git-*/global.gitconfig)" == '[alias]' ]]
[[ "$(git config --global commit.gpgsign)" == true ]]
[[ "$(git config --global gpg.format)" == ssh ]]
[[ "$(git config --global --path user.signingkey)" == "$HOME/.ssh/id_ed25519.pub" ]]
[[ "$(git config --global push.autoSetupRemote)" == true ]]
[[ "$(git config --global fetch.prune)" == true ]]
[[ "$(git config --global url.git@github.com:.insteadOf)" == https://github.com/ ]]
for root in personal 'public repos' work; do
  project="$tmp/volume/$root/nested/project"
  git init -q "$project"
  [[ "$(git -C "$project" config user.email)" == "${root%% *}@example.org" ]]
  [[ "$(git -C "$HOME/git/$root/nested/project" config user.email)" == "${root%% *}@example.org" ]]
done
[[ "$(git -C "$project" config user.name)" == 'Work Example' ]]
/bin/bash "$repo/setup.sh" --only git
[[ "$(find "$HOME/.local/state/dotfiles" -name 'git-*' | wc -l)" -eq 1 ]]

#!/usr/bin/env bash
# Run with /bin/bash to cover the Bash version on a new Mac.
set -euo pipefail
cd "$(dirname "$0")/.."
mise_bin=$(type -P mise)
jq_bin=$(type -P jq)
starship_bin=$(type -P starship)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tmp=$(cd "$tmp" && pwd -P)
repo="$tmp/dotfiles test"
mkdir -p "$repo" "$tmp/bin" "$tmp/home/.config/mise"
cp -R Brewfile Brewfile.work conf fonts mise*.toml setup.sh "$repo/"
ln -s "$mise_bin" "$tmp/bin/mise"
ln -s "$jq_bin" "$tmp/bin/jq"

# Exercise the tools phase without downloading runtimes.
printf '[tools]\nnode = "path:%s"\n' "$tmp" > "$repo/conf/mise/tools.toml"
printf '[tools]\nhelm = "path:%s"\n' "$tmp" > "$repo/conf/mise/tools.work.toml"
export HOME="$tmp/home" PATH="$tmp/bin:/usr/bin:/bin"
function project_mise() (
  cd "$repo"
  env -i HOME="$HOME" PATH="$PATH" MISE_OFFLINE=1 GIT_ALLOW_PROTOCOL=file \
    MISE_CONFIG_DIR="${MISE_CONFIG_DIR:-$HOME/.config/mise}" "$mise_bin" "$@"
)
function project_setup() {
  env -i HOME="$HOME" PATH="$PATH" MISE_OFFLINE=1 GIT_ALLOW_PROTOCOL=file "$repo/setup.sh" "$@"
}
function git_answers() {
  printf '%s\n' '' '' '' 'New User' new@example.org work@example.org
}

# Use the deployed files and stub the external shell integrations.
function check_shells() {
  local profile="$1" shell mode flags
  local -a options
  for shell in bash zsh; do
    options=(--noprofile --norc)
    if [[ "$shell" == zsh ]]; then options=(-f); fi
    for mode in login interactive both; do
      case "$mode" in
        login) flags=-lc ;;
        interactive) flags=-ic ;;
        both) flags=-lic ;;
      esac
      echo "Testing $profile $shell ($mode)"
      : > "$HOME/log"
      # Even a project with MISE_ENV=work should not enable work helpers by itself.
      # shellcheck disable=SC2016
      env -i HOME="$HOME" HOMEBREW_PREFIX="$tmp/shell" PATH="$tmp/shell/bin:/usr/bin:/bin" \
        PROFILE="$profile" MODE="$mode" SH_NAME="$shell" MISE_ENV=work \
        "/bin/$shell" "${options[@]}" "$flags" '
          set -e
          alias dfsetup=false
          if [[ "$SH_NAME" == bash ]]; then
            if [[ "$MODE" == interactive ]]; then source ~/.bashrc; else source ~/.bash_profile; fi
          else
            if [[ "$MODE" != interactive ]]; then source ~/.zprofile; fi
            if [[ "$MODE" != login ]]; then source ~/.zshrc; fi
          fi
          case "$MODE" in
            login) [[ "$personal_login" == "$SH_NAME" && -z "$personal_rc" ]] ;;
            interactive) [[ "$personal_rc" == "$SH_NAME" && -z "$personal_login" ]] ;;
            both) [[ "$personal_login" == "$SH_NAME" && "$personal_rc" == "$SH_NAME" ]] ;;
          esac
          [[ ":$PATH:" == *":$HOME/go/bin:"* && ":$PATH:" == *":$HOME/.local/bin:"* ]]
          if [[ "$PROFILE" == work ]]; then
            alias devsetup >/dev/null
            [[ "$orb_shell" == "$SH_NAME" && "$aws_loaded" == yes ]]
            [[ ":$PATH:" == *":$HOME/dev/bin:"* ]]
          else
            if alias devsetup >/dev/null 2>&1; then exit 1; fi
            [[ -z "${orb_shell:-}${aws_loaded:-}" && ":$PATH:" != *":$HOME/dev/bin:"* ]]
          fi
          if [[ "$SH_NAME" == zsh && "$MODE" != login ]]; then
            whence git-branch-cleanup git-pretty-log dockerhub-tags >/dev/null
            for helper in ssologin ecrlogin tf ecs-exec kgn kset watch-rds-status; do
              if whence "$helper" >/dev/null; then [[ "$PROFILE" == work ]]; else [[ "$PROFILE" == shared ]]; fi
            done
            if [[ "$PROFILE" == work ]]; then
              [[ "$plugins_seen" == "docker git kubectl" ]]
            else
              [[ "$plugins_seen" == "docker git" ]]
            fi
          fi
          alias dfsetup | grep -Fq "setup.sh"
        '
      [[ "$(grep -c '^mise activate ' log)" == 1 ]]
      if [[ "$mode" == login ]]; then
        grep -Fxq "mise activate $shell --shims" log
        if grep -q '^starship ' log; then exit 1; fi
      else
        grep -Fxq "mise activate $shell" log
        grep -Fxq "starship init $shell" log
      fi
    done
  done
}

cat > "$tmp/bin/brew" <<'SH'
#!/bin/sh
echo "${0##*/} $*" >> "$HOME/log"
if [ "$*" = "install mise" ]; then ln -s available-mise "${0%/*}/mise"; fi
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
mkdir -p "$tmp/shell/bin" "$tmp/shell/share/zsh-autosuggestions" "$tmp/shell/share/zsh-syntax-highlighting"
for command in brew mise starship fzf; do ln -s "$tmp/bin/brew" "$tmp/shell/bin/$command"; done
touch "$tmp/shell/share/zsh-autosuggestions/zsh-autosuggestions.zsh" \
  "$tmp/shell/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

cd "$HOME"
project_mise trust
echo '[settings]' > .config/mise/config.toml
shared=.config/mise/conf.d/10-dotfiles.toml
work=.config/mise/conf.d/20-dotfiles-work.toml
sublime="Library/Application Support/Sublime Text"
settings="$sublime/Packages/User"
package="$sublime/Installed Packages/Package Control.sublime-package"
license="$settings/Theme - Monokai Pro.sublime-settings"

# These settings affect the real Mac even with a temporary HOME. Only read or preview them.
echo "Testing macOS profiles"
project_setup -E work --dry-run > preview.log 2>&1
grep -Fq "$repo/conf/iterm" preview.log
grep -Fq 'com.googlecode.iterm2 PrefsCustomFolder' preview.log
if grep -Fq 'post-defaults' preview.log; then exit 1; fi
for profiles in work firewall; do
  project_setup -E "$profiles" macos defaults status --json | jq -e '
    .macos_defaults.entries | length == 2 and all(.domain == "com.googlecode.iterm2")
  ' >/dev/null
done
project_setup -E desktop macos defaults status --json | jq -e --arg home "$HOME" '
  def prefs($domain):
    map(select(.domain == $domain and .path == null and .host == "any")) | from_entries;
  def icons($view):
    map(select(.domain == "com.apple.finder" and .key == $view and .host == "any"
      and (.path | length) == 2 and .path[0] == "IconViewSettings")
      | {key: .path[1], value}) | from_entries;
  {arrangeBy: "grid", gridSpacing: 60, iconSize: 64} as $standard |
  .macos_defaults.entries |
  length == 35 and all(.scope == "user" and .key != "persistent-apps") and
  prefs("com.apple.dock") == {orientation: "left", "show-recents": false, tilesize: 40} and
  prefs("NSGlobalDomain") == {"com.apple.swipescrolldirection": false, NSTableViewDefaultSizeMode: 1} and
  prefs("com.apple.controlcenter") == {"NSStatusItem Visible Sound": true} and
  any(.domain == "com.apple.controlcenter" and .key == "Sound" and .host == "current" and .value == 18) and
  prefs("com.apple.loginwindow") == {TALLogoutSavesState: false, LoginwindowLaunchesRelaunchApps: false} and
  prefs("com.apple.desktopservices") == {DSDontWriteNetworkStores: true, DSDontWriteUSBStores: true} and
  prefs("com.apple.finder") == {
    ShowExternalHardDrivesOnDesktop: true, ShowHardDrivesOnDesktop: true,
    ShowMountedServersOnDesktop: true, ShowRemovableMediaOnDesktop: true,
    ShowPathbar: true, ShowRecentTags: false, WarnOnEmptyTrash: false, _FXSortFoldersFirst: true,
    NewWindowTarget: "PfLo", NewWindowTargetPath: ("file://" + $home), FXDefaultSearchScope: "SCcf"
  } and
  icons("DesktopViewSettings") == ($standard + {gridSpacing: 100, showItemInfo: true, labelOnBottom: false}) and
  icons("FK_StandardViewSettings") == $standard and icons("StandardViewSettings") == $standard
' >/dev/null
project_setup -E desktop --only macos-defaults --dry-run > desktop.log 2>&1
grep -Fq 'killall Finder' desktop.log
grep -Fq 'killall Dock' desktop.log
if grep -Eq 'persistent-apps|sudo_local|scutil' desktop.log; then exit 1; fi
project_setup -E work,desktop firewall status --json | jq -se 'flatten == []' >/dev/null
project_setup -E firewall firewall status --json | jq -e '
  length == 1 and .[0].id.name == "macos" and .[0].desired == "enabled"
' >/dev/null
[[ ! -e log && ! -e .zshrc && ! -e downloads && ! -e .oh-my-zsh ]]

# Exercise the explicit tasks with no system defaults, killall or sudo on PATH.
function check_macos_tasks() {
  local command
  mkdir -p "$tmp/tasks/bin"
  cp "$repo/setup.sh" "$tmp/tasks/"
  sed 's|/etc/pam\.d/sudo_local|~/sudo_local|' "$repo/mise.toml" > "$tmp/tasks/mise.toml"
  local repo="$tmp/tasks"
  ln -s "$mise_bin" "$repo/bin/mise"
  for command in brew defaults killall; do ln -s "$tmp/bin/brew" "$repo/bin/$command"; done
  for command in dirname env grep; do ln -s "/usr/bin/$command" "$repo/bin/$command"; done
  cat > "$repo/bin/sudo" <<'SH'
#!/bin/sh
echo "sudo $*" >> "$HOME/log"
case "$1" in
  scutil) exit 0 ;;
  tee) test "$2" = -a && test "$3" = "$HOME/sudo_local" && /usr/bin/tee -a "$3" ;;
  *) exit 1 ;;
esac
SH
  chmod +x "$repo/bin/sudo"
  local PATH="$repo/bin:/bin"
  project_mise trust
  if project_setup dock:clear </dev/null > confirm.log 2>&1; then exit 1; fi
  grep -q 'confirmation' confirm.log
  project_setup touch-id --dry-run
  [[ ! -e sudo_local ]]
  printf '\n' | project_setup hostname
  [[ ! -s log ]]
  project_setup dock:clear --yes
  printf 'test-mac\n' | project_setup hostname
  /usr/bin/diff -u - log <<EOF
defaults write com.apple.dock persistent-apps -array
killall Dock
sudo scutil --set ComputerName test-mac
sudo scutil --set HostName test-mac.local
sudo scutil --set LocalHostName test-mac
EOF

  project_setup touch-id
  [[ "$(cat sudo_local)" == 'auth sufficient pam_tid.so' ]]
  printf '#auth sufficient pam_tid.so\nauth optional custom.so' > sudo_local
  project_setup touch-id
  : > log
  project_setup touch-id
  [[ ! -s log ]]
  /usr/bin/diff -u - sudo_local <<EOF
#auth sufficient pam_tid.so
auth optional custom.so
auth sufficient pam_tid.so
EOF
  printf 'auth\tsufficient  pam_tid.so\n' > sudo_local
  project_setup touch-id
  [[ ! -s log ]]
  mv sudo_local saved-rules
  ln -s saved-rules sudo_local
  if project_setup touch-id > symlink.log 2>&1; then exit 1; fi
  [[ ! -s log && -L sudo_local ]]
}
echo "Testing optional macOS tasks"
check_macos_tasks

project_mise bootstrap --only packages --yes
[[ "$(cat log)" == "brew bundle install --no-upgrade --file $repo/Brewfile" ]]
: > log
project_mise -E work bootstrap --only packages --yes
diff -u - log <<EOF
brew bundle install --no-upgrade --file $repo/Brewfile
brew bundle install --no-upgrade --file $repo/Brewfile.work
EOF
[[ ! -e .zshrc && ! -e downloads ]]

# A failed Package Control download can be retried. No license prompt at bootstrap.
touch fail-download
if git_answers | project_mise bootstrap --only task --yes > failed-download.log 2>&1; then
  echo "Expected a failed download to stop installation" >&2
  exit 1
fi
[[ ! -e "$package" && ! -e "$settings" ]]
[[ -z "$(find "$sublime/Installed Packages" -name '.package-control.*')" ]]
rm fail-download

# Existing regular files are backed up before explicitly adopting the links.
mkdir .ssh
echo original > .zshrc
echo personal > .ssh/personal
ln -s personal .ssh/config.local
echo 'personal_login=bash' > .bash_profile.local
echo 'personal_login=zsh' > .zprofile.local
echo 'personal_rc=bash' > .bashrc.local
echo 'personal_rc=zsh' > personal.zsh
ln -s personal.zsh .zshrc.local
mkdir -p .aws .orbstack/shell git/inversoft/fusionauth-eng/fusionauth-developer
touch git/inversoft/fusionauth-eng/fusionauth-developer/setup.sh
chmod +x git/inversoft/fusionauth-eng/fusionauth-developer/setup.sh
echo 'aws_loaded=yes' > .aws/aws.sh
echo 'orb_shell=bash' > .orbstack/shell/init.bash
echo 'orb_shell=zsh' > .orbstack/shell/init.zsh
# A failed setup followed by an explicit retry must back up each original once.
if project_mise -E work dot apply --yes > conflict.log 2>&1; then
  echo "Expected a regular shell file to block a link" >&2
  exit 1
fi
[[ "$(cat .zshrc)" == original ]]
project_setup dot apply -E work --yes --force "$HOME/.zshrc"
[[ "$(cat .zshrc.[0-9]*)" == original ]]
[[ "$(readlink .zshrc)" == "$repo/conf/zsh/.zshrc" ]]
[[ "$(readlink .ssh/config.local)" == personal ]]
[[ ! -e .bashrc && ! -e .ssh/config ]]

# Exercise a real clone without network access or a shell installer.
git init -q "$tmp/ohmyzsh"
echo original > "$tmp/ohmyzsh/oh-my-zsh.sh"
git -C "$tmp/ohmyzsh" add oh-my-zsh.sh
git -C "$tmp/ohmyzsh" -c user.name=Test -c user.email=test@example.org commit -qm initial
git config --file "$HOME/.gitconfig" "url.$tmp/ohmyzsh.insteadOf" https://github.com/ohmyzsh/ohmyzsh.git
mkdir -p "$settings"
echo personal > "$settings/Preferences.sublime-settings"
echo 'env = ["work"]' > "$repo/.miserc.local.toml"
touch "$repo/.first_run"
: > log
project_mise bootstrap --only packages,repos,dotfiles,tools,task --skip-dirty --yes </dev/null
diff -u - log <<EOF
brew bundle install --no-upgrade --file $repo/Brewfile
brew bundle install --no-upgrade --file $repo/Brewfile.work
EOF
[[ "$(cat .oh-my-zsh/oh-my-zsh.sh)" == original ]]
[[ "$(readlink "$shared")" == "$repo/conf/mise/tools.toml" ]]
[[ "$(readlink "$work")" == "$repo/conf/mise/tools.work.toml" ]]
[[ "$(readlink .config/dotfiles/common.sh)" == "$repo/conf/shell/common.sh" ]]
[[ "$(readlink .config/dotfiles/work.sh)" == "$repo/conf/shell/work.sh" ]]
[[ "$(readlink .config/starship.toml)" == "$repo/conf/starship/starship.toml" ]]
[[ "$(cat "$settings/Preferences.sublime-settings")" == personal ]]
[[ "$(readlink .ssh/config.local)" == personal && "$(cat .ssh/config.local)" == personal ]]
[[ "$(readlink .ssh/config.local-orbstack)" == "$repo/conf/ssh/config.work" ]]
[[ ! -e "$repo/.first_run" ]]
[[ ! -e "$license" && "$(cat "$package")" == package ]]
for font in MonacoNerdFont-Regular.ttf MonacoNerdFontMono-Regular.ttf; do
  cmp "Library/Fonts/$font" "$repo/fonts/$font"
  [[ ! -L "Library/Fonts/$font" ]]
done
for source in "$repo"/conf/sublime/*.sublime-settings; do
  [[ "$source" == */Preferences.sublime-settings ]] || cmp "$source" "$settings/${source##*/}"
  [[ ! -L "$settings/${source##*/}" ]]
done
project_mise dot status --missing >/dev/null
echo "plugins_seen=\"\${plugins[*]}\"" > .oh-my-zsh/oh-my-zsh.sh
project_mise bootstrap --only repos,dotfiles,tools,task --skip-dirty --yes </dev/null
check_shells work
[[ ! -e "$repo/.env" ]]
[[ "$(grep -c download downloads)" == 2 ]]
[[ "$(find "$settings" Library/Fonts -name '.*.[0-9]*' | wc -l)" -eq 0 ]]
[[ "$(find . -maxdepth 1 -name '.zshrc.[0-9]*' | wc -l)" -eq 1 ]]

# Simulate a new release and a missing pinned tool with a local asdf plugin.
mkdir -p "$tmp/plugin/bin"
printf '%s\n' '#!/bin/sh' 'echo "1.0.0 2.0.0"' > "$tmp/plugin/bin/list-all"
cat > "$tmp/plugin/bin/install" <<'SH'
#!/bin/sh
mkdir -p "$ASDF_INSTALL_PATH/bin"
SH
chmod +x "$tmp/plugin/bin/"*
project_mise plugins link demo "$tmp/plugin"
project_mise plugins link pinned "$tmp/plugin"
installs="$HOME/.local/share/mise/installs"
mkdir -p "$installs/demo/1.0.0/bin"
printf '[tools]\ndemo = "latest"\n' > "$repo/conf/mise/tools.toml"
printf '[tools]\npinned = "1.0.0"\n' > "$repo/conf/mise/tools.work.toml"

# Start in another project with a different profile. Use real mise for the alias.
mkdir project
echo 'env = ["home"]' > project/.miserc.local.toml
printf '[bootstrap.hooks]\npre-packages = "exit 42"\n' > project/mise.toml
echo 'env = ["work", "desktop", "firewall"]' > "$repo/.miserc.local.toml"
echo 'personal edit' > "$settings/Preferences.sublime-settings"
for shell in bash zsh; do
  echo "Testing dfsetup in $shell"
  env -i HOME="$HOME" HOMEBREW_PREFIX="$tmp/shell" PATH="$tmp/shell/bin:$PATH" \
    TEST_PATH="$PATH" MISE_ENV=home GIT_ALLOW_PROTOCOL=file MISE_USE_VERSIONS_HOST=0 \
    MISE_USE_VERSIONS_HOST_TRACK=0 MISE_MINIMUM_RELEASE_AGE=0 "/bin/$shell" -s <<'SH'
set -e
if [ -n "${BASH_VERSION:-}" ]; then
  shopt -s expand_aliases
  source ~/.bash_profile
else
  source ~/.zprofile
fi
cd "$HOME/project"
# Check the bare alias with the shell's mise stub before previewing real setup.
: > "$HOME/log"
dfsetup
[[ "$(cat "$HOME/log")" == "mise bootstrap --upgrade" ]]
export PATH="$TEST_PATH"
: > "$HOME/log"
before=$(find "$HOME/.local/share/mise/installs" -type d | sort)
# Leave the local Oh My Zsh test changes in place.
dfsetup --dry-run --skip-dirty > "$HOME/preview.log" 2>&1
for phase in dotfiles 'system defaults' post-defaults firewall repos 'upgrading tools'; do
  grep -Fq "bootstrap: $phase" "$HOME/preview.log"
done
grep -Fq 'Brewfile.work' "$HOME/preview.log"
dfsetup --only packages,tools --dry-run > "$HOME/preview.log" 2>&1
[[ ! -s "$HOME/log" ]]
[[ "$(find "$HOME/.local/share/mise/installs" -type d | sort)" == "$before" ]]
grep -q 'bootstrap: upgrading tools' "$HOME/preview.log"
if grep -Eq 'bootstrap: (dotfiles|system defaults|post-defaults|firewall|repos|running)' "$HOME/preview.log"; then exit 1; fi
dfsetup --only packages,tools
[[ "$PWD" == "$HOME/project" && "$MISE_ENV" == home ]]
SH
  diff -u - log <<EOF
brew bundle install --no-upgrade --file $repo/Brewfile
brew bundle install --no-upgrade --file $repo/Brewfile.work
brew upgrade --formula
EOF
  [[ "$(cat "$settings/Preferences.sublime-settings")" == "personal edit" ]]
  [[ -d "$installs/demo/2.0.0/bin" && -d "$installs/pinned/1.0.0/bin" && ! -d "$installs/pinned/2.0.0" ]]
done
printf '[tools]\nnode = "path:%s"\n' "$tmp" > "$repo/conf/mise/tools.toml"
printf '[tools]\nhelm = "path:%s"\n' "$tmp" > "$repo/conf/mise/tools.work.toml"

# Migrate only the old managed link. Unapplying work must keep unrelated files.
echo 'env = ["work"]' > "$repo/.miserc.local.toml"
mv .ssh/config.local .ssh/preserved
ln -s "$repo/conf/ssh/config.work" .ssh/config.local
project_mise bootstrap --only task --yes
[[ ! -L .ssh/config.local && -L .ssh/config.local-orbstack ]]
mv .ssh/preserved .ssh/config.local
rm "$repo/.miserc.local.toml"
project_setup unapply work --yes
[[ "$(readlink .ssh/config.local)" == personal ]]
for overlay in .config/dotfiles/work.sh .ssh/config.local-orbstack "$work"; do
  [[ ! -L "$overlay" ]]
done
echo '# unrelated' > .config/dotfiles/work.sh
ln -s "$HOME/.config/mise/config.toml" "$work"
project_mise bootstrap unapply work --yes
[[ "$(cat .config/dotfiles/work.sh)" == '# unrelated' ]]
[[ "$(readlink .zshrc.local)" == personal.zsh ]]
[[ "$(readlink "$work")" == "$HOME/.config/mise/config.toml" ]]
[[ "$(cat .config/mise/config.toml)" == '[settings]' ]]
project_mise dot status --missing >/dev/null
check_shells shared

# Render the deployed prompt with no external commands or real cloud settings.
echo "Testing Starship"
mkdir "$tmp/empty" .kube
function render_prompt() {
  env -i HOME="$HOME" PATH="$tmp/empty" "$@" "$starship_bin" prompt
}
prompt=$(render_prompt STARSHIP_SHELL=bash)
[[ "$prompt" == *"bash "* && "$prompt" != *"⎈"* ]]
[[ $(grep -o '' <<< "$prompt" | wc -l) -eq 2 ]] # Directory and closing cap only.
cat > .kube/config <<'EOF'
current-context: fusionauth-prod-us-west-2
contexts:
- name: fusionauth-prod-us-west-2
  context: {cluster: live, user: admin, namespace: api}
- name: cleanspeak-dev-eu-west-1
  context: {cluster: dev, user: developer}
EOF
prompt=$(render_prompt)
[[ "$prompt" == *"38;5;214m ⎈ fa-prod-usw2:api "* ]]
sed '1s/fusionauth-prod-us-west-2/cleanspeak-dev-eu-west-1/' .kube/config > "$tmp/dev config"
prompt=$(render_prompt STARSHIP_SHELL=zsh KUBECONFIG="$tmp/dev config:$HOME/.kube/config")
[[ "$prompt" == *"⎈ cs-dev-euw1 "* && "$prompt" != *"fa-prod"* ]]
sed 's/fusionauth-prod-us-west-2/alias/g; s/user: admin/user: PROD-admin/' .kube/config > "$tmp/alias"
prompt=$(render_prompt KUBECONFIG="$tmp/alias")
[[ "$prompt" == *"38;5;214m ⎈ alias:api "* ]]

MISE_CONFIG_DIR="$HOME/custom config" project_mise dot apply --yes "$HOME/custom config/conf.d/10-dotfiles.toml"
[[ "$(readlink 'custom config/conf.d/10-dotfiles.toml')" == "$repo/conf/mise/tools.toml" ]]

# A missing source must leave the original in place.
mv .config/starship.toml .config/previous-link
echo 'personal prompt' > .config/starship.toml
mv "$repo/conf/starship/starship.toml" "$repo/conf/starship/missing"
if project_mise dot apply --yes "$HOME/.config/starship.toml" > failed-apply.log 2>&1; then
  echo "Expected deployment to fail with a missing source" >&2
  exit 1
fi
[[ "$(cat .config/starship.toml)" == 'personal prompt' ]]
mv "$repo/conf/starship/missing" "$repo/conf/starship/starship.toml"

echo "Testing existing Git identities and local edits"
mkdir "$tmp/git home" "$tmp/volume"
export HOME="$tmp/git home"
project_mise trust
ln -s "$tmp/volume" "$HOME/git"
cd "$repo"
# An old, incomplete .env must never be necessary or override Git.
printf '%s\n' 'MY_NAME=Legacy' 'WORK_NAME=' 'WORK_EMAIL=' 'BREW_WORK=true' > .env
git config --global user.name Personal
git config --global user.email personal@example.org
git config --global alias.custom status
cp "$HOME/.gitconfig" "$tmp/original-git"
project_mise dot apply --yes
cmp "$tmp/original-git" "$HOME"/.gitconfig.[0-9]*
[[ "$(git config user.name)" == Personal && "$(git config alias.custom)" == status ]]
[[ "$(git config commit.gpgsign)" == true && "$(git config gpg.format)" == ssh ]]
[[ "$(git config --path user.signingkey)" == "$HOME/.ssh/id_ed25519.pub" ]]
[[ "$(git config push.autoSetupRemote)" == true && "$(git config fetch.prune)" == true ]]
[[ "$(git config url.git@github.com:.insteadOf)" == https://github.com/ ]]
for root in 'public repos' work; do
  dir="$tmp/volume/$root"
  mkdir -p "$dir"
  git config --file "$dir/.gitconfig" user.email "${root%% *}@example.org"
  git config --global "includeIf.gitdir/i:$dir/.path" "$dir/.gitconfig"
done
git config --global alias.custom log
project_mise dot apply --yes
[[ "$(git config alias.custom)" == log && "$(grep -c '^\[include\]' "$HOME/.gitconfig")" == 1 ]]
for root in personal 'public repos' work; do
  project="$tmp/volume/$root/nested/project"
  git init -q "$project"
  [[ "$(git -C "$project" config user.email)" == "${root%% *}@example.org" ]]
  [[ "$(git -C "$HOME/git/$root/nested/project" config user.email)" == "${root%% *}@example.org" ]]
done

echo "Testing a shared Git name and a work email override"
git config --file "$HOME/git/public repos/.gitconfig" user.name 'Public User'
cp "$HOME/git/public repos/.gitconfig" "$tmp/public-original"
git config --file "$HOME/git/work/.gitconfig" user.name 'Work User'
git config --file "$HOME/git/work/.gitconfig" custom.keep yes
git config --global --unset "includeIf.gitdir/i:$tmp/volume/work/.path"
git config --global "includeIf.gitdir/i:$HOME/git/work/**.path" "$HOME/git/work/.gitconfig"
git config --global "includeIf.gitdir/i:$tmp/other/.path" "$tmp/other/company.gitconfig"
printf '%s\n' '' \~/git/'public repos' \~/git/work '' '' '' | project_setup --only task --yes
[[ "$(git config --global user.name)" == Personal && "$(git config --global user.email)" == personal@example.org ]]
cmp "$tmp/public-original" "$HOME/git/public repos/.gitconfig"
[[ "$(git -C "$HOME/git/public repos/nested/project" config user.name)" == Personal ]]
[[ "$(git -C "$HOME/git/public repos/nested/project" config user.email)" == personal@example.org ]]
[[ "$(git -C "$HOME/git/work/nested/project" config user.name)" == Personal ]]
[[ "$(git -C "$HOME/git/work/nested/project" config user.email)" == work@example.org ]]
[[ "$(git config --global --get-regexp '^includeif\.' | wc -l)" -eq 2 ]]
project_mise vars --json | jq -e --arg root "$tmp/volume" '
  with_entries(select(.key | startswith("dotfiles_git_"))) == {
    dotfiles_git_my_repos: ($root + "/personal"),
    dotfiles_git_public_repos: ($root + "/public repos"),
    dotfiles_git_work_repos: ($root + "/work")
  }
' >/dev/null

echo "Testing repeat setup, cancellation, and explicit identity changes"
git config --global user.email edited@example.org
cp "$HOME/.gitconfig" "$tmp/configured"
project_setup --only task --yes </dev/null
project_setup git --dry-run </dev/null
if printf '%s\n' '' '' '' 'Cancelled' | project_setup git > "$tmp/cancel.log" 2>&1; then exit 1; fi
grep -Fq 'Git setup cancelled' "$tmp/cancel.log"
cmp "$HOME/.gitconfig" "$tmp/configured"
printf '%s\n' '' '' "$HOME/git/new work" 'New Name' '' new-work@example.org | project_setup git
git init -q "$HOME/git/new work/project"
[[ "$(git -C "$HOME/git/new work/project" config user.name)" == "New Name" ]]
[[ "$(git -C "$HOME/git/public repos/nested/project" config user.name)" == "New Name" ]]
[[ "$(git -C "$HOME/git/personal/nested/project" config user.name)" == "New Name" ]]
[[ "$(git -C "$tmp/volume/new work/project" config user.email)" == new-work@example.org ]]
[[ "$(git -C "$HOME/git/public repos/nested/project" config user.email)" == edited@example.org ]]
[[ "$(git -C "$HOME/git/work/nested/project" config user.email)" == edited@example.org ]]
[[ "$(git config --file "$HOME/git/work/.gitconfig" custom.keep)" == yes ]]
[[ "$(git config --global "includeIf.gitdir/i:$tmp/other/.path")" == "$tmp/other/company.gitconfig" ]]
[[ "$(git config --global alias.custom)" == log ]]
[[ "$(project_mise vars dotfiles_git_work_repos)" == "$tmp/volume/new work" ]]
project_setup --only task --yes </dev/null
[[ "$(git config --global --get-regexp '^includeif\.' | wc -l)" -eq 2 ]]

echo "Testing fresh setup from a local Git remote"
export HOME="$tmp/fresh"
mkdir -p "$HOME"
cd "$HOME"
git init -q "$repo"
git -C "$repo" add Brewfile Brewfile.work conf fonts mise*.toml setup.sh
git -C "$repo" -c user.name=Test -c user.email=test@example.org commit -qm initial
fresh="$HOME/git/personal/dotfiles"
git clone -q "$repo" "$fresh"
# Simulate Homebrew making mise available after the first real setup.
mv "$tmp/bin/mise" "$tmp/bin/available-mise"
repo="$fresh" project_setup --dry-run > preview.log
grep -Fq 'brew install mise' preview.log
[[ ! -e log && ! -e "$tmp/bin/mise" ]]
git_answers | repo="$fresh" project_setup --only packages,dotfiles,tools,task,final-hook --yes
diff -u - log <<EOF
brew install mise
brew bundle install --no-upgrade --file $fresh/Brewfile
brew upgrade --formula
EOF
[[ -L .zshrc && ! -e .config/dotfiles/work.sh && ! -e "$fresh/.env" ]]
[[ ! -e "$fresh/.miserc.local.toml" ]]
[[ -s "$package" && -s .gitconfig && ! -L .gitconfig ]]
cmp "$settings/Preferences.sublime-settings" "$fresh/conf/sublime/Preferences.sublime-settings"
[[ "$(git config user.email)" == new@example.org && "$(git config fetch.prune)" == true ]]
[[ "$(git -C "$fresh" config user.name)" == 'New User' ]]
[[ -d git/public && ! -e git/public/.gitconfig && -d git/mycompany ]]
git init -q git/public/nested/project
git init -q git/mycompany/project
[[ "$(git -C git/public/nested/project config user.name)" == 'New User' ]]
[[ "$(git -C git/public/nested/project config user.email)" == new@example.org ]]
[[ "$(git -C git/mycompany/project config user.name)" == 'New User' ]]
[[ "$(git -C git/mycompany/project config user.email)" == work@example.org ]]

echo "Testing Zsh helpers without calling cloud services or Docker"
env -i HOME="$HOME" PATH="$PATH" /bin/zsh -f <<'ZSH'
set -e
source ~/git/personal/dotfiles/conf/zsh/functions/docker.sh
source ~/git/personal/dotfiles/conf/zsh/work/aws.sh
source ~/git/personal/dotfiles/conf/zsh/work/kubernetes.sh

watch() { print -rl -- "$@"; }
[[ "$(watch-rds-status dev here db-1)" == *describe-db-instances*$'--db-instance-identifier\ndb-1\n'* ]] || exit 1
[[ "$(watch-rds-snapshot-status dev here snap-1)" == *describe-db-snapshots*$'--db-snapshot-identifier\nsnap-1\n'* ]] || exit 1
docker() { echo "$@"; }
[[ "$(docker-purge)" == 'container prune -f
image prune -f -a
volume prune -f -a
builder prune -f
system prune -f' ]] || exit 1
curl() {
  case "${@[-1]}" in
    *page_size=100) echo '{"results":[{"name":"A"},{"name":"skip"}],"next":"https://example.org/page2"}' ;;
    https://example.org/page2) echo '{"results":[{"name":"another"}],"next":null}' ;;
    *) return 1 ;;
  esac
}
[[ "$(dockerhub-tags test app '^a')" == $'A\nanother' ]] || exit 1
mkdir -p ~/.kube
touch ~/.kube/config ~/.kube/dev ~/.kube/'with spaces'
kset 2
[[ "$KUBECONFIG" == "$HOME/.kube/with spaces" ]] || exit 1
if kset 0 2>/dev/null; then exit 1; fi
kunset
[[ -z "$KUBECONFIG" ]] || exit 1
ZSH

echo "Testing work setup and checkout-local selection"
export HOME="$tmp/new work"
mkdir "$HOME"
cd "$HOME"
fresh="$HOME/git/personal/dotfiles"
git clone -q "$repo" "$fresh"
git_answers | repo="$fresh" project_setup -E work --only packages,dotfiles,tools,task,final-hook --yes
[[ -L .config/dotfiles/work.sh && ! -e .config/mise/miserc.local.toml ]]
[[ "$(cat "$fresh/.miserc.local.toml")" == 'env = ["work"]' ]]
repo="$fresh"
project_mise trust
: > log
project_setup --only packages --yes
grep -Fxq "brew bundle install --no-upgrade --file $fresh/Brewfile.work" log
echo 'env = ["work", "desktop"]' > "$fresh/.miserc.local.toml"
project_setup --only final-hook --yes
[[ "$(cat "$fresh/.miserc.local.toml")" == 'env = ["work", "desktop"]' ]]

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
cp -R brew conf fonts mise*.toml mise-tasks "$repo/"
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
          alias swup=false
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
            whence git-pull-dirs dockerhub-tags >/dev/null
            for helper in ssologin ecrlogin tf tfunlock ecs-exec kgn kset nodeview; do
              if whence "$helper" >/dev/null; then [[ "$PROFILE" == work ]]; else [[ "$PROFILE" == shared ]]; fi
            done
            if [[ "$PROFILE" == work ]]; then
              [[ "$plugins_seen" == "docker git kubectl" ]]
            else
              [[ "$plugins_seen" == "docker git" ]]
            fi
          fi
          alias swup | grep -q "mise bootstrap"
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
if [ "${0##*/}" = sudo ] && [ "$1" != scutil ]; then exit 1; fi
echo "${0##*/} $*" >> "$HOME/log"
SH
ln -s brew "$tmp/bin/sudo"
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
project_mise -E base,home,work bootstrap --dry-run > preview.log 2>&1
grep -Fq "$repo/conf/iterm" preview.log
grep -Fq 'com.googlecode.iterm2 PrefsCustomFolder' preview.log
for profiles in base,home,work firewall; do
  project_mise -E "$profiles" bootstrap macos defaults status --json | jq -e '
    .macos_defaults.entries | length == 2 and all(.domain == "com.googlecode.iterm2")
  ' >/dev/null
done
project_mise -E desktop bootstrap macos defaults status --json | jq -e --arg home "$HOME" '
  .macos_defaults.entries |
  length == 18 and all(.scope == "user" and .path == null) and
  any(.key == "orientation" and .value == "left") and
  any(.key == "show-recents" and .value == false) and
  any(.key == "NewWindowTargetPath" and .value == ("file://" + $home)) and
  all(.key != "persistent-apps" and .key != "tilesize" and .key != "WarnOnEmptyTrash")
' >/dev/null
project_mise -E base,home,work,desktop bootstrap firewall status --json | jq -se 'flatten == []' >/dev/null
project_mise -E firewall bootstrap firewall status --json | jq -e '
  length == 1 and .[0].id.name == "macos" and .[0].desired == "enabled"
' >/dev/null
[[ ! -e log && ! -e .zshrc && ! -e downloads && ! -e .oh-my-zsh ]]

project_mise bootstrap --only packages --yes
[[ "$(cat log)" == "brew bundle install --no-upgrade --file $repo/brew/minimal.brewfile" ]]
: > log
project_mise -E base,home,work bootstrap --only packages --yes
diff -u - log <<EOF
brew bundle install --no-upgrade --file $repo/brew/minimal.brewfile
brew bundle install --no-upgrade --file $repo/brew/base.brewfile
brew bundle install --no-upgrade --file $repo/brew/home.brewfile
brew bundle install --no-upgrade --file $repo/brew/work.brewfile
EOF
[[ ! -e .zshrc && ! -e downloads ]]

# A failed Package Control download can be retried. No license prompt at bootstrap.
touch fail-download
if project_mise run sublime:package-control > failed-download.log 2>&1; then
  echo "Expected a failed download to stop installation" >&2
  exit 1
fi
[[ ! -e "$package" && ! -e "$settings" ]]
[[ -z "$(find "$sublime/Installed Packages" -name '.package-control.*')" ]]
rm fail-download

# Existing regular files are backed up before explicitly adopting the links.
mkdir .ssh
echo original > .zshrc
echo 'original ssh' > .ssh/config.local
echo 'personal_login=bash' > .bash_profile.local
echo 'personal_login=zsh' > .zprofile.local
echo 'personal_rc=bash' > .bashrc.local
echo 'personal_rc=zsh' > personal.zsh
ln -s personal.zsh .zshrc.local
mkdir -p .aws .orbstack/shell
echo 'aws_loaded=yes' > .aws/aws.sh
echo 'orb_shell=bash' > .orbstack/shell/init.bash
echo 'orb_shell=zsh' > .orbstack/shell/init.zsh
project_mise -E work run dotfiles:adopt
[[ "$(cat .zshrc.[0-9]*)" == original ]]
[[ "$(cat .ssh/.config.local.[0-9]*)" == 'original ssh' ]]
[[ "$(readlink .zshrc)" == "$repo/conf/zsh/.zshrc" ]]
[[ "$(readlink .ssh/config.local)" == "$repo/conf/ssh/config.work" ]]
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
: > log
project_mise bootstrap --only packages,repos,dotfiles,tools,task --skip-dirty --yes </dev/null
diff -u - log <<EOF
brew bundle install --no-upgrade --file $repo/brew/minimal.brewfile
brew bundle install --no-upgrade --file $repo/brew/work.brewfile
EOF
[[ "$(cat .oh-my-zsh/oh-my-zsh.sh)" == original ]]
[[ "$(readlink "$shared")" == "$repo/conf/mise/tools.toml" ]]
[[ "$(readlink "$work")" == "$repo/conf/mise/tools.work.toml" ]]
[[ "$(readlink .config/dotfiles/common.sh)" == "$repo/conf/shell/common.sh" ]]
[[ "$(readlink .config/dotfiles/work.sh)" == "$repo/conf/shell/work.sh" ]]
[[ "$(readlink .config/starship.toml)" == "$repo/conf/starship/starship.toml" ]]
[[ "$(cat "$settings"/.Preferences.sublime-settings.[0-9]*)" == personal ]]
[[ ! -e "$license" && "$(cat "$package")" == package ]]
for font in MonacoNerdFont-Regular.ttf MonacoNerdFontMono-Regular.ttf; do
  cmp "Library/Fonts/$font" "$repo/fonts/$font"
  [[ ! -L "Library/Fonts/$font" ]]
done
for source in "$repo"/conf/sublime/*.sublime-settings; do
  cmp "$source" "$settings/${source##*/}"
  [[ ! -L "$settings/${source##*/}" ]]
done
project_mise dot status --missing >/dev/null
echo "plugins_seen=\"\${plugins[*]}\"" > .oh-my-zsh/oh-my-zsh.sh
project_mise bootstrap --only repos,dotfiles,tools,task --skip-dirty --yes </dev/null
check_shells work
[[ ! -e "$repo/.env" ]]
[[ "$(grep -c download downloads)" == 2 ]]
[[ "$(find "$settings" Library/Fonts -name '.*.[0-9]*' | wc -l)" -eq 1 ]]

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
echo 'env = ["base", "work"]' > "$repo/.miserc.local.toml"
echo 'personal edit' > "$settings/Preferences.sublime-settings"
for shell in bash zsh; do
  echo "Testing swup in $shell"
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
export PATH="$TEST_PATH"
cd "$HOME/project"
: > "$HOME/log"
before=$(find "$HOME/.local/share/mise/installs" -type d | sort)
swup --dry-run > "$HOME/preview.log" 2>&1
[[ ! -s "$HOME/log" ]]
[[ "$(find "$HOME/.local/share/mise/installs" -type d | sort)" == "$before" ]]
grep -q 'bootstrap: upgrading tools' "$HOME/preview.log"
if grep -Eq 'bootstrap: (dotfiles|system defaults|firewall|repos|running)' "$HOME/preview.log"; then exit 1; fi
swup
[[ "$PWD" == "$HOME/project" && "$MISE_ENV" == home ]]
SH
  diff -u - log <<EOF
brew bundle install --no-upgrade --file $repo/brew/minimal.brewfile
brew bundle install --no-upgrade --file $repo/brew/base.brewfile
brew bundle install --no-upgrade --file $repo/brew/work.brewfile
brew upgrade --formula
EOF
  [[ "$(cat "$settings/Preferences.sublime-settings")" == "personal edit" ]]
  [[ -d "$installs/demo/2.0.0/bin" && -d "$installs/pinned/1.0.0/bin" && ! -d "$installs/pinned/2.0.0" ]]
done
cp "$repo/conf/sublime/Preferences.sublime-settings" "$settings/"

# Optional, interactive actions are separate from bootstrap.
printf 'test@example.org\ntest-key\n' | project_mise run sublime:license
project_mise run sublime:license </dev/null
jq -e '.email == "test@example.org" and .license_key == "test-key"' "$license" >/dev/null
: > log
printf '\n' | project_mise run hostname
[[ ! -s log ]]
printf 'test-mac\n' | project_mise run hostname
diff -u - log <<EOF
sudo scutil --set ComputerName test-mac
sudo scutil --set HostName test-mac.local
sudo scutil --set LocalHostName test-mac
EOF

# Remove only matching work links. Running again with no matches is safe.
rm "$repo/.miserc.local.toml"
project_mise run work:remove
for overlay in .config/dotfiles/work.sh .ssh/config.local "$work"; do
  [[ ! -L "$overlay" ]]
done
echo '# unrelated' > .config/dotfiles/work.sh
ln -s "$HOME/.config/mise/config.toml" "$work"
project_mise run work:remove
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

# Check both standalone Git setup and bootstrap with a configured .env.
mkdir "$tmp/git home" "$tmp/volume"
export HOME="$tmp/git home"
project_mise trust
ln -s "$tmp/volume" "$HOME/git"
cd "$repo"
echo '[alias]' > "$HOME/.gitconfig"
if project_mise run git > "$tmp/missing.log" 2>&1; then
  echo "Expected missing Git identities to stop deployment" >&2
  exit 1
fi
[[ "$(cat "$HOME/.gitconfig")" == '[alias]' ]]
project_mise bootstrap --only task --yes </dev/null
[[ ! -e .env ]]
[[ ! -d "$HOME/git/personal" && "$(cat "$HOME/.gitconfig")" == '[alias]' ]]
# Drive the same first-run prompt a new Mac sees in an interactive terminal.
env -i HOME="$HOME" PATH="$PATH" MISE_OFFLINE=1 GIT_ALLOW_PROTOCOL=file /usr/bin/expect <<'EOF'
set timeout 10
spawn mise bootstrap --only task --yes
expect {
  "Configure Git identities now?" {send "y\r"}
  timeout {exit 1}
  eof {exit 1}
}
expect "Personal name"
send "Personal Example\rpersonal@example.org\r\r"
send "Public Example\rpublic@example.org\r~/git/public repos\r"
send "Work Example\rwork@example.org\r~/git/work\r"
expect eof
exit [lindex [wait] 3]
EOF
[[ -s .env ]]
project_mise run git preview
project_mise run git
project_mise run git status >/dev/null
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
echo 'BREW_WORK=true' >> .env
cp .env "$tmp/legacy.env"
project_mise -E work bootstrap --only task --yes
cmp .env "$tmp/legacy.env"
project_mise run git status >/dev/null
[[ "$(find "$HOME/.local/state/dotfiles" -name 'git-*' | wc -l)" -eq 1 ]]

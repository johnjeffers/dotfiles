#!/usr/bin/env bash

function setup_sublime() {
  if ! app_installed "Sublime Text"; then
    error "Sublime Text is not installed"
    return
  fi

  local settings="$HOME/Library/Application Support/Sublime Text/Packages/User"
  run_local_mise run --skip-tools sublime:package-control
  apply_dotfiles \
    "$settings/Package Control.sublime-settings" \
    "$settings/Preferences.sublime-settings" \
    "$settings/SublimeLinter.sublime-settings" \
    "$settings/Terminal.sublime-settings"

  # Keep the license out of the checkout and mise's managed files.
  local license="$settings/Theme - Monokai Pro.sublime-settings"
  if file_missing "$license"; then
    local monokai_license_email monokai_license_key
    read -r -p "Monokai Pro license email: " monokai_license_email
    read -rs -p "Monokai Pro license key: " monokai_license_key
    echo
    (
      umask 077
      cat <<EOF > "$license"
{
  "email": "$monokai_license_email",
  "license_key": "$monokai_license_key",
}
EOF
    )
  fi

  success "Configured Sublime Text"
}

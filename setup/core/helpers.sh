#!/usr/bin/env bash
# shellcheck disable=1091,2154

# Simple "does x exist/is x equal to" functions to use in boolean checks.
function command_exists()  { if command -v "${1}" &> /dev/null; then return 0; else return 1; fi } 
function command_missing() { if command -v "${1}" &> /dev/null; then return 1; else return 0; fi } 
function dir_exists()      { if [[ -d "${1}" ]]; then return 0; else return 1; fi }
function dir_missing()     { if [[ -d "${1}" ]]; then return 1; else return 0; fi }
function file_exists()     { if [[ -f "${1}" ]]; then return 0; else return 1; fi }
function file_missing()    { if [[ -f "${1}" ]]; then return 1; else return 0; fi }
function is_symlink()      { if [[ -L "${1}" ]]; then return 0; else return 1; fi }
function not_symlink()     { if [[ -L "${1}" ]]; then return 1; else return 0; fi }
# Tests for the functions above. If you uncomment this, it will run the tests and exit.
# source "${MYDIR}/setup/core/tests.sh"


function app_installed() {
  [[ -d "/Applications/$1.app" || -d "$HOME/Applications/$1.app" ]]
}


# Output functions
function info()    { echo -e "${GRAY}${1}${RESET}"; }
function attn()    { echo -e "${YELLOW}${1}${RESET}"; }
function success() { echo -e "${GREEN}${1}${RESET}"; }
function error()   { echo -e "${RED}${1}${RESET}" >&2; }
function fail()    { echo -e "${RED}${1}${RESET}" >&2; exit 1; }
# Verbose output functions
function v_info()  { if [[ "${VERBOSE}" == true ]]; then echo -e "${GRAY}${1}${RESET}"; fi; }


# Create directory if it doesn't already exist.
function create_directory() {
  v_info "Checking if directory ${RESET}${1}${GRAY} exists..."
  if dir_missing "${1}"; then
    info "Creating ${RESET}${1}${GRAY}"
    mkdir -p "${1}"
  else
    v_info "Directory ${RESET}${1}${GRAY} already exists"
  fi
}


# Bootstrap applies a whole section. Keep unrelated global repos, preferences
# and tool versions out of the app setup commands.
function run_local_mise() {
  MISE_CONFIG_DIR="$MYDIR/conf/mise" mise "$@"
}


# Scope mise to the requested module. Never force a conflicting file or directory.
function apply_dotfiles() {
  if command_missing mise; then
    fail "Cannot find mise! Run the brew module first."
  fi

  local target name backup
  for target in "$@"; do
    backup=""
    if file_exists "${target}" && not_symlink "${target}"; then
      # A matching copy is already deployed. Only back up files that will change.
      if mise dot status --missing "${target}" >/dev/null; then
        continue
      fi
      # Keep backups out of the SSH config.local* include glob.
      name="${target##*/}"
      backup="${target%/*}/.${name#.}.$(date '+%Y%m%d%H%M%S')"
      if [[ -e "${backup}" || -L "${backup}" ]]; then
        fail "Backup already exists: ${backup}"
      fi
      info "Backing up ${target} to ${backup}"
      mv "${target}" "${backup}"
    fi

    if ! mise dot apply --yes "${target}"; then
      if [[ -n "${backup}" && ! -e "${target}" && ! -L "${target}" ]]; then
        mv "${backup}" "${target}"
      fi
      fail "Could not deploy ${target}"
    fi
  done
}


function apply_work_dotfiles() {
  if [[ "${BREW_WORK}" == true ]]; then
    MISE_ENV=work apply_dotfiles "$@"
    return
  fi

  # Only unapply links still pointing to this checkout's work sources.
  local target
  for target in "$@"; do
    if is_symlink "${target}" && mise -E work dot status --missing "${target}" >/dev/null; then
      mise -E work dot unapply --yes "${target}"
    fi
  done
}


# Updates the values in the .env file.
# Usage:
#   update_env_file [varname] [description text]
function update_env_file() {
  echo -e "\n${GRAY}${2}: ${YELLOW}${!1}${RESET}"
  read -r -p "Enter new value or leave blank to keep it: " value
  if [[ "${value}" == "" ]]; then value="${!1}"; fi
  # If the string has whitespace, quote it.
  if [[ "${value}" = *[[:space:]]* ]]; then
    set_env_var "${1}" "\"${value}\""
  else
    set_env_var "${1}" "${value}"
  fi
}

# Set an env var in the .env file
# Usage:
#   set_env [varname] [value]
function set_env_var() {
  local varname="${1}"
  local value="${2}"
  local envfile="${MYDIR}/.env"

  if file_missing "${envfile}"; then
    info "Creating ${envfile}"
    touch "${envfile}"
  fi

  # If the var exists, but the value is different, update it
  if grep -w "${varname}" "${envfile}" >/dev/null; then
    if grep -w "${varname}=${value}" "${envfile}" >/dev/null; then
      v_info "${RESET}${varname}=${value}${GRAY} already set in .env"
      return
    else
      echo "Updating ${RESET}${varname}=${value}${GRAY} in .env"
      # sed -i~ "/^${varname}=/s/=.*/=${value}/" "${envfile}"
      sed -i '' -e "s|${varname}=.*|${varname}=${value}|g" "${envfile}"
    fi
  # If the var doesn't exist, create it.
  else
    info "Setting ${RESET}${varname}=${value}${GRAY} in .env"
    echo "${varname}=${value}" >> "${envfile}"
  fi
}

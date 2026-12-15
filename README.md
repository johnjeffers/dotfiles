# dotfiles

Run [`mise bootstrap`](https://mise.jdx.dev/bootstrap.html) from this checkout to set up an Apple Silicon Mac. Use `swup` from any directory to upgrade installed tools.

| Starting point | What to do |
| --- | --- |
| This Mac used `setup.sh` | [Migrate the existing checkout](#migrate-an-existing-mac) |
| This is a fresh macOS installation | [Set up a new Mac](#set-up-a-new-mac) |
| This Mac already uses mise for dotfiles | [Update software or pull dotfile changes](#everyday-use) |

> [!WARNING]
> Review these personal defaults before running `mise trust`. Applying them can replace existing settings. Keep the checkout in place because the shell configs, tool lists and iTerm2 preferences point into it.

## Migrate an existing Mac

### 1. Update the checkout in place

Start in the existing dotfiles directory. Save any uncommitted work before switching branches. Keep this terminal open through bootstrap because the linked shell files will start referring to new files as soon as you switch.

```sh
git status --short
brew update
brew install mise jq
```

The migration lives on the `mise` branch. Once it lands on `main`, use `main` in the Git commands below.

```sh
git fetch origin
git switch mise
git pull --ff-only
mise trust
```

### 2. Move software choices into profiles

Keep the existing `.env`. Check the three names, emails and repository paths against [.env.example](.env.example). If the file is missing, follow [Git identities](#git-identities) to create it or skip Git setup.

For each old flag set to `true`, add the corresponding profile to `.miserc.local.toml` in the checkout. Both files are Git-ignored.

| Old flag in `.env` | Profile |
| --- | --- |
| `BREW_BASE` | `base` |
| `BREW_HOME` | `home` |
| `BREW_WORK` | `work` |

For example, if `BREW_BASE` and `BREW_WORK` were true, use this in `.miserc.local.toml`.

```toml
env = ["base", "work"]
```

Leave the file absent for the minimal setup. The old `BREW_*` entries and `.first_run` marker are unused. You can remove them after migration. The [desktop and firewall profiles](#macos-preferences-and-firewall) are separate choices, even if you ran the old macOS preferences script.

### 3. Apply and check the migration

Follow [Preview, apply and verify](#preview-apply-and-verify) below. After a successful bootstrap, check these leftovers from the old setup.

- Inspect `~/.bash_profile.local`, `~/.bashrc.local`, `~/.zprofile.local` and `~/.zshrc.local` with `readlink`. Remove only dangling links to retired `.work` files in this checkout. Keep personal overrides.
- Check `~/.config/mise/config.toml` for old tool versions that override the [shared](conf/mise/tools.toml) or [work](conf/mise/tools.work.toml) versions. Keep machine-specific settings.
- Previously installed apps, Python tools and virtual environments stay in place. If this Mac no longer needs work settings, see [removing the work profile](#removing-the-work-profile).

## Set up a new Mac

### 1. Install the prerequisites

Run `xcode-select --install` and wait for Command Line Tools to finish installing. Install [Homebrew](https://brew.sh/), then load it in the current terminal and install mise and jq.

```sh
eval "$(/opt/homebrew/bin/brew shellenv)"
brew install mise jq
```

### 2. Clone into a permanent location

The example uses `~/git/personal`. Use your preferred repository root. The `--branch mise` option selects the migrated setup while `main` still contains the old installer. Omit it after the migration merges.

```sh
mkdir -p ~/git/personal
cd ~/git/personal
git clone --branch mise https://github.com/johnjeffers/dotfiles.git
cd dotfiles
mise trust
```

### 3. Choose profiles and Git identities

For a minimal Mac, skip the profile file. Otherwise create `.miserc.local.toml` beside `mise.toml` with one `env` line. For example, use `env = ["base", "home"]` for a personal Mac or `env = ["base", "work"]` for a work Mac. Add `"desktop"` or `"firewall"` to the list if desired. See [Profiles](#profiles) for the full list.

To configure Git, run the following once and supply the personal, public and work identities and their repository roots.

```sh
mise run git:init
```

This creates a private `.env`. Leave it absent to skip Git setup. The [Git configuration](conf/git/.gitconfig.global) uses SSH for GitHub and signs commits with `~/.ssh/id_ed25519.pub`. Provision the matching SSH key separately before using those features.

## Preview, apply and verify

Both installation paths finish here. Run the commands from the dotfiles checkout. Close Sublime Text and sign in to the Mac App Store for the apps in the [Brewfiles](brew).

Even without optional profiles, bootstrap installs the [minimal packages](brew/minimal.brewfile), Oh My Zsh, fonts, Package Control and [development tools](conf/mise/tools.toml). It configures Bash, Zsh, SSH, Starship, iTerm2 and Sublime Text. If `.env` exists, it also configures Git.

```sh
mise dot status
mise bootstrap --dry-run
if [ -f .env ]; then mise run git preview; fi
```

The dry run lists planned changes and skips hooks and tasks, so Git has its own preview. Review existing links and files, especially SSH, shell startup files and Sublime settings. Mise can repoint symlinks. `--skip-dirty` only skips managed repositories with local edits, such as Oh My Zsh.

When the plan looks right, apply it.

```sh
mise bootstrap --skip-dirty
```

**If regular files block new links**, review `mise dot status`. To replace **all conflicting regular files for the selected links**, run `mise run dotfiles:adopt` and retry `mise bootstrap --skip-dirty`. Adoption makes a hidden, timestamped backup beside each original and skips directories and symlinks. See [file backups](#dotfiles-and-development-tools) and [Git backups](#git-identities).

Verify the selected configuration. Check the output for missing files or settings that still differ.

```sh
mise dot status --missing
mise bootstrap macos defaults status --missing
if [ -f .env ]; then mise run git status; fi
```

If you selected `firewall`, also run `mise bootstrap firewall status`. Open a new Bash or Zsh session to load the new shell configuration.

Optional finishing steps include `mise run hostname` to rename the Mac and `mise run sublime:license` to save a Monokai Pro license. The license task keeps an existing license.

## Everyday use

**Upgrade installed software** from any directory in Bash or Zsh.

```sh
swup --dry-run
swup
```

The [update task](mise.toml) runs `brew upgrade --formula` and `mise upgrade --global`. It covers installed formulae outside the Brewfiles and respects configured tool versions. Updates skip bootstrap, project tools and cleanup. Use the apps' own updaters or the Mac App Store for GUI apps. Run `brew upgrade --cask` separately for eligible casks.

**Pick up repository changes** from the dotfiles checkout.

```sh
git pull --ff-only
mise bootstrap --dry-run
mise bootstrap --skip-dirty
```

Linked files reflect the pull immediately. Bootstrap installs new packages and tools, deploys new links and copies, and reapplies selected settings. To change profiles, edit `.miserc.local.toml` and repeat the two bootstrap commands.

## Profiles

The packages step always runs the [minimal Brewfile](brew/minimal.brewfile) first. Add any combination of profiles for one invocation, for example `mise -E base,work,desktop bootstrap --skip-dirty`. Use the same `-E` selection for previews, status and adoption.

| Profile | Adds |
| --- | --- |
| [base](brew/base.brewfile) | Extra command-line tools and desktop apps |
| [home](brew/home.brewfile) | Home applications |
| [work](brew/work.brewfile) | Work software, [work tool versions](conf/mise/tools.work.toml) and [shell and SSH links](mise.work.toml) |
| [desktop](mise.desktop.toml) | Personal Dock, Finder and scrolling preferences |
| [firewall](mise.firewall.toml) | Enable the macOS application firewall for the whole Mac |

To keep a selection for this checkout, put one `env` line in the Git-ignored `.miserc.local.toml`. This example enables all five profiles.

```toml
env = ["base", "home", "work", "desktop", "firewall"]
```

### Removing the work profile

Remove `work` from the selection and run `mise run work:remove`. This unlinks only work files still pointing at this checkout. It leaves other links, personal files, Git identities and installed software alone. Omitting a profile alone leaves deployed links in place.

### macOS preferences and firewall

Standard bootstrap points iTerm2 at [conf/iterm](conf/iterm). The `desktop` and `firewall` profiles are independent. Each can run on its own or as part of a full bootstrap. Removing a profile from the selection leaves previously applied settings in place.

The `desktop` profile puts the Dock on the left, hides recent apps, disables natural scrolling and uses small sidebar icons. Finder opens at home, searches the current folder, shows the path bar and keeps folders first. The profile also controls desktop drive icons, recent tags and `.DS_Store` files on network and USB volumes.

```sh
mise -E desktop bootstrap macos defaults status
mise -E desktop bootstrap macos defaults apply --dry-run
mise -E desktop bootstrap macos defaults apply
```

Mise leaves pinned apps, icon sizes and layout, menu bar sound, login behavior, Trash warnings and Touch ID for sudo alone. It leaves Finder and the Dock running. Some changes appear after the next login.

The `firewall` profile only enables the application firewall. Applying a change requires administrator privileges. Existing app rules stay in place.

```sh
mise -E firewall bootstrap firewall status
mise -E firewall bootstrap firewall apply --dry-run
mise -E firewall bootstrap firewall apply
```

### Shell settings

Bash and Zsh load [common.sh](conf/shell/common.sh) once at startup for Homebrew, paths, mise and `swup`. Interactive shells activate mise and initialize [Starship](conf/starship/starship.toml). Non-interactive login shells use mise shims.

Starship reads `KUBECONFIG` or `~/.kube/config` directly. It shows the active context and any explicit namespace. The prompt highlights `prod` in the context or user name. A cluster name alone won't trigger the warning. Run `starship module kubernetes` to preview it.

The work profile links `~/.config/dotfiles/work.sh` to [work.sh](conf/shell/work.sh) for development paths, AWS and OrbStack. Zsh also loads Google Cloud, libpq, the kubectl plugin and [work helpers](conf/zsh/work) for AWS, Terraform and Kubernetes. The installed link controls these settings, so changing projects or setting `MISE_ENV` does not switch them. Open a new terminal after switching profiles.

For personal overrides, login shells read `~/.bash_profile.local` or `~/.zprofile.local` after the shared settings. Interactive shells read `~/.bashrc.local` or `~/.zshrc.local` last. Mise leaves all four files alone.

If a shell was opened before migration finished and can't find `common.sh`, run the matching command from the checkout to repair the shell links, then open a new terminal.

```sh
# Shared settings only
mise dot apply "$HOME/.config/dotfiles/common.sh"

# Work Mac
mise -E work dot apply "$HOME/.config/dotfiles/common.sh" "$HOME/.config/dotfiles/work.sh"
```

## Run individual steps

| Command | Effect |
| --- | --- |
| `mise bootstrap --only packages` | Run the selected Brewfiles with `brew bundle install --no-upgrade` |
| `mise bootstrap repos apply --skip-dirty` | Clone Oh My Zsh into `~/.oh-my-zsh` if missing and skip local edits |
| `mise dot status` | Inspect links and copies |
| `mise dot apply --dry-run` | Preview file deployment |
| `mise dot apply` | Deploy links, fonts and Sublime Text settings |
| `mise bootstrap macos defaults apply` | Apply iTerm2 preferences and any selected [desktop settings](#macos-preferences-and-firewall) |
| `mise install` | Install tools from the active manifests |
| `mise run sublime:package-control` | Install Package Control if missing |
| `mise run git` | Apply the three Git configurations |
| `mise tasks` | List the available tasks |

Use `mise bootstrap` for the whole sequence. `mise run bootstrap` runs just its final task.

### Dotfiles and development tools

[Mise](mise.toml) links Bash, Zsh, SSH, Starship and the [shared tool manifest](conf/mise/tools.toml). Editing a linked file edits its source. Tool links go into mise's global `conf.d` directory, respecting `MISE_CONFIG_DIR` and `XDG_CONFIG_HOME`. Keep machine-specific settings in `~/.config/mise/config.toml`. Entries there can override the linked defaults. Check `mise config ls` outside the checkout to see which manifests apply.

Mise copies the [Monaco Nerd Fonts](fonts) and [Sublime Text settings](conf/sublime) as regular files. Close Sublime before applying settings. To keep local edits across setups, update the corresponding sources here. A [pre-deployment hook](conf/mise/backup.sh) backs up differing regular files next to the originals under hidden, timestamped names. It checks all active links and copies from this checkout, even for a targeted apply. Mise can repoint existing symlinks.

Homebrew provides a machine-wide `python3`. Setup leaves Apple's Python alone and skips Python development tools and virtual environments. Configure [Python with mise](https://mise.jdx.dev/lang/python.html) in projects that need it.

### Git identities

`mise run git:init` prompts for names, email addresses and repository directories. It creates a private, Git-ignored `.env` and leaves existing files alone. To change values later, edit `.env` using [.env.example](.env.example) as a reference.

The personal identity is the global default. Public and work repositories use conditional includes from their own roots, independently of software profiles. Use absolute or `~/` paths. The [Git task](conf/git/deploy.sh) resolves symlinks before rendering [the templates](mise.git.toml) so the same identity applies through a mounted volume and its symlink.

```sh
mise run git preview
mise run git
mise run git status
```

The task replaces whole files and backs up changed originals in a timestamped folder under `${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/`. Edit [conf/git](conf/git) to keep custom settings. Regular `mise dot apply` leaves Git alone.

## Tests

Run `/bin/bash tests/tooling.sh` with mise, Starship and jq 1.7 or newer on macOS. The suite uses temporary homes and a local Git repository. It checks shell startup, renders the prompt with sample Kubernetes contexts and verifies the desktop and firewall profiles using read-only checks. Test commands stand in for network downloads, Homebrew, upgrades and privileged hostname changes.

# dotfiles

My macOS setup for Apple Silicon. [Mise](https://mise.jdx.dev/bootstrap.html) runs setup from this checkout. Homebrew installs software from the [Brewfiles](brew). Keep the checkout in place because the shell configs, tool lists and iTerm2 preferences point into it.

> [!WARNING]
> These are my personal defaults. Review the files before trusting the checkout. Applying them can replace existing settings.

## New Mac

Install Xcode Command Line Tools with `xcode-select --install`. Once that finishes, install [Homebrew](https://brew.sh/) and sign in to the Mac App Store for the apps listed in the Brewfiles.

```sh
eval "$(/opt/homebrew/bin/brew shellenv)"
brew install mise jq
git clone https://github.com/johnjeffers/dotfiles.git
cd dotfiles
mise trust
```

Run the remaining commands from the checkout. Select any [profiles](#profiles) first. To configure Git, run `mise run git:init` once or supply your own [local settings](#git-identities). Bootstrap skips Git when `.env` is absent.

```sh
mise bootstrap --dry-run
mise bootstrap --skip-dirty
```

The preview lists commands and file changes. It skips hooks and tasks, so use `mise run git preview` to see the Git destinations. If regular files block new symlinks, review `mise dot status`, then run `mise run dotfiles:adopt` and retry bootstrap with the same profiles. The adoption task backs up **all conflicting regular files for the selected links** before replacing each with its link. It skips directories and symlinks.

Open a new Bash or Zsh session after setup. Run `mise run hostname` to rename the Mac or `mise run sublime:license` to save a Monokai Pro license locally. Both prompts are optional. The license task keeps an existing license.

## Profiles

The packages step always runs the [minimal Brewfile](brew/minimal.brewfile) first. Add any combination of profiles for one invocation, for example `mise -E base,work,desktop bootstrap --skip-dirty`. Use the same `-E` selection for previews, status and adoption.

| Profile | Adds |
| --- | --- |
| [base](brew/base.brewfile) | Extra command-line tools and desktop apps |
| [home](brew/home.brewfile) | Home applications |
| [work](brew/work.brewfile) | Work software, [work tool versions](conf/mise/tools.work.toml) and [shell and SSH links](mise.work.toml) |
| [desktop](mise.desktop.toml) | Personal Dock, Finder and scrolling preferences |
| [firewall](mise.firewall.toml) | Enable the macOS application firewall for the whole Mac |

To keep a selection for this checkout, create `.miserc.local.toml` beside `mise.toml`. Git ignores this file. For example, a work Mac with the extra utilities can use

```toml
env = ["base", "work"]
```

When migrating, translate the old `BREW_BASE`, `BREW_HOME` and `BREW_WORK` flags into this list. The flags in `.env` no longer select software. To switch off work, remove `work` from the selection and run `mise run work:remove`. This unlinks only work files still pointing at this checkout. It leaves other links, personal files, Git identities and installed software alone. Omitting a profile alone leaves deployed links in place.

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

**Upgrading an existing checkout** — Run the matching command from the checkout before opening a new terminal.

```sh
# Shared settings only
mise dot apply "$HOME/.config/dotfiles/common.sh"

# Work Mac
mise -E work dot apply "$HOME/.config/dotfiles/common.sh" "$HOME/.config/dotfiles/work.sh"
```

Check any old `.local` symlinks with `readlink`. Remove only dangling links to retired files in this checkout.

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

## Software updates

Run these in Bash or Zsh from any directory.

```sh
swup --dry-run
swup
```

The [update task](mise.toml) runs `brew upgrade --formula` and `mise upgrade --global`. This covers installed formulae outside the Brewfiles and respects configured tool versions. Updates skip bootstrap, project tools and cleanup. Use the apps' own updaters or the Mac App Store for GUI apps. Run `brew upgrade --cask` separately for eligible casks.

## Tests

Run `/bin/bash tests/tooling.sh` with mise, Starship and jq 1.7 or newer on macOS. The suite uses temporary homes and a local Git repository. It checks shell startup, renders the prompt with sample Kubernetes contexts and verifies the desktop and firewall profiles using read-only checks. Test commands stand in for network downloads, Homebrew, upgrades and privileged hostname changes.

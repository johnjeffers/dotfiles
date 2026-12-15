# dotfiles

For Apple Silicon Macs. **Set up once with `mise bootstrap`. Open a new terminal and run `swup` from anywhere to update software.** Use `swup --dry-run` to preview.

## New Mac

Run `xcode-select --install` and wait for Command Line Tools. Install [Homebrew](https://brew.sh/), sign in to the App Store for CopyClip and Pixelmator Pro, and close Sublime Text.

```sh
eval "$(/opt/homebrew/bin/brew shellenv)"
brew install mise
mise bootstrap --from https://github.com/johnjeffers/dotfiles.git --from-dir ~/git/personal/dotfiles
```

Mise clones the repo, installs software, links the shell and SSH files, and configures Git defaults, Starship, Oh My Zsh, iTerm2, fonts and Sublime Text. Keep the checkout in place. Set your [Git identity](#git) and open a new terminal.

**Work Mac** — Replace the last command above with the following. First setup saves `work` in this checkout's `.miserc.local.toml` for future runs of `swup`. It leaves an existing selection alone.

```sh
mise -E work bootstrap --from https://github.com/johnjeffers/dotfiles.git --from-dir ~/git/personal/dotfiles
```

## Existing Mac

In your existing checkout, save local edits, keep this terminal open and run `git pull --ff-only`. Install mise with `brew install mise` if needed. Review the [options](#options) before running setup.

```sh
mise bootstrap
```

Open a new terminal to load `swup`. Run `mise bootstrap` again after changing profiles or pulling configuration changes.

- **Coming from `setup.sh`** — The old minimal and base lists are now one [Brewfile](Brewfile). If you used `BREW_WORK=true`, select `work` below. Existing Git files stay in place. The old `.env` is ignored. Bootstrap removes an empty `.first_run` and retires this checkout's old SSH link once its replacement exists.
- **Coming from earlier mise configs** — Remove `base` and `home` from your selection. Install SuperDuper separately with `brew install --cask superduper` if needed. No packages are uninstalled by setup.
- **Conflicts** — Inspect `mise dot status`. Move conflicting directories or unrelated symlinks aside. To replace a regular file such as `~/.zprofile` after reviewing it, run `mise dot apply --force ~/.zprofile` and retry bootstrap. The [backup hook](conf/mise/backup.sh) saves differing regular files as hidden, timestamped siblings, including an existing Git config before its first edit. It checks all selected files even on a targeted apply. Use `mise bootstrap --skip-dirty` to leave a modified Oh My Zsh checkout alone.

## Options

The default needs no local file. To add options, put one line in the checkout's Git-ignored `.miserc.local.toml`. For example, this Mac gets work tools and desktop preferences.

```toml
env = ["work", "desktop"]
```

| Option | Effect |
| --- | --- |
| [work](mise.work.toml) | Adds the [work Brewfile](Brewfile.work), [mise tools](conf/mise/tools.work.toml), shell helpers and OrbStack SSH include |
| [desktop](mise.desktop.toml) | Applies [macOS preferences](#macos-preferences) and restarts Finder and the Dock |
| [firewall](mise.firewall.toml) | Enables the macOS application firewall with administrator privileges |

Preview with `mise bootstrap --dry-run`. It prints hooks without running them. Use `mise -E desktop bootstrap macos defaults status` or `mise -E firewall bootstrap firewall status` to inspect individual settings. Removing an option leaves installed software and applied preferences in place.

To retire work settings, remove `work` from the file, run `mise bootstrap unapply work` in the checkout and open a new terminal. It removes matching work links and keeps personal files and Git identities.

## macOS preferences

With `desktop` selected, **each full `mise bootstrap` restarts Finder and the Dock**, even if the preferences already match. Finish any Finder file transfers first. To preview just the macOS and iTerm2 preferences, run this from the checkout. Remove `--dry-run` to apply them.

```sh
mise -E desktop bootstrap --only macos-defaults --dry-run
```

- The Dock moves to the left, sets icon size to 40 and hides recent apps. Your pinned apps stay in place.
- Finder shows drives, the path bar and desktop item info. Desktop labels appear on the right. Icons snap to a grid with icon size 64 and spacing of 100 on the desktop and 60 in Finder windows.
- Sound stays in the menu bar and the sidebar uses small icons. The profile disables natural scrolling, the empty Trash warning and window restoration at login.

Run these commands individually from the checkout when needed. Setup and `swup` skip all three. Changing the hostname or enabling Touch ID requires administrator privileges.

| Command | Effect |
| --- | --- |
| `mise run dock:clear` | Asks before removing **all pinned apps** and restarting the Dock. Folders stay in place. |
| `mise run touch-id` | Enables Touch ID for `sudo` in `/etc/pam.d/sudo_local`. Preserves existing rules and skips an active Touch ID rule. |
| `mise run hostname` | Prompts for a name such as `office-mac`. Sets the computer and Bonjour names and uses `office-mac.local` as the hostname. Press Return to keep the current names. |

## Git

Mise adds one include to `~/.gitconfig` for [shared settings](conf/git/config). Keep names, email addresses and conditional includes in your own Git files. On a fresh Mac, substitute your details and provision your SSH key. Git uses SSH for GitHub and signs commits with `~/.ssh/id_ed25519.pub`.

```sh
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

For an optional public or work identity, use the directory containing those repositories. Resolve it first so the identity works through a symlinked `~/git` and on the underlying volume.

```sh
root=$(cd ~/git/mycompany && pwd -P) &&
  git config --file "$root/.gitconfig" user.name "Your Name" &&
  git config --file "$root/.gitconfig" user.email "you@company.example" &&
  git config --global "includeIf.gitdir/i:$root/.path" "$root/.gitconfig"
```

Check `git config user.email` inside a repository to verify the selection.

## What updates

- `swup` installs missing Brewfile entries, upgrades all Homebrew formulae and updates mise tools within their version constraints. GUI and App Store apps handle their own upgrades. It skips Git, dotfiles, app settings and macOS preferences.
- [Shared tools](conf/mise/tools.toml) provide Go and Node with its bundled npm. Homebrew supplies Python 3. Keep Wails, Biome and Python development tools in the projects that need them.
- Shell, SSH and Starship links point into this repo. Personal shell overrides go in `~/.bash_profile.local`, `~/.bashrc.local`, `~/.zprofile.local` or `~/.zshrc.local`. Personal SSH settings go in `~/.ssh/config.local`.
- Sublime Text gets [defaults](conf/sublime) only for missing files. To restore a default, quit Sublime, move that file out of `~/Library/Application Support/Sublime Text/Packages/User` and run `mise dot apply`.

Run `/bin/bash tests/tooling.sh` on macOS with mise, Starship and jq 1.7 or newer. Tests use temporary homes, local Git repositories and stand-ins for external services.

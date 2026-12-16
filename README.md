# dotfiles

For Apple Silicon Macs. **Run [`./setup.sh`](setup.sh) for both setup and updates.** In a new terminal, `dfsetup` is an alias for the same script from any directory. Both accept the same arguments.

| Command | Effect |
| --- | --- |
| `dfsetup` | Install and update software, apply dotfiles and run the selected [options](#options) |
| `dfsetup --dry-run` | Preview setup without applying changes |
| `dfsetup --only packages,tools` | Update software only |
| `dfsetup git` | Review or change your [Git name, emails and repository directories](#git) |

With `desktop` selected, **a full run restarts Finder and the Dock**. Finish any Finder file transfers first.

## New Mac

Run `xcode-select --install` and wait for Command Line Tools. Install [Homebrew](https://brew.sh/), sign in to the App Store for CopyClip and Pixelmator Pro, and close Sublime Text. On a work Mac, use `./setup.sh -E work` for the last command.

```sh
git clone https://github.com/johnjeffers/dotfiles.git ~/git/personal/dotfiles
cd ~/git/personal/dotfiles
./setup.sh
```

The script installs mise through Homebrew if needed. Mise installs software, links the shell and SSH files, and configures Starship, Oh My Zsh, iTerm2, fonts and Sublime Text. Answer the [Git setup](#git) prompts during installation. First-time work setup saves `work` in this checkout's `.miserc.local.toml` and leaves any existing selection alone. Keep the checkout in place and open a new terminal.

## Existing Mac

In your existing checkout, save local edits, keep this terminal open and run `git pull --ff-only`. Review the [options](#options) before running setup.

```sh
./setup.sh
```

Open a new terminal to load `dfsetup`. Run it after changing profiles, pulling configuration changes or whenever you want to update software.

- **Coming from the original setup modules** — The old minimal and base lists are now one [Brewfile](Brewfile). If you used `BREW_WORK=true`, select `work` below. The old `.env` is ignored. Enter your existing repository directories at the [Git prompts](#git) to reuse your name and emails. Setup removes an empty `.first_run` and retires this checkout's old SSH link once its replacement exists.
- **Coming from earlier mise configs** — Remove `base` and `home` from your selection. Install SuperDuper separately with `brew install --cask superduper` if needed. No packages are uninstalled by setup.
- **Conflicts** — Inspect `./setup.sh dot status`. Move conflicting directories or unrelated symlinks aside. To replace a regular file such as `~/.zprofile` after reviewing it, run `./setup.sh dot apply --force ~/.zprofile` and retry setup. The [backup hook](conf/mise/backup.sh) saves differing regular files as hidden, timestamped siblings, including an existing Git config before its first edit. It checks all selected files even on a targeted apply. Use `./setup.sh --skip-dirty` to leave a modified Oh My Zsh checkout alone.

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

Run `dfsetup` to apply your selection. Use `dfsetup -E desktop macos defaults status` or `dfsetup -E firewall firewall status` to inspect individual settings. Removing an option leaves installed software and applied preferences in place.

To retire work settings, remove `work` from the file, run `dfsetup unapply work` and open a new terminal. It removes matching work links and keeps personal files and Git identities.

## macOS preferences

Select `desktop` once in [options](#options). Each full run applies these preferences and restarts Finder and the Dock, even if the preferences already match.

- The Dock moves to the left, sets icon size to 40 and hides recent apps. Your pinned apps stay in place.
- Finder shows drives, the path bar and desktop item info. Desktop labels appear on the right. Icons snap to a grid with icon size 64 and spacing of 100 on the desktop and 60 in Finder windows.
- Sound stays in the menu bar and the sidebar uses small icons. The profile disables natural scrolling, the empty Trash warning and window restoration at login.

The following actions run only when explicitly requested. Changing the hostname or enabling Touch ID requires administrator privileges.

| Command | Effect |
| --- | --- |
| `dfsetup dock:clear` | Asks before removing **all pinned apps** and restarting the Dock. Folders stay in place. |
| `dfsetup touch-id` | Enables Touch ID for `sudo` in `/etc/pam.d/sudo_local`. Preserves existing rules and skips an active Touch ID rule. |
| `dfsetup hostname` | Prompts for a name such as `office-mac`. Sets the computer and Bonjour names and uses `office-mac.local` as the hostname. Press Return to keep the current names. |

## Git

On the first run, `./setup.sh` asks for the three repository directories, then **one name, one personal email and one work email**. Press Return to keep a suggested value from your Git files or type a replacement.

| Repositories | Suggested directory | Email |
| --- | --- | --- |
| Personal | `~/git/personal` | Personal (default) |
| Public | `~/git/public` | Personal |
| Work | `~/git/mycompany` | Work |

[Git setup](conf/git/setup.sh) creates missing directories and writes your name and personal email to `~/.gitconfig`. Only the work directory gets a conditional include. Its `.gitconfig` overrides just the email, even when `~/git` is a symlink. This works independently of the `work` software option.

Mise remembers only the three directories on this Mac. Routine updates skip the prompts. Use `dfsetup git` to change the settings or switch from separate public and work identities. Setup removes the matching public include and leaves the old public file in place. Check `git config user.email` inside a repository to verify the selection.

The [shared settings](conf/git/config) use SSH for GitHub and sign commits with `~/.ssh/id_ed25519.pub`. Provision the corresponding SSH key on a new Mac.

## What updates

- Setup installs missing Brewfile entries, upgrades all Homebrew formulae and updates mise tools within their version constraints. GUI and App Store apps handle their own upgrades. Use `dfsetup --only packages,tools` to skip dotfiles, app settings and macOS preferences.
- [Shared tools](conf/mise/tools.toml) provide Go and Node with its bundled npm. Homebrew supplies Python 3. Keep Wails, Biome and Python development tools in the projects that need them.
- Shell, SSH and Starship links point into this repo. Personal shell overrides go in `~/.bash_profile.local`, `~/.bashrc.local`, `~/.zprofile.local` or `~/.zshrc.local`. Personal SSH settings go in `~/.ssh/config.local`.
- Sublime Text gets [defaults](conf/sublime) only for missing files. To restore a default, quit Sublime, move that file out of `~/Library/Application Support/Sublime Text/Packages/User` and run `dfsetup dot apply`.

Run `/bin/bash tests/tooling.sh` on macOS with mise, Starship and jq 1.7 or newer. Tests use temporary homes, local Git repositories and stand-ins for external services.

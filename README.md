# dotfiles

Set up or update an Apple Silicon Mac with [`./setup.sh`](setup.sh). After setup, use its alias **`dfsetup`** from any directory.

Full setup enables the macOS firewall and Touch ID for `sudo` if needed. These changes require administrator privileges.

## New Mac

Run `xcode-select --install` and wait for Command Line Tools. Quit Sublime Text if it's open.

On a work Mac, use `./setup.sh -E work` for the last command to include the [work profile](#work-profile).

```sh
git clone https://github.com/johnjeffers/dotfiles.git ~/git/personal/dotfiles
cd ~/git/personal/dotfiles
./setup.sh
```

[Setup](mise.toml) installs missing tools, including Homebrew and mise, and links your dotfiles. Follow the [Git prompts](#git), then open a new terminal. Keep the checkout in place.

## Existing Mac

Run **`dfsetup`** to update software and reapply your settings. Every full run includes [macOS preferences](mise.toml) for the Dock, Finder, scrolling and menu bar.

To pick up changes to this repo, save local edits and run `git pull --ff-only && ./setup.sh` inside the checkout.

| Command | What it does |
| --- | --- |
| `dfsetup --help` | List commands and options |
| `dfsetup --dry-run` | Preview setup, including the commands that run software upgrades |
| `dfsetup --only packages,tools` | Update software only |
| `dfsetup git` | Change your name, emails or repository directories |
| `dfsetup hostname` | Rename the Mac |
| `dfsetup dock:clear` | Ask before removing **all pinned apps**. Restart the Dock only if needed |

Setup installs missing [Homebrew packages](mise.toml) and updates [mise tools](conf/mise/tools.toml). Homebrew upgrades all installed formulae without asking for confirmation. Use each app's updater for GUI apps.

### Inspect setup

| Command | What it does |
| --- | --- |
| `dfsetup status` | Check packages, tools, dotfiles, Oh My Zsh, Touch ID for `sudo`, macOS preferences and the firewall |
| `dfsetup status --missing` | Show the same report and exit with code `1` if any checked item differs |
| `dfsetup status --last-applied` | Show the last successful bootstrap run without checking current state |
| `dfsetup plan` | Preview package installs, firewall changes and hooks |
| `dfsetup settings status git` | Check shared Git settings separately from `dfsetup status` |
| `dfsetup packages status` | Check the configured Homebrew formulae and casks |
| `dfsetup dot status` | Check dotfiles for changes and conflicts |
| `dfsetup macos defaults status` | Check macOS preferences |
| `dfsetup firewall status` | Check the macOS firewall |

## Work profile

Run **`dfsetup -E work`** once to add [Homebrew packages](mise.work.toml), [tools](conf/mise/tools.work.toml), shell helpers and OrbStack SSH settings. Setup saves the selection in this checkout’s Git-ignored `.miserc.local.toml`. If that file already exists, add `"work"` to its `env` list yourself to keep the selection.

To unlink work files, remove `"work"` from that list, run `dfsetup unapply work` and open a new terminal. Installed software stays in place.

## Git

[Git setup](conf/git/setup.sh) asks for your repository directories, name and two emails on first use or if your Git configuration is incomplete. Press Return to keep a suggestion. Run `dfsetup git` to change these values.

- Personal and public repositories (`~/git/personal` and `~/git/public`) share your default email.
- Work repositories (`~/git/mycompany`) use your work email even without the `work` option.

Mise manages [shared Git settings](mise.toml) directly in `~/.gitconfig`.

Git uses SSH for GitHub and signs commits with `~/.ssh/id_ecdsa.pub`. Set up the corresponding key on a new Mac. The work email lives in the work directory’s `.gitconfig`. Check `git config user.email` inside any repository.

## Local files

- **Overrides** — Use `~/.bash_profile.local`, `~/.bashrc.local`, `~/.zprofile.local`, `~/.zshrc.local` or `~/.ssh/config.local`. Setup owns `/etc/pam.d/sudo_local`: add any other `sudo` PAM rules to [its entry](mise.toml).
- **Conflicts** — Run `./setup.sh dot status`. Move conflicting directories or symlinks aside. To replace a regular file such as `~/.zprofile`, review it first, then run `./setup.sh dot apply --force ~/.zprofile`.
- **Oh My Zsh** — Setup installs it if missing. Oh My Zsh handles its own updates.
- **Sublime Text** — Setup copies [defaults](conf/sublime) only for missing files. To restore one, quit Sublime Text, move the file out of `~/Library/Application Support/Sublime Text/Packages/User` and run `dfsetup dot apply`.

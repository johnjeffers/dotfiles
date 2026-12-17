# dotfiles

Set up or update an Apple Silicon Mac with [`./setup.sh`](setup.sh). After setup, use its alias **`dfsetup`** from any directory.

Full setup enables the macOS firewall and Touch ID for `sudo` if needed. These changes require administrator privileges. Check the firewall with `dfsetup firewall status`.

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

Run **`dfsetup`** to update software and reapply your settings. Every full run includes [macOS preferences](mise.toml) for the Dock, Finder, scrolling and menu bar. Finder and the Dock each restart only when their own preferences change.

To pick up changes to this repo, save local edits and run `git pull --ff-only && ./setup.sh` inside the checkout.

| Command | What it does |
| --- | --- |
| `dfsetup --help` | List commands and options |
| `dfsetup --dry-run` | Preview changes |
| `dfsetup --only packages,tools` | Update software only |
| `dfsetup macos defaults status` | Check macOS preferences |
| `dfsetup git` | Change your name, emails or repository directories |
| `dfsetup hostname` | Rename the Mac |
| `dfsetup dock:clear` | Ask before removing **all pinned apps**. Restart the Dock only if needed |

Setup installs missing [Brewfile](Brewfile) entries and upgrades Homebrew formulae and [mise tools](conf/mise/tools.toml). Use each app's updater for GUI apps.

## Work profile

Run **`dfsetup -E work`** once to add [software](Brewfile.work), [tools](conf/mise/tools.work.toml), shell helpers and OrbStack SSH settings. Setup saves the selection in this checkout’s Git-ignored `.miserc.local.toml`. If that file already exists, add `"work"` to its `env` list yourself to keep the selection.

To unlink work files, remove `"work"` from that list, run `dfsetup unapply work` and open a new terminal. Installed software stays in place.

## Git

[Git setup](conf/git/setup.sh) asks for your repository directories, name and two emails on first use or if your Git configuration is incomplete. Press Return to keep a suggestion. Run `dfsetup git` to change these values.

- Personal and public repositories (`~/git/personal` and `~/git/public`) share your default email.
- Work repositories (`~/git/mycompany`) use your work email even without the `work` option.

Mise manages [shared Git settings](mise.toml) directly in `~/.gitconfig`. Git uses SSH for GitHub and signs commits with `~/.ssh/id_ed25519.pub`. Set up the corresponding key on a new Mac. The work email lives in the work directory’s `.gitconfig`. Check `git config user.email` inside any repository.

## Local files

- **Overrides** — Use `~/.bash_profile.local`, `~/.bashrc.local`, `~/.zprofile.local`, `~/.zshrc.local` or `~/.ssh/config.local`.
- **Conflicts** — Run `./setup.sh dot status`. Move conflicting directories or symlinks aside. To replace a regular file such as `~/.zprofile`, review it first, then run `./setup.sh dot apply --force ~/.zprofile`. Setup [backs up](conf/mise/backup.sh) differing files beside the originals.
- **Oh My Zsh** — Run `dfsetup --skip-dirty` to leave a modified checkout alone.
- **Sublime Text** — Setup copies [defaults](conf/sublime) only for missing files. To restore one, quit Sublime Text, move the file out of `~/Library/Application Support/Sublime Text/Packages/User` and run `dfsetup dot apply`.

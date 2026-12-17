# dotfiles

Set up or update an Apple Silicon Mac with [`./setup.sh`](setup.sh). After setup, use its alias **`dfsetup`** from any directory.

Every full run enables the macOS firewall if it's off. This requires administrator privileges. Check its state with `dfsetup firewall status`.

## New Mac

Run `xcode-select --install` and wait for Command Line Tools. Quit Sublime Text if it's open.

On a work Mac, replace the last command with `./setup.sh -E work`. This saves the [work option](#options) unless `.miserc.local.toml` already exists.

```sh
git clone https://github.com/johnjeffers/dotfiles.git ~/git/personal/dotfiles
cd ~/git/personal/dotfiles
./setup.sh
```

[Setup](mise.toml) installs missing tools, including Homebrew and mise, and links your dotfiles. Follow the [Git prompts](#git), then open a new terminal. Keep the checkout in place.

## Existing Mac

Run **`dfsetup`** to update software and reapply your settings. With `desktop` enabled, **Finder and the Dock restart** on every full run. Finish Finder transfers first.

To pick up changes to this repo, save local edits and run `git pull --ff-only && ./setup.sh` inside the checkout.

| Command | What it does |
| --- | --- |
| `dfsetup --help` | List commands, options and profiles |
| `dfsetup --dry-run` | Preview changes |
| `dfsetup --only packages,tools` | Update software only |
| `dfsetup git` | Change your name, emails or repository directories |
| `dfsetup hostname` | Rename the Mac |
| `dfsetup touch-id` | Enable Touch ID for `sudo` |
| `dfsetup dock:clear` | Ask before removing **all pinned apps** and restarting the Dock |

Setup installs missing [Brewfile](Brewfile) entries and upgrades Homebrew formulae and [mise tools](conf/mise/tools.toml). Use each app's updater for GUI apps.

## Options

The default setup needs no local file. To remember options on this Mac, create `.miserc.local.toml` in the repo root and run `dfsetup`. Git ignores this file.

```toml
env = ["work", "desktop"]
```

- [work](mise.work.toml) adds [software](Brewfile.work), [tools](conf/mise/tools.work.toml), shell helpers and OrbStack SSH settings.
- [desktop](mise.desktop.toml) applies Dock, Finder, scrolling and menu bar preferences. Check with `dfsetup -E desktop macos defaults status`.

Removing an option leaves installed software and applied preferences in place. To unlink work files, remove `work`, run `dfsetup unapply work` and open a new terminal.

## Git

[Git setup](conf/git/setup.sh) asks once for your repository directories, name and two emails. Press Return to accept a suggestion.

- Personal and public repositories (`~/git/personal` and `~/git/public`) share your default email.
- Work repositories (`~/git/mycompany`) use your work email even without the `work` option.

Mise manages [shared Git settings](mise.toml) directly in `~/.gitconfig`. Git uses SSH for GitHub and signs commits with `~/.ssh/id_ed25519.pub`. Set up the corresponding key on a new Mac. Check `git config user.email` inside any repository.

## Local files

- **Overrides** — Use `~/.bash_profile.local`, `~/.bashrc.local`, `~/.zprofile.local`, `~/.zshrc.local` or `~/.ssh/config.local`.
- **Conflicts** — Run `./setup.sh dot status`. Move conflicting directories or symlinks aside. To replace a regular file such as `~/.zprofile`, review it first, then run `./setup.sh dot apply --force ~/.zprofile`. Setup [backs up](conf/mise/backup.sh) differing files beside the originals.
- **Oh My Zsh** — Run `dfsetup --skip-dirty` to leave a modified checkout alone.
- **Sublime Text** — Setup copies [defaults](conf/sublime) only for missing files. To restore one, quit Sublime Text, move the file out of `~/Library/Application Support/Sublime Text/Packages/User` and run `dfsetup dot apply`.

# dotfiles

Set up or update an Apple Silicon Mac with [`./setup.sh`](setup.sh). After setup, use its alias **`dfsetup`** from any directory.

Full setup enables the macOS firewall and Touch ID for `sudo` if needed. These changes require administrator privileges.

## New Mac

Run `xcode-select --install` and wait for Command Line Tools.

```sh
git clone https://github.com/johnjeffers/dotfiles.git ~/git/johnjeffers/dotfiles
cd ~/git/johnjeffers/dotfiles
./setup.sh
```

[Setup](mise.toml) installs missing tools, including Homebrew and mise, and links your dotfiles. Follow the [Git prompts](#git), then open a new terminal. Keep the checkout in place.

## Existing Mac

Run **`dfsetup`** to update software and reapply your settings. Every full run includes [macOS preferences](mise.toml) for the Dock, Finder, scrolling and menu bar.

To pick up changes to this repo, save local edits and run `git pull --ff-only && ./setup.sh` inside the checkout.

| Command | What it does |
| --- | --- |
| `dfsetup --help` | List commands, options and the parts that `--only` and `--skip` accept |
| `dfsetup --dry-run` | Preview setup, including the commands that run software upgrades |
| `dfsetup --only packages,tools` | Update software only |
| `dfsetup --only dotfiles` | Reapply dotfiles only |
| `dfsetup --skip packages,tools` | Apply settings without updating software |
| `dfsetup git` | Change your emails or work directory. Press Return to keep each one |
| `dfsetup hostname` | Rename the Mac |
| `dfsetup dock` | Ask before removing **all pinned apps**. Restart the Dock only if needed |

Setup installs missing [Homebrew packages](mise.toml) and updates [mise tools](conf/mise/tools.toml). Homebrew upgrades all installed formulae without asking for confirmation. Use each app's updater for GUI apps.

### Inspect setup

| Command | What it does |
| --- | --- |
| `dfsetup status` | Check packages, tools, dotfiles (including Git config), Oh My Zsh, Touch ID for `sudo`, the `~/git` folders, macOS preferences and the firewall |
| `dfsetup status --missing` | Show the same report and exit with code `1` if any checked item differs |
| `dfsetup status --last-applied` | Show the last successful bootstrap run without checking current state |
| `dfsetup plan` | Preview package installs, firewall changes and hooks |

## Git

The first full run asks for your two emails and work directory. mise saves the answers in `~/.local/state/mise/vars.toml`, not in this repo, and fills them into [conf/git/config](conf/git/config), which it writes to `~/.config/git/config`. Run `dfsetup git` to change them. It suggests your saved answers, so press Return to keep one.

- Personal and public repositories (`~/git/johnjeffers` and `~/git/public`, which setup creates) use your personal email.
- Work repositories use your work email. If the work directory is reached through a link such as `~/git`, `dfsetup git` saves its real path. On the first run, type the real path yourself.

Edit shared Git settings in [conf/git/config](conf/git/config), then run `dfsetup --only dotfiles`. Tools such as `gh` write their own settings to `~/.gitconfig`.

Git uses SSH for GitHub and signs commits with `~/.ssh/id_ecdsa.pub`. Set up the corresponding key on a new Mac. Check `git config user.email` inside any repository.

## Local files

- **Overrides** — Use `~/.bash_profile.local`, `~/.bashrc.local`, `~/.zprofile.local`, `~/.zshrc.local` or `~/.ssh/config.local`. Setup owns `/etc/pam.d/sudo_local`: add any other `sudo` PAM rules to [its entry](mise.toml).
- **Conflicts** — Run `./setup.sh dot status`. Move conflicting directories or symlinks aside. To replace a regular file such as `~/.zprofile`, review it first, then run `./setup.sh dot apply --force ~/.zprofile`.
- **Oh My Zsh** — Setup installs it if missing. Oh My Zsh handles its own updates.

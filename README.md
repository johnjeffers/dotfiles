# dotfiles

Stuff to make it more convenient to configure and update my computers.

> [!WARNING]
> **This is written for my personal needs.** The software and config files it installs are unlikely to be exactly what you want or need. It might be a good place to get ideas for your own setup scripts, though.<br><br>**This has only been tested on MacOS.** Some of this might work on Linux or Windows, but I don't know.

## How to Use This Repo

1. Install Xcode Command Line Tools. This installs `git`
   ```sh
   xcode-select --install
   ```
1. Clone this repo
   ```sh
   git clone https://github.com/johnjeffers/dotfiles.git
   ```
1. `cd` into the directory where you cloned the repo and run `./setup.sh --all`

## How it Works

Setup installs missing software with Homebrew and mise. Mise links configuration files from this checkout, so keep the checkout in place. Run `swup` separately for [software updates](#software-updates).

### Git Configuration

By default, the script creates directories and `.gitconfig` files under `$HOME` that will look something like this:

```
$HOME
├─ .gitconfig  <-- global .gitconfig
└─ git
   ├─ personal/
   ├─ public/
      └─ .gitconfig  <-- public-specific .gitconfig
   └─ company-name/
      └─ .gitconfig  <-- work-specific .gitconfig
```

Each `.gitconfig` is configured with name and email, so you can use different personas for personal, public, and work repos as necessary.

The actual directory locations can be overridden, and the script will prompt you to confirm or change those locations on its initial run.

### Dotfiles

[mise.toml](mise.toml) declares the shared Bash, Zsh, SSH, Starship and mise tool links. [mise.work.toml](mise.work.toml) adds the shell and SSH `.local` files and the work tool list. Editing a linked file edits its source in this checkout.

Mise copies the two [Monaco Nerd Fonts](fonts) and four [Sublime Text settings files](conf/sublime) as regular files. Sublime and Package Control can then save changes locally. To keep those changes across setups, edit the corresponding files in this checkout.

Use the existing setup modules for first-time installation and profile changes. Setup reads `BREW_WORK` from `.env` and asks mise to apply only the selected modules. For example, `./setup.sh --only zsh` handles only Zsh. To switch profiles, set `BREW_WORK` to `true` or `false`, then run `./setup.sh --only mise,bash,zsh,ssh`. Switching off work removes matching work links and keeps personal files and unrelated symlinks.

Setup moves an existing regular file to a hidden, timestamped backup next to the original before replacing it. It skips matching copies. If deployment fails and the destination is empty, setup restores the backup.

To inspect or apply the files directly, run these commands from the checkout. Use `-E work` for work machines and omit it for shared files only. The native commands use mise's environment selection independently of `.env`.

```sh
mise -E work dot status
mise -E work dot apply --dry-run
mise -E work dot apply
```

Review the preview first. **Direct `mise dot apply` overwrites changed copies without setup's backups.** For links, it stops at conflicting regular files and can repoint existing symlinks. Omitting `-E work` leaves previously deployed work links in place. Use the setup command above to remove them.

### Terminal and Sublime Text

After installing the apps, run `./setup.sh --only ohmyzsh,starship,iterm,sublime` or select individual modules.

| Module | What mise does |
| --- | --- |
| `ohmyzsh` | Clones Oh My Zsh into `~/.oh-my-zsh` if missing. Setup leaves existing local edits alone. The `zsh` module owns `.zshrc`. |
| `starship` | Links the prompt config and copies both fonts into `~/Library/Fonts`. |
| `iterm` | Sets iTerm2's custom preferences folder to [conf/iterm](conf/iterm) in this checkout and enables loading it. |
| `sublime` | Installs Package Control if missing and copies the package list, preferences, SublimeLinter and Terminal settings. |

The `sublime` module prompts for a missing Monokai Pro license and keeps it local. Mise leaves that file alone. Close Sublime Text before reapplying its settings so it can finish saving changes.

To preview these steps with mise, run `mise bootstrap --only repos,dotfiles,macos-defaults,task --dry-run` from the checkout. This includes all shared dotfiles. Add `-E work` before `bootstrap` to include work links. The `bootstrap` task runs `sublime:package-control`, which you can also run separately with `mise run --skip-tools sublime:package-control`.

### Install Software with Brew

The [minimal Brewfile](brew/minimal.brewfile) installs mise, Python 3, shell utilities and apps. The base, home and work Brewfiles are optional. Setup uses `brew bundle install --no-upgrade` for each selected file.

Homebrew provides a machine-wide `python3` for scripts. Setup leaves Apple's Python alone and skips Python development tools and virtual environments. For projects that need them, [configure Python with mise](https://mise.jdx.dev/lang/python.html) in the project directory.

### Development Tools

The `mise` module links the [shared tools](conf/mise/tools.toml) into mise's global config directory and runs `mise install`. Setting `BREW_WORK=true` in the checkout's local `.env` also enables [work tools](conf/mise/tools.work.toml), including `kubectl`. Projects can override these defaults in their own `mise.toml`.

On an existing machine with mise installed, run `./setup.sh --only mise` from this checkout. Setup asks the usual first-run questions if your local setup files are missing. Check `mise config ls` from outside the checkout. Keep machine-specific settings in `~/.config/mise/config.toml` and remove any duplicate tool declarations there after backing them up. Entries in that file can override the linked defaults.

Edit the shared or work manifest to change tools across machines. Rerun the module after adding tools or changing `BREW_WORK`. Disabling the work profile removes only this checkout's work tool link and leaves installed versions on disk.

## Software Updates

Open a new Zsh session after setup. Both commands work from any directory.

```sh
swup --dry-run  # preview the commands
swup            # run the updates
```

The [update task](mise.toml) runs in the dotfiles checkout. You can also run `mise run update` there directly. It upgrades all installed Homebrew formulae, including those outside the Brewfiles, and global mise tools within their configured versions. It leaves project-specific tools alone.

Updates skip setup prompts, configuration writes and explicit cleanup steps. Use each app's updater or the Mac App Store for GUI apps. Run `brew upgrade --cask` separately if you want Homebrew to update eligible casks.

Run `/bin/bash tests/tooling.sh` to check links, copies, backups, app setup, profile switching and update routing in a temporary home. It uses a local Git repository, previews macOS preference writes and stubs downloads and package upgrades.

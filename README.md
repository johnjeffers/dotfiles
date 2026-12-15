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

Setup installs missing software with Homebrew and mise, then links configuration files from this checkout. Keep the checkout in place. Run `swup` separately for [software updates](#software-updates).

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

### Dotfile Symlinks

The script will create symlinks to dotfiles that configure various programs. Currently, this includes:

* `~/.config/starship.toml`
* `~/.config/mise/conf.d/10-dotfiles.toml`
* `~/.config/mise/conf.d/20-dotfiles-work.toml` on work machines
* `~/.bashrc`
* `~/.bash_profile`
* `~/.zprofile`
* `~/.zshrc`

Setup backs up existing regular files before linking them. It also points iTerm2 at the [preferences file](conf/iterm) in this repo.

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

Run `/bin/bash tests/tooling.sh` to check setup and update routing in a temporary home with stubbed package managers.

# dotfiles

For Apple Silicon Macs. **Run `mise bootstrap` from this checkout to set up a Mac. Use `swup` from anywhere to install and update software.**

## First setup

**New Mac** — Run `xcode-select --install` and wait for Command Line Tools. Install [Homebrew](https://brew.sh/), then clone the repo into its permanent location.

```sh
eval "$(/opt/homebrew/bin/brew shellenv)"
mkdir -p ~/git/personal
cd ~/git/personal
git clone https://github.com/johnjeffers/dotfiles.git
cd dotfiles
```

**Coming from `setup.sh`** — Use your existing checkout. Save local edits, run `git pull --ff-only` and keep the terminal open through setup. Keep your `.env` and [translate the old Brew flags](#profiles) before running bootstrap.

**On either Mac**, sign in to the Mac App Store, close Sublime Text and review these personal defaults. For a minimal setup, skip the profile file. For extras, create `.miserc.local.toml` in the checkout with one line such as `env = ["base", "work"]`.

```sh
brew install mise
mise trust
mise bootstrap
```

Bootstrap installs the selected software, links dotfiles, installs Oh My Zsh, fonts and Package Control, and configures iTerm2 and Sublime Text. It uses existing Git identities or offers to set them up. Keep the checkout in place and **open a new terminal** to load the `swup` alias.

## Everyday use

```sh
swup
```

Use `swup --dry-run` to preview. From Bash or Zsh, `swup` installs missing software from your selected [Brewfiles](brew), upgrades all installed Homebrew formulae and installs and upgrades mise tools within their configured versions. This includes formulae installed outside the Brewfiles. Existing GUI apps and App Store apps keep their own update workflows.

`swup` uses the dotfiles checkout's profiles even inside another project. It skips Git configuration, dotfile deployment, app preferences, macOS settings and the firewall. After pulling dotfile changes or changing profiles, rerun `mise bootstrap` from the checkout to apply the full configuration.

## Profiles

The [minimal Brewfile](brew/minimal.brewfile) and [shared tools](conf/mise/tools.toml) always apply. Combine any of these profiles in the Git-ignored `.miserc.local.toml` beside `mise.toml`. The old `BREW_*` flags in `.env` and the `.first_run` marker are unused.

| Profile | Replaces | Adds |
| --- | --- | --- |
| [base](brew/base.brewfile) | `BREW_BASE=true` | Extra command-line tools and desktop apps |
| [home](brew/home.brewfile) | `BREW_HOME=true` | Home applications |
| [work](mise.work.toml) | `BREW_WORK=true` | [Work software](brew/work.brewfile), [tools](conf/mise/tools.work.toml), shell helpers and SSH settings |
| [desktop](mise.desktop.toml) | | Dock, Finder, scrolling and sidebar preferences |
| [firewall](mise.firewall.toml) | | Enable the macOS application firewall with administrator privileges |

For example, a personal Mac with the extra utilities and desktop preferences can use

```toml
env = ["base", "home", "desktop"]
```

For one invocation, use `mise -E base,work bootstrap`. This overrides the saved selection for that run. Use the same selection for previews and adoption.

Removing a profile leaves installed software, linked files and applied settings in place. To retire work settings, remove `work` from the selection, run `mise run work:remove` and open a new terminal. This removes only the work links pointing to this checkout. Personal files and Git identities stay in place.

## Setup reference

### Previews and conflicts

`mise bootstrap --dry-run` previews setup without running hooks or tasks. The preview shows the Brew commands. Use `mise run git preview` to check Git destinations when `.env` exists.

- **Conflicting files** — Inspect `mise dot status` before replacing anything. Mise can repoint symlinks. If regular files block links, `mise run dotfiles:adopt` backs up and replaces **all conflicting regular files for the selected links**. It skips directories and symlinks. Retry `mise bootstrap` afterward.
- **Local edits to Oh My Zsh** — Use `mise bootstrap --skip-dirty` to skip repositories with local changes. This flag only applies to managed repositories.
- **Backups** — The [backup hook](conf/mise/backup.sh) saves differing regular files beside the originals under hidden, timestamped names. It checks all selected links and copies, even for a targeted apply. Git has separate backups.
- **Old shell links** — Inspect the four `.local` files listed [below](#shell-settings) with `readlink`. Remove only dangling links to retired `.work` files in this checkout. If a new terminal can't find `common.sh`, finish bootstrap in the original terminal.

### Git identities

When `.env` is absent, interactive bootstrap offers to save your personal, public and work identities in that private, Git-ignored file. Press Return to skip. Unattended runs skip Git when `.env` is absent. To edit the values, see [.env.example](.env.example).

The personal identity is the default. Public and work identities follow their repository roots independently of software profiles. Use three distinct absolute or `~/` paths. The [Git task](conf/git/deploy.sh) resolves symlinks, renders [three files](mise.git.toml) and backs up changed originals under `${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/`. To keep custom settings, edit [the templates](conf/git).

Git uses SSH for GitHub and signs commits with `~/.ssh/id_ed25519.pub`. Provision the matching SSH key separately.

### Shell settings

Bash and Zsh load [common.sh](conf/shell/common.sh) for Homebrew, paths, mise and `swup`. Interactive shells initialize [Starship](conf/starship/starship.toml). Non-interactive login shells use mise shims.

- Login shells read `~/.bash_profile.local` or `~/.zprofile.local` after the shared settings.
- Interactive shells read `~/.bashrc.local` or `~/.zshrc.local` last. All four files are yours to edit.
- The installed [work link](conf/shell/work.sh) enables development paths, AWS and OrbStack. Work Zsh also loads Google Cloud, libpq, kubectl and [cloud helpers](conf/zsh/work).
- Starship reads `KUBECONFIG` or `~/.kube/config` directly. It highlights production contexts based on the context or user name. A cluster name alone won't trigger the warning.

### Files and tools

[Mise](mise.toml) links shell, SSH and Starship configs into this checkout. Editing a linked file edits its source. [Fonts](fonts) and [Sublime Text settings](conf/sublime) are copied. To keep changes across setups, edit their sources here.

Tool manifests link into mise's global `conf.d` directory. Check `mise config ls` outside the checkout for machine-specific overrides in `~/.config/mise/config.toml`. Homebrew supplies `python3`. Configure [Python tooling](https://mise.jdx.dev/lang/python.html) in projects that need it. Existing Python tools and virtual environments stay in place.

### Individual commands

Run these from the checkout. `mise bootstrap` runs the full setup. `mise run bootstrap` runs only the final task and its dependencies.

| Command | Effect |
| --- | --- |
| `mise tasks` | List tasks |
| `mise bootstrap --only packages` | Install missing software from the selected Brewfiles |
| `mise install` | Install tools from active mise manifests |
| `mise dot status --missing` | Check managed links and copies |
| `mise dot apply` | Deploy links, fonts and Sublime Text settings |
| `mise run git` | Reapply Git identities from `.env` |
| `mise run git status` | Verify all three Git configurations |
| `mise run hostname` | Rename the Mac |
| `mise run sublime:license` | Save a Monokai Pro license if missing |
| `mise -E desktop bootstrap macos defaults status` | Check iTerm2 and desktop preferences |
| `mise -E firewall bootstrap firewall status` | Check the firewall |

For either macOS check, replace `status` with `apply --dry-run` to preview or `apply` to make the change. Some desktop changes appear after the next login.

## Tests

Run `/bin/bash tests/tooling.sh` on macOS with mise, Starship and jq 1.7 or newer. The tests use temporary homes, local repositories, a local tool plugin and a stand-in for Homebrew. They only read or preview macOS and firewall settings.

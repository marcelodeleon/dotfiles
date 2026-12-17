# Dotfiles

Personal macOS configurations managed with [GNU Stow](https://www.gnu.org/software/stow/).

## What's Included

- **zshrc** - Zsh config with antidote, starship, and modular `.zshrc.d/`
- **ghostty** - Ghostty terminal emulator config
- **tmux** - Tmux config with plugins
- **git** - Global `.gitconfig` (aliases, work include). `~/.gitconfig-work` stays outside the repo.
- **pi-agent** - Pi settings, themes, and extensions
- **scripts** - Utility scripts installed into `~/.local/bin` (tmux sessionizer and Spotify now-playing status)
- **pyenv** - Per-project Python version management, initialized by the stowed Zsh configuration

> **Note:** Neovim configuration is in a separate repository.

## macOS bootstrap

The supported checkout root is `~/projects`. SSH access to GitHub must already
work: the bootstrap uses SSH for every repository and stops with an actionable
error rather than falling back to HTTPS.

On a new Mac, inspect the small first-run script if desired, then run:

```bash
curl -fsSL https://raw.githubusercontent.com/marcelodeleon/dotfiles/master/install.sh | bash
```

It installs Homebrew only when necessary, clones this repository into
`~/projects/dotfiles`, then runs the replayable bootstrap. It reconciles these
checkouts: `dotfiles`, `neovimconfig`, `skills`, and `plans`. Homebrew may
prompt for Command Line Tools or other prerequisites.

To replay the full workstation reconciliation later:

```bash
~/projects/dotfiles/bootstrap.sh
```

A clean checkout with an upstream is fetched and fast-forwarded. Dirty,
detached, divergent, no-upstream, or locally-ahead checkouts are never reset,
cleaned, rebased, stashed, or force-updated; their update is skipped and
reported. A non-Git destination or checkout with an unexpected `origin` stops
the bootstrap before setup uses it. Resolve those conditions manually with
`git -C <checkout> status` and `git -C <checkout> remote -v`.

## Partial reconciliation

`setup.sh` remains useful when only dotfiles need reconciliation. It requires
an initialized `brew` command, trusts the AeroSpace tap, installs dependencies
from `Brewfile`, and applies Stow links:

```bash
cd ~/projects/dotfiles
./setup.sh

# Dependencies only
brew bundle --file=~/projects/dotfiles/Brewfile
```

If Stow reports a conflict, it found an unmanaged path that it will not
replace. Inspect and move or back up that specific file yourself, then rerun
`setup.sh`; do not delete user data blindly. Likewise, the Neovim installer
rejects unrelated files at its managed destinations and prints the path to
move aside before retrying.

TPM is installed by Homebrew. After the first tmux reload, press `Ctrl-A`, then
`Shift-I` to install the configured tmux plugins (`tmux-resurrect` and
`tmux-continuum`). Start Neovim once after bootstrap so lazy.nvim, plugins,
Mason packages, and Treesitter parsers can bootstrap. For a Python project, use
its checked-in `.python-version` with `pyenv install "$(cat .python-version)"`;
for example, job-tracker currently requires Python 3.15.2.

## How It Works

Uses GNU Stow with three targets:
- `zshrc`, `tmux`, `aerospace`, `git`, `scripts` → `~`
  - `scripts/.local/bin/*` therefore lands in `~/.local/bin/`
- `ghostty`, `starship` → `~/.config` (XDG config directory)
- `pi-agent` → `~/.pi/agent`

The `.stowrc` file sets `~/.config` as the default target.

The setup script also links the licensed Dracula Pro Ghostty theme from the
private iCloud checkout into `~/.config/ghostty/themes/dracula-pro`. The theme
contents are intentionally not committed to this repository.

## Pi workflow

Pi-managed files in this repo live under `pi-agent/` and are symlinked into `~/.pi/agent`.

- Theme edits are reflected immediately for the active custom theme.
- Extension and keybinding changes can be applied with `/reload`.
- `auth.json`, `sessions/`, and `trust.json` stay outside the repo.

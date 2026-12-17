# Dotfiles

Personal configurations managed with [GNU Stow](https://www.gnu.org/software/stow/).

## What's Included

- **zshrc** - Zsh config with antidote, starship, and modular `.zshrc.d/`
- **ghostty** - Ghostty terminal emulator config
- **tmux** - Tmux config with plugins
- **git** - Global `.gitconfig` (aliases, work include). `~/.gitconfig-work` stays outside the repo.
- **pi-agent** - Pi settings, themes, and extensions
- **scripts** - Utility scripts installed into `~/.local/bin` (tmux sessionizer and Spotify now-playing status)

> **Note:** Neovim configuration is in a separate repository.

## Setup

```bash
# Clone the repository
git clone https://github.com/yourusername/dotfiles.git ~/dotfiles
cd ~/dotfiles

# Trust the AeroSpace tap, install declared dependencies, and create symlinks
./setup.sh
```

`setup.sh` trusts the `nikitabobko/tap` AeroSpace tap, installs the
command-line dependencies declared in `Brewfile` with `brew bundle`, then
creates the configuration symlinks. Its staged output makes each step explicit.
To reconcile only the dependencies later, run
`brew bundle --file=~/projects/dotfiles/Brewfile`.

TPM is installed by Homebrew. After the first tmux reload, press `Ctrl-A`, then
`Shift-I` to install the configured tmux plugins (`tmux-resurrect` and
`tmux-continuum`).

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

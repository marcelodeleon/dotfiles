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

# Run setup
cd ~/dotfiles
./setup.sh
```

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

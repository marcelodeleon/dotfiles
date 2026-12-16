#!/usr/bin/env bash
set -e

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DOTFILES_DIR"

# Packages that stow to ~ (home)
HOME_PACKAGES=(zshrc tmux aerospace git scripts)

# Packages that stow to ~/.config (via .stowrc default)
CONFIG_PACKAGES=(ghostty starship)

# Packages that stow to ~/.pi/agent
PI_PACKAGES=(pi-agent)

echo "Setting up dotfiles from $DOTFILES_DIR"

# Keep these as real directories so Stow links individual files instead of
# folding the whole directory into the repository.
mkdir -p ~/.local/bin
mkdir -p ~/.config/ghostty/themes

# Install the licensed Dracula Pro Ghostty theme without copying it into this
# public dotfiles repository.
DRACULA_PRO_GHOSTTY_THEME="$HOME/Library/Mobile Documents/com~apple~CloudDocs/Documents/dracula-pro/themes/ghostty/pro"
if [[ -f "$DRACULA_PRO_GHOSTTY_THEME" ]]; then
  ln -sfn "$DRACULA_PRO_GHOSTTY_THEME" ~/.config/ghostty/themes/dracula-pro
else
  echo "Warning: Dracula Pro Ghostty theme not found at:"
  echo "  $DRACULA_PRO_GHOSTTY_THEME"
fi

# Stow home-targeted packages
for pkg in "${HOME_PACKAGES[@]}"; do
  echo "Stowing $pkg -> ~"
  stow -t ~ "$pkg"
done

# Stow config-targeted packages (uses .stowrc)
for pkg in "${CONFIG_PACKAGES[@]}"; do
  echo "Stowing $pkg -> ~/.config"
  stow "$pkg"
done

# Stow pi packages
for pkg in "${PI_PACKAGES[@]}"; do
  echo "Stowing $pkg -> ~/.pi/agent"
  mkdir -p ~/.pi/agent
  stow -t ~/.pi/agent "$pkg"
done

echo "Done!"

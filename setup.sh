#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$DOTFILES_DIR"

# Packages that stow to ~ (home)
HOME_PACKAGES=(zshrc tmux aerospace git scripts)

# Packages that stow to ~/.config (via .stowrc default)
CONFIG_PACKAGES=(ghostty starship)

# Packages that stow to ~/.pi/agent
PI_PACKAGES=(pi-agent)

if [[ -t 1 ]]; then
  BOLD=$'\033[1m'
  DIM=$'\033[2m'
  PURPLE=$'\033[38;2;149;128;255m'
  PINK=$'\033[38;2;255;128;191m'
  GREEN=$'\033[38;2;138;255;128m'
  YELLOW=$'\033[38;2;255;255;128m'
  RED=$'\033[38;2;255;149;128m'
  RESET=$'\033[0m'
else
  BOLD= DIM= PURPLE= PINK= GREEN= YELLOW= RED= RESET=
fi

stage() {
  printf '\n%s%s━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━%s\n' "$PURPLE" "$BOLD" "$RESET"
  printf '%s%s  %s%s\n' "$PURPLE" "$BOLD" "$1" "$RESET"
  printf '%s%s━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━%s\n' "$PURPLE" "$BOLD" "$RESET"
}

info() {
  printf '%s›%s %s\n' "$PINK" "$RESET" "$1"
}

warn() {
  printf '%sWarning:%s %s\n' "$YELLOW" "$RESET" "$1" >&2
}

stage "Dotfiles setup"
info "Repository: $DOTFILES_DIR"

if ! command -v brew >/dev/null 2>&1; then
  printf '%sError:%s Homebrew is required. Install it from https://brew.sh first.\n' "$RED" "$RESET" >&2
  exit 1
fi

stage "1/4  Homebrew dependencies"
info "Trusting the AeroSpace tap"
brew trust nikitabobko/tap
info "Installing and updating Brewfile dependencies"
brew bundle --file "$DOTFILES_DIR/Brewfile"

stage "2/4  Preparing directories"
# Keep these as real directories so Stow links individual files instead of
# folding the whole directory into the repository.
mkdir -p ~/.local/bin
mkdir -p ~/.config/ghostty/themes
mkdir -p ~/.pi/agent
info "Directories are ready"

stage "3/4  Ghostty theme"
# Install the licensed Dracula Pro Ghostty theme without copying it into this
# public dotfiles repository.
DRACULA_PRO_GHOSTTY_THEME="$HOME/Library/Mobile Documents/com~apple~CloudDocs/Documents/dracula-pro/themes/ghostty/pro"
if [[ -f "$DRACULA_PRO_GHOSTTY_THEME" ]]; then
  ln -sfn "$DRACULA_PRO_GHOSTTY_THEME" ~/.config/ghostty/themes/dracula-pro
  info "Linked Dracula Pro theme"
else
  warn "Dracula Pro Ghostty theme not found at: $DRACULA_PRO_GHOSTTY_THEME"
fi

stage "4/4  Linking configuration"
for pkg in "${HOME_PACKAGES[@]}"; do
  info "Stowing $pkg → ~"
  stow -t ~ "$pkg"
done

for pkg in "${CONFIG_PACKAGES[@]}"; do
  info "Stowing $pkg → ~/.config"
  stow "$pkg"
done

for pkg in "${PI_PACKAGES[@]}"; do
  info "Stowing $pkg → ~/.pi/agent"
  stow -t ~/.pi/agent "$pkg"
done

printf '\n%s%s✓ Setup complete.%s %sReload the tmux config with Ctrl-A, Shift-R; then press Ctrl-A, Shift-I to install its plugins.%s\n' \
  "$GREEN" "$BOLD" "$RESET" "$DIM" "$RESET"

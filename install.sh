#!/usr/bin/env bash
# First-run entry point for a new macOS workstation. Review before remote use.
set -euo pipefail

DOTFILES_REMOTE="git@github.com:marcelodeleon/dotfiles.git"
PROJECTS_ROOT="${PROJECTS_ROOT:-$HOME/projects}"
DOTFILES_DIR="$PROJECTS_ROOT/dotfiles"

info() { printf '==> %s\n' "$*"; }
fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }

[[ "$(uname -s)" == "Darwin" ]] || fail "This installer supports macOS only."

initialize_homebrew() {
  local brew_bin=""

  if command -v brew >/dev/null 2>&1; then
    brew_bin="$(command -v brew)"
  elif [[ -x /opt/homebrew/bin/brew ]]; then
    brew_bin=/opt/homebrew/bin/brew
  elif [[ -x /usr/local/bin/brew ]]; then
    brew_bin=/usr/local/bin/brew
  fi

  if [[ -z "$brew_bin" ]]; then
    info "Installing Homebrew (the official installer may prompt for prerequisites)"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    if [[ -x /opt/homebrew/bin/brew ]]; then
      brew_bin=/opt/homebrew/bin/brew
    elif [[ -x /usr/local/bin/brew ]]; then
      brew_bin=/usr/local/bin/brew
    else
      fail "Homebrew installation finished but brew was not found in a standard prefix."
    fi
  fi

  eval "$("$brew_bin" shellenv)"
  command -v brew >/dev/null 2>&1 || fail "Could not initialize Homebrew in this shell."
}

validate_dotfiles_checkout() {
  [[ -d "$DOTFILES_DIR" ]] || fail "$DOTFILES_DIR exists but is not a directory."
  git -C "$DOTFILES_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1 \
    || fail "$DOTFILES_DIR is not a Git checkout; move it aside before continuing."
  local canonical_dotfiles_dir
  canonical_dotfiles_dir="$(cd "$DOTFILES_DIR" && pwd -P)"
  [[ "$(git -C "$DOTFILES_DIR" rev-parse --show-toplevel)" == "$canonical_dotfiles_dir" ]] \
    || fail "$DOTFILES_DIR is not the root of its Git checkout."
  local origin
  origin="$(git -C "$DOTFILES_DIR" remote get-url origin 2>/dev/null)" \
    || fail "$DOTFILES_DIR has no origin remote; expected $DOTFILES_REMOTE."
  [[ "$origin" == "$DOTFILES_REMOTE" ]] \
    || fail "$DOTFILES_DIR has origin $origin; expected $DOTFILES_REMOTE. Refusing to use an unknown checkout."
  if [[ -n "$(git -C "$DOTFILES_DIR" status --porcelain)" ]]; then
    printf 'Warning: dotfiles checkout has local changes; bootstrap will preserve them and skip its self-update.\n' >&2
  fi
}

info "Checking macOS and Homebrew"
initialize_homebrew

mkdir -p "$PROJECTS_ROOT"
if [[ -e "$DOTFILES_DIR" || -L "$DOTFILES_DIR" ]]; then
  info "Validating existing dotfiles checkout"
  validate_dotfiles_checkout
else
  info "Checking SSH access to GitHub for $DOTFILES_REMOTE"
  git ls-remote --exit-code "$DOTFILES_REMOTE" HEAD >/dev/null \
    || fail "Cannot access $DOTFILES_REMOTE over SSH. Configure and authorize an SSH key, then retry."
  info "Cloning dotfiles into $DOTFILES_DIR"
  git clone "$DOTFILES_REMOTE" "$DOTFILES_DIR"
fi

info "Running replayable bootstrap from $DOTFILES_DIR"
exec "$DOTFILES_DIR/bootstrap.sh"

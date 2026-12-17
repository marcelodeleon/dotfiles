#!/usr/bin/env bash
# Replayable macOS workstation reconciliation.
set -euo pipefail

DOTFILES_REMOTE="git@github.com:marcelodeleon/dotfiles.git"
NEOVIM_REMOTE="git@github.com:marcelodeleon/neovimconfig.git"
SKILLS_REMOTE="git@github.com:marcelodeleon/skills.git"
PLANS_REMOTE="git@github.com:marcelodeleon/plans.git"
PROJECTS_ROOT="${PROJECTS_ROOT:-$HOME/projects}"
DOTFILES_DESTINATION="$PROJECTS_ROOT/dotfiles"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

REPORT_ITEMS=()
WARNINGS=()

info() { printf '==> %s\n' "$*"; }
warn() { printf 'Warning: %s\n' "$*" >&2; WARNINGS+=("$*"); }
fail() { printf 'Error: %s\n' "$*" >&2; return 1; }
report() { REPORT_ITEMS+=("$1: $2"); }

require_macos() {
  [[ "$(uname -s)" == "Darwin" ]] || fail "This bootstrap supports macOS only."
}

require_command() {
  command -v "$1" >/dev/null 2>&1 || fail "Required command '$1' is not on PATH. $2"
}

validate_repo() {
  local name="$1" remote="$2" destination="$3" origin root canonical_destination

  [[ -d "$destination" ]] || { fail "$name destination is not a directory: $destination"; return 1; }
  canonical_destination="$(cd "$destination" && pwd -P)" \
    || { fail "$name destination cannot be resolved: $destination"; return 1; }
  git -C "$destination" rev-parse --is-inside-work-tree >/dev/null 2>&1 \
    || { fail "$name destination is not a Git checkout: $destination"; return 1; }
  root="$(git -C "$destination" rev-parse --show-toplevel)"
  [[ "$root" == "$canonical_destination" ]] \
    || { fail "$name destination is not the root of its Git checkout: $destination"; return 1; }
  origin="$(git -C "$destination" remote get-url origin 2>/dev/null)" \
    || { fail "$name checkout has no origin remote; expected $remote."; return 1; }
  [[ "$origin" == "$remote" ]] \
    || { fail "$name origin is '$origin'; expected '$remote'. Refusing to use an unknown checkout."; return 1; }
}

ensure_repo() {
  local name="$1" remote="$2" destination="$3" skip_update="${4:-false}"
  local upstream

  if [[ ! -e "$destination" && ! -L "$destination" ]]; then
    info "Cloning $name into $destination"
    if git clone "$remote" "$destination"; then
      report "$name" "cloned"
      return 0
    fi
    report "$name" "failed to clone"
    fail "$name could not be cloned. Confirm network and SSH access to $remote."
    return 1
  fi

  if ! validate_repo "$name" "$remote" "$destination"; then
    report "$name" "failed validation"
    return 1
  fi

  if [[ "$skip_update" == true ]]; then
    report "$name" "validated; self-update skipped while bootstrap is executing"
    return 0
  fi

  if [[ -n "$(git -C "$destination" status --porcelain)" ]]; then
    warn "$name has local changes; skipped update and preserved the worktree."
    report "$name" "skipped update (dirty worktree)"
    return 0
  fi

  if ! git -C "$destination" symbolic-ref --quiet HEAD >/dev/null; then
    warn "$name is on a detached HEAD; skipped update. Inspect it with git -C '$destination' status."
    report "$name" "skipped update (detached HEAD)"
    return 0
  fi

  if ! upstream="$(git -C "$destination" rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null)"; then
    warn "$name has no upstream for its current branch; skipped update. Set an upstream before replaying."
    report "$name" "skipped update (no upstream)"
    return 0
  fi

  info "Fetching $name"
  if ! git -C "$destination" fetch --quiet origin; then
    report "$name" "failed to fetch"
    fail "$name could not fetch from origin. Check network and SSH access, then retry."
    return 1
  fi

  if git -C "$destination" merge-base --is-ancestor "$upstream" HEAD; then
    if [[ "$(git -C "$destination" rev-parse HEAD)" == "$(git -C "$destination" rev-parse "$upstream")" ]]; then
      report "$name" "already current"
    else
      warn "$name has local commits ahead of $upstream; preserved them without updating."
      report "$name" "skipped update (local commits ahead)"
    fi
    return 0
  fi

  if git -C "$destination" merge-base --is-ancestor HEAD "$upstream"; then
    info "Fast-forwarding $name"
    if git -C "$destination" merge --ff-only "$upstream"; then
      report "$name" "fast-forwarded"
      return 0
    fi
    report "$name" "could not fast-forward"
    fail "$name could not fast-forward safely. Inspect it with git -C '$destination' status."
    return 1
  fi

  warn "$name has diverged from $upstream; skipped update. Inspect it with git -C '$destination' status."
  report "$name" "skipped update (diverged)"
  return 0
}

run_required_step() {
  local name="$1"
  shift
  info "$name"
  if "$@"; then
    report "$name" "completed"
  else
    report "$name" "failed"
    fail "$name failed; resolve the error above and replay bootstrap."
    return 1
  fi
}

print_summary() {
  local item
  printf '\nBootstrap summary:\n'
  for item in "${REPORT_ITEMS[@]}"; do
    printf '  - %s\n' "$item"
  done
  if ((${#WARNINGS[@]})); then
    printf '\nWarnings (no local work was changed):\n' >&2
    for item in "${WARNINGS[@]}"; do
      printf '  - %s\n' "$item" >&2
    done
  fi
}

main() {
  require_macos
  require_command git "Install Xcode Command Line Tools, then retry."
  require_command brew "Run ./install.sh to install and initialize Homebrew, then retry."

  mkdir -p "$PROJECTS_ROOT"
  [[ "$REPO_ROOT" == "$DOTFILES_DESTINATION" ]] \
    || { fail "Run bootstrap from its canonical checkout: $DOTFILES_DESTINATION"; exit 1; }
  if ! ensure_repo "Dotfiles" "$DOTFILES_REMOTE" "$DOTFILES_DESTINATION" true; then
    print_summary
    exit 1
  fi
  if ! ensure_repo "Neovim configuration" "$NEOVIM_REMOTE" "$PROJECTS_ROOT/neovimconfig"; then
    print_summary
    exit 1
  fi
  if ! ensure_repo "Skills" "$SKILLS_REMOTE" "$PROJECTS_ROOT/skills"; then
    print_summary
    exit 1
  fi
  if ! ensure_repo "Plans" "$PLANS_REMOTE" "$PROJECTS_ROOT/plans"; then
    print_summary
    exit 1
  fi

  run_required_step "Dotfiles setup" "$REPO_ROOT/setup.sh" || { print_summary; exit 1; }
  run_required_step "Neovim setup" "$PROJECTS_ROOT/neovimconfig/install" || { print_summary; exit 1; }
  require_command pi "Install Pi and ensure it is on PATH before registering skills." || { print_summary; exit 1; }
  run_required_step "Pi skills registration" "$PROJECTS_ROOT/skills/scripts/install-pi.sh" || { print_summary; exit 1; }

  print_summary
  printf '\nManual follow-ups:\n'
  printf '  - Start Neovim once to bootstrap lazy.nvim, plugins, Mason packages, and Treesitter parsers.\n'
  printf '  - Reload tmux with Ctrl-A, Shift-R; then press Ctrl-A, Shift-I to install configured tmux plugins.\n'
}

if [[ "${BOOTSTRAP_LIBRARY:-false}" != true ]]; then
  main "$@"
fi

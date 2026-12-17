# Use per-project Python versions selected by pyenv (for example, .python-version).
if command -v pyenv >/dev/null 2>&1; then
  export PYENV_ROOT="${PYENV_ROOT:-$HOME/.pyenv}"
  eval "$(pyenv init - zsh)"
fi

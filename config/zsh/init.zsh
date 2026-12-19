# -------- Tool initialization

if command -v zoxide &>/dev/null; then
  eval "$(zoxide init zsh)"
fi

if command -v fzf &>/dev/null; then
  if [[ -f /usr/share/fzf/completion.zsh ]]; then
    source /usr/share/fzf/completion.zsh
  fi
  if [[ -f /usr/share/fzf/key-bindings.zsh ]]; then
    source /usr/share/fzf/key-bindings.zsh
  fi
fi

if [[ -r "${CARGO_HOME:-$XDG_DATA_HOME/cargo}/env" ]]; then
  source "${CARGO_HOME:-$XDG_DATA_HOME/cargo}/env"
fi

if command -v fnm &>/dev/null; then
  export FNM_DIR="${FNM_DIR:-$XDG_DATA_HOME/fnm}"
  eval "$(fnm env)"
fi

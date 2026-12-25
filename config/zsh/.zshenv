# Zsh environment: sourced for every Zsh, including non-interactive shells.
# ZDOTDIR is set by ~/.zshenv (Dotfiles: config/home/.zshenv, linked via
# links.manifest), which sources this file right after setting it.

export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"

# Single source of shared user environment (also used by UWSM).
if [ -r "$XDG_CONFIG_HOME/uwsm/env.d/20-user" ]; then
  . "$XDG_CONFIG_HOME/uwsm/env.d/20-user"
fi

# Omarchy environment bootstrap: OMARCHY_PATH, mise shims, ~/.local/bin.
if [ -z "${_OMARCHY_ENV_BOOTSTRAPPED:-}" ] && [ -r /usr/share/omarchy/default/bash/env-bootstrap ]; then
  . /usr/share/omarchy/default/bash/env-bootstrap
fi

# Zsh history lives in XDG state, not in $ZDOTDIR or $HOME.
export HISTFILE="$XDG_STATE_HOME/zsh/history"
export HISTSIZE=10000
export SAVEHIST=10000

# -------- Completion

# >> Loading the required modules
zmodload zsh/complist

# >> Keep all completion state under XDG cache, never in $HOME or $ZDOTDIR.
ZSH_CACHE_DIR="$XDG_CACHE_HOME/zsh"
mkdir -p "$ZSH_CACHE_DIR"
ZSH_COMPDUMP="$ZSH_CACHE_DIR/zcompdump"

# >> Optimize Initialization
# Only run compinit if it hasn't been run yet.
if ! type compdef > /dev/null 2>&1; then
  autoload -Uz compinit
  if [[ -s "$ZSH_COMPDUMP" ]]; then
    # -C skips security checks on cached files (speed boost).
    compinit -C -d "$ZSH_COMPDUMP"
  else
    compinit -d "$ZSH_COMPDUMP"
  fi
fi

# >> Dynamic completions for rn-* scripts
if command -v rn-generate-completions &>/dev/null; then
  eval "$(rn-generate-completions)"
fi

# Compile the completion dump file for faster loading.
if [[ -s "$ZSH_COMPDUMP" && (! -s "${ZSH_COMPDUMP}.zwc" || "$ZSH_COMPDUMP" -nt "${ZSH_COMPDUMP}.zwc") ]]; then
  zcompile "$ZSH_COMPDUMP" 2>/dev/null || true
fi

# >> Completion options
_comp_options+=(globdots)

# >> Useful zstyles
zstyle ':completion:*' menu select

# >> Menu navigation
bindkey -M menuselect 'h' vi-backward-char
bindkey -M menuselect 'k' vi-up-line-or-history
bindkey -M menuselect 'j' vi-down-line-or-history
bindkey -M menuselect 'l' vi-forward-char

# >> Zstyles
# Define the completers used for every completion
zstyle ':completion:*' completer _extensions _complete _approximate

# Use cache for every completion
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "$ZSH_CACHE_DIR/.zcompcache"

# Sort file completions by last modification
zstyle ':completion:*' file-sort modification

# Grouping completions
zstyle ':completion:*' group-name ''

# Colorful menu select
zstyle ':completion:*:*:*:*:default' list-colors ${(s.:.)LS_COLORS}

# Color groups
zstyle ':completion:*:*:*:*:corrections' format '%F{yellow}!- %d (errors: %e) -!%f'
zstyle ':completion:*:*:*:*:descriptions' format '%F{blue}-- %D %d --%f'
zstyle ':completion:*:*:*:*:messages' format ' %F{purple} -- %d --%f'
zstyle ':completion:*:*:*:*:warnings' format ' %F{red}-- no matches found --%f'

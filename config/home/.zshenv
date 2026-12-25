# ~/.zshenv — entry point for every Zsh, including non-interactive shells.
# Points Zsh at the XDG config in ~/.config/zsh (linked from Dotfiles) and
# sources its .zshenv, which Zsh does not do automatically once ZDOTDIR is
# set here. Versioned in Dotfiles as config/home/.zshenv and linked to
# ~/.zshenv via links.manifest (step `links` of rn-setup); the login-shell
# switch itself is manual: chsh -s /usr/bin/zsh

export ZDOTDIR="${XDG_CONFIG_HOME:-$HOME/.config}/zsh"

if [ -r "$ZDOTDIR/.zshenv" ]; then
  . "$ZDOTDIR/.zshenv"
fi

# Cargo (Rust) environment, preserving the previous ~/.zshenv behaviour.
if [ -r "$HOME/.local/share/cargo/env" ]; then
  . "$HOME/.local/share/cargo/env"
fi

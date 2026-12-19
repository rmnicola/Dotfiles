# -------- Modules
#
# Modules used range from default ones to ones made by third parties
# as well as (some) made by me.

# Add modules subfolder to fpath (legacy submodule layout).
fpath=("$ZDOTDIR/modules" $fpath)

# >> Zsh completions (system package or legacy submodule)
for _zsh_completions in \
  "$ZDOTDIR/modules/zsh-completions/src" \
  /usr/share/zsh/plugins/zsh-completions/src \
  /usr/share/zsh/site-functions; do
  if [[ -d "$_zsh_completions" ]]; then
    fpath=("$_zsh_completions" $fpath)
    break
  fi
done
unset _zsh_completions

# >> Completion
source "$ZDOTDIR/zcomp.zsh"	# zcomp loads compinit with other options

# >> Zmove is awesome
autoload -U zmv			# zmv lets you easily rename files

# >> History search end
autoload -U history-search-end 	# go straight to the end of history line

# >> Zsh syntax highlighting by zsh-users
for _zsh_highlight in \
  "$ZDOTDIR/modules/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" \
  /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
  /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do
  if [[ -r "$_zsh_highlight" ]]; then
    source "$_zsh_highlight"
    break
  fi
done
unset _zsh_highlight

# >> Edit command line from zshcontrib
autoload -U edit-command-line

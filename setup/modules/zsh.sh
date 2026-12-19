#!/usr/bin/env bash
# Zsh + XDG module: packages, /etc/zsh/zshenv ZDOTDIR, remove Bash user config,
# switch login shell.

ZSH_PACKAGES=(zsh zsh-syntax-highlighting zsh-completions)
ZSHENV_BEGIN='# >>> dotfiles zsh >>>'
ZSHENV_END='# <<< dotfiles zsh <<<'

zshenv_file() {
  printf '%s\n' "${OMARCHY_SETUP_ETC_ROOT:-}/etc/zsh/zshenv"
}

install_zsh_packages() {
  local pkg missing=()

  for pkg in "${ZSH_PACKAGES[@]}"; do
    pacman -Q -- "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
  done

  if (( ${#missing[@]} == 0 )); then
    log "zsh packages already installed"
    return 0
  fi

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] install packages: ${missing[*]}"
    return 0
  fi

  log "installing packages: ${missing[*]}"
  if command -v omarchy >/dev/null 2>&1; then
    omarchy pkg add "${missing[@]}"
  else
    sudo pacman -S --needed --noconfirm -- "${missing[@]}"
  fi

  for pkg in "${missing[@]}"; do
    pacman -Q -- "$pkg" >/dev/null 2>&1 || die "package failed to install: $pkg"
  done
}

configure_zshenv() {
  local file content
  file=$(zshenv_file)
  content='export ZDOTDIR="${XDG_CONFIG_HOME:-$HOME/.config}/zsh"'
  install_managed_block "$file" "$ZSHENV_BEGIN" "$ZSHENV_END" "$content"
}

remove_bash_dotfiles() {
  local file target

  for file in .bashrc .bash_profile .bash_logout .bash_history; do
    target="$HOME/$file"
    if [[ -e "$target" || -L "$target" ]]; then
      backup_entry "$target"
      if [[ ${DRY_RUN:-0} == 1 ]]; then
        log "[dry-run] remove ~/$file"
      else
        log "removed ~/$file (Bash user config no longer needed)"
      fi
    fi
  done
}

set_default_shell() {
  local user zsh_bin current_shell

  user="${USER:-$(id -un)}"
  zsh_bin="${ZSH_BIN:-/usr/bin/zsh}"
  if [[ ! -x "$zsh_bin" ]]; then
    zsh_bin=$(command -v zsh || true)
  fi
  if [[ -z "$zsh_bin" && ${DRY_RUN:-0} == 1 ]]; then
    zsh_bin="${ZSH_BIN:-/usr/bin/zsh}"
  fi
  [[ -n "$zsh_bin" ]] || die "zsh binary not found"

  current_shell=$(getent passwd "$user" | cut -d: -f7)
  if [[ "$current_shell" == "$zsh_bin" ]]; then
    log "default shell already $zsh_bin"
    return 0
  fi

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] chsh -s $zsh_bin $user"
    return 0
  fi

  log "changing default shell for $user to $zsh_bin"
  run_root chsh -s "$zsh_bin" "$user"
}

module_zsh() {
  local state_home cache_home

  install_zsh_packages
  configure_zshenv

  state_home="${XDG_STATE_HOME:-$HOME/.local/state}"
  cache_home="${XDG_CACHE_HOME:-$HOME/.cache}"
  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] create $state_home/zsh and $cache_home/zsh"
  else
    mkdir -p -- "$state_home/zsh" "$cache_home/zsh"
  fi

  remove_bash_dotfiles
  set_default_shell
}

verify_zsh() {
  local failed=0 pkg zsh_bin got expected current_shell user file

  for pkg in "${ZSH_PACKAGES[@]}"; do
    if ! pacman -Q -- "$pkg" >/dev/null 2>&1; then
      warn "package missing: $pkg"
      failed=1
    fi
  done

  zsh_bin=$(command -v zsh || true)
  if [[ -z "$zsh_bin" ]]; then
    warn "zsh binary missing"
    failed=1
  else
    expected="${XDG_CONFIG_HOME:-$HOME/.config}/zsh"
    got=$(zsh -c 'print -r -- "${ZDOTDIR:-}"' 2>/dev/null || true)
    if [[ "$got" == "$expected" ]]; then
      log "ZDOTDIR ok: $got"
    else
      warn "ZDOTDIR wrong: got '${got}' expected '$expected' (is /etc/zsh/zshenv configured?)"
      failed=1
    fi

    for file in "$REPO_ROOT"/config/zsh/.zshenv "$REPO_ROOT"/config/zsh/.zshrc "$REPO_ROOT"/config/zsh/*.zsh; do
      [[ -f "$file" ]] || continue
      if ! zsh -n "$file"; then
        warn "zsh syntax error: $file"
        failed=1
      fi
    done
  fi

  user="${USER:-$(id -un)}"
  current_shell=$(getent passwd "$user" | cut -d: -f7)
  if [[ -n "$zsh_bin" && "$current_shell" == "$zsh_bin" ]]; then
    log "login shell ok: $current_shell"
  else
    warn "login shell is '$current_shell', expected '$zsh_bin'"
    failed=1
  fi

  for file in .bashrc .bash_profile .bash_logout .bash_history; do
    if [[ -e "$HOME/$file" || -L "$HOME/$file" ]]; then
      warn "Bash user config still present: ~/$file"
      failed=1
    fi
  done

  return "$failed"
}

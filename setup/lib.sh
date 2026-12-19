#!/usr/bin/env bash
# Shared helpers for the dotfiles setup.
# Sourced by setup.sh and tests; do not execute directly.

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

log() {
  printf '==> %s\n' "$*"
}

warn() {
  printf 'warning: %s\n' "$*" >&2
}

# Move one $HOME entry into the run's backup directory.
backup_entry() {
  local target="$1"
  local rel="${target#"$HOME"/}"
  local dest="${BACKUP_DIR:-}/$rel"

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] backup $target -> $dest"
    return 0
  fi

  [[ -n ${BACKUP_DIR:-} ]] || die "BACKUP_DIR is not set"
  mkdir -p -- "$(dirname -- "$dest")"
  mv -- "$target" "$dest"
  log "backed up $target -> $dest"
}

# Run a privileged command from a terminal with sudo, or through pkexec when
# the caller has no terminal (agent/background invocation).
run_root() {
  if [[ "$(id -u)" == 0 ]]; then
    "$@"
  elif [[ -t 0 && -t 1 ]]; then
    sudo "$@"
  elif sudo -n true 2>/dev/null; then
    sudo "$@"
  elif [[ ${OMARCHY_SETUP_ALLOW_PKEXEC:-0} == 1 ]] && command -v pkexec >/dev/null 2>&1; then
    pkexec "$@"
  else
    die "root privileges required for: $* (run in a terminal or set OMARCHY_SETUP_ALLOW_PKEXEC=1 after explicit approval)"
  fi
}

# Install a file as root (or directly when the destination is writable).
install_file_root() {
  local src="$1" dest="$2" mode="${3:-0644}"
  local dir
  dir=$(dirname -- "$dest")

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] install $dest"
    return 0
  fi

  if [[ -w "$dir" ]] && { [[ ! -e "$dest" ]] || [[ -w "$dest" ]]; }; then
    install -D -m "$mode" -- "$src" "$dest"
  else
    run_root install -D -m "$mode" -- "$src" "$dest"
  fi
}

# Replace or append a marked block in a file without touching the rest.
install_managed_block() {
  local file="$1" begin="$2" end="$3" content="$4"
  local tmp

  tmp=$(mktemp)
  if [[ -f "$file" ]]; then
    awk -v begin="$begin" -v end="$end" '
      $0 == begin { skip = 1; next }
      $0 == end { skip = 0; next }
      skip != 1 { print }
    ' "$file" >"$tmp"
  else
    : >"$tmp"
  fi

  {
    printf '%s\n' "$begin"
    printf '%s\n' "$content"
    printf '%s\n' "$end"
  } >>"$tmp"

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] would update managed block in $file:"
    cat -- "$tmp"
    rm -f -- "$tmp"
    return 0
  fi

  if [[ -f "$file" ]] && cmp -s -- "$tmp" "$file"; then
    rm -f -- "$tmp"
    log "managed block already up to date in $file"
    return 0
  fi

  if ! install_file_root "$tmp" "$file" 0644; then
    rm -f -- "$tmp"
    return 1
  fi
  rm -f -- "$tmp"
  log "updated managed block in $file"
}

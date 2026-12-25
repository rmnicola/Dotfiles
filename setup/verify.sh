#!/usr/bin/env bash
# Verification helpers.

verify_xdg() {
  local exceptions="${XDG_EXCEPTIONS_FILE:-$REPO_ROOT/xdg-exceptions.txt}"
  local entry pattern allowed failed=0
  local -a patterns=()

  [[ -f "$exceptions" ]] || { warn "exception list not found: $exceptions"; return 1; }

  while IFS= read -r pattern || [[ -n ${pattern:-} ]]; do
    pattern="${pattern%$'\r'}"
    [[ -z "$pattern" || "$pattern" == '#'* ]] && continue
    patterns+=("$pattern")
  done <"$exceptions"

  while IFS= read -r entry; do
    [[ -z "$entry" ]] && continue
    allowed=0
    for pattern in "${patterns[@]}"; do
      # Intentional glob match against the allowlist pattern.
      # shellcheck disable=SC2053
      if [[ "$entry" == $pattern ]]; then
        allowed=1
        break
      fi
    done
    if (( allowed == 0 )); then
      warn "unexpected hidden entry in \$HOME: $entry"
      failed=1
    fi
  done < <(find "$HOME" -maxdepth 1 -mindepth 1 -name '.*' -printf '%f\n' | sort)

  if (( failed == 0 )); then
    log "XDG home check ok"
  fi
  return "$failed"
}

verify_all() {
  local failed=0

  verify_hardware || failed=1
  verify_cleanup || failed=1
  verify_links || failed=1
  verify_apps || failed=1
  verify_xdg || failed=1
  # verify_zsh is opt-in only (--only zsh): the user stays on bash.

  if (( failed != 0 )); then
    warn "verification failed"
    return 1
  fi
  log "all checks passed"
}

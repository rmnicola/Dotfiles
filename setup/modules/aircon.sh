#!/usr/bin/env bash
# Aircon module (desktop): LG ThinQ bar plugin + PAT capture.
#
# The plugin and helpers are linked by the `links` module. This module only
# makes sure the LG ThinQ personal access token exists and validates:
# - ~/.config/omarchy/aircon/token (0600, never versioned)
# - ~/.config/omarchy/aircon/client-id (persistent UUIDv4, created by helpers)
#
# Capture is interactive on purpose: rnicola-aircon-token opens the LG PAT
# page and a local paste page (127.0.0.1) at the same time. In a non-interactive
# run (no TTY and OMARCHY_SETUP_AIRCON_CAPTURE!=1) it warns and skips instead
# of hanging the setup. Dry-run never opens a browser or writes a token.

AIRCON_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/aircon"
AIRCON_TOKEN_SCRIPT="$REPO_ROOT/config/local/bin/rnicola-aircon-token"
AIRCON_HELPER_SCRIPT="$REPO_ROOT/config/local/bin/rnicola-aircon"

aircon_token_valid() {
  [[ -f $AIRCON_DIR/token ]] || return 1
  [[ -x $AIRCON_HELPER_SCRIPT ]] || return 1
  "$AIRCON_HELPER_SCRIPT" validate >/dev/null 2>&1
}

module_aircon() {
  [[ -x $AIRCON_TOKEN_SCRIPT ]] || die "missing token capture script: $AIRCON_TOKEN_SCRIPT"
  [[ -x $AIRCON_HELPER_SCRIPT ]] || die "missing aircon helper: $AIRCON_HELPER_SCRIPT"

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] aircon: capture/validate LG ThinQ token ($AIRCON_DIR/token)"
    return 0
  fi

  if aircon_token_valid; then
    log "aircon: token already saved and valid ($AIRCON_DIR/token)"
    return 0
  fi

  if [[ -t 0 ]] || [[ ${OMARCHY_SETUP_AIRCON_CAPTURE:-0} == 1 ]]; then
    log "aircon: opening LG PAT page + local paste page (browser)…"
    "$AIRCON_TOKEN_SCRIPT" --timeout "${AIRCON_TOKEN_TIMEOUT:-300}"
    return $?
  fi

  warn "aircon: LG ThinQ token missing/invalid and this run is non-interactive; skipping capture"
  warn "aircon: run ./setup.sh --only aircon in a terminal (opens connect-pat.lgthinq.com + a local paste page)"
  return 0
}

verify_aircon() {
  local failed=0 shell_json plugin_dir

  shell_json="$HOME/.config/omarchy/shell.json"
  plugin_dir="$HOME/.config/omarchy/plugins/rnicola.aircon"

  if [[ -d $plugin_dir && -f $plugin_dir/manifest.json ]] \
    && jq -e '.id == "rnicola.aircon"' "$plugin_dir/manifest.json" >/dev/null 2>&1; then
    log "aircon plugin ok: $plugin_dir"
  else
    warn "aircon plugin missing: $plugin_dir (rode: ./setup.sh --only links)"
    failed=1
  fi

  if [[ -f $shell_json ]] \
    && jq -e '.bar.layout.right[] | select(.id == "rnicola.aircon")' "$shell_json" >/dev/null 2>&1; then
    log "aircon bar entry ok"
  else
    warn "aircon not on the bar right section in $shell_json"
    failed=1
  fi

  if [[ -x $HOME/.local/bin/rnicola-aircon ]]; then
    log "aircon helper ok: ~/.local/bin/rnicola-aircon"
  else
    warn "aircon helper missing: ~/.local/bin/rnicola-aircon (rode: ./setup.sh --only links)"
    failed=1
  fi

  if [[ -f $AIRCON_DIR/token ]]; then
    log "aircon token present: $AIRCON_DIR/token"
    if (( ! $(stat -c %a "$AIRCON_DIR/token") == 600 )) && [[ $(stat -c %a "$AIRCON_DIR/token") != 600 ]]; then
      warn "aircon token permissions are not 0600: $AIRCON_DIR/token"
      failed=1
    fi
  else
    warn "aircon token missing: $AIRCON_DIR/token (rode: ./setup.sh --only aircon)"
    failed=1
  fi

  return "$failed"
}

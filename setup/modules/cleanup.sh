#!/usr/bin/env bash
# Cleanup module: remove selected Omarchy preinstalls.
# Decided for desktop (2026-12-19); see skill rn-setup for the rationale.

CLEANUP_DESKTOP_FILES=(
  "Basecamp.desktop"
  "ChatGPT.desktop"
  "Discord.desktop"
  "Google Contacts.desktop"
  "Google Maps.desktop"
  "Google Messages.desktop"
  "Google Photos.desktop"
  "HEY.desktop"
  "Netflix.desktop"
  "Spotify.desktop"
  "WhatsApp.desktop"
  "X.desktop"
  "YouTube.desktop"
  "Zoom.desktop"
  "Game Vibes.desktop"
)

# Kept on purpose: aether, pinta, obsidian, omacut, monologue, omacalc,
# omawrite, hype, signed, fantasi, Activity Monitor (btop), Herdr, agents.
CLEANUP_PACKAGES=(
  cliamp
  libreoffice-fresh
  flowtunes
)

cleanup_packages() {
  local pkg installed=()

  for pkg in "${CLEANUP_PACKAGES[@]}"; do
    if pacman -Q -- "$pkg" >/dev/null 2>&1; then
      installed+=("$pkg")
    fi
  done

  if (( ${#installed[@]} == 0 )); then
    log "cleanup packages already absent"
    return 0
  fi

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] remove packages: ${installed[*]}"
    return 0
  fi

  log "removing packages: ${installed[*]}"
  run_root pacman -Rns --noconfirm -- "${installed[@]}"
  for pkg in "${installed[@]}"; do
    if pacman -Q -- "$pkg" >/dev/null 2>&1; then
      die "package still installed after cleanup: $pkg"
    fi
  done
}

remove_cleanup_desktop_files() {
  local dir="${OMARCHY_SETUP_APPLICATIONS_DIR:-$HOME/.local/share/applications}"
  local file target

  for file in "${CLEANUP_DESKTOP_FILES[@]}"; do
    target="$dir/$file"
    if [[ -e "$target" || -L "$target" ]]; then
      if [[ ${DRY_RUN:-0} == 1 ]]; then
        log "[dry-run] remove launcher ~/.local/share/applications/$file"
      else
        rm -f -- "$target"
        log "removed launcher $file"
      fi
    fi
  done
}

module_cleanup() {
  # Packages first: if root is unavailable this stops before touching launchers.
  cleanup_packages
  remove_cleanup_desktop_files
}

verify_cleanup() {
  local dir="${OMARCHY_SETUP_APPLICATIONS_DIR:-$HOME/.local/share/applications}"
  local file target pkg failed=0

  for pkg in "${CLEANUP_PACKAGES[@]}"; do
    if pacman -Q -- "$pkg" >/dev/null 2>&1; then
      warn "cleanup package still installed: $pkg"
      failed=1
    fi
  done

  for file in "${CLEANUP_DESKTOP_FILES[@]}"; do
    target="$dir/$file"
    if [[ -e "$target" || -L "$target" ]]; then
      warn "cleanup launcher still present: $file"
      failed=1
    fi
  done

  if (( failed == 0 )); then
    log "cleanup check ok"
  fi
  return "$failed"
}

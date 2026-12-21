#!/usr/bin/env bash
# Native Rust chat clients from upstream GitHub releases, installed under
# ~/.local (no root, no AUR): Yapfast (Discord) and ZapFast (WhatsApp),
# both extracted from their Arch .pkg.tar.zst release assets.
#
# Provisional choice: the official Discord client is being rewritten in
# Rust ("Phoenix", early access for Nitro). When it is available without
# Nitro, replace the Yapfast download below with the official client —
# do not treat Yapfast as a permanent decision.
#
# Firefox: Arch package (extra) via omarchy pkg add. Theme: the built-in
# "System theme — auto" follows the GNOME light/dark scheme, which Omarchy
# flips on every theme-set (omarchy-theme-set-gnome). Palette colors have no
# clean path on FF release (userchrome.css does not load on 162 and unsigned
# theme .xpi files are deleted at startup — tested 2026-12-21). Profiles
# stay XDG via MOZ_LEGACY_PROFILES=0 in uwsm/env.d/20-user.

APPS_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/rn-setup/apps"

# install_pkg_from_release <repo> <asset-pattern> <label>
install_pkg_from_release() {
  local repo="$1" pattern="$2" label="$3"
  local dest="$APPS_CACHE/$label"
  mkdir -p -- "$dest"

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] download $repo asset $pattern -> $dest (extrai p/ ~/.local)"
    return 0
  fi

  command -v gh >/dev/null 2>&1 || die "gh nao encontrado (necessario p/ baixar $label de $repo)"
  command -v zstd >/dev/null 2>&1 || command -v tar >/dev/null 2>&1 || die "tar/zstd nao encontrado"

  gh release download --repo "$repo" --pattern "$pattern" --dir "$dest" --clobber \
    || die "download de $label ($repo) falhou"

  local pkg
  pkg=$(find "$dest" -maxdepth 1 -name '*.pkg.tar.zst' | head -1)
  [[ -n $pkg ]] || die "asset .pkg.tar.zst de $label nao encontrado em $dest"

  # Verify against the release checksum file when one is published.
  gh release download --repo "$repo" --pattern '*SHA256SUMS*' --pattern '*checksums.txt' \
    --dir "$dest" --clobber >/dev/null 2>&1 || true
  local sums expected actual
  sums=$(find "$dest" -maxdepth 1 -name '*checksum*' -o -maxdepth 1 -name '*SHA256SUMS*' | head -1)
  if [[ -n $sums ]]; then
    expected=$(awk -v f="$(basename -- "$pkg")" '$2 == f || $2 == "*" f {print $1; exit}' "$sums")
    if [[ -n $expected ]]; then
      actual=$(sha256sum -- "$pkg" | cut -d' ' -f1)
      [[ $actual == "$expected" ]] || die "sha256 de $label nao confere ($actual != $expected)"
      log "sha256 ok: $label"
    fi
  fi

  local stage
  stage=$(mktemp -d)
  tar -I zstd -xf "$pkg" -C "$stage" || die "extracao de $label falhou"
  mkdir -p -- "$HOME/.local/bin" "$HOME/.local/share/applications"
  [[ -d $stage/usr/bin ]] && cp -a -- "$stage"/usr/bin/. "$HOME/.local/bin/"
  [[ -d $stage/usr/share/applications ]] && cp -a -- "$stage"/usr/share/applications/. "$HOME/.local/share/applications/"
  [[ -d $stage/usr/share/icons ]] && { mkdir -p -- "$HOME/.local/share/icons"; cp -a -- "$stage"/usr/share/icons/. "$HOME/.local/share/icons/"; }
  [[ -d $stage/usr/share/pixmaps ]] && { mkdir -p -- "$HOME/.local/share/pixmaps"; cp -a -- "$stage"/usr/share/pixmaps/. "$HOME/.local/share/pixmaps/"; }
  rm -rf -- "$stage"
  log "installed $label from $pkg"
}

install_firefox() {
  if pacman -Q firefox >/dev/null 2>&1; then
    log "firefox already installed"
    return 0
  fi
  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] install firefox (omarchy pkg add firefox)"
    return 0
  fi
  log "installing firefox"
  if command -v omarchy >/dev/null 2>&1; then
    omarchy pkg add firefox
  else
    run_root pacman -S --needed --noconfirm firefox
  fi
  pacman -Q firefox >/dev/null 2>&1 || die "firefox failed to install"
}

# Print the default Firefox profile dir (profiles.ini Install Default, else a
# *.default-release dir), checking XDG and legacy locations.
firefox_profile_dir() {
  python3 - <<'PY'
import configparser
import sys
from pathlib import Path

home = Path.home()
for base in (home / ".config/mozilla/firefox", home / ".mozilla/firefox"):
    ini = base / "profiles.ini"
    if not ini.is_file():
        continue
    cp = configparser.ConfigParser(interpolation=None)
    cp.optionxform = str
    try:
        cp.read(ini)
    except Exception:
        continue
    for sec in cp.sections():
        if sec.startswith("Install") and cp.has_option(sec, "Default"):
            p = base / cp.get(sec, "Default")
            if p.is_dir():
                print(p)
                sys.exit(0)
    for sec in cp.sections():
        if cp.has_option(sec, "Path"):
            p = base / cp.get(sec, "Path")
            if p.is_dir() and "default-release" in p.name:
                print(p)
                sys.exit(0)
for base in (home / ".config/mozilla/firefox", home / ".mozilla/firefox"):
    for p in sorted(base.glob("*.default-release")):
        if p.is_dir():
            print(p)
            sys.exit(0)
PY
}

configure_firefox_theme() {
  # System-auto theme follows Omarchy's light/dark by itself (see header);
  # the pref lives in the profile's user.js and applies at next launch, so a
  # running session is never touched.
  local profile userjs tmp
  local line='user_pref("extensions.activeThemeID", "default-theme@mozilla.org");'
  profile=$(firefox_profile_dir || true)
  if [[ -z $profile ]]; then
    log "firefox profile nao encontrado (abra o Firefox uma vez); tema system-auto entra no proximo setup"
    return 0
  fi
  userjs="$profile/user.js"
  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] firefox: tema system-auto (light/dark do Omarchy) em $userjs"
    return 0
  fi
  touch -- "$userjs"
  tmp=$(mktemp)
  grep -v '^user_pref("extensions.activeThemeID"' "$userjs" >"$tmp" || true
  printf '%s\n' "$line" >>"$tmp"
  mv -- "$tmp" "$userjs"
  log "firefox: tema system-auto em $userjs (vale no proximo launch)"
}

module_apps() {
  install_firefox
  configure_firefox_theme
  install_pkg_from_release "yapfast/yapfast" '*x86_64.pkg.tar.zst' "yapfast"
  install_pkg_from_release "crmne/zapfast" 'zapfast-*-x86_64.pkg.tar.zst' "zapfast"

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] verify ~/.local/bin/yapfast e ~/.local/bin/zapfast executaveis e firefox instalado"
    return 0
  fi
  [[ -x $HOME/.local/bin/yapfast ]] || die "yapfast nao ficou executavel em ~/.local/bin/yapfast"
  [[ -x $HOME/.local/bin/zapfast ]] || die "zapfast nao ficou executavel em ~/.local/bin/zapfast"
  log "apps ok: firefox (pacman) + yapfast (Discord) e zapfast (WhatsApp) em ~/.local/bin"
}

verify_apps() {
  local failed=0 profile
  if pacman -Q firefox >/dev/null 2>&1; then
    log "app ok: firefox (pacman)"
  else
    warn "app missing: firefox (rode: ./setup.sh --only apps)"
    failed=1
  fi
  profile=$(firefox_profile_dir || true)
  if [[ -n $profile ]]; then
    if [[ -f $profile/user.js ]] && grep -q 'default-theme@mozilla.org' "$profile/user.js"; then
      log "firefox theme ok: system-auto em $profile/user.js"
    else
      warn "firefox theme: pref system-auto ausente em $profile/user.js (rode: ./setup.sh --only apps)"
    fi
  fi
  for bin in yapfast zapfast; do
    if [[ -x $HOME/.local/bin/$bin ]]; then
      log "app ok: ~/$bin"
    else
      warn "app missing: ~/.local/bin/$bin (rode: ./setup.sh --only apps)"
      failed=1
    fi
  done
  return "$failed"
}

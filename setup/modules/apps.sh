#!/usr/bin/env bash
# Superwhisper dictation via Omarchy's native installer
# (`omarchy install dictation superwhisper --background`): installs the
# superwhisper-bin package, runs its user setup, selects it as the
# dictation backend (~/.config/omarchy/defaults/dictation) and sets its
# own shortcuts (toggle Ctrl+Alt+Space, hold none) so Omarchy's keys own
# push-to-talk: hold Right Alt (Alt_R, or ISO_Level3_Shift long-press on
# AltGr layouts — enabled by config/omarchy/keyboard-layouts in the
# links module). Do not force a Superwhisper-side hold key here.
#
# rn-pad: latest GitHub release binary (rmnicola/rn-pad) downloaded to
# ~/.local/bin/rn-pad with sha256 verification; the user service unit is
# versioned in config/systemd/user/ (links module) and enabled/restarted
# here when present.
#
# Chat clients via AUR -bin packages (pacman-managed): yapfast-bin
# (Discord, third-party maintainer) and zapfast-bin (WhatsApp, upstream
# author). Quill (Telegram) has no maintained AUR package, so it comes
# from the official release bundle into ~/.local/opt/quill and updates
# itself via its own GUI.
#
# WARNING (check on every setup): if the official Rust Discord client
# ("Phoenix") is available without Nitro, swap yapfast-bin for it and
# drop YapFast — user decision, 2026-12-28. Do not treat YapFast as
# permanent; its AUR package has a single third-party maintainer.
#
# Firefox: Arch package (extra) via omarchy pkg add. Theme: the built-in
# "System theme — auto" follows the GNOME light/dark scheme, which Omarchy
# flips on every theme-set (omarchy-theme-set-gnome). Palette colors have no
# clean path on FF release (userchrome.css does not load on 162 and unsigned
# theme .xpi files are deleted at startup — tested 2026-12-21). Profiles
# stay XDG via MOZ_LEGACY_PROFILES=0 in uwsm/env.d/20-user.

APPS_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/rn-setup/apps"

# install_aur_packages <pkg...> — install missing AUR packages via
# Omarchy's aur helper (falls back to yay), skip ones already present.
install_aur_packages() {
  local missing=() pkg
  for pkg in "$@"; do
    pacman -Q -- "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
  done
  if (( ${#missing[@]} == 0 )); then
    log "AUR packages already installed: $*"
    return 0
  fi
  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] install AUR: ${missing[*]} (omarchy pkg aur add)"
    return 0
  fi
  log "installing AUR packages: ${missing[*]}"
  if command -v omarchy >/dev/null 2>&1; then
    omarchy pkg aur add "${missing[@]}" || die "omarchy pkg aur add failed: ${missing[*]}"
  elif command -v yay >/dev/null 2>&1; then
    yay -S --needed --noconfirm "${missing[@]}" || die "yay failed: ${missing[*]}"
  else
    die "omarchy/yay nao encontrado para instalar: ${missing[*]}"
  fi
  for pkg in "${missing[@]}"; do
    pacman -Q -- "$pkg" >/dev/null 2>&1 || die "pacote AUR nao instalou: $pkg"
  done
}

# Quill (unofficial Telegram client): official release bundle installed
# under ~/.local/opt/quill via its own install.sh; the app self-updates
# via its GUI, so re-runs never overwrite an existing install.
install_quill() {
  local dest="$APPS_CACHE/quill" stage bundle
  if [[ -x $HOME/.local/opt/quill/quill ]]; then
    log "quill already installed (auto-update pela GUI)"
    return 0
  fi
  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] install quill (release shinycake/quill -> ~/.local/opt/quill via install.sh)"
    return 0
  fi
  command -v gh >/dev/null 2>&1 || die "gh nao encontrado (necessario p/ baixar quill de shinycake/quill)"
  mkdir -p -- "$dest"
  gh release download --repo shinycake/quill \
    --pattern 'quill-linux-x86_64-bundle.tar.gz' --dir "$dest" --clobber \
    || die "download de quill falhou"
  gh release download --repo shinycake/quill \
    --pattern 'SHA256SUMS.txt' --dir "$dest" --clobber || true
  if [[ -f $dest/SHA256SUMS.txt ]]; then
    (cd "$dest" && sha256sum -c --ignore-missing SHA256SUMS.txt >/dev/null) \
      || die "sha256 de quill nao confere"
    log "sha256 ok: quill"
  fi
  stage=$(mktemp -d)
  tar -xzf "$dest/quill-linux-x86_64-bundle.tar.gz" -C "$stage"
  bundle=$(find "$stage" -maxdepth 2 -name install.sh -printf '%h
' | head -1)
  [[ -n $bundle ]] || die "install.sh do quill nao encontrado no bundle"
  (cd "$bundle" && ./install.sh) || die "install.sh do quill falhou"
  rm -rf -- "$stage"
  [[ -x $HOME/.local/opt/quill/quill ]] || die "quill nao ficou executavel em ~/.local/opt/quill/quill"
  log "quill installed em ~/.local/opt/quill (atualizacoes pela GUI dele)"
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

install_rn_pad() {
  local dest="$APPS_CACHE/rn-pad"

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] download rn-pad release (rmnicola/rn-pad) -> ~/.local/bin/rn-pad (verifica sha256)"
    return 0
  fi

  command -v gh >/dev/null 2>&1 || die "gh nao encontrado (necessario p/ baixar rn-pad)"
  mkdir -p -- "$dest"
  # Skip download+restart entirely when the installed binary already
  # matches the latest release checksum.
  rm -f -- "$dest/rn-pad-linux-x86_64.sha256" 2>/dev/null || true
  gh release download --repo rmnicola/rn-pad \
    --pattern 'rn-pad-linux-x86_64.sha256' \
    --dir "$dest" --clobber || die "download do checksum do rn-pad falhou"
  local expected_rn_pad
  expected_rn_pad=$(awk '{print $1; exit}' "$dest/rn-pad-linux-x86_64.sha256")
  if [[ -x $HOME/.local/bin/rn-pad \
    && $(sha256sum -- "$HOME/.local/bin/rn-pad" | cut -d' ' -f1) == "$expected_rn_pad" ]]; then
    log "rn-pad already current (sha256 confere); servico nao reiniciado"
    if systemctl --user cat rn-pad.service >/dev/null 2>&1; then
      systemctl --user enable rn-pad.service >/dev/null 2>&1 \
        || warn "nao consegui habilitar rn-pad.service"
    fi
    return 0
  fi
  gh release download --repo rmnicola/rn-pad \
    --pattern 'rn-pad-linux-x86_64' --pattern 'rn-pad-linux-x86_64.sha256' \
    --dir "$dest" --clobber || die "download do rn-pad falhou"
  (cd "$dest" && sha256sum -c rn-pad-linux-x86_64.sha256 >/dev/null) \
    || die "sha256 do rn-pad nao confere"
  log "sha256 ok: rn-pad"
  mkdir -p -- "$HOME/.local/bin"
  # Install via rename so a running rn-pad is not truncated mid-write.
  install -m 0755 -- "$dest/rn-pad-linux-x86_64" "$HOME/.local/bin/.rn-pad.new"
  mv -f -- "$HOME/.local/bin/.rn-pad.new" "$HOME/.local/bin/rn-pad"
  if systemctl --user cat rn-pad.service >/dev/null 2>&1; then
    systemctl --user enable rn-pad.service >/dev/null 2>&1 \
      || warn "nao consegui habilitar rn-pad.service"
    systemctl --user restart rn-pad.service \
      || warn "nao consegui reiniciar rn-pad.service (rode: systemctl --user restart rn-pad)"
  fi
  log "installed rn-pad -> ~/.local/bin/rn-pad"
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

install_superwhisper() {
  local backend_file="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/defaults/dictation"

  if pacman -Q superwhisper-bin >/dev/null 2>&1 \
    && [[ -f $backend_file && $(<"$backend_file") == superwhisper ]]; then
    log "superwhisper dictation already installed (backend superwhisper)"
    return 0
  fi

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] install Superwhisper dictation (omarchy install dictation superwhisper --background)"
    return 0
  fi

  command -v omarchy >/dev/null 2>&1 \
    || die "omarchy nao encontrado (necessario p/ instalar o backend de dictation Superwhisper)"
  log "installing Superwhisper dictation (omarchy install dictation superwhisper --background)"
  omarchy install dictation superwhisper --background \
    || die "instalacao do Superwhisper dictation falhou"
  pacman -Q superwhisper-bin >/dev/null 2>&1 \
    || die "superwhisper-bin nao ficou instalado"
  [[ -f $backend_file && $(<"$backend_file") == superwhisper ]] \
    || die "backend de dictation nao ficou 'superwhisper': $backend_file"
  log "superwhisper dictation ok (backend superwhisper; Right Alt PTT via Omarchy)"
}

configure_plume() {
  # Seed Plume settings (XDG_STATE, written by its GUI panel) from the
  # Dotfiles snapshot, only when absent — after first run the GUI state
  # wins and is re-exported here manually. Plugin itself is vendored under
  # config/omarchy/plugins/io.github.qempexe.plume (links module).
  local src="$REPO_ROOT/config/omarchy-plume"
  local dst="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy-plume"
  local f
  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] plume: seed de settings para $dst (se ausente)"
    return 0
  fi
  mkdir -p -- "$dst"
  for f in settings.json looks.json; do
    if [[ ! -e $dst/$f && -f $src/$f ]]; then
      cp -- "$src/$f" "$dst/$f"
      log "plume: seed $f -> $dst/$f"
    fi
  done
}

module_apps() {
  install_superwhisper
  install_rn_pad
  install_firefox
  configure_firefox_theme
  configure_plume
  install_aur_packages yapfast-bin zapfast-bin
  install_quill

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] verify pacotes AUR yapfast-bin/zapfast-bin, ~/.local/opt/quill/quill e ~/.local/bin/rn-pad executaveis, firefox e Superwhisper dictation instalados"
    return 0
  fi
  pacman -Q yapfast-bin >/dev/null 2>&1 || die "yapfast-bin (AUR) nao instalado"
  pacman -Q zapfast-bin >/dev/null 2>&1 || die "zapfast-bin (AUR) nao instalado"
  [[ -x $HOME/.local/opt/quill/quill ]] || die "quill nao ficou executavel em ~/.local/opt/quill/quill"
  [[ -x $HOME/.local/bin/rn-pad ]] || die "rn-pad nao ficou executavel em ~/.local/bin/rn-pad"
  log "apps ok: Superwhisper dictation + rn-pad + firefox (pacman) + yapfast-bin/zapfast-bin (AUR) + quill (~/.local/opt)"
}

verify_apps() {
  local failed=0 profile backend_file
  backend_file="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/defaults/dictation"
  if pacman -Q superwhisper-bin >/dev/null 2>&1 \
    && [[ -f $backend_file && $(<"$backend_file") == superwhisper ]]; then
    log "superwhisper dictation ok (superwhisper-bin + backend superwhisper)"
  else
    warn "superwhisper dictation missing (rode: ./setup.sh --only apps)"
    failed=1
  fi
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
  for pkg in yapfast-bin zapfast-bin; do
    if pacman -Q "$pkg" >/dev/null 2>&1; then
      log "app ok: $pkg (AUR)"
    else
      warn "app missing: $pkg (rode: ./setup.sh --only apps)"
      failed=1
    fi
  done
  if [[ -x $HOME/.local/opt/quill/quill ]]; then
    log "app ok: quill (~/.local/opt/quill)"
  else
    warn "app missing: quill (rode: ./setup.sh --only apps)"
    failed=1
  fi
  if [[ -x $HOME/.local/bin/rn-pad ]]; then
    log "app ok: ~/.local/bin/rn-pad"
  else
    warn "app missing: ~/.local/bin/rn-pad (rode: ./setup.sh --only apps)"
    failed=1
  fi
  return "$failed"
}

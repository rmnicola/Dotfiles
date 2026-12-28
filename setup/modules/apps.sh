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
# Skips the download when the installed binary is already the latest
# release (marker file under ~/.local/state/rn-setup/apps/). Binaries are
# replaced via rename, never truncated in place (running-app safe).
install_pkg_from_release() {
  local repo="$1" pattern="$2" label="$3"
  local dest="$APPS_CACHE/$label"
  local marker="${XDG_STATE_HOME:-$HOME/.local/state}/rn-setup/apps/$label.version"

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] download $repo asset $pattern (latest) -> $dest (extrai p/ ~/.local; pula se ja atual)"
    return 0
  fi

  command -v gh >/dev/null 2>&1 || die "gh nao encontrado (necessario p/ baixar $label de $repo)"
  command -v zstd >/dev/null 2>&1 || command -v tar >/dev/null 2>&1 || die "tar/zstd nao encontrado"

  local tag
  tag=$(gh release view --repo "$repo" --json tagName -q .tagName 2>/dev/null || true)
  if [[ -n $tag && -f $marker && $(<"$marker") == "$tag" && -x $HOME/.local/bin/$label ]]; then
    log "$label already current ($tag)"
    return 0
  fi

  mkdir -p -- "$dest"
  rm -f -- "$dest"/*.pkg.tar.zst "$dest"/*SHA256SUMS* "$dest"/*checksum* "$dest"/*checksums* 2>/dev/null || true
  gh release download --repo "$repo" --pattern "$pattern" --dir "$dest" --clobber \
    || die "download de $label ($repo) falhou"

  local pkg
  pkg=$(find "$dest" -maxdepth 1 -name '*.pkg.tar.zst' | head -1)
  [[ -n $pkg ]] || die "asset .pkg.tar.zst de $label nao encontrado em $dest"

  # Verify against the release checksum file when one is published; a
  # published checksum file without an entry for this package is an error,
  # and having no checksum file at all is a loud warning (never silent).
  gh release download --repo "$repo" --pattern '*SHA256SUMS*' --pattern '*checksums.txt' \
    --dir "$dest" --clobber >/dev/null 2>&1 || true
  local sums expected actual
  sums=$(find "$dest" -maxdepth 1 \( -name '*checksum*' -o -name '*SHA256SUMS*' \) | head -1)
  if [[ -n $sums ]]; then
    expected=$(awk -v f="$(basename -- "$pkg")" '$2 == f || $2 == "*" f {print $1; exit}' "$sums")
    [[ -n $expected ]] || die "checksum de $label publicado sem entrada p/ $(basename -- "$pkg"): $sums"
    actual=$(sha256sum -- "$pkg" | cut -d' ' -f1)
    [[ $actual == "$expected" ]] || die "sha256 de $label nao confere ($actual != $expected)"
    log "sha256 ok: $label"
  else
    warn "sem checksum publicado p/ $label ($repo); prosseguindo sem verificacao"
  fi

  local stage f
  stage=$(mktemp -d)
  tar -I zstd -xf "$pkg" -C "$stage" || die "extracao de $label falhou"
  mkdir -p -- "$HOME/.local/bin" "$HOME/.local/share/applications"
  if [[ -d $stage/usr/bin ]]; then
    for f in "$stage"/usr/bin/*; do
      [[ -e $f ]] || continue
      install -m 0755 -- "$f" "$HOME/.local/bin/.$(basename -- "$f").new"
      mv -f -- "$HOME/.local/bin/.$(basename -- "$f").new" "$HOME/.local/bin/$(basename -- "$f")"
    done
  fi
  [[ -d $stage/usr/share/applications ]] && cp -a -- "$stage"/usr/share/applications/. "$HOME/.local/share/applications/"
  [[ -d $stage/usr/share/icons ]] && { mkdir -p -- "$HOME/.local/share/icons"; cp -a -- "$stage"/usr/share/icons/. "$HOME/.local/share/icons/"; }
  [[ -d $stage/usr/share/pixmaps ]] && { mkdir -p -- "$HOME/.local/share/pixmaps"; cp -a -- "$stage"/usr/share/pixmaps/. "$HOME/.local/share/pixmaps/"; }
  rm -rf -- "$stage"
  if [[ -n $tag ]]; then
    mkdir -p -- "$(dirname -- "$marker")"
    printf '%s\n' "$tag" > "$marker"
  fi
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
  install_pkg_from_release "yapfast/yapfast" '*x86_64.pkg.tar.zst' "yapfast"
  install_pkg_from_release "crmne/zapfast" 'zapfast-*-x86_64.pkg.tar.zst' "zapfast"

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] verify ~/.local/bin/yapfast, ~/.local/bin/zapfast e ~/.local/bin/rn-pad executaveis, firefox e Superwhisper dictation instalados"
    return 0
  fi
  [[ -x $HOME/.local/bin/yapfast ]] || die "yapfast nao ficou executavel em ~/.local/bin/yapfast"
  [[ -x $HOME/.local/bin/zapfast ]] || die "zapfast nao ficou executavel em ~/.local/bin/zapfast"
  [[ -x $HOME/.local/bin/rn-pad ]] || die "rn-pad nao ficou executavel em ~/.local/bin/rn-pad"
  log "apps ok: Superwhisper dictation + rn-pad + firefox (pacman) + yapfast (Discord) e zapfast (WhatsApp) em ~/.local/bin"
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
  for bin in yapfast zapfast rn-pad; do
    if [[ -x $HOME/.local/bin/$bin ]]; then
      log "app ok: ~/$bin"
    else
      warn "app missing: ~/.local/bin/$bin (rode: ./setup.sh --only apps)"
      failed=1
    fi
  done
  return "$failed"
}

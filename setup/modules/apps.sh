#!/usr/bin/env bash
# Native Rust chat clients from upstream GitHub releases, installed under
# ~/.local (no root, no AUR): Yapfast (Discord) and ZapFast (WhatsApp),
# both extracted from their Arch .pkg.tar.zst release assets.
#
# Provisional choice: the official Discord client is being rewritten in
# Rust ("Phoenix", early access for Nitro). When it is available without
# Nitro, replace the Yapfast download below with the official client —
# do not treat Yapfast as a permanent decision.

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

module_apps() {
  install_pkg_from_release "yapfast/yapfast" '*x86_64.pkg.tar.zst' "yapfast"
  install_pkg_from_release "crmne/zapfast" 'zapfast-*-x86_64.pkg.tar.zst' "zapfast"

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] verify ~/.local/bin/yapfast e ~/.local/bin/zapfast executaveis"
    return 0
  fi
  [[ -x $HOME/.local/bin/yapfast ]] || die "yapfast nao ficou executavel em ~/.local/bin/yapfast"
  [[ -x $HOME/.local/bin/zapfast ]] || die "zapfast nao ficou executavel em ~/.local/bin/zapfast"
  log "apps ok: yapfast (Discord) e zapfast (WhatsApp) em ~/.local/bin"
}

verify_apps() {
  local failed=0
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

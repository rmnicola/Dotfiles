#!/usr/bin/env bash
# Symlink manifest module: config/<source> -> $HOME/<target>.

manifest_file() {
  printf '%s\n' "${MANIFEST_FILE:-$REPO_ROOT/links.manifest}"
}

link_entry() {
  local source_rel="$1" target_rel="$2"
  local source="$REPO_ROOT/config/$source_rel"
  local target="$HOME/$target_rel"

  if [[ ! -e "$source" && ! -L "$source" ]]; then
    die "manifest source missing: $source"
  fi

  if [[ -L "$target" && "$(readlink -- "$target")" == "$source" ]]; then
    log "ok: ~/$target_rel"
    return 0
  fi

  if [[ -e "$target" || -L "$target" ]]; then
    backup_entry "$target"
  fi

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] link ~/$target_rel -> config/$source_rel"
    return 0
  fi

  mkdir -p -- "$(dirname -- "$target")"
  ln -s -- "$source" "$target"
  log "linked ~/$target_rel -> config/$source_rel"
}

module_links() {
  local manifest source_rel target_rel extra

  manifest=$(manifest_file)
  [[ -f "$manifest" ]] || die "manifest not found: $manifest"

  while IFS=$' \t' read -r source_rel target_rel extra || [[ -n ${source_rel:-} ]]; do
    [[ -z ${source_rel:-} || $source_rel == '#'* ]] && continue
    if [[ -z ${target_rel:-} || -n ${extra:-} ]]; then
      die "invalid manifest line: ${source_rel} ${target_rel:-} ${extra:-}"
    fi
    link_entry "$source_rel" "$target_rel"
  done <"$manifest"
}

verify_links() {
  local manifest source_rel target_rel extra failed=0 source target

  manifest=$(manifest_file)
  [[ -f "$manifest" ]] || { warn "manifest not found: $manifest"; return 1; }

  while IFS=$' \t' read -r source_rel target_rel extra || [[ -n ${source_rel:-} ]]; do
    [[ -z ${source_rel:-} || $source_rel == '#'* ]] && continue
    source="$REPO_ROOT/config/$source_rel"
    target="$HOME/$target_rel"
    if [[ -L "$target" && "$(readlink -- "$target")" == "$source" ]]; then
      log "link ok: ~/$target_rel"
    else
      warn "link missing/wrong: ~/$target_rel (expected -> $source)"
      failed=1
    fi
  done <"$manifest"

  return "$failed"
}

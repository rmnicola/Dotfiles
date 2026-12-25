#!/usr/bin/env bash
# Dotfiles setup entrypoint.

set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd)"
export REPO_ROOT

DRY_RUN=0
export DRY_RUN
RUN_ID="${RUN_ID:-$(date +%Y%m%d-%H%M%S)}"
export RUN_ID
BACKUP_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/backups/$RUN_ID"
export BACKUP_DIR

usage() {
  cat <<'EOF'
Usage: ./setup.sh [options]

Options:
  --dry-run           Show what would change without modifying the system
  --only <modules>    Comma-separated modules to run: hardware,cleanup,links,apps,aircon,zsh,verify
  -h, --help          Show this help

Default: hardware, cleanup, apps, links, aircon, zsh, verify (verify is skipped in --dry-run).
EOF
}

only_mode=0
only_modules=()
while (($#)); do
  case "$1" in
    --dry-run)
      DRY_RUN=1
      ;;
    --only)
      if (($# < 2)); then
        echo "error: --only requires an argument" >&2
        exit 2
      fi
      if ((only_mode == 0)); then
        only_mode=1
        only_modules=()
      fi
      IFS=',' read -r -a _items <<<"$2"
      only_modules+=("${_items[@]}")
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "error: unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

if ((only_mode == 1)); then
  modules=("${only_modules[@]}")
elif [[ "$DRY_RUN" == 1 ]]; then
  modules=(hardware cleanup apps links aircon zsh)
else
  modules=(hardware cleanup apps links aircon zsh verify)
fi

for module in "${modules[@]}"; do
  case "$module" in
    hardware|cleanup|links|apps|aircon|zsh|verify) ;;
    *)
      echo "error: unknown module: $module" >&2
      exit 2
      ;;
  esac
done

# shellcheck source=setup/lib.sh
source "$REPO_ROOT/setup/lib.sh"
# shellcheck source=setup/modules/hardware.sh
source "$REPO_ROOT/setup/modules/hardware.sh"
# shellcheck source=setup/modules/cleanup.sh
source "$REPO_ROOT/setup/modules/cleanup.sh"
# shellcheck source=setup/modules/links.sh
source "$REPO_ROOT/setup/modules/links.sh"
# shellcheck source=setup/modules/apps.sh
source "$REPO_ROOT/setup/modules/apps.sh"
# shellcheck source=setup/modules/aircon.sh
source "$REPO_ROOT/setup/modules/aircon.sh"
# shellcheck source=setup/modules/zsh.sh
source "$REPO_ROOT/setup/modules/zsh.sh"
# shellcheck source=setup/verify.sh
source "$REPO_ROOT/setup/verify.sh"

for module in "${modules[@]}"; do
  case "$module" in
    hardware) module_hardware ;;
    cleanup) module_cleanup ;;
    links) module_links ;;
    apps) module_apps ;;
    aircon) module_aircon ;;
    zsh) module_zsh ;;
    verify) verify_all ;;
  esac
done

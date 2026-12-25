#!/usr/bin/env bash
# Hardware module (desktop): Realtek RTL8761BU Bluetooth dongle and udev rules.
#
# The Realtek 0bda:a729 dongle (large antenna) is the only Bluetooth controller
# on this desktop:
# - linux-firmware-realtek's firmware 0xdfc6d922 breaks LE scans (0x2005/0x2041
#   tx timeout -> USB reset loop). We install the newer 0xddd5c761 firmware
#   (extracted from the Windows WHQL driver, repo yurinogueira/rtl8761bu-firmware)
#   as a kernel firmware override in /usr/lib/firmware/updates/rtl_bt/.
# - 60-disable-onboard-bluetooth.rules deauthorizes the onboard MediaTek
#   13d3:3563 Bluetooth so Quickshell's defaultAdapter (first adapter) and
#   bluetoothctl/omarchy-bluetooth (default controller) both use the Realtek.
# - 60-flydigi-vader4-wakeup.rules enables wakeup for the Flydigi Vader 4 Pro
#   USB receiver (04b4:2412).
# - 60-cidoo-qk61.rules grants uaccess to the wired CIDOO QK61 (36b0:3035)
#   VIA/QMK raw HID so VIA works from the browser (same rule as the rn-setup
#   keyboard step; wired only, the 2.4G dongle is 36b0:3002).
# - keyd (extra): the old keyd remap ported verbatim from Dotfiles-main
#   keyd/default.conf, installed to /etc/keyd/default.conf with the service
#   enabled + restarted. Its accent macros rely on us-intl dead keys (see
#   config/hypr/input.lua: kb_variant = "intl", kb_options = "compose:paus").
#
# Runtime state that is not versioned here: the Bluetooth bond/pairing of the
# earbuds (e.g. HUAWEI FreeClip 2, MAC omitido) stays in BlueZ
# /var/lib/bluetooth; pair and trust it once from the Bluetooth panel/CLI.

HARDWARE_SYSTEM_ROOT="${OMARCHY_SETUP_SYSTEM_ROOT:-}"
HARDWARE_FIRMWARE_SRC="$REPO_ROOT/config/hardware/firmware/rtl8761bu_fw.bin"
HARDWARE_FIRMWARE_SHA256="f48cf7124028206bb049740cd4cb0c63c5ad6315febec19f5cf248138b663a47"
HARDWARE_UDEV_SRC="$REPO_ROOT/config/udev"
HARDWARE_UDEV_DEST="/etc/udev/rules.d"
HARDWARE_UDEV_RULES=(
  60-disable-onboard-bluetooth.rules
  60-flydigi-vader4-wakeup.rules
  60-cidoo-qk61.rules
)
HARDWARE_KEYD_SRC="$REPO_ROOT/config/keyd/default.conf"
HARDWARE_KEYD_DEST="/etc/keyd/default.conf"

hardware_path() {
  printf '%s%s\n' "$HARDWARE_SYSTEM_ROOT" "$1"
}

# Files that differ from their destination, queued for ONE grouped root
# install (single authorization) in install_hardware. Returns 0 when the
# file was queued (content differs), 1 when dest was already up to date.
HARDWARE_PENDING_SRCS=()
HARDWARE_PENDING_DESTS=()
HARDWARE_PENDING_MODES=()

queue_root_file() {
  local src="$1" dest="$2" mode="${3:-0644}"

  if [[ -f $dest ]] && cmp -s -- "$src" "$dest"; then
    return 1
  fi
  HARDWARE_PENDING_SRCS+=("$src")
  HARDWARE_PENDING_DESTS+=("$dest")
  HARDWARE_PENDING_MODES+=("$mode")
  return 0
}

install_hardware() {
  local changed=0 keyd_changed=0 keyd_pkg_missing=0 keyd_service_needed=0
  local dest rule src actual root_script i
  HARDWARE_PENDING_SRCS=()
  HARDWARE_PENDING_DESTS=()
  HARDWARE_PENDING_MODES=()

  [[ -f $HARDWARE_FIRMWARE_SRC ]] || die "missing firmware blob: $HARDWARE_FIRMWARE_SRC"
  actual=$(sha256sum -- "$HARDWARE_FIRMWARE_SRC" | cut -d' ' -f1)
  [[ $actual == "$HARDWARE_FIRMWARE_SHA256" ]] \
    || die "firmware sha256 mismatch for $HARDWARE_FIRMWARE_SRC: $actual"

  dest="$(hardware_path /usr/lib/firmware/updates/rtl_bt/rtl8761bu_fw.bin)"
  if queue_root_file "$HARDWARE_FIRMWARE_SRC" "$dest" 0644; then changed=1; fi

  for rule in "${HARDWARE_UDEV_RULES[@]}"; do
    src="$HARDWARE_UDEV_SRC/$rule"
    [[ -f $src ]] || die "missing udev rule: $src"
    dest="$(hardware_path "$HARDWARE_UDEV_DEST/$rule")"
    if queue_root_file "$src" "$dest" 0644; then changed=1; fi
  done

  # keyd: package + config + service (real machine only; the sandboxed root
  # used by tests only gets the config file synced).
  [[ -f $HARDWARE_KEYD_SRC ]] || die "missing keyd config: $HARDWARE_KEYD_SRC"
  if [[ -z $HARDWARE_SYSTEM_ROOT ]]; then
    pacman -Q keyd >/dev/null 2>&1 || keyd_pkg_missing=1
    if (( keyd_pkg_missing == 0 )); then
      systemctl is-enabled --quiet keyd 2>/dev/null || keyd_service_needed=1
      systemctl is-active --quiet keyd 2>/dev/null || keyd_service_needed=1
    fi
  fi
  dest="$(hardware_path "$HARDWARE_KEYD_DEST")"
  if queue_root_file "$HARDWARE_KEYD_SRC" "$dest" 0644; then keyd_changed=1; fi

  if (( changed == 0 && keyd_changed == 0 && keyd_pkg_missing == 0 && keyd_service_needed == 0 )); then
    log "hardware files already up to date"
    return 0
  fi

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    for i in "${!HARDWARE_PENDING_DESTS[@]}"; do
      log "[dry-run] install ${HARDWARE_PENDING_DESTS[$i]} (one grouped root authorization)"
    done
    (( changed == 1 )) && log "[dry-run] reload udev rules and btusb firmware"
    (( keyd_pkg_missing == 1 )) && log "[dry-run] install keyd package (pacman -S keyd)"
    (( keyd_changed == 1 || keyd_pkg_missing == 1 || keyd_service_needed == 1 )) \
      && log "[dry-run] enable and restart keyd service"
    return 0
  fi

  if [[ -n $HARDWARE_SYSTEM_ROOT ]]; then
    # Sandboxed root (tests): destinations are writable, install directly.
    # A failure here must abort — hence explicit checks, never "cmd && flag".
    for i in "${!HARDWARE_PENDING_DESTS[@]}"; do
      mkdir -p -- "$(dirname -- "${HARDWARE_PENDING_DESTS[$i]}")"
      if ! install_file_root "${HARDWARE_PENDING_SRCS[$i]}" "${HARDWARE_PENDING_DESTS[$i]}" "${HARDWARE_PENDING_MODES[$i]}"; then
        die "failed to install ${HARDWARE_PENDING_DESTS[$i]}"
      fi
      log "installed ${HARDWARE_PENDING_DESTS[$i]}"
    done
    return 0
  fi

  # ONE privileged call (single authorization) for the whole module:
  # grouped file installs, then the apply stage. `set -e` inside makes any
  # install/pacman/systemctl failure abort with a nonzero exit instead of
  # being logged as success.
  root_script="set -e; "
  for i in "${!HARDWARE_PENDING_DESTS[@]}"; do
    root_script+="install -D -m $(printf '%q' "${HARDWARE_PENDING_MODES[$i]}") -- $(printf '%q' "${HARDWARE_PENDING_SRCS[$i]}") $(printf '%q' "${HARDWARE_PENDING_DESTS[$i]}"); "
  done
  if (( changed == 1 )); then
    root_script+="udevadm control --reload-rules || true; "
    root_script+="udevadm trigger --action=change --subsystem-match=usb --attr-match=idVendor=0bda --attr-match=idProduct=a729 || true; "
    root_script+="udevadm trigger --action=change --subsystem-match=usb --attr-match=idVendor=13d3 --attr-match=idProduct=3563 || true; "
    root_script+="udevadm trigger --action=change --subsystem-match=usb --attr-match=idVendor=04b4 --attr-match=idProduct=2412 || true; "
    root_script+="udevadm trigger --action=change --subsystem-match=hidraw || true; "
    root_script+="if lsmod | grep -q '^btusb '; then modprobe -r btusb || true; modprobe btusb || true; fi; "
  fi
  if (( keyd_pkg_missing == 1 )); then
    root_script+="pacman -S --needed --noconfirm keyd; "
  fi
  if (( keyd_changed == 1 || keyd_pkg_missing == 1 || keyd_service_needed == 1 )); then
    root_script+="systemctl enable keyd; systemctl restart keyd; "
  fi
  [[ -n $root_script ]] || return 0

  log "applying hardware changes in one privileged call (udev/keyd; Bluetooth may take a few seconds to come back)"
  run_root bash -c "$root_script"
  log "hardware applied (Bluetooth may take a few seconds to come back)"
}

module_hardware() {
  install_hardware
}

verify_hardware() {
  local failed=0 dest rule src actual

  dest="$(hardware_path /usr/lib/firmware/updates/rtl_bt/rtl8761bu_fw.bin)"
  if [[ -f $dest ]] && cmp -s -- "$HARDWARE_FIRMWARE_SRC" "$dest"; then
    log "firmware ok: rtl8761bu_fw.bin (0xddd5c761 override)"
  else
    warn "firmware missing/different: $dest (rode: ./setup.sh --only hardware)"
    failed=1
  fi

  for rule in "${HARDWARE_UDEV_RULES[@]}"; do
    src="$HARDWARE_UDEV_SRC/$rule"
    dest="$(hardware_path "$HARDWARE_UDEV_DEST/$rule")"
    if [[ -f $dest ]] && cmp -s -- "$src" "$dest"; then
      log "udev rule ok: $rule"
    else
      warn "udev rule missing/different: $dest (rode: ./setup.sh --only hardware)"
      failed=1
    fi
  done

  dest="$(hardware_path "$HARDWARE_KEYD_DEST")"
  if [[ -f $dest ]] && cmp -s -- "$HARDWARE_KEYD_SRC" "$dest"; then
    log "keyd config ok: $dest"
  else
    warn "keyd config missing/different: $dest (rode: ./setup.sh --only hardware)"
    failed=1
  fi

  if command -v keyd >/dev/null 2>&1 && [[ -f $dest ]]; then
    if keyd check "$dest" >/dev/null 2>&1; then
      log "keyd config syntax ok: $dest"
    else
      warn "keyd config syntax check failed: $dest (rode: ./setup.sh --only hardware)"
      failed=1
    fi
  fi

  if [[ -z $HARDWARE_SYSTEM_ROOT ]]; then
    if pacman -Q keyd >/dev/null 2>&1; then
      log "keyd package ok"
    else
      warn "keyd package missing (rode: ./setup.sh --only hardware)"
      failed=1
    fi
    if systemctl is-enabled --quiet keyd 2>/dev/null; then
      log "keyd service enabled ok"
    else
      warn "keyd service not enabled (rode: ./setup.sh --only hardware)"
      failed=1
    fi
    if systemctl is-active --quiet keyd 2>/dev/null; then
      log "keyd service active ok"
    else
      warn "keyd service not active (rode: ./setup.sh --only hardware)"
      failed=1
    fi
  fi

  if [[ -z $HARDWARE_SYSTEM_ROOT ]] && command -v lsusb >/dev/null 2>&1; then
    # Report-only on the live machine; not every machine has the same radios.
    if lsusb -d 0bda:a729 >/dev/null 2>&1 && lsusb -d 13d3:3563 >/dev/null 2>&1; then
      if [[ $(cat /sys/bus/usb/devices/1-5/authorized 2>/dev/null || echo 1) == 0 ]]; then
        log "onboard Bluetooth disabled ok (13d3:3563 authorized=0)"
      else
        warn "onboard Bluetooth (13d3:3563) still authorized (rode: ./setup.sh --only hardware ou reinicie)"
        failed=1
      fi
    fi
    if lsusb -d 0bda:a729 >/dev/null 2>&1 && command -v journalctl >/dev/null 2>&1; then
      if journalctl -k -b --no-pager -g "RTL: fw version 0xddd5c761" >/dev/null 2>&1; then
        log "Realtek firmware loaded ok (0xddd5c761)"
      else
        warn "Realtek new firmware not seen in current boot log (replug/reload btusb or reboot)"
        failed=1
      fi
    fi
  fi

  return "$failed"
}

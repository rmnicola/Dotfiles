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
#
# Runtime state that is not versioned here: the Bluetooth bond/pairing of the
# earbuds (e.g. HUAWEI FreeClip 2, C0:DA:5E:38:FE:52) stays in BlueZ
# /var/lib/bluetooth; pair and trust it once from the Bluetooth panel/CLI.

HARDWARE_SYSTEM_ROOT="${OMARCHY_SETUP_SYSTEM_ROOT:-}"
HARDWARE_FIRMWARE_SRC="$REPO_ROOT/config/hardware/firmware/rtl8761bu_fw.bin"
HARDWARE_FIRMWARE_SHA256="f48cf7124028206bb049740cd4cb0c63c5ad6315febec19f5cf248138b663a47"
HARDWARE_UDEV_SRC="$REPO_ROOT/config/udev"
HARDWARE_UDEV_DEST="/etc/udev/rules.d"
HARDWARE_UDEV_RULES=(
  60-disable-onboard-bluetooth.rules
  60-flydigi-vader4-wakeup.rules
)

hardware_path() {
  printf '%s%s\n' "$HARDWARE_SYSTEM_ROOT" "$1"
}

# Install src to dest only when the content differs. Returns 0 when it changed
# (or would change in dry-run), 1 when dest was already up to date.
sync_root_file() {
  local src="$1" dest="$2" mode="${3:-0644}"

  if [[ -f $dest ]] && cmp -s -- "$src" "$dest"; then
    return 1
  fi

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] install $dest"
    return 0
  fi

  install_file_root "$src" "$dest" "$mode"
  log "installed $dest"
  return 0
}

install_hardware() {
  local changed=0 dest rule src actual

  [[ -f $HARDWARE_FIRMWARE_SRC ]] || die "missing firmware blob: $HARDWARE_FIRMWARE_SRC"
  actual=$(sha256sum -- "$HARDWARE_FIRMWARE_SRC" | cut -d' ' -f1)
  [[ $actual == "$HARDWARE_FIRMWARE_SHA256" ]] \
    || die "firmware sha256 mismatch for $HARDWARE_FIRMWARE_SRC: $actual"

  dest="$(hardware_path /usr/lib/firmware/updates/rtl_bt/rtl8761bu_fw.bin)"
  if [[ -n $HARDWARE_SYSTEM_ROOT ]]; then
    mkdir -p -- "$(dirname -- "$dest")"
  fi
  sync_root_file "$HARDWARE_FIRMWARE_SRC" "$dest" 0644 && changed=1

  for rule in "${HARDWARE_UDEV_RULES[@]}"; do
    src="$HARDWARE_UDEV_SRC/$rule"
    [[ -f $src ]] || die "missing udev rule: $src"
    dest="$(hardware_path "$HARDWARE_UDEV_DEST/$rule")"
    if [[ -n $HARDWARE_SYSTEM_ROOT ]]; then
      mkdir -p -- "$(dirname -- "$dest")"
    fi
    sync_root_file "$src" "$dest" 0644 && changed=1
  done

  if (( changed == 0 )); then
    log "hardware files already up to date"
    return 0
  fi

  if [[ ${DRY_RUN:-0} == 1 ]]; then
    log "[dry-run] reload udev rules and btusb firmware"
    return 0
  fi

  if [[ -n $HARDWARE_SYSTEM_ROOT ]]; then
    return 0
  fi

  # Apply rules to connected devices and make the kernel reload btusb firmware
  # from /usr/lib/firmware/updates. One privileged call for the whole step.
  log "applying udev rules and reloading btusb firmware"
  run_root bash -c '
    udevadm control --reload-rules || true
    udevadm trigger --action=change --subsystem-match=usb --attr-match=idVendor=0bda --attr-match=idProduct=a729 || true
    udevadm trigger --action=change --subsystem-match=usb --attr-match=idVendor=13d3 --attr-match=idProduct=3563 || true
    udevadm trigger --action=change --subsystem-match=usb --attr-match=idVendor=04b4 --attr-match=idProduct=2412 || true
    if lsmod | grep -q "^btusb "; then
      modprobe -r btusb || true
      modprobe btusb || true
    fi
  '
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
      if journalctl -k -b --no-pager 2>/dev/null | grep -q "RTL: fw version 0xddd5c761"; then
        log "Realtek firmware loaded ok (0xddd5c761)"
      else
        warn "Realtek new firmware not seen in current boot log (replug/reload btusb or reboot)"
        failed=1
      fi
    fi
  fi

  return "$failed"
}
